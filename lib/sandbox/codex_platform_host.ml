(* Platform spawn host-execution semantics, round 9 (sandbox
   side): the mechanism layer behind the round-8 live-wiring
   arms -- macOS seatbelt host execution (OCCX-057), Windows
   restricted-token / elevated / MXC host execution (OCCX-058:
   setup, ACL, token, desktop mechanism order and error
   wording), MXC native/policy/transport internals, arg0
   PATH-alias filesystem mechanics, tree-sitter grammar binding
   semantics (sandbox consumption side), and the sandbox-side
   registration semantics for the bin/main section-1 dispatch
   table. Nothing here forks, execs, spawns, opens a token,
   touches an ACL/desktop, or calls a platform API: 12h hard
   rule to 2026-12-24 07:36 CST, transcription only, no
   network/login/dialogue testing, no debugging, P2 arms are
   never executed on this Linux host. Every host step is a
   first-failure decision over named step outcomes, so the
   integrator/platform pass can wire real syscalls behind the
   exact upstream order and wording.

   Upstream (openai/codex 52baeae):
   - codex-rs/sandboxing/src/seatbelt.rs (Seatbelt::prepare,
     MacosSeatbeltProfile, MACOS_PATH_TO_SEATBELT_EXECUTABLE,
     SeatbeltPreparationError)
   - codex-rs/windows-sandbox-rs/src/setup.rs (sandbox dirs,
     SetupMarker/SandboxUsersFile, run_setup_singleflight,
     run_elevated_setup{,_inner,_with_proxy_settings},
     run_elevated_provisioning_setup{,_with_retained_handles},
     run_setup_refresh{,_inner,_payload}, run_setup_exe{,_payload},
     find_setup_exe{,_for_current_exe}, verify_setup_completed,
     report_helper_failure, is_elevated, gather_*_roots,
     build_payload_*, offline proxy settings, quote_arg)
   - codex-rs/windows-sandbox-rs/src/acl.rs (acl_api_result,
     path_mask_allows, standard-user mutation allow, trusted
     owner, write-ACE refresh, deny ACE scopes)
   - codex-rs/windows-sandbox-rs/src/token.rs (world_sid,
     LocalSid, get_current_token_for_restriction, token_groups,
     logon SID, privilege adjust, restricted token creation,
     set_default_dacl)
   - codex-rs/windows-sandbox-rs/src/desktop.rs (DesktopPolicy
     elevated/legacy, LaunchDesktop prepare/open, shared private
     desktop cache, PrivateDesktop::create, DESKTOP_* masks)
   - codex-rs/windows-sandbox-rs/src/spawn_prep.rs
     (prepare_spawn_context_common, prepare_legacy_*,
     prepare_elevated_spawn_context_for_permissions,
     capability-root SIDs, legacy ACL rules)
   - codex-rs/mxc-sandbox/src/{native,transport,availability,
     windows,policy}.rs (launch/wait, env transport encode/
     decode, availability probe cache, prepare order, volume
     roots, implicit read roots, same_final_directory,
     platform_read_roots, PolicyError taxonomy, build_request
     order, materialize_temporary_paths/materialize_volume_roots,
     prune/expand volume roots)
   - codex-rs/arg0/src/lib.rs (prepare_path_env_var_with_aliases,
     prepare_path_entry_for_codex_aliases,
     validate_codex_home_for_aliases, prepare_aliases_in_home,
     windows_batch_executable_path, path_env_with_*,
     janitor_cleanup, try_lock_dir)
   - codex-rs/shell-command/{Cargo.toml,src/command_safety/
     powershell_tree_sitter.rs} + tree-sitter-bash consumption
     in dangerous-command lowering (grammar binding contract)
   - codex-rs/arg0/src/lib.rs arg0_dispatch order as the
     bin/main section-1 table (sandbox-side registration only;
     bin/main itself is integrator-owned)

   Reuse (iron rule): host_platform + spawn plan from
   Codex_platform_spawn, helper_arm + bin_main_wiring_table +
   classify order from Codex_platform_spawn_pipeline, seatbelt
   profile/policy text from Codex_seatbelt_windows, shell
   lowering reject wording from Codex_shell_lowering. ococ
   check: ococ has no seatbelt/windows/MXC/arg0-alias/tree-
   sitter code (pty.ml/tool_bash.ml/spawn_stubs.c carry
   opencode semantics, CONTRACT section 6); its C-stub/spawn/
   pty shape convention is the one sandbox_stubs.c already
   follows, and no ococ body is carried over here. *)

module P = Codex_platform_spawn
module L = Codex_platform_spawn_pipeline

type host_platform = P.host_platform =
  | Host_linux
  | Host_macos
  | Host_windows

(* Generic first-failure fold shared by every host mechanism
   below: upstream host code is `?`-chained, so the first
   failing step's wording is the whole error and later steps
   never run. [steps] pairs each step with its outcome. *)
let first_failure steps =
  let rec go = function
    | [] -> Ok ()
    | (_, Ok ()) :: rest -> go rest
    | (_, Error e) :: _ -> Error e
  in
  go steps

let step_names steps = List.map fst steps

(* ================================================================= *)
(* 1. macOS seatbelt host execution (OCCX-057)                       *)
(*    sandboxing/src/seatbelt.rs Seatbelt::prepare. The profile    *)
(*    text assembly itself lives in Codex_seatbelt_windows; here   *)
(*    is the host mechanism: operation -> profile kind, command    *)
(*    take/replace, error mapping, and the plain-spawn handoff.    *)
(* ================================================================= *)

(* Only /usr/bin/sandbox-exec is ever considered, never a PATH
   lookup: a tampered /usr/bin already implies root. *)
let seatbelt_executable = "/usr/bin/sandbox-exec"
let seatbelt_path_lookup_forbidden = true

type seatbelt_operation =
  | Seatbelt_op_command
  | Seatbelt_op_inherited_terminal of string list (* allow_unix_sockets *)
  | Seatbelt_op_file_system_helper

type seatbelt_profile_kind =
  | Seatbelt_profile_process (* MacosSeatbeltProfile::Process, default *)
  | Seatbelt_profile_process_inherited_terminal
  | Seatbelt_profile_file_system_helper

(* Operation -> (profile, extra_allow_unix_sockets): sockets are
   forwarded only for the inherited-terminal operation; command
   and fs-helper pass the empty slice. *)
let seatbelt_profile_of_operation = function
  | Seatbelt_op_command -> (Seatbelt_profile_process, [])
  | Seatbelt_op_inherited_terminal sockets ->
      (Seatbelt_profile_process_inherited_terminal, sockets)
  | Seatbelt_op_file_system_helper ->
      (Seatbelt_profile_file_system_helper, [])

let seatbelt_profile_name = function
  | Seatbelt_profile_process -> "Process"
  | Seatbelt_profile_process_inherited_terminal ->
      "ProcessWithInheritedTerminal"
  | Seatbelt_profile_file_system_helper -> "FileSystemHelper"

(* SeatbeltPreparationError has exactly one variant at this
   baseline, FileSystem(String), Displayed verbatim; prepare
   maps it to SandboxTransformError::SeatbeltPreparation,
   whose Display prefixes the message (round-8 table). *)
type seatbelt_preparation_error = Seatbelt_prep_file_system of string

let seatbelt_preparation_error_to_string
    (Seatbelt_prep_file_system message) =
  message

let seatbelt_transform_error_prefix = "failed to prepare Seatbelt sandbox: "
let seatbelt_unavailable_error = "seatbelt sandbox is only available on macOS"

