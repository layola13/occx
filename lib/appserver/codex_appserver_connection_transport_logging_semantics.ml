(* Completeness deepening round 52 (appserver line, dispatch
   round 51): executable decision core for the connection-handling,
   transport, in-process and logging census entries:
   connection_handling_websocket.rs (per-connection handshake and
   response routing, exec-policy configWarning to the requester
   only, capability-token and signed-bearer websocket auth, short
   signing-secret startup refusal, guardian-review cancellation on
   owner disconnect, last-subscribed thread idle unload, idle
   child unload beside observer/message-board connections),
   connection_handling_websocket_unix.rs (SIGINT/SIGTERM/SIGHUP
   drain admission, second-signal force exit, repeated SIGHUP
   keeps waiting, turn/interrupt during drain, automatic
   queue/goal turns stopped by drain),
   connection_handling_stdio_tests.rs (SIGTERM clean exit with
   open pipes, blocked stderr/memory-read shutdown deadline,
   command and child termination on EOF/SIGTERM),
   transport/unix_socket_tests.rs (long rendezvous paths to
   distinct daemons, control-socket upgrade/ping/event forwarding,
   startup-lock serialization, removable-lock WouldBlock and
   dangling-symlink NotFound, private socket file and cleanup,
   Windows directory pinning), in_process.rs (typed v2 request,
   session source, capacity clamp, outbound-router shutdown,
   analytics flush budget, process output/exit/kill under a full
   event queue, shutdown with full request and event queues) and
   logging.rs (submission metadata in persisted/feedback logs,
   credentials kept out of logs, standalone JSON info event, OTel
   headers-helper working directories, SQLite log-metric exports
   without log cycles over HTTP and gRPC, structured tool-call
   timing event) (openai/codex 52baeae).  Pure decisions, gates,
   counts and wire shapes are transcribed; live websocket
   listeners, signal delivery, process trees, the SQLite log
   store, OTel collectors and model turns stay behind these
   decisions.  Overlap registered only: ococ has websocket/auth
   handling but no app-server connection routing, drain admission,
   in-process client or log-metric surface; no ococ code linked.
   Production deviations fixed this round: the unix control
   socket 101 upgrade did not advertise
   x-codex-websocket-max-unfragmented-message-bytes, and the
   stdio transport had no SIGTERM/SIGINT handler, so a signalled
   stdio server died by the signal instead of exiting cleanly. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/connection_handling_websocket.rs", 1242);
    ( "app-server/tests/suite/v2/connection_handling_websocket_unix.rs",
      596 );
    ("app-server/tests/suite/v2/connection_handling_stdio_tests.rs", 320);
    ("app-server-transport/src/transport/unix_socket_tests.rs", 553);
    ("app-server/src/in_process.rs", 1662);
    ("app-server/tests/suite/logging.rs", 979);
  ]

(* ---------- websocket per-connection routing ---------- *)

(* Initialize state is per connection: a request on a connection
   that has not initialized is rejected even if another connection
   has, and the initialize response is request-scoped. *)
type connection_state = { initialized : bool }

let not_initialized_error = (-32600, "Not initialized")

let request_gate connection =
  if connection.initialized then Ok () else Error not_initialized_error

(* Responses route to the requesting connection only; the same
   request id on two connections routes independently. *)
let response_recipients ~requester ~connections =
  List.filter (fun connection -> connection = requester) connections

let same_id_routes_independently = true
let initialize_response_leaks_to_other_connection = false

(* thread/start exec-policy warning: configWarning with this
   summary and the broken rules file name goes to the requester
   only, never broadcast to other connections. *)
let exec_policy_warning_method = "configWarning"

let exec_policy_warning_summary =
  "Error parsing rules; custom rules not applied."

let exec_policy_warning_path_file_name = "broken.rules"
let exec_policy_warning_leaks_to_other_connection = false

(* ---------- websocket auth ---------- *)

