(* Sandbox unit-test fifteenth round, spawn-prep cluster:
   8 of the 46 windows-sandbox-rs residual tests pinned this
   round (see codex_sandbox_unit_test_windows_residual_
   semantics for the other 38 and the C-class residual 3).
   env.rs + spawn_prep.rs bodies transcribed here; resolved/
   allow/cap bodies run from the round-13 module, profile-root
   resolution and sensitive-root filter from
   Codex_windows_identity_setup_semantics.  Host boundaries:
   home_dir injected for the denybin base, USERPROFILE and
   process PATH/PATHEXT read as upstream reads them.
   platform_verified = false. *)

module A = Codex_sandbox_unit_test_windows_allow_resolved_semantics
module P = Codex_permission_profile
module R = Codex_sandbox_unit_test_windows_residual_semantics
module W = Codex_windows_identity_setup_semantics

let platform_verified = false
let pinned_count = 8
let tempdir = R.tempdir
let mkdir_p = R.mkdir_p
let join = R.join
let exists = R.exists
let canonical = R.canonical
let log_note = R.log_note
let write_file = R.write_file
let workspace_write_root_overlaps_path =
  R.workspace_write_root_overlaps_path
let canonicalize_path = R.canonicalize_path

(* ---- env.rs + spawn_prep.rs transcription ---- *)

type env_map = (string * string) list ref

let env_get env key = List.assoc_opt key !env

let env_set env key value =
  env := (key, value) :: List.filter (fun (k, _) -> k <> key) !env

let env_entry env key value =
  if not (List.mem_assoc key !env) then env_set env key value

let normalize_null_device_env env =
  env :=
    List.map
      (fun (k, v) ->
        let t = String.lowercase_ascii (String.trim v) in
        if t = "/dev/null" || t = "\\\\dev\\null" then (k, "NUL")
        else (k, v))
      !env

let ensure_non_interactive_pager env =
  env_entry env "GIT_PAGER" "more.com";
  env_entry env "PAGER" "more.com";
  env_entry env "LESS" ""

let inherit_path_env env =
  (if not (List.mem_assoc "PATH" !env) then
     match Sys.getenv_opt "PATH" with
     | Some path -> env_set env "PATH" path
     | None -> ());
  if not (List.mem_assoc "PATHEXT" !env) then
    match Sys.getenv_opt "PATHEXT" with
    | Some pathext -> env_set env "PATHEXT" pathext
    | None -> ()

let ensure_denybin tools home_dir =
  let base = join home_dir ".sbx-denybin" in
  mkdir_p base;
  List.iter
    (fun tool ->
      List.iter
        (fun ext ->
          let path = join base (tool ^ ext) in
          if not (exists path) then
            write_file path "@echo off\r\nexit /b 1\r\n")
        [ ".bat"; ".cmd" ])
    tools;
  base

let prepend_path env prefix =
  let existing =
    match env_get env "PATH" with
    | Some path -> path
    | None -> (
        match Sys.getenv_opt "PATH" with Some path -> path | None -> "")
  in
  let first =
    match String.split_on_char ';' existing with
    | head :: _ -> head
    | [] -> ""
  in
  if String.lowercase_ascii first <> String.lowercase_ascii prefix then
    env_set env "PATH"
      (if existing = "" then prefix else prefix ^ ";" ^ existing)

let reorder_pathext_for_stubs env =
  let default =
    match env_get env "PATHEXT" with
    | Some value -> value
    | None -> (
        match Sys.getenv_opt "PATHEXT" with
        | Some value -> value
        | None -> ".COM;.EXE;.BAT;.CMD")
  in
  let exts =
    List.filter (fun e -> e <> "") (String.split_on_char ';' default)
  in
  let upper = List.map String.uppercase_ascii exts in
  let front =
    List.filter_map
      (fun want ->
        let rec find i = function
          | [] -> None
          | e :: rest ->
              if e = want then Some (List.nth exts i)
              else find (i + 1) rest
        in
        find 0 upper)
      [ ".BAT"; ".CMD" ]
  in
  let rest =
    List.filter
      (fun e ->
        let up = String.uppercase_ascii e in
        up <> ".BAT" && up <> ".CMD")
      exts
  in
  env_set env "PATHEXT" (String.concat ";" (front @ rest))

