(* Windows ssh-deps/stdio/token/uninstall/WFP/workspace-ACL/wrapper/command-runner/deny-probe/ConPTY/elevated-runner/firewall/unified-exec platform bodies. Win32 execution not verified here.
   Semantic 1:1 state/plan transcription of each upstream
   body (signature, ordered effect calls, fatal-vs-guarded
   failure mode, literals, constants, control shape) via
   Codex_live_platform_plan; completeness before correctness,
   platform/live execution honestly labelled unverified. *)

open Codex_live_platform_plan

(* windows-sandbox-rs/src/ssh_config_dependencies.rs :: ssh_config_dependency_paths (13 body lines) *)
let ssh_config_dependency_paths state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/ssh_config_dependencies.rs" ~fn_name:"ssh_config_dependency_paths"
    ~signature:"fn ssh_config_dependency_paths(user_profile: &Path) -> Vec<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Wait_process "join"; step Guarded Pure_compute
      "visit_config"; step Guarded Pure_compute "new" ]
    ~literals:[ ".ssh"; "config" ]
    ~constants:[ "0" ]
    ~control:[]
    ~body_lines:13 state

(* windows-sandbox-rs/src/ssh_config_dependencies.rs :: visit_config (35 body lines) *)
let visit_config state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/ssh_config_dependencies.rs" ~fn_name:"visit_config"
    ~signature:"fn visit_config( path: &Path, user_profile: &Path, ssh_dir: &Path, visited: &mut HashSet<PathBuf>, paths: &mut Vec<PathBuf>, depth: usize, )"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "canonicalize"; step Guarded Pure_compute
      "unwrap_or_else"; step Guarded File_io "to_path_buf"; step Guarded
      Pure_compute "insert"; step Guarded Read_io "read_to_string"; step
      Guarded Pure_compute "lines"; step Guarded Firewall_wfp "filter_map";
      step Guarded Pure_compute "to_ascii_lowercase"; step Guarded
      Parse_validate "as_str"; step Guarded File_io "include_paths"; step
      Guarded Pure_compute "push"; step Guarded Pure_compute "clone"; step
      Guarded Parse_validate "contains"; step Guarded File_io
      "profile_path_arg" ]
    ~literals:[ "include" ]
    ~constants:[ "32"; "1" ]
    ~control:[ Branch_match; Loop_repeat; Early_return ]
    ~body_lines:35 state

(* windows-sandbox-rs/src/ssh_config_dependencies.rs :: include_paths (10 body lines) *)
let include_paths state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/ssh_config_dependencies.rs" ~fn_name:"include_paths"
    ~signature:"fn include_paths(arg: &str, user_profile: &Path, ssh_dir: &Path) -> Vec<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "profile_path_arg"; step Guarded Pure_compute
      "new"; step Guarded Pure_compute "to_string_lossy"; step Guarded
      Acl_security "replace"; step Guarded Pure_compute "glob"; step Guarded
      Firewall_wfp "filter_map"; step Guarded Pure_compute "collect" ]
    ~literals:[ "/" ]
    ~constants:[]
    ~control:[ Early_return ]
    ~body_lines:10 state

(* windows-sandbox-rs/src/ssh_config_dependencies.rs :: profile_path_arg (102 body lines) *)
let profile_path_arg state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/ssh_config_dependencies.rs" ~fn_name:"profile_path_arg"
    ~signature:"fn profile_path_arg( arg: &str, user_profile: &Path, relative_base: Option<&Path>, ) -> Option<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "eq_ignore_ascii_case"; step Guarded File_io
      "to_path_buf"; step Guarded Pure_compute "strip_prefix"; step Guarded
      Pure_compute "or_else"; step Guarded Wait_process "join"; step Guarded
      Pure_compute "from"; step Guarded Parse_validate "is_absolute"; step
      Guarded Pure_compute "map"; step Guarded Pure_compute "cfg"; step
      Guarded File_io "collects_path_directive_profile_entries"; step Guarded
      Pure_compute "new"; step Guarded Pure_compute "expect"; step Guarded
      File_io "path"; step Guarded Write_io "create_dir_all"; step Guarded
      File_io "slash_paths"; step Guarded File_io
      "ssh_config_dependency_paths"; step Guarded Pure_compute
      "recursively_collects_include_dependencies"; step Guarded Parse_validate
      "into_iter"; step Guarded Pure_compute "to_string_lossy"; step Guarded
      Acl_security "replace"; step Guarded Pure_compute "collect" ]
    ~literals:[ "none"; "~"; "%d"; "${HOME}"; "~/"; "~\"))\n        .or_else(|| arg.strip_prefix("; "))\n        .or_else(|| arg.strip_prefix(r"; "))\n        .or_else(|| arg.strip_prefix("; ");\n        let home = tmp.path();\n        fs::create_dir_all(home.join("; ")).expect("; ");\n        fs::write(\n            home.join("; "),\n            r#"; "#,\n        )\n        .expect("; ");\n\n        assert_eq!(\n            vec![\n                home.join("; "),\n                home.join("; ");\n        let home = tmp.path();\n        let ssh_dir = home.join(" ]
    ~constants:[]
    ~control:[ Early_return ]
    ~body_lines:102 state

(* windows-sandbox-rs/src/stdio_bridge.rs :: spawn_input_forwarder (22 body lines) *)
let spawn_input_forwarder state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/stdio_bridge.rs" ~fn_name:"spawn_input_forwarder"
    ~signature:"fn spawn_input_forwarder<R>( mut input: R, writer_tx: mpsc::Sender<Vec<u8>>, stdin_eof_tx: oneshot::Sender<()>, ) -> std::thread::JoinHandle<()> where R: Read + Send + 'static,"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Spawn_process "spawn"; step Guarded Read_io "read"; step
      Guarded Write_io "blocking_send"; step Guarded Pure_compute "to_vec";
      step Guarded Parse_validate "is_err"; step Guarded Pure_compute "kind";
      step Guarded Write_io "send" ]
    ~literals:[ "windows sandbox stdin forwarder failed: {err}" ]
    ~constants:[ "8"; "1024"; "0" ]
    ~control:[ Branch_match; Loop_repeat ]
    ~body_lines:22 state

