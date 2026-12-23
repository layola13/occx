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
}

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

let parse_layer ~path contents =
  match T.parse contents with
  | Ok v -> Ok v
  | Error e -> Error (D.render_bootstrap_toml_error ~path ~contents e)

let load_file_layer source path =
  match read_file path with
  | Error e -> Error e
  | Ok None -> Ok None
  | Ok (Some contents) -> (
      match parse_layer ~path contents with
      | Error e -> Error e
      | Ok v -> Ok (Some (L.make_layer ~raw_toml:contents source v)))

let resolve_profile_v2_config_path codex_home profile_name =
  Filename.concat codex_home (profile_name ^ config_profile_v2_suffix)

(* validate_client_config (core/src/config/mod.rs), config-file subset *)
let validate_client_config (cfg : Codex_config_toml_types.config_toml) =
  match T.get "experimental_thread_store_endpoint" cfg.raw with
  | Some _ ->
      Error
        "`experimental_thread_store_endpoint` is no longer supported; \
         remove it from config.toml"
  | None -> (
      match cfg.profile with
      | Some profile ->
          Error
            (Printf.sprintf
               "legacy `profile = \"%s\"` config is no longer supported; \
                use `--profile %s` with `%s.config.toml` instead"
               profile profile profile)
      | None -> Ok ())

let ( let* ) = Result.bind

let load options =
  let layers = ref [] in
  let add layer = layers := L.insert_layer_by_precedence !layers layer in
  (* packaged defaults *)
  let* () =
    match T.parse packaged_defaults_toml with
    | Ok v ->
        add
          (L.make_layer ~raw_toml:packaged_defaults_toml
             (L.Packaged_defaults
                {
                  file =
                    Option.value options.packaged_defaults_path
                      ~default:"defaults.toml";
                })
             v);
        Ok ()
    | Error e -> Error e.message
  in
  (* MDM managed preferences are macOS-only upstream (loader/macos.rs,
     inert on Linux); enterprise cloud bundle layers are transcribed in
     Codex_config_cloud_bundle_delivery and inserted by the caller at precedence 15. *)
  (* system *)
  let* () =
    match
      load_file_layer
        (L.System { file = options.system_config_path })
        options.system_config_path
    with
    | Ok (Some layer) ->
        add layer;
        Ok ()
    | Ok None -> Ok ()
    | Error e -> Error e
  in
  (* user + profile-v2 *)
  let base_user_file =
    Filename.concat options.codex_home L.config_toml_file
  in
  let* base_user_layer =
    if options.ignore_user_config then Ok None
    else
      load_file_layer
        (L.User { file = base_user_file; profile = None })
        base_user_file
  in
  let* () =
    match (options.profile, base_user_layer) with
    | Some profile, Some layer ->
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
    | _ -> Ok ()
  in
  (match base_user_layer with Some layer -> add layer | None -> ());
  let* () =
    match options.profile with
    | None -> Ok ()
    | Some profile -> (
        match
          Codex_config_toml_types.validate_profile_v2_name profile
        with
        | Error e -> Error e
        | Ok _ ->
            if options.ignore_user_config then Ok ()
            else
              let file =
                resolve_profile_v2_config_path options.codex_home profile
              in
              (match
                 load_file_layer
                   (L.User { file; profile = Some profile })
                   file
               with
               | Ok (Some layer) ->
                   add layer;
                   Ok ()
               | Ok None -> Ok ()
               | Error e -> Error e))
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
    Codex_config_merge.build_cli_overrides_layer session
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
  let* () =
    match (options.cwd, options.ignore_project_config) with
    | Some cwd, false ->
        let merged_so_far =
          Codex_config_merge.merge_toml_values
            (L.effective_config !layers)
            session_value
        in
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
        let markers =
          match T.get "project_root_markers" merged_so_far with
          | Some (T.Array xs) ->
              List.filter_map
                (function T.String s -> Some s | _ -> None)
                xs
          | _ -> [ ".git" ]
        in
        let project_root =
          dirs |> List.rev
          |> List.find_opt (fun dir ->
                 List.exists
                   (fun marker ->
                     Sys.file_exists (Filename.concat dir marker))
                   markers)
          |> Option.value ~default:cwd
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
                  | None -> (project_root, None)))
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
        let rec go = function
          | [] -> Ok ()
          | dir :: rest ->
              let dot_codex = Filename.concat dir ".codex" in
              let file = Filename.concat dot_codex L.config_toml_file in
              (match
                 load_file_layer
                   (L.Project { dot_codex_folder = dot_codex })
                   file
               with
              | Ok (Some layer) ->
                  let decision = decision_for_dir dir in
                  let trusted =
                    snd decision
                    = Some Codex_config_toml_types.Trusted
                  in
                  let layer =
                    if trusted then
                      {
                        layer with
                        config =
                          L.strip_project_local_denylist layer.config;
                      }
                    else begin
                      closest_disabled := Some decision;
                      {
                        layer with
                        disabled_reason = Some (disabled_reason decision);
                      }
                    end
                  in
                  add layer;
                  go rest
              | Ok None -> go rest
              | Error e -> Error e)
        in
        let* () = go dirs in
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
  (* Requirements: system requirements.toml (lowest), caller bundle
     layers, legacy managed_config.toml reinterpretation (highest of
     the local sources; MDM is macOS-only) compose via
     compose_requirements, then constrain the effective config. *)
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
                  L.format_config_layer_source layer.name L.config_toml_file
                in
                match
                  D.unknown_field_error ~path ~contents layer.config
                with
                | Some e -> Error (D.format_config_error e contents)
                | None -> go rest))
      in
      go layers
  in
  let warnings =
    let fields =
      List.concat_map
        (fun (layer : L.config_layer) ->
          if L.is_disabled layer then []
          else
            List.map
              (fun path ->
                ( L.format_config_layer_source layer.name L.config_toml_file,
                  path ))
              (D.unknown_field_paths layer.config))
        layers
    in
    (match D.ignored_config_warning fields with
    | Some w -> [ w ]
    | None -> [])
    @ requirement_warnings
  in
  match Codex_config_toml_types.decode effective with
  | Error e ->
      Error (D.render_bootstrap_decode_error ~path:e.path ~message:e.message)
  | Ok config -> (
      match validate_client_config config with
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
            })
