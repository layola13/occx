(* Completeness deepening round 17 (appserver line): behavioral
   1:1 transcription of twenty-one backend/long-tail-note Partial
   modules: app-server tracing, codex-home metrics, daemon thread
   recovery/snapshot/continuation, external auth bridge, image
   URL gate, managed daemon limits, startup error/warnings,
   notify-capture bin, request errors, thread fork goal and goal
   user context, plus protocol v2 application/browser-use/
   computer-use/diagnostics/memory/review wire shapes
   (openai/codex 52baeae).  Pure decisions, gates, error mapping
   and wire shapes are transcribed; live daemon processes, sqlite
   stores, otel export and the client auth round-trip stay in
   COVERAGE.md.  Overlap registered only; no ococ code linked. *)

let transcribed_modules =
  [
    ("app-server/src/app_server_tracing.rs", 180);
    ("app-server/src/codex_home_metrics.rs", 115);
    ("app-server/src/daemon_thread_recovery.rs", 50);
    ("app-server/src/external_auth.rs", 98);
    ("app-server/src/image_url.rs", 8);
    ("app-server/src/managed_daemon.rs", 26);
    ("app-server/src/notification_media.rs", 228);
    ("app-server/src/startup_error.rs", 42);
    ("app-server/src/startup_warnings.rs", 39);
    ("app-server/src/bin/notify_capture.rs", 44);
    ("app-server/src/request_processors/daemon_continuation.rs", 145);
    ("app-server/src/request_processors/daemon_snapshot.rs", 57);
    ("app-server/src/request_processors/request_errors.rs", 9);
    ("app-server/src/request_processors/thread_fork_goal.rs", 28);
    ("app-server/src/request_processors/thread_goal_user_context.rs", 51);
    ("app-server-protocol/src/protocol/v2/application.rs", 35);
    ("app-server-protocol/src/protocol/v2/browser_use_config.rs", 25);
    ("app-server-protocol/src/protocol/v2/computer_use_config.rs", 40);
    ("app-server-protocol/src/protocol/v2/diagnostics.rs", 37);
    ("app-server-protocol/src/protocol/v2/memory.rs", 40);
    ("app-server-protocol/src/protocol/v2/review.rs", 62);
  ]

let invalid_request_code = -32600
let internal_error_code = -32603

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let lowercase = String.lowercase_ascii

(* ---------- app_server_tracing.rs ---------- *)

let transport_name = function
  | `Stdio -> "stdio"
  | `Unix_socket -> "unix_socket"
  | `Web_socket -> "websocket"
  | `Off -> "off"
  | `In_process -> "in-process"

let request_span_name = "app_server.request"

let request_span_fields =
  [
    "otel.kind";
    "otel.name";
    "rpc.system";
    "rpc.method";
    "rpc.transport";
    "rpc.request_id";
    "app_server.connection_id";
    "app_server.api_version";
    "app_server.client_name";
    "app_server.client_version";
    "turn.id";
  ]

let request_span_constants =
  [
    ("otel.kind", "server");
    ("rpc.system", "jsonrpc");
    ("app_server.api_version", "v2");
  ]

(* Client identity: initialize params win over session state. *)
let span_client_info ~initialize ~session =
  match initialize with Some _ as present -> present | None -> session

(* Initialize info is read only from an initialize request with
   parseable params; typed requests only from the Initialize
   variant. *)
let initialize_info_admitted ~method_name ~params_present ~params_parse =
  method_name = "initialize" && params_present && params_parse

(* Parent context: a request traceparent wins; an invalid carrier
   is ignored with a warning; otherwise the env context applies.
   Typed in-process requests never carry a request trace. *)
let parent_context_source ~has_traceparent ~carrier_valid ~env_present =
  if has_traceparent then
    if carrier_valid then `Request_trace else `Ignored_invalid_carrier
  else if env_present then `Env_context
  else `None

let invalid_trace_carrier_warning = "ignoring invalid inbound request trace carrier"

(* ---------- codex_home_metrics.rs ---------- *)

let codex_home_size_metric = "codex.app_server.codex_home.size_bytes"

let codex_home_size_boundaries =
  [
    1_048_576.0;
    10_485_760.0;
    104_857_600.0;
    1_073_741_824.0;
    10_737_418_240.0;
    107_374_182_400.0;
    1_099_511_627_776.0;
  ]

let codex_home_metric_directories = [ "sessions"; "archived_sessions" ]
let codex_home_metric_tags = [ "directory"; "compression_enabled" ]

(* The scan sums regular-file lengths without reading contents or
   following symlinks; a missing root contributes zero, any other
   error or shutdown cancellation aborts with no samples. *)
let codex_home_root_action = function
  | `Directory -> `Scan
  | `Not_found -> `Skip_zero
  | `Not_directory -> `Skip_zero
  | `Error _ -> `Abort_no_samples
  | `Cancelled -> `Abort_no_samples

let codex_home_entry_action ~is_dir ~is_file =
  if is_dir then `Descend
  else if is_file then `Add_length
  else `Ignore