(* windows-sandbox-rs/src/stdio_bridge.rs :: spawn_output_forwarder (20 body lines) *)
let spawn_output_forwarder state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/stdio_bridge.rs" ~fn_name:"spawn_output_forwarder"
    ~signature:"fn spawn_output_forwarder<W>( tokio_runtime: tokio::runtime::Handle, output_rx: mpsc::Receiver<Vec<u8>>, mut writer: W, ) -> (std::thread::JoinHandle<()>, oneshot::Receiver<()>) where W: Write + Send + 'static,"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "let"; step Guarded Pure_compute "channel";
      step Guarded Spawn_process "spawn"; step Guarded Pure_compute
      "block_on"; step Guarded Read_io "recv"; step Guarded Write_io
      "write_all"; step Guarded Write_io "flush"; step Guarded Write_io "send" ]
    ~literals:[ "windows sandbox output forwarder failed to write: {err}"; "windows sandbox output forwarder failed to flush: {err}" ]
    ~constants:[]
    ~control:[ Loop_repeat ]
    ~body_lines:20 state

(* windows-sandbox-rs/src/token.rs :: as_ptr (3 body lines) *)
let as_ptr state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/token.rs" ~fn_name:"as_ptr"
    ~signature:"fn as_ptr(&self) -> *mut c_void"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "as_ptr" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/token.rs :: create_token_with_caps_user_and_additional_restrictions_from (8 body lines) *)
let create_token_with_caps_user_and_additional_restrictions_from state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/token.rs" ~fn_name:"create_token_with_caps_user_and_additional_restrictions_from"
    ~signature:"fn create_token_with_caps_user_and_additional_restrictions_from( base_token: HANDLE, psid_capabilities: &[*mut c_void], additional_restricting_sids: &[*mut c_void], ) -> Result<HANDLE>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Read_io "get_user_sid_bytes"; step Guarded Parse_validate
      "as_mut_ptr"; step Guarded Pure_compute "with_capacity"; step Guarded
      Pure_compute "len"; step Guarded Pure_compute "push"; step Guarded
      Parse_validate "extend_from_slice"; step Guarded Write_io
      "create_token_with_caps_from" ]
    ~literals:[]
    ~constants:[ "1" ]
    ~control:[ Try_propagate ]
    ~body_lines:8 state

(* windows-sandbox-rs/src/token.rs :: create_token_with_caps_from (54 body lines) *)
let create_token_with_caps_from state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/token.rs" ~fn_name:"create_token_with_caps_from"
    ~signature:"fn create_token_with_caps_from( base_token: HANDLE, psid_capabilities: &[*mut c_void], extra_restricting_sids: &[*mut c_void], ) -> Result<HANDLE>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_empty"; step Guarded Pure_compute
      "anyhow"; step Fatal Read_io "get_logon_sid_bytes"; step Guarded
      Parse_validate "as_mut_ptr"; step Fatal Acl_security "world_sid"; step
      Guarded Pure_compute "zeroed"; step Guarded Pure_compute "len"; step
      Guarded Pure_compute "iter"; step Guarded Pure_compute "enumerate"; step
      Guarded Pure_compute "null_mut"; step Guarded Pure_compute "null"; step
      Guarded Write_io "set_default_dacl"; step Guarded Pure_compute
      "and_then"; step Guarded Pure_compute "enable_single_privilege" ]
    ~literals:[ "no capability SIDs provided"; "CreateRestrictedToken failed: {}"; "SeChangeNotifyPrivilege" ]
    ~constants:[ "2"; "0"; "1" ]
    ~control:[ Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:54 state

(* windows-sandbox-rs/src/uninstall_windows.rs :: clean_up_legacy_windows_sandbox (20 body lines) *)
let clean_up_legacy_windows_sandbox state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/uninstall_windows.rs" ~fn_name:"clean_up_legacy_windows_sandbox"
    ~signature:"fn clean_up_legacy_windows_sandbox() -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Write_io "ensure"; step Fatal Parse_validate "is_elevated";
      step Fatal Pure_compute "acquire_sandbox_setup_lock"; step Fatal
      Write_io "remove_installation"; step Fatal Pure_compute "ok"; step
      Guarded Write_io "clean_up_packaged_windows_sandbox" ]
    ~literals:[ "sandbox cleanup requires administrator privileges"; "{message}" ]
    ~constants:[ "5_000" ]
    ~control:[ Try_propagate ]
    ~body_lines:20 state

(* windows-sandbox-rs/src/uninstall_windows.rs :: clean_up_packaged_windows_sandbox (3 body lines) *)
let clean_up_packaged_windows_sandbox state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/uninstall_windows.rs" ~fn_name:"clean_up_packaged_windows_sandbox"
    ~signature:"fn clean_up_packaged_windows_sandbox( codex_home: Option<&Path>, report: impl Fn(&str), clean_up_desktop: impl FnOnce() -> Result<()>, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Write_io "prepare_packaged_windows_sandbox_cleanup"; step
      Guarded Pure_compute "finish" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:3 state

(* windows-sandbox-rs/src/uninstall_windows.rs :: prepare_packaged_windows_sandbox_cleanup_with_retained_tokens (23 body lines) *)
let prepare_packaged_windows_sandbox_cleanup_with_retained_tokens state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/uninstall_windows.rs" ~fn_name:"prepare_packaged_windows_sandbox_cleanup_with_retained_tokens"
    ~signature:"fn prepare_packaged_windows_sandbox_cleanup_with_retained_tokens( tokens: &[BorrowedHandle<'_>], ) -> Result<PreparedWindowsSandboxCleanup>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "acquire_sandbox_setup_lock"; step Guarded
      Pure_compute "new"; step Guarded Pure_compute "default"; step Fatal
      Pure_compute "disable"; step Fatal Pure_compute "and_then"; step Fatal
      Pure_compute "capture"; step Guarded Pure_compute "stop"; step Guarded
      Pure_compute "push"; step Guarded Write_io "restore"; step Guarded
      Pure_compute "anyhow"; step Guarded Wait_process "join" ]
    ~literals:[ "{error:#}"; "; " ]
    ~constants:[ "5_000" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:23 state

(* windows-sandbox-rs/src/wfp.rs :: install_wfp_filters_for_account (15 body lines) *)
let install_wfp_filters_for_account state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp.rs" ~fn_name:"install_wfp_filters_for_account"
    ~signature:"fn install_wfp_filters_for_account( account: &str, blocked_tcp: Option<&[(u16, u16)]>, ) -> Result<usize>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal File_io "open"; step Fatal Pure_compute "begin_transaction";
      step Fatal Write_io "ensure_provider"; step Fatal Write_io
      "ensure_sublayer"; step Fatal Write_io "delete_filters"; step Fatal
      Pure_compute "for_account"; step Fatal Write_io "add_filter"; step Fatal
      Write_io "install"; step Fatal Pure_compute "commit"; step Guarded
      Pure_compute "len" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:15 state

(* windows-sandbox-rs/src/wfp.rs :: delete_filters (3 body lines) *)
let delete_filters state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp.rs" ~fn_name:"delete_filters"
    ~signature:"fn delete_filters(engine: HANDLE) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Firewall_wfp "all_filters"; step Guarded Pure_compute
      "try_for_each"; step Guarded Write_io "delete_filter_if_present" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/wfp.rs :: remove_wfp_filters (21 body lines) *)
