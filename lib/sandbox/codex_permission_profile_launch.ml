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
   tables into profile_scoped_filesystem triples (bare keys
   stay verbatim: a flattened ":workspace_roots/inner" key is
   an unknown special upstream, pass 16). ococ has no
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
   real-run pass 12 confirmed each wording/shape.

   Pass 13 (fix round 12): inheritance merge now follows
   merge_permission_profiles / merge_toml_values exactly --
   workspace_roots entries merge per path (child false
   disables a parent root, child roots union with parent
   roots), a child scoped table replaces a parent bare entry
   for the same key and vice versa, the builtin :workspace
   parent carries :workspace_roots as a scoped "." entry a
   child scoped "." overrides, and compiled entries emit in
   BTreeMap key order. Scoped-entry error order follows
   compile_filesystem_permission: read/write glob rejection
   first, then descendant validation, then nested-entry /
   unknown-special handling (a scoped "." is the bare base).
   Absolute paths normalize lexically (resolve_path). Oracle
   real-run pass 13 confirmed each shape.

   Pass 14 (fix round 13): launch selection now also follows
   config/src/permission_config.rs resolve_permission_config
   exactly -- selectors resolve at their original layer
   precedence (low to high; within one layer default_
   permissions wins over sandbox_mode, a higher layer's
   sandbox_mode wins over a lower layer's default_
   permissions, a session-flags default_permissions wins
   outright, a harness sandbox_mode override wins over all),
   which the pass 11 select_sandbox_launch_source precedence
   table approximated. The profiles gate and profiles-active
   decisions take that layer selection (a legacy selection
   from any layer suppresses the gate; requirements forcing
   profile selection activates profiles over a legacy
   selection). Profile merge now carries the network
   domains/unix-sockets/proxy scalar fields and credential
   settings merge_permission_profiles merges (domains
   normalize_host-normalized only when both sides define
   them, unix sockets merge per path, credential files
   array replaces), and resolve_defined_profile exposes the
   merged record for proxy/credential consumption. Oracle
   real-run pass 14 confirmed the layer shapes (project
   sandbox_mode beats user default_permissions, project
   default_permissions beats user sandbox_mode, same-layer
   default wins, defined + ambient sandbox_mode suppresses
   the gate and forces read-only). *)

(* Generic TOML value the root maps its config TOML onto for
   extraction (defined_profiles_of_toml below); sandbox has
   no TOML library of its own. *)
type profile_toml_value =
  | Profile_toml_string of string
  | Profile_toml_bool of bool
  | Profile_toml_int of int
  | Profile_toml_float of float
  | Profile_toml_array of profile_toml_value list
  | Profile_toml_table of (string * profile_toml_value) list

type defined_permission_profile = {
  profile_description : string option;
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
  (* Table presence, for is_credentials_only fidelity: an
     empty [filesystem]/[network]/[workspace_roots] table is
     Some upstream and disqualifies credentials-only. *)
  profile_filesystem_present : bool;
  profile_network_present : bool;
  profile_workspace_roots_present : bool;
  profile_network_enabled : bool option;
  (* network.domains entries as (pattern, allow|deny); None
     when the profile defines no domains table (the
     both-sides-defined test drives normalize_host merging),
     Some [] for an empty table. *)
  profile_network_domains : (string * string) list option;
  (* network.unix_sockets entries as (path, allow|deny),
     same None/Some distinction. *)
  profile_network_unix_sockets : (string * string) list option;
  (* Remaining network scalar fields (proxy_url, socks_url,
     mode, enable_socks5, transparent_tcp, enable_socks5_udp,
     allow_upstream_proxy, dangerously_allow_non_loopback_
     proxy, dangerously_allow_all_unix_sockets,
     allow_local_binding) as (key, toml-spelling) pairs,
     merged per key. *)
  profile_network_proxy_fields : (string * string) list;
  (* network.mitm deep table carried raw (pass 15; was the
     registered supply gap under verdict 443) and merged by
     merge_toml_values; validate with
     network_mitm_validation_error. *)
  profile_network_mitm : profile_toml_value option;
  (* credentials.mask_files, when set. *)
  profile_credentials_mask_files : bool option;
  (* credentials.files rules as (path, extract, url_prefixes);
     None when unset (merge replaces the array wholesale). *)
  profile_credential_files :
    (string * string option * string list) list option;
  (* workspace_roots entries as (path, enabled) pairs
     (WorkspaceRootsToml.entries); disabled entries matter
     for inheritance merge. *)
  profile_workspace_roots : (string * bool) list;
  (* filesystem.glob_scan_max_depth, when set. *)
  profile_glob_scan_max_depth : int option;
}

let empty_defined_permission_profile =
  { profile_description = None; profile_extends = None;
    profile_filesystem = []; profile_scoped_filesystem = [];
    profile_filesystem_present = false;
    profile_network_present = false;
    profile_workspace_roots_present = false;
    profile_network_enabled = None; profile_network_domains = None;
    profile_network_unix_sockets = None;
    profile_network_proxy_fields = []; profile_network_mitm = None;
    profile_credentials_mask_files = None;
    profile_credential_files = None; profile_workspace_roots = [];
    profile_glob_scan_max_depth = None }

(* PermissionProfileToml::is_credentials_only: a profile
   carrying only non-default credential settings constrains
   another source's profile; it does not count as a defined
   profile for the gate and is retained out of the managed
   catalog merge. *)
let profile_is_credentials_only profile =
  (profile.profile_credentials_mask_files <> None
  || profile.profile_credential_files <> None)
  && profile.profile_description = None
  && profile.profile_extends = None
  && not profile.profile_workspace_roots_present
  && profile.profile_workspace_roots = []
  && not profile.profile_filesystem_present
  && profile.profile_filesystem = []
  && profile.profile_scoped_filesystem = []
  && profile.profile_glob_scan_max_depth = None
  && not profile.profile_network_present
  && profile.profile_network_enabled = None
  && profile.profile_network_domains = None
  && profile.profile_network_unix_sockets = None
  && profile.profile_network_proxy_fields = []
  && profile.profile_network_mitm = None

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

(* ---- pass 14: layer-precedence selector resolution ----
   config/src/permission_config.rs resolve_permission_config:
   competing sandbox_mode / default_permissions selectors
   resolve at their original layer precedence, not by field.
   Root extracts one record per config layer, low to high
   (packaged defaults, system, enterprise managed, user,
   project, session flags, legacy managed), carrying only
   the two selector fields as written in that layer; a layer
   whose selectors fail to parse is skipped upstream and
   must be omitted here. [effective_sandbox_mode] /
   [effective_default_permissions] are the merged config
   values the selection names. *)
type permission_selector_layer = {
  layer_is_session_flags : bool;
  layer_sandbox_mode : string option;
  layer_default_permissions : string option;
}

type permission_config_selection =
  | Permission_config_legacy of string
  | Permission_config_named of string
  | Permission_config_none

