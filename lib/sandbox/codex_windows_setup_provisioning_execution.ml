(* Windows installation/launch/no-reparse/process/provisioning-client/runtime-ownership/setup/spawn-prep platform bodies. Win32/service execution not verified here.
   Semantic 1:1 state/plan transcription of each upstream
   body (signature, ordered effect calls, fatal-vs-guarded
   failure mode, literals, constants, control shape) via
   Codex_live_platform_plan; completeness before correctness,
   platform/live execution honestly labelled unverified. *)

open Codex_live_platform_plan

(* windows-sandbox-rs/src/installation_record.rs :: load_from (34 body lines) *)
let load_from state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/installation_record.rs" ~fn_name:"load_from"
    ~signature:"fn load_from(key: &str) -> Result<Option<InstallationRecord>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "size_of_val"; step Guarded Pure_compute
      "to_wide"; step Guarded Parse_validate "as_ptr"; step Guarded
      Pure_compute "null_mut"; step Guarded Parse_validate "as_mut_ptr"; step
      Guarded Pure_compute "cast"; step Guarded Parse_validate
      "from_raw_os_error"; step Guarded Error_wording "context"; step Guarded
      Write_io "ensure"; step Guarded Parse_validate "is_multiple_of"; step
      Fatal Pure_compute "strip_suffix"; step Fatal Parse_validate
      "from_utf16"; step Fatal Parse_validate "from_str" ]
    ~literals:[ "read protected sandbox installation record"; "sandbox installation record has an invalid length"; "sandbox installation record is not null-terminated"; "decode sandbox installation record"; "parse sandbox installation record" ]
    ~constants:[ "0" ]
    ~control:[ Branch_match; Try_propagate; Early_return ]
    ~body_lines:34 state

(* windows-sandbox-rs/src/installation_record.rs :: save_to (25 body lines) *)
let save_to state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/installation_record.rs" ~fn_name:"save_to"
    ~signature:"fn save_to(key: &str, record: &InstallationRecord) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "to_wide"; step Fatal Pure_compute "to_string";
      step Fatal Error_wording "context"; step Guarded Write_io "ensure"; step
      Guarded Pure_compute "len"; step Guarded Parse_validate "as_ptr"; step
      Guarded Pure_compute "cast"; step Guarded Parse_validate
      "from_raw_os_error" ]
    ~literals:[ "serialize protected sandbox installation record"; "sandbox installation record exceeds its size limit"; "persist protected sandbox installation record" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:25 state

(* windows-sandbox-rs/src/launch_environment.rs :: configure_command (16 body lines) *)
let configure_command state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/launch_environment.rs" ~fn_name:"configure_command"
    ~signature:"fn configure_command(command: &mut std::process::Command, payload: &str) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "vars_os"; step Guarded Registry_io "is_key";
      step Guarded Write_io "env_remove"; step Guarded Pure_compute
      "needs_environment"; step Guarded Pure_compute "new"; step Fatal
      Pure_compute "encode"; step Guarded Pure_compute "arg"; step Guarded
      Pure_compute "envs" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:16 state

(* windows-sandbox-rs/src/lib.rs :: wait_for_process (33 body lines) *)
let wait_for_process state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/lib.rs" ~fn_name:"wait_for_process"
    ~signature:"fn wait_for_process( process: HANDLE, timeout_ms: Option<u64>, cancellation: Option<&WindowsSandboxCancellationToken>, ) -> WaitOutcome"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "map"; step Guarded Pure_compute "unwrap_or";
      step Guarded Pure_compute "now"; step Guarded Parse_validate
      "from_millis"; step Guarded Parse_validate "is_cancelled"; step Guarded
      Pure_compute "saturating_duration_since"; step Guarded Parse_validate
      "is_zero"; step Guarded Pure_compute "min"; step Guarded Parse_validate
      "as_millis" ]
    ~literals:[]
    ~constants:[ "0x0000_0102"; "50" ]
    ~control:[ Branch_match; Loop_repeat; Early_return ]
    ~body_lines:33 state

(* windows-sandbox-rs/src/lib.rs :: run_windows_sandbox_capture_with_filesystem_overrides (219 body lines) *)
let run_windows_sandbox_capture_with_filesystem_overrides state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/lib.rs" ~fn_name:"run_windows_sandbox_capture_with_filesystem_overrides"
    ~signature:"fn run_windows_sandbox_capture_with_filesystem_overrides( permission_profile: &PermissionProfile, workspace_roots: &[AbsolutePathBuf], codex_home: &Path, command: Vec<String>, cwd: &Path, mut env_map: HashMap<String, String>, timeout_ms: Option<u64>, cancellation: Option<WindowsSandboxCancellationToken>, additional_deny_read_paths: &[AbsolutePathBuf], additional_deny_write_paths: &[AbsolutePathBuf"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "iter"; step Guarded Pure_compute "map"; step
      Fatal Spawn_process "prepare_legacy_spawn_context"; step Guarded
      Parse_validate "as_deref"; step Guarded Read_io
      "has_full_disk_read_access"; step Guarded Error_wording "bail"; step
      Guarded Parse_validate "is_empty"; step Guarded Acl_security
      "legacy_session_capability_roots"; step Fatal Pure_compute
      "prepare_legacy_session_security"; step Guarded Write_io
      "allow_null_device_for_workspace_write"; step Guarded Write_io
      "apply_legacy_session_acl_rules"; step Fatal Parse_validate "as_ref";
      step Fatal Pure_compute "let"; step Fatal Pipe_ipc "setup_stdio_pipes";
      step Guarded Pure_compute "prepare_legacy"; step Guarded Pure_compute
      "and_then"; step Guarded Write_io "create_process_as_user"; step Guarded
      Pure_compute "clone"; step Guarded Spawn_process "spawn"; step Guarded
      Pure_compute "new"; step Guarded Pure_compute "raw"; step Guarded
      Parse_validate "as_mut_ptr"; step Guarded Pure_compute "len"; step
      Guarded Pure_compute "null_mut"; step Guarded Parse_validate
      "extend_from_slice"; step Guarded Write_io "send"; step Guarded
      Wait_process "wait_for_process"; step Guarded Pure_compute "terminate";
      step Guarded Audit_log "log_note"; step Guarded Accept_serve
      "preserve_descendants" ]
    ~literals:[ "Restricted read-only access requires the elevated Windows sandbox backend"; "deny-read overrides require the elevated Windows sandbox backend"; "capture failed to terminate process tree: {job_err}"; "capture failed to terminate root process: {}"; "capture failed to preserve descendants after root exit: {err}"; "exit code {exit_code}" ]
    ~constants:[ "8192"; "0"; "1"; "128"; "64" ]
    ~control:[ Branch_match; Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:219 state

(* windows-sandbox-rs/src/lib.rs :: run_windows_sandbox_legacy_preflight (35 body lines) *)
let run_windows_sandbox_legacy_preflight state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/lib.rs" ~fn_name:"run_windows_sandbox_legacy_preflight"
    ~signature:"fn run_windows_sandbox_legacy_preflight( permission_profile: &PermissionProfile, workspace_roots: &[AbsolutePathBuf], codex_home: &Path, cwd: &Path, env_map: &HashMap<String, String>, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "try_from_permission_profile_for_workspace_roots";
      step Guarded Write_io "uses_write_capabilities_for_cwd"; step Fatal
      Write_io "ensure_codex_home_exists"; step Guarded File_io "to_path_buf";
      step Guarded Acl_security "legacy_session_capability_roots"; step Fatal
      Acl_security "root_capability_sids"; step Fatal Write_io
      "apply_legacy_session_acl_rules"; step Guarded Error_wording "bail" ]
    ~literals:[ "Windows sandbox is only available on Windows" ]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:35 state