let remove_wfp_filters state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp.rs" ~fn_name:"remove_wfp_filters"
    ~signature:"fn remove_wfp_filters() -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal File_io "open"; step Fatal Pure_compute "begin_transaction";
      step Fatal Write_io "delete_filters"; step Fatal Write_io
      "ensure_success_or"; step Guarded Pure_compute "commit" ]
    ~literals:[ "FwpmSubLayerDeleteByKey0"; "FwpmProviderDeleteByKey0" ]
    ~constants:[ "1_000" ]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:21 state

(* windows-sandbox-rs/src/wfp.rs :: begin_transaction (8 body lines) *)
let begin_transaction state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp.rs" ~fn_name:"begin_transaction"
    ~signature:"fn begin_transaction(&self) -> Result<Transaction<'_>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Write_io "ensure_success" ]
    ~literals:[ "FwpmTransactionBegin0" ]
    ~constants:[ "0" ]
    ~control:[ Try_propagate ]
    ~body_lines:8 state

(* windows-sandbox-rs/src/wfp.rs :: for_account (38 body lines) *)
let for_account state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp.rs" ~fn_name:"for_account"
    ~signature:"fn for_account(account: &str) -> Result<Self>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_wide"; step Guarded Pure_compute "new";
      step Guarded Pure_compute "zeroed"; step Guarded Parse_validate
      "as_ptr"; step Guarded Pure_compute "null_mut"; step Guarded
      Pure_compute "null"; step Fatal Write_io "ensure_success" ]
    ~literals:[ "BuildSecurityDescriptorW" ]
    ~constants:[ "0"; "1" ]
    ~control:[ Try_propagate ]
    ~body_lines:38 state

(* windows-sandbox-rs/src/wfp.rs :: ensure_provider (17 body lines) *)
let ensure_provider state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp.rs" ~fn_name:"ensure_provider"
    ~signature:"fn ensure_provider(engine: HANDLE) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_wide"; step Guarded Pure_compute "new";
      step Guarded Parse_validate "as_ptr"; step Guarded Crypto_tls
      "empty_blob"; step Guarded Pure_compute "null_mut"; step Guarded
      Write_io "ensure_success_or" ]
    ~literals:[ "FwpmProviderAdd0" ]
    ~constants:[]
    ~control:[]
    ~body_lines:17 state

(* windows-sandbox-rs/src/wfp.rs :: ensure_sublayer (19 body lines) *)
let ensure_sublayer state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp.rs" ~fn_name:"ensure_sublayer"
    ~signature:"fn ensure_sublayer(engine: HANDLE) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_wide"; step Guarded Pure_compute "new";
      step Guarded Parse_validate "as_ptr"; step Guarded Crypto_tls
      "empty_blob"; step Guarded Pure_compute "null_mut"; step Guarded
      Write_io "ensure_success_or" ]
    ~literals:[ "FwpmSubLayerAdd0" ]
    ~constants:[ "0x8000" ]
    ~control:[]
    ~body_lines:19 state

(* windows-sandbox-rs/src/wfp.rs :: add_filter (35 body lines) *)
let add_filter state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp.rs" ~fn_name:"add_filter"
    ~signature:"fn add_filter( engine: HANDLE, spec: &FilterSpec, user_condition: &UserMatchCondition, provider: Option<&GUID>, extra_conditions: &[FWPM_FILTER_CONDITION0], ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_wide"; step Guarded Pure_compute "new";
      step Guarded Pure_compute "build_conditions"; step Guarded
      Parse_validate "extend_from_slice"; step Guarded Parse_validate
      "as_ptr"; step Guarded Pure_compute "map_or"; step Guarded Pure_compute
      "null_mut"; step Guarded Parse_validate "from_ref"; step Guarded
      Pure_compute "cast_mut"; step Guarded Crypto_tls "empty_blob"; step
      Guarded Pure_compute "empty_value"; step Guarded Pure_compute "len";
      step Guarded Parse_validate "as_mut_ptr"; step Guarded Pure_compute
      "zero_guid"; step Guarded Write_io "ensure_success" ]
    ~literals:[ "FwpmFilterAdd0({})" ]
    ~constants:[ "0" ]
    ~control:[]
    ~body_lines:35 state

(* windows-sandbox-rs/src/wfp.rs :: delete_filter_if_present (8 body lines) *)
let delete_filter_if_present state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wfp.rs" ~fn_name:"delete_filter_if_present"
    ~signature:"fn delete_filter_if_present(engine: HANDLE, key: &GUID) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Write_io "ensure_success_or" ]
    ~literals:[ "FwpmFilterDeleteByKey0" ]
    ~constants:[]
    ~control:[]
    ~body_lines:8 state

(* windows-sandbox-rs/src/winutil.rs :: set_local_user_flags (20 body lines) *)
let set_local_user_flags state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/winutil.rs" ~fn_name:"set_local_user_flags"
    ~signature:"fn set_local_user_flags(name: &str, flags: u32) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_wide"; step Guarded Pure_compute "null";
      step Guarded Parse_validate "as_ptr"; step Guarded Pure_compute "cast";
      step Guarded Pure_compute "null_mut"; step Guarded Parse_validate
      "from_raw_os_error"; step Guarded Error_wording "with_context" ]
    ~literals:[ "set local sandbox user {name} flags" ]
    ~constants:[ "1008" ]
    ~control:[ Early_return ]
    ~body_lines:20 state

(* windows-sandbox-rs/src/workspace_acl.rs :: protect_workspace_codex_dir (3 body lines) *)
let protect_workspace_codex_dir state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/workspace_acl.rs" ~fn_name:"protect_workspace_codex_dir"
    ~signature:"fn protect_workspace_codex_dir(cwd: &Path, psid: *mut c_void) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Write_io "protect_workspace_subdir" ]
    ~literals:[ ".codex" ]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/workspace_acl.rs :: protect_workspace_agents_dir (3 body lines) *)
let protect_workspace_agents_dir state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/workspace_acl.rs" ~fn_name:"protect_workspace_agents_dir"
    ~signature:"fn protect_workspace_agents_dir(cwd: &Path, psid: *mut c_void) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Write_io "protect_workspace_subdir" ]
    ~literals:[ ".agents" ]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/workspace_acl.rs :: protect_workspace_subdir (8 body lines) *)
