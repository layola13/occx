(* Completeness deepening round 16 (overall round 15, appserver
   line): behavioral 1:1 transcription of the remote-control
   request, analytics/logging/code-mode-host admission and
   embedded bootstrap/storage surface.  Backend/long-tail-note
   Partial modules flipped here: app-server
   request_processors/remote_control_processor,
   request_processors/thread_resume_account, analytics_utils,
   log_write_warning, code_mode_host, application_network,
   in_process_storage and in_process_bootstrap,
   app-server-protocol protocol/v2/remote_control
   (openai/codex 52baeae).  Pure decisions, gates, error mapping
   and wire shapes are transcribed; the live remote-control
   relay, analytics backend, sqlite log/state stores and cloud
   policy fetch stay in COVERAGE.md.  Overlap registered only:
   ococ has no remote-control processor or embedded app-server
   bootstrap surface; no ococ code linked or copied. *)

let transcribed_modules =
  [
    ( "app-server/src/request_processors/remote_control_processor.rs",
      239 );
    ("app-server-protocol/src/protocol/v2/remote_control.rs", 204);
    ("app-server/src/analytics_utils.rs", 32);
    ("app-server/src/log_write_warning.rs", 69);
    ("app-server/src/code_mode_host.rs", 83);
    ( "app-server/src/request_processors/thread_resume_account.rs",
      46 );
    ("app-server/src/application_network.rs", 160);
    ("app-server/src/in_process_storage.rs", 157);
    ("app-server/src/in_process_bootstrap.rs", 185);
  ]

let invalid_request_code = -32600
let internal_error_code = -32603

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

(* ---------- protocol/v2/remote_control.rs ---------- *)

(* Enable/disable params are nullable at the RPC layer; the
   ephemeral flag defaults false and is skipped when false, as
   is pairing manualCode. *)
let remote_control_enable_params_fields = [ "ephemeral" ]
let remote_control_disable_params_fields = [ "ephemeral" ]
let remote_control_ephemeral_skipped_when_false = true
let remote_control_enable_params_nullable = true
let remote_control_disable_params_nullable = true

let remote_control_status_fields =
  [ "status"; "serverName"; "installationId"; "environmentId" ]

let remote_control_status_notification_fields =
  remote_control_status_fields

let remote_control_enable_response_fields =
  remote_control_status_fields

let remote_control_disable_response_fields =
  remote_control_status_fields

let remote_control_status_read_response_fields =
  remote_control_status_fields

(* Enable/disable responses are the status notification payload
   carried over field-for-field. *)
let remote_control_response_of_status status = status

let remote_control_pairing_start_params_fields = [ "manualCode" ]
let remote_control_manual_code_skipped_when_false = true

let remote_control_pairing_start_response_fields =
  [ "pairingCode"; "manualPairingCode"; "environmentId"; "expiresAt" ]

let remote_control_pairing_status_params_fields =
  [ "pairingCode"; "manualPairingCode" ]

let remote_control_pairing_status_response_fields = [ "claimed" ]

let remote_control_clients_list_params_fields =
  [ "environmentId"; "cursor"; "limit"; "order" ]

let remote_control_clients_list_order_wire = function
  | `Asc -> "asc"
  | `Desc -> "desc"

let remote_control_clients_list_response_fields =
  [ "data"; "nextCursor" ]

let remote_control_client_fields =
  [
    "clientId";
    "displayName";
    "deviceType";
    "platform";
    "osVersion";
    "deviceModel";
    "appVersion";
    "lastSeenAt";
  ]

let remote_control_clients_revoke_params_fields =
  [ "environmentId"; "clientId" ]

let remote_control_clients_revoke_response_fields = []

let remote_control_connection_status_wire = function
  | `Disabled -> "disabled"
  | `Connecting -> "connecting"
  | `Connected -> "connected"
  | `Errored -> "errored"

(* ---------- remote_control_processor.rs ---------- *)

(* Every RPC first resolves the handle: a missing handle is an
   internal error; a requirements-disabled handle is an invalid
   request carrying the gate message.  Pairing status is the
   exception: its params validate before the handle resolves. *)
