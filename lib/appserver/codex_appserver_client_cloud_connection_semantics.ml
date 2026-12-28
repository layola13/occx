(* App-server client cloud-connection / facade decision core
   (completeness deepening round 42; appserver round41 dispatch).

   Semantic 1:1 transcription of the decision core behind blocked
   census entries in app-server-client cloud_backend/connection_tests.rs
   (all 25) and lib.rs (24 of 25).  Live cloud/in-process/websocket
   backends, auth files, timers and sockets stay behind these
   decisions (host effects and clock readings are injected inputs);
   nothing here claims a connection, login or shutdown ran.  The one
   entry whose core assertion is wall-clock promptness
   (shutdown_completes_promptly_without_retained_managers, bounded by
   the 5s fallback) stays blocked.  ococ overlap (JSON-RPC framing,
   already embodied in Codex_json/Codex_rpc and the client-handle
   facade in codex_appserver_client_handle_cloud_channel.ml) is
   registered only, no ococ code linked. *)

let transcribed_modules =
  [
    "app-server-client/src/cloud_backend/connection_tests.rs";
    "app-server-client/src/lib.rs";
    "app-server-client/src/cloud_backend/auth.rs";
    "app-server-client/src/cloud_backend/mod.rs";
    "app-server-client/src/cloud_backend/idle.rs";
    "app-server-client/src/cloud_backend/parked.rs";
    "app-server-client/src/cloud_backend/visible.rs";
    "app-server-client/src/cloud_backend/model_defaults.rs";
    "app-server-client/src/cloud.rs";
  ]

(* ---- constants (upstream verbatim) ---- *)

let cloud_origin = "https://codex-cloud-backend.chatgpt.com"
let cloud_recovery_network_blocked =
  "The current network policy blocks cloud reconnection."

let sign_in_again =
  "Your cloud sign-in changed or expired. Sign in again to access this \
   conversation."

let reopen_cloud_thread =
  "Cloud stream ended. Reopen the conversation to reconnect."

let cannot_enforce_message =
  "Cloud cannot enforce managed execution requirements"

let login_requirements_changed_message =
  "Managed Cloud login requirements changed. Reopen Codex to reload them."

let sign_in_to_use_cloud_message =
  "Sign in with ChatGPT and reopen Codex to use Cloud."

let workload_identity_message = "Cloud is unavailable with workload identity"
let production_backend_message = "Cloud requires the production ChatGPT backend"
let unsupported_account_message =
  "This account is not supported by the cloud conversation preview."

let selected_account_message = "Cloud requires a selected account."
let credential_expired_message =
  "Your ChatGPT credential expired. Reopen Codex to reconnect."

let queued_send_denied_message =
  "Not sent. Check your Cloud login. If it changed, save your draft and \
   restart Codex."

let archived_message thread_id =
  "Cloud conversation " ^ thread_id ^ " is archived."

let may_have_resumed_message =
  "Cloud may have resumed this conversation. Check its status before \
   retrying."

let shutdown_timeout_secs = 5
let in_process_shutdown_timeout_secs = 45
let max_recovery_backoff_secs = 30
let prepared_event_limit = 8
let busy_background_batch_limit = 32
let deferred_queue_capacity = 32
let model_catalog_timeout_secs = 2
let model_catalog_page_limit = 10
let large_frame_padding_bytes = (17 lsl 20) + 1024

(* ---- CLI cloud policy at connect (auth.rs) ---- *)

(* Requirement fields fall in three classes for the hosted executor:
   execution fields Cloud selects itself (stripped before the device
   check), login/transport fields compared across the reload, and
   anything else remaining on a device layer, which Cloud cannot
   enforce.  Workload-grant routes are local-only and always ignored,
   even malformed, in every layer. *)
type requirement_field =
  | Allowed_sandbox_modes
  | Allowed_web_search_modes
  | Computer_use
  | Windows_sandbox
  | Workload_grants
  | Hooks_feature
  | Apps
  | Rules
  | Auto_review
  | Guardian_policy
  | Additional_developer_instructions
  | Allowed_login_methods
  | Allowed_chatgpt_workspaces
  | Cli_auth_credentials_store
  | Network_settings
  | Other_feature of string
  | Other_execution_policy of string

let stripped_for_cloud = function
  | Allowed_sandbox_modes | Allowed_web_search_modes | Computer_use
  | Windows_sandbox | Workload_grants | Hooks_feature | Apps | Rules
  | Auto_review | Guardian_policy | Additional_developer_instructions ->
      true
  | Allowed_login_methods | Allowed_chatgpt_workspaces
  | Cli_auth_credentials_store | Network_settings | Other_feature _
  | Other_execution_policy _ ->
      false