let resolve_permission_config_selection ~harness_sandbox_mode
    ~effective_sandbox_mode ~effective_default_permissions layers =
  match harness_sandbox_mode with
  | Some mode -> Permission_config_legacy mode
  | None ->
      let named =
        match effective_default_permissions with
        | Some id -> Permission_config_named id
        | None -> Permission_config_none
      in
      let session_default =
        List.exists
          (fun layer ->
            layer.layer_is_session_flags
            && layer.layer_default_permissions <> None)
          layers
      in
      if session_default then named
      else
        let selection =
          List.fold_left
            (fun selection layer ->
              let selection =
                if layer.layer_sandbox_mode <> None then
                  match effective_sandbox_mode with
                  | Some mode -> Permission_config_legacy mode
                  | None -> Permission_config_none
                else selection
              in
              if layer.layer_default_permissions <> None then named
              else selection)
            Permission_config_none layers
        in
        (match selection with
        | Permission_config_none -> (
            match named with
            | Permission_config_named _ -> named
            | _ -> (
                match effective_sandbox_mode with
                | Some mode -> Permission_config_legacy mode
                | None -> Permission_config_none))
        | selection -> selection)

(* The profiles-without-default gate over the layer
   selection (core config mod.rs): fires only when profiles
   exist, the selection is not legacy (any layer), no
   profile is selected, and requirements do not force
   profile selection. Credentials-only profiles do not
   count toward [defined_profile_count] (see
   profile_is_credentials_only). *)
let permissions_profiles_gate_error_for_selection
    ~defined_profile_count ~selected_profile_id ~selection
    ~requirements_force_profile_selection =
  if
    defined_profile_count > 0
    && (match selection with
       | Permission_config_legacy _ -> false
       | Permission_config_named _ | Permission_config_none -> true)
    && selected_profile_id = None
    && not requirements_force_profile_selection
  then
    Some
      "config defines `[permissions]` profiles but does not set \
       `default_permissions`"
  else None

(* EffectivePermissionSelection::profiles_are_active (debug
   sandbox has no persisted profile): requirements forcing
   selection, an explicit default_permissions override, a
   named selection, or no selector at all (implicit builtin
   by project trust) activate profiles; a legacy selection
   alone does not. *)
let permission_profiles_active ~requirements_force_profile_selection
    ~default_permissions_override ~selection =
  requirements_force_profile_selection
  || default_permissions_override <> None
  ||
  match selection with
  | Permission_config_named _ | Permission_config_none -> true
  | Permission_config_legacy _ -> false

(* Debug-sandbox launch decision (debug_sandbox.rs
   load_debug_sandbox_config + core selection): a state
   wins; without permission profiles in the effective
   config and without a legacy sandbox_mode CLI override
   the second pass forces read-only; requirements forcing
   selection launch the selected (fallback) profile even
   over a legacy layer selection; otherwise the layer
   selection decides, and no selector is the implicit
   builtin (trust-dependent, resolved by root). The
   selected profile id already reflects requirements
   fallback for a disallowed configured selection. *)
type debug_sandbox_launch_decision =
  | Debug_launch_from_state
  | Debug_launch_forced_read_only
  | Debug_launch_profile of string
  | Debug_launch_legacy_sandbox_mode of string
  | Debug_launch_implicit_builtin

let decide_debug_sandbox_launch ~state_present
    ~config_uses_permission_profiles ~cli_sandbox_mode_override
    ~requirements_force_profile_selection ~selected_profile_id
    ~selection =
  if state_present then Debug_launch_from_state
  else if
    (not config_uses_permission_profiles)
    && not cli_sandbox_mode_override
  then Debug_launch_forced_read_only
  else if requirements_force_profile_selection then
    match selected_profile_id with
    | Some id -> Debug_launch_profile id
    | None -> Debug_launch_implicit_builtin
  else
    match selection with
    | Permission_config_named id ->
        Debug_launch_profile
          (Option.value selected_profile_id ~default:id)
    | Permission_config_legacy mode ->
        Debug_launch_legacy_sandbox_mode mode
    | Permission_config_none -> Debug_launch_implicit_builtin

(* Builtin parent profile (extensible_builtin_parent_profile:
   :read-only and :workspace only; :danger-full-access is not
   extensible). The :workspace parent's project-roots entry
   is a scoped "." entry upstream
   (insert_special_filesystem_permission_toml), so a child
   scoped ":workspace_roots" table merges per subpath and a
   child "." entry overrides the parent write. *)
let builtin_parent_profile = function
  | ":read-only" ->
      Some
        { empty_defined_permission_profile with
          profile_filesystem = [ (":root", "read") ] }
  | ":workspace" ->
      Some
        { empty_defined_permission_profile with
          profile_filesystem =
            [ (":root", "read"); (":tmpdir", "write");
              (":slash_tmp", "write") ];
          profile_scoped_filesystem =
            [ (":workspace_roots", ".", "write") ] }
  | _ -> None

(* Lexical absolute-path normalization (ConfigPathContext
   resolve_path / PathUri): "." and empty segments drop, ".."
   pops one segment and stops at the root. Glob segments are
   ordinary segments here. *)
let normalize_absolute_path path =
  let segments =
    List.fold_left
      (fun acc segment ->
        match segment with
        | "" | "." -> acc
        | ".." -> ( match acc with _ :: rest -> rest | [] -> [])
        | segment -> segment :: acc)
      [] (String.split_on_char '/' path)
  in
  "/" ^ String.concat "/" (List.rev segments)

(* Filesystem entry compiler (compile_filesystem_permission +
   permission_path.rs), pass 16 correction: a bare key is an
   Access entry compiled by compile_filesystem_access_path --
   a flattened ":workspace_roots/inner" key is an unknown
   special (warning, ignored), not a scoped entry, and a
   trailing "/**" strips before special-path parsing, so
   ":root/**" write is :root write while ":root/**" deny is
   the absolute-path error. Scoped tables compile by the
   Scoped arm: a workspace-roots home-relative subpath
   compiles as a bare path (descendant-validated first); a
   deny glob under a pattern-capable base (project roots or
   a non-special base) compiles as a pattern
   (descendant-validated); otherwise the read/write glob
   rejection fires first (including deny globs under
   :root/unknown specials, oracle pass 16), then descendant
   validation, then the nested-entry / unknown-special
   decision. A scoped "." is the bare base. Errors are the
   upstream wordings verbatim. [home_dir] resolves ~/...
   keys and workspace roots; relative workspace roots
   resolve against [cwd] (ConfigPathContext base). *)
let profile_entry_starts prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let profile_entry_contains_glob s =
  String.contains s '*' || String.contains s '?'
  || String.contains s '[' || String.contains s ']'

let profile_entry_absolute_path ~home_dir path =
  if profile_entry_starts "/" path then
    Ok (normalize_absolute_path path)
  else if path = "~" || profile_entry_starts "~/" path then
    match home_dir with
    | Some home ->
        Ok
          (normalize_absolute_path
             (home ^ String.sub path 1 (String.length path - 1)))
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

let profile_entry_relative_subpath subpath =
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

(* compile_filesystem_path: exact special, unknown ':'
   ignored, otherwise absolute/home path. *)
