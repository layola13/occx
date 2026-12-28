(* Windows ACL/app-package/deny-read/desktop/DPAPI/framed-io/helper-materialization/hide-users platform bodies. Win32 execution not verified on this Linux host.
   Semantic 1:1 state/plan transcription of each upstream
   body (signature, ordered effect calls, fatal-vs-guarded
   failure mode, literals, constants, control shape) via
   Codex_live_platform_plan; completeness before correctness,
   platform/live execution honestly labelled unverified. *)

open Codex_live_platform_plan

(* windows-sandbox-rs/src/acl.rs :: fetch_dacl_from_handle (22 body lines) *)
let fetch_dacl_from_handle state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/acl.rs" ~fn_name:"fetch_dacl_from_handle"
    ~signature:"fn fetch_dacl_from_handle( handle: &impl AsRawHandle, path: &Path, ) -> Result<(*mut ACL, *mut c_void)>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "null_mut"; step Guarded Accept_serve
      "as_raw_handle"; step Guarded Pure_compute "anyhow"; step Guarded
      Pure_compute "display" ]
    ~literals:[ "GetSecurityInfo failed for {}: {}" ]
    ~constants:[ "1" ]
    ~control:[ Loop_repeat; Early_return ]
    ~body_lines:22 state

(* windows-sandbox-rs/src/acl.rs :: path_has_standard_user_mutation_allow_with_scope (31 body lines) *)
let path_has_standard_user_mutation_allow_with_scope state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/acl.rs" ~fn_name:"path_has_standard_user_mutation_allow_with_scope"
    ~signature:"fn path_has_standard_user_mutation_allow_with_scope(path: &Path, scope: AceScope) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Acl_security "resolve_sid"; step Guarded Parse_validate
      "as_mut_ptr"; step Guarded Pure_compute "cast"; step Fatal Pure_compute
      "let"; step Fatal Accept_serve "fetch_dacl_handle"; step Guarded
      Parse_validate "is_null"; step Guarded Pure_compute "anyhow"; step
      Guarded Pure_compute "display"; step Guarded Acl_security
      "dacl_mask_allows_with_scope" ]
    ~literals:[ "Users"; "Authenticated Users"; "Everyone"; "invalid DACL for {}" ]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:31 state

(* windows-sandbox-rs/src/acl.rs :: path_mask_allows_with_scope (10 body lines) *)
let path_mask_allows_with_scope state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/acl.rs" ~fn_name:"path_mask_allows_with_scope"
    ~signature:"fn path_mask_allows_with_scope( path: &Path, psids: &[*mut c_void], desired_mask: u32, require_all_bits: bool, scope: AceScope, ) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "let"; step Fatal Accept_serve
      "fetch_dacl_handle"; step Guarded Acl_security
      "dacl_mask_allows_with_scope"; step Guarded Parse_validate "is_null" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:10 state

(* windows-sandbox-rs/src/acl.rs :: set_listing (30 body lines) *)
let set_listing state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/acl.rs" ~fn_name:"set_listing"
    ~signature:"fn set_listing(&self, sid: *mut c_void, list: bool) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "let"; step Fatal Accept_serve
      "fetch_dacl_from_handle"; step Guarded Pure_compute "new"; step Guarded
      Accept_serve "ensure_handle_is_not_filesystem_root"; step Guarded
      Parse_validate "is_ok"; step Guarded Acl_security "dacl_has_deny_mask";
      step Guarded Parse_validate "as_ref"; step Guarded Pure_compute
      "map_or"; step Guarded Pure_compute "null_mut"; step Guarded Write_io
      "ensure"; step Guarded Pure_compute "into"; step Guarded Pure_compute
      "cast"; step Fatal Accept_serve "set_handle_dacl" ]
    ~literals:[ "read profile ACE" ]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:30 state

(* windows-sandbox-rs/src/acl.rs :: set_handle_dacl (13 body lines) *)
let set_handle_dacl state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/acl.rs" ~fn_name:"set_handle_dacl"
    ~signature:"fn set_handle_dacl(handle: &File, kind: SE_OBJECT_TYPE, acl: *mut ACL) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Accept_serve "as_raw_handle"; step Guarded Pure_compute
      "null_mut"; step Guarded Write_io "ensure" ]
    ~literals:[ "SetSecurityInfo failed: {code}" ]
    ~constants:[]
    ~control:[]
    ~body_lines:13 state