let remote_control_unavailable_error =
  ( internal_error_code,
    "remote control is unavailable for this app-server" )

let remote_control_gate_error message =
  (invalid_request_code, message)

let remote_control_pairing_status_validates_before_handle = true

(* Enable/disable: ephemeral toggles never persist the daemon
   preference; durable toggles persist after the handle update
   succeeds, and a persistence failure surfaces as the RPC
   error even though the toggle already applied. *)
let remote_control_persists_preference ~ephemeral = not ephemeral
let remote_control_persist_after_toggle = true

let remote_control_enable_error = function
  | `Unavailable message -> (invalid_request_code, message)
  | `Disabled_by_requirements message ->
      (invalid_request_code, message)
  | `Authentication_changed message -> (internal_error_code, message)

(* io error mapping per operation family: update/persist treats
   NotFound and PermissionDenied as invalid request; pairing
   treats only InvalidInput so; client management also treats
   WouldBlock so; everything else is internal. *)
let remote_control_update_error ~kind ~message =
  match kind with
  | `Not_found | `Permission_denied ->
      (invalid_request_code, message)
  | _ -> (internal_error_code, message)

let remote_control_pairing_error ~kind ~message =
  match kind with
  | `Invalid_input -> (invalid_request_code, message)
  | _ -> (internal_error_code, message)

let remote_control_client_management_error ~kind ~message =
  match kind with
  | `Invalid_input | `Not_found | `Permission_denied | `Would_block
    ->
      (invalid_request_code, message)
  | _ -> (internal_error_code, message)

(* Pairing status accepts exactly one of pairingCode and
   manualPairingCode. *)
let remote_control_pairing_status_params ~pairing_code
    ~manual_pairing_code =
  match (pairing_code, manual_pairing_code) with
  | Some _, None | None, Some _ -> Ok ()
  | Some _, Some _ ->
      Error
        ( invalid_request_code,
          "remoteControl/pairing/status accepts either pairingCode \
           or manualPairingCode, not both" )
  | None, None ->
      Error
        ( invalid_request_code,
          "remoteControl/pairing/status requires pairingCode or \
           manualPairingCode" )

(* Daemon preference persistence: no settings file is a no-op;
   the parent directory is created, a sibling daemon.lock is
   try-locked (a busy lock silently skips persistence so a
   waiting daemon wins over the RPC; other lock errors fail),
   existing settings JSON is preserved with remoteControlEnabled
   overwritten, a missing file starts from an empty object, and
   the write is atomic pretty JSON. *)
let remote_control_daemon_lock_file = "daemon.lock"
let remote_control_preference_key = "remoteControlEnabled"
let remote_control_persist_no_file_is_noop = true

let remote_control_persist_lock_action = function
  | `Locked -> `Write
  | `Would_block -> `Skip_silently
  | `Error -> `Fail

let remote_control_persist_read_action = function
  | `Contents -> `Parse_existing
  | `Not_found -> `Empty_object
  | `Error -> `Fail

let remote_control_persist_write_is_atomic_pretty = true

(* ---------- analytics_utils.rs ---------- *)

(* API-key headers resolve only on the first-party auth path; a
   header resolution failure disables analytics entirely (with
   a warning) instead of sending without selectors.  Other
   providers use default headers.  The client is built from the
   auth manager, the ChatGPT backend URL, the analytics-enabled
   flag and the runtime auth slot paired with its mode. *)
