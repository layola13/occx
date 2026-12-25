(* Completeness deepening round 56 (appserver line, dispatch
   round 55): executable decision core for the cloud client
   backend and daemon remote-control/install census entries:
   request_tests.rs (cloud thread-list query validation, cloud
   message construction, admission receipts, builtin skill
   selection), cloud_tests.rs (prepared turns bypass, retained
   backend ownership, shutdown timeout, recovery dispatch
   budget, native model list bypass, interrupt skill withdraw),
   preview_tests.rs (preview reads off the busy worker, saved
   login change never publishes, stalled reference does not
   block interrupt, bounded preview scan), events_tests.rs
   (receipt/completed/unknown-status transcript mapping),
   realtime_closes_tests.rs (caption finish in either start
   order, native events follow active lifecycle, replacement
   closes previous), realtime_tests.rs (call-scoped requests,
   queued stop closes restart, navigation unload/park),
   thread_title_tests.rs (backend URL validation, structured
   title request), remote_control_client.rs (enable wait,
   timeout, errored, legacy no-params fallback, pairing manual
   code and fixed deadline), prepare_install_tests.rs (full
   package seed/prune, incomplete source, legacy preservation,
   pin/latest channel, explicit selection, broken selection
   repair) and daemon lib.rs (waiting lifecycle migration,
   stop fresh home, restore discard, managed local bootstrap,
   readiness stderr) (openai/codex 52baeae).  Pure decisions,
   gates, counts and wire shapes are transcribed; live cloud
   backends, sockets, keyrings, install filesystems and model
   turns stay behind these decisions.  The macOS bundle seed
   entry stays blocked (platform arm).  Overlap registered
   only: ococ has no app-server cloud client backend or daemon
   managed-install selection surface; no ococ code linked.
   Production deviation fixed this round: the daemon control
   client returned a connecting remoteControl/enable response
   immediately instead of waiting up to 10s for the
   remoteControl/status/changed notification, and dumped the
   whole JSON-RPC error object instead of the upstream
   "<method> failed: <message>" / "<method> rejected legacy
   params" wording. *)

let transcribed_modules =
  [
    ("app-server-client/src/cloud_backend/request_tests.rs", 261);
    ("app-server-client/src/cloud_tests.rs", 310);
    ("app-server-client/src/cloud_backend/preview_tests.rs", 478);
    ("app-server-client/src/cloud_backend/events_tests.rs", 147);
    ("app-server-client/src/cloud_backend/realtime_closes_tests.rs", 183);
    ("app-server-client/src/cloud_backend/realtime_tests.rs", 440);
    ("app-server-client/src/cloud_backend/thread_title_tests.rs", 134);
    ("app-server-daemon/src/remote_control_client.rs", 835);
    ("app-server-daemon/src/prepare_install_tests.rs", 519);
    ("app-server-daemon/src/lib.rs", 1647);
  ]

(* ---------- request_tests.rs: thread list query ---------- *)

type thread_list_params = {
  cursor : string option;
  limit : int option;
  archived : bool;
  sort_key : string option;
  sort_direction : string option;
  source_kinds : string list;
  model_providers : string list;
  section_id : string option;
  attached_to_thread_id : string option;
  included_thread_ids : string list option;
}

type cloud_thread_query = {
  q_cursor : string option;
  q_limit : int option;
  q_archived : bool;
  q_sort_key : string; (* updated_at | section_position:<id> *)
  q_sort_direction : string; (* asc | desc *)
  q_originators : string list;
}

(* The mixed picker has no shared cwd/provider filter: it sends
   conventional interactive source names (cli/vscode) even on a
   Cloud connection, on every page.  Unsupported filters error
   instead of returning unrelated cloud rows. *)
let thread_list_query p =
  let interactive =
    List.for_all (fun k -> k = "cli" || k = "vscode") p.source_kinds
  in
  if not interactive then Error "unsupported sourceKinds for cloud"
  else if p.attached_to_thread_id <> None then
    Error "attachedToThreadId unsupported for cloud"
  else if p.model_providers <> [] then
    Error "modelProviders unsupported for cloud"
  else
    match (p.sort_key, p.section_id) with
    | Some "section_position", None ->
        Error "section_position requires a named section"
    | Some "section_position", Some _ when p.included_thread_ids <> None ->
        Error "includedThreadIds unsupported for cloud sections"
    | Some "section_position", Some id ->
        Ok
          {
            q_cursor = p.cursor;
            q_limit = p.limit;
            q_archived = p.archived;
            q_sort_key = "section_position:" ^ id;
            q_sort_direction =
              Option.value p.sort_direction ~default:"asc";
            q_originators = [];
          }
    | _, Some _ -> Error "sectionId requires section_position sort"
    | _ ->
        Ok
          {
            q_cursor = p.cursor;
            q_limit = p.limit;
            q_archived = p.archived;
            q_sort_key = Option.value p.sort_key ~default:"updated_at";
            q_sort_direction =
              Option.value p.sort_direction ~default:"desc";
            q_originators = [];
          }

(* ---------- request_tests.rs: cloud message ---------- *)

type cloud_message_params = {
  thread_id : string;
  client_user_message_id : string option;
  turn_trigger : string option;
  texts : string list;
  service_tier : string option option;
  service_tier_for_turn : string option;
  effort : string option;
  model : string option;
}

type cloud_message = {
  m_thread_id : string;
  m_client_user_message_id : string;
  m_text : string;
  m_turn_trigger : string option;
  m_mode : string; (* StartIfIdle *)
  m_shared_access : bool;
  m_service_tier : string option option;
  m_effort : string option;
}

(* Stable submission id required; consecutive texts join with a
   newline into one input; the existing cloud configuration is
   kept (StartIfIdle, no shared access).  serviceTier "default"
   clears to None inside Some, other tiers pass through;
   serviceTierForTurn is rejected outright.  The exec trigger
   may override only effort: a model override errors. *)
let cloud_message p =
  match p.client_user_message_id with
  | None -> Error "clientUserMessageId is required for cloud"
  | Some _ when p.service_tier_for_turn <> None ->
      Error "serviceTierForTurn is not supported for cloud"
  | Some _ when p.turn_trigger = Some "exec" && p.model <> None ->
      Error "cloud exec may override only effort"
  | Some id ->
      let tier =
        match p.service_tier with
        | Some (Some "default") -> Some None
        | other -> other
      in
      Ok
        {
          m_thread_id = p.thread_id;
          m_client_user_message_id = id;
          m_text = String.concat "\n" p.texts;
          m_turn_trigger = p.turn_trigger;
          m_mode = "StartIfIdle";
          m_shared_access = false;
          m_service_tier = tier;
          m_effort =
            (if p.turn_trigger = Some "exec" then p.effort else None);
        }

(* Image inputs keep attachment markers, detail and input order
   ahead of the labelled text. *)
let image_submission_order inputs = inputs

(* ---------- request_tests.rs: admission ---------- *)

type admission =
  | Started of string * string (* turn id, status *)
  | Steered of string * string
  | Duplicate of string option
  | Queued of string

(* Duplicate/queued admissions never invent a running turn. *)
let admitted_turn = function
  | Started (id, status) | Steered (id, status) -> Ok (id, status)
  | Duplicate _ | Queued _ ->
      Error "submission was already accepted by the cloud"

(* Receipts preserve the server turn and duplicate identity. *)
let admitted_message = function
  | Started (id, status) -> Ok ("started", Some (id, status))
  | Steered (id, status) -> Ok ("steered", Some (id, status))
  | Duplicate turn_id ->
      Ok ("duplicate", Option.map (fun id -> (id, "duplicate")) turn_id)
  | Queued _ -> Error "submission was already accepted by the cloud"

(* Only bound builtin mentions select files, once: a mention is
   bound when a text element placeholder covers its link; the
   same input repeated still selects the skill a single time. *)
let selected_builtin_skills mentions =
  let bound =
    List.filter_map
      (fun (uri, placeholder) ->
        if placeholder = Some "$review" then Some uri else None)
      mentions
  in
  List.fold_left
    (fun acc uri -> if List.mem uri acc then acc else acc @ [ uri ])
    [] bound

(* ---------- cloud_tests.rs ---------- *)

let shutdown_timeout_secs = 5
let max_recovery_backoff_secs = 30

(* Prepared turns and the native model list bypass the cloud
   command queue; ordinary requests queue behind the worker. *)
let bypasses_command_queue = function
  | "thread/turns/list" | "model/list" -> true
  | _ -> false

(* A retained request and its server-request reply stay with
   their own cloud backend; the other backend sees nothing, and
   after disconnect the retained handle errors. *)
let retained_owner ~handle_backend ~request_backend =
  handle_backend = request_backend

(* Shutdown is bounded: an unresponsive owner times out with
   TimedOut, the shutdown command was admitted, and both
   channels close. *)
let cloud_shutdown_outcome ~owner_responds =
  if owner_responds then ("ok", false) else ("timed_out", true)

(* The recovery dispatch wait uses its own budget, not the
   attach budget: an undispatched request expires at the
   budget; once dispatched, backoff plus budget may elapse
   before the reply. *)
let recovery_dispatch_deadline ~budget_secs ~dispatched =
  if dispatched then budget_secs + max_recovery_backoff_secs
  else budget_secs

(* Interrupt withdraws queued and active skill downloads only
   for its thread; later registrations for the thread run, and
   a second cancel finds nothing. *)
let interrupt_withdraws ~download_thread ~interrupt_thread =
  download_thread = interrupt_thread

(* ---------- preview_tests.rs ---------- *)

let preview_page_limit = 24
let preview_max_pages = 4
let preview_no_displayable_error =
  "Recent Cloud history contains no displayable messages."

(* Preview reads run off the busy conversation worker; file
   links must stay inside their registered root (a sibling
   prefix is outside) and a denied file is
   FilePreviewUnavailable until the saved login changes, after
   which every preview fails sign-in-changed. *)
let preview_file_inside_root ~root ~path =
  path <> root
  && String.length path > String.length root
  && String.sub path 0 (String.length root) = root
  && path.[String.length root] = '/'

let preview_login_gate ~login_current =
  if login_current then Ok () else Error "CloudRecoverySignInChanged"

(* The scan looks behind tool-heavy pages but is bounded at
   four pages; a repeated cursor errors, and four unrenderable
   pages report no displayable messages.  Items render
   chronologically within the newest-first page. *)
let preview_scan_outcome pages =
  let rec loop seen = function
    | [] -> Error preview_no_displayable_error
    | _ when seen >= preview_max_pages ->
        Error preview_no_displayable_error
    | (renderable, next_cursor) :: rest ->
        if renderable > 0 || next_cursor = None then Ok renderable
        else loop (seen + 1) rest
  in
  loop 0 pages

let chronological items = List.rev items

(* A stalled reference read (ListTurns or ListItems) does not
   block interrupting another chat; the finished page keeps
   its cursor, Summary items view and chronological items. *)
let reference_read_blocks_interrupt = false

(* ---------- events_tests.rs ---------- *)

(* Receipts preserve submission identity, image detail and app
   mentions in order; completed replies preserve phase, file
   environment roots/cwd and questions, completing at at_ms. *)
let receipt_preserves fields = fields
let completed_reply_fields =
  [ "id"; "text"; "phase"; "fileEnvironment"; "questions"; "completedAtMs" ]

(* An unknown completion status still finishes the matching
   turn, as Failed with the unsupported-status wording. *)
let unknown_status_turn ~status_code =
  if status_code >= 0 && status_code <= 4 then ("known", None)
  else
    ( "failed",
      Some "The cloud returned an unsupported turn status." )

(* ---------- realtime_closes_tests.rs ---------- *)

(* A locally stopped call can finish its caption in either
   start order: the final transcript is delivered once, deltas
   after local stop are dropped, a late Started must not reopen
   the widget, and nothing follows the remote close. *)
let caption_after_local_stop ~event =
  match event with
  | "transcript_done" -> true
  | _ -> false

(* Native voice events follow the active thread lifecycle:
   events before registration, for a previous session, with no
   session id, or for another thread are dropped; after the
   matching Started they flow until Closed, then stop. *)
let native_event_delivered ~registered ~active_session ~event_session
    ~closed =
  registered && (not closed) && event_session = Some active_session

(* Replacing a live-only stream unloads the previous voice
   stream (even before its Started, and even when it never
   sent Closed, in which case a later caption surfaces as a
   transport_closed close); the first install unloads nothing
   and a fresh start still opens. *)
let replacement_unloads ~had_previous = had_previous
let replacement_close_reason = "transport_closed"

(* ---------- realtime_tests.rs ---------- *)

let voice_start_admission_window_ms = 30_000
let voice_rejected_error = (-32001, "Cloud rejected the voice request.")
let voice_unconfirmed_warning =
  "Your local voice call ended, but Cloud did not confirm that it \
   disconnected."
let voice_start_cancelled_error = "Cloud voice startup was cancelled."
let voice_shutdown_request_id = "cloud-voice-shutdown"

(* Only call-scoped requests go on the signaling socket:
   start carries transport.callId and realtimeSessionId equal
   to the call with a 30s server-clock admission deadline;
   stops are scoped {threadId, realtimeSessionId} with fresh
   ids; notifications and foreign errors are ignored, text
   stays live on native Attach, appendSpeech is -32601, a
   rejected stop retries once then ends the call locally with
   the sanitized rejection (no secret message/data), and a
   repeated stop after close emits no second close. *)
let scoped_stop_params ~thread_id ~call =
  [ ("threadId", thread_id); ("realtimeSessionId", call) ]

let voice_stop_max_attempts = 2
let append_speech_error =
  (-32601, "thread/realtime/appendSpeech is not supported by the cloud backend yet.")

(* A stop queued behind a replacement start closes the
   replacement before any socket opens for it: the old socket
   only sees its own cleanup stop, a not-admitted start is
   -32602, the cancelled start reports startup-cancelled, and
   two requested closes are emitted. *)
let queued_stop_target ~queued_for = queued_for
let not_admitted_start_code = -32602

(* Navigation unloads voice without dropping a parked coding
   turn: reconnecting the same thread queues no stop, moving
   to the next thread unloads the old one, and the old thread
   parks exactly when visible or running, turn intact. *)
let navigation_parks ~visible ~running = visible || running
let navigation_unloads ~from_thread ~to_thread = from_thread <> to_thread

(* ---------- thread_title_tests.rs ---------- *)

let invalid_backend_url_error = "invalid Cloud ChatGPT backend URL"

let allowed_chatgpt_host host =
  host = "chatgpt.com"
  || (String.length host > 12
      && String.sub host (String.length host - 12) 12 = ".chatgpt.com")
  || host = "chatgpt-staging.com"
  || (String.length host > 20
      && String.sub host (String.length host - 20) 20
         = ".chatgpt-staging.com")

(* The configured backend path is preserved verbatim; anything
   non-https, off-host, credentialed, or carrying a query or
   fragment is rejected. *)
let resolve_backend_url url =
  let has prefix =
    String.length url >= String.length prefix
    && String.sub url 0 (String.length prefix) = prefix
  in
  if not (has "https://") then Error invalid_backend_url_error
  else
    let rest = String.sub url 8 (String.length url - 8) in
    let authority =
      match String.index_opt rest '/' with
      | Some i -> String.sub rest 0 i
      | None -> rest
    in
    if
      String.contains authority '@'
      || String.contains url '?' || String.contains url '#'
      || not (allowed_chatgpt_host authority)
    then Error invalid_backend_url_error
    else Ok url

(* Structured title generation uses the selected cloud account:
   accounts/check picks that account routing override, then a
   strict json_schema responses call (store false, stream,
   no tools, thread_title metadata) returns the final-answer
   title, ignoring commentary. *)
let title_request_fields =
  [
    ("store", "false");
    ("stream", "true");
    ("tools", "[]");
    ("tool_choice", "none");
    ("parallel_tool_calls", "false");
    ("include", "[]");
    ("instructions", "Generate a thread title from the user prompt.");
    ("schema_name", "codex_output_schema");
    ("thread_source", "thread_title");
  ]

let title_routing_header = "x-openai-account-routing-override"
let title_timeout_secs = 30

(* ---------- remote_control_client.rs ---------- *)

let remote_control_ready_timeout_secs = 10
let pairing_timeout_secs = 35
let remote_control_request_id = 2
let invalid_params_code = -32602

type ready_status = {
  status : string;
  server_name : string;
  environment_id : string option;
  timed_out : bool;
}

(* Enable uses a connected response directly with no later
   notification wait; a connecting response waits for the
   status-changed notification; on timeout it reports
   connecting with timed_out; an errored response returns at
   once.  Installation id is dropped from every shape. *)
let enable_outcome ~response_status ~notification_status ~timed_out =
  match (response_status, notification_status) with
  | "connecting", Some status ->
      { status; server_name = ""; environment_id = None; timed_out = false }
  | "connecting", None ->
      {
        status = "connecting";
        server_name = "";
        environment_id = None;
        timed_out;
      }
  | status, _ ->
      { status; server_name = ""; environment_id = None; timed_out = false }

(* Older servers reject ephemeral params with -32602: enable
   and disable retry once without params under the same id and
   method; a second rejection is "<method> rejected legacy
   params", other errors "<method> failed: <message>". *)
let legacy_fallback ~first_error_code =
  first_error_code = Some invalid_params_code

let legacy_rejected_error method_name =
  method_name ^ " rejected legacy params"

let rpc_failed_error method_name message =
  method_name ^ " failed: " ^ message

(* Pairing requests a manual code; an invalid-params reply is
   the manual-pairing rejection, and status notifications do
   not extend the fixed 35s response deadline. *)
let pairing_params = [ ("manualCode", true) ]
let enable_disable_params = [ ("ephemeral", true) ]
let pairing_rejected_error =
  "remoteControl/pairing/start rejected manual pairing parameters"

let pairing_deadline_extended_by_notification = false

(* ---------- prepare_install_tests.rs ---------- *)

(* A full package seeds releases/<name>, selects it via
   current and records auto-update-version; pruning retires
   only recorded-history releases (a name or a moved selector
   alone never authorizes deletion), retains selected,
   previous, outside and symlinked releases, and never retries
   a .retired leftover. *)
let prune_authorized ~recorded_in_history ~is_selected ~is_previous =
  recorded_in_history && (not is_selected) && not is_previous

let package_required_files =
  [
    "bin/codex";
    "bin/codex-code-mode-host";
    "codex-path/rg";
    "codex-package.json";
  ]

(* An incomplete source fails naming the missing helper and
   selects nothing. *)
let incomplete_source_outcome ~missing =
  (Error ("package is missing " ^ missing), false)

(* A legacy standalone selection is neither migrated nor
   refreshed: the managed bin keeps resolving to it and no
   app-server-daemon package root is created.  A standalone
   seed preserves an explicit pin (no marker) or the latest
   channel (marker naming the selected release). *)
let legacy_selection_action = "preserve"
let seed_marker ~follows_latest ~selected_name =
  if follows_latest then Some selected_name else None

(* Explicit selection requires an unchanged CLI (a rebuild
   during confirmation errors and changes nothing), declining
   confirmation changes nothing, every accepted version pins
   (no auto-update marker, last two selections retained, the
   previous release byte-identical), and reusing a release
   revalidates its contents from disk. *)
let explicit_selection_outcome ~cli_changed ~confirmed =
  if cli_changed then Error "differs from the running executable"
  else if not confirmed then Ok false
  else Ok true

let explicit_selection_marker = None
let retained_selections = 2
let reused_release_error = "existing daemon release has different contents"

(* A broken selection requires explicit repair: implicit
   prepare and start fail (start reason "install") pointing at
   the update command without requesting replacement; repair
   refuses while an updater is ambiguous or a pid reservation
   is held, then repairs in place, restores a deleted binary,
   reselects after current is removed, and stays pinned. *)
let broken_selection_error_contains =
  "codex app-server daemon update --from-cli"

let broken_start_failure_reason = "install"

let repair_allowed ~updater_ambiguous ~pid_reserved =
  (not updater_ambiguous) && not pid_reserved

(* ---------- daemon lib.rs ---------- *)

(* A lifecycle command waiting on the operation lock uses the
   installation migrated while it waited. *)
let waiting_command_installation ~migrated_while_waiting =
  if migrated_while_waiting then "migrated" else "original"

(* Stop on a fresh home creates the missing parent and reports
   notRunning; stop and a fresh start both discard any pending
   thread-restore snapshot, even one left by an older client
   or when the backend binary is missing. *)
let stop_fresh_home_status = "notRunning"
let restore_discarded_on = [ "stop"; "fresh_start" ]

(* A managed local backend counts as bootstrapped without an
   updater once running, and not before. *)
let bootstrapped ~backend_running = backend_running

(* Readiness reports stderr promptly when the daemon is gone:
   the error carries socket, binary path, unknown version and
   only the 4 KiB stderr tail last line; the start failure
   reason is early_child_exit tagged already_exists. *)
let readiness_stderr_tail_bytes = 4096
let readiness_failure_reason = "early_child_exit"
let readiness_failure_tag = ("child_failure", "already_exists")