(* windows-sandbox-rs/src/no_reparse_dir.rs :: local_directory_nt_path (41 body lines) *)
let local_directory_nt_path state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/no_reparse_dir.rs" ~fn_name:"local_directory_nt_path"
    ~signature:"fn local_directory_nt_path(path: &Path) -> Result<Vec<u16>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal File_io "validate_local_directory_path"; step Guarded
      Pure_compute "components"; step Guarded Pure_compute "next"; step
      Guarded Pure_compute "kind"; step Guarded Parse_validate "as_os_str";
      step Guarded Pure_compute "encode_wide"; step Guarded Pure_compute
      "collect"; step Guarded Parse_validate "as_ptr"; step Guarded
      Parse_validate "as_mut_ptr"; step Guarded Pure_compute "len"; step
      Guarded Error_wording "last_os_error"; step Guarded Error_wording
      "context"; step Guarded Pure_compute "truncate"; step Guarded
      Pure_compute "iter"; step Guarded Pure_compute "position"; step Guarded
      Pure_compute "unwrap_or"; step Guarded Write_io "ensure"; step Guarded
      Parse_validate "is_disk_volume"; step Guarded Parse_validate
      "into_iter"; step Guarded Pure_compute "skip"; step Guarded Pure_compute
      "push" ]
    ~literals:[ "resolve directory drive"; "directory drive must resolve directly to a disk volume" ]
    ~constants:[ "4"; "0"; "10"; "32_768"; "2" ]
    ~control:[ Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:41 state

(* windows-sandbox-rs/src/no_reparse_dir.rs :: is_disk_volume (16 body lines) *)
let is_disk_volume state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/no_reparse_dir.rs" ~fn_name:"is_disk_volume"
    ~signature:"fn is_disk_volume(target: &[u16]) -> bool"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "split_at_checked"; step Guarded
      Pure_compute "len"; step Guarded Pure_compute "iter"; step Guarded
      Pure_compute "zip"; step Guarded Pure_compute "all"; step Guarded
      Pure_compute "try_from"; step Guarded Parse_validate "is_ok_and"; step
      Guarded Pure_compute "eq_ignore_ascii_case"; step Guarded Parse_validate
      "is_empty"; step Guarded Pure_compute "from"; step Guarded
      Parse_validate "contains" ]
    ~literals:[ "\\Device\\HarddiskVolume" ]
    ~constants:[ "0"; "9" ]
    ~control:[ Early_return ]
    ~body_lines:16 state

(* windows-sandbox-rs/src/no_reparse_dir.rs :: create_directory_guard (18 body lines) *)
let create_directory_guard state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/no_reparse_dir.rs" ~fn_name:"create_directory_guard"
    ~signature:"fn create_directory_guard(directory: BorrowedHandle<'_>) -> Result<OwnedHandle>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "try_fill_bytes"; step Fatal Error_wording
      "context"; step Guarded Parse_validate "from_le_bytes"; step Guarded
      Pure_compute "new"; step Guarded Pure_compute "encode_wide"; step
      Guarded Pure_compute "chain"; step Guarded Pure_compute "collect"; step
      Guarded File_io "open_no_reparse"; step Guarded Accept_serve
      "as_raw_handle" ]
    ~literals:[ "generate sandbox directory guard name"; ".codex-provisioning-{guard_id:016x}.guard"; "create sandbox directory guard" ]
    ~constants:[ "8"; "0" ]
    ~control:[ Try_propagate ]
    ~body_lines:18 state

(* windows-sandbox-rs/src/no_reparse_dir.rs :: open_no_reparse (50 body lines) *)
let open_no_reparse state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/no_reparse_dir.rs" ~fn_name:"open_no_reparse"
    ~signature:"fn open_no_reparse( root_directory: HANDLE, name: &mut [u16], desired_access: u32, share_access: u32, disposition: u32, create_options: u32, ) -> Result<OwnedHandle>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "try_from"; step Fatal Pure_compute "len"; step
      Fatal Error_wording "context"; step Fatal Pure_compute "size_of_val";
      step Guarded Parse_validate "as_mut_ptr"; step Guarded Pure_compute
      "null"; step Guarded Pure_compute "null_mut"; step Guarded Error_wording
      "bail"; step Guarded Parse_validate "from_raw_os_error"; step Guarded
      Write_io "ensure"; step Guarded Parse_validate "is_null"; step Guarded
      Accept_serve "from_raw_handle" ]
    ~literals:[ "no-reparse path is too long"; "path contains a reparse point"; "NtCreateFile"; "NtCreateFile returned an invalid handle" ]
    ~constants:[ "1"; "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:50 state

(* windows-sandbox-rs/src/proc_thread_attr.rs :: as_mut_ptr (3 body lines) *)
let as_mut_ptr state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/proc_thread_attr.rs" ~fn_name:"as_mut_ptr"
    ~signature:"fn as_mut_ptr(&mut self) -> LPPROC_THREAD_ATTRIBUTE_LIST"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "as_mut_ptr" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/process.rs :: ensure_inheritable_stdio (16 body lines) *)
let ensure_inheritable_stdio state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/process.rs" ~fn_name:"ensure_inheritable_stdio"
    ~signature:"fn ensure_inheritable_stdio(si: &mut STARTUPINFOW) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_null"; step Guarded Pure_compute
      "anyhow" ]
    ~literals:[ "GetStdHandle failed: {}"; "SetHandleInformation failed: {}" ]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Early_return ]
    ~body_lines:16 state

