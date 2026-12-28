(* Completeness round 33 (2026-12-25), protocol line: cfg-arm
   layer.  Census (codex_cfg_arm_census.ml): 82 non-test
   #[cfg] attrs = 77 platform (unix 26, target_os="macos" 23,
   windows 13, target_os="linux" 5, not(windows) 3,
   not(target_os="windows") 2, target_os="windows" 2,
   not(unix) 2, all(test, not(target_os="windows")) 1 -- the
   last gates a test module, so 76 production platform arms +
   1 test-module arm) + 5 not(test); 28 cfg! macros; 1
   cfg_attr.  By crate, platform attrs: protocol 28, state 22,
   rollout 19, utils/path-uri 6, utils/absolute-path 2.

   Absent at round start: no per-arm registry and no single
   platform-decision home; production bodies assumed the unix
   host arm in most places (correct for the native build) with
   windows/macos arms bodied only where earlier rounds reached
   them (shell environment, path_from_rg_bytes).  This module
   is the platform-decision home: a cfg-condition evaluator
   plus the arm semantics as platform-parameterized decisions,
   reusing production bodies where they exist.  Arms whose
   effect is an OS call (macOS ACL FFI, windows private-file
   handles, seatbelt entry resolution) are modelled as the
   decision they make over their inputs, not executed.
   ococ overlap registered only; nothing reused. *)

module Aux = Codex_protocol_auxiliary_types
module Residual = Codex_pubfn_residual_protocol

(* ---- platform model + cfg evaluator ---- *)

type platform = Linux | Macos | Windows | Other_unix | Unknown

let is_unix = function
  | Linux | Macos | Other_unix -> true
  | Windows | Unknown -> false

let is_windows = function Windows -> true | _ -> false

let target_os = function
  | Linux -> Some "linux"
  | Macos -> Some "macos"
  | Windows -> Some "windows"
  | Other_unix | Unknown -> None

(* The native occx build runs on the unix host arm. *)
let native_platform = Linux

(* Evaluate a cfg condition string over a platform.  Grammar:
   unix | windows | test | target_os = "x" | not(c) |
   all(c, ...) | any(c, ...).  [test] is a separate axis. *)
let eval_cfg ~test platform cond =
  let s = cond in
  let n = String.length s in
  let pos = ref 0 in
  let skip () =
    while !pos < n && (s.[!pos] = ' ' || s.[!pos] = '\t') do
      incr pos
    done
  in
  let peek_word () =
    skip ();
    let start = !pos in
    while
      !pos < n
      && ((s.[!pos] >= 'a' && s.[!pos] <= 'z') || s.[!pos] = '_')
    do
      incr pos
    done;
    String.sub s start (!pos - start)
  in
  let expect c =
    skip ();
    if !pos < n && s.[!pos] = c then incr pos
    else invalid_arg ("eval_cfg: expected " ^ String.make 1 c)
  in
  let rec parse () =
    match peek_word () with
    | "unix" -> is_unix platform
    | "windows" -> is_windows platform
    | "test" -> test
    | "target_os" ->
        expect '=';
        skip ();
        expect '"';
        let start = !pos in
        while !pos < n && s.[!pos] <> '"' do
          incr pos
        done;
        let os = String.sub s start (!pos - start) in
        expect '"';
        target_os platform = Some os
    | "not" ->
        expect '(';
        let v = parse () in
        expect ')';
        not v
    | "all" ->
        expect '(';
        let rec items acc =
          let v = parse () in
          skip ();
          if !pos < n && s.[!pos] = ',' then (
            incr pos;
            items (acc && v))
          else acc && v
        in
        let v = items true in
        expect ')';
        v
    | "any" ->
        expect '(';
        let rec items acc =
          let v = parse () in
          skip ();
          if !pos < n && s.[!pos] = ',' then (
            incr pos;
            items (acc || v))
          else acc || v
        in
        let v = items false in
        expect ')';
        v
    | other -> invalid_arg ("eval_cfg: unknown cfg key " ^ other)
  in
  let v = parse () in
  skip ();
  if !pos <> n then invalid_arg "eval_cfg: trailing input";
  v

let cfg_platform cond platform = eval_cfg ~test:false platform cond

(* ---- shell_environment arms (protocol) ---- *)

let core_env_vars platform =
  if is_windows platform then Aux.windows_core_env_vars
  else Aux.unix_core_env_vars