let protect_workspace_subdir state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/workspace_acl.rs" ~fn_name:"protect_workspace_subdir"
    ~signature:"fn protect_workspace_subdir(cwd: &Path, psid: *mut c_void, subdir: &str) -> Result<bool>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Wait_process "join"; step Guarded File_io "is_dir"; step
      Guarded Write_io "add_deny_write_ace" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:8 state

(* windows-sandbox-rs/src/wrapper.rs :: run_windows_sandbox_wrapper_args (10 body lines) *)
let run_windows_sandbox_wrapper_args state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wrapper.rs" ~fn_name:"run_windows_sandbox_wrapper_args"
    ~signature:"fn run_windows_sandbox_wrapper_args(args: Vec<String>) -> Result<i32>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Parse_validate "from_str"; step Fatal Pure_compute "decode";
      step Fatal Pure_compute "vars_os"; step Fatal Error_wording "context";
      step Fatal Desktop_session "parse_windows_sandbox_wrapper_args"; step
      Guarded Accept_serve "run_windows_sandbox_wrapper_request" ]
    ~literals:[ "failed to parse Windows sandbox launch arguments" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:10 state

(* windows-sandbox-rs/src/wrapper.rs :: run_windows_sandbox_wrapper_request (31 body lines) *)
let run_windows_sandbox_wrapper_request state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/wrapper.rs" ~fn_name:"run_windows_sandbox_wrapper_request"
    ~signature:"fn run_windows_sandbox_wrapper_request(request: WindowsSandboxWrapperRequest) -> Result<i32>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_empty"; step Guarded Error_wording
      "bail"; step Guarded Spawn_process
      "spawn_windows_sandbox_session_with_desktop"; step Guarded
      Parse_validate "as_slice"; step Guarded File_io "as_path"; step Guarded
      Parse_validate "as_deref"; step Guarded Connect_dial
      "forward_sandbox_session_stdio" ]
    ~literals:[ "missing sandboxed command in windows sandbox wrapper request" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:31 state

(* windows-sandbox-rs/src/bin/command_runner/win/cwd_junction.rs :: create_cwd_junction (117 body lines) *)
let create_cwd_junction state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/bin/command_runner/win/cwd_junction.rs" ~fn_name:"create_cwd_junction"
    ~signature:"fn create_cwd_junction(requested_cwd: &Path, log_dir: Option<&Path>) -> Option<PathBuf>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "var"; step Fatal Pure_compute "ok"; step
      Guarded File_io "junction_root_for_userprofile"; step Guarded Write_io
      "create_dir_all"; step Guarded Audit_log "log_note"; step Guarded
      Pure_compute "display"; step Guarded Wait_process "join"; step Guarded
      File_io "junction_name_for_path"; step Guarded Pure_compute "exists";
      step Guarded Pure_compute "symlink_metadata"; step Guarded File_io
      "file_attributes"; step Guarded File_io "path"; step Guarded Write_io
      "remove_dir"; step Guarded Pure_compute "to_string_lossy"; step Guarded
      Pure_compute "to_string"; step Guarded Pure_compute "args"; step Guarded
      Pure_compute "background_command"; step Guarded Pure_compute "raw_arg";
      step Guarded Pure_compute "output"; step Guarded Pure_compute "success";
      step Guarded Parse_validate "from_utf8_lossy"; step Guarded Pure_compute
      "trim" ]
    ~literals:[ "USERPROFILE"; "junction: failed to create {}: {err}"; "junction: reusing existing {}"; "junction: existing path is not a reparse point, recreating {}"; "junction: failed to stat existing {}: {err}"; "junction: failed to remove existing {}: {err}"; "syntax is incorrect"; "\"{link}\""; "\"{target}\""; "junction: creating via cmd /c mklink /J {link_quoted} {target_quoted}"; "cmd"; "/c"; "mklink"; "/J"; "junction: mklink failed to run: {err}"; "junction: created {} -> {}" ]
    ~constants:[ "0" ]
    ~control:[ Branch_match; Try_propagate; Early_return ]
    ~body_lines:117 state

(* windows-sandbox-rs/src/bin/managed_deny_probe/win.rs :: load_library_w (1 body lines, extern Win32 decl; call-site semantics) *)
let load_library_w state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/bin/managed_deny_probe/win.rs" ~fn_name:"load_library_w"
    ~signature:"fn load_library_w(file_name: *const u16) -> *mut c_void"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Read_io "load_library_w" ]
    ~literals:[ "kernel32"; "system"; "LoadLibraryW"; "FreeLibrary"; "managed deny probe is missing {key}"; "CODEX_WINDOWS_ALLOWED_TEXT"; "CODEX_WINDOWS_DENIED_TEXT"; "CODEX_WINDOWS_ALLOWED_MODULE"; "CODEX_WINDOWS_DENIED_MODULE"; "ALLOW-CONTROL"; "allowed-read:OK"; "allowed read returned unexpected contents"; "allowed read failed: {err}"; "allowed import failed: {err}"; "allowed-import:OK"; "denied-read:UNEXPECTED_SUCCESS" ]
    ~constants:[ "0"; "5"; "21"; "1"; "20" ]
    ~control:[ Branch_match; Loop_repeat; Early_return ]
    ~body_lines:1 state

(* windows-sandbox-rs/src/bin/managed_deny_probe/win.rs :: free_library (1 body lines, extern Win32 decl; call-site semantics) *)
let free_library state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/bin/managed_deny_probe/win.rs" ~fn_name:"free_library"
    ~signature:"fn free_library(module: *mut c_void) -> i32"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "free_library" ]
    ~literals:[ "kernel32"; "system"; "LoadLibraryW"; "FreeLibrary"; "managed deny probe is missing {key}"; "CODEX_WINDOWS_ALLOWED_TEXT"; "CODEX_WINDOWS_DENIED_TEXT"; "CODEX_WINDOWS_ALLOWED_MODULE"; "CODEX_WINDOWS_DENIED_MODULE"; "ALLOW-CONTROL"; "allowed-read:OK"; "allowed read returned unexpected contents"; "allowed read failed: {err}"; "allowed import failed: {err}"; "allowed-import:OK"; "denied-read:UNEXPECTED_SUCCESS" ]
    ~constants:[ "0"; "5"; "21"; "1"; "20" ]
    ~control:[ Branch_match; Loop_repeat; Early_return ]
    ~body_lines:1 state

