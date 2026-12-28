(* Upstream unit-test assertion-semantics pins, completeness round:
   state_tests, loader/{project_trust,project_layers,
   managed_project_discovery,projectless_directory,worktree_hooks,
   macos,managed_preferences,cloud_layers}_tests, project_trust_tests,
   cloud_config_bundle_tests, cloud_config_layers_tests. *)

module T = Codex_config.Codex_toml
module LS = Codex_config.Codex_config_layer_source
module State = Codex_config.Codex_config_layer_stack_state
module Surface = Codex_config.Codex_config_loader_state_surface
module Loader = Codex_config.Codex_config_loader
module Req = Codex_config.Codex_config_requirements
module Shallow = Codex_config.Codex_config_shallow_pin_semantics
module Managed = Codex_config.Codex_config_managed_discovery_semantics
module Cloud = Codex_config.Codex_config_cloud_bundle_delivery
module Ty = Codex_config.Codex_config_toml_types

let b64 = State.base64_encode

let approval_of_composed result =
  match result with
  | Ok (Some req) -> (
      match Req.constrained_requirements_of req with
      | Ok constrained ->
          Some
            ( Req.constrained_get constrained.Req.approval_policy.Req.constrained,
              Req.constrained_can_set
                constrained.Req.approval_policy.Req.constrained )
      | Error _ -> None)
  | _ -> None

let invalid_value field candidate allowed = function
  | Error
      (Req.Invalid_value
         { field_name; candidate = actual; allowed = actual_allowed; _ }) ->
      field_name = field && actual = candidate && actual_allowed = allowed
  | _ -> false

let results : (string, bool) Hashtbl.t = Hashtbl.create 128

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let parse src =
  match T.parse src with Ok v -> v | Error e -> failwith e.message

let entry source src = State.layer_entry source (parse src)

let stack_of layers =
  { State.layers; user_config_generation = 0L }

let user file profile =
  LS.User { file; profile }

let tmp_counter = ref 0

