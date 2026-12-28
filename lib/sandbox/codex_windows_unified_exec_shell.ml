(* Windows + shell-command long tail, round 18 (sandbox side).
   Transcription only: nothing here spawns, impersonates, edits an
   ACL, opens a pipe, or calls a platform API. macOS seatbelt /
   Windows+MXC arms are parameter semantics only (OCCX-057/058)
   and never execute on this Linux host. 12h hard rule to
   2026-12-24 07:36 CST: no network/login/dialogue testing, no
   debugging, no differential execution.

   Upstream (openai/codex 52baeae), files not named by any earlier
   sandbox module:
   - windows-sandbox-rs/src/deny_read_resolver.rs (714) +
     protocol/src/permissions/windows_glob.rs (scan plan)
   - windows-sandbox-rs/src/setup_provisioning/sandbox_users.rs
     (526), unified_exec/backends/{legacy.rs (505),
     elevated.rs (282), windows_common.rs (178)},
     uninstall_windows/{processes.rs (231), principals.rs (185)},
     desktop/ssh.rs (151), helper_materialization/copy.rs (120),
     setup_launch.rs (75), token_user.rs (74),
     provisioning_client/group_change.rs (25)
   - shell-command/src/{shell_detect.rs (605), startup.rs (30),
     shell_snapshot_restore.rs (80) brokered-restore surface,
     command_safety/powershell_parser.rs (367),
     command_safety/powershell_tree_sitter.rs (482),
     bash.rs (563) tree-sitter allowlists}
   Shell snapshot capture/render/literals and the tree-sitter
   grammar tables are tools-track modules; only the sandbox-side
   credential-restore and dangerous-command lowering surfaces are
   transcribed here.

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): Codex_platform_host.host_platform /
   first_failure shape for ordered decisions,
   Codex_shell_lowering wording for opaque classification,
   Codex_mount_projection_policy windows-dangerous vocabulary. ococ
   checked: no seatbelt/windows/MXC/ACL/token/shell-detect code
   exists to carry over (pty.ml/tool_bash.ml carry opencode
   semantics, CONTRACT section 6), noted here. Embedded
   constants copied 1:1 per user rule; no credential values
   appear upstream in these files and none are reproduced. *)

type host_platform = Codex_platform_host.host_platform

let first_failure = Codex_platform_host.first_failure

let starts_with ~prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with ~suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  if m = 0 then true
  else
    let rec go i =
      i + m <= n && (String.sub s i m = sub || go (i + 1))
    in
    go 0

let lowercase = String.lowercase_ascii

let eq_ignore_case a b = lowercase a = lowercase b

let split_on_chars seps s =
  let parts = ref [] and cur = Buffer.create 16 in
  String.iter
    (fun c ->
      if List.mem c seps then begin
        parts := Buffer.contents cur :: !parts;
        Buffer.clear cur
      end
      else Buffer.add_char cur c)
    s;
  parts := Buffer.contents cur :: !parts;
  List.rev !parts

let dedup_preserving xs =
  let seen = Hashtbl.create 16 in
  List.filter
    (fun x ->
      if Hashtbl.mem seen x then false
      else begin
        Hashtbl.add seen x ();
        true
      end)
    xs

let json_escape s =
  let b = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | '\r' -> Buffer.add_string b "\\r"
      | '\t' -> Buffer.add_string b "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string b (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char b c)
    s;
  Buffer.contents b

(* ---- 1. deny_read_resolver.rs + windows_glob.rs ---- *)

type glob_scan = {
  scan_root : string;
  pattern_suffix : string;
  scan_max_depth : int option;
}

(* windows_deny_read_glob_scan: literal prefix up to the first
   glob metacharacter, root is that prefix cut at its last
   separator (drive root keeps the separator), suffix is the
   remainder; max_depth is the configured cap for recursive
   patterns, else min(configured, component count). *)
let windows_deny_read_glob_scan ~configured_max_depth pattern =
  let n = String.length pattern in
  let first_glob =
    let rec go i =
      if i >= n then n
      else if pattern.[i] = '*' || pattern.[i] = '?' || pattern.[i] = '['
      then i
      else go (i + 1)
    in
    go 0
  in
  let literal_prefix = String.sub pattern 0 first_glob in
  let last_sep =
    let rec go i =
      if i < 0 then None
      else if literal_prefix.[i] = '/' || literal_prefix.[i] = '\\'
      then Some i
      else go (i - 1)
    in
    go (String.length literal_prefix - 1)
  in
  let root, pattern_suffix =
    match last_sep with
    | Some index ->
        let drive_root =
          index > 0 && literal_prefix.[index - 1] = ':'
        in
        let stop =
          if index = 0 || drive_root then index + 1 else index
        in
        ( String.sub literal_prefix 0 stop,
          String.sub pattern (index + 1) (n - index - 1) )
    | None -> (".", pattern)
  in
  let components =
    split_on_chars [ '/'; '\\' ] pattern_suffix
    |> List.filter (fun c -> c <> "")
  in
  let scan_max_depth =
    if List.mem "**" components then configured_max_depth
    else
      Some
        (match configured_max_depth with
         | None -> List.length components
         | Some depth -> min depth (List.length components))
  in
  { scan_root = root; pattern_suffix; scan_max_depth }

type glob_scan_plan = {
  plan_root : string;
  plan_max_depth : int option;
  plan_globs : string list;
}

(* file_filter_glob: separators normalised to '/', non-recursive
   suffixes are anchored under **/ for the ignore-crate filter. *)
let file_filter_glob pattern =
  let pattern =
    String.map (fun c -> if c = '\\' then '/' else c) pattern
  in
  if starts_with ~prefix:"**/" pattern then pattern
  else "**/" ^ pattern

let glob_scan_plan ~configured_max_depth pattern =
  let scan = windows_deny_read_glob_scan ~configured_max_depth pattern in
  {
    plan_root = scan.scan_root;
    plan_max_depth = scan.scan_max_depth;
    plan_globs = [ file_filter_glob scan.pattern_suffix ];
  }

let path_parent_is_none root =
  (* Path::parent is None only for a filesystem root such as
     "/" or "C:\\"; "." and plain names have a parent. *)
  root = "/" || root = "\\"
  || (String.length root = 3
      && root.[1] = ':'
      && (root.[2] = '\\' || root.[2] = '/'))

(* glob_scan_plans: same-root plans merge (deepest bounded depth
   wins, any unbounded makes the merged scan unbounded, globs
   append in pattern order); an unbounded scan rooted at a
   filesystem root is refused before any expansion. *)
let glob_scan_plans ~configured_max_depth patterns =
  let rec go plans = function
    | [] -> Ok (List.rev plans)
    | pattern :: rest ->
        let plan = glob_scan_plan ~configured_max_depth pattern in
        if plan.plan_max_depth = None && path_parent_is_none plan.plan_root
        then
          Error
            (Printf.sprintf
               "unreadable glob `%s` cannot be safely expanded from a \
                filesystem root without `glob_scan_max_depth`; configure \
                `glob_scan_max_depth` or use a non-root directory prefix"
               pattern)
        else
          let merged =
            let rec merge acc = function
              | [] -> List.rev (plan :: acc)
              | existing :: tail when existing.plan_root = plan.plan_root ->
                  let depth =
                    match (existing.plan_max_depth, plan.plan_max_depth) with
                    | Some a, Some b -> Some (max a b)
                    | _ -> None
                  in
                  List.rev_append acc
                    ({
                       existing with
                       plan_max_depth = depth;
                       plan_globs = existing.plan_globs @ plan.plan_globs;
                     }
                     :: tail)
              | existing :: tail -> merge (existing :: acc) tail
            in
            merge [] (List.rev plans)
          in
          go (List.rev merged) rest
  in
  go [] patterns

type walk_entry = {
  entry_path : string;
  entry_is_symlink : bool;
  (* metadata() error kind for a denied symlink, if any *)
  entry_link_error : [ `Not_found | `Permission_denied | `Other of string ]
                     option;
  entry_walk_error : [ `Not_found | `Permission_denied | `Other of string ]
                     option;
}

(* expand_deny_read_paths decision over injected walk results:
   exact roots pass through first (deduped, order kept, missing
   preserved); no globs or no matcher returns roots only; missing
   scan roots are skipped; NotFound/PermissionDenied walk errors
   are skipped, any other error is fatal with verbatim wording;
   only matcher-denied entries are pushed. The ignore-crate walk
   itself (standard_filters off, follow_links off, overrides with
   allow_unclosed_class + case_insensitive) is host execution. *)
