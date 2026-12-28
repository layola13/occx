(* Completeness deepening round 65 (appserver line, dispatch
   round 64): audit of the last 22 blocked census entries.
   Eight were not platform-blocked at all and are converted:
   windows_sandbox_setup.rs startup MXC preference (parent + 3
   cases, no windows cfg: preference resolution runs at config
   load and readiness answers on every host), setup completion
   notification and relative-cwd rejection (no cfg; the cwd is
   an AbsolutePathBuf deserialized without a guard base, so a
   relative path fails before the processor runs),
   command_exec.rs non-streaming windows-sandbox exec
   (cfg(not(windows)): it must take the execution path and
   report the failure, not the streaming rejection), and
   prepare_install_tests.rs provisioned macOS bundle seeding
   (cfg(unix): the bundle layout is seeded by the unix prepare
   path).  The other fourteen are genuine native arms
   (windows daemon job/handle semantics, junction/publish
   filesystem contention, windows console drain, macOS managed
   preferences, windows sandbox log attachment, and the
   windows-only permission-validation-before-provisioning
   suite): their decision cores are transcribed here as
   negative probes, but the entries stay Blocked until a
   native host can exercise the arm; see the rescan criteria
   in COVERAGE.md.  Live job objects, reparse points, ACL
   provisioning, MDM preferences and console processes stay
   behind these decisions.  ococ overlap: none (no app-server
   windows-sandbox, daemon-install or managed-preferences
   surface in ococ); registered only. *)

let transcribed_modules =
  [
    "app-server/tests/suite/v2/windows_sandbox_setup.rs";
    "app-server/src/command_exec.rs";
    "app-server-daemon/src/prepare_install_tests.rs";
    "app-server-daemon/src/backend/windows_tests.rs";
    "app-server-daemon/src/prepare_install_windows_tests.rs";
    "app-server/src/request_processors/process_exec_processor_tests.rs";
    "app-server/src/config_manager_service_tests.rs";
    "app-server/src/request_processors/feedback_processor.rs";
  ]

(* ---- startup MXC preference resolved before readiness ----
   Config load resolves prefer_mxc only when the feature is on,
   the config allows MXC (a network-proxy policy denying local
   binding disallows it) and the MXC runtime is available.
   Readiness is Ready exactly when MXC was selected; on a
   non-Windows host readiness is always NotConfigured.  The
   resolution is read-only: the config file is not rewritten. *)

let mxc_selected ~prefer_mxc ~deny_local_binding ~mxc_available =
  prefer_mxc && (not deny_local_binding) && mxc_available

let readiness_status ~windows ~mxc_selected ~level ~setup_complete =
  if not windows then "notConfigured"
  else if mxc_selected then "ready"
  else
    match level with
    | "disabled" -> "notConfigured"
    | "restrictedToken" -> "ready"
    | "elevated" -> if setup_complete then "ready" else "updateRequired"
    | _ -> "notConfigured"

let mxc_resolution_rewrites_config = false

(* ---- setup start acknowledgement and completion ----
   Requirements and workspace roots are validated before the
   started acknowledgement; the completion notification then
   echoes the resolved mode with success/error from the setup
   task, delivered only to the requesting connection. *)

type setup_completion = {
  mode : string;
  success : bool;
  error : string option;
}

let setup_started_acknowledged_before_completion = true

let setup_completion ~mode ~setup_result =
  match setup_result with
  | Ok () -> { mode; success = true; error = None }
  | Error message -> { mode; success = false; error = Some message }

let setup_completion_recipients = "requesting connection only"

(* A requested mode the managed requirements do not allow is
   rejected before acknowledgement, never downgraded. *)
let setup_mode_allowed ~allowed ~requested =
  match allowed with None -> true | Some mode -> mode = requested

let setup_mode_rejection_code = -32600

(* ---- relative cwd rejection ----
   WindowsSandboxSetupStartParams.cwd is an AbsolutePathBuf.
   Client-request deserialization sets no guard base, and the
   base check runs before home expansion, so any non-absolute
   cwd (relative path or ~/... alike) fails deserialization
   and surfaces as invalid_request "Invalid request: ...".
   An absent or null cwd is fine: setup then loads config for
   the server cwd with empty workspace roots so the install
   directory is never granted writes. *)

let setup_cwd_accepted = function
  | None -> true
  | Some path -> String.length path > 0 && path.[0] = '/'

let setup_cwd_rejection_code = -32600

let setup_cwd_rejection_message =
  "Invalid request: AbsolutePathBuf deserialized without a base path"

let setup_without_cwd_workspace_roots = []