(* windows-sandbox-rs/src/acl.rs :: ensure_allow_mask_aces_with_inheritance_impl (131 body lines) *)
let ensure_allow_mask_aces_with_inheritance_impl state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/acl.rs" ~fn_name:"ensure_allow_mask_aces_with_inheritance_impl"
    ~signature:"fn ensure_allow_mask_aces_with_inheritance_impl( path: &Path, sids: &[*mut c_void], allow_mask: u32, disallow_mask: u32, access_mode: ACCESS_MODE, inheritance: u32, profile: Option<&File>, ) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Parse_validate "is_none"; step Fatal Pure_compute "metadata";
      step Fatal Error_wording "with_context"; step Fatal Pure_compute
      "display"; step Fatal File_io "is_dir"; step Fatal Pure_compute "new";
      step Fatal Pure_compute "access_mode"; step Fatal Pure_compute
      "share_mode"; step Fatal Pure_compute "custom_flags"; step Fatal File_io
      "open"; step Fatal Error_wording "context"; step Fatal Pure_compute
      "update"; step Guarded Pure_compute "or"; step Guarded Parse_validate
      "as_ref"; step Guarded Pure_compute "let"; step Guarded Pure_compute
      "null_mut"; step Guarded Accept_serve "as_raw_handle"; step Guarded
      Parse_validate "is_null"; step Guarded Pure_compute "anyhow"; step Fatal
      Accept_serve "fetch_dacl_handle"; step Guarded Acl_security
      "dacl_has_deny_mask"; step Guarded Acl_security
      "dacl_allow_mask_needs_refresh"; step Guarded Pure_compute "push"; step
      Guarded Parse_validate "is_empty"; step Guarded Pure_compute "len"; step
      Guarded Parse_validate "as_ptr"; step Guarded Pure_compute "map_or";
      step Fatal Accept_serve "set_handle_dacl" ]
    ~literals:[ "inspect ACL target {}"; "open ACL target for root-only update (MAXIMUM_ALLOWED)"; "read ACL for root-only update on {}: {code}"; "SetEntriesInAclW failed: {code2}"; "open ACL target for update (READ_CONTROL | WRITE_DAC)" ]
    ~constants:[ "0"; "1" ]
    ~control:[ Branch_match; Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:131 state

(* windows-sandbox-rs/src/acl.rs :: grant_read_execute_aces (11 body lines) *)
let grant_read_execute_aces state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/acl.rs" ~fn_name:"grant_read_execute_aces"
    ~signature:"fn grant_read_execute_aces( path: &Path, sids: &[*mut c_void], inheritance: u32, ) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Write_io "ensure_allow_mask_aces_with_inheritance_impl" ]
    ~literals:[]
    ~constants:[ "0" ]
    ~control:[]
    ~body_lines:11 state

(* windows-sandbox-rs/src/app_package.rs :: requested_value (3 body lines) *)
let requested_value state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"requested_value"
    ~signature:"fn requested_value(value: Option<&OsStr>) -> bool"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "new" ]
    ~literals:[ "1" ]
    ~constants:[ "1" ]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/app_package.rs :: current_package_full_name (3 body lines) *)
let current_package_full_name state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"current_package_full_name"
    ~signature:"fn current_package_full_name() -> Result<Option<String>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Token_security "process_package_name" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/app_package.rs :: process_package_name (6 body lines) *)
let process_package_name state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"process_package_name"
    ~signature:"fn process_package_name(process: HANDLE) -> Result<Option<String>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Read_io "query_package_name" ]
    ~literals:[]
    ~constants:[ "32768" ]
    ~control:[]
    ~body_lines:6 state

(* windows-sandbox-rs/src/app_package.rs :: query_package_name (22 body lines) *)
let query_package_name state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"query_package_name"
    ~signature:"fn query_package_name( mut query: impl FnMut(*mut u32, *mut u16) -> u32, max_length: u32, ) -> Result<Option<String>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Read_io "query"; step Guarded Pure_compute "null_mut"; step
      Guarded Write_io "ensure"; step Guarded Parse_validate "as_mut_ptr";
      step Guarded Pure_compute "len"; step Fatal Pure_compute "strip_suffix";
      step Fatal Error_wording "context"; step Guarded Parse_validate
      "contains"; step Fatal Parse_validate "from_utf16" ]
    ~literals:[ "package name query failed: {status}"; "package name read failed: {status}"; "unterminated package name"; "invalid package name" ]
    ~constants:[ "0"; "1" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:22 state

(* windows-sandbox-rs/src/app_package.rs :: current_process_has_package_identity (8 body lines) *)
let current_process_has_package_identity state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"current_process_has_package_identity"
    ~signature:"fn current_process_has_package_identity() -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "current_package_full_name"; step Guarded
      Parse_validate "is_some"; step Guarded Write_io "ensure"; step Guarded
      Pipe_ipc "registered_core_requested" ]
    ~literals:[ "registered Core process has no package identity" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:8 state

(* windows-sandbox-rs/src/app_package.rs :: staged_package_root (17 body lines) *)
let staged_package_root state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"staged_package_root"
    ~signature:"fn staged_package_root(name: &[u16]) -> Result<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "len"; step Guarded Parse_validate "as_ptr";
      step Guarded Parse_validate "as_mut_ptr"; step Guarded Write_io
      "ensure"; step Guarded Pure_compute "last"; step Guarded Parse_validate
      "contains"; step Guarded Pure_compute "canonicalize"; step Guarded
      Parse_validate "from_wide"; step Guarded Error_wording "context" ]
    ~literals:[ "registered Core staged package query failed: {status}"; "invalid registered Core staged package path"; "resolve OS-staged package root" ]
    ~constants:[ "32768"; "0"; "1" ]
    ~control:[]
    ~body_lines:17 state

