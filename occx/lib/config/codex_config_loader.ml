(* Layered config loader core for occx (OCCX-006).

   Upstream correspondence (baseline 52baeae):
   - Layer order / sources: codex-rs/config/src/loader/mod.rs
     load_config_layers_state (packaged defaults -> MDM -> system ->
     enterprise cloud -> user -> profile-v2 -> project -> session flags
     -> legacy managed).  This module implements the local-file subset:
     packaged defaults, system, user, profile-v2, project, session
     flags, with project discovery up the parent chain.  MDM is
     macOS-only; enterprise cloud + requirements composition are in
     Codex_config_cloud_bundle_delivery / Codex_config_requirements.
   - Packaged defaults content: codex-rs/config/defaults.toml (verbatim).
   - System path: loader/mod.rs SYSTEM_CONFIG_TOML_FILE_UNIX.
   - Profile-v2 path + legacy-profile conflict error: loader/mod.rs and
     core/src/config/mod.rs resolve_profile_v2_config_path
     (suffix ".config.toml"); legacy `profile = "x"` rejection:
     core/src/config/mod.rs validate_client_config (wording verbatim).
   - Project layer gating: loader/mod.rs (project .codex/config.toml
     layers are loaded but disabled when the directory is untrusted;
     PROJECT_LOCAL_CONFIG_DENYLIST stripping in Codex_config_layer_source).
   - Requirements wiring (depth pass): load_requirements_from_sources
     order (system requirements.toml -> bundle layers -> legacy
     managed_config.toml -> MDM), compose_requirements, then
     apply_exact_to_config + constrained fallback over the effective
     config, so requirements really change the loader result.
   - Environment: upstream config values do not come from environment
     variables (CODEX_HOME only locates the user layer; provider env_key
     etc. are read at use sites).  [env_overrides] below therefore only
     carries CODEX_HOME resolution input, mirroring occx codex_home.

   Reuse note: layering/diagnostic shape follows ococ lib/config_load.ml
   precedent (sourced entries + diagnostics); no ococ code is linked. *)

module T = Codex_toml
module L = Codex_config_layer_source
module D = Codex_config_diagnostics
module Req = Codex_config_requirements

let system_config_toml_file_unix = "/etc/codex/config.toml"
let config_profile_v2_suffix = ".config.toml"

(* codex-rs/config/defaults.toml, verbatim *)
let packaged_defaults_toml =
  {|# Fixed defaults for packaged Codex clients.
include_permissions_instructions = true
include_apps_instructions = true
include_collaboration_mode_instructions = true
include_environment_context = true
include_environment_context_time = true
cli_auth_credentials_store = "file"
mcp_oauth_credentials_store = "auto"
project_doc_max_bytes = 32768
project_doc_fallback_filenames = []
background_terminal_max_timeout = 300000
file_opener = "vscode"
hide_agent_reasoning = false
chatgpt_base_url = "https://chatgpt.com/backend-api/"
project_root_markers = [".git"]

[history]
persistence = "save-all"
|}