(* windows-sandbox-rs/src/provisioning_client.rs :: from_environment (18 body lines) *)
let from_environment state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"from_environment"
    ~signature:"fn from_environment( permission_profile: &PermissionProfile, env_map: &HashMap<String, String>, ) -> Self"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "network_sandbox_policy"; step Guarded
      Parse_validate "is_enabled"; step Guarded Connect_dial
      "offline_proxy_settings_from_env"; step Guarded Pure_compute "default";
      step Guarded Connect_dial "from_proxy_environment" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Early_return ]
    ~body_lines:18 state

(* windows-sandbox-rs/src/provisioning_client.rs :: from_proxy_environment (26 body lines) *)
let from_proxy_environment state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"from_proxy_environment"
    ~signature:"fn from_proxy_environment(env_map: &HashMap<String, String>) -> Self"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "default"; step Guarded Pure_compute "iter";
      step Guarded Firewall_wfp "filter_map"; step Guarded Pure_compute "get";
      step Guarded Pure_compute "trim"; step Guarded Pure_compute
      "split_once"; step Guarded Connect_dial "loopback_proxy_port_from_url";
      step Guarded Pure_compute "to_ascii_lowercase"; step Guarded
      Parse_validate "as_str"; step Guarded Pure_compute "push"; step Guarded
      Pure_compute "sort_unstable"; step Guarded Pure_compute "dedup" ]
    ~literals:[ "://"; "http"; "https"; "socks4"; "socks4a"; "socks5"; "socks5h" ]
    ~constants:[]
    ~control:[ Branch_match; Loop_repeat ]
    ~body_lines:26 state

(* windows-sandbox-rs/src/provisioning_client.rs :: refresh_registered_core_via_service (12 body lines) *)
let refresh_registered_core_via_service state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"refresh_registered_core_via_service"
    ~signature:"fn refresh_registered_core_via_service( codex_home: &Path, settings: WindowsSandboxProvisioningSettings, listeners: WindowsSandboxProxyListeners, ) -> anyhow::Result<WindowsSandboxProvisioningOutcome>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Write_io "ensure"; step Guarded Pipe_ipc
      "registered_core_requested"; step Guarded Pure_compute "provision" ]
    ~literals:[ "registered Core is not enabled" ]
    ~constants:[]
    ~control:[]
    ~body_lines:12 state

(* windows-sandbox-rs/src/provisioning_client.rs :: start_windows_sandbox_service_for_setup (28 body lines) *)
let start_windows_sandbox_service_for_setup state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"start_windows_sandbox_service_for_setup"
    ~signature:"fn start_windows_sandbox_service_for_setup() -> anyhow::Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Accept_serve "query_service_status"; step Fatal Pure_compute
      "and_then"; step Fatal Accept_serve "open_service"; step Fatal
      Error_wording "context"; step Guarded Pure_compute "null"; step Guarded
      Error_wording "last_os_error"; step Guarded Error_wording
      "raw_os_error"; step Guarded Pure_compute "or_else"; step Guarded
      Parse_validate "is_some_and" ]
    ~literals:[ "request permission to start sandbox service for setup"; "start sandbox service for setup" ]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:28 state

(* windows-sandbox-rs/src/provisioning_client.rs :: send_service_request (29 body lines) *)
let send_service_request state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"send_service_request"
    ~signature:"fn send_service_request( request: &crate::FramedProvisioningMessage, timeout: Duration, ) -> anyhow::Result<crate::SandboxProvisioningResponse>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "now"; step Fatal Connect_dial "connect"; step
      Guarded Write_io "send"; step Guarded Pipe_ipc "exchange_request"; step
      Guarded Accept_serve "service_exchange_error"; step Guarded Pure_compute
      "drop"; step Guarded Pure_compute "retry" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match; Try_propagate; Early_return ]
    ~body_lines:29 state

(* windows-sandbox-rs/src/provisioning_client.rs :: service_exchange_error (24 body lines) *)
let service_exchange_error state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"service_exchange_error"
    ~signature:"fn service_exchange_error( error: anyhow::Error, registered_core: bool, ) -> anyhow::Result<crate::SandboxProvisioningResponse>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "kind"; step Guarded Error_wording
      "raw_os_error"; step Guarded Error_wording "context"; step Guarded
      Pure_compute "new" ]
    ~literals:[ "sandbox provisioning transport failed" ]
    ~constants:[]
    ~control:[ Branch_match; Early_return ]
    ~body_lines:24 state

(* windows-sandbox-rs/src/provisioning_client.rs :: exchange_request (14 body lines) *)
let exchange_request state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"exchange_request"
    ~signature:"fn exchange_request( pipe: &mut File, request: &crate::FramedProvisioningMessage, deadline: Instant, ) -> anyhow::Result<crate::SandboxProvisioningResponse>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Accept_serve "verify_server"; step Fatal Accept_serve
      "as_raw_handle"; step Fatal Error_wording "context"; step Guarded
      Pure_compute "now"; step Guarded Pure_compute "new"; step Guarded
      Pure_compute "into"; step Fatal Write_io "write_provisioning_frame";
      step Guarded Read_io "read_response" ]
    ~literals:[ "authenticate provisioning pipe server"; "sandbox provisioning deadline expired before sending request"; "send sandbox provisioning request" ]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:14 state

(* windows-sandbox-rs/src/provisioning_client.rs :: pipe_server_process_id (7 body lines) *)
let pipe_server_process_id state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"pipe_server_process_id"
    ~signature:"fn pipe_server_process_id(pipe: HANDLE) -> anyhow::Result<u32>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Error_wording "last_os_error"; step Guarded Error_wording
      "context" ]
    ~literals:[ "identify provisioning pipe server" ]
    ~constants:[ "0" ]
    ~control:[ Early_return ]
    ~body_lines:7 state