(* windows-sandbox-rs/src/app_package.rs :: verify_registered_core_runner (33 body lines) *)
let verify_registered_core_runner state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"verify_registered_core_runner"
    ~signature:"fn verify_registered_core_runner(process: HANDLE, expected_runner: &Path) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Token_security "process_package_name"; step Fatal
      Error_wording "context"; step Fatal Token_security
      "staged_package_root"; step Fatal Pure_compute "to_wide"; step Fatal
      Pure_compute "canonicalize"; step Guarded Write_io "ensure"; step
      Guarded Parse_validate "as_os_str"; step Guarded Pure_compute
      "eq_ignore_ascii_case"; step Guarded Wait_process "join"; step Guarded
      Pure_compute "len"; step Guarded Parse_validate "as_mut_ptr"; step
      Guarded Error_wording "last_os_error"; step Fatal Parse_validate
      "from_wide" ]
    ~literals:[ "registered Core runner has no package identity"; "resolve registered Core runner"; "app"; "resources"; "codex-command-runner.exe"; "registered alias selected a different package identity"; "inspect registered Core runner image"; "invalid registered Core image length"; "registered alias selected a different runner image" ]
    ~constants:[ "32768"; "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:33 state

(* windows-sandbox-rs/src/app_package.rs :: registered_setup_is_ready (13 body lines) *)
let registered_setup_is_ready state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"registered_setup_is_ready"
    ~signature:"fn registered_setup_is_ready(codex_home: &Path) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Token_security "local_user_flags"; step Guarded
      Parse_validate "is_none_or"; step Guarded Parse_validate
      "check_registration" ]
    ~literals:[]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:13 state

(* windows-sandbox-rs/src/app_package.rs :: registered_core_needs_refresh (3 body lines) *)
let registered_core_needs_refresh state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"registered_core_needs_refresh"
    ~signature:"fn registered_core_needs_refresh(codex_home: &Path) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "check_registration" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/app_package.rs :: check_registration (9 body lines) *)
let check_registration state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"check_registration"
    ~signature:"fn check_registration(home: &Path, check: fn(&RuntimeRegistration, &str) -> bool) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "current_package_full_name"; step Fatal Read_io
      "load_installation"; step Fatal Pure_compute "canonicalize"; step Fatal
      Parse_validate "check"; step Fatal Pure_compute "runtime" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:9 state