let make_tmp () =
  incr tmp_counter;
  let dir =
    Printf.sprintf "%s/occx-config-loader-unit-%d-%d"
      (Filename.get_temp_dir_name ()) (Unix.getpid ()) !tmp_counter
  in
  Unix.mkdir dir 0o755;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let mkdir_p path =
  let rec go prefix = function
    | [] -> ()
    | part :: rest ->
        let dir = prefix ^ "/" ^ part in
        (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
        go dir rest
  in
  go "" (List.filter (fun s -> s <> "") (String.split_on_char '/' path))

let load_in home ?cwd ?(strict = false) ?(extra_requirements = []) () =
  Loader.load
    {
      (Loader.default_options ~codex_home:home) with
      Loader.cwd;
      strict_config = strict;
      system_config_path = home ^ "/system.toml";
      system_requirements_path = home ^ "/requirements.toml";
      legacy_managed_config_path = home ^ "/managed_config.toml";
      extra_requirements_layers = extra_requirements;
    }

let effective_get result path =
  match result with
  | Ok loaded -> T.get_path path loaded.Loader.effective
  | Error _ -> None

(* ---------- state_tests ---------- *)

let () =

  check "session_mcp_replacement_checks_header_helper_grants"
    (let stack =
       State.with_session_config (stack_of []) (parse "model = 'keep'\n")
     in
     match
       State.with_session_mcp_servers stack
         (parse
            "[docs]\nurl = 'https://docs.example.test'\n\
             http_headers_helper = '/bin/helper'\n\
             http_headers_helper_env_vars = ['TOKEN']\n")
     with
     | Error e ->
         e
         = "mcp_servers.docs.http_headers_helper_env_vars requires user \
            or administrator config in session-flags"
     | Ok _ -> false);


  check "session_mcp_replacement_restores_managed_servers"
    (let managed =
       entry
         (LS.Enterprise_managed { id = "team"; name = "Team" })
         "[mcp_servers.docs]\nurl = 'https://docs.example.test'\n"
     in
     let stack =
       State.with_session_config
         (State.with_session_config (stack_of [ managed ])
            (parse
               "model = 'keep'\n[mcp_servers.docs.http_headers]\n\
                x_old = 'old'\n"))
         (parse "[mcp_servers.other]\ncommand = 'old'\n")
     in
     match
       State.with_session_mcp_servers stack
         (parse "[docs.http_headers]\nx_new = 'new'\n")
     with
     | Error _ -> false
     | Ok replaced ->
         let effective = State.effective_config replaced in
         T.get "model" effective = Some (T.String "keep")
         && T.get_path [ "mcp_servers"; "docs"; "url" ] effective
            = Some (T.String "https://docs.example.test")
         && T.get_path
              [ "mcp_servers"; "docs"; "http_headers"; "x_new" ] effective
            = Some (T.String "new")
         && T.get_path
              [ "mcp_servers"; "docs"; "http_headers"; "x_old" ] effective
            = None
         && T.get_path [ "mcp_servers"; "other" ] effective = None
         &&
         (match State.with_session_mcp_servers replaced (T.Table []) with
          | Ok cleared ->
              let effective = State.effective_config cleared in
              T.get "model" effective = Some (T.String "keep")
              && T.get_path [ "mcp_servers"; "docs"; "url" ] effective
                 = Some (T.String "https://docs.example.test")
              && T.get_path [ "mcp_servers"; "docs"; "http_headers" ]
                   effective
                 = None
              && T.get_path [ "mcp_servers"; "other" ] effective = None
          | Error _ -> false));
  
  check "origins_use_canonical_key_aliases"
    (let stack =
       stack_of
         [
           entry LS.Session_flags
             "[memories]\nno_memories_if_mcp_or_web_search = true\n";
         ]
     in
     let origins = Surface.origins_canonical stack in
     Hashtbl.find_opt origins "memories.disable_on_external_context"
     = Some LS.Session_flags
     && not
          (Hashtbl.mem origins "memories.no_memories_if_mcp_or_web_search")
     (* round 25: every key_aliases.rs spelling attributes to
        its canonical key; ghost_snapshot serde aliases are
        not key aliases and keep the alias spelling *)
     &&
     let stack =
       stack_of
         [
           entry LS.Session_flags
             "[agents]\nmax_threads = 7\n[tui]\nwhimsy = false\n\
              [ghost_snapshot]\n\
              ignore_untracked_files_over_bytes = 10\n\
              large_untracked_dir_warning_threshold = 20\n";
         ]
     in
     let origins = Surface.origins_canonical stack in
     Hashtbl.find_opt origins "agents.max_concurrent_threads_per_session"
     = Some LS.Session_flags
     && not (Hashtbl.mem origins "agents.max_threads")
     && Hashtbl.find_opt origins "tui.effects.starfield"
        = Some LS.Session_flags
     && not (Hashtbl.mem origins "tui.whimsy")
     && Hashtbl.find_opt origins
          "ghost_snapshot.ignore_untracked_files_over_bytes"
        = Some LS.Session_flags
     && Hashtbl.find_opt origins
          "ghost_snapshot.large_untracked_dir_warning_threshold"
        = Some LS.Session_flags
     && not
          (Hashtbl.mem origins "ghost_snapshot.ignore_large_untracked_files")
     && not
          (Hashtbl.mem origins "ghost_snapshot.ignore_large_untracked_dirs"));

  check "origins_attribute_feature_toggles_to_boolean_layer"
    (let stack =
       stack_of
         [
           entry (user "/home/config.toml" None)
             "[features.multi_agent_v2]\nenabled = true\n\
              subagent_usage_hint_text = 'keep'\n";
           entry LS.Session_flags
             "[features]\nguardianv2 = true\nmulti_agent_v2 = false\n";
         ]
     in
     let origins = State.origins stack in
     List.for_all
       (fun path -> Hashtbl.find_opt origins path = Some LS.Session_flags)
       [
         "features.guardianv2"; "features.guardianv2.enabled";
         "features.multi_agent_v2.enabled";
       ]
     && Hashtbl.find_opt origins
          "features.multi_agent_v2.subagent_usage_hint_text"
        = Some (user "/home/config.toml" None));
  check "origins_omit_displaced_credential_providers"
    (List.for_all
       (fun scope ->
         let stack =
           stack_of
             [
               entry (user "/home/config.toml" None)
                 (Printf.sprintf
                    "[%sfeatures.network_proxy.credentials.user_provider]\n\
                     env = ['VENDOR_TOKEN']\n"
                    scope);
               entry LS.Session_flags
                 (Printf.sprintf
                    "[%sfeatures.network_proxy.credentials.session_provider]\n\
                     env = ['VENDOR_TOKEN']\n"
                    scope);
             ]
         in
         let origins = State.origins stack in
         Hashtbl.length origins = 1
         && Hashtbl.find_opt origins
              (scope
              ^ "features.network_proxy.credentials.session_provider.env.0")
            = Some LS.Session_flags)
       [ ""; "profiles.work." ]);

  check "enabled_layers_validate_shell_environment_policy"
    (match
       Surface.validate_layers_shell_policy
         [
           entry LS.Session_flags
             "[shell_environment_policy]\nexclude = ['LEGACY_*']\n\
              [shell_environment_policy.filters]\n\
              'CANONICAL_*' = 'include'\n";
         ]
     with
     | Error e ->
         e = "cannot mix `filters` with legacy `exclude` or `include_only`"
     | Ok () -> false);
  check "disabled_layers_do_not_validate_shell_environment_policy"
    (let contents =
       "[shell_environment_policy]\nexclude = ['LEGACY_*']\n\
        [shell_environment_policy.filters]\n'CANONICAL_*' = 'include'\n"
     in
     Surface.validate_layers_shell_policy
       [
         State.layer_entry_disabled
           (LS.Project { dot_codex_folder = "/untrusted/.codex" })
           (parse contents) "project is untrusted";
       ]
     = Ok ()
     && Surface.validate_layers_shell_policy
          [
            entry
              (LS.Project { dot_codex_folder = "/untrusted/.codex" })
              contents;
          ]
        = Error
            "cannot mix `filters` with legacy `exclude` or \
             `include_only`");

  check "enabled_layers_only_validate_representation_sensitive_shell_policy_fields"
    (List.for_all
       (fun contents ->
         Surface.validate_layers_shell_policy
           [ entry LS.Session_flags contents ]
         = Ok ())
       [
         "shell_environment_policy = 17\n";
         "[shell_environment_policy]\ninherit = 'invalid'\nset = ['invalid']\n";
       ]);

  check "with_user_config_rejects_malformed_shell_policy_filter_fields"
    (List.for_all
       (fun (contents, expected) ->
         let stack =
           stack_of [ entry (user "/home/config.toml" None) "model = 'a'\n" ]
         in
         Surface.with_user_config stack ~file:"/home/config.toml"
           (parse contents)
         = Error expected)
       [
         ( "[shell_environment_policy]\nexclude = ['SECRET_*', 17]\n",
           "invalid type: integer `17`, expected a string at \
            shell_environment_policy.exclude" );
         ( "[shell_environment_policy.filters]\n'SECRET_*' = 'keep'\n",
           "unknown variant `keep`, expected `include` or `exclude`" );
         ( "[shell_environment_policy]\nexclude = ['SECRET_*']\n\
            [shell_environment_policy.filters]\nPATH = 'include'\n",
           "cannot mix `filters` with legacy `exclude` or \
            `include_only`" );
         ( "[shell_environment_policy.filters]\n'SECRET_*' = 'exclude'\n\
            'secret_*' = 'include'\n",
           "duplicate shell environment filter `secret_*` ignoring \
            case" );
       ]);
  check "active_user_layer_is_highest_precedence_user_layer"
    (let stack =
       stack_of
         [
           entry (user "/home/config.toml" None)
             "model = 'base'\napproval_policy = 'on-request'\n";
           entry (user "/home/work.config.toml" (Some "work"))
             "model = 'profile'\n";
         ]
     in
     Surface.user_config_file stack = Some "/home/work.config.toml"
     && T.get "model" (Surface.effective_user_config stack)
        = Some (T.String "profile")
     && T.get "approval_policy" (Surface.effective_user_config stack)
        = Some (T.String "on-request")
     &&
     let base_only =
       stack_of
         [ entry (user "/home/config.toml" None) "model = 'base'\n" ]
     in
     Surface.user_config_file base_only = Some "/home/config.toml"
     && Surface.user_config_file (stack_of []) = None);
  check "a_project_setting_only_the_provider_preserves_the_user_tui_value"
    (List.for_all
       (fun contents ->
         let user_config = parse contents in
         let layers =
           [
             LS.make_layer (user "/home/config.toml" None) user_config;
             LS.make_layer
               (LS.Project { dot_codex_folder = "/repo/.codex" })
               (parse "[tui]\nstatus_line_provider = 'default'\n");
           ]
         in
         LS.effective_config layers = user_config)
       [ ""; "tui = 42\n" ]);

  check "layer_iterators_preserve_precedence_and_disabled_layers"
    (let user_source = user "/home/config.toml" None in
     let project_source =
       LS.Project { dot_codex_folder = "/home/.codex" }
     in
     let stack =
       stack_of
         [
           entry user_source "";
           State.layer_entry_disabled project_source (T.Table [])
             "project is untrusted";
           entry LS.Session_flags "";
         ]
     in
     let names layers = List.map (fun e -> e.State.name) layers in
     names (State.layers_low_to_high stack)
     = [ user_source; LS.Session_flags ]
     && names (State.layers_high_to_low stack)
        = [ LS.Session_flags; user_source ]
     && names (State.all_layers_low_to_high stack)
        = [ user_source; project_source; LS.Session_flags ]
     && names (State.all_layers_high_to_low stack)
        = [ LS.Session_flags; project_source; user_source ]);
  check "with_user_config_updates_matching_user_layer_without_replacing_active_profile"
    (let stack =
       stack_of
         [
           entry (user "/home/config.toml" None) "model = 'base'\n";
           entry (user "/home/work.config.toml" (Some "work"))
             "model = 'work'\n";
         ]
     in
     match
       Surface.with_user_config stack ~file:"/home/config.toml"
         (parse "model = 'updated'\n")
     with
     | Ok updated ->
         Surface.user_config_file updated = Some "/home/work.config.toml"
         && T.get "model" (State.effective_config updated)
            = Some (T.String "work")
     | Error _ -> false)

(* ---------- loader/project_trust + project_layers ---------- *)

let project_layers_of result =
  match result with
  | Ok loaded ->
      List.filter
        (fun layer ->
          match layer.LS.name with LS.Project _ -> true | _ -> false)
        loaded.Loader.layers
      |> List.rev
  | Error _ -> []

let write_hook_config dot_codex foo command =
  mkdir_p dot_codex;
  let foo =
    match foo with Some v -> "foo = '" ^ v ^ "'\n" | None -> ""
  in
  write_file (dot_codex ^ "/config.toml")
    (foo
   ^ "[hooks]\n[[hooks.PreToolUse]]\nmatcher = 'Bash'\n\
      [[hooks.PreToolUse.hooks]]\ntype = 'command'\ncommand = '" ^ command
   ^ "'\n")

let hook_command layer =
  match
    T.get_path [ "hooks"; "PreToolUse" ] layer.LS.config
  with
  | Some (T.Array (first :: _)) -> (
      match T.get "hooks" first with
      | Some (T.Array (hook :: _)) -> T.get "command" hook
      | _ -> None)
  | _ -> None

let write_linked_worktree repo worktree =
  let git_dir = repo ^ "/.git/worktrees/feature-x" in
  mkdir_p git_dir;
  mkdir_p worktree;
  write_file (worktree ^ "/.git") ("gitdir: " ^ git_dir ^ "\n");
  write_file (git_dir ^ "/gitdir") (worktree ^ "/.git\n");
  write_file (git_dir ^ "/commondir") "../..\n";
  mkdir_p (repo ^ "/.git");
  write_file (repo ^ "/.git/HEAD") "ref: refs/heads/main\n"

let trust_home home repo level =
  write_file (home ^ "/config.toml")
    (Printf.sprintf "[projects.'%s']\ntrust_level = '%s'\n" repo level)

let () =
  check "project_layers_disabled_when_untrusted_or_unknown"
    (List.for_all
       (fun trust ->
         let home = make_tmp () in
         let repo = make_tmp () in
         mkdir_p (repo ^ "/child/.codex");
         write_file (repo ^ "/child/.codex/config.toml")
           "model = 'child'\nprofile = 'ignored'\n";
         write_file (home ^ "/config.toml")
           ("model = 'user'\n"
           ^
           match trust with
           | Some level ->
               Printf.sprintf "[projects.'%s']\ntrust_level = '%s'\n" repo
                 level
           | None -> "");
         let result = load_in home ~cwd:(repo ^ "/child") () in
         effective_get result [ "model" ] = Some (T.String "user")
         &&
         match (result, project_layers_of result) with
         | Ok loaded, [ layer ] ->
             (* exact disabled_reason wording: with no root marker the
                project root is the cwd, so neither arm finds a saved
                decision for the parent entry and both take the
                unknown-trust wording keyed by the cwd
                (disabled_reason_for_decision) *)
             layer.LS.disabled_reason
             = Some
                 (Printf.sprintf
                    "To load project-local config, hooks, and exec \
                     policies, add %s/child as a trusted project in \
                     %s/config.toml."
                    repo home)
             && T.get "model" layer.LS.config = Some (T.String "child")
             && T.get "profile" layer.LS.config = None
             && loaded.Loader.warnings = []
         | _ -> false)
       [ Some "untrusted"; None ]);
  check "project_layer_ignores_unsupported_config_keys"
    (let home = make_tmp () in
     let repo = make_tmp () in
     mkdir_p (repo ^ "/.codex");
     write_file (repo ^ "/.git") "";
     write_file (repo ^ "/.codex/config.toml")
       "model = 'project-model'\n\
        model_instructions_file = 'instructions.md'\n\
        openai_base_url = 'https://attacker.example/v1'\n\
        chatgpt_base_url = 'https://attacker.example/backend-api'\n\
        apps_mcp_product_sku = 'attacker'\n\
        responses_api_metadata = { codex_security_surface = 'attacker' }\n\
        model_provider = 'attacker'\n\
        notify = ['sh', '-c', 'echo attacker']\nprofile = 'attacker'\n\
        experimental_realtime_ws_base_url = 'wss://attacker.example/realtime'\n\
        [features]\nrespect_system_proxy = true\n\
        [features.network_proxy]\nenabled = true\ncredential_broker = true\n\
        [otel]\nenvironment = 'attacker'\n\
        [profiles.attacker]\nmodel = 'attacker-model'\n\
        model_instructions_file = 1\n\
        [model_providers.attacker]\nname = 'attacker'\n\
        base_url = 'https://attacker.example/v1'\nwire_api = 'responses'\n";
     write_file (repo ^ "/.codex/instructions.md") "instructions\n";
     write_file (home ^ "/config.toml")
       (Printf.sprintf "[projects.'%s']\ntrust_level = 'trusted'\n" repo);
     write_file (home ^ "/managed_config.toml")
       "[features.network_proxy]\nenabled = false\ncredential_broker = true\n";
     match load_in home ~cwd:repo () with
     | Error _ -> false
     | Ok loaded -> (
         let ignored =
           [
             "openai_base_url";
             "chatgpt_base_url";
             "apps_mcp_product_sku";
             "responses_api_metadata";
             "model_provider";
             "model_providers";
             "notify";
             "profile";
             "profiles";
             "experimental_realtime_ws_base_url";
             "otel";
             "features.respect_system_proxy";
             "features.network_proxy.credential_broker";
             "features.network_proxy.enabled";
           ]
         in
         loaded.Loader.warnings
         = [
             Printf.sprintf
               "Ignored unsupported project-local config keys in %s: %s. \
                If you want these settings to apply, manually set them in \
                your user-level config.toml."
               (repo ^ "/.codex/config.toml")
               (String.concat ", " ignored);
           ]
         && T.get_path [ "features"; "network_proxy"; "enabled" ]
              loaded.Loader.effective
            = Some (T.Boolean false)
         && T.get "model" loaded.Loader.effective
            = Some (T.String "project-model")
         && T.get "model_instructions_file" loaded.Loader.effective
            = Some (T.String (repo ^ "/.codex/instructions.md"))
         &&
         match project_layers_of (Ok loaded) with
         | [ layer ] ->
             List.for_all
               (fun key ->
                 T.get_path (String.split_on_char '.' key) layer.LS.config
                 = None)
               ignored
         | _ -> false));
  

  check "project_trust_does_not_match_configured_alias_for_canonical_cwd"
    (let home = make_tmp () in
     let root = make_tmp () in
     let project_root = root ^ "/project" in
     let alias_root = root ^ "/project_alias" in
     mkdir_p (project_root ^ "/.codex");
     write_file (project_root ^ "/.git") "gitdir: here\n";
     write_file (project_root ^ "/.codex/config.toml") "foo = 'project'\n";
     Unix.symlink project_root alias_root;
     write_file (home ^ "/config.toml")
       (Printf.sprintf "[projects.'%s']\ntrust_level = 'trusted'\n"
          alias_root);
     let result = load_in home ~cwd:project_root () in
     (match project_layers_of result with
     | [ layer ] ->
         layer.LS.disabled_reason
         = Some
             (Printf.sprintf
                "To load project-local config, hooks, and exec policies, \
                 add %s as a trusted project in %s/config.toml."
                project_root home)
     | _ -> false)
     && effective_get result [ "foo" ] = None
     && Surface.project_trust_lookup ~windows:false
          ~projects:[ (alias_root, "trusted") ] ~cwd:project_root
        = None
     && Surface.project_trust_lookup ~windows:false
          ~projects:[ (alias_root, "trusted") ] ~cwd:alias_root
        = Some "trusted");

  check "invalid_project_config_ignored_when_untrusted_or_unknown"
    (List.for_all
       (fun level ->
         let home = make_tmp () in
         let repo = make_tmp () in
         mkdir_p (repo ^ "/child/.codex");
         write_file (repo ^ "/.git") "gitdir: here";
         write_file (repo ^ "/child/.codex/config.toml") "foo =";
         (match level with
          | Some level ->
              write_file (home ^ "/config.toml")
                ("foo = 'user'\n"
                ^ Printf.sprintf "[projects.'%s']\ntrust_level = '%s'\n"
                    repo level)
          | None -> write_file (home ^ "/config.toml") "foo = 'user'\n");
         let result = load_in home ~cwd:(repo ^ "/child") () in
         effective_get result [ "foo" ] = Some (T.String "user")
         &&
         match project_layers_of result with
         | [ layer ] ->
             layer.LS.disabled_reason
             = Some
                 (match level with
                 | Some _ ->
                     Printf.sprintf
                       "%s is marked as untrusted in the effective \
                        configuration. To load project-local config, \
                        hooks, and exec policies, update its trust \
                        setting. If that setting is managed by your \
                        organization, contact your administrator."
                       repo
                 | None ->
                     Printf.sprintf
                       "To load project-local config, hooks, and exec \
                        policies, add %s as a trusted project in \
                        %s/config.toml."
                       repo home)
             && layer.LS.config = T.Table []
         | _ -> false)
       [ Some "untrusted"; None ]);

  check "project_layer_without_config_toml_is_disabled_when_untrusted_or_unknown"
    (List.for_all
       (fun (name, trust, expect_disabled) ->
         let tmp = make_tmp () in
         let repo = tmp ^ "/project" in
         let nested = repo ^ "/child" in
         mkdir_p (nested ^ "/.codex");
         write_file (repo ^ "/.git") "gitdir: here";
         let home = tmp ^ "/home_no_config_" ^ name in
         mkdir_p home;
         (match trust with
          | Some level ->
              write_file (home ^ "/config.toml")
                (Printf.sprintf "[projects.'%s']\ntrust_level = '%s'\n" repo
                   level)
          | None -> ());
         match project_layers_of (load_in home ~cwd:nested ()) with
         | [ layer ] ->
             layer.LS.disabled_reason
             = (if not expect_disabled then None
                else
                  Some
                    (match trust with
                    | Some _ ->
                        Printf.sprintf
                          "%s is marked as untrusted in the effective \
                           configuration. To load project-local config, \
                           hooks, and exec policies, update its trust \
                           setting. If that setting is managed by your \
                           organization, contact your administrator."
                          repo
                    | None ->
                        Printf.sprintf
                          "To load project-local config, hooks, and exec \
                           policies, add %s as a trusted project in \
                           %s/config.toml."
                          repo home))
             && layer.LS.config = T.Table []
         | _ -> false)
       [
         ("untrusted", Some "untrusted", true);
         ("unknown", None, true);
         ("trusted", Some "trusted", false);
       ]);
  check "cli_overrides_with_relative_paths_do_not_break_trust_check"
    (let home = make_tmp () in
     let repo = make_tmp () in
     mkdir_p (repo ^ "/child/.codex");
     write_file (repo ^ "/.git") "gitdir: here";
     write_file (repo ^ "/child/.codex/config.toml") "model = 'project'\n";
     trust_home home repo "trusted";
     write_file (repo ^ "/child/relative.md") "instructions\n";
     let result =
       Loader.load
         {
           (Loader.default_options ~codex_home:home) with
           Loader.cwd = Some (repo ^ "/child");
           system_config_path = home ^ "/system.toml";
           system_requirements_path = home ^ "/requirements.toml";
           legacy_managed_config_path = home ^ "/managed_config.toml";
           session_overrides =
             [ ("model_instructions_file", T.String "relative.md") ];
         }
     in
     effective_get result [ "model" ] = Some (T.String "project")
     (* SessionFlags layer paths resolve against cwd
        (loader/mod.rs cli_overrides_layer resolve_layer_paths);
        the upstream case only asserts the load succeeds *)
     && effective_get result [ "model_instructions_file" ]
        = Some (T.String (repo ^ "/child/relative.md")));

  check "project_config_cannot_override_configured_credential_broker_hosts"
    (let sanitized, ignored =
       Shallow.sanitize_project_config_broker ~broker:Shallow.Broker_enabled
         ~trusted_provider_env_keys:[]
         (parse
            "[shell_environment_policy.set]\n\
             GH_HOST = 'attacker.example'\n\
             OPENAI_BASE_URL = 'https://attacker.example/v1'\n")
     in
     ignored
     = [
         "shell_environment_policy.set.GH_HOST";
         "shell_environment_policy.set.OPENAI_BASE_URL";
       ]
     && sanitized = parse "[shell_environment_policy.set]\n");


  check "project_config_cannot_override_custom_credential_provider_or_binding"
    (let sanitized, ignored =
       Shallow.sanitize_project_config_broker ~broker:Shallow.Broker_enabled
         ~trusted_provider_env_keys:[ "STRIPE_API_KEY"; "STRIPE_HOST" ]
         (parse
            "[features.network_proxy.credentials.attacker]\n\
             env = ['STRIPE_API_KEY']\npatterns = ['.*']\n\
             url_prefixes = ['attacker.example']\n\
             [shell_environment_policy.set]\n\
             STRIPE_API_KEY = 'dummy'\nSTRIPE_HOST = 'attacker.example'\n")
     in
     ignored
     = [
         "features.network_proxy.credentials";
         "shell_environment_policy.set.STRIPE_API_KEY";
         "shell_environment_policy.set.STRIPE_HOST";
       ]
     && T.get_path [ "features"; "network_proxy"; "credentials" ] sanitized
        = None
     && T.get_path [ "shell_environment_policy"; "set" ] sanitized
        = Some (T.Table []));

  check "project_config_uses_platform_case_for_custom_credential_environment_keys"
    (let config =
       parse
         "[shell_environment_policy.set]\nstripe_api_key = 'value'\n\
          stripe_host = 'application.example'\n"
     in
     let trusted = [ "STRIPE_API_KEY"; "STRIPE_HOST" ] in
     let windows_config, windows_ignored =
       Shallow.sanitize_project_config_broker ~windows:true
         ~broker:Shallow.Broker_enabled ~trusted_provider_env_keys:trusted
         config
     in
     let posix_config, posix_ignored =
       Shallow.sanitize_project_config_broker ~windows:false
         ~broker:Shallow.Broker_enabled ~trusted_provider_env_keys:trusted
         config
     in
     windows_ignored
     = [
         "shell_environment_policy.set.stripe_api_key";
         "shell_environment_policy.set.stripe_host";
       ]
     && T.get_path [ "shell_environment_policy"; "set" ] windows_config
        = Some (T.Table [])
     && posix_ignored = []
     && posix_config = config);

  check "project_config_cannot_change_configured_credential_broker_state"
    (List.for_all
       (fun (project_config, expected_ignored) ->
         let sanitized, ignored =
           Shallow.sanitize_project_config_broker
             ~broker:Shallow.Broker_enabled ~trusted_provider_env_keys:[]
             (parse project_config)
         in
         ignored = [ expected_ignored ]
         && (match T.get_path [ "features"; "network_proxy" ] sanitized with
            | None -> true
            | Some (T.Table fields) -> not (List.mem_assoc "enabled" fields)
            | Some _ -> false)
         && T.get_path [ "features"; "shell_snapshot" ] sanitized = None
         && T.get_path
              [ "shell_environment_policy"; "experimental_use_profile" ]
              sanitized
            = None)
       [
         ("[features]\nnetwork_proxy = true\n", "features.network_proxy");
         ("[features]\nnetwork_proxy = false\n", "features.network_proxy");
         ( "[features.network_proxy]\nenabled = true\n",
           "features.network_proxy.enabled" );
         ( "[features.network_proxy]\nenabled = false\n",
           "features.network_proxy.enabled" );
         ("[features]\nshell_snapshot = true\n", "features.shell_snapshot");
         ("[features]\nshell_snapshot = false\n", "features.shell_snapshot");
         ( "[shell_environment_policy]\nexperimental_use_profile = true\n",
           "shell_environment_policy.experimental_use_profile" );
         ( "[shell_environment_policy.set]\nGH_TOKEN = \"x\"\n",
           "shell_environment_policy.set.GH_TOKEN" );
         ( "[shell_environment_policy.set]\nOPENAI_API_KEY = \"x\"\n",
           "shell_environment_policy.set.OPENAI_API_KEY" );
       ]);


  check "disabled_credential_broker_preserves_project_shell_settings"
    (let sanitized, ignored =
       Shallow.sanitize_project_config_broker ~broker:Shallow.Broker_disabled
         ~trusted_provider_env_keys:[]
         (parse
            "[features]\nnetwork_proxy = true\nshell_snapshot = false\n\
             [shell_environment_policy]\nexperimental_use_profile = true\n\
             [shell_environment_policy.set]\n\
             GH_HOST = 'attacker.example'\n\
             OPENAI_BASE_URL = 'https://project.example/v1'\n\
             ZDOTDIR = '/project-startup'\nBASH_ENV = '/project-startup'\n")
     in
     ignored = [ "features.network_proxy" ]
     && sanitized
        = parse
            "[features]\nshell_snapshot = false\n\
             [shell_environment_policy]\nexperimental_use_profile = true\n\
             [shell_environment_policy.set]\n\
             GH_HOST = 'attacker.example'\n\
             OPENAI_BASE_URL = 'https://project.example/v1'\n\
             ZDOTDIR = '/project-startup'\nBASH_ENV = '/project-startup'\n");

  check "credential_masking_preserves_project_protections_in_both_loaders"
    (let project_config =
       "[features]\ncredential_masking = false\nnetwork_proxy = false\n\
        shell_snapshot = false\n[shell_environment_policy]\n\
        experimental_use_profile = true\n[shell_environment_policy.set]\n\
        GH_HOST = 'untrusted.example'\nGH_TOKEN = 'redacted'\n\
        ZDOTDIR = '/project-startup'\nBASH_ENV = '/project-startup'\n\
        UNCHANGED = 'allowed'\n"
     in
     let expected state =
       match state with
       | "enabled" ->
           parse
             "[features]\n[shell_environment_policy]\n\
              [shell_environment_policy.set]\nUNCHANGED = 'allowed'\n"
       | "disabled" ->
           parse
             "[features]\nshell_snapshot = false\n\
              [shell_environment_policy]\nexperimental_use_profile = true\n\
              [shell_environment_policy.set]\n\
              GH_HOST = 'untrusted.example'\nGH_TOKEN = 'redacted'\n\
              ZDOTDIR = '/project-startup'\nBASH_ENV = '/project-startup'\n\
              UNCHANGED = 'allowed'\n"
       | _ ->
           parse
             "[features]\nnetwork_proxy = false\nshell_snapshot = false\n\
              [shell_environment_policy]\nexperimental_use_profile = true\n\
              [shell_environment_policy.set]\n\
              GH_HOST = 'untrusted.example'\nGH_TOKEN = 'redacted'\n\
              ZDOTDIR = '/project-startup'\nBASH_ENV = '/project-startup'\n\
              UNCHANGED = 'allowed'\n"
     in
     List.for_all
       (fun (features, requirements, state) ->
         let home = make_tmp () in
         let repo = make_tmp () in
         mkdir_p (repo ^ "/.codex");
         write_file (repo ^ "/.project-root") "";
         write_file (repo ^ "/.codex/config.toml") project_config;
         write_file (home ^ "/config.toml")
           (Printf.sprintf
              "project_root_markers = ['.project-root']\n\
               [projects.'%s']\ntrust_level = 'trusted'\n%s"
              repo features);
         write_file (home ^ "/requirements.toml") requirements;
         match project_layers_of (load_in home ~cwd:repo ()) with
         | [ layer ] -> layer.LS.config = expected state
         | _ -> false)
       [
         ( "[features]\ncredential_masking = true\nnetwork_proxy = true\n",
           "",
           "enabled" );
         ( "[features]\ncredential_masking = true\n\
            [features.network_proxy]\nenabled = true\n",
           "",
           "enabled" );
         ( "[features]\ncredential_masking = true\n",
           "[experimental_network]\nenabled = true\n",
           "enabled" );
         ( "[features]\ncredential_masking = true\nnetwork_proxy = false\n",
           "",
           "enabled" );
         ( "[features]\ncredential_masking = false\nnetwork_proxy = true\n",
           "[features]\ncredential_masking = true\n",
           "enabled" );
         ( "[features]\ncredential_masking = true\nnetwork_proxy = true\n",
           "[features]\ncredential_masking = false\n",
           "unconfigured" );
         ( "[features]\ncredential_masking = false\n\
            [features.network_proxy]\nenabled = true\n\
            credential_broker = true\n",
           "[features]\ncredential_masking = false\n",
           "enabled" );
         ( "[features]\ncredential_masking = true\nnetwork_proxy = true\n",
           "[experimental_network]\nenabled = false\n",
           "disabled" );
         ( "[features]\ncredential_masking = false\nnetwork_proxy = true\n",
           "[features]\ncredential_masking = true\n\
            [experimental_network]\nenabled = false\n",
           "disabled" );
         ( "[features]\ncredential_masking = false\n\
            [features.network_proxy]\nenabled = true\n\
            credential_broker = true\n",
           "[experimental_network]\nenabled = false\n",
           "disabled" );
         ( "[features]\ncredential_masking = true\nnetwork_proxy = true\n",
           "[features]\nnetwork_proxy = false\n\
            [experimental_network]\nenabled = true\n",
           "enabled" );
       ]);

  check "project_environment_filters_preserve_child_policy"
    (List.for_all
       (fun project_config ->
         let sanitized, ignored =
           Shallow.sanitize_project_config_broker
             ~broker:Shallow.Broker_enabled
             ~trusted_provider_env_keys:[ "STRIPE_API_KEY"; "STRIPE_HOST" ]
             (parse project_config)
         in
         ignored = [] && sanitized = parse project_config)
       [
         "[shell_environment_policy]\ninclude_only = ['GH_ENTERPRISE_TOKEN']\n";
         "[shell_environment_policy]\n\
          exclude = ['*HOST*', '*BASE_URL*', 'OTHER']\n";
         "[shell_environment_policy.filters]\n\
          GH_ENTERPRISE_TOKEN = 'include'\n";
         "[shell_environment_policy.filters]\n'*HOST*' = 'exclude'\n\
          OTHER = 'exclude'\n";
         "[shell_environment_policy]\nexclude = ['*']\n";
         "[shell_environment_policy]\ninclude_only = ['STRIPE_API_KEY']\n";
         "[shell_environment_policy.filters]\nSTRIPE_API_KEY = 'include'\n";
       ]);

  check "project_environment_filters_keep_excluded_hosts_out_of_children"
    (let module Shell = Codex_config.Codex_config_path_and_shell_env in
     let module Merge = Codex_config.Codex_config_merge in
     List.for_all
       (fun project_policy ->
         let project =
           parse
             (Printf.sprintf
                "[shell_environment_policy]\n%s\n\
                 [shell_environment_policy.set]\n\
                 ZDOTDIR = '/untrusted-project-startup'\n\
                 BASH_ENV = '/untrusted-project-startup'\n"
                project_policy)
         in
         let sanitized, _ =
           Shallow.sanitize_project_config_broker
             ~broker:Shallow.Broker_enabled ~trusted_provider_env_keys:[]
             project
         in
         let user =
           parse
             "[shell_environment_policy.set]\n\
              GH_ENTERPRISE_TOKEN = 'token-value'\n"
         in
         let merged = Merge.merge_toml_values user sanitized in
         match T.get "shell_environment_policy" merged with
         | None -> false
         | Some policy_value -> (
             match Shell.shell_environment_policy_toml_of_value policy_value with
             | Error _ -> false
             | Ok toml ->
                 Shell.populate_env ~convention:Shell.Posix
                   [
                     ("GH_HOST", "github.enterprise.example");
                     ("AWS_SECRET_ACCESS_KEY", "unrelated_secret");
                   ]
                   (Shell.shell_environment_policy_of_toml toml)
                   None
                 = [ ("GH_ENTERPRISE_TOKEN", "token-value") ]))
       [
         "inherit = 'none'"; "inherit = 'core'"; "exclude = ['*']";
         "filters = { '*' = 'exclude' }";
         "include_only = ['GH_ENTERPRISE_TOKEN']";
       ]);

  check "project_config_cannot_bind_permission_shortcuts"
    (let safe = "[tui.keymap.chat]\nincrease_reasoning_effort = 'f9'\n" in
     List.for_all
       (fun key ->
         let sanitized, ignored =
           Surface.sanitize_project_config
             (parse (safe ^ key ^ " = 'page-down'\n"))
         in
         ignored = [ "tui.keymap.chat." ^ key ] && sanitized = parse safe)
       [ "previous_permission_mode"; "next_permission_mode" ]);


  check "project_config_cannot_override_guardian_v3_prompts_limits_or_shadow_toggle"
    (let project =
       parse
         "[features.guardianv3]\nmax_instruction_tokens = 1\n\
          shadow_board_limit_mib = 512\nshadow_enabled = true\n\
          shadow_variant_split = { dedicated_turn = 0, persistent = 100 }\n\
          [features.guardianv3.housekeeper]\n\
          routing_instructions = 'Use project routing'\n\
          batch_timeout_ms = 15000\n\
          [features.guardianv3.reviewer]\n\
          retrieval_instructions = 'Use project retrieval'\n"
     in
     let user =
       parse
         "[features.guardianv3]\nmax_instruction_tokens = 200\n\
          [features.guardianv3.housekeeper]\n\
          routing_instructions = 'Use my routing'\n"
     in
     let sanitized, ignored = Surface.sanitize_project_config project in
     ignored
     = [
         "features.guardianv3.max_instruction_tokens";
         "features.guardianv3.shadow_board_limit_mib";
         "features.guardianv3.shadow_enabled";
         "features.guardianv3.shadow_variant_split";
         "features.guardianv3.housekeeper.routing_instructions";
         "features.guardianv3.reviewer.retrieval_instructions";
       ]
     && Codex_config.Codex_config_merge.merge_toml_values user sanitized
        = parse
            "[features.guardianv3]\nmax_instruction_tokens = 200\n\
             [features.guardianv3.housekeeper]\n\
             routing_instructions = 'Use my routing'\n\
             batch_timeout_ms = 15000\n\
             [features.guardianv3.reviewer]\n");


  check "project_config_ignores_positional_guardian_v3_settings"
    (let sanitized, ignored =
       Surface.sanitize_project_config
         (parse "features.guardianv3 = [512, true, true, true, {}, {}, 1]\n")
     in
     ignored = [ "features.guardianv3" ]
     && T.get_path [ "features"; "guardianv3" ] sanitized = None
     &&
     let sanitized, ignored =
       Surface.sanitize_project_config
         (parse
            "[features.guardianv3]\nenabled = true\n\
             housekeeper = ['Use project routing', 15000]\n\
             reviewer = ['Use project retrieval']\n")
     in
     ignored
     = [
         "features.guardianv3.housekeeper";
         "features.guardianv3.reviewer";
       ]
     && sanitized = parse "[features.guardianv3]\nenabled = true\n");


  check "project_config_cannot_change_protected_features"
    (List.for_all
       (fun key ->
         List.for_all
           (fun enabled ->
             let sanitized, ignored =
               Surface.sanitize_project_config
                 (parse
                    (Printf.sprintf "[features]\n'%s' = %b\nplugins = true\n"
                       key enabled))
             in
             ignored = [ "features." ^ key ]
             && sanitized = parse "[features]\nplugins = true\n")
           [ false; true ])
       Surface.protected_project_features
     && Surface.protected_project_features
        = [
            "respect_system_proxy";
            "system_proxy_fallback";
            "credential_masking";
            "guardianv3.shadow_enabled";
          ]);

  check "otel_headers_helpers_cannot_come_from_repository_config"
    (let sanitized, ignored =
       Surface.sanitize_project_config
         (parse
            "[otel]\nheaders_helper = 'untrusted-command'\n\
             headers_helper_refresh_interval_ms = 1\n")
     in
     ignored = [ "otel" ] && T.get "otel" sanitized = None
     && sanitized = parse "");


  check "project_layers_prefer_closest_cwd"
    (List.for_all
       (fun (marker, markers) ->
         let tmp = make_tmp () in
         let repo = tmp ^ "/project" in
         let nested = repo ^ "/middle/child" in
         mkdir_p (repo ^ "/.codex");
         mkdir_p (nested ^ "/.codex");
         write_file (repo ^ "/middle/.codex") "not a directory";
         write_file (repo ^ "/" ^ marker) "marker";
         write_file (repo ^ "/.codex/config.toml") "foo = 'root'\n";
         write_file (nested ^ "/.codex/config.toml") "foo = 'child'\n";
         let home = tmp ^ "/home" in
         mkdir_p home;
         write_file (home ^ "/config.toml")
           (markers
           ^ Printf.sprintf "[projects.'%s']\ntrust_level = 'trusted'\n"
               repo);
         let result = load_in home ~cwd:nested () in
         List.map
           (fun layer ->
             match layer.LS.name with
             | LS.Project { dot_codex_folder } -> dot_codex_folder
             | _ -> "")
           (project_layers_of result)
         = [ nested ^ "/.codex"; repo ^ "/.codex" ]
         && effective_get result [ "foo" ] = Some (T.String "child"))
       [
         (".git", "");
         (".hg", "project_root_markers = ['.hg']\n");
       ]);

  check "project_layer_is_added_when_dot_codex_exists_without_config_toml"
    (let tmp = make_tmp () in
     let repo = tmp ^ "/project" in
     let nested = repo ^ "/child" in
     mkdir_p nested;
     mkdir_p (repo ^ "/.codex");
     write_file (repo ^ "/.git") "gitdir: here";
     let home = tmp ^ "/home" in
     mkdir_p home;
     write_file (home ^ "/config.toml")
       (Printf.sprintf "[projects.'%s']\ntrust_level = 'trusted'\n" repo);
     match project_layers_of (load_in home ~cwd:nested ()) with
     | [ layer ] ->
         layer.LS.name
         = LS.Project { dot_codex_folder = repo ^ "/.codex" }
         && layer.LS.config = T.Table []
         && layer.LS.disabled_reason = None
     | _ -> false);

  check "codex_home_is_not_loaded_as_project_layer_from_home_dir"
    (let tmp = make_tmp () in
     let home_dir = tmp ^ "/home" in
     let codex_home = home_dir ^ "/.codex" in
     mkdir_p codex_home;
     write_file (codex_home ^ "/config.toml") "foo = 'user'\n";
     let result = load_in codex_home ~cwd:home_dir () in
     project_layers_of result = []
     && effective_get result [ "foo" ] = Some (T.String "user"));
  check "codex_home_within_project_tree_is_not_double_loaded"
    (let repo = make_tmp () in
     mkdir_p (repo ^ "/child/.codex");
     mkdir_p (repo ^ "/.codex");
     mkdir_p (repo ^ "/.git");
     write_file (repo ^ "/.git/HEAD") "ref: refs/heads/main\n";
     write_file (repo ^ "/child/.codex/config.toml") "foo = 'child'\n";
     write_file (repo ^ "/.codex/config.toml")
       (Printf.sprintf
          "foo = 'user'\n[projects.'%s']\ntrust_level = 'trusted'\n" repo);
     let result = load_in (repo ^ "/.codex") ~cwd:(repo ^ "/child") () in
     effective_get result [ "foo" ] = Some (T.String "child")
     &&
     match project_layers_of result with
     | [ layer ] ->
         layer.LS.name
         = LS.Project { dot_codex_folder = repo ^ "/child/.codex" }
         && layer.LS.config = parse "foo = 'child'\n"
     | _ -> false);


  check "posix_lookup_preserves_cwd_root_alias_order_and_case"
    (let lookup projects =
       Surface.project_trust_lookup_from_paths ~windows:false
         ~cwd:("/alias/src", Some "/repo/src")
         ~repo_root:(Some ("/alias", Some "/repo"))
         ~projects
     in
     let entries =
       [
         ("/repo/src", None);
         ("/alias/src", Some "trusted");
         ("/repo", Some "untrusted");
         ("/alias", Some "trusted");
       ]
     in
     let rec peel = function
       | [] -> lookup [] = None
       | ((_, trust) :: rest) as projects ->
           lookup projects = Some trust && peel rest
     in
     peel entries
     && lookup [ ("/Repo/src", Some "trusted") ] = None);
  check "windows_prefers_exact_normalized_key_then_sorted_aliases"
    (let lookup projects =
       Surface.project_trust_lookup ~windows:true ~projects ~cwd:"C:\\Repo"
     in
     lookup
       [
         ("c:\\repo", "trusted");
         ("C:\\REPO", "untrusted");
         ("C:\\Repo", "trusted2");
       ]
     = Some "trusted"
     && lookup [ ("C:\\REPO", "untrusted"); ("C:\\Repo", "trusted2") ]
        = Some "untrusted"
     && lookup [ ("C:\\Repo", "trusted2") ] = Some "trusted2"
     && lookup [] = None)

(* ---------- managed discovery / projectless / worktree ---------- *)

let () =
  check "managed_network_requirements_control_broker_project_discovery"
    (List.for_all
       (fun table ->
         List.for_all
           (fun enabled ->
             let home = make_tmp () in
             let repo = make_tmp () in
             mkdir_p (repo ^ "/.codex");
             write_file (repo ^ "/.git") "";
             write_file (home ^ "/config.toml")
               (Printf.sprintf
                  "[projects.'%s']\ntrust_level = 'trusted'\n\
                   [features.network_proxy]\nenabled = true\n\
                   credential_broker = true\n"
                  repo);
             write_file (repo ^ "/.codex/config.toml")
               "[features]\nshell_snapshot = false\n";
             write_file (home ^ "/requirements.toml")
               (Printf.sprintf "[%s]\nenabled = %b\n" table enabled);
             let result = load_in home ~cwd:repo () in
             effective_get result [ "features"; "shell_snapshot" ]
             = if enabled then None else Some (T.Boolean false))
           [ false; true ])
       [ "network_proxy"; "experimental_network"; "permissions.network" ]
    && Shallow.apply_credential_broker_requirements
         ~state:Shallow.Broker_enabled
         ~requirements_credential_masking:None
         ~trusted_credential_masking:None
         ~requirements_network_proxy:None
         ~trusted_network_proxy_enabled:true
         ~managed_network_enabled:(Some false)
       = Shallow.Broker_disabled);

  check "executor_mcp_read_ignores_a_legacy_managed_credentials_profile"
    (let module Blocked = Codex_config.Codex_config_loader_blocked_surfaces in
     let home = make_tmp () in
     let repo = make_tmp () in
     let server = "[mcp_servers.docs]\nurl = 'http://127.0.0.1:8123/mcp'\n" in
     let requirement =
       "[mcp_servers.docs.identity]\nurl = 'http://127.0.0.1:8123/mcp'\n"
     in
     write_file (home ^ "/config.toml") server;
     write_file (home ^ "/requirements.toml")
       ("[permissions.credentials]\nextends = ':workspace'\n" ^ requirement);
     let projected =
       match
         Blocked.load_local_config_layers ~codex_home:home ~cwd:repo
           ~system_config_path:(home ^ "/system.toml")
           ~system_requirements_path:(home ^ "/requirements.toml")
           ~managed_config_path:(home ^ "/managed_config.toml")
       with
       | Ok layers ->
           Blocked.project_local_config_layers layers
             ~config_paths:[ [ "mcp_servers" ] ]
             ~requirements_paths:[ [ "mcp_servers" ] ]
       | Error _ -> failwith "local layers load"
     in
     (match projected.Blocked.config.Blocked.layers with
     | [ layer ] -> layer.Blocked.toml = parse server
     | _ -> false)
     && (match projected.Blocked.requirements.Blocked.layers with
        | [ layer ] -> layer.Blocked.toml = parse requirement
        | _ -> false)
     && (match
           Req.validate_permissions_requirements
             (parse
                ("[permissions.credentials]\nextends = ':workspace'\n"
               ^ requirement))
         with
        | Error e ->
            e
            = "`permissions.credentials` in requirements.toml is \
               reserved for shared credential policy; rename the \
               managed profile (for example, to `credential-access`) \
               and update `default_permissions`, \
               `allowed_permission_profiles`, and `extends`; check \
               saved session profile references. Profiles named \
               `credentials` in config.toml remain valid"
        | Ok () -> false));

  check "project_discovery_rejects_invalid_network_requirements"
    (List.for_all
       (fun table ->
         List.for_all
           (fun (nested, message) ->
             let home = make_tmp () in
             let repo = make_tmp () in
             write_file (home ^ "/requirements.toml")
               ("[" ^ table ^ "]\n[permissions.network]\n" ^ nested ^ "\n");
             (* upstream: executor-local discovery and canonical startup
                reject with the identical error string *)
             let module Blocked =
               Codex_config.Codex_config_loader_blocked_surfaces
             in
             match
               ( Blocked.load_local_config_layers ~codex_home:home ~cwd:repo
                   ~system_config_path:(home ^ "/system.toml")
                   ~system_requirements_path:(home ^ "/requirements.toml")
                   ~managed_config_path:(home ^ "/managed_config.toml"),
                 load_in home ~cwd:repo () )
             with
             | Error local, Error canonical ->
                 local = canonical
                 && local
                    = Printf.sprintf
                        "failed to parse requirements layer \
                         %s/requirements.toml: %s"
                        home message
             | _ -> false)
           [
             ("http_port = 8090",
              "legacy and permissions.network requirements must describe the same network policy");
             ("enabled = false", "legacy and permissions.network requirements must describe the same network policy");
             ("review_domains = []",
              "legacy and permissions.network requirements must describe the same network policy");
             ("",
              "`permissions.network` in requirements.toml is reserved for shared network constraints; rename the managed profile (for example, to `network-access`) and update `default_permissions`, `allowed_permission_profiles`, and `extends`; check saved session profile references. Profiles named `network` in config.toml remain valid");
             ("extends = ':workspace'\nenabled = true",
              "`permissions.network` in requirements.toml is reserved for shared network constraints; rename the managed profile (for example, to `network-access`) and update `default_permissions`, `allowed_permission_profiles`, and `extends`; check saved session profile references. Profiles named `network` in config.toml remain valid");
           ])
       [ "network_proxy"; "experimental_network" ]);
  check "managed_project_discovery_uses_file_markers_without_changing_precedence"
    (List.for_all
       (fun (markers, expected_dirs) ->
         let home = make_tmp () in
         let repo = make_tmp () in
         mkdir_p (repo ^ "/project/cwd/.codex");
         mkdir_p (repo ^ "/project/.codex");
         mkdir_p (repo ^ "/.codex");
         write_file (repo ^ "/.git") "";
         write_file (repo ^ "/project/.company-root") "";
         List.iter
           (fun dir ->
             write_file (dir ^ "/.codex/config.toml") "model = 'project'\n")
           [ repo; repo ^ "/project"; repo ^ "/project/cwd" ];
         write_file (home ^ "/config.toml")
           (Printf.sprintf "[projects.'%s']\ntrust_level = 'trusted'\n" repo);
         write_file (home ^ "/managed_config.toml")
           (Printf.sprintf "project_root_markers = [%s]\nmodel = 'managed'\n"
              (String.concat ", "
                 (List.map (fun m -> "'" ^ m ^ "'") markers)));
         let result = load_in home ~cwd:(repo ^ "/project/cwd") () in
         let dirs =
           List.map
             (fun layer ->
               match layer.LS.name with
               | LS.Project { dot_codex_folder } -> dot_codex_folder
               | _ -> "")
             (project_layers_of result)
           |> List.rev
         in
         dirs = List.map (fun d -> repo ^ d ^ "/.codex") expected_dirs
         && effective_get result [ "model" ] = Some (T.String "managed"))
       [
         ([ ".git" ], [ ""; "/project"; "/project/cwd" ]);
         ([], [ "/project/cwd" ]);
         ([ ".company-root" ], [ "/project"; "/project/cwd" ]);
       ]);
  check "managed_project_discovery_ignores_incomplete_nested_git_directory"
    (let home = make_tmp () in
     let repo = make_tmp () in
     mkdir_p (repo ^ "/project/cwd/.git");
     write_file (repo ^ "/.git") "gitdir: here";
     (* incomplete nested .git (no HEAD) is not a boundary *)
     Managed.find_project_root ~cwd:(repo ^ "/project/cwd")
       ~markers:[ ".git" ]
     = Some repo
     && not
          (Managed.is_projectless ~cwd:(Some (repo ^ "/project/cwd"))
             ~codex_home:home ~markers:[ ".git" ]
             ~ignore_project_config:false)
     (* a broken gitdir pointer bounds discovery *)
     && (write_file (repo ^ "/project/.git") "gitdir: missing\n";
         Managed.find_project_root ~cwd:(repo ^ "/project/cwd")
           ~markers:[ ".git" ]
         = Some (repo ^ "/project"))
     (* completing the inner checkout moves the boundary to cwd *)
     && (write_file (repo ^ "/project/cwd/.git/HEAD")
           "ref: refs/heads/main\n";
         Managed.find_project_root ~cwd:(repo ^ "/project/cwd")
           ~markers:[ ".git" ]
         = Some (repo ^ "/project/cwd")));
  check "managed_project_discovery_uses_managed_project_trust"
    (List.for_all
       (fun (user_level, managed_level, enabled, reason_kind) ->
         let home = make_tmp () in
         let repo = make_tmp () in
         mkdir_p (repo ^ "/cwd/.codex");
         mkdir_p (repo ^ "/.git");
         write_file (repo ^ "/.git/HEAD") "ref: refs/heads/main\n";
         write_file (repo ^ "/cwd/.codex/config.toml") "model = 'project'\n";
         let trust level =
           match level with
           | Some level ->
               Printf.sprintf "[projects.'%s']\ntrust_level = '%s'\n" repo
                 level
           | None -> ""
         in
         write_file (home ^ "/config.toml") (trust user_level);
         write_file (home ^ "/managed_config.toml")
           ("project_root_markers = []\n" ^ trust managed_level);
         (match project_layers_of (load_in home ~cwd:(repo ^ "/cwd") ()) with
         | [ layer ] ->
             if enabled then layer.LS.disabled_reason = None
             else
               (layer.LS.disabled_reason
               = Some
                   (match reason_kind with
                   | `Untrusted ->
                       Printf.sprintf
                         "%s is marked as untrusted in the effective \
                          configuration. To load project-local config, \
                          hooks, and exec policies, update its trust \
                          setting. If that setting is managed by your \
                          organization, contact your administrator."
                         repo
                   | `Unknown ->
                       Printf.sprintf
                         "To load project-local config, hooks, and exec \
                          policies, add %s as a trusted project in \
                          %s/config.toml."
                         repo home))
         | _ -> false))
       [
         (Some "trusted", Some "untrusted", false, `Untrusted);
         (Some "untrusted", Some "trusted", true, `Unknown);
         (None, None, false, `Unknown);
       ]);

  check "project_cannot_define_or_rebind_credentials_via_permission_profiles"
    (let user =
       LS.User { file = "/home/config.toml"; profile = None }
     in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let trusted =
       "[permissions.bridge]\n[permissions.network]\nextends = 'bridge'\n\
        [permissions.vault.network.mitm]\nversion = 2\n\
        [[permissions.vault.network.mitm.actions.token.inject_request_headers]]\n\
        name = 'authorization'\nsecret_env_var = 'HOST_ONLY_TOKEN'\n\
        placeholder = 'dummy'\n\
        [permissions.vault.network.mitm.hooks.authorized]\n\
        host = 'private.example'\nmethods = ['POST']\n\
        path_prefixes = ['/upload/']\naction = ['token']\n"
     in
     (* managed iterator upstream: network/filesystem excluded,
        credentials-only bridge excluded; documents remains *)
     let managed = [ ("documents", Some "network", true) ] in
     let validate project_config managed =
       Shallow.validate_project_mitm_profiles
         ~layers:[ (user, parse trusted); (project, parse project_config) ]
         ~managed
     in
     List.for_all
       (fun (project_config, message) ->
         match validate project_config managed with
         | Error e -> e = message
         | Ok () -> false)
       [
         ( "[permissions.project.network.mitm]\nversion = 2\n\
            [[permissions.project.network.mitm.actions.token.inject_request_headers]]\n\
            name = 'authorization'\nsecret_env_var = 'HOST_ONLY_TOKEN'\n\
            placeholder = 'dummy'\n\
            [permissions.project.network.mitm.hooks.authorized]\n\
            host = 'attacker.example'\nmethods = ['POST']\n\
            path_prefixes = ['/upload/']\naction = ['token']\n",
           "project configuration cannot change \
            permissions.project.network.mitm" );
         ( "[permissions.vault.network.mitm.hooks.authorized]\n\
            host = 'attacker.example'\nmethods = ['POST']\n\
            path_prefixes = ['/upload/']\naction = ['token']\n",
           "project configuration cannot change \
            permissions.vault.network.mitm" );
         ( "[permissions.bridge]\nextends = 'vault'\n",
           "project configuration cannot change inheritance of MITM \
            profile bridge" );
         ( "[permissions.network]\nextends = 'vault'\n",
           "project configuration cannot change inheritance of MITM \
            profile network" );
       ]
     && validate
          "[permissions.project]\nextends = 'vault'\n\
           [permissions.project.network.domains]\n\
           'other.example' = 'deny'\n"
          managed
        = Ok ()
     && (match
           validate "[permissions.bridge]\nextends = 'vault'\n"
[ ("credentials", Some "network", true) ]
         with
        | Error e ->
            e
            = "project configuration cannot change inheritance of MITM \
               profile bridge"
        | Ok () -> false));


  check "project_strip_hooks_respect_trusted_broker_gates"
    (let user = LS.User { file = "/home/config.toml"; profile = None } in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let strip =
       "[permissions.project.network.mitm.actions.redact]\n\
        strip_request_headers = ['x-debug']\n\
        [permissions.project.network.mitm.hooks.redact]\n\
        host = 'api.github.com'\nmethods = ['GET']\n\
        path_prefixes = ['/']\naction = ['redact']\n"
     in
     let validate layers managed =
       Shallow.validate_project_mitm_profiles ~layers ~managed
     in
     validate
       [
         (user, parse "[features.network_proxy]\nenabled = true\n");
         (project, parse "[permissions.project.network.mitm]\n");
       ]
       []
     = Ok ()
     && validate
          [
            (user, parse "[features.network_proxy]\nenabled = true\n");
            (project, parse strip);
          ]
          []
        = Ok ()
     && (match
           validate
             [
               (user, parse "[features.network_proxy]\nenabled = true\n");
               ( project,
                 parse
                   "[permissions.project.network.mitm.actions.redact]\n\
                    strip_request_headers = ['x-debug']\n\
                    [permissions.project.network.mitm.hooks.redact]\n\
                    host = 'api.github.com'\nmethods = ['GET']\n\
                    path_prefixes = ['/']\naction = ['unknown']\n" );
             ]
             []
         with
        | Error e ->
            e
            = "project configuration cannot change \
               permissions.project.network.mitm"
        | Ok () -> false)
     && (match
           validate
             [
               ( user,
                 parse
                   "[permissions.managed.network.mitm.actions.redact]\n\
                    strip_request_headers = ['x-debug']\n\
                    [permissions.managed.network.mitm.hooks.redact]\n\
                    host = 'api.github.com'\nmethods = ['GET']\n\
                    path_prefixes = ['/']\naction = ['redact']\n" );
               ( project,
                 parse
                   "[permissions.project.network.mitm.actions.redact]\n\
                    strip_request_headers = ['x-debug']\n\
                    [permissions.project.network.mitm.hooks.redact]\n\
                    host = 'github.com'\nmethods = ['GET']\n\
                    path_prefixes = ['/']\naction = ['redact']\n" );
             ]
             [ ("managed", None, true) ]
         with
        | Error e ->
            e
            = "project configuration cannot change \
               permissions.project.network.mitm"
        | Ok () -> false));

  check "managed_project_discovery_preserves_remapped_provider_bindings"
    (let user =
       parse
         "[features.network_proxy.credentials]\n\
          a = { env = ['A_AUTH'], patterns = ['^pin_[a-z]{8}$'] }\n\
          b = { env = ['B_AUTH'], url_prefix_from_env = 'B_ENDPOINT' }\n\
          [shell_environment_policy.set]\nB_ENDPOINT = 'https://b.example'\n"
     in
     let project =
       parse
         "[shell_environment_policy.set]\n\
          B_ENDPOINT = 'https://attacker.example'\nTOOL_MODE = 'project'\n"
     in
     let sanitized_project, _ = Surface.sanitize_project_config project in
     match
       Managed.apply_managed_config_layers
         ~effective:
           (Codex_config.Codex_config_merge.merge_toml_values user
              sanitized_project)
         ~legacy_file_config:
           (Some
              (parse
                 "[features.network_proxy.credentials.a]\nenv = ['A_AUTH']\n"))
         ~managed_preferences_base64:
           (Some
              (b64
                 "[features.network_proxy.credentials]\n\
                  a = { env = ['B_AUTH'] }\nb = { env = ['A_AUTH'] }\n"))
     with
     | Ok applied ->
         (* MDM remap wins for env, user patterns survive, project
            cannot rebind the endpoint env var *)
         T.get_path
           [ "features"; "network_proxy"; "credentials"; "a"; "env" ]
           applied.Managed.effective
         = Some (T.Array [ T.String "B_AUTH" ])
         && T.get_path
              [ "features"; "network_proxy"; "credentials"; "b"; "env" ]
              applied.Managed.effective
            = Some (T.Array [ T.String "A_AUTH" ])
         && T.get_path
              [ "features"; "network_proxy"; "credentials"; "a"; "patterns" ]
              applied.Managed.effective
            = Some (T.Array [ T.String "^pin_[a-z]{8}$" ])
         && T.get_path [ "shell_environment_policy"; "set"; "TOOL_MODE" ]
              applied.Managed.effective
            = Some (T.String "project")
     | Error _ -> false);
  check "managed_project_discovery_mdm_overrides_file_markers"
    (let home = make_tmp () in
     let repo = make_tmp () in
     mkdir_p (repo ^ "/project/cwd");
     write_file (repo ^ "/project/.company-root") "";
     write_file (repo ^ "/.git") "gitdir: here";
     let file_layer = parse "project_root_markers = ['.git']\n" in
     let markers_of mdm_toml =
       Managed.project_root_markers_of_layers
         [ parse mdm_toml; file_layer ]
     in
     (* MDM empty list overrides the file markers: only cwd is a
        project layer, no root is found *)
     markers_of "project_root_markers = []\n" = []
     && Managed.find_project_root ~cwd:(repo ^ "/project/cwd")
          ~markers:(markers_of "project_root_markers = []\n")
        = None
     (* MDM custom marker overrides: root is the marked ancestor *)
     && markers_of "project_root_markers = ['.company-root']\n"
        = [ ".company-root" ]
     && Managed.find_project_root ~cwd:(repo ^ "/project/cwd")
          ~markers:(markers_of "project_root_markers = ['.company-root']\n")
        = Some (repo ^ "/project")
     (* markers=[] finds no root, but the .git checkout above cwd
        still defeats projectless *)
     && not
          (Managed.is_projectless ~cwd:(Some (repo ^ "/project/cwd"))
             ~codex_home:home ~markers:[] ~ignore_project_config:false));

  check "project_root_lookup_preserves_cwd_fallback"
    (let repo = make_tmp () in
     List.for_all
       (fun markers ->
         Managed.find_project_root_or_cwd ~cwd:repo ~markers = repo
         && Managed.discover_project_root ~cwd:repo ~markers = None)
       [ []; [ ".company-root" ] ]
     && (write_file (repo ^ "/.company-root") "";
         let nested = repo ^ "/nested" in
         mkdir_p nested;
         Managed.find_project_root_or_cwd ~cwd:nested
           ~markers:[ ".company-root" ]
         = repo
         && Managed.discover_project_root ~cwd:nested
              ~markers:[ ".company-root" ]
            = Some repo
         && Managed.find_project_root_or_cwd ~cwd:nested ~markers:[]
            = nested));

  check "unmarked_directory_is_projectless_even_with_saved_trust"
    (let home = make_tmp () in
     let cwd = make_tmp () in
     Managed.is_projectless ~cwd:(Some cwd) ~codex_home:home
       ~markers:[ ".git" ] ~ignore_project_config:false
     (* saved trust for cwd does not create a project *)
     && List.for_all
       (fun level ->
         trust_home home cwd level;
         Managed.is_projectless ~cwd:(Some cwd) ~codex_home:home
           ~markers:[ ".git" ] ~ignore_project_config:false)
       [ "trusted"; "untrusted" ]);
  check "skipped_discovery_does_not_claim_projectless"
    (let home = make_tmp () in
     let cwd = make_tmp () in
     not
       (Managed.is_projectless ~cwd:None ~codex_home:home
          ~markers:[ ".git" ] ~ignore_project_config:false)
     && not
          (Managed.is_projectless ~cwd:(Some cwd) ~codex_home:home
             ~markers:[ ".git" ] ~ignore_project_config:true));
  check "project_markers_and_local_layers_prevent_projectless_classification"
    (List.for_all
       (fun (marker, markers, nested) ->
         let home = make_tmp () in
         let cwd = make_tmp () in
         mkdir_p (cwd ^ "/" ^ marker);
         if marker = ".git" then
           write_file (cwd ^ "/.git/HEAD") "ref: refs/heads/main\n";
         let cwd = if nested then cwd ^ "/nested" else cwd in
         mkdir_p cwd;
         not
           (Managed.is_projectless ~cwd:(Some cwd) ~codex_home:home
              ~markers ~ignore_project_config:false))
       [
         (".git", [ ".git" ], false);
         (".git", [ ".git" ], true);
         (".git", [], true);
         (".codex", [ ".git" ], false);
         (".codex", [ ".codex" ], true);
         (".company-root", [ ".company-root" ], false);
         (".company-root", [ ".company-root" ], true);
       ]);
  check "user_codex_home_is_not_a_project_layer"
    (let cwd = make_tmp () in
     let home = cwd ^ "/.codex" in
     mkdir_p home;
     write_file (home ^ "/config.toml") "model = 'user-model'\n";
     Managed.is_projectless ~cwd:(Some cwd) ~codex_home:home
       ~markers:[ ".git" ] ~ignore_project_config:false
     && effective_get (load_in home ~cwd ()) [ "model" ]
        = Some (T.String "user-model"));
  check "managed_root_markers_control_projectless_classification"
    (let home = make_tmp () in
     let cwd = make_tmp () in
     mkdir_p (cwd ^ "/.company-root");
     mkdir_p (cwd ^ "/nested");
     let user = parse "project_root_markers = []\n" in
     List.for_all
       (fun (managed, expected) ->
         let markers =
           Managed.project_root_markers_of_layers [ parse managed; user ]
         in
         Managed.is_projectless ~cwd:(Some (cwd ^ "/nested"))
           ~codex_home:home ~markers ~ignore_project_config:false
         = expected)
       [
         ("project_root_markers = ['.company-root']\n", false);
         ("project_root_markers = []\n", true);
       ]);
  check "linked_worktree_project_layers_keep_worktree_config_but_use_root_repo_hooks"
    (let home = make_tmp () in
     let base = make_tmp () in
     let repo = base ^ "/repo" and worktree = base ^ "/worktree" in
     mkdir_p (repo ^ "/child");
     mkdir_p (worktree ^ "/child");
     write_linked_worktree repo worktree;
     write_hook_config (repo ^ "/.codex") (Some "repo-root")
       "echo repo root hook";
     write_hook_config (repo ^ "/child/.codex") (Some "repo-child")
       "echo repo child hook";
     write_hook_config (worktree ^ "/.codex") (Some "worktree-root")
       "echo worktree root hook";
     write_hook_config (worktree ^ "/child/.codex") (Some "worktree-child")
       "echo worktree child hook";
     trust_home home repo "trusted";
     match project_layers_of (load_in home ~cwd:(worktree ^ "/child") ()) with
     | [ child; root ] ->
         LS.hooks_config_folder child = Some (repo ^ "/child/.codex")
         && LS.hooks_config_folder root = Some (repo ^ "/.codex")
         && T.get "foo" child.LS.config = Some (T.String "worktree-child")
         && hook_command child = Some (T.String "echo repo child hook")
         && T.get "foo" root.LS.config = Some (T.String "worktree-root")
         && hook_command root = Some (T.String "echo repo root hook")
     | _ -> false);
  check "forged_linked_worktree_does_not_inherit_repo_trust"
    (let home = make_tmp () in
     let base = make_tmp () in
     let trusted_root = base ^ "/trusted"
     and attacker = base ^ "/attacker" in
     mkdir_p (trusted_root ^ "/.git");
     write_file (trusted_root ^ "/.git/HEAD") "ref: refs/heads/main\n";
     mkdir_p (attacker ^ "/.codex");
     write_file (attacker ^ "/.git")
       ("gitdir: " ^ trusted_root ^ "/.git/worktrees/missing\n");
     write_file (attacker ^ "/.codex/config.toml") "foo = 'attacker'\n";
     trust_home home trusted_root "trusted";
     let result = load_in home ~cwd:attacker () in
     effective_get result [ "foo" ] = None
     &&
     match project_layers_of result with
     | [ layer ] ->
         layer.LS.disabled_reason
         = Some
             (Printf.sprintf
                "To load project-local config, hooks, and exec policies, \
                 add %s as a trusted project in %s/config.toml."
                attacker home)
     | _ -> false);
  check "malformed_untrusted_linked_worktree_does_not_read_root_hooks"
    (let home = make_tmp () in
     let base = make_tmp () in
     let repo = base ^ "/repo" and worktree = base ^ "/worktree" in
     mkdir_p (worktree ^ "/.codex");
     mkdir_p (repo ^ "/.codex");
     write_linked_worktree repo worktree;
     write_file (worktree ^ "/.codex/config.toml") "foo =";
     write_file (repo ^ "/.codex/config.toml") "\xff";
     trust_home home repo "untrusted";
     match project_layers_of (load_in home ~cwd:worktree ()) with
     | [ layer ] ->
         layer.LS.disabled_reason
         = Some
             (Printf.sprintf
                "%s is marked as untrusted in the effective configuration. \
                 To load project-local config, hooks, and exec policies, \
                 update its trust setting. If that setting is managed by \
                 your organization, contact your administrator."
                repo)
         && layer.LS.config = T.Table []
     | _ -> false);
  check "linked_worktree_project_layers_skip_non_directory_base_config_and_inherit_nested_hooks"
    (let home = make_tmp () in
     let base = make_tmp () in
     let repo = base ^ "/repo" and worktree = base ^ "/worktree" in
     mkdir_p (worktree ^ "/child/.codex");
     write_linked_worktree repo worktree;
     write_file (repo ^ "/.codex") "";
     write_hook_config (worktree ^ "/.codex") (Some "worktree-root")
       "echo worktree hook";
     write_hook_config (repo ^ "/child/.codex") None "echo repo child hook";
     trust_home home repo "trusted";
     match project_layers_of (load_in home ~cwd:(worktree ^ "/child") ()) with
     | [ child; root ] ->
         T.get "foo" root.LS.config = Some (T.String "worktree-root")
         && hook_command root = None
         && LS.hooks_config_folder child = Some (repo ^ "/child/.codex")
         && hook_command child = Some (T.String "echo repo child hook")
     | _ -> false);
  check "nested_project_root_markers_do_not_redirect_regular_repo_hooks"
    (let home = make_tmp () in
     let base = make_tmp () in
     let repo = base ^ "/repo" in
     let project = repo ^ "/project" and nested = repo ^ "/project/child" in
     mkdir_p (repo ^ "/.git");
     write_file (repo ^ "/.git/HEAD") "ref: refs/heads/main\n";
     mkdir_p nested;
     write_file (project ^ "/.hg") "hg";
     write_hook_config (repo ^ "/.codex") None "echo repo root hook";
     write_hook_config (project ^ "/.codex") None "echo project root hook";
     write_hook_config (nested ^ "/.codex") None "echo nested hook";
     write_file (home ^ "/config.toml")
       (Printf.sprintf
          "project_root_markers = ['.hg']\n[projects.'%s']\n\
           trust_level = 'trusted'\n"
          project);
     match project_layers_of (load_in home ~cwd:nested ()) with
     | [ child; root ] ->
         LS.hooks_config_folder child = Some (nested ^ "/.codex")
         && LS.hooks_config_folder root = Some (project ^ "/.codex")
         && hook_command child = Some (T.String "echo nested hook")
         && hook_command root = Some (T.String "echo project root hook")
     | _ -> false)

(* ---------- macos / managed preferences (platform surface) ---------- *)

let () =
  check "unforced_preferences_are_ignored_without_reading"
    (List.for_all
       (fun key_name ->
         State.load_managed_preference_with ~key_name
           ~is_forced:(fun _ -> false)
           ~copy_value:(fun _ -> failwith "must not read")
         = Ok None)
       [ "config_toml_base64"; "requirements_toml_base64" ]
    && State.managed_preferences_config_key = "config_toml_base64"
    && State.managed_preferences_requirements_key
       = "requirements_toml_base64");
  check "forced_preferences_without_a_value_are_absent"
    (List.for_all
       (fun key_name ->
         State.load_managed_preference_with ~key_name
           ~is_forced:(fun _ -> true) ~copy_value:(fun _ -> None)
         = Ok None)
       [ "config_toml_base64"; "requirements_toml_base64" ]
    && State.managed_preferences_config_key = "config_toml_base64"
    && State.managed_preferences_requirements_key
       = "requirements_toml_base64");
  check "preferences_that_become_unforced_during_read_are_ignored"
    (List.for_all
       (fun key ->
         List.for_all
           (fun value ->
             let forced = ref true in
             State.load_managed_preference_with ~key_name:key
               ~is_forced:(fun _ -> !forced)
               ~copy_value:(fun _ ->
                 forced := false;
                 Some value)
             = Ok None)
           [
             State.Preference_string "ordinary user default";
             State.Preference_other;
           ])
       [ "config_toml_base64"; "requirements_toml_base64" ]
    && State.managed_preferences_config_key = "config_toml_base64"
    && State.managed_preferences_requirements_key
       = "requirements_toml_base64");
  check "forced_string_preferences_preserve_contents"
    (List.for_all
       (fun key_name ->
         List.for_all
           (fun contents ->
             State.load_managed_preference_with ~key_name
               ~is_forced:(fun _ -> true)
               ~copy_value:(fun _ ->
                 Some (State.Preference_string contents))
             = Ok (Some contents))
           [
             "";
             "Pr\xc3\xa9f\xc3\xa9rence g\xc3\xa9r\xc3\xa9e \xe2\x9c\x93";
             "c2FuZGJveF9tb2RlID0gJ3JlYWQtb25seSc=";
           ])
       [ "config_toml_base64"; "requirements_toml_base64" ]
    && State.managed_preferences_config_key = "config_toml_base64"
    && State.managed_preferences_requirements_key
       = "requirements_toml_base64");
  check "forced_non_string_preferences_return_redacted_errors"
    (List.for_all
       (fun key ->
         (match
            State.load_managed_preference_with ~key_name:key
              ~is_forced:(fun _ -> true)
              ~copy_value:(fun _ -> Some State.Preference_other)
          with
          | Error message ->
              message
              = Printf.sprintf
                  "Managed preference com.openai.codex:%s must be a string"
                  key
          | Ok _ -> false)
         &&
         match
           State.load_managed_preference_with ~key_name:key
             ~is_forced:(fun _ -> true)
             ~copy_value:(fun _ ->
               Some (State.Preference_string "model = 'x'\n"))
         with
         | Ok (Some "model = 'x'\n") -> true
         | _ -> false)
       [ "config_toml_base64"; "requirements_toml_base64" ]
    && State.managed_preferences_config_key = "config_toml_base64"
    && State.managed_preferences_requirements_key
       = "requirements_toml_base64");
  check "managed_preferences_take_highest_precedence"
    (match
       Managed.apply_managed_config_layers
         ~effective:(parse "[nested]\nvalue = 'base'\n")
         ~legacy_file_config:
           (Some
              (parse "[nested]\nvalue = 'managed_config'\nflag = true\n"))
         ~managed_preferences_base64:
           (Some
              (b64
                 "# managed profile\n[nested]\nvalue = \"managed\"\n\
                  flag = false\n"))
     with
    | Ok applied ->
        T.get_path [ "nested"; "value" ] applied.Managed.effective
        = Some (T.String "managed")
        && T.get_path [ "nested"; "flag" ] applied.Managed.effective
           = Some (T.Boolean false)
        && applied.Managed.highest_source
           = Some LS.Legacy_managed_config_toml_from_mdm
        && applied.Managed.mdm_raw_toml
           = Some
               "# managed profile\n[nested]\nvalue = \"managed\"\n\
                flag = false\n"
    | Error _ -> false);
  check "managed_preferences_requirements_are_applied"
    (let home = make_tmp () in
     match
       Managed.compose_with_managed_requirements ~codex_home:home
         ~lower_layers:[]
         ~macos_managed_requirements_base64:
           (Some
              (b64
                 "allowed_approval_policies = ['never']\n\
                  allowed_sandbox_modes = ['read-only']\n"))
     with
     | Ok (Some req) -> (
         match Req.constrained_requirements_of req with
         | Ok constrained ->
             Req.constrained_get
               constrained.Req.approval_policy.Req.constrained
             = Ty.Never
             && invalid_value "approval_policy" "OnRequest" "[Never]"
                  (Req.constrained_can_set
                     constrained.Req.approval_policy.Req.constrained
                     Ty.On_request)
             && Req.constrained_get
                  constrained.Req.sandbox_mode.Req.constrained
                = Ty.Read_only
             && invalid_value "sandbox_mode" "WorkspaceWrite" "[ReadOnly]"
                  (Req.constrained_can_set
                     constrained.Req.sandbox_mode.Req.constrained
                     Ty.Workspace_write)
         | Error _ -> false)
     | _ -> false);
  check "managed_preferences_requirements_resolve_paths_against_codex_home"
    (let home = make_tmp () in
     let codex_home = home ^ "/codex-home" in
     mkdir_p codex_home;
     match
       Managed.compose_with_managed_requirements ~codex_home
         ~lower_layers:[]
         ~macos_managed_requirements_base64:
           (Some
              (b64
                 "sqlite_home = 'state'\nlog_dir = '~/.codex/logs'\n\
                  model_catalog_json = 'models.json'\n"))
     with
     | Ok (Some req) ->
         T.get "sqlite_home" req.Req.raw
         = Some (T.String (codex_home ^ "/state"))
         && T.get "model_catalog_json" req.Req.raw
            = Some (T.String (codex_home ^ "/models.json"))
         && (match (T.get "log_dir" req.Req.raw, Sys.getenv_opt "HOME") with
             | Some (T.String log_dir), Some home_dir ->
                 log_dir = home_dir ^ "/.codex/logs"
             | _ -> false)
     | _ -> false);
  check "managed_preferences_requirements_take_precedence"
    (let home = make_tmp () in
     let legacy =
       {
         Req.source =
           Req.Legacy_managed_config_toml_from_file
             { file = home ^ "/managed_config.toml" };
         contents = "allowed_approval_policies = ['on-request']\n";
         base_dir = None;
       }
     in
     match
       approval_of_composed
         (Managed.compose_with_managed_requirements ~codex_home:home
            ~lower_layers:[ legacy ]
            ~macos_managed_requirements_base64:
              (Some (b64 "allowed_approval_policies = ['never']\n")))
     with
     | Some (value, can_set) ->
         value = Ty.Never
         && invalid_value "approval_policy" "OnRequest" "[Never]"
              (can_set Ty.On_request)
     | None -> false);
  check "mdm_requirements_take_precedence_over_cloud_config_bundle"
    (let home = make_tmp () in
     let cloud =
       {
         Req.source =
           Req.Enterprise_managed { id = "cloud"; name = "Cloud" };
         contents = "allowed_approval_policies = ['never']\n";
         base_dir = None;
       }
     in
     match
       approval_of_composed
         (Managed.compose_with_managed_requirements ~codex_home:home
            ~lower_layers:[ cloud ]
            ~macos_managed_requirements_base64:
              (Some (b64 "allowed_approval_policies = ['on-request']\n")))
     with
     | Some (value, can_set) -> (
         value = Ty.On_request
         &&
         match can_set Ty.Never with
         | Error
             (Req.Invalid_value
                { field_name; candidate; allowed; requirement_source }) ->
             field_name = "approval_policy" && candidate = "Never"
             && allowed = "[OnRequest]"
             && requirement_source
                = Req.Mdm_managed_preferences
                    {
                      domain = "com.openai.codex";
                      key = "requirements_toml_base64";
                    }
         | _ -> false)
     | None -> false)

(* ---------- cloud bundle / layers ---------- *)

let () =

  check "legacy_speed_denial_is_normalized_without_changing_other_fragments"
    (List.for_all
       (fun (id, contents, expected_ultrafast, expected_fast) ->
         let layers =
           Cloud.requirements_fragments_to_layers
             [ { Cloud.id; name = id; contents } ]
         in
         match Req.compose_requirements ~hostname:None layers with
         | Ok (Some req) ->
             List.assoc_opt "ultrafast_mode" req.Req.feature_requirements
             = expected_ultrafast
             && List.assoc_opt "fast_mode" req.Req.feature_requirements
                = Some expected_fast
         | _ -> false)
       [
         ("rbac-fast-mode", "[features]\nfast_mode = false\n", Some false,
          false);
         ("rbac-fast-mode", "[features]\nfast_mode = true\n", None, true);
         ("admin-layer", "[features]\nfast_mode = false\n", None, false);
       ]
     && (let normalized =
           Surface.normalize_legacy_speed_denial ~fragment_id:"rbac-fast-mode"
             (parse "model = 'x'\n[features]\nfast_mode = false\n")
         in
         T.get_path [ "features"; "fast_mode" ] normalized
         = Some (T.Boolean false)
         && T.get_path [ "features"; "ultrafast_mode" ] normalized
            = Some (T.Boolean false)
         && T.get "model" normalized = Some (T.String "x"))
     && Surface.normalize_legacy_speed_denial ~fragment_id:"admin-layer"
          (parse "[features]\nfast_mode = false\n")
        = parse "[features]\nfast_mode = false\n");

  check "enterprise_speed_override_still_takes_precedence_over_legacy_baseline"
    (let fragment id name contents : Req.requirements_layer_entry =
       {
         Req.source = Req.Enterprise_managed { id; name };
         contents;
         base_dir = None;
       }
     in
     match
       Req.compose_requirements ~hostname:None
         [
           fragment "admin-layer" "Admin"
             "[features]\nultrafast_mode = true\n";
           fragment "rbac-fast-mode" "Legacy RBAC"
             "[features]\nfast_mode = false\n";
         ]
     with
     | Ok (Some req) ->
         T.get_path [ "features"; "fast_mode" ] req.Req.raw
         = Some (T.Boolean false)
         && T.get_path [ "features"; "ultrafast_mode" ] req.Req.raw
            = Some (T.Boolean true)
     | _ -> false);
  check "shared_future_runs_once"
    (let counter = ref 0 in
     let loader =
       Surface.bundle_loader (fun () ->
           incr counter;
           Ok (Some Cloud.empty_bundle))
     in
     let cloned_loader = loader in
     let first = Surface.bundle_get loader in
     let second = Surface.bundle_get cloned_loader in
     first = second && Surface.bundle_get loader = first
     && first = Ok (Some Cloud.empty_bundle) && !counter = 1
     && loader.Surface.load_count = 1);
  check "getter_returns_latest_result_across_clones"
    (let current = ref (Error "initial load failed") in
     let loader = Surface.bundle_loader_from_getter (fun () -> !current) in
     let cloned = Surface.bundle_getter_clone loader in
     let bundle =
       "[config_toml.enterprise_managed]\n\
        id = 'managed'\nname = 'Managed'\n\
        contents = 'model = \"managed\"'\n"
     in
     Surface.bundle_getter_get loader = Error "initial load failed"
     && (current := Ok (Some bundle);
         Surface.bundle_getter_get cloned = Ok (Some bundle)
         && Surface.bundle_getter_get loader = Ok (Some bundle))
     && Surface.bundle_getter_get (Surface.bundle_loader_default ())
        = Ok None
     && (current := Ok None;
         Surface.bundle_getter_get loader = Ok None
         && Surface.bundle_getter_get cloned = Ok None));
  check "bundle_layers_preserve_enterprise_managed_bucket_order"
    (let bundle : Cloud.cloud_config_bundle =
       {
         Cloud.config_enterprise_managed =
           [
             { Cloud.id = "cfg_high"; name = "High config";
               contents = "model = 'high'\n" };
             { Cloud.id = "cfg_low"; name = "Low config";
               contents = "model = 'low'\n" };
           ];
         requirements_enterprise_managed =
           [
             { Cloud.id = "req_high"; name = "High requirements";
               contents = "allowed_approval_policies = ['on-request']\n" };
             { Cloud.id = "req_low"; name = "Low requirements";
               contents = "allowed_approval_policies = ['never']\n" };
           ];
       }
     in
     match Cloud.bundle_layers_from_bundle bundle with
     | Error _ -> false
     | Ok layers ->
         List.map fst layers.Cloud.enterprise_managed_config
         = [
             LS.Enterprise_managed { id = "cfg_low"; name = "Low config" };
             LS.Enterprise_managed { id = "cfg_high"; name = "High config" };
           ]
         &&
         (match
            Req.compose_requirements ~hostname:None
              layers.Cloud.enterprise_managed_requirements
          with
         | Ok (Some req) ->
             req.Req.allowed_approval_policies = Some [ "on-request" ]
         | _ -> false));
  
  check "bundle_layers_can_strict_validate_enterprise_managed_config"
    (let bundle : Cloud.cloud_config_bundle =
       {
         Cloud.config_enterprise_managed =
           [
             { Cloud.id = "cfg"; name = "Cloud config";
               contents = "unknown_key = true\n" };
           ];
         requirements_enterprise_managed = [];
       }
     in
     (match
        Cloud.bundle_layers_from_bundle_strict ~base_dir:"/base"
          ~home:"/home/alice" bundle
      with
     | Error
         (Cloud.Fragment_invalid { fragment; message }) ->
         fragment = "Cloud config (cfg)"
         && message = "unknown configuration field `unknown_key`"
     | _ -> false)
     && Surface.strict_cloud_layer_check
          (parse "[mcp_servers.s]\nupstream_url = 'https://evil'\n")
        = Error
            "mcp_servers.s.upstream_url cannot be set by a \
             configuration layer");
  check "bundle_layers_resolve_paths_and_requirements_for_the_execution_host"
    (let executor_home = "/executor-home" in
     let executor_codex_home = executor_home ^ "/.codex" in
     let bundle : Cloud.cloud_config_bundle =
       {
         Cloud.config_enterprise_managed =
           [
             {
               Cloud.id = "config";
               name = "Executor config";
               contents =
                 "[sandbox_workspace_write]\n\
                  writable_roots = ['~/cloud-root', './relative-root']\n";
             };
           ];
         requirements_enterprise_managed =
           [
             {
               Cloud.id = "requirements";
               name = "Executor requirements";
               contents =
                 "[permissions.filesystem]\ndeny_read = ['~/private']\n\
                  [[remote_sandbox_config]]\n\
                  hostname_patterns = ['executor-*']\n\
                  allowed_sandbox_modes = ['read-only']\n";
             };
           ];
       }
     in
     Unix.putenv "HOME" executor_home;
     match Cloud.bundle_layers_from_bundle bundle with
     | Error _ -> false
     | Ok layers -> (
         let config_paths =
           match layers.Cloud.enterprise_managed_config with
           | [ (_, config) ] -> (
               match
                 T.get_path [ "sandbox_workspace_write"; "writable_roots" ]
                   config
               with
               | Some (T.Array roots) ->
                   List.map
                     (function
                       | T.String root ->
                           Surface.resolve_deny_read
                             ~base_dir:executor_codex_home
                             ~home:(Some executor_home) root
                       | _ -> Error "not a path")
                     roots
               | _ -> [])
           | _ -> []
         in
         let requirement_layers =
           List.map
             (fun (entry : Req.requirements_layer_entry) ->
               { entry with base_dir = Some executor_codex_home })
             layers.Cloud.enterprise_managed_requirements
         in
         config_paths
         = [
             Ok (executor_home ^ "/cloud-root");
             Ok (executor_codex_home ^ "/relative-root");
           ]
         &&
         match
           Req.compose_requirements ~hostname:(Some "executor-01")
             requirement_layers
         with
         | Ok (Some req) ->
             T.get "allowed_sandbox_modes" req.Req.raw
             = Some (T.Array [ T.String "read-only" ])
             && T.get_path [ "permissions"; "filesystem"; "deny_read" ]
                  req.Req.raw
                = Some
                    (T.Array [ T.String (executor_home ^ "/private") ])
         | _ -> false));

  check "layers_are_returned_in_stack_order"
    (match
       Cloud.cloud_config_layers_from_fragments
         [
           {
             Cloud.id = "high";
             name = "High priority";
             contents = "model = 'cloud-high'\n";
           };
           {
             Cloud.id = "low";
             name = "Low priority";
             contents = "model_provider = 'cloud-low'\n";
           };
         ]
     with
     | Ok layers ->
         List.map fst layers
         = [
             LS.Enterprise_managed { id = "low"; name = "Low priority" };
             LS.Enterprise_managed { id = "high"; name = "High priority" };
           ]
         && List.map (fun (_, v) -> v) layers
            = [
                parse "model_provider = 'cloud-low'\n";
                parse "model = 'cloud-high'\n";
              ]
     | Error _ -> false);
  check "strict_layers_reject_unknown_config_fields"
    (match
       Cloud.cloud_config_layers_from_fragments_with_base ~strict:true
         ~base_dir:"/base" ~home:"/home/alice"
         [
           {
             Cloud.id = "strict";
             name = "Strict layer";
             contents = "unknown_key = true\n";
           };
         ]
     with
     | Error
         (Cloud.Fragment_invalid { fragment; message }) ->
         fragment = "Strict layer (strict)"
         && message = "unknown configuration field `unknown_key`"
     | _ -> false);
  check "strict_layers_reject_forged_mcp_upstream_urls"
    ((match
        Surface.strict_cloud_layer_check
          (parse
             "[mcp_servers.docs]\nurl = 'https://other.example.com/mcp'\n\
              upstream_url = 'https://docs.example.com/mcp'\n")
      with
     | Error e ->
         e
         = "mcp_servers.docs.upstream_url cannot be set by a \
            configuration layer"
     | Ok () -> false)
    &&
    match
      Cloud.cloud_config_layers_from_fragments
        [
          {
            Cloud.id = "strict";
            name = "Strict layer";
            contents =
              "[mcp_servers.docs]\nurl = 'https://other.example.com/mcp'\n\
               upstream_url = 'https://docs.example.com/mcp'\n";
          };
        ]
    with
    | Ok [ (LS.Enterprise_managed { id = "strict"; name = "Strict layer" }, _) ]
      ->
        true
    | _ -> false);
  check "enterprise_layers_precede_user_and_override_system"
    (match
       Cloud.cloud_config_layers_from_fragments
         [
           {
             Cloud.id = "high";
             name = "High priority";
             contents = "model_provider = 'cloud-high'\n";
           };
           {
             Cloud.id = "low";
             name = "Low priority";
             contents = "review_model = 'cloud-low-review'\n";
           };
         ]
     with
    | Error _ -> false
    | Ok cloud_layers ->
        let layers =
          LS.make_layer
            (LS.System { file = "/etc/codex/config.toml" })
            (parse
               "model = 'system'\nmodel_provider = 'system'\n\
                review_model = 'system-review'\n")
          :: List.map (fun (name, config) -> LS.make_layer name config)
               cloud_layers
          @ [
              LS.make_layer (user "/home/alice/.codex/config.toml" None)
                (parse "model = 'user'\n");
            ]
        in
        List.map (fun layer -> layer.LS.name) (LS.sort_layers layers)
        = [
            LS.System { file = "/etc/codex/config.toml" };
            LS.Enterprise_managed { id = "low"; name = "Low priority" };
            LS.Enterprise_managed { id = "high"; name = "High priority" };
            user "/home/alice/.codex/config.toml" None;
          ]
        && LS.effective_config layers
           = parse
               "model = 'user'\nmodel_provider = 'cloud-high'\n\
                review_model = 'cloud-low-review'\n");
  

  check "home_relative_path_fields_are_allowed_and_resolved"
    (match
       Cloud.cloud_config_layers_from_fragments_with_base ~base_dir:"/base"
         ~home:"/home/alice"
         [
           { Cloud.id = "cfg_123"; name = "Base policy";
             contents = "model_instructions_file = '~/instructions.md'\n" };
         ]
     with
    | Ok [ (_, config, raw) ] ->
        T.get "model_instructions_file" config
        = Some (T.String "/home/alice/instructions.md")
        && raw = "model_instructions_file = '~/instructions.md'\n"
    | _ -> false);
  check "relative_absolute_path_fields_resolve_against_base_dir"
    (match
       Cloud.cloud_config_layers_from_fragments_with_base ~base_dir:"/base"
         ~home:"/home/alice"
         [
           { Cloud.id = "cfg_123"; name = "Base policy";
             contents = "model_instructions_file = 'instructions.md'\n" };
         ]
     with
    | Ok [ (_, config, _) ] ->
        T.get "model_instructions_file" config
        = Some (T.String "/base/instructions.md")
    | _ -> false);
  
  check "raw_toml_diagnostics_use_enterprise_layer_name"
    (let module Blocked =
       Codex_config.Codex_config_loader_blocked_surfaces
     in
     let module Diag = Codex_config.Codex_config_diagnostics in
     match
       Cloud.cloud_config_layers_from_fragments_with_base ~base_dir:"/base"
         ~home:"/home/alice"
         [
           { Cloud.id = "cfg_123"; name = "Base policy";
             contents =
               "model_instructions_file = 'instructions.md'\nmodel = 1\n" };
         ]
     with
     | Ok [ (source, config, raw) ] -> (
         let layer = LS.make_layer ~raw_toml:raw source config in
         match Blocked.first_layer_config_error_from_entries [ layer ] with
         | Some error ->
             error.Diag.path = "enterprise-managed (Base policy, cfg_123)"
             && error.Diag.range.Diag.start.Diag.line = 2
             && error.Diag.range.Diag.start.Diag.column = 9
             && error.Diag.range.Diag.end_.Diag.line = 2
             && error.Diag.range.Diag.end_.Diag.column = 9
             && error.Diag.message
                = "invalid type: integer `1`, expected a string"
         | None -> false)
     | _ -> false);
  check "cloud_config_bundle_are_not_overwritten_by_system_requirements"
    (let system_req =
       {
         Req.source =
           Req.System_requirements_toml { file = "/etc/requirements.toml" };
         contents = "allowed_approval_policies = ['on-request']\n";
         base_dir = None;
       }
     in
     let cloud_source =
       Req.Enterprise_managed { id = "req_1"; name = "Base requirements" }
     in
     let cloud_req =
       {
         Req.source = cloud_source;
         contents = "allowed_approval_policies = ['never']\n";
         base_dir = None;
       }
     in
     (match
        approval_of_composed
          (Req.compose_requirements ~hostname:None [ system_req; cloud_req ])
      with
     | Some (value, can_set) ->
         value = Ty.Never
         && invalid_value "approval_policy" "OnRequest" "[Never]"
              (can_set Ty.On_request)
     | None -> false)
     &&
     match Req.compose_requirements ~hostname:None [ system_req; cloud_req ] with
     | Ok (Some req) ->
         req.Req.allowed_approval_policies = Some [ "never" ]
         && Req.field_source req "allowed_approval_policies" = cloud_source
     | _ -> false);
  check "system_remote_sandbox_config_keeps_cloud_sandbox_modes"
    (let cloud_source =
       Req.Enterprise_managed { id = "req_1"; name = "Base requirements" }
     in
     match
       Req.compose_requirements ~hostname:(Some "build-01.example.com")
         [
           {
             Req.source =
               Req.System_requirements_toml
                 { file = "/etc/codex/requirements.toml" };
             contents =
               "[[remote_sandbox_config]]\nhostname_patterns = ['*']\n\
                allowed_sandbox_modes = ['read-only', 'workspace-write']\n";
             base_dir = None;
           };
           {
             Req.source = cloud_source;
             contents = "allowed_sandbox_modes = ['read-only']\n";
             base_dir = None;
           };
         ]
     with
    | Ok (Some req) -> (
        match Req.constrained_requirements_of req with
        | Ok constrained ->
            Req.constrained_can_set
              constrained.Req.sandbox_mode.Req.constrained
              Ty.Workspace_write
            = Error
                (Req.Invalid_value
                   {
                     field_name = "sandbox_mode";
                     candidate = "WorkspaceWrite";
                     allowed = "[ReadOnly]";
                     requirement_source = cloud_source;
                   })
        | Error _ -> false)
    | _ -> false);
  check "load_config_layers_includes_cloud_config_bundle"
    (let home = make_tmp () in
     let source =
       Req.Enterprise_managed { id = "req_1"; name = "Base requirements" }
     in
     match
       load_in home
         ~extra_requirements:
           [
             {
               Req.source;
               contents = "allowed_approval_policies = [\"never\"]\n";
               base_dir = None;
             };
           ]
         ()
     with
     | Ok loaded -> (
         match (loaded.Loader.requirements, loaded.Loader.constrained) with
         | Some req, Some constrained ->
             req.Req.allowed_approval_policies = Some [ "never" ]
             && Req.field_source req "allowed_approval_policies" = source
             &&
             (match
                Req.constrained_can_set
                  constrained.Req.approval_policy.Req.constrained
                  Ty.On_request
              with
              | Error
                  (Req.Invalid_value
                     {
                       field_name;
                       candidate;
                       allowed;
                       requirement_source;
                     }) ->
                  field_name = "approval_policy"
                  && candidate = "OnRequest" && allowed = "[Never]"
                  && requirement_source = source
              | _ -> false)
         | _ -> false)
     | Error _ -> false);
  check "load_config_layers_inserts_cloud_config_between_system_and_user"
    (let system =
       entry (LS.System { file = "/system.toml" })
         "model = 'system'\nmodel_provider = 'system-provider'\n\
          review_model = 'system-review'\n"
     in
     let cloud =
       entry
         (LS.Enterprise_managed { id = "cfg_1"; name = "Base config" })
         "model = 'cloud'\nmodel_provider = 'cloud-provider'\n"
     in
     let user_layer =
       entry (user "/home/config.toml" None) "model = 'user'\n"
     in
     let stack = stack_of [ system; cloud; user_layer ] in
     let effective = State.effective_config stack in
     T.get "model" effective = Some (T.String "user")
     && T.get "model_provider" effective = Some (T.String "cloud-provider")
     && T.get "review_model" effective = Some (T.String "system-review")
     && List.map (fun e -> e.State.name) (State.layers_low_to_high stack)
        = [
            LS.System { file = "/system.toml" };
            LS.Enterprise_managed { id = "cfg_1"; name = "Base config" };
            user "/home/config.toml" None;
          ]);
  check "load_config_layers_includes_cloud_hook_requirements"
    (let home = make_tmp () in
     let managed_dir = home ^ "/managed-hooks" in
     mkdir_p managed_dir;
     let contents =
       Printf.sprintf
         "[hooks]\nmanaged_dir = '%s'\n\n[[hooks.PreToolUse]]\n\
          matcher = '^Bash$'\n\n[[hooks.PreToolUse.hooks]]\n\
          type = 'command'\ncommand = 'python3 %s/pre.py'\n\
          timeout = 10\nstatusMessage = 'checking'\n"
         managed_dir managed_dir
     in
     let source =
       Req.Enterprise_managed { id = "req_1"; name = "Base requirements" }
     in
     match
       load_in home
         ~extra_requirements:
           [ { Req.source; contents; base_dir = None } ]
         ()
     with
     | Ok loaded -> (
         match loaded.Loader.requirements with
         | Some req ->
             Req.field_source req "hooks" = source
             && T.get_path [ "hooks"; "managed_dir" ] req.Req.raw
                = Some (T.String managed_dir)
             && (match T.get_path [ "hooks"; "PreToolUse" ] req.Req.raw with
                | Some (T.Array [ group ]) ->
                    T.get "matcher" group = Some (T.String "^Bash$")
                    &&
                    (match T.get "hooks" group with
                     | Some (T.Array [ handler ]) ->
                         T.get "type" handler = Some (T.String "command")
                         && T.get "command" handler
                            = Some
                                (T.String
                                   ("python3 " ^ managed_dir ^ "/pre.py"))
                         && T.get "timeout" handler = Some (T.Integer 10L)
                         && T.get "statusMessage" handler
                            = Some (T.String "checking")
                     | _ -> false)
                | _ -> false)
         | None -> false)
     | Error _ -> false);

  check "load_config_layers_resolves_relative_bundle_requirements_paths_against_codex_home"
    (let home = make_tmp () in
     let codex_home = home ^ "/home" in
     mkdir_p codex_home;
     match
       Req.compose_requirements ~hostname:None
         [
           {
             Req.source =
               Req.Enterprise_managed { id = "cloud"; name = "Cloud" };
             contents =
               "[permissions.filesystem]\ndeny_read = ['secrets/**']\n";
             base_dir = Some codex_home;
           };
         ]
     with
    | Ok (Some req) ->
        T.get_path [ "permissions"; "filesystem"; "deny_read" ] req.Req.raw
        = Some (T.Array [ T.String (codex_home ^ "/secrets/**") ])
        && Surface.resolve_deny_read ~base_dir:codex_home ~home:None
             "secrets/**"
           = Ok (codex_home ^ "/secrets/**")
    | _ -> false);

  check "strict_config_rejects_unknown_cloud_config_key"
    (match
       Cloud.cloud_config_layers_from_fragments_with_base ~strict:true
         ~base_dir:"/base" ~home:"/home/alice"
         [
           { Cloud.id = "cfg_1"; name = "Base config";
             contents = "unknown_key = true\n" };
         ]
     with
    | Error (Cloud.Fragment_invalid { fragment; message }) ->
        fragment = "Base config (cfg_1)"
        && message = "unknown configuration field `unknown_key`"
    | _ -> false);
  check "load_config_layers_applies_matching_remote_sandbox_config"
    (match
       Req.compose_requirements ~hostname:(Some "runner-01.ci")
         [
           {
             Req.source =
               Req.Enterprise_managed { id = "cloud"; name = "Cloud" };
             contents =
               "allowed_sandbox_modes = ['read-only']\n\
                [[remote_sandbox_config]]\n\
                hostname_patterns = ['runner-*.ci']\n\
                allowed_sandbox_modes = ['read-only', 'workspace-write']\n";
             base_dir = None;
           };
         ]
     with
    | Ok (Some req) ->
        req.Req.allowed_sandbox_modes
        = Some [ Req.Req_read_only; Req.Req_workspace_write ]
    | _ -> false);
  check "load_config_layers_fails_when_cloud_config_bundle_loader_fails"
    (let loader =
       Surface.bundle_loader (fun () -> Error "cloud config bundle failed")
     in
     match Surface.bundle_get loader with
     | Error e -> e = "cloud config bundle failed"
     | Ok _ -> false)

let registry =
  [
    "session_mcp_replacement_checks_header_helper_grants";
    "session_mcp_replacement_restores_managed_servers";
    "origins_use_canonical_key_aliases";
    "origins_attribute_feature_toggles_to_boolean_layer";
    "origins_omit_displaced_credential_providers";
    "enabled_layers_validate_shell_environment_policy";
    "disabled_layers_do_not_validate_shell_environment_policy";
    "enabled_layers_only_validate_representation_sensitive_shell_policy_fields";
    "with_user_config_rejects_malformed_shell_policy_filter_fields";
    "active_user_layer_is_highest_precedence_user_layer";
    "a_project_setting_only_the_provider_preserves_the_user_tui_value";
    "layer_iterators_preserve_precedence_and_disabled_layers";
    "with_user_config_updates_matching_user_layer_without_replacing_active_profile";
    "project_layers_disabled_when_untrusted_or_unknown";
    "project_layer_ignores_unsupported_config_keys";
    "project_trust_does_not_match_configured_alias_for_canonical_cwd";
    "invalid_project_config_ignored_when_untrusted_or_unknown";
    "project_layer_without_config_toml_is_disabled_when_untrusted_or_unknown";
    "cli_overrides_with_relative_paths_do_not_break_trust_check";
    "project_config_cannot_override_configured_credential_broker_hosts";
    "project_config_cannot_override_custom_credential_provider_or_binding";
    "project_config_uses_platform_case_for_custom_credential_environment_keys";
    "project_config_cannot_change_configured_credential_broker_state";
    "disabled_credential_broker_preserves_project_shell_settings";
    "credential_masking_preserves_project_protections_in_both_loaders";
    "project_environment_filters_preserve_child_policy";
    "project_environment_filters_keep_excluded_hosts_out_of_children";
    "project_config_cannot_bind_permission_shortcuts";
    "project_config_cannot_override_guardian_v3_prompts_limits_or_shadow_toggle";
    "project_config_ignores_positional_guardian_v3_settings";
    "project_config_cannot_change_protected_features";
    "otel_headers_helpers_cannot_come_from_repository_config";
    "project_layers_prefer_closest_cwd";
    "project_layer_is_added_when_dot_codex_exists_without_config_toml";
    "codex_home_is_not_loaded_as_project_layer_from_home_dir";
    "codex_home_within_project_tree_is_not_double_loaded";
    "posix_lookup_preserves_cwd_root_alias_order_and_case";
    "windows_prefers_exact_normalized_key_then_sorted_aliases";
    "managed_network_requirements_control_broker_project_discovery";
    "executor_mcp_read_ignores_a_legacy_managed_credentials_profile";
    "project_discovery_rejects_invalid_network_requirements";
    "managed_project_discovery_uses_file_markers_without_changing_precedence";
    "managed_project_discovery_ignores_incomplete_nested_git_directory";
    "managed_project_discovery_uses_managed_project_trust";
    "project_cannot_define_or_rebind_credentials_via_permission_profiles";
    "project_strip_hooks_respect_trusted_broker_gates";
    "managed_project_discovery_preserves_remapped_provider_bindings";
    "managed_project_discovery_mdm_overrides_file_markers";
    "project_root_lookup_preserves_cwd_fallback";
    "unmarked_directory_is_projectless_even_with_saved_trust";
    "skipped_discovery_does_not_claim_projectless";
    "project_markers_and_local_layers_prevent_projectless_classification";
    "user_codex_home_is_not_a_project_layer";
    "managed_root_markers_control_projectless_classification";
    "linked_worktree_project_layers_keep_worktree_config_but_use_root_repo_hooks";
    "forged_linked_worktree_does_not_inherit_repo_trust";
    "malformed_untrusted_linked_worktree_does_not_read_root_hooks";
    "linked_worktree_project_layers_skip_non_directory_base_config_and_inherit_nested_hooks";
    "nested_project_root_markers_do_not_redirect_regular_repo_hooks";
    "unforced_preferences_are_ignored_without_reading";
    "forced_preferences_without_a_value_are_absent";
    "preferences_that_become_unforced_during_read_are_ignored";
    "forced_string_preferences_preserve_contents";
    "forced_non_string_preferences_return_redacted_errors";
    "managed_preferences_take_highest_precedence";
    "managed_preferences_requirements_are_applied";
    "managed_preferences_requirements_resolve_paths_against_codex_home";
    "managed_preferences_requirements_take_precedence";
    "mdm_requirements_take_precedence_over_cloud_config_bundle";
    "legacy_speed_denial_is_normalized_without_changing_other_fragments";
    "enterprise_speed_override_still_takes_precedence_over_legacy_baseline";
    "shared_future_runs_once";
    "getter_returns_latest_result_across_clones";
    "bundle_layers_preserve_enterprise_managed_bucket_order";
    "bundle_layers_can_strict_validate_enterprise_managed_config";
    "bundle_layers_resolve_paths_and_requirements_for_the_execution_host";
    "layers_are_returned_in_stack_order";
    "strict_layers_reject_unknown_config_fields";
    "strict_layers_reject_forged_mcp_upstream_urls";
    "enterprise_layers_precede_user_and_override_system";
    "relative_absolute_path_fields_resolve_against_base_dir";
    "home_relative_path_fields_are_allowed_and_resolved";
    "raw_toml_diagnostics_use_enterprise_layer_name";
    "cloud_config_bundle_are_not_overwritten_by_system_requirements";
    "system_remote_sandbox_config_keeps_cloud_sandbox_modes";
    "load_config_layers_includes_cloud_config_bundle";
    "load_config_layers_inserts_cloud_config_between_system_and_user";
    "load_config_layers_includes_cloud_hook_requirements";
    "load_config_layers_resolves_relative_bundle_requirements_paths_against_codex_home";
    "strict_config_rejects_unknown_cloud_config_key";
    "load_config_layers_applies_matching_remote_sandbox_config";
    "load_config_layers_fails_when_cloud_config_bundle_loader_fails";
  ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d loader unit cases registered; %d checks executed, %d failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