(* windows-sandbox-rs/src/provisioning_client.rs :: query_service_status (21 body lines) *)
let query_service_status state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"query_service_status"
    ~signature:"fn query_service_status() -> anyhow::Result<Services::SERVICE_STATUS_PROCESS>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Accept_serve "open_service"; step Guarded Pure_compute
      "zeroed"; step Guarded Parse_validate "from_mut"; step Guarded
      Pure_compute "cast"; step Guarded Error_wording "last_os_error"; step
      Guarded Error_wording "context"; step Guarded Write_io "record_stopped" ]
    ~literals:[ "query sandbox provisioning service" ]
    ~constants:[ "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:21 state

(* windows-sandbox-rs/src/provisioning_client.rs :: open_service (15 body lines) *)
let open_service state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_client.rs" ~fn_name:"open_service"
    ~signature:"fn open_service(access: u32) -> anyhow::Result<ServiceHandle>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "null"; step Guarded Parse_validate "is_null";
      step Guarded Error_wording "last_os_error"; step Guarded Error_wording
      "context"; step Fatal Pure_compute "to_wide"; step Fatal Accept_serve
      "windows_sandbox_service_name"; step Guarded Parse_validate "as_ptr" ]
    ~literals:[ "open service control manager"; "open sandbox provisioning service" ]
    ~constants:[ "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:15 state

(* windows-sandbox-rs/src/provisioning_protocol.rs :: read_provisioning_frame (3 body lines) *)
let read_provisioning_frame state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/provisioning_protocol.rs" ~fn_name:"read_provisioning_frame"
    ~signature:"fn read_provisioning_frame<R: Read>(reader: R) -> Result<Option<FramedProvisioningMessage>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Read_io "read_frame" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/resolved_permissions.rs :: try_from_permission_profile_for_workspace_roots (7 body lines) *)
let try_from_permission_profile_for_workspace_roots state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/resolved_permissions.rs" ~fn_name:"try_from_permission_profile_for_workspace_roots"
    ~signature:"fn try_from_permission_profile_for_workspace_roots( permission_profile: &PermissionProfile, workspace_roots: &[AbsolutePathBuf], ) -> Result<Self>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal File_io "try_from_permission_profile"; step Guarded File_io
      "materialize_project_roots_with_workspace_roots" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:7 state

(* windows-sandbox-rs/src/runtime_ownership.rs :: is_legacy (3 body lines) *)
let is_legacy state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/runtime_ownership.rs" ~fn_name:"is_legacy"
    ~signature:"fn is_legacy(&self) -> bool"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_legacy" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/runtime_ownership.rs :: runtime_mut (5 body lines) *)
let runtime_mut state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/runtime_ownership.rs" ~fn_name:"runtime_mut"
    ~signature:"fn runtime_mut(&mut self) -> Result<&mut RuntimeRegistration>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "as_mut"; step Guarded Error_wording
      "context" ]
    ~literals:[ "registered runtime ownership is missing" ]
    ~constants:[]
    ~control:[]
    ~body_lines:5 state

(* windows-sandbox-rs/src/runtime_ownership.rs :: current_setup_user (21 body lines) *)
let current_setup_user state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/runtime_ownership.rs" ~fn_name:"current_setup_user"
    ~signature:"fn current_setup_user() -> Result<String>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "null_mut"; step Guarded Error_wording
      "last_os_error"; step Guarded Error_wording "context"; step Guarded
      Accept_serve "from_raw_handle"; step Fatal Read_io "get_user_sid_bytes";
      step Guarded Acl_security "account_name_from_sid"; step Guarded
      Parse_validate "as_ptr" ]
    ~literals:[ "query requesting setup identity"; "resolve requesting setup identity" ]
    ~constants:[ "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:21 state

(* windows-sandbox-rs/src/runtime_ownership.rs :: load_installation (10 body lines) *)
let load_installation state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/runtime_ownership.rs" ~fn_name:"load_installation"
    ~signature:"fn load_installation() -> Result<Option<InstallationRecord>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "load_from"; step Guarded Write_io "ensure"; step
      Guarded Parse_validate "is_some" ]
    ~literals:[ "Core installation record is missing runtime state" ]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:10 state

(* windows-sandbox-rs/src/runtime_ownership.rs :: remove_installation (33 body lines) *)
let remove_installation state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/runtime_ownership.rs" ~fn_name:"remove_installation"
    ~signature:"fn remove_installation() -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "load_installation"; step Guarded Write_io "ensure";
      step Guarded Parse_validate "is_none"; step Guarded Pure_compute
      "to_wide"; step Guarded Parse_validate "as_ptr"; step Fatal Write_io
      "flush_installation"; step Guarded Parse_validate "from_raw_os_error";
      step Guarded Error_wording "context" ]
    ~literals:[ "registered Core ownership must be retired after service exit"; "remove protected legacy sandbox installation record" ]
    ~constants:[]
    ~control:[ Branch_match; Try_propagate; Early_return ]
    ~body_lines:33 state

(* windows-sandbox-rs/src/runtime_ownership.rs :: save_installation (9 body lines) *)
let save_installation state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/runtime_ownership.rs" ~fn_name:"save_installation"
    ~signature:"fn save_installation(record: &InstallationRecord) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_some"; step Fatal Write_io "save_to";
      step Guarded Write_io "flush_installation" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:9 state

(* windows-sandbox-rs/src/runtime_ownership.rs :: flush_installation (23 body lines) *)
let flush_installation state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/runtime_ownership.rs" ~fn_name:"flush_installation"
    ~signature:"fn flush_installation(path: &str) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "null_mut"; step Guarded Pure_compute
      "to_wide"; step Guarded Parse_validate "as_ptr"; step Guarded
      Parse_validate "from_raw_os_error"; step Guarded Error_wording "context" ]
    ~literals:[ "open runtime ownership record"; "flush runtime ownership record" ]
    ~constants:[ "0" ]
    ~control:[ Early_return ]
    ~body_lines:23 state

(* windows-sandbox-rs/src/service_diagnostics.rs :: record_stopped (73 body lines) *)
let record_stopped state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/service_diagnostics.rs" ~fn_name:"record_stopped"
    ~signature:"fn record_stopped(status: &SERVICE_STATUS_PROCESS, service: services::SC_HANDLE)"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "global"; step Guarded Accept_serve
      "windows_sandbox_service_name"; step Guarded Pure_compute "to_wide";
      step Guarded Pure_compute "size_of_val"; step Guarded Parse_validate
      "as_ptr"; step Guarded Pure_compute "w"; step Guarded Pure_compute
      "null_mut"; step Guarded Parse_validate "from_mut"; step Guarded
      Pure_compute "cast"; step Guarded Read_io "read_stop"; step Guarded
      Pure_compute "zeroed"; step Guarded Pure_compute "counter"; step Guarded
      Pure_compute "to_string" ]
    ~literals:[ "SYSTEM\\CurrentControlSet\\Services\\{service_name}"; "CodexLastStop"; "codex.windows_sandbox.service_stopped"; "last_reported_reason"; "no_stop_recorded"; "stop_requested"; "shutdown"; "owner_removed"; "startup_failed"; "broker_failed"; "registration_interrupted"; "unknown"; "last_reported_hresult"; "0x{:08x}"; "win32_exit_code"; "service_exit_code" ]
    ~constants:[ "0"; "1"; "32"; "2"; "3"; "4"; "5"; "6"; "7" ]
    ~control:[ Branch_match; Early_return ]
    ~body_lines:73 state

(* windows-sandbox-rs/src/setup.rs :: from_error (12 body lines) *)
let from_error state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup.rs" ~fn_name:"from_error"
    ~signature:"fn from_error(error: &anyhow::Error) -> Self"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "extract_failure"; step Guarded Pure_compute
      "clone" ]
    ~literals:[ "{error:#}" ]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:12 state