let compile_profile_filesystem_path ~cwd ~home_dir ~workspace_roots
    access path =
  let special kind =
    Printf.sprintf
      "{\"path\":{\"type\":\"special\",\"value\":{\"kind\":%S}},\
       \"access\":%S}"
      kind access
  in
  let path_entry p =
    Printf.sprintf
      "{\"path\":{\"type\":\"path\",\"path\":%S},\"access\":%S}" p
      access
  in
  match path with
  | ":root" -> Ok [ special "root" ]
  | ":minimal" -> Ok [ special "minimal" ]
  | ":tmpdir" -> Ok [ special "tmpdir" ]
  | ":slash_tmp" -> Ok [ special "slash_tmp" ]
  | ":workspace_roots" | ":project_roots" ->
      Ok (List.map path_entry (cwd :: workspace_roots))
  | _ when profile_entry_starts ":" path -> Ok []
  | _ ->
      Result.map
        (fun p -> [ path_entry p ])
        (profile_entry_absolute_path ~home_dir path)

(* compile_read_write_glob_path: trailing "/**" strips, any
   remaining glob is the deny-only error (access named). *)
let compile_profile_read_write_glob access path =
  if not (profile_entry_contains_glob path) then Ok path
  else
    let stripped =
      if
        String.length path >= 3
        && String.sub path (String.length path - 3) 3 = "/**"
      then String.sub path 0 (String.length path - 3)
      else path
    in
    if profile_entry_contains_glob stripped then
      Error
        (Printf.sprintf
           "filesystem glob path `%s` only supports `deny` \
            access; use an exact path or trailing `/**` for \
            `%s` subtree access"
           path access)
    else Ok stripped

(* compile_filesystem_access_path over a bare (unscoped) key. *)
let profile_entry_json ~cwd ~home_dir ~workspace_roots (key, access) =
  let access = if access = "none" then "deny" else access in
  if not (profile_entry_contains_glob key) then
    compile_profile_filesystem_path ~cwd ~home_dir ~workspace_roots
      access key
  else if access = "deny" then
    Result.map
      (fun pattern ->
        [ Printf.sprintf
            "{\"path\":{\"type\":\"glob_pattern\",\"pattern\":%S},\
             \"access\":%S}"
            pattern access ])
      (profile_entry_absolute_path ~home_dir key)
  else
    match compile_profile_read_write_glob access key with
    | Error _ as e -> e
    | Ok stripped ->
        compile_profile_filesystem_path ~cwd ~home_dir
          ~workspace_roots access stripped

(* Scoped table entry (compile_filesystem_permission Scoped
   arm + compile_scoped_filesystem_path / _pattern). *)
let profile_scoped_entry_json ~cwd ~home_dir ~workspace_roots
    (base, subpath, access) =
  let access = if access = "none" then "deny" else access in
  let roots = cwd :: workspace_roots in
  let is_project_roots =
    base = ":workspace_roots" || base = ":project_roots"
  in
  let path_entry p =
    Printf.sprintf
      "{\"path\":{\"type\":\"path\",\"path\":%S},\"access\":%S}" p
      access
  in
  let glob_entry pattern =
    Printf.sprintf
      "{\"path\":{\"type\":\"glob_pattern\",\"pattern\":%S},\
       \"access\":%S}"
      pattern access
  in
  if
    is_project_roots
    && (subpath = "~" || profile_entry_starts "~/" subpath)
  then
    match profile_entry_relative_subpath subpath with
    | Error _ as e -> e
    | Ok _ ->
        profile_entry_json ~cwd ~home_dir ~workspace_roots
          (subpath, access)
  else if
    profile_entry_contains_glob subpath && access = "deny"
    && (is_project_roots || not (profile_entry_starts ":" base))
  then
    match profile_entry_relative_subpath subpath with
    | Error _ as e -> e
    | Ok subpath ->
        if is_project_roots then
          Ok
            (List.map
               (fun root ->
                 glob_entry
                   (normalize_absolute_path (root ^ "/" ^ subpath)))
               roots)
        else
          Result.map
            (fun base_path ->
              [ glob_entry
                  (normalize_absolute_path
                     (base_path ^ "/" ^ subpath)) ])
            (profile_entry_absolute_path ~home_dir base)
  else
    match compile_profile_read_write_glob access subpath with
    | Error _ as e -> e
    | Ok subpath ->
        if subpath = "." then
          compile_profile_filesystem_path ~cwd ~home_dir
            ~workspace_roots access base
        else
          (match profile_entry_relative_subpath subpath with
          | Error _ as e -> e
          | Ok subpath ->
              if is_project_roots then
                Ok
                  (List.map
                     (fun root ->
                       path_entry
                         (normalize_absolute_path
                            (root ^ "/" ^ subpath)))
                     roots)
              else if profile_entry_starts ":" base then
                (match base with
                | ":root" | ":minimal" | ":tmpdir" | ":slash_tmp" ->
                    Error
                      (Printf.sprintf
                         "filesystem path `%s` does not support \
                          nested entries"
                         base)
                | _ ->
                    (* Unknown special: warning, ignored. *)
                    Ok [])
              else
                Result.map
                  (fun base_path ->
                    [ path_entry
                        (normalize_absolute_path
                           (base_path ^ "/" ^ subpath)) ])
                  (profile_entry_absolute_path ~home_dir base))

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

(* merge_managed_permission_profiles retain (pass 17): a
   credentials-only profile constrains another source's
   profile; it is retained out of the catalog before the
   reserved-name check, the gate count, and resolution, so
   selecting or extending it is the undefined-profile error
   (tree; oracle 0.164.0-alpha.9 still gates on it and
   resolves it as an empty restricted profile -- drift 452).
   Root passes retained names to permission_profile_name_error
   and reads credential rules from the unretained table. *)
let retained_defined_profiles = function
  | None -> None
  | Some profiles ->
      Some
        (List.filter
           (fun (_, profile) -> not (profile_is_credentials_only profile))
           profiles)

(* compile_resolved_permission_profile startup warnings
   (pass 17), in upstream order over the merged profile: a
   profile with no filesystem entries warns missing-entries
   only; otherwise unsupported read/write glob warnings,
   then unbounded `**` deny warnings (suppressed by
   glob_scan_max_depth), then unknown-special warnings as
   entries compile in BTree order, stopping at the first
   compile error (earlier warnings already pushed). Root
   appends these to startup_warnings; the debug-sandbox arm
   does not print them (pass 13 oracle). *)