(* windows-sandbox-rs/src/app_package.rs :: registered_runner_alias (38 body lines) *)
let registered_runner_alias state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"registered_runner_alias"
    ~signature:"fn registered_runner_alias( codex_home: &Path, sandbox_username: &str, ) -> anyhow::Result<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "eq_ignore_ascii_case"; step Guarded
      Error_wording "bail"; step Fatal Read_io "load_installation"; step Fatal
      Error_wording "context"; step Fatal Read_io "current_package_full_name";
      step Fatal Acl_security "resolve_sid"; step Fatal Read_io
      "current_setup_user"; step Fatal Acl_security "string_from_sid_bytes";
      step Fatal Pure_compute "map_err"; step Fatal Pure_compute
      "authorize_runner_receipt"; step Fatal Pure_compute "canonicalize"; step
      Fatal Pure_compute "runtime"; step Guarded Pure_compute "iter"; step
      Guarded Pure_compute "find"; step Fatal Write_io "ensure"; step Guarded
      Parse_validate "as_ref"; step Guarded Parse_validate "is_absolute"; step
      Guarded File_io "file_name"; step Guarded Pure_compute "new"; step
      Guarded Pure_compute "clone" ]
    ~literals:[ "app runtime registration requires a managed sandbox account"; "registered Core setup has not completed"; "registered Core launch requires an installed app"; "managed account registration is not ready; retry setup"; "managed runtime account changed; retry setup"; "registered Core alias is not ready; retry setup"; "registered Core setup contains an invalid alias" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:38 state

(* windows-sandbox-rs/src/app_package.rs :: authorize_runner_receipt (20 body lines) *)
let authorize_runner_receipt state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/app_package.rs" ~fn_name:"authorize_runner_receipt"
    ~signature:"fn authorize_runner_receipt( record: &crate::installation_record::InstallationRecord, owner: &str, codex_home: &Path, package: &str, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Write_io "ensure"; step Fatal Pure_compute "runtime"; step
      Guarded Parse_validate "is_none"; step Guarded Read_io
      "ready_for_package" ]
    ~literals:[ "registered Core setup belongs to another owner"; "registered Core setup belongs to another Codex home"; "registered Core setup is being removed"; "registered Core setup is not complete for the installed app; retry sandbox setup" ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:20 state

(* windows-sandbox-rs/src/deny_read_acl.rs :: apply_deny_read_acls (30 body lines) *)
let apply_deny_read_acls state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/deny_read_acl.rs" ~fn_name:"apply_deny_read_acls"
    ~signature:"fn apply_deny_read_acls(paths: &[PathBuf], psid: *mut c_void) -> Result<Vec<PathBuf>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "plan_deny_read_acl_paths"; step Guarded Pure_compute
      "new"; step Fatal Pure_compute "exists"; step Fatal Write_io
      "create_dir_all"; step Fatal Error_wording "with_context"; step Fatal
      Pure_compute "display"; step Guarded Read_io "add_deny_read_ace"; step
      Guarded Write_io "revoke_ace"; step Guarded Pure_compute "push"; step
      Guarded Pure_compute "clone"; step Guarded File_io "push_planned_path" ]
    ~literals:[ "create deny-read path {}"; "apply deny-read ACE to {}" ]
    ~constants:[]
    ~control:[ Branch_match; Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:30 state

(* windows-sandbox-rs/src/deny_read_state.rs :: sync_persistent_deny_read_acls (32 body lines) *)
let sync_persistent_deny_read_acls state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/deny_read_state.rs" ~fn_name:"sync_persistent_deny_read_acls"
    ~signature:"fn sync_persistent_deny_read_acls( codex_home: &Path, principal_sid: &str, desired_paths: &[PathBuf], psid: *mut c_void, ) -> Result<Vec<PathBuf>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "sandbox_dir"; step Guarded Wait_process "join";
      step Fatal Read_io "load_state"; step Guarded Pure_compute "get"; step
      Guarded Pure_compute "cloned"; step Guarded Pure_compute
      "unwrap_or_default"; step Fatal Read_io "apply_deny_read_acls"; step
      Guarded Pure_compute "iter"; step Guarded Pure_compute "map"; step
      Guarded File_io "lexical_path_key"; step Guarded Parse_validate
      "contains"; step Guarded Write_io "revoke_ace"; step Guarded
      Parse_validate "is_empty"; step Guarded Write_io "remove"; step Guarded
      Pure_compute "insert"; step Guarded Pure_compute "to_string"; step
      Guarded Pure_compute "clone"; step Fatal Write_io "store_state" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:32 state

(* windows-sandbox-rs/src/deny_read_state.rs :: store_state (33 body lines) *)
let store_state state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/deny_read_state.rs" ~fn_name:"store_state"
    ~signature:"fn store_state(path: &Path, state: &PersistentDenyReadAclState) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "to_vec_pretty"; step Fatal Error_wording
      "context"; step Guarded Pure_compute "now"; step Guarded Parse_validate
      "from_secs"; step Guarded Pure_compute "new"; step Guarded Write_io
      "create"; step Guarded Pure_compute "truncate"; step Guarded
      Pure_compute "share_mode"; step Guarded Pure_compute "custom_flags";
      step Guarded File_io "open"; step Guarded Error_wording "raw_os_error";
      step Guarded Pure_compute "sleep"; step Guarded Parse_validate
      "from_millis"; step Guarded Pure_compute "into"; step Fatal File_io
      "validate_state_file"; step Fatal Write_io "write_all"; step Fatal
      Write_io "set_len"; step Fatal Pure_compute "len"; step Guarded
      Error_wording "with_context"; step Guarded Pure_compute "display" ]
    ~literals:[ "serialize deny-read ACL state"; "write deny-read ACL state {}" ]
    ~constants:[ "2"; "25" ]
    ~control:[ Branch_match; Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:33 state

(* windows-sandbox-rs/src/deny_read_state.rs :: validate_state_file (14 body lines) *)
let validate_state_file state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/deny_read_state.rs" ~fn_name:"validate_state_file"
    ~signature:"fn validate_state_file(file: &File) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Accept_serve "as_raw_handle"; step Guarded Error_wording
      "last_os_error"; step Guarded Pure_compute "into"; step Guarded Write_io
      "ensure" ]
    ~literals:[ "state file is a reparse point"; "state file has multiple links" ]
    ~constants:[ "0"; "1" ]
    ~control:[ Early_return ]
    ~body_lines:14 state

(* windows-sandbox-rs/src/desktop.rs :: shared_legacy_name (36 body lines) *)
let shared_legacy_name state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/desktop.rs" ~fn_name:"shared_legacy_name"
    ~signature:"fn shared_legacy_name( permissions: &ResolvedWindowsSandboxPermissions, cwd: &Path, env: &HashMap<String, String>, security: &LegacySessionSecurity, additional_deny_write_paths: &[PathBuf], logs_base_dir: Option<&Path>, ) -> Result<String>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "get_user_sid_bytes"; step Fatal Acl_security
      "string_from_sid_bytes"; step Fatal Pure_compute "map_err"; step Guarded
      File_io "compute_allow_paths_for_permissions"; step Fatal Parse_validate
      "is_none"; step Fatal Pure_compute "iter"; step Fatal Pure_compute
      "chain"; step Fatal Pure_compute "map"; step Fatal Acl_security
      "sid_bytes_from_string"; step Guarded Pure_compute "network_policy";
      step Guarded Parse_validate "is_enabled"; step Guarded Parse_validate
      "into_iter"; step Guarded Pure_compute "collect"; step Guarded
      Pure_compute "new"; step Guarded Pure_compute "cloned"; step Guarded
      File_io "canonicalize_path"; step Fatal Read_io "get_or_init"; step
      Fatal Pure_compute "lock"; step Fatal Pure_compute "anyhow"; step Fatal
      Pure_compute "entry"; step Fatal Parse_validate "into_mut"; step Fatal
      Pure_compute "insert"; step Fatal Write_io "create"; step Guarded
      Pure_compute "clone" ]
    ~literals:[ "shared private desktop cache was poisoned" ]
    ~constants:[]
    ~control:[ Branch_match; Try_propagate ]
    ~body_lines:36 state