(* Capability token: the token file content is trimmed of its
   trailing newline; a missing or wrong bearer is rejected at
   upgrade, the exact token is accepted. *)
let trim_token_file contents =
  let len = String.length contents in
  let rec strip i =
    if i > 0 && (contents.[i - 1] = '\n' || contents.[i - 1] = '\r')
    then strip (i - 1)
    else i
  in
  String.sub contents 0 (strip len)

let capability_token_accepted ~configured ~presented =
  match presented with
  | None -> false
  | Some token -> token = trim_token_file configured

(* Signed bearer: HS256 JWT verified against the shared secret
   with issuer, audience, expiry and not-before checked under the
   configured clock skew; malformed tokens and wrong signatures
   are rejected at upgrade. *)
type signed_bearer_claims = {
  exp : int;
  nbf : int option;
  iss : string;
  aud : string;
  signature_valid : bool;
  malformed : bool;
}

let signed_bearer_accepted ~now ~max_clock_skew_seconds ~issuer ~audience
    claims =
  (not claims.malformed)
  && claims.signature_valid
  && claims.iss = issuer
  && claims.aud = audience
  && claims.exp + max_clock_skew_seconds > now
  &&
  match claims.nbf with
  | None -> true
  | Some nbf -> nbf - max_clock_skew_seconds <= now

(* A signing secret shorter than 32 bytes fails startup before
   the listener binds; stderr carries this fragment. *)
let signed_bearer_min_secret_bytes = 32

let signed_bearer_secret_accepted secret =
  String.length (trim_token_file secret) >= signed_bearer_min_secret_bytes

let short_secret_stderr_fragment = "must be at least 32 bytes"

(* ---------- disconnect and idle unload ---------- *)

(* Owner disconnect cancels its guardian review and releases the
   thread promptly, well before the 30s connection drain timeout:
   a following thread/inject_items from another connection
   succeeds with an empty object. *)
let connection_drain_timeout_seconds = 30
let guardian_review_canceled_on_owner_disconnect = true
let thread_released_before_drain_timeout = true
let inject_items_after_release_result = "{}"

(* The last subscribed thread stays loaded after its owner
   disconnects until the configured unload delay elapses, then
   unloads (thread_unload_delay_secs=2 in the test). *)
let thread_loaded_after_owner_disconnect ~elapsed_seconds
    ~unload_delay_seconds =
  elapsed_seconds < unload_delay_seconds

(* Idle child unload beside observer and message-board
   connections (thread_unload_delay_secs=0): releasing the child
   leaves the parent loaded, releasing the parent only closes the
   parent first and the child still unloads, and an elicitation
   pause holds the child across an idle retry until decremented.
   A held MCP resource read still delivers its response before
   thread/closed. *)
type idle_child_case = Release_child | Release_parent_only | Client_pause

let idle_child_expected_loaded = function
  | Release_child -> [ "parent" ]
  | Release_parent_only -> []
  | Client_pause -> [ "parent" ]

let elicitation_pause_reply ~count =
  (count, count > 0)

let pause_holds_child_across_idle_retry = true
let held_resource_read_response_before_thread_closed = true
let observer_and_board_stay_connected = true
let unsubscribe_reply_status = "unsubscribed"

(* ---------- signal drain (websocket, unix) ---------- *)

type drain_signal = Sigint | Sigterm | Sighup

type drain_action =
  | Begin_drain_wait_for_turns
  | Keep_waiting_for_turns
  | Force_exit

(* First SIGINT/SIGTERM/SIGHUP begins a graceful drain that waits
   for the running turn; a second SIGINT or SIGTERM forces exit
   (still success status) while the turn runs; repeated SIGHUP
   never forces, it keeps waiting. *)
let drain_action ~signal ~already_draining =
  match (signal, already_draining) with
  | _, false -> Begin_drain_wait_for_turns
  | (Sigint | Sigterm), true -> Force_exit
  | Sighup, true -> Keep_waiting_for_turns

let drain_exit_status_success = true
let websocket_disconnects_after_drain_exit = true