let profile_compile_warnings ~profile_name profile =
  let entries =
    (List.map
       (fun (key, access) -> (key, "", `Bare access))
       profile.profile_filesystem
    @ List.map
        (fun (base, subpath, access) -> (base, subpath, `Scoped access))
        profile.profile_scoped_filesystem)
    |> List.sort (fun (a, a_sub, _) (b, b_sub, _) ->
           match String.compare a b with
           | 0 -> String.compare a_sub b_sub
           | c -> c)
  in
  if entries = [] then
    [ Printf.sprintf
        "Permissions profile `%s` does not define any recognized \
         filesystem entries for this version of Codex. Filesystem \
         access will remain restricted. Upgrade Codex if this \
         profile expects filesystem permissions."
        profile_name ]
  else
    let access_of = function `Bare a | `Scoped a -> a in
    let strip_trailing_glob path =
      if
        String.length path >= 3
        && String.sub path (String.length path - 3) 3 = "/**"
      then String.sub path 0 (String.length path - 3)
      else path
    in
    let contains_globstar path =
      let rec scan i =
        i + 1 < String.length path
        && ((path.[i] = '*' && path.[i + 1] = '*') || scan (i + 1))
      in
      scan 0
    in
    let known_special = function
      | ":root" | ":minimal" | ":workspace_roots" | ":project_roots"
      | ":tmpdir" | ":slash_tmp" ->
          true
      | _ -> false
    in
    let unsupported =
      List.filter_map
        (fun (key, subpath, kind) ->
          let access = access_of kind in
          if access = "none" || access = "deny" then None
          else
            match kind with
            | `Bare _ ->
                if
                  profile_entry_contains_glob (strip_trailing_glob key)
                then Some key
                else None
            | `Scoped _ ->
                if
                  profile_entry_contains_glob
                    (strip_trailing_glob subpath)
                then Some (key ^ "/" ^ subpath)
                else None)
        entries
      |> List.map (fun pattern ->
             Printf.sprintf
               "Filesystem glob `%s` uses `read` or `write` access, \
                which is not fully supported by this platform's \
                sandboxing. Use an exact path or trailing `/**` \
                subtree rule instead. `deny` globs are supported."
               pattern)
    in
    let unbounded =
      if profile.profile_glob_scan_max_depth <> None then []
      else
        List.filter_map
          (fun (key, subpath, kind) ->
            let access = access_of kind in
            if access <> "none" && access <> "deny" then None
            else
              match kind with
              | `Bare _ ->
                  if contains_globstar key then Some key else None
              | `Scoped _ ->
                  if contains_globstar subpath then
                    Some (key ^ "/" ^ subpath)
                  else None)
          entries
        |> List.map (fun pattern ->
               Printf.sprintf
                 "Filesystem deny-read glob `%s` uses `**`. \
                  Non-macOS sandboxing does not support unbounded \
                  `**` natively; set `glob_scan_max_depth` in this \
                  filesystem profile to cap Linux glob expansion \
                  and silence this warning, or enumerate explicit \
                  depths such as `*.env`, `*/*.env`, and \
                  `*/*/*.env`."
                 pattern)
    in
    let unknown_warning key subpath kind =
      let access = access_of kind in
      let bare_unknown path =
        if
          profile_entry_starts ":" path && not (known_special path)
        then
          Some
            (Printf.sprintf
               "Configured filesystem path `%s` is not recognized by \
                this version of Codex and will be ignored. Upgrade \
                Codex if this path is required."
               path)
        else None
      in
      match kind with
      | `Bare _ ->
          if profile_entry_contains_glob key && access <> "deny"
             && access <> "none"
          then bare_unknown (strip_trailing_glob key)
          else if not (profile_entry_contains_glob key) then
            bare_unknown key
          else None
      | `Scoped _ ->
          if
            (key = ":workspace_roots" || key = ":project_roots")
            && (subpath = "~" || profile_entry_starts "~/" subpath)
          then None
          else
            let stripped = strip_trailing_glob subpath in
            if stripped = "." then bare_unknown key
            else if
              profile_entry_starts ":" key && not (known_special key)
              && Result.is_ok (profile_entry_relative_subpath stripped)
            then
              Some
                (Printf.sprintf
                   "Configured filesystem path `%s` with nested \
                    entry `%s` is not recognized by this version of \
                    Codex and will be ignored. Upgrade Codex if \
                    this path is required."
                   key stripped)
            else None
    in
    let rec compile_warnings acc = function
      | [] -> List.rev acc
      | (key, subpath, kind) :: rest -> (
          let compiled =
            match kind with
            | `Bare access ->
                profile_entry_json ~cwd:"/" ~home_dir:(Some "/")
                  ~workspace_roots:[] (key, access)
            | `Scoped access ->
                profile_scoped_entry_json ~cwd:"/" ~home_dir:(Some "/")
                  ~workspace_roots:[] (key, subpath, access)
          in
          match compiled with
          | Error _ -> List.rev acc
          | Ok _ ->
              let acc =
                match unknown_warning key subpath kind with
                | Some warning -> warning :: acc
                | None -> acc
              in
              compile_warnings acc rest)
    in
    unsupported @ unbounded @ compile_warnings [] entries

(* Requirements profile selection (pass 17):
   validate_required_permission_profile_catalog +
   resolve_default_permissions over the retained catalog.
   [allowed_permission_profiles] is the requirements map
   (name, allowed) in BTree order, None when requirements do
   not force selection; [selected_permissions] is the
   override-or-configured selection. Returns the effective
   selected profile id and startup warnings, or the verbatim
   requirements error. Root feeds the result as
   selected_profile_id with requirements_force_profile_
   selection = allowed <> None, or passes the requirements
   inputs to resolve_debug_sandbox_launch directly. *)
let requirements_profile_selection ~allowed_permission_profiles
    ~requirements_default_permissions ~selected_permissions
    ~defined_profile_names =
  match allowed_permission_profiles with
  | None ->
      if requirements_default_permissions <> None then
        Error
          "requirements.toml default_permissions requires \
           allowed_permission_profiles"
      else Ok (selected_permissions, [])
  | Some allowed ->
      let is_allowed name =
        Option.value (List.assoc_opt name allowed) ~default:false
      in
      let unknown =
        List.find_opt
          (fun (name, _) ->
            not
              (List.mem name built_in_permission_profiles
              || List.mem name defined_profile_names))
          allowed
      in
      (match unknown with
      | Some (name, _) ->
          Error
            (Printf.sprintf
               "requirements.toml allowed_permission_profiles refers \
                to undefined profile `%s`"
               name)
      | None ->
          let fallback =
            match requirements_default_permissions with
            | Some _ as fallback -> fallback
            | None ->
                if is_allowed ":workspace" && is_allowed ":read-only"
                then Some ":workspace"
                else None
          in
          (match fallback with
          | None ->
              Error
                "requirements.toml default_permissions must be set \
                 unless allowed_permission_profiles allows both \
                 `:workspace` and `:read-only`"
          | Some fallback ->
              if not (is_allowed fallback) then
                Error
                  (Printf.sprintf
                     "requirements.toml default_permissions `%s` \
                      must be allowed by allowed_permission_profiles"
                     fallback)
              else
                (match selected_permissions with
                | None -> Ok (Some fallback, [])
                | Some selected ->
                    if is_allowed selected then
                      Ok (Some selected, [])
                    else
                      Ok
                        ( Some fallback,
                          [ Printf.sprintf
                              "Configured value for \
                               `permission_profile` is disallowed by \
                               requirements; falling back from `%s` \
                               to required value `%s`."
                              selected fallback ] ))))

(* ---- pass 15: profile extraction supply ----
   Root maps its effective-config TOML onto profile_toml_value
   (a mechanical recursive map) and calls
   defined_profiles_of_toml on the [permissions] table value
   (None when absent) and selector_layer_of_toml per config
   layer; everything downstream (merge, gate, compile) is
   sandbox-side. Table entries emit in BTreeMap key order. *)

let profile_toml_get key = function
  | Profile_toml_table entries -> List.assoc_opt key entries
  | _ -> None

let profile_toml_string = function
  | Some (Profile_toml_string s) -> Some s
  | _ -> None