(* home_dir is the dirs_next host boundary, injected so the
   denybin stubs land under a temp home in tests. *)
let apply_no_network_to_env env home_dir =
  env_set env "SBX_NONET_ACTIVE" "1";
  List.iter
    (fun (key, value) -> env_entry env key value)
    [ ("HTTP_PROXY", "http://127.0.0.1:9");
      ("HTTPS_PROXY", "http://127.0.0.1:9");
      ("ALL_PROXY", "http://127.0.0.1:9");
      ("NO_PROXY", "localhost,127.0.0.1,::1");
      ("PIP_NO_INDEX", "1");
      ("PIP_DISABLE_PIP_VERSION_CHECK", "1");
      ("NPM_CONFIG_OFFLINE", "true");
      ("CARGO_NET_OFFLINE", "true");
      ("GIT_HTTP_PROXY", "http://127.0.0.1:9");
      ("GIT_HTTPS_PROXY", "http://127.0.0.1:9");
      ("GIT_SSH_COMMAND", "cmd /c exit 1");
      ("GIT_ALLOW_PROTOCOLS", "") ];
  let base = ensure_denybin [ "ssh"; "scp" ] home_dir in
  List.iter
    (fun tool ->
      List.iter
        (fun ext ->
          let path = join base (tool ^ ext) in
          if exists path then try Unix.unlink path with _ -> ())
        [ ".bat"; ".cmd" ])
    [ "curl"; "wget" ];
  prepend_path env base;
  reorder_pathext_for_stubs env

type spawn_context = {
  permissions : A.resolved;
  current_dir : string;
  logs_base_dir : string option;
  uses_write_capabilities : bool;
}

type spawn_prep_options = {
  inherit_path : bool;
  add_git_safe_directory : bool;
}

let prepare_spawn_context_common profile workspace_roots codex_home cwd
    env command options =
  match
    A.try_from_permission_profile_for_workspace_roots profile
      workspace_roots
  with
  | Error _ as e -> e
  | Ok permissions ->
      normalize_null_device_env env;
      ensure_non_interactive_pager env;
      if options.inherit_path then inherit_path_env env;
      if options.add_git_safe_directory then
        env := A.inject_git_safe_directory !env cwd;
      mkdir_p codex_home;
      let sandbox_base = join codex_home ".sandbox" in
      mkdir_p sandbox_base;
      log_note
        ("START: " ^ String.concat " " command)
        (Some sandbox_base);
      Ok
        { permissions; current_dir = cwd;
          logs_base_dir = Some sandbox_base;
          uses_write_capabilities =
            A.uses_write_capabilities_for_cwd permissions cwd !env }

let prepare_legacy_spawn_context profile workspace_roots codex_home cwd
    env command options home_dir =
  match
    prepare_spawn_context_common profile workspace_roots codex_home cwd
      env command options
  with
  | Error _ as e -> e
  | Ok common ->
      if A.should_apply_network_block common.permissions then
        apply_no_network_to_env env home_dir;
      Ok common

let canonical_existing paths =
  List.filter_map
    (fun path -> if exists path then Some (canonical path) else None)
    paths

let effective_write_roots_for_permissions permissions cwd env codex_home
    write_roots_override =
  let write_roots =
    match write_roots_override with
    | Some roots -> canonical_existing roots
    | None ->
        let roots =
          List.map
            (fun w -> w.A.root)
            (A.writable_roots_for_cwd permissions cwd env)
        in
        canonical_existing roots
        |> List.fold_left
             (fun acc root ->
               if List.mem root acc then acc else acc @ [ root ])
             []
  in
  let write_roots =
    W.resolve_profile_roots
      ~canonicalize:(fun path ->
        try Ok (Unix.realpath path)
        with Unix.Unix_error (err, _, _) ->
          Error (Unix.error_message err))
      ~read_dir:(fun path ->
        try
          Ok
            (Sys.readdir path |> Array.to_list
            |> List.map (fun name -> (name, join path name)))
        with Sys_error msg -> Error msg)
      ~ssh_config_dependency_paths:(fun _ -> [])
      ~user_profile:(Sys.getenv_opt "USERPROFILE")
      write_roots
  in
  W.filter_sensitive_write_roots
    ~canonicalize:(fun path ->
      try Ok (Unix.realpath path)
      with Unix.Unix_error (err, _, _) ->
        Error (Unix.error_message err))
    write_roots codex_home