(* windows-sandbox-rs/src/desktop.rs :: from_private_desktop (12 body lines) *)
let from_private_desktop state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/desktop.rs" ~fn_name:"from_private_desktop"
    ~signature:"fn from_private_desktop(desktop: PrivateDesktop) -> Result<Self>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "current_window_station_name"; step Guarded
      Pure_compute "push"; step Guarded Pure_compute "extend"; step Guarded
      Pure_compute "encode_utf16" ]
    ~literals:[]
    ~constants:[ "0" ]
    ~control:[ Try_propagate ]
    ~body_lines:12 state

(* windows-sandbox-rs/src/desktop.rs :: startup_info_desktop (3 body lines) *)
let startup_info_desktop state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/desktop.rs" ~fn_name:"startup_info_desktop"
    ~signature:"fn startup_info_desktop(&self) -> *mut u16"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "as_ptr" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/desktop.rs :: current_window_station_name (3 body lines) *)
let current_window_station_name state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/desktop.rs" ~fn_name:"current_window_station_name"
    ~signature:"fn current_window_station_name() -> Result<Vec<u16>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Token_security "user_object_name"; step Guarded
      Error_wording "context" ]
    ~literals:[ "get window station name" ]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/desktop.rs :: user_object_name (31 body lines) *)
let user_object_name state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/desktop.rs" ~fn_name:"user_object_name"
    ~signature:"fn user_object_name(handle: HANDLE) -> Result<Vec<u16>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_null"; step Guarded Error_wording
      "last_os_error"; step Guarded Pure_compute "into"; step Guarded
      Pure_compute "null_mut"; step Guarded Error_wording "context"; step
      Guarded Pure_compute "div_ceil"; step Guarded Parse_validate
      "as_mut_ptr"; step Guarded Pure_compute "cast"; step Guarded Write_io
      "ensure"; step Guarded Pure_compute "pop"; step Guarded Parse_validate
      "is_empty" ]
    ~literals:[ "query user object name size"; "read user object name"; "invalid user object name" ]
    ~constants:[ "16"; "0" ]
    ~control:[ Early_return ]
    ~body_lines:31 state

(* windows-sandbox-rs/src/desktop.rs :: shared_private_desktop_for_user (83 body lines) *)
let shared_private_desktop_for_user state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/desktop.rs" ~fn_name:"shared_private_desktop_for_user"
    ~signature:"fn shared_private_desktop_for_user( sandbox_username: &str, policy: &DesktopPolicy, logs_base_dir: Option<&Path>, ) -> Result<String>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Acl_security "string_from_sid_bytes"; step Fatal Acl_security
      "resolve_sid"; step Fatal Pure_compute "map_err"; step Fatal Read_io
      "get_or_init"; step Fatal Pure_compute "new"; step Fatal Pure_compute
      "lock"; step Fatal Pure_compute "anyhow"; step Fatal Write_io
      "ensure_ssh_runner_access"; step Guarded Pure_compute "clone"; step
      Guarded Pure_compute "get"; step Fatal Read_io
      "get_current_token_for_restriction"; step Guarded Read_io
      "get_user_sid_bytes"; step Guarded Pure_compute "to_wide"; step Guarded
      Pure_compute "null_mut"; step Guarded Parse_validate "as_ptr"; step
      Guarded Error_wording "bail"; step Guarded Parse_validate
      "from_entropy"; step Guarded Pure_compute "null"; step Guarded
      Parse_validate "is_null"; step Guarded Audit_log "debug_log"; step
      Guarded Pure_compute "insert" ]
    ~literals:[ "shared private desktop cache was poisoned"; "D:P(A;;0x{DESKTOP_ALL_ACCESS:x};;;{owner_user_sid})(A;;0x{DESKTOP_PARTICIPANT_ACCESS:x};;;{sandbox_sid})"; "ConvertStringSecurityDescriptorToSecurityDescriptorW failed: {}"; "{PRIVATE_DESKTOP_PREFIX}{:032x}"; "CreateDesktopW failed for shared private desktop: {error}" ]
    ~constants:[ "1"; "0" ]
    ~control:[ Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:83 state

(* windows-sandbox-rs/src/desktop.rs :: current_logon_sid (8 body lines) *)
let current_logon_sid state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/desktop.rs" ~fn_name:"current_logon_sid"
    ~signature:"fn current_logon_sid() -> Result<Vec<u8>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "get_current_token_for_restriction"; step Guarded
      Read_io "get_logon_sid_bytes" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:8 state

(* windows-sandbox-rs/src/desktop.rs :: grant_window_access (44 body lines) *)
let grant_window_access state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/desktop.rs" ~fn_name:"grant_window_access"
    ~signature:"fn grant_window_access( handle: HANDLE, existing: *mut ACL, logon_sid: &mut [u8], access: u32, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "null_mut"; step Guarded Parse_validate
      "as_mut_ptr"; step Guarded Pure_compute "cast"; step Guarded
      Pure_compute "len"; step Guarded Parse_validate "as_ptr"; step Guarded
      Write_io "ensure"; step Guarded Parse_validate "is_null" ]
    ~literals:[ "SetEntriesInAclW failed: {set_entries_code}"; "SetSecurityInfo failed: {set_security_code}" ]
    ~constants:[ "0" ]
    ~control:[]
    ~body_lines:44 state