let profile_toml_bool = function
  | Some (Profile_toml_bool b) -> Some b
  | _ -> None

let profile_toml_table_entries = function
  | Some (Profile_toml_table entries) ->
      Some (List.sort (fun (a, _) (b, _) -> String.compare a b) entries)
  | _ -> None

(* merge_toml_values: tables merge per key recursively, any
   other overlay replaces. *)
let rec merge_profile_toml_values base overlay =
  match (base, overlay) with
  | Profile_toml_table base_entries, Profile_toml_table overlay_entries ->
      Profile_toml_table
        (List.fold_left
           (fun acc (key, value) ->
             match List.assoc_opt key acc with
             | Some existing ->
                 (key, merge_profile_toml_values existing value)
                 :: List.remove_assoc key acc
             | None -> (key, value) :: acc)
           base_entries overlay_entries
        |> List.sort (fun (a, _) (b, _) -> String.compare a b))
  | _, overlay -> overlay

let defined_profile_of_toml value =
  let filesystem = profile_toml_get "filesystem" value in
  let fs_entries =
    match profile_toml_table_entries filesystem with
    | Some entries -> entries
    | None -> []
  in
  let bare, scoped =
    List.fold_left
      (fun (bare, scoped) (key, entry) ->
        match entry with
        | Profile_toml_string access -> ((key, access) :: bare, scoped)
        | Profile_toml_table subentries ->
            ( bare,
              List.fold_left
                (fun acc (subpath, sub) ->
                  match sub with
                  | Profile_toml_string access ->
                      (key, subpath, access) :: acc
                  | _ -> acc)
                scoped
                (List.sort
                   (fun (a, _) (b, _) -> String.compare a b)
                   subentries) )
        | _ -> (bare, scoped))
      ([], []) fs_entries
  in
  let network = profile_toml_get "network" value in
  let string_table key =
    match profile_toml_table_entries (Option.bind network (profile_toml_get key)) with
    | None -> None
    | Some entries ->
        Some
          (List.filter_map
             (fun (k, v) ->
               match v with
               | Profile_toml_string s -> Some (k, s)
               | _ -> None)
             entries)
  in
  let proxy_fields =
    [ "proxy_url"; "socks_url"; "mode"; "enable_socks5";
      "transparent_tcp"; "enable_socks5_udp"; "allow_upstream_proxy";
      "dangerously_allow_non_loopback_proxy";
      "dangerously_allow_all_unix_sockets"; "allow_local_binding" ]
    |> List.filter_map (fun key ->
           match Option.bind network (profile_toml_get key) with
           | Some (Profile_toml_string s) -> Some (key, s)
           | Some (Profile_toml_bool b) -> Some (key, string_of_bool b)
           | _ -> None)
  in
  let credentials = profile_toml_get "credentials" value in
  let credential_files =
    match Option.bind credentials (profile_toml_get "files") with
    | Some (Profile_toml_array rules) ->
        Some
          (List.filter_map
             (fun rule ->
               match profile_toml_string (profile_toml_get "path" rule) with
               | None -> None
               | Some path ->
                   let prefixes =
                     match profile_toml_get "url_prefixes" rule with
                     | Some (Profile_toml_array items) ->
                         List.filter_map
                           (function
                             | Profile_toml_string s -> Some s
                             | _ -> None)
                           items
                     | _ -> []
                   in
                   Some
                     ( path,
                       profile_toml_string
                         (profile_toml_get "extract" rule),
                       prefixes ))
             rules)
    | _ -> None
  in
  { profile_description =
      profile_toml_string (profile_toml_get "description" value);
    profile_extends =
      profile_toml_string (profile_toml_get "extends" value);
    profile_filesystem = List.rev bare;
    profile_scoped_filesystem = List.rev scoped;
    profile_filesystem_present = filesystem <> None;
    profile_network_enabled =
      profile_toml_bool (Option.bind network (profile_toml_get "enabled"));
    profile_network_domains = string_table "domains";
    profile_network_unix_sockets = string_table "unix_sockets";
    profile_network_proxy_fields = proxy_fields;
    profile_network_mitm =
      Option.bind network (profile_toml_get "mitm");
    profile_network_present = network <> None;
    profile_credentials_mask_files =
      profile_toml_bool
        (Option.bind credentials (profile_toml_get "mask_files"));
    profile_credential_files = credential_files;
    profile_workspace_roots =
      (match
         profile_toml_table_entries
           (profile_toml_get "workspace_roots" value)
       with
      | Some entries ->
          List.filter_map
            (fun (path, enabled) ->
              match enabled with
              | Profile_toml_bool b -> Some (path, b)
              | _ -> None)
            entries
      | None -> []);
    profile_workspace_roots_present =
      profile_toml_get "workspace_roots" value <> None;
    profile_glob_scan_max_depth =
      (match profile_toml_get "glob_scan_max_depth" (Option.value filesystem ~default:(Profile_toml_table [])) with
      | Some (Profile_toml_int depth) -> Some depth
      | _ -> None) }

let defined_profiles_of_toml = function
  | None -> None
  | Some (Profile_toml_table entries) ->
      Some
        (entries
        |> List.sort (fun (a, _) (b, _) -> String.compare a b)
        |> List.map (fun (name, value) ->
               (name, defined_profile_of_toml value)))
  | Some _ -> Some []

(* PermissionSelectors deserialize: a layer whose sandbox_mode
   is not a known mode or whose default_permissions is not a
   string fails to parse and is skipped upstream. *)
let selector_layer_of_toml ~is_session_flags value =
  let sandbox_mode = profile_toml_get "sandbox_mode" value in
  let default_permissions = profile_toml_get "default_permissions" value in
  let mode_ok =
    match sandbox_mode with
    | None -> true
    | Some (Profile_toml_string ("read-only" | "workspace-write" | "danger-full-access")) ->
        true
    | Some _ -> false
  in
  let default_ok =
    match default_permissions with
    | None | Some (Profile_toml_string _) -> true
    | Some _ -> false
  in
  if mode_ok && default_ok then
    Some
      { layer_is_session_flags = is_session_flags;
        layer_sandbox_mode = profile_toml_string sandbox_mode;
        layer_default_permissions =
          profile_toml_string default_permissions }
  else None

(* merge_permission_profiles over the extracted records
   (merge_toml_values): tables merge per key, a non-table
   overlay replaces. Filesystem: child bare keys override
   parent bare keys and drop parent scoped tables for the
   same key; child scoped tables override parent scoped
   subpaths and drop a parent bare entry for the same key.
   workspace_roots entries merge per path (child false
   disables). Network enabled and glob_scan_max_depth take
   the child's value when present. Network domains merge
   per pattern, normalize_host-normalized on both sides
   only when both profiles define domains
   (merge_permission_profiles); unix sockets merge per
   path; network proxy scalar fields merge per key;
   credentials mask_files takes the child's value and the
   credential files array replaces wholesale; description
   and extends keep the selected (child) declaration, the
   parent's are cleared upstream; network.mitm deep-merges
   by merge_toml_values. Merged
   tables emit in BTreeMap key order; root extracts table
   entries in BTreeMap key order. *)