let legacy_session_capability_roots permissions current_dir env
    codex_home =
  let allow_paths =
    (A.compute_allow_paths_for_permissions permissions current_dir env)
      .A.allow
  in
  if A.uses_write_capabilities_for_cwd permissions current_dir env then
    effective_write_roots_for_permissions permissions current_dir env
      codex_home (Some allow_paths)
  else allow_paths

type root_capability_sid = { root : string; sid_str : string }

let root_capability_sids codex_home cwd allow_paths =
  let roots =
    List.sort
      (fun a b ->
        String.compare (canonicalize_path a) (canonicalize_path b))
      allow_paths
  in
  let rec dedup = function
    | a :: (b :: _ as rest) ->
        if canonicalize_path a = canonicalize_path b then dedup rest
        else a :: dedup rest
    | roots -> roots
  in
  List.map
    (fun root ->
      { root;
        sid_str =
          A.workspace_write_cap_sid_for_root codex_home cwd root })
    (dedup roots)

let deny_root_capabilities_for_path path root_sids =
  let matching =
    List.filter
      (fun root_sid ->
        workspace_write_root_overlaps_path root_sid.root path)
      root_sids
  in
  if matching = [] then root_sids else matching

let workspace_profile network writable_roots exclude_tmpdir exclude_slash
    =
  P.workspace_write_with ~writable_roots ~network
    ~exclude_tmpdir_env_var:exclude_tmpdir
    ~exclude_slash_tmp:exclude_slash

let should_apply_network_block profile =
  match A.try_from_permission_profile_for_workspace_roots profile [] with
  | Ok permissions -> A.should_apply_network_block permissions
  | Error _ -> false

let check_no_network_env_rewrite_applies_for_workspace_write () =
  should_apply_network_block P.workspace_write

let check_no_network_env_rewrite_skips_when_network_access_is_allowed () =
  not
    (should_apply_network_block
       (workspace_profile P.Network_enabled [] false false))

let check_legacy_spawn_env_applies_offline_network_rewrite () =
  let codex_home = tempdir () in
  let cwd = tempdir () in
  let home_dir = tempdir () in
  let env = ref [] in
  match
    prepare_legacy_spawn_context P.workspace_write [ cwd ] codex_home
      cwd env [ "cmd.exe" ]
      { inherit_path = true; add_git_safe_directory = false }
      home_dir
  with
  | Error _ -> false
  | Ok _context ->
      env_get env "SBX_NONET_ACTIVE" = Some "1"
      && env_get env "HTTP_PROXY" = Some "http://127.0.0.1:9"

let check_common_spawn_env_keeps_network_env_unchanged () =
  let codex_home = tempdir () in
  let cwd = tempdir () in
  let env = ref [ ("HTTP_PROXY", "http://user.proxy:8080") ] in
  match
    prepare_spawn_context_common P.workspace_write [ cwd ] codex_home
      cwd env [ "cmd.exe" ]
      { inherit_path = true; add_git_safe_directory = true }
  with
  | Error _ -> false
  | Ok context ->
      context.uses_write_capabilities
      && env_get env "SBX_NONET_ACTIVE" = None
      && env_get env "HTTP_PROXY" = Some "http://user.proxy:8080"

let check_legacy_session_capability_roots_use_runtime_workspace_roots_for_workspace_root
    () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let workspace_root = join tmp "workspace" in
  let command_cwd = join workspace_root "subdir" in
  mkdir_p codex_home;
  mkdir_p command_cwd;
  let profile =
    workspace_profile P.Network_restricted [] true true
  in
  match
    A.try_from_permission_profile_for_workspace_roots profile
      [ workspace_root ]
  with
  | Error _ -> false
  | Ok permissions ->
      legacy_session_capability_roots permissions command_cwd []
        codex_home
      = [ canonical workspace_root ]