let expand_deny_read_paths ~unreadable_roots ~unreadable_globs
    ~glob_scan_max_depth ~matcher_present ~is_denied ~root_exists
    ~walk_entries =
  let paths = ref [] and seen = Hashtbl.create 32 in
  let push path =
    if not (Hashtbl.mem seen path) then begin
      Hashtbl.add seen path ();
      paths := path :: !paths
    end
  in
  List.iter push unreadable_roots;
  if unreadable_globs = [] || not matcher_present then
    Ok (List.rev !paths)
  else
    match glob_scan_plans ~configured_max_depth:glob_scan_max_depth
            unreadable_globs with
    | Error e -> Error e
    | Ok plans ->
        let rec run_plans = function
          | [] -> Ok (List.rev !paths)
          | plan :: rest ->
              if not (root_exists plan.plan_root) then run_plans rest
              else
                let rec run_entries = function
                  | [] -> run_plans rest
                  | entry :: tail ->
                      let walk_error =
                        match entry.entry_walk_error with
                        | Some _ as e -> e
                        | None ->
                            if entry.entry_is_symlink
                               && is_denied entry.entry_path
                            then entry.entry_link_error
                            else None
                      in
                      (match walk_error with
                       | Some (`Not_found | `Permission_denied) ->
                           run_entries tail
                       | Some (`Other err) ->
                           Error
                             (Printf.sprintf
                                "failed to enumerate unreadable glob paths \
                                 under %s: %s"
                                plan.plan_root err)
                       | None ->
                           if is_denied entry.entry_path then
                             push entry.entry_path;
                           run_entries tail)
                in
                run_entries (walk_entries plan)
        in
        run_plans plans

let deny_glob_expansion_log ~elapsed_ms ~patterns ~roots
    ~glob_scan_max_depth =
  Printf.sprintf
    "MXC deny glob expansion elapsed_ms=%d patterns=%d roots=%d \
     glob_scan_max_depth=%s"
    elapsed_ms patterns roots
    (match glob_scan_max_depth with
     | None -> "None"
     | Some d -> Printf.sprintf "Some(%d)" d)

(* ---- 2. setup_provisioning/sandbox_users.rs ---- *)

let sid_users = "S-1-5-32-545"
let sandbox_users_group = "CodexSandboxUsers"
let setup_version = 5
let offline_username = "CodexSandboxOffline"
let online_username = "CodexSandboxOnline"
let sandbox_users_file_name = "sandbox_users.json"
let setup_marker_file_name = "setup_marker.json"

type setup_mode =
  | Provision_only
  | Full
  | Interactive_provision
  | Read_acls_only

let setup_mode_kebab = function
  | Provision_only -> "provision-only"
  | Full -> "full"
  | Interactive_provision -> "interactive-provision"
  | Read_acls_only -> "read-acls-only"

(* provision_sandbox_users order: group first (fatal, coded),
   log line, offline user, online user, write secrets. *)
type provision_step =
  | Ensure_users_group
  | Log_ensuring_users
  | Ensure_offline_user
  | Ensure_online_user
  | Write_secrets

let provision_sandbox_users_order =
  [
    Ensure_users_group;
    Log_ensuring_users;
    Ensure_offline_user;
    Ensure_online_user;
    Write_secrets;
  ]

let ensuring_users_log ~offline ~online =
  Printf.sprintf "ensuring sandbox users offline=%s online=%s" offline
    online

let group_create_failure err =
  Printf.sprintf "failed to create local group %s: %s"
    sandbox_users_group err

(* ensure_local_user: NetUserAdd level 1 (UF_SCRIPT |
   UF_DONT_EXPIRE_PASSWD | new_user_flags, USER_PRIV_USER); on
   failure NetUserSetInfo level 1003 rotates the secret; both
   failing is HelperUserCreateOrUpdateFailed with both codes.
   Users-group membership is best-effort: lookup failure logs and
   skips, add-members result is ignored either way. *)
let uf_script = 0x0001
let uf_accountdisable = 0x0002
let uf_dont_expire_passwd = 0x10000
let user_priv_user = 1

type ensure_user_outcome =
  | User_created
  | User_secret_rotated
  | User_create_or_update_failed of string

let ensure_local_user_decision ~name ~add_status ~set_info_status =
  if add_status = 0 then User_created
  else if set_info_status = 0 then User_secret_rotated
  else
    User_create_or_update_failed
      (Printf.sprintf "failed to create/update user %s, code %d/%d" name
         add_status set_info_status)

let net_user_set_info_failure_log ~name ~code =
  Printf.sprintf "NetUserSetInfo failed for %s code %d" name code

let users_group_skip_log =
  "LookupAccountSidW failed for Users SID; skipping Users group \
   membership"

(* lookup_account_name_for_sid: two-call sizing; preflight error
   other than ERROR_INSUFFICIENT_BUFFER (122) is fatal, second
   call failure is fatal, name is NUL-trimmed. *)
let error_insufficient_buffer = 122

let lookup_account_decision ~sid_str ~preflight_ok ~preflight_error
    ~second_ok ~second_error =
  if (not preflight_ok) && preflight_error <> error_insufficient_buffer
  then
    Error
      (Printf.sprintf "LookupAccountSidW preflight failed for %s: %d"
         sid_str preflight_error)
  else if not second_ok then
    Error
      (Printf.sprintf "LookupAccountSidW failed for %s: %d" sid_str
         second_error)
  else Ok ()

let convert_string_sid_failure ~sid_str ~error =
  Printf.sprintf "ConvertStringSidToSidW failed for %s: %d" sid_str error

let convert_string_sid_failure_bare ~error =
  Printf.sprintf "ConvertStringSidToSidW failed: %d" error

(* Random secret shape: 24 bytes, first four slots one from each
   class in order, remaining twenty from the concatenated
   alphabet, then shuffled. The value itself is never recorded
   here; only the shape decision is transcribed. *)
let secret_classes =
  [
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ";
    "abcdefghijklmnopqrstuvwxyz";
    "0123456789";
    "!@#$%^&*()-_=+";
  ]

let secret_length = 24

let secret_shape_ok s =
  String.length s = secret_length
  && List.for_all
       (fun cls ->
         let found = ref false in
         String.iter (fun c -> if String.contains cls c then found := true) s;
         !found)
       secret_classes

(* write_secrets: secrets dir, DPAPI-protect offline then online
   (coded failures), pretty JSON {version, offline{username,
   secret-b64}, online{...}}; ProvisionOnly writes atomically,
   other modes write directly. *)
let secrets_write_is_atomic = function
  | Provision_only -> true
  | Full | Interactive_provision | Read_acls_only -> false

let sandbox_users_json ~offline_user ~offline_blob_b64 ~online_user
    ~online_blob_b64 =
  Printf.sprintf
    "{\n  \"version\": %d,\n  \"offline\": {\n    \"username\": \"%s\",\n    \
     \"password\": \"%s\"\n  },\n  \"online\": {\n    \"username\": \
     \"%s\",\n    \"password\": \"%s\"\n  }\n}"
    setup_version (json_escape offline_user)
    (json_escape offline_blob_b64) (json_escape online_user)
    (json_escape online_blob_b64)

let write_secrets_failures =
  [
    ("HelperUsersFileWriteFailed", "failed to create secrets dir %s: %s");
    ("HelperDpapiProtectFailed", "dpapi protect failed for offline user: %s");
    ("HelperDpapiProtectFailed", "dpapi protect failed for online user: %s");
    ("HelperUsersFileWriteFailed", "serialize sandbox users failed: %s");
    ("HelperUsersFileWriteFailed", "write sandbox users file %s failed: %s");
  ]

(* prepare_setup_marker: remove stale marker (NotFound ok), resolve
   real-user SID, SDDL D:P(A;;GA;;;SY)(A;;GA;;;BA)(A;;GA;;;<sid>),
   CreateFileW GENERIC_WRITE / share 0 / CREATE_NEW; the empty
   file fails readiness until commit. ProvisionOnly retains the
   handle, other modes drop and reopen at commit. *)
type prepared_setup_marker = Retained_handle | Reopen_at_commit

let prepared_marker_of_mode = function
  | Provision_only -> Retained_handle
  | Full | Interactive_provision | Read_acls_only -> Reopen_at_commit

let setup_marker_sddl ~real_user_sid =
  Printf.sprintf "D:P(A;;GA;;;SY)(A;;GA;;;BA)(A;;GA;;;%s)" real_user_sid

let setup_marker_failures =
  [
    "remove setup marker file %s failed: %s";
    "resolve real user SID for setup marker failed: %s";
    "create setup marker security descriptor failed: %d";
    "create protected setup marker file %s failed: %d";
    "serialize setup marker failed: %s";
    "write setup marker file %s failed: %s";
  ]

(* commit_setup_marker JSON field order; read/write roots are
   always empty in the committed marker. *)
let setup_marker_json ~offline_user ~online_user ~created_at_rfc3339
    ~proxy_ports ~allow_local_binding =
  Printf.sprintf
    "{\n  \"version\": %d,\n  \"offline_username\": \"%s\",\n  \
     \"online_username\": \"%s\",\n  \"created_at\": \"%s\",\n  \
     \"proxy_ports\": [%s],\n  \"allow_local_binding\": %s,\n  \
     \"read_roots\": [],\n  \"write_roots\": []\n}"
    setup_version (json_escape offline_user) (json_escape online_user)
    (json_escape created_at_rfc3339)
    (String.concat ", " (List.map string_of_int proxy_ports))
    (if allow_local_binding then "true" else "false")

(* ---- 3. unified_exec/backends/{legacy,elevated,windows_common}.rs ---- *)

let wait_timeout_code = 0x00000102
let legacy_writer_channel_capacity = 128
let legacy_broadcast_channel_capacity = 256

(* spawn_windows_sandbox_session_legacy order: prepare context
   (inherit_path=false, add_git_safe_directory=false), restricted
   read refusal, deny-read refusal, capability roots, session
   security, null-device allowance, ACL rules, spawn; spawn
   failure closes the restricted token handle. *)
type legacy_spawn_step =
  | Prepare_legacy_context
  | Refuse_restricted_read
  | Refuse_deny_read
  | Legacy_capability_roots
  | Prepare_legacy_security
  | Allow_null_device
  | Apply_legacy_acl_rules
  | Spawn_legacy_process
  | Start_wait_thread
  | Finish_driver_spawn

let legacy_spawn_order =
  [
    Prepare_legacy_context;
    Refuse_restricted_read;
    Refuse_deny_read;
    Legacy_capability_roots;
    Prepare_legacy_security;
    Allow_null_device;
    Apply_legacy_acl_rules;
    Spawn_legacy_process;
    Start_wait_thread;
    Finish_driver_spawn;
  ]

let legacy_refusal ~has_full_disk_read ~deny_read_count =
  if not has_full_disk_read then
    Some
      "Restricted read-only access requires the elevated Windows \
       sandbox backend"
  else if deny_read_count > 0 then
    Some "deny-read overrides require the elevated Windows sandbox backend"
  else None

(* spawn_legacy_process: private desktop by name, else prepared
   legacy desktop; tty goes ConPTY (job required, newline
   normalisation on input), non-tty goes pipes (stdin open/closed,
   separate stderr required, NoWindow, no normalisation). *)
type legacy_transport = Legacy_conpty | Legacy_pipes

let legacy_transport_of_tty tty = if tty then Legacy_conpty else Legacy_pipes

let legacy_input_normalizes = function
  | Legacy_conpty -> true
  | Legacy_pipes -> false

let legacy_spawn_failures =
  [
    "spawned ConPTY is missing its process job";
    "separate stderr handle should be present";
    "separate stderr channel should be present";
  ]

(* Wait thread: timeout (ms truncated to u32, else INFINITE) ->
   terminate job-or-process; normal exit -> preserve descendants
   (failure only logged); HPCON taken, ConPTY owner and token
   dropped, then finalize_exit. *)
type legacy_wait_outcome =
  | Legacy_timed_out_terminate
  | Legacy_exited_preserve_descendants

let legacy_wait_outcome ~wait_result =
  if wait_result = wait_timeout_code then Legacy_timed_out_terminate
  else Legacy_exited_preserve_descendants

let legacy_preserve_failure_log err =
  Printf.sprintf
    "legacy spawn failed to preserve descendants after root exit: %s" err

(* terminate_job_or_process: job terminate first; on failure log
   and fall back to terminating the root process; root failure
   logged with its own wording. *)
let legacy_terminate_logs =
  [
    "legacy spawn failed to terminate process tree: %s";
    "legacy spawn failed to terminate root process: %s";
  ]

(* write_all_handle: loop until all bytes written; a successful
   WriteFile of 0 bytes is an error, not progress. *)
type write_all_step = Write_progress of int | Write_done | Write_failed of string

let write_all_step ~remaining ~write_result =
  match write_result with
  | Error err -> Write_failed (Printf.sprintf "WriteFile failed: %s" err)
  | Ok 0 -> Write_failed "WriteFile returned success but wrote 0 bytes"
  | Ok written ->
      if written >= remaining then Write_done else Write_progress written

(* finalize_exit: default exit 1, wait INFINITE + GetExitCodeProcess
   when the handle is still present, join output, send exit, drop
   thread handle, close process handle, log success/failure. *)
let legacy_default_exit_code = 1

let legacy_exit_log ~exit_code =
  if exit_code = 0 then `Success
  else `Failure (Printf.sprintf "exit code %d" exit_code)

(* resize_conpty_handle: lock failure, missing HPCON, and HRESULT
   failure are three distinct wordings; COORD is (cols, rows)
   truncated to i16. *)
let resize_conpty_decision ~lock_ok ~has_hpc ~hresult =
  if not lock_ok then Error "failed to lock ConPTY handle"
  else if not has_hpc then Error "process is not attached to a PTY"
  else if hresult <> 0 then
    Error (Printf.sprintf "failed to resize console: HRESULT %d" hresult)
  else Ok ()

(* elevated backend: resolve permissions, prepare elevated
   context, build RunnerTransportRequest (desktop policy only
   when no private desktop name), spawn transport with one
   creds-refresh retry, handshake task failure wording, then
   pipe writer / stdin writer (normalise iff tty) / terminator
   (Terminate frame) / stdout reader / resizer iff tty. *)
type elevated_spawn_step =
  | Resolve_elevated_permissions
  | Prepare_elevated_context
  | Build_runner_request
  | Desktop_policy_if_no_private_name
  | Spawn_transport_with_retry
  | Start_pipe_writer
  | Start_stdin_writer
  | Start_stdout_reader
  | Finish_elevated_driver

let elevated_spawn_order =
  [
    Resolve_elevated_permissions;
    Prepare_elevated_context;
    Build_runner_request;
    Desktop_policy_if_no_private_name;
    Spawn_transport_with_retry;
    Start_pipe_writer;
    Start_stdin_writer;
    Start_stdout_reader;
    Finish_elevated_driver;
  ]

let runner_handshake_failure err =
  Printf.sprintf "runner handshake task failed: %s" err

(* windows_common: finish_driver_spawn closes stdin when not
   stdin_open; pipe writer breaks on first write error; stdin
   writer sends CloseStdin at EOF only when stdin_open; stdout
   reader routes Output by stream (stderr falls back to stdout
   channel), Exit ends with (code, timed_out), Error ends with
   runner-error line, other frames ignored; pipe close/read
   error end with -1 after the runner-error line. *)
type runner_frame =
  | Frame_output_stdout
  | Frame_output_stderr
  | Frame_exit of int * bool
  | Frame_error of string
  | Frame_ignored

type runner_reader_action =
  | Deliver_stdout
  | Deliver_stderr_or_stdout
  | Finish_exit of int
  | Finish_runner_error of string
  | Ignore_frame

let runner_reader_action = function
  | Frame_output_stdout -> Deliver_stdout
  | Frame_output_stderr -> Deliver_stderr_or_stdout
  | Frame_exit (code, _timed_out) -> Finish_exit code
  | Frame_error message -> Finish_runner_error message
  | Frame_ignored -> Ignore_frame

let runner_error_line message = Printf.sprintf "runner error: %s\n" message

let runner_pipe_closed_message = "runner pipe closed before exit"

let runner_read_failed_message err =
  Printf.sprintf "runner read failed: %s" err

let runner_resize_closed_message = "runner resize pipe closed"

let runner_exit_code_of = function
  | Some (code, _timed_out) -> code
  | None -> -1

(* ---- 4. uninstall_windows/{processes,principals}.rs ---- *)

let uninstall_deadline_secs = 5
let uninstall_retry_sleep_ms = 50
let uninstall_terminate_exit_code = 1
let localsystem_logon_low = 0x3e7

(* stop(): loop until no blocking logon session or the 5s
   deadline; terminate every sandbox process (exit 1; failure
   forgiven only if already exited), wait each with the
   remaining budget (timeout is its own wording), drop handles,
   then check logons; sleep min(50ms, remaining) and repeat to
   catch descendants from the previous snapshot. *)
type uninstall_stop_step =
  | Enumerate_sandbox_processes
  | Terminate_each_process
  | Wait_each_process
  | Drop_process_handles
  | Check_blocking_logon
  | Sleep_and_repeat

let uninstall_stop_order =
  [
    Enumerate_sandbox_processes;
    Terminate_each_process;
    Wait_each_process;
    Drop_process_handles;
    Check_blocking_logon;
    Sleep_and_repeat;
  ]

let uninstall_stop_failures =
  [
    "stop sandbox process before uninstall";
    "sandbox process did not exit before the uninstall deadline";
    "wait for sandbox process exit";
    "sandbox cleanup blocked after the uninstall deadline: %s";
    "enumerate sandbox processes for uninstall";
    "open sandbox process for uninstall";
    "identify sandbox process before uninstall";
  ]

(* sandbox_processes: WTS enumerate (reserved 0, version 1);
   skip non-sandbox SIDs; OpenProcess QUERY_LIMITED|TERMINATE|
   SYNCHRONIZE non-inheritable (ERROR_INVALID_PARAMETER = raced
   exit, skip); OpenProcessToken TOKEN_QUERY (failure forgiven
   only if already exited); re-check the opened token SID
   against the disabled users before keeping the handle, so a
   reused PID is never terminated. *)
let process_query_limited_information = 0x1000
let process_terminate_access = 0x0001
let process_synchronize_access = 0x00100000
let token_query_access = 0x0008
let error_invalid_parameter = 87

let uninstall_open_process_access =
  process_query_limited_information lor process_terminate_access
  lor process_synchronize_access

type uninstall_candidate =
  | Skip_not_sandbox_user
  | Skip_raced_exit
  | Keep_for_termination
  | Fail_open of string
  | Fail_identify of string

let uninstall_candidate_decision ~wts_sid_is_sandbox ~open_error
    ~token_error ~already_exited ~token_sid_is_sandbox =
  if not wts_sid_is_sandbox then Skip_not_sandbox_user
  else
    match open_error with
    | Some code when code = error_invalid_parameter -> Skip_raced_exit
    | Some _ -> Fail_open "open sandbox process for uninstall"
    | None -> (
        match token_error with
        | Some _ when already_exited -> Skip_raced_exit
        | Some _ -> Fail_identify "identify sandbox process before uninstall"
        | None ->
            if token_sid_is_sandbox then Keep_for_termination
            else Skip_not_sandbox_user)

(* blocking_logon_session: LSA enumerate; skip LocalSystem
   0:0x3e7; per-session data (ERROR_NO_SUCH_LOGON_SESSION =
   raced away, skip; null data blocks); only sandbox-user
   sessions not in the retained set block, with verbatim
   wording carrying logon type and session. *)
let error_no_such_logon_session = 1312

type logon_blocker =
  | Not_blocking
  | Blocking_no_data of string
  | Blocking_sandbox_logon of string
  | Fail_enumerate_logons of string
  | Fail_read_logon of string

let logon_blocker_decision ~high ~low ~enumerate_status ~data_status
    ~data_is_null ~sid_is_sandbox ~retained ~logon_type ~session =
  if enumerate_status <> 0 then
    Fail_enumerate_logons
      (Printf.sprintf "enumerate sandbox logon sessions for uninstall: %#x"
         enumerate_status)
  else if low = localsystem_logon_low && high = 0 then Not_blocking
  else if data_status <> 0 then
    if data_status = error_no_such_logon_session then Not_blocking
    else
      Fail_read_logon
        (Printf.sprintf "read sandbox logon session for uninstall: %#x"
           data_status)
  else if data_is_null then
    Blocking_no_data
      (Printf.sprintf "LSA returned no data for logon %08x:%08x" high low)
  else if sid_is_sandbox && not retained then
    Blocking_sandbox_logon
      (Printf.sprintf
         "sandbox logon %08x:%08x remains (logon type %d, session %d)" high
         low logon_type session)
  else Not_blocking

(* principals: disable offline then online (missing account
   skipped; capture flags+SID before setting UF_ACCOUNTDISABLE);
   validate_current requires captured SID match and disabled bit
   for every still-present account; restore joins errors with
   "; " and forgives NERR_UserNotFound; remove_users defers
   retained-SID users to runtime cleanup and reports per user. *)
let nerr_success = 0
let nerr_user_not_found = 2221
let nerr_group_not_found = 2220

let disable_order = [ offline_username; online_username ]

let validate_current_failure name =
  Printf.sprintf "sandbox account changed after being disabled: %s" name

let restore_error_join errors = String.concat "; " errors

let remove_user_report ~name ~retained ~result =
  if retained then
    Printf.sprintf "deferring %s profile and account to runtime cleanup"
      name
  else
    match result with
    | Ok () -> Printf.sprintf "removed %s profile and account" name
    | Error err ->
        Printf.sprintf "remove %s profile and account: failed, %s" name err

(* SandboxUser::remove: ProfileList registry key present ->
   close key then DeleteProfileW (failure keeps the account for
   retry); key absent -> straight to principal removal; other
   registry status is fatal. remove_sandbox_principal: group
   name uses NetLocalGroupDel, users NetUserDel; success /
   group-not-found / user-not-found all Ok. *)
let profile_list_key sid =
  Printf.sprintf
    "SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion\\ProfileList\\%s" sid

type profile_remove_step =
  | Delete_profile_then_principal
  | Principal_only
  | Fail_open_profile of string

let profile_remove_decision ~name ~registry_status =
  if registry_status = 0 then Delete_profile_then_principal
  else if registry_status = 2 (* ERROR_FILE_NOT_FOUND *) then Principal_only
  else
    Fail_open_profile
      (Printf.sprintf "open sandbox profile for %s: %d" name registry_status)

let remove_principal_decision ~name ~status =
  if
    status = nerr_success || status = nerr_group_not_found
    || status = nerr_user_not_found
  then Ok ()
  else
    Error
      (Printf.sprintf "remove local sandbox principal %s: %d" name status)

let remove_principal_is_group name = name = sandbox_users_group

(* ---- 5. desktop/ssh.rs ---- *)

(* STATION_ACCESS = READ_CONTROL | WINSTA_ACCESSGLOBALATOMS |
   WINSTA_EXITWINDOWS | WINSTA_READATTRIBUTES;
   DESKTOP_ACCESS = DESKTOP_READOBJECTS | DESKTOP_WRITEOBJECTS. *)
let read_control_access = 0x00020000
let winsta_accessglobalatoms = 0x0020
let winsta_exitwindows = 0x0040
let winsta_readattributes = 0x0002
let desktop_readobjects = 0x0001
let desktop_writeobjects = 0x0080

let station_access =
  read_control_access lor winsta_accessglobalatoms lor winsta_exitwindows
  lor winsta_readattributes

let desktop_access = desktop_readobjects lor desktop_writeobjects

(* ensure_ssh_runner_access gates, in order: SSH_CONNECTION or
   SSH_CLIENT present; session id resolves to 0; station/desktop
   are the logon desktop for the token authentication LUID.
   Env vars alone never authorise touching an interactive
   desktop. Grants are non-inheriting and left in place. *)
type ssh_gate =
  | Ssh_no_env
  | Ssh_not_session_zero
  | Ssh_not_logon_desktop
  | Ssh_grant_station_then_desktop

let is_logon_desktop ~high ~low ~station ~desktop =
  if high = 0 && (low = 0x3e4 || low = 0x3e5 || low = 0x3e7) then false
  else
    let expected = Printf.sprintf "Service-0x%x-%x$" high low in
    eq_ignore_case station expected && eq_ignore_case desktop "Default"

let ssh_gate_decision ~has_ssh_env ~session_id ~high ~low ~station ~desktop
    =
  if not has_ssh_env then Ssh_no_env
  else if session_id <> Some 0 then Ssh_not_session_zero
  else if not (is_logon_desktop ~high ~low ~station ~desktop) then
    Ssh_not_logon_desktop
  else Ssh_grant_station_then_desktop

let ssh_grant_contexts =
  [ "identify SSH logon"; "grant SSH window station access";
    "grant SSH desktop access" ]

(* ensure_access: GetSecurityInfo DACL; null DACL already allows
   everyone and is never replaced; scan ACEs — any non-allow ACE
   aborts the grant (never insert ahead of a deny), inherit-only
   ACEs skipped, matching-SID allow masks subtracted; grant only
   the missing bits. *)
type ace_entry = {
  ace_is_allow : bool;
  ace_inherit_only : bool;
  ace_sid_matches : bool;
  ace_mask : int;
}

type ensure_access_outcome =
  | Access_already_sufficient
  | Access_null_dacl_left_alone
  | Access_custom_acl_left_alone
  | Access_grant_missing of int
  | Access_failed of string

let ensure_access_decision ~get_security_code ~dacl_is_null ~mask ~aces =
  if get_security_code <> 0 then
    Access_failed
      (Printf.sprintf "GetSecurityInfo failed: %d" get_security_code)
  else if dacl_is_null then Access_null_dacl_left_alone
  else
    let rec go missing = function
      | [] ->
          if missing = 0 then Access_already_sufficient
          else Access_grant_missing missing
      | ace :: rest ->
          if not ace.ace_is_allow then Access_custom_acl_left_alone
          else if ace.ace_inherit_only then go missing rest
          else if ace.ace_sid_matches then
            go (missing land lnot ace.ace_mask) rest
          else go missing rest
    in
    go mask aces

(* ---- 6. helper_materialization/copy.rs ---- *)

type copy_outcome = Copy_reused | Copy_recopied

(* destination_is_fresh: source metadata is fatal, destination
   NotFound is stale, other destination errors fatal; equal
   length and destination mtime >= source mtime is fresh. *)
let destination_is_fresh_decision ~source_len ~dest_len ~source_mtime
    ~dest_mtime =
  match dest_len with
  | None -> false
  | Some len ->
      len = source_len
      &&
      match (source_mtime, dest_mtime) with
      | Some s, Some d -> d >= s
      | _ -> false

(* copy_from_source_if_needed: fresh -> Reused; else temp file in
   the destination directory (inherited ACLs), copy, flush, drop,
   remove stale destination, rename; rename failure re-checks
   freshness before erroring (concurrent copier wins). *)
type helper_copy_step =
  | Check_fresh
  | Create_destination_dir
  | Create_temp_in_destination
  | Open_source
  | Open_temp_truncate
  | Copy_bytes
  | Flush_temp
  | Remove_stale_destination
  | Rename_temp
  | Recheck_fresh_on_rename_failure

let helper_copy_order =
  [
    Check_fresh;
    Create_destination_dir;
    Create_temp_in_destination;
    Open_source;
    Open_temp_truncate;
    Copy_bytes;
    Flush_temp;
    Remove_stale_destination;
    Rename_temp;
    Recheck_fresh_on_rename_failure;
  ]

let helper_copy_contexts =
  [
    "helper destination has no parent: %s";
    "create helper destination directory %s";
    "create temporary helper file in %s";
    "open helper source for read %s";
    "open temporary helper file %s";
    "copy helper from %s to %s";
    "flush temporary helper file %s";
    "remove stale helper destination %s";
    "rename helper temp file %s to %s";
    "read helper source metadata %s";
    "read helper destination metadata %s";
    "read helper source mtime %s";
    "read helper destination mtime %s";
  ]

(* ---- 7. setup_launch.rs ---- *)

(* spawn_with_retained_handles: CREATE_NO_WINDOW|CREATE_SUSPENDED,
   null stdio; duplicate each retained handle into the child
   (DUPLICATE_SAME_ACCESS, non-inheritable, child-owned); resume
   via NtResumeProcess (negative NTSTATUS mapped through
   RtlNtStatusToDosError); any failure kills and waits the child
   so a partially initialised helper never runs. *)
let create_no_window = 0x08000000
let create_suspended = 0x00000004
let duplicate_same_access = 0x00000002

let setup_launch_creation_flags = create_no_window lor create_suspended

type setup_launch_outcome =
  | Launch_resumed
  | Launch_kill_and_wait of string

let setup_launch_decision ~duplicate_error ~resume_status ~resume_dos_error
    =
  match duplicate_error with
  | Some err -> Launch_kill_and_wait err
  | None ->
      if resume_status < 0 then
        Launch_kill_and_wait (string_of_int resume_dos_error)
      else Launch_resumed

(* ---- 8. token_user.rs ---- *)

(* Bounded TokenUser query: needed size must be at least
   sizeof(TOKEN_USER) and at most 4096; result size re-checked;
   SID header bounded before any SID API: revision 1, length
   8 + 4*subauthority_count, at most 68, inside the buffer;
   IsValidSid last. TOKEN_USER is pointer+attributes: 16 bytes
   on 64-bit Windows. *)
let token_user_max_query = 4096
let token_user_struct_size = 16
let sid_max_length = 68

let token_user_query_decision ~needed =
  if needed >= token_user_struct_size && needed <= token_user_max_query then
    Ok ()
  else Error "invalid TokenUser query size"

let token_user_result_decision ~needed ~buffer_len =
  if needed <= buffer_len then Ok ()
  else Error "invalid TokenUser result size"

let copy_token_sid_decision ~buffer_len ~offset ~revision
    ~subauthority_count ~is_valid_sid =
  if buffer_len < 8 || offset > buffer_len - 8 then
    Error "invalid token SID pointer"
  else if revision <> 1 then Error "invalid token SID revision"
  else
    let length = 8 + (subauthority_count * 4) in
    if length > sid_max_length || length > buffer_len - offset then
      Error "invalid token SID size"
    else if not is_valid_sid then Error "invalid token SID"
    else Ok length

let decode_token_user_decision ~buffer_len =
  if buffer_len >= token_user_struct_size then Ok ()
  else Error "truncated TokenUser"

let get_token_information_failure error =
  Printf.sprintf "GetTokenInformation(TokenUser) failed: %d" error

(* ---- 9. provisioning_client/group_change.rs ---- *)

(* Retry only the authenticated refusal before dispatch: poll
   connect every 25ms until the deadline, then exchange once;
   transport errors after dispatch stay errors because a lost
   response may follow a mutation. *)
let group_change_poll_ms = 25

let group_change_unavailable = "refreshed sandbox service pipe is unavailable"

type group_change_step =
  | Poll_connect_until_deadline
  | Exchange_request_once

let group_change_order = [ Poll_connect_until_deadline; Exchange_request_once ]

(* ---- 10. shell_detect.rs ---- *)

type shell_type = Zsh | Bash | Power_shell | Sh | Cmd

let shell_type_name = function
  | Zsh -> "zsh"
  | Bash -> "bash"
  | Power_shell -> "powershell"
  | Sh -> "sh"
  | Cmd -> "cmd"

type detected_shell = { shell_kind : shell_type; shell_path : string }

let path_file_name path =
  let parts = split_on_chars [ '/'; '\\' ] path in
  match List.rev parts with [] -> "" | name :: _ -> name

let path_file_stem path =
  let name = path_file_name path in
  match String.rindex_opt name '.' with
  | Some i when i > 0 -> String.sub name 0 i
  | _ -> name

let path_extension path =
  let name = path_file_name path in
  match String.rindex_opt name '.' with
  | Some i when i > 0 ->
      Some (String.sub name (i + 1) (String.length name - i - 1))
  | _ -> None

let is_powershell_exe path =
  let name = path_file_name path in
  eq_ignore_case name "pwsh.exe" || eq_ignore_case name "powershell.exe"

(* detect_shell_type: on Windows pwsh.exe/powershell.exe (any
   case) first; exact bare names next; otherwise recurse on the
   file stem when it differs from the whole path. *)
let detect_shell_type ~windows path =
  if windows && is_powershell_exe path then Some Power_shell
  else
    match path with
    | "zsh" -> Some Zsh
    | "sh" -> Some Sh
    | "cmd" -> Some Cmd
    | "bash" -> Some Bash
    | "pwsh" | "powershell" -> Some Power_shell
    | _ ->
        let stem = path_file_stem path in
        if stem <> path then
          match stem with
          | "zsh" -> Some Zsh
          | "sh" -> Some Sh
          | "cmd" -> Some Cmd
          | "bash" -> Some Bash
          | "pwsh" | "powershell" -> Some Power_shell
          | _ -> None
        else None

(* getpwuid_r sizing: sysconf suggestion, 1024 fallback, ERANGE
   doubles the buffer, cap 1MiB; null result/field is None.
   get_user_home_path additionally filters the empty path. *)
let passwd_buffer_initial ~sysconf_value =
  if sysconf_value > 0 then sysconf_value else 1024

let passwd_buffer_next len =
  let doubled = len * 2 in
  if doubled > 1024 * 1024 then None else Some doubled

(* Store PowerShell under WindowsApps is inaccessible to the
   elevated account / MXC; other WindowsApps frameworks (the
   Codex primary runtime) stay compatible. The check looks at
   the component immediately after the first WindowsApps. *)
let is_inaccessible_windows_apps_powershell_path path =
  let components = split_on_chars [ '\\'; '/' ] path in
  let rec after = function
    | [] -> None
    | c :: rest ->
        if eq_ignore_case c "WindowsApps" then
          match rest with [] -> None | next :: _ -> Some next
        else after rest
  in
  match after components with
  | None -> false
  | Some component ->
      eq_ignore_case component "pwsh.exe"
      || eq_ignore_case component "powershell.exe"
      || starts_with ~prefix:"microsoft.powershell" (lowercase component)

let is_windows_sandbox_compatible_powershell_path ~canonical path =
  match path_extension path with
  | Some ext when eq_ignore_case ext "exe" ->
      not
        (is_inaccessible_windows_apps_powershell_path path
        ||
        match canonical with
        | Some resolved ->
            is_inaccessible_windows_apps_powershell_path resolved
        | None -> false)
  | _ -> false

(* get_shell_path order: user shell when type matches and file
   exists, then which(binary), then fallbacks in order. *)
type shell_path_source =
  | User_shell_path
  | Which_lookup
  | Fallback_path of string
  | No_shell_path

let get_shell_path_decision ~windows ~wanted ~user_shell ~user_shell_exists
    ~which_result ~fallbacks ~fallback_exists =
  match user_shell with
  | Some path
    when detect_shell_type ~windows path = Some wanted && user_shell_exists
    ->
      (User_shell_path, Some path)
  | _ -> (
      match which_result with
      | Some path -> (Which_lookup, Some path)
      | None ->
          let rec go = function
            | [] -> (No_shell_path, None)
            | path :: rest ->
                if fallback_exists path then
                  (Fallback_path path, Some path)
                else go rest
          in
          go fallbacks)

let zsh_fallback_paths = [ "/bin/zsh" ]
let bash_fallback_paths = [ "/bin/bash"; "/usr/bin/bash" ]
let sh_fallback_paths = [ "/bin/sh" ]

let pwsh_fallback_paths ~windows =
  if windows then [ "C:\\Program Files\\PowerShell\\7\\pwsh.exe" ]
  else [ "/usr/local/bin/pwsh" ]

let powershell_fallback_paths ~windows =
  if windows then
    [ "C:\\Windows\\System32\\WindowsPowerShell\\v1.0\\powershell.exe" ]
  else []

let shell_binary_name = function
  | Zsh -> "zsh"
  | Bash -> "bash"
  | Power_shell -> "pwsh"
  | Sh -> "sh"
  | Cmd -> "cmd"

let shell_fallback_paths ~windows = function
  | Zsh -> zsh_fallback_paths
  | Bash -> bash_fallback_paths
  | Power_shell -> pwsh_fallback_paths ~windows
  | Sh -> sh_fallback_paths
  | Cmd -> []

(* PowerShell discovery tries pwsh (binary + fallbacks) before
   powershell; the sandbox-compatible variant filters which_all
   and fallbacks through the WindowsApps rule, preserving order. *)
let powershell_discovery_order = [ "pwsh"; "powershell" ]

let first_compatible_powershell candidates =
  List.find_opt
    (fun (path, canonical) ->
      is_windows_sandbox_compatible_powershell_path ~canonical path)
    candidates

(* fallback_powershell_shell_for_windows_sandbox: replacement
   only on Windows when the current path targets Store
   PowerShell; normal discovery keeps PATH order unchanged. *)
let needs_sandbox_powershell_fallback ~windows ~canonical path =
  windows
  && (is_inaccessible_windows_apps_powershell_path path
     ||
     match canonical with
     | Some resolved ->
         is_inaccessible_windows_apps_powershell_path resolved
     | None -> false)

let ultimate_fallback_shell ~windows =
  if windows then { shell_kind = Cmd; shell_path = "cmd.exe" }
  else { shell_kind = Sh; shell_path = "/bin/sh" }

(* get_shell_by_model_provided_path: the model path only selects
   a type; the executable is rediscovered, else ultimate. *)
let model_path_shell_type ~windows path = detect_shell_type ~windows path

(* default_user_shell: Windows reads CODEX_POWERSHELL_PATH, unix
   the passwd shell. Windows desktop bundle path must be a disk
   (or verbatim-disk) absolute pwsh/powershell exe, not Store,
   and a loadable image (CreateFileMappingW PAGE_READONLY|
   SEC_IMAGE_NO_EXECUTE); otherwise PowerShell discovery, else
   ultimate. Unix: user type, then macOS zsh>bash, else
   bash>zsh, else ultimate. *)
let codex_powershell_path_env = "CODEX_POWERSHELL_PATH"

let is_desktop_powershell_path ~prefix_kind ~is_absolute path =
  (prefix_kind = `Disk || prefix_kind = `Verbatim_disk)
  && is_absolute && is_powershell_exe path

let default_shell_fallback_order ~windows ~macos =
  if windows then [ Power_shell ]
  else if macos then [ Zsh; Bash ]
  else [ Bash; Zsh ]

(* ---- 11. startup.rs ---- *)

let shell_startup_script = function
  | Zsh ->
      "if [[ -n \"${ZDOTDIR-}\" ]]; then\n  rc=\"$ZDOTDIR/.zshrc\"\nelif \
       [[ -n \"${HOME-}\" ]]; then\n  rc=\"$HOME/.zshrc\"\nelse\n  rc=\nfi\n\
       [[ -r \"$rc\" ]] && . \"$rc\"\n"
  | Bash ->
      "if [ -z \"${BASH_ENV-}\" ] && [ -n \"${HOME-}\" ] && [ -r \
       \"$HOME/.bashrc\" ]; then\n  . \"$HOME/.bashrc\"\nfi\n"
  | Sh | Power_shell | Cmd -> ""

(* ---- 12. shell_snapshot_restore.rs (brokered surface) ---- *)

let snapshot_brokered_value_env_prefix =
  "CODEX_NETWORK_PROXY_SNAPSHOT_BROKERED_VALUE_"

let snapshot_brokered_unset_env_prefix =
  "CODEX_NETWORK_PROXY_SNAPSHOT_BROKERED_UNSET_"

let is_valid_shell_variable_name name =
  let n = String.length name in
  n > 0
  && (name.[0] = '_' || (name.[0] >= 'A' && name.[0] <= 'Z')
     || (name.[0] >= 'a' && name.[0] <= 'z'))
  &&
  let rec go i =
    i >= n
    || ((name.[i] = '_'
        || (name.[i] >= 'A' && name.[i] <= 'Z')
        || (name.[i] >= 'a' && name.[i] <= 'z')
        || (name.[i] >= '0' && name.[i] <= '9'))
       && go (i + 1))
  in
  go 1

(* build_brokered_credential_exports: value copies then unset
   markers, each sorted by (key, copy_key), invalid names
   dropped; xtrace is suspended around the whole block and
   restored after; empty input renders empty. The restore lines
   fail closed (exit 1) when a copy vanished or a conflicting
   non-empty value cannot be overwritten. *)
let brokered_value_restore ~key ~copy_key ~remove_copies =
  let restore =
    Printf.sprintf
      "if [ -z \"${%s+x}\" ]; then exit 1; fi\nif [ -n \"${%s+x}\" ] && [ \
       -n \"${%s}\" ] && [ \"${%s}\" != \"${%s}\" ]; then export \
       %s=\"${%s}\" || exit 1; fi\nif [ -n \"${%s+x}\" ] && [ -n \
       \"${%s}\" ] && [ \"${%s}\" != \"${%s}\" ]; then exit 1; fi"
      copy_key key key key copy_key key copy_key key key key copy_key
  in
  if remove_copies then
    Printf.sprintf "%s\nunset %s || exit 1" restore copy_key
  else restore

let brokered_unset_restore ~key ~marker_key ~remove_copies =
  let restore =
    Printf.sprintf
      "if [ -z \"${%s+x}\" ]; then exit 1; fi\nif [ -n \"${%s+x}\" ] && [ \
       -n \"${%s}\" ]; then unset %s || exit 1; fi\nif [ -n \"${%s+x}\" ] \
       && [ -n \"${%s}\" ]; then exit 1; fi"
      marker_key key key key key key
  in
  if remove_copies then
    Printf.sprintf "%s\nunset %s || exit 1" restore marker_key
  else restore

let build_brokered_credential_exports ~env_keys ~remove_copies =
  let collect prefix =
    env_keys
    |> List.filter_map (fun copy_key ->
           if starts_with ~prefix copy_key then
             let key =
               String.sub copy_key (String.length prefix)
                 (String.length copy_key - String.length prefix)
             in
             if is_valid_shell_variable_name key then Some (key, copy_key)
             else None
           else None)
    |> List.sort compare
  in
  let values =
    collect snapshot_brokered_value_env_prefix
    |> List.map (fun (key, copy_key) ->
           brokered_value_restore ~key ~copy_key ~remove_copies)
    |> String.concat "\n"
  in
  let unsets =
    collect snapshot_brokered_unset_env_prefix
    |> List.map (fun (key, marker_key) ->
           brokered_unset_restore ~key ~marker_key ~remove_copies)
    |> String.concat "\n"
  in
  let exports =
    [ values; unsets ]
    |> List.filter (fun block -> block <> "")
    |> String.concat "\n"
  in
  if exports = "" then ""
  else
    Printf.sprintf
      "case $- in\n  *x*) __CODEX_SNAPSHOT_BROKER_XTRACE=1; set +x ;;\n  \
       *) __CODEX_SNAPSHOT_BROKER_XTRACE= ;;\nesac\n%s\nif [ -n \
       \"$__CODEX_SNAPSHOT_BROKER_XTRACE\" ]; then\n  unset \
       __CODEX_SNAPSHOT_BROKER_XTRACE\n  set -x\nelse\n  unset \
       __CODEX_SNAPSHOT_BROKER_XTRACE\nfi"
      exports

(* ---- 13. powershell_parser.rs (AST oracle contract) ---- *)

type powershell_parse_outcome =
  | Ps_commands of string list list
  | Ps_unsupported
  | Ps_failed

let ps_outcome_commands = function
  | Ps_commands commands -> Some commands
  | Ps_unsupported | Ps_failed -> None

(* One cached parser process per executable path (powershell.exe
   and pwsh.exe accept different language surfaces), serialised
   behind one mutex; spawn failure is Failed; a parse error on
   attempt 0 drops the cached child and retries once fresh. *)
let ps_parser_max_attempts = 2

type ps_cache_action =
  | Ps_spawn_then_parse
  | Ps_parse_cached
  | Ps_drop_and_retry_once
  | Ps_give_up_failed

let ps_cache_action ~cached ~attempt ~parse_ok =
  if parse_ok then Ps_parse_cached
  else if attempt = 0 && cached then Ps_drop_and_retry_once
  else if attempt = 0 then Ps_spawn_then_parse
  else Ps_give_up_failed

(* Spawn argv and stdio: -NoLogo -NoProfile -NonInteractive
   -EncodedCommand <base64 UTF-16LE script>; stdin/stdout piped,
   stderr null, non-inheritable env scrubbed; missing stdin or
   stdout kills the child. *)
let ps_parser_argv ~encoded_script =
  [ "-NoLogo"; "-NoProfile"; "-NonInteractive"; "-EncodedCommand";
    encoded_script ]

let ps_parser_stdio = [ ("stdin", "piped"); ("stdout", "piped");
                        ("stderr", "null") ]

let ps_parser_failures =
  [
    "PowerShell parser child did not expose stdin";
    "PowerShell parser child did not expose stdout";
    "PowerShell parser closed stdout";
    "PowerShell parser returned response id %d for request %d";
    "failed to serialize PowerShell parser request: %s";
    "failed to parse PowerShell parser response: %s";
  ]

(* Request {id, payload} JSON line, ids monotonic per child with
   wrapping add; response is deny_unknown_fields and the id must
   match or the result is a hard failure (desync detection). *)
let ps_request_json ~id ~payload_b64 =
  Printf.sprintf "{\"id\":%d,\"payload\":\"%s\"}\n" id
    (json_escape payload_b64)

let ps_response_id_decision ~request_id ~response_id =
  if response_id = request_id then Ok ()
  else
    Error
      (Printf.sprintf
         "PowerShell parser returned response id %d for request %d"
         response_id request_id)

(* encode_powershell_base64: UTF-16LE bytes, standard base64.
   ASCII fast path is exact; non-ASCII goes through the same
   UTF-16LE widening per code unit supplied by the caller. *)
let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode bytes =
  let n = String.length bytes in
  let b = Buffer.create (((n + 2) / 3) * 4) in
  let rec go i =
    if i < n then begin
      let a = Char.code bytes.[i] in
      let bb = if i + 1 < n then Char.code bytes.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code bytes.[i + 2] else 0 in
      Buffer.add_char b base64_alphabet.[a lsr 2];
      Buffer.add_char b base64_alphabet.[((a land 3) lsl 4) lor (bb lsr 4)];
      Buffer.add_char b
        (if i + 1 < n then
           base64_alphabet.[((bb land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char b
        (if i + 2 < n then base64_alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents b

let utf16le_of_ascii s =
  let b = Buffer.create (String.length s * 2) in
  String.iter
    (fun c ->
      Buffer.add_char b c;
      Buffer.add_char b '\000')
    s;
  Buffer.contents b

let encode_powershell_base64_ascii s = base64_encode (utf16le_of_ascii s)

(* ---- 14. tree-sitter tables: bash.rs + powershell_tree_sitter.rs ---- *)

let tree_sitter_versions =
  [ ("tree-sitter", "0.25.10"); ("tree-sitter-bash", "0.25");
    ("tree-sitter-powershell", "=0.26.4") ]

let bash_allowed_kinds =
  [
    "program"; "list"; "pipeline"; "command"; "command_name"; "word";
    "string"; "string_content"; "raw_string"; "number"; "concatenation";
  ]

let bash_allowed_punct_tokens = [ "&&"; "||"; ";"; "|"; "\""; "'" ]

(* Word-only sequence walk: named kinds must be allowlisted,
   word/number must be literal, punctuation must be an allowed
   operator/quote or whitespace; command nodes re-sorted by
   start byte because the stack walk is LIFO. *)
type bash_node = {
  node_kind : string;
  node_named : bool;
  node_literal : bool;
  node_start : int;
}

let bash_word_only_decision nodes =
  let bad =
    List.exists
      (fun node ->
        if node.node_named then
          (not (List.mem node.node_kind bash_allowed_kinds))
          || ((node.node_kind = "word" || node.node_kind = "number")
              && not node.node_literal)
        else
          not
            (List.mem node.node_kind bash_allowed_punct_tokens
            || String.trim node.node_kind = ""))
      nodes
  in
  if bad then None
  else
    Some
      (nodes
       |> List.filter (fun n -> n.node_named && n.node_kind = "command")
       |> List.sort (fun a b -> compare a.node_start b.node_start)
       |> List.map (fun n -> n.node_start))

let bash_grammar_load_panic = "load bash grammar"

(* extract_bash_command: exactly [shell; -lc|-c; script] with a
   zsh/bash/sh shell type. *)
let extract_bash_command ~windows = function
  | [ shell; flag; script ]
    when flag = "-lc" || flag = "-c" -> (
      match detect_shell_type ~windows shell with
      | Some (Zsh | Bash | Sh) -> Some (shell, script)
      | _ -> None)
  | _ -> None

let powershell_allowed_kinds =
  [
    "program"; "statement_list"; "pipeline"; "pipeline_chain";
    "pipeline_chain_tail"; "command"; "command_name"; "command_elements";
    "command_argument_sep"; "command_parameter"; "generic_token";
    "array_literal_expression"; "unary_expression"; "string_literal";
    "verbatim_string_characters"; "expandable_string_literal";
    "integer_literal"; "decimal_integer_literal"; "comment";
    "empty_statement"; "expression_with_unary_operator";
  ]

let powershell_unicode_aliases =
  [ "\xe2\x80\x98"; "\xe2\x80\x99"; "\xe2\x80\x9c"; "\xe2\x80\x9d";
    "\xe2\x80\x93"; "\xe2\x80\x94"; "\xe2\x80\x95" ]

let powershell_lowering_errors =
  [
    "PowerShell Unicode syntax alias";
    "load grammar: %s";
    "masked command source is not UTF-8";
    "tree-sitter returned no tree";
    "tree contains ERROR or missing nodes";
    "requires directives can execute before command lowering";
    "unrecognized named node: %s";
    "no literal command nodes";
    "command source is not UTF-8";
    "source outside literal command nodes";
    "using declarations require the PowerShell AST oracle";
    "empty lowered command or word";
    "adjacent/concatenated command elements";
    "empty word";
    "command lowered to no words";
    "unterminated single-quoted string";
    "unterminated double-quoted string";
    "expandable string contains variable syntax";
    "trailing PowerShell escape";
    "PowerShell-version-dependent escape";
    "PowerShell Unicode escape";
    "empty bare word";
    "dynamic or structural bare character: %s";
    "attached PowerShell parameter value";
    "non-canonical numeric-leading bare word";
  ]

(* lower_with_tree_sitter order: unicode-alias refusal, grammar
   load, --flag=value masking, parse, ERROR refusal, #requires
   refusal, allowlist, command collection (no descent into a
   command), per-command lowering, source coverage, using
   refusal, empty refusal. *)
type ps_lower_step =
  | Refuse_unicode_alias
  | Load_powershell_grammar
  | Mask_inline_equals
  | Parse_cst
  | Refuse_error_nodes
  | Refuse_requires
  | Check_kind_allowlist
  | Collect_commands
  | Lower_each_command
  | Check_source_coverage
  | Refuse_using
  | Refuse_empty

let ps_lower_order =
  [
    Refuse_unicode_alias; Load_powershell_grammar; Mask_inline_equals;
    Parse_cst; Refuse_error_nodes; Refuse_requires; Check_kind_allowlist;
    Collect_commands; Lower_each_command; Check_source_coverage;
    Refuse_using; Refuse_empty;
  ]

let has_requires_directive comments =
  List.exists
    (fun comment ->
      let trimmed =
        let rec go i =
          if i < String.length comment
             && (comment.[i] = ' ' || comment.[i] = '\t')
          then go (i + 1)
          else String.sub comment i (String.length comment - i)
        in
        go 0
      in
      starts_with ~prefix:"#requires" (lowercase trimmed))
    comments

let first_unrecognized_named_kind kinds =
  List.find_opt
    (fun kind -> not (List.mem kind powershell_allowed_kinds))
    kinds

(* inline_double_dash_parameter_equals: only bare --flag=value
   tokens (separators whitespace and |&;#><(){}), no rejected
   bare character, backtick, or #; equals strictly inside. *)
let is_rejected_bare_character c =
  List.mem c
    [ '$'; '@'; '\''; '"'; '('; ')'; '{'; '}'; '['; ']'; ';'; '|'; '&';
      '>'; '<'; ',' ]

let is_inline_parameter_token_separator c =
  c = ' ' || c = '\t' || c = '\n' || c = '\r'
  || List.mem c [ '|'; '&'; ';'; '#'; '>'; '<'; '('; ')'; '{'; '}' ]

let inline_double_dash_parameter_equals script =
  let n = String.length script in
  let equals = ref [] in
  let push start stop =
    let token = String.sub script start (stop - start) in
    if starts_with ~prefix:"--" token then
      let clean =
        let ok = ref true in
        String.iter
          (fun c ->
            if
              is_inline_parameter_token_separator c
              || is_rejected_bare_character c || c = '`' || c = '#'
            then ok := false)
          token;
        !ok
      in
      if clean then
        match String.index_opt token '=' with
        | Some rel when rel > 2 && rel + 1 < String.length token ->
            equals := (start + rel) :: !equals
        | _ -> ()
  in
  let start = ref 0 in
  for i = 0 to n - 1 do
    if is_inline_parameter_token_separator script.[i] then begin
      push !start i;
      start := i + 1
    end
  done;
  push !start n;
  List.rev !equals

(* decode_backtick_escape table. *)
let decode_backtick_escape = function
  | '0' -> '\000'
  | 'a' -> '\007'
  | 'b' -> '\008'
  | 'f' -> '\012'
  | 'n' -> '\n'
  | 'r' -> '\r'
  | 't' -> '\t'
  | 'v' -> '\011'
  | other -> other

(* reject_unsupported_bare_word: single-dash attached parameter
   values and non-canonical numeric-leading words stay opaque;
   canonical decimal is "0" or [1-9][0-9]*. *)
let reject_unsupported_bare_word word =
  if
    starts_with ~prefix:"-" word
    && not (starts_with ~prefix:"--" word)
    && String.contains word ':'
  then Error "attached PowerShell parameter value"
  else if
    String.length word > 0
    && word.[0] >= '0' && word.[0] <= '9'
    && not
         (word = "0"
         || (word.[0] <> '0'
            &&
            let rec digits i =
              i >= String.length word
              || (word.[i] >= '0' && word.[i] <= '9' && digits (i + 1))
            in
            digits 0))
  then Error "non-canonical numeric-leading bare word"
  else Ok ()

(* lower_command_text over one command node's text: whitespace
   separated single/double-quoted or bare words, adjacency is
   an error, # starts a trailing comment, empty is an error.
   Byte-oriented: multibyte characters pass through quoted and
   bare words unchanged, matching the char-wise upstream for
   the literal subset. *)
let lower_command_text text =
  let n = String.length text in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec parse_single i acc =
    if i >= n then Error "unterminated single-quoted string"
    else if text.[i] = '\'' then
      if i + 1 < n && text.[i + 1] = '\'' then
        parse_single (i + 2) (acc ^ "'")
      else Ok (acc, i + 1)
    else parse_single (i + 1) (acc ^ String.make 1 text.[i])
  in
  let rec parse_double i acc =
    if i >= n then Error "unterminated double-quoted string"
    else
      match text.[i] with
      | '"' -> Ok (acc, i + 1)
      | '$' -> Error "expandable string contains variable syntax"
      | '`' ->
          if i + 1 >= n then Error "trailing PowerShell escape"
          else if text.[i + 1] = 'e' then
            Error "PowerShell-version-dependent escape"
          else if
            text.[i + 1] = 'u' && i + 2 < n && text.[i + 2] = '{'
          then Error "PowerShell Unicode escape"
          else
            parse_double (i + 2)
              (acc ^ String.make 1 (decode_backtick_escape text.[i + 1]))
      | c -> parse_double (i + 1) (acc ^ String.make 1 c)
  in
  let rec parse_bare i acc =
    if i >= n || is_ws text.[i] then
      if acc = "" then Error "empty bare word" else Ok (acc, i)
    else
      let c = text.[i] in
      if c = '`' then
        if i + 1 >= n then Error "trailing PowerShell escape"
        else if text.[i + 1] = 'e' then
          Error "PowerShell-version-dependent escape"
        else
          parse_bare (i + 2)
            (acc ^ String.make 1 (decode_backtick_escape text.[i + 1]))
      else if is_rejected_bare_character c then
        Error
          (Printf.sprintf "dynamic or structural bare character: '%c'" c)
      else parse_bare (i + 1) (acc ^ String.make 1 c)
  in
  let rec go i words =
    let i =
      let rec skip i = if i < n && is_ws text.[i] then skip (i + 1) else i in
      skip i
    in
    if i >= n || text.[i] = '#' then
      if words = [] then Error "command lowered to no words"
      else Ok (List.rev words)
    else
      let parsed =
        if text.[i] = '\'' then
          match parse_single (i + 1) "" with
          | Ok (w, next) -> Ok (w, next, false)
          | Error e -> Error e
        else if text.[i] = '"' then
          match parse_double (i + 1) "" with
          | Ok (w, next) -> Ok (w, next, false)
          | Error e -> Error e
        else
          match parse_bare i "" with
          | Ok (w, next) -> Ok (w, next, true)
          | Error e -> Error e
      in
      match parsed with
      | Error e -> Error e
      | Ok (word, next, is_bare) ->
          if next < n && (not (is_ws text.[next])) && text.[next] <> '#'
          then Error "adjacent/concatenated command elements"
          else if word = "" then Error "empty word"
          else if is_bare then
            match reject_unsupported_bare_word word with
            | Error e -> Error e
            | Ok () -> go next (word :: words)
          else go next (word :: words)
  in
  go 0 []

let windows_shell_tail_surfaces =
  [
    "deny_read_resolver glob scan/merge/expand";
    "sandbox_users provision/secrets/marker";
    "legacy backend spawn/wait/resize";
    "elevated backend runner transport";
    "windows_common runner frames";
    "uninstall processes/principals";
    "desktop ssh access grant";
    "helper copy freshness";
    "setup_launch retained handles";
    "token_user bounded SID copy";
    "group_change retry";
    "shell_detect + startup";
    "brokered credential restore";
    "powershell AST oracle contract";
    "tree-sitter bash/powershell tables + lowering";
  ]