(* During drain, admission closes: new turn/thread work rejects
   with -32600 and data reason serverShuttingDown, while reads
   and turn/interrupt are still served. *)
let drain_rejected_methods =
  [
    "turn/start";
    "thread/shellCommand";
    "turn/steer";
    "thread/queue/start";
    "thread/start";
    "thread/fork";
    "thread/resume";
    "thread/delete";
    "thread/settings/update";
    "turn/settings/update";
    "thread/revert";
    "review/start";
  ]

let drain_allowed_methods = [ "thread/read"; "turn/interrupt" ]

let drain_admission method_ =
  if List.mem method_ drain_rejected_methods then
    Error (-32600, "serverShuttingDown")
  else Ok ()

(* Drain also stops automatic turns: a persisted queue entry or a
   goal continuation queued before drain does not start a new
   model request after the running turns finish (2 requests
   total in both cases). *)
type automatic_turn_source = Persisted_queue | Goal_continuation

let automatic_turn_starts_during_drain _source = false
let drain_automatic_turn_model_requests = 2

(* ---------- stdio shutdown ---------- *)

type stdio_shutdown = Eof | Sigterm_shutdown

(* SIGTERM with both pipes open and stdout undrained exits
   cleanly (success), proving the signal is handled rather than
   killing the process before cleanup. *)
let stdio_sigterm_exit_success = true

(* Shutdown terminates commands owned by the local app-server
   and their children, on EOF and on SIGTERM alike, even with a
   large unread fs/readFile response blocking stdout; an
   orphaned zombie counts as exited. *)
let stdio_shutdown_terminates_owned_processes _shutdown = true
let process_state_running state = not (String.length state > 0 && state.[0] = 'Z')

(* When teardown stalls (unread stderr filled by invalid-JSON
   logging, or a memory/status read blocked on a FIFO), shutdown
   is bounded: the process exits with code 1 after allowing at
   least 45s of graceful cleanup and within the 55s deadline.
   The EOF arm first lets the 30s RPC drain finish. *)
let stdio_shutdown_deadline_seconds = 55
let stdio_shutdown_min_grace_seconds = 45
let stdio_shutdown_stalled_exit_code = 1
let stdio_rpc_drain_seconds = 30
let blocked_stderr_invalid_input_bytes = 1024 * 1024

let stdio_stalled_shutdown_outcome ~elapsed_seconds =
  if elapsed_seconds >= stdio_shutdown_min_grace_seconds
     && elapsed_seconds <= stdio_shutdown_deadline_seconds
  then Some stdio_shutdown_stalled_exit_code
  else None

(* ---------- unix control socket ---------- *)

(* Long rendezvous paths connect through distinct short physical
   targets, so two daemons under a 120-char parent stay distinct. *)
let long_path_parent_chars = 120
let long_control_paths_distinct_targets = true

(* The acceptor upgrades to websocket (101), advertises the
   unfragmented cap as the smaller of the frame and message
   limits (tungstenite defaults 16MiB / 64MiB), forwards text
   messages as incoming events on the opened connection id,
   answers ping with a pong carrying the same payload, reports
   the close on the same id, and removes the socket path on
   shutdown. *)
let control_socket_upgrade_status = 101

let max_unfragmented_message_bytes_header =
  "x-codex-websocket-max-unfragmented-message-bytes"

let websocket_default_max_frame_bytes = 16 lsl 20
let websocket_default_max_message_bytes = 64 lsl 20

let advertised_max_unfragmented ~max_frame_size ~max_message_size =
  match (max_frame_size, max_message_size) with
  | Some frame, Some message -> Some (min frame message)
  | Some frame, None -> Some frame
  | None, Some message -> Some message
  | None, None -> None

let ping_reply_payload payload = payload
let control_socket_events_share_connection_id = true
let control_socket_path_removed_on_shutdown = true