(* windows-sandbox-rs/src/dpapi.rs :: make_blob (6 body lines) *)
let make_blob state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/dpapi.rs" ~fn_name:"make_blob"
    ~signature:"fn make_blob(data: &[u8]) -> CRYPT_INTEGER_BLOB"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "len"; step Guarded Parse_validate "as_ptr" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:6 state

(* windows-sandbox-rs/src/framed_io.rs :: read_frame (16 body lines) *)
let read_frame state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/framed_io.rs" ~fn_name:"read_frame"
    ~signature:"fn read_frame<R: Read, T: DeserializeOwned>(mut reader: R) -> Result<Option<T>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Read_io "read_exact"; step Guarded Pure_compute "kind";
      step Guarded Pure_compute "into"; step Guarded Parse_validate
      "from_le_bytes"; step Guarded Error_wording "bail"; step Fatal
      Parse_validate "from_slice" ]
    ~literals:[ "frame too large: {len}" ]
    ~constants:[ "4" ]
    ~control:[ Branch_match; Try_propagate; Early_return ]
    ~body_lines:16 state

(* windows-sandbox-rs/src/framed_io.rs :: wait_for_complete_frame (43 body lines) *)
let wait_for_complete_frame state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/framed_io.rs" ~fn_name:"wait_for_complete_frame"
    ~signature:"fn wait_for_complete_frame(pipe: &File, deadline: Instant) -> io::Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Accept_serve "as_raw_handle"; step Guarded Parse_validate
      "as_mut_ptr"; step Guarded Pure_compute "cast"; step Guarded
      Pure_compute "len"; step Guarded Pure_compute "null_mut"; step Guarded
      Error_wording "last_os_error"; step Guarded Parse_validate
      "from_le_bytes"; step Guarded Pure_compute "new"; step Guarded
      Pure_compute "saturating_duration_since"; step Guarded Pure_compute
      "now"; step Guarded Parse_validate "is_zero"; step Guarded Pure_compute
      "sleep"; step Guarded Pure_compute "min" ]
    ~literals:[ "frame too large: {frame_len}"; "timed out waiting for a complete IPC frame" ]
    ~constants:[ "4"; "0" ]
    ~control:[ Loop_repeat; Early_return ]
    ~body_lines:43 state

(* windows-sandbox-rs/src/helper_materialization.rs :: helper_bin_dir (3 body lines) *)
let helper_bin_dir state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"helper_bin_dir"
    ~signature:"fn helper_bin_dir(codex_home: &Path) -> PathBuf"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "sandbox_bin_dir" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/helper_materialization.rs :: legacy_lookup (8 body lines) *)
let legacy_lookup state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"legacy_lookup"
    ~signature:"fn legacy_lookup() -> PathBuf"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Read_io "current_exe"; step Guarded Spawn_process
      "bundled_executable_path_for_exe"; step Guarded Pure_compute "from" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Early_return ]
    ~body_lines:8 state

(* windows-sandbox-rs/src/helper_materialization.rs :: resolve_command_runner (38 body lines) *)
let resolve_command_runner state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"resolve_command_runner"
    ~signature:"fn resolve_command_runner(codex_home: &Path, log_dir: Option<&Path>) -> Result<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pipe_ipc "registered_core_requested"; step Fatal Read_io
      "current_exe"; step Fatal Error_wording "context"; step Guarded File_io
      "with_file_name"; step Guarded Audit_log "log_note"; step Guarded
      Pure_compute "display"; step Guarded File_io "copy_runner_if_needed";
      step Guarded Read_io "legacy_lookup" ]
    ~literals:[ "resolve registered Core helper source"; "helper launch resolution: using app-contained command-runner path {}"; "helper launch resolution: using copied command-runner path {}"; "helper copy failed for command-runner: {err:#}; falling back to legacy path {}" ]
    ~constants:[]
    ~control:[ Branch_match; Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:38 state

(* windows-sandbox-rs/src/helper_materialization.rs :: resolve_exe_for_runtime (41 body lines) *)
let resolve_exe_for_runtime state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"resolve_exe_for_runtime"
    ~signature:"fn resolve_exe_for_runtime(source: &Path, codex_home: &Path, runtime: SetupRuntime) -> PathBuf"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "sandbox_dir"; step Guarded Audit_log "log_note";
      step Guarded Pure_compute "display"; step Guarded File_io "to_path_buf";
      step Guarded File_io "file_name"; step Guarded File_io "helper_bin_dir";
      step Guarded Wait_process "join"; step Guarded File_io
      "copy_from_source_if_needed" ]
    ~literals:[ "helper executable resolution: route=direct source={} selected={}"; "helper executable resolution: route=materialized source={} selected={}"; "helper copy failed for executable: {err:#}; falling back to legacy path {}" ]
    ~constants:[]
    ~control:[ Branch_match; Loop_repeat; Early_return ]
    ~body_lines:41 state

