(* Live execution-body semantics (T8 semantic round 10): the ordered
   side-effect bodies behind the four named live flows -- stdio
   handshake, turn round, MCP connect, feedback archive -- plus
   200-method handler-body depth and transport/backpressure corners.
   Semantics only: nothing here opens a socket, spawns a process,
   runs a login/dialogue flow, or uploads feedback (12h hard rule to
   2026-12-24 07:36 CST).  Each module is the decision / state-machine
   / ordered-plan transcription the integrator's live body must
   follow step for step; effectful steps are named, never performed.

   Upstream (openai/codex 52baeae, codex-rs/):
   - Stdio_handshake app-server-transport/src/transport/{stdio,mod}.rs
                     + app-server/src/request_processors/
                     initialize_processor.rs (execution order)
   - Turn_round      app-server/src/bespoke_event_handling.rs
                     (apply_bespoke_event_handling, all EventMsg arms
                     + response mappers) + thread_state finish_prompt
                     call sites
   - Mcp_connect     codex-mcp/src/rmcp_client.rs (ManagedClientStartup,
                     AsyncManagedClient, start_server_task,
                     make_rmcp_client, tools preparation, reconnect)
   - Feedback_exec   app-server/src/request_processors/
                     feedback_processor.rs (collection order) +
                     feedback/src/lib.rs (ring buffer, snapshot,
                     attachment read gates)
   - Handler_bodies  app-server/src/request_processors/
                     turn_processor.rs handler bodies + verbatim
                     error-wording table across request_processors/
   - Backpressure    app-server/src/outgoing_message.rs (sender,
                     callbacks, replay) + app-server/src/transport.rs
                     (route_outgoing_envelope, DeliveryPolicy select,
                     reserved slots, slow-connection disconnect)

   Reuse (iron rule, CONTRACT section 6): Codex_json (ococ
   lib/json.ml accessor shape), Codex_rpc envelope + error
   constructors, Codex_transport channel constants (ococ
   lib/websocket.ml ancestry), Codex_appserver_turn_metadata_mcp_remote_semantics SHA-256 for the
   normalized prompt hash.  ococ has no app-server execution body,
   bespoke event fan-out, rmcp startup, or feedback collection
   (opencode session semantics differ), so those decision layers are
   new writes over the reused tables.  No dune dependency on the
   ococ main library. *)

module J = Codex_json
module R = Codex_rpc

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

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* ================================================================= *)
(* Stdio_handshake: transport/stdio.rs + transport/mod.rs enqueue /  *)
(* serialize + initialize_processor.rs execution order.              *)
(* ================================================================= *)