(* prepare() host order: (1) resolve runtime permissions from
   the permission profile, (2) pick profile+sockets by
   operation, (3) take exec.command (mem::take: the request is
   left empty while args are built, so a preparation failure
   does not restore the original command), (4) build
   sandbox-exec args (-p policy, -D bindings, --, command),
   (5) replace exec.command with
   ["/usr/bin/sandbox-exec"] ++ args. There is no session
   object, no daemon handshake, and no env/cwd rewrite in
   prepare: cwd and env ride the wrapped request unchanged,
   and enforcement happens when the plain spawn execs
   sandbox-exec, which applies the SBPL profile to itself
   before exec'ing the command (child processes inherit). *)
type seatbelt_prepare_step =
  | Seatbelt_step_resolve_runtime_permissions
  | Seatbelt_step_pick_profile
  | Seatbelt_step_take_command
  | Seatbelt_step_build_args
  | Seatbelt_step_replace_command

let seatbelt_prepare_steps =
  [ Seatbelt_step_resolve_runtime_permissions;
    Seatbelt_step_pick_profile;
    Seatbelt_step_take_command;
    Seatbelt_step_build_args;
    Seatbelt_step_replace_command ]

let seatbelt_prepare_step_name = function
  | Seatbelt_step_resolve_runtime_permissions ->
      "permission_profile.to_runtime_permissions()"
  | Seatbelt_step_pick_profile -> "match operation -> (profile, sockets)"
  | Seatbelt_step_take_command -> "std::mem::take(&mut exec.command)"
  | Seatbelt_step_build_args ->
      "create_seatbelt_command_args_with_profile"
  | Seatbelt_step_replace_command ->
      "exec.command = [/usr/bin/sandbox-exec] ++ args"

(* Off-macOS the backend is never constructed: selection
   yields the unavailable wording instead of a spawn attempt.
   On macOS a missing/tampered sandbox-exec surfaces as the
   plain spawn's exec error, not a preparation error. *)
let seatbelt_host_decision ~platform ~operation ~build_args =
  match platform with
  | Host_linux | Host_windows -> Error seatbelt_unavailable_error
  | Host_macos -> (
      let profile, sockets = seatbelt_profile_of_operation operation in
      match build_args ~profile ~sockets with
      | Error e ->
          Error
            (seatbelt_transform_error_prefix
            ^ seatbelt_preparation_error_to_string e)
      | Ok args -> Ok (seatbelt_executable :: args))

(* Host execution facts the platform pass must preserve:
   sandbox-exec is exec'd directly (no shell), stdin/stdout/
   stderr and the process group are the wrapped request's, a
   profile violation kills/denies inside the child (no parent
   callback), and exit status is the command's own status
   propagated through sandbox-exec. *)
let seatbelt_host_facts =
  [ "direct exec of /usr/bin/sandbox-exec, never PATH lookup";
    "no shell between spawn and sandbox-exec";
    "cwd/env/stdio/process-group from the wrapped request, unchanged";
    "SBPL applied by sandbox-exec to itself, inherited by children";
    "no session object, daemon, or parent violation callback";
    "exit status is the wrapped command's status" ]

(* ================================================================= *)
(* 2. Windows setup host mechanics (OCCX-058)                        *)
(*    windows-sandbox-rs/src/setup.rs. Setup provisions the        *)
(*    sandbox users/ACLs once (elevated helper), then refreshes    *)
(*    per-request roots; spawn only consumes the marker/users.     *)
(* ================================================================= *)

(* Directory layout under CODEX_HOME (sandbox_dir et al.). *)
let win_sandbox_dir_name = ".sandbox"
let win_sandbox_bin_dir_name = "bin"
let win_sandbox_secrets_dir_name = "secrets"
let win_setup_marker_filename = "setup_marker.json"
let win_sandbox_users_filename = "sandbox_users.json"
let win_setup_error_filename = "setup_error.json"

let win_sandbox_dir codex_home = codex_home ^ "\\" ^ win_sandbox_dir_name

let win_sandbox_bin_dir codex_home =
  win_sandbox_dir codex_home ^ "\\" ^ win_sandbox_bin_dir_name

let win_sandbox_secrets_dir codex_home =
  win_sandbox_dir codex_home ^ "\\" ^ win_sandbox_secrets_dir_name

let win_setup_marker_path codex_home =
  win_sandbox_dir codex_home ^ "\\" ^ win_setup_marker_filename

let win_sandbox_users_path codex_home =
  win_sandbox_dir codex_home ^ "\\" ^ win_sandbox_users_filename

(* SetupMarker / SandboxUsersFile are the on-disk contract
   between the elevated helper and later spawns: marker
   records completion/version, users file records the
   provisioned sandbox user records (name + SID). A spawn
   that finds no marker treats setup as not done. *)
type win_setup_marker = { marker_version : int; marker_completed : bool }

type win_sandbox_user_record = { user_name : string; user_sid : string }

(* Singleflight: concurrent setup requests for the same key
   share one flight; waiters receive the leader's result,
   errors are shared by message (SharedSetupError formats
   "{error:#}" and re-raises anyhow!(message)), and a flight
   that completes without a result is itself an error. *)
let win_setup_flight_no_result_error =
  "setup flight completed without a result"

type win_setup_flight_outcome =
  | Flight_leader_ran of (unit, string) result
  | Flight_waiter_shared of (unit, string) result
  | Flight_completed_without_result

let win_setup_flight_result = function
  | Flight_leader_ran r -> r
  | Flight_waiter_shared r -> r
  | Flight_completed_without_result ->
      Error win_setup_flight_no_result_error

(* is_elevated: CheckTokenMembership against the builtin
   administrators SID; failure wording is verbatim. *)
let win_check_token_membership_error code =
  Printf.sprintf "CheckTokenMembership failed: %d" code

let win_elevation_state_error err =
  Printf.sprintf "failed to determine elevation state: %s" err

let win_create_sandbox_dir_error dir err =
  Printf.sprintf "failed to create sandbox dir %s: %s" dir err

(* run_elevated_setup_inner order: validate the elevated
   filesystem policy for the command cwd FIRST (before any
   directory is created), create the sandbox dir, determine
   elevation, build the payload (roots/deny paths/proxy
   settings), then run the setup exe (elevated via
   ShellExecuteExW when not already elevated). *)
type win_elevated_setup_step =
  | Setup_step_validate_policy
  | Setup_step_create_sandbox_dir
  | Setup_step_determine_elevation
  | Setup_step_build_payload
  | Setup_step_run_setup_exe

let win_elevated_setup_steps =
  [ Setup_step_validate_policy;
    Setup_step_create_sandbox_dir;
    Setup_step_determine_elevation;
    Setup_step_build_payload;
    Setup_step_run_setup_exe ]

let win_elevated_setup_step_name = function
  | Setup_step_validate_policy ->
      "permissions.validate_elevated_filesystem_policy(command_cwd)"
  | Setup_step_create_sandbox_dir -> "create_dir_all(sandbox_dir)"
  | Setup_step_determine_elevation -> "is_elevated()"
  | Setup_step_build_payload ->
      "build_payload_roots/deny_write/deny_read + proxy settings"
  | Setup_step_run_setup_exe -> "run_setup_exe(payload, needs_elevation)"

(* Provisioning variant: same dir+elevation preamble, but if
   already elevated it provisions in-process (retained-handle
   variant keeps helper handles open across the call);
   otherwise it still delegates to the setup exe. *)
let win_provisioning_in_process_when_elevated = true

(* run_setup_exe / run_setup_exe_payload: serialize the
   elevation payload (base64), clear setup_error.json before
   launch, launch the helper (direct spawn when elevated,
   ShellExecuteExW runas otherwise), wait, then verify:
   nonzero exit -> report_helper_failure reads
   setup_error.json; success -> verify_setup_completed
   (marker present) and clear setup_error.json again. *)
let win_serialize_payload_error err =
  Printf.sprintf "failed to serialize elevation payload: %s" err

let win_launch_setup_helper_error err =
  Printf.sprintf "failed to launch setup helper (non-elevated): %s" err

let win_shell_execute_setup_error code =
  Printf.sprintf "ShellExecuteExW failed to launch setup helper: %d" code

let win_setup_helper_exit_detail code =
  Printf.sprintf "setup helper exited with status %s" code

let win_setup_helper_exit_unreadable_error code err =
  Printf.sprintf
    "%s; failed to read setup_error.json: %s"
    (win_setup_helper_exit_detail code) err

let win_clear_setup_error_before_launch prefix err =
  Printf.sprintf
    "%s: failed to clear setup_error.json before launch: %s" prefix err

let win_clear_setup_error_after_success prefix err =
  Printf.sprintf
    "%s: failed to clear setup_error.json after success: %s" prefix err

(* Refresh path (run_setup_refresh{,_inner,_payload}): the
   per-request, non-elevated re-application of roots/ACLs.
   It opens the daily sandbox log first ("open daily sandbox
   log" is the context on failure), clears setup_error.json
   before launch, runs the refresh payload, logs the exit
   status line, and clears setup_error.json after success;
   failures are logged as "setup refresh: {message}" notes
   under the sandbox dir, not silently dropped. *)
let win_open_daily_log_context = "open daily sandbox log"
let win_setup_refresh_note message = Printf.sprintf "setup refresh: %s" message

let win_setup_refresh_exit_note status =
  Printf.sprintf "setup refresh: exited with status %s" status

type win_setup_refresh_step =
  | Refresh_step_open_daily_log
  | Refresh_step_clear_error_before
  | Refresh_step_run_payload
  | Refresh_step_verify_completed
  | Refresh_step_clear_error_after

let win_setup_refresh_steps =
  [ Refresh_step_open_daily_log;
    Refresh_step_clear_error_before;
    Refresh_step_run_payload;
    Refresh_step_verify_completed;
    Refresh_step_clear_error_after ]

(* Root gathering: read roots = canonicalized existing profile
   roots + helper read roots + permission read roots; write
   roots are filtered so the sandbox dir/bin/secrets subtrees
   can never become writable roots (filter_sensitive_write_
   roots prefix rule), and profile roots are resolved against
   the user profile prefix before payload construction. *)
let win_sensitive_write_root_prefixes codex_home =
  [ win_sandbox_dir codex_home ^ "\\";
    win_sandbox_bin_dir codex_home ^ "\\";
    win_sandbox_secrets_dir codex_home ^ "\\" ]

let win_write_root_is_sensitive ~codex_home root =
  List.exists
    (fun prefix ->
      String.length root >= String.length prefix
      && String.sub root 0 (String.length prefix) = prefix)
    (win_sensitive_write_root_prefixes codex_home)

(* Offline proxy settings ride the payload: ports are parsed
   from proxy env URLs (loopback_proxy_port_from_url) so the
   elevated helper can punch the same loopback exceptions;
   unparseable/non-loopback URLs contribute no port. *)
let win_loopback_proxy_port ~host ~port =
  if host = "127.0.0.1" || host = "localhost" || host = "::1" then
    port
  else None

(* quote_arg: Windows command-line quoting for the helper
   invocation (wrap in quotes, escape embedded quotes and
   trailing backslashes) -- same rule family as the ConPTY
   append_quoted transcribed in round 6. *)
let win_quote_arg arg =
  if arg = "" then "\"\""
  else if
    String.exists (fun c -> c = ' ' || c = '\t' || c = '"') arg
  then
    "\""
    ^ String.concat "\\\""
        (String.split_on_char '"' arg)
    ^ "\""
  else arg

(* find_setup_exe: the setup helper is located relative to the
   current executable (sibling helper binary), falling back
   to the current exe itself re-invoked in setup mode. *)
let win_setup_exe_candidates ~current_exe_dir =
  [ current_exe_dir ^ "\\codex-windows-sandbox-setup.exe";
    current_exe_dir ^ "\\codex.exe" ]

(* ================================================================= *)
(* 3. Windows ACL host mechanics (OCCX-058)                          *)
(*    windows-sandbox-rs/src/acl.rs. ACL edits are handle-based:   *)
(*    open target, inspect DACL, merge entries, write back; a      *)
(*    filesystem root is never an ACL target.                      *)
(* ================================================================= *)

let win_acl_api_error ~operation ~path ~code =
  Printf.sprintf "%s failed for %s: %d" operation path code

let win_acl_open_target_context path =
  Printf.sprintf "open ACL target %s" path

let win_acl_inspect_target_context path =
  Printf.sprintf "inspect ACL target %s" path

let win_acl_open_update_context =
  "open ACL target for update (READ_CONTROL | WRITE_DAC)"

let win_acl_open_root_only_context =
  "open ACL target for root-only update (MAXIMUM_ALLOWED)"

let win_acl_invalid_dacl_error path =
  Printf.sprintf "invalid DACL for %s" path

let win_acl_missing_owner_error path =
  Printf.sprintf "missing owner for %s" path

let win_set_entries_in_acl_error code =
  Printf.sprintf "SetEntriesInAclW failed: %d" code

let win_get_named_security_info_error code =
  Printf.sprintf "GetNamedSecurityInfoW failed: %d" code

let win_acl_open_deny_target_context path =
  Printf.sprintf "open deny ACL target %s" path

let win_acl_open_deny_update_context =
  "open deny ACL target for update (READ_CONTROL | WRITE_DAC)"

let win_acl_resolve_deny_target_context path =
  Printf.sprintf "resolve deny-read ACL target %s" path

let win_acl_open_profile_context = "open user profile for ACL update"

(* ACE scopes: an allow/deny entry applies to the object
   itself, its children, or both; refresh decisions compare
   existing write ACEs against the desired SID set
   (path_write_aces_need_refresh) so unchanged roots are not
   rewritten. Standard-user mutation allow and trusted-owner
   checks gate whether a path may be treated as protected. *)
type win_ace_scope = Ace_self | Ace_children | Ace_self_and_children

type win_deny_ace_kind = Deny_read | Deny_write

let win_acl_edit_steps =
  [ "open ACL target handle (no reparse follow)";
    "ensure handle is not a filesystem root";
    "read DACL + owner (GetNamedSecurityInfoW)";
    "merge EXPLICIT_ACCESS entries (SetEntriesInAclW)";
    "write DACL back on the same handle";
    "close handle; errors carry operation + path + code" ]

(* Root guard: ensure_handle_is_not_filesystem_root refuses
   to stamp ACEs on a drive root; volume-wide policy goes
   through deny/default rules instead. *)
let win_acl_root_refusal = "refusing to modify ACL of filesystem root"

(* ================================================================= *)
(* 4. Windows token host mechanics (OCCX-058)                        *)
(*    windows-sandbox-rs/src/token.rs. Restricted-token creation   *)
(*    is the legacy backend's core: duplicate the process token,   *)
(*    strip privileges/groups, add restricting SIDs, stamp a       *)
(*    logon-scoped default DACL.                                   *)
(* ================================================================= *)

(* CreateRestrictedToken flag bits, verbatim. *)
let win_disable_max_privilege = 0x01
let win_lua_token = 0x04
let win_write_restricted = 0x08
let win_generic_all = 0x10000000
let win_world_sid_type = 1 (* WinWorldSid *)
let win_se_group_logon_id = 0xC0000000
let win_owner_rights_sid = "S-1-3-4"

(* Desired access when opening the current process token for
   restriction: duplicate + query + assign-primary +
   adjust-default + adjust-sessionid + adjust-privileges. *)
let win_token_for_restriction_access =
  [ "TOKEN_DUPLICATE"; "TOKEN_QUERY"; "TOKEN_ASSIGN_PRIMARY";
    "TOKEN_ADJUST_DEFAULT"; "TOKEN_ADJUST_SESSIONID";
    "TOKEN_ADJUST_PRIVILEGES" ]

let win_open_process_token_error code =
  Printf.sprintf "OpenProcessToken failed: %d" code

let win_create_well_known_sid_error code =
  Printf.sprintf "CreateWellKnownSid failed: %d" code

let win_invalid_sid_string_error sid =
  Printf.sprintf "invalid SID string: %s" sid

let win_invalid_token_group_size_error = "invalid token group size"
let win_logon_sid_missing_error = "Logon SID not present on token"

let win_lookup_privilege_error code =
  Printf.sprintf "LookupPrivilegeValueW failed: %d" code

let win_adjust_privileges_failed_error code =
  Printf.sprintf "AdjustTokenPrivileges failed: %d" code

let win_adjust_privileges_error code =
  Printf.sprintf "AdjustTokenPrivileges error %d" code

let win_no_capability_sids_error = "no capability SIDs provided"

let win_create_restricted_token_error code =
  Printf.sprintf "CreateRestrictedToken failed: %d" code

let win_set_default_dacl_error code =
  Printf.sprintf "SetTokenInformation(TokenDefaultDacl) failed: %d" code

(* world_sid uses the two-call CreateWellKnownSid sizing
   pattern (size query with null buffer, then fill); LocalSid
   owns a ConvertStringSidToSidW allocation freed with
   LocalFree on drop, and an unparseable string is the
   invalid-SID error above, never a null SID. *)
type win_sid_source =
  | Sid_world_well_known
  | Sid_from_string of string
  | Sid_logon_group (* SE_GROUP_LOGON_ID group on the token *)
  | Sid_capability of string (* per-root capability SID *)

(* token_groups: size query first, bounded by max_bytes
   (needed must be > 0 and <= max, else invalid-size error),
   then decode into owned (sid bytes, attributes) pairs --
   no pointers into the query buffer are retained, and
   membership is not filtered (deny-only groups included). *)
type win_token_group = { group_sid : string; group_attributes : int }

let win_token_groups_size_ok ~needed ~max_bytes =
  needed > 0 && needed <= max_bytes

let win_logon_sid_of_groups groups =
  match
    List.find_opt
      (fun g -> g.group_attributes land win_se_group_logon_id <> 0)
      groups
  with
  | Some g -> Ok g.group_sid
  | None -> Error win_logon_sid_missing_error

(* set_default_dacl: the new token's default DACL grants
   GENERIC_ALL to the creating logon SID and only
   READ_CONTROL to OWNER RIGHTS (S-1-3-4), suppressing the
   implicit WRITE_DAC the shared sandbox account would
   otherwise get as object owner -- a different logon of the
   same account cannot rewrite the DACL. Entries are built
   with SetEntriesInAclW (GRANT_ACCESS, no inheritance,
   TRUSTEE_IS_SID/UNKNOWN) and installed with
   SetTokenInformation(TokenDefaultDacl); the ACL is
   LocalFree'd on both paths. *)
type win_default_dacl_entry = {
  dacl_sid : win_sid_source;
  dacl_access : string;
  dacl_inheritance : int;
}

let win_default_dacl_entries =
  [ { dacl_sid = Sid_logon_group;
      dacl_access = "GENERIC_ALL (0x10000000)";
      dacl_inheritance = 0 };
    { dacl_sid = Sid_from_string win_owner_rights_sid;
      dacl_access = "READ_CONTROL";
      dacl_inheritance = 0 } ]

(* Restricted-token creation order: open current token ->
   read groups -> extract logon SID -> resolve capability
   SIDs (empty set is refused before any API call) ->
   CreateRestrictedToken(DISABLE_MAX_PRIVILEGE | LUA_TOKEN |
   WRITE_RESTRICTED, restricting SIDs = capability SIDs) ->
   adjust privileges -> set default DACL. The elevated
   backend instead logs on as the provisioned sandbox user
   and restricts that token; the legacy backend restricts
   the caller's own token in place. *)
type win_token_step =
  | Token_step_open_current
  | Token_step_read_groups
  | Token_step_extract_logon_sid
  | Token_step_resolve_capabilities
  | Token_step_create_restricted
  | Token_step_adjust_privileges
  | Token_step_set_default_dacl

let win_token_steps =
  [ Token_step_open_current;
    Token_step_read_groups;
    Token_step_extract_logon_sid;
    Token_step_resolve_capabilities;
    Token_step_create_restricted;
    Token_step_adjust_privileges;
    Token_step_set_default_dacl ]

let win_restricted_token_flags =
  win_disable_max_privilege lor win_lua_token lor win_write_restricted

let win_token_decision ~capability_sids steps =
  if capability_sids = [] then Error win_no_capability_sids_error
  else first_failure steps

(* ================================================================= *)
(* 5. Windows desktop host mechanics (OCCX-058)                      *)
(*    windows-sandbox-rs/src/desktop.rs. Commands run on a         *)
(*    private desktop so they cannot see/inject the user's         *)
(*    desktop; desktops are shared per (sandbox SID, policy).      *)
(* ================================================================= *)

let win_private_desktop_prefix = "CodexSandboxDesktop-"

(* DESKTOP_ALL_ACCESS is the union of the thirteen desktop
   rights; participants get all of it except WRITE_DAC,
   WRITE_OWNER and DELETE, so a sandboxed process can use
   the desktop but cannot re-ACL or destroy it. *)
let win_desktop_rights =
  [ "DESKTOP_READOBJECTS"; "DESKTOP_CREATEWINDOW";
    "DESKTOP_CREATEMENU"; "DESKTOP_HOOKCONTROL";
    "DESKTOP_JOURNALRECORD"; "DESKTOP_JOURNALPLAYBACK";
    "DESKTOP_ENUMERATE"; "DESKTOP_WRITEOBJECTS";
    "DESKTOP_SWITCHDESKTOP"; "DESKTOP_DELETE";
    "DESKTOP_READ_CONTROL"; "DESKTOP_WRITE_DAC";
    "DESKTOP_WRITE_OWNER" ]

let win_desktop_participant_excluded =
  [ "DESKTOP_WRITE_DAC"; "DESKTOP_WRITE_OWNER"; "DESKTOP_DELETE" ]

let win_desktop_cache_poisoned_error =
  "shared private desktop cache was poisoned"

let win_invalid_private_desktop_name_error = "invalid private desktop name"

let win_open_desktop_error code =
  Printf.sprintf "OpenDesktopW failed: %d" code

let win_create_shared_desktop_error err =
  Printf.sprintf "CreateDesktopW failed for shared private desktop: %s" err

let win_create_desktop_error err =
  Printf.sprintf "CreateDesktopW failed: %s" err

let win_grant_desktop_access_error err =
  Printf.sprintf "grant private desktop access: %s" err

let win_window_station_name_context = "get window station name"
let win_query_object_name_size_context = "query user object name size"
let win_read_object_name_context = "read user object name"

(* DesktopPolicy is the sharing key: write-capability mode,
   capability SID set, network enabled, proxy restricting
   SID, read roots (None = legacy unrestricted reads, which
   also changes desktop ACLs), write roots, deny-read and
   deny-write path sets. Two sessions share a desktop only
   when SID and the whole policy match. *)
type win_desktop_policy = {
  desktop_uses_write_capabilities : bool;
  desktop_capability_sids : string list;
  desktop_network_enabled : bool;
  desktop_proxy_restricting_sid : string option;
  desktop_read_roots : string list option;
  desktop_write_roots : string list;
  desktop_deny_read_paths : string list;
  desktop_deny_write_paths : string list;
}

(* Elevated policy construction order: fill the read-root
   override from gather_read_roots when absent (matching the
   complete override credential setup passes the ACL helper),
   build payload roots, parse capability SID strings, parse
   the proxy SID, plan deny-read ACL paths, canonicalize
   deny-write paths. Any SID parse failure aborts before a
   desktop is touched. *)
let win_desktop_policy_elevated_steps =
  [ "overrides.read_roots.get_or_insert_with(gather_read_roots)";
    "build_payload_roots(request, overrides, runtime)";
    "capability_sids -> sid_bytes_from_string (collect)";
    "network_proxy_restricting_sid -> sid_bytes_from_string";
    "plan_deny_read_acl_paths(overrides.deny_read_paths)";
    "build_payload_deny_write_paths + canonicalize_path" ]

(* Legacy policy: read_roots = None, write roots from
   compute_allow_paths_for_permissions, deny-write = allow-
   computation deny set + additional deny-write paths
   (canonicalized), capability SIDs = readonly SID (if any)
   chained with per-root write SIDs, proxy SID always None. *)
let win_desktop_policy_legacy_steps =
  [ "get_user_sid_bytes(security.h_token) -> sandbox SID string";
    "compute_allow_paths_for_permissions(permissions, cwd, env)";
    "capability SIDs = readonly_sid_str ++ write_root_sids";
    "read_roots = None (legacy unrestricted reads)";
    "deny_write = paths.deny ++ additional, canonicalized" ]

(* Shared-cache lookup: lock the process-wide map (poisoned
   lock is the cache-poisoned error), reuse the occupied
   entry's desktop name, or create a PrivateDesktop on a
   vacant entry. LaunchDesktop keeps the PrivateDesktop
   alive and carries the wide startup name
   "<window-station>\<desktop>" for STARTUPINFO.lpDesktop;
   the wrapper path instead receives the name by argv and
   opens it (open_private), validating the name first
   (invalid-name refusal) before OpenDesktopW. *)
type win_desktop_acquire =
  | Desktop_reused_shared of string
  | Desktop_created_shared of string
  | Desktop_opened_by_name of string

let win_desktop_name_valid name =
  String.length name > String.length win_private_desktop_prefix
  && String.sub name 0 (String.length win_private_desktop_prefix)
     = win_private_desktop_prefix

let win_desktop_open_decision ~name ~open_result =
  if not (win_desktop_name_valid name) then
    Error win_invalid_private_desktop_name_error
  else
    match open_result with
    | Ok () -> Ok (Desktop_opened_by_name name)
    | Error code -> Error (win_open_desktop_error code)

(* PrivateDesktop::create: random u128 suffix name
   "CodexSandboxDesktop-<hex>", CreateDesktopW with a
   security descriptor granting participant access to the
   sandbox/logon SIDs, failure wording split between the
   shared-cache path and the direct path above; the handle
   is CloseDesktop'd on drop, after children exit. *)
let win_private_desktop_name_of_random hex =
  win_private_desktop_prefix ^ hex

let win_desktop_create_steps =
  [ "name = CodexSandboxDesktop-<random u128 hex>";
    "build security descriptor (participant access grants)";
    "CreateDesktopW(name, flags=0, access=DESKTOP_ALL_ACCESS)";
    "grant private desktop access to sandbox/logon SIDs";
    "cache under (sandbox SID, DesktopPolicy); CloseDesktop on drop" ]

(* ================================================================= *)
(* 6. Windows spawn preparation order (OCCX-058)                     *)
(*    windows-sandbox-rs/src/spawn_prep.rs: common context, then   *)
(*    legacy (restricted caller token) or elevated (sandbox        *)
(*    user + setup) security, then ACL rules, then desktop.        *)
(* ================================================================= *)

let win_no_writable_root_capability_error =
  "workspace-write sandbox has no writable root capability SIDs"

let win_readonly_capability_sid_missing_error =
  "readonly capability SID string missing"

(* Common context: resolve permissions, cwd/env, allow/deny
   paths; backend-specific security is layered on top.
   Legacy order: capability roots from writable roots (a
   workspace-write policy with no writable-root capability
   SIDs is refused), readonly SID when no write capability,
   restricted token, legacy ACL rules (readonly capability
   SID string must be present when rules need it), null-
   device allow for workspace-write, private desktop.
   Elevated order: setup/refresh first, capability SIDs,
   sandbox-user token, ACL refresh, shared desktop by
   policy. Managed networking is refused on legacy before
   any of this (round-8 unified-exec table). *)
type win_spawn_prep_step =
  | Prep_step_common_context
  | Prep_step_capability_roots
  | Prep_step_token
  | Prep_step_acl_rules
  | Prep_step_null_device
  | Prep_step_desktop

let win_legacy_prep_steps =
  [ Prep_step_common_context;
    Prep_step_capability_roots;
    Prep_step_token;
    Prep_step_acl_rules;
    Prep_step_null_device;
    Prep_step_desktop ]

let win_elevated_prep_steps =
  [ Prep_step_common_context;
    Prep_step_capability_roots;
    Prep_step_token;
    Prep_step_acl_rules;
    Prep_step_desktop ]

let win_spawn_prep_decision ~workspace_write ~capability_root_sids
    ~readonly_sid_present ~needs_readonly_rules steps =
  if workspace_write && capability_root_sids = [] then
    Error win_no_writable_root_capability_error
  else if needs_readonly_rules && not readonly_sid_present then
    Error win_readonly_capability_sid_missing_error
  else first_failure steps

(* ================================================================= *)
(* 7. MXC native/policy/transport internals (OCCX-058)               *)
(*    mxc-sandbox/src/{availability,transport,windows,policy,      *)
(*    native}.rs. The helper process re-entered by argv1 prepares  *)
(*    a ContainerRequest from the transported command, then the    *)
(*    native SDK spawns it with inherited stdio + job ownership.   *)
(* ================================================================= *)

(* availability.rs: the ProcessContainer probe is cached in a
   OnceLock for the process lifetime; usable iff probe()
   succeeds, probe.error is None, and
   probes.base_container_api_present. A failed first probe is
   never retried in-process. *)
type mxc_probe = {
  probe_ok : bool;
  probe_has_error : bool;
  probe_base_container_api_present : bool;
}

let mxc_probe_usable p =
  p.probe_ok && not p.probe_has_error
  && p.probe_base_container_api_present

let mxc_availability_cached_once = true
let mxc_unavailable_error = "native MXC is unavailable on this Windows build"

(* transport.rs encode: on Windows the launcher first pins
   host-owned startup variables into the child env --
   SystemDrive and LOCALAPPDATA always, SystemRoot only when
   default_child_env (SDK profile defaults depend on the
   launcher's SystemRoot) -- each must be present and
   nonempty Unicode in the HOST env, existing case-insensitive
   duplicates in the child env are removed before insert;
   then the command JSON is environment_transport-encoded
   (bounded chunked env vars, round-8 launch-environment
   semantics). *)
let mxc_transport_host_keys ~default_child_env =
  [ "SystemDrive"; "LOCALAPPDATA" ]
  @ if default_child_env then [ "SystemRoot" ] else []

let mxc_transport_host_key_error key =
  Printf.sprintf "MXC requires nonempty Unicode host %s" key

let mxc_invalid_launcher_request_error = "invalid MXC launcher request"

(* transport.rs decode: decode_and_scrub removes the
   transport variables from the env map, JSON-parse failure
   is masked as the invalid-request wording (serde errors
   can quote payload values and are never printed), and when
   default_child_env is set the remaining env is cleared so
   the SDK applies user-profile defaults -- the transport
   itself proves an explicit child environment even when it
   ends up empty. *)
type mxc_decode_outcome = {
  decode_scrubbed_transport : bool;
  decode_env_cleared_for_defaults : bool;
}

let mxc_decode_outcome ~default_child_env =
  { decode_scrubbed_transport = true;
    decode_env_cleared_for_defaults = default_child_env }

(* windows.rs prepare() order: init runtime log from argv[2]
   codex_home when present -> log phase=prepare_request ->
   availability ensure -> read wrapper env rejecting non-
   Unicode names then values (lossy env is never inherited)
   -> transport decode (masked error) -> classify kind
   (fs_helper iff command is exactly [exe;
   --codex-run-as-fs-helper], else command) -> log
   phase=prepare_volumes kind= -> current_dir -> volume
   roots -> log phase=prepare_known_folders volumes=N ->
   platform read roots -> policy build_request with env as
   KEY=VALUE strings -> log phase=spawn prep_ms=. *)
type mxc_prepare_step =
  | Mxc_step_init_runtime_log
  | Mxc_step_availability
  | Mxc_step_read_env_unicode
  | Mxc_step_decode_transport
  | Mxc_step_classify_kind
  | Mxc_step_volume_roots
  | Mxc_step_platform_roots
  | Mxc_step_build_request

let mxc_prepare_steps =
  [ Mxc_step_init_runtime_log;
    Mxc_step_availability;
    Mxc_step_read_env_unicode;
    Mxc_step_decode_transport;
    Mxc_step_classify_kind;
    Mxc_step_volume_roots;
    Mxc_step_platform_roots;
    Mxc_step_build_request ]

let mxc_prepare_phase_log = function
  | Mxc_step_init_runtime_log -> None
  | Mxc_step_availability -> Some "phase=prepare_request"
  | Mxc_step_read_env_unicode -> None
  | Mxc_step_decode_transport -> None
  | Mxc_step_classify_kind -> Some "phase=prepare_volumes kind=<kind>"
  | Mxc_step_volume_roots -> None
  | Mxc_step_platform_roots ->
      Some "phase=prepare_known_folders volumes=<n>"
  | Mxc_step_build_request -> Some "phase=spawn prep_ms=<ms>"

let mxc_unicode_env_names_error =
  "MXC requires Unicode environment variable names"

let mxc_unicode_env_values_error =
  "MXC requires Unicode environment variable values"

let mxc_command_kind command =
  match command with
  | [ _; "--codex-run-as-fs-helper" ] -> "fs_helper"
  | _ -> "command"

let mxc_log_launch_line pid event = Printf.sprintf "MXC pid=%d %s" pid event

(* volume_roots: GetLogicalDrives mask (zero mask is an
   error carrying the OS error), drive roots A:\..Z:\ for
   set bits in order, then the ancestor root of policy cwd
   and command cwd appended unconditionally (an explicit UNC
   cwd has no drive letter and is absent from the mask;
   duplicates are tolerated downstream). *)
let mxc_enumerate_volumes_error err =
  Printf.sprintf "cannot enumerate Windows volumes: %s" err

let mxc_drive_roots_of_mask mask =
  let rec go i acc =
    if i >= 26 then List.rev acc
    else
      go (i + 1)
        (if mask land (1 lsl i) <> 0 then
           Printf.sprintf "%c:\\" (Char.chr (Char.code 'A' + i)) :: acc
         else acc)
  in
  go 0 []

(* implicit_read_roots: default reads cover local volumes
   plus cwd shares, not unrelated network shares -- a
   DRIVE_REMOTE root is kept only when policy cwd or command
   cwd starts with it. Explicit grants follow the normal
   policy path regardless. *)
let mxc_implicit_read_root_kept ~is_remote ~policy_cwd_under
    ~command_cwd_under =
  (not is_remote) || policy_cwd_under || command_cwd_under

(* same_final_directory: compare resolved NT names from
   handles opened with zero requested access +
   FILE_FLAG_BACKUP_SEMANTICS (works on directories denying
   metadata reads; SMB need not support FileIdInfo), buffer
   starts at 260 wide chars and grows to length+1.
   CompareStringOrdinal ignore-case: 0 = OS error, CSTR_EQUAL
   = same; differing names under \Device\HarddiskVolume<n>
   on both sides = distinct; anything else (share aliases
   across redirector namespaces) is Unsupported, never a
   guessed distinct. *)
let mxc_final_path_initial_buffer = 260

let mxc_directory_identity_unavailable_error =
  "directory identities are unavailable across these NT namespaces"

type mxc_same_directory =
  | Mxc_same_directory
  | Mxc_distinct_local_volumes
  | Mxc_identity_indeterminate of string

let mxc_same_directory_decision ~compare_result ~left_local_disk
    ~right_local_disk ~os_error =
  if compare_result = 0 then Error os_error
  else if compare_result = 2 (* CSTR_EQUAL *) then Ok Mxc_same_directory
  else if left_local_disk && right_local_disk then
    Ok Mxc_distinct_local_volumes
  else Error mxc_directory_identity_unavailable_error

(* platform_read_roots order: GetWindowsDirectoryW into a
   32768-wide buffer (length must be > 0 and < buffer),
   CoInitializeEx(MULTITHREADED) accepting RPC_E_CHANGED_MODE
   (guard uninitializes only when this call initialized),
   then FOLDERID_ProgramFiles, ProgramFilesX86, ProgramData
   via SHGetKnownFolderPath -- any failure is fatal with the
   HRESULT, CoTaskMemFree on both paths. *)
let mxc_windows_dir_buffer = 32768
let mxc_cannot_locate_windows_dir_error = "cannot locate the Windows directory"

let mxc_cannot_init_com_error hresult =
  Printf.sprintf "cannot initialize COM: HRESULT %#010x" hresult

let mxc_cannot_locate_platform_dir_error hresult =
  Printf.sprintf
    "cannot locate required Windows platform directory: HRESULT %#010x"
    hresult

let mxc_known_folder_order =
  [ "FOLDERID_ProgramFiles"; "FOLDERID_ProgramFilesX86";
    "FOLDERID_ProgramData" ]

(* policy.rs PolicyError taxonomy, Display verbatim. *)
type mxc_policy_error =
  | Mxc_empty_command
  | Mxc_relative_policy_cwd
  | Mxc_relative_command_cwd
  | Mxc_unsupported_symbolic_path
  | Mxc_non_unicode_command_cwd
  | Mxc_non_unicode_policy_path
  | Mxc_policy_resolution of string
  | Mxc_enumerate_volume of string * string (* path, source *)
  | Mxc_indeterminate_volume_alias of string * string
  | Mxc_conflicting_volume_denial of string * string
  | Mxc_path_io of string (* transparent *)
  | Mxc_command_line of string (* transparent *)

let mxc_policy_error_to_string = function
  | Mxc_empty_command -> "MXC command must not be empty"
  | Mxc_relative_policy_cwd ->
      "MXC requires an absolute policy working directory"
  | Mxc_relative_command_cwd ->
      "MXC requires an absolute command working directory"
  | Mxc_unsupported_symbolic_path ->
      "MXC policy contains an unresolved symbolic filesystem path"
  | Mxc_non_unicode_command_cwd ->
      "MXC requires a Unicode command working directory"
  | Mxc_non_unicode_policy_path ->
      "MXC requires Unicode filesystem policy paths"
  | Mxc_policy_resolution msg -> msg
  | Mxc_enumerate_volume (path, source) ->
      Printf.sprintf "enumerate MXC volume %s: %s" path source
  | Mxc_indeterminate_volume_alias (volume, restriction) ->
      Printf.sprintf
        "cannot determine whether writable MXC volume %s aliases \
         restricted directory %s"
        volume restriction
  | Mxc_conflicting_volume_denial (volume, denial) ->
      Printf.sprintf "writable MXC volume %s is also denied through %s"
        volume denial
  | Mxc_path_io msg -> msg
  | Mxc_command_line msg -> msg

(* materialize_temporary_paths: TEMP/TMP are read from the
   FILTERED command env (case-insensitive names, last wins,
   only absolute values kept, TEMP before TMP); Tmpdir
   entries expand to those paths, SlashTmp entries are
   dropped (/tmp has no meaning on the Windows executor),
   everything else passes through. *)
let mxc_temp_env_keys = [ "TEMP"; "TMP" ]

type mxc_special_path =
  | Mxc_special_tmpdir
  | Mxc_special_slash_tmp
  | Mxc_special_root
  | Mxc_special_other

let mxc_materialize_temp_entry ~special ~temp_paths =
  match special with
  | Mxc_special_tmpdir -> temp_paths
  | Mxc_special_slash_tmp -> []
  | Mxc_special_root | Mxc_special_other -> [ "<unchanged>" ]

(* Deny-parent preparation (windows only, before deny globs
   and volume grants expand): for each unreadable root, a
   parent component equal (trimming trailing '.'/' ',
   case-insensitive) to .chatgptcreated is refused as
   reserved; missing ancestors are created shallow-first
   (AlreadyExists+is_dir is tolerated), each created
   directory is marked with a .chatgptcreated sentinel file
   (create_new); sentinel failure removes the just-created
   directory so preparation stays retryable. *)
let mxc_reserved_dir_name = ".chatgptcreated"

let mxc_deny_reserved_name_error path =
  Printf.sprintf "MXC deny path %s uses the reserved directory name %s"
    path mxc_reserved_dir_name

let mxc_deny_parent_create_error dir err =
  Printf.sprintf
    "MXC currently requires deny paths to have existing parent \
     directories. Could not create %s: %s. Create this directory \
     manually or correct the path/permissions, then retry."
    dir err

let mxc_sentinel_create_error sentinel err =
  Printf.sprintf "cannot create MXC directory sentinel %s: %s" sentinel
    err

(* build_request first-failure order: empty command ->
   inherited metadata (unsupported symbolic) -> relative
   policy cwd -> relative command cwd -> materialize temp
   paths -> deny-parent preparation -> volume/read-volume
   materialization -> resolve enforcement or symbolic-root
   branch -> collect write/read/deny/carveouts -> platform
   defaults -> retain overlaps -> prune unavailable volume
   roots -> expand volume roots -> retain again -> managed-
   network validation -> network/ui/containment assembly ->
   env KEY=VALUE split -> unicode path conversion ->
   command-line construction (cmd-script line wins over
   argv quoting). *)
type mxc_build_step =
  | Mxc_build_empty_command
  | Mxc_build_inherited_metadata
  | Mxc_build_relative_cwds
  | Mxc_build_temp_paths
  | Mxc_build_deny_parents
  | Mxc_build_volume_materialize
  | Mxc_build_resolve_roots
  | Mxc_build_collect_grants
  | Mxc_build_prune_expand_volumes
  | Mxc_build_network_validate
  | Mxc_build_env_split
  | Mxc_build_unicode_paths
  | Mxc_build_command_line

let mxc_build_steps =
  [ Mxc_build_empty_command;
    Mxc_build_inherited_metadata;
    Mxc_build_relative_cwds;
    Mxc_build_temp_paths;
    Mxc_build_deny_parents;
    Mxc_build_volume_materialize;
    Mxc_build_resolve_roots;
    Mxc_build_collect_grants;
    Mxc_build_prune_expand_volumes;
    Mxc_build_network_validate;
    Mxc_build_env_split;
    Mxc_build_unicode_paths;
    Mxc_build_command_line ]

let mxc_build_decision ~command_empty ~inherited_metadata
    ~policy_cwd_absolute ~command_cwd_absolute steps =
  if command_empty then Error Mxc_empty_command
  else if inherited_metadata then Error Mxc_unsupported_symbolic_path
  else if not policy_cwd_absolute then Error Mxc_relative_policy_cwd
  else if not command_cwd_absolute then Error Mxc_relative_command_cwd
  else
    match first_failure steps with
    | Ok () -> Ok ()
    | Error e -> Error (Mxc_policy_resolution e)

(* materialize_volume_roots: :root Read entries expand to
   implicit-read volumes only; :root write/deny entries
   expand to every executor volume; ProjectRoots/Tmpdir/
   SlashTmp reaching this stage are unsupported-symbolic
   (temp paths were materialized earlier); Minimal/
   InheritedMetadata/Unknown and concrete/glob entries pass
   through. A symbolic root deny sets the default on every
   volume and is NOT expanded into ACL targets (that would
   mask narrower grants and probe disconnected drives). *)
let mxc_root_expansion ~access_is_read ~implicit_read_volumes
    ~all_volumes =
  if access_is_read then implicit_read_volumes else all_volumes

(* Grant collection rules: full-disk-write adds every volume
   root plus explicit writable share grants outside the
   enumerated volumes; read grants keep declared spelling
   (canonicalizing a read-only junction could collapse it
   into a writable drive), only when readable and not
   writable; drive-root denies are re-added explicitly;
   carveouts = read-only subpaths + protected metadata names
   under writable roots, re-granted read only where already
   readable; read retains drop write/deny overlaps except
   carveouts, then write retains drop carveout/deny, then
   read retains drop write/deny again (one effective mode
   per path identity reaches the native API). *)
let mxc_grant_collection_rules =
  [ "full_disk_write: write += volume roots + explicit share grants";
    "read: declared spelling, readable && !writable only";
    "deny: resolver output + explicit drive-root denies";
    "carveouts: read_only_subpaths + protected metadata names";
    "read retain: (!write || carveout) && !deny";
    "write retain after expand: !carveout && !deny";
    "read retain again: !write && !deny" ]

(* prune_unavailable_volume_roots: non-volume paths always
   stay; a volume root stays when listable, or when the
   list error is PermissionDenied or not an inaccessible-
   volume error (an unlistable root can still expose known
   children; restrictions and alias comparison still apply). *)
let mxc_volume_root_kept ~is_volume ~listable ~permission_denied
    ~inaccessible_volume =
  if not is_volume then true
  else if listable then true
  else permission_denied || not inaccessible_volume

(* expand_volume_roots: writable volume-root grants are
   nonrecursive in MXC, so each root's CURRENT immediate
   children snapshot as recursive grants (a child created
   later directly under the root is not granted; junction
   targets are still enforced at access time). Before
   expanding, a volume that aliases a denied directory is
   ConflictingVolumeDenial, and an indeterminate alias
   comparison against any restricted (read-only or denied)
   directory is IndeterminateVolumeAlias -- even an inferred
   read-only metadata grant could reopen the volume.
   Enumeration failure is EnumerateVolume. No volume grant
   at all short-circuits to the unexpanded set. *)
let mxc_expand_volume_decision ~has_volume_grant ~matching_denial
    ~indeterminate_restriction ~volume =
  if not has_volume_grant then Ok "unexpanded"
  else
    match (matching_denial, indeterminate_restriction) with
    | Some denial, _ ->
        Error (Mxc_conflicting_volume_denial (volume, denial))
    | None, Some restriction ->
        Error (Mxc_indeterminate_volume_alias (volume, restriction))
    | None, None -> Ok "expand immediate children"

(* Network assembly: egress/ingress default Allow only when
   network enabled and not proxied, else Deny; proxied adds
   an egress allow rule for 127.0.0.0/8 + ::1/128 (host
   loopback is bidirectional, supported only when local
   binding is already allowed -- validated earlier), private
   ingress stays denied, no direct DNS bypass; host_loopback
   Allow iff network enabled or proxied. Containment is
   ProcessContainer with capabilities=["registryRead"] and
   UI isolation=Desktop; UiPolicy disable=false (PowerShell
   needs Win32k/desktop handles at DLL startup; clipboard/
   injection/system-control restrictions stay). Environment
   is None when empty; every entry must split KEY=VALUE. *)
let mxc_network_default ~network_enabled ~proxied =
  if network_enabled && not proxied then "Allow" else "Deny"

let mxc_proxied_egress_peers = [ "127.0.0.0/8"; "::1/128" ]

let mxc_host_loopback ~network_enabled ~proxied =
  if network_enabled || proxied then "Allow" else "Deny"

let mxc_container_capabilities = [ "registryRead" ]
let mxc_ui_isolation = "Desktop"
let mxc_ui_disable = false

let mxc_env_entry_error = "MXC environment entries must be KEY=VALUE"

let mxc_env_split entry =
  match String.index_opt entry '=' with
  | Some i ->
      Ok
        ( String.sub entry 0 i,
          String.sub entry (i + 1) (String.length entry - i - 1) )
  | None -> Error (Mxc_policy_resolution mxc_env_entry_error)

(* Command line: a cmd-script command uses
   cmd_script_command_line verbatim; otherwise argv is
   quoted for the WindowsCreateProcess context. The grants
   log line records read/write/deny counts and whether
   argv0 sits under a denied prefix. *)
let mxc_grants_log_line ~read ~write ~deny ~argv0_deny_prefix =
  Printf.sprintf
    "filesystem grants read=%d write=%d deny=%d argv0_deny_prefix=%b"
    read write deny argv0_deny_prefix

(* native.rs launch: SpawnExtendedOptions with stdio=Inherit
   (advapi32 linked for tracelogging ETW exports), spawn
   failure exits via spawn_exit_code mapping (round-8 table)
   instead of returning, phase=wait spawn_ms= logged, wait
   failure context is "waiting for the MXC command",
   phase=finished outcome= wait_ms= logged, Exited(code)
   returns the code, TimedOut bails "MXC command timed out"
   (mapped to the wait-failure exit by run_main). *)
let mxc_wait_context = "waiting for the MXC command"
let mxc_timed_out_error = "MXC command timed out"
let mxc_stdio_mode = "Inherit"

type mxc_wait_outcome = Mxc_wait_exited of int | Mxc_wait_timed_out

let mxc_launch_outcome = function
  | Mxc_wait_exited code -> Ok code
  | Mxc_wait_timed_out -> Error mxc_timed_out_error

let mxc_native_phase_logs =
  [ "phase=wait spawn_ms=<ms>"; "phase=finished outcome=<dbg> wait_ms=<ms>" ]

(* ================================================================= *)
(* 8. arg0 PATH-alias filesystem mechanics                           *)
(*    arg0/src/lib.rs prepare_path_env_var_with_aliases and        *)
(*    below. Aliases put apply_patch (and codex-linux-sandbox on   *)
(*    Linux) on PATH as links/scripts to this same binary; the     *)
(*    guard tempdir lives for the whole invocation.                *)
(* ================================================================= *)

(* Failure is non-fatal: warn and proceed with the package
   PATH (or the original PATH when there is no package dir).
   The alias PATH is built on top of package-path-prepended
   PATH, so final order is alias dir, package path dir,
   original PATH. *)
let arg0_alias_failure_warning err =
  Printf.sprintf
    "WARNING: proceeding, even though we could not create PATH \
     aliases: %s"
    err

let arg0_janitor_failure_warning err =
  Printf.sprintf "WARNING: failed to clean up stale arg0 temp dirs: %s" err

type arg0_alias_outcome =
  | Arg0_aliases_ready of string (* updated PATH *)
  | Arg0_aliases_failed_proceed of string option (* fallback PATH *)

let arg0_alias_decision ~package_path ~alias_result =
  match alias_result with
  | Ok updated -> Arg0_aliases_ready updated
  | Error _ -> Arg0_aliases_failed_proceed package_path

(* validate_codex_home_for_aliases (release builds; compiled
   in tests too): CODEX_HOME under the system temp dir is
   InvalidInput with the fix-it wording, because helper
   binaries under a world-writable temp root could be
   swapped. Debug builds skip the check to ease local
   testing, and the guard tempdir is likewise disabled. *)
let arg0_temp_home_error ~codex_home ~temp_root =
  Printf.sprintf
    "Cannot create Codex helper binaries because CODEX_HOME resolves \
     to %S under the system temporary directory %S. Set CODEX_HOME \
     to an existing writable directory outside the system temporary \
     directory."
    codex_home temp_root

let arg0_validate_home ~debug_build ~codex_home ~temp_root
    ~home_under_temp =
  if debug_build || not home_under_temp then Ok ()
  else Error (arg0_temp_home_error ~codex_home ~temp_root)

(* prepare_aliases_in_home order: create_dir_all(codex_home)
   -> temp_root = <home>/tmp/arg0-<OS> (per-OS root so
   Windows/WSL sharing CODEX_HOME, and older clients using
   legacy tmp/arg0, cannot delete live helpers) ->
   create_dir_all(temp_root) -> unix chmod 0o700 ->
   janitor_cleanup (best-effort, warning only) -> tempdir
   prefix "codex-arg0" inside temp_root -> create+open
   .lock (read/write/create/no-truncate) and try_lock it
   (held for the guard's lifetime; this is what janitors
   probe) -> per alias name create the link/script ->
   PATH prepend -> Arg0DispatchPaths. current_exe is
   re-read per alias name inside the loop. *)
type arg0_alias_step =
  | Alias_step_create_home
  | Alias_step_create_temp_root
  | Alias_step_chmod_0700
  | Alias_step_janitor
  | Alias_step_create_tempdir
  | Alias_step_lock
  | Alias_step_create_aliases
  | Alias_step_prepend_path

let arg0_alias_steps ~platform =
  [ Alias_step_create_home;
    Alias_step_create_temp_root ]
  @ (if platform = Host_windows then [] else [ Alias_step_chmod_0700 ])
  @ [ Alias_step_janitor;
      Alias_step_create_tempdir;
      Alias_step_lock;
      Alias_step_create_aliases;
      Alias_step_prepend_path ]

let arg0_temp_root codex_home os_name =
  codex_home ^ "/tmp/arg0-" ^ os_name

let arg0_tempdir_prefix = "codex-arg0"
let arg0_lock_filename = ".lock"
let arg0_temp_root_mode = 0o700

(* Alias names: apply_patch + the applypatch misspelling on
   every platform, plus codex-linux-sandbox on Linux only.
   Unix: symlink to current_exe. Windows: <name>.bat batch
   script invoking the exe with --codex-run-as-apply-patch
   and %* -- note every Windows alias, including the
   misspelling, routes through the apply-patch arg1. *)
let arg0_alias_names ~platform =
  [ "apply_patch"; "applypatch" ]
  @ if platform = Host_linux then [ "codex-linux-sandbox" ] else []

let arg0_windows_batch_script exe_path =
  Printf.sprintf "@echo off\n\"%s\" --codex-run-as-apply-patch %%*\n"
    exe_path

(* windows_batch_executable_path: prefer a path relative to
   the alias directory prefixed %~dp0 (survives the whole
   tree moving, preserves Unicode), fall back to the
   absolute display path when no relative path exists
   (cross-volume). *)
let arg0_windows_batch_exe_path ~relative ~absolute =
  match relative with
  | Some rel -> "%~dp0" ^ rel
  | None -> absolute

(* path_env_with_entry: prepend with ':' on unix, ';' on
   windows; no deduplication, no trailing separator when
   there is no existing PATH. Package path dir comes from
   the install context layout when present. *)
let arg0_path_separator = function
  | Host_windows -> ";"
  | Host_linux | Host_macos -> ":"

let arg0_path_env_with_entry ~platform ~entry ~existing =
  match existing with
  | None -> entry
  | Some path -> entry ^ arg0_path_separator platform ^ path

(* janitor_cleanup: read_dir NotFound is Ok; other read
   errors propagate. Per entry: non-dirs skipped; try_lock
   decides staleness (locked = live session, skipped);
   unix renames the stale dir onto a fresh tempdir path
   WHILE locked (initializers cannot publish at the old
   path), drops the lock, then closes/deletes the retired
   dir (avoids NFS silly-rename); non-unix drops the lock
   handle first so Windows can delete, then remove_dir_all.
   Entries vanishing mid-scan (NotFound) are ignored; the
   FIRST other error is retained and returned after the
   scan completes. *)
type arg0_janitor_entry =
  | Janitor_not_a_dir
  | Janitor_live_locked
  | Janitor_stale_removed
  | Janitor_vanished
  | Janitor_failed of string

let arg0_janitor_result entries =
  let rec go first_error = function
    | [] -> ( match first_error with None -> Ok () | Some e -> Error e)
    | Janitor_failed e :: rest ->
        go
          (match first_error with Some _ -> first_error | None -> Some e)
          rest
    | _ :: rest -> go first_error rest
  in
  go None entries

(* try_lock_dir: open <dir>/.lock read/write (Windows:
   share_mode 0, so opening exclusively also protects
   initializers before they lock); NotFound -> None (not a
   session dir / already cleaned), Windows sharing violation
   (raw OS error 32) -> None (live), other open errors
   propagate; try_lock WouldBlock -> None, other lock
   errors propagate, success -> Some(lock file). *)
let arg0_windows_sharing_violation = 32

type arg0_try_lock =
  | Try_lock_acquired
  | Try_lock_live_or_absent
  | Try_lock_error of string

let arg0_try_lock_decision ~open_outcome ~lock_outcome =
  match open_outcome with
  | `Not_found -> Try_lock_live_or_absent
  | `Sharing_violation -> Try_lock_live_or_absent
  | `Error e -> Try_lock_error e
  | `Opened -> (
      match lock_outcome with
      | `Acquired -> Try_lock_acquired
      | `Would_block -> Try_lock_live_or_absent
      | `Error e -> Try_lock_error e)

(* Guard lifetime: Arg0PathEntryGuard (tempdir + lock file +
   paths) is retained until the async main finishes, then
   dropped (tempdir deleted, lock released) -- runtime paths
   may point at aliases inside it. PATH is updated before
   any threads spawn; dotenv loads before alias preparation
   in the regular arm (round-8 section-1 order). *)
let arg0_guard_facts =
  [ "guard retained for the whole invocation, dropped after main";
    "PATH updated before multiple threads are spawned";
    ".lock held via try_lock for the guard lifetime";
    "debug builds: tempdir guard disabled, home validation skipped" ]

(* ================================================================= *)
(* 9. tree-sitter grammar binding semantics (sandbox side)           *)
(*    shell-command crate: tree-sitter + tree-sitter-bash +        *)
(*    tree-sitter-powershell. The binding contract the sandbox     *)
(*    lowering consumes; grammar tables themselves are host        *)
(*    injection (registered), node-kind surface is transcribed     *)
(*    in Codex_shell_lowering / Codex_dangerous_command.           *)
(* ================================================================= *)

let ts_crates = [ "tree-sitter"; "tree-sitter-bash"; "tree-sitter-powershell" ]

(* Parser lifecycle per lowering call: fresh Parser, set
   language (bash grammar load failure panics "load bash
   grammar" -- a build defect, never a user error), parse
   the script bytes; a None tree is the no-tree error on
   the PowerShell side and a reject on the bash side.
   Trees are walked, never edited; ERROR/missing nodes
   reject the whole script (fail-closed: unparseable shell
   is never lowered to literal commands). *)
let ts_bash_load_grammar_panic = "load bash grammar"
let ts_ps_no_tree_error = "tree-sitter returned no tree"
let ts_ps_tree_error = "tree contains ERROR or missing nodes"

type ts_parse_outcome =
  | Ts_tree_ok
  | Ts_no_tree
  | Ts_error_or_missing_nodes
  | Ts_grammar_load_panic

let ts_lowering_decision ~grammar = function
  | Ts_grammar_load_panic -> Error ts_bash_load_grammar_panic
  | Ts_no_tree ->
      Error
        (if grammar = "powershell" then ts_ps_no_tree_error
         else "tree-sitter returned no tree")
  | Ts_error_or_missing_nodes -> Error ts_ps_tree_error
  | Ts_tree_ok -> Ok "walk CST"

(* Binding surface the host must provide (C grammar symbols
   tree_sitter_bash / tree_sitter_powershell, parser
   set_language/parse, node kind/child/field access, byte
   ranges for source slices): occx has no tree-sitter C
   binding yet, so lowering runs on the transcribed
   tokeniser/walk semantics and the CST shapes below are
   the contract a future binding must reproduce exactly --
   named-node kinds and punctuation tokens are the allowlist
   in Codex_shell_lowering (bash_allowed_named_kinds /
   powershell_allowed_named_kinds), anything outside rejects. *)
let ts_binding_symbols =
  [ "tree_sitter_bash"; "tree_sitter_powershell";
    "ts_parser_new"; "ts_parser_set_language"; "ts_parser_parse_string";
    "ts_tree_root_node"; "ts_node_kind"; "ts_node_child_count";
    "ts_node_named_child"; "ts_node_start_byte"; "ts_node_end_byte";
    "ts_node_is_error"; "ts_node_is_missing" ]

let ts_binding_facts =
  [ "fresh parser per lowering call, no incremental reparse";
    "grammar load failure is a panic, not a recoverable error";
    "ERROR/missing nodes reject the whole script (fail-closed)";
    "source slices come from node byte ranges, UTF-8 checked";
    "only allowlisted named kinds + punctuation lower to commands";
    "ococ has no tree-sitter binding; tokeniser mirrors the walk" ]

(* ================================================================= *)
(* 10. bin/main section-1 table: sandbox-side registration            *)
(*     Round 8 fixed the dispatch order (Codex_live_spawn_         *)
(*     wiring.bin_main_wiring_table); this is the sandbox-side      *)
(*     registration contract for each row: which sandbox module     *)
(*     owns the arm body, its cfg gate, exit semantics, and what    *)
(*     the integrator must wire, in order. bin/main is NOT edited   *)
(*     by this track.                                               *)
(* ================================================================= *)

type bin_registration = {
  reg_arm : L.helper_arm;
  reg_spelling : string;
  reg_cfg : string;
  reg_owner_module : string;
  reg_never_returns : bool;
  reg_exit : string;
  reg_wired_today : bool;
}

let bin_section1_registrations =
  [ { reg_arm = L.Arm_inner_exe_fd;
      reg_spelling = "/proc/self/fd/<n> + --inner-exe-fd=<n>";
      reg_cfg = "linux";
      reg_owner_module = "Codex_linux_sandbox (inner stage)";
      reg_never_returns = true;
      reg_exit = "execs command / 128+signal on launcher death";
      reg_wired_today = true };
    { reg_arm = L.Arm_linux_sandbox;
      reg_spelling = "argv0 basename codex-linux-sandbox";
      reg_cfg = "linux";
      reg_owner_module = "Codex_linux_sandbox.run_main";
      reg_never_returns = true;
      reg_exit = "stage exit codes (101 panic / 1 error / clap 2)";
      reg_wired_today = true };
    { reg_arm = L.Arm_apply_patch_arg0;
      reg_spelling = "argv0 apply_patch | applypatch";
      reg_cfg = "all";
      reg_owner_module = "apply-patch track (alias from section 8)";
      reg_never_returns = true;
      reg_exit = "apply-patch main exit code";
      reg_wired_today = false };
    { reg_arm = L.Arm_windows_mxc;
      reg_spelling = "argv1 --__codex-windows-mxc";
      reg_cfg = "compiled everywhere, runs on windows";
      reg_owner_module = "Codex_platform_host section 7 (MXC prepare/native)";
      reg_never_returns = true;
      reg_exit = "1000001 prepare / 1 wait / child code";
      reg_wired_today = false };
    { reg_arm = L.Arm_arg0_exec_helper;
      reg_spelling = "argv1 --codex-run-as-arg0-exec-helper";
      reg_cfg = "unix only";
      reg_owner_module = "exec-helper track";
      reg_never_returns = true;
      reg_exit = "execs target / helper error code";
      reg_wired_today = false };
    { reg_arm = L.Arm_fs_helper;
      reg_spelling = "argv1 --codex-run-as-fs-helper";
      reg_cfg = "compiled everywhere";
      reg_owner_module = "fs-helper track (seatbelt/windows/MXC wrapped)";
      reg_never_returns = true;
      reg_exit = "fs helper protocol exit";
      reg_wired_today = false };
    { reg_arm = L.Arm_windows_sandbox_wrapper;
      reg_spelling = "argv1 --run-as-windows-sandbox";
      reg_cfg = "windows only";
      reg_owner_module =
        "Codex_platform_host sections 2-6 (setup/ACL/token/desktop)";
      reg_never_returns = true;
      reg_exit = "wrapper main exit / child code";
      reg_wired_today = false };
    { reg_arm = L.Arm_core_apply_patch;
      reg_spelling = "argv1 --codex-run-as-apply-patch + PATCH";
      reg_cfg = "all";
      reg_owner_module = "apply-patch track (windows .bat alias target)";
      reg_never_returns = true;
      reg_exit = "process::exit with apply-patch code";
      reg_wired_today = false };
    { reg_arm = L.Arm_regular_cli;
      reg_spelling = "(fall through)";
      reg_cfg = "all";
      reg_owner_module = "cli track; sandbox registers PATH aliases + guard";
      reg_never_returns = false;
      reg_exit = "CLI exit code";
      reg_wired_today = true } ]

(* Registration invariants the integrator wiring must keep:
   token scrub before every arm, helper arms before dotenv/
   PATH aliases/CLI parsing, dotenv CODEX_-filtered, alias
   guard retained across main, register_self_helper on Linux
   before the codex-main thread, runtime built inside that
   thread. Sandbox-side arms register bodies only; dispatch
   itself stays in bin/main. *)
let bin_section1_invariants =
  [ "OSC7577_TOKEN/PROGRAM_RESUME_TOKEN scrubbed first";
    "helper arms dispatch before dotenv, PATH aliases, CLI parse";
    "dotenv never sets CODEX_* or resume-token variables";
    "alias guard + lock held until async main returns";
    "linux register_self_helper before codex-main thread spawn";
    "tokio runtime built inside codex-main thread";
    "sandbox track registers arm bodies; bin/main owns dispatch" ]

let bin_registration_count = List.length bin_section1_registrations

let bin_unwired_arms =
  List.filter (fun r -> not r.reg_wired_today) bin_section1_registrations

(* Per-upstream-module tick list for this round. *)
type module_tick = {
  tick_upstream : string;
  tick_status : string;
  tick_where : string;
}

let round9_ticks =
  [ { tick_upstream = "sandboxing/src/seatbelt.rs (prepare host)";
      tick_status = "semantics-only (OCCX-057)";
      tick_where = "section 1 prepare order + host facts" };
    { tick_upstream = "windows-sandbox-rs/src/setup.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 2 dirs/marker/singleflight/setup/refresh" };
    { tick_upstream = "windows-sandbox-rs/src/acl.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 3 ACL edit order + wording" };
    { tick_upstream = "windows-sandbox-rs/src/token.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 4 restricted token + default DACL" };
    { tick_upstream = "windows-sandbox-rs/src/desktop.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 5 policy key + shared desktop cache" };
    { tick_upstream = "windows-sandbox-rs/src/spawn_prep.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 6 legacy/elevated prep order" };
    { tick_upstream = "mxc-sandbox/src/{native,transport,availability,windows,policy}.rs";
      tick_status = "semantics-only (OCCX-058)";
      tick_where = "section 7 prepare/policy/transport/native internals" };
    { tick_upstream = "arg0/src/lib.rs (PATH aliases)";
      tick_status = "semantics-only";
      tick_where = "section 8 alias FS mechanics + janitor/lock" };
    { tick_upstream = "shell-command tree-sitter binding";
      tick_status = "semantics-only";
      tick_where = "section 9 grammar binding contract" };
    { tick_upstream = "bin/main section-1 table (sandbox side)";
      tick_status = "registered (integrator)";
      tick_where = "section 10 registration rows + invariants" } ]

(* Remaining long tail after this round (registered, not
   transcribed as live execution): real platform execution
   of every arm above (sandbox-exec spawn on macOS OCCX-057;
   setup helper/ACL/token/desktop/MXC SDK calls on Windows
   OCCX-058), bin/main wiring of the section-1 registrations,
   tree-sitter C grammar binding + table extraction, and
   byte-verify of host error wording against the real
   platform APIs post-hard-rule. *)
let round9_longtail =
  [ "macOS seatbelt live spawn (OCCX-057)";
    "Windows setup/ACL/token/desktop/MXC live execution (OCCX-058)";
    "bin/main section-1 wiring (integrator)";
    "tree-sitter C grammar binding + table extraction";
    "host error wording byte-verify on platform post-hard-rule" ]