let check_root_capability_sids_only_include_active_roots () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let workspace = join tmp "workspace" in
  let active_root = join tmp "active-root" in
  let stale_root = join tmp "stale-root" in
  mkdir_p codex_home;
  mkdir_p workspace;
  mkdir_p active_root;
  mkdir_p stale_root;
  let stale_sid =
    A.workspace_write_cap_sid_for_root codex_home workspace stale_root
  in
  let active_sid =
    A.workspace_write_cap_sid_for_root codex_home workspace active_root
  in
  let workspace_sid =
    A.workspace_write_cap_sid_for_root codex_home workspace workspace
  in
  let caps = A.load_or_create_cap_sids codex_home in
  let sid_strs =
    List.map
      (fun root_sid -> root_sid.sid_str)
      (root_capability_sids codex_home workspace
         [ workspace; active_root ])
  in
  List.length sid_strs = 2
  && List.mem workspace_sid sid_strs
  && List.mem active_sid sid_strs
  && not (List.mem stale_sid sid_strs)
  && not (List.mem caps.A.workspace sid_strs)

let check_legacy_deny_path_includes_nested_active_root_sid () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let workspace = join tmp "workspace" in
  let protected_dir = join workspace ".codex" in
  let nested_root = join protected_dir "nested-root" in
  let unrelated_root = join tmp "unrelated-root" in
  mkdir_p codex_home;
  mkdir_p workspace;
  mkdir_p nested_root;
  mkdir_p unrelated_root;
  let workspace_sid =
    A.workspace_write_cap_sid_for_root codex_home workspace workspace
  in
  let nested_sid =
    A.workspace_write_cap_sid_for_root codex_home workspace nested_root
  in
  let unrelated_sid =
    A.workspace_write_cap_sid_for_root codex_home workspace
      unrelated_root
  in
  let root_sids =
    root_capability_sids codex_home workspace
      [ workspace; nested_root; unrelated_root ]
  in
  let deny_sid_strs =
    List.map
      (fun root_sid -> root_sid.sid_str)
      (deny_root_capabilities_for_path protected_dir root_sids)
  in
  deny_sid_strs = [ workspace_sid; nested_sid ]
  && not (List.mem unrelated_sid deny_sid_strs)

let check_legacy_capability_roots_use_effective_write_roots () =
  let tmp = tempdir () in
  let codex_home = join tmp "codex-home" in
  let workspace = join tmp "workspace" in
  let active_root = join tmp "active-root" in
  let sandbox_root = join codex_home ".sandbox" in
  mkdir_p codex_home;
  mkdir_p workspace;
  mkdir_p active_root;
  mkdir_p sandbox_root;
  let writable_roots = [ active_root; codex_home; sandbox_root ] in
  let profile =
    workspace_profile P.Network_restricted writable_roots true true
  in
  match
    A.try_from_permission_profile_for_workspace_roots profile
      [ workspace ]
  with
  | Error _ -> false
  | Ok permissions ->
      let roots =
        legacy_session_capability_roots permissions workspace []
          codex_home
      in
      List.mem (canonical workspace) roots
      && List.mem (canonical active_root) roots
      && not (List.mem (canonical codex_home) roots)
      && not (List.mem (canonical sandbox_root) roots)


let checks =
  [ ("no_network_env_rewrite_applies_for_workspace_write",
     check_no_network_env_rewrite_applies_for_workspace_write ());
    ("no_network_env_rewrite_skips_when_network_access_is_allowed",
     check_no_network_env_rewrite_skips_when_network_access_is_allowed ());
    ("legacy_spawn_env_applies_offline_network_rewrite",
     check_legacy_spawn_env_applies_offline_network_rewrite ());
    ("common_spawn_env_keeps_network_env_unchanged",
     check_common_spawn_env_keeps_network_env_unchanged ());
    ("legacy_session_capability_roots_use_runtime_workspace_roots_for_workspace_root",
     check_legacy_session_capability_roots_use_runtime_workspace_roots_for_workspace_root ());
    ("root_capability_sids_only_include_active_roots",
     check_root_capability_sids_only_include_active_roots ());
    ("legacy_deny_path_includes_nested_active_root_sid",
     check_legacy_deny_path_includes_nested_active_root_sid ());
    ("legacy_capability_roots_use_effective_write_roots",
     check_legacy_capability_roots_use_effective_write_roots ()) ]