let merge_defined_profiles parent child =
  let merge_entries parent_entries child_entries =
    (* BTreeMap collect semantics: a later entry with the
       same (possibly normalized) key replaces the earlier. *)
    List.fold_left
      (fun acc (key, value) ->
        (key, value) :: List.remove_assoc key acc)
      [] (parent_entries @ child_entries)
    |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  in
  let merge_optional_entries normalize parent_entries child_entries =
    match (parent_entries, child_entries) with
    | None, entries | entries, None -> entries
    | Some parent_entries, Some child_entries ->
        let normalize_entries entries =
          if normalize then
            List.map
              (fun (key, value) ->
                (Codex_domain_matcher.normalize_host key, value))
              entries
          else entries
        in
        Some
          (merge_entries (normalize_entries parent_entries)
             (normalize_entries child_entries))
  in
  let child_bare_keys = List.map fst child.profile_filesystem in
  let child_scoped_bases =
    List.map (fun (base, _, _) -> base) child.profile_scoped_filesystem
  in
  { profile_description = child.profile_description;
    profile_extends = child.profile_extends;
    profile_filesystem =
      List.filter
        (fun (key, _) ->
          not (List.mem key child_bare_keys)
          && not (List.mem key child_scoped_bases))
        parent.profile_filesystem
      @ child.profile_filesystem;
    profile_scoped_filesystem =
      List.filter
        (fun (base, subpath, _) ->
          not (List.mem base child_bare_keys)
          && not
               (List.exists
                  (fun (b, sp, _) -> b = base && sp = subpath)
                  child.profile_scoped_filesystem))
        parent.profile_scoped_filesystem
      @ child.profile_scoped_filesystem;
    profile_filesystem_present =
      parent.profile_filesystem_present
      || child.profile_filesystem_present;
    profile_network_present =
      parent.profile_network_present || child.profile_network_present;
    profile_workspace_roots_present =
      parent.profile_workspace_roots_present
      || child.profile_workspace_roots_present;
    profile_network_enabled =
      (match child.profile_network_enabled with
      | Some _ as v -> v
      | None -> parent.profile_network_enabled);
    profile_network_domains =
      merge_optional_entries true parent.profile_network_domains
        child.profile_network_domains;
    profile_network_unix_sockets =
      merge_optional_entries false parent.profile_network_unix_sockets
        child.profile_network_unix_sockets;
    profile_network_proxy_fields =
      merge_entries parent.profile_network_proxy_fields
        child.profile_network_proxy_fields;
    profile_network_mitm =
      (match
         (parent.profile_network_mitm, child.profile_network_mitm)
       with
      | None, mitm | mitm, None -> mitm
      | Some parent_mitm, Some child_mitm ->
          Some (merge_profile_toml_values parent_mitm child_mitm));
    profile_credentials_mask_files =
      (match child.profile_credentials_mask_files with
      | Some _ as v -> v
      | None -> parent.profile_credentials_mask_files);
    profile_credential_files =
      (match child.profile_credential_files with
      | Some _ as v -> v
      | None -> parent.profile_credential_files);
    profile_workspace_roots =
      List.filter
        (fun (path, _) ->
          not (List.mem_assoc path child.profile_workspace_roots))
        parent.profile_workspace_roots
      @ child.profile_workspace_roots;
    profile_glob_scan_max_depth =
      (match child.profile_glob_scan_max_depth with
      | Some _ as v -> v
      | None -> parent.profile_glob_scan_max_depth) }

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
(* Resolve a defined profile and its extends ancestry into
   one merged record (PermissionsToml::resolve_profile):
   parents merge before children. A builtin name resolves
   to its extensible parent record (:read-only/:workspace);
   :danger-full-access and unknown ':' names are the
   undefined-profile error here (the launch compiler
   handles builtins before resolving). Root consumes the
   merged network/credential fields for proxy startup and
   credential-file rules. *)
let resolve_defined_profile ~defined_profiles name =
  match retained_defined_profiles defined_profiles with
  | None ->
      Error "default_permissions requires a `[permissions]` table"
  | Some profiles ->
      let rec resolve visited name =
        if List.mem name visited then
          let rec from_cycle = function
            | x :: xs when x = name -> x :: xs
            | _ :: xs -> from_cycle xs
            | [] -> []
          in
          Error
            (Printf.sprintf
               "permissions profile inheritance cycle detected: %s"
               (String.concat " -> " (from_cycle visited @ [ name ])))
        else
          match List.assoc_opt name profiles with
          | Some profile -> (
              match profile.profile_extends with
              | None -> Ok profile
              | Some parent -> (
                  match resolve (visited @ [ name ]) parent with
                  | Error _ as e -> e
                  | Ok parent_profile ->
                      Ok (merge_defined_profiles parent_profile profile)))
          | None -> (
              match builtin_parent_profile name with
              | Some parent_profile -> Ok parent_profile
              | None ->
                  if visited = [] then
                    Error
                      (Printf.sprintf
                         "default_permissions refers to undefined \
                          profile `%s`"
                         name)
                  else if String.length name > 0 && name.[0] = ':' then
                    Error
                      (Printf.sprintf
                         "permissions profile `%s` cannot extend \
                          unsupported built-in profile `%s`"
                         (List.hd (List.rev visited)) name)
                  else
                    Error
                      (Printf.sprintf
                         "permissions profile `%s` extends undefined \
                          profile `%s`"
                         (List.hd (List.rev visited)) name))
      in
      resolve [] name

let permission_profile_launch ?home_dir ~cwd ~defined_profiles name =
  let home_dir =
    match home_dir with
    | Some _ as h -> h
    | None -> Sys.getenv_opt "HOME"
  in
  match
    match retained_defined_profiles defined_profiles with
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
        match resolve_defined_profile ~defined_profiles name with
        | Error _ as e -> e
        | Ok profile -> (
                let workspace_roots =
                  profile.profile_workspace_roots
                  |> List.filter snd
                  |> List.map fst
                  |> List.sort String.compare
                  |> List.fold_left
                       (fun acc root ->
                         let resolved =
                           normalize_absolute_path
                             (if
                                String.length root > 0
                                && root.[0] = '/'
                              then root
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
                              else cwd ^ "/" ^ root)
                         in
                         if List.mem resolved acc then acc
                         else acc @ [ resolved ])
                       []
                in
                (* FilesystemPermissionsToml.entries is a
                   BTreeMap: compile in key order, scoped
                   subpaths in BTree order within their base. *)
                let ordered_entries =
                  (List.map
                     (fun (key, access) -> (key, "", `Bare access))
                     profile.profile_filesystem
                  @ List.map
                      (fun (base, subpath, access) ->
                        (base, subpath, `Scoped access))
                      profile.profile_scoped_filesystem)
                  |> List.sort (fun (a, a_sub, _) (b, b_sub, _) ->
                         match String.compare a b with
                         | 0 -> String.compare a_sub b_sub
                         | c -> c)
                in
                let compile_ordered =
                  List.fold_left
                    (fun acc (key, subpath, kind) ->
                      match acc with
                      | Error _ as e -> e
                      | Ok acc -> (
                          let compiled =
                            match kind with
                            | `Bare access ->
                                profile_entry_json ~cwd ~home_dir
                                  ~workspace_roots (key, access)
                            | `Scoped access ->
                                profile_scoped_entry_json ~cwd
                                  ~home_dir ~workspace_roots
                                  (key, subpath, access)
                          in
                          match compiled with
                          | Ok json -> Ok (acc @ json)
                          | Error _ as e -> e))
                    (Ok []) ordered_entries
                in
                match compile_ordered with
                | Error _ as e -> e
                | Ok entries -> (
                        match profile.profile_glob_scan_max_depth with
                        | Some 0 ->
                            Error
                              "glob_scan_max_depth must be at least 1"
                        | depth ->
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
                                  network_enabled })))