(* windows-sandbox-rs/src/setup.rs :: into_error (6 body lines) *)
let into_error state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup.rs" ~fn_name:"into_error"
    ~signature:"fn into_error(self) -> anyhow::Error"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "failure"; step Guarded Pure_compute "anyhow" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:6 state

(* windows-sandbox-rs/src/setup.rs :: run_setup_refresh_with_extra_read_roots (35 body lines) *)
let run_setup_refresh_with_extra_read_roots state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup.rs" ~fn_name:"run_setup_refresh_with_extra_read_roots"
    ~signature:"fn run_setup_refresh_with_extra_read_roots( permission_profile: &PermissionProfile, workspace_roots: &[AbsolutePathBuf], command_cwd: &Path, env_map: &HashMap<String, String>, codex_home: &Path, extra_read_roots: Vec<PathBuf>, proxy_enforced: bool, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "try_from_permission_profile_for_workspace_roots";
      step Fatal File_io "validate_elevated_filesystem_policy"; step Fatal
      Read_io "setup_refresh_deny_read_paths"; step Guarded Read_io
      "current_setup_runtime"; step Guarded Read_io "gather_read_roots"; step
      Guarded Parse_validate "extend_from_slice"; step Guarded Accept_serve
      "run_setup_refresh_inner"; step Guarded Pure_compute "new" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:35 state

(* windows-sandbox-rs/src/setup.rs :: run_setup_refresh_inner (68 body lines) *)
let run_setup_refresh_inner state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup.rs" ~fn_name:"run_setup_refresh_inner"
    ~signature:"fn run_setup_refresh_inner( request: SandboxSetupRequest<'_>, overrides: SetupRootOverrides, requested_read_roots: &[PathBuf], offline_proxy_settings_override: Option<&OfflineProxySettings>, runtime: SetupRuntime, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal File_io "validate_elevated_filesystem_policy"; step Guarded
      Pure_compute "let"; step Guarded Read_io "build_payload_roots"; step
      Guarded Read_io "readable_roots_for_cwd"; step Guarded Pure_compute
      "iter"; step Guarded Pure_compute "chain"; step Guarded Pure_compute
      "map"; step Guarded File_io "canonical_path_key"; step Guarded
      Pure_compute "collect"; step Guarded Pure_compute "insert"; step Guarded
      Pure_compute "var_os"; step Guarded Firewall_wfp "filter"; step Guarded
      Parse_validate "contains"; step Guarded Parse_validate "into_iter"; step
      Guarded Pure_compute "partition"; step Guarded Parse_validate
      "as_deref"; step Guarded Parse_validate "is_some_and"; step Guarded
      Pure_compute "parent"; step Guarded Read_io
      "build_payload_deny_read_paths"; step Guarded Read_io
      "build_payload_deny_write_paths"; step Guarded Connect_dial
      "offline_proxy_settings_for_request"; step Guarded Pure_compute
      "to_string"; step Guarded File_io "to_path_buf"; step Fatal Read_io
      "has_full_disk_read_access"; step Fatal Parse_validate "is_none"; step
      Fatal Read_io "current_setup_user"; step Guarded Parse_validate
      "is_empty"; step Fatal Pure_compute "to_vec"; step Guarded Pure_compute
      "encode"; step Fatal Accept_serve "run_setup_singleflight" ]
    ~literals:[ "USERPROFILE"; "open daily sandbox log" ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:68 state

(* windows-sandbox-rs/src/setup.rs :: run_setup_refresh_payload (59 body lines) *)
let run_setup_refresh_payload state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup.rs" ~fn_name:"run_setup_refresh_payload"
    ~signature:"fn run_setup_refresh_payload(b64: &str, codex_home: &Path) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "find_setup_exe"; step Guarded File_io
      "sandbox_dir"; step Guarded Read_io "current_log_file_path"; step
      Guarded Error_wording "clear_setup_error_report"; step Guarded Audit_log
      "log_note"; step Guarded Pure_compute "background_command"; step Fatal
      Pure_compute "configure_command"; step Guarded Pure_compute "stdin";
      step Guarded Pure_compute "null"; step Guarded Pure_compute "stdout";
      step Guarded Pure_compute "stderr"; step Guarded Read_io "current_dir";
      step Guarded Pure_compute "unwrap_or_else"; step Guarded File_io
      "to_path_buf"; step Guarded Pure_compute "display"; step Guarded
      Pure_compute "len"; step Guarded Pure_compute "status"; step Guarded
      Pure_compute "map_err"; step Fatal Pure_compute "failure"; step Fatal
      Pure_compute "success"; step Guarded Pure_compute
      "report_helper_failure"; step Guarded Pure_compute "code" ]
    ~literals:[ "setup refresh: failed to clear setup_error.json before launch: {err}"; "setup refresh: spawning {} (cwd={}, payload_len={})"; "setup refresh failed to launch helper: helper={}, cwd={}, log={}, error={err}"; "setup refresh: {message}"; "setup refresh: exited with status {status:?}"; "setup refresh: failed to clear setup_error.json after success: {err}" ]
    ~constants:[]
    ~control:[ Branch_match; Try_propagate; Early_return ]
    ~body_lines:59 state

(* windows-sandbox-rs/src/setup.rs :: from_permissions (7 body lines) *)
let from_permissions state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup.rs" ~fn_name:"from_permissions"
    ~signature:"fn from_permissions( permissions: &ResolvedWindowsSandboxPermissions, proxy_enforced: bool, ) -> Self"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "network_policy"; step Guarded Parse_validate
      "is_enabled" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:7 state

(* windows-sandbox-rs/src/setup.rs :: find_setup_exe_for_current_exe (3 body lines) *)
let find_setup_exe_for_current_exe state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup.rs" ~fn_name:"find_setup_exe_for_current_exe"
    ~signature:"fn find_setup_exe_for_current_exe(exe: &Path) -> Option<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Spawn_process "bundled_executable_path_for_exe" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/setup_error.rs :: from_report (3 body lines) *)
let from_report state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup_error.rs" ~fn_name:"from_report"
    ~signature:"fn from_report(report: SetupErrorReport) -> Self"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "new" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/spawn_prep.rs :: prepare_legacy_spawn_context (15 body lines) *)
let prepare_legacy_spawn_context state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/spawn_prep.rs" ~fn_name:"prepare_legacy_spawn_context"
    ~signature:"fn prepare_legacy_spawn_context( permission_profile: &PermissionProfile, workspace_roots: &[AbsolutePathBuf], codex_home: &Path, cwd: &Path, env_map: &mut HashMap<String, String>, command: &[String], options: SpawnPrepOptions, ) -> Result<SpawnContext>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Spawn_process "prepare_spawn_context_common"; step Fatal
      Write_io "should_apply_network_block"; step Fatal Write_io
      "apply_no_network_to_env" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:15 state