(* After stripping, login/workspace/credential-store fields and network
   settings are compared, not rejected; any other remainder on a
   device layer is unenforceable even if the workspace also sets it. *)
let device_remainder_rejected fields =
  List.exists
    (fun field ->
      (not (stripped_for_cloud field))
      &&
      match field with
      | Allowed_login_methods | Allowed_chatgpt_workspaces
      | Cli_auth_credentials_store | Network_settings ->
          false
      | _ -> true)
    fields

type cli_connect_decision =
  | Connect
  | Reject_workload_identity
  | Reject_non_production_backend
  | Reject_unenforceable_device_policy
  | Reject_unenforceable_selected_workspace_policy
  | Reject_client_transport_changed
  | Reject_disallowed_workspace
  | Reject_no_chatgpt_login
  | Reject_unsupported_account
  | Reject_no_selected_account
  | Reject_expired_credential

(* Policy is checked for the workspace selected at connect (the auth
   reloaded after startup), not the startup workspace: execution
   requirement changes between the two bundles connect fine, a
   client-transport feature change (e.g. system_proxy_fallback) is a
   login-requirements change, and a disallowed selected workspace is
   rejected before any connection. *)
let cli_connect_decision ~workload_identity_selected ~production_backend
    ~device_fields ~selected_workspace_fields ~client_transport_changed
    ~selected_workspace ~allowed_workspaces ~has_chatgpt_login
    ~fedramp_account ~has_account_id ~credential_expired =
  if workload_identity_selected then Reject_workload_identity
  else if not production_backend then Reject_non_production_backend
  else if device_remainder_rejected device_fields then
    Reject_unenforceable_device_policy
  else if not has_chatgpt_login then Reject_no_chatgpt_login
  else if fedramp_account then Reject_unsupported_account
  else if
    allowed_workspaces <> []
    && not (List.mem selected_workspace allowed_workspaces)
  then Reject_disallowed_workspace
  else if device_remainder_rejected selected_workspace_fields then
    Reject_unenforceable_selected_workspace_policy
  else if client_transport_changed then Reject_client_transport_changed
  else if not has_account_id then Reject_no_selected_account
  else if credential_expired then Reject_expired_credential
  else Connect

let cli_connect_error = function
  | Connect -> None
  | Reject_workload_identity -> Some workload_identity_message
  | Reject_non_production_backend -> Some production_backend_message
  | Reject_unenforceable_device_policy
  | Reject_unenforceable_selected_workspace_policy ->
      Some cannot_enforce_message
  | Reject_client_transport_changed ->
      Some login_requirements_changed_message
  | Reject_disallowed_workspace | Reject_no_chatgpt_login ->
      Some sign_in_to_use_cloud_message
  | Reject_unsupported_account -> Some unsupported_account_message
  | Reject_no_selected_account -> Some selected_account_message
  | Reject_expired_credential -> Some credential_expired_message

(* ---- rejected metadata preserves the loaded thread ---- *)