(* windows-sandbox-rs/src/helper_materialization.rs :: copy_runner_if_needed (28 body lines) *)
let copy_runner_if_needed state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"copy_runner_if_needed"
    ~signature:"fn copy_runner_if_needed(codex_home: &Path, log_dir: Option<&Path>) -> Result<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal File_io "sibling_source_path"; step Fatal Pure_compute
      "helper_version_suffix"; step Guarded File_io "helper_bin_dir"; step
      Guarded Wait_process "join"; step Guarded File_io
      "materialized_file_name"; step Guarded Audit_log "log_note"; step
      Guarded Pure_compute "display"; step Fatal File_io
      "copy_from_source_if_needed" ]
    ~literals:[ "helper copy: validating command-runner source={} destination={}"; "reused"; "recopied"; "helper copy: {} command-runner source={} destination={}" ]
    ~constants:[]
    ~control:[ Branch_match; Try_propagate ]
    ~body_lines:28 state

(* windows-sandbox-rs/src/helper_materialization.rs :: sibling_source_path (9 body lines) *)
let sibling_source_path state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"sibling_source_path"
    ~signature:"fn sibling_source_path() -> Result<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "current_exe"; step Fatal Error_wording "context";
      step Guarded Spawn_process "bundled_executable_path_for_exe"; step
      Guarded Pure_compute "ok_or_else"; step Guarded Pure_compute "anyhow";
      step Guarded Pure_compute "display" ]
    ~literals:[ "resolve current executable for helper lookup"; "helper not found next to current executable or under {RESOURCES_DIRNAME}: {}" ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:9 state

(* windows-sandbox-rs/src/helper_materialization.rs :: bundled_executable_path_for_exe (24 body lines) *)
let bundled_executable_path_for_exe state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"bundled_executable_path_for_exe"
    ~signature:"fn bundled_executable_path_for_exe(exe: &Path, file_name: &str) -> Option<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "parent"; step Guarded Wait_process "join"; step
      Guarded File_io "is_file"; step Guarded File_io "file_name"; step
      Guarded Pure_compute "new"; step Guarded Pure_compute "then_some"; step
      Fatal Pure_compute "find"; step Fatal Pure_compute "or_else"; step Fatal
      Pure_compute "canonicalize"; step Fatal Pure_compute "ok" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:24 state

(* windows-sandbox-rs/src/helper_materialization.rs :: materialized_file_name (3 body lines) *)
let materialized_file_name state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"materialized_file_name"
    ~signature:"fn materialized_file_name(suffix: &str) -> String"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "materialized_file_name" ]
    ~literals:[ "codex-command-runner-{suffix}.exe" ]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/helper_materialization.rs :: helper_version_suffix (8 body lines) *)
let helper_version_suffix state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"helper_version_suffix"
    ~signature:"fn helper_version_suffix(source: &Path) -> Result<String>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "env"; step Guarded Pure_compute
      "dev_build_suffix"; step Guarded Pure_compute "to_string" ]
    ~literals:[ "CARGO_PKG_VERSION" ]
    ~constants:[]
    ~control:[]
    ~body_lines:8 state

(* windows-sandbox-rs/src/helper_materialization.rs :: dev_build_suffix (11 body lines) *)
let dev_build_suffix state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/helper_materialization.rs" ~fn_name:"dev_build_suffix"
    ~signature:"fn dev_build_suffix(source: &Path) -> Result<String>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "metadata"; step Fatal Error_wording
      "with_context"; step Fatal Pure_compute "display"; step Fatal
      Pure_compute "modified"; step Fatal Pure_compute "duration_since"; step
      Guarded Pure_compute "len"; step Guarded Parse_validate "as_secs" ]
    ~literals:[ "read helper source metadata {}"; "read helper source mtime {}"; "convert helper source mtime {}"; "{}-{:x}" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:11 state

(* windows-sandbox-rs/src/hide_users.rs :: hide_newly_created_users (11 body lines) *)
let hide_newly_created_users state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/hide_users.rs" ~fn_name:"hide_newly_created_users"
    ~signature:"fn hide_newly_created_users(usernames: &[String], log_base: &Path)"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_empty"; step Guarded Write_io
      "hide_users_in_winlogon"; step Guarded Audit_log "log_note" ]
    ~literals:[ "hide users: failed to update Winlogon UserList: {err}" ]
    ~constants:[]
    ~control:[ Early_return ]
    ~body_lines:11 state