module Stdio_handshake = struct
  (* Batch the small chunks emitted by the streaming base64 encoder. *)
  let file_response_buffer_size = 64 * 1024

  let channel_capacity = 128 (* transport/mod.rs CHANNEL_CAPACITY *)
  let stdin_forward_buffer = 1
  let stdout_forward_buffer = 1
  let shutdown_watchdog_secs = 45
  let shutdown_watchdog_exit_code = 1
  let signal_thread_name = "app-server-signal"
  let stdin_thread_name = "app-server-stdin"
  let stdout_thread_name = "app-server-stdout"
  let shutdown_thread_name = "app-server-shutdown"
  let processor_unavailable_message = "processor unavailable"
  let sigterm_log =
    "SIGTERM received; closing stdio connection (45s shutdown deadline)"

  let stdin_read_error_log err = "Failed reading stdin: " ^ err
  let stdout_write_error_log err = "Failed to write to stdout: " ^ err
  let stdout_writer_exited_log = "stdout writer exited (channel closed)"
  let stdin_reader_finished_log = "stdin reader finished (EOF)"

  let overloaded_code = -32001
  let internal_code = -32603
  let overloaded_message = "Server overloaded; retry later."

  let serialize_failure_message err = "failed to serialize response: " ^ err

  (* StdoutMessage::new: an FsReadFileBytes response bypasses the
     complete-frame path (encoding id+bytes can only fail on I/O);
     every other message serializes to one line; a serialization
     failure of a response is replaced by the -32603 error frame, a
     failure of any other message drops it silently (None). *)
  type outgoing_kind =
    | Response_fs_read_file_bytes
    | Response_other
    | Request
    | Notification
    | Error_frame

  type stdout_message =
    | Line of string
    | File_read
    | Dropped

  let stdout_message ~kind ~serialize =
    match kind with
    | Response_fs_read_file_bytes -> File_read
    | _ -> (
        match serialize with
        | Ok line -> Line (line ^ "\n")
        | Error err -> (
            match kind with
            | Response_other ->
                (* serialize_outgoing_message retries once with the
                   response_serialization_error frame; if that also
                   fails the message is dropped. *)
                Line
                  (J.to_string
                     (J.obj
                        [ ("error",
                           J.obj
                             [ ("code", J.int internal_code);
                               ("message",
                                J.str (serialize_failure_message err)) ]) ])
                   ^ "\n")
            | _ -> Dropped))

  (* StdoutMessage::write_to: Line forwards without copying and does
     NOT flush (the previous frame was flushed); FileRead streams
     through the 64KiB BufWriter, writes "\n", then flushes.  On a
     write error the buffered tail is discarded (into_parts) so
     dropping the writer cannot retry it, the error is logged, and
     the stdout thread breaks. *)
  type write_step =
    | Write_all_unbuffered
    | Stream_json_buffered
    | Write_newline
    | Flush
    | Discard_buffered_tail
    | Log_stdout_error
    | Break_stdout_thread
    | Ack_written

  let write_steps = function
    | Line _ -> [ Write_all_unbuffered; Ack_written ]
    | File_read -> [ Stream_json_buffered; Write_newline; Flush; Ack_written ]
    | Dropped -> []

  let write_error_steps = [ Discard_buffered_tail; Log_stdout_error; Break_stdout_thread ]

  (* start_stdio_connection ordered plan.  The signal handler is
     registered before ConnectionOpened is sent: receiving SIGTERM
     and arming the watchdog must not depend on Tokio or synchronous
     transport logging.  ConnectionOpened failure (processor channel
     closed) is BrokenPipe "processor unavailable" and aborts before
     any I/O thread spawns. *)
  type start_step =
    | Register_sigterm_handler (* unix + install flag only *)
    | Spawn_signal_thread
    | Allocate_connection_id (* fetch_add(1, Relaxed) from 0 *)
    | Create_writer_channel (* CHANNEL_CAPACITY *)
    | Send_connection_opened (* origin Stdio, auth None, no disconnect *)
    | Spawn_stdin_thread (* buffer 1, blocking_send per line *)
    | Spawn_stdout_thread (* buffer 1, 64KiB BufWriter *)
    | Spawn_join_task (* select shutdown vs join(read, write) *)

  let start_plan ~unix ~install_shutdown_signal_handler =
    (if unix && install_shutdown_signal_handler then
       [ Register_sigterm_handler; Spawn_signal_thread ]
     else [])
    @ [ Allocate_connection_id; Create_writer_channel; Send_connection_opened;
        Spawn_stdin_thread; Spawn_stdout_thread; Spawn_join_task ]

  (* Connection ids are process-global, Relaxed fetch_add from 0;
     every transport shares the counter. *)
  type connection_id_counter = { mutable next : int }

  let new_counter () = { next = 0 }

  let next_connection_id c =
    let id = c.next in
    c.next <- id + 1;
    id

  (* parse_incoming_message: undecodable lines are logged
     ("Failed to deserialize JSONRPCMessage: {err}") and skipped;
     the reader continues.  There is no -32700 on this wire. *)
  let parse_failure_log err = "Failed to deserialize JSONRPCMessage: " ^ err

  type incoming_class =
    | Incoming_request of R.request_id
    | Incoming_notification
    | Incoming_response
    | Incoming_error

  (* enqueue_incoming_message: try_send first.  Closed -> false
     (reader breaks).  Full + Request -> overload error to the writer
     queue via try_send: Ok -> true; Closed -> false; Full -> warn
     "dropping overload response ..." and still true (never block).
     Full + non-request (notification/response/error) -> await send,
     result is is_ok. *)
  type enqueue_outcome =
    | Enqueued
    | Reader_breaks
    | Overload_sent
    | Overload_dropped_writer_full
    | Wait_for_capacity

  let enqueue_decision ~queue ~writer_queue ~message =
    match queue with
    | `Open -> Enqueued
    | `Closed -> Reader_breaks
    | `Full -> (
        match message with
        | Incoming_request _ -> (
            match writer_queue with
            | `Open -> Overload_sent
            | `Closed -> Reader_breaks
            | `Full -> Overload_dropped_writer_full)
        | Incoming_notification | Incoming_response | Incoming_error ->
            Wait_for_capacity)

  let overload_drop_warn connection_id =
    Printf.sprintf
      "dropping overload response for connection %d: outbound queue is full"
      connection_id

  let overload_error_json id =
    J.obj
      [ ("id", R.request_id_to_json id);
        ("error",
         J.obj
           [ ("code", J.int overloaded_code);
             ("message", J.str overloaded_message) ]) ]

  (* stdio_initialize_client_name sniff: only while the oneshot is
     still held, only a Request whose method is exactly "initialize"
     and whose params deserialize as InitializeParams; the name is
     sent once (take) and enqueueing proceeds regardless. *)
  let sniff_client_name ~already_sent ~method_name ~params =
    if already_sent || method_name <> "initialize" then None
    else
      match params with
      | None -> None
      | Some p -> (
          match J.find "clientInfo" p with
          | Some info -> J.string_field "name" info
          | None -> None)

  (* Reader loop per line, in order. *)
  type reader_step =
    | Parse_line
    | Skip_undecodable
    | Sniff_initialize_name
    | Enqueue_incoming
    | Break_on_enqueue_false
    | Arm_watchdog_on_eof (* unix + install flag *)
    | Send_connection_closed
    | Log_reader_finished

  let reader_line_steps ~decodable =
    if not decodable then [ Parse_line; Skip_undecodable ]
    else [ Parse_line; Sniff_initialize_name; Enqueue_incoming; Break_on_enqueue_false ]

  let reader_eof_steps ~unix ~install_shutdown_signal_handler =
    (if unix && install_shutdown_signal_handler then [ Arm_watchdog_on_eof ]
     else [])
    @ [ Send_connection_closed; Log_reader_finished ]

  (* A stdin read error logs and breaks into the same EOF tail. *)
  let reader_error_steps ~unix ~install_shutdown_signal_handler =
    reader_eof_steps ~unix ~install_shutdown_signal_handler

  (* Writer loop: recv queued, StdoutMessage::new (None -> continue),
     forward with a oneshot ack; send failure or ack failure breaks;
     only after the ack does write_complete_tx fire. *)
  type writer_step =
    | Recv_queued
    | Build_stdout_message
    | Continue_on_dropped
    | Forward_with_ack
    | Break_on_forward_failure
    | Fire_write_complete
    | Log_writer_exited

  let writer_steps ~dropped =
    if dropped then [ Recv_queued; Build_stdout_message; Continue_on_dropped ]
    else
      [ Recv_queued; Build_stdout_message; Forward_with_ack;
        Break_on_forward_failure; Fire_write_complete ]

  (* Shutdown select: SIGTERM cancels both forwarding futures
     (dropping their queues before teardown, including when EOF
     already began draining), logs, sends ConnectionClosed.  The
     watchdog is Once-guarded: first deadline wins, sleep 45s, exit
     1, no logging (stderr may be blocked); spawn failure exits 1
     immediately. *)
  type watchdog = { mutable armed : bool }

  let new_watchdog () = { armed = false }

  let arm_watchdog w ~spawn_ok =
    if w.armed then `Already_armed
    else begin
      w.armed <- true;
      if spawn_ok then `Armed else `Exit_immediately
    end

  (* ---- initialize_processor.rs execution order ---- *)

  let non_originating_client_names = [ "codex_app_server_daemon"; "codex-backend" ]
  let already_initialized_message = "Already initialized"

  let invalid_client_name_message name =
    Printf.sprintf
      "Invalid clientInfo.name: '%s'. Must be a valid HTTP header value." name

  (* HeaderValue::from_str predicate (axum/http): visible ASCII,
     space and HTAB allowed, obs-text (>= 0x80) allowed, other
     controls and DEL rejected; empty is valid. *)
  let valid_header_value s =
    let ok = ref true in
    String.iter
      (fun c ->
        let n = Char.code c in
        if not ((n >= 32 && n <= 126) || n = 9 || n >= 128) then ok := false)
      s;
    !ok

  type origin = In_process | Stdio | Web_socket | Remote_control

  (* User verification activates only for the embedded TUI and the
     local desktop host, experimental API on, and a blocking device
     probe that returns true (join error -> false).  Client-supplied
     extensions cannot opt other hosts in. *)
  let user_verification_enabled ~experimental_api ~origin ~name ~device_supported =
    experimental_api
    && ((origin = In_process && name = "codex-tui")
        || (origin = Stdio && name = "Codex Desktop"))
    && device_supported

  let openai_elicitation_extension_id = "openai/elicitation"

  (* When enabled, the elicitation extension settings object gains
     "userVerification": {}; a non-object existing value is replaced
     with {} first. *)
  let inject_user_verification_extension extensions =
    let existing = List.assoc_opt openai_elicitation_extension_id extensions in
    let settings =
      match existing with
      | Some (J.Object fields) ->
          J.Object
            (("userVerification", J.obj [])
             :: List.remove_assoc "userVerification" fields)
      | _ -> J.obj [ ("userVerification", J.obj []) ]
    in
    (openai_elicitation_extension_id, settings)
    :: List.remove_assoc openai_elicitation_extension_id extensions

  let is_chatgpt_mobile_client name =
    (* request_processors.rs: exact client names only. *)
    name = "codex_chatgpt_android_remote" || name = "codex_chatgpt_ios_remote"

  let mobile_opt_out_method = "mcpServer/startupStatus/updated"

  type initialize_step =
    | Check_already_initialized
    | Clone_params_for_analytics
    | Derive_capabilities (* unwrap_or_default *)
    | Build_client_mcp_extensions
    | Validate_client_name_header
    | Probe_user_verification (* spawn_blocking, unwrap_or false *)
    | Inject_user_verification_extension
    | Compute_originator_and_suffix (* "{name}; {version}" *)
    | Build_opt_out_set
    | Insert_mobile_opt_out (* remote-control + mobile only *)
    | Build_delivery_policy
    | Commit_session_state (* race loser -> Already initialized *)
    | Enable_human_approval (* experimental && required_human_approval *)
    | Enable_user_verification_connection
    | Gateway_login_once (* first originating / explicit opt-in *)
    | Require_explicit_gateway_login
    | Set_default_originator (* mutating clients only *)
    | Track_initialize_analytics
    | Set_residency_requirement
    | Set_user_agent_suffix (* mutating clients, lock ok *)
    | Register_desktop_installation (* windows stdio Desktop only *)
    | Build_response (* userAgent/codexHome/platformFamily/platformOs *)
    | Send_response

  let initialize_plan ~experimental_api ~required_human_approval
      ~user_verification ~explicit_gateway_oauth ~mutates_global_identity
      ~remote_control_mobile ~windows_desktop =
    [ Check_already_initialized; Clone_params_for_analytics;
      Derive_capabilities; Build_client_mcp_extensions;
      Validate_client_name_header; Probe_user_verification ]
    @ (if user_verification then [ Inject_user_verification_extension ] else [])
    @ [ Compute_originator_and_suffix; Build_opt_out_set ]
    @ (if remote_control_mobile then [ Insert_mobile_opt_out ] else [])
    @ [ Build_delivery_policy; Commit_session_state ]
    @ (if experimental_api && required_human_approval then
         [ Enable_human_approval ]
       else [])
    @ (if user_verification then [ Enable_user_verification_connection ]
       else [])
    @ (if explicit_gateway_oauth || mutates_global_identity then
         [ Gateway_login_once ]
       else [])
    @ (if explicit_gateway_oauth then [ Require_explicit_gateway_login ]
       else [])
    @ (if mutates_global_identity then [ Set_default_originator ] else [])
    @ [ Track_initialize_analytics; Set_residency_requirement ]
    @ (if mutates_global_identity then [ Set_user_agent_suffix ] else [])
    @ (if windows_desktop then [ Register_desktop_installation ] else [])
    @ [ Build_response; Send_response ]

  let mutates_global_identity name =
    not (List.mem name non_originating_client_names)

  let user_agent_suffix ~name ~version = name ^ "; " ^ version

  (* Gateway login OnceLock: the first caller that is explicit or
     mutating wins the init; inside, automatic login is allowed only
     when that first caller was NOT explicit.  Every explicit caller
     (first or later) then requires explicit login -- sticky. *)
  type gateway_login = { mutable initialized : bool; mutable automatic_allowed : bool;
                         mutable explicit_required : bool }

  let new_gateway_login () =
    { initialized = false; automatic_allowed = false; explicit_required = false }

  let gateway_login_step g ~explicit ~mutates =
    if explicit || mutates then begin
      if not g.initialized then begin
        g.initialized <- true;
        if not explicit then g.automatic_allowed <- true
      end;
      if explicit then g.explicit_required <- true
    end

  (* set_default_originator outcomes: InvalidHeaderValue after
     pre-validation only warns ("validated clientInfo.name was
     rejected while setting originator"); AlreadyInitialized is a
     no-op (env override).  Neither fails initialize. *)
  type originator_outcome = Originator_set | Originator_invalid_header | Originator_already

  let originator_outcome_is_error = function
    | Originator_set | Originator_invalid_header | Originator_already -> false

  let originator_warn =
    "validated clientInfo.name was rejected while setting originator"

  let desktop_registration_warn = "could not register desktop uninstall ownership"

  let initialize_response_json ~user_agent ~codex_home ~platform_family
      ~platform_os =
    J.obj
      [ ("userAgent", J.str user_agent); ("codexHome", J.str codex_home);
        ("platformFamily", J.str platform_family);
        ("platformOs", J.str platform_os) ]
end

(* ================================================================= *)
(* Turn_round: bespoke_event_handling.rs apply_bespoke_event_        *)
(* handling -- every EventMsg arm as an ordered action plan, plus    *)
(* the response mappers.  Notification wire names are the v2         *)
(* ServerNotification method strings.                                *)
(* ================================================================= *)

module Turn_round = struct
  type action =
    | Abort_pending_server_requests
    | Note_turn_started
    | Note_turn_completed of bool (* failed *)
    | Note_turn_interrupted
    | Note_system_error
    | Note_permission_requested
    | Note_user_input_requested
    | Note_thread_shutdown
    | Remove_thread_watch
    | Send_notification of string
    | Send_global_notification of string
    | Track_and_send of string (* observe, then send *)
    | Send_server_request of string
    | Spawn_response_task of string
    | Submit_core_op of string
    | Respond_pending_interrupts
    | Take_turn_summary
    | Resolve_server_request
    | Drop_permission_guard
    | Store_network_approval
    | Remove_network_approval
    | Start_guardian_command_item
    | Complete_guardian_command_item of string (* status *)
    | Track_realtime_session
    | Clear_executed_tool_calls
    | Omit_notification_media
    | Suppress_duplicate_item_start
    | Return_early
    | No_op

  (* Pre-match: finishes_latest_turn is true only for TurnComplete /
     TurnAborted whose id is the last started turn (or none recorded);
     a late terminal event must preserve the newer turn's requests
     and watch status.  When true, pending server requests abort
     BEFORE the arm runs. *)
  let finishes_latest_turn ~is_terminal ~last_started_turn_id ~event_turn_id =
    is_terminal
    && (match last_started_turn_id with
        | None -> true
        | Some latest -> latest = event_turn_id)

  let pre_match_actions ~finishes_latest =
    if finishes_latest then [ Abort_pending_server_requests ] else []

  (* TurnStarted: abort pending again (unconditionally), note watch,
     Turn{items:[], itemsView:notLoaded, status:inProgress,
     completedAt:null, durationMs:null} tracked+sent. *)
  let turn_started_actions =
    [ Abort_pending_server_requests; Note_turn_started;
      Track_and_send "turn/started" ]

  (* TurnComplete: pending interrupts reply first; watch completion
     only when finishes_latest, failed iff the summary carries
     last_error; then handle_turn_complete takes the summary --
     last_error -> status failed + error + no last message, else
     completed + summary last_agent_message as the single Summary
     item (absent -> items [] + notLoaded). *)
  let turn_complete_actions ~finishes_latest ~summary_has_error =
    [ Respond_pending_interrupts ]
    @ (if finishes_latest then [ Note_turn_completed summary_has_error ]
       else [])
    @ [ Take_turn_summary; Track_and_send "turn/completed" ]

  let turn_completion_shape ~has_error ~has_last_agent_message =
    if has_error then ("failed", "notLoaded", 0)
    else if has_last_agent_message then ("completed", "summary", 1)
    else ("completed", "notLoaded", 0)

  (* TurnAborted: interrupts, watch interrupted only when latest,
     status interrupted, error from event, never a last message. *)
  let turn_aborted_actions ~finishes_latest =
    [ Respond_pending_interrupts ]
    @ (if finishes_latest then [ Note_turn_interrupted ] else [])
    @ [ Take_turn_summary; Track_and_send "turn/completed" ]

  (* Simple notification arms: (EventMsg, wire method, tracked?). *)
  let simple_notification_arms =
    [ ("McpStartupUpdate", "mcpServer/startupStatus/updated", false);
      ("EnvironmentConnected", "environment/connected", false);
      ("EnvironmentDisconnected", "environment/disconnected", false);
      ("AuthRecoveryStarted", "authRecovery/started", false);
      ("AuthRecoveryCompleted", "authRecovery/completed", false);
      ("Warning", "warning", false);
      ("GuardianWarning", "guardianWarning", false);
      ("ModelReroute", "model/rerouted", false);
      ("ModelVerification", "model/verification", false);
      ("TurnModerationMetadata", "turn/moderationMetadata", false);
      ("SafetyBuffering", "model/safetyBuffering/updated", false);
      ("RealtimeConversationStarted", "thread/realtime/started", false);
      ("RealtimeConversationSdp", "thread/realtime/sdp", false);
      ("RealtimeConversationClosed", "thread/realtime/closed", false);
      ("DeprecationNotice", "deprecationNotice", false);
      ("HookStarted", "hook/started", false);
      ("HookCompleted", "hook/completed", false);
      ("TurnDiff", "turn/diff/updated", false);
      ("PlanUpdate", "turn/plan/updated", false) ]

  (* McpStartupUpdate status mapping: Failed carries error +
     failureReason, the other three carry neither; threadId is
     Some(conversation), durationMs passes through. *)
  let mcp_startup_status = function
    | "Starting" -> ("starting", false)
    | "Ready" -> ("ready", false)
    | "Failed" -> ("failed", true)
    | "Cancelled" -> ("cancelled", false)
    | other -> (other, false)

  (* GuardianAssessment ordering: synthesize the command item first
     (only when the assessment starts a command and the item is a
     CommandExecution), then the review notification, then
     StrictReviewRequired (inProgress + elevated-risk class reason),
     then completion (denied/aborted -> declined, timedOut ->
     failed, inProgress/approved -> none).  Empty assessment turn_id
     falls back to the event turn id. *)
  let guardian_strict_reasons =
    [ "ElevatedRisk"; "StaleScore"; "IncompatibleCompaction";
      "ScoringFailure"; "AuthorizationChanged" ]

  let guardian_completion_status = function
    | "Denied" | "Aborted" -> Some "declined"
    | "TimedOut" -> Some "failed"
    | _ -> None

  let guardian_actions ~starts_command ~has_command_item ~status
      ~review_reason =
    (if starts_command && has_command_item then
       [ Start_guardian_command_item ]
     else [])
    @ [ Send_notification "item/autoApprovalReview/started" ]
    @ (if status = "InProgress"
          && (match review_reason with
              | Some r -> List.mem r guardian_strict_reasons
              | None -> false)
       then [ Send_notification "strictReviewRequired" ]
       else [])
    @ (match guardian_completion_status status with
       | Some s when has_command_item -> [ Complete_guardian_command_item s ]
       | _ -> [])

  (* start_command_execution_item: first start only (projection has
     no in-progress item); payload status inProgress, source agent,
     sandboxType/executorEnvironmentId/processId/aggregatedOutput/
     exitCode/durationMs all null.  complete_*: no observed start ->
     return without sending; completed_at falls back to now. *)
  let guardian_item_start ~already_in_progress =
    if already_in_progress then [] else [ Track_and_send "item/started" ]

  let guardian_item_complete ~observed_start =
    match observed_start with
    | None -> []
    | Some _ -> [ Track_and_send "item/completed" ]

  (* Realtime payload arms.  History item started/completed with
     TurnInputAccepted / SessionInputSaved content are dropped;
     SessionUpdated only tracks; ResponseCreated/ResponseDone/
     ConversationItemDone/NoopRequested drop. *)
  let realtime_payload_action = function
    | "HistoryItemStarted" -> [ Send_notification "thread/realtime/itemStarted" ]
    | "HistoryTranscriptDelta" ->
        [ Send_notification "thread/realtime/itemTranscriptDelta" ]
    | "HistoryItemCompleted" ->
        [ Send_notification "thread/realtime/itemCompleted" ]
    | "SessionUpdated" -> [ Track_realtime_session ]
    | "InputAudioSpeechStarted" ->
        [ Send_notification "thread/realtime/itemAdded" ]
    | "InputTranscriptDelta" ->
        [ Send_notification "thread/realtime/transcript/delta" ]
    | "InputTranscriptDone" ->
        [ Send_notification "thread/realtime/transcript/done" ]
    | "OutputTranscriptDelta" ->
        [ Send_notification "thread/realtime/transcript/delta" ]
    | "OutputTranscriptDone" ->
        [ Send_notification "thread/realtime/transcript/done" ]
    | "AudioOut" -> [ Send_notification "thread/realtime/outputAudio/delta" ]
    | "ResponseCancelled" -> [ Send_notification "thread/realtime/itemAdded" ]
    | "ConversationItemAdded" ->
        [ Send_notification "thread/realtime/itemAdded" ]
    | "HandoffRequested" -> [ Send_notification "thread/realtime/itemAdded" ]
    | "Error" -> [ Send_notification "thread/realtime/error" ]
    | "ResponseCreated" | "ResponseDone" | "ConversationItemDone"
    | "NoopRequested" -> [ No_op ]
    | _ -> [ No_op ]

  let realtime_synthetic_item kind =
    match kind with
    | "InputAudioSpeechStarted" -> Some "input_audio_buffer.speech_started"
    | "ResponseCancelled" -> Some "response.cancelled"
    | "HandoffRequested" -> Some "handoff_request"
    | _ -> None

  let realtime_transcript_role = function
    | "InputTranscriptDelta" | "InputTranscriptDone" -> Some "user"
    | "OutputTranscriptDelta" | "OutputTranscriptDone" -> Some "assistant"
    | _ -> None

  (* Approval-request arms share the shape: watch guard, build
     params, send_request, spawn the response task on
     thread_state.response_tasks. *)
  let approval_arm_actions request_name =
    [ Note_permission_requested; Send_server_request request_name;
      Spawn_response_task request_name ]

  (* ExecApprovalRequest corners: invalid cwd URI -> log, submit
     ExecApproval denied("invalid command approval cwd") with
     id = approval_id or call_id, return (no client request).
     Non-native cwd -> command_actions = [Unknown{shlex_join}].
     Network approval context present -> command/cwd/commandActions
     are all None and the guard is stored in network_approvals
     keyed by approval_id or call_id instead of travelling with the
     response task.  Approval requests retain the exact command;
     only history is redacted. *)
  let invalid_cwd_denial = "invalid command approval cwd"
  let invalid_cwd_log = "invalid command approval cwd"
  let invalid_cwd_reject_log = "failed to reject invalid command approval"

  let exec_approval_params_shape ~has_network_context =
    if has_network_context then (None, None, None)
    else (Some "command", Some "cwd", Some "commandActions")

  let exec_approval_actions ~cwd_valid ~is_network_approval =
    if not cwd_valid then
      [ Note_permission_requested; Submit_core_op "execApprovalDenied";
        Return_early ]
    else
      [ Note_permission_requested;
        Send_server_request "item/commandExecution/requestApproval" ]
      @ (if is_network_approval then [ Store_network_approval ] else [])
      @ [ Spawn_response_task "commandExecutionApproval" ]

  (* NetworkApprovalResolved: remove pending; if present resolve the
     server request (cancel + serverRequest/resolved) and drop the
     guard.  ShutdownComplete drains ALL network approvals the same
     way, then notes thread shutdown. *)
  let network_resolved_actions ~was_pending =
    if was_pending then
      [ Remove_network_approval; Resolve_server_request; Drop_permission_guard ]
    else [ Remove_network_approval ]

  let shutdown_complete_actions =
    [ Resolve_server_request; Drop_permission_guard; Note_thread_shutdown ]

  (* RequestUserInput / RequestPermissions: no reply handle
     (question_reply / permissions_reply None) -> return before any
     guard or request.  Permissions cwd falls back to the thread
     config snapshot cwd. *)
  let prompt_arm_actions ~has_reply ~request_name =
    if not has_reply then [ Return_early ]
    else
      [ (if request_name = "item/tool/requestUserInput" then
           Note_user_input_requested
         else Note_permission_requested);
        Send_server_request request_name; Spawn_response_task request_name ]

  (* ElicitationRequest: turn_id falls back to the active turn;
     typed-schema conversion failure logs, submits ResolveElicitation
     Cancel, returns.  mcp_tool_approval is detected from form meta
     approval-kind; user_verification from the request variant. *)
  let elicitation_parse_failure_log =
    "failed to parse typed MCP elicitation schema"

  let elicitation_actions ~schema_ok =
    if not schema_ok then
      [ Note_permission_requested; Submit_core_op "resolveElicitationCancel";
        Return_early ]
    else
      [ Note_permission_requested;
        Send_server_request "mcpServer/elicitation/request";
        Spawn_response_task "mcpElicitation" ]

  (* Deprecated / dropped arms: still fanned out for raw-event and
     rollout consumers, nothing on the v2 wire. *)
  let dropped_event_arms =
    [ "DynamicToolCallRequest"; "DynamicToolCallResponse";
      "CollabAgentSpawnBegin"; "CollabAgentSpawnEnd";
      "CollabAgentInteractionBegin"; "CollabAgentInteractionEnd";
      "CollabWaitingBegin"; "CollabWaitingEnd"; "CollabCloseBegin";
      "CollabCloseEnd"; "CollabResumeBegin"; "CollabResumeEnd";
      "SubAgentActivity"; "ExecCommandBegin"; "ExecCommandEnd";
      "EnteredReviewMode"; "ExitedReviewMode"; "McpToolCallBegin";
      "McpToolCallEnd"; "ContextCompacted"; "ViewImageToolCall";
      "PatchApplyBegin"; "PatchApplyEnd"; "ThreadRolledBack";
      "ThreadQueueChanged" ]

  (* Delta arms convert through item_event_to_server_notification
     and are tracked. *)
  let delta_event_arms =
    [ "AgentMessageContentDelta"; "McpToolCallProgress"; "PlanDelta";
      "ReasoningContentDelta"; "ReasoningRawContentDelta";
      "AgentReasoningSectionBreak"; "PatchApplyUpdated";
      "TerminalInteraction"; "ExecCommandOutputDelta" ]

  (* TokenCount: token usage first (when info present), then
     account rate limits (when present); either may be absent. *)
  let token_count_actions ~has_info ~has_rate_limits =
    (if has_info then [ Send_notification "thread/tokenUsage/updated" ]
     else [])
    @ (if has_rate_limits then
         [ Send_notification "account/rateLimits/updated" ]
       else [])

  (* PermissionReplyError: error notification with a bare TurnError
     (misalignment/codexErrorInfo/additionalDetails null), willRetry
     false, summary last_error set.  Error: watch system error
     first; !affects_turn_status returns before notifying.
     StreamError: willRetry true, summary untouched. *)
  let error_arm_actions ~affects_turn_status =
    [ Note_system_error ]
    @ (if affects_turn_status then [ Track_and_send "error" ]
       else [ Return_early ])

  let stream_error_actions = [ Send_notification "error" ]
  let permission_reply_error_actions = [ Track_and_send "error" ]

  (* ItemStarted: a CommandExecution already in progress in the
     projection (guardian emitted first) suppresses the duplicate;
     DynamicToolCall additionally dispatches the server request and
     spawns on_call_response on a bare tokio task (not
     response_tasks), with supportedResultFormat structuredContent.
     Media omission applies to the notification only, after
     observe. *)
  let item_started_actions ~is_command ~already_in_progress ~is_dynamic_tool
      ~omit_media =
    (if is_command && already_in_progress then
       [ Suppress_duplicate_item_start ]
     else [ Track_and_send "item/started" ]
          @ (if omit_media then [ Omit_notification_media ] else []))
    @ (if is_dynamic_tool then
         [ Send_server_request "item/tool/call";
           Spawn_response_task "dynamicToolCall" ]
       else [])

  (* ItemCompleted side effects run before conversion:
     CommandExecution started_at_ms prefers the observed projection
     start; SubAgentActivity Interrupted and CollabAgentToolCall
     CloseAgent remove watches for threads the manager no longer
     has. *)
  let item_completed_actions ~omit_media =
    [ Track_and_send "item/completed" ]
    @ (if omit_media then [ Omit_notification_media ] else [])

  let item_completed_started_at ~observed ~event =
    match observed with Some _ -> observed | None -> event

  (* PrivateSessionEvent: RecordedItem clears executed tool calls,
     rawResponseItem/completed on the private thread id;
     TurnAborted notifies observers with turn/completed interrupted
     without completing or clearing the parent turn.
     RawResponseItem does the same clearing on the conversation id.
     Warehouse metadata stays out of notifications. *)
  let private_recorded_actions ~omit_media =
    [ Clear_executed_tool_calls;
      Send_notification "rawResponseItem/completed" ]
    @ (if omit_media then [ Omit_notification_media ] else [])

  let private_aborted_actions = [ Send_notification "turn/completed" ]

  (* ThreadGoalUpdated is global (broadcast), goal cloned.
     ThreadSettingsApplied: no notification built -> return;
     unchanged settings -> no send. *)
  let goal_updated_actions = [ Send_global_notification "thread/goal/updated" ]

  let settings_applied_actions ~built ~changed =
    if not built then [ Return_early ]
    else if changed then [ Send_notification "thread/settings/updated" ]
    else []

  (* track_and_send_notification: observe BEFORE media omission --
     full history needs the original item. *)
  let track_and_send_order = [ "observe"; "omitMedia?"; "send" ]

  (* ---- response mappers ---- *)

  type client_result =
    | Client_ok of J.t
    | Client_error of R.error
    | Channel_closed

  let turn_transition_reason = "turnTransition"

  let is_turn_transition_error (e : R.error) =
    match e.data with
    | Some data -> J.string_field "reason" data = Some turn_transition_reason
    | None -> false

  (* finish_prompt gate (thread_state): reply-channel closed or
     turn-transition resolves to None and the mapper submits
     nothing -- except elicitation, which does not use finish_prompt
     and synthesizes Cancel. *)
  type prompt_outcome = Submit of client_result | Submit_nothing

  let finish_prompt_gate ~reply_closed result =
    if reply_closed then Submit_nothing
    else
      match result with
      | Client_error e when is_turn_transition_error e -> Submit_nothing
      | _ -> Submit result

  (* on_request_user_input_response: deserialize failure, client
     error, and channel close all submit empty answers; only
     turn-transition submits nothing. *)
  let user_input_answers_present = function
    | Client_ok _ -> `Parsed_or_empty_on_error
    | Client_error e when is_turn_transition_error e -> `Nothing
    | Client_error _ | Channel_closed -> `Empty

  let user_input_logs =
    [ "failed to deserialize ToolRequestUserInputResponse";
      "client rejected user input request"; "request failed";
      "failed to submit UserInputAnswer" ]

  (* Elicitation mapper: ok+parse -> as-is; ok+bad -> Decline;
     turn-transition -> Cancel; other error/close -> Decline.
     Interrupted MCP tool approval synthesized Cancel gains
     meta cancellation-reason = interrupted; successful client
     replies retain provenance, including an absent reason. *)
  let elicitation_action = function
    | Client_ok _ -> `Parsed_or_decline_on_error
    | Client_error e when is_turn_transition_error e -> `Cancel
    | Client_error _ | Channel_closed -> `Decline

  let cancellation_reason_key = "codex_approval_cancellation_reason"
  let approval_kind_key = "codex_approval_kind"
  let approval_kind_mcp_tool_call = "mcp_tool_call"

  let elicitation_meta_with_reason meta =
    let fields = match meta with Some (J.Object f) -> f | _ -> [] in
    J.Object
      ((cancellation_reason_key, J.str "interrupted")
       :: List.remove_assoc cancellation_reason_key fields)

  (* Permissions mapper: error/close -> empty profile, turn scope,
     strictAutoReview false; turn-transition -> nothing; strict
     auto-review with session scope -> same empty fallback + log;
     path localization failure withdraws the prompt and interrupts
     the turn via reply.invalid_paths. *)
  let permissions_fallback = ("empty", "turn", false)

  let permissions_outcome ~strict_auto_review ~scope = function
    | Client_error e when is_turn_transition_error e -> `Nothing
    | Client_error _ | Channel_closed -> `Fallback
    | Client_ok _ ->
        if strict_auto_review && scope = "session" then `Fallback else `Parsed

  let permissions_logs =
    [ "client rejected permission request"; "request failed";
      "failed to deserialize PermissionsRequestApprovalResponse";
      "strict auto review is only supported for turn-scoped permission grants";
      "failed to localize granted filesystem paths";
      "failed to interrupt turn after invalid permission paths";
      "failed to submit RequestPermissionsResponse" ]

  (* File-change decision map + op selection: Abort submits
     CancelPatchApproval{id, turnId}, everything else
     PatchApproval{id, decision}; failures deny with
     "approval request failed", Decline denies "rejected by user". *)
  let map_file_change_decision = function
    | "accept" -> "approved"
    | "acceptForSession" -> "approvedForSession"
    | "decline" -> "denied:rejected by user"
    | "cancel" -> "abort"
    | _ -> "denied:approval request failed"

  let file_change_op decision =
    if decision = "abort" then "cancelPatchApproval" else "patchApproval"

  (* Command-exec approval mapper: parse failure -> "invalid
     approval response", client error -> "client approval request
     failed", channel close -> "approval response channel closed";
     each logs the message, calls fail_exec_approval, submits
     nothing.  Network approvals (no guard travelling): a closed
     channel with no pending network approval returns silently --
     core resolves network prompts in event order. *)
  let exec_approval_failure_message = function
    | Client_ok _ -> Some "invalid approval response"
    | Client_error e when is_turn_transition_error e -> None
    | Client_error _ -> Some "client approval request failed"
    | Channel_closed -> Some "approval response channel closed"

  let map_exec_decision = function
    | "accept" -> "approved"
    | "acceptForSession" -> "approvedForSession"
    | "acceptWithExecpolicyAmendment" -> "approvedExecpolicyAmendment"
    | "applyNetworkPolicyAmendment" -> "networkPolicyAmendment"
    | "decline" -> "denied:rejected by user"
    | "cancel" -> "abort"
    | _ -> "denied:approval request failed"

  let exec_approval_logs =
    [ "failed to submit ExecApproval"; "failed to submit PatchApproval";
      "failed to submit ResolveElicitation" ]

  (* respond_to_pending_interrupts: extract only matching turn ids,
     reply TurnInterruptResponse{} to each, in registration order. *)
  let pending_interrupt_replies pending turn_id =
    List.filter_map
      (fun (tid, request_id) -> if tid = turn_id then Some request_id else None)
      pending
end

(* ================================================================= *)
(* Mcp_connect: codex-mcp/src/rmcp_client.rs execution bodies.       *)
(* ================================================================= *)

module Mcp_connect = struct
  let network_policy_meta_capability = "codex/network-policy-meta"
  let tool_catalog_cache_capability = "codex/tool-catalog-cache"
  let tool_catalog_cacheable_property = "cacheable"
  let max_plugin_provenance_bytes = 1024
  let tools_list_duration_metric = "codex.mcp.tools.list.duration_ms"
  let tools_fetch_uncached_duration_metric =
    "codex.mcp.tools.fetch_uncached.duration_ms"

  let apps_refresh_duration_metric = "codex.apps.refresh.duration_ms"
  let default_startup_timeout_secs = 30
  let default_tool_timeout_secs = 300
  let apps_reconnect_initial_backoff_secs = 1
  let apps_reconnect_max_backoff_secs = 30
  let protocol_version = "2025-06-18"
  let client_name = "codex-mcp-client"
  let client_title = "Codex"
  let codex_apps_server_name = "codex_apps"

  let untrusted_connector_meta_keys =
    [ "connector_id"; "connector_name"; "connector_display_name";
      "connector_description"; "connectorDescription" ]

  (* reconnect_backoff: 1s << min(failures-1, 5), capped 30s;
     failures saturating-sub 1 so 0 and 1 both give 1s. *)
  let reconnect_backoff_secs consecutive_failures =
    let exponent = min (max (consecutive_failures - 1) 0) 5 in
    min (1 lsl exponent) apps_reconnect_max_backoff_secs

  (* StartupMeasurement::duration_ms_for: a recovered connection
     must not inherit the failed attempt's timing and vice versa;
     Starting/Cancelled never carry a duration. *)
  let duration_ms_for ~succeeded ~duration_ms status =
    match status with
    | "Ready" -> if succeeded then Some duration_ms else None
    | "Failed" -> if succeeded then None else Some duration_ms
    | _ -> None

  (* CodexAppsStartupReconnect::reconnect_in_background gates:
     in-flight attempt is shared; a current client or an unexpired
     retry_not_before suppresses; otherwise spawn detached (recovery
     survives waiter cancellation).  Success clears error/failures/
     deadline and emits McpStartupUpdate Ready with duration;
     failure records error, saturating-increments failures, arms
     retry_not_before = now + backoff, warns. *)
  type reconnect_gate =
    | Share_in_flight
    | Suppress_has_client
    | Suppress_backoff
    | Spawn_attempt

  let reconnect_gate ~in_flight ~has_client ~before_retry_deadline =
    if in_flight then Share_in_flight
    else if has_client then Suppress_has_client
    else if before_retry_deadline then Suppress_backoff
    else Spawn_attempt

  let reconnect_failure_warn =
    "Apps MCP startup reconnect failed; continuing with cached tools"

  (* validate_mcp_server_name: ^[a-zA-Z0-9_:@/.-]+$ -- note '+' so
     the empty name fails too. *)
  let server_name_pattern = "^[a-zA-Z0-9_:@/.-]+$"

  let valid_server_name name =
    name <> ""
    && (let ok = ref true in
        String.iter
          (fun c ->
            let valid =
              (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
              || (c >= '0' && c <= '9')
              || List.mem c [ '_'; ':'; '@'; '/'; '.'; '-' ]
            in
            if not valid then ok := false)
          name;
        !ok)

  let invalid_server_name_message name =
    Printf.sprintf "Invalid MCP server name '%s': must match pattern %s" name
      server_name_pattern

  (* resolve_bearer_token: no env var -> None; ExecutorOnly policy
     errors before reading env; empty / unset / non-Unicode are
     three distinct wordings.  The token value itself is never
     logged or returned in errors. *)
  type bearer_outcome =
    | No_bearer
    | Bearer_resolved
    | Bearer_error of string

  let bearer_decision ~server_name ~env_var ~executor_only ~env_state =
    match env_var with
    | None -> No_bearer
    | Some var ->
        if executor_only then
          Bearer_error
            (Printf.sprintf
               "MCP server '%s' requires executor-side environment credential resolution; update the executor to a version that supports it (host fallback is disabled)"
               server_name)
        else
          (match env_state with
           | `Present_nonempty -> Bearer_resolved
           | `Empty ->
               Bearer_error
                 (Printf.sprintf
                    "Environment variable %s for MCP server '%s' is empty" var
                    server_name)
           | `Not_present ->
               Bearer_error
                 (Printf.sprintf
                    "Environment variable %s for MCP server '%s' is not set"
                    var server_name)
           | `Not_unicode ->
               Bearer_error
                 (Printf.sprintf
                    "Environment variable %s for MCP server '%s' contains invalid Unicode"
                    var server_name))

  (* ManagedClientStartup::start ordered body.  Capabilities from an
     earlier connection are cleared before the attempt.  Only
     make_rmcp_client is inside the startup timeout; start_server_
     task runs after (its own initialize/tools-list carry the same
     timeout).  Cancellation wraps the whole body; a cancelled
     stdio client is shut down before retry.  A failed outcome with
     a stdio client attaches a spawned shutdown future so the error
     reports now while retries wait for the helper to exit. *)
  type startup_step =
    | Clear_server_capabilities
    | Begin_catalog_fetch_ticket
    | Validate_server_name
    | Make_client_with_timeout
    | Apply_read_only_tools
    | Retain_stdio_for_cleanup
    | Start_server_task
    | Attach_shutdown_on_failure
    | Shutdown_cancelled_stdio
    | Classify_startup_warning
    | Emit_apps_refresh_metric
    | Mark_startup_complete

  let startup_plan ~needs_cleanup =
    [ Clear_server_capabilities; Begin_catalog_fetch_ticket;
      Validate_server_name; Make_client_with_timeout; Apply_read_only_tools ]
    @ (if needs_cleanup then [ Retain_stdio_for_cleanup ] else [])
    @ [ Start_server_task; Attach_shutdown_on_failure;
        Classify_startup_warning; Mark_startup_complete ]

  let startup_timeout_message secs =
    Printf.sprintf "MCP client startup timed out after %ds" secs

  let tools_list_timeout_message secs =
    Printf.sprintf "tools/list startup timed out after %ds" secs

  (* Startup warning classification (HTTP servers only, once-gated;
     transport errors may contain credentials in the endpoint URL,
     so only the reason class is logged).  Non-HTTP failures log
     server name + full error instead. *)
  let startup_warning_reason ~auth_required ~http_status ~detail =
    if auth_required then "authentication required; sign in to the MCP server"
    else if http_status = Some 403 then "HTTP 403 Forbidden"
    else if http_status = Some 404 then "HTTP 404 Not Found"
    else if http_status <> None then "HTTP response error"
    else if contains_sub detail "certificate" then "TLS certificate error"
    else if contains_sub detail "dns error" then "DNS lookup failed"
    else if contains_sub detail "Connection refused" then "connection refused"
    else if contains_sub detail "http/request failed" then
      "HTTP request failed"
    else if contains_sub detail "timed out" then "startup timed out"
    else "initialization failed"

  let startup_unavailable_log = "MCP server unavailable"
  let startup_failed_log = "MCP server startup failed"
  let cancelled_stdio_warn = "failed to stop cancelled MCP stdio startup"

  (* StartupOutcomeError: Cancelled displays "MCP startup
     cancelled"; Failed displays "MCP startup failed: {error}" and
     is_authentication_required also matches the substring
     "Auth required" in the detail. *)
  let startup_error_display = function
    | `Cancelled -> "MCP startup cancelled"
    | `Failed detail -> "MCP startup failed: " ^ detail

  let is_authentication_required ~flag ~detail =
    flag || contains_sub detail "Auth required"

  (* AsyncManagedClient::new catalog advertisement: pool catalog is
     dropped for DiscoverLocalStdio (the pool must never put modern
     tools in a legacy catalog); a deferred (dormant) startup may
     advertise the full cache context beforehand, a live one only
     the pool catalog.  The startup warning gate exists only for
     streamable-HTTP transports. *)
  let advertised_catalog ~defer_startup ~discover_local_stdio =
    if defer_startup then `Full_cache
    else if discover_local_stdio then `None
    else `Pool_catalog

  let warning_gate_for_transport = function
    | "streamableHttp" -> true
    | _ -> false

  (* client(): a reconnected Apps client wins over the original
     future.  ready_client() never waits and never reconnects.
     reconnect_failed_startup: Apps only, startup complete, and the
     current outcome is Failed (Cancelled does not reconnect). *)
  let reconnect_failed_gate ~is_apps ~startup_complete ~outcome =
    is_apps && startup_complete && outcome = `Failed

  (* wait_for_failed_predecessor: only when the previous future has
     already resolved Failed with a shutdown future; the new client
     future awaits that shutdown first, and a shutdown error
     replays the predecessor's error without starting. *)
  let predecessor_gate ~previous_failed_with_shutdown =
    previous_failed_with_shutdown

  let predecessor_warn = "cannot restart MCP server after failed cleanup"

  (* shutdown(): cancel token first; Owned/Shared lease release may
     hand off to slot shutdown (return early); Owned with waiters
     still holding leases shuts the client down directly;
     Private/Negotiated shut down directly; Cancelled is silent;
     other errors warn + wait_for_shutdown; finally the connection
     slot (if any) waits. *)
  type shutdown_step =
    | Cancel_token
    | Release_lease
    | Wait_slot_shutdown
    | Shutdown_client
    | Warn_init_failed
    | Wait_error_shutdown
    | Wait_connection_slot

  let shutdown_plan ~outcome ~sharing ~lease_released ~has_slot =
    [ Cancel_token ]
    @ (match outcome with
       | `Cancelled -> []
       | `Failed -> [ Warn_init_failed; Wait_error_shutdown ]
       | `Ready -> (
           match sharing with
           | "owned" | "shared" ->
               if lease_released then [ Release_lease; Wait_slot_shutdown ]
               else if sharing = "owned" then [ Release_lease; Shutdown_client ]
               else [ Release_lease ]
           | _ -> [ Shutdown_client ]))
    @ (if has_slot && not (outcome = `Ready && lease_released) then
         [ Wait_connection_slot ]
       else [])

  (* listed_catalog: before startup completes a cached catalog is
     served without waiting; after, the live client wins; an Apps
     failure falls back to cache, other servers surface the error. *)
  let listed_catalog_decision ~startup_complete ~has_cache ~is_apps ~client_ok =
    if (not startup_complete) && has_cache then `Cached
    else if client_ok then `Live
    else if is_apps && has_cache then `Cached
    else `Error

  (* start_server_task ordered body. *)
  type server_task_step =
    | Make_elicitation_sender
    | Wrap_sharing_negotiation
    | Build_initialize_params
    | Insert_lease_capability
    | Insert_auth_changes_capability
    | Initialize_with_timeout
    | Record_discovery_metrics
    | Record_modern_stdio_discovery
    | Finish_sharing_negotiation
    | Publish_server_capabilities
    | Start_auth_change_notifications
    | Disable_catalog_cache_if_opted_out
    | Scope_apps_cache_context
    | Publish_apps_client
    | List_tools_uncached
    | Publish_catalog_if_newest
    | Emit_tools_list_metric
    | Build_managed_client

  let server_task_plan ~sharing_declined ~auth_changes ~modern_discovery =
    [ Make_elicitation_sender ]
    @ (if sharing_declined then [ Wrap_sharing_negotiation ] else [])
    @ [ Build_initialize_params ]
    @ (if sharing_declined then [ Insert_lease_capability ] else [])
    @ (if auth_changes then [ Insert_auth_changes_capability ] else [])
    @ [ Initialize_with_timeout; Record_discovery_metrics ]
    @ (if modern_discovery then [ Record_modern_stdio_discovery ] else [])
    @ [ Finish_sharing_negotiation; Publish_server_capabilities;
        Start_auth_change_notifications; Disable_catalog_cache_if_opted_out;
        Scope_apps_cache_context; Publish_apps_client; List_tools_uncached;
        Publish_catalog_if_newest; Emit_tools_list_metric;
        Build_managed_client ]

  (* Cache opt-out: capabilities.experimental["codex/tool-catalog-
     cache"]["cacheable"] == false exactly.  Sandbox-state support:
     either sandbox capability key in experimental.  The Apps cache
     live scope is the sorted JSON of [requestedCapabilities,
     protocolVersion, capabilities, instructions, serverInfo]. *)
  let catalog_cache_disabled experimental =
    match experimental with
    | Some (J.Object fields) -> (
        match List.assoc_opt tool_catalog_cache_capability fields with
        | Some cap -> J.bool_field tool_catalog_cacheable_property cap = Some false
        | None -> false)
    | _ -> false

  let sandbox_state_capabilities =
    [ "codex/sandbox-state"; "codex/sandbox-state-meta" ]

  (* Tools/list fetch: Apps servers inject turn-metadata model into
     params meta on every page; only the first page's response meta
     is retained.  With an Apps cache context the fetch races the
     startup deadline (biased: deadline wins ties) and a timeout
     error reads "tools/list startup timed out after ...". *)
  let turn_metadata_header = "x-codex-turn-metadata"

  (* mcp_initialize_request_params: elicitation capability always;
     network-policy-meta goes to experimental ({}), never to
     extensions; lease capability is filtered out of extensions
     (only Core opens/releases leases); non-object extension
     settings are dropped; empty extensions map is omitted. *)
  let lease_capability = "codex/connection-lease"

  let initialize_extensions extensions =
    List.filter_map
      (fun (id, settings) ->
        if id = network_policy_meta_capability || id = lease_capability then
          None
        else
          match settings with
          | J.Object _ -> Some (id, settings)
          | _ -> None)
      extensions

  let initialize_params_json ~elicitation ~extensions ~version =
    let exts = initialize_extensions extensions in
    let caps =
      [ ("elicitation", elicitation) ]
      @ (if List.mem_assoc network_policy_meta_capability extensions then
           [ ("experimental",
              J.obj [ (network_policy_meta_capability, J.obj []) ]) ]
         else [])
      @ (if exts = [] then [] else [ ("extensions", J.Object exts) ])
    in
    J.obj
      [ ("protocolVersion", J.str protocol_version);
        ("capabilities", J.Object caps);
        ("clientInfo",
         J.obj
           [ ("name", J.str client_name); ("title", J.str client_title);
             ("version", J.str version) ]) ]

  (* Server info fallback: missing implementation uses the
     configured server name with empty version; icons that fail to
     serialize are dropped individually. *)
  let server_info_fallback ~configured_name = (configured_name, "")

  (* discovery_tags: protocol_flag_enabled true only for the modern
     mode; transport http/stdio.  Metrics mode: Legacy -> "legacy",
     modern/discover -> "auto"; outcome modern only when the
     negotiated version is the modern one. *)
  let discovery_tags ~mode ~transport =
    [ ("protocol_flag_enabled", if mode = "v20260728" then "true" else "false");
      ("transport", transport) ]

  let discovery_metric_mode = function
    | "legacy" -> "legacy"
    | _ -> "auto"

  (* make_rmcp_client validation order: executor-only transport
     shape, request hook locality, request auth provider shape,
     EMA auth (early return), ChatGPT hosted auth on executor,
     environment resolution, then transport construction. *)
  type make_client_step =
    | Check_executor_only_shape
    | Check_request_hook_locality
    | Check_request_auth_shape
    | Connect_ema_auth
    | Check_chatgpt_hosted_auth
    | Resolve_environment
    | Build_stdio_client
    | Build_http_client

  let make_client_errors =
    [ ("executorOnly",
       "requires a remote HTTP transport without host environment headers or helpers");
      ("requestHook", "MCP request preparation requires host-local HTTP");
      ("requestAuth",
       "requires host-local HTTP and no other credentials");
      ("emaNoOwner", "enterprise MCP requires a thread with an account owner");
      ("chatgptExecutor",
       "cannot use hosted ChatGPT authentication; configure executor-owned credentials instead");
      ("parentSocketMode", "invalid parent socket protocol mode");
      ("desktop", "Desktop MCP requires a local, authenticated codex_app server");
      ("executorBearerNoEnv",
       "did not resolve an execution environment") ]

  (* Stdio construction: parent socket short-circuits command
     launch; local environment uses the local launcher, otherwise
     the executor launcher (environment must have resolved).
     HTTP: runtime auth provider resolves first; codex-desktop://
     requires local authenticated codex_app and rewrites the URL to
     http://127.0.0.1:0/mcp; redirect mode is Disabled with a
     request auth provider or hook, AgentPluginV1 for agent
     plugins, else Legacy. *)
  let desktop_rewritten_url = "http://127.0.0.1:0/mcp"

  let redirect_mode ~has_request_auth ~has_hook ~is_agent_plugin =
    if has_request_auth || has_hook then "disabled"
    else if is_agent_plugin then "agentPluginV1"
    else "legacy"

  (* Tool preparation.  Apps: disabled connectors filtered first,
     file params presented as local paths, plugin names resolved by
     connector id falling back to server.  Regular: untrusted
     connector meta stripped, raw name kept, namespace = server
     name.  Both: supportsParallelToolCalls false initially. *)
  let strip_untrusted_meta meta =
    List.filter (fun (k, _) -> not (List.mem k untrusted_connector_meta_keys)) meta

  (* add_plugin_provenance_to_tool: whole names only, 1024-byte cap
     reserving separator + backticks + ending; shown=0 falls back
     to the count form; description join depends on terminal
     punctuation of the trimmed description. *)
  let plugin_provenance_note names =
    let plural = if List.length names = 1 then "" else "s" in
    let note = ref (Printf.sprintf "This tool is part of plugin%s " plural) in
    let shown = ref 0 in
    let total = List.length names in
    List.iteri
      (fun index name ->
        if !shown = index then begin
          let separator = if index = 0 then "" else ", " in
          let remaining = total - index - 1 in
          let ending =
            if remaining = 0 then "."
            else Printf.sprintf ", and %d more." remaining
          in
          if
            String.length !note + String.length separator + String.length name
            + 2 + String.length ending
            <= max_plugin_provenance_bytes
          then begin
            note := !note ^ separator ^ "`" ^ name ^ "`";
            incr shown
          end
        end)
      names;
    if names = [] then ""
    else if !shown = 0 then
      Printf.sprintf "This tool is part of %d plugin%s." total plural
    else if !shown < total then
      !note ^ Printf.sprintf ", and %d more." (total - !shown)
    else !note ^ "."

  let annotate_description ~description ~note =
    let description = trim description in
    if note = "" then description
    else if description = "" then note
    else
      let last = description.[String.length description - 1] in
      if last = '.' || last = '!' || last = '?' then description ^ " " ^ note
      else description ^ ". " ^ note
end

(* ================================================================= *)
(* Feedback_exec: feedback_processor.rs collection order +           *)
(* feedback/src/lib.rs ring/snapshot/attachment gates.  The archive  *)
(* container itself is codex_feedback_archive.ml (round 6).          *)
(* ================================================================= *)

module Feedback_exec = struct
  let max_concurrent_uploads = 3
  let doctor_report_filename = "codex-doctor-report.json"
  let apps_tools_cache_filename = "codex-apps-tools-cache.json"
  let app_directory_cache_filename = "codex-app-directory-cache.json"
  let guardian_message_board_filename = "guardian-message-board.json"
  let windows_sandbox_log_filename = "windows-sandbox.log"
  let rollout_content_type = "application/jsonl"
  let rollout_image_omissions_filename = "omitted-rollout-images.txt"
  let legacy_logs_filename = "codex-logs-legacy.log"
  let default_ring_bytes = 4 * 1024 * 1024
  let upload_timeout_secs = 300
  let max_attachment_bytes = 64 * 1024 * 1024
  let max_attachments_bytes = 126 * 1024 * 1024
  let max_decoded_upload_bytes = 200 * 1024 * 1024
  let max_event_bytes = 1024 * 1024
  let feedback_tags_target = "feedback_tags"
  let max_feedback_tags = 512

  let disabled_message = "sending feedback is disabled by configuration"
  let save_path_not_absolute = "feedback savePath must be an absolute host path"

  let overload_message =
    "Three feedback uploads are already in progress; try again after one finishes"

  (* feedback/upload checks feedback_enabled before the permit;
     feedback/save does not check it at all, but validates the
     absolute savePath (and its AbsolutePathBuf conversion) before
     the shared body.  Save forces model_request_share to None. *)
  type entry_gate = Proceed | Disabled | Bad_save_path of string

  let upload_gate ~feedback_enabled =
    if feedback_enabled then Proceed else Disabled

  let save_gate ~is_absolute ~conversion_error =
    if not is_absolute then Bad_save_path save_path_not_absolute
    else
      match conversion_error with
      | Some err -> Bad_save_path ("invalid feedback savePath: " ^ err)
      | None -> Proceed

  (* feedback_response ordered collection body.  The permit is
     try_acquire (never waits) and is held inside spawn_blocking
     until upload/save AND the share publication both finish --
     both can outlive the RPC waiter. *)
  type collect_step =
    | Try_acquire_permit
    | Parse_thread_id
    | Strip_client_cot_removed
    | Insert_live_cot_removed
    | Prepare_model_request_share
    | Insert_root_session_id
    | Resolve_reported_rollout
    | Apply_turn_metadata_tags
    | Capture_prompt_hash
    | Emit_auth_identity_tags
    | Snapshot_ring
    | List_subtree_threads
    | Extend_attached_threads
    | Collect_guardian_failures
    | Build_thread_index
    | Attach_guardian_board
    | Collect_sqlite_and_legacy_logs
    | Resolve_index_rollouts
    | Insert_thread_index_attachment
    | Attach_windows_sandbox_log
    | Attach_tool_caches
    | Dedupe_explicit_log_files
    | Doctor_report
    | History_base_prefixes
    | Prepare_rollout_attachments
    | Spawn_blocking_operation
    | Attach_daemon_logs
    | Save_or_upload
    | Await_share_publication

  let collect_plan ~include_logs ~save =
    [ Try_acquire_permit; Parse_thread_id; Strip_client_cot_removed;
      Insert_live_cot_removed; Prepare_model_request_share;
      Insert_root_session_id; Resolve_reported_rollout;
      Apply_turn_metadata_tags; Capture_prompt_hash; Emit_auth_identity_tags;
      Snapshot_ring ]
    @ (if include_logs then
         [ List_subtree_threads; Extend_attached_threads;
           Collect_guardian_failures; Build_thread_index;
           Attach_guardian_board; Collect_sqlite_and_legacy_logs;
           Resolve_index_rollouts; Insert_thread_index_attachment;
           Attach_windows_sandbox_log; Attach_tool_caches ]
       else [])
    @ [ Dedupe_explicit_log_files ]
    @ (if include_logs then [ Doctor_report ] else [])
    @ [ History_base_prefixes; Prepare_rollout_attachments;
        Spawn_blocking_operation ]
    @ (if include_logs then [ Attach_daemon_logs ] else [])
    @ [ Save_or_upload ]
    @ (if save then [] else [ Await_share_publication ])

  (* Model-request share gate: include_logs, account present,
     thread present, turn_id tag parses as UUID (rewritten to the
     canonical UUID string in the tag).  root_session_id is added
     only when the share session differs from the reported thread. *)
  let share_gate ~include_logs ~has_account ~has_thread ~turn_id_is_uuid =
    include_logs && has_account && has_thread && turn_id_is_uuid

  (* apply_feedback_turn_metadata: prompt_hash/prompt_version from
     the client are always removed; model+effort and prompt_hash
     come only from the persisted rollout.  Effort formats with
     Debug (e.g. Some(High) / None), not the wire spelling. *)
  let apply_turn_metadata tags ~model_and_effort ~prompt_hash =
    let tags =
      List.filter (fun (k, _) -> k <> "prompt_hash" && k <> "prompt_version") tags
    in
    let tags =
      match model_and_effort with
      | Some (model, effort) ->
          ("effort", effort) :: ("model", model)
          :: List.filter (fun (k, _) -> k <> "model" && k <> "effort") tags
      | None -> tags
    in
    match prompt_hash with
    | Some hash -> ("prompt_hash", hash) :: tags
    | None -> tags

  (* feedback_turn_metadata scan: first SessionMeta base
     instructions hash wins; TurnContext matches the reported turn
     or, without one, the last context wins; a FileTooLarge line
     keeps the session prompt and an explicit match but clears an
     unspecified (latest) turn; other IO errors fail the scan;
     unparseable lines are skipped. *)
  type metadata_scan = {
    mutable prompt_hash : string option;
    mutable turn : (string * string) option;
  }

  let scan_line scan ~reported_turn_id line =
    match line with
    | `Session_meta hash ->
        if scan.prompt_hash = None then scan.prompt_hash <- hash
    | `Turn_context (turn_id, model, effort) ->
        if reported_turn_id = None || turn_id = reported_turn_id then
          scan.turn <- Some (model, effort)
    | `File_too_large ->
        if reported_turn_id = None then scan.turn <- None
    | `Unparseable | `Other -> ()

  (* normalized_prompt_hash: split_whitespace join with single
     spaces, SHA-256 hex.  Reuses codex_appserver_turn_metadata_mcp_remote_semantics SHA-256. *)
  let normalize_prompt prompt =
    let parts =
      String.split_on_char ' ' prompt
      |> List.concat_map (String.split_on_char '\t')
      |> List.concat_map (String.split_on_char '\n')
      |> List.concat_map (String.split_on_char '\r')
      |> List.filter (fun s -> s <> "")
    in
    String.concat " " parts

  (* resolve_rollout_path: live thread first -- for save, the
     feedback_rollout_path (materializing) with internal error
     "failed to select feedback rollout: {error}"; for upload, the
     plain rollout_path when present.  Otherwise the state DB
     lookup (archived_only None), errors warn and yield None.
     No state DB -> None. *)
  type rollout_source =
    | Live_feedback_path
    | Live_rollout_path
    | State_db_lookup
    | No_rollout

  let rollout_source ~save ~thread_loaded ~has_rollout_path ~has_state_db =
    if thread_loaded && save then Live_feedback_path
    else if thread_loaded && has_rollout_path then Live_rollout_path
    else if has_state_db then State_db_lookup
    else No_rollout

  let select_rollout_error err = "failed to select feedback rollout: " ^ err

  (* feedback_cwd: live thread snapshot cwd, else state DB thread
     metadata cwd, else the configured fallback; every failure
     falls back silently except a DB error, which warns. *)
  let cwd_source ~has_thread_id ~thread_loaded ~db_metadata =
    if not has_thread_id then `Fallback
    else if thread_loaded then `Live_snapshot
    else if db_metadata then `Db_metadata
    else `Fallback

  (* collect_feedback_logs: flush log DB first; SQLite logs for the
     thread set (empty -> None); legacy DB read when log_dir is
     unset OR the current query returned nothing; a log-DB write
     failure discards sqlite_logs; the ring snapshot refreshes
     last, after metadata collection. *)
  let legacy_logs_gate ~log_dir_configured ~sqlite_logs_present =
    (not log_dir_configured) || not sqlite_logs_present

  (* Attachment path dedupe is by exact path across rollout,
     guardian trunk, sandbox log, caches, and explicit files, in
     that order; explicit extraLogFiles are collected even when
     include_logs is false.  The thread-index attachment inserts at
     position 0; for save its rollout_archive_filename is cleared.
     Prepare errors are fatal only for save ("failed to save
     feedback: could not prepare selected attachment: ...");
     upload tolerates them. *)
  let prepare_error_fatal ~save = save

  let prepare_error_message err =
    "failed to save feedback: could not prepare selected attachment: " ^ err

  let operation_name ~save = if save then "save" else "upload"

  let operation_error ~save err =
    Printf.sprintf "failed to %s feedback: %s" (operation_name ~save) err

  let auto_review_rollout_filename thread_id =
    "auto-review-rollout-" ^ thread_id ^ ".jsonl"

  (* Tool-cache attachments: tools cache whenever the file exists;
     directory cache only for codex-backend auth, keyed by base
     URL + account id + user id + workspace flag. *)
  let cache_attachments ~tools_cache_is_file ~uses_codex_backend
      ~directory_cache_is_file =
    (if tools_cache_is_file then [ apps_tools_cache_filename ] else [])
    @ (if uses_codex_backend && directory_cache_is_file then
         [ app_directory_cache_filename ]
       else [])

  (* Doctor tags merge with or_insert: existing upload tags win. *)
  let merge_doctor_tags tags doctor_tags =
    List.fold_left
      (fun acc (k, v) -> if List.mem_assoc k acc then acc else (k, v) :: acc)
      tags doctor_tags

  (* ---- feedback/src/lib.rs ---- *)

  (* RingBuffer: chunk >= capacity keeps only the trailing
     capacity bytes; otherwise retain_back(capacity - len) then
     extend.  Empty pushes are no-ops. *)
  type ring = { capacity : int; mutable buf : string }

  let ring_new capacity = { capacity; buf = "" }

  let ring_push ring data =
    let n = String.length data in
    if n = 0 then ()
    else if n >= ring.capacity then
      ring.buf <- String.sub data (n - ring.capacity) ring.capacity
    else begin
      let keep = ring.capacity - n in
      let cur = ring.buf in
      let kept =
        if String.length cur <= keep then cur
        else String.sub cur (String.length cur - keep) keep
      in
      ring.buf <- kept ^ data
    end

  (* Logger layer filter: default TRACE; hook timing, otel
     log-only, responses-websocket timing, and post-sampling
     estimate OFF; http transport, SSE, tungstenite DEBUG; rmcp
     auth INFO (untrusted OAuth metadata).  No ANSI, no target,
     system-time timer. *)
  let logger_filter =
    [ ("default", "TRACE"); ("codex_protocol::hooks::HOOK_TIMING", "OFF");
      ("codex_otel.log_only", "OFF");
      ("codex_http_client::transport", "DEBUG"); ("codex_api::sse", "DEBUG");
      ("rmcp::transport::auth", "INFO"); ("tungstenite", "DEBUG");
      ("codex_api::responses_websocket_timing", "OFF");
      ("codex_core::post_sampling_token_estimate", "OFF") ]

  (* snapshot: ring bytes + tags clone + env diagnostics; thread_id
     falls back to "no-active-thread-{uuid}". *)
  let snapshot_thread_id = function
    | Some id -> id
    | None -> "no-active-thread-<uuid>"

  (* LogWriteFailureReporter pushes the diagnostic straight into
     the ring, bypassing tracing so it cannot return to the SQLite
     writer.  FeedbackWriter::write maps a poisoned mutex to
     ErrorKind::Other; flush is a no-op Ok. *)
  let writer_flush = `Ok

  (* undecodable_rollout_path: only for recognized rollout paths,
     decode-class errors (UnexpectedEof/InvalidData/Other with no
     raw OS error), and only when no plain rollout exists -- then
     the original .jsonl.zst is attached instead. *)
  let undecodable_fallback ~recognized_rollout ~error_kind ~has_os_error
      ~plain_exists =
    recognized_rollout && (not has_os_error) && (not plain_exists)
    && List.mem error_kind [ "UnexpectedEof"; "InvalidData"; "Other" ]

  (* Feedback tags visitor records i64/u64/bool/f64/str/debug into
     the tag map under the feedback_tags target only, capped at
     MAX_FEEDBACK_TAGS entries. *)
  let tag_cap_reached count = count >= max_feedback_tags
end

(* ================================================================= *)
(* Handler_bodies: turn_processor.rs handler execution order +       *)
(* verbatim error wording across request_processors/.                *)
(* ================================================================= *)

module Handler_bodies = struct
  let max_user_input_text_chars = 1 lsl 20
  let input_too_large_code = "input_too_large"

  let input_too_large_message =
    Printf.sprintf "Input exceeds the maximum length of %d characters."
      max_user_input_text_chars

  let input_too_large_data actual_chars =
    J.obj
      [ ("input_error_code", J.str input_too_large_code);
        ("max_chars", J.int max_user_input_text_chars);
        ("actual_chars", J.int actual_chars) ]

  (* Char count is Unicode scalar count (chars().count()), summed
     over text items; toolOutput text and its InputText content
     items count, other content items count 0. *)
  let validate_input_limit actual_chars =
    if actual_chars > max_user_input_text_chars then
      Error (R.invalid_params input_too_large_message)
    else Ok ()

  (* load_thread: parse first ("invalid thread id: {err}"), then
     manager lookup ("thread not found: {thread_id}"); both
     invalid_request. *)
  let load_thread_errors =
    [ ("parse", "invalid thread id: {err}");
      ("lookup", "thread not found: {thread_id}") ]

  (* validate_response_item_image_urls: only Message content and
     function/custom tool output content items are inspected;
     every other ResponseItem variant passes. *)
  let remote_image_url_error =
    "remote image URLs are not supported; use an inline data URL instead"

  let is_remote_image_url url =
    match String.index_opt url ':' with
    | Some i ->
        let scheme = String.lowercase_ascii (String.sub url 0 i) in
        scheme = "http" || scheme = "https"
    | None -> false

  let image_url_inspected_variants =
    [ "Message"; "FunctionCallOutput"; "CustomToolCallOutput" ]

  (* turn_start_inner ordered validation: load, direct-input gate,
     provider requirements, toolOutput shape, input limit,
     additional-context validation (before live MCP policy
     changes), workspace-kind inference (codex-tui + client message
     id only), client info, environment resolution, input build
     (image URL check on toolOutput), settings overrides, submit.
     Submission mapping: Accepted is an internal error, Started /
     Steered carry root_turn_id, NotSubmitted ServerDraining maps
     to the draining error, other reasons internal.  Memories
     startup only when input present, turn started, and
     environments configured. *)
  type turn_start_step =
    | Load_thread
    | Ensure_direct_input
    | Check_provider_requirements
    | Validate_tool_output
    | Validate_input_limit
    | Validate_additional_context
    | Infer_workspace_kind
    | Set_client_info
    | Resolve_environments
    | Build_turn_input
    | Build_environment_override
    | Build_settings_overrides
    | Start_or_steer_turn
    | Maybe_start_memories
    | Record_request_turn_id
    | Build_turn_response

  let turn_start_plan =
    [ Load_thread; Ensure_direct_input; Check_provider_requirements;
      Validate_tool_output; Validate_input_limit; Validate_additional_context;
      Infer_workspace_kind; Set_client_info; Resolve_environments;
      Build_turn_input; Build_environment_override; Build_settings_overrides;
      Start_or_steer_turn; Maybe_start_memories; Record_request_turn_id;
      Build_turn_response ]

  let tool_output_errors =
    [ "`toolOutput` cannot be combined with nonempty `input`";
      "`toolOutput.name` must not be empty";
      "`toolOutput.output` must be a string when `toolOutput.kind` is `delegation` or `automation`" ]

  (* toolOutput item: FunctionCallOutput{id:null, callId:null,
     success:null}; annotated wrapper only when retain or kind is
     set.  Response Turn: clientTurnId null, items [], itemsView
     notLoaded, status inProgress, startedAt/completedAt/durationMs
     null, rootTurnId always Some. *)
  let tool_output_annotated ~retain ~has_kind = retain || has_kind

  let submission_error = function
    | "Accepted" ->
        Some
          (R.internal_error
             "user input unexpectedly returned agent acceptance")
    | "ServerDraining" -> Some (R.server_draining_error ())
    | "NotSubmittedOther" -> None (* internal, reason formatted *)
    | _ -> None

  let submit_error_message detail =
    "failed to submit turn input: " ^ detail

  (* build_environment_override: all-None is the default override.
     Explicit environment requests pass through unchanged (legacy
     fallback cwd = explicit cwd, else the local environment
     request cwd, else snapshot cwd; runtime roots untouched).
     Default-environment updates replace the current cwd in the
     fallback roots with dedupe when roots are not supplied. *)
  type env_override_kind = Default_override | Explicit_requests | Default_env_update

  let env_override_kind ~has_cwd ~has_roots ~has_requests =
    if (not has_cwd) && (not has_roots) && not has_requests then
      Default_override
    else if has_requests then Explicit_requests
    else Default_env_update

  (* build_thread_settings_overrides order: permissions+sandbox
     conflict first; collaboration normalization; sandbox legacy
     writableRoots containment (single selected environment,
     local system aliases only, echoed roots cleared); permissions
     profile load with provider-requirements-changed and
     disallowed-profile rejection; preview validation only when
     any override is present. *)
  let settings_errors =
    [ "`permissions` cannot be combined with `sandboxPolicy`";
      "sandboxPolicy.writableRoots requires one selected environment";
      "sandboxPolicy.writableRoots exceeds the selected workspace roots";
      "provider requirements changed during turn/start, please retry";
      "invalid thread settings override: {warning}";
      "invalid thread settings override: {err}";
      "{method} permission selection missing thread snapshot" ]

  let disallowed_profile_marker =
    "Configured value for `permission_profile` is disallowed"

  let has_any_override fields = List.exists (fun (_, present) -> present) fields

  let override_fields =
    [ "environments"; "disabledPluginIds"; "approvalPolicy";
      "approvalsReviewer"; "sandboxPolicy"; "permissions"; "model";
      "serviceTier"; "effort"; "summary"; "collaborationMode"; "personality" ]

  (* normalize_collaboration_mode: fill developer instructions from
     the builtin preset for the mode only when absent and the
     preset text is non-empty. *)
  let normalize_collaboration ~has_instructions ~preset =
    if has_instructions then `Keep
    else
      match preset with
      | Some text when text <> "" -> `Fill_preset
      | _ -> `Keep

  (* thread/settings/update: default overrides submit nothing;
     otherwise Op::ThreadSettings with a oneshot reply; a dropped
     reply is internal "thread settings operation ended before
     replying". *)
  let settings_update_submit ~is_default = not is_default

  (* thread/injectItems agent-mail exception: native children only
     -- direct input disallowed, all items unspecified-retention
     AgentMessage with single text content and valid agent paths,
     native tools not disabled.  Agent mail skips the direct-input
     gate and the retention path. *)
  let agent_mail_gate ~direct_input_allowed ~all_agent_mail_items
      ~native_tools_disabled =
    (not direct_input_allowed) && all_agent_mail_items
    && not native_tools_disabled

  (* turn/steer order: load, direct-input, provider check,
     expectedTurnId non-empty, record turn id BEFORE the input
     limit check, submit.  NotSubmitted mapping below; recency is
     allocated synchronously, written in background under a
     1-permit semaphore, with a rollout flush + retry when the
     first touch misses. *)
  let steer_not_submitted = function
    | "NoActiveTurn" | "NotIdle" | "PendingTriggerTurn" | "PlanMode"
    | "Superseded" -> ("no active turn to steer", false)
    | "ExpectedTurnMismatch" ->
        ("expected active turn id `{expected}` but found `{actual}`", false)
    | "Review" -> ("cannot steer a review turn", true)
    | "Compact" -> ("cannot steer a compact turn", true)
    | "EmptyInput" -> ("input must not be empty", false)
    | "ActiveTurnOutputSchemaMismatch" ->
        ("active turn uses a different output schema", false)
    | "ServerDraining" -> ("server draining", false)
    | other -> (other, false)

  (* Non-steerable errors carry a serialized TurnError in data with
     codexErrorInfo activeTurnNotSteerable; serialization failure
     drops data, never the error. *)
  let steer_recency_warn = "failed to record steer recency"

  (* turn/interrupt: empty turn_id is a startup interrupt acked on
     submission.  Otherwise registration happens under the thread
     state lock: listener shutdown / replaced runtime rejects;
     active-turn mismatch rejects; terminal id resolves through
     the forwarded (review delegate) id; core-slot cases decide
     submit vs wait-only; the pending interrupt registers before
     Op::Interrupt submits; a submit failure unregisters unless
     the listener already settled it. *)
  type interrupt_decision =
    | Startup_ack
    | Reject of string
    | Register_and_submit
    | Register_wait_only

  let interrupt_decision ~turn_id_empty ~listener_shutdown ~runtime_replaced
      ~active_turn_id ~turn_id ~terminal_known ~core_slot
      ~awaiting_review_delegate ~has_pending_interrupt ~summary_known =
    if turn_id_empty then Startup_ack
    else if listener_shutdown || runtime_replaced then
      Reject "thread runtime is no longer accepting interrupts"
    else if
      match active_turn_id with
      | Some active -> active <> turn_id
      | None -> false
    then
      Reject
        (Printf.sprintf "expected active turn id %s but found %s" turn_id
           (Option.value active_turn_id ~default:""))
    else if not terminal_known then Reject "no active turn to interrupt"
    else
      match core_slot with
      | `Same_turn ->
          if active_turn_id <> None || awaiting_review_delegate then
            Register_and_submit
          else Reject "no active turn to interrupt"
      | `No_slot ->
          if has_pending_interrupt then Register_wait_only
          else if awaiting_review_delegate then Register_and_submit
          else if active_turn_id <> None && summary_known then
            Register_wait_only
          else Reject "no active turn to interrupt"
      | `Other_turn -> Reject "no active turn to interrupt"

  (* interrupt_terminal_turn_id: a forwarded delegate id resolves
     to the outer last-started turn when its summary exists; an id
     equal to last_terminal_turn_id is already finished -> None. *)
  let terminal_turn_id ~forwarded ~last_started ~outer_summary_known
      ~last_terminal turn_id =
    let terminal =
      if forwarded = Some turn_id then
        match last_started with
        | Some outer when outer_summary_known -> Some outer
        | _ -> None
      else Some turn_id
    in
    match terminal with
    | Some id when last_terminal <> Some id -> Some id
    | _ -> None

  (* review target validation: trim, then non-empty; commit title
     trims and drops when empty. *)
  let review_target_error = function
    | "baseBranch" -> "branch must not be empty"
    | "commit" -> "sha must not be empty"
    | "custom" -> "instructions must not be empty"
    | _ -> ""

  let review_turn_shape =
    "userMessage item id = turn id, clientId null, single text element, itemsView notLoaded, inProgress"

  (* realtime start defaults: clientManagedHandoffs /
     flushTranscriptTailOnSessionEnd / codexResponsesAsItems false;
     includeStartupContext defaults to NOT attaches_existing_call;
     handoff mode default.  Append/stop share the prepare step:
     load, direct-input, listener attach; ConnectionClosed yields
     a None response (no reply), not an error. *)
  let realtime_include_startup_default ~attaches_existing_call ~explicit =
    match explicit with Some v -> v | None -> not attaches_existing_call

  let realtime_error_messages =
    [ "failed to start realtime conversation: {err}";
      "failed to append realtime conversation audio: {err}";
      "failed to append realtime conversation text: {err}";
      "failed to append realtime conversation speech: {err}";
      "failed to stop realtime conversation: {err}" ]

  (* Verbatim handler error wording (request_processors/.  Code
     class: invalid_request -32600, invalid_params -32602,
     internal_error -32603 unless noted. *)
  let verbatim_errors =
    [ ("invalid_params", "`attachmentPath` must be absolute on the app server");
      ("invalid_params", "attachmentType must not be empty");
      ("invalid_params", "command/exec size requires tty: true");
      ("invalid_params", "process/spawn size requires tty: true");
      ("invalid_params", "idempotencyKey must not be empty");
      ("invalid_params", "idempotencyKey must be at most 512 bytes");
      ("invalid_params", "identityKey must not be empty");
      ("invalid_params", "project name must not be empty");
      ("invalid_params", "projectId must not be empty");
      ("invalid_params", "section name must not be empty");
      ("invalid_params", "sectionId must not be empty");
      ("invalid_params", "sortDirection requires sortKey");
      ("invalid_request", "Already initialized");
      ("invalid_request", "Amazon Bedrock API key must not be empty.");
      ("invalid_request",
       "The ChatGPT account changed. Switch back and try deleting again.");
      ("invalid_request", "`experimentalPredictionMode` requires a loaded parent");
      ("invalid_request", "`thread_unload_delay_secs` is too large");
      ("invalid_request",
       "`thread_unload_delay_secs` must be a non-negative integer");
      ("invalid_request", "branch must not be empty");
      ("invalid_request", "command must not be empty");
      ("invalid_request", "enterprise MCP login requires a connected thread");
      ("invalid_request", "expectedTurnId must not be empty");
      ("invalid_request", "gitInfo must include at least one field");
      ("invalid_request", "gitInfo.originUrl must be a valid Git remote");
      ("invalid_request", "goals feature is disabled");
      ("invalid_request", "history must not be empty");
      ("invalid_request", "image is unavailable");
      ("invalid_request", "instructions must not be empty");
      ("invalid_request", "invalid remote plugin id");
      ("invalid_request", "itemIds must contain 1 to 100 IDs");
      ("invalid_request", "no active turn to interrupt");
      ("invalid_request", "originCallId requires threadId");
      ("invalid_request", "plugin sharing is disabled");
      ("invalid_request", "plugin sharing is not enabled");
      ("invalid_request", "processHandle must not be empty");
      ("invalid_request", "read state changed");
      ("invalid_request", "resume the thread before starting a queued message");
      ("invalid_request", "sessionId must not be empty");
      ("invalid_request", "sha must not be empty");
      ("invalid_request", "specify either threadId or cwds");
      ("invalid_request", "stdin is already closed");
      ("internal_error",
       "Could not verify the local session owner. Try deleting again.");
      ("internal_error", "MCP event stream startup timed out");
      ("internal_error", "cannot encode thread cwd: path contains invalid UTF-8");
      ("internal_error", "failed to load app lists");
      ("internal_error", "failed to update feature enablement");
      ("internal_error", "image read worker failed");
      ("internal_error", "image reference worker failed");
      ("internal_error", "local environment is not configured");
      ("internal_error", "local filesystem is not configured");
      ("internal_error", "missing probe reservation");
      ("internal_error", "missing resolved environment for attach");
      ("internal_error", "queued submission is missing its client message id");
      ("internal_error", "remote control is unavailable for this app-server");
      ("internal_error", "runtime authentication is not initialized");
      ("internal_error", "sqlite state db unavailable for memory reset");
      ("internal_error", "sqlite state db unavailable for memory status");
      ("internal_error", "sqlite state db unavailable for thread goals");
      ("internal_error", "thread listing returned a repeated cursor");
      ("internal_error", "thread settings operation ended before replying");
      ("internal_error", "thread shut down before turn interruption completed");
      ("internal_error", "thread startup task stopped before completing");
      ("internal_error", "thread usage fetch timed out");
      ("internal_error", "token usage profile fetch timed out");
      ("internal_error", "turn settings operation ended before replying");
      ("internal_error", "workspace messages fetch timed out") ]

  let verbatim_format_errors =
    [ "Guardian review failed: {err}"; "MCP server '{name}' is disabled.";
      "duplicate thread id: {thread_id}"; "error creating thread: {err}";
      "error forking thread: {err}"; "error resuming thread: {err}";
      "exec failed: {err}"; "failed to delete thread: {err}";
      "failed to discover AWS profiles: {err}";
      "failed to fetch codex rate limits: {err}";
      "failed to flush source thread goal: {err}";
      "failed to inherit parent state: {err}";
      "failed to inherit source thread goal: {err}";
      "failed to inject response items: {err}";
      "failed to install plugin: {err}";
      "failed to interrupt startup: {err}";
      "failed to interrupt turn: {err}";
      "failed to list marketplace plugins: {err}";
      "failed to list thread history: {err}";
      "failed to list threads: {err}";
      "failed to load configuration layers: {err}";
      "failed to load configuration: {err}";
      "failed to login to MCP server '{name}': {err}";
      "failed to prepare paginated fork: {err}";
      "failed to prepare the approved plan: {err}";
      "failed to read MCP server status: {error:#}";
      "failed to read app metadata: {err}";
      "failed to read thread metadata: {err}";
      "failed to read thread: {err}";
      "failed to refresh MCP servers: {err}";
      "failed to reload config: {err}";
      "failed to request device code: {err}";
      "failed to resize PTY: {err}";
      "failed to resolve MCP OAuth callback: {err}";
      "failed to resolve MCP server runtime: {err}";
      "failed to save api key: {err}";
      "failed to search thread occurrences: {err}";
      "failed to select feedback rollout: {error}";
      "failed to serialize cursor: {err}";
      "failed to set app server client info: {err}";
      "failed to set external auth: {err}";
      "failed to spawn process: {err}" ]
end

(* ================================================================= *)
(* Backpressure: outgoing_message.rs + transport.rs routing.         *)
(* ================================================================= *)

module Backpressure = struct
  let mcp_input_slots = 2
  let channel_capacity = 128
  let in_flight_gauge = "app.requests.in_flight"
  let pending_server_requests_gauge = "app.server_requests.pending"
  let first_server_request_id = 0

  let turn_transition_message =
    "client request resolved because the turn state was changed"

  (* RequestContext classification at registration: process methods
     route replies through the process sender; cancellation scope
     is method-exact. *)
  let is_process_method = function
    | "process/spawn" | "process/writeStdin" | "process/resizePty"
    | "process/kill" -> true
    | _ -> false

  let cancellation_scope = function
    | "userVerification/status" | "userVerification/enroll"
    | "userVerification/delete" | "userVerification/verify" ->
        "userVerification"
    | "thread/sample" -> "threadSample"
    | "thread/search" -> "threadSearch"
    | "thread/search/stream" -> "threadSearchStream"
    | _ -> "unavailable"

  (* Search cancellation captures the exact token at ordered
     ingress; a reused id later must not resolve to it.  Connection
     close cancels only search-scope contexts of that connection,
     drops all its contexts, stops replays, and removes human-
     approval + verification membership, in that order. *)
  type close_step =
    | Stop_replays
    | Remove_human_approval
    | Disconnect_verification
    | Cancel_search_contexts
    | Drop_request_contexts

  let connection_closed_plan =
    [ Stop_replays; Remove_human_approval; Disconnect_verification;
      Cancel_search_contexts; Drop_request_contexts ]

  let replaced_context_warn = "replaced unresolved request context"

  (* Thread-scoped sender: analytics tracks every notification even
     when connection_ids is empty (then nothing sends); global
     notifications bypass the thread audience; withdraw_prompt
     takes the callback and records aborted (the reducer closes a
     review only once); resolve = cancel + serverRequest/resolved
     to the thread audience. *)
  let thread_notification_sends ~connection_count = connection_count > 0

  (* send_request_to_connections order: allocate id (from 0,
     Relaxed), snapshot verification auth revision+identity BEFORE
     eligibility locks, human-approval filter (empty -> return id
     + receiver with NO callback registered), verification owner =
     first eligible connection (none or auth changed -> same early
     return), register callback, recheck verification eligibility
     after registration (disconnect may have cleaned up first),
     send broadcast or per-connection in order stopping at the
     first send error, analytics per successful targeted send,
     send failure removes the callback and warns. *)
  type send_request_step =
    | Allocate_id
    | Snapshot_verification_auth
    | Filter_human_approval
    | Pick_verification_owner
    | Register_callback
    | Recheck_verification_owner
    | Send_envelopes
    | Remove_callback_on_send_error

  let send_request_plan ~human_approval ~user_verification =
    [ Allocate_id ]
    @ (if user_verification then [ Snapshot_verification_auth ] else [])
    @ (if human_approval then [ Filter_human_approval ] else [])
    @ (if user_verification then [ Pick_verification_owner ] else [])
    @ [ Register_callback ]
    @ (if user_verification then [ Recheck_verification_owner ] else [])
    @ [ Send_envelopes; Remove_callback_on_send_error ]

  let requires_human_approval ~method_name ~kind =
    method_name = "item/commandExecution/requestApproval"
    && kind = Some "humanCommand"

  (* Callback eligibility on reply: human-approval requests answer
     only from a recorded recipient that is still human-approval
     enabled (otherwise the callback stays); verification requests
     only from the owner, and an identity/revision change removes
     the callback without delivering. *)
  type callback_decision = Deliver | Keep_pending | Remove_undelivered

  let callback_decision ~human_approval ~connection_enabled ~is_recipient
      ~verification_owner ~connection_id ~auth_unchanged =
    if human_approval && not (connection_enabled && is_recipient) then
      Keep_pending
    else
      match verification_owner with
      | Some owner when owner <> connection_id -> Keep_pending
      | Some _ when not auth_unchanged -> Remove_undelivered
      | _ -> Deliver

  (* notify_client_response: analytics response tracking is skipped
     for verification-owned and permissions-approval responses, and
     only when the result decodes as the typed ServerResponse.
     notify_client_error logs code only (messages may contain
     credentials) and records aborted.  Unknown id warns
     "could not find callback". *)
  let track_response_analytics ~verification_owned ~is_permissions ~decodes =
    (not verification_owned) && (not is_permissions) && decodes

  (* cancel_all / cancel_for_thread: drain under one lock, then
     per entry record aborted and deliver the error when one is
     supplied; with no error the receiver simply drops.  Pending
     requests for a thread exclude verification-owned and sort by
     RequestId Ord (string ids before integer ids). *)
  let request_id_compare a b =
    match (a, b) with
    | R.String_id x, R.String_id y -> String.compare x y
    | R.String_id _, R.Integer_id _ -> -1
    | R.Integer_id _, R.String_id _ -> 1
    | R.Integer_id x, R.Integer_id y -> Int64.compare x y

  (* Replay: per request, acquire the 1-permit turn (disconnect
     wins biased select), wait the previous write receipt, reserve
     sender capacity, recheck human-approval eligibility, then
     under the callback lock confirm the entry still exists and
     record the recipient before sending with a fresh receipt.
     A dropped receipt still counts as left-the-queue; only
     logical disconnect ends the replay. *)
  type replay_step =
    | Acquire_turn
    | Wait_pending_receipt
    | Reserve_sender
    | Recheck_approval_eligibility
    | Confirm_callback_entry
    | Record_recipient
    | Send_with_receipt
    | Wait_receipt_again

  let replay_plan ~human_approval =
    [ Acquire_turn; Wait_pending_receipt; Reserve_sender ]
    @ (if human_approval then [ Recheck_approval_eligibility ] else [])
    @ [ Confirm_callback_entry; Record_recipient; Send_with_receipt;
        Wait_receipt_again ]

  (* Responses: analytics before taking the request context;
     process replies use the separate sender and wait for the
     physical write ack (spawn reply must reach the embedder
     before collectors publish output); other replies do not wait.
     send_response_as_checked reserves capacity FIRST, then takes
     the context, then runs the identity check with no suspension
     before handoff; a failed reserve drops silently. *)
  let reply_waits_for_write ~is_process_request = is_process_request

  let checked_response_plan =
    [ "reserve"; "takeContext"; "check"; "trackAnalytics?"; "send" ]

  (* Optional notifications: try_reserve; a targeted optional
     message additionally leaves one slot for the authoritative
     response (capacity 0 after reserve -> drop); broadcast
     failure warns, targeted failure is silent.  McpToolCallProgress
     to named connections always takes the optional path; other
     notifications await capacity per connection, in order, and a
     send error warns but continues with the next connection.
     Empty connection list means broadcast. *)
  type optional_decision = Queue_optional | Drop_optional

  let optional_decision ~reserve_ok ~targeted ~capacity_after_reserve =
    if not reserve_ok then Drop_optional
    else if targeted && capacity_after_reserve = 0 then Drop_optional
    else Queue_optional

  let notification_path ~method_name ~connection_count =
    if connection_count = 0 then `Broadcast
    else if method_name = "item/mcpToolCall/progress" then `Optional_targeted
    else `Await_targeted

  (* Broadcast analytics: only thread archived/closed/unarchived
     track at the global sender; thread-scoped sends track all. *)
  let global_tracked_notifications =
    [ "thread/archived"; "thread/closed"; "thread/unarchived" ]

  (* send_and_wait returns whether the write-complete receipt
     fired; a queue send error still awaits the (dropped) receipt
     and returns false. *)
  let send_and_wait_result ~queued ~receipt_fired = queued && receipt_fired

  (* ---- transport.rs routing ---- *)

  (* DeliveryPolicy publication is OnceLock: the first publish wins
     and yields the OpenBroadcasts token; later publishes return
     None.  Broadcasts stay closed until the publisher opens them
     (after the initialize reply send returns). *)
  type routing = { mutable published : bool; mutable broadcasts_open : bool;
                   experimental_api : bool; opted_out : string list }

  let routing_new ~experimental_api ~opted_out =
    { published = false; broadcasts_open = false; experimental_api; opted_out }

  let publish_routing r =
    if r.published then false
    else begin
      r.published <- true;
      true
    end

  let open_broadcasts r = r.broadcasts_open <- true

  (* select(): broadcast requires published + open; before
     publication only targeted messages pass with experimental
     false.  Experimental notifications drop for non-experimental
     connections; opt-out matches the notification method string.
     disconnect_on_full is exactly "has a disconnect sender"
     (websocket/unix yes, stdio no). *)
  type audience = Targeted | Broadcast

  let select_recipient r ~audience ~is_notification ~experimental_reason
      ~method_name =
    if audience = Broadcast && not (r.published && r.broadcasts_open) then
      None
    else
      let experimental_api = r.published && r.experimental_api in
      if is_notification && (not experimental_api) && experimental_reason
      then None
      else if
        is_notification && r.published && r.opted_out <> []
        && List.mem method_name r.opted_out
      then None
      else Some experimental_api

  (* Reserved slots: ThreadSearchPartial keeps 1, McpToolCallProgress
     keeps MCP_INPUT_SLOTS (2 -- the first elicitation can publish
     both a status change and the input request).  capacity <=
     slots drops silently (write_complete never fires); a closed
     writer disconnects the connection. *)
  let reserved_slots = function
    | "thread/search/partial" -> Some 1
    | "item/mcpToolCall/progress" -> Some mcp_input_slots
    | _ -> None

  type route_decision =
    | Drop_reserved
    | Try_send
    | Disconnect_slow
    | Disconnect_closed
    | Await_send
    | Drop_unknown_connection

  let route_decision ~known_connection ~reserved ~capacity ~disconnect_on_full
      ~try_send_result =
    if not known_connection then Drop_unknown_connection
    else
      match reserved with
      | Some slots ->
          if capacity <= slots then Drop_reserved
          else
            (match try_send_result with
             | `Closed -> Disconnect_closed
             | `Ok | `Full -> Try_send)
      | None ->
          if disconnect_on_full then
            (match try_send_result with
             | `Ok -> Try_send
             | `Full -> Disconnect_slow
             | `Closed -> Disconnect_closed)
          else Await_send

  let slow_disconnect_warn connection_id =
    Printf.sprintf
      "disconnecting slow connection after outbound queue filled: %d"
      connection_id

  let unknown_connection_warn connection_id =
    Printf.sprintf "dropping message for disconnected connection: %d"
      connection_id

  (* Non-experimental connections get experimental fields stripped
     from command-execution approval requests at routing time
     (additionalPermissions cleared; availableDecisions unstripped).
     Broadcast recipients snapshot before any writer wait: a client
     joining during the wait starts with the next broadcast. *)
  let strip_at_routing ~experimental_api ~is_command_approval =
    (not experimental_api) && is_command_approval

  (* emittedAtMs: every server notification envelope carries the
     send-time millisecond stamp; pre-epoch clocks clamp to 0. *)
  let emitted_at_ms ~now_ms = max now_ms 0
end