(* Byte totals saturate; the histogram value clamps to i64::MAX. *)
let codex_home_add_bytes total bytes =
  let sum = total + bytes in
  if sum < total then max_int else sum

let codex_home_histogram_value bytes = min bytes max_int

(* The compression tag reflects effective startup config, not
   compression completion. *)
let codex_home_compression_tag ~feature_enabled =
  if feature_enabled then "true" else "false"

(* ---------- daemon_thread_recovery.rs ---------- *)

let daemon_snapshot_thread_name = "daemon-snapshot"

(* Snapshot write runs on a named thread so a forced exit never
   waits for blocking-pool file I/O.  A failed write clears the
   stale recovery file unless it is already gone. *)
let daemon_snapshot_write_failure_action ~remove_error_kind =
  match remove_error_kind with
  | `Removed | `Not_found -> `Report_write_error
  | `Other _ -> `Warn_and_report_write_error

let daemon_snapshot_clear_warning =
  "failed to clear stale daemon recovery file"

(* Recovery consumes the handoff before serving requests: the
   snapshot file is removed even when malformed/unreadable, a
   missing file is fine, other removal errors fail startup, and
   restoration then runs in the background without delaying
   readiness. *)
let daemon_recovery_handoff ~read_ok ~remove_result =
  match remove_result with
  | `Removed | `Not_found ->
      if read_ok then `Restore_in_background else `Restore_empty
  | `Other _ -> `Fail_startup

(* ---------- external_auth.rs ---------- *)

let external_auth_refresh_timeout_secs = 10

let external_auth_refresh_reason_wire = function
  | `Unauthorized -> "unauthorized"

let external_auth_refresh_params_fields =
  [ "reason"; "previousAccountId" ]

(* Error messages never carry the token: failures report only the
   code, parse errors are replaced, and invalid credentials keep
   only the io error kind. *)
let external_auth_error = function
  | `Canceled message ->
      Printf.sprintf "auth refresh request canceled: %s" message
  | `Failed_code code ->
      Printf.sprintf "auth refresh request failed: code=%d" code
  | `Timeout ->
      Printf.sprintf "auth refresh request timed out after %ds"
        external_auth_refresh_timeout_secs
  | `Invalid_response -> "invalid auth refresh response"
  | `Invalid_credentials -> "auth refresh returned invalid credentials"
  | `Lock_poisoned -> "external auth lock is poisoned"

(* A timeout cancels the outstanding server request. *)
let external_auth_timeout_cancels_request = true

(* ---------- image_url.rs ---------- *)

let remote_image_url_error =
  "remote image URLs are not supported; use an inline data URL instead"

let is_remote_image_url url =
  match String.index_opt url ':' with
  | None -> false
  | Some i ->
      let scheme = lowercase (String.sub url 0 i) in
      scheme = "http" || scheme = "https"

(* ---------- managed_daemon.rs ---------- *)

let nofile_limit = 4096

(* Soft limit rises to min(hard, 4096) but never drops; already at
   target is a no-op. *)
let nofile_target ~soft ~hard = max soft (min hard nofile_limit)
let nofile_needs_raise ~soft ~hard = nofile_target ~soft ~hard <> soft

(* ---------- startup_error.rs ---------- *)

let startup_db_error_message ~database_path ~detail =
  Printf.sprintf "failed to initialize sqlite local db at %s: %s"
    database_path detail

(* detail is the alternate-format source chain; state_db_path is
   an alias of database_path; corruption is delegated to the
   state crate check on the source. *)
let startup_error_detail_is_source_chain = true
let startup_state_db_path_aliases_database_path = true

(* ---------- startup_warnings.rs / notification_media.rs ---------- *)

(* Config warnings are delivered per notification to the given
   connections after initialize; a plain warning carries no
   thread id. *)
let startup_warning_thread_id = None
let startup_config_warnings_sent_in_order = true

(* Only item started/completed and raw-response-item-completed
   notifications are rewritten; every other notification passes
   through unchanged. *)
let notification_media_rewritten = function
  | `Item_started | `Item_completed | `Raw_response_item_completed ->
      true
  | `Other -> false

