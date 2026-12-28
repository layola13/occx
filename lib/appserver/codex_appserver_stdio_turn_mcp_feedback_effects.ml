(* Live-effect execution semantics (T8 semantic round 11): the
   state machines and effect ordering behind the four named live
   flows -- stdio handshake, mock turn, MCP connect, feedback
   archive -- plus the bin/main app-server entry plan, crate
   golden registration, and the root-engine pipeline app-server
   side.  Semantics only: nothing here opens a socket, spawns a
   process, runs a login/dialogue flow, dials MCP, or uploads /
   writes a feedback archive (12h hard rule to 2026-12-24 07:36
   CST).  Every effectful step is a named value in an ordered
   effect list; a [step] function folds one observed event into
   (next_state, effects) exactly in upstream order, so the
   post-transcription live body is a mechanical interpreter over
   these tables and a differential trace can be checked without
   running anything.

   Upstream (openai/codex 52baeae, codex-rs/):
   - Stdio_effects  app-server-transport/src/transport/{stdio,mod}.rs
                    + app-server/src/message_processor.rs initialize
                    gate + request_processors/initialize_processor.rs
   - Mock_turn      occx codex_server.mock_core_hook contract
                    (integrator smoke hook, NOT upstream behaviour)
                    sequenced against app-server bespoke_event_
                    handling.rs turn/item notification order and
                    thread_processor turn/start submission order
   - Mcp_connect    codex-mcp/src/connection_manager.rs
                    McpConnectionManager::new orchestration above
                    rmcp_client.rs (round 10), shutdown/wait/call
   - Feedback_fx    feedback/src/{archive,rollout_archive,upload,
                    report_upload}.rs + app-server feedback_
                    processor.rs save/upload effect order
   - Root_entry     cli/src/main.rs AppServerCommand dispatch +
                    cli/src/app_server_proxy.rs + app-server/src/
                    main.rs standalone binary, mapped onto occx
                    bin/main.ml run_app_server / dispatch (read-only
                    this round; plan only, no root edit)
   - Crate_goldens  insta .snap inventory of the appserver crates
                    + app-server/tests suite layout + protocol
                    schema/json committed documents (335) +
                    CONTRACT.md section 7 golden classes
   - Root_pipeline  occx lib/codex_engine.ml appserver/response/
                    feedback pipelines deepened app-server-side:
                    full stage chain, per-stage failure exits,
                    pairwise ordering constraints

   Reuse (iron rule, CONTRACT section 6): Codex_json (ococ
   lib/json.ml accessor shape), Codex_rpc envelope/error codes
   (ococ mcp/acp framing ancestry), Codex_transport constants +
   websocket codec shape (ococ lib/websocket.ml),
   Codex_feedback_archive limits/filenames, Codex_server entry
   option defaults.  ococ has no app-server live body, MCP
   connection manager, feedback archive, or insta goldens, so
   those decision layers are new writes over the reused tables.
   No dune dependency on the ococ main library. *)

module J = Codex_json
module R = Codex_rpc
module Transport = Codex_transport

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let contains_sub hay needle =
  let hn = String.length hay and nn = String.length needle in
  if nn = 0 then true
  else
    let rec go i =
      if i + nn > hn then false
      else if String.sub hay i nn = needle then true
      else go (i + 1)
    in
    go 0

(* Generic trace validation shared by every flow below: a trace
   is legal iff each consecutive pair is allowed by [allowed]
   (upstream order) and no terminal effect is followed by more
   work.  Returns the first offending index, if any. *)
let first_order_violation allowed trace =
  let rec go i = function
    | [] | [ _ ] -> None
    | a :: (b :: _ as rest) ->
        if allowed a b then go (i + 1) rest else Some i
  in
  go 0 trace

let index_of x trace =
  let rec go i = function
    | [] -> None
    | y :: rest -> if y = x then Some i else go (i + 1) rest
  in
  go 0 trace

(* [before a b trace]: both present and a strictly precedes b. *)
let before a b trace =
  match (index_of a trace, index_of b trace) with
  | Some i, Some j -> i < j
  | _ -> false

(* ================================================================= *)
(* Stdio_effects: live effect execution order of the stdio           *)
(* handshake.  Round 10 transcribed the decisions; this round is     *)
(* the fold: one input event -> ordered effects, with the watchdog,  *)
(* buffer-1 channels, initialize sniff-once and exit-code state.     *)
(* ================================================================= *)