(* ---- pass 15: one-call root consumption supply ----
   Root contract (single entry, verdicts 443/444/446/447/448):
   1. Inject -P as a session-flags default_permissions layer
      (and effective_default_permissions / selected_profile_id)
      before extraction, mirroring debug_sandbox.rs pushing
      the cli override; cli -c overrides form the session-flags
      layer too, config files their own layers low to high.
   2. defined_profiles = defined_profiles_of_toml (permissions
      table of effective config); layers via
      selector_layer_of_toml (skip None); effective selectors
      are the merged config values; harness_sandbox_mode is
      the second-pass read-only override only when root itself
      applies it -- normally None, decide handles forcing.
   3. Call resolve_debug_sandbox_launch once. On
      resolution_error render bare "Error: <msg>" exit 1
      (447). On Debug_launch_from_state use the state profile.
      Otherwise launch resolution_launch; feed
      resolution_merged_profile to network_spec_of_profile /
      credential_file_rules_of_profile for proxy/credential
      startup. Consumers of the shared launch record:
      run_sandbox_arm (enforcement/profile_json/network),
      validate_start, child_env. *)
let legacy_sandbox_mode_launch ~cwd ~mode ~writable_roots ~network_access
    ~exclude_tmpdir_env_var ~exclude_slash_tmp =
  match mode with
  | "workspace-write" ->
      let roots =
        List.fold_left
          (fun acc root ->
            if List.mem root acc then acc else acc @ [ root ])
          [] (cwd :: writable_roots)
      in
      { launch_enforcement = Managed;
        launch_profile_json =
          Printf.sprintf
            "{\"type\":\"workspace-write\",\"writable_roots\":[%s],\"network_access\":%b,\"exclude_tmpdir_env_var\":%b,\"exclude_slash_tmp\":%b}"
            (String.concat "," (List.map (Printf.sprintf "%S") roots))
            network_access exclude_tmpdir_env_var exclude_slash_tmp;
        launch_network_enabled = network_access }
  | "danger-full-access" ->
      { launch_enforcement = Disabled;
        launch_profile_json = "{\"type\":\"danger-full-access\"}";
        launch_network_enabled = true }
  | _ ->
      { launch_enforcement = Managed;
        launch_profile_json =
          "{\"type\":\"read-only\",\"network_access\":false}";
        launch_network_enabled = false }

let default_builtin_permission_profile_name ~project_trust_known =
  if project_trust_known then ":workspace" else ":read-only"

(* NetworkMitmToml::validate_action_definitions over the raw
   mitm table. Note oracle 0.164.0-alpha.9 predates the
   version field (unknown-field config error there); the tree
   accepts version = 2 only. *)
let network_mitm_validation_error mitm =
  let version =
    match profile_toml_get "version" mitm with
    | Some (Profile_toml_int v) -> Some v
    | _ -> None
  in
  match version with
  | Some v when v <> 2 ->
      Some (Printf.sprintf "unsupported network.mitm.version %d" v)
  | _ ->
      let actions =
        match profile_toml_table_entries (profile_toml_get "actions" mitm) with
        | Some entries -> entries
        | None -> []
      in
      let action_is_empty action =
        profile_toml_get "body_secret_substitution" action = None
        && profile_toml_get "aws_sigv4" action = None
        && (match profile_toml_get "strip_request_headers" action with
           | Some (Profile_toml_array (_ :: _)) -> false
           | _ -> true)
        && (match profile_toml_get "inject_request_headers" action with
           | Some (Profile_toml_array (_ :: _)) -> false
           | _ -> true)
      in
      let uses_placeholder action =
        match profile_toml_get "inject_request_headers" action with
        | Some (Profile_toml_array headers) ->
            List.exists
              (fun header ->
                profile_toml_get "placeholder" header <> None)
              headers
        | _ -> false
      in
      let action_error =
        List.find_map
          (fun (name, action) ->
            if
              version = None
              && (uses_placeholder action
                 || profile_toml_get "aws_sigv4" action <> None
                 || profile_toml_get "body_secret_substitution" action
                    <> None)
            then
              Some "scoped MITM actions require network.mitm.version = 2"
            else if action_is_empty action then
              Some
                (Printf.sprintf
                   "network.mitm.actions.%s must define at least one operation"
                   name)
            else None)
          actions
      in
      (match action_error with
      | Some _ as e -> e
      | None ->
          let hooks =
            match profile_toml_table_entries (profile_toml_get "hooks" mitm) with
            | Some entries -> entries
            | None -> []
          in
          List.find_map
            (fun (name, hook) ->
              let selected =
                match profile_toml_get "action" hook with
                | Some (Profile_toml_array items) ->
                    List.filter_map
                      (function
                        | Profile_toml_string s -> Some s
                        | _ -> None)
                      items
                | _ -> []
              in
              let count_with key =
                List.length
                  (List.filter
                     (fun action_name ->
                       match List.assoc_opt action_name actions with
                       | Some action ->
                           profile_toml_get key action <> None
                       | None -> false)
                     selected)
              in
              if count_with "aws_sigv4" > 1 then
                Some
                  (Printf.sprintf
                     "network.mitm.hooks.%s must select at most one AWS signing action"
                     name)
              else if count_with "body_secret_substitution" > 1 then
                Some
                  (Printf.sprintf
                     "network.mitm.hooks.%s must select at most one body substitution action"
                     name)
              else if
                version = None
                && ((match profile_toml_get "schemes" hook with
                    | Some (Profile_toml_array (_ :: _)) -> true
                    | _ -> false)
                   || match profile_toml_get "ports" hook with
                      | Some (Profile_toml_array (_ :: _)) -> true
                      | _ -> false)
              then Some "scoped MITM hooks require network.mitm.version = 2"
              else if selected = [] then
                Some
                  (Printf.sprintf
                     "network.mitm.hooks.%s.action must not be empty" name)
              else None)
            hooks)

type profile_network_spec = {
  network_spec_enabled : bool;
  network_spec_allowed_domains : string list;
  network_spec_denied_domains : string list;
  network_spec_allowed_unix_sockets : string list;
  network_spec_proxy_fields : (string * string) list;
  network_spec_mitm : profile_toml_value option;
  network_spec_mitm_error : string option;
}

(* NetworkToml::apply_to_network_proxy_config inputs from a
   merged profile. Profile network.enabled drives the sandbox
   network policy; it does not start the managed proxy on its
   own (network_proxy_config_from_profile_network forces the
   proxy config enabled=false until the feature gate). *)