(* Inline image/audio content is dropped; text, encrypted
   content, local image/audio references, skills and mentions
   are retained. *)
let notification_content_retained = function
  | `Input_image | `Input_audio | `Image | `Audio -> false
  | `Input_text | `Output_text | `Encrypted_content | `Local_image
  | `Local_audio | `Skill | `Mention ->
      true

(* MCP result items typed image/audio, or carrying a resource
   blob, are dropped. *)
let notification_mcp_item_retained ~item_type ~has_resource_blob =
  (match item_type with
   | Some "image" | Some "audio" -> false
   | _ -> true)
  && not has_resource_blob

(* Image-generation results are emptied, not removed: the item
   stays with a default (empty) inline result. *)
let notification_image_generation_result = ""

(* ---------- bin/notify_capture.rs ---------- *)

(* Exactly two arguments: output path, then payload as the final
   argument.  The payload is written lossy-UTF8 to "<path>.tmp",
   synced, then renamed into place. *)
let notify_capture_args = function
  | [] -> Error "expected output path as first argument"
  | [ _ ] -> Error "expected payload as final argument"
  | [ output; payload ] -> Ok (output, payload)
  | _ -> Error "expected payload as final argument"

let notify_capture_temp_path output = output ^ ".tmp"

let notify_capture_error ~stage ~path ~target =
  match stage with
  | `Create -> Printf.sprintf "failed to create %s" path
  | `Write -> Printf.sprintf "failed to write %s" path
  | `Sync -> Printf.sprintf "failed to sync %s" path
  | `Rename ->
      Printf.sprintf "failed to move %s into %s" path target

(* ---------- daemon_snapshot.rs ---------- *)

(* Only persistent root threads become recovery candidates:
   non-ephemeral, no parent, not a non-root agent source, not
   pending unload, loadable, and successfully persisted. *)
let daemon_snapshot_candidate ~ephemeral ~has_parent ~non_root_agent
    ~pending_unload ~loaded ~persist_ok =
  (not ephemeral) && (not has_parent) && (not non_root_agent)
  && (not pending_unload) && loaded && persist_ok

let daemon_snapshot_interrupted_fields =
  [
    "turn_id";
    "client_turn_id";
    "output_schema";
    "service_tier";
    "cyber_access_program";
    "local_environment";
  ]

(* ---------- daemon_continuation.rs ---------- *)

let daemon_continuation_source = "daemon_recovery"

let daemon_continuation_text =
  "The server restarted and interrupted the previous turn. Continue \
   the unfinished work from the saved conversation. Check the \
   current state before repeating actions that may already have \
   completed."

let daemon_continuation_warning = "Resuming interrupted work"
let daemon_continuation_turn_trigger = "daemon_recovery"

(* One immediate continuation attempt: the saved turn must be the
   last started turn, not completed/aborted since, with a saved
   turn context, exactly one local from-thread environment equal
   to the saved selection, and an unchanged permission profile.
   Completed or superseded work is discarded. *)
let daemon_continuation_admitted ~thread_parses ~loaded
    ~has_rollout_path ~history_reads ~last_started_is_saved
    ~terminal_since_start ~has_previous_context
    ~single_local_from_thread_environment ~environment_matches_saved
    ~permission_profile_unchanged =
  thread_parses && loaded && has_rollout_path && history_reads
  && last_started_is_saved && (not terminal_since_start)
  && has_previous_context && single_local_from_thread_environment
  && environment_matches_saved && permission_profile_unchanged

(* The old turn is closed as interrupted in persisted history
   before the new turn is exposed; a started continuation warns
   the thread, a declined one only logs. *)
let daemon_continuation_outcome = function
  | `Started -> `Warn_resuming
  | `Not_submitted -> `Log_declined
  | `Steered | `Accepted -> `Unreachable
  | `Error -> `Log_failure

(* ---------- request_errors.rs ---------- *)

let environment_selection_error = function
  | `Invalid_request message -> (invalid_request_code, message)
  | `Other message ->
      ( internal_error_code,
        Printf.sprintf
          "failed to validate environment selections: %s" message )

(* ---------- thread_fork_goal.rs ---------- *)

(* A fork inherits the source goal snapshot only when one exists
   and its objective still validates; the copy is retargeted to
   the fork thread. *)
