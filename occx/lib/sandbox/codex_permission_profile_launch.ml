(* Permission-profile launch supply for the debug-sandbox arm
   (cli/src/debug_sandbox.rs load_debug_sandbox_config +
   core/src/config/permissions.rs compile_permission_profile /
   compile_filesystem_permission, permission_path.rs), split out
   of codex_debug_sandbox_command in fix round 11 and
   re-exported there by include, so root consumption names are
   unchanged. 1:1 copy-style transcription of the upstream
   selection/compiler decisions; ococ has no debug-sandbox or
   permission-profile equivalent (overlap registered only). *)

type enforcement = Managed | Disabled | External

type profile_launch = {
  launch_enforcement : enforcement;
  launch_profile_json : string;
  launch_network_enabled : bool;
}

let built_in_permission_profiles =
  [ ":read-only"; ":workspace"; ":danger-full-access" ]

(* default_permissions resolution errors (core config
   permissions.rs), verbatim. [defined_profiles] is None when
   the effective config has no [permissions] table at all and
   Some names when the table exists (possibly empty: an empty
   table yields the undefined-profile error, not the
   missing-table error -- oracle pass 10). Builtins resolve
   with or without a table. *)
let permission_profile_name_error ~defined_profiles name =
  if List.mem name built_in_permission_profiles then None
  else if String.length name > 0 && name.[0] = ':' then
    Some
      (Printf.sprintf
         "default_permissions refers to unknown built-in profile \
          `%s`"
         name)
  else
    match defined_profiles with
    | None ->
        Some "default_permissions requires a `[permissions]` table"
    | Some names ->
        if List.mem name names then None
        else
          Some
            (Printf.sprintf
               "default_permissions refers to undefined profile `%s`"
               name)

(* Builtin profile launch shapes in the legacy SandboxPolicy
   JSON the Linux helper already accepts (the same shapes the
   root arm builds for sandbox_mode): :read-only is managed
   read-only with restricted network, :workspace is managed
   workspace-write rooted at the command cwd with restricted
   network, :danger-full-access is Disabled with network
   enabled and no marker. Defined [permissions.<name>]
   profiles resolve in cli/core config; this covers builtins
   only. *)
let builtin_permission_profile_launch ~cwd = function
  | ":read-only" ->
      Some
        { launch_enforcement = Managed;
          launch_profile_json =
            "{\"type\":\"read-only\",\"network_access\":false}";
          launch_network_enabled = false }
  | ":workspace" ->
      Some
        { launch_enforcement = Managed;
          launch_profile_json =
            Printf.sprintf
              "{\"type\":\"workspace-write\",\"writable_roots\":[%S],\
               \"network_access\":false,\
               \"exclude_tmpdir_env_var\":false,\
               \"exclude_slash_tmp\":false}"
              cwd;
          launch_network_enabled = false }
  | ":danger-full-access" ->
      Some
        { launch_enforcement = Disabled;
          launch_profile_json = "{\"type\":\"danger-full-access\"}";
          launch_network_enabled = true }
  | _ -> None