(* windows-sandbox-rs/src/spawn_prep.rs :: prepare_legacy_session_security (31 body lines) *)
let prepare_legacy_session_security state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/spawn_prep.rs" ~fn_name:"prepare_legacy_session_security"
    ~signature:"fn prepare_legacy_session_security( uses_write_capabilities: bool, codex_home: &Path, cwd: &Path, capability_roots: impl IntoIterator<Item = PathBuf>, ) -> Result<LegacySessionSecurity>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "load_or_create_cap_sids"; step Fatal Pure_compute
      "let"; step Fatal Acl_security "root_capability_sids"; step Guarded
      Parse_validate "is_empty"; step Guarded Error_wording "bail"; step Fatal
      Read_io "get_current_token_for_restriction"; step Guarded Pure_compute
      "iter"; step Guarded Pure_compute "map"; step Guarded Parse_validate
      "as_ptr"; step Guarded Pure_compute "collect"; step Guarded Write_io
      "create_workspace_write_token_with_caps_from"; step Guarded
      Parse_validate "as_slice"; step Fatal Parse_validate "from_string"; step
      Fatal Read_io "create_readonly_token_with_cap"; step Guarded
      Pure_compute "new" ]
    ~literals:[ "workspace-write sandbox has no writable root capability SIDs" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:31 state

(* windows-sandbox-rs/src/spawn_prep.rs :: legacy_session_capability_roots (17 body lines) *)
let legacy_session_capability_roots state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/spawn_prep.rs" ~fn_name:"legacy_session_capability_roots"
    ~signature:"fn legacy_session_capability_roots( permissions: &ResolvedWindowsSandboxPermissions, current_dir: &Path, env_map: &HashMap<String, String>, codex_home: &Path, ) -> Vec<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "compute_allow_paths_for_permissions"; step Guarded
      Parse_validate "into_iter"; step Guarded Write_io
      "uses_write_capabilities_for_cwd"; step Guarded Write_io
      "effective_write_roots_for_permissions"; step Guarded Parse_validate
      "as_slice" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:17 state

(* windows-sandbox-rs/src/spawn_prep.rs :: root_capability_sids (13 body lines) *)
let root_capability_sids state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/spawn_prep.rs" ~fn_name:"root_capability_sids"
    ~signature:"fn root_capability_sids( codex_home: &Path, cwd: &Path, allow_paths: impl IntoIterator<Item = PathBuf>, ) -> Result<Vec<RootCapabilitySid>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "into_iter"; step Guarded Pure_compute
      "collect"; step Guarded Registry_io "sort_by_key"; step Guarded File_io
      "canonicalize_path"; step Guarded File_io "as_path"; step Guarded
      Pure_compute "dedup_by"; step Guarded Pure_compute "with_capacity"; step
      Guarded Pure_compute "len"; step Fatal Write_io
      "workspace_write_cap_sid_for_root"; step Fatal Parse_validate
      "from_string"; step Guarded Pure_compute "push" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:13 state

(* windows-sandbox-rs/src/spawn_prep.rs :: matching_root_capability (6 body lines) *)
let matching_root_capability state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/spawn_prep.rs" ~fn_name:"matching_root_capability"
    ~signature:"fn matching_root_capability<'a>( path: &Path, root_sids: &'a [RootCapabilitySid], ) -> Option<&'a RootCapabilitySid>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "iter"; step Guarded Firewall_wfp "filter";
      step Guarded Write_io "workspace_write_root_contains_path"; step Guarded
      Registry_io "max_by_key"; step Guarded Write_io
      "workspace_write_root_specificity" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:6 state

(* windows-sandbox-rs/src/spawn_prep.rs :: deny_root_capabilities_for_path (11 body lines) *)
let deny_root_capabilities_for_path state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/spawn_prep.rs" ~fn_name:"deny_root_capabilities_for_path"
    ~signature:"fn deny_root_capabilities_for_path<'a>( path: &Path, root_sids: &'a [RootCapabilitySid], ) -> Vec<&'a RootCapabilitySid>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "iter"; step Guarded Firewall_wfp "filter";
      step Guarded Write_io "workspace_write_root_overlaps_path"; step Guarded
      Parse_validate "is_empty"; step Guarded Pure_compute "collect" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:11 state

(* windows-sandbox-rs/src/spawn_prep.rs :: allow_null_device_for_workspace_write (16 body lines) *)
let allow_null_device_for_workspace_write state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/spawn_prep.rs" ~fn_name:"allow_null_device_for_workspace_write"
    ~signature:"fn allow_null_device_for_workspace_write(is_workspace_write: bool)"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Read_io "get_current_token_for_restriction"; step Guarded
      Read_io "get_logon_sid_bytes"; step Guarded Parse_validate "as_mut_ptr";
      step Guarded Acl_security "allow_null_device" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Early_return ]
    ~body_lines:16 state

(* windows-sandbox-rs/src/spawn_prep.rs :: apply_legacy_session_acl_rules (71 body lines) *)
let apply_legacy_session_acl_rules state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/spawn_prep.rs" ~fn_name:"apply_legacy_session_acl_rules"
    ~signature:"fn apply_legacy_session_acl_rules( permissions: &ResolvedWindowsSandboxPermissions, codex_home: &Path, current_dir: &Path, env_map: &HashMap<String, String>, additional_deny_read_paths: &[PathBuf], additional_deny_write_paths: &[PathBuf], acl_sids: LegacyAclSids<'_>, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "compute_allow_paths_for_permissions"; step Fatal
      Pure_compute "exists"; step Fatal Write_io "create_dir_all"; step Fatal
      Error_wording "with_context"; step Fatal Pure_compute "display"; step
      Guarded Pure_compute "insert"; step Guarded Pure_compute "clone"; step
      Guarded Write_io "add_allow_ace"; step Guarded Parse_validate "as_ptr";
      step Guarded Acl_security "matching_root_capability"; step Guarded
      Write_io "ensure_allow_write_aces"; step Guarded File_io
      "deny_root_capabilities_for_path"; step Guarded Write_io
      "add_deny_write_ace"; step Guarded Parse_validate "is_empty"; step
      Guarded Error_wording "bail"; step Fatal Read_io
      "sync_persistent_deny_read_acls"; step Guarded Acl_security
      "allow_null_device"; step Guarded File_io "canonicalize_path"; step
      Guarded Parse_validate "is_command_cwd_root"; step Guarded Write_io
      "protect_workspace_codex_dir"; step Guarded Write_io
      "protect_workspace_agents_dir" ]
    ~literals:[ "create deny-write path {}"; "readonly capability SID string missing" ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:71 state

(* windows-sandbox-rs/src/wfp_setup.rs :: panic_payload_to_string (9 body lines) *)
let panic_payload_to_string state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp_setup.rs" ~fn_name:"panic_payload_to_string"
    ~signature:"fn panic_payload_to_string(panic_payload: Box<dyn std::any::Any + Send>) -> String"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_string" ]
    ~literals:[ "unknown panic payload" ]
    ~constants:[]
    ~control:[ Branch_match ]
    ~body_lines:9 state

(* windows-sandbox-rs/src/wfp_setup.rs :: build_wfp_metrics_provider (16 body lines) *)
let build_wfp_metrics_provider state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp_setup.rs" ~fn_name:"build_wfp_metrics_provider"
    ~signature:"fn build_wfp_metrics_provider( otel: Option<&StatsigMetricsSettings>, ) -> Result<Option<OtelProvider>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "env"; step Guarded Audit_log "metrics"; step
      Guarded Pure_compute "map_err"; step Guarded Pure_compute "anyhow" ]
    ~literals:[ "CARGO_PKG_VERSION"; "failed to initialize WFP setup metrics provider: {err}" ]
    ~constants:[]
    ~control:[ Early_return ]
    ~body_lines:16 state