let network_spec_of_profile profile =
  let domains = Option.value profile.profile_network_domains ~default:[] in
  let unix_sockets =
    Option.value profile.profile_network_unix_sockets ~default:[]
  in
  { network_spec_enabled = profile.profile_network_enabled = Some true;
    network_spec_allowed_domains =
      List.filter_map
        (fun (pattern, permission) ->
          if permission = "allow" then Some pattern else None)
        domains;
    network_spec_denied_domains =
      List.filter_map
        (fun (pattern, permission) ->
          if permission = "deny" then Some pattern else None)
        domains;
    network_spec_allowed_unix_sockets =
      List.filter_map
        (fun (path, permission) ->
          if permission = "allow" then Some path else None)
        unix_sockets;
    network_spec_proxy_fields = profile.profile_network_proxy_fields;
    network_spec_mitm = profile.profile_network_mitm;
    network_spec_mitm_error =
      Option.bind profile.profile_network_mitm
        network_mitm_validation_error }

(* Credential file rules from a merged profile: only when
   mask_files is enabled (managed policy may add more;
   duplicate paths are validate_credential_rule_paths). *)
let credential_file_rules_of_profile profile =
  if profile.profile_credentials_mask_files = Some true then
    Option.value profile.profile_credential_files ~default:[]
  else []

type debug_sandbox_launch_resolution = {
  resolution_decision : debug_sandbox_launch_decision;
  (* None only for Debug_launch_from_state (root uses the
     state profile) and on error. *)
  resolution_launch : profile_launch option;
  (* Merged defined profile behind a named launch, for
     proxy/credential consumption; None for builtin/legacy. *)
  resolution_merged_profile : defined_permission_profile option;
  (* Bare upstream error wording; root renders "Error: %s"
     exit 1 (verdict 447). *)
  resolution_error : string option;
  (* Startup warnings in upstream order (requirements
     fallback, then profile compile warnings); root appends
     to startup_warnings, the arm does not print them. *)
  resolution_warnings : string list;
}

let resolve_debug_sandbox_launch ?home_dir
    ?requirements_allowed_permission_profiles
    ?requirements_default_permissions ~cwd ~state_present
    ~config_uses_permission_profiles ~cli_sandbox_mode_override
    ~harness_sandbox_mode ~effective_sandbox_mode
    ~effective_default_permissions ~layers
    ~requirements_force_profile_selection ~selected_profile_id
    ~defined_profiles ~legacy_writable_roots ~legacy_network_access
    ~legacy_exclude_tmpdir_env_var ~legacy_exclude_slash_tmp
    ~implicit_builtin_name () =
  let selection =
    resolve_permission_config_selection ~harness_sandbox_mode
      ~effective_sandbox_mode ~effective_default_permissions layers
  in
  let retained = retained_defined_profiles defined_profiles in
  let defined_profile_count =
    match retained with None -> 0 | Some profiles -> List.length profiles
  in
  (* Config-build order (pass 17): reserved-name validation
     over the retained catalog, then requirements catalog /
     fallback selection, then the profiles gate. When the
     requirements inputs are supplied they decide
     selected_profile_id / force here; otherwise root's
     precomputed values stand. *)
  let reserved_error =
    match retained with
    | Some profiles ->
        permissions_reserved_name_error (List.map fst profiles)
    | None -> None
  in
  let requirements_result =
    if
      requirements_allowed_permission_profiles = None
      && requirements_default_permissions = None
    then Ok (selected_profile_id, [])
    else
      requirements_profile_selection
        ~allowed_permission_profiles:
          requirements_allowed_permission_profiles
        ~requirements_default_permissions
        ~selected_permissions:selected_profile_id
        ~defined_profile_names:
          (match retained with
          | Some profiles -> List.map fst profiles
          | None -> [])
  in
  let selected_profile_id, requirements_warnings, requirements_error =
    match requirements_result with
    | Ok (selected, warnings) -> (selected, warnings, None)
    | Error error -> (selected_profile_id, [], Some error)
  in
  let requirements_force_profile_selection =
    if
      requirements_allowed_permission_profiles = None
      && requirements_default_permissions = None
    then requirements_force_profile_selection
    else requirements_allowed_permission_profiles <> None
  in
  let decision =
    decide_debug_sandbox_launch ~state_present
      ~config_uses_permission_profiles ~cli_sandbox_mode_override
      ~requirements_force_profile_selection ~selected_profile_id
      ~selection
  in
  let result ?(warnings = requirements_warnings) launch merged error =
    { resolution_decision = decision; resolution_launch = launch;
      resolution_merged_profile = merged; resolution_error = error;
      resolution_warnings = warnings }
  in
  (* Config-load errors fire even with a sandbox state,
     before any launch, in build order. *)
  match
    match reserved_error with
    | Some _ as error -> error
    | None -> (
        match requirements_error with
        | Some _ as error -> error
        | None ->
            permissions_profiles_gate_error_for_selection
              ~defined_profile_count ~selected_profile_id ~selection
              ~requirements_force_profile_selection)
  with
  | Some error -> result None None (Some error)
  | None -> (
      match decision with
      | Debug_launch_from_state -> result None None None
      | Debug_launch_forced_read_only ->
          result
            (Some
               (legacy_sandbox_mode_launch ~cwd ~mode:"read-only"
                  ~writable_roots:[] ~network_access:false
                  ~exclude_tmpdir_env_var:false
                  ~exclude_slash_tmp:false))
            None None
      | Debug_launch_legacy_sandbox_mode mode ->
          result
            (Some
               (legacy_sandbox_mode_launch ~cwd ~mode
                  ~writable_roots:legacy_writable_roots
                  ~network_access:legacy_network_access
                  ~exclude_tmpdir_env_var:
                    legacy_exclude_tmpdir_env_var
                  ~exclude_slash_tmp:legacy_exclude_slash_tmp))
            None None
      | Debug_launch_implicit_builtin
        when implicit_builtin_name = ":workspace" ->
          (* Implicit builtin preserves legacy
             [sandbox_workspace_write] settings; an explicit
             :workspace selection ignores them. *)
          result
            (Some
               (legacy_sandbox_mode_launch ~cwd ~mode:"workspace-write"
                  ~writable_roots:legacy_writable_roots
                  ~network_access:legacy_network_access
                  ~exclude_tmpdir_env_var:
                    legacy_exclude_tmpdir_env_var
                  ~exclude_slash_tmp:legacy_exclude_slash_tmp))
            None None
      | Debug_launch_profile _ | Debug_launch_implicit_builtin ->
          let name =
            match decision with
            | Debug_launch_profile name -> name
            | _ -> implicit_builtin_name
          in
          let merged =
            if List.mem name built_in_permission_profiles then None
            else
              match resolve_defined_profile ~defined_profiles name with
              | Ok profile -> Some profile
              | Error _ -> None
          in
          let warnings =
            requirements_warnings
            @ (match merged with
              | Some profile ->
                  profile_compile_warnings ~profile_name:name profile
              | None -> [])
          in
          (match
             permission_profile_launch ?home_dir ~cwd ~defined_profiles
               name
           with
          | Error error -> result ~warnings None None (Some error)
          | Ok launch -> result ~warnings (Some launch) merged None))