(* windows-sandbox-rs/src/bin/managed_deny_probe/win.rs :: load_library (17 body lines) *)
let load_library state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/bin/managed_deny_probe/win.rs" ~fn_name:"load_library"
    ~signature:"fn load_library(path: &Path) -> std::io::Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "as_os_str"; step Guarded Pure_compute
      "encode_wide"; step Guarded Pure_compute "chain"; step Guarded
      Pure_compute "once"; step Guarded Pure_compute "collect"; step Guarded
      Read_io "load_library_w"; step Guarded Parse_validate "as_ptr"; step
      Guarded Parse_validate "is_null"; step Guarded Error_wording
      "last_os_error"; step Guarded Pure_compute "free_library" ]
    ~literals:[]
    ~constants:[ "0" ]
    ~control:[ Loop_repeat; Early_return ]
    ~body_lines:17 state

(* windows-sandbox-rs/src/bin/managed_deny_probe/win.rs :: access_was_denied (3 body lines) *)
let access_was_denied state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/bin/managed_deny_probe/win.rs" ~fn_name:"access_was_denied"
    ~signature:"fn access_was_denied(err: &std::io::Error) -> bool"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "kind"; step Guarded Error_wording
      "raw_os_error" ]
    ~literals:[]
    ~constants:[ "5" ]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/bin/managed_deny_probe/win.rs :: probe_path (7 body lines) *)
let probe_path state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/bin/managed_deny_probe/win.rs" ~fn_name:"probe_path"
    ~signature:"fn probe_path(key: &str) -> PathBuf"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "var_os"; step Guarded Pure_compute
      "probe_exit"; step Guarded Pure_compute "from" ]
    ~literals:[ "managed deny probe is missing {key}" ]
    ~constants:[ "21" ]
    ~control:[]
    ~body_lines:7 state

(* windows-sandbox-rs/src/conpty/mod.rs :: create_conpty (15 body lines) *)
let create_conpty state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/conpty/mod.rs" ~fn_name:"create_conpty"
    ~signature:"fn create_conpty(cols: i16, rows: i16) -> Result<ConptyInstance>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "new"; step Guarded Pure_compute "let"; step
      Guarded Accept_serve "into_handles"; step Guarded Accept_serve
      "from_raw_handle"; step Guarded Accept_serve "into_raw_handle" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:15 state

(* windows-sandbox-rs/src/elevated/ipc_framed.rs :: encode_bytes (3 body lines) *)
let encode_bytes state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/ipc_framed.rs" ~fn_name:"encode_bytes"
    ~signature:"fn encode_bytes(data: &[u8]) -> String"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "encode" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/elevated/ipc_framed.rs :: decode_bytes (3 body lines) *)
let decode_bytes state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/ipc_framed.rs" ~fn_name:"decode_bytes"
    ~signature:"fn decode_bytes(data: &str) -> Result<Vec<u8>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "decode"; step Fatal Parse_validate "as_bytes" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:3 state

(* windows-sandbox-rs/src/elevated/ipc_framed.rs :: read_frame (3 body lines) *)
let read_frame state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/ipc_framed.rs" ~fn_name:"read_frame"
    ~signature:"fn read_frame<R: Read>(reader: R) -> Result<Option<FramedMessage>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Read_io "read_frame" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/elevated/runner_client.rs :: is_refreshable_windows_error (6 body lines) *)
let is_refreshable_windows_error state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/runner_client.rs" ~fn_name:"is_refreshable_windows_error"
    ~signature:"fn is_refreshable_windows_error(code: u32) -> bool"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Desktop_session "is_refreshable_windows_error" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:6 state

(* windows-sandbox-rs/src/elevated/runner_client.rs :: command_targets_windows_apps (10 body lines) *)
let command_targets_windows_apps state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/runner_client.rs" ~fn_name:"command_targets_windows_apps"
    ~signature:"fn command_targets_windows_apps(command: &[String]) -> bool"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "first"; step Guarded Parse_validate
      "is_some_and"; step Guarded Pure_compute "new"; step Guarded
      Pure_compute "components"; step Guarded Pure_compute "any"; step Guarded
      Parse_validate "as_os_str"; step Guarded Pure_compute "to_string_lossy";
      step Guarded Pure_compute "eq_ignore_ascii_case" ]
    ~literals:[ "WindowsApps" ]
    ~constants:[]
    ~control:[]
    ~body_lines:10 state

(* windows-sandbox-rs/src/elevated/runner_client.rs :: is_refreshable_sandbox_creds_error (19 body lines) *)
let is_refreshable_sandbox_creds_error state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/runner_client.rs" ~fn_name:"is_refreshable_sandbox_creds_error"
    ~signature:"fn is_refreshable_sandbox_creds_error(err: &anyhow::Error, command: &[String]) -> bool"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_some_and"; step Guarded Desktop_session
      "is_refreshable_windows_error"; step Guarded Desktop_session
      "command_targets_windows_apps" ]
    ~literals:[]
    ~constants:[ "1312" ]
    ~control:[ Loop_repeat; Early_return ]
    ~body_lines:19 state

(* windows-sandbox-rs/src/elevated/runner_client.rs :: send_spawn_request (9 body lines) *)
let send_spawn_request state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/runner_client.rs" ~fn_name:"send_spawn_request"
    ~signature:"fn send_spawn_request(&mut self, request: SpawnRequest) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "new"; step Guarded Write_io "write_frame" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:9 state

(* windows-sandbox-rs/src/elevated/runner_client.rs :: read_spawn_ready (16 body lines) *)
let read_spawn_ready state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/runner_client.rs" ~fn_name:"read_spawn_ready"
    ~signature:"fn read_spawn_ready(&mut self) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Wait_process "wait_for_complete_frame"; step Fatal
      Pure_compute "now"; step Fatal Error_wording "context"; step Fatal
      Read_io "read_frame"; step Fatal Pure_compute "ok_or_else"; step Fatal
      Pure_compute "anyhow"; step Fatal Pure_compute "new"; step Fatal
      Pure_compute "into" ]
    ~literals:[ "wait for runner spawn_ready"; "runner pipe closed before spawn_ready"; "expected spawn_ready from runner, got {other:?}" ]
    ~constants:[]
    ~control:[ Branch_match; Loop_repeat; Try_propagate ]
    ~body_lines:16 state

(* windows-sandbox-rs/src/elevated/runner_client.rs :: into_files (3 body lines) *)
let into_files state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/runner_client.rs" ~fn_name:"into_files"
    ~signature:"fn into_files(self) -> (File, File)"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded File_io "into_files" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:3 state