(* windows-sandbox-rs/src/wfp_setup.rs :: emit_wfp_setup_metric (31 body lines) *)
let emit_wfp_setup_metric state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp_setup.rs" ~fn_name:"emit_wfp_setup_metric"
    ~signature:"fn emit_wfp_setup_metric( otel: Option<&StatsigMetricsSettings>, metric: &WfpSetupMetric, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Firewall_wfp "build_wfp_metrics_provider"; step Guarded
      Audit_log "metrics"; step Guarded Audit_log
      "sanitize_setup_metric_tag_value"; step Guarded Pure_compute
      "to_string"; step Fatal Pure_compute "counter"; step Fatal
      Parse_validate "as_str"; step Guarded Parse_validate "as_deref"; step
      Guarded Pure_compute "map"; step Guarded Pure_compute "push"; step
      Guarded Pure_compute "shutdown" ]
    ~literals:[ "target_account"; "installed_filter_count"; "message" ]
    ~constants:[ "1" ]
    ~control:[ Branch_match; Try_propagate; Early_return ]
    ~body_lines:31 state

(* windows-sandbox-rs/src/wfp_setup.rs :: emit_wfp_setup_metric_safely (17 body lines) *)
let emit_wfp_setup_metric_safely state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp_setup.rs" ~fn_name:"emit_wfp_setup_metric_safely"
    ~signature:"fn emit_wfp_setup_metric_safely<F>( otel: Option<&StatsigMetricsSettings>, offline_username: &str, metric: &WfpSetupMetric, log: &mut F, ) where F: FnMut(&str),"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "catch_unwind"; step Guarded Write_io
      "emit_wfp_setup_metric"; step Guarded Audit_log "log"; step Guarded
      Read_io "panic_payload_to_string" ]
    ~literals:[ "failed to emit WFP setup metric for {offline_username}: {err}"; "WFP setup metric emission panicked for {offline_username}: {error}" ]
    ~constants:[]
    ~control:[ Branch_match; Loop_repeat ]
    ~body_lines:17 state

(* windows-sandbox-rs/src/wfp_setup.rs :: install_wfp_filters (45 body lines) *)
let install_wfp_filters state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp_setup.rs" ~fn_name:"install_wfp_filters"
    ~signature:"fn install_wfp_filters<F>( offline_username: &str, blocked_tcp: Option<&[(u16, u16)]>, otel: Option<&StatsigMetricsSettings>, mut log: F, ) -> Result<()> where F: FnMut(&str),"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "catch_unwind"; step Guarded Write_io
      "install_wfp_filters_for_account"; step Guarded Audit_log "log"; step
      Guarded Pure_compute "to_string"; step Guarded Read_io
      "panic_payload_to_string"; step Guarded Write_io
      "emit_wfp_setup_metric_safely"; step Guarded Pure_compute "anyhow" ]
    ~literals:[ "WFP setup succeeded for {offline_username} with {installed_filter_count} installed filters"; "WFP setup failed for {offline_username}: {error}"; "WFP setup panicked for {offline_username}: {error}"; "panic: {error}" ]
    ~constants:[ "0" ]
    ~control:[ Branch_match; Loop_repeat ]
    ~body_lines:45 state

(* windows-sandbox-rs/src/setup_provisioning/firewall.rs :: ensure_offline_proxy_allowlist (87 body lines) *)
let ensure_offline_proxy_allowlist state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup_provisioning/firewall.rs" ~fn_name:"ensure_offline_proxy_allowlist"
    ~signature:"fn ensure_offline_proxy_allowlist( offline_sid: &str, blocked_tcp: Option<&[(u16, u16)]>, log: &mut dyn Write, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "initialize"; step Fatal Pure_compute "map_err";
      step Fatal Pure_compute "new"; step Fatal Write_io
      "ensure_local_policy_rules_take_effect"; step Fatal Write_io
      "remove_rule_if_present"; step Guarded Write_io "ensure_block_rule";
      step Guarded Pure_compute "blocked_loopback_tcp_remote_ports" ]
    ~literals:[ "O:LSD:(A;;CC;;;{offline_sid})"; "CoCreateInstance NetFwPolicy2 failed: {err:?}"; "INetFwPolicy2::Rules failed: {err:?}" ]
    ~constants:[ "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:87 state

(* windows-sandbox-rs/src/setup_provisioning/firewall.rs :: ensure_offline_network_blocks (55 body lines) *)
let ensure_offline_network_blocks state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup_provisioning/firewall.rs" ~fn_name:"ensure_offline_network_blocks"
    ~signature:"fn ensure_offline_network_blocks(offline_sid: &str, log: &mut dyn Write) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "initialize"; step Fatal Pure_compute "map_err";
      step Fatal Pure_compute "new"; step Fatal Write_io
      "ensure_local_policy_rules_take_effect"; step Guarded Write_io
      "ensure_block_rule" ]
    ~literals:[ "O:LSD:(A;;CC;;;{offline_sid})"; "CoCreateInstance NetFwPolicy2 failed: {err:?}"; "INetFwPolicy2::Rules failed: {err:?}" ]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:55 state