(* ---- permission validation before provisioning (windows) ----
   Elevated setup through the registered-core service
   validates the effective permission profile before any
   provisioning call: full access and supported restricted
   profiles reach the service (whose absence refuses helper
   fallback), an unsupported restricted profile without
   effective :root read fails before the service, and the
   legacy service feature with full access skips the service
   and reaches shared setup, which only enforces managed
   permission profiles.  Workload identity always takes the
   helper path.  The config file is not rewritten. *)

type provisioning_route =
  | Service_provisioning
  | Shared_setup
  | Fail_before_service of string

let provisioning_route ~mode ~registered_core ~service_feature
    ~workload_identity ~profile =
  if mode <> "elevated" then Shared_setup
  else if workload_identity then Shared_setup
  else if not (registered_core || service_feature) then Shared_setup
  else
    match profile with
    | "disabled" ->
        (* Full access: only registered core needs the service. *)
        if registered_core then Service_provisioning else Shared_setup
    | "supported_restricted" -> Service_provisioning
    | "unsupported_restricted" ->
        if registered_core then
          Fail_before_service
            "elevated Windows sandbox requires effective `:root` read \
             access"
        else Shared_setup
    | _ -> Shared_setup

let service_unavailable_error =
  "app runtime provisioning service is unavailable; refusing helper \
   fallback"

let shared_setup_full_access_error =
  "only managed permission profiles can be enforced by the Windows \
   sandbox"

let provisioning_rewrites_config = false

(* ---- non-streaming windows-sandbox command/exec ----
   Streaming (tty/stdin/stdout-stderr) and a custom output cap
   are rejected up front, but a plain non-streaming request
   takes the detached execution path on every host: start
   succeeds, the session is registered as unsupported-windows-
   sandbox, and an execution failure is reported back to the
   requesting connection/id as internal_error "exec failed:". *)

let windows_exec_streaming_rejected ~tty ~stream_stdin ~stream_stdout_stderr
    =
  tty || stream_stdin || stream_stdout_stderr

let windows_exec_streaming_error =
  "streaming command/exec is not supported with windows sandbox"

let windows_exec_custom_cap_error =
  "custom outputBytesCap is not supported with windows sandbox"

let windows_exec_failure_prefix = "exec failed:"

let windows_exec_failure_code = -32603

let windows_exec_failure_recipient = "requesting connection and request id"

(* ---- provisioned macOS bundle seeding (unix prepare) ----
   When the running executable is inside a provisioned
   CodexCLI.app bundle, prepare seeds the managed install
   from that bundle (the bundled executable is what gets
   selected) and does not write an auto-update-version pin:
   a provisioned bundle is not a channel-tracked install. *)

let bundle_executable_relative_path = "CodexCLI.app/Contents/MacOS/codex"

let bundle_seed_writes_auto_update_version = false

let bundle_seed_selected_executable = bundle_executable_relative_path

(* ---- windows daemon backend (native arm) ----
   spawn_without_inheriting_stdio clears HANDLE_FLAG_INHERIT
   on stdin/stdout/stderr (skipping null/invalid handles and
   tolerating ERROR_INVALID_HANDLE) and leaves the flags
   cleared, so the launcher's captured pipes close when the
   launcher exits even while the detached child lives; the
   child's own chosen stdio is duplicated by the runtime.
   ensure_detached_launch probes with a suspended
   breakaway+detached spawn: access-denied that succeeds
   without breakaway is classified DetachedLaunchRestricted
   (telemetry windows_detach_restricted / process_spawn /
   permission_denied), while a file that cannot execute at
   all stays a plain spawn failure.  An outer residual job
   may remain attached; only the breakaway-allowed inner job
   is left.  Identity queries open the process with
   QUERY_LIMITED_INFORMATION|SYNCHRONIZE only, never
   TERMINATE, so TerminateProcess on the query handle is
   access-denied and cannot kill the child. *)

let stdio_handles_cleared = [ "stdin"; "stdout"; "stderr" ]

let stdio_inherit_flag_left_cleared = true

let captured_stdio_closes_while_child_alive = true

type detached_launch_verdict =
  | Launch_allowed
  | Launch_restricted
  | Launch_spawn_failure

let detached_launch_verdict ~breakaway_spawn ~plain_spawn =
  match breakaway_spawn with
  | Ok () -> Launch_allowed
  | Error "access_denied" -> (
      match plain_spawn with
      | Ok () -> Launch_restricted
      | Error _ -> Launch_spawn_failure)
  | Error _ -> Launch_spawn_failure