(* Startup lock serializes waiters: the second acquirer blocks
   until the first lock drops.  The removable variant never
   blocks: contention is WouldBlock, and a dangling symlink at
   the lock path is NotFound. *)
let startup_lock_waiter_blocks_until_release = true

type removable_lock_outcome = Acquired | Would_block | Not_found

let removable_lock_attempt ~held ~dangling_symlink =
  if dangling_symlink then Not_found
  else if held then Would_block
  else Acquired

(* After bind the socket file is private (0o600) while the
   parent keeps its mode; the physical socket lives in the
   shared daemon directory with a sibling .lock file, cleanup
   removes socket, lock and rendezvous symlink, a directly bound
   forwarded socket is not a verified daemon socket, exactly one
   of two concurrent restarts replaces a dangling rendezvous
   (the other is AddrInUse), and cleanup never removes a
   replacement file at the advertised path. *)
let control_socket_mode = 0o600
let control_socket_parent_mode_preserved = 0o755
let verified_daemon_socket_for_forwarded_bind = None
let concurrent_restart_loser_error = "AddrInUse"
let cleanup_preserves_replacement = true

(* Windows: the socket directory is pinned (rename fails) until
   shutdown cleanup unpins it. *)
let control_socket_directory_pinned_until_shutdown = true

(* ---------- in-process client ---------- *)

let in_process_channel_capacity = 128
let in_process_shutdown_timeout_seconds = 5
let in_process_shutdown_ack_timeout_seconds = 35

(* Capacity is clamped to at least one slot, so zero and one both
   accept an immediate request that does not compete with the
   initialize handshake. *)
let in_process_effective_capacity capacity = max 1 capacity
let immediate_request_competes_with_initialize = false

(* A typed v2 request (config/requirements/read) returns an
   object matching the v2 schema; thread/start carries the
   requested session source (cli/exec) into thread.source. *)
let typed_v2_response_is_object = true

let session_source_wire = function
  | `Cli -> "cli"
  | `Exec -> "exec"

(* Project import delivers project/changed before the import
   reply is observable. *)
let project_changed_before_import_reply = true

(* Outbound-router shutdown does not wait for a retained sender:
   explicit shutdown completes within the shutdown timeout and
   closes the retained sender. *)
let outbound_router_waits_for_retained_sender = false
let retained_sender_closed_after_router_shutdown = true

(* Client shutdown waits out the analytics flush budget: a
   runtime sleeping 2 * shutdown timeout + 24s still completes
   cleanly instead of being abandoned at the first timeout. *)
let analytics_flush_sleep_seconds =
  (2 * in_process_shutdown_timeout_seconds) + 24

let shutdown_waits_for_analytics_flush = true

(* Process output and exit survive a full event queue: the whole
   512KiB payload is delivered before process/exited with code
   0, and a kill after exit promptly reports the handle is no
   longer running.  Unread output (512KiB on each stream) blocks
   neither a resize error nor a subsequent kill. *)
let process_payload_bytes = 128 * 1024 * 4
let process_exit_code_after_full_queue = 0

let process_kill_after_exit_error handle =
  Printf.sprintf "process %S is no longer running" handle

let stalled_output_bytes_per_stream = 524288
let kill_completes_while_output_stalled = true

(* Shutdown completes with full request and event queues:
   capacity + 3 attachment mutations leave the event queue full
   (the first two replies are ready before their update event),
   capacity queued requests fill the command queue, and shutdown
   still finishes within ack + shutdown timeout + 1s. *)
let shutdown_full_queue_attachment_mutations =
  in_process_channel_capacity + 3

let attachment_reply_ready_before_update = true

let shutdown_full_queue_deadline_seconds =
  in_process_shutdown_ack_timeout_seconds
  + in_process_shutdown_timeout_seconds + 1

(* ---------- logging ---------- *)

(* Submission metadata reaches persisted and feedback logs even
   with RUST_LOG=off: one Submission line per operation carrying
   these fields. *)