let analytics_client_decision ~first_party_auth_path
    ~header_resolution =
  if not first_party_auth_path then `Enabled_default_headers
  else
    match header_resolution with
    | Ok () -> `Enabled_resolved_headers
    | Error _ -> `Disabled

let analytics_header_failure_warning =
  "failed to resolve analytics resource selectors"

let analytics_runtime_auth_pair ~slot ~mode =
  Option.map (fun slot -> (slot, mode)) slot

(* ---------- log_write_warning.rs ---------- *)

let log_write_warning_with_feedback =
  "Codex couldn't save diagnostic logs to its local database. Use \
   /feedback with logs included before closing Codex, or run \
   `codex doctor` for diagnostics."

let log_write_warning_without_feedback =
  "Codex couldn't save diagnostic logs to its local database. Run \
   `codex doctor` for diagnostics."

(* The message is chosen once at construction from the feedback
   setting.  The first failure permanently latches: exactly one
   broadcast warning attempt per reporter, even if the sender
   is already gone or later writes succeed.  The warning is a
   broadcast with no thread id.  A reported failure reaches the
   feedback sink before the warning is attempted. *)
let log_write_warning_message ~feedback_enabled =
  if feedback_enabled then log_write_warning_with_feedback
  else log_write_warning_without_feedback

let log_write_warning_attempt ~already_failed ~sender_alive =
  if already_failed then `No_attempt
  else if sender_alive then `Broadcast_once
  else `Latch_without_send

