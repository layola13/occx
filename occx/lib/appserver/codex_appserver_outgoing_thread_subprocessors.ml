(* Semantic round 20 (T8 appserver): COVERAGE long tail item by item --
   outgoing-message sender/callback/cancellation semantics, thread
   sub-processors (goal / queue / attachments / delete / projects),
   daemon settings + managed update policy + diagnostics/telemetry
   classification, remote-control protocol envelope + desired-state
   resolution + segment reassembly/splitting, MCP connection-manager
   required/status/network-policy/resources decisions, cloud auth
   currency + CLI-config validation + thread-title routing, crate
   goldens semantics, precision corners, and the differential-loop
   scan registry extension (registration only).
   Every item is an executable pure fold / decision function / ordered
   plan: nothing spawns a process or thread, opens a socket, dials
   remote/cloud, reads a secret file, or runs a login/dialogue flow
   (12h hard rule to 2026-12-24 07:36 CST); live execution and
   differential execution stay deferred past the hard rule.  All 1:1
   first, masking later (user rule): upstream embedded constants /
   endpoints / env names in scope are copied verbatim into code
   below; no credential value exists in this surface, so none is
   registered.

   Upstream (openai/codex 52baeae):
   - Outgoing    app-server/src/outgoing_message.rs
   - Thread_sub  app-server/src/request_processors/
                   {thread_goal_processor,thread_queue_processor,
                   thread_attachments,thread_delete,projects}.rs
   - Daemon      app-server-daemon/src/{settings,update_policy,
                   diagnostics,telemetry,background_command}.rs
   - Remote      app-server-transport/src/transport/remote_control/
                   {protocol,desired_state,segment}.rs
   - Mcp_conn    codex-mcp/src/connection_manager/
                   {required,status,network_policy,resources}.rs
   - Cloud       app-server-client/src/cloud_backend/
                   {auth,thread_title,visible,events}.rs
   - Goldens     per-crate counts re-measured locally at 52baeae +
                   insta snapshot header/naming semantics
   - Differential_scan  scan registry extension mirrored in
                   COVERAGE.md; registration only, no comparison
                   executed
   - Precision   constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_appserver_thread_daemon_remote string helpers; Codex_transport websocket shape
   (ococ lib/websocket.ml ancestry) referenced for the remote
   envelope plans.  ococ has no app-server outgoing sender, thread
   goal/queue/attachment processors, daemon settings/policy,
   remote-control segmenter, MCP connection manager or cloud
   backend, so those bodies are new writes over the reused
   wire/error shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let trim = H.trim
let starts_with = H.starts_with
let ends_with = H.ends_with
let contains_sub = H.contains_sub
let clamp = H.clamp
let dedupe_preserve = H.dedupe_preserve

let split_on_char = String.split_on_char

let lowercase = String.lowercase_ascii

let opt_or fallback = function None -> fallback | Some x -> x

let first_some = function
  | Some x :: _ -> Some x
  | _ :: rest ->
      let rec go = function
        | [] -> None
        | Some x :: _ -> Some x
        | None :: r -> go r
      in
      go rest
  | [] -> None

let ceil_div a b = if a <= 0 then 0 else (a + b - 1) / b

(* Wire-value sanity over the reused shapes (ococ ancestry). *)
let wire_string s = J.String (lowercase s)
let first_present xs = first_some xs

(* ---------------------------------------------------------------- *)
(* Outgoing: outgoing_message.rs sender semantics.                 *)
(* ---------------------------------------------------------------- *)

module Outgoing = struct
  let in_flight_gauge = "app.requests.in_flight"
  let pending_server_requests_gauge = "app.server_requests.pending"

  (* RequestContext::new cancellation scope by method name; every
     other method is the default (connection) scope. *)
  type cancellation_scope =
    | Default
    | Process
    | User_verification
    | Thread_sample
    | Thread_search
    | Thread_search_stream

  let cancellation_scope_of_method = function
    | "process/spawn" | "process/writeStdin" | "process/resizePty"
    | "process/kill" ->
        Process
    | "userVerification/status" | "userVerification/enroll"
    | "userVerification/delete" | "userVerification/verify" ->
        User_verification
    | "thread/sample" -> Thread_sample
    | "thread/search" -> Thread_search
    | "thread/search/stream" -> Thread_search_stream
    | _ -> Default

  let scope_name = function
    | Default -> "default"
    | Process -> "process"
    | User_verification -> "userVerification"
    | Thread_sample -> "threadSample"
    | Thread_search -> "threadSearch"
    | Thread_search_stream -> "threadSearchStream"

  (* Scoped cancel entry points only fire for their own scope; a
     request id registered under another scope is untouched. *)
  let scoped_cancel_applies scope method_name =
    cancellation_scope_of_method method_name = scope

  (* TurnGate: acquire_turn waits on the semaphore, wait_pending
     reports whether any permit is still held. *)
  type turn_gate = { permits_total : int; permits_held : int }

  let turn_gate_acquire g =
    if g.permits_held < g.permits_total then
      Some { g with permits_held = g.permits_held + 1 }
    else None

  let turn_gate_release g =
    { g with permits_held = max 0 (g.permits_held - 1) }

  let turn_gate_wait_pending g = g.permits_held > 0

  (* PendingServerRequests abort: every pending request is answered
     with the turn-state-changed wording, in registration order. *)
  let abort_pending_wording =
    "client request resolved because the turn state was changed"

  let abort_pending_plan pending_ids =
    List.map (fun id -> (id, abort_pending_wording)) pending_ids

  (* register_request_context replaces an unresolved context for the
     same connection request id and warns; the replaced context's
     cancellation token is dropped, not fired. *)
  let register_context_decision ~already_present =
    if already_present then `Replace_and_warn else `Insert

  let replaced_context_warning = "replaced unresolved request context"

  (* connection_closed ordering: stop replays first, then abort the
     connection's pending server requests, then drop its request
     contexts; human-approval eligibility is revoked with the
     connection. *)
  let connection_closed_plan =
    [ "stop_connection_replays"; "abort_pending_server_requests";
      "drop_request_contexts"; "revoke_human_approval" ]

  (* send_request_to_connections: eligibility is snapshotted, the
     callback registered, then eligibility rechecked per connection;
     a failed send warns and does not unregister the callback. *)
  let send_request_plan =
    [ "snapshot_eligible_connections"; "register_callback";
      "recheck_eligibility_per_connection"; "enqueue_per_connection" ]

  let send_failure_warning = "failed to send request to client"

  (* next_request_id: server request ids are a plain counter from 0,
     independent of client ids. *)
  let next_request_id current = current + 1
  let first_server_request_id = 0

  (* notify_client_response / notify_client_error: unknown id and
     dropped receiver are distinct warnings; an error reply logs its
     code before the callback lookup. *)
  type notify_outcome = Delivered | Receiver_dropped | No_callback

  let notify_warning = function
    | Delivered -> None
    | Receiver_dropped -> Some "could not notify callback: receiver dropped"
    | No_callback -> Some "could not find callback"

  let notify_error_logs_code_first = true

  (* cancel_request returns whether a callback existed;
     cancel_all_requests drains every callback with the supplied
     error (or the default cancellation error) and warns per dropped
     receiver without stopping the drain. *)
  let cancel_request_result ~callback_present = callback_present

  let cancel_all_plan pending_ids =
    List.map (fun id -> ("cancel", id)) pending_ids

  (* pending_requests_for_thread / cancel_requests_for_thread only
     touch requests whose recorded turn/thread matches; unrecorded
     requests are never thread-cancelled. *)
  let thread_cancel_applies ~recorded_thread ~target_thread =
    match recorded_thread with
    | Some t -> t = target_thread
    | None -> false

  (* record_turn_id is write-once per request context: the first
     turn id wins for trace/pending attribution. *)
  let record_turn_id ~existing ~new_id =
    match existing with Some _ -> existing | None -> Some new_id

  (* withdraw_prompt removes the pending prompt without answering
     it; resolve_server_request answers and removes. *)
  type prompt_resolution = Withdrawn_silently | Resolved_with_reply

  let withdraw_is_silent = true

  (* Global notifications bypass per-connection opt-out filtering
     only for the account/global class; server notifications go
     through the audience filter. *)
  let global_notification_bypasses_opt_out = true
  let server_notification_filtered = true

  (* Effective-permissions approval tracking and realtime session
     updates are recorded on the sender, keyed by request/session,
     and cleared on connection close. *)
  let tracked_state_cleared_on_close =
    [ "effective_permissions_approvals"; "realtime_sessions" ]

  (* request_trace_context / span: the W3C trace context rides the
     request context; absent trace means a fresh root span. *)
  let trace_context_source = "request_context"
  let absent_trace_is_root_span = true
end

(* ---------------------------------------------------------------- *)
(* Thread_sub: goal / queue / attachments / delete / projects.     *)
(* ---------------------------------------------------------------- *)

module Thread_sub = struct
  (* --- thread_goal_processor --- *)
  let goals_disabled_wording = "goals feature is disabled"

  let goal_gate ~goals_enabled =
    if goals_enabled then Ok ()
    else Error (R.invalid_request goals_disabled_wording)

  let ephemeral_goal_wording thread_id =
    Printf.sprintf "ephemeral thread does not support goals: %s" thread_id

  let goal_thread_not_found thread_id =
    R.invalid_request (Printf.sprintf "thread not found: %s" thread_id)

  let goal_locate_error thread_id err =
    R.internal_error
      (Printf.sprintf "failed to locate thread id %s: %s" thread_id err)

  let goal_ownership_error err =
    R.internal_error
      (Printf.sprintf "failed to read thread ownership: %s" err)

  let goal_metadata_mismatch =
    R.internal_error "thread metadata does not match requested id"

  let goal_sqlite_unavailable =
    R.internal_error "sqlite state db unavailable for thread goals"

  let goal_invalid_thread_id err =
    R.invalid_request (Printf.sprintf "invalid thread id: %s" err)

  (* set/get/clear all check the feature gate before parsing the
     thread id or touching the store. *)
  let goal_entry_order =
    [ "feature_gate"; "parse_thread_id"; "state_db_for_thread";
      "apply" ]

  (* A live-thread persist failure after a successful set warns but
     does not fail the RPC. *)
  let goal_persist_failure_is_warning_only = true

  (* Snapshot emission: open state db, then enqueue on the listener
     command channel; a closed channel warns, never errors. *)
  let goal_snapshot_enqueue_warning kind thread_id =
    Printf.sprintf
      "failed to enqueue thread goal %s for %s: listener command \
       channel is closed"
      kind thread_id

  let goal_snapshot_kinds = [ "snapshot"; "update"; "clear" ]

  (* Inherited-goal restore and fork flush are best-effort: failure
     warns with the thread id. *)
  let goal_restore_failure_warning thread_id err =
    Printf.sprintf "failed to restore inherited goal runtime for %s: %s"
      thread_id err

  (* --- thread_queue_processor --- *)
  let direct_input_unloaded_subagent =
    "direct app-server input is not allowed for unloaded spawned \
     sub-agents"

  let queue_unavailable =
    R.invalid_request "user message queue is unavailable"

  let queue_resume_first =
    R.invalid_request "resume the thread before starting a queued message"

  let queue_active_turn =
    R.invalid_request "thread already has an active or pending turn"

  let queue_cursor_error err =
    R.invalid_request
      (Printf.sprintf "invalid queue pagination cursor: %s" err)

  let queue_not_found id =
    R.invalid_request (Printf.sprintf "queued submission not found: %s" id)

  let queue_ephemeral thread_id =
    R.invalid_request
      (Printf.sprintf
         "ephemeral thread does not support queued submissions: %s"
         thread_id)

  let queue_archived thread_id =
    R.invalid_request
      (Printf.sprintf
         "session %s is archived. Run `codex unarchive %s` to \
          unarchive it first."
         thread_id thread_id)

  let queue_read_error err =
    R.internal_error (Printf.sprintf "failed to read thread: %s" err)

  let queue_operation_failed err =
    R.internal_error
      (Printf.sprintf "queued submission operation failed: %s" err)

  let queue_no_user_input =
    R.internal_error "queued submission does not contain user input"

  let queue_missing_client_id =
    R.internal_error "queued submission is missing its client message id"

  let queue_local_attachment_unresolvable =
    R.invalid_request
      "local queued attachment path cannot be resolved against the \
       thread working directory"

  (* add: image-URL validation precedes require_thread, which
     precedes the direct-input gate, which precedes enqueue. *)
  let queue_add_order =
    [ "validate_image_urls"; "require_thread";
      "ensure_direct_input_allowed"; "service_enqueue" ]

  (* list cursor is a plain usize offset; limit clamps to the
     thread-list default/max pair. *)
  let queue_cursor_is_offset = true

  let queue_limit ~requested ~default_limit ~max_limit =
    clamp 1 max_limit (opt_or default_limit requested)

  (* start: thread must be loaded (resume first), then no active or
     pending turn may exist. *)
  let queue_start_order =
    [ "require_loaded_thread"; "check_no_active_turn"; "submit" ]

  (* --- thread_attachments --- *)
  let max_attachment_payload_bytes = 64 * 1024
  let max_attachment_type_bytes = 256
  let max_attachment_identity_key_bytes = 256
  let max_attachment_list_page_size = 100
  let max_attachments_per_thread = 100

  let attachment_operations =
    [ "thread/attachment/add"; "thread/attachment/list";
      "thread/attachmentOwner/list"; "thread/attachment/remove" ]

  let validate_attachment_identity ~attachment_type ~identity_key =
    if attachment_type = "" then
      Error (R.invalid_params "attachmentType must not be empty")
    else if String.length attachment_type > max_attachment_type_bytes then
      Error
        (R.invalid_params
           (Printf.sprintf "attachmentType must not exceed %d bytes"
              max_attachment_type_bytes))
    else if identity_key = "" then
      Error (R.invalid_params "identityKey must not be empty")
    else if
      String.length identity_key > max_attachment_identity_key_bytes
    then
      Error
        (R.invalid_params
           (Printf.sprintf "identityKey must not exceed %d bytes"
              max_attachment_identity_key_bytes))
    else Ok ()

  let validate_attachment_payload ~payload_bytes =
    if payload_bytes > max_attachment_payload_bytes then
      Error
        (R.invalid_params
           (Printf.sprintf "attachment payload must not exceed %d bytes"
              max_attachment_payload_bytes))
    else Ok ()

  let attachment_payload_decode_error err =
    R.invalid_params
      (Printf.sprintf "invalid attachment payload: %s" err)

  let attachment_invalid_thread_id err =
    R.invalid_params (Printf.sprintf "invalid thread id: %s" err)

  (* Attachment errors are invalid_params, unlike goal/queue which
     use invalid_request for the same shapes. *)
  let attachment_error_class = "invalid_params"

  let attachment_list_limit requested =
    clamp 1 max_attachment_list_page_size requested

  let attachment_store_error ~operation ~thread_not_found ~thread_id
      ~error =
    if thread_not_found then
      R.invalid_params (Printf.sprintf "thread not found: %s" thread_id)
    else
      R.internal_error
        (Printf.sprintf "failed to process %s: %s" operation error)

  (* --- thread_delete --- *)
  let delete_metric = "codex.app_server.thread_delete"
  let delete_duration_metric = "codex.app_server.thread_delete.duration"

  let delete_failure_kind = function
    | "transport" -> "transport"
    | "unexpected_status" -> "unexpected_status"
    | _ -> "other"

  let delete_invalid_thread_id err =
    R.invalid_request (Printf.sprintf "invalid thread id: %s" err)

  let delete_saved_side_chat_requires_local =
    R.invalid_request "saved side chat deletion requires a local thread store"

  let delete_invalid_saved_side_chat err =
    R.invalid_request
      (Printf.sprintf "invalid saved side chat id: %s" err)

  let delete_not_persisted thread_id =
    R.invalid_request
      (Printf.sprintf
         "thread is not persisted and cannot be deleted: %s" thread_id)

  let delete_no_rollout_wording thread_id =
    Printf.sprintf "no rollout found for thread id %s" thread_id

  let delete_state_read_error thread_id err =
    R.internal_error
      (Printf.sprintf "failed to read app-server state for %s: %s"
         thread_id err)

  let delete_image_owners_error err =
    R.internal_error
      (Printf.sprintf "failed to inspect thread image owners: %s" err)

  let delete_store_error ~thread_not_found ~thread_id ~error =
    if thread_not_found then
      R.invalid_request (Printf.sprintf "thread not found: %s" thread_id)
    else
      R.internal_error (Printf.sprintf "failed to delete thread: %s" error)

  let delete_acknowledged = "acknowledged"

  (* Root validation precedes preparation; notifications go out
     after the delete commits, one per deleted id. *)
  let delete_order =
    [ "parse_thread_id"; "validate_root"; "prepare"; "delete";
      "record_local_requests"; "notify_deleted" ]

  (* --- projects processor --- *)
  let project_sort_direction_requires_key =
    R.invalid_params "sortDirection requires sortKey"

  let project_not_found project_id =
    R.invalid_params (Printf.sprintf "project not found: %s" project_id)

  let project_name_empty = R.invalid_params "project name must not be empty"

  let validate_project_name name =
    let trimmed = trim name in
    if trimmed = "" then Error project_name_empty else Ok trimmed

  let max_idempotency_key_bytes = 512

  let validate_idempotency_key key =
    if key = "" then
      Error (R.invalid_params "idempotencyKey must not be empty")
    else if String.length key > max_idempotency_key_bytes then
      Error
        (R.invalid_params "idempotencyKey must be at most 512 bytes")
    else Ok key

  (* Roots: parse each, then duplicate raw root, then duplicate
     resolved root -- in input order, first failure wins. *)
  let validate_project_roots roots =
    let rec go seen_raw seen_resolved = function
      | [] -> Ok ()
      | (raw, resolved) :: rest ->
          if List.mem raw seen_raw then
            Error
              (R.invalid_params
                 (Printf.sprintf "duplicate project root: %s" raw))
          else if List.mem resolved seen_resolved then
            Error
              (R.invalid_params
                 (Printf.sprintf "duplicate resolved project root: %s"
                    resolved))
          else go (raw :: seen_raw) (resolved :: seen_resolved) rest
    in
    go [] [] roots

  let project_root_parse_error err =
    R.invalid_params (Printf.sprintf "invalid project root: %s" err)

  let validate_project_thread_ids ids =
    let rec go seen = function
      | [] -> Ok ids
      | id :: rest ->
          if List.mem id seen then
            Error
              (R.invalid_params
                 (Printf.sprintf "duplicate thread id: %s" id))
          else go (id :: seen) rest
    in
    go [] ids

  let project_stored_root_not_absolute err =
    R.internal_error
      (Printf.sprintf "stored project root is not absolute: %s" err)

  (* Store errors mentioning thread/project not-found downgrade to
     invalid_params; everything else is internal with the operation
     name. *)
  let project_store_error ~operation ~message =
    if
      contains_sub message "thread not found"
      || contains_sub message "project not found"
    then R.invalid_params message
    else
      R.internal_error
        (Printf.sprintf "failed to run %s: %s" operation message)

  let project_operations =
    [ "project/list"; "project/read"; "project/create"; "project/import";
      "project/update"; "project/move"; "project/delete" ]

  (* Change notification precedes per-thread project notifications. *)
  let project_notify_order =
    [ "notify_project_changed"; "notify_thread_projects" ]
end

(* ---------------------------------------------------------------- *)
(* Daemon: settings / update_policy / diagnostics / telemetry.     *)
(* ---------------------------------------------------------------- *)

module Daemon = struct
  let default_update_interval_minutes = 60
  let default_shutdown_grace_seconds = 60
  let max_shutdown_grace_seconds = 5 * 60

  type settings = {
    remote_control_enabled : bool;
    feature_overrides : (string * bool) list;
    auto_update_enabled : bool;
    update_interval_minutes : int;
    shutdown_grace_seconds : int;
  }

  let default_settings =
    { remote_control_enabled = false; feature_overrides = [];
      auto_update_enabled = true;
      update_interval_minutes = default_update_interval_minutes;
      shutdown_grace_seconds = default_shutdown_grace_seconds }

  (* Stored shape is camelCase; updater nests autoUpdateEnabled /
     updateIntervalMinutes, the rest is top-level.  Unknown stored
     keys survive a save (merge into the raw map). *)
  let stored_top_level_keys =
    [ "remoteControlEnabled"; "featureOverrides"; "shutdownGraceSeconds";
      "updater" ]

  let stored_updater_keys = [ "autoUpdateEnabled"; "updateIntervalMinutes" ]

  let validate_shutdown_grace seconds =
    if seconds <= max_shutdown_grace_seconds then Ok ()
    else
      Error
        (Printf.sprintf
           "shutdown grace must be between 0 and %d seconds"
           max_shutdown_grace_seconds)

  let validate_updater ~update_interval_minutes =
    if update_interval_minutes > 0 then Ok ()
    else Error "update interval must be positive"

  (* DaemonSettings::load validates updater before shutdown grace;
     UpdaterSettings::load validates grace before updater. *)
  let load_validation_order = [ "updater"; "shutdown_grace" ]
  let updater_load_validation_order = [ "shutdown_grace"; "updater" ]

  let update_interval_seconds ~minute_seconds ~update_interval_minutes =
    minute_seconds * update_interval_minutes

  (* load_for_stop never fails: unreadable/partial settings fall
     back to the default grace; an over-max stored value is
     discarded, not clamped; all other fields are defaults. *)
  let load_for_stop_grace = function
    | Some seconds when seconds <= max_shutdown_grace_seconds -> seconds
    | _ -> default_shutdown_grace_seconds

  let load_for_stop ~stored_grace =
    { default_settings with
      shutdown_grace_seconds = load_for_stop_grace stored_grace }

  (* save: create parent dir, merge remoteControlEnabled +
     featureOverrides (removed when empty) into the raw stored map,
     pretty JSON to <path>.tmp, rename over the target.  Updater and
     grace keys already stored are preserved untouched. *)
  let save_plan =
    [ "create_parent_dir"; "read_raw_map"; "merge_remote_control";
      "merge_or_remove_feature_overrides"; "write_tmp_pretty";
      "rename_over" ]

  let save_tmp_suffix = "tmp"

  let save_merge ~feature_overrides =
    if feature_overrides = [] then `Remove_feature_overrides
    else `Insert_feature_overrides

  let save_dir_error parent =
    Printf.sprintf "failed to create daemon settings directory %s" parent

  let save_write_error path =
    Printf.sprintf "failed to write daemon settings %s" path

  let save_replace_error path =
    Printf.sprintf "failed to replace daemon settings %s" path

  let save_serialize_error = "failed to serialize settings"

  (* read_settings: NotFound is defaults; other IO errors and parse
     errors carry the path context. *)
  let read_settings_decision = function
    | `Not_found -> `Defaults
    | `Io_error -> `Error_with_path_context
    | `Parse_error -> `Error_with_path_context
    | `Ok -> `Parsed

  let read_settings_error path =
    Printf.sprintf "failed to read settings %s" path

  let parse_settings_error path =
    Printf.sprintf "failed to parse settings %s" path

  (* telemetry_tags validates the same snapshot it checks presence
     on; presence is configured/default per key, values never leave. *)
  let telemetry_tag_keys =
    [ "auto_update"; "auto_update_setting"; "update_interval_setting";
      "shutdown_grace_setting" ]

  let presence_tag configured =
    if configured then "configured" else "default"

  let telemetry_tags ~auto_update_enabled ~has_auto_update_key
      ~has_interval_key ~has_grace_key =
    [ ("auto_update", if auto_update_enabled then "enabled" else "disabled");
      ("auto_update_setting", presence_tag has_auto_update_key);
      ("update_interval_setting", presence_tag has_interval_key);
      ("shutdown_grace_setting", presence_tag has_grace_key) ]

  (* settings_tags (telemetry.rs): any failure makes all four tags
     unknown; missing file means defaults, not unknown. *)
  let unknown_settings_tags =
    List.map (fun k -> (k, "unknown")) telemetry_tag_keys

  let handoff_env = "CODEX_DAEMON_TELEMETRY_HANDOFF"
  let windows_detach_restricted = "windows_detach_restricted"

  (* --- update_policy --- *)
  (* Managed policy is independent of daemon preferences: refresh
     managed preferences, load requirements, read
     features.daemon_updates; absent means allowed. *)
  let update_policy_order =
    [ "refresh_managed_preferences"; "load_managed_requirements";
      "read_feature_entry"; "default_true" ]

  let updates_allowed = function
    | Some allowed -> allowed
    | None -> true

  let ensure_updates_allowed allowed =
    if allowed then Ok ()
    else
      Error
        "Daemon updates are disabled by managed policy \
         (features.daemon_updates = false)."

  let update_policy_home_error = "daemon settings path has no Codex home"

  let update_policy_load_error = "failed to load managed daemon update policy"

  let daemon_updates_feature_key = "daemon_updates"

  (* Home is two parents above the settings file. *)
  let home_parents_above_settings = 2

  (* --- diagnostics --- *)
  (* Records carry only fixed events and typed OS errors; error
     messages/chains are never printed. *)
  let diagnostics_never_prints_messages = true

  type failure = { kind : string; os_code : int option }

  let failure_of_error = function
    | Some (kind, os_code) -> { kind; os_code }
    | None -> { kind = "other"; os_code = None }

  let outcome_name = function `Succeeded -> "succeeded" | `Failed -> "failed"

  (* Record shape: timestampMs + processPid flattened with either
     {event, details} or {stage, outcome, elapsedMs, failure}. *)
  let record_keys = [ "timestampMs"; "processPid" ]
  let event_payload_keys = [ "event"; "details" ]
  let result_payload_keys = [ "stage"; "outcome"; "elapsedMs"; "failure" ]

  (* emit: tracing subscriber wins (warn on failure, info
     otherwise, target codex_app_server_daemon); else redirected
     stderr gets the JSON line; a live terminal gets nothing; write
     failures are swallowed; serialization failure drops the record. *)
  let diagnostics_target = "codex_app_server_daemon"

  let emit_decision ~tracing_set ~stderr_is_terminal ~failed =
    if tracing_set then
      if failed then `Tracing_warn else `Tracing_info
    else if stderr_is_terminal then `Drop
    else `Stderr_line

  let emit_write_failure_swallowed = true

  (* --- telemetry child_failure classification --- *)
  (* Lines are scanned in reverse; the first Error:/panic line from
     the end decides.  Only fixed labels leave the launcher. *)
  let child_failure_labels =
    [ "socket_already_exists"; "socket_setup"; "sqlite"; "configuration";
      "already_exists"; "crash"; "unknown" ]

  let config_location_is_config_file path =
    let base = H.basename path in
    base = "config.toml" || base = "requirements.toml"

  let is_all_digits s =
    s <> ""
    && (let rec go i =
          i = String.length s
          || (s.[i] >= '0' && s.[i] <= '9' && go (i + 1))
        in
        go 0)

  (* <path>:<row>:<column>: <message> with a config/requirements
     basename classifies as configuration. *)
  let config_location_classifies message =
    match H.find_sub message ": " with
    | None -> false
    | Some idx ->
        let location = String.sub message 0 idx in
        (match H.rfind_sub location ":" with
         | None -> false
         | Some cidx ->
             let column =
               String.sub location (cidx + 1)
                 (String.length location - cidx - 1)
             in
             let before = String.sub location 0 cidx in
             (match H.rfind_sub before ":" with
              | None -> false
              | Some ridx ->
                  let row =
                    String.sub before (ridx + 1)
                      (String.length before - ridx - 1)
                  in
                  let path = String.sub before 0 ridx in
                  is_all_digits row && is_all_digits column
                  && config_location_is_config_file path))

  let classify_error_message message =
    if
      starts_with
        "app-server control socket path exists and is not a socket: "
        message
      || starts_with "app-server control socket is already in use at "
           message
    then "socket_already_exists"
    else if
      starts_with "app-server socket directory " message
      || starts_with "socket parent must be " message
      || starts_with "socket directory " message
      || message = "untrusted socket directory"
    then "socket_setup"
    else if starts_with "failed to initialize sqlite state runtime " message
    then "sqlite"
    else if
      message = "remote control is disabled by managed requirements"
      || message
         = "windows.require_mxc = true requires MXC to be selected on \
            this Windows host"
      || message
         = "authentication requirements do not permit any usable login \
            method"
      || (starts_with
            "exec-server protocol error: environment `" message
          && ends_with "` must set exactly one of url or program" message)
      || (starts_with "exec-server protocol error: environment id `"
            message
          && ends_with "` is duplicated" message)
      || (starts_with "exec-server protocol error: default environment `"
            message
          && ends_with "` is not configured" message)
      || starts_with "error parsing -c overrides: " message
      || starts_with "error loading default config after config error: "
           message
      || starts_with "error loading otel config: " message
      || starts_with
           "exec-server protocol error: failed to read environment \
            config `"
           message
      || starts_with
           "exec-server protocol error: failed to parse environment \
            config `"
           message
      || config_location_classifies message
    then "configuration"
    else if message = "File exists" then "already_exists"
    else "unknown"

  let classify_line line =
    if starts_with "Error: " line then
      Some
        (classify_error_message
           (String.sub line 7 (String.length line - 7)))
    else if
      starts_with "fatal runtime error: " line
      || ((starts_with "thread 'codex-main' " line
           || starts_with "thread 'main' " line)
          && contains_sub line " panicked at ")
    then Some "crash"
    else None

  let child_failure stderr =
    let lines = List.rev (split_on_char '\n' stderr) in
    let rec go = function
      | [] -> "unknown"
      | line :: rest -> (
          match classify_line line with
          | Some label -> label
          | None -> go rest)
    in
    go lines

  (* StartError classification: (reason, stage); windows detach
     restriction wins on Windows; install stage is its own reason. *)
  let start_error_classification = function
    | `Windows_detach_restricted -> (windows_detach_restricted, "process_spawn")
    | `Spawn -> ("spawn", "process_spawn")
    | `Early_child_exit stage -> ("early_child_exit", stage)
    | `Readiness_timeout -> ("readiness_timeout", "readiness")
    | `Backend stage -> ("other", stage)
    | `Install_stage -> ("install", "install")
    | `Other stage -> ("other", stage)

  let os_error_kind_tag = function
    | Some "PermissionDenied" -> "permission_denied"
    | Some "NotFound" -> "not_found"
    | Some "AlreadyExists" -> "already_exists"
    | Some "WouldBlock" -> "would_block"
    | Some "TimedOut" -> "timed_out"
    | Some "ConnectionRefused" -> "connection_refused"
    | Some "InvalidInput" -> "invalid_input"
    | Some "InvalidData" -> "invalid_data"
    | Some "StorageFull" -> "storage_full"
    | Some "ReadOnlyFilesystem" -> "read_only_filesystem"
    | Some "ResourceBusy" -> "resource_busy"
    | Some _ -> "other"
    | None -> "none"

  (* failure_tags: reason/stage/os kind always; child_failure only
     for early-child-exit.  OS codes and text stay local. *)
  let failure_tag_keys ~early_child_exit =
    [ "failure_reason"; "failure_stage"; "os_error_kind" ]
    @ if early_child_exit then [ "child_failure" ] else []

  (* background_command: the daemon child working directory is the
     state dir, created before spawn. *)
  let background_command_cwd = "state_dir"
end

(* ---------------------------------------------------------------- *)
(* Remote: protocol envelope / desired state / segmenter.          *)
(* ---------------------------------------------------------------- *)

module Remote = struct
  (* Target paths joined onto the normalized base URL. *)
  let enroll_path = "wham/remote/control/server/enroll"
  let refresh_path = "wham/remote/control/server/refresh"
  let pair_path = "wham/remote/control/server/pair"
  let pair_status_path = "wham/remote/control/server/pair/status"
  let websocket_path = "wham/remote/control/server"

  let enroll_request_fields =
    [ "name"; "os"; "arch"; "app_server_version"; "installation_id" ]

  let enroll_response_fields =
    [ "server_id"; "environment_id"; "remote_control_token"; "expires_at" ]

  let refresh_request_fields = [ "server_id"; "installation_id" ]

  let pairing_request_fields = [ "manual_code" ]

  let pairing_response_fields =
    [ "pairing_code"; "manual_pairing_code"; "server_id";
      "environment_id"; "expires_at" ]

  (* Pairing-status request carries exactly one code; the absent
     field is skipped, never null. *)
  let pairing_status_request = function
    | `Pairing_code code -> [ ("pairing_code", code) ]
    | `Manual_pairing_code code -> [ ("manual_pairing_code", code) ]

  let pairing_status_response_fields = [ "claimed" ]

  (* Client/Server event tags, snake_case under "type". *)
  let client_event_tags =
    [ "client_message"; "client_message_chunk"; "ack"; "ping";
      "client_closed" ]

  let server_event_tags =
    [ "server_message"; "server_message_chunk"; "ack"; "pong" ]

  let pong_statuses = [ "active"; "unknown" ]

  (* Envelope field omission: client stream_id/seq_id/cursor and ack
     segment_id skip when absent; server stream_id/seq_id always
     present. *)
  let client_envelope_optional_keys = [ "stream_id"; "seq_id"; "cursor" ]
  let server_envelope_keys = [ "client_id"; "stream_id"; "seq_id" ]

  (* item_list_response_id only for a ServerMessage response whose
     payload is ThreadItemsList. *)
  let item_list_response_id ~is_server_message ~is_response
      ~is_thread_items_list ~id =
    if is_server_message && is_response && is_thread_items_list then
      Some id
    else None

  let segment_id_of_event = function
    | `Server_message_chunk id -> Some id
    | `Server_message | `Ack | `Pong -> None

  (* Host rules: chatgpt.com / chatgpt-staging.com and subdomains
     over HTTPS; localhost (name or loopback IP) over HTTP/HTTPS. *)
  let is_allowed_chatgpt_host host =
    host = "chatgpt.com" || host = "chatgpt-staging.com"
    || ends_with ".chatgpt.com" host
    || ends_with ".chatgpt-staging.com" host

  let is_localhost_host = function
    | `Domain "localhost" -> true
    | `Ipv4_loopback -> true
    | `Ipv6_loopback -> true
    | _ -> false

  let base_url_scheme_allowed ~scheme ~is_localhost ~is_chatgpt =
    match scheme with
    | "https" -> is_localhost || is_chatgpt
    | "http" -> is_localhost
    | _ -> false

  let invalid_url_wording url detail =
    Printf.sprintf "invalid remote control URL `%s`: %s" url detail

  let invalid_scheme_wording url =
    Printf.sprintf
      "invalid remote control URL `%s`; expected HTTPS URL for \
       chatgpt.com or chatgpt-staging.com, or HTTP/HTTPS URL for \
       localhost"
      url

  (* Base path is forced to end in '/' before joining, so a path
     prefix is preserved; websocket scheme follows enroll scheme. *)
  let ensure_trailing_slash path =
    if ends_with "/" path then path else path ^ "/"

  let websocket_scheme_of_enroll = function
    | "https" -> "wss"
    | _ -> "ws"

  let normalize_order =
    [ "parse"; "force_trailing_slash"; "scheme_host_gate"; "join_paths";
      "websocket_scheme" ]

  (* --- desired_state --- *)
  type desired_state =
    | Unknown
    | Disabled
    | Enabled of bool option (* persistence preference *)

  let desired_is_enabled = function Enabled _ -> true | _ -> false

  (* Persisted 1 is Enabled (Some true); 0, NULL or no row are
     Disabled.  Runtime-only enable is Enabled None (new rows keep
     NULL); durable enable is Some true (new rows get 1); durable
     disable writes 0 first, runtime disable does not write. *)
  let desired_from_persisted = function
    | Some true -> Enabled (Some true)
    | _ -> Disabled

  let persisted_value_of_desired = function
    | Enabled (Some true) -> Some 1
    | Enabled None -> None
    | Enabled (Some false) -> Some 0
    | Disabled -> Some 0
    | Unknown -> None

  (* resolve_persisted_preference: not-allowed short-circuits to
     false without touching state; a non-Unknown state returns as
     is; only Unknown reads auth + enrollment, under the transition
     lock and the persistence read lock. *)
  let resolve_preference_decision ~allowed ~state =
    if not allowed then `Return_false
    else
      match state with
      | Unknown -> `Read_enrollment
      | Disabled -> `Return_false
      | Enabled _ -> `Return_true

  let resolve_preference_order =
    [ "allowed_gate"; "transition_lock"; "unknown_check"; "state_db";
      "load_auth"; "normalize_url"; "persistence_key";
      "persistence_read_lock"; "get_enrollment"; "send_if_modified" ]

  (* enable: allowed gate (PermissionDenied), transition lock,
     state db (NotFound when unavailable), auth, normalize, enroll
     reuse-or-create, account recheck (Interrupted on change),
     set_preference, publish enrollment, enable_with_preference,
     publish environment id, return status. *)
  let enable_order =
    [ "allowed_gate"; "transition_lock"; "state_db"; "load_auth";
      "normalize_url"; "persistence_key"; "load_or_enroll";
      "account_recheck"; "set_preference"; "publish_enrollment";
      "enable_with_preference"; "publish_environment_id"; "status" ]

  let account_changed_wording =
    "remote control account changed during enrollment"

  let enable_error_kind = function
    | `Unavailable -> "NotFound"
    | `Authentication_changed -> "Interrupted"
    | `Disabled_by_requirements -> "PermissionDenied"

  (* --- segment --- *)
  let segment_target_bytes = 100 * 1024
  let segment_max_bytes = 150 * 1024
  let reassembled_max_bytes = 100 * 1024 * 1024
  let segment_count_max = 1024
  let segment_assembly_max_count = 128

  (* Chunk validity gate, checked after seq/stream presence and the
     ignore check; any failure drops and removes the assembly. *)
  let chunk_fields_valid ~segment_id ~segment_count ~message_size_bytes
      ~chunk_base64_empty =
    segment_count <> 0
    && segment_count <= segment_count_max
    && segment_id < segment_count
    && message_size_bytes <> 0
    && message_size_bytes <= reassembled_max_bytes
    && not chunk_base64_empty

  let chunk_drop_warnings =
    [ "dropping segmented remote-control client envelope without seq_id";
      "dropping segmented remote-control client envelope without \
       stream_id";
      "dropping invalid segmented remote-control client envelope";
      "resetting segmented remote-control client envelope after stream \
       change";
      "dropping segmented remote-control client envelope without \
       assembly";
      "resetting segmented remote-control client envelope after \
       metadata mismatch";
      "dropping out-of-order segmented remote-control client envelope";
      "dropping reassembled remote-control client envelope with \
       mismatched size";
      "dropping invalid reassembled remote-control client envelope";
      "dropping segmented remote-control client envelope after size \
       overflow";
      "dropping segmented remote-control client envelope with invalid \
       base64" ]

  (* should_ignore_chunk: same stream and (older seq, or same seq
     with an already-consumed segment id). *)
  let should_ignore_chunk ~same_stream ~seq_id ~assembly_seq_id
      ~segment_id ~next_segment_id =
    same_stream
    && (seq_id < assembly_seq_id
        || (seq_id = assembly_seq_id && segment_id < next_segment_id))

  (* Assembly update decision for an in-stream chunk. *)
  type assembly_update = Pending | Ignore | Drop | Complete

  let assembly_decision ~seq_id ~assembly_seq_id ~metadata_matches
      ~segment_id ~next_segment_id ~is_last ~size_matches ~json_valid =
    if seq_id < assembly_seq_id then Ignore
    else if not metadata_matches then Drop
    else if segment_id < next_segment_id then Pending
    else if segment_id <> next_segment_id then Drop
    else if not is_last then Pending
    else if not size_matches then Drop
    else if not json_valid then Drop
    else Complete

  (* Non-chunk envelopes forward untouched; a completed reassembly
     forwards as ClientMessage with the original envelope fields. *)
  let non_chunk_forwards = true
  let complete_forwards_as_client_message = true

  (* Eviction: while at capacity, evict the assembly with the oldest
     last-chunk timestamp before inserting a new client. *)
  let evict_oldest_first = true

  let assembly_capacity_reached count = count >= segment_assembly_max_count

  (* invalidate_stream only removes when the stream matches;
     invalidate_client removes unconditionally. *)
  let invalidate_stream_applies ~assembly_stream ~target_stream =
    assembly_stream = target_stream

  (* --- split_server_envelope_for_transport --- *)
  (* Non-ServerMessage envelopes pass through; an envelope that
     serializes within the max passes through; a serialization
     failure on a Response becomes the serialization-error response,
     on anything else it propagates. *)
  let split_decision ~is_server_message ~serialized_size ~serialize_failed
      ~is_response =
    if not is_server_message then `Pass_through
    else if serialize_failed then
      if is_response then `Serialization_error_response else `Propagate_error
    else if serialized_size <= segment_max_bytes then `Pass_through
    else `Split

  (* Over the reassembled cap, or a minimal 1-byte chunk that still
     exceeds the segment max, drops the envelope silently (empty
     vec) with a warning. *)
  let split_drop_warnings =
    [ "dropping remote-control server envelope that exceeds reassembled \
       size limit";
      "dropping remote-control server envelope that cannot fit within \
       segment size limit" ]

  let split_message_too_large message_size_bytes =
    message_size_bytes > reassembled_max_bytes

  (* Initial segment count: at least 2, else ceil(size/target);
     chunk size re-derives the count so chunks are even. *)
  let initial_segment_count message_size_bytes =
    max 2 (ceil_div message_size_bytes segment_target_bytes)

  let chunk_size_for ~message_size_bytes ~segment_count =
    max 1 (ceil_div message_size_bytes segment_count)

  let segment_count_for ~message_size_bytes ~chunk_size =
    ceil_div message_size_bytes chunk_size

  (* Growth loop: if chunks do not fit and chunk_size is 1, drop;
     otherwise bump the count, jumping straight to message_size when
     the chunk size would not shrink. *)
  let next_segment_count ~message_size_bytes ~segment_count ~chunk_size =
    if chunk_size = 1 then None
    else
      let next = segment_count + 1 in
      let next_chunk = chunk_size_for ~message_size_bytes ~segment_count:next in
      Some (if next_chunk = chunk_size then message_size_bytes else next)

  let build_chunk_error =
    "remote-control segment count exceeds maximum"

  let build_chunk_allowed segment_count =
    segment_count <= segment_count_max

  (* Chunks are standard base64 of raw message slices; every chunk
     envelope keeps client/stream/seq of the original. *)
  let chunk_encoding = "base64-standard"
  let chunk_keeps_envelope_identity = true
end

(* ---------------------------------------------------------------- *)
(* Mcp_conn: connection_manager required/status/policy/resources.  *)
(* ---------------------------------------------------------------- *)

module Mcp_conn = struct
  (* --- required --- *)
  (* Readiness is recorded before waiting; a missing required server
     is a failure entry, not an early return; cached-catalog
     readiness skips the wait; failures accumulate in required
     order and join with "; ". *)
  let required_wait_order =
    [ "record_startup_readiness"; "per_server_check"; "collect_failures";
      "join_details" ]

  let required_missing_error server =
    Printf.sprintf "required MCP server `%s` was not initialized" server

  let startup_outcome_error = function
    | `Cancelled -> "MCP startup cancelled"
    | `Failed error -> error

  let required_failures_error failures =
    Printf.sprintf "required MCP servers failed to initialize: %s"
      (String.concat "; "
         (List.map (fun (server, error) -> server ^ ": " ^ error) failures))

  let required_span = "session_init.required_mcp_wait"

  (* The manager must already be reachable through McpRuntime so
     startup elicitation can resolve while validation waits. *)
  let required_wait_needs_runtime_reachable = true

  (* --- status --- *)
  (* Observing a server must not start it: dormant + not cancelled
     reports NotStarted without touching the client. *)
  let status_decision ~dormant ~cancelled =
    if dormant && not cancelled then `Not_started else `Client_status

  (* Retry detection: no reconnect in flight, not cancelled, a
     peeked startup failure that is not authentication-required.
     Apps manages its own reconnects; pending handshakes are left
     alone. *)
  let has_failed_startup_for_retry ~has_reconnect ~cancelled ~peeked
      ~auth_required =
    (not has_reconnect) && (not cancelled) && peeked && not auth_required

  (* Reusable status catalog: fixed status credentials for the
     requested store and Connected-or-Starting; deferred unrequested
     clients are left alone. *)
  let has_reusable_status_catalog ~known ~fixed_credentials ~status =
    known && fixed_credentials
    && (status = "Connected" || status = "Starting")

  (* connection_statuses seeds Disabled for disabled servers, then
     live statuses overwrite by key. *)
  let statuses_seed_disabled_first = true

  (* --- network_policy --- *)
  let network_policy_metadata_fields =
    [ "enabled"; "mode"; "allowedDomains"; "deniedDomains";
      "hardDenyAllowlistMisses" ]

  (* Any caller-supplied policy meta is stripped up front; the
     trusted value is inserted only when both the client and the
     server capability advertise it.  Mutable grants are captured
     once per call (OnceLock) and kept through recovery. *)
  let policy_meta_strip_first = true
  let policy_captured_once_per_call = true

  let policy_meta_applies ~client_supports ~server_advertises =
    client_supports && server_advertises

  let policy_source_unavailable =
    "MCP network policy metadata source is unavailable"

  let policy_authority_missing =
    "MCP server has no captured permission authority"

  let policy_meta_not_object = "MCP request metadata must be an object"

  (* Metadata carries no proxy endpoints or credentials. *)
  let policy_meta_excludes_endpoints = true

  (* --- resources --- *)
  let resource_operations =
    [ "list_all_resources"; "list_all_resource_templates";
      "list_resources"; "list_resource_templates"; "read_resource" ]

  (* Template listing is skipped per-server by capability; the
     cache key scopes by server identity. *)
  let skips_template_listing_is_per_server = true

  (* Early-apps discovery uses the initialized Apps client; a
     not-yet-initialized Apps client is an error, not a wait. *)
  let early_apps_requires_initialized = true

  (* client_by_name resolves through the server key; environment id
     comes from the server definition, not the call. *)
  let server_environment_from_definition = true
end

(* ---------------------------------------------------------------- *)
(* Cloud: auth currency / CLI config / thread title / visible.     *)
(* ---------------------------------------------------------------- *)

module Cloud = struct
  let cloud_origin = "https://codex-cloud-backend.chatgpt.com"

  (* --- auth currency --- *)
  (* current_auth: load with cached auth (api-key env disabled,
     mode allowlist, cached identity), token must exist, ChatGPT
     modes must keep the same login owner, same-login is token
     equality or a non-empty matching ChatGPT user id, and the
     final gate is chatgpt-auth + not fedramp + account match +
     same login + unexpired (PAT tolerates unparseable expiry). *)
  let current_auth_order =
    [ "load_auth_with_cached"; "token_present"; "login_owner_match";
      "same_login"; "final_gate" ]

  let auth_read_error = "Could not read your ChatGPT sign-in."

  let same_login ~token_equal ~mode_is_chatgpt ~stored_user_id
      ~current_user_id =
    token_equal
    || (mode_is_chatgpt
        &&
        match stored_user_id with
        | Some user -> trim user <> "" && current_user_id = Some user
        | None -> false)

  let expiry_gate ~parse_ok ~expiry_future ~mode_is_pat =
    if parse_ok then expiry_future else mode_is_pat

  let current_auth_gate ~is_chatgpt_auth ~is_fedramp ~account_matches
      ~same_login ~expiry_ok =
    is_chatgpt_auth && (not is_fedramp) && account_matches && same_login
    && expiry_ok

  (* uploaded_skills / builtin_skill_files / installed re-check auth
     before and after the catalog call; a changed sign-in maps to
     the reopen wording, a catalog failure degrades to default /
     preflight rejection per surface. *)
  let auth_checked_before_and_after = true

  let skills_sign_in_changed =
    "Your ChatGPT sign-in changed. Reopen Cloud to load skills."

  let skills_load_failed = "Could not load your ChatGPT account skills."

  let skills_discovery_failure_is_default = true

  let builtin_skills_reopen =
    "Reopen Cloud to load skills with your current ChatGPT sign-in."

  let builtin_skill_text_failed =
    "Could not load the selected ChatGPT skill as text. Try again or \
     remove the mention."

  let plugins_load_failed = "Could not load your ChatGPT account plugins."
  let plugins_invalid_response = "Invalid Cloud plugin catalog response."

  (* current_token checks the login permit on both sides of the
     auth load. *)
  let token_permit_checked_twice = true

  (* --- validate_cli_config --- *)
  let validate_cli_order =
    [ "workload_identity_gate"; "config_server_applied";
      "client_requirements"; "production_backend_gate" ]

  let workload_identity_wording =
    "Cloud is unavailable with workload identity"

  let production_backend_wording =
    "Cloud requires the production ChatGPT backend"

  (* client_requirements strips hooks/apps/rules/auto_review/
     guardian/additional instructions, removes hooks feature
     entries, and drops an emptied feature set. *)
  let stripped_requirement_fields =
    [ "hooks"; "apps"; "rules"; "auto_review"; "guardian_policy_config";
      "additional_developer_instructions" ]

  let stripped_feature_entries = [ "hooks"; "codex_hooks" ]

  (* device_client_requirements strips sandbox/web-search/computer-
     use/windows/workload-grants, then anything left beyond login
     methods, workspaces, credential store and network is a bail. *)
  let device_stripped_fields =
    [ "allowed_sandbox_modes"; "allowed_web_search_modes"; "computer_use";
      "windows"; "workload_grants" ]

  let device_allowed_remainder =
    [ "allowed_login_methods"; "allowed_chatgpt_workspaces";
      "cli_auth_credentials_store"; "network" ]

  let managed_requirements_wording =
    "Cloud cannot enforce managed execution requirements"

  (* --- thread_title --- *)
  let title_timeout_secs = 30
  let title_stream_idle_timeout_secs = 30
  let title_max_bytes = 8 * 1024
  let title_instructions = "Generate a thread title from the user prompt."
  let title_thread_source = "thread_title"
  let title_no_constraint = "NO_CONSTRAINT"

  (* Backend URL: https, allowed ChatGPT host, no userinfo/query/
     fragment. *)
  let backend_url_valid ~scheme ~host_allowed ~username_empty
      ~password_absent ~query_absent ~fragment_absent =
    scheme = "https" && host_allowed && username_empty && password_absent
    && query_absent && fragment_absent

  let backend_url_error = "invalid Cloud ChatGPT backend URL"

  (* Origin match is required only for a configured base URL. *)
  let require_origin_match = function
    | `Configured -> true
    | `Default -> false

  let title_generate_order =
    [ "accounts_check"; "select_unique_account"; "resolve_origin";
      "routing_override"; "build_provider"; "stream"; "collect_title" ]

  let title_auth_config_error =
    "could not configure Cloud title authentication"

  let title_routing_unavailable = "Cloud title routing is unavailable"
  let title_account_unavailable = "Cloud title account is unavailable"
  let title_origin_invalid = "invalid Cloud title backend origin"
  let title_origin_unavailable = "Cloud title backend origin is unavailable"
  let title_routing_override_invalid = "invalid Cloud title routing override"
  let title_request_failed = "Cloud title request failed"
  let title_stream_failed = "Cloud title stream failed"
  let title_too_large = "Cloud title is too large"
  let title_empty = "Cloud title response is empty"
  let title_stream_ended = "Cloud title stream ended before completion"

  (* Account selection: exactly one matching account, not
     deactivated, not fedramp-compliant workspace. *)
  let title_account_selectable ~matches ~deactivated ~fedramp_workspace
      ~duplicate =
    matches && (not deactivated) && (not fedramp_workspace) && not duplicate

  (* Origin: NO_CONSTRAINT keeps the bootstrap origin; an explicit
     origin must be https allowed-host, path exactly "/", and match
     the bootstrap origin when required; absent is unavailable. *)
  let title_origin_decision = function
    | Some "NO_CONSTRAINT" -> `Bootstrap_origin
    | Some _ -> `Validate_explicit
    | None -> `Unavailable

  let routing_override = function
    | Some "NO_CONSTRAINT" -> Ok None
    | Some "us" -> Ok (Some "us")
    | Some "us_cr" -> Ok (Some "us_cr")
    | _ -> Error title_routing_override_invalid

  (* Provider retry is fully disabled; store/stream/tools shape is
     fixed; reasoning effort is added only when present. *)
  let title_retry_disabled = true
  let title_store = false
  let title_stream = true
  let title_tool_choice = "none"
  let title_parallel_tool_calls = false

  (* Title text: last non-commentary assistant message wins, output
     text parts concatenate under the byte cap; Completed with no
     title is empty; stream end without Completed bails. *)
  let title_message_accepted ~role ~is_commentary =
    role = "assistant" && not is_commentary

  let title_part_fits ~current_len ~part_len =
    current_len + part_len <= title_max_bytes

  (* --- visible / events --- *)
  (* Visible set: retain drops ids no longer visible, cancel is
     idempotent, preload only for known reply ids. *)
  let visible_retain_drops_absent = true
  let visible_cancel_idempotent = true

  let can_preload ~known_reply = known_reply

  (* events: turn/transcript/item-summary mapping drops unknown
     item kinds to None rather than erroring the transcript. *)
  let unknown_item_summary_is_none = true
end

(* ---------------------------------------------------------------- *)
(* Goldens: crate goldens semantics (registration only).           *)
(* ---------------------------------------------------------------- *)

module Goldens = struct
  (* (crate, .rs files, lines, .snap files, tokio tests, unit
     tests); re-measured from the upstream tree at 52baeae during
     transcription, same method and totals as round 19 (11 crates
     including app-server-remote-client and noop-macros). *)
  let crates =
    [ ("app-server", 436, 243372, 5, 1668, 163);
      ("app-server-protocol", 98, 43925, 0, 0, 394);
      ("codex-mcp", 73, 36538, 1, 164, 145);
      ("app-server-transport", 37, 19692, 0, 121, 49);
      ("app-server-daemon", 37, 13379, 0, 80, 25);
      ("app-server-client", 36, 14468, 0, 71, 34);
      ("app-server-test-client", 9, 3939, 0, 0, 5);
      ("feedback", 16, 4290, 0, 12, 34);
      ("websocket-auth", 2, 769, 0, 0, 14);
      ("app-server-remote-client", 6, 1923, 0, 2, 5);
      ("app-server-protocol-noop-macros", 1, 20, 0, 0, 0) ]

  let totals =
    List.fold_left
      (fun (rs, lines, snap, tokio, unit)
           (_, rs', lines', snap', tokio', unit') ->
        ( rs + rs', lines + lines', snap + snap', tokio + tokio',
          unit + unit' ))
      (0, 0, 0, 0, 0) crates

  let snapshots =
    [ "all__suite__v2__guardian_v2__v3_sync__recorded_v3_review_request_history.snap";
      "all__suite__v2__thread_resume__account_tests__thread_resume_account_mismatch.snap";
      "all__suite__v2__thread_resume__model_written_goal_as_untrusted_tool_output.snap";
      "all__suite__v2__thread_sample__sample_compacted_parent_with_pending_tool_call.snap";
      "all__suite__v2__thread_sample__sample_inherits_parent_context.snap";
      "codex_mcp__connection_manager__tests__mcp_init_error_display_quotes_server_names.snap" ]

  let split_insta text =
    let lines = split_on_char '\n' text in
    let rec go header = function
      | [] -> (List.rev header, [])
      | "---" :: rest -> (List.rev header, rest)
      | line :: rest -> go (line :: header) rest
    in
    go [] lines

  let insta_body text =
    let _, body = split_insta text in
    String.concat "\n" body

  let insta_bodies_equal a b = insta_body a = insta_body b

  let insta_update_modes = [ "auto"; "always"; "new"; "unseen"; "no" ]
end

(* ---------------------------------------------------------------- *)
(* Differential_scan: registry extension, registration only.       *)
(* ---------------------------------------------------------------- *)

module Differential_scan = struct
  let entries =
    [ "outgoing cancellation scope|app-server/src/outgoing_message.rs|codex_appserver_outgoing_thread_subprocessors Outgoing|jsonrpc-bytes|process userVerification sample search scopes by method";
      "outgoing abort pending|app-server/src/outgoing_message.rs|codex_appserver_outgoing_thread_subprocessors Outgoing|notification-order|turn state changed wording for every pending";
      "outgoing context replace|app-server/src/outgoing_message.rs|codex_appserver_outgoing_thread_subprocessors Outgoing|state-compare|replaced unresolved context warns";
      "outgoing connection closed order|app-server/src/outgoing_message.rs|codex_appserver_outgoing_thread_subprocessors Outgoing|notification-order|replays stop before pending abort";
      "outgoing notify unknown id|app-server/src/outgoing_message.rs|codex_appserver_outgoing_thread_subprocessors Outgoing|jsonrpc-bytes|dropped receiver vs missing callback warnings";
      "outgoing thread cancel|app-server/src/outgoing_message.rs|codex_appserver_outgoing_thread_subprocessors Outgoing|state-compare|unrecorded requests never thread-cancelled";
      "thread goal feature gate|app-server/src/request_processors/thread_goal_processor.rs|codex_appserver_outgoing_thread_subprocessors Thread_sub|jsonrpc-bytes|goals disabled before thread parse";
      "thread goal ephemeral|app-server/src/request_processors/thread_goal_processor.rs|codex_appserver_outgoing_thread_subprocessors Thread_sub|jsonrpc-bytes|ephemeral wording with thread id";
      "thread queue add order|app-server/src/request_processors/thread_queue_processor.rs|codex_appserver_outgoing_thread_subprocessors Thread_sub|jsonrpc-bytes|image urls before require thread";
      "thread queue start guards|app-server/src/request_processors/thread_queue_processor.rs|codex_appserver_outgoing_thread_subprocessors Thread_sub|jsonrpc-bytes|resume first then active turn";
      "thread attachment limits|app-server/src/request_processors/thread_attachments.rs|codex_appserver_outgoing_thread_subprocessors Thread_sub|jsonrpc-bytes|64KiB payload 256 type identity 100 page";
      "thread attachment error class|app-server/src/request_processors/thread_attachments.rs|codex_appserver_outgoing_thread_subprocessors Thread_sub|jsonrpc-bytes|invalid_params not invalid_request";
      "thread delete root validation|app-server/src/request_processors/thread_delete.rs|codex_appserver_outgoing_thread_subprocessors Thread_sub|notification-order|validate prepare delete notify order";
      "project validation|app-server/src/request_processors/projects.rs|codex_appserver_outgoing_thread_subprocessors Thread_sub|jsonrpc-bytes|name idempotency roots thread ids order";
      "project store error downgrade|app-server/src/request_processors/projects.rs|codex_appserver_outgoing_thread_subprocessors Thread_sub|jsonrpc-bytes|not found text downgrades to invalid_params";
      "daemon settings defaults|app-server-daemon/src/settings.rs|codex_appserver_outgoing_thread_subprocessors Daemon|state-compare|60 minute interval 60s grace 300s max";
      "daemon settings load for stop|app-server-daemon/src/settings.rs|codex_appserver_outgoing_thread_subprocessors Daemon|state-compare|over max grace discarded not clamped";
      "daemon settings save merge|app-server-daemon/src/settings.rs|codex_appserver_outgoing_thread_subprocessors Daemon|file-compare|unknown keys survive tmp rename";
      "daemon update policy|app-server-daemon/src/update_policy.rs|codex_appserver_outgoing_thread_subprocessors Daemon|state-compare|absent feature entry allows updates";
      "daemon diagnostics emit|app-server-daemon/src/diagnostics.rs|codex_appserver_outgoing_thread_subprocessors Daemon|state-compare|terminal drops redirected stderr writes";
      "daemon child failure classify|app-server-daemon/src/telemetry.rs|codex_appserver_outgoing_thread_subprocessors Daemon|state-compare|reverse line scan fixed labels only";
      "remote protocol envelope|app-server-transport/src/transport/remote_control/protocol.rs|codex_appserver_outgoing_thread_subprocessors Remote|jsonrpc-bytes|optional keys skipped never null";
      "remote url normalize|app-server-transport/src/transport/remote_control/protocol.rs|codex_appserver_outgoing_thread_subprocessors Remote|jsonrpc-bytes|chatgpt https localhost http trailing slash";
      "remote desired state|app-server-transport/src/transport/remote_control/desired_state.rs|codex_appserver_outgoing_thread_subprocessors Remote|state-compare|persisted 1 enabled null disabled";
      "remote enable order|app-server-transport/src/transport/remote_control/desired_state.rs|codex_appserver_outgoing_thread_subprocessors Remote|notification-order|account recheck before set preference";
      "remote segment reassembly|app-server-transport/src/transport/remote_control/segment.rs|codex_appserver_outgoing_thread_subprocessors Remote|notification-order|in order chunks metadata mismatch drops";
      "remote segment split|app-server-transport/src/transport/remote_control/segment.rs|codex_appserver_outgoing_thread_subprocessors Remote|state-compare|150KiB pass 100KiB target count growth";
      "mcp required servers|codex-mcp/src/connection_manager/required.rs|codex_appserver_outgoing_thread_subprocessors Mcp_conn|jsonrpc-bytes|failures accumulate joined semicolon";
      "mcp status dormant|codex-mcp/src/connection_manager/status.rs|codex_appserver_outgoing_thread_subprocessors Mcp_conn|state-compare|observing never starts dormant server";
      "mcp network policy meta|codex-mcp/src/connection_manager/network_policy.rs|codex_appserver_outgoing_thread_subprocessors Mcp_conn|jsonrpc-bytes|caller meta stripped trusted inserted once";
      "cloud auth currency|app-server-client/src/cloud_backend/auth.rs|codex_appserver_outgoing_thread_subprocessors Cloud|state-compare|owner same login expiry fedramp gates";
      "cloud cli config validate|app-server-client/src/cloud_backend/auth.rs|codex_appserver_outgoing_thread_subprocessors Cloud|jsonrpc-bytes|workload identity production backend bails";
      "cloud requirements strip|app-server-client/src/cloud_backend/auth.rs|codex_appserver_outgoing_thread_subprocessors Cloud|state-compare|hooks apps rules stripped remainder bails";
      "cloud title routing|app-server-client/src/cloud_backend/thread_title.rs|codex_appserver_outgoing_thread_subprocessors Cloud|jsonrpc-bytes|unique account origin routing override";
      "cloud title collect|app-server-client/src/cloud_backend/thread_title.rs|codex_appserver_outgoing_thread_subprocessors Cloud|notification-order|last non commentary 8KiB cap empty bail";
      "crate goldens inventory|app-server/tests/suite/v2/snapshots|codex_appserver_outgoing_thread_subprocessors Goldens|file-compare|6 snapshots header excluded" ]

  let count = List.length entries
  let first_index = 115

  let split_entry entry =
    match split_on_char '|' entry with
    | [ name; upstream; occx; meth; deviation ] ->
        Some (name, upstream, occx, meth, deviation)
    | _ -> None

  let methods =
    dedupe_preserve
      (List.filter_map
         (fun entry ->
           match split_entry entry with
           | Some (_, _, _, meth, _) -> Some meth
           | None -> None)
         entries)
end

(* ---------------------------------------------------------------- *)
(* Precision: constants + ordering corners.                        *)
(* ---------------------------------------------------------------- *)

module Precision = struct
  let constants =
    [ ("attachment_payload_max_bytes", "65536");
      ("attachment_type_max_bytes", "256");
      ("attachment_identity_max_bytes", "256");
      ("attachment_page_max", "100");
      ("attachments_per_thread_max", "100");
      ("project_idempotency_max_bytes", "512");
      ("daemon_update_interval_default_minutes", "60");
      ("daemon_shutdown_grace_default_secs", "60");
      ("daemon_shutdown_grace_max_secs", "300");
      ("segment_target_bytes", "102400");
      ("segment_max_bytes", "153600");
      ("segment_reassembled_max_bytes", "104857600");
      ("segment_count_max", "1024");
      ("segment_assembly_max_count", "128");
      ("cloud_title_timeout_secs", "30");
      ("cloud_title_max_bytes", "8192");
      ("differential_scan20_entries",
       string_of_int Differential_scan.count);
      ("goldens20_crates",
       string_of_int (List.length Goldens.crates)) ]

  (* Embedded constants/endpoints/env names copied verbatim into
     code this round (copy-first rule); no credential value exists
     in this surface. *)
  let embedded_constants =
    [ Outgoing.in_flight_gauge;
      Outgoing.pending_server_requests_gauge;
      Thread_sub.delete_metric; Daemon.handoff_env;
      Daemon.windows_detach_restricted; Daemon.diagnostics_target;
      Remote.enroll_path; Remote.websocket_path;
      Cloud.cloud_origin; Cloud.title_instructions ]

  let ordering_corners =
    [ "goal feature gate before thread id parse";
      "queue image urls before require thread";
      "attachment identity type before identity key";
      "project roots raw duplicate before resolved duplicate";
      "daemon load updater before grace updater-load reverse";
      "load_for_stop discards over max grace";
      "settings save preserves unknown stored keys";
      "update policy absent entry allows";
      "diagnostics terminal drop vs redirected write";
      "child failure reverse scan first decisive line";
      "remote base slash forced before path join";
      "desired resolve not allowed returns false untouched";
      "enable account recheck before set preference";
      "segment ignore check before validity gate";
      "segment metadata mismatch drops whole assembly";
      "split serialization error response only for responses";
      "required readiness recorded before waiting";
      "status observation never starts dormant server";
      "policy meta stripped before capability check";
      "cloud auth checked before and after catalog call";
      "title account uniqueness before origin resolution";
      "outgoing replays stop before pending abort";
      "notify error code logged before callback lookup" ]

  (* Pure self-check values (not executed this round). *)
  let self_checks =
    [ ( "scope process",
        Outgoing.cancellation_scope_of_method "process/kill"
        = Outgoing.Process );
      ( "scope default",
        Outgoing.cancellation_scope_of_method "thread/start"
        = Outgoing.Default );
      ( "goal gate disabled",
        Thread_sub.goal_gate ~goals_enabled:false <> Ok () );
      ( "attachment payload cap",
        Thread_sub.validate_attachment_payload ~payload_bytes:65537
        <> Ok () );
      ( "project duplicate root",
        Thread_sub.validate_project_roots
          [ ("/a", "/a"); ("/a", "/b") ]
        <> Ok () );
      ( "grace over max discarded",
        Daemon.load_for_stop_grace (Some 301) = 60 );
      ( "updates absent allowed", Daemon.updates_allowed None );
      ( "child failure socket",
        Daemon.child_failure
          "Error: app-server control socket is already in use at /x"
        = "socket_already_exists" );
      ( "chatgpt subdomain",
        Remote.is_allowed_chatgpt_host "api.chatgpt.com" );
      ( "desired persisted null",
        Remote.desired_from_persisted None = Remote.Disabled );
      ( "chunk invalid count",
        not
          (Remote.chunk_fields_valid ~segment_id:0 ~segment_count:0
             ~message_size_bytes:10 ~chunk_base64_empty:false) );
      ( "initial segment count",
        Remote.initial_segment_count (250 * 1024) = 3 );
      ( "required failures join",
        contains_sub
          (Mcp_conn.required_failures_error [ ("a", "boom") ])
          "a: boom" );
      ( "routing override us",
        Cloud.routing_override (Some "us") = Ok (Some "us") );
      ( "scan entries parse",
        List.for_all
          (fun e -> Differential_scan.split_entry e <> None)
          Differential_scan.entries );
      ( "goldens snap total",
        (fun (_, _, s, _, _) -> s) Goldens.totals = 6) ]
end