let fork_goal_inheritance ~goal_present ~objective_valid =
  if not goal_present then `No_goal
  else if not objective_valid then `Skip_invalid_objective
  else `Replace_snapshot_retargeted

(* ---------- thread_goal_user_context.rs ---------- *)

(* Explicit user goal mutations persist with user provenance
   before goal work resumes: loaded threads record in-session;
   unloaded threads append the same item under the writer lock
   (held through background IO even if the RPC is cancelled) and
   flush on shutdown before acknowledgement.  Tool-created goals
   never use this path. *)
let goal_update_route ~loaded = if loaded then `In_session else `Rollout_append

let goal_update_error = function
  | `Record message ->
      Printf.sprintf "failed to record goal instruction: %s" message
  | `Locate (thread_id, message) ->
      Printf.sprintf "failed to locate thread id %s: %s" thread_id
        message
  | `Not_found thread_id ->
      Printf.sprintf "thread not found: %s" thread_id

let goal_update_not_found_is_invalid_request = true

(* ---------- protocol v2 application.rs ---------- *)

let application_requirements_fields = [ "network"; "storage" ]
let application_network_fields = [ "enabled"; "domains" ]

(* When enabled, only explicitly allowed exact domains may be
   contacted. *)
let application_domain_allowed ~enabled ~permission =
  (not enabled) || permission = Some `Allow

let application_storage_fields =
  [ "defaultProjectParent"; "projectlessWorkspaceRoot" ]

(* ---------- protocol v2 browser/computer use config ---------- *)

let browser_use_config_fields =
  [ "allow_history_access"; "default_origin_policy"; "origins" ]

let browser_use_origin_policy_fields =
  [ "access"; "downloads"; "uploads"; "full_cdp_access" ]

let computer_use_config_fields =
  [ "default_app_access"; "macos"; "windows" ]

let computer_use_macos_fields = [ "bundle_ids" ]
let computer_use_windows_fields = [ "aumids"; "exes" ]

let computer_use_windows_exe_fields =
  [ "publisher_name"; "product_name"; "binary_name"; "access" ]

(* Per-origin/app entries override the default policy; an absent
   entry falls back to the default, an absent default is unset. *)
let use_config_policy ~entry ~default =
  match entry with Some _ as present -> present | None -> default

(* ---------- protocol v2 diagnostics.rs ---------- *)

let server_diagnostics_params_fields = []
let server_diagnostics_response_fields = [ "process"; "gauges" ]

let server_diagnostics_process_fields =
  [ "id"; "residentMemoryBytes"; "physicalFootprintBytes" ]

let server_diagnostics_gauge_fields = [ "name"; "value" ]

(* Memory figures are nullable numbers; gauge values are numbers. *)
let server_diagnostics_memory_nullable = true

(* ---------- protocol v2 memory.rs ---------- *)

let thread_memory_read_params_fields = [ "threadId" ]
let thread_memory_read_response_fields = [ "summary" ]

(* Summary is null when memory use is disabled or the selected
   summary is missing, unreadable, or blank. *)
let memory_summary_present ~enabled ~summary =
  if not enabled then None
  else
    match summary with
    | Some text when String.trim text <> "" -> Some text
    | _ -> None

let memory_status_params_fields = [ "minConsolidatedThreads" ]
let memory_status_response_fields = [ "v2ConsolidatedThreads"; "v2Ready" ]

(* Defaults to 20; supported range is 1..=4096. *)
let memory_status_min_default = 20
let memory_status_min_range = (1, 4096)

let memory_status_ready ~consolidated ~min_consolidated =
  consolidated >= Option.value min_consolidated ~default:20

(* ---------- protocol v2 review.rs ---------- *)

let review_delivery_wire = function `Inline -> "inline"
let review_start_params_fields = [ "threadId"; "target"; "delivery" ]
let review_start_response_fields = [ "turn"; "reviewThreadId" ]

(* Reviews run inline on the supplied thread; delivery is omitted
   or "inline". *)
let review_delivery_admitted = function
  | None | Some `Inline -> true
  | Some `Other -> false

let review_target_wire = function
  | `Uncommitted_changes -> "uncommittedChanges"
  | `Base_branch _ -> "baseBranch"
  | `Commit _ -> "commit"
  | `Custom _ -> "custom"

let review_target_fields = function
  | `Uncommitted_changes -> [ "type" ]
  | `Base_branch _ -> [ "type"; "branch" ]
  | `Commit _ -> [ "type"; "sha"; "title" ]
  | `Custom _ -> [ "type"; "instructions" ]

(* Empty branch/sha/instructions are rejected before a review
   turn starts. *)
let review_target_valid = function
  | `Uncommitted_changes -> true
  | `Base_branch branch -> String.trim branch <> ""
  | `Commit sha -> String.trim sha <> ""
  | `Custom instructions -> String.trim instructions <> ""
