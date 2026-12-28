(* Completeness deepening round 61 (appserver line, dispatch
   round 60): executable decision core for the remaining
   requirements/policy census entries:
   config_requirements_application.rs (application network
   defaults, null base url, destinations separate from agent
   network, invalid domain rejection),
   config_requirements_desktop.rs (storage paths exposed),
   config_requirements_browser_use_tests.rs (browser-use policy
   preserved, empty table collapses),
   config_requirements_in_app_browser.rs (import policy
   preserved/separate, invalid type rejected),
   config_requirements_exec_tests.rs (managed unified-exec off
   keeps approved completion-only exec_command),
   application_network_tests.rs (embedded transports blocked
   until same policy published, cloud requirements on caller
   activation, overlapping reloads publish in order, cloud
   change supersedes unchanged rules),
   application_network.rs (local policy before stored-account
   bundle fetch, explicit reload cancels active response),
   model_provider_enforcement_tests.rs (provider requirement
   change rejects inputs to existing threads in both selection
   and definition cases, malformed system defaults do not
   block), model_auto_review.rs (protected model forces auto
   review on start/settings/turn/resume/fork, global reviewer
   requirement), request_validation.rs (legacy permissionProfile
   fails closed, unknown fields stay compatible),
   permission_profile_list.rs (project profiles discovered
   without default selection, roots resolved against requested
   cwd), external_agent_config.rs (detect does not block config
   reads, import returns before background session import),
   external_agent_import_sync.rs (concurrent changed sessions
   checkpoint without lost update),
   external_agent_memory_concurrency.rs (memory import retries
   after consolidation without partial dual write),
   models_refresh_worker_tests.rs (invalid requirements block
   then recover, catalog reload recovers after cloud failure
   and restores original project after startup fallback),
   in_process_bootstrap_tests.rs (bootstrap discovery survives
   identity installation, account access revoked; startup
   reloads caller-selected project),
   in_process_storage_tests.rs (reconnect reuses writer,
   backup reported/preserved on damaged databases),
   lib_tests.rs (shutdown waits for admitted requests, force
   remains; debug test user config overrides loader path),
   attestation.rs (envelope wraps opaque payload, failure
   status codes), stderr_logging_tests.rs (sqlite transaction
   completes with undrained stderr in both formats),
   current_time.rs (external time without native provider
   fails thread start), host_skills.rs (catalog refreshes once
   when skills change), memory_read.rs (version selects only
   its own context), rollout_migration.rs (legacy migration
   preserves cold-resume model context) and sqlite_recovery.rs
   (shared/fallback recovery reported, saved threads restored)
   (openai/codex 52baeae).  Pure decisions, gates, counts and
   wire shapes are transcribed; live model turns, sockets,
   sqlite stores, filesystem watchers and cloud fetches stay
   behind these decisions.  Overlap registered only: ococ has
   no managed requirements.toml policy surface, application
   network policy or protected-model auto review; no ococ code
   linked.  Production deviations fixed this round:
   configRequirements/read omitted application, browserUse,
   inAppBrowser, network, chatgptBaseUrl and autoReview fields
   and accepted invalid application domains / import-policy
   types; thread/start|resume|fork defaults ignored
   [auto_review] required_on_models instead of forcing the
   auto_review approvals reviewer (and rejecting when guardian
   approval is disabled). *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/config_requirements_application.rs", 127);
    ("app-server/tests/suite/v2/config_requirements_desktop.rs", 35);
    ( "app-server/tests/suite/v2/config_requirements_browser_use_tests.rs",
      88 );
    ("app-server/tests/suite/v2/config_requirements_in_app_browser.rs", 153);
    ("app-server/tests/suite/v2/config_requirements_exec_tests.rs", 162);
    ("app-server/src/application_network_tests.rs", 282);
    ("app-server/tests/suite/v2/application_network.rs", 109);
    ( "app-server/tests/suite/v2/model_provider_enforcement_tests.rs",
      366 );
    ("app-server/tests/suite/v2/model_auto_review.rs", 432);
    ("app-server/tests/suite/v2/request_validation.rs", 238);
    ("app-server/tests/suite/v2/permission_profile_list.rs", 297);
    ("app-server/tests/suite/v2/external_agent_config.rs", 2862);
    ("app-server/tests/suite/v2/external_agent_import_sync.rs", 405);
    ( "app-server/tests/suite/v2/external_agent_memory_concurrency.rs",
      188 );
    ("app-server/src/models_refresh_worker_tests.rs", 455);
    ("app-server/src/in_process_bootstrap_tests.rs", 234);
    ("app-server/src/in_process_storage_tests.rs", 98);
    ("app-server/src/lib_tests.rs", 83);
    ("app-server/src/attestation.rs", 220);
    ("app-server/src/stderr_logging_tests.rs", 124);
    ("app-server/tests/suite/v2/current_time.rs", 40);
    ("app-server/tests/suite/v2/host_skills.rs", 193);
    ("app-server/tests/suite/v2/memory_read.rs", 143);
    ("app-server/tests/suite/v2/rollout_migration.rs", 137);
    ("app-server/tests/suite/v2/sqlite_recovery.rs", 295);
  ]