let detached_restricted_failure_tags =
  [
    ("failure_reason", "windows_detach_restricted");
    ("failure_stage", "process_spawn");
    ("os_error_kind", "permission_denied");
  ]

let detached_probe_suspended_and_reaped = true

let residual_outer_job_retained = true

let breakaway_inner_job_left = true

let identity_query_access =
  [ "PROCESS_QUERY_LIMITED_INFORMATION"; "PROCESS_SYNCHRONIZE" ]

let identity_query_can_terminate = false

(* ---- windows release publish/select (native arm) ----
   Publishing renames the staged release, retrying transient
   PermissionDenied / sharing-violation every 50ms up to 100
   retries (scanners briefly hold staged files); any other
   error fails with the publish context.  Selecting a release
   retargets the current junction in place; only a
   permission-denied native retarget falls back to the system
   junction creator (paths passed via environment so shell
   metacharacters stay quoted), a dangling junction must
   still point into releases/, a selection outside releases/
   is refused, and no standalone CLI links are created. *)

let publish_retry_interval_ms = 50

let publish_retry_limit = 100

let publish_retries ~error_kind ~retries =
  retries < publish_retry_limit
  && (error_kind = "permission_denied" || error_kind = "sharing_violation")

type select_route = Native_retarget | System_junction_fallback | Select_error

let select_route ~retarget_result =
  match retarget_result with
  | Ok () -> Native_retarget
  | Error "permission_denied" -> System_junction_fallback
  | Error _ -> Select_error

let junction_paths_passed_via_environment =
  [ "CODEX_DAEMON_JUNCTION_LINK"; "CODEX_DAEMON_JUNCTION_TARGET" ]

let selection_outside_releases_refused = true

let select_creates_standalone_links = false

(* ---- windows console exit delivery (native arm) ----
   The root exit is reported while a descendant still holds
   the console: process/exited carries the exit code, the
   captured output and outputDrainTimedOut=true, and the
   console is not closed until the client acknowledges the
   notification write, so the descendant stays alive. *)

let console_exit_delivered_before_close = true

let console_exit_drain_timed_out = true

let console_close_waits_for_write_ack = true

(* ---- macOS managed preferences (native arm) ----
   Managed-preferences (MDM) layers may carry home-relative
   paths such as writable_roots = ["~/code"]; loading them
   expands the home directory, and that expansion must not
   break an ordinary user config write: write_value still
   succeeds and only the user file changes. *)

let managed_preferences_expand_home_paths = true

let write_value_blocked_by_managed_home_expansion = false

let expand_home_path ~home path =
  if path = "~" then home
  else if String.length path >= 2 && String.sub path 0 2 = "~/" then
    home ^ String.sub path 1 (String.length path - 1)
  else path

(* ---- windows sandbox log attachment (native arm) ----
   On Windows, feedback attaches the current sandbox log
   (codex_home/.sandbox/sandbox.<utc-date>.log) under the
   windows-sandbox.log filename override, but only when the
   file exists; on other hosts there is never an attachment.
   The attachment is deduplicated against already-seen paths
   and appended after the thread-index attachment. *)

let sandbox_log_dir_name = ".sandbox"

let sandbox_log_file_prefix = "sandbox"

let sandbox_log_file_suffix = "log"

let sandbox_log_attachment_filename = "windows-sandbox.log"

let sandbox_log_path ~codex_home ~utc_date =
  Printf.sprintf "%s/%s/%s.%s.%s" codex_home sandbox_log_dir_name
    sandbox_log_file_prefix utc_date sandbox_log_file_suffix

let sandbox_log_attachment ~windows ~log_is_file =
  if windows && log_is_file then Some sandbox_log_attachment_filename
  else None

(* ---- blocked-arm registry for this round ----
   Converted entries and the native arms that stay blocked,
   with the rescan criterion for each native arm. *)

let converted_entries = 8

let remaining_blocked_entries = 14

let blocked_rescan_criteria =
  [
    ( "windows daemon backend (4)",
      "windows host: job-object breakaway, handle inheritance and \
       query-access arms exercised end to end" );
    ( "windows release publish/select (2)",
      "windows host: junction retarget/fallback and sharing-violation \
       retry against a real reparse point" );
    ( "windows console exit (1)",
      "windows host: ConPTY descendant holds the console past root exit" );
    ( "macOS managed preferences (1)",
      "macOS host: MDM managed-preferences layer with home-relative \
       writable roots" );
    ( "windows sandbox log attachment (1)",
      "windows host: current sandbox log present under codex_home/.sandbox" );
    ( "permission validation before provisioning (5)",
      "windows host: registered-core service family present/absent with \
       each permission profile class" );
  ]