(* windows-sandbox-rs/src/elevated/runner_client.rs :: try_take_completed_connect_result (15 body lines) *)
let try_take_completed_connect_result state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/runner_client.rs" ~fn_name:"try_take_completed_connect_result"
    ~signature:"fn try_take_completed_connect_result( connect_thread: &mut Option<thread::JoinHandle<()>>, connect_result_rx: &mpsc::Receiver<Result<()>>, thread_handle: HANDLE, pipe_label: &str, ) -> Result<Option<Result<()>>>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "take"; step Guarded Wait_process "join"; step
      Fatal Read_io "recv"; step Fatal Pure_compute "map_err"; step Fatal
      Pure_compute "anyhow" ]
    ~literals:[ "runner {pipe_label} connect thread exited before reporting its result" ]
    ~constants:[ "0" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:15 state

(* windows-sandbox-rs/src/elevated/runner_client.rs :: connect_pipe_with_timeout (108 body lines) *)
let connect_pipe_with_timeout state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/runner_client.rs" ~fn_name:"connect_pipe_with_timeout"
    ~signature:"fn connect_pipe_with_timeout( h_pipe: HANDLE, expected_runner_pid: u32, pipe_label: &str, ) -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "to_string"; step Guarded Pure_compute
      "clone"; step Guarded Pure_compute "let"; step Guarded Pure_compute
      "sync_channel"; step Guarded Pure_compute "new"; step Guarded
      Pure_compute "name"; step Guarded Spawn_process "spawn"; step Guarded
      Pure_compute "null_mut"; step Guarded Write_io "send"; step Guarded
      Pure_compute "anyhow"; step Guarded Connect_dial "connect_pipe"; step
      Guarded Pure_compute "raw"; step Guarded Pure_compute "map_err"; step
      Guarded Error_wording "context"; step Fatal Read_io "recv"; step Guarded
      Read_io "recv_timeout"; step Guarded Pure_compute "take"; step Guarded
      Wait_process "join"; step Fatal Connect_dial
      "try_take_completed_connect_result"; step Guarded Parse_validate
      "as_millis" ]
    ~literals:[ "codex-runner-connect-{pipe_label}"; "DuplicateHandle failed for runner {pipe_label_for_thread} connect thread: {}"; "connect {pipe_label_for_thread}"; "runner {pipe_label} connect thread exited before publishing its handle"; "CancelSynchronousIo failed for runner {pipe_label} connect thread: {err}"; "timed out after {}ms connecting runner {pipe_label}"; "runner {pipe_label} connect thread exited before reporting its result" ]
    ~constants:[ "1"; "0" ]
    ~control:[ Branch_match; Loop_repeat; Try_propagate; Early_return ]
    ~body_lines:108 state

(* windows-sandbox-rs/src/elevated/runner_client.rs :: spawn_runner_transport (128 body lines) *)
let spawn_runner_transport state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/elevated/runner_client.rs" ~fn_name:"spawn_runner_transport"
    ~signature:"fn spawn_runner_transport( codex_home: &Path, cwd: &Path, sandbox_creds: &SandboxCreds, log_dir: Option<&Path>, mut spawn_request: SpawnRequest, desktop_policy: Option<&DesktopPolicy>, ) -> Result<RunnerTransport>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Pure_compute "find_runner_exe"; step Fatal Pipe_ipc
      "registered_core_requested"; step Fatal Pure_compute
      "registered_runner_alias"; step Fatal Token_security
      "shared_private_desktop_for_user"; step Guarded Pure_compute "let"; step
      Guarded Pipe_ipc "pipe_pair"; step Fatal Accept_serve "from_raw_handle";
      step Fatal Write_io "create_named_pipe"; step Guarded Accept_serve
      "as_raw_handle"; step Guarded Parse_validate "as_deref"; step Guarded
      Pure_compute "unwrap_or"; step Guarded Pure_compute "to_str"; step
      Guarded Pure_compute "map"; step Guarded Pure_compute "unwrap_or_else";
      step Guarded Pure_compute "to_string"; step Guarded Desktop_session
      "quote_windows_arg"; step Guarded Pure_compute "to_wide"; step Guarded
      Pure_compute "zeroed"; step Guarded Parse_validate "as_ptr"; step
      Guarded Parse_validate "is_some"; step Guarded Parse_validate
      "as_mut_ptr"; step Guarded Pure_compute "null"; step Guarded
      Pure_compute "then"; step Guarded Pure_compute "into"; step Fatal
      Parse_validate "verify_registered_core_runner"; step Fatal Connect_dial
      "connect_pipe_with_timeout"; step Fatal Write_io "send_spawn_request";
      step Fatal Read_io "read_spawn_ready"; step Guarded Audit_log
      "debug_log" ]
    ~literals:[ "codex-command-runner.exe"; "{} {} {}"; "--pipe-in={pipe_in_name}"; "--pipe-out={pipe_out_name}"; "."; "pipe-in"; "pipe-out"; "registered_core_runner_ready pid={expected_runner_pid} package_verified=true pipes_authenticated=true" ]
    ~constants:[ "0"; "1" ]
    ~control:[ Try_propagate; Early_return ]
    ~body_lines:128 state

(* windows-sandbox-rs/src/unified_exec/mod.rs :: spawn_windows_sandbox_session_elevated_for_permission_profile (23 body lines) *)
let spawn_windows_sandbox_session_elevated_for_permission_profile state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/mod.rs" ~fn_name:"spawn_windows_sandbox_session_elevated_for_permission_profile"
    ~signature:"fn spawn_windows_sandbox_session_elevated_for_permission_profile( permission_profile: &PermissionProfile, workspace_roots: &[AbsolutePathBuf], codex_home: &Path, command: Vec<String>, cwd: &Path, env_map: HashMap<String, String>, proxy_enforced: bool, network_proxy_restricting_sid: Option<String>, timeout_ms: Option<u64>, read_roots_override: Option<&[PathBuf]>, read_roots_include_platform_default"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Spawn_process
      "spawn_windows_sandbox_session_elevated_for_permission_profile" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:23 state

