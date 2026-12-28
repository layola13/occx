(* Semantic round 15 (T8 appserver): live execution backend bodies
   deepened as executable pure folds / decision functions, bin/main
   root-wiring audit refreshed at e3f4dd17, crate goldens re-measured,
   precision corners pinned.  Nothing here spawns a process or thread,
   opens a socket, dials MCP, posts feedback, or runs a login/dialogue
   flow (12h hard rule to 2026-12-24 07:36 CST); the live runtime
   behind every fold stays deferred past the hard rule.  Credential-
   shaped constants are not transcribed (shapes/names only).

   Upstream (openai/codex 52baeae):
   - Stdio_live    app-server-transport/src/transport/{mod,stdio}.rs
                   (252+~610) + app-server/src/error_code.rs +
                   image_url.rs
   - Initialize_live request_processors/initialize_processor.rs (240)
   - Mock_turn     request_processors/turn_processor.rs (1910):
                   validation order, input limit, toolOutput, review
                   target, submission mapping; occx mock_core_hook
                   (codex_server.ml) delta vs the real core submission
   - Mcp_connect   request_processors/mcp_processor.rs (957): oauth
                   login guard order (enterprise vs legacy), status
                   page/assembly, resource-read meta guards, tool-call
                   meta, operation-error mapping, spawn guard
   - Feedback_body request_processors/feedback_processor.rs (1118) +
                   feedback_processor/model_request_share.rs (263) +
                   feedback crate constants (filenames, byte cap)
   - Root_wiring cli/src/main.rs AppServerCommand (578..760) + arm
                   (1385..) vs occx/bin/main.ml run_app_server at
                   e3f4dd17 (read-only audit; bin/main not edited)
   - Crate_goldens per-crate rs/snap/tokio-test counts measured
                   locally at 52baeae this round
   - Precision   constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_appserver_turn_metadata_mcp_remote_semantics.sha256_hex (ococ Provider_bedrock SHA-256 shape,
   carried in round 10) for the feedback prompt hash;
   Codex_thread_store.preview_of_input/core_text (ococ session
   preview shape) for the mock hook; Codex_server.entry_options /
   default_entry_options field names for the root-wiring audit;
   Codex_transport constants referenced, not duplicated.  ococ has
   no app-server stdio transport, turn/feedback/MCP processors or
   insta suite, so those bodies are new writes over the reused
   wire/error/hash shapes. *)

module J = Codex_json
module R = Codex_rpc

(* ---- shared string helpers (pure) -------------------------------- *)

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n'
                   || s.[!i] = '\r') do incr i done;
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n'
                     || s.[!j] = '\r') do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let split_whitespace s =
  (* Rust str::split_whitespace: Unicode whitespace; ASCII subset
     here, which is exact for the prompt-hash inputs that matter
     (developer prompt text) up to exotic spaces -- pinned in
     Precision. *)
  let n = String.length s in
  let rec go i acc cur =
    if i >= n then List.rev (if cur = "" then acc else cur :: acc)
    else
      let c = s.[i] in
      if c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\012'
      then go (i + 1) (if cur = "" then acc else cur :: acc) ""
      else go (i + 1) acc (cur ^ String.make 1 c)
  in
  go 0 [] ""

(* Rust chars().count(): Unicode scalar values.  Count UTF-8 lead
   bytes (continuation bytes are 10xxxxxx). *)
let utf8_char_count s =
  let n = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr n)
    s;
  !n

let dedup_preserving xs =
  let seen = ref [] in
  List.filter
    (fun x -> if List.mem x !seen then false
              else (seen := x :: !seen; true))
    xs

(* ================================================================= *)
(* Stdio_live: transport/mod.rs + transport/stdio.rs                 *)
(* ================================================================= *)