let set_tool_call_id_env_var platform env id =
  Aux.set_tool_call_id_env_var_for_platform
    ~is_windows:(is_windows platform) env id

let populate_env platform vars policy thread_id =
  Aux.populate_env_for_platform ~is_windows:(is_windows platform) vars policy
    thread_id

(* create_env_from_vars cfg!(windows) PATHEXT workaround. *)
let create_env_from_vars platform vars policy thread_id =
  Residual.create_env_from_vars ~is_windows:(is_windows platform) vars policy
    thread_id

(* ---- path convention / platform identity (utils/path-uri) ---- *)

type path_convention = Posix | Windows_convention

let native_convention platform =
  if is_windows platform then Windows_convention else Posix

let platform_of_os = function
  | Some "linux" -> Linux
  | Some "macos" -> Macos
  | Some "windows" -> Windows
  | Some _ | None -> Unknown

let path_convention_of_platform = function
  | Linux | Macos | Other_unix -> Some Posix
  | Windows -> Some Windows_convention
  | Unknown -> None

(* Opaque fallback bytes: unix raw path bytes, windows UTF-16LE.
   Decoding on windows rejects odd byte counts. *)
let opaque_path_bytes platform path =
  if is_windows platform then
    (* modelled over the string's code points (BMP) *)
    let buf = Buffer.create (2 * String.length path) in
    String.iter
      (fun c ->
        Buffer.add_char buf c;
        Buffer.add_char buf '\x00')
      path;
    Buffer.contents buf
  else path

let decode_opaque_path_bytes platform bytes =
  if is_windows platform then
    if String.length bytes mod 2 = 1 then None
    else
      let buf = Buffer.create (String.length bytes / 2) in
      let i = ref 0 in
      while !i < String.length bytes do
        Buffer.add_char buf bytes.[!i];
        i := !i + 2
      done;
      Some (Buffer.contents buf)
  else Some bytes

(* ---- absolutize / home expansion (utils/absolute-path) ---- *)

(* path_with_base: unix joins relative paths onto the base;
   windows also joins rooted-but-driveless paths onto the base
   (has_root), and a drive-relative path (C:foo) keeps its
   prefix and takes the base's remaining components. *)
let path_with_base platform ~path ~base =
  if not (is_windows platform) then
    if String.length path > 0 && path.[0] = '/' then path
    else base ^ "/" ^ path
  else if
    String.length path >= 2
    && path.[1] = ':'
    && not (String.length path >= 3 && (path.[2] = '\\' || path.[2] = '/'))
  then
    (* drive-relative: prefix + base without its prefix + rest *)
    let prefix = String.sub path 0 2 in
    let rest = String.sub path 2 (String.length path - 2) in
    if rest = "" then prefix ^ "\\"
    else
      let base_rest =
        if String.length base >= 2 && base.[1] = ':' then
          String.sub base 2 (String.length base - 2)
        else base
      in
      prefix ^ base_rest ^ "\\" ^ rest
  else if String.length path > 0 && (path.[0] = '\\' || path.[0] = '/') then
    (* has_root: Path::join replaces the base's tail *)
    let drive =
      if String.length base >= 2 && base.[1] = ':' then String.sub base 0 2
      else ""
    in
    drive ^ path
  else base ^ "\\" ^ path

(* maybe_expand_home_directory: '~/' on every platform, '~\\'
   only on windows; '~user' never expands. *)
let home_relative_suffix platform path =
  if String.length path = 0 || path.[0] <> '~' then None
  else
    let rest = String.sub path 1 (String.length path - 1) in
    if rest = "" then Some rest
    else if rest.[0] = '/' then Some rest
    else if is_windows platform && rest.[0] = '\\' then Some rest
    else None

(* test_support::test_path_buf cfg!(windows) arm. *)
let test_path_buf platform unix_path =
  if is_windows platform then
    "C:\\"
    ^ String.concat "\\"
        (List.filter
           (fun seg -> seg <> "")
           (String.split_on_char '/' unix_path))
  else unix_path

(* ---- permissions cfg decisions (protocol) ---- *)

(* METADATA_LINKS / ambient metadata / inherited-metadata
   boundary: linux|macos only. *)
let metadata_links platform =
  cfg_platform "any(target_os = \"linux\", target_os = \"macos\")" platform

let inherited_metadata_boundary_supported platform ~access_is_deny
    ~has_missing_path_behavior ~source_is_protected_name =
  metadata_links platform && access_is_deny
  && not has_missing_path_behavior
  && source_is_protected_name

(* SlashTmp special path and legacy write intent: unix only. *)
let slash_tmp_supported platform = is_unix platform

(* optional_read on resolved entries: unix only. *)
let optional_read platform ~access_is_read ~skips_missing_path =
  is_unix platform && access_is_read && skips_missing_path

(* grants_root_write same-target deny sharing: unix only. *)
let root_deny_shares_target platform = is_unix platform

type fs_projection =
  | Native_projection
  | Linux_mounts
  | Preserve_mutable_roots
  | Pre_sandbox_executable

(* include_resolved_gitdirs by projection and platform. *)
let include_resolved_gitdirs platform = function
  | Native_projection | Linux_mounts -> platform = Linux
  | Preserve_mutable_roots -> platform = Macos
  | Pre_sandbox_executable -> false

(* Linux-only ELOOP writable-root filter in root preparation. *)
let drop_eloop_writable_root platform ~protect_metadata ~is_native
    ~can_write ~exists_is_eloop =
  platform = Linux && protect_metadata && is_native && can_write
  && exists_is_eloop

(* SeatbeltEntries/resolve_for_seatbelt: macos only.
   allows_reopening: linux only.  Seccomp error variants:
   linux only. *)
let seatbelt_available platform = platform = Macos
let allows_reopening_available platform = platform = Linux
let seccomp_variants_available platform = platform = Linux

(* macOS local-alias normalization (prepare_local_matching /
   with_path / metadata case alias): macos only; other
   platforms borrow the policy unchanged. *)
let local_alias_normalization platform = platform = Macos

(* normalize_metadata_case_alias decision: the component under
   the root must ASCII-case-match a protected metadata name,
   root components must match exactly or as case aliases on a
   case-insensitive filesystem, and a differently-cased
   metadata name requires the root filesystem to be
   case-insensitive. *)
let metadata_case_alias_applies ~name ~metadata_name ~root_components_match
    ~root_case_insensitive =
  String.lowercase_ascii name = String.lowercase_ascii metadata_name
  && root_components_match
  && (name = metadata_name || root_case_insensitive)

(* is_case_insensitive_filesystem pathconf decision:
   0 = insensitive, 1 = sensitive, -1/ENOENT = walk to parent,
   -1 with errno 0 = Unsupported, other values = error. *)
type case_sensitivity = Case_insensitive | Case_sensitive | Walk_to_parent
  | Case_unsupported | Case_error of int

let case_sensitivity_of_pathconf ~value ~errno_is_zero ~errno_is_not_found =
  match value with
  | 0 -> Case_insensitive
  | 1 -> Case_sensitive
  | -1 ->
      if errno_is_zero then Case_unsupported
      else if errno_is_not_found then Walk_to_parent
      else Case_error (-1)
  | other -> Case_error other

(* protected_targets: macos symlink-target normalization inside
   protected_link_paths; linux PermissionDenied literal-denial
   pop-and-retry. *)
let protected_link_macos_arm platform = platform = Macos

let protected_link_linux_retry platform ~literal_denial
    ~permission_denied =
  platform = Linux && literal_denial && permission_denied

(* permission_profile_intersection cfg! decisions. *)
let intersection_tmp_root platform ~shared_tmp =
  is_unix platform && shared_tmp

let intersection_private_tmp_rebind platform root =
  root = "/tmp" || (platform = Macos && root = "/private/tmp")

(* protocol.rs workspace-write roots: /tmp on unix unless
   excluded (and present as a directory). *)
let include_slash_tmp_root platform ~exclude_slash_tmp ~tmp_is_dir =
  is_unix platform && not exclude_slash_tmp && tmp_is_dir

(* ---- rollout arms ---- *)

(* compression materialize temp file mode 0o600: unix only. *)
let compression_temp_mode platform =
  if is_unix platform then Some 0o600 else None

(* FileState.change_time (ctime, ctime_nsec): unix only; a
   changed ctime makes same_file_state false even when len,
   mtime and permissions match. *)
let same_file_state platform ~len_eq ~mtime_eq ~permissions_eq ~ctime_eq =
  len_eq && mtime_eq && permissions_eq && ((not (is_unix platform)) || ctime_eq)

(* access_metadata::copy: unix fchown when uid/gid differ
   (before restoring permissions), then permissions, then
   mtime, then macos ACL replace (last); a delete-deny ACL
   entry rejects publication on macos. *)
let access_metadata_steps platform ~owner_differs =
  (if is_unix platform && owner_differs then [ "fchown" ] else [])
  @ [ "set_permissions"; "set_mtime" ]
  @ if platform = Macos then [ "replace_acl" ] else []

let acl_delete_deny_rejected platform ~has_delete_deny =
  platform = Macos && has_delete_deny

(* recorder directories_to_sync: unix only; deferred writers
   start empty and refill on open, flush syncs and clears. *)
let directories_to_sync_tracked platform = is_unix platform

(* search path_from_rg_bytes: unix raw bytes, non-unix lossy.
   Production bodies: Codex_private_fn_rollout_surface. *)
module Rg_unix = Codex_private_fn_rollout_surface.Path_from_rg_bytes_unix
module Rg_non_unix = Codex_private_fn_rollout_surface.Path_from_rg_bytes_windows

let path_from_rg_bytes platform bytes =
  if is_unix platform then Rg_unix.path_from_rg_bytes bytes
  else Rg_non_unix.path_from_rg_bytes bytes

(* ---- state arms ---- *)

(* private.rs unix checks: directory created 0o700, existing
   directory/file must have no group/other bits, file nlink
   must be 1; macos additionally check_acl DenyOnly; windows
   uses the guard handle + private-file helpers (modelled). *)
let private_dir_mode platform = if is_unix platform then Some 0o700 else None

let private_mode_ok platform mode =
  (not (is_unix platform)) || mode land 0o077 = 0

let private_file_ok platform ~mode ~nlink =
  (not (is_unix platform)) || (mode land 0o077 = 0 && nlink <= 1)

type acl_policy = Acl_deny_only | Acl_no_entries

(* check_acl decision over ACL entry tags (2 = extended deny):
   DenyOnly rejects any non-deny entry, NoEntries rejects any
   entry; no ACL (ENOENT) is Ok on macos.  Non-macos: no check. *)
let check_acl platform policy entry_tags =
  if platform <> Macos then Ok ()
  else
    match policy with
    | Acl_no_entries ->
        if entry_tags = [] then Ok ()
        else Error "ACL entries are not allowed"
    | Acl_deny_only ->
        if List.for_all (fun tag -> tag = 2) entry_tags then Ok ()
        else Error "ACL grants access beyond deny entries"

let private_windows_guard platform = is_windows platform

(* nfs.rs macos access check: NoEntries ACL plus group-access
   preservation across the replacement inode. *)
let nfs_macos_access_check platform = platform = Macos

(* nfs_migration: lock requires unix; permission confirmation
   inspects mode != 0o600 on unix only; migrate requires owner
   rw bits on unix; backup directory 0o700 on unix;
   replacement same_file is dev/ino equality on unix and
   always false elsewhere. *)
let nfs_migration_lock platform =
  if is_unix platform then Ok ()
  else
    Error
      "NFS database migration requires Unix filesystem locking and directory fsync"

let needs_permission_confirmation platform modes =
  is_unix platform && List.exists (fun mode -> mode land 0o777 <> 0o600) modes

let owner_rw_ok platform mode =
  (not (is_unix platform)) || mode land 0o600 = 0o600

let backup_dir_mode platform = if is_unix platform then Some 0o700 else None

let replacement_same_file platform ~source_dev_ino ~prepared_dev_ino =
  is_unix platform && source_dev_ino = prepared_dev_ino

(* ---- not(test) / cfg_attr arms ---- *)

(* app-server-protocol lib.rs: JsonSchema/TS are the real
   derives outside tests and noop macros under cfg(test). *)
let schema_derives_active ~test = not test

(* rollout constants: production arm vs cfg(test) arm. *)
let backfill_lease_seconds = 900
let startup_backfill_poll_interval_secs ~test = if test then 0.010 else 1.0
let startup_backfill_wait_timeout_secs ~test = if test then 2.0 else 30.0

(* PrecomputedExports cfg_attr(test, derive(...)): production
   set is Deserialize only. *)
let precomputed_exports_derives ~test =
  if test then [ "Debug"; "Deserialize"; "Eq"; "PartialEq"; "Serialize" ]
  else [ "Deserialize" ]

(* ---- checks ---- *)

let checks =
  [
    ( "cfg evaluator",
      cfg_platform "unix" Linux
      && cfg_platform "unix" Macos
      && not (cfg_platform "unix" Windows)
      && cfg_platform "windows" Windows
      && cfg_platform "not(windows)" Linux
      && cfg_platform "not(unix)" Windows
      && cfg_platform "target_os = \"macos\"" Macos
      && not (cfg_platform "target_os = \"macos\"" Linux)
      && cfg_platform "any(target_os = \"linux\", target_os = \"macos\")" Macos
      && not
           (cfg_platform "any(target_os = \"linux\", target_os = \"macos\")"
              Windows)
      && eval_cfg ~test:true Linux "all(test, not(target_os = \"windows\"))"
      && not
           (eval_cfg ~test:false Linux "all(test, not(target_os = \"windows\"))")
      && eval_cfg ~test:false Linux "not(test)" );
    ( "shell environment arms",
      List.mem "PATHEXT" (core_env_vars Windows)
      && not (List.mem "PATHEXT" (core_env_vars Linux))
      && List.mem "HOME" (core_env_vars Linux)
      && set_tool_call_id_env_var Windows
           [ ("codex_tool_call_id", "old"); ("PATH", "/bin") ]
           (Some "new")
         = [ ("PATH", "/bin"); ("CODEX_TOOL_CALL_ID", "new") ]
      && set_tool_call_id_env_var Linux
           [ ("codex_tool_call_id", "old") ]
           (Some "new")
         = [ ("codex_tool_call_id", "old"); ("CODEX_TOOL_CALL_ID", "new") ] );
    ( "create env pathext windows arm",
      create_env_from_vars Windows [] Aux.shell_environment_policy_default None
      = [ ("PATHEXT", ".COM;.EXE;.BAT;.CMD") ]
      && create_env_from_vars Linux [] Aux.shell_environment_policy_default None
         = [] );
    ( "path convention arms",
      native_convention Windows = Windows_convention
      && native_convention Macos = Posix
      && platform_of_os (Some "macos") = Macos
      && platform_of_os None = Unknown
      && path_convention_of_platform Unknown = None
      && path_convention_of_platform Windows = Some Windows_convention );
    ( "opaque path bytes arms",
      opaque_path_bytes Linux "/a" = "/a"
      && String.length (opaque_path_bytes Windows "/a") = 4
      && decode_opaque_path_bytes Windows (opaque_path_bytes Windows "/a")
         = Some "/a"
      && decode_opaque_path_bytes Windows "abc" = None
      && decode_opaque_path_bytes Linux "abc" = Some "abc" );
    ( "absolutize arms",
      path_with_base Linux ~path:"rel" ~base:"/base" = "/base/rel"
      && path_with_base Linux ~path:"/abs" ~base:"/base" = "/abs"
      && path_with_base Windows ~path:"\\rooted" ~base:"C:\\base"
         = "C:\\rooted"
      && path_with_base Windows ~path:"D:rel" ~base:"C:\\base"
         = "D:\\base\\rel"
      && path_with_base Windows ~path:"D:" ~base:"C:\\base" = "D:\\" );
    ( "home expansion arms",
      home_relative_suffix Linux "~/x" = Some "/x"
      && home_relative_suffix Linux "~\\x" = None
      && home_relative_suffix Windows "~\\x" = Some "\\x"
      && home_relative_suffix Windows "~user" = None
      && test_path_buf Windows "/tmp/example" = "C:\\tmp\\example"
      && test_path_buf Linux "/tmp/example" = "/tmp/example" );
    ( "permissions platform decisions",
      metadata_links Linux && metadata_links Macos
      && not (metadata_links Windows)
      && slash_tmp_supported Linux
      && not (slash_tmp_supported Windows)
      && optional_read Linux ~access_is_read:true ~skips_missing_path:true
      && not
           (optional_read Windows ~access_is_read:true
              ~skips_missing_path:true)
      && include_resolved_gitdirs Linux Native_projection
      && not (include_resolved_gitdirs Macos Native_projection)
      && include_resolved_gitdirs Macos Preserve_mutable_roots
      && not (include_resolved_gitdirs Linux Pre_sandbox_executable)
      && seatbelt_available Macos
      && allows_reopening_available Linux
      && seccomp_variants_available Linux
      && not (seccomp_variants_available Macos) );
    ( "metadata case alias decision",
      metadata_case_alias_applies ~name:".GIT" ~metadata_name:".git"
        ~root_components_match:true ~root_case_insensitive:true
      && not
           (metadata_case_alias_applies ~name:".GIT" ~metadata_name:".git"
              ~root_components_match:true ~root_case_insensitive:false)
      && metadata_case_alias_applies ~name:".git" ~metadata_name:".git"
           ~root_components_match:true ~root_case_insensitive:false
      && case_sensitivity_of_pathconf ~value:0 ~errno_is_zero:false
           ~errno_is_not_found:false
         = Case_insensitive
      && case_sensitivity_of_pathconf ~value:(-1) ~errno_is_zero:true
           ~errno_is_not_found:false
         = Case_unsupported );
    ( "intersection and slash tmp decisions",
      intersection_tmp_root Linux ~shared_tmp:true
      && not (intersection_tmp_root Windows ~shared_tmp:true)
      && intersection_private_tmp_rebind Macos "/private/tmp"
      && not (intersection_private_tmp_rebind Linux "/private/tmp")
      && include_slash_tmp_root Linux ~exclude_slash_tmp:false
           ~tmp_is_dir:true
      && not
           (include_slash_tmp_root Windows ~exclude_slash_tmp:false
              ~tmp_is_dir:true) );
    ( "rollout arms",
      compression_temp_mode Linux = Some 0o600
      && compression_temp_mode Windows = None
      && same_file_state Linux ~len_eq:true ~mtime_eq:true
           ~permissions_eq:true ~ctime_eq:false
         = false
      && same_file_state Windows ~len_eq:true ~mtime_eq:true
           ~permissions_eq:true ~ctime_eq:false
      && access_metadata_steps Macos ~owner_differs:true
         = [ "fchown"; "set_permissions"; "set_mtime"; "replace_acl" ]
      && access_metadata_steps Windows ~owner_differs:true
         = [ "set_permissions"; "set_mtime" ]
      && acl_delete_deny_rejected Macos ~has_delete_deny:true
      && directories_to_sync_tracked Linux
      && not (directories_to_sync_tracked Windows)
      && path_from_rg_bytes Linux "/a/b" = "/a/b"
      && path_from_rg_bytes Windows "/a/b" = "/a/b" );
    ( "state private arms",
      private_dir_mode Linux = Some 0o700
      && private_mode_ok Linux 0o700
      && not (private_mode_ok Linux 0o750)
      && private_mode_ok Windows 0o777
      && private_file_ok Linux ~mode:0o600 ~nlink:1
      && not (private_file_ok Linux ~mode:0o600 ~nlink:2)
      && check_acl Macos Acl_deny_only [ 2; 2 ] = Ok ()
      && check_acl Macos Acl_deny_only [ 1 ] <> Ok ()
      && check_acl Macos Acl_no_entries [] = Ok ()
      && check_acl Macos Acl_no_entries [ 2 ] <> Ok ()
      && check_acl Linux Acl_no_entries [ 2 ] = Ok ()
      && private_windows_guard Windows );
    ( "state nfs arms",
      nfs_migration_lock Linux = Ok ()
      && nfs_migration_lock Windows <> Ok ()
      && needs_permission_confirmation Linux [ 0o600; 0o644 ]
      && not (needs_permission_confirmation Windows [ 0o644 ])
      && owner_rw_ok Linux 0o600
      && not (owner_rw_ok Linux 0o400)
      && backup_dir_mode Linux = Some 0o700
      && replacement_same_file Linux ~source_dev_ino:(1, 2)
           ~prepared_dev_ino:(1, 2)
      && not
           (replacement_same_file Windows ~source_dev_ino:(1, 2)
              ~prepared_dev_ino:(1, 2)) );
    ( "not test and cfg attr arms",
      schema_derives_active ~test:false
      && not (schema_derives_active ~test:true)
      && backfill_lease_seconds = 900
      && startup_backfill_poll_interval_secs ~test:false = 1.0
      && startup_backfill_poll_interval_secs ~test:true = 0.010
      && startup_backfill_wait_timeout_secs ~test:false = 30.0
      && startup_backfill_wait_timeout_secs ~test:true = 2.0
      && precomputed_exports_derives ~test:false = [ "Deserialize" ]
      && List.length (precomputed_exports_derives ~test:true) = 5 );
  ]

let check_count = List.length checks