let submission_log_fields = function
  | "exec_approval" ->
      [ "thread_id="; "id: \""; "turn_id: Some(\""; "decision: denied" ]
  | "approve_guardian_denied_action" ->
      [
        "review_id: \"guardian-review\"";
        "target_item_id: Some(\"guardian-item\")";
        "turn_id: \"guardian-turn\"";
        "status: Denied";
      ]
  | "turn_input" ->
      [
        "approval_policy: Some(OnRequest)";
        "approvals_reviewer: Some(User)";
        "sandbox_policy: Some(read-only)";
      ]
  | _ -> []

let submission_logs_independent_of_stderr_level = true

(* Credentials are used on the wire (bearer, custom header,
   refreshed token, attestation) but never appear in persisted
   or feedback logs; a barrier marker proves earlier queued logs
   were flushed before the leak check. *)
let credential_wire_authorizations =
  [ "bearer_provider"; "initial_token"; "refreshed_token" ]

let credentials_in_persisted_or_feedback_logs = false
let credential_log_barrier = "credential-log-barrier"

let attestation_header token =
  Printf.sprintf {|{"v":1,"s":0,"t":"%s"}|} token

(* Standalone app-server emits this JSON info event on stdio
   shutdown. *)
let standalone_shutdown_event =
  [
    ("level", "INFO");
    ("message", "processor task exited");
    ("exit_reason", "stdio_connection_closed");
    ("remaining_connection_count", "0");
    ("shutdown_forced", "false");
    ("target", "codex_app_server");
  ]

(* OTel headers helper: a user helper runs from CODEX_HOME with
   the managed environment; a managed helper runs from its
   install directory (a same-named decoy in CODEX_HOME never
   runs, even while the managed helper is non-executable and
   reports its start failure).  Helper headers replace the
   static collector auth header and refresh every 100ms. *)
type otel_helper_origin = User_helper | Managed_helper

let otel_helper_working_directory = function
  | User_helper -> "codex_home"
  | Managed_helper -> "install_directory"

let otel_helper_refresh_interval_ms = 100
let otel_helper_header_value = "from-helper"
let otel_helper_static_header_overridden = true
let otel_decoy_helper_runs = false

let managed_helper_start_failure command error =
  Printf.sprintf
    "managed OTel helper %s: headers helper failed to start: %s" command
    error

(* SQLite log-metric exports do not create log cycles: the five
   log-write metrics reach the collector (HTTP 200 and 500, gRPC
   status 0 and 14 alike), then exports go quiet.  Each metric
   records exactly one sample per SQLite write with the
   production dimensions; byte histograms carry explicit bounds
   128 .. 16MiB; entry samples sum to the persisted row count
   and total bytes cover the largest entry. *)
let sqlite_log_metrics =
  [
    ("log_write", "sum");
    ("log_write_duration", "histogram");
    ("log_write_bytes", "histogram");
    ("log_write_entries", "histogram");
    ("log_write_max_entry_bytes", "histogram");
  ]

let sqlite_log_metric_attributes =
  [ ("error", "none"); ("originator", "codex-app-server"); ("status", "success") ]

let sqlite_log_byte_histogram_bounds = (128.0, 16_777_216.0)
let sqlite_log_samples_per_write = 1
let sqlite_log_exports_quiesce _collector_status = true
let grpc_ping_ack_creates_log_cycle = false

(* Structured tool-call timing event: dispatch + handler account
   for total within 1ms of integer truncation, with these fields. *)
let tool_call_event_fields =
  [
    ("level", "INFO");
    ("message", "tool call completed");
    ("event.name", "codex.tool_call");
    ("tool_name", "exec_command");
    ("call_id", "exec-call-1");
    ("tool_source", "direct");
    ("execution_started", "true");
    ("target", "codex_core::tools::parallel");
  ]

let tool_call_timing_consistent ~dispatch_ms ~handler_ms ~total_ms =
  total_ms >= dispatch_ms + handler_ms
  && total_ms - (dispatch_ms + handler_ms) <= 1