(* windows-sandbox-rs/src/hide_users.rs :: unhide_sandbox_users (33 body lines) *)
let unhide_sandbox_users state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/hide_users.rs" ~fn_name:"unhide_sandbox_users"
    ~signature:"fn unhide_sandbox_users(usernames: &[&str]) -> anyhow::Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "null_mut"; step Guarded Pure_compute
      "to_wide"; step Guarded Parse_validate "as_ptr"; step Guarded
      Pure_compute "anyhow"; step Guarded Pure_compute "new"; step Guarded
      Pure_compute "push"; step Guarded Parse_validate "is_empty"; step
      Guarded Wait_process "join" ]
    ~literals:[ "open sandbox hidden-user registry key: {error}"; "remove hidden sandbox user {username}: {error}"; "; " ]
    ~constants:[ "0" ]
    ~control:[ Branch_match; Loop_repeat; Early_return ]
    ~body_lines:33 state

(* windows-sandbox-rs/src/hide_users.rs :: hide_current_user_profile_dir (32 body lines) *)
let hide_current_user_profile_dir state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/hide_users.rs" ~fn_name:"hide_current_user_profile_dir"
    ~signature:"fn hide_current_user_profile_dir(log_base: &Path)"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "var_os"; step Guarded Pure_compute "from";
      step Guarded Pure_compute "exists"; step Guarded Write_io
      "hide_directory"; step Guarded Audit_log "log_note"; step Guarded
      Token_security "user"; step Guarded Pure_compute "display"; step Guarded
      File_io "dir" ]
    ~literals:[ "USERPROFILE"; "hide users: profile dir hidden for current user ({})"; "hide users: failed to hide current user profile dir ({}): {err}" ]
    ~constants:[]
    ~control:[ Branch_match; Loop_repeat; Early_return ]
    ~body_lines:32 state

(* windows-sandbox-rs/src/hide_users.rs :: hide_users_in_winlogon (30 body lines) *)
let hide_users_in_winlogon state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/hide_users.rs" ~fn_name:"hide_users_in_winlogon"
    ~signature:"fn hide_users_in_winlogon(usernames: &[String], log_base: &Path) -> anyhow::Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Write_io "create_userlist_key"; step Guarded Pure_compute
      "to_wide"; step Guarded Pure_compute "new"; step Guarded Parse_validate
      "as_ptr"; step Guarded Pure_compute "size_of_val"; step Guarded
      Audit_log "log_note"; step Guarded Error_wording "format_last_error" ]
    ~literals:[ "hide users: failed to set UserList value for {username}: {status} ({error})" ]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:30 state

(* windows-sandbox-rs/src/hide_users.rs :: create_userlist_key (24 body lines) *)
let create_userlist_key state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/hide_users.rs" ~fn_name:"create_userlist_key"
    ~signature:"fn create_userlist_key() -> anyhow::Result<HKEY>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_wide"; step Guarded Pure_compute
      "null_mut"; step Guarded Parse_validate "as_ptr"; step Guarded
      Pure_compute "anyhow"; step Guarded Error_wording "format_last_error" ]
    ~literals:[ "RegCreateKeyExW failed: {status} ({error})" ]
    ~constants:[ "0" ]
    ~control:[ Early_return ]
    ~body_lines:24 state

(* windows-sandbox-rs/src/hide_users.rs :: hide_directory (26 body lines) *)
let hide_directory state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/hide_users.rs" ~fn_name:"hide_directory"
    ~signature:"fn hide_directory(path: &Path) -> anyhow::Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_wide"; step Guarded Parse_validate
      "as_ptr"; step Guarded Pure_compute "anyhow"; step Guarded Pure_compute
      "display"; step Guarded Error_wording "format_last_error" ]
    ~literals:[ "GetFileAttributesW failed for {}: {err} ({error})"; "SetFileAttributesW failed for {}: {err} ({error})" ]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Early_return ]
    ~body_lines:26 state

let group_count = 50
let all_plans state =
  [ fetch_dacl_from_handle state ; path_has_standard_user_mutation_allow_with_scope state ; path_mask_allows_with_scope state ; set_listing state ; set_handle_dacl state ; ensure_allow_mask_aces_with_inheritance_impl state ; grant_read_execute_aces state ; requested_value state ; current_package_full_name state ; process_package_name state ; query_package_name state ; current_process_has_package_identity state ; staged_package_root state ; verify_registered_core_runner state ; registered_setup_is_ready state ; registered_core_needs_refresh state ; check_registration state ; registered_runner_alias state ; authorize_runner_receipt state ; apply_deny_read_acls state ; sync_persistent_deny_read_acls state ; store_state state ; validate_state_file state ; shared_legacy_name state ; from_private_desktop state ; startup_info_desktop state ; current_window_station_name state ; user_object_name state ; shared_private_desktop_for_user state ; current_logon_sid state ; grant_window_access state ; make_blob state ; read_frame state ; wait_for_complete_frame state ; helper_bin_dir state ; legacy_lookup state ; resolve_command_runner state ; resolve_exe_for_runtime state ; copy_runner_if_needed state ; sibling_source_path state ; bundled_executable_path_for_exe state ; materialized_file_name state ; helper_version_suffix state ; dev_build_suffix state ; hide_newly_created_users state ; unhide_sandbox_users state ; hide_current_user_profile_dir state ; hide_users_in_winlogon state ; create_userlist_key state ; hide_directory state ]

let group_complete state =
  group_is_complete group_count (all_plans state)