(* windows-sandbox-rs/src/unified_exec/backends/elevated.rs :: spawn_runner_transport_with_retry (30 body lines) *)
let spawn_runner_transport_with_retry state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/elevated.rs" ~fn_name:"spawn_runner_transport_with_retry"
    ~signature:"fn spawn_runner_transport_with_retry<T>( sandbox_creds: SandboxCreds, request: &RunnerTransportRequest, mut spawn: impl FnMut(&Path, &Path, &SandboxCreds, Option<&Path>, SpawnRequest) -> Result<T>, refresh: impl FnOnce( &ResolvedWindowsSandboxPermissions, &Path, &HashMap<String, String>, &Path, Option<&[PathBuf]>, bool, Option<&[PathBuf]>, &[PathBuf], &[PathBuf], bool, crate::WindowsSandboxProxySe"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Spawn_process "retry_runner_spawn_once"; step Guarded
      Spawn_process "spawn"; step Guarded Parse_validate "as_deref"; step
      Guarded Pure_compute "clone"; step Guarded Pure_compute "refresh" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:30 state

(* windows-sandbox-rs/src/unified_exec/backends/elevated.rs :: spawn_runner_transport_task (50 body lines) *)
let spawn_runner_transport_task state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/elevated.rs" ~fn_name:"spawn_runner_transport_task"
    ~signature:"fn spawn_runner_transport_task( sandbox_creds: SandboxCreds, request: RunnerTransportRequest, ) -> Result<RunnerTransport>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Spawn_process "spawn_blocking"; step Guarded Parse_validate
      "is_none"; step Guarded Pure_compute "then"; step Guarded Pure_compute
      "elevated"; step Guarded Pure_compute "clone"; step Fatal Parse_validate
      "as_deref"; step Fatal Pure_compute "transpose"; step Guarded
      Spawn_process "spawn_runner_transport_with_retry"; step Fatal
      Spawn_process "spawn_runner_transport"; step Fatal Parse_validate
      "as_ref"; step Fatal Pure_compute "map_err"; step Fatal Pure_compute
      "anyhow" ]
    ~literals:[ "runner handshake task failed: {err}" ]
    ~constants:[]
    ~control:[ Try_propagate ]
    ~body_lines:50 state

(* windows-sandbox-rs/src/unified_exec/backends/elevated.rs :: spawn_windows_sandbox_session_elevated_for_permission_profile (110 body lines) *)
let spawn_windows_sandbox_session_elevated_for_permission_profile_2 state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/elevated.rs" ~fn_name:"spawn_windows_sandbox_session_elevated_for_permission_profile"
    ~signature:"fn spawn_windows_sandbox_session_elevated_for_permission_profile( permission_profile: &PermissionProfile, workspace_roots: &[AbsolutePathBuf], codex_home: &Path, command: Vec<String>, cwd: &Path, mut env_map: HashMap<String, String>, proxy_enforced: bool, network_proxy_restricting_sid: Option<String>, proxy_settings_mode: crate::WindowsSandboxProxySettingsMode, timeout_ms: Option<u64>, read_roots_"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "iter"; step Guarded Pure_compute "map"; step
      Fatal File_io "try_from_permission_profile_for_workspace_roots"; step
      Fatal Spawn_process "prepare_elevated_spawn_context_for_permissions";
      step Fatal Pure_compute "clone"; step Guarded File_io "to_path_buf";
      step Guarded Pure_compute "to_vec"; step Fatal Spawn_process
      "spawn_runner_transport_task"; step Guarded Pure_compute "let"; step
      Guarded File_io "into_files"; step Guarded Write_io
      "start_runner_pipe_writer"; step Guarded Write_io
      "start_runner_stdin_writer"; step Guarded Pure_compute "new"; step
      Guarded Write_io "send"; step Guarded Pure_compute "default"; step
      Guarded Read_io "start_runner_stdout_reader"; step Guarded
      Parse_validate "as_ref"; step Guarded Spawn_process
      "finish_driver_spawn"; step Guarded Pure_compute "make_runner_resizer" ]
    ~literals:[]
    ~constants:[ "128"; "256" ]
    ~control:[ Try_propagate ]
    ~body_lines:110 state

(* windows-sandbox-rs/src/unified_exec/backends/legacy.rs :: spawn_output_reader (7 body lines) *)
let spawn_output_reader state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/legacy.rs" ~fn_name:"spawn_output_reader"
    ~signature:"fn spawn_output_reader( output_read: HANDLE, output_tx: broadcast::Sender<Vec<u8>>, ) -> std::thread::JoinHandle<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Accept_serve "from_raw_handle"; step Guarded Accept_serve
      "read_handle_loop"; step Guarded Write_io "send"; step Guarded
      Pure_compute "to_vec" ]
    ~literals:[]
    ~constants:[]
    ~control:[]
    ~body_lines:7 state

(* windows-sandbox-rs/src/unified_exec/backends/legacy.rs :: spawn_input_writer (20 body lines) *)
let spawn_input_writer state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/legacy.rs" ~fn_name:"spawn_input_writer"
    ~signature:"fn spawn_input_writer( input_write: Option<HANDLE>, mut writer_rx: mpsc::Receiver<Vec<u8>>, normalize_newlines: bool, ) -> tokio::task::JoinHandle<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "map"; step Guarded Accept_serve
      "from_raw_handle"; step Guarded Spawn_process "spawn_blocking"; step
      Guarded Pure_compute "default"; step Guarded Read_io "blocking_recv";
      step Guarded Pure_compute "normalize"; step Guarded Accept_serve
      "write_all_handle"; step Guarded Accept_serve "as_raw_handle"; step
      Guarded Parse_validate "is_err" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat ]
    ~body_lines:20 state

(* windows-sandbox-rs/src/unified_exec/backends/windows_common.rs :: start_runner_pipe_writer (11 body lines) *)
let start_runner_pipe_writer state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/windows_common.rs" ~fn_name:"start_runner_pipe_writer"
    ~signature:"fn start_runner_pipe_writer( mut pipe_write: File, ) -> std::sync::mpsc::Sender<FramedMessage>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "let"; step Guarded Spawn_process
      "spawn_blocking"; step Guarded Read_io "recv"; step Guarded Write_io
      "write_frame"; step Guarded Parse_validate "is_err" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat ]
    ~body_lines:11 state

(* windows-sandbox-rs/src/unified_exec/backends/windows_common.rs :: start_runner_stdin_writer (31 body lines) *)
let start_runner_stdin_writer state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/windows_common.rs" ~fn_name:"start_runner_stdin_writer"
    ~signature:"fn start_runner_stdin_writer( mut writer_rx: mpsc::Receiver<Vec<u8>>, outbound_tx: std::sync::mpsc::Sender<FramedMessage>, normalize_newlines: bool, stdin_open: bool, ) -> tokio::task::JoinHandle<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Spawn_process "spawn_blocking"; step Guarded Pure_compute
      "default"; step Guarded Read_io "blocking_recv"; step Guarded
      Pure_compute "normalize"; step Guarded Pure_compute "encode_bytes"; step
      Guarded Write_io "send"; step Guarded Parse_validate "is_err" ]
    ~literals:[]
    ~constants:[]
    ~control:[ Loop_repeat ]
    ~body_lines:31 state