module Stdio_live = struct
  let channel_capacity = 128 (* CHANNEL_CAPACITY *)
  let default_listen_url = "stdio://"
  let file_response_buffer_size = 64 * 1024
  let shutdown_deadline_secs = 45
  let rpc_drain_secs = 30 (* comment in start_shutdown_watchdog *)
  let stdin_channel_buffer = 1
  let stdout_channel_buffer = 1
  let signal_thread_name = "app-server-signal"
  let stdin_thread_name = "app-server-stdin"
  let stdout_thread_name = "app-server-stdout"
  let shutdown_thread_name = "app-server-shutdown"
  let control_socket_dir_name = "app-server-control"
  let control_socket_file_name = "app-server-control.sock"
  let startup_lock_file_name = "app-server-startup.lock"
  let daemon_recovery_file_name = "loaded-threads.json"

  type transport =
    | Stdio
    | Unix_socket of string option (* None = default control path *)
    | Web_socket of string (* IP:PORT, unparsed here *)
    | Off

  type parse_error =
    | Unsupported_listen_url of string
    | Invalid_unix_socket_path of string * string
    | Invalid_websocket_listen_url of string

  let parse_error_message = function
    | Unsupported_listen_url url ->
        Printf.sprintf
          "unsupported --listen URL `%s`; expected `stdio://`, \
           `unix://`, `unix://PATH`, `ws://IP:PORT`, or `off`"
          url
    | Invalid_unix_socket_path (url, message) ->
        Printf.sprintf
          "invalid unix socket --listen URL `%s`; failed to resolve \
           socket path: %s"
          url message
    | Invalid_websocket_listen_url url ->
        Printf.sprintf
          "invalid websocket --listen URL `%s`; expected \
           `ws://IP:PORT`"
          url

  (* from_listen_url order: exact stdio, unix:// prefix, exact off,
     ws:// prefix, else unsupported.  Note "stdio://x" and "off/"
     fall through to unsupported; ws addr must parse as SocketAddr
     (IP literal + port -- hostnames rejected). *)
  let is_socket_addr s =
    match String.rindex_opt s ':' with
    | None -> false
    | Some i ->
        let host = String.sub s 0 i in
        let port = String.sub s (i + 1) (String.length s - i - 1) in
        let port_ok =
          port <> ""
          && (try
                let p = int_of_string port in
                p >= 0 && p <= 65535
              with _ -> false)
        in
        let host_ok =
          if starts_with "[" host then
            String.length host > 2
            && host.[String.length host - 1] = ']'
          else
            (* dotted IPv4 quad *)
            match String.split_on_char '.' host with
            | [ a; b; c; d ] ->
                List.for_all
                  (fun o ->
                    o <> ""
                    && (try
                          let v = int_of_string o in
                          v >= 0 && v <= 255
                        with _ -> false))
                  [ a; b; c; d ]
            | _ -> false
        in
        host_ok && port_ok

  let from_listen_url url =
    if url = default_listen_url then Ok Stdio
    else if starts_with "unix://" url then
      let raw = String.sub url 7 (String.length url - 7) in
      Ok (Unix_socket (if raw = "" then None else Some raw))
    else if url = "off" then Ok Off
    else if starts_with "ws://" url then
      let addr = String.sub url 5 (String.length url - 5) in
      if is_socket_addr addr then Ok (Web_socket addr)
      else Error (Invalid_websocket_listen_url url)
    else Error (Unsupported_listen_url url)

  (* ConnectionId: AtomicU64 from 0, fetch_add Relaxed. *)
  type connection_counter = { mutable next : int }
  let new_counter () = { next = 0 }
  let next_connection_id c =
    let id = c.next in
    c.next <- id + 1;
    id

  type origin = Stdio_origin | In_process | Web_socket_origin
              | Remote_control

  (* parse_incoming_message: serde_json::from_str, error logged
     ("Failed to deserialize JSONRPCMessage: {err}") and line dropped
     (None -> reader continues, connection stays open). *)
  let parse_incoming_message line =
    match J.parse_preserving_duplicates line with
    | Error _ -> None
    | Ok json -> R.message_of_json json

  (* enqueue_incoming_message decision table.  try_send on the
     transport-event channel (capacity 128):
     - Ok -> true
     - Closed -> false (reader breaks)
     - Full + Request -> overload error to writer queue:
         writer Ok -> true; writer Closed -> false;
         writer Full -> warn "dropping overload response ..." -> true
     - Full + non-Request (notification/response/error) -> await
       send (backpressure, never dropped); result is is_ok. *)
  type queue_state = Queue_ok | Queue_closed | Queue_full
  type enqueue_outcome =
    | Enqueued
    | Reader_breaks
    | Overload_sent
    | Overload_dropped_writer_full
    | Awaited_send of bool

  let enqueue_decision ~event_queue ~writer_queue message =
    match event_queue with
    | Queue_ok -> Enqueued
    | Queue_closed -> Reader_breaks
    | Queue_full -> (
        match message with
        | R.Request _ -> (
            match writer_queue with
            | Queue_ok -> Overload_sent
            | Queue_closed -> Reader_breaks
            | Queue_full -> Overload_dropped_writer_full)
        | R.Notification _ | R.Response _ | R.Error_message _ ->
            Awaited_send true)

  let overload_error_json id =
    R.message_to_json
      (R.Error_message { id; error = R.overloaded_error () })

  (* serialize_outgoing_message: on serialize failure only a Response
     is recovered, as an internal error "failed to serialize
     response: {err}" with the same id; every other variant is
     dropped (None -> writer continues). *)
  type outgoing_kind = Out_response | Out_error | Out_notification
                     | Out_request
  let serialize_failure_outcome kind id err =
    match kind with
    | Out_response ->
        Some
          (R.Error_message
             { id;
               error =
                 R.internal_error
                   ("failed to serialize response: " ^ err) })
    | Out_error | Out_notification | Out_request -> None

  (* StdoutMessage::new: FsReadFileBytes responses bypass the line
     path (streaming base64 straight into the 64KiB BufWriter, then
     "\n" + flush); all other messages serialize to one line +
     '\n' and are written via get_mut().write_all without an extra
     copy or flush (previous frame already flushed).  Serialize
     failure (None) -> writer skips the message, keeps going. *)
  type stdout_message =
    | Line of string
    | File_read of R.request_id
    | Skipped_serialize_failure

  let stdout_message_of ~is_fs_read_file_bytes message =
    match message with
    | R.Response { id; _ } when is_fs_read_file_bytes ->
        File_read id
    | _ ->
        Line (J.to_string (R.message_to_json message) ^ "\n")

  (* stdio_initialize_client_name: only a Request with method exactly
     "initialize" whose params deserialize as InitializeParams;
     extracts client_info.name.  Sent once (oneshot take) -- the
     first matching initialize wins, later ones are ignored even if
     the first failed to parse (tx stays Some until a name is
     extracted: parse failure does not consume it). *)
  let initialize_client_name message =
    match message with
    | R.Request { method_ = "initialize"; params = Some params; _ } ->
        (match J.find "clientInfo" params with
         | Some info -> J.string_field "name" info
         | None -> None)
    | _ -> None

  type reader_state = {
    mutable client_name_sent : string option;
    mutable closed : bool;
    mutable watchdog_armed : bool;
  }

  let new_reader_state () =
    { client_name_sent = None; closed = false; watchdog_armed = false }

  type reader_effect =
    | Send_client_name of string
    | Enqueue of R.message
    | Drop_unparseable_line
    | Log_stdin_error_and_break of string
    | Arm_watchdog
    | Send_connection_closed
    | Log_stdin_eof

  (* read_messages loop as a fold.  EOF (stdin channel closed) and
     stdin read error both exit the loop; watchdog armed only on
     unix && install_shutdown_signal_handler, after the loop, before
     ConnectionClosed.  Enqueue returning false breaks without
     consuming further lines. *)
  let reader_step ~unix ~install_handler state event =
    match event with
    | `Line line -> (
        match parse_incoming_message line with
        | None -> [ Drop_unparseable_line ]
        | Some message ->
            let name_effects =
              match (state.client_name_sent, initialize_client_name message)
              with
              | None, Some name ->
                  state.client_name_sent <- Some name;
                  [ Send_client_name name ]
              | _ -> []
            in
            name_effects @ [ Enqueue message ])
    | `Stdin_error err ->
        state.closed <- true;
        [ Log_stdin_error_and_break err ]
        @ (if unix && install_handler then [ Arm_watchdog ] else [])
        @ [ Send_connection_closed; Log_stdin_eof ]
    | `Eof ->
        state.closed <- true;
        (if unix && install_handler then [ Arm_watchdog ] else [])
        @ [ Send_connection_closed; Log_stdin_eof ]

  (* start_shutdown_watchdog: Once -- first caller (EOF or SIGTERM)
     arms the 45s deadline; later calls are no-ops.  Spawn failure
     exits(1) immediately; expiry exits(1) without logging. *)
  type watchdog = { mutable armed : bool }
  let new_watchdog () = { armed = false }
  let arm_watchdog w =
    if w.armed then `Already_armed
    else (w.armed <- true; `Armed_deadline_secs shutdown_deadline_secs)

  (* Outer select: SIGTERM branch cancels both forwarding futures
     (dropping queues) then sends ConnectionClosed; the join branch
     completes only when BOTH reader and writer finish.  Writer
     exits when writer_rx closes; each queued message waits for its
     write-complete oneshot before write_complete_tx fires, so
     ordering is strictly FIFO with one frame in flight to the
     stdout thread (buffer 1). *)
  type shutdown_race = Sigterm_first | Both_finished
  let shutdown_effects = function
    | Sigterm_first ->
        [ "log: SIGTERM received; closing stdio connection (45s \
           shutdown deadline)";
          "drop read_messages future"; "drop write_messages future";
          "send ConnectionClosed" ]
    | Both_finished -> [ "join complete; task ends" ]

  let start_sequence =
    [ "create shutdown CancellationToken";
      "unix+install: register SIGTERM (signal-hook) BEFORE accepting \
       requests; spawn app-server-signal thread";
      "connection_id = next_connection_id()";
      "writer channel capacity 128";
      "send ConnectionOpened{Stdio, auth=None, disconnect=None}; \
       failure -> BrokenPipe \"processor unavailable\"";
      "spawn app-server-stdin thread (lines -> channel buffer 1; \
       blocking_send error breaks; never joined)";
      "spawn app-server-stdout thread (BufWriter 64KiB; write error \
       discards buffered tail via into_parts, logs, breaks)";
      "spawn task: select(SIGTERM, join(reader, writer))" ]

  let processor_unavailable_error = "processor unavailable"
end

(* ================================================================= *)
(* Initialize_live: initialize_processor.rs                           *)
(* ================================================================= *)

module Initialize_live = struct
  let non_originating_client_names =
    [ "codex_app_server_daemon"; "codex-backend" ]

  (* HeaderValue::from_str validity (visible ASCII + obs-text,
     no CTL/CR/LF): the only clientInfo validation before commit. *)
  let valid_header_value s =
    let ok = ref true in
    String.iter
      (fun c ->
        let code = Char.code c in
        if (code < 0x20 && c <> '\t') || code = 0x7f then ok := false)
      s;
    !ok

  type params = {
    name : string;
    version : string;
    experimental_api : bool;
    request_attestation : bool;
    required_human_approval : bool;
    explicit_gateway_oauth : bool;
    opt_out_notification_methods : string list;
    origin : Stdio_live.origin;
    device_supported : bool;
    already_initialized : bool;
  }

  type decision = {
    user_verification_enabled : bool;
    mutates_global_identity : bool;
    opt_out_notification_methods : string list;
    user_agent_suffix : string;
    effects : string list;
  }

  (* Guard/effect order, verbatim: Already-initialized check first
     (before any validation), header validation before commit,
     user-verification gate (experimental && (InProcess+codex-tui |
     Stdio+Codex Desktop) && device_supported, spawn_blocking
     failure -> false), mobile opt-out insertion, session.initialize
     (second Already-initialized race), human-approval enable,
     user-verification enable, gateway-login OnceLock, originator,
     analytics, residency, UA suffix, windows desktop registration,
     response last. *)
  let decide p =
    if p.already_initialized then
      Error (R.invalid_request "Already initialized")
    else if not (valid_header_value p.name) then
      Error
        (R.invalid_request
           (Printf.sprintf
              "Invalid clientInfo.name: '%s'. Must be a valid HTTP \
               header value."
              p.name))
    else
      let user_verification_enabled =
        p.experimental_api
        && ((p.origin = Stdio_live.In_process && p.name = "codex-tui")
            || (p.origin = Stdio_live.Stdio_origin
                && p.name = "Codex Desktop"))
        && p.device_supported
      in
      let mutates_global_identity =
        not (List.mem p.name non_originating_client_names)
      in
      let opt_out =
        if p.origin = Stdio_live.Remote_control
           && (p.name = "ChatGPT" || starts_with "ChatGPT " p.name)
        then
          dedup_preserving
            (p.opt_out_notification_methods
             @ [ "mcpServer/startupStatus/updated" ])
        else p.opt_out_notification_methods
      in
      let effects =
        [ "build DeliveryPolicy{experimental, opt_out}" ]
        @ (if user_verification_enabled then
             [ "inject extensions[elicitation].userVerification={} \
                (non-object settings replaced with {})" ]
           else [])
        @ [ "session.initialize (race -> Already initialized)" ]
        @ (if p.experimental_api && p.required_human_approval then
             [ "outgoing.enable_human_approval_connection" ]
           else [])
        @ (if user_verification_enabled then
             [ "outgoing.enable_user_verification_connection" ]
           else [])
        @ (if p.explicit_gateway_oauth || mutates_global_identity then
             [ "gateway_login OnceLock: first originating client \
                allow_automatic_login unless explicit; explicit \
                opt-in sticky require_explicit_login" ]
           else [])
        @ (if mutates_global_identity then
             [ "set_default_originator(name); InvalidHeaderValue / \
                AlreadyInitialized only warn" ]
           else [])
        @ [ "analytics.track_initialize";
            "set_default_client_residency_requirement" ]
        @ (if mutates_global_identity then
             [ "USER_AGENT_SUFFIX = \"name; version\"" ]
           else [])
        @ [ "response {userAgent, codexHome, platformFamily, \
             platformOs} via send_response" ]
      in
      Ok
        { user_verification_enabled;
          mutates_global_identity;
          opt_out_notification_methods = opt_out;
          user_agent_suffix = p.name ^ "; " ^ p.version;
          effects }

  let response_json ~user_agent ~codex_home ~platform_family
      ~platform_os =
    J.Object
      [ ("userAgent", J.String user_agent);
        ("codexHome", J.String codex_home);
        ("platformFamily", J.String platform_family);
        ("platformOs", J.String platform_os) ]
end

(* ================================================================= *)
(* Mock_turn: turn_processor.rs validation/submission + mock delta    *)
(* ================================================================= *)

module Mock_turn = struct
  let max_user_input_text_chars = 1 lsl 20 (* 1,048,576 *)
  let remote_image_url_error =
    "remote image URLs are not supported; use an inline data URL \
     instead"

  (* is_remote_image_url: scheme before first ':' eq-ignore-case
     http/https.  "http:foo" counts; "data:..." and scheme-less
     strings do not; a ':' later in a path still splits first. *)
  let is_remote_image_url url =
    match String.index_opt url ':' with
    | None -> false
    | Some i ->
        let scheme =
          String.lowercase_ascii (String.sub url 0 i)
        in
        scheme = "http" || scheme = "https"

  (* V2UserInput::text_char_count summed over items; only text
     items contribute (image/mention/skill contribute 0). *)
  type input_item =
    | Text of string
    | Image_inline of string (* url *)
    | Image_other
    | Mention of string
    | Skill of string

  let text_char_count = function
    | Text s -> utf8_char_count s
    | Image_inline _ | Image_other | Mention _ | Skill _ -> 0

  let validate_image_urls items =
    if
      List.exists
        (function
          | Image_inline url -> is_remote_image_url url | _ -> false)
        items
    then Error (R.invalid_request remote_image_url_error)
    else Ok ()

  let input_too_large_error actual_chars =
    { (R.invalid_params
         (Printf.sprintf
            "Input exceeds the maximum length of %d characters."
            max_user_input_text_chars))
      with
      R.data =
        Some
          (J.Object
             [ ("input_error_code", J.String R.input_too_large_error_code);
               ("max_chars", J.int max_user_input_text_chars);
               ("actual_chars", J.int actual_chars) ]) }

  let validate_input_limit items =
    let actual =
      List.fold_left (fun acc i -> acc + text_char_count i) 0 items
    in
    if actual > max_user_input_text_chars then
      Error (input_too_large_error actual)
    else Ok actual

  (* parse_injected_items: decode ALL items first (first decode
     error wins, "items[{index}] is not a valid response item:
     {err}"), then image-url validation per item in order. *)
  let injected_item_error index err =
    R.invalid_request
      (Printf.sprintf "items[%d] is not a valid response item: %s"
         index err)

  type tool_output = {
    name : string;
    kind_is_prompt : bool; (* delegation | automation *)
    output_is_text : bool;
    output_text_chars : int;
    retain : bool;
    has_kind : bool;
  }

  (* turn_start_inner guard order after load_thread +
     ensure_direct_input_allowed + provider-requirements check:
     toolOutput combination, name, kind/output shape, THEN the
     char limit (input + toolOutput text/content-item text), then
     additional-context validation, client-info, environment
     resolution, settings build, submission.  Note turn_start()
     validates image URLs BEFORE load_thread. *)
  let validate_tool_output ~input_nonempty = function
    | None -> Ok ()
    | Some t ->
        if input_nonempty then
          Error
            (R.invalid_request
               "`toolOutput` cannot be combined with nonempty `input`")
        else if t.name = "" then
          Error
            (R.invalid_request "`toolOutput.name` must not be empty")
        else if t.kind_is_prompt && not t.output_is_text then
          Error
            (R.invalid_request
               "`toolOutput.output` must be a string when \
                `toolOutput.kind` is `delegation` or `automation`")
        else Ok ()

  let actual_chars items tool_output =
    List.fold_left (fun acc i -> acc + text_char_count i) 0 items
    + (match tool_output with
       | None -> 0
       | Some t -> t.output_text_chars)

  (* Annotated iff retain || kind.is_some(); else plain
     ResponseItem::FunctionCallOutput{id=None, call_id=None,
     success=None}. *)
  let tool_output_item_kind = function
    | Some t when t.retain || t.has_kind -> `Annotated
    | Some _ -> `Plain
    | None -> `User_input

  let load_thread_errors =
    [ ("invalid thread id: {err}", "ThreadId::from_string");
      ("thread not found: {thread_id}", "get_thread failure, any \
                                          cause collapsed") ]

  type submission =
    | Accepted
    | Started of string * string (* turn_id, root_turn_id *)
    | Steered of string * string
    | Not_submitted_draining
    | Not_submitted_other of string

  (* Submission mapping: Accepted is an internal error on this
     path; Started/Steered both succeed (started flag only gates
     the memories startup task, with turn_has_input + environments
     configured); draining -> server_draining_error (-32600 +
     data.reason=serverShuttingDown), other -> internal. *)
  let submission_outcome = function
    | Accepted ->
        Error
          (R.internal_error
             "user input unexpectedly returned agent acceptance")
    | Started (turn_id, root) -> Ok (turn_id, root, true)
    | Steered (turn_id, root) -> Ok (turn_id, root, false)
    | Not_submitted_draining -> Error (R.server_draining_error ())
    | Not_submitted_other reason ->
        Error
          (R.internal_error
             ("failed to submit turn input: " ^ reason))

  (* TurnStartResponse turn shape: items=[], itemsView=notLoaded,
     error/status inProgress, timestamps/duration null,
     clientTurnId null, rootTurnId always Some. *)
  let turn_start_response_json turn_id root_turn_id =
    J.Object
      [ ( "turn",
          J.Object
            [ ("id", J.String turn_id);
              ("clientTurnId", J.Null);
              ("rootTurnId", J.String root_turn_id);
              ("items", J.Array []);
              ("itemsView", J.String "notLoaded");
              ("error", J.Null);
              ("status", J.String "inProgress");
              ("startedAt", J.Null);
              ("completedAt", J.Null);
              ("durationMs", J.Null) ]) ]

  (* review_request_from_target: trim-then-empty checks with
     verbatim wordings; commit title trimmed, empty -> None. *)
  type review_target =
    | Uncommitted_changes
    | Base_branch of string
    | Commit of string * string option
    | Custom of string

  let validate_review_target = function
    | Uncommitted_changes -> Ok Uncommitted_changes
    | Base_branch branch ->
        let branch = trim branch in
        if branch = "" then
          Error (R.invalid_request "branch must not be empty")
        else Ok (Base_branch branch)
    | Commit (sha, title) ->
        let sha = trim sha in
        if sha = "" then
          Error (R.invalid_request "sha must not be empty")
        else
          let title =
            match title with
            | None -> None
            | Some t ->
                let t = trim t in
                if t = "" then None else Some t
          in
          Ok (Commit (sha, title))
    | Custom instructions ->
        let instructions = trim instructions in
        if instructions = "" then
          Error (R.invalid_request "instructions must not be empty")
        else Ok (Custom instructions)

  (* normalize_collaboration_mode: fill developer_instructions from
     the builtin preset for the mode only when None and the preset
     text is Some non-empty; Some("") is left alone. *)
  let normalize_collaboration ~current ~preset =
    match (current, preset) with
    | None, Some text when text <> "" -> Some text
    | _ -> current

  (* Inferred workspace kind gate: only codex-tui + a client user
     message id; "project"/"projectless" from staged-or-assigned
     project id, any DB error -> None (not an error). *)
  let inferred_workspace_kind ~client_name ~has_client_message_id
      ~assigned =
    if client_name = Some "codex-tui" && has_client_message_id then
      match assigned with
      | Some true -> Some "project"
      | Some false -> Some "projectless"
      | None -> None
    else None

  (* occx mock hook semantics (codex_server.mock_core_hook): echoes
     preview_of_input (first text item, else "") with "mock: "
     prefix as final_text; no notifications/items/error.  Deltas vs
     upstream turn_start_inner, pinned for the integrator: no
     image-url/limit/toolOutput validation, no steer-vs-start
     distinction (always completes), no root_turn_id, no memories
     task, no record_request_turn_id, preview is first-text-only
     (upstream input is the full content list). *)
  let mock_prefix = "mock: "
  let mock_final_text input_json =
    mock_prefix ^ Codex_thread_store.preview_of_input input_json

  let canonical_trace =
    [ "initialize"; "initialized (notification)";
      "thread/start"; "turn/start";
      "turn/started (notification)";
      "item/started agentMessage"; "item/agentMessage/delta";
      "item/completed agentMessage"; "turn/completed" ]

  let trace_is_subsequence trace canonical =
    let rec go t c =
      match (t, c) with
      | [], _ -> true
      | _, [] -> false
      | x :: xs, y :: ys -> if x = y then go xs ys else go t ys
    in
    go trace canonical
end

(* ================================================================= *)
(* Mcp_connect: mcp_processor.rs                                      *)
(* ================================================================= *)

module Mcp_connect = struct
  let thread_id_meta_key = "threadId"
  let codex_apps_server_name = "codex_apps"

  (* load_thread: parse, get, THEN take the McpRequests read guard,
     then re-check registration/shutdown (idle cleanup may have
     replaced the runtime while waiting) -- both failures collapse
     to the same "thread not found" wording. *)
  let load_thread_decision ~parse_ok ~found ~registration_current
      ~has_shutdown thread_id =
    if not parse_ok then
      Error (R.invalid_request "invalid thread id: {err}")
    else if not found then
      Error
        (R.invalid_request ("thread not found: " ^ thread_id))
    else if (not registration_current) || has_shutdown then
      Error
        (R.invalid_request ("thread not found: " ^ thread_id))
    else Ok ()

  (* status_page: filter to selected, sort_unstable, dedup, cursor
     is a decimal offset (parse failure verbatim), start > total
     error, limit defaults to total and is clamped to >= 1 (limit=0
     behaves as 1), end saturating, next_cursor iff end < total.
     Keys are (name, environment) identities, sorted as such. *)
  type server_key = string * string option

  let compare_key (a_name, a_env) (b_name, b_env) =
    match String.compare a_name b_name with
    | 0 -> (
        match (a_env, b_env) with
        | None, None -> 0
        | None, Some _ -> -1
        | Some _, None -> 1
        | Some x, Some y -> String.compare x y)
    | n -> n

  let status_page keys ~selected ~cursor ~limit =
    let keys =
      List.filter
        (fun k -> match selected with None -> true | Some s -> k = s)
        keys
      |> List.sort compare_key
      |> dedup_preserving
    in
    let total = List.length keys in
    let start =
      match cursor with
      | None -> Ok 0
      | Some c -> (
          try
            let n = int_of_string c in
            if n < 0 then raise (Failure "neg") else Ok n
          with _ ->
            Error (R.invalid_request ("invalid cursor: " ^ c)))
    in
    match start with
    | Error e -> Error e
    | Ok start ->
        if start > total then
          Error
            (R.invalid_request
               (Printf.sprintf
                  "cursor %d exceeds total MCP servers %d" start
                  total))
        else
          let limit =
            match limit with None -> total | Some l -> max 1 l
          in
          let end_ = min total (start + limit) in
          let page =
            keys
            |> List.filteri (fun i _ -> i >= start && i < end_)
          in
          Ok
            ( page,
              if end_ < total then Some (string_of_int end_)
              else None )

  (* mcp_server_status_list branch selection: thread+serverName ->
     single-server snapshot path; environmentId without both ->
     verbatim error (checked before config load); otherwise global
     / thread-latest config + discovery, with page selected BEFORE
     discovery so only page servers connect.  Detail defaults Full. *)
  let status_branch ~has_thread ~server_name ~environment_id =
    match (has_thread, server_name, environment_id) with
    | true, Some _, _ -> `Single_server_snapshot
    | _, _, Some _ ->
        `Error
          (R.invalid_request
             "environmentId requires serverName and threadId")
    | true, None, None -> `Thread_discovery
    | false, _, None -> `Global_discovery

  (* Status assembly defaults: tools/resources/templates default
     empty, auth_status defaults Unsupported, plugin_id only for
     Plugin/SelectedPlugin sources, http_origin only for parseable
     http/https URLs (origin ascii serialization, path dropped),
     http_url present for any streamable-HTTP server.  connector_id
     filter retains tools whose meta connector_id OR connectorId
     matches; tools without meta are dropped. *)
  let http_origin url =
    let scheme_end =
      match String.index_opt url ':' with
      | Some i -> i
      | None -> -1
    in
    if scheme_end < 0 then None
    else
      let scheme =
        String.lowercase_ascii (String.sub url 0 scheme_end)
      in
      if scheme <> "http" && scheme <> "https" then None
      else if not (starts_with "://" (String.sub url scheme_end
                                        (min 3
                                           (String.length url
                                            - scheme_end))))
      then None
      else
        let rest =
          String.sub url (scheme_end + 3)
            (String.length url - scheme_end - 3)
        in
        let authority =
          match String.index_opt rest '/' with
          | Some i -> String.sub rest 0 i
          | None -> rest
        in
        if authority = "" then None
        else Some (scheme ^ "://" ^ authority)

  let tool_matches_connector meta connector_id =
    match meta with
    | None -> false
    | Some m ->
        J.string_field "connector_id" m = Some connector_id
        || J.string_field "connectorId" m = Some connector_id

  (* OAuth login guard order.  Common prefix: resolve config
     (thread vs global), ensure_oauth_storage_enabled, effective
     servers, resolve key, server must exist ("No MCP server named
     '{key}' found." -- key, not raw name).  Enterprise branch
     guards in order below; legacy branch requires streamable HTTP.
     Completion is spawned: notification McpServerOauthLoginCompleted
     {name, threadId, loginId, success, error}; success invalidates
     MCP runtimes only for non-enterprise.  Legacy login_id is a
     fresh UUIDv7; enterprise uses the IdP login id. *)
  type oauth_facts = {
    storage_enabled : bool;
    server_found : bool;
    enterprise : bool;
    has_thread : bool;
    xaa_enabled : bool;
    server_enabled : bool;
    ema_transport_ok : bool;
    client_registration_override : bool;
    scope_ok : bool;
    has_idp : bool;
    has_registration : bool;
    is_streamable_http : bool;
    name : string;
    key : string;
  }

  let oauth_login_guard f =
    if not f.storage_enabled then
      Error (R.invalid_request "{oauth storage error}")
    else if not f.server_found then
      Error
        (R.invalid_request
           (Printf.sprintf "No MCP server named '%s' found." f.key))
    else if f.enterprise then
      if not f.has_thread then
        Error
          (R.invalid_request
             "enterprise MCP login requires a connected thread")
      else if not f.xaa_enabled then
        Error
          (R.invalid_request
             "enterprise MCP authentication requires `[features].use_xaa \
              = true`")
      else if not f.server_enabled then
        Error
          (R.invalid_request
             (Printf.sprintf "MCP server '%s' is disabled." f.name))
      else if not f.ema_transport_ok then
        Error
          (R.invalid_request
             (Printf.sprintf "MCP server '%s' {reason}" f.name))
      else if f.client_registration_override then
        Error
          (R.invalid_request
             "enterprise MCP login uses the configured enterprise \
              client and does not support clientRegistration overrides")
      else if not f.scope_ok then
        Error
          (R.invalid_request
             "enterprise MCP authentication requires a signed-in \
              Codex user and workspace")
      else if not f.has_idp then
        Error
          (R.invalid_request
             (Printf.sprintf
                "MCP server '%s' has no configured enterprise IdP"
                f.name))
      else if not f.has_registration then
        Error
          (R.invalid_request
             (Printf.sprintf
                "MCP server '%s' has no validated enterprise \
                 registration"
                f.name))
      else Ok `Enterprise
    else if not f.is_streamable_http then
      Error
        (R.invalid_request
           "OAuth login is only supported for streamable HTTP \
            servers.")
    else Ok `Legacy

  (* Legacy scope resolution: discover only when both requested and
     configured scopes are None; resolved = requested, else
     configured, else discovered.  Redirect mode: AgentPluginV1 for
     agent-plugin servers, Legacy otherwise. *)
  let resolve_scopes ~requested ~configured ~discovered =
    match (requested, configured) with
    | Some s, _ -> s
    | None, Some s -> s
    | None, None -> Option.value discovered ~default:[]

  let needs_scope_discovery ~requested ~configured =
    requested = None && configured = None

  (* Resource-read guards, in order: codex_apps origin+environment,
     reserved meta keys (first match in meta iteration order),
     connector meta injection, target validation (only when no
     origin), origin-without-thread.  Reserved: x-codex-turn-metadata,
     threadId, connection-lease key always; connector_id/link_id and
     _codex_apps.resource_uri only for codex_apps. *)
  let reserved_meta_key ~is_codex_apps meta_fields =
    List.find_map
      (fun (key, value) ->
        match key with
        | "x-codex-turn-metadata" | "threadId" ->
            Some key
        | "connector_id" | "link_id" when is_codex_apps -> Some key
        | "_codex_apps" when is_codex_apps
                             && J.find "resource_uri" value <> None ->
            Some "_codex_apps.resource_uri"
        | _ -> None)
      meta_fields

  let resource_read_guard ~server ~origin_call_id ~environment_id
      ~meta_fields ~has_thread =
    let is_codex_apps = server = codex_apps_server_name in
    if is_codex_apps && origin_call_id <> None
       && environment_id <> None
    then
      Error
        (R.invalid_request
           "originCallId requires the unscoped codex_apps \
            registration")
    else
      match reserved_meta_key ~is_codex_apps meta_fields with
      | Some key ->
          Error
            (R.invalid_request
               ("reserved resource read metadata key: " ^ key))
      | None ->
          if origin_call_id <> None && not has_thread then
            Error (R.invalid_request "originCallId requires threadId")
          else Ok is_codex_apps

  let target_guard ~is_codex_apps ~environment_id ~connector_id
      ~link_id =
    if (not is_codex_apps) || environment_id <> None
       || trim connector_id = ""
       || (match link_id with
           | Some id -> trim id = ""
           | None -> false)
    then
      Error
        (R.invalid_request
           "target requires unscoped codex_apps, a connectorId, and \
            a nonblank linkId or null")
    else Ok ()

  (* with_mcp_tool_call_thread_id_meta: object meta gets threadId
     inserted/overwritten; None becomes {threadId}; non-object meta
     passes through unchanged (no threadId injected). *)
  let with_thread_id_meta meta thread_id =
    match meta with
    | Some (J.Object fields) ->
        let fields =
          List.filter (fun (k, _) -> k <> thread_id_meta_key) fields
        in
        Some
          (J.Object (fields @ [ (thread_id_meta_key, J.String thread_id) ]))
    | None ->
        Some (J.Object [ (thread_id_meta_key, J.String thread_id) ])
    | other -> other

  (* mcp_operation_error: rmcp error passes through with its own
     code/message/data; anything else is internal "{error:#}".
     Refresh/load wordings pinned. *)
  let operation_error = function
    | Some (code, message, data) ->
        { R.code; message; data }
    | None -> R.internal_error "{error:#}"

  let refresh_error err =
    R.internal_error ("failed to refresh MCP servers: " ^ err)

  let load_config_error err =
    R.internal_error ("failed to reload config: " ^ err)

  (* spawn_mcp_request: task boxed first, trace context awaited,
     then tokio::spawn under auth-storage originator + MCP trace
     scope; the McpRequests guard is held inside the task, so
     detached work blocks idle cleanup.  Status/resource/tool
     handlers return Ok(None) immediately; the real response is
     sent via outgoing.send_result from the spawned task. *)
  let detached_handlers =
    [ "mcpServerStatus/list"; "mcpServer/resource/read";
      "mcpServer/tool/call" ]
end

(* ================================================================= *)
(* Feedback_body: feedback_processor.rs + model_request_share.rs      *)
(* ================================================================= *)

module Feedback_body = struct
  let max_concurrent_uploads = 3
  let max_decoded_upload_bytes = 200 * 1024 * 1024
  let max_shared_turns = 10_000
  let share_publish_deadline_secs = 5
  let share_history_timeout_secs = 2

  let attachment_filenames =
    [ ("doctor_report", "codex-doctor-report.json");
      ("apps_tools_cache", "codex-apps-tools-cache.json");
      ("app_directory_cache", "codex-app-directory-cache.json");
      ("guardian_message_board", "guardian-message-board.json");
      ("windows_sandbox_log", "windows-sandbox.log");
      ("rollout_image_omissions", "omitted-rollout-images.txt");
      ("legacy_logs", "codex-logs-legacy.log");
      ("diagnostics", "codex-connectivity-diagnostics.txt") ]

  let auto_review_rollout_filename thread_id =
    "auto-review-rollout-" ^ thread_id ^ ".jsonl"

  (* Entry guards: upload checks feedback_enabled FIRST (before the
     semaphore); save checks absolute path first, does NOT check
     feedback_enabled, and forces model_request_share=None.  The
     semaphore (3, try_acquire, never queued) is taken inside
     feedback_response before thread-id parsing, and the permit is
     held in spawn_blocking until upload AND share publication
     finish -- the RPC waiter can be dropped without freeing it. *)
  let upload_guard ~feedback_enabled =
    if feedback_enabled then Ok ()
    else
      Error
        (R.invalid_request
           "sending feedback is disabled by configuration")

  let save_guard save_path =
    if starts_with "/" save_path then Ok ()
    else
      Error
        (R.invalid_request
           "feedback savePath must be an absolute host path")

  type semaphore = { mutable in_flight : int }
  let new_semaphore () = { in_flight = 0 }

  let try_acquire sem =
    if sem.in_flight >= max_concurrent_uploads then
      Error
        { R.code = R.overloaded_error_code;
          message =
            "Three feedback uploads are already in progress; try \
             again after one finishes";
          data = None }
    else (
      sem.in_flight <- sem.in_flight + 1;
      Ok ())

  let release sem = sem.in_flight <- max 0 (sem.in_flight - 1)

  (* Tags fold (BTreeMap: sorted keys on the wire).  Order:
     client tags -> remove cot_removed -> reinsert from live thread
     only if Some -> share may add root_session_id -> turn metadata
     removes prompt_hash AND prompt_version unconditionally, then
     inserts model/effort (effort Debug format) and prompt_hash
     from the rollout only.  Doctor tags use entry().or_insert
     (existing wins).  Empty tag map is sent as None. *)
  type tags = (string * string) list

  let tags_remove key tags = List.filter (fun (k, _) -> k <> key) tags

  let tags_insert key value tags =
    List.sort
      (fun (a, _) (b, _) -> String.compare a b)
      ((key, value) :: tags_remove key tags)

  let tags_get key tags = List.assoc_opt key tags

  let apply_cot_removed tags = function
    | None -> tags_remove "cot_removed" tags
    | Some removed ->
        tags_insert "cot_removed" (string_of_bool removed)
          (tags_remove "cot_removed" tags)

  type rollout_metadata = {
    model_and_effort : (string * string option) option;
    prompt_hash : string option;
  }

  let apply_turn_metadata tags metadata =
    let tags =
      tags |> tags_remove "prompt_hash" |> tags_remove "prompt_version"
    in
    match metadata with
    | None -> tags
    | Some m ->
        let tags =
          match m.model_and_effort with
          | None -> tags
          | Some (model, effort) ->
              let tags = tags_insert "model" model tags in
              (* format!("{effort:?}") on Option<ReasoningEffort>:
                 None renders literally "None". *)
              tags_insert "effort"
                (match effort with
                 | None -> "None"
                 | Some e -> "Some(" ^ e ^ ")")
                tags
        in
        (match m.prompt_hash with
         | None -> tags
         | Some hash -> tags_insert "prompt_hash" hash tags)

  let doctor_tags_merge tags doctor_tags =
    List.fold_left
      (fun acc (k, v) ->
        if tags_get k acc = None then tags_insert k v acc else acc)
      tags doctor_tags

  let tags_for_upload tags =
    if tags = [] then None else Some tags

  (* normalized_prompt_hash: split_whitespace, join single space,
     SHA-256 hex of the normalized bytes. *)
  let normalized_prompt prompt =
    String.concat " " (split_whitespace prompt)

  let normalized_prompt_hash prompt =
    Codex_appserver_turn_metadata_mcp_remote_semantics.sha256_hex (normalized_prompt prompt)

  (* feedback_turn_metadata scan: first SessionMeta with
     base_instructions sets prompt_hash (later ones ignored);
     TurnContext matches when no turn_id requested (last one wins)
     or id equal (last match wins); unparseable lines skipped;
     FileTooLarge keeps prompt + explicit match but clears the
     turn when no turn_id was requested (partial scan cannot know
     the last turn); other IO errors abort with Err -> caller maps
     to None via .ok(). *)
  type rollout_line =
    | Session_meta of string option (* base_instructions text *)
    | Turn_context of string option * string * string option
    | Other_line
    | Unparseable_line
    | File_too_large
    | Io_error of string

  let scan_rollout_metadata ~turn_id lines =
    let prompt_hash = ref None in
    let turn = ref None in
    let aborted = ref false in
    let rec go = function
      | [] -> ()
      | File_too_large :: _ ->
          if turn_id = None then turn := None
      | Io_error _ :: _ -> aborted := true
      | Session_meta text :: rest ->
          if !prompt_hash = None then
            prompt_hash := Option.map normalized_prompt_hash text;
          go rest
      | Turn_context (ctx_turn_id, model, effort) :: rest ->
          if turn_id = None || ctx_turn_id = turn_id then
            turn := Some (model, effort);
          go rest
      | (Other_line | Unparseable_line) :: rest -> go rest
    in
    go lines;
    if !aborted then None
    else
      Some
        { model_and_effort = !turn; prompt_hash = !prompt_hash }

  (* resolve_rollout_path: live thread first (save path uses
     feedback_rollout_path and errors internal on failure; upload
     uses rollout_path() if Some), else state DB lookup with
     errors swallowed to None + warn; no state DB -> None. *)
  type rollout_resolution =
    | Live_feedback_path of string
    | Live_rollout_path of string
    | State_db_path of string option
    | No_rollout

  let resolve_rollout_decision ~save ~live_found ~feedback_path
      ~rollout_path ~has_state_db ~db_path =
    if live_found && save then
      match feedback_path with
      | Ok (Some p) -> Ok (Live_feedback_path p)
      | Ok None -> Ok No_rollout
      | Error err ->
          Error
            (R.internal_error
               ("failed to select feedback rollout: " ^ err))
    else if live_found && rollout_path <> None then
      Ok (Live_rollout_path (Option.get rollout_path))
    else if has_state_db then Ok (State_db_path db_path)
    else Ok No_rollout

  (* feedback_cwd: live thread config cwd, else state-DB metadata
     cwd, else config cwd fallback; every failure falls back. *)
  let feedback_cwd ~has_thread_id ~live_cwd ~db_cwd ~fallback =
    if not has_thread_id then fallback
    else
      match live_cwd with
      | Some cwd -> cwd
      | None -> Option.value db_cwd ~default:fallback

  (* collect_feedback_logs decision: flush log DB; sqlite query
     only with state DB + non-empty thread ids; empty result keeps
     None; legacy DB read when log_dir unset OR current query gave
     nothing; write failure discards sqlite logs; snapshot logs
     refreshed last. *)
  let collect_logs_decision ~has_state_db ~thread_ids_empty
      ~sqlite_nonempty ~log_dir_configured ~legacy_nonempty
      ~has_write_failure =
    let sqlite =
      if has_state_db && not thread_ids_empty && sqlite_nonempty
      then `Sqlite_logs
      else `No_sqlite_logs
    in
    let legacy =
      if has_state_db && not thread_ids_empty
         && ((not log_dir_configured) || sqlite = `No_sqlite_logs)
         && legacy_nonempty
      then `Legacy_logs_attachment
      else `No_legacy_logs
    in
    let sqlite =
      if has_write_failure then `No_sqlite_logs else sqlite
    in
    (sqlite, legacy)

  (* Attachment assembly order (include_logs): guardian failures,
     guardian message board, legacy logs, then per-thread rollouts
     (reported, failed-review children, newest remaining; each
     followed by its guardian trunk as auto-review-rollout-{id}),
     thread index INSERTED AT 0, windows sandbox log, tool caches,
     explicit extraLogFiles (deduped against everything seen,
     collected even when include_logs=false), doctor report,
     daemon logs (inside spawn_blocking).  Dedup is by path,
     first occurrence wins; explicit files naming the automatic
     rollout are still strict on save. *)
  let dedup_attachment_paths paths = dedup_preserving paths

  let tool_cache_attachments ~tools_cache_is_file
      ~uses_codex_backend ~directory_cache_is_file =
    (if tools_cache_is_file then [ "codex-apps-tools-cache.json" ]
     else [])
    @ (if uses_codex_backend && directory_cache_is_file then
         [ "codex-app-directory-cache.json" ]
       else [])

  (* Final operation: save vs upload error wordings; prepare
     failure is fatal only on save ("could not prepare selected
     attachment"), tolerated on upload.  Response carries
     snapshot thread_id + prompt_hash tag (post-metadata). *)
  let operation_name ~save = if save then "save" else "upload"

  let final_error ~save err =
    R.internal_error
      (Printf.sprintf "failed to %s feedback: %s"
         (operation_name ~save) err)

  let prepare_error ~save err =
    if save then
      Some
        (R.internal_error
           ("failed to save feedback: could not prepare selected \
             attachment: " ^ err))
    else None

  (* ModelRequestShare::prepare gates, in order: auth present,
     not workload-identity, Chatgpt/ChatgptAuthTokens only, user id
     and account id match the share account, auth owner exists,
     thread found, allows_direct_share, turn ids resolvable.
     Share is only attempted when include_logs && account && thread
     && turn_id tag parses as UUID (tag rewritten to canonical
     UUID string). *)
  type share_facts = {
    include_logs : bool;
    has_account : bool;
    has_thread : bool;
    turn_id_is_uuid : bool;
    workload_identity : bool;
    chatgpt_auth : bool;
    user_matches : bool;
    account_matches : bool;
    has_owner : bool;
    thread_found : bool;
    direct_share_allowed : bool;
  }

  let share_prepare_gate f =
    f.include_logs && f.has_account && f.has_thread
    && f.turn_id_is_uuid && not f.workload_identity && f.chatgpt_auth
    && f.user_matches && f.account_matches && f.has_owner
    && f.thread_found && f.direct_share_allowed

  (* allows_direct_share: feedback enabled, no RuntimeAgentInstances,
     first-party auth path, backend routes supported, no gateway
     oauth, OpenAI API URL, and base URL contains no '?' or '#'. *)
  let allows_direct_share ~feedback_enabled ~runtime_agent_instances
      ~first_party_auth ~backend_routes ~gateway_oauth
      ~is_openai_api_url ~base_url =
    feedback_enabled && not runtime_agent_instances && first_party_auth
    && backend_routes && not gateway_oauth && is_openai_api_url
    && not (String.contains base_url '?')
    && not (String.contains base_url '#')

  (* share_turn_ids: ids after the selected turn (rposition -- last
     occurrence), UUID-only retained, truncated to 9999, reversed
     (newest first), selected appended last.  Selected = current
     turn with no history match -> skip 0; no match at all after a
     fresh re-read -> None. *)
  let is_uuid_shape s =
    String.length s = 36
    && s.[8] = '-' && s.[13] = '-' && s.[18] = '-' && s.[23] = '-'

  let share_turn_ids ids selected =
    let rposition =
      let rec go i = function
        | [] -> None
        | x :: rest ->
            (match go (i + 1) rest with
             | Some _ as found -> found
             | None -> if x = selected then Some i else None)
      in
      go 0 ids
    in
    match rposition with
    | None -> None
    | Some index ->
        let after =
          List.filteri (fun i _ -> i > index) ids
          |> List.filter is_uuid_shape
        in
        let truncated =
          List.filteri (fun i _ -> i < max_shared_turns - 1) after
        in
        Some (List.rev truncated @ [ selected ])

  (* publish: 5s deadline over setup+send, separate semaphore (3)
     via try_acquire (busy -> silently give up), config re-checked
     twice (provider/base-url/discovery-url/origin/owner currency),
     every failure is silent None -- feedback success never depends
     on share publication. *)
  let publish_failure_is_silent = true
end

(* ================================================================= *)
(* Root_wiring: cli AppServerCommand vs occx bin/main e3f4dd17      *)
(* ================================================================= *)

module Root_wiring = struct
  (* Upstream AppServerCommand fields in declaration order with
     clap shape.  --stdio conflicts_with --listen at clap level
     (parse error, exit 2), listen default stdio:// parsed as
     AppServerTransport during clap value parsing. *)
  let upstream_fields =
    [ ("server_startup", "flatten ServerStartupOptions");
      ("startup_config", "flatten StartupConfigArgs");
      ("cloud_skills_snapshot", "--cloud-skills-snapshot PATH");
      ("subcommand", "daemon|proxy|generate-ts|generate-json-schema|\
                      generate-internal-json-schema (hidden)");
      ("code_mode_host", "flatten AppServerCodeModeHostArgs");
      ("strict_config", "--strict-config bool default false");
      ("listen", "--listen URL default stdio://");
      ("stdio", "--stdio conflicts_with listen");
      ("remote_control", "--remote-control hidden");
      ("managed_daemon", "--managed-daemon hidden");
      ("plugin_mcp_launch", "flatten PluginMcpLaunchArgs");
      ("analytics_default_enabled", "--analytics-default-enabled");
      ("auth", "flatten WebsocketAuthArgs") ]

  let daemon_subcommands =
    [ "bootstrap [--remote-control]"; "start"; "restart";
      "update [--from-cli] [-y|--yes requires from-cli]";
      "enable-remote-control"; "disable-remote-control"; "stop";
      "version"; "pid-update-loop (hidden)" ]

  (* Arm guard order (cli/src/main.rs 1385..): destructure;
     log_dir_requested; strict = arm || root; subcommand present ->
     server_startup must be default (verbatim bail); apply legacy
     options to root overrides; reject strict-config for subcommand;
     reject remote mode for subcommand; startup-config modes require
     no subcommand and return early; server_validation; then match
     subcommand.  Direct launch: transport = stdio flag ? Stdio :
     listen; auth settings conversion; managed-daemon+unix ->
     maintain_stderr_log (result ignored); runtime_options with
     remote-control mode (true,any) EnabledEphemeral / (false,true)
     DisabledEphemeral / (false,false) ResolvePersisted;
     run_main_with_transport_options(SessionSource::VSCode);
     Forced -> process::exit(0). *)
  let remote_control_mode ~flag ~disabled =
    match (flag, disabled) with
    | true, _ -> `Enabled_ephemeral
    | false, true -> `Disabled_ephemeral
    | false, false -> `Resolve_persisted

  let guard_messages =
    [ "server startup flags require a direct `codex app-server` \
       launch. For a managed daemon, set these options in \
       config.toml.";
      "startup configuration modes cannot run a subcommand" ]

  (* occx bin/main run_app_server at e3f4dd17 (373 lines total):
     load_config first, find_codex_home (fatal on error), cwd from
     --cwd or getcwd, mcp_input adapter (19 fields, approval mode
     mapped to wire strings), run_entry with listen_url =
     stdio flag ? stdio:// : listen-or-stdio:// (NO clap conflict:
     --stdio silently wins over --listen -- delta), codex_home,
     cwd, default_model, default_model_provider (default openai),
     mcp_servers, core_hook = mock_core_hook.  Dispatch matches
     exactly ["codex";"app-server"]; every other app-server
     subcommand path falls into the generic not-implemented arm
     (exit 1).  Sandbox arg0 dispatch precedes CLI parsing. *)
  type wiring_row = {
    field : string;
    upstream : string;
    occx : string;
    delta : string;
  }

  let wiring_rows =
    [ { field = "listen/stdio";
        upstream = "clap conflict; transport parsed at parse time";
        occx = "stdio flag wins silently; string passed through";
        delta = "conflict + parse errors missing" };
      { field = "config load";
        upstream = "inside run_main, after guards";
        occx = "load_config before home/cwd resolution";
        delta = "error precedence differs" };
      { field = "codex_home";
        upstream = "resolved in app-server runtime";
        occx = "find_codex_home, fatal on error";
        delta = "wording/exit path" };
      { field = "cwd";
        upstream = "config cwd";
        occx = "--cwd or getcwd";
        delta = "extra flag surface" };
      { field = "core_hook";
        upstream = "real core thread/turn submission";
        occx = "mock_core_hook echo";
        delta = "integrator-owned replacement" };
      { field = "mcp_servers";
        upstream = "runtime config + effective servers";
        occx = "19-field adapter from loader config";
        delta = "environment/plugin sources missing" };
      { field = "resolved_config/model_catalog";
        upstream = "live config manager / catalog";
        occx = "default_entry_options (None/[])";
        delta = "unwired" };
      { field = "approval/sandbox tail";
        upstream = "config-derived";
        occx = "defaults on-request/user/workspace-write";
        delta = "unwired" };
      { field = "cli_version/user_agent";
        upstream = "version stamps";
        occx = "default_entry_options";
        delta = "unwired" };
      { field = "connect_mcp";
        upstream = "lazy/effective connect";
        occx = "default true";
        delta = "startup connect semantics" };
      { field = "subcommands";
        upstream = "daemon/proxy/generate-* arms";
        occx = "generic not-implemented exit 1";
        delta = "13 unwired arms (5 + 8 daemon)" };
      { field = "exit mapping";
        upstream = "Forced -> exit(0); errors anyhow";
        occx = "Ok -> (); Error -> fatal";
        delta = "no Forced distinction" };
      { field = "remote_control/analytics/auth";
        upstream = "runtime_options + websocket auth";
        occx = "absent";
        delta = "unwired" } ]

  let integrator_checklist =
    [ "add --stdio/--listen clap conflict + transport parse";
      "move config load behind guard order; strict-config plumbing";
      "replace mock_core_hook with codex_turn adapter";
      "wire resolved_config/model_catalog/version stamps";
      "wire approval/sandbox from config";
      "implement daemon/proxy/generate arms or keep exit-1 delta \
       pinned";
      "remote-control mode + analytics + websocket auth options";
      "Forced exit(0) mapping" ]
end

(* ================================================================= *)
(* Crate_goldens: measured at 52baeae this round                    *)
(* ================================================================= *)

module Crate_goldens = struct
  (* (crate, .rs files, .snap files, #[tokio::test] count),
     measured locally: find/grep over the upstream tree. *)
  let measured =
    [ ("app-server", 436, 5, 1668);
      ("app-server-protocol", 98, 0, 0);
      ("app-server-transport", 37, 0, 121);
      ("app-server-daemon", 37, 0, 80);
      ("app-server-client", 36, 0, 71);
      ("app-server-test-client", 9, 0, 0);
      ("codex-mcp", 73, 1, 164);
      ("rmcp-client", 135, 0, 340);
      ("feedback", 16, 0, 12) ]

  let totals =
    List.fold_left
      (fun (rs, snap, tokio) (_, r, s, t) -> (rs + r, snap + s, tokio + t))
      (0, 0, 0) measured

  (* CONTRACT section 7 class mapping for this surface: protocol
     goldens = schema/precomputed archives (byte-exact), insta
     snapshots = header+body compare with redactions, suite tests =
     differential traces against the oracle (deferred).  Execution
     of any of them stays past the hard rule. *)
  let golden_classes =
    [ ("schema/precomputed", "byte-exact archive compare");
      ("insta .snap", "header parse + body compare + redactions");
      ("suite v2", "differential JSON-RPC traces");
      ("unit/tokio tests", "counted, bodies not transcribed") ]

  let insta_update_modes =
    [ ("no", "fail on mismatch (CI default)");
      ("always", "overwrite snapshots");
      ("new", "write .snap.new, fail");
      ("unseen", "write unseen only");
      ("auto", "accept if CI unset");
      ("force", "accept unconditionally") ]
end

(* ================================================================= *)
(* Precision                                                        *)
(* ================================================================= *)

module Precision = struct
  let constants =
    [ ("CHANNEL_CAPACITY", "128");
      ("FILE_RESPONSE_BUFFER_SIZE", "65536");
      ("shutdown watchdog", "45s, exit(1), Once");
      ("rpc drain (comment)", "30s");
      ("stdin/stdout channel buffer", "1");
      ("MAX_USER_INPUT_TEXT_CHARS", "1048576 (1<<20)");
      ("MAX_CONCURRENT_UPLOADS", "3 (uploads + share_setups)");
      ("MAX_DECODED_UPLOAD_BYTES", "209715200 (200MiB)");
      ("MAX_SHARED_TURNS", "10000, truncate to 9999 + selected");
      ("share publish deadline", "5s");
      ("share history timeout", "2s");
      ("error codes", "-32600/-32601/-32602/-32603/-32001");
      ("INPUT_TOO_LARGE_ERROR_CODE", "input_too_large") ]

  let ordering_corners =
    [ "initialize: Already-initialized beats header validation; \
       session.initialize race re-checks after opt-out build";
      "turn/start: image-url validation before load_thread; \
       toolOutput guards before char limit; limit before \
       additional-context validation";
      "feedback: enabled check before semaphore; save has no \
       enabled check; semaphore before thread-id parse";
      "feedback tags: prompt_hash/version removed even with no \
       rollout metadata; doctor tags never overwrite";
      "mcp oauth: storage check before server-exists; enterprise \
       guards in fixed order; runtime invalidation only \
       non-enterprise success";
      "mcp status: page selected before discovery; limit=0 -> 1; \
       cursor is offset, not opaque";
      "resource read: reserved-meta check before thread load; \
       target only when origin absent";
      "stdio: SIGTERM handler registered before ConnectionOpened; \
       watchdog first-arm wins (EOF vs SIGTERM)";
      "enqueue: full+request overloads, full+notification awaits; \
       writer-full drops overload but reader continues";
      "share_turn_ids: rposition (last match), UUID filter after \
       slicing, reverse then append selected last";
      "prompt hash: whitespace-normalized before SHA-256; first \
       SessionMeta wins, last TurnContext wins";
      "root wiring: --stdio conflicts --listen upstream, silently \
       wins in occx (pinned delta)" ]

  (* Self-checks as pure values (not run this round; compile-time
     shape only, consistent with prior rounds). *)
  let checks =
    [ Stdio_live.from_listen_url "stdio://" = Ok Stdio_live.Stdio;
      Stdio_live.from_listen_url "off" = Ok Stdio_live.Off;
      Mock_turn.is_remote_image_url "HTTPS://x" = true;
      Mock_turn.is_remote_image_url "data:image/png;base64,AA"
      = false;
      utf8_char_count "a\195\169b" = 3;
      Feedback_body.normalized_prompt " a  b\n c " = "a b c";
      Mcp_connect.http_origin "https://example.com/a?b" =
        Some "https://example.com";
      Root_wiring.remote_control_mode ~flag:true ~disabled:true
      = `Enabled_ephemeral ]
end