module Stdio_effects = struct
  (* transport/stdio.rs: stdin/stdout forwarding threads each own
     a buffer-1 channel (mpsc::channel(1)); the processor loop is
     the only consumer/producer, so at most one frame is in flight
     per direction and a slow processor back-pressures the reader
     thread, never the socket/pipe itself. *)
  let forwarding_channel_capacity = 1
  let inbound_channel_capacity = Transport.channel_capacity
  (* 128 *)
  let shutdown_watchdog_secs = 45

  type phase =
    | Booting (* signal handlers not yet registered *)
    | Awaiting_initialize (* transport open, no initialize seen *)
    | Initializing (* initialize in flight, session not committed *)
    | Ready (* initialize committed, initialized may lag *)
    | Draining (* EOF/SIGTERM seen, watchdog armed *)
    | Exited of int (* process exit code *)

  type state = {
    phase : phase;
    client_name_sniffed : string option;
    (* initialize clientInfo.name captured once by the stdio
       reader for tracing; later initialize attempts do not
       overwrite it *)
    watchdog_armed : bool;
    (* Once: armed on first EOF/SIGTERM only *)
    inbound_queued : int;
    outbound_queued : int;
    fs_read_streaming : bool;
    (* a FsReadFileBytes payload is bypassing the line writer *)
  }

  let initial =
    {
      phase = Booting;
      client_name_sniffed = None;
      watchdog_armed = false;
      inbound_queued = 0;
      outbound_queued = 0;
      fs_read_streaming = false;
    }

  type event =
    | Process_start
    | Stdin_line of string (* one complete NDJSON line *)
    | Stdin_eof
    | Signal_term
    | Signal_int
    | Initialize_committed
    | Initialize_rejected of string
    | Outbound_frame of { is_request : bool; serialize_ok : bool }
    | Outbound_fs_read_bytes
    | Processor_idle_drained
    | Watchdog_expired

  type effect =
    | Register_signal_handlers
    (* before opening stdio: a SIGTERM during startup must not
       kill the process before the watchdog exists *)
    | Spawn_stdin_thread
    | Spawn_stdout_thread
    | Sniff_client_name of string
    | Enqueue_inbound of string
    | Reply_overloaded of string
    (* -32001, requests only, when inbound channel is full *)
    | Wait_inbound_slot
    (* responses/notifications wait instead of erroring *)
    | Drop_unparseable_line
    | Dispatch_initialize
    | Commit_session
    | Send_initialize_response
    | Send_initialize_error of string
    | Write_stdout_line
    | Stream_fs_read_bytes
    | Replace_with_internal_error
    (* serialize failure on a response: -32603 replacement *)
    | Drop_serialize_failure
    (* serialize failure on a notification: silent drop *)
    | Arm_watchdog_45s
    | Begin_graceful_drain
    | Flush_stdout
    | Exit_process of int

  let is_initialize_line line =
    contains_sub line "\"method\":\"initialize\""
    || contains_sub line "\"method\": \"initialize\""

  let sniff_client_name line =
    match J.parse line with
    | Error _ -> None
    | Ok json -> (
        match J.find "params" json with
        | None -> None
        | Some params -> (
            match J.find "clientInfo" params with
            | None -> None
            | Some info -> J.string_field "name" info))

  (* The fold.  Ordering invariants transcribed from upstream:
     signals before threads; sniff before enqueue (tracing span
     carries the name); overload reply instead of enqueue only
     for requests; watchdog armed exactly once, on the first of
     EOF/SIGTERM/SIGINT; drain completes only when the processor
     reports idle, otherwise watchdog expiry forces exit 1;
     clean drain exits 0. *)
  let step st ev =
    match (st.phase, ev) with
    | Booting, Process_start ->
        ( { st with phase = Awaiting_initialize },
          [ Register_signal_handlers; Spawn_stdin_thread;
            Spawn_stdout_thread ] )
    | Booting, _ -> (st, [])
    | Exited _, _ -> (st, [])
    | _, Stdin_line line -> (
        let sniff_effects, st =
          if is_initialize_line line && st.client_name_sniffed = None
          then
            match sniff_client_name line with
            | Some name ->
                ( [ Sniff_client_name name ],
                  { st with client_name_sniffed = Some name } )
            | None -> ([], st)
          else ([], st)
        in
        match J.parse line with
        | Error _ -> (st, sniff_effects @ [ Drop_unparseable_line ])
        | Ok _ ->
            if st.inbound_queued >= inbound_channel_capacity then
              (* enqueue_incoming: a full channel answers requests
                 with -32001 and makes everything else wait. *)
              if contains_sub line "\"id\"" then
                (st, sniff_effects @ [ Reply_overloaded line ])
              else (st, sniff_effects @ [ Wait_inbound_slot ])
            else
              let st =
                { st with inbound_queued = st.inbound_queued + 1 }
              in
              if is_initialize_line line
                 && st.phase = Awaiting_initialize
              then
                ( { st with phase = Initializing },
                  sniff_effects
                  @ [ Enqueue_inbound line; Dispatch_initialize ] )
              else (st, sniff_effects @ [ Enqueue_inbound line ]))
    | Initializing, Initialize_committed ->
        (* Session commit precedes the response write: a second
           initialize racing on another connection sees Already,
           never a half-committed session. *)
        ( { st with phase = Ready },
          [ Commit_session; Send_initialize_response ] )
    | Initializing, Initialize_rejected msg ->
        (* Rejection leaves the connection un-initialized; the
           client may retry initialize on the same stdio pipe. *)
        ( { st with phase = Awaiting_initialize },
          [ Send_initialize_error msg ] )
    | _, Outbound_frame { is_request; serialize_ok } ->
        if serialize_ok then
          ( { st with outbound_queued = st.outbound_queued + 1 },
            [ Write_stdout_line ] )
        else if is_request then
          (st, [ Replace_with_internal_error; Write_stdout_line ])
        else (st, [ Drop_serialize_failure ])
    | _, Outbound_fs_read_bytes ->
        (* FsReadFileBytes bypasses the complete-frame line writer
           and streams; interleaving with queued lines is resolved
           by the single stdout thread owning both paths. *)
        ({ st with fs_read_streaming = true },
         [ Stream_fs_read_bytes ])
    | _, (Stdin_eof | Signal_term | Signal_int) ->
        if st.watchdog_armed then (st, [])
        else
          ( { st with phase = Draining; watchdog_armed = true },
            [ Arm_watchdog_45s; Begin_graceful_drain ] )
    | Draining, Processor_idle_drained ->
        ({ st with phase = Exited 0 }, [ Flush_stdout; Exit_process 0 ])
    | Draining, Watchdog_expired ->
        (* 45s Once watchdog: blocked rollout I/O must not hang
           shutdown; forced exit is 1 on the stdio path. *)
        ({ st with phase = Exited 1 }, [ Exit_process 1 ])
    | _, Watchdog_expired -> (st, [])
    | _, _ -> (st, [])

  (* Fold a whole event script into the effect trace (the
     differential artefact; nothing is executed). *)
  let trace events =
    let _, effects =
      List.fold_left
        (fun (st, acc) ev ->
          let st', fx = step st ev in
          (st', acc @ fx))
        (initial, []) events
    in
    effects

  let canonical_handshake_events client_name =
    [
      Process_start;
      Stdin_line
        (Printf.sprintf
           "{\"id\":1,\"method\":\"initialize\",\"params\":{\"clientInfo\":{\"name\":\"%s\"}}}"
           client_name);
      Initialize_committed;
      Stdin_line "{\"method\":\"initialized\",\"params\":{}}";
      Stdin_eof;
      Processor_idle_drained;
    ]

  let canonical_trace_ok client_name =
    let t = trace (canonical_handshake_events client_name) in
    before Register_signal_handlers Spawn_stdin_thread t
    && before (Sniff_client_name client_name) Dispatch_initialize t
    && before Commit_session Send_initialize_response t
    && before Arm_watchdog_45s (Exit_process 0) t

  (* Error-code surface of this flow, reused from Codex_rpc. *)
  let overload_code = R.overloaded_error_code (* -32001 *)
  let serialize_failure_code = R.internal_error_code (* -32603 *)
end

(* ================================================================= *)
(* Mock_turn: effect order of one mock turn round.  The hook is      *)
(* occx's integrator smoke hook (codex_server.mock_core_hook: echo   *)
(* first user text with "mock: " prefix); it is NOT upstream         *)
(* behaviour and must be replaced by the codex_turn adapter.  What   *)
(* IS upstream is the surrounding order: thread/start, turn/start    *)
(* submission, bespoke item/turn notifications, terminal summary.    *)
(* ================================================================= *)

module Mock_turn = struct
  let default_prefix = "mock: "

  type phase =
    | No_thread
    | Thread_idle
    | Turn_submitted
    | Item_streaming
    | Turn_terminal
    | Interrupted

  type state = {
    phase : phase;
    thread_id : string option;
    turn_id : string option;
    item_count : int;
    latest_turn_finished : bool;
    (* bespoke_event_handling finishes_latest_turn: a late
       terminal event for an older turn must not clear the
       latest turn's state *)
  }

  let initial =
    {
      phase = No_thread;
      thread_id = None;
      turn_id = None;
      item_count = 0;
      latest_turn_finished = false;
    }

  type event =
    | Thread_start of string
    | Turn_start of { turn_id : string; input_preview : string }
    | Core_text_delta of string
    | Core_item_completed
    | Core_turn_completed
    | Core_turn_failed of string
    | Turn_interrupt
    | Late_terminal_for_old_turn

  type effect =
    | Create_thread_record of string
    | Notify_thread_started of string
    | Submit_op_user_input
    (* core Op submission happens after turn/start validation
       and settings overrides, before any notification *)
    | Notify_turn_started of string
    | Notify_item_started
    | Notify_agent_message_delta of string
    | Notify_item_completed
    | Notify_turn_completed of string
    | Notify_turn_failed of string
    | Notify_turn_aborted of string
    | Clear_private_raw_response
    | Persist_rollout_turn
    | Preserve_latest_turn_state
    | Reject_turn_no_thread
    | Reject_turn_already_active

  (* Mock hook semantics proper (codex_server.ml): the reply text
     is prefix ^ preview_of_input input; no tool calls, no
     approval requests, no token usage.  Recorded so the
     replacement adapter keeps the same observable shape until
     the real provider round lands. *)
  let mock_reply ?(prefix = default_prefix) input_preview =
    prefix ^ input_preview

  let step st ev =
    match (st.phase, ev) with
    | No_thread, Thread_start tid ->
        ( { st with phase = Thread_idle; thread_id = Some tid },
          [ Create_thread_record tid; Notify_thread_started tid ] )
    | No_thread, Turn_start _ -> (st, [ Reject_turn_no_thread ])
    | Thread_idle, Turn_start { turn_id; input_preview = _ } ->
        ( {
            st with
            phase = Turn_submitted;
            turn_id = Some turn_id;
            item_count = 0;
            latest_turn_finished = false;
          },
          [ Submit_op_user_input; Notify_turn_started turn_id ] )
    | (Turn_submitted | Item_streaming), Turn_start _ ->
        (st, [ Reject_turn_already_active ])
    | Turn_submitted, Core_text_delta text ->
        ( { st with phase = Item_streaming; item_count = 1 },
          [ Notify_item_started; Notify_agent_message_delta text ] )
    | Item_streaming, Core_text_delta text ->
        (st, [ Notify_agent_message_delta text ])
    | Item_streaming, Core_item_completed ->
        (st, [ Notify_item_completed ])
    | (Turn_submitted | Item_streaming), Core_turn_completed ->
        let tid = Option.value st.turn_id ~default:"" in
        ( { st with phase = Turn_terminal; latest_turn_finished = true },
          [
            Clear_private_raw_response;
            Persist_rollout_turn;
            Notify_turn_completed tid;
          ] )
    | (Turn_submitted | Item_streaming), Core_turn_failed msg ->
        ( { st with phase = Turn_terminal; latest_turn_finished = true },
          [ Persist_rollout_turn; Notify_turn_failed msg ] )
    | (Turn_submitted | Item_streaming), Turn_interrupt ->
        let tid = Option.value st.turn_id ~default:"" in
        ( { st with phase = Interrupted; latest_turn_finished = true },
          [ Notify_turn_aborted tid ] )
    | Turn_terminal, Late_terminal_for_old_turn ->
        (* finishes_latest_turn guard: swallow, keep state. *)
        (st, [ Preserve_latest_turn_state ])
    | Turn_terminal, Turn_start { turn_id; input_preview = _ } ->
        ( {
            st with
            phase = Turn_submitted;
            turn_id = Some turn_id;
            item_count = 0;
            latest_turn_finished = false;
          },
          [ Submit_op_user_input; Notify_turn_started turn_id ] )
    | Interrupted, Turn_start { turn_id; input_preview = _ } ->
        ( {
            st with
            phase = Turn_submitted;
            turn_id = Some turn_id;
            item_count = 0;
            latest_turn_finished = false;
          },
          [ Submit_op_user_input; Notify_turn_started turn_id ] )
    | _, _ -> (st, [])

  let trace events =
    let _, effects =
      List.fold_left
        (fun (st, acc) ev ->
          let st', fx = step st ev in
          (st', acc @ fx))
        (initial, []) events
    in
    effects

  (* Canonical mock round as bin/main + mock_core_hook produce it
     today: initialize (Stdio_effects) is a precondition, then
     thread/start, turn/start, one agent item, turn/completed. *)
  let canonical_events ~thread_id ~turn_id ~prompt =
    [
      Thread_start thread_id;
      Turn_start { turn_id; input_preview = prompt };
      Core_text_delta (mock_reply prompt);
      Core_item_completed;
      Core_turn_completed;
    ]

  let canonical_trace_ok ~thread_id ~turn_id ~prompt =
    let t = trace (canonical_events ~thread_id ~turn_id ~prompt) in
    before (Notify_thread_started thread_id) Submit_op_user_input t
    && before Submit_op_user_input (Notify_turn_started turn_id) t
    && before Notify_item_started Notify_item_completed t
    && before Persist_rollout_turn (Notify_turn_completed turn_id) t
end

(* ================================================================= *)
(* Mcp_connect: connection-manager orchestration above rmcp_client.  *)
(* Round 10 transcribed per-server startup; this round is the        *)
(* manager fold: McpConnectionManager::new ordering, reuse/retry,    *)
(* required-server gating, wait/call/shutdown effect order.          *)
(* ================================================================= *)

module Mcp_connect = struct
  type startup_policy =
    | Fresh
    | Retry_failed_http
    (* previous connections retained; only retry-due HTTP
       servers restart, everything else is carried over *)

  type server_kind =
    | Stdio_server
    | Streamable_http_server
    | Host_owned_apps
    (* built-in Codex Apps registration: shared tools cache,
       catalog item limit differs, originator header stripped
       from cache key *)

  type server_plan = {
    name : string;
    kind : server_kind;
    enabled : bool;
    required : bool;
    startup_timeout_sec : int;
    tool_timeout_sec : int;
    uses_ema_auth : bool;
    (* xaa_enabled && auth == EmaAuth forces protocol
       V20260728 and injects the enterprise-managed-
       authorization extension with {} settings *)
    bearer_token_env_var : string option;
  }

  (* connection_manager.rs defaults (config may override). *)
  let default_startup_timeout_sec = 30
  let default_tool_timeout_sec = 120

  type phase =
    | Planning
    | Starting_eager
    | Starting_deferred
    | Ready
    | Shutting_down
    | Shut_down

  type state = {
    phase : phase;
    required_servers : string list;
    (* enabled && required, sorted by name: the startup gate
       waits on exactly this set, in this order *)
    disabled_servers : string list;
    reused_ready : string list;
    failed : (string * string) list;
    elicitation_router_attached : bool;
  }

  let initial =
    {
      phase = Planning;
      required_servers = [];
      disabled_servers = [];
      reused_ready = [];
      failed = [];
      elicitation_router_attached = false;
    }

  type event =
    | Manager_new of {
        policy : startup_policy;
        servers : server_plan list;
        has_previous : bool;
        previous_same_owner : bool;
        previous_has_ema : bool;
      }
    | Server_ready of string
    | Server_failed of string * string
    | Wait_for_required
    | Wait_for_server of string
    | Call_tool of string
    | Catalog_changed_notification of string
    | Shutdown
    | Shutdown_shared

  type effect =
    | Collect_disabled_servers of string list
    | Collect_required_sorted of string list
    | Attach_elicitation_router
    (* retained EMA clients keep callbacks attached to the new
       manager even when ordinary clients are replaced *)
    | Reuse_previous_connection of string
    | Skip_retry_not_due of string
    | Bump_startup_retries of string
    | Apply_read_only_tool_filter of string
    | Resolve_registration_name of string
    | Force_ema_protocol of string
    | Inject_ema_extension of string
    | Start_eager_worker of string
    | Start_deferred_worker of string
    | Publish_startup_error of string * string
    | Gate_open_required_ready
    | Gate_blocked_required_failed of string list
    | Await_server_startup of string
    | Route_tool_call of string
    | Refresh_notified_catalog of string
    | Shutdown_connection of string
    | Shutdown_event_stream
    | Release_publication_gate

  (* Per-server planning order inside Manager::new, transcribed
     from the loop body: retry decision, read-only filter,
     registration/name resolution, EMA protocol forcing, then
     eager vs deferred worker spawn.  Disabled servers never
     enter the loop; they are only collected. *)
  let plan_server ~policy ~retry_only ~retry_due srv =
    if not srv.enabled then []
    else if retry_only && not retry_due then
      [ Skip_retry_not_due srv.name ]
    else
      let retry_fx =
        match policy with
        | Retry_failed_http when retry_due ->
            [ Bump_startup_retries srv.name ]
        | _ -> []
      in
      let ema_fx =
        if srv.uses_ema_auth then
          [ Force_ema_protocol srv.name; Inject_ema_extension srv.name ]
        else []
      in
      retry_fx
      @ [ Apply_read_only_tool_filter srv.name;
          Resolve_registration_name srv.name ]
      @ ema_fx
      @ [
          (if srv.required then Start_eager_worker srv.name
           else Start_deferred_worker srv.name);
        ]

  let step st ev =
    match ev with
    | Manager_new { policy; servers; has_previous; previous_same_owner;
                    previous_has_ema } ->
        let disabled =
          servers
          |> List.filter (fun s -> not s.enabled)
          |> List.map (fun s -> s.name)
        in
        let required =
          servers
          |> List.filter (fun s -> s.enabled && s.required)
          |> List.map (fun s -> s.name)
          |> List.sort String.compare
        in
        let retry_only = policy = Retry_failed_http && has_previous in
        (* Elicitation manager is reused iff a previous manager
           exists (or an EMA-bearing existing manager) with
           non-empty servers and its update succeeds; otherwise a
           fresh manager is built with the new router. *)
        let reuse_elicitation =
          (has_previous || previous_has_ema) && previous_same_owner
        in
        let per_server =
          servers
          |> List.concat_map (fun srv ->
                 plan_server ~policy ~retry_only
                   ~retry_due:retry_only srv)
        in
        ( {
            st with
            phase = Starting_eager;
            required_servers = required;
            disabled_servers = disabled;
            elicitation_router_attached = true;
          },
          [ Collect_disabled_servers disabled;
            Collect_required_sorted required ]
          @ (if reuse_elicitation then [ Attach_elicitation_router ]
             else [ Attach_elicitation_router ])
          @ per_server )
    | Server_ready name ->
        let st = { st with reused_ready = name :: st.reused_ready } in
        if
          List.for_all
            (fun r -> List.mem r st.reused_ready)
            st.required_servers
        then ({ st with phase = Ready }, [ Gate_open_required_ready ])
        else (st, [])
    | Server_failed (name, msg) ->
        ( { st with failed = (name, msg) :: st.failed },
          [ Publish_startup_error (name, msg) ] )
    | Wait_for_required ->
        let failed_required =
          st.required_servers
          |> List.filter (fun r -> List.mem_assoc r st.failed)
        in
        if failed_required <> [] then
          (st, [ Gate_blocked_required_failed failed_required ])
        else if
          List.for_all
            (fun r -> List.mem r st.reused_ready)
            st.required_servers
        then (st, [ Gate_open_required_ready ])
        else
          ( st,
            List.map
              (fun r -> Await_server_startup r)
              (List.filter
                 (fun r -> not (List.mem r st.reused_ready))
                 st.required_servers) )
    | Wait_for_server name -> (st, [ Await_server_startup name ])
    | Call_tool name ->
        (* client_for_call: a not-yet-ready server is awaited
           through the same startup outcome, never dialed twice. *)
        if List.mem name st.reused_ready then
          (st, [ Route_tool_call name ])
        else (st, [ Await_server_startup name; Route_tool_call name ])
    | Catalog_changed_notification name ->
        (st, [ Refresh_notified_catalog name ])
    | Shutdown ->
        ( { st with phase = Shutting_down },
          List.map (fun n -> Shutdown_connection n) st.reused_ready
          @ [ Shutdown_event_stream; Release_publication_gate ] )
    | Shutdown_shared ->
        (* shutdown_shared_connections: only connections shared
           with other managers are torn down; owned ones keep
           serving until Shutdown. *)
        (st, [ Shutdown_event_stream ])

  let trace events =
    let _, effects =
      List.fold_left
        (fun (st, acc) ev ->
          let st', fx = step st ev in
          (st', acc @ fx))
        (initial, []) events
    in
    effects

  (* Startup error display shape (insta golden
     codex_mcp__connection_manager__tests__mcp_init_error_
     display_quotes_server_names): server names are quoted in
     the config.toml remediation block, timeout wording first,
     GitHub OAuth hint second.  Registered in Crate_goldens. *)
  let startup_timeout_message ~name ~secs =
    Printf.sprintf
      "MCP client for `%s` timed out after %d seconds. Add or \
       adjust `startup_timeout_sec` in your config.toml:\n\
       [mcp_servers.\"%s\"]\nstartup_timeout_sec = XX"
      name secs name

  let github_oauth_hint ~name =
    Printf.sprintf
      "GitHub MCP does not support OAuth. Log in by adding a \
       personal access token \
       (https://github.com/settings/personal-access-tokens) to \
       your environment and config.toml:\n\
       [mcp_servers.\"%s\"]\n\
       bearer_token_env_var = CODEX_GITHUB_PERSONAL_ACCESS_TOKEN"
      name
end

(* ================================================================= *)
(* Feedback_fx: archive/upload effect order.  codex_feedback_        *)
(* archive.ml owns the container; codex_appserver_stdio_turn_mcp_execution.Feedback_exec      *)
(* owns collection order; this module is the end-to-end fold from    *)
(* feedback/save|upload request to receipt, incl. budget, atomic     *)
(* publication, retry-without-images and permit release order.       *)
(* ================================================================= *)

module Feedback_fx = struct
  module Archive = Codex_feedback_archive

  let max_concurrent_uploads = Archive.max_concurrent_uploads (* 3 *)
  let max_archive_attachments = Archive.max_archive_attachments
  let max_decoded_upload_bytes = Archive.max_decoded_upload_bytes
  let rollouts_archive_filename = Archive.rollouts_archive_filename
  let log_attachment_filename = Archive.log_attachment_filename

  type mode = Save_to_path | Upload

  type phase =
    | Idle
    | Gated
    | Collecting
    | Staging
    | Writing_archive
    | Uploading
    | Published
    | Failed of string

  type state = {
    phase : phase;
    mode : mode option;
    permits_held : int;
    attachments : string list;
    (* in collection order; dedupe keeps first occurrence *)
    images_included : bool;
  }

  let initial =
    {
      phase = Idle;
      mode = None;
      permits_held = 0;
      attachments = [];
      images_included = true;
    }

  type event =
    | Request of {
        mode : mode;
        upload_disabled : bool;
        save_path_absolute : bool;
        permits_available : int;
      }
    | Collected of string list
    | Archive_written
    | Archive_over_budget
    | Upload_succeeded of string (* thread id / receipt *)
    | Upload_failed of string
    | Upload_failed_images_too_large

  type effect =
    | Reject_upload_disabled
    (* upload gate is checked before the save-path gate *)
    | Reject_save_path_not_absolute
    | Try_acquire_permit
    (* 3-permit semaphore, try-acquire: overload is an error,
       never a queue *)
    | Reject_overloaded
    | Collect_subtree_rollouts
    | Collect_attached_rollouts
    | Collect_guardian_board
    | Collect_thread_index
    | Collect_sqlite_and_legacy_logs
    | Dedupe_attachments_first_wins
    | Merge_doctor_tags
    | Stage_report_json
    | Stage_attachments of string list
    | Write_manifest_last
    (* manifest is the final ZIP entry: a truncated archive is
       detectable by its absence *)
    | Publish_no_clobber
    (* atomic rename, refuse to overwrite an existing save path *)
    | Build_rollouts_tar_gz
    | Retry_upload_without_images
    | Fallback_individual_rollouts
    | Post_upload
    | Record_receipt of string
    | Release_permit
    (* permit is held through share publication and released
       last, on success and failure alike *)
    | Fail_prepare_fatal_for_save
    | Fail_prepare_nonfatal_for_upload

  let collection_effects =
    [
      Collect_subtree_rollouts;
      Collect_attached_rollouts;
      Collect_guardian_board;
      Collect_thread_index;
      Collect_sqlite_and_legacy_logs;
      Dedupe_attachments_first_wins;
      Merge_doctor_tags;
    ]

  let step st ev =
    match ev with
    | Request { mode; upload_disabled; save_path_absolute;
                permits_available } -> (
        match mode with
        | Upload when upload_disabled ->
            ({ st with phase = Failed "upload disabled" },
             [ Reject_upload_disabled ])
        | Save_to_path when not save_path_absolute ->
            ({ st with phase = Failed "save path" },
             [ Reject_save_path_not_absolute ])
        | _ ->
            if permits_available <= 0 then
              ({ st with phase = Failed "overloaded" },
               [ Try_acquire_permit; Reject_overloaded ])
            else
              ( {
                  st with
                  phase = Collecting;
                  mode = Some mode;
                  permits_held = st.permits_held + 1;
                },
                [ Try_acquire_permit ] @ collection_effects ))
    | Collected names ->
        let deduped =
          List.fold_left
            (fun acc n -> if List.mem n acc then acc else acc @ [ n ])
            [] names
        in
        ( { st with phase = Staging; attachments = deduped },
          [ Stage_report_json; Stage_attachments deduped ] )
    | Archive_written -> (
        match st.mode with
        | Some Save_to_path ->
            ( { st with phase = Published; permits_held = 0 },
              [ Write_manifest_last; Publish_no_clobber; Release_permit ] )
        | Some Upload ->
            ( { st with phase = Uploading },
              [ Write_manifest_last; Build_rollouts_tar_gz; Post_upload ] )
        | None -> (st, []))
    | Archive_over_budget -> (
        (* Prepare errors are fatal for save, nonfatal for upload
           (upload proceeds with what fit). *)
        match st.mode with
        | Some Save_to_path ->
            ( { st with phase = Failed "over budget"; permits_held = 0 },
              [ Fail_prepare_fatal_for_save; Release_permit ] )
        | Some Upload ->
            (st, [ Fail_prepare_nonfatal_for_upload ])
        | None -> (st, []))
    | Upload_failed_images_too_large ->
        if st.images_included then
          ( { st with images_included = false },
            [ Retry_upload_without_images; Post_upload ] )
        else (st, [ Fallback_individual_rollouts; Post_upload ])
    | Upload_succeeded receipt ->
        ( { st with phase = Published; permits_held = 0 },
          [ Record_receipt receipt; Release_permit ] )
    | Upload_failed msg ->
        ( { st with phase = Failed msg; permits_held = 0 },
          [ Release_permit ] )

  let trace events =
    let _, effects =
      List.fold_left
        (fun (st, acc) ev ->
          let st', fx = step st ev in
          (st', acc @ fx))
        (initial, []) events
    in
    effects

  let save_trace_ok path_is_absolute =
    let t =
      trace
        [
          Request
            {
              mode = Save_to_path;
              upload_disabled = false;
              save_path_absolute = path_is_absolute;
              permits_available = max_concurrent_uploads;
            };
          Collected [ log_attachment_filename; rollouts_archive_filename ];
          Archive_written;
        ]
    in
    if path_is_absolute then
      before Try_acquire_permit Collect_subtree_rollouts t
      && before Write_manifest_last Publish_no_clobber t
      && before Publish_no_clobber Release_permit t
    else t = [ Reject_save_path_not_absolute ]
end

(* ================================================================= *)
(* Root_entry: bin/main app-server entry plan.  Upstream cli/src/    *)
(* main.rs AppServerCommand dispatch + app-server/src/main.rs        *)
(* standalone binary, mapped onto occx bin/main.ml today             *)
(* (dispatch [codex; app-server] -> run_app_server ->                *)
(* Codex_server.run_entry with mock_core_hook).  Plan only: this     *)
(* round does not edit bin/main, codex_integration, or the engine.   *)
(* ================================================================= *)

module Root_entry = struct
  (* Upstream AppServerCommand flattened arg groups, in clap
     declaration order.  --stdio conflicts_with --listen at parse
     time (clap error, exit 2), it is not a runtime precedence. *)
  type arg_group =
    | Server_startup_options (* codex_utils_cli *)
    | Startup_config_args
    | Cloud_skills_snapshot (* --cloud-skills-snapshot PATH *)
    | Code_mode_host_args
    | Strict_config (* --strict-config, default false *)
    | Listen (* --listen URL, default stdio:// *)
    | Stdio_flag (* --stdio, conflicts_with listen *)
    | Remote_control_hidden (* --remote-control, hide=true *)
    | Managed_daemon_hidden (* --managed-daemon, hide=true *)
    | Plugin_mcp_launch_args
    | Analytics_default_enabled
    | Websocket_auth_args

  let arg_groups_in_order =
    [
      Server_startup_options;
      Startup_config_args;
      Cloud_skills_snapshot;
      Code_mode_host_args;
      Strict_config;
      Listen;
      Stdio_flag;
      Remote_control_hidden;
      Managed_daemon_hidden;
      Plugin_mcp_launch_args;
      Analytics_default_enabled;
      Websocket_auth_args;
    ]

  let default_listen_url = Transport.default_listen_url (* stdio:// *)

  let listen_supported_values =
    [ "stdio://"; "unix://"; "unix://PATH"; "ws://IP:PORT"; "off" ]

  type subcommand =
    | Run_server (* no subcommand: run the app server *)
    | Daemon_bootstrap of { remote_control : bool }
    | Daemon_start
    | Daemon_restart
    | Daemon_update of { from_cli : bool; yes : bool }
    | Daemon_enable_remote_control
    | Daemon_disable_remote_control
    | Daemon_stop
    | Daemon_version
    | Daemon_pid_update_loop of {
        check_package_ownership : bool;
        restore_release : string option;
      }
    | Proxy of { socket_path : string option }
    | Generate_ts of {
        out_dir : string;
        prettier : string option;
        experimental : bool;
      }
    | Generate_json_schema of { out_dir : string; experimental : bool }
    | Generate_internal_json_schema of { out_dir : string }
    (* hidden internal tooling *)

  type remote_control_startup_mode =
    | Enabled_ephemeral (* --remote-control: no persistence change *)
    | Disabled_ephemeral (* env kill-switch taken before arg0 *)
    | Resolve_persisted

  let remote_control_mode ~flag ~env_disabled =
    match (flag, env_disabled) with
    | true, _ -> Enabled_ephemeral
    | false, true -> Disabled_ephemeral
    | false, false -> Resolve_persisted

  type exit_kind =
    | Graceful
    | Forced
    (* AppServerExit::Forced -> std::process::exit(0): runtime
       teardown can wait forever for blocked rollout I/O, so a
       forced exit still reports success to the parent *)

  let process_exit_code = function Graceful -> 0 | Forced -> 0

  type guard_error =
    | Cloud_flag_unsupported_subcommand
    (* "--cloud supports interactive sessions, agents, resume,
       fork, and exec" -- checked before app-server validation *)
    | Server_startup_flags_with_subcommand
    (* "server startup flags require a direct `codex app-server`
       launch. For a managed daemon, set these options in
       config.toml." *)
    | Startup_config_with_subcommand
    (* "startup configuration modes cannot run a subcommand" *)
    | Strict_config_with_subcommand
    | Remote_mode_with_subcommand
    | Daemon_feature_toggle_not_boolean of string
    (* "daemon {action} requires a boolean feature toggle: {name}"
       / "...boolean enablement for features.{name}" *)

  let guard_error_message = function
    | Cloud_flag_unsupported_subcommand ->
        "--cloud supports interactive sessions, agents, resume, \
         fork, and exec"
    | Server_startup_flags_with_subcommand ->
        "server startup flags require a direct `codex app-server` \
         launch. For a managed daemon, set these options in \
         config.toml."
    | Startup_config_with_subcommand ->
        "startup configuration modes cannot run a subcommand"
    | Strict_config_with_subcommand ->
        "strict config cannot run an app-server subcommand"
    | Remote_mode_with_subcommand ->
        "remote mode cannot run an app-server subcommand"
    | Daemon_feature_toggle_not_boolean name ->
        "daemon start requires a boolean feature toggle: " ^ name

  (* Ordered entry plan for `codex app-server` (no subcommand),
     cli/src/main.rs:1385-1485.  Each step names its failure
     surface; config load is inside run_main_with_transport_
     options upstream, whereas occx bin/main loads config before
     run_entry -- recorded as the known wiring delta below. *)
  type entry_step =
    | Arg0_dispatch
    (* sandbox helper / arg0 paths resolved before CLI parse *)
    | Take_remote_control_disabled_env
    | Parse_cli_clap
    | Reject_cloud_flag_for_app_server
    | Validate_server_overrides
    (* validate_server_overrides runs for app-server instead of
       capturing OverrideUsage *)
    | Expand_config_flags
    | Reject_root_strict_config_mismatch
    | Destructure_app_server_command
    | Merge_strict_config_root_or_local
    (* strict = app_server_strict_config || root_strict_config *)
    | Ensure_no_server_startup_flags_with_subcommand
    | Apply_server_startup_legacy_warnings
    | Reject_strict_and_remote_for_subcommand
    | Maybe_print_startup_config_and_return
    (* print_startup_config / startup_oauth: early return Ok(None),
       server_validation result is threaded through, not yet
       unwrapped *)
    | Unwrap_server_validation
    | Resolve_transport_stdio_or_listen
    | Convert_websocket_auth_settings
    | Maintain_stderr_log_if_managed_unix
    (* managed_daemon && unix socket: maintain_stderr_log(),
       result deliberately ignored *)
    | Build_runtime_options
    | Run_main_with_transport_options
    (* SessionSource::VSCode on the cli path; standalone
       app-server binary defaults --session-source vscode and
       default_analytics_enabled=false *)
    | Exit_zero_if_forced

  let run_server_plan =
    [
      Arg0_dispatch;
      Take_remote_control_disabled_env;
      Parse_cli_clap;
      Reject_cloud_flag_for_app_server;
      Validate_server_overrides;
      Expand_config_flags;
      Reject_root_strict_config_mismatch;
      Destructure_app_server_command;
      Merge_strict_config_root_or_local;
      Ensure_no_server_startup_flags_with_subcommand;
      Apply_server_startup_legacy_warnings;
      Reject_strict_and_remote_for_subcommand;
      Maybe_print_startup_config_and_return;
      Unwrap_server_validation;
      Resolve_transport_stdio_or_listen;
      Convert_websocket_auth_settings;
      Maintain_stderr_log_if_managed_unix;
      Build_runtime_options;
      Run_main_with_transport_options;
      Exit_zero_if_forced;
    ]

  (* Subcommand dispatch plans (same match, cli/src/main.rs). *)
  type subcommand_step =
    | Daemon_bootstrap_json_stdout
    | Daemon_start_restart_feature_overrides
    (* -c features.* layer; imagegenext skipped when
       image_generation present (Features::apply_map alias
       precedence); non-boolean toggle is a hard error *)
    | Daemon_update_from_cli_confirm
    (* confirm_install(yes); telemetry "this_cli" recorded
       before the result is unwrapped *)
    | Daemon_update_public_stable
    (* ConfigBuilder build -> updater http factory -> update;
       telemetry "public_stable" *)
    | Daemon_pid_update_loop_run
    | Daemon_pid_check_package_ownership_return
    (* check_package_ownership=true returns Ok(None) at once *)
    | Daemon_lifecycle_json_stdout
    (* start/restart/stop/version/remote-control: print JSON *)
    | Proxy_resolve_socket_path
    (* --sock or find_codex_home + app_server_control_socket_path *)
    | Proxy_connect_unix
    (* "failed to connect to socket at {path}" *)
    | Proxy_relay_both_directions
    (* try_join stdin->socket, socket->stdout; half-close
       NotConnected is swallowed, other shutdown errors are not;
       outer context "failed to relay data between stdio and
       socket" *)
    | Generate_ts_write
    | Generate_json_schema_write
    | Generate_internal_json_schema_write

  let subcommand_plan = function
    | Run_server -> []
    | Daemon_bootstrap _ -> [ Daemon_bootstrap_json_stdout ]
    | Daemon_start | Daemon_restart ->
        [ Daemon_start_restart_feature_overrides;
          Daemon_lifecycle_json_stdout ]
    | Daemon_update { from_cli = true; yes = _ } ->
        [ Daemon_update_from_cli_confirm ]
    | Daemon_update { from_cli = false; yes = _ } ->
        [ Daemon_update_public_stable ]
    | Daemon_enable_remote_control | Daemon_disable_remote_control
    | Daemon_stop | Daemon_version ->
        [ Daemon_lifecycle_json_stdout ]
    | Daemon_pid_update_loop { check_package_ownership = true; _ } ->
        [ Daemon_pid_check_package_ownership_return ]
    | Daemon_pid_update_loop { check_package_ownership = false; _ } ->
        [ Daemon_pid_update_loop_run ]
    | Proxy _ ->
        [ Proxy_resolve_socket_path; Proxy_connect_unix;
          Proxy_relay_both_directions ]
    | Generate_ts _ -> [ Generate_ts_write ]
    | Generate_json_schema _ -> [ Generate_json_schema_write ]
    | Generate_internal_json_schema _ ->
        [ Generate_internal_json_schema_write ]

  (* Standalone app-server binary (app-server/src/main.rs) deltas
     vs the cli path: no subcommands, --session-source arg,
     legacy_keys() checked before server_startup.apply, debug-only
     env hooks for managed config (release builds ignore them:
     values "1"/"true"/"TRUE"/"yes"/"YES" disable; empty path =
     unset), jemalloc on linux-musl, recursion_limit 256. *)
  let managed_config_disable_env = "CODEX_APP_SERVER_DISABLE_MANAGED_CONFIG"
  let managed_config_path_env = "CODEX_APP_SERVER_MANAGED_CONFIG_PATH"
  let disable_plugin_startup_tasks_flag =
    "--disable-plugin-startup-tasks-for-tests"

  let debug_env_truthy = function
    | "1" | "true" | "TRUE" | "yes" | "YES" -> true
    | _ -> false

  (* occx bin/main today, read-only mapping.  Each row:
     (upstream step, occx today, delta for integrator). *)
  type wiring_row = {
    upstream : string;
    occx_today : string;
    delta : string;
  }

  let occx_wiring =
    [
      {
        upstream = "arg0_dispatch_or_else";
        occx_today = "Sandbox_linux.dispatch_arg0 () first in main";
        delta = "none";
      };
      {
        upstream = "clap parse, --stdio conflicts_with --listen";
        occx_today = "Cli.parse; run_app_server picks stdio flag \
                      over listen value";
        delta = "conflict must become a parse error (exit 2), \
                 not precedence";
      };
      {
        upstream = "config load inside run_main_with_transport_options";
        occx_today = "load_config m before Server.run_entry; \
                      warnings to stderr, errors fatal exit 1";
        delta = "startup warnings/config resolution order moves \
                 into host root (Codex_appserver_daemon_transport_wiring.Host_root plan)";
      };
      {
        upstream = "AppServerRuntimeOptions + auth settings";
        occx_today = "Server.default_entry_options overridden: \
                      listen_url, codex_home, cwd, default_model, \
                      default_model_provider, mcp_servers, \
                      core_hook";
        delta = "analytics_default_enabled, remote_control mode, \
                 managed_daemon, cloud_skills_snapshot, \
                 code_mode_host, plugin_mcp_launch, websocket \
                 auth have no entry_options fields yet";
      };
      {
        upstream = "core Op submission (real provider round)";
        occx_today = "core_hook = Some (Server.mock_core_hook ())";
        delta = "replace with codex_turn adapter; Mock_turn \
                 trace is the shape to preserve";
      };
      {
        upstream = "daemon/proxy/generate-* subcommands";
        occx_today = "dispatch only matches [codex; app-server]; \
                      other paths fall to not-implemented exit 1";
        delta = "wire subcommand_plan rows; daemon bodies in \
                 Codex_appserver_daemon_transport_wiring.Daemon, proxy is byte relay only";
      };
      {
        upstream = "AppServerExit::Forced -> exit(0)";
        occx_today = "run_entry Ok () -> return; Error msg -> \
                      fatal (stderr, exit 1)";
        delta = "forced-exit distinction once host root lands";
      };
      {
        upstream = "mcp_servers from resolved config";
        occx_today = "mcp_input maps Config_types.mcp_server_config \
                      field by field, approval mode to string";
        delta = "none for shape; connect order is Mcp_connect";
      };
    ]

  let wiring_delta_count =
    occx_wiring
    |> List.filter (fun r -> r.delta <> "none")
    |> List.length
end

(* ================================================================= *)
(* Crate_goldens: golden/snapshot registration for the appserver     *)
(* crates.  Registration only -- no golden is regenerated, compared  *)
(* or run this round (hard rule).  Counts at upstream 52baeae.       *)
(* ================================================================= *)

module Crate_goldens = struct
  type golden_kind =
    | Insta_snapshot
    (* .snap with source:/expression: header, insta review flow *)
    | Committed_schema_document
    (* app-server-protocol/schema/json/**, byte-stable export *)
    | Precomputed_schema_archive
    (* schema/precomputed/*.json.zst *)
    | Suite_test
    (* app-server/tests/suite/** integration test, mock-server
       driven, assertions in code not snapshot files *)
    | Unit_test_module
    (* src/**/*_tests.rs *)

  type crate_row = {
    crate_name : string;
    insta_snapshots : int;
    suite_test_files : int;
    unit_test_modules : int;
  }

  (* find counts at 52baeae: *.snap / tests/**/*.rs / src/*_tests.rs *)
  let crate_rows =
    [
      { crate_name = "app-server"; insta_snapshots = 5;
        suite_test_files = 278; unit_test_modules = 57 };
      { crate_name = "app-server-protocol"; insta_snapshots = 0;
        suite_test_files = 21; unit_test_modules = 20 };
      { crate_name = "app-server-transport"; insta_snapshots = 0;
        suite_test_files = 15; unit_test_modules = 14 };
      { crate_name = "codex-mcp"; insta_snapshots = 1;
        suite_test_files = 25; unit_test_modules = 25 };
      { crate_name = "app-server-daemon"; insta_snapshots = 0;
        suite_test_files = 12; unit_test_modules = 12 };
      { crate_name = "app-server-client"; insta_snapshots = 0;
        suite_test_files = 17; unit_test_modules = 16 };
      { crate_name = "app-server-test-client"; insta_snapshots = 0;
        suite_test_files = 2; unit_test_modules = 2 };
      { crate_name = "feedback"; insta_snapshots = 0;
        suite_test_files = 8; unit_test_modules = 8 };
    ]

  let total_insta_snapshots =
    List.fold_left (fun acc r -> acc + r.insta_snapshots) 0 crate_rows

  type snapshot_row = {
    path : string;
    source : string;
    expression_kind : string;
    contract_class : string;
    (* CONTRACT.md section 7 golden class *)
  }

  (* The complete insta inventory of the appserver crates (6). *)
  let snapshots =
    [
      {
        path =
          "app-server/tests/suite/v2/snapshots/\
           all__suite__v2__guardian_v2__v3_sync__\
           recorded_v3_review_request_history.snap";
        source = "app-server/tests/suite/v2/guardian_v3_sync_tests.rs";
        expression_kind =
          "context_snapshot::format_context_snapshot, \
           rewrite_known_segments, hash-redacted history";
        contract_class = "c provider local mock replay";
      };
      {
        path =
          "app-server/tests/suite/v2/snapshots/\
           all__suite__v2__thread_resume__account_tests__\
           thread_resume_account_mismatch.snap";
        source = "app-server/tests/suite/v2/thread_resume_account_tests.rs";
        expression_kind =
          "serde_json::to_string_pretty(error): -32600 account/\
           workspace mismatch wording";
        contract_class = "a CLI/RPC output";
      };
      {
        path =
          "app-server/tests/suite/v2/snapshots/\
           all__suite__v2__thread_resume__\
           model_written_goal_as_untrusted_tool_output.snap";
        source = "app-server/tests/suite/v2/thread_resume.rs";
        expression_kind =
          "serde_json::to_string_pretty(wire_item): goal objective \
           as function_call_output, namespace agent";
        contract_class = "c provider local mock replay";
      };
      {
        path =
          "app-server/tests/suite/v2/snapshots/\
           all__suite__v2__thread_sample__\
           sample_compacted_parent_with_pending_tool_call.snap";
        source = "app-server/tests/suite/v2/thread_sample.rs";
        expression_kind = "context_snapshot, compacted parent";
        contract_class = "c provider local mock replay";
      };
      {
        path =
          "app-server/tests/suite/v2/snapshots/\
           all__suite__v2__thread_sample__\
           sample_inherits_parent_context.snap";
        source = "app-server/tests/suite/v2/thread_sample.rs";
        expression_kind =
          "format_request_history_snapshot, include_request_\
           settings, <PROMPT_CACHE_KEY n> redaction";
        contract_class = "c provider local mock replay";
      };
      {
        path =
          "codex-mcp/src/snapshots/\
           codex_mcp__connection_manager__tests__\
           mcp_init_error_display_quotes_server_names.snap";
        source = "codex-mcp/src/connection_manager_tests.rs";
        expression_kind =
          "displays.join: startup timeout + GitHub OAuth hint, \
           quoted server name (Mcp_connect messages)";
        contract_class = "a CLI/RPC output";
      };
    ]

  (* Insta file semantics: header between --- fences carries
     source: and expression:; body is the rendered value;
     redactions (<PROMPT_CACHE_KEY 1>, [hash=...]) are part of
     the golden, not post-processing.  Update rule per CONTRACT
     section 7: goldens change only on upstream evidence, never
     to make a local run pass. *)
  let insta_header_fields = [ "source"; "expression" ]
  let update_rule =
    "goldens update only on upstream evidence (CONTRACT s7); \
     version-skew diffs registered xfail/known-diff, never \
     rolled back to the older oracle binary"

  (* Committed schema documents: 335 stable JSON documents under
     app-server-protocol/schema/json (Codex_appserver_daemon_transport_wiring.Schema_ref owns
     the path table), plus stable/experimental precomputed
     archives.  These are the appserver crate's largest golden
     surface and are generated, not hand-edited. *)
  let committed_stable_schema_documents = 335

  let precomputed_archives =
    [
      "schema/precomputed/app-server-exports-stable.json.zst";
      "schema/precomputed/app-server-exports-experimental.json.zst";
    ]

  (* Suite layout: app-server/tests/all.rs + common/ harness
     (test_app_server.rs) + suite/{auth,conversation_summary,
     fuzzy_file_search,logging,strict_config}.rs + suite/v2/**
     per-method files.  Registration: a v2 suite file maps to
     the method family of the same name in Codex_methods; the
     harness drives a real spawned server, so suite goldens are
     post-transcription verification, not transcription input. *)
  let suite_top_level =
    [ "auth"; "conversation_summary"; "fuzzy_file_search"; "logging";
      "strict_config" ]

  let registration_complete =
    total_insta_snapshots = List.length snapshots
    && committed_stable_schema_documents = 335
end

(* ================================================================= *)
(* Root_pipeline: root-engine pipeline, app-server side deepened.    *)
(* occx lib/codex_engine.ml owns the integrator stage lists         *)
(* (appserver_pipeline, response_pipeline, feedback_pipeline,       *)
(* body10_pipeline); this module is the app-server-side expansion:   *)
(* every stage with its owner module here, its failure exit, and     *)
(* the pairwise ordering constraints the live body must preserve.    *)
(* ================================================================= *)

module Root_pipeline = struct
  type stage = {
    name : string;
    owner : string;
    (* occx module that owns the semantics *)
    failure_exit : string;
    (* observable exit when this stage fails; "none" = cannot fail *)
  }

  let stages =
    [
      { name = "arg0_dispatch"; owner = "Root_entry";
        failure_exit = "helper stage takes over process" };
      { name = "cli_parse"; owner = "Root_entry";
        failure_exit = "clap error, stderr, exit 2" };
      { name = "server_override_validation"; owner = "Root_entry";
        failure_exit = "anyhow bail, exit 1" };
      { name = "config_resolution"; owner = "Codex_appserver_daemon_transport_wiring.Host_root";
        failure_exit = "config error fatal; warnings to stderr" };
      { name = "transport_select"; owner = "Codex_transport";
        failure_exit = "invalid listen URL error string" };
      { name = "transport_open"; owner = "Stdio_effects/Codex_appserver_daemon_transport_wiring";
        failure_exit = "bind/connect error; unix socket guards" };
      { name = "mcp_manager_new"; owner = "Mcp_connect";
        failure_exit = "required server failure blocks gate" };
      { name = "initialize_gate"; owner = "Stdio_effects";
        failure_exit = "-32600 already/not-initialized wording" };
      { name = "reject_removed_permission_profile";
        owner = "Codex_engine.appserver_pipeline";
        failure_exit = "rejection precedes typed deserialize" };
      { name = "typed_params_deserialize"; owner = "Codex_params";
        failure_exit = "-32600 malformed params" };
      { name = "experimental_method_gate"; owner = "Codex_methods";
        failure_exit = "experimentalApi required wording" };
      { name = "inspect_params_fields"; owner = "Codex_params";
        failure_exit = "field-level -32602/-32600 in decl order" };
      { name = "admission_and_serialization";
        owner = "Codex_appserver_daemon_transport_wiring.Session_live";
        failure_exit = "queue/discard-closed; overload -32001" };
      { name = "dispatch_handler"; owner = "Codex_processors";
        failure_exit = "handler error envelope, codes -3260x" };
      { name = "core_op_submission"; owner = "Mock_turn";
        failure_exit = "turn stays inProgress without core hook" };
      { name = "event_fanout_bespoke"; owner = "Codex_appserver_stdio_turn_mcp_execution.Turn_round";
        failure_exit = "late terminal preserved, never clears" };
      { name = "typed_response_encode"; owner = "Codex_responses";
        failure_exit = "serialize failure -> -32603 replacement" };
      { name = "outgoing_reserve_route";
        owner = "Codex_appserver_stdio_turn_mcp_execution.Backpressure";
        failure_exit = "reserved slots; slow connection dropped" };
      { name = "transport_write"; owner = "Stdio_effects";
        failure_exit = "notification serialize failure dropped" };
      { name = "feedback_archive"; owner = "Feedback_fx";
        failure_exit = "save fatal / upload nonfatal prepare" };
      { name = "graceful_drain"; owner = "Stdio_effects";
        failure_exit = "45s watchdog forced exit 1 (stdio)" };
      { name = "forced_exit_zero"; owner = "Root_entry";
        failure_exit = "AppServerExit::Forced -> exit(0) at root" };
    ]

  let stage_names = List.map (fun s -> s.name) stages

  (* Pairwise constraints: (earlier, later, why).  These are the
     cross-module invariants a differential trace checks; each
     row is already encoded in one of the folds above or in
     codex_engine's stage lists. *)
  let constraints =
    [
      ("arg0_dispatch", "cli_parse",
       "sandbox helper stage before any CLI work");
      ("cli_parse", "server_override_validation",
       "validate_server_overrides needs parsed AppServerCommand");
      ("server_override_validation", "config_resolution",
       "startup-config mode threads validation result through");
      ("config_resolution", "mcp_manager_new",
       "mcp_servers come from resolved config");
      ("transport_open", "initialize_gate",
       "no initialize before transport accepts");
      ("initialize_gate", "dispatch_handler",
       "un-initialized connections cannot dispatch");
      ("reject_removed_permission_profile",
       "typed_params_deserialize",
       "engine appserver_pipeline order");
      ("typed_params_deserialize", "experimental_method_gate",
       "malformed params -32600 before experimental gate");
      ("experimental_method_gate", "inspect_params_fields",
       "method gate beats params inspection");
      ("inspect_params_fields", "dispatch_handler",
       "field inspection on normalized typed value");
      ("admission_and_serialization", "dispatch_handler",
       "turn admission pause/drain precedes handler");
      ("dispatch_handler", "core_op_submission",
       "turn/start validation before Op submission");
      ("core_op_submission", "event_fanout_bespoke",
       "notifications only after submission");
      ("event_fanout_bespoke", "typed_response_encode",
       "bespoke mapping before wire encode");
      ("typed_response_encode", "outgoing_reserve_route",
       "reserve-first checked response");
      ("outgoing_reserve_route", "transport_write",
       "audience/experimental/opt-out select before write");
      ("feedback_archive", "graceful_drain",
       "permit held through publication, drain after");
      ("graceful_drain", "forced_exit_zero",
       "watchdog/host forced exit is the last resort");
    ]

  let constraints_satisfied_by_stage_order =
    List.for_all
      (fun (a, b, _why) -> before a b stage_names)
      constraints

  (* Engine pipelines this expansion refines, by name, so the
     integrator can diff stage lists mechanically. *)
  let refines_engine_pipelines =
    [
      "appserver_pipeline";
      "response_pipeline";
      "feedback_pipeline";
      "body10_pipeline (Appserver_exec_body stage)";
    ]

  (* Remaining live-effect long tail after round 11, app-server
     side: actual interpreter bodies behind every fold here
     (threads, sockets, child processes, rmcp dial, feedback
     POST, daemon spawn), thread_processor start/resume/fork/
     list inner bodies, daemon install/update machinery,
     remote-control transport runtime, in-process embedder body,
     cloud backend, generated TS/Python schema bodies.  All are
     post-transcription debugging-phase work under the hard
     rule; their ordering is now fully registered above. *)
  let remaining_long_tail =
    [
      "live interpreter bodies behind Stdio_effects/Mock_turn/\
       Mcp_connect/Feedback_fx folds";
      "thread_processor start/resume/fork/list inner bodies";
      "daemon install/update machinery bodies";
      "remote-control transport runtime";
      "in-process embedder body";
      "cloud backend (app-server-client cloud.rs)";
      "generated TS/Python schema type bodies";
      "suite/insta golden execution (registration only here)";
    ]
end

(* Cross-flow sanity values (compile-time shape only; not run
   as tests this round). *)
let round11_registration_ok =
  Crate_goldens.registration_complete
  && Root_pipeline.constraints_satisfied_by_stage_order
  && Root_entry.wiring_delta_count > 0
  && Stdio_effects.canonical_trace_ok "occx"
  && Mock_turn.canonical_trace_ok ~thread_id:"t1" ~turn_id:"turn1"
       ~prompt:"hi"
  && Feedback_fx.save_trace_ok true
  && Feedback_fx.save_trace_ok false