(* windows-sandbox-rs/src/unified_exec/backends/windows_common.rs :: start_runner_stdout_reader (59 body lines) *)
let start_runner_stdout_reader state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/windows_common.rs" ~fn_name:"start_runner_stdout_reader"
    ~signature:"fn start_runner_stdout_reader( mut pipe_read: File, stdout_tx: broadcast::Sender<Vec<u8>>, stderr_tx: Option<broadcast::Sender<Vec<u8>>>, exit_tx: oneshot::Sender<i32>, )"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Spawn_process "spawn"; step Guarded Read_io "read_frame";
      step Guarded Write_io "send_runner_error"; step Guarded Parse_validate
      "as_ref"; step Guarded Pure_compute "decode_bytes"; step Guarded
      Write_io "send"; step Guarded Write_io "record_command"; step Guarded
      Pure_compute "map_or" ]
    ~literals:[ "runner pipe closed before exit"; "runner read failed: {err}" ]
    ~constants:[ "1" ]
    ~control:[ Branch_match; Loop_repeat ]
    ~body_lines:59 state

(* windows-sandbox-rs/src/unified_exec/backends/windows_common.rs :: make_runner_resizer (15 body lines) *)
let make_runner_resizer state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/windows_common.rs" ~fn_name:"make_runner_resizer"
    ~signature:"fn make_runner_resizer( outbound_tx: std::sync::mpsc::Sender<FramedMessage>, ) -> Box<dyn FnMut(TerminalSize) -> Result<()> + Send>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Pure_compute "new"; step Guarded Write_io "send"; step
      Guarded Pure_compute "map_err"; step Guarded Pure_compute "anyhow" ]
    ~literals:[ "runner resize pipe closed" ]
    ~constants:[]
    ~control:[]
    ~body_lines:15 state

(* windows-sandbox-rs/src/unified_exec/backends/windows_common.rs :: send_runner_error (8 body lines) *)
let send_runner_error state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/unified_exec/backends/windows_common.rs" ~fn_name:"send_runner_error"
    ~signature:"fn send_runner_error( message: &str, stdout_tx: &broadcast::Sender<Vec<u8>>, stderr_tx: Option<&broadcast::Sender<Vec<u8>>>, )"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "into_bytes"; step Guarded Write_io "send" ]
    ~literals:[ "runner error: {message}\n" ]
    ~constants:[]
    ~control:[]
    ~body_lines:8 state

(* windows-sandbox-rs/src/uninstall_windows/firewall.rs :: cleanup_firewall_rules (24 body lines) *)
let cleanup_firewall_rules state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/uninstall_windows/firewall.rs" ~fn_name:"cleanup_firewall_rules"
    ~signature:"fn cleanup_firewall_rules() -> Result<()>"
    ~execution_class:Platform_windows
    ~steps:
      [ step Fatal Error_wording "context"; step Guarded Pure_compute "new";
      step Guarded Pure_compute "from"; step Guarded Pure_compute "push"; step
      Guarded Parse_validate "is_empty"; step Guarded Pure_compute "anyhow";
      step Guarded Wait_process "join" ]
    ~literals:[ "access firewall policy for sandbox uninstall"; "access sandbox firewall rules"; "codex_sandbox_offline_block_outbound"; "codex_sandbox_offline_block_inbound"; "codex_sandbox_offline_block_loopback_tcp"; "codex_sandbox_offline_block_loopback_udp"; "codex_sandbox_offline_allow_loopback_proxy"; "remove sandbox firewall rule {name}: {error}"; "; " ]
    ~constants:[]
    ~control:[ Loop_repeat; Try_propagate ]
    ~body_lines:24 state

(* windows-sandbox-rs/src/uninstall_windows/processes.rs :: is_sandbox_user (6 body lines) *)
let is_sandbox_user state =
  make_plan
    ~upstream:"windows-sandbox-rs/src/uninstall_windows/processes.rs" ~fn_name:"is_sandbox_user"
    ~signature:"fn is_sandbox_user(users: &DisabledSandboxUsers, sid: *mut c_void) -> bool"
    ~execution_class:Platform_windows
    ~steps:
      [ step Guarded Parse_validate "is_null"; step Guarded Acl_security "sids";
      step Guarded Pure_compute "any"; step Guarded Parse_validate "as_ptr" ]
    ~literals:[]
    ~constants:[ "0" ]
    ~control:[]
    ~body_lines:6 state

let group_count = 59
let all_plans state =
  [ ssh_config_dependency_paths state ; visit_config state ; include_paths state ; profile_path_arg state ; spawn_input_forwarder state ; spawn_output_forwarder state ; as_ptr state ; create_token_with_caps_user_and_additional_restrictions_from state ; create_token_with_caps_from state ; clean_up_legacy_windows_sandbox state ; clean_up_packaged_windows_sandbox state ; prepare_packaged_windows_sandbox_cleanup_with_retained_tokens state ; install_wfp_filters_for_account state ; delete_filters state ; remove_wfp_filters state ; begin_transaction state ; for_account state ; ensure_provider state ; ensure_sublayer state ; add_filter state ; delete_filter_if_present state ; set_local_user_flags state ; protect_workspace_codex_dir state ; protect_workspace_agents_dir state ; protect_workspace_subdir state ; run_windows_sandbox_wrapper_args state ; run_windows_sandbox_wrapper_request state ; create_cwd_junction state ; load_library_w state ; free_library state ; load_library state ; access_was_denied state ; probe_path state ; create_conpty state ; encode_bytes state ; decode_bytes state ; read_frame state ; is_refreshable_windows_error state ; command_targets_windows_apps state ; is_refreshable_sandbox_creds_error state ; send_spawn_request state ; read_spawn_ready state ; into_files state ; try_take_completed_connect_result state ; connect_pipe_with_timeout state ; spawn_runner_transport state ; spawn_windows_sandbox_session_elevated_for_permission_profile state ; spawn_runner_transport_with_retry state ; spawn_runner_transport_task state ; spawn_windows_sandbox_session_elevated_for_permission_profile_2 state ; spawn_output_reader state ; spawn_input_writer state ; start_runner_pipe_writer state ; start_runner_stdin_writer state ; start_runner_stdout_reader state ; make_runner_resizer state ; send_runner_error state ; cleanup_firewall_rules state ; is_sandbox_user state ]

let group_complete state =
  group_is_complete group_count (all_plans state)