let log_write_warning_target = `Broadcast
let log_write_warning_thread_id = None
let log_write_feedback_before_warning = true
let log_write_failure_latch_is_permanent = true

(* ---------- code_mode_host.rs ---------- *)

let code_mode_host_arg = "--code-mode-host"
let code_mode_host_value_name = "URL"

(* No flag selects the local host; an explicit URL selects the
   shared gRPC transport. *)
let code_mode_host_transport = function
  | None -> `Local
  | Some url -> `Grpc url

(* URL admission, in order: valid UTF-8, parseable, http/https
   scheme with a host, no fragment, no credentials, and no path
   beyond "/" or query.  Error strings are static, so rejected
   credentials are never disclosed. *)
let code_mode_host_utf8_error =
  ( "InvalidUtf8",
    "code-mode host URL must contain valid UTF-8" )

let code_mode_host_parse_error detail =
  ("ValueValidation", "invalid code-mode host URL: " ^ detail)

let code_mode_host_scheme_error =
  ( "ValueValidation",
    "code-mode host URL must use http:// or https:// with a host" )

let code_mode_host_fragment_error =
  ("ValueValidation", "code-mode host URL must not contain a fragment")

let code_mode_host_credentials_error =
  ( "ValueValidation",
    "gRPC code-mode host URL must not contain credentials" )

let code_mode_host_path_query_error =
  ( "ValueValidation",
    "gRPC code-mode host URL must not contain a path or query" )

let code_mode_host_parse_url value =
  let find_sub needle =
    let n = String.length needle and m = String.length value in
    let rec go i =
      if i + n > m then None
      else if String.sub value i n = needle then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_sub "://" with
  | None -> Error (code_mode_host_parse_error "relative URL without a base")
  | Some sep ->
      let scheme = String.sub value 0 sep in
      let rest =
        String.sub value (sep + 3)
          (String.length value - sep - 3)
      in
      let authority_end =
        let rec go i =
          if i >= String.length rest then i
          else
            match rest.[i] with
            | '/' | '?' | '#' -> i
            | _ -> go (i + 1)
        in
        go 0
      in
      let authority = String.sub rest 0 authority_end in
      let tail =
        String.sub rest authority_end
          (String.length rest - authority_end)
      in
      let has_fragment = String.contains tail '#' in
      let before_fragment =
        match String.index_opt tail '#' with
        | Some i -> String.sub tail 0 i
        | None -> tail
      in
      let has_query = String.contains before_fragment '?' in
      let path =
        match String.index_opt before_fragment '?' with
        | Some i -> String.sub before_fragment 0 i
        | None -> before_fragment
      in
      let has_credentials = String.contains authority '@' in
      let hostport =
        match String.rindex_opt authority '@' with
        | Some i ->
            String.sub authority (i + 1)
              (String.length authority - i - 1)
        | None -> authority
      in
      let host =
        match String.index_opt hostport ':' with
        | Some i -> String.sub hostport 0 i
        | None -> hostport
      in
      if (scheme <> "http" && scheme <> "https") || host = "" then
        Error code_mode_host_scheme_error
      else if has_fragment then Error code_mode_host_fragment_error
      else if has_credentials then
        Error code_mode_host_credentials_error
      else if (path <> "" && path <> "/") || has_query then
        Error code_mode_host_path_query_error
      else Ok value

(* ---------- thread_resume_account.rs ---------- *)

let thread_resume_account_error =
  ( invalid_request_code,
    "This thread was created with a different ChatGPT account or \
     workspace. Sign in with the original account to resume it." )

(* The rollout-gated check applies only to the TUI and exec
   clients resuming a local (rollout-backed) thread carrying
   creator tags.  Untagged threads, other clients and non-
   ChatGPT auth retain existing behavior; a creator user or
   account id that differs from the signed-in ChatGPT identity
   (including a missing identity) rejects the resume.  Creator
   tags are immutable. *)
let thread_resume_account_check ~feature_enabled ~client_name
    ~has_rollout_path ~creator_user_id ~creator_account_id
    ~auth_is_chatgpt ~auth_user_id ~auth_account_id =
  if
    (not feature_enabled)
    || not (client_name = Some "codex-tui" || client_name = Some "codex_exec")
    || not has_rollout_path
    || (creator_user_id = None && creator_account_id = None)
    || not auth_is_chatgpt
  then Ok ()
  else if
    (match creator_user_id with
     | Some creator -> auth_user_id <> Some creator
     | None -> false)
    || (match creator_account_id with
        | Some creator -> auth_account_id <> Some creator
        | None -> false)
  then Error thread_resume_account_error
  else Ok ()

(* ---------- application_network.rs ---------- *)

(* Destination policy: an enabled application network section
   restricts destinations to its allow-listed hosts (in
   declaration order); a disabled or absent section is
   unrestricted. *)
let application_destination_policy = function
  | Some (true, domains) ->
      `Restricted
        (List.filter_map
           (fun (host, permission) ->
             if permission = `Allow then Some host else None)
           domains)
  | Some (false, _) | None -> `Unrestricted

(* Local policy refresh publishes under the captured local
   revision; any load/compose failure marks the local policy
   unavailable and fails the application policy (unavailable +
   snapshot cleared) before propagating. *)
let application_local_refresh_failure =
  [ `Local_unavailable; `Fail_application_policy; `Propagate ]

(* Application refresh holds the reload lock, refreshes local
   policy first, then composes local sources with the cloud
   bundle requirements.  A superseded revision at publish time
   clears the snapshot and fails Revoked; an unchanged snapshot
   is reused by identity so concurrent loads converge. *)
let application_refresh_order =
  [ `Acquire_reload_lock; `Refresh_local; `Fetch_cloud; `Compose; `Publish ]

let application_publish_superseded =
  [ `Clear_snapshot; `Fail_revoked ]

let application_snapshot_reused ~existing_equals_next =
  existing_equals_next

let application_policy_snapshot_lock_poisoned =
  "application network policy snapshot lock poisoned"

(* A previously issued load is valid only while its revision is
   still current and the stored snapshot is the identical
   object; otherwise it is Revoked. *)
let application_policy_load_check ~revision_current
    ~snapshot_identical =
  if revision_current && snapshot_identical then Ok ()
  else Error `Revoked

(* ---------- in_process_storage.rs ---------- *)

let embedded_storage_already_has_storage_error =
  ("InvalidInput", "embedded server already has storage")

(* Start rejects caller-supplied state/log storage, initializes
   lazily on the first connection, appends any sqlite recovery
   notice as a config warning, and on startup failure appends
   the recovery details to the error keeping its kind. *)
let embedded_storage_start_admission ~has_state_db ~has_log_db =
  if has_state_db || has_log_db then
    Error embedded_storage_already_has_storage_error
  else Ok ()

let embedded_storage_recovery_warning_pushed = true

let embedded_storage_start_error ~kind ~message ~recovery_details =
  match recovery_details with
  | Some details -> (kind, message ^ "\n" ^ details)
  | None -> (kind, message)

(* Open reuses the active store when the sqlite configuration
   is unchanged.  Otherwise the current store clears first
   (detached tasks must not route into another database), the
   log writer detaches, and a changed log destination
   permanently suspends diagnostics for this owner while an
   unchanged destination keeps the writer slot.  The writer is
   installed only when a log layer was registered; dropping
   the owner detaches it. *)
let embedded_storage_open_decision ~current_sqlite_matches =
  if current_sqlite_matches then `Reuse_current else `Open_new

let embedded_storage_destination_change ~had_destination
    ~destination_changed ~has_writer_slot =
  if had_destination && has_writer_slot then
    if destination_changed then
      [ `Detach_writer; `Drop_writer_slot; `Warn_suspended ]
    else [ `Detach_writer ]
  else []

let embedded_storage_suspended_warning =
  "SQLite diagnostics suspended after embedded storage changed"

let embedded_storage_diagnostic_unavailable_event =
  "diagnostic_database_unavailable"

let embedded_storage_writer_installed ~has_writer_slot =
  has_writer_slot

let embedded_storage_drop_detaches_writer = true

(* The embedded log layer admits an event only when a writer is
   installed and neither its target nor module path is under
   codex_tui, on top of the default log-db filter. *)
let embedded_log_filter ~target ~module_path ~writer_installed =
  writer_installed
  && not (starts_with "codex_tui" target)
  &&
  match module_path with
  | Some path -> not (starts_with "codex_tui" path)
  | None -> true

(* ---------- in_process_bootstrap.rs ---------- *)

(* Embedded network policy: load installs local rules for cloud
   bootstrap and ignores a refresh failure (all other traffic
   starts unavailable); refresh_local marks local unavailable
   on load failure and fails Revoked when superseded at
   publish.  bind attaches the effective policy, activate
   publishes the requirements policy then binds the config,
   and bootstrap auth is restricted to the exact config-bundle
   endpoint under the local policy. *)
let embedded_policy_load_ignores_refresh_error = true
let embedded_policy_refresh_failure_marks_unavailable = true

let embedded_policy_refresh_publish ~published =
  if published then Ok () else Error `Revoked

let embedded_policy_bind_uses_effective = true
let embedded_policy_activate_order = [ `Publish_requirements; `Bind_config ]
let embedded_bootstrap_auth_restricted_to_bundle_endpoint = true

let embedded_bootstrap_default_base_url =
  "https://chatgpt.com/backend-api/"

(* Configure: bootstrap auth takes its base URL, forced login
   method/workspace, managed policy and route config from the
   embedded startup config while caller credential storage
   stays intact, and never enables the API-key environment.
   After the managed loader updates, the policy config is
   reloaded, the Windows MXC requirement validates against it,
   and the serving auth manager enables the API-key environment
   only when the caller asked; otherwise the policy manager is
   reused.  The caller config then adopts the policy base URL
   (and explicitness), residency, network policy, auth route
   config and forced login fields, and the default client
   residency requirement is installed. *)
let embedded_configure_bootstrap_auth_fields =
  [
    "chatgpt_base_url";
    "forced_login_method";
    "forced_chatgpt_workspace_id";
    "managed_auth_policy";
    "auth_route_config";
  ]

let embedded_configure_bootstrap_api_key_env = false
let embedded_configure_policy_api_key_env = false

let embedded_configure_serving_manager ~enable_codex_api_key_env =
  if enable_codex_api_key_env then `New_with_api_key_env
  else `Reuse_policy_manager

let embedded_configure_adopted_config_fields =
  [
    "chatgpt_base_url";
    "chatgpt_base_url_is_explicit";
    "enforce_residency";
    "application_network_policy";
    "application_auth_route_config";
    "forced_login_method";
    "forced_chatgpt_workspace_id";
  ]

let embedded_configure_order =
  [
    `Load_embedded_startup_config;
    `Validate_bootstrap_auth;
    `Update_managed_loader_bootstrap;
    `Load_startup_config;
    `Validate_windows_mxc_requirement;
    `Validate_policy_auth;
    `Update_managed_loader_policy;
    `Set_default_client_residency;
  ]