(* ---- pass 11 supply: defined profiles + launch selection ----
   Root consumed the pass 10 supply (4eb5cbd9): builtin -P and
   --sandbox-state-json effects flipped (verdicts 440/441 pass
   11 acceptance). Remaining true-diffs are the config-driven
   paths root does not consume yet: 443 default_permissions
   from -c / config file (builtin or defined) has no effect,
   444 a defined [permissions.<name>] without
   default_permissions fails occx config load before -P can
   supply it, and new 446 an ambient sandbox_mode in the
   config file is honored where upstream forces read-only
   unless sandbox_mode arrives as a -c override or permission
   profiles are active (debug_sandbox.rs
   load_debug_sandbox_config: -P is pushed as a
   default_permissions cli override before config load, then
   config_uses_permission_profiles / legacy-override decide
   the forced-read-only second pass). The pure layer below is
   the sandbox-side supply for that consumption: launch-source
   selection in upstream precedence, the profiles-without-
   default gate over the effective selection (-P already
   injected), and defined-profile resolution (extends chain,
   builtin parents, filesystem entries, network, workspace
   roots) into the managed profile JSON the helper accepts.
   Root extracts the [permissions] table from effective config
   into defined_permission_profile records; scoped filesystem
   tables into profile_scoped_filesystem triples (a scoped "."
   entry may also flatten to the bare key). ococ has no
   debug-sandbox
   equivalent (overlap registered only).

   Pass 12 (fix round 11): the entry compiler below now follows
   compile_filesystem_permission / permission_path.rs exactly
   where the pass 11 supply approximated: a relative plain key
   is the verbatim must-be-absolute error (not cwd-joined),
   ~/... resolves against the home directory, an unknown
   :special key is ignored (upstream warning, entry dropped),
   read/write globs only accept a trailing /** (other globs are
   the verbatim deny-only error), a scoped entry under
   :root/:minimal/:tmpdir/:slash_tmp is the verbatim
   nested-entries error, scoped subpaths are validated as
   descendant paths, scoped workspace-roots glob deny
   materializes per root, glob_scan_max_depth = 0 is the
   verbatim error, and a defined profile name with the
   reserved ':' prefix is rejected before selection. Oracle
   real-run pass 12 confirmed each wording/shape. *)

type defined_permission_profile = {
  profile_extends : string option;
  (* (path-or-special, access) in config order; access is the
     TOML spelling read/write/none (deny accepted). Special
     keys: :root :minimal :workspace_roots :project_roots
     :tmpdir :slash_tmp, optionally scoped ":workspace_roots/
     <subpath>"; glob keys keep their pattern spelling. *)
  profile_filesystem : (string * string) list;
  (* Scoped tables as (base, subpath, access) triples, kept
     unflattened so an absolute base stays distinguishable
     from a bare path. *)
  profile_scoped_filesystem : (string * string * string) list;
  profile_network_enabled : bool option;
  (* Enabled workspace_roots entries only. *)
  profile_workspace_roots : string list;
  (* filesystem.glob_scan_max_depth, when set. *)
  profile_glob_scan_max_depth : int option;
}

let empty_defined_permission_profile =
  { profile_extends = None; profile_filesystem = [];
    profile_scoped_filesystem = [];
    profile_network_enabled = None; profile_workspace_roots = [];
    profile_glob_scan_max_depth = None }

(* Launch-source precedence (debug_sandbox.rs): a sandbox
   state wins outright; -P is injected as the
   default_permissions override so it beats a config
   default_permissions and any sandbox_mode; a -c
   default_permissions beats a -c sandbox_mode override in
   either order (pass 11 real-run), but a -c sandbox_mode
   override beats a config-file default_permissions (config
   :workspace + -c sandbox_mode='read-only' is denied, config
   :read-only + -c sandbox_mode='workspace-write' writes);
   a config-file default_permissions beats an ambient
   config-file sandbox_mode; otherwise the forced
   read-only default applies and an ambient config-file
   sandbox_mode is ignored (verdict 446). *)
type sandbox_launch_source =
  | Launch_from_state
  | Launch_from_profile_name of string
  | Launch_from_default_permissions of string
  | Launch_from_legacy_sandbox_mode_override
  | Launch_forced_read_only

let select_sandbox_launch_source ~state_present ~profile_name
    ~cli_default_permissions ~config_default_permissions
    ~cli_sandbox_mode_override =
  if state_present then Launch_from_state
  else
    match profile_name with
    | Some name -> Launch_from_profile_name name
    | None -> (
        match cli_default_permissions with
        | Some name -> Launch_from_default_permissions name
        | None ->
            if cli_sandbox_mode_override then
              Launch_from_legacy_sandbox_mode_override
            else
              match config_default_permissions with
              | Some name -> Launch_from_default_permissions name
              | None -> Launch_forced_read_only)

(* The [permissions]-without-default gate (core config
   mod.rs), evaluated over the effective selection: -P has
   already been injected as default_permissions, so a defined
   profile selected by -P does not trip it (verdict 444); an
   empty [permissions] table defines no profiles and does not
   trip it either (pass 11: empty table + -P nosuch is the
   undefined-profile error, empty table alone runs); a legacy
   sandbox_mode selection suppresses it (pass 12: defined
   profile + -c sandbox_mode='workspace-write' runs). The gate
   is a config-load error, so it fires even when a sandbox
   state is present (pass 12: state + defined-no-default is
   this error, not a state launch); root must evaluate it
   before the state launch, in load order. Credentials-only
   profiles do not count as defined profiles upstream
   (merge_managed_permission_profiles retains them out). *)
let permissions_profiles_gate_error ~defined_profile_count
    ~effective_default_permissions ~legacy_sandbox_mode_selected =
  if
    defined_profile_count > 0
    && effective_default_permissions = None
    && not legacy_sandbox_mode_selected
  then
    Some
      "config defines `[permissions]` profiles but does not set \
       `default_permissions`"
  else None

(* Builtin parent filesystem entries (extensible_builtin_
   parent_profile: :read-only and :workspace only;
   :danger-full-access is not extensible). *)
let builtin_parent_filesystem = function
  | ":read-only" -> Some [ (":root", "read") ]
  | ":workspace" ->
      Some
        [ (":root", "read"); (":workspace_roots", "write");
          (":tmpdir", "write"); (":slash_tmp", "write") ]
  | _ -> None

(* Filesystem entry compiler (compile_filesystem_permission +
   permission_path.rs), over the flattened key spelling root
   extracts: a bare key is an Access entry, "<key>/<subpath>"
   is a Scoped entry (scoped "." flattened to the bare key).
   Errors are the upstream wordings verbatim; an unknown
   :special key compiles to no entry (upstream startup
   warning, ignored). [home_dir] resolves ~/... keys and
   workspace roots; relative workspace roots resolve against
   [cwd] (ConfigPathContext base is the resolved cwd). *)
let profile_entry_json ~cwd ~home_dir ~workspace_roots (key, access) =
  let access = if access = "none" then "deny" else access in
  let special kind =
    Printf.sprintf
      "{\"path\":{\"type\":\"special\",\"value\":{\"kind\":%S}},\
       \"access\":%S}"
      kind access
  in
  let path_entry path =
    Printf.sprintf
      "{\"path\":{\"type\":\"path\",\"path\":%S},\"access\":%S}" path
      access
  in
  let glob_entry pattern =
    Printf.sprintf
      "{\"path\":{\"type\":\"glob_pattern\",\"pattern\":%S},\
       \"access\":%S}"
      pattern access
  in
  let starts prefix s =
    String.length s >= String.length prefix
    && String.sub s 0 (String.length prefix) = prefix
  in
  let contains_glob s =
    String.contains s '*' || String.contains s '?'
    || String.contains s '[' || String.contains s ']'
  in
  let strip_trailing_glob s =
    if
      String.length s >= 3
      && String.sub s (String.length s - 3) 3 = "/**"
    then String.sub s 0 (String.length s - 3)
    else s
  in
  (* permission_path::absolute_path: absolute or ~/... only. *)
  let absolute_path path =
    if starts "/" path then Ok path
    else if path = "~" || starts "~/" path then
      match home_dir with
      | Some home ->
          Ok (home ^ String.sub path 1 (String.length path - 1))
      | None ->
          Error
            (Printf.sprintf
               "filesystem path `%s` must be absolute, use `~/...`, \
                or start with `:`"
               path)
    else
      Error
        (Printf.sprintf
           "filesystem path `%s` must be absolute, use `~/...`, or \
            start with `:`"
           path)
  in
  (* permission_path::relative_subpath. *)
  let relative_subpath subpath =
    let parts = String.split_on_char '/' subpath in
    match parts with
    | first :: rest
      when subpath <> "" && first <> "" && first <> "." && first <> ".."
           && not (List.mem ".." rest) ->
        Ok subpath
    | _ ->
        Error
          (Printf.sprintf
             "filesystem subpath `%s` must be a descendant path \
              without `.` or `..` components"
             subpath)
  in
  let roots = cwd :: workspace_roots in
  (* compile_filesystem_access_path over a bare (unscoped) key. *)
  let bare key =
    match key with
    | ":root" -> Ok [ special "root" ]
    | ":minimal" -> Ok [ special "minimal" ]
    | ":tmpdir" -> Ok [ special "tmpdir" ]
    | ":slash_tmp" -> Ok [ special "slash_tmp" ]
    | ":workspace_roots" | ":project_roots" ->
        Ok (List.map path_entry roots)
    | _ when starts ":" key -> Ok []
    | _ ->
        if not (contains_glob key) then
          Result.map (fun path -> [ path_entry path ])
            (absolute_path key)
        else if access = "deny" then
          Result.map (fun path -> [ glob_entry path ])
            (absolute_path key)
        else
          let stripped = strip_trailing_glob key in
          if contains_glob stripped then
            Error
              (Printf.sprintf
                 "filesystem glob path `%s` only supports `deny` \
                  access; use an exact path or trailing `/**` for \
                  `%s` subtree access"
                 key access)
          else
            Result.map (fun path -> [ path_entry path ])
              (absolute_path stripped)
  in
  (* Scoped special-base entries also arrive flattened as
     "<base>/<subpath>" keys; scoped absolute/home bases use
     [profile_scoped_entry_json] below. *)
  let scoped_special =
    List.find_map
      (fun base ->
        if starts (base ^ "/") key then
          Some
            ( base,
              String.sub key (String.length base + 1)
                (String.length key - String.length base - 1) )
        else None)
      [ ":workspace_roots"; ":project_roots"; ":root"; ":minimal";
        ":tmpdir"; ":slash_tmp" ]
  in
  match scoped_special with
  | Some ((":workspace_roots" | ":project_roots"), subpath) -> (
      if subpath = "." then Ok (List.map path_entry roots)
      else if subpath = "~" || starts "~/" subpath then
        (* Scoped home-relative entry compiles as a bare path. *)
        bare subpath
      else
        match relative_subpath subpath with
        | Error _ as e -> e
        | Ok subpath ->
            if contains_glob subpath then
              if access = "deny" then
                Ok
                  (List.map
                     (fun root -> glob_entry (root ^ "/" ^ subpath))
                     roots)
              else
                let stripped = strip_trailing_glob subpath in
                if contains_glob stripped then
                  Error
                    (Printf.sprintf
                       "filesystem glob path `%s` only supports \
                        `deny` access; use an exact path or trailing \
                        `/**` for `%s` subtree access"
                       subpath access)
                else
                  Ok
                    (List.map
                       (fun root -> path_entry (root ^ "/" ^ stripped))
                       roots)
            else
              Ok
                (List.map
                   (fun root -> path_entry (root ^ "/" ^ subpath))
                   roots))
  | Some (base, _subpath) ->
      Error
        (Printf.sprintf
           "filesystem path `%s` does not support nested entries" base)
  | None ->
      if starts ":" key && String.contains key '/' then
        (* Unknown special with a nested entry: warning, ignored. *)
        Ok []
      else bare key

(* Scoped entry under an absolute or ~/... base
   (compile_scoped_filesystem_path / _pattern): the subpath
   must be a descendant path, a glob subpath is deny-only
   (trailing /** read/write strips to the exact subtree). *)
let profile_scoped_entry_json ~cwd ~home_dir ~workspace_roots
    (base, subpath, access) =
  if String.length base > 0 && base.[0] = ':' then
    profile_entry_json ~cwd ~home_dir ~workspace_roots
      (base ^ "/" ^ subpath, access)
  else
    let access = if access = "none" then "deny" else access in
    let contains_glob s =
      String.contains s '*' || String.contains s '?'
      || String.contains s '[' || String.contains s ']'
    in
    let base_path =
      if String.length base > 0 && base.[0] = '/' then Ok base
      else if base = "~" || (String.length base >= 2 && String.sub base 0 2 = "~/")
      then
        match home_dir with
        | Some home -> Ok (home ^ String.sub base 1 (String.length base - 1))
        | None ->
            Error
              (Printf.sprintf
                 "filesystem path `%s` must be absolute, use `~/...`, \
                  or start with `:`"
                 base)
      else
        Error
          (Printf.sprintf
             "filesystem path `%s` must be absolute, use `~/...`, or \
              start with `:`"
             base)
    in
    match base_path with
    | Error _ as e -> e
    | Ok base_path ->
        if subpath = "." then
          Ok
            [ Printf.sprintf
                "{\"path\":{\"type\":\"path\",\"path\":%S},\"access\":%S}"
                base_path access ]
        else
          let parts = String.split_on_char '/' subpath in
          match parts with
          | first :: rest
            when subpath <> "" && first <> "" && first <> "."
                 && first <> ".." && not (List.mem ".." rest) ->
              if contains_glob subpath && access <> "deny" then
                let stripped =
                  if
                    String.length subpath >= 3
                    && String.sub subpath (String.length subpath - 3) 3
                       = "/**"
                  then String.sub subpath 0 (String.length subpath - 3)
                  else subpath
                in
                if contains_glob stripped then
                  Error
                    (Printf.sprintf
                       "filesystem glob path `%s` only supports \
                        `deny` access; use an exact path or trailing \
                        `/**` for `%s` subtree access"
                       subpath access)
                else
                  Ok
                    [ Printf.sprintf
                        "{\"path\":{\"type\":\"path\",\"path\":%S},\
                         \"access\":%S}"
                        (base_path ^ "/" ^ stripped) access ]
              else if contains_glob subpath then
                Ok
                  [ Printf.sprintf
                      "{\"path\":{\"type\":\"glob_pattern\",\
                       \"pattern\":%S},\"access\":%S}"
                      (base_path ^ "/" ^ subpath) access ]
              else
                Ok
                  [ Printf.sprintf
                      "{\"path\":{\"type\":\"path\",\"path\":%S},\
                       \"access\":%S}"
                      (base_path ^ "/" ^ subpath) access ]
          | _ ->
              Error
                (Printf.sprintf
                   "filesystem subpath `%s` must be a descendant path \
                    without `.` or `..` components"
                   subpath)

(* validate_user_permission_profile_names: a defined profile
   name may not use the reserved built-in ':' prefix. Checked
   over the whole table (BTree order) before selection, even
   when another profile is selected (pass 12 oracle). *)
let permissions_reserved_name_error names =
  List.find_map
    (fun name ->
      if String.length name > 0 && name.[0] = ':' then
        Some
          (Printf.sprintf
             "permissions profile `%s` uses a reserved built-in \
              profile prefix"
             name)
      else None)
    (List.sort String.compare names)

(* Resolve a builtin or defined profile name to a launch.
   [defined_profiles] is None when the effective config has
   no [permissions] table, Some entries otherwise (possibly
   empty). Errors are the upstream wordings verbatim
   (permissions.rs / permissions_toml.rs resolution errors).
   Child filesystem entries override parent entries with the
   same key; child network/workspace-roots override when
   present. A defined profile with no filesystem entries
   compiles to a restricted profile with no entries (upstream
   warns; the launch itself is that empty restricted set). *)
let permission_profile_launch ?home_dir ~cwd ~defined_profiles name =
  let home_dir =
    match home_dir with
    | Some _ as h -> h
    | None -> Sys.getenv_opt "HOME"
  in
  match
    match defined_profiles with
    | Some profiles ->
        permissions_reserved_name_error (List.map fst profiles)
    | None -> None
  with
  | Some err -> Error err
  | None -> (
      match builtin_permission_profile_launch ~cwd name with
  | Some launch -> Ok launch
  | None ->
      if String.length name > 0 && name.[0] = ':' then
        Error
          (Printf.sprintf
             "default_permissions refers to unknown built-in \
              profile `%s`"
             name)
      else
        match defined_profiles with
        | None ->
            Error "default_permissions requires a `[permissions]` table"
        | Some profiles -> (
            let rec resolve visited name =
              if List.mem name visited then
                let rec from_cycle = function
                  | x :: xs when x = name -> x :: xs
                  | _ :: xs -> from_cycle xs
                  | [] -> []
                in
                Error
                  (Printf.sprintf
                     "permissions profile inheritance cycle \
                      detected: %s"
                     (String.concat " -> "
                        (from_cycle visited @ [ name ])))
              else
                match List.assoc_opt name profiles with
                | None ->
                    if visited = [] then
                      Error
                        (Printf.sprintf
                           "default_permissions refers to undefined \
                            profile `%s`"
                           name)
                    else
                      Error
                        (Printf.sprintf
                           "permissions profile `%s` extends \
                            undefined profile `%s`"
                           (List.hd (List.rev visited)) name)
                | Some profile -> (
                    match profile.profile_extends with
                    | None -> Ok profile
                    | Some parent -> (
                        match builtin_parent_filesystem parent with
                        | Some entries ->
                            Ok
                              { profile with
                                profile_filesystem =
                                  List.filter
                                    (fun (key, _) ->
                                      not
                                        (List.mem_assoc key
                                           profile.profile_filesystem))
                                    entries
                                  @ profile.profile_filesystem }
                        | None ->
                            if
                              String.length parent > 0
                              && parent.[0] = ':'
                            then
                              Error
                                (Printf.sprintf
                                   "permissions profile `%s` cannot \
                                    extend unsupported built-in \
                                    profile `%s`"
                                   name parent)
                            else
                              match resolve (visited @ [ name ]) parent with
                              | Error _ as e -> e
                              | Ok parent_profile ->
                                  let filesystem =
                                    List.filter
                                      (fun (key, _) ->
                                        not
                                          (List.mem_assoc key
                                             profile.profile_filesystem))
                                      parent_profile.profile_filesystem
                                    @ profile.profile_filesystem
                                  in
                                  Ok
                                    { profile_extends = None;
                                      profile_filesystem = filesystem;
                                      profile_scoped_filesystem =
                                        List.filter
                                          (fun (base, subpath, _) ->
                                            not
                                              (List.exists
                                                 (fun (b, sp, _) ->
                                                   b = base && sp = subpath)
                                                 profile
                                                   .profile_scoped_filesystem))
                                          parent_profile
                                            .profile_scoped_filesystem
                                        @ profile
                                            .profile_scoped_filesystem;
                                      profile_glob_scan_max_depth =
                                        (match
                                           profile
                                             .profile_glob_scan_max_depth
                                         with
                                        | Some _ as v -> v
                                        | None ->
                                            parent_profile
                                              .profile_glob_scan_max_depth);
                                      profile_network_enabled =
                                        (match
                                           profile.profile_network_enabled
                                         with
                                        | Some _ as v -> v
                                        | None ->
                                            parent_profile
                                              .profile_network_enabled);
                                      profile_workspace_roots =
                                        (if
                                           profile.profile_workspace_roots
                                           <> []
                                         then
                                           profile.profile_workspace_roots
                                         else
                                           parent_profile
                                             .profile_workspace_roots) }))
            in
            match resolve [] name with
            | Error _ as e -> e
            | Ok profile -> (
                let workspace_roots =
                  List.fold_left
                    (fun acc root ->
                      let resolved =
                        if String.length root > 0 && root.[0] = '/' then
                          root
                        else if
                          root = "~"
                          || (String.length root >= 2
                             && String.sub root 0 2 = "~/")
                        then
                          match home_dir with
                          | Some home ->
                              home
                              ^ String.sub root 1
                                  (String.length root - 1)
                          | None -> root
                        else cwd ^ "/" ^ root
                      in
                      if List.mem resolved acc then acc
                      else acc @ [ resolved ])
                    [] profile.profile_workspace_roots
                in
                let compile_all compile entries =
                  List.fold_left
                    (fun acc entry ->
                      match acc with
                      | Error _ as e -> e
                      | Ok acc -> (
                          match compile entry with
                          | Ok json -> Ok (acc @ json)
                          | Error _ as e -> e))
                    (Ok []) entries
                in
                match
                  compile_all
                    (profile_entry_json ~cwd ~home_dir ~workspace_roots)
                    profile.profile_filesystem
                with
                | Error _ as e -> e
                | Ok bare_entries -> (
                    match
                      compile_all
                        (profile_scoped_entry_json ~cwd ~home_dir
                           ~workspace_roots)
                        profile.profile_scoped_filesystem
                    with
                    | Error _ as e -> e
                    | Ok scoped_entries -> (
                        match profile.profile_glob_scan_max_depth with
                        | Some 0 ->
                            Error
                              "glob_scan_max_depth must be at least 1"
                        | depth ->
                            let entries = bare_entries @ scoped_entries in
                            let network_enabled =
                              profile.profile_network_enabled = Some true
                            in
                            Ok
                              { launch_enforcement = Managed;
                                launch_profile_json =
                                  Printf.sprintf
                                    "{\"type\":\"managed\",\
                                     \"file_system\":{\"type\":\
                                     \"restricted\",\"entries\":[%s]%s},\
                                     \"network\":%S}"
                                    (String.concat "," entries)
                                    (match depth with
                                    | Some d ->
                                        Printf.sprintf
                                          ",\"glob_scan_max_depth\":%d"
                                          d
                                    | None -> "")
                                    (if network_enabled then "enabled"
                                     else "restricted");
                                launch_network_enabled =
                                  network_enabled })))) )