(* windows-sandbox-rs/src/setup_provisioning/firewall.rs :: remove_rule_if_present (13 body lines) *)
let remove_rule_if_present state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup_provisioning/firewall.rs" ~fn_name:"remove_rule_if_present"
    ~signature:"fn remove_rule_if_present( rules: &INetFwRules, internal_name: &str, log: &mut dyn Write, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "from"; step Fatal Parse_validate "is_ok";
      step Fatal Pure_compute "map_err"; step Fatal Pure_compute "new"; step
      Fatal Audit_log "log_line" ]
    ~literals:[ "Rules::Remove failed for {internal_name}: {err:?}"; "firewall rule removed name={internal_name}" ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:13 state

(* windows-sandbox-rs/src/setup_provisioning/firewall.rs :: ensure_local_policy_rules_take_effect (10 body lines) *)
let ensure_local_policy_rules_take_effect state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup_provisioning/firewall.rs" ~fn_name:"ensure_local_policy_rules_take_effect"
    ~signature:"fn ensure_local_policy_rules_take_effect(policy: &INetFwPolicy2) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "default"; step Guarded Pure_compute "vtable";
      step Guarded Parse_validate "as_raw"; step Guarded Parse_validate
      "validate_local_policy_modify_result" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:10 state

(* windows-sandbox-rs/src/setup_provisioning/firewall.rs :: validate_local_policy_modify_result (31 body lines) *)
let validate_local_policy_modify_result state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup_provisioning/firewall.rs" ~fn_name:"validate_local_policy_modify_result"
    ~signature:"fn validate_local_policy_modify_result( result: windows::core::HRESULT, modify_state: NET_FW_MODIFY_STATE, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Parse_validate "is_err"; step Fatal Pure_compute "new" ]
    ~literals:[ "INetFwPolicy2::LocalPolicyModifyState failed: {result:?}"; "local firewall policy modifications do not apply to every current profile: LocalPolicyModifyState result={result:?}"; "local firewall policy modifications will not take effect: LocalPolicyModifyState={modify_state:?}" ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:31 state

(* windows-sandbox-rs/src/setup_provisioning/firewall.rs :: ensure_block_rule (52 body lines) *)
let ensure_block_rule state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup_provisioning/firewall.rs" ~fn_name:"ensure_block_rule"
    ~signature:"fn ensure_block_rule( rules: &INetFwRules, spec: &BlockRuleSpec<'_>, log: &mut dyn Write, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "from"; step Fatal Pure_compute "cast"; step
      Fatal Pure_compute "map_err"; step Fatal Pure_compute "new"; step Fatal
      Pure_compute "configure_rule"; step Guarded Pure_compute "unwrap_or";
      step Fatal Audit_log "log_line" ]
    ~literals:[ "cast existing firewall rule to INetFwRule3 failed: {err:?}"; "CoCreateInstance NetFwRule failed: {err:?}"; "SetName failed: {err:?}"; "Rules::Add failed: {err:?}"; "*"; "firewall rule configured name={} protocol={} RemoteAddresses={remote_addresses_log} RemotePorts={remote_ports_log} LocalUserAuthorizedList={}" ]
    ~constants:[]
    ~control:[ Branch_match; Try_propagate ]
    ~body_lines:52 state

(* windows-sandbox-rs/src/setup_provisioning/firewall.rs :: configure_rule (62 body lines) *)
let configure_rule state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup_provisioning/firewall.rs" ~fn_name:"configure_rule"
    ~signature:"fn configure_rule(rule: &INetFwRule3, spec: &BlockRuleSpec<'_>) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "from"; step Fatal Pure_compute "map_err"; step
      Fatal Pure_compute "new"; step Fatal Pure_compute
      "configure_rule_network_scope"; step Guarded Pure_compute "to_string";
      step Guarded Parse_validate "contains" ]
    ~literals:[ "SetDescription failed: {err:?}"; "SetDirection failed: {err:?}"; "SetAction failed: {err:?}"; "SetEnabled failed: {err:?}"; "SetProfiles failed: {err:?}"; "SetLocalUserAuthorizedList failed: {err:?}"; "LocalUserAuthorizedList (read-back) failed: {err:?}"; "offline firewall rule user scope mismatch: expected SID {}, got {actual_str}" ]
    ~constants:[ "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:62 state

(* windows-sandbox-rs/src/setup_provisioning/firewall.rs :: configure_rule_network_scope (29 body lines) *)
let configure_rule_network_scope state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/setup_provisioning/firewall.rs" ~fn_name:"configure_rule_network_scope"
    ~signature:"fn configure_rule_network_scope(rule: &INetFwRule3, spec: &BlockRuleSpec<'_>) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "map_err"; step Fatal Pure_compute "new"; step
      Guarded Pure_compute "unwrap_or"; step Fatal Pure_compute "from" ]
    ~literals:[ "SetProtocol failed: {err:?}"; "*"; "SetRemoteAddresses failed: {err:?}"; "SetRemotePorts failed: {err:?}" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:29 state

let group_count = 61
let all_plans state =
  [ load_from state ; save_to state ; configure_command state ; wait_for_process state ; run_windows_sandbox_capture_with_filesystem_overrides state ; run_windows_sandbox_legacy_preflight state ; local_directory_nt_path state ; is_disk_volume state ; create_directory_guard state ; open_no_reparse state ; as_mut_ptr state ; ensure_inheritable_stdio state ; from_environment state ; from_proxy_environment state ; refresh_registered_core_via_service state ; start_windows_sandbox_service_for_setup state ; send_service_request state ; service_exchange_error state ; exchange_request state ; pipe_server_process_id state ; query_service_status state ; open_service state ; read_provisioning_frame state ; try_from_permission_profile_for_workspace_roots state ; is_legacy state ; runtime_mut state ; current_setup_user state ; load_installation state ; remove_installation state ; save_installation state ; flush_installation state ; record_stopped state ; from_error state ; into_error state ; run_setup_refresh_with_extra_read_roots state ; run_setup_refresh_inner state ; run_setup_refresh_payload state ; from_permissions state ; find_setup_exe_for_current_exe state ; from_report state ; prepare_legacy_spawn_context state ; prepare_legacy_session_security state ; legacy_session_capability_roots state ; root_capability_sids state ; matching_root_capability state ; deny_root_capabilities_for_path state ; allow_null_device_for_workspace_write state ; apply_legacy_session_acl_rules state ; panic_payload_to_string state ; build_wfp_metrics_provider state ; emit_wfp_setup_metric state ; emit_wfp_setup_metric_safely state ; install_wfp_filters state ; ensure_offline_proxy_allowlist state ; ensure_offline_network_blocks state ; remove_rule_if_present state ; ensure_local_policy_rules_take_effect state ; validate_local_policy_modify_result state ; ensure_block_rule state ; configure_rule state ; configure_rule_network_scope state ]

let group_complete state =
  group_is_complete group_count (all_plans state)