(* ---------- config requirements projection ---------- *)

(* No requirements file (or only empty browser_use /
   in_app_browser tables) collapses to requirements:null with
   supportsIndependentSpeedModes:true.  An [application] table
   materializes {network, storage} null-filled; an
   [application.network] table defaults enabled=true with an
   empty domain map.  chatgptBaseUrl is null unless managed. *)
let requirements_collapses ~meaningful_fields = meaningful_fields = 0
let supports_independent_speed_modes = true
let application_network_default_enabled = true

(* Application destinations are normalized (lowercase, trailing
   dot stripped) and stay separate from the agent network map,
   whichever legacy table (network_proxy, experimental_network,
   permissions.network) carries the agent domains.  Wildcard
   application domains are invalid and the read error names
   application.network.domains. *)
let normalize_application_domain domain =
  let lower = String.lowercase_ascii domain in
  let len = String.length lower in
  if len > 0 && lower.[len - 1] = '.' then String.sub lower 0 (len - 1)
  else lower

let application_domain_valid domain =
  domain <> "" && not (String.contains domain '*')

let invalid_application_domain_error =
  "application.network.domains: wildcard domains are not supported"

let agent_network_tables =
  [ "network_proxy"; "experimental_network"; "permissions.network" ]

(* Desktop storage requirements expose both enforced paths
   under camelCase keys before any workspace exists. *)
let application_storage_fields =
  [ "defaultProjectParent"; "projectlessWorkspaceRoot" ]

(* Browser-use requirements materialize only when at least one
   policy field is set; the wire object null-fills all eight
   fields and user config cannot override managed policy. *)
let browser_use_fields =
  [
    "extension";
    "allowWebmcp";
    "bypassNetworkSandboxPolicy";
    "allowHistoryAccess";
    "disableAutoReview";
    "allowGlobalPersistentApproval";
    "defaultOriginPolicy";
    "origins";
  ]

let browser_use_materializes ~set_fields = set_fields > 0

(* In-app-browser import policy is its own table: separate
   from the in_app_browser/browser_use feature requirements
   and from browser_use.disable_auto_review.  A non-boolean
   value fails the read naming the key. *)
let import_policy_field = "allowExternalBrowserSettingsImport"
let invalid_import_policy_error =
  "allow_external_browser_settings_import: expected a boolean"

(* Managed unified_exec=false with shell_tool=true advertises
   exec_command only (no write_stdin): approved commands run
   completion-only, output reaches the model continuation and
   no session-id banner is emitted. *)
let managed_exec_tools ~unified_exec ~shell_tool =
  if shell_tool then
    if unified_exec then [ "exec_command"; "write_stdin" ]
    else [ "exec_command" ]
  else []

let managed_exec_session_banner = false

(* ---------- application network policy ---------- *)

type policy_denial = Destination | Revoked | Unavailable