type load_options = {
  codex_home : string;
  cwd : string option;
  (* profile-v2 name selected via --profile, already validated *)
  profile : string option;
  (* raw `-c key=value` strings, in order *)
  cli_overrides : string list;
  (* additional session-flag overrides already parsed to TOML values
     (e.g. -m/--model, -s/--sandbox mapped by the CLI layer) *)
  session_overrides : (string * T.value) list;
  ignore_user_config : bool;
  ignore_project_config : bool;
  (* LoaderOverrides.ignore_user_and_project_exec_policy_rules
     (--ignore-rules): user/project layers contribute no
     rules/*.rules files to exec-policy loading. *)
  ignore_user_and_project_exec_policy_rules : bool;
  strict_config : bool;
  (* trust decision for [cwd]'s project, from the merged user/system
     config's [projects] table; None = no decision (untrusted) *)
  project_trust : Codex_config_toml_types.trust_level option;
  system_config_path : string;
  packaged_defaults_path : string option;
  (* requirements (loader/managed_requirements.rs): system
     requirements.toml + legacy managed_config.toml + caller-supplied
     bundle layers compose lowest-to-highest; ignore flags mirror
     LoaderOverrides. *)
  system_requirements_path : string;
  legacy_managed_config_path : string;
  ignore_managed_requirements : bool;
  ignore_login_requirements : bool;
  extra_requirements_layers : Req.requirements_layer_entry list;
  hostname : string option;
}

let default_options ~codex_home =
  {
    codex_home;
    cwd = None;
    profile = None;
    cli_overrides = [];
    session_overrides = [];
    ignore_user_config = false;
    ignore_project_config = false;
    ignore_user_and_project_exec_policy_rules = false;
    strict_config = false;
    project_trust = None;
    system_config_path = system_config_toml_file_unix;
    packaged_defaults_path = None;
    system_requirements_path = "/etc/codex/requirements.toml";
    legacy_managed_config_path = "/etc/codex/managed_config.toml";
    ignore_managed_requirements = false;
    ignore_login_requirements = false;
    extra_requirements_layers = [];
    hostname = None;
  }

type load_result = {
  layers : L.config_layer list;
  effective : T.value;
  config : Codex_config_toml_types.config_toml;
  warnings : string list;
  requirements : Req.requirements_toml option;
  constrained : Req.constrained_requirements option;
  (* project trust decision derived during load (loader/mod.rs
     project_trust): the saved decision for cwd / the closest
     disabled project layer, and the key a trust grant writes *)
  project_trust : Codex_config_toml_types.trust_level option;
  project_trust_key : string option;
  ignore_user_and_project_exec_policy_rules : bool;
}

(* policy_files (core/src/exec_policy.rs): config folders of the
   enabled layers, low-to-high precedence, skipping user/project
   layers when --ignore-rules is set.  Disabled (untrusted)
   project layers contribute nothing. *)
let exec_policy_folders result =
  List.filter_map
    (fun (layer : L.config_layer) ->
      if L.is_disabled layer then None
      else if
        result.ignore_user_and_project_exec_policy_rules
        &&
        match layer.name with
        | L.User _ | L.Project _ -> true
        | _ -> false
      then None
      else L.config_folder layer)
    result.layers

let read_file path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let contents = really_input_string ic len in
    close_in ic;
    Ok (Some contents)
  with
  | Sys_error _ ->
      if Sys.file_exists path then
        Error (Printf.sprintf "failed to read config file %s" path)
      else Ok None

(* Structured form of the most recent load failure, for
   callers that render per command (exec/TUI vs bootstrap).
   [load] keeps returning the bootstrap rendering; [load_detailed]
   below exposes both.  Single-threaded CLI load path. *)
let last_load_error : D.load_error option ref = ref None

let record_load_error error =
  last_load_error := Some error;
  error.D.bootstrap_rendered

let parse_layer ~path contents =
  match T.parse contents with
  | Ok v -> Ok v
  | Error e -> Error (record_load_error (D.load_error_of_toml ~path ~contents e))

(* config_path_for_layer (diagnostics.rs): the file a layer's
   diagnostics point at, when it has one. *)
let config_path_for_layer (layer : L.config_layer) =
  match layer.name with
  | L.Packaged_defaults { file } -> Some file
  | L.System { file } -> Some file
  | L.User { file; _ } -> Some file
  | L.Project { dot_codex_folder } ->
      Some (Filename.concat dot_codex_folder L.config_toml_file)
  | L.Legacy_managed_config_toml_from_file { file } -> Some file
  | L.Mdm _ | L.Enterprise_managed _ | L.Session_flags
  | L.Legacy_managed_config_toml_from_mdm ->
      None

(* first_layer_config_error_from_entries: first enabled layer
   (low to high) whose own config carries the failing value,
   with its raw text for span lookup. *)
let first_layer_with layers predicate =
  layers |> L.sort_layers
  |> List.find_map (fun (layer : L.config_layer) ->
         if L.is_disabled layer then None
         else
           match (layer.raw_toml, config_path_for_layer layer) with
           | Some contents, Some path when predicate layer.config ->
               Some (path, contents)
           | _ -> None)

(* Project-trust derivation decode (loader/mod.rs
   ProjectTrustConfigToml): only [projects] is decoded from
   the merged-so-far config, and a failure is re-located to
   the first file layer carrying it (0:/1: bootstrap chain).
   With no file layer (session flags only) the merged decode
   cause stands alone. *)
let validate_projects_trust layers merged =
  let fail ~path ~cause_message ~layer_message ~predicate =
    match first_layer_with layers predicate with
    | Some (file, contents) ->
        Error
          (record_load_error
             (D.load_error_of_first_layer ~path:file ~contents
                ~range:(D.value_range_for_key_path contents path)
                ~layer_message ~cause_path:path ~cause_message))
    | None ->
        Error
          (record_load_error
             (D.load_error_of_decode ~path ~message:cause_message))
  in
  match T.get "projects" merged with
  | None -> Ok ()
  | Some (T.Table projects) ->
      let rec go = function
        | [] -> Ok ()
        | (key, T.Table entry) :: rest -> (
            match List.assoc_opt "trust_level" entry with
            | None -> go rest
            | Some (T.String level) -> (
                match Codex_config_toml_types.trust_level_of_string level with
                | Some _ -> go rest
                | None ->
                    let message =
                      Printf.sprintf
                        "unknown variant `%s`, expected `trusted` or `untrusted`"
                        level
                    in
                    fail
                      ~path:[ "projects"; key; "trust_level" ]
                      ~cause_message:message ~layer_message:message
                      ~predicate:(fun config ->
                        T.get_path [ "projects"; key; "trust_level" ] config
                        = Some (T.String level)))
            | Some _ ->
                fail
                  ~path:[ "projects"; key; "trust_level" ]
                  ~cause_message:
                    "invalid type: unit variant, expected string only"
                  ~layer_message:"wanted string or table"
                  ~predicate:(fun config ->
                    match
                      T.get_path [ "projects"; key; "trust_level" ] config
                    with
                    | Some (T.String _) | None -> false
                    | Some _ -> true))
        | (key, value) :: _ ->
            let message =
              Printf.sprintf "invalid type: %s, expected struct ProjectConfig"
                (Codex_config_toml_types.unexpected value)
            in
            fail ~path:[ "projects"; key ] ~cause_message:message
              ~layer_message:message
              ~predicate:(fun config ->
                T.get_path [ "projects"; key ] config = Some value)
      in
      go projects
  | Some value ->
      let message =
        Printf.sprintf "invalid type: %s, expected a map"
          (Codex_config_toml_types.unexpected value)
      in
      fail ~path:[ "projects" ] ~cause_message:message
        ~layer_message:message
        ~predicate:(fun config -> T.get "projects" config = Some value)

(* project_root_markers_from_config + first-layer relocation:
   a bad markers value in a file layer surfaces as a located
   ConfigLoadError with no source; from session flags alone
   the io message stands.  Returns the marker list. *)
let project_root_markers_validated layers merged =
  let bad_value value message element_index =
    match
      first_layer_with layers (fun config ->
          T.get "project_root_markers" config = Some value)
    with
    | None ->
        Error
          (record_load_error
             (D.load_error_of_message
                "project_root_markers must be an array of strings"))
    | Some (file, contents) ->
        let range =
          D.value_range_for_key_path contents [ "project_root_markers" ]
        in
        let range =
          match element_index with
          | None -> range
          | Some index ->
              (* span of the offending array element on the
                 assignment line *)
              let lines = String.split_on_char '\n' contents in
              let line_text =
                Option.value
                  (List.nth_opt lines (range.D.start.line - 1))
                  ~default:""
              in
              let start = range.D.start.column - 1 in
              let rec element_at i pos =
                let rec skip_ws pos =
                  if
                    pos < String.length line_text
                    && (line_text.[pos] = ' ' || line_text.[pos] = '\t'
                       || line_text.[pos] = '[' || line_text.[pos] = ',')
                  then skip_ws (pos + 1)
                  else pos
                in
                let pos = skip_ws pos in
                if i = 0 then pos
                else
                  let rec skip_token pos =
                    if
                      pos < String.length line_text
                      && line_text.[pos] <> ','
                      && line_text.[pos] <> ']'
                    then skip_token (pos + 1)
                    else pos
                  in
                  element_at (i - 1) (skip_token pos)
              in
              let column = element_at index start + 1 in
              {
                D.start = { D.line = range.D.start.line; column };
                D.end_ = { D.line = range.D.start.line; column };
              }
        in
        Error
          (record_load_error
             (D.load_error_of_located ~path:file ~contents ~range ~message))
  in
  match T.get "project_root_markers" merged with
  | None -> Ok [ ".git" ]
  | Some (T.Array entries) ->
      let rec go index acc = function
        | [] -> Ok (List.rev acc)
        | T.String marker :: rest -> go (index + 1) (marker :: acc) rest
        | value :: _ ->
            bad_value (T.Array entries)
              (Printf.sprintf "invalid type: %s, expected a string"
                 (Codex_config_toml_types.unexpected value))
              (Some index)
      in
      go 0 [] entries
  | Some value ->
      bad_value value
        (Printf.sprintf "invalid type: %s, expected a sequence"
           (Codex_config_toml_types.unexpected value))
        None

(* resolve_relative_paths_in_config_toml / resolve_layer_paths
   (loader/mod.rs): AbsolutePathBuf fields resolve against the
   layer's base directory (file layers: the file's directory;
   session flags: cwd, else codex_home; explicit packaged
   defaults: the file's directory), preserving unknown keys.
   The upstream typed round trip is all-or-nothing: a layer that
   fails ConfigToml deserialization is returned unresolved, so
   an invalid sandbox_mode in a lower layer also blocks that
   layer's path resolution (a higher override can still rescue
   the merged decode; remaining relative roots then resolve
   against codex_home in the final typed decode below).
   AbsolutePathBuf::resolve_path_against_base: "~" and "~/..."
   expand against HOME, other "~name" stays a relative path,
   "." / ".." segments normalize lexically. *)
let resolve_absolute_path ~base_dir path =
  let normalize path =
    let absolute = String.starts_with ~prefix:"/" path in
    let parts = String.split_on_char '/' path in
    let rec go acc = function
      | [] -> List.rev acc
      | ("" | ".") :: rest -> go acc rest
      | ".." :: rest -> (
          match acc with _ :: acc' -> go acc' rest | [] -> go acc rest)
      | part :: rest -> go (part :: acc) rest
    in
    (if absolute then "/" else "") ^ String.concat "/" (go [] parts)
  in
  let home = try Sys.getenv "HOME" with Not_found -> "~" in
  if String.starts_with ~prefix:"/" path then normalize path
  else if path = "~" then normalize home
  else if String.starts_with ~prefix:"~/" path then
    normalize
      (Filename.concat home
         (String.sub path 2 (String.length path - 2)))
  else normalize (Filename.concat base_dir path)

let resolve_layer_paths base_dir value =
  (* without_status_line_provider (config_layer_source.rs): the
     typed round trip ignores tui.status_line_provider, whose
     validity is judged per layer source elsewhere. *)
  let gate_value =
    match value with
    | T.Table entries -> (
        match List.assoc_opt "tui" entries with
        | Some (T.Table tui)
          when List.mem_assoc "status_line_provider" tui ->
            let tui =
              List.filter
                (fun (k, _) -> k <> "status_line_provider")
                tui
            in
            if tui = [] then
              T.Table (List.filter (fun (k, _) -> k <> "tui") entries)
            else
              T.Table
                (List.map
                   (fun (k, v) ->
                     if k = "tui" then (k, T.Table tui) else (k, v))
                   entries)
        | _ -> value)
    | _ -> value
  in
  match Codex_config_toml_types.decode gate_value with
  | Error _ -> value
  | Ok _ -> (
      let resolve = resolve_absolute_path ~base_dir in
      let resolve_string = function
        | T.String path -> T.String (resolve path)
        | other -> other
      in
      let resolve_string_list = function
        | T.Array xs -> T.Array (List.map resolve_string xs)
        | other -> other
      in
      (* ConfigToml AbsolutePathBuf fields (config_toml.rs) plus
         SandboxWorkspaceWrite.writable_roots (types.rs). *)
      let path_fields =
        [
          "model_instructions_file";
          "model_catalog_json";
          "js_repl_node_path";
          "experimental_compact_prompt_file";
          "sqlite_home";
          "log_dir";
        ]
      in
      let resolve_profile_table = function
        | T.Table entries ->
            T.Table
              (List.map
                 (fun (k, v) ->
                   if List.mem k path_fields then (k, resolve_string v)
                   else if k = "js_repl_node_module_dirs" then
                     (k, resolve_string_list v)
                   else (k, v))
                 entries)
        | other -> other
      in
      match value with
      | T.Table entries ->
          T.Table
            (List.map
               (fun (k, v) ->
                 if List.mem k path_fields then (k, resolve_string v)
                 else if k = "js_repl_node_module_dirs" then
                   (k, resolve_string_list v)
                 else if k = "sandbox_workspace_write" then
                   ( k,
                     match v with
                     | T.Table fields ->
                         T.Table
                           (List.map
                              (fun (fk, fv) ->
                                if fk = "writable_roots" then
                                  (fk, resolve_string_list fv)
                                else (fk, fv))
                              fields)
                     | other -> other )
                 else if k = "profiles" then
                   ( k,
                     match v with
                     | T.Table profiles ->
                         T.Table
                           (List.map
                              (fun (name, profile) ->
                                (name, resolve_profile_table profile))
                              profiles)
                     | other -> other )
                 else (k, v))
               entries)
      | _ -> value)

let load_file_layer source path =
  match read_file path with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some contents) -> (
      match parse_layer ~path contents with
      | Error e -> Error e
      | Ok v ->
          Ok
            (Some
               (L.make_layer ~raw_toml:contents source
                  (resolve_layer_paths (Filename.dirname path) v))))

let resolve_profile_v2_config_path codex_home profile_name =
  Filename.concat codex_home (profile_name ^ config_profile_v2_suffix)

(* validate_client_config (core/src/config/mod.rs) plus the
   permission-profile selection checks from
   core/src/config/permissions.rs that every config-loading
   command surfaces; wording verbatim.  The full raw-TOML form
   also lives in Codex_config_path_and_shell_env (later in dune
   order, so the presets arm is copy-carried here). *)
let validate_client_config (cfg : Codex_config_toml_types.config_toml) =
  let raw = cfg.raw in
  if T.get "experimental_thread_store_endpoint" raw <> None then
    Error
      "`experimental_thread_store_endpoint` is no longer supported; \
       remove it from config.toml"
  else
    match cfg.profile with
    | Some profile ->
        Error
          (Printf.sprintf
             "legacy `profile = \"%s\"` config is no longer supported; \
              use `--profile %s` with `%s.config.toml` instead"
             profile profile profile)
    | None ->
        if T.get "approval_policy" raw = Some (T.String "untrusted") then
          Error
            "approval_policy = \"untrusted\" is no longer supported; \
             remove this setting"
        else
          let presets =
            match T.get_path [ "tui"; "presets" ] raw with
            | Some (T.Table entries) ->
                List.sort (fun (a, _) (b, _) -> String.compare a b) entries
            | _ -> []
          in
          let trim_ws s =
            let n = String.length s in
            let i = ref 0 in
            while
              !i < n
              && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n'
                 || s.[!i] = '\r')
            do
              incr i
            done;
            String.sub s !i (n - !i)
          in
          let rec check_presets = function
            | [] -> Ok ()
            | (slot, dial) :: rest ->
                if
                  not
                    (String.length slot = 1 && slot.[0] >= '0'
                   && slot.[0] <= '9')
                then
                  Error
                    (Printf.sprintf
                       "tui.presets.%s: slot must be a single digit from \
                        0 to 9"
                       slot)
                else
                  let input =
                    match T.get "input" dial with
                    | Some (T.String s) -> s
                    | _ -> ""
                  in
                  let trimmed = trim_ws input in
                  let reason =
                    if trimmed = "" then
                      Some "Preset input cannot be empty."
                    else if trimmed.[0] = '!' then
                      Some
                        "Presets support prompts and slash commands, not \
                         shell commands."
                    else if String.length input > 8000 then
                      Some "Preset input cannot exceed 8,000 UTF-8 bytes."
                    else None
                  in
                  (match reason with
                  | Some reason ->
                      Error (Printf.sprintf "tui.presets.%s: %s" slot reason)
                  | None -> check_presets rest)
          in
          (match check_presets presets with
          | Error _ as e -> e
          | Ok () ->
              let profiles =
                match T.get "permissions" raw with
                | Some (T.Table entries) -> entries
                | _ -> []
              in
              let default_permissions =
                match T.get "default_permissions" raw with
                | Some (T.String s) -> Some s
                | _ -> None
              in
              let builtins =
                [ ":read-only"; ":workspace"; ":danger-full-access" ]
              in
              (match default_permissions with
              | Some name when List.mem name builtins -> Ok ()
              | Some name
                when String.length name > 0 && name.[0] = ':' ->
                  Error
                    (Printf.sprintf
                       "default_permissions refers to unknown built-in \
                        profile `%s`"
                       name)
              | Some name ->
                  if profiles = [] then
                    Error
                      "default_permissions requires a `[permissions]` \
                       table"
                  else if not (List.mem_assoc name profiles) then
                    Error
                      (Printf.sprintf
                         "default_permissions refers to undefined profile \
                          `%s`"
                         name)
                  else
                    (* extends ancestry: undefined parent / cycle *)
                    let rec ancestry visited name =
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
                        | None -> Ok ()
                        | Some profile -> (
                            match T.get "extends" profile with
                            | Some (T.String parent) ->
                                (* extensible_builtin_parent_profile
                                   (core/src/config/permissions.rs):
                                   only :read-only and :workspace
                                   can be extended;
                                   :danger-full-access cannot *)
                                if
                                  List.mem parent
                                    [ ":read-only"; ":workspace" ]
                                then Ok ()
                                else if
                                  String.length parent > 0
                                  && parent.[0] = ':'
                                then
                                  Error
                                    (Printf.sprintf
                                       "permissions profile `%s` cannot \
                                        extend unsupported built-in \
                                        profile `%s`"
                                       name parent)
                                else if not (List.mem_assoc parent profiles)
                                then
                                  Error
                                    (Printf.sprintf
                                       "permissions profile `%s` extends \
                                        undefined profile `%s`"
                                       name parent)
                                else ancestry (visited @ [ name ]) parent
                            | _ -> Ok ())
                    in
                    ancestry [] name
              | None ->
                  if
                    profiles <> []
                    && T.get "sandbox_mode" raw = None
                  then
                    Error
                      "config defines `[permissions]` profiles but does \
                       not set `default_permissions`"
                  else Ok ()))

(* Config::load_config_with_layer_stack semantic checks
   (core/src/config/mod.rs) that every config-loading command
   surfaces after decode + validate_client_config, in upstream
   order: model_post_turn_compact_threshold_percent,
   async-compaction threshold, token-budget resolve (only when
   the feature is enabled), rollout-budget resolve,
   model-provider existence (built-ins + configured), then
   multi_agent_v2 timeouts/namespace and agents thread cap.
   Wording verbatim; errors render under "failed to load
   configuration" like validate_client_config failures. *)
let validate_config_load_semantics ~codex_home
    (cfg : Codex_config_toml_types.config_toml) =
  let raw = cfg.raw in
  let table_at path =
    match T.get_path path raw with
    | Some (T.Table entries) -> entries
    | _ -> []
  in
  let feature_table name = table_at [ "features"; name ] in
  let feature_enabled name =
    match T.get_path [ "features"; name ] raw with
    | Some (T.Boolean b) -> b
    | Some (T.Table entries) -> (
        match List.assoc_opt "enabled" entries with
        | Some (T.Boolean b) -> b
        | _ -> false)
    | _ -> false
  in
  let int_in entries name =
    match List.assoc_opt name entries with
    | Some (T.Integer i) -> Some i
    | _ -> None
  in
  let float_in entries name =
    match List.assoc_opt name entries with
    | Some (T.Float f) -> Some f
    | Some (T.Integer i) -> Some (Int64.to_float i)
    | _ -> None
  in
  let string_in entries name =
    match List.assoc_opt name entries with
    | Some (T.String s) -> Some s
    | _ -> None
  in
  let trim s =
    let is_ws = function ' ' | '\t' | '\n' | '\r' -> true | _ -> false in
    let n = String.length s in
    let i = ref 0 in
    while !i < n && is_ws s.[!i] do
      incr i
    done;
    let j = ref (n - 1) in
    while !j >= !i && is_ws s.[!j] do
      decr j
    done;
    if !j < !i then "" else String.sub s !i (!j - !i + 1)
  in
  let checks =
    [
      (fun () ->
        match T.get "model_post_turn_compact_threshold_percent" raw with
        | Some (T.Integer i) when i > 100L ->
            Some
              "model_post_turn_compact_threshold_percent must be \
               between 0 and 100"
        | _ -> None);
      (fun () ->
        match
          int_in (feature_table "async_compaction")
            "model_async_compact_threshold_percent"
        with
        | Some i when i < 1L || i > 100L ->
            Some
              "model_async_compact_threshold_percent must be between \
               1 and 100"
        | _ -> None);
      (* validate_extra_metadata (core/src/responses_metadata.rs):
         BTreeMap order, count/key/reserved/value checks in
         entry order; backward-compatible reserved keys pass *)
      (fun () ->
        match T.get "responses_api_metadata" raw with
        | Some (T.Table entries) ->
            let reserved =
              [
                "x-codex-cyber-fallback";
                "guardian_credits_requested";
                "installation_id";
                "x-codex-installation-id";
                "session_id";
                "thread_id";
                "agent_name";
                "turn_id";
                "window_id";
                "context_window_id";
                "x-codex-window-id";
                "x-codex-turn-metadata";
                "x-codex-parent-thread-id";
                "x-openai-subagent";
                "request_kind";
                "compaction";
                "code_mode_tool_names";
                "tool_namespaces_info";
                "turn_started_at_unix_ms";
                "history_ingest_requested";
                "history_initialization";
                "forked_from_thread_id";
                "parent_thread_id";
                "parent_turn_id";
                "root_turn_id";
                "subagent_kind";
                "thread_source";
                "turn_trigger";
                "sandbox";
                "sandbox_mode";
                "auto_review_enabled";
                "node_repl_auto_review_required";
                "node_repl_disabled";
                "workspaces";
              ]
            in
            let valid_key key =
              let n = String.length key in
              n > 0
              && (let c = key.[0] in
                  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
              && String.for_all
                   (fun c ->
                     (c >= 'a' && c <= 'z')
                     || (c >= 'A' && c <= 'Z')
                     || (c >= '0' && c <= '9')
                     || c = '_' || c = '.' || c = '-')
                   key
            in
            let sorted =
              List.sort (fun (a, _) (b, _) -> String.compare a b) entries
            in
            let rec go count = function
              | [] -> None
              | (key, value) :: rest ->
                  let count = count + 1 in
                  if count > 16 then
                    Some
                      "responses_api_metadata may contain at most 16 \
                       entries"
                  else if String.length key > 64 || not (valid_key key)
                  then
                    Some
                      "responses_api_metadata keys must be short ASCII \
                       identifiers"
                  else if List.mem key reserved then
                    Some "responses_api_metadata contains a reserved key"
                  else if
                    match value with
                    | T.String v -> String.length v > 128
                    | _ -> false
                  then
                    Some
                      "responses_api_metadata values may contain at most \
                       128 bytes"
                  else go count rest
            in
            go 0 sorted
        | _ -> None);
      (* resolve_token_budget_config + TokenBudgetConfig::validate,
         only when features.token_budget is enabled *)
      (fun () ->
        if not (feature_enabled "token_budget") then None
        else
          let tb = feature_table "token_budget" in
          let threshold = int_in tb "reminder_threshold_tokens" in
          let template = string_in tb "reminder_message_template" in
          let guidance = string_in tb "guidance_message" in
          let fallback =
            match string_in tb "auto_compact_fallback_prompt" with
            | Some s ->
                let t = trim s in
                if t = "" then None else Some t
            | None -> None
          in
          let buffer = int_in tb "auto_compact_fallback_buffer_tokens" in
          if match threshold with Some t -> t <= 0L | None -> false then
            Some
              "features.token_budget.reminder_threshold_tokens must \
               be positive"
          else if
            match template with
            | Some t -> trim t = ""
            | None -> false
          then
            Some
              "features.token_budget.reminder_message_template must \
               not be empty"
          else if
            match template with
            | Some t -> String.length t > 2000
            | None -> false
          then
            Some
              "features.token_budget.reminder_message_template must \
               not exceed 2000 bytes"
          else if
            match guidance with
            | Some g -> String.length (trim g) > 0 && String.length g > 2000
            | None -> false
          then
            Some
              "features.token_budget.guidance_message must not exceed \
               2000 bytes"
          else if
            match fallback with
            | Some f -> String.length f > 2000
            | None -> false
          then
            Some
              "features.token_budget.auto_compact_fallback_prompt \
               must not exceed 2000 bytes"
          else if fallback <> None && buffer = None then
            Some
              "features.token_budget.auto_compact_fallback_buffer_tokens \
               is required when auto_compact_fallback_prompt is set"
          else if
            match buffer with Some b -> b <= 0L | None -> false
          then
            Some
              "features.token_budget.auto_compact_fallback_buffer_tokens \
               must be positive"
          else None);
      (* resolve_rollout_budget_config (source 52baeae; the
         oracle's older limit_tokens-only wording is drift) *)
      (fun () ->
        let rb = feature_table "rollout_budget" in
        let limit_tokens = int_in rb "limit_tokens" in
        let limit_budget = float_in rb "limit_budget" in
        if limit_tokens <> None && limit_budget <> None then
          Some
            "features.rollout_budget.limit_tokens and limit_budget \
             cannot both be set"
        else if not (feature_enabled "rollout_budget") then None
        else
          let allowance =
            match (limit_budget, limit_tokens) with
            | Some b, _ -> Some b
            | None, Some t -> Some (Int64.to_float t)
            | None, None -> None
          in
          match allowance with
          | None ->
              Some
                "features.rollout_budget requires limit_tokens or \
                 limit_budget when enabled"
          | Some allowance ->
              if
                (not (Float.is_finite allowance)) || allowance <= 0.0
              then
                Some
                  "features.rollout_budget allowance must be finite \
                   and positive"
              else
                let reminders =
                  match
                    List.assoc_opt "reminder_at_remaining_tokens" rb
                  with
                  | Some (T.Array xs) ->
                      Some
                        (List.filter_map
                           (function
                             | T.Integer i -> Some i | _ -> None)
                           xs)
                  | _ -> None
                in
                (match reminders with
                | None ->
                    Some
                      "features.rollout_budget.reminder_at_remaining_tokens \
                       is required when rollout_budget is enabled"
                | Some reminders ->
                    if
                      List.exists
                        (fun tokens ->
                          tokens <= 0L
                          ||
                          match limit_tokens with
                          | Some limit -> tokens >= limit
                          | None ->
                              Int64.to_float tokens >= allowance)
                        reminders
                    then
                      Some
                        "features.rollout_budget.reminder_at_remaining_tokens \
                         must contain only positive values below the \
                         rollout allowance"
                    else
                      let weight field =
                        Option.value (float_in rb field) ~default:1.0
                      in
                      let bad_weight field =
                        let w = weight field in
                        (not (Float.is_finite w)) || w < 0.0
                      in
                      if bad_weight "sampling_token_weight" then
                        Some
                          "features.rollout_budget.sampling_token_weight \
                           must be finite and non-negative"
                      else if bad_weight "prefill_token_weight" then
                        Some
                          "features.rollout_budget.prefill_token_weight \
                           must be finite and non-negative"
                      else None));
      (* model provider existence: built-ins
         (model-provider-info built_in_model_providers) plus
         configured [model_providers.*] *)
      (fun () ->
        match cfg.model_provider with
        | None -> None
        | Some id ->
            let builtins =
              [
                "openai";
                "amazon-bedrock";
                "gcp";
                "amazon-bedrock-runtime";
                "ollama";
                "lmstudio";
              ]
            in
            let configured =
              List.map
                (fun (p : Codex_config_toml_types.model_provider_info) ->
                  p.id)
                cfg.model_providers
            in
            if List.mem id builtins || List.mem id configured then None
            else if id = "ollama-chat" then
              Some
                "`ollama-chat` is no longer supported.\n\
                 How to fix: replace `ollama-chat` with `ollama` in \
                 `model_provider`, `oss_provider`, or \
                 `--local-provider`.\n\
                 More info: \
                 https://github.com/openai/codex/discussions/7782"
            else
              Some (Printf.sprintf "Model provider `%s` not found" id));
      (* multi_agent_v2 resolved bounds + tool namespace *)
      (fun () ->
        let ma = feature_table "multi_agent_v2" in
        let threads =
          int_in ma "max_concurrent_threads_per_session"
        in
        let min_wait =
          Option.value (int_in ma "min_wait_timeout_ms") ~default:10000L
        in
        let max_wait =
          Option.value (int_in ma "max_wait_timeout_ms")
            ~default:3600000L
        in
        let default_wait =
          Option.value (int_in ma "default_wait_timeout_ms")
            ~default:30000L
        in
        let wait_error label value =
          if value < 0L then
            Some (Printf.sprintf "%s must be at least 0" label)
          else if value > 3600000L then
            Some (Printf.sprintf "%s must be at most 3600000" label)
          else None
        in
        let namespace_error =
          match string_in ma "tool_namespace" with
          | None -> None
          | Some ns ->
              let label = "features.multi_agent_v2.tool_namespace" in
              if ns = "" then Some (label ^ " must not be empty")
              else if trim ns <> ns then
                Some
                  (label
                 ^ " must not have leading or trailing whitespace")
              else if
                not
                  (String.for_all
                     (fun c ->
                       (c >= 'a' && c <= 'z')
                       || (c >= 'A' && c <= 'Z')
                       || (c >= '0' && c <= '9')
                       || c = '_' || c = '-')
                     ns)
              then Some (label ^ " must match ^[a-zA-Z0-9_-]+$")
              else if String.length ns > 64 then
                Some (label ^ " must be at most 64 characters")
              else if
                ns = "mcp"
                || String.starts_with ~prefix:"mcp__" ns
                || List.mem ns
                     [
                       "api_tool";
                       "browser";
                       "computer";
                       "container";
                       "file_search";
                       "functions";
                       "image_gen";
                       "multi_tool_use";
                       "python";
                       "python_user_visible";
                       "submodel_delegator";
                       "terminal";
                       "tool_search";
                       "web";
                     ]
              then
                Some
                  (Printf.sprintf "%s uses a reserved namespace: %s"
                     label ns)
              else None
        in
        if threads = Some 0L then
          Some
            "features.multi_agent_v2.max_concurrent_threads_per_session \
             must be at least 1"
        else
          match
            wait_error "features.multi_agent_v2.min_wait_timeout_ms"
              min_wait
          with
          | Some _ as e -> e
          | None -> (
              match
                wait_error "features.multi_agent_v2.max_wait_timeout_ms"
                  max_wait
              with
              | Some _ as e -> e
              | None -> (
                  match
                    wait_error
                      "features.multi_agent_v2.default_wait_timeout_ms"
                      default_wait
                  with
                  | Some _ as e -> e
                  | None ->
                      if min_wait > max_wait then
                        Some
                          "features.multi_agent_v2.min_wait_timeout_ms \
                           must be at most \
                           features.multi_agent_v2.max_wait_timeout_ms"
                      else if default_wait < min_wait then
                        Some
                          "features.multi_agent_v2.default_wait_timeout_ms \
                           must be at least \
                           features.multi_agent_v2.min_wait_timeout_ms"
                      else if default_wait > max_wait then
                        Some
                          "features.multi_agent_v2.default_wait_timeout_ms \
                           must be at most \
                           features.multi_agent_v2.max_wait_timeout_ms"
                      else namespace_error)));
      (fun () ->
        let agents = table_at [ "agents" ] in
        let threads =
          match int_in agents "max_concurrent_threads_per_session" with
          | Some _ as v -> v
          | None -> int_in agents "max_threads"
        in
        if threads = Some 0L then
          Some
            "agents.max_concurrent_threads_per_session must be at \
             least 1"
        else None);
      (* Instant::now().checked_add(thread_unload_delay) overflow
         (core/src/config/mod.rs): the monotonic clock's i64-second
         timespec overflows only within uptime of i64::MAX *)
      (fun () ->
        match T.get "thread_unload_delay_secs" raw with
        | Some (T.Integer i)
          when i > Int64.sub Int64.max_int 10_000_000L ->
            Some "thread_unload_delay_secs is too large"
        | _ -> None);
      (* windows.allow_mxc gate (core/src/config/mod.rs) *)
      (fun () ->
        let windows = table_at [ "windows" ] in
        if
          List.assoc_opt "allow_mxc" windows = Some (T.Boolean false)
          && string_in windows "sandbox" = Some "mxc"
        then
          Some
            "windows.sandbox = \"mxc\" is not allowed when \
             windows.allow_mxc = false"
        else None);
      (* guardianv2 elastic budgeting resolve
         (core/src/config/mod.rs + guardian-context budget.rs;
         the oracle predates these fields, so its untagged-enum
         rejection is version drift) *)
      (fun () ->
        let guardian = feature_table "guardianv2" in
        let bool_in name =
          match List.assoc_opt name guardian with
          | Some (T.Boolean b) -> Some b
          | _ -> None
        in
        let sections =
          match List.assoc_opt "sync_elastic_sections" guardian with
          | Some (T.Table entries) -> Some entries
          | _ -> None
        in
        let custom =
          match (bool_in "sync_elastic_budgeting", sections) with
          | Some true, _ -> true
          | Some false, Some _ -> true
          | _ -> false
        in
        if not custom then None
        else
          match sections with
          | None | Some [] ->
              Some
                "custom elastic budgeting requires a nonempty \
                 sync_elastic_sections table"
          | Some entries ->
              let known =
                [
                  "transcript_messages";
                  "transcript_tools";
                  "transcript_selected_exec_results";
                  "transcript_audio";
                  "root_conversation_messages";
                  "root_messages";
                  "retained_user_instructions";
                  "retained_instructions";
                  "trusted_user_answers";
                  "user_answers";
                  "sender_user_messages";
                  "sender_messages";
                  "planned_action";
                  "tool_descriptions";
                  "planned_action_tool_descriptions";
                  "previous_reviews";
                  "trusted_tools";
                  "trusted_skills";
                  "transcript_images";
                  "images";
                  "node_repl_evidence";
                  "repl_evidence";
                  "permission_context";
                ]
              in
              let canonical = function
                | "root_messages" -> "root_conversation_messages"
                | "retained_instructions" -> "retained_user_instructions"
                | "user_answers" -> "trusted_user_answers"
                | "sender_messages" -> "sender_user_messages"
                | "tool_descriptions" | "planned_action_tool_descriptions" ->
                    "planned_action"
                | "images" -> "transcript_images"
                | "repl_evidence" -> "node_repl_evidence"
                | other -> other
              in
              let sorted =
                List.sort (fun (a, _) (b, _) -> String.compare a b) entries
              in
              let rec go seen = function
                | [] -> None
                | (name, limits) :: rest ->
                    if not (List.mem name known) then
                      Some
                        (Printf.sprintf
                           "unknown variant `%s`, expected one of \
                            `transcript_messages`, `transcript_tools`, \
                            `transcript_selected_exec_results`, \
                            `transcript_audio`, \
                            `root_conversation_messages`, \
                            `retained_user_instructions`, \
                            `trusted_user_answers`, \
                            `sender_user_messages`, `planned_action`, \
                            `previous_reviews`, `trusted_tools`, \
                            `trusted_skills`, `transcript_images`, \
                            `node_repl_evidence`, `permission_context`"
                           name)
                    else
                      let fields =
                        match limits with
                        | T.Table entries -> entries
                        | _ -> []
                      in
                      let nested =
                        match List.assoc_opt "nested_tool_names" fields with
                        | Some (T.Array xs) ->
                            List.filter_map
                              (function T.String x -> Some x | _ -> None)
                              xs
                        | _ -> []
                      in
                      if
                        canonical name
                        = "transcript_selected_exec_results"
                        && (nested = []
                           || List.exists (fun x -> trim x = "") nested)
                      then
                        Some
                          "transcript_selected_exec_results requires \
                           nonempty nested_tool_names"
                      else if
                        canonical name
                        <> "transcript_selected_exec_results"
                        && nested <> []
                      then
                        Some
                          (Printf.sprintf
                             "nested_tool_names is only supported for \
                              transcript_selected_exec_results, found in %s"
                             name)
                      else
                        let min_total =
                          int_in fields "min_total_section_tokens"
                        in
                        let max_entry =
                          int_in fields "max_section_entry_tokens"
                        in
                        let max_total =
                          int_in fields "max_total_section_tokens"
                        in
                        if
                          (match min_total with
                           | Some v -> v = 0L
                           | None -> false)
                          || match max_entry with
                             | Some v -> v = 0L
                             | None -> false
                        then
                          Some
                            "elastic section token limits must be greater \
                             than zero"
                        else if
                          match (min_total, max_entry) with
                          | Some a, Some b -> a < b
                          | _ -> false
                        then
                          Some
                            "min_total_section_tokens must be at least \
                             max_section_entry_tokens"
                        else if
                          match (max_total, min_total) with
                          | Some a, Some b -> a < b
                          | _ -> false
                        then
                          Some
                            "max_total_section_tokens must be at least \
                             min_total_section_tokens"
                        else if List.mem (canonical name) seen then
                          Some
                            (Printf.sprintf
                               "duplicate sync_elastic_sections section: %s"
                               name)
                        else go (canonical name :: seen) rest
              in
              go [] sorted);
      (* try_read_non_empty_file for model_instructions_file and
         experimental_compact_prompt_file, then load_model_catalog
         (core/src/config/mod.rs, in that order).  Relative paths
         resolve against CODEX_HOME (AbsolutePathBufGuard base);
         ~ expands to HOME. *)
      (fun () ->
        let resolve path =
          if path <> "" && path.[0] = '/' then path
          else if String.starts_with ~prefix:"~/" path then
            Filename.concat
              (try Sys.getenv "HOME" with Not_found -> "~")
              (String.sub path 2 (String.length path - 2))
          else Filename.concat codex_home path
        in
        let os_error path =
          if Sys.file_exists path then
            if Sys.is_directory path then "Is a directory (os error 21)"
            else "Permission denied (os error 13)"
          else "No such file or directory (os error 2)"
        in
        let read_non_empty field context =
          match T.get field raw with
          | Some (T.String path) -> (
              let resolved = resolve path in
              match read_file resolved with
              | Ok (Some contents) ->
                  if trim contents = "" then
                    Some
                      (Printf.sprintf "%s is empty: %s" context resolved)
                  else None
              | _ ->
                  Some
                    (Printf.sprintf "failed to read %s %s: %s" context
                       resolved (os_error resolved)))
          | _ -> None
        in
        match
          read_non_empty "model_instructions_file"
            "model instructions file"
        with
        | Some _ as e -> e
        | None -> (
            match
              read_non_empty "experimental_compact_prompt_file"
                "experimental compact prompt file"
            with
            | Some _ as e -> e
            | None -> (
                match T.get "model_catalog_json" raw with
                | Some (T.String path) -> (
                    let resolved = resolve path in
                    match read_file resolved with
                    | Ok (Some contents) -> (
                        let parse_error message =
                          Some
                            (Printf.sprintf
                               "failed to parse model_catalog_json path \
                                `%s` as JSON: %s"
                               resolved message)
                        in
                        let end_position =
                          let lines =
                            String.split_on_char '\n' contents
                          in
                          let line = List.length lines in
                          let last =
                            match List.rev lines with
                            | [] -> ""
                            | x :: _ -> x
                          in
                          (line, String.length last)
                        in
                        match
                          Codex_config_cloud_bundle_delivery.json_parse
                            contents
                        with
                        | Error _ ->
                            (* serde_json wording for the common
                               bare-token shape; other syntax errors
                               keep the expected-ident form *)
                            let trimmed = trim contents in
                            if trimmed = "" then
                              parse_error
                                "EOF while parsing a value at line 1 \
                                 column 0"
                            else
                              let line, column = end_position in
                              parse_error
                                (Printf.sprintf
                                   "expected ident at line %d column %d"
                                   line
                                   (max 1 (min column 2)))
                        | Ok
                            (Codex_config_cloud_bundle_delivery.Json_object
                               entries) -> (
                            match List.assoc_opt "models" entries with
                            | None ->
                                let line, column = end_position in
                                parse_error
                                  (Printf.sprintf
                                     "missing field `models` at line %d \
                                      column %d"
                                     line column)
                            | Some
                                (Codex_config_cloud_bundle_delivery
                                 .Json_array []) ->
                                Some
                                  (Printf.sprintf
                                     "model_catalog_json path `%s` must \
                                      contain at least one model"
                                     resolved)
                            | Some
                                (Codex_config_cloud_bundle_delivery
                                 .Json_array models) ->
                                if
                                  List.exists
                                    (function
                                      | Codex_config_cloud_bundle_delivery
                                        .Json_object fields ->
                                          not (List.mem_assoc "slug" fields)
                                      | _ -> true)
                                    models
                                then
                                  let line, column = end_position in
                                  parse_error
                                    (Printf.sprintf
                                       "missing field `slug` at line %d \
                                        column %d"
                                       line column)
                                else None
                            | Some value ->
                                let line, column = end_position in
                                parse_error
                                  (Printf.sprintf
                                     "invalid type: %s, expected a \
                                      sequence at line %d column %d"
                                     (Codex_config_cloud_bundle_delivery
                                      .json_unexpected value)
                                     line column))
                        | Ok value ->
                            let line, column = end_position in
                            parse_error
                              (Printf.sprintf
                                 "invalid type: %s, expected struct \
                                  ModelsResponse at line %d column %d"
                                 (Codex_config_cloud_bundle_delivery
                                  .json_unexpected value)
                                 line column))
                    | _ -> Some (os_error resolved))
                | _ -> None)));
    ]
  in
  let rec go = function
    | [] -> Ok ()
    | check :: rest -> (
        match check () with
        | Some message -> Error message
        | None -> go rest)
  in
  go checks


(* validate_enabled_config_layers (config/src/state.rs), run per
   enabled layer before the merged decode: http_headers_helper
   env-var grants (mcp_header_helper.rs; the oracle predates
   http_headers_helper_env_vars, so this arm is version drift)
   and shell-environment filter representation
   (shell_environment_policy.rs validate_shell_environment_
   policy_filter_config).  A failure in a file layer is
   re-located to that file (diagnostics.rs
   first_layer_shell_environment_filter_error: single located
   bootstrap cause); a session-flags failure keeps the
   "invalid shell environment policy in session-flags: ..."
   form with the shell_environment_policy path. *)

(* Span of the shell_environment_policy value in a layer's raw
   TOML (toml crate table span): an exact [shell_environment_
   policy] header starts at the bracket, an implicit parent
   ([shell_environment_policy.filters]) at the key, a dotted
   key at the key, and an inline assignment at the value. *)
let shell_environment_policy_range contents =
  let lines = String.split_on_char '\n' contents in
  let starts_with_at line i prefix =
    let n = String.length line and m = String.length prefix in
    i + m <= n && String.sub line i m = prefix
  in
  let rec scan line_no = function
    | [] -> D.default_range
    | line :: rest ->
        let n = String.length line in
        let i = ref 0 in
        while !i < n && (line.[!i] = ' ' || line.[!i] = '\t') do
          incr i
        done;
        let key = "shell_environment_policy" in
        if !i < n && line.[!i] = '[' then
          if starts_with_at line (!i + 1) (key ^ "]") then
            let pos = { D.line = line_no; column = !i + 1 } in
            { D.start = pos; end_ = pos }
          else if starts_with_at line (!i + 1) (key ^ ".") then
            let pos = { D.line = line_no; column = !i + 2 } in
            { D.start = pos; end_ = pos }
          else scan (line_no + 1) rest
        else if starts_with_at line !i (key ^ ".") then
          let pos = { D.line = line_no; column = !i + 1 } in
          { D.start = pos; end_ = pos }
        else if starts_with_at line !i key then
          let j = ref (!i + String.length key) in
          while !j < n && (line.[!j] = ' ' || line.[!j] = '\t') do
            incr j
          done;
          if !j < n && line.[!j] = '=' then begin
            incr j;
            while !j < n && (line.[!j] = ' ' || line.[!j] = '\t') do
              incr j
            done;
            let pos = { D.line = line_no; column = !j + 1 } in
            { D.start = pos; end_ = pos }
          end
          else scan (line_no + 1) rest
        else scan (line_no + 1) rest
  in
  scan 1 lines

let validate_enabled_layers layers =
  let unexpected = Codex_config_toml_types.unexpected in
  let shell_filter_error config =
    match T.get "shell_environment_policy" config with
    | Some (T.Table policy) ->
        let string_list field =
          match List.assoc_opt field policy with
          | None -> Ok None
          | Some (T.Array xs) ->
              if
                List.for_all
                  (function T.String _ -> true | _ -> false)
                  xs
              then Ok (Some xs)
              else
                let bad =
                  List.find
                    (function T.String _ -> false | _ -> true)
                    xs
                in
                Error
                  (Printf.sprintf "invalid type: %s, expected a string"
                     (unexpected bad))
          | Some value ->
              Error
                (Printf.sprintf "invalid type: %s, expected a sequence"
                   (unexpected value))
        in
        let ( let* ) = Result.bind in
        let* exclude = string_list "exclude" in
        let* include_only = string_list "include_only" in
        let* filters =
          match List.assoc_opt "filters" policy with
          | None -> Ok None
          | Some (T.Table entries) ->
              (* Variant decode errors fire in document order
                 (toml preserve_order); only the duplicate check
                 below walks BTreeMap (sorted) key order, and a
                 non-string filter value spells the enum
                 Unexpected as in the filter-config validator. *)
              let rec go = function
                | [] ->
                    Ok
                      (Some
                         (List.sort
                            (fun (a, _) (b, _) -> String.compare a b)
                            entries))
                | (_, T.String ("include" | "exclude")) :: rest -> go rest
                | (_, T.String value) :: _ ->
                    Error
                      (Printf.sprintf
                         "unknown variant `%s`, expected `include` or \
                          `exclude`"
                         value)
                | (_, bad) :: _ ->
                    Error
                      (Printf.sprintf
                         "invalid type: %s, expected enum \
                          ShellEnvironmentPolicyFilter"
                         (unexpected bad))
              in
              go entries
          | Some value ->
              Error
                (Printf.sprintf "invalid type: %s, expected a map"
                   (unexpected value))
        in
        (match filters with
        | None -> Ok ()
        | Some filters ->
            if exclude <> None || include_only <> None then
              Error
                "cannot mix `filters` with legacy `exclude` or \
                 `include_only`"
            else
              let rec go seen = function
                | [] -> Ok ()
                | (pattern, _) :: rest ->
                    let folded = Codex_config_unicode.lowercase_string pattern in
                    if List.mem folded seen then
                      Error
                        (Printf.sprintf
                           "duplicate shell environment filter `%s` \
                            ignoring case"
                           pattern)
                    else go (folded :: seen) rest
              in
              go [] filters)
    | _ -> Ok ()
  in
  let helper_grant_error (layer : L.config_layer) =
    match T.get "mcp_servers" layer.config with
    | Some (T.Table servers) ->
        let accepts =
          match layer.name with
          | L.User _ | L.System _ | L.Enterprise_managed _ | L.Mdm _
          | L.Legacy_managed_config_toml_from_file _
          | L.Legacy_managed_config_toml_from_mdm ->
              true
          | L.Packaged_defaults _ | L.Project _ | L.Session_flags -> false
        in
        let rec go = function
          | [] -> None
          | (name, entry) :: rest -> (
              let names =
                match T.get "http_headers_helper_env_vars" entry with
                | Some (T.Array []) -> None
                | other -> other
              in
              match names with
              | None -> go rest
              | Some names ->
                  let error reason =
                    Some
                      (Printf.sprintf
                         "mcp_servers.%s.http_headers_helper_env_vars %s \
                          in %s"
                         name reason
                         (L.format_config_layer_source layer.name
                            L.config_toml_file))
                  in
                  if not accepts then
                    error "requires user or administrator config"
                  else if
                    (match T.get "url" entry with
                     | Some (T.String _) -> false
                     | _ -> true)
                    || (match T.get "http_headers_helper" entry with
                        | Some (T.String path) ->
                            not (String.starts_with ~prefix:"/" path)
                        | _ -> true)
                  then
                    error
                      "requires a URL and an absolute helper path in the \
                       same entry"
                  else if
                    match names with
                    | T.Array xs ->
                        not
                          (List.for_all
                             (function
                               | T.String name ->
                                   name <> ""
                                   && not (String.contains name '=')
                                   && not (String.contains name '\x00')
                               | _ -> false)
                             xs)
                    | _ -> true
                  then
                    error
                      "must be a list of valid environment variable names"
                  else go rest)
        in
        go servers
    | _ -> None
  in
  let rec go = function
    | [] -> Ok ()
    | (layer : L.config_layer) :: rest ->
        if L.is_disabled layer then go rest
        else
          match helper_grant_error layer with
          | Some message ->
              Error
                (record_load_error
                   (D.load_error_of_message message))
          | None -> (
              match shell_filter_error layer.config with
              | Ok () -> go rest
              | Error message -> (
                  match (layer.raw_toml, config_path_for_layer layer) with
                  | Some contents, Some path ->
                      Error
                        (record_load_error
                           (D.load_error_of_located ~path ~contents
                              ~range:
                                (shell_environment_policy_range contents)
                              ~message))
                  | _ ->
                      Error
                        (record_load_error
                           (D.load_error_of_decode
                              ~path:[ "shell_environment_policy" ]
                              ~message:
                                (Printf.sprintf
                                   "invalid shell environment policy in \
                                    %s: %s"
                                   (L.format_config_layer_source layer.name
                                      L.config_toml_file)
                                   message)))))
  in
  go (L.sort_layers layers)

let ( let* ) = Result.bind

let load options =
  let layers = ref [] in
  let add layer = layers := L.insert_layer_by_precedence !layers layer in
  (* packaged defaults *)
  let* () =
    (* An explicit packaged-defaults path is read (loader/mod.rs);
       a missing explicit file is an error, not the embedded
       defaults.  Without a path the embedded defaults.toml is
       the layer. *)
    let contents_result =
      match options.packaged_defaults_path with
      | None -> Ok packaged_defaults_toml
      | Some path -> (
          match read_file path with
          | Ok (Some contents) -> Ok contents
          | Ok None ->
              Error
                (Printf.sprintf
                   "packaged defaults config file %s not found" path)
          | Error e -> Error e)
    in
    match contents_result with
    | Error e -> Error e
    | Ok contents -> (
        match T.parse contents with
        | Ok v ->
            (* explicit packaged-defaults file resolves its
               AbsolutePathBuf fields against its directory; the
               embedded defaults layer is not resolved
               (loader/mod.rs). *)
            let v =
              match options.packaged_defaults_path with
              | Some path ->
                  resolve_layer_paths (Filename.dirname path) v
              | None -> v
            in
            add
              (L.make_layer ~raw_toml:contents
                 (L.Packaged_defaults
                    {
                      file =
                        Option.value options.packaged_defaults_path
                          ~default:"defaults.toml";
                    })
                 v);
            Ok ()
        | Error e -> Error e.message)
  in
  (* MDM managed preferences are macOS-only upstream (loader/macos.rs,
     inert on Linux); enterprise cloud bundle layers are transcribed in
     Codex_config_cloud_bundle_delivery and inserted by the caller at precedence 15. *)
  (* Required layers (loader/mod.rs load_config_toml_for_required_layer
     + load_user_config_layer): the system layer, the base user layer
     and the selected profile-v2 layer are always present in the
     stack, as an empty table when the file is missing (or, for the
     user layers, when ignore_user_config is set).  config/read
     therefore lists user + system layers with the empty-table
     version digest even for an empty CODEX_HOME. *)
  let load_required_layer source path =
    match load_file_layer source path with
    | Ok (Some layer) -> Ok layer
    | Ok None -> Ok (L.make_layer source (T.Table []))
    | Error e -> Error e
  in
  (* system *)
  let* () =
    match
      load_required_layer
        (L.System { file = options.system_config_path })
        options.system_config_path
    with
    | Ok layer ->
        add layer;
        Ok ()
    | Error e -> Error e
  in
  (* user + profile-v2 *)
  let base_user_file =
    Filename.concat options.codex_home L.config_toml_file
  in
  let* base_user_layer =
    if options.ignore_user_config then
      Ok
        (L.make_layer
           (L.User { file = base_user_file; profile = None })
           (T.Table []))
    else
      load_required_layer
        (L.User { file = base_user_file; profile = None })
        base_user_file
  in
  let* () =
    match (options.profile, base_user_layer) with
    | Some profile, layer ->
        let legacy_selected =
          T.get "profile" layer.config = Some (T.String profile)
        in
        let legacy_table =
          match T.get "profiles" layer.config with
          | Some (T.Table ps) -> List.mem_assoc profile ps
          | _ -> false
        in
        if legacy_selected || legacy_table then
          Error
            (Printf.sprintf
               "--profile `%s` cannot be used while %s contains legacy \
                `profile = \"%s\"` or `[profiles.%s]` config; move those \
                settings into %s and remove the legacy profile \
                selector/table. See \
                https://developers.openai.com/codex/config-advanced#profiles \
                for more information."
               profile base_user_file profile profile
               (resolve_profile_v2_config_path options.codex_home profile))
        else Ok ()
    | None, _ -> Ok ()
  in
  add base_user_layer;
  let* () =
    match options.profile with
    | None -> Ok ()
    | Some profile -> (
        match
          Codex_config_toml_types.validate_profile_v2_name profile
        with
        | Error e -> Error e
        | Ok _ ->
            let file =
              resolve_profile_v2_config_path options.codex_home profile
            in
            if options.ignore_user_config then begin
              add
                (L.make_layer
                   (L.User { file; profile = Some profile })
                   (T.Table []));
              Ok ()
            end
            else
              match
                load_required_layer
                  (L.User { file; profile = Some profile })
                  file
              with
              | Ok layer ->
                  add layer;
                  Ok ()
              | Error e -> Error e)
  in
  (* session flags are parsed before project discovery: upstream
     merges the CLI overrides layer into merged_so_far when choosing
     the project root and trust (loader/mod.rs), then keeps the
     session layer above project config in the final stack. *)
  let* cli_parsed =
    match Codex_config_merge.parse_overrides options.cli_overrides with
    | Ok v -> Ok v
    | Error e -> Error e
  in
  let session = cli_parsed @ options.session_overrides in
  let session_value =
    (* SessionFlags layer paths resolve against cwd (else
       codex_home), loader/mod.rs cli_overrides_layer. *)
    resolve_layer_paths
      (Option.value options.cwd ~default:options.codex_home)
      (Codex_config_merge.build_cli_overrides_layer session)
  in
  (* project: .codex/config.toml discovered in cwd and every parent
     directory up to the filesystem root (loader/project_discovery.rs
     + local.rs), root-first so nearer layers win; disabled unless
     trusted, denylist stripped when trusted.  Trust is derived
     here from the merged-so-far [projects] table (system/user/
     profile/session), mirroring project_trust_context +
     decision_for_dir: a layer dir's own saved decision wins, then
     the project root's; an explicit caller decision
     (options.project_trust) overrides derivation. *)
  let derived_project_trust = ref options.project_trust in
  let derived_project_trust_key = ref None in
  let project_startup_warnings = ref [] in
  let* () =
    match (options.cwd, options.ignore_project_config) with
    | Some cwd, false ->
        let merged_so_far =
          Codex_config_merge.merge_toml_values
            (L.effective_config !layers)
            session_value
        in
        (* merge_managed_config_for_discovery +
           credential_broker_trusted_config: legacy managed config
           wins over CLI config for project root/trust/broker
           discovery, while its final layer stays above project. *)
        let merged_so_far =
          if options.ignore_managed_requirements then merged_so_far
          else
            match read_file options.legacy_managed_config_path with
            | Ok (Some contents) -> (
                match T.parse contents with
                | Ok managed ->
                    Codex_config_merge.merge_toml_values merged_so_far
                      (resolve_layer_paths
                         (Filename.dirname
                            options.legacy_managed_config_path)
                         managed)
                | Error _ -> merged_so_far)
            | _ -> merged_so_far
        in
        let* validated_markers =
          project_root_markers_validated !layers merged_so_far
        in
        let* () = validate_projects_trust !layers merged_so_far in
        let projects_trust =
          match T.get "projects" merged_so_far with
          | Some (T.Table projects) ->
              List.filter_map
                (fun (key, value) ->
                  match T.get "trust_level" value with
                  | Some (T.String s) -> (
                      match
                        Codex_config_toml_types.trust_level_of_string s
                      with
                      | Some level -> Some (key, level)
                      | None -> None)
                  | _ -> None)
                projects
          | _ -> []
        in
        let canonical dir =
          try Unix.realpath dir with Unix.Unix_error _ -> dir
        in
        let lookup_keys dir =
          let canon = canonical dir in
          if canon = dir then [ dir ] else [ dir; canon ]
        in
        let saved_decision dir =
          lookup_keys dir
          |> List.find_map (fun key ->
                 match List.assoc_opt key projects_trust with
                 | Some level -> Some (key, level)
                 | None -> None)
        in
        let rec ancestors dir acc =
          let parent = Filename.dirname dir in
          if parent = dir then dir :: acc else ancestors parent (dir :: acc)
        in
        let dirs = ancestors cwd [] in
        (* project root: nearest ancestor carrying a root marker
           (project_root_markers from merged config, default .git),
           else cwd itself *)
        let markers = validated_markers in
        let project_root =
          dirs |> List.rev
          |> List.find_opt (fun dir ->
                 List.exists
                   (fun marker ->
                     Sys.file_exists (Filename.concat dir marker))
                   markers)
          |> Option.value ~default:cwd
        in
        (* linked-worktree checkout (git-utils trust.rs): trust
           falls back dir -> project root -> main repo root; a
           forged .git pointer yields no repo root. *)
        let checkout =
          Codex_config_shallow_pin_semantics.discover_git_checkout cwd
        in
        let repo_root =
          Option.bind checkout (fun c ->
              c.Codex_config_shallow_pin_semantics.trust_root)
        in
        let decision_for_dir dir =
          match options.project_trust with
          | Some level -> (dir, Some level)
          | None -> (
              match saved_decision dir with
              | Some (key, level) -> (key, Some level)
              | None -> (
                  match saved_decision project_root with
                  | Some (key, level) -> (key, Some level)
                  | None -> (
                      match
                        Option.bind repo_root saved_decision
                      with
                      | Some (key, level) -> (key, Some level)
                      | None ->
                          ( Option.value repo_root ~default:project_root,
                            None ))))
        in
        let user_config_file =
          Filename.concat options.codex_home L.config_toml_file
        in
        let disabled_reason (trust_key, level) =
          let gated =
            "project-local config, hooks, and exec policies"
          in
          match level with
          | Some Codex_config_toml_types.Untrusted ->
              Printf.sprintf
                "%s is marked as untrusted in the effective \
                 configuration. To load %s, update its trust setting. \
                 If that setting is managed by your organization, \
                 contact your administrator."
                trust_key gated
          | _ ->
              Printf.sprintf
                "To load %s, add %s as a trusted project in %s." gated
                trust_key user_config_file
        in
        let closest_disabled = ref None in
        (* broker state (loader/mod.rs project_trust_context +
           apply_credential_broker_requirements): initial state
           from trusted features.network_proxy.credential_broker,
           then credential-masking / network-proxy feature pins
           and managed network requirements decide. *)
        let broker_state, broker_provider_env_keys =
          let module Shallow = Codex_config_shallow_pin_semantics in
          let initial =
            Shallow.credential_broker_state_of_trusted merged_so_far
          in
          let requirement_layers =
            (match read_file options.system_requirements_path with
             | Ok (Some contents) ->
                 [
                   {
                     Req.source =
                       Req.System_requirements_toml
                         { file = options.system_requirements_path };
                     contents;
                     base_dir =
                       Some
                         (Filename.dirname
                            options.system_requirements_path);
                   };
                 ]
             | _ -> [])
            @ options.extra_requirements_layers
          in
          let managed_network_enabled, masking_pin, network_proxy_pin =
            match
              Req.compose_requirements ~hostname:options.hostname
                requirement_layers
            with
            | Ok (Some req) ->
                ( (match
                     T.get_path [ "network"; "enabled" ] req.Req.raw
                   with
                  | Some (T.Boolean b) -> Some b
                  | _ -> None),
                  List.assoc_opt "credential_masking"
                    req.Req.feature_requirements,
                  List.assoc_opt "network_proxy"
                    req.Req.feature_requirements )
            | _ -> (None, None, None)
          in
          let trusted_masking =
            match
              T.get_path [ "features"; "credential_masking" ] merged_so_far
            with
            | Some (T.Boolean b) -> Some b
            | _ -> None
          in
          let trusted_network_proxy_enabled =
            match
              T.get_path [ "features"; "network_proxy" ] merged_so_far
            with
            | Some (T.Boolean b) -> b
            | Some table ->
                T.get "enabled" table = Some (T.Boolean true)
            | None -> false
          in
          ( Shallow.apply_credential_broker_requirements ~state:initial
              ~requirements_credential_masking:masking_pin
              ~trusted_credential_masking:trusted_masking
              ~requirements_network_proxy:network_proxy_pin
              ~trusted_network_proxy_enabled ~managed_network_enabled,
            Shallow.credential_broker_provider_env_keys merged_so_far )
        in
        let project_warnings = ref [] in
        (* discover_project_layers (loader/mod.rs): only dirs
           carrying a .codex directory are project layers (the
           user codex_home itself is skipped); a missing
           config.toml still records an empty layer; a malformed
           config is an error only when trusted, otherwise an
           empty disabled layer that does not read root hooks. *)
        let rec go = function
          | [] -> Ok ()
          | dir :: rest ->
              let dot_codex = Filename.concat dir ".codex" in
              if
                (not
                   (try
                      (Unix.lstat dot_codex).Unix.st_kind = Unix.S_DIR
                    with Unix.Unix_error _ -> false))
                || canonical dot_codex = canonical options.codex_home
              then go rest
              else
                let file = Filename.concat dot_codex L.config_toml_file in
                let decision = decision_for_dir dir in
                let trusted =
                  snd decision = Some Codex_config_toml_types.Trusted
                in
                let hooks_override =
                  Codex_config_shallow_pin_semantics
                  .root_checkout_hooks_folder checkout dir
                in
                let make config load_hooks =
                  (* sanitize_project_config runs for disabled
                     layers too; the ignored-keys warning only
                     fires for enabled layers. *)
                  let config, ignored_keys =
                    Codex_config_shallow_pin_semantics
                    .sanitize_project_config_broker ~broker:broker_state
                      ~trusted_provider_env_keys:broker_provider_env_keys
                      config
                  in
                  (* Upstream sanitizes before resolve_layer_paths
                     (discover_project_layers ->
                     load_project_layers), so a denylisted key's
                     invalid value cannot block path resolution
                     for the surviving keys. *)
                  let config = resolve_layer_paths dot_codex config in
                  if trusted && ignored_keys <> [] then
                    project_warnings :=
                      Printf.sprintf
                        "Ignored unsupported project-local config keys \
                         in %s: %s. If you want these settings to apply, \
                         manually set them in your user-level config.toml."
                        file
                        (String.concat ", " ignored_keys)
                      :: !project_warnings;
                  let config_result =
                    if load_hooks then
                      Codex_config_shallow_pin_semantics
                      .merge_root_checkout_hooks ~config
                        ~hooks_folder:hooks_override ~trusted
                    else Ok config
                  in
                  match config_result with
                  | Error e -> Error e
                  | Ok config ->
                      if not trusted then
                        closest_disabled := Some decision;
                      add
                        (L.make_layer
                           ?disabled_reason:
                             (if trusted then None
                              else Some (disabled_reason decision))
                           ?hooks_config_folder_override:hooks_override
                           (L.Project { dot_codex_folder = dot_codex })
                           config);
                      go rest
                in
                (match read_file file with
                 | Error e -> Error e
                 | Ok None -> make (T.Table []) true
                 | Ok (Some contents) -> (
                     match parse_layer ~path:file contents with
                     | Ok value -> make value true
                     | Error e ->
                         if trusted then Error e
                         else make (T.Table []) false))
        in
        (* dirs are root-first; project layers run project_root..cwd *)
        let project_dirs =
          List.filter
            (fun dir ->
              dir = project_root
              || (String.length dir > String.length project_root
                 && String.sub dir 0 (String.length project_root + 1)
                    = project_root ^ "/"))
            dirs
        in
        let* () = go project_dirs in
        project_startup_warnings := List.rev !project_warnings;
        (* load_result trust: explicit cwd decision wins, else the
           closest disabled layer's decision (loader/mod.rs) *)
        (match saved_decision cwd with
         | Some (key, level) ->
             derived_project_trust := Some level;
             derived_project_trust_key := Some key
         | None -> (
             match !closest_disabled with
             | Some (key, level) ->
                 derived_project_trust := level;
                 derived_project_trust_key := Some key
             | None ->
                 derived_project_trust_key := Some project_root));
        Ok ()
    | _ -> Ok ()
  in
  let derived_project_trust = !derived_project_trust in
  let derived_project_trust_key = !derived_project_trust_key in
  if session <> [] then
    add (L.make_layer L.Session_flags session_value);
  (* Legacy managed_config.toml is also a config layer on top
     (precedence 40, loader/layer_io.rs), in addition to its
     requirements reinterpretation below. *)
  let* () =
    match
      load_file_layer
        (L.Legacy_managed_config_toml_from_file
           { file = options.legacy_managed_config_path })
        options.legacy_managed_config_path
    with
    | Ok (Some layer) ->
        add layer;
        Ok ()
    | Ok None -> Ok ()
    | Error e -> Error e
  in
  (* Requirements: system requirements.toml (lowest), caller bundle
     layers, legacy managed_config.toml reinterpretation (highest of
     the local sources; MDM is macOS-only) compose via
     compose_requirements, then constrain the effective config. *)
  (* original requirements layers, retained for the
     ignored-config warning assembly (strict_config.rs) *)
  let requirements_layers_for_warning = ref [] in
  let* requirements =
    if options.ignore_managed_requirements then Ok None
    else
      let read_opt path =
        match read_file path with
        | Ok contents -> Ok contents
        | Error e -> Error e
      in
      let* system_layer =
        match read_opt options.system_requirements_path with
        | Ok (Some contents) ->
            Ok
              [
                {
                  Req.source =
                    Req.System_requirements_toml
                      { file = options.system_requirements_path };
                  contents;
                  base_dir =
                    Some (Filename.dirname options.system_requirements_path);
                };
              ]
        | Ok None -> Ok []
        | Error e -> Error e
      in
      let* legacy_layer =
        match read_opt options.legacy_managed_config_path with
        | Ok (Some contents) -> (
            match T.parse contents with
            | Error e ->
                Error
                  (Printf.sprintf
                     "Failed to parse config requirements as TOML: %s"
                     e.message)
            | Ok legacy ->
                let value = Req.legacy_requirements_value legacy in
                Ok
                  [
                    {
                      Req.source =
                        Req.Legacy_managed_config_toml_from_file
                          { file = options.legacy_managed_config_path };
                      contents = T.to_string value;
                      base_dir =
                        Some
                          (Filename.dirname
                             options.legacy_managed_config_path);
                    };
                  ])
        | Ok None -> Ok []
        | Error e -> Error e
      in
      let layers =
        system_layer @ options.extra_requirements_layers @ legacy_layer
      in
      requirements_layers_for_warning := layers;
      (match
         Req.compose_requirements ~hostname:options.hostname layers
       with
      | Ok req -> Ok req
      | Error e -> Error (Req.composition_error_to_string e))
  in
  let requirements =
    match (requirements, options.ignore_login_requirements) with
    | Some req, true ->
        (* ignore_login_requirements clears the login allowlists *)
        let raw =
          match req.Req.raw with
          | T.Table entries ->
              T.Table
                (List.filter
                   (fun (k, _) ->
                     k <> "allowed_login_methods"
                     && k <> "allowed_chatgpt_workspaces")
                   entries)
          | other -> other
        in
        Some { req with Req.raw }
    | req, _ -> req
  in
  let layers = L.sort_layers !layers in
  let effective = L.effective_config layers in
  let* effective, constrained, requirement_warnings =
    match requirements with
    | None -> Ok (effective, None, [])
    | Some req -> (
        match Req.apply_requirements_to_config req effective with
        | Ok (effective, constrained, warnings) ->
            Ok (effective, Some constrained, warnings)
        | Error e -> Error (Req.constraint_error_to_string e))
  in
  let* () = validate_enabled_layers layers in
  (* strict-config unknown-field check, per file layer *)
  let* () =
    if not options.strict_config then Ok ()
    else
      let rec go = function
        | [] -> Ok ()
        | (layer : L.config_layer) :: rest -> (
            match layer.raw_toml with
            | None -> go rest
            | Some contents -> (
                let path =
                  Option.value (config_path_for_layer layer)
                    ~default:
                      (L.format_config_layer_source layer.name
                         L.config_toml_file)
                in
                (* strict_config.rs: typed decode errors take
                   precedence over ignored fields, per layer (a
                   packaged status_line_provider is stripped from
                   the effective config but still validated). *)
                match Codex_config_toml_types.decode layer.config with
                | Error e ->
                    Error
                      (D.format_config_error
                         {
                           D.path;
                           range =
                             D.value_range_for_key_path contents e.path;
                           message = e.message;
                         }
                         contents)
                | Ok _ -> (
                    match
                      D.unknown_field_error ~path ~contents layer.config
                    with
                    | Some e -> Error (D.format_config_error e contents)
                    | None -> go rest)))
      in
      go layers
  in
  let warnings =
    (* strict_config.rs ignored_config_warning: unknown fields
       of the merged effective config attributed per carrying
       layer, plus unknown fields of the original requirements
       layers under their own schema *)
    !project_startup_warnings
    @ (match
       Codex_config_loader_blocked_surfaces
       .ignored_config_warning_with_requirements ~layers
         ~requirements:!requirements_layers_for_warning
     with
    | Some w -> [ w ]
    | None -> [])
    @ (if
         List.exists
           (fun (layer : L.config_layer) ->
             (match layer.name with
              | L.User _ | L.Project _ -> true
              | _ -> false)
             && not (L.is_disabled layer)
             && T.get_path [ "features"; "multi_agent" ] layer.config
                <> None)
           layers
       then
         [
           "`[features].multi_agent` is deprecated. It still controls the V1 fallback.";
         ]
       else [])
    @ requirement_warnings
  in
  match Codex_config_toml_types.decode effective with
  | Error e ->
      Error
        (record_load_error
           (D.load_error_of_decode ~path:e.path ~message:e.message))
  | Ok config ->
      (* Final ConfigToml decode runs under an AbsolutePathBufGuard
         rooted at codex_home (core/src/config/mod.rs), so any
         writable_roots still relative after layer resolution
         (e.g. from a layer whose typed round trip failed and was
         rescued by a higher override) resolve against codex_home,
         never against the process cwd. *)
      let config =
        match config.sandbox_workspace_write with
        | None -> config
        | Some write ->
            {
              config with
              sandbox_workspace_write =
                Some
                  {
                    write with
                    writable_roots =
                      List.map
                        (resolve_absolute_path
                           ~base_dir:options.codex_home)
                        write.writable_roots;
                  };
            }
      in
      (
      match
        match validate_client_config config with
        | Error _ as e -> e
        | Ok () -> validate_config_load_semantics ~codex_home:options.codex_home config
      with
      | Error e -> Error (D.render_load_configuration_error e)
      | Ok () ->
          Ok
            {
              layers;
              effective;
              config;
              warnings;
              requirements;
              constrained;
              project_trust = derived_project_trust;
              project_trust_key = derived_project_trust_key;
              ignore_user_and_project_exec_policy_rules =
                options.ignore_user_and_project_exec_policy_rules;
            })


(* [load] with the structured error: exec/TUI callers render
   [exec_rendered], bootstrap callers [bootstrap_rendered]
   (which is exactly what [load] returns).  Failures without a
   recorded structured form fall back to the bootstrap text
   for both renderings. *)
let load_detailed options =
  last_load_error := None;
  match load options with
  | Ok result -> Ok result
  | Error rendered ->
      Error
        (match !last_load_error with
         | Some error -> error
         | None ->
             {
               D.bootstrap_rendered = rendered;
               D.exec_rendered = rendered;
               D.config_error = None;
               D.cause = rendered;
             })