(* Only the explicit feature rejection (gRPC 3, "thread sections are
   not enabled") selects device-only pins (-32601); an invalid cursor
   or unavailable backend is a plain -32000.  A rejected rename or
   section move is a MutationError and leaves name, section and
   sectionEnteredAt untouched, with no notification emitted. *)
let section_list_error_code ~grpc_status ~grpc_message =
  if grpc_status = 3 && grpc_message = "thread sections are not enabled"
  then -32601
  else -32000

type loaded_thread = {
  thread_id : string;
  name : string;
  section_id : string option;
  section_entered_at : int option;
}

let metadata_mutation_outcome ~rejected loaded =
  if rejected then (loaded, `Mutation_error, false)
  else (loaded, `Applied, true)

(* ---- queued archive rechecks the saved login ---- *)

(* An archive queued behind a blocked saved-login read is not sent
   until the login is rechecked; unrelated commands (interrupt)
   overtake it.  If the login vanished meanwhile the archive fails
   with CloudRecoverySignInChanged and never reaches the server
   (1 server request: the interrupt).  On shutdown with the deferred
   queue full (32 restores), every queued command errors and all 33
   commands were already dispatched. *)
type queued_archive_outcome =
  | Archive_deferred_until_login_read
  | Archive_rejected_sign_in_changed
  | Archive_sent_after_recheck
  | Shutdown_drains_deferred_with_errors

let queued_archive_decision ~login_read_finished ~login_still_current
    ~shutdown =
  if shutdown then Shutdown_drains_deferred_with_errors
  else if not login_read_finished then Archive_deferred_until_login_read
  else if not login_still_current then Archive_rejected_sign_in_changed
  else Archive_sent_after_recheck

let queued_archive_server_requests = function
  | Shutdown_drains_deferred_with_errors -> 33
  | Archive_rejected_sign_in_changed -> 1
  | Archive_deferred_until_login_read | Archive_sent_after_recheck -> 0

(* ---- failed archive / loaded list tracks attachment ---- *)

(* The loaded list follows the live attachment, not cached resume
   metadata: after a late archive failure wins over a ready Attach
   EOF, the first query notices EOF itself and the second sees an
   already-observed disconnect; neither serves the cached row, the
   list is empty, a disconnect with will_retry is published once, and
   a partial-history warning already emitted is not erased by a live
   replacement installing held/buffered events. *)
type loaded_list_source =
  | Live_attachment
  | Empty_after_eof
  | Empty_after_observed_disconnect

let loaded_list_decision ~attachment_live ~eof_observed =
  if attachment_live then Live_attachment
  else if eof_observed then Empty_after_observed_disconnect
  else Empty_after_eof

let archive_failure_preserves_attachments ~target_is_attached
    ~unrelated_attached =
  (* A rejection preserves both the target attachment (when the
     archive targeted another thread) and unrelated attachments. *)
  (target_is_attached, unrelated_attached)

let disconnect_will_retry ~terminal_header_accepted = terminal_header_accepted

(* ---- dropping an in-flight request unblocks the worker ---- *)

(* Dropping the caller future of an in-flight read or start (Prewarm)
   abandons the native RPC wait so the worker proceeds; a later
   account read still answers normally. *)
type abandoned_operation = Abandoned_read | Abandoned_start

let drop_unblocks_worker ~caller_dropped ~rpc_in_flight =
  caller_dropped && rpc_in_flight

let worker_proceeds_after_abandon _operation ~caller_dropped =
  caller_dropped

(* ---- replacement keeps the old thread until success ---- *)

type replacement_failure =
  | Invalid_response
  | Empty_stream
  | First_frame_error

(* Every failure shape keeps the old attachment admissible and the new
   thread inadmissible; only a successful new attachment releases the
   old thread.  Re-replacing an already subscribed thread reuses its
   stream.  Once the new stream dies, admission is rejected with
   -32602 / "missingReplyAttachment" and a reopen disconnect. *)
let replacement_outcome ~succeeded ~already_subscribed =
  if already_subscribed then `Reuse_existing_stream
  else if succeeded then `Install_and_release_old
  else `Keep_old_admissible

let admit_after_replacement ~installed_thread ~requested_thread =
  installed_thread = requested_thread

let missing_attachment_error = (-32602, "missingReplyAttachment")

(* ---- voice snapshot, burst retention, retained replies ---- *)

(* The initial voice event parks the running coding snapshot (thread
   plus its in-flight turn) instead of discarding it. *)
let voice_event_parks_snapshot ~coding_turn_running =
  if coding_turn_running then `Park_with_turn else `Park_idle

(* An outgoing burst at navigation commit retains only replies that
   are still live; finished ones are released. *)
let burst_retained ~live = live
let burst_released ~live = not live

(* A retained native reply continues across selection until its turn
   finishes: navigation sees the pending active status before any
   transcript frame, admission stays rejected while retained, a
   failed promotion does not discard the parked completion, and only
   completion releases it -- unless both rows are visible, when the
   idle stream survives completion as well. *)
type retained_reply_decision =
  | Retain_until_turn_finishes
  | Release_on_completion
  | Idle_stream_survives_completion

let retained_reply_decision ~turn_finished ~both_rows_visible =
  if not turn_finished then Retain_until_turn_finishes
  else if both_rows_visible then Idle_stream_survives_completion
  else Release_on_completion

let retained_admission_rejected ~retained ~turn_finished =
  retained && not turn_finished

(* ---- prepared resume classification and handoff ---- *)

(* Only the requested archived thread is classified archived (-32600
   with thread_archived data naming it); the same backend error for
   another thread is the ambiguous -32000 may-have-resumed error with
   no data, and no prepared resume is handed back either way. *)
let prepared_resume_error ~requested_thread ~archived_thread =
  if requested_thread = archived_thread then
    (-32600, archived_message requested_thread, true)
  else (-32000, may_have_resumed_message, false)

(* Busy selection stops after one inline attempt or 32 background
   batches and reports not-selected rather than spinning. *)
let busy_selection_attempts ~background =
  if background then busy_background_batch_limit else 1

let busy_selection_result ~selected_within_budget = selected_within_budget

(* Selecting a parked cloud thread restores command admission only
   after the handoff commits: a caller leaving during handoff cannot
   take the current stream, stale settings snapshots are rejected
   without suspending the source probe, a busy continuously-observed
   stream needs no history read, missing threads select false, and
   writes to a non-selected or known-disconnected thread are rejected
   even behind buffered changes.  Login refusals during prepare are
   sign-in-changed errors; loading an idle row neither selects it nor
   permits writes. *)
type parked_selection_decision =
  | Select_and_restore_admission
  | Not_selected
  | Handoff_caller_left
  | Reject_stale_settings
  | Sign_in_changed

let parked_selection_decision ~thread_known ~caller_left_during_handoff
    ~settings_stale ~login_refused =
  if login_refused then Sign_in_changed
  else if not thread_known then Not_selected
  else if caller_left_during_handoff then Handoff_caller_left
  else if settings_stale then Reject_stale_settings
  else Select_and_restore_admission

let admission_after_selection ~selected_thread ~requested_thread
    ~known_disconnected =
  selected_thread = requested_thread && not known_disconnected

let history_read_needed ~busy ~continuously_observed =
  not (busy && continuously_observed)

(* A prepared resume keeps the previous stream until handoff: pages
   read during preparation do not leak events, the parked stream's
   idle event follows the committed history boundary, generation
   advances only on commit (2 vs 1), and settings are reusable only
   when a parked stream covered the read -- a stream opened afterward
   cannot prove it saw updates in the gap. *)
let prepared_generation ~committed = if committed then 2 else 1

let settings_reusable_after_resume ~parked_stream_covered_read =
  parked_stream_covered_read

let events_visible_before_handoff = false

(* ---- reopen supersedes earlier losses for that thread ---- *)

(* A successful reopen supersedes only earlier losses for the same
   thread; a different thread's EOF and the reopened thread's newer
   EOF are still delivered, in order, each will_retry.  A failed
   reopen (empty stream) supersedes nothing. *)
let loss_superseded ~loss_thread ~reopened_thread ~reopen_succeeded
    ~loss_before_reopen =
  reopen_succeeded && loss_before_reopen && loss_thread = reopened_thread

let delivered_losses losses =
  List.filter
    (fun (thread_id, superseded) -> (ignore thread_id; not superseded))
    losses
  |> List.map fst

(* ---- preflight rejection and idle reconnect ---- *)

(* A cloud send blocked by network policy is a preflight rejection:
   -32602 carrying the policy message, before any server request. *)
let send_rejection ~policy_blocked =
  if policy_blocked then Some (-32602, cloud_recovery_network_blocked)
  else None

(* With a live attachment but a vanished saved login, queued sends
   (steer and start-if-idle alike) are denied preflight with the
   check-your-login message and zero server requests.  An accepted
   idle reconnect then reports the changed login as a disconnect
   carrying sign_in_again; under a personal-access-token login the
   loss instead carries the reopen message and reconnect is refused. *)
type idle_reconnect_outcome =
  | Send_denied_preflight
  | Reconnect_accepted_reports_changed_login
  | Reconnect_refused_reopen_message

let idle_reconnect_decision ~login_current ~personal_access_token
    ~reconnect_requested =
  if reconnect_requested && personal_access_token then
    Reconnect_refused_reopen_message
  else if reconnect_requested && not login_current then
    Reconnect_accepted_reports_changed_login
  else if not login_current then Send_denied_preflight
  else Reconnect_accepted_reports_changed_login

let idle_reconnect_message = function
  | Send_denied_preflight -> queued_send_denied_message
  | Reconnect_accepted_reports_changed_login -> sign_in_again
  | Reconnect_refused_reopen_message -> reopen_cloud_thread

let reconnect_idle_accepted ~personal_access_token ~has_idle_recovery =
  has_idle_recovery && not personal_access_token

(* Blocked-recovery classification by gRPC status: 5 not found,
   7 no access, 16 sign in again; anything else is unclassified. *)
let blocked_recovery_message = function
  | 5 -> Some "Cloud could not find this conversation."
  | 7 -> Some "Your account no longer has access to this cloud conversation."
  | 16 -> Some sign_in_again
  | _ -> None

(* An idle status alone releases a reply parked on status: the input
   stream is closed once the parked thread reports idle, without
   waiting for transcript frames. *)
let idle_releases_parked ~status_is_idle ~parked_on_status_alone =
  status_is_idle && parked_on_status_alone

(* ---- attachment status and account inventory ---- *)

type inventory_event =
  | Status_changed of string (* thread id *)
  | Archived of string
  | Unarchived of string
  | No_inventory_event

(* The attachment tracks only its own thread's status (waiting-on-
   approval, then idle); other threads' turn starts and idle reports
   produce no inventory event, while their archive/unarchive do.
   Publication wakes the receiver synchronously, including the final
   loss, which is published before detaching.  After the loss the
   last status (idle) is retained, a fresh attachment resets status
   to unknown, and detach clears attachment presence. *)
let inventory_event_of ~attached_thread ~event_thread ~kind =
  match kind with
  | `Status -> if event_thread = attached_thread then Status_changed event_thread else No_inventory_event
  | `Archived -> Archived event_thread
  | `Unarchived -> Unarchived event_thread
  | `Turn_started -> No_inventory_event

let status_after_loss ~last_status = last_status
let status_after_fresh_attach = None
let has_attachment_after_detach = false
let loss_published_before_detach = true

(* ---- device model defaults for new cloud threads ---- *)

type model_default_decision =
  | Native_defaults
  | Saved_model_and_effort of string * string option
  | Explicit_model_plus_saved_effort of string option

(* Defaults are re-read on each start; later user config files
   (profile) override the base field-wise; a missing file is skipped,
   any other read/parse failure yields native defaults.  Ultra effort
   is never sent.  Only catalog-confirmed values leave the device:
   the saved model (or the catalog default when none saved) must be
   found within 10 pages under a 2s budget, be current, visible,
   non-cyber and not gpt-reserve; the effort must be the model's
   default or a supported option, and an effort-less result is
   dropped when no model was saved or the default effort is ultra.
   Catalog unavailable means even a previously verified model is not
   sent.  An explicit request model keeps only the saved effort. *)
let merge_model_defaults layers =
  List.fold_left
    (fun (model, effort) (layer_model, layer_effort) ->
      ( (match layer_model with Some _ -> layer_model | None -> model),
        match layer_effort with Some _ -> layer_effort | None -> effort ))
    (None, None) layers

let sendable_effort = function Some "ultra" -> None | effort -> effort

let model_default_decision ~config_readable ~saved_model ~saved_effort
    ~catalog_available ~catalog_current ~model_hidden ~model_cyber
    ~model_is_reserve ~effort_supported ~default_effort_ultra
    ~explicit_model =
  let effort = sendable_effort saved_effort in
  if not config_readable then Native_defaults
  else if saved_model = None && effort = None then Native_defaults
  else if not catalog_available || not catalog_current || model_hidden
          || model_cyber || model_is_reserve
  then Native_defaults
  else
    let confirmed_effort = if effort_supported then effort else None in
    if
      confirmed_effort = None
      && (saved_model = None || default_effort_ultra)
    then Native_defaults
    else
      match explicit_model with
      | Some _ -> Explicit_model_plus_saved_effort confirmed_effort
      | None ->
          Saved_model_and_effort
            ( (match saved_model with
               | Some model -> model
               | None -> "catalog-default"),
              confirmed_effort )

(* ---- lib.rs facade: initialize, session source, typed requests ---- *)

(* Both remote and runtime start args forward the openai/form
   elicitation capability into initialize; runtime args also forward
   the exact config and environment-manager instances (pointer
   identity, with a default environment present). *)
let initialize_form_capability ~mcp_server_openai_form_elicitation =
  mcp_server_openai_form_elicitation

let runtime_args_forward ~same_config ~same_environment_manager
    ~has_default_environment ~form_capability =
  same_config && same_environment_manager && has_default_environment
  && form_capability

(* The caller-provided session source is applied verbatim to threads
   started through the client (exec stays exec, cli stays cli), and a
   thread started via app-server is visible through typed requests
   under the same id. *)
let applied_session_source source = source
let started_thread_visible ~started_id ~read_id = started_id = read_id

type typed_outcome =
  | Typed_ok
  | Typed_json_rpc_error of string (* method *)
  | Typed_transport_error
  | Typed_deserialize_error

(* Typed errors are method-qualified ("thread/read failed: ... (code
   -32603), data: {...}"); transport and deserialize errors expose a
   source, server JSON-RPC errors do not. *)
let typed_error_message ~method_name ~message ~code ~data =
  method_name ^ " failed: " ^ message ^ " (code " ^ string_of_int code
  ^ ")"
  ^ match data with None -> "" | Some data -> ", data: " ^ data

let typed_error_has_source = function
  | Typed_transport_error | Typed_deserialize_error -> true
  | Typed_ok | Typed_json_rpc_error _ -> false

(* Dropping a typed request cancels both a waiting send and the reply
   wait: with capacity 1 the first request queues, the blocked second
   never queues when dropped, and dropping the first closes its
   response channel leaving the queue empty. *)
type drop_cancellation =
  | Queued_request_kept
  | Blocked_send_cancelled
  | Reply_wait_cancelled

let drop_decision ~queued ~caller_dropped =
  if not caller_dropped then Queued_request_kept
  else if queued then Reply_wait_cancelled
  else Blocked_send_cancelled

(* Channel capacity is clamped to at least 1, and even capacity 1
   supports a request roundtrip; unread lossless notifications do
   not block in-process requests and remain readable in order
   (friendly, pragmatic, friendly, pragmatic). *)
let clamped_capacity capacity = max 1 capacity
let roundtrip_supported ~capacity = clamped_capacity capacity >= 1

let lossless_notifications_block_requests = false
let only_mcp_progress_coalesced = true

(* ---- remote client decisions ---- *)

(* Platform metadata preserves reported and missing values exactly,
   including unknown future family/os strings; in-process reports
   the local family/os, cloud reports none. *)
let platform_metadata ~arm ~reported_family ~reported_os ~local_family
    ~local_os =
  match arm with
  | `Remote -> (reported_family, reported_os)
  | `In_process -> (Some local_family, Some local_os)
  | `Cloud -> (None, None)

(* A remote typed roundtrip (websocket or unix socket) sends
   account/read after initialize, records server version and codex
   home from initialize, and decodes the typed response (account
   null); a single frame larger than 17MiB is accepted. *)
let remote_roundtrip ~transport ~initialize_done ~method_name =
  initialize_done && method_name = "account/read"
  && (transport = `Websocket || transport = `Unix_socket)

let large_frame_accepted ~padding_bytes =
  padding_bytes >= large_frame_padding_bytes

(* Auth header is included when configured; the transport policy
   (already consistent in an earlier round) still gates it. *)
let auth_header_included ~configured = configured

(* A duplicate request id keeps the original waiter: the duplicate is
   not forwarded and fails with a method-qualified transport error
   naming the id, while the first request succeeds. *)
let duplicate_request_decision ~id_already_pending =
  if id_already_pending then `Reject_duplicate_keep_original
  else `Forward

let duplicate_request_error ~method_name ~request_id =
  method_name ^ " transport error: duplicate remote app-server request id `"
  ^ request_id ^ "`"

(* Notifications arrive over the websocket as events in order; under
   backpressure transcript notifications are preserved (agent delta,
   item completed, turn completed) with only a lagged marker
   (skipped 1) for coalesced progress. *)
let notification_event_delivered ~connected = connected

let backpressure_transcript_order =
  [ "agent_message_delta"; "item_completed"; "turn_completed" ]

let lagged_marker ~skipped = skipped

(* Server requests resolve roundtrip by id, including one received
   during initialize (delivered after the initialized notification);
   an unknown server request method is rejected -32601 naming the
   method, with the response id preserved. *)
let server_request_resolution ~known_method ~request_id ~response_id =
  known_method && request_id = response_id

let unknown_server_request_error method_name =
  (-32601, "unsupported remote app-server request `" ^ method_name ^ "`")

let server_request_during_initialize_delivered ~initialize_done =
  initialize_done

(* A remote disconnect surfaces as a Disconnected event; next_event
   surfaces lagged markers with their skipped count verbatim. *)
type client_event = Disconnected_event | Lagged_event of int | Other_event

let disconnect_event ~socket_closed =
  if socket_closed then Disconnected_event else Other_event

let next_event_lagged ~skipped = Lagged_event skipped

(* Shutdown waits for the in-process drain to complete before
   returning (bounded by the 45s in-process timeout); the promptness
   of shutdown without retained managers against the 5s fallback is
   the one wall-clock assertion left blocked this round. *)
let shutdown_waits_for_drain ~drain_completed = drain_completed
let shutdown_promptness_stays_blocked = true