(* Embedded transports stay blocked until the same policy is
   published through the manager: binding/activation alone
   does not unblock, a refresh that re-publishes the identical
   restrictive policy still blocks, removing the requirements
   unblocks caller/worktree clients while the bootstrap auth
   route stays destination-bound to the config endpoint, and
   a malformed reload re-blocks everything and revokes the
   previously published load. *)
type embedded_phase =
  | Bound
  | Activated
  | Republished_same
  | Requirements_removed
  | Malformed_reload
  | Recovered

let embedded_client_allowed = function
  | Bound | Activated | Republished_same | Malformed_reload -> false
  | Requirements_removed | Recovered -> true

let bootstrap_unrelated_endpoint_denial = Destination
let stale_load_denial = Revoked

(* Caller activation uses cloud (enterprise) requirements too:
   an [application.network] bundle requirement denies both
   unsupported-SDK acquisition and arbitrary destinations. *)
let cloud_application_network_denies ~bundle_has_application_network =
  bundle_has_application_network

(* Overlapping reloads publish in order: the second reload
   does not start its fetch until the first publishes (call
   count stays 1), the first load is then Revoked, the newest
   domains win, an unchanged reload keeps both loads valid,
   and restoring the old rules revokes both earlier loads.
   A cloud config change supersedes the previous load even
   when network rules are unchanged. *)
let reload_fetch_starts ~earlier_in_flight = not earlier_in_flight

let load_valid ~load_revision ~current_revision ~rules_changed =
  load_revision = current_revision || not rules_changed

let cloud_change_supersedes ~bundle_changed = bundle_changed

(* Standalone startup applies local application policy before
   fetching stored-account requirements: the config bundle
   endpoint is never requested.  An explicit config/read
   reload (valid restrictive or malformed requirements alike)
   cancels the active response; the turn completes failed. *)
let startup_bundle_fetch_allowed ~local_policy_restrictive =
  not local_policy_restrictive

let explicit_reload_turn_status = "failed"

(* ---------- model provider enforcement ---------- *)

(* Changing the required provider selection, or the required
   provider definition (base_url), rejects every input-bearing
   method against existing threads with -32600 and the
   ModelProviderPolicyConflict data payload; reads and
   non-input goal/queue operations keep working, the queued
   submission is retained, and no traffic reaches either
   provider.  Malformed system defaults do not block a turn
   on the original provider. *)
let provider_conflict_error_code = -32600

let provider_conflict_message ~model_provider ~required =
  if model_provider <> required then
    Printf.sprintf
      "This chat uses model provider \xe2\x80\x9c%s\xe2\x80\x9d, but \
       your organization requires \xe2\x80\x9c%s\xe2\x80\x9d. Contact \
       your administrator or start a new chat using the required \
       provider."
      model_provider required
  else
    "This chat\xe2\x80\x99s model provider settings no longer match \
     your organization\xe2\x80\x99s requirements. Contact your \
     administrator or start a new chat using the current provider \
     settings."

let provider_blocked_methods =
  [
    "thread/resume";
    "account/rateLimits/read";
    "thread/guardianReview";
    "thread/goal/set";
    "turn/start";
    "turn/steer";
    "review/start";
    "thread/queue/start";
    "thread/compact/start";
  ]

let provider_allowed_methods =
  [
    "thread/goal/get";
    "thread/goal/clear";
    "thread/queue/list";
    "thread/queue/delete";
  ]

let malformed_system_defaults_block_turn = false

(* ---------- protected-model auto review ---------- *)

(* [auto_review] required_on_models forces approvalsReviewer
   auto_review on thread start/settings/turn/resume/fork,
   preserving the requested approval policy; an explicit user
   reviewer is upgraded on start/fork/resume but rejected on
   settings update and turn start, as is danger-full-access
   sandbox on a protected thread.  With guardian approval
   disabled the start itself fails.  Leaving the protected
   model restores the requested reviewer; an explicit
   auto_review choice sticks across later switches.  A global
   allowed_approvals_reviewers=[auto_review] requirement
   forces auto_review on settings update for any model. *)
let auto_review_error_code = -32600

let auto_review_error model =
  Printf.sprintf "To use model `%s`, you need to use auto review." model

type reviewer_outcome = Forced_auto_review | Rejected | As_requested

let protected_reviewer ~protected ~guardian_enabled ~explicit_user
    ~surface =
  if not protected then As_requested
  else if not guardian_enabled then Rejected
  else
    match surface with
    | `Start | `Resume | `Fork -> Forced_auto_review
    | `Settings_update | `Turn_start ->
        if explicit_user then Rejected else Forced_auto_review

let reviewer_after_leaving_protected ~explicit_auto_review ~requested =
  if explicit_auto_review then "auto_review" else requested

let global_reviewer_forced ~allowed_reviewers =
  allowed_reviewers = [ "auto_review" ]

(* ---------- request validation ---------- *)

(* Legacy permissionProfile on thread/start|resume|fork and
   turn/start fails closed with -32602 before any thread is
   loaded; unknown fields stay compatible and a named
   :read-only profile still resolves readOnly/no-network. *)
let legacy_permission_profile_methods =
  [ "thread/start"; "thread/resume"; "thread/fork"; "turn/start" ]

let legacy_permission_profile_error_code = -32602

let legacy_permission_profile_error method_ =
  Printf.sprintf
    "`permissionProfile` is no longer supported for `%s`; use \
     `permissions` with a named profile id instead"
    method_

let unknown_fields_ignored = true

(* ---------- permission profile list ---------- *)

(* Project profiles are discovered from the requested cwd's
   .codex/config.toml even without a default selection: the
   three built-ins come first, then project profiles, all
   allowed.  Workspace-root patterns resolve against the
   requested cwd; a cwd whose path contains glob syntax
   ([workspace]) makes the scoped profile not allowed. *)
let builtin_permission_profiles =
  [ ":read-only"; ":workspace"; ":danger-full-access" ]

let profile_allowed_for_cwd ~cwd_has_glob_syntax = not cwd_has_glob_syntax

(* ---------- external agent import ---------- *)

(* Detect runs off the request path: a blocked transcript
   (FIFO) does not block config reads.  Import returns its
   import id before background session import finishes and
   completion is reported by notification with the same id.
   Concurrent imports of changed sessions checkpoint without
   lost update.  Memory import that loses to consolidation
   fails its single item, writes neither legacy nor memory
   root, leaves the consolidation diff intact, and a retry
   then succeeds. *)
let detect_blocks_config_reads = false
let import_returns_before_background_finish = true
let concurrent_checkpoint_loses_update = false

type memory_import_outcome = {
  successes : int;
  failures : int;
  legacy_written : bool;
  memory_written : bool;
  retry_succeeds : bool;
}

let memory_import_after_consolidation =
  {
    successes = 0;
    failures = 1;
    legacy_written = false;
    memory_written = false;
    retry_succeeds = true;
  }

(* ---------- models refresh worker ---------- *)

(* Background refresh blocked by invalid provider requirements
   logs the block (error_kind=InvalidData, no provider token
   in logs), does not fetch, and recovers once requirements
   are fixed.  Catalog reload recovers after a cloud failure
   and, after a startup fallback, restores the original
   project selection. *)
let refresh_blocked_log = "model catalog refresh blocked by provider requirements"
let refresh_blocked_error_kind = "InvalidData"
let refresh_logs_provider_token = false
let catalog_reload_recovers_after_cloud_failure = true
let catalog_reload_restores_original_project = true

(* ---------- in-process bootstrap / storage / shutdown ---------- *)

(* Bootstrap discovery survives identity installation but
   account access is revoked: earlier permits and clients get
   Revoked, bootstrap stays destination-bound, and after
   shutdown the bundle endpoint is Unavailable.  Startup
   reloads the caller-selected project (base url, model, cwd)
   rather than the fallback. *)
let bootstrap_discovery_survives_identity = true
let account_access_after_identity = Revoked
let bootstrap_after_shutdown = Unavailable
let startup_reloads_selected_project = true

(* Reconnect reuses the same state/writer; detached events are
   not redirected to the replacement (its writer is none and
   its log query is empty, the original keeps both rows).
   A damaged database is backed up: if a later database fails
   the error reports the backup path, and if the backup
   itself fails the damaged path is preserved and reported
   as corruption. *)
let reconnect_reuses_writer = true
let detached_events_redirected = false
let backup_failure_preserves_damaged_path = true

(* Shutdown waits for admitted requests (Noop while in flight
   or connected) but force remains available and finishes.
   In debug builds the test user-config file overrides the
   loader's user config path. *)
type shutdown_action = Noop | Finish

let shutdown_action ~forced ~admitted_in_flight ~connections =
  if forced then Finish
  else if admitted_in_flight > 0 || connections > 0 then Noop
  else Finish

let debug_test_config_overrides_loader_path = true

(* ---------- attestation / stderr logging ---------- *)

(* The app-server attestation header is a versioned envelope
   wrapping the opaque client payload; failures report status
   codes 1..4 with no token field. *)
type attestation_status =
  | Att_ok
  | Att_timeout
  | Att_request_failed
  | Att_request_canceled
  | Att_malformed

let attestation_status_code = function
  | Att_ok -> 0
  | Att_timeout -> 1
  | Att_request_failed -> 2
  | Att_request_canceled -> 3
  | Att_malformed -> 4

let attestation_header status token =
  match token with
  | Some token ->
      Printf.sprintf "{\"v\":1,\"s\":%d,\"t\":%S}"
        (attestation_status_code status) token
  | None ->
      Printf.sprintf "{\"v\":1,\"s\":%d}" (attestation_status_code status)

(* A sqlite transaction completes even with undrained stderr
   in both json and text log formats: rows (1,4096),(2,0),
   four log lines, third is WARN, fourth carries time.busy /
   time.idle fields. *)
let stderr_sqlite_rows = [ (1, 4096); (2, 0) ]
let stderr_sqlite_log_lines = 4
let stderr_sqlite_warn_line = 3
let stderr_sqlite_timing_fields = [ "time.busy"; "time.idle" ]

(* ---------- current time / host skills / memory / rollout ---------- *)

(* Explicit external clock source without a native provider
   fails thread start naming the missing provider. *)
let external_time_error = "no external current-time provider"

let thread_start_time_ok ~clock_source ~native_provider =
  clock_source <> "external" || native_provider

(* Host skill catalog refreshes exactly once when skills
   change: three model requests, initial-skill rows 1,2,2 and
   runtime-skill rows 0,1,1 across the turns. *)
let host_skill_requests = 3
let host_skill_initial_rows = [ 1; 2; 2 ]
let host_skill_runtime_rows = [ 0; 1; 1 ]

(* Memory read version selects only its own context: v1 reads
   the v1 workspace when present, an explicit version never
   leaks the other version's summary into the model request,
   use_memories=false yields a null summary, and removing the
   summary file yields null on re-read. *)
let memory_directory ~version ~has_v1_workspace =
  match version with
  | Some v -> v
  | None -> if has_v1_workspace then "v1" else "v2"

let memory_summary_present ~use_memories ~file_present =
  use_memories && file_present

(* Runtime-enabled legacy rollout migration preserves cold
   resume model context: history mode becomes paginated, both
   legacy and resumed user messages are present, and the
   resumed request still carries the legacy assistant message. *)
let migrated_history_mode = "paginated"
let migration_preserves_model_context = true

(* ---------- sqlite recovery ---------- *)

(* Startup recovery reports the rebuilt-database warning with
   both backup paths (shared and fallback) and the
   metadata-unavailable detail; state recovery restores saved
   threads. *)
let sqlite_recovery_summary = "Codex rebuilt its local database"

let sqlite_recovery_detail =
  "Some database-only metadata may be unavailable"

let sqlite_recovery_backups = 2
let state_recovery_restores_threads = true
