(* Upstream unit-test assertion-semantics pins, completeness round:
   application/storage/browser/computer/in-app requirements, bedrock,
   guardian, hooks, skills, tui/keymap, mcp ema/header-helper,
   model-provider requirements, path context, permission config,
   plugin edit, constraint, host name, config_toml inline,
   thread config, test support. *)

module T = Codex_config.Codex_toml
module Req = Codex_config.Codex_config_requirements
module Typed = Codex_config.Codex_config_requirements_typed_surface
module Surface = Codex_config.Codex_config_loader_state_surface
module Ext = Codex_config.Codex_config_extensions
module Tui = Codex_config.Codex_config_tui
module LS = Codex_config.Codex_config_layer_source
module Thread = Codex_config.Codex_config_thread_scoped_config
module Shallow = Codex_config.Codex_config_shallow_pin_semantics
module Prov = Codex_config.Codex_config_model_provider
module Ty = Codex_config.Codex_config_toml_types
module Perm = Codex_config.Codex_config_permissions
module State = Codex_config.Codex_config_layer_stack_state
module Ema = Codex_config.Codex_config_ema_authority
module Hooks = Codex_config.Codex_config_hook_handler_config
module Guardian = Codex_config.Codex_config_guardian_model_policy
module Mcp = Codex_config.Codex_config_mcp
module Cloud = Codex_config.Codex_config_cloud_bundle_delivery

let results : (string, bool) Hashtbl.t = Hashtbl.create 192

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let contains hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i = i + m <= n && (String.sub hay i m = needle || go (i + 1)) in
  m = 0 || go 0

let parse src =
  match T.parse src with Ok v -> v | Error e -> failwith e.message

let valid src = Result.is_ok (Typed.validate_requirements_toml (parse src))

let invalid_exact src expected =
  match Typed.validate_requirements_toml (parse src) with
  | Error e -> e = expected
  | Ok () -> false

(* decode a [tui.keymap] table and look up one binding *)
let keymap_binding src context action =
  match Tui.decode_keymap (parse src) with
  | Ok (contexts, unknown) ->
      if unknown <> [] then None
      else
        Option.bind (List.assoc_opt context contexts) (fun actions ->
            List.assoc_opt action actions)
  | Error _ -> None
let empty src = Typed.requirements_toml_is_empty (parse src)

let merge_unset base other =
  Typed.into_toml
    (Typed.merge_unset_fields
       (Typed.merge_unset_fields [] ~source:Req.Unknown (parse base))
       ~source:(Req.System_requirements_toml { file = "/req.toml" })
       (parse other))

(* ---------- application / storage / in-app ---------- *)

let () =
  
  check "application_network_defaults_to_enabled_and_denies_unlisted_domains"
    (empty "[application]\n"
    && not (empty "[application.network]\n")
    && T.get_path [ "application"; "network"; "enabled" ]
         (merge_unset "[application.network]\n" "")
       = Some (T.Boolean true)
    (* empty domains map is skipped in the published form *)
    && T.get_path [ "application"; "network"; "domains" ]
         (merge_unset "[application.network]\n" "")
       = None
    && T.get_path [ "application"; "storage" ]
         (merge_unset "[application.network]\n" "")
       = None
    && valid "[application.network.domains]\n'EXAMPLE.com.' = 'deny'\n"
    && merge_unset
         "[application.network.domains]\n'EXAMPLE.com.' = 'deny'\n" ""
       = merge_unset
           "[application.network.domains]\n'example.com' = 'deny'\n" "");
  
  check "application_network_is_preserved_from_each_managed_source"
    (let installation =
       "[application.network.domains]\n'shared.example.com' = 'allow'\n\
        'installed.example.com' = 'allow'\n'blocked.example.com' = 'deny'\n"
     in
     List.for_all
       (fun source ->
         match
           Req.compose_requirements ~hostname:None
             [ { Req.source; contents = installation; base_dir = None } ]
         with
         | Ok (Some req) ->
             Req.field_source req "application" = source
             && T.get_path
                  [ "application"; "network"; "domains"; "blocked.example.com" ]
                  req.Req.raw
                = Some (T.String "deny")
             && T.get_path
                  [ "application"; "network"; "domains"; "shared.example.com" ]
                  req.Req.raw
                = Some (T.String "allow")
             && T.get_path
                  [ "application"; "network"; "domains";
                    "installed.example.com" ]
                  req.Req.raw
                = Some (T.String "allow")
         | _ -> false)
       [
         Req.System_requirements_toml { file = "/tmp/requirements.toml" };
         Req.Mdm_managed_preferences
           { domain = "com.openai.codex"; key = "requirements" };
         Req.Enterprise_managed { id = "workspace"; name = "Workspace policy" };
       ]);

  check "application_network_uses_regular_toml_precedence"
    (let installation =
       "[application.network.domains]\n'shared.example.com' = 'allow'\n\
        'installed.example.com' = 'allow'\n'blocked.example.com' = 'deny'\n"
     in
     let workspace =
       "[application.network.domains]\n'shared.example.com' = 'allow'\n\
        'workspace.example.com' = 'allow'\n'blocked.example.com' = 'allow'\n"
     in
     let merged =
       "[application.network.domains]\n'shared.example.com' = 'allow'\n\
        'installed.example.com' = 'allow'\n'workspace.example.com' = \
        'allow'\n'blocked.example.com' = 'allow'\n"
     in
     let installed_wins =
       "[application.network.domains]\n'shared.example.com' = 'allow'\n\
        'installed.example.com' = 'allow'\n'workspace.example.com' = \
        'allow'\n'blocked.example.com' = 'deny'\n"
     in
     let disabled = "[application.network]\nenabled = false\n" ^ installation in
     let compose2 low high =
       match
         Req.compose_requirements ~hostname:None
           [
             {
               Req.source =
                 Req.Mdm_managed_preferences
                   { domain = "com.openai.codex"; key = "requirements" };
               contents = low;
               base_dir = None;
             };
             {
               Req.source =
                 Req.Enterprise_managed { id = "ws"; name = "Workspace" };
               contents = high;
               base_dir = None;
             };
           ]
       with
       | Ok (Some req) -> Some (Req.requirements_into_toml req)
       | _ -> None
     in
     let domains_of value =
       match value with
       | Some v -> (
           match T.get_path [ "application"; "network"; "domains" ] v with
           | Some (T.Table entries) -> List.sort compare entries
           | _ -> [])
       | None -> []
     in
     let enabled_of value =
       (* typed deserialize defaults enabled to true when the
          network table is present *)
       match
         Option.bind value
           (T.get_path [ "application"; "network"; "enabled" ])
       with
       | Some _ as v -> v
       | None ->
           Option.bind value (T.get_path [ "application"; "network" ])
           |> Option.map (fun _ -> T.Boolean true)
     in
     List.for_all
       (fun (low, high, expected) ->
         domains_of (compose2 low high) = domains_of (Some (parse expected))
         && enabled_of (compose2 low high)
            = enabled_of (Some (parse expected)))
       [
         (installation, workspace, merged);
         (workspace, installation, installed_wins);
         (installation, "[application.network]\nenabled = false\n", disabled);
         (disabled, "[application.network]\nenabled = true\n", installation);
         ("[application.network]\nenabled = false\n", installation, disabled);
         (installation, "[application.network]\n", installation);
         (installation, "", installation);
         ("[application]\n", installation, installation);
         ("[application.network]\n", workspace, workspace);
         ( "[application.network.domains]\n'example.com' = 'allow'\n",
           "[application.network.domains]\n'EXAMPLE.COM.' = 'deny'\n",
           "[application.network.domains]\n'example.com' = 'deny'\n" );
         ( "[application.network.domains]\n'EXAMPLE.COM.' = 'deny'\n",
           "[application.network.domains]\n'example.com' = 'allow'\n",
           "[application.network.domains]\n'example.com' = 'allow'\n" );
       ]);
  check "legacy_application_merge_uses_whole_table_precedence"
    (let installation =
       "[application.network.domains]\n'shared.example.com' = 'allow'\n\
        'installed.example.com' = 'allow'\n'blocked.example.com' = 'deny'\n"
     in
     let workspace =
       "[application.network.domains]\n'shared.example.com' = 'allow'\n\
        'workspace.example.com' = 'allow'\n'blocked.example.com' = 'allow'\n"
     in
     let managed =
       Req.Mdm_managed_preferences
         { domain = "com.openai.codex"; key = "requirements" }
     in
     let cloud =
       Req.Enterprise_managed { id = "workspace"; name = "Workspace policy" }
     in
     List.for_all
       (fun (high, low) ->
         let sourced =
           Typed.merge_unset_fields
             (Typed.merge_unset_fields [] ~source:managed (parse high))
             ~source:cloud (parse low)
         in
         match Typed.field_of sourced "application" with
         | Some (value, source) ->
             source = managed
             && T.get_path [ "network"; "domains" ] value
                = T.get_path [ "application"; "network"; "domains" ]
                    (Typed.into_toml
                       (Typed.merge_unset_fields [] ~source:managed
                          (parse high)))
         | None -> false)
       [
         (installation, workspace);
         (workspace, installation);
         ("[application.network]\nenabled = false\n", installation);
         ("[application]\n", installation);
       ]
     &&
     let sourced =
       Typed.merge_unset_fields
         (Typed.merge_unset_fields [] ~source:managed (parse ""))
         ~source:cloud (parse installation)
     in
     T.get_path
       [ "application"; "network"; "domains"; "blocked.example.com" ]
       (Typed.into_toml sourced)
     = Some (T.String "deny"));
  check "invalid_application_policy_is_rejected_before_layer_overrides"
    (let installation =
       "[application.network.domains]\n'blocked.example.com' = 'deny'\n"
     in
     List.for_all
       (fun (invalid, expected) ->
         invalid_exact invalid expected
         &&
         match
           Req.compose_requirements ~hostname:None
             [
               {
                 Req.source =
                   Req.Enterprise_managed { id = "cloud"; name = "Cloud" };
                 contents = invalid;
                 base_dir = None;
               };
               {
                 Req.source =
                   Req.Mdm_managed_preferences
                     { domain = "com.openai.codex"; key = "requirements" };
                 contents = installation;
                 base_dir = None;
               };
             ]
         with
         | Error e ->
             Req.composition_error_to_string e
             = "failed to parse requirements layer enterprise-managed \
                requirements Cloud (cloud): " ^ expected
         | Ok _ -> false)
       (let domain_msg =
          "application.network.domains requires exact ASCII domain \
           names without URLs, ports, or wildcards"
        in
        [
          ( "[application.network]\nenabled = 'true'\n",
            "invalid type: string \"true\", expected a boolean for \
             `application.network.enabled`" );
          ( "[application.network]\nallowed_domains = ['example.com']\n",
            "unknown field `allowed_domains` in application.network" );
          ( "[application.network.domains]\n'example.com' = 'prompt'\n",
            "unknown variant `prompt` for \
             `application.network.domains.example.com`, expected \
             `allow` or `deny`" );
          ("[application.network.domains]\n'*.example.com' = 'allow'\n",
           domain_msg);
          ( "[application.network.domains]\n'https://example.com' = \
             'allow'\n",
            domain_msg );
          ("[application.network.domains]\n'example.com:443' = 'allow'\n",
           domain_msg);
          ("[application.network.domains]\n'example..com' = 'allow'\n",
           domain_msg);
          ("[application.network.domains]\n' example.com' = 'allow'\n",
           domain_msg);
          ( "[application.network.domains]\n'EXAMPLE.com' = 'allow'\n\
             'example.com.' = 'deny'\n",
            "duplicate application.network domain after normalization: \
             \"example.com.\"" );
        ]));

  check "cloud_bundle_application_network_uses_managed_precedence"
    (match
       Req.compose_requirements ~hostname:None
         [
           {
             Req.source =
               Req.Enterprise_managed { id = "workspace"; name = "Workspace" };
             contents =
               "[application.network.domains]\n\
                'shared.example.com' = 'allow'\n\
                'workspace.example.com' = 'allow'\n\
                'blocked.example.com' = 'allow'\n";
             base_dir = None;
           };
           {
             Req.source =
               Req.Mdm_managed_preferences
                 { domain = "com.openai.codex"; key = "requirements" };
             contents =
               "[application.network.domains]\n\
                'shared.example.com' = 'allow'\n\
                'installed.example.com' = 'allow'\n\
                'blocked.example.com' = 'deny'\n";
             base_dir = None;
           };
         ]
     with
     | Ok (Some req) ->
         let domain name =
           T.get_path [ "application"; "network"; "domains"; name ] req.Req.raw
         in
         domain "blocked.example.com" = Some (T.String "deny")
         && domain "shared.example.com" = Some (T.String "allow")
         && domain "installed.example.com" = Some (T.String "allow")
         && domain "workspace.example.com" = Some (T.String "allow")
     | _ -> false);
  check "workload_grant_routes_are_atomic_managed_requirements"
    (let routes =
       "[[workload_grants]]\nconnection_id = 'ci-read'\n\
        federation_rule_id = 'rule-1'\nworkspace_id = 'workspace-1'\n\
        wif_token_endpoint = 'https://auth.example/token'\n\
        platform_issuer = 'https://platform.example'\n\
        broker_issuer = 'https://broker.example'\n\
        broker_token_endpoint = 'https://broker.example/token'\n\
        partner_issuer = 'https://partner.example'\n"
     in
     let system =
       Req.System_requirements_toml { file = "/tmp/requirements.toml" }
     in
     let cloud =
       Req.Enterprise_managed { id = "workspace"; name = "Workspace policy" }
     in
     let layer source contents : Req.requirements_layer_entry =
       { Req.source; contents; base_dir = None }
     in
     let replace_broker contents =
       let needle = "broker.example" in
       let rec go acc i =
         if i + String.length needle > String.length contents then
           acc ^ String.sub contents i (String.length contents - i)
         else if String.sub contents i (String.length needle) = needle then
           go (acc ^ "new.example") (i + String.length needle)
         else go (acc ^ String.make 1 contents.[i]) (i + 1)
       in
       go "" 0
     in
     let higher = replace_broker routes in
     let malformed =
       String.sub routes 0
         (let needle = "partner_issuer" in
          let rec find i =
            if String.sub routes i (String.length needle) = needle then i
            else find (i + 1)
          in
          find 0)
     in
     not (empty routes)
     && List.for_all
          (fun (policy, expected, source) ->
            match
              Req.compose_requirements ~hostname:None
                [ layer system routes; layer cloud policy ]
            with
            | Ok (Some req) ->
                T.get "workload_grants" req.Req.raw
                = T.get "workload_grants" (parse expected)
                && T.get "application" req.Req.raw = None
                && Req.field_source req "workload_grants" = source
            | _ -> false)
          [
            ("", routes, system);
            (higher, higher, cloud);
            (malformed, malformed, cloud);
            ("workload_grants = 42\n", "workload_grants = 42\n", cloud);
            ("workload_grants = []\n", "workload_grants = []\n", cloud);
          ]);
  check "workload_grants_keep_their_source_and_share_storage_across_snapshots"
    (let system =
       Req.System_requirements_toml { file = "/tmp/requirements.toml" }
     in
     let cloud =
       Req.Enterprise_managed { id = "workspace"; name = "Workspace policy" }
     in
     match
       Req.compose_requirements ~hostname:None
         [
           {
             Req.source = system;
             contents =
               "[application.network.domains]\n\
                'blocked.example.com' = 'deny'\n";
             base_dir = None;
           };
           {
             Req.source = cloud;
             contents =
               "[[workload_grants]]\nconnection_id = 'ci-read'\n\
                federation_rule_id = 'rule-1'\nworkspace_id = 'workspace-1'\n\
                wif_token_endpoint = 'https://auth.example/token'\n\
                platform_issuer = 'https://platform.example'\n\
                broker_issuer = 'https://broker.example'\n\
                broker_token_endpoint = 'https://broker.example/token'\n\
                partner_issuer = 'https://partner.example'\n";
             base_dir = None;
           };
         ]
     with
     | Ok (Some req) ->
         Req.field_source req "application" = system
         && Req.field_source req "workload_grants" = cloud
         && T.get_path
              [ "application"; "network"; "domains"; "blocked.example.com" ]
              req.Req.raw
            = Some (T.String "deny")
         &&
         (match T.get "workload_grants" req.Req.raw with
         | Some (T.Array [ grant ]) ->
             T.get "connection_id" grant = Some (T.String "ci-read")
             && T.get "broker_issuer" grant
                = Some (T.String "https://broker.example")
         | _ -> false)
     | _ -> false);
  
  check "workload_grants_keep_the_strict_application_table_unchanged"
    (let shared =
       "[application.network.domains]\n'blocked.example.com' = 'deny'\n\
        [[workload_grants]]\nconnection_id = 'ci-read'\n\
        federation_rule_id = 'rule-1'\nworkspace_id = 'workspace-1'\n\
        wif_token_endpoint = 'https://auth.example/token'\n\
        platform_issuer = 'https://platform.example'\n\
        broker_issuer = 'https://broker.example'\n\
        broker_token_endpoint = 'https://broker.example/token'\n\
        partner_issuer = 'https://partner.example'\n"
     in
     valid shared
     && (match
           Req.compose_requirements ~hostname:None
             [
               {
                 Req.source =
                   Req.Enterprise_managed
                     { id = "workspace"; name = "Workspace" };
                 contents = shared;
                 base_dir = None;
               };
             ]
         with
        | Ok (Some req) ->
            T.get_path
              [ "application"; "network"; "domains"; "blocked.example.com" ]
              req.Req.raw
            = Some (T.String "deny")
            && T.get "workload_grants" req.Req.raw
               = Some
                   (T.Array
                      [
                        T.Table
                          [
                            ("connection_id", T.String "ci-read");
                            ("federation_rule_id", T.String "rule-1");
                            ("workspace_id", T.String "workspace-1");
                            ( "wif_token_endpoint",
                              T.String "https://auth.example/token" );
                            ( "platform_issuer",
                              T.String "https://platform.example" );
                            ( "broker_issuer",
                              T.String "https://broker.example" );
                            ( "broker_token_endpoint",
                              T.String "https://broker.example/token" );
                            ( "partner_issuer",
                              T.String "https://partner.example" );
                          ];
                      ])
            && T.get_path [ "application"; "workload_grants" ] req.Req.raw
               = None
        | _ -> false)
     && not
          (valid
             "[[application.workload_grants]]\nconnection_id = 'ci-read'\n"));

  check "storage_requirements_project_and_protect_only_managed_settings"
    (let req =
       match
         Req.compose_requirements ~hostname:None
           [
             {
               Req.source = Req.Unknown;
               contents =
                 "[application.storage]\n\
                  default_project_parent = '/srv/projects'\n\
                  projectless_workspace_root = '/srv/scratch'\n";
               base_dir = None;
             };
           ]
       with
       | Ok (Some req) -> req
       | _ -> failwith "storage requirements compose"
     in
     let config =
       Req.apply_exact_to_config req
         (parse
            "[desktop]\ndefaultProjectParent = 'local'\n\
             projectlessWorkspaceRoot = 'local'\nlocaleOverride = 'fr-FR'\n")
     in
     T.get_path [ "desktop"; "defaultProjectParent" ] config
     = Some (T.String "/srv/projects")
     && T.get_path [ "desktop"; "projectlessWorkspaceRoot" ] config
        = Some (T.String "/srv/scratch")
     && T.get_path [ "desktop"; "localeOverride" ] config
        = Some (T.String "fr-FR")
     && List.for_all
          (fun (segments, expected) ->
            Req.exact_requirement_for_config_path req segments = expected)
          [
            ([], Some "desktop.defaultProjectParent");
            ([ "desktop" ], Some "desktop.defaultProjectParent");
            ( [ "desktop"; "defaultProjectParent" ],
              Some "desktop.defaultProjectParent" );
            ( [ "desktop"; "projectlessWorkspaceRoot" ],
              Some "desktop.projectlessWorkspaceRoot" );
            ([ "desktop"; "localeOverride" ], None);
            ([ "model" ], None);
          ]
     && not
          (empty
             "[application.storage]\ndefault_project_parent = '/srv'\n"));

  check "storage_requirements_reject_relative_paths_and_non_path_values"
    (List.for_all
       (fun (contents, expected) -> invalid_exact contents expected)
       [
         ( "[application.storage]\ndefault_project_parent = 'relative'\n",
           "application.storage.default_project_parent must be an \
            absolute path" );
         ( "[application.storage]\nprojectless_workspace_root = \
            'relative'\n",
           "application.storage.projectless_workspace_root must be an \
            absolute path" );
         ( "[application.storage]\ndefault_project_parent = false\n",
           "invalid type: boolean `false`, expected a string for \
            `application.storage.default_project_parent`" );
         ( "[application.storage]\ndefault_project_parent = \
            '${HOME}/Codex'\n",
           "application.storage.default_project_parent must be an \
            absolute path" );
       ]
     && valid
          "[application.storage]\ndefault_project_parent = '/srv/codex'\n");
  check "storage_requirements_reject_unknown_keys"
    (List.for_all
       (fun key ->
         match
           Typed.validate_requirements_toml
             (parse ("[application.storage]\n" ^ key ^ " = 'ignored'\n"))
         with
         | Error e ->
             e = "unknown field `" ^ key ^ "` in application.storage"
         | Ok () -> false)
       [ "default_project_parrent"; "projectless_workspace_rot" ]);

  check "cloud_storage_layers_preserve_independent_fields_and_precedence"
    (let layer id contents : Req.requirements_layer_entry =
       {
         Req.source = Req.Enterprise_managed { id; name = id };
         contents;
         base_dir = None;
       }
     in
     let storage_of layers =
       match Req.compose_requirements ~hostname:None layers with
       | Ok (Some req) ->
           ( T.get_path [ "application"; "network"; "enabled" ] req.Req.raw,
             T.get_path
               [ "application"; "storage"; "default_project_parent" ]
               req.Req.raw,
             T.get_path
               [ "application"; "storage"; "projectless_workspace_root" ]
               req.Req.raw )
       | _ -> (None, None, None)
     in
     (* bundle order high,low reverses into merge order low,high *)
     let layers =
       [
         layer "low"
           "[application.storage]\ndefault_project_parent = '/srv/home'\n\
            projectless_workspace_root = '/srv/chats'\n";
         layer "high"
           "[application.network]\nenabled = false\n\
            [application.storage]\ndefault_project_parent = '/srv/projects'\n";
       ]
     in
     storage_of layers
     = ( Some (T.Boolean false),
         Some (T.String "/srv/projects"),
         Some (T.String "/srv/chats") )
     && storage_of
          (layers
          @ [
              {
                Req.source = Req.Unknown;
                contents =
                  "[application.storage]\n\
                   default_project_parent = '/srv/local'\n";
                base_dir = None;
              };
            ])
        = ( Some (T.Boolean false),
            Some (T.String "/srv/local"),
            Some (T.String "/srv/chats") ));


  check "import_requirement_preserves_unset_and_explicit_values"
    (List.for_all
       (fun (contents, expected_table, expected_value) ->
         valid contents
         && empty contents = (expected_value = None)
         && (match T.get "in_app_browser" (parse contents) with
            | None -> not expected_table
            | Some table ->
                expected_table
                && T.get "allow_external_browser_settings_import" table
                   = Option.map (fun b -> T.Boolean b) expected_value))
       [
         ("", false, None);
         ("[in_app_browser]\n", true, None);
         ( "[in_app_browser]\n\
            allow_external_browser_settings_import = true\n",
           true, Some true );
         ( "[in_app_browser]\n\
            allow_external_browser_settings_import = false\n",
           true, Some false );
       ]);
  check "import_requirement_uses_normal_managed_toml_precedence"
    (let empty_table = "[in_app_browser]\n" in
     let deny =
       "[in_app_browser]\nallow_external_browser_settings_import = false\n"
     in
     let allow =
       "[in_app_browser]\nallow_external_browser_settings_import = true\n"
     in
     let source id =
       Req.Enterprise_managed { id; name = "Layer " ^ id }
     in
     let layer id contents : Req.requirements_layer_entry =
       { Req.source = source id; contents; base_dir = None }
     in
     let composed low high =
       match
         Req.compose_requirements ~hostname:None
           [ layer "low" low; layer "high" high ]
       with
       | Ok (Some req) ->
           T.get_path
             [ "in_app_browser"; "allow_external_browser_settings_import" ]
             req.Req.raw
       | Ok None -> None
       | Error _ -> Some (T.String "error")
     in
     composed "" empty_table = None
     && composed deny "" = Some (T.Boolean false)
     && composed deny empty_table = Some (T.Boolean false)
     && composed deny allow = Some (T.Boolean true)
     && composed allow deny = Some (T.Boolean false)
     &&
     match Req.compose_requirements ~hostname:None [ layer "managed" deny ] with
     | Ok (Some req) ->
         Req.field_source req "in_app_browser" = source "managed"
         && T.get_path
              [ "in_app_browser"; "allow_external_browser_settings_import" ]
              req.Req.raw
            = Some (T.Boolean false)
     | _ -> false);
  check "legacy_merge_uses_whole_table_precedence"
    (let empty_table = "[in_app_browser]\n" in
     let deny =
       "[in_app_browser]\nallow_external_browser_settings_import = false\n"
     in
     let allow =
       "[in_app_browser]\nallow_external_browser_settings_import = true\n"
     in
     let high_source = Req.Unknown in
     let low_source =
       Req.System_requirements_toml { file = "/req.toml" }
     in
     List.for_all
       (fun (high, low, expected, expected_source) ->
         let sourced =
           Typed.merge_unset_fields
             (Typed.merge_unset_fields [] ~source:high_source (parse high))
             ~source:low_source (parse low)
         in
         match Typed.field_of sourced "in_app_browser" with
         | Some (value, source) ->
             source = expected_source
             && T.get "allow_external_browser_settings_import" value
                = T.get_path
                    [ "in_app_browser";
                      "allow_external_browser_settings_import" ]
                    (parse expected)
             && T.get_path
                  [ "in_app_browser";
                    "allow_external_browser_settings_import" ]
                  (Typed.into_toml sourced)
                = T.get_path
                    [ "in_app_browser";
                      "allow_external_browser_settings_import" ]
                    (parse expected)
         | None -> expected = "")
       [
         (empty_table, deny, empty_table, high_source);
         ("", allow, allow, low_source);
         (deny, allow, deny, high_source);
         (allow, deny, allow, high_source);
       ]);
  check "invalid_import_requirement_is_rejected_even_when_overridden"
    (let allow =
       "[in_app_browser]\nallow_external_browser_settings_import = true\n"
     in
     List.for_all
       (fun (invalid, unexpected) ->
         let contents =
           "[in_app_browser]\nallow_external_browser_settings_import = "
           ^ invalid ^ "\n"
         in
         (match Typed.validate_requirements_toml (parse contents) with
         | Error e ->
             e
             = "invalid type: " ^ unexpected
               ^ ", expected a boolean for \
                  `in_app_browser.allow_external_browser_settings_import`"
         | Ok () -> false)
         &&
         match
           Req.compose_requirements ~hostname:None
             [
               {
                 Req.source =
                   Req.Enterprise_managed { id = "invalid"; name = "Invalid" };
                 contents;
                 base_dir = None;
               };
               {
                 Req.source =
                   Req.Enterprise_managed { id = "higher"; name = "Higher" };
                 contents = allow;
                 base_dir = None;
               };
             ]
         with
         | Error e ->
             Req.composition_error_to_string e
             = "failed to parse requirements layer enterprise-managed \
                requirements Invalid (invalid): invalid type: "
               ^ unexpected
               ^ ", expected a boolean for \
                  `in_app_browser.allow_external_browser_settings_import`"
         | Ok _ -> false)
       [
         ("'false'", "string \"false\"");
         ("1", "integer `1`");
         ("[]", "sequence");
         ("{}", "map");
       ])


(* ---------- browser/computer/bedrock ---------- *)

let () =

  check "webmcp_requirements_preserve_explicit_values_and_omission"
    (List.for_all
       (fun (contents, expected_table, expected_value, expected_empty) ->
         valid contents
         && empty contents = expected_empty
         && (match T.get "browser_use" (parse contents) with
            | None -> not expected_table
            | Some table ->
                expected_table
                && T.get "allow_webmcp" table
                   = Option.map (fun b -> T.Boolean b) expected_value))
       [
         ("", false, None, true);
         ("[browser_use]\n", true, None, true);
         ("[browser_use]\nallow_webmcp = true\n", true, Some true, false);
         ("[browser_use]\nallow_webmcp = false\n", true, Some false, false);
       ]);

  check "webmcp_requirements_reject_non_booleans"
    (List.for_all
       (fun (value, unexpected) ->
         match
           Typed.validate_requirements_toml
             (parse ("[browser_use]\nallow_webmcp = " ^ value ^ "\n"))
         with
         | Error e ->
             e
             = "invalid type: " ^ unexpected
               ^ ", expected a boolean for `browser_use.allow_webmcp`"
         | Ok () -> false)
       [ ("\"true\"", "string \"true\""); ("1", "integer `1`"); ("[]", "sequence") ]
     && valid "[browser_use]\nallow_webmcp = true\n"
     && valid "[browser_use]\nallow_webmcp = false\n"
     && invalid_exact "browser_use = true\n"
          "invalid type: boolean `true`, expected a table for `browser_use`"
     && List.for_all
          (fun key ->
            invalid_exact
              ("[browser_use]\n" ^ key ^ " = 'yes'\n")
              ("invalid type: string \"yes\", expected a boolean for \
                `browser_use." ^ key ^ "`"))
          [
            "bypass_network_sandbox_policy";
            "allow_history_access";
            "disable_auto_review";
            "allow_global_persistent_approval";
          ]
     && List.for_all valid
          [
            "[browser_use]\nbypass_network_sandbox_policy = true\n";
            "[browser_use]\nallow_history_access = false\n";
            "[browser_use]\ndisable_auto_review = true\n";
            "[browser_use]\nallow_global_persistent_approval = false\n";
            "[browser_use.future_subtable]\nx = 1\n";
          ]);

  check "extension_headers_preserve_templates_and_explicit_disablement"
    (let empty_src = "[browser_use.extension]\nrequest_headers = []\n" in
     let templated =
       "[browser_use.extension]\nrequest_headers = [{name = \
        'x-browser-agent', value = 'ChatGPT/{{session_id}}'}]\n"
     in
     valid empty_src && not (empty empty_src)
     && T.get_path [ "browser_use"; "extension"; "request_headers" ]
          (parse empty_src)
        = Some (T.Array [])
     && valid templated && not (empty templated)
     && T.get_path [ "browser_use"; "extension"; "request_headers" ]
          (parse templated)
        = Some
            (T.Array
               [
                 T.Table
                   [
                     ("name", T.String "x-browser-agent");
                     ("value", T.String "ChatGPT/{{session_id}}");
                   ];
               ]));
  check "extension_headers_reject_malformed_entries"
    (List.for_all
       (fun (value, expected) ->
         invalid_exact
           ("[browser_use.extension]\nrequest_headers = " ^ value ^ "\n")
           expected)
       (let entry_msg =
          "browser_use.extension.request_headers entries require \
           nonempty name and string value"
        in
        [
          ( "true",
            "invalid type: boolean `true`, expected a list for `browser_use.extension.request_headers`" );
          ("[{ name = 'x-test' }]", entry_msg);
          ("[{ name = 'x-test', value = 1 }]", entry_msg);
          ("[{ name = 'x-test', value = 'ok', typo = true }]", entry_msg);
        ])
     && valid
          "[browser_use.extension]\n\
           request_headers = [{ name = 'x-test', value = 'ok' }]\n");
  check "extension_headers_remain_scoped_to_extension"
    (let extension =
       "[browser_use.extension]\n\
        request_headers = [{ name = 'x-extension', \
        value = '{{session_id}}' }]\n"
     in
     let other =
       "[browser_use.iab]\n\
        request_headers = [{ name = 'x-iab', value = 'future' }]\n"
     in
     valid extension && valid other
     && T.get_path [ "browser_use"; "extension"; "request_headers" ]
          (parse (extension ^ other))
        = T.get_path [ "browser_use"; "extension"; "request_headers" ]
            (parse extension)
     && merge_unset (extension ^ other) "" = merge_unset extension ""
     && empty other && empty "[browser_use.extension]\n"
     && not (empty extension));
  check "request_header_debug_redacts_values_in_parent_requirements"
    (let requirements =
       parse
         "[browser_use.extension]\n\
          request_headers = [{ name = 'x-company-token', \
          value = 'private-header-token' }]\n"
     in
     let header =
       match
         T.get_path [ "browser_use"; "extension"; "request_headers" ]
           requirements
       with
       | Some (T.Array [ header ]) -> header
       | _ -> T.Table []
     in
     T.get "value" header = Some (T.String "private-header-token")
     && Typed.request_header_debug header
        = "RequestHeaderToml { name: \"x-company-token\", \
           value: \"[REDACTED]\" }"
     && Typed.requirements_toml_debug requirements
        = "\n[browser_use]\n\n[browser_use.extension]\n\
           \n[[browser_use.extension.request_headers]]\n\
           name = \"x-company-token\"\nvalue = \"[REDACTED]\"\n");
  check "browser_use_origin_policies_round_trip"
    (let config =
       parse
         "[browser_use]\nallow_history_access = true\n\
          [browser_use.default_origin_policy]\naccess = 'deny'\n\
          downloads = 'allow'\nuploads = 'deny'\nfull_cdp_access = 'allow'\n\
          [browser_use.origins.'https://example.com']\naccess = 'allow'\n\
          downloads = 'deny'\nuploads = 'allow'\nfull_cdp_access = 'deny'\n"
     in
     (match Ty.decode config with
     | Ok cfg -> cfg.Ty.raw = config
     | Error _ -> false)
     && T.get_path [ "browser_use"; "allow_history_access" ] config
        = Some (T.Boolean true)
     && List.for_all
          (fun (path, expected) ->
            T.get_path path config = Some (T.String expected))
          [
            ([ "browser_use"; "default_origin_policy"; "access" ], "deny");
            ( [ "browser_use"; "default_origin_policy"; "downloads" ],
              "allow" );
            ([ "browser_use"; "default_origin_policy"; "uploads" ], "deny");
            ( [ "browser_use"; "default_origin_policy"; "full_cdp_access" ],
              "allow" );
            ( [ "browser_use"; "origins"; "https://example.com"; "access" ],
              "allow" );
            ( [ "browser_use"; "origins"; "https://example.com"; "downloads" ],
              "deny" );
            ( [ "browser_use"; "origins"; "https://example.com"; "uploads" ],
              "allow" );
            ( [
                "browser_use"; "origins"; "https://example.com";
                "full_cdp_access";
              ],
              "deny" );
          ]
     && parse (T.to_string config) = config
     && (match Ty.decode (parse (T.to_string config)) with
        | Ok cfg -> cfg.Ty.raw = config
        | Error _ -> false)
     && (match
           Ty.decode
             (parse
                "[browser_use.default_origin_policy]\naccess = 'maybe'\n")
         with
        | Error e ->
            e.Ty.path = [ "browser_use"; "default_origin_policy"; "access" ]
            && e.Ty.message
               = "unknown variant `maybe`, expected `allow` or `deny`"
        | Ok _ -> false)
     && List.for_all
          (fun (src, expected) -> invalid_exact src expected)
          [
            ( "[browser_use.origins.'https://example.com']\n\
               access = 'maybe'\n",
              "unknown variant `maybe` for \
               `browser_use.origins.https://example.com.access`, \
               expected `allow` or `deny`" );
            ( "[browser_use.default_origin_policy]\ndownloads = 1\n",
              "invalid type: integer `1`, expected a string for \
               `browser_use.default_origin_policy.downloads`" );
            ( "[browser_use.default_origin_policy]\n\
               access_approval_lifetime = 1\n",
              "invalid type: integer `1`, expected a string for \
               `browser_use.default_origin_policy.access_approval_lifetime`" );
          ]
     && valid
          "[browser_use.default_origin_policy]\nfuture_key = 'x'\n");
  check "computer_use_config_round_trips"
    (let config =
       parse
         "[computer_use]\ndefault_app_access = 'deny'\n\
          [computer_use.macos.bundle_ids]\n'com.apple.Safari' = 'allow'\n\
          [computer_use.windows.aumids]\n\
          'Microsoft.Paint_8wekyb3d8bbwe!App' = 'deny'\n\
          [[computer_use.windows.exes]]\npublisher_name = 'CN=Google LLC'\n\
          product_name = 'Google Chrome'\nbinary_name = 'chrome.exe'\n\
          access = 'allow'\n"
     in
     (match Ty.decode config with
     | Ok cfg -> cfg.Ty.raw = config
     | Error _ -> false)
     && T.get_path [ "computer_use"; "default_app_access" ] config
        = Some (T.String "deny")
     && T.get_path
          [ "computer_use"; "macos"; "bundle_ids"; "com.apple.Safari" ]
          config
        = Some (T.String "allow")
     && T.get_path
          [
            "computer_use"; "windows"; "aumids";
            "Microsoft.Paint_8wekyb3d8bbwe!App";
          ]
          config
        = Some (T.String "deny")
     &&
     (match T.get_path [ "computer_use"; "windows"; "exes" ] config with
     | Some (T.Array [ exe ]) ->
         T.get "publisher_name" exe = Some (T.String "CN=Google LLC")
         && T.get "product_name" exe = Some (T.String "Google Chrome")
         && T.get "binary_name" exe = Some (T.String "chrome.exe")
         && T.get "access" exe = Some (T.String "allow")
     | _ -> false)
     && parse (T.to_string config) = config);

  check "runtime_provider_accepts_aws_profile_and_region_overrides"
    (let config =
       parse
         "[model_providers.amazon-bedrock-runtime.aws]\n\
          profile = 'runtime-profile'\nregion = 'us-west-2'\n"
     in
     (match T.get_path [ "model_providers"; "amazon-bedrock-runtime" ] config with
     | Some provider -> (
         match Prov.decode_provider provider with
         | Ok decoded ->
             (match decoded.Prov.aws with
             | Some aws ->
                 aws.Prov.profile = Some "runtime-profile"
                 && aws.Prov.region = Some "us-west-2"
                 && aws.Prov.credential_export = None
                 && aws.Prov.auth_refresh = None
             | None -> false)
             && Surface.bedrock_provider_valid
                  ~provider_id:"amazon-bedrock-runtime"
                  ~aws_profile:(Some "runtime-profile")
         | Error _ -> false)
     | None -> false));

  check "custom_provider_still_rejects_aws_auth"
    (match
       Ty.decode
         (parse
            "[model_providers.custom]\nname = 'Custom'\n\
             [model_providers.custom.aws]\nregion = 'us-west-2'\n")
     with
     | Error e ->
         e.Ty.path = [ "model_providers" ]
         && e.Ty.message
            = "model_providers.custom: provider aws is only supported \
               for `amazon-bedrock` or `amazon-bedrock-runtime`"
     | Ok _ -> false)

(* ---------- guardian ---------- *)

let () =
  let _catalog =
    {
      Surface.scoring_enabled = true;
      computer_use_review_required = false;
      synchronous = true;
    }
  in

  check "explicit_catalog_policy_preserves_precedence_over_the_legacy_switch"
    (let catalog =
       Guardian.policy_of_fields
         [ ("computer_use", "adaptive"); ("shell", "disabled") ]
     in
     List.for_all
       (fun legacy ->
         List.for_all
           (fun _managed_feature ->
             (* feature_requirements guardianv2 does not constrain a
                catalog policy; reviewer allowlist is unconstrained *)
             Guardian.resolve (Guardian.loader_new (Some legacy))
               ~catalog:(Some catalog) ~model_present:true
               ~node_repl_auto_review_required:false
               ~reviewer_can_set:(fun _ -> true)
               ~auto_review_required:false
             = catalog)
           [ None; Some false; Some true ])
       [
         Guardian.Legacy_enabled false;
         Guardian.Legacy_config
           {
             Guardian.enabled = Some false;
             computer_use_only = None;
             sandboxed_exec_commands = None;
           };
       ]
     && Guardian.resolve
          (Guardian.loader_new (Some (Guardian.Legacy_enabled false)))
          ~catalog:(Some catalog) ~model_present:true
          ~node_repl_auto_review_required:false
          ~reviewer_can_set:(fun _ -> true) ~auto_review_required:false
        = catalog);
  check "legacy_scope_applies_only_to_models_without_catalog_policy"
    (let loader =
       Guardian.loader_new
         (Some
            (Guardian.Legacy_config
               {
                 Guardian.enabled = Some true;
                 computer_use_only = Some false;
                 sandboxed_exec_commands = Some true;
               }))
     in
     let expected =
       {
         Guardian.computer_use = Some Guardian.Adaptive;
         shell = Some Guardian.Adaptive;
         file_changes = Some Guardian.Adaptive;
         mcp = Some Guardian.Adaptive;
         network = Some Guardian.Adaptive;
         permissions = Some Guardian.Adaptive;
         other_tools = Guardian.Adaptive;
         unscored_action = Guardian.Age_score;
         initial_cua_call = Some false;
         sandboxed_exec_commands = Some true;
       }
     in
     let resolve catalog reviewer_can_set =
       Guardian.resolve loader ~catalog ~model_present:(catalog <> None)
         ~node_repl_auto_review_required:false ~reviewer_can_set
         ~auto_review_required:false
     in
     resolve None (fun _ -> true) = expected
     &&
     let catalog =
       Guardian.policy_of_fields [ ("computer_use", "adaptive") ]
     in
     resolve (Some catalog) (fun _ -> true) = catalog
     && List.for_all
          (fun allowed ->
            let restricted reviewer = reviewer = allowed in
            List.for_all
              (fun catalog ->
                let base = resolve catalog (fun _ -> true) in
                resolve catalog restricted = Guardian.disable_scoring base
                && resolve catalog (fun _ -> true) = base)
              [ None; Some catalog ])
          [ "auto_review"; "user" ]);

  check "required_models_preserve_cua_allowance_and_disable_all_tools_scoring"
    (List.for_all
       (fun legacy ->
         let loader = Guardian.loader_new (Some legacy) in
         let ordinary =
           Guardian.resolve loader ~catalog:None ~model_present:false
             ~node_repl_auto_review_required:false
             ~reviewer_can_set:(fun _ -> true) ~auto_review_required:false
         in
         let expected =
           let disabled = Guardian.disable_scoring ordinary in
           if Guardian.allows_initial_cua_call ordinary then
             { disabled with Guardian.computer_use = ordinary.computer_use }
           else disabled
         in
         Guardian.auto_review_required_for_model
           ~protected_models:[ "protected-model" ]
           "provider/protected-model"
         && Guardian.constrain_policy ~reviewer_can_set:(fun _ -> true)
              ~auto_review_required:true ordinary
            = expected)
       [
         Guardian.Legacy_enabled true;
         Guardian.Legacy_config
           {
             Guardian.enabled = Some true;
             computer_use_only = Some false;
             sandboxed_exec_commands = None;
           };
       ]);
  check "legacy_cua_opt_in_and_disabled_feature_preserve_scoring_behavior"
    (List.for_all
       (fun (enabled, required) ->
         let resolved =
           Surface.guardian_resolve ~catalog_policy:None
             ~legacy_enabled:enabled ~model_required:required
             ~cua_opt_in:true ~feature_enabled:enabled
         in
         resolved.Surface.scoring_enabled = (enabled && required)
         && resolved.Surface.computer_use_review_required)
       [ (true, true); (true, false); (false, true); (false, false) ])

(* ---------- hooks ---------- *)

let () =

  check "hooks_file_deserializes_existing_json_shape"
    (match
       Hooks.decode_hooks_file_json
         [
           ( "description",
             Hooks.Json_string
               "Optional stop-time review gate for Codex Companion." );
           ( "hooks",
             Hooks.Json_object
               [
                 ( "PreToolUse",
                   Hooks.Json_array
                     [
                       Hooks.Json_object
                         [
                           ("matcher", Hooks.Json_string "^Bash$");
                           ( "hooks",
                             Hooks.Json_array
                               [
                                 Hooks.Json_object
                                   [
                                     ("type", Hooks.Json_string "command");
                                     ( "command",
                                       Hooks.Json_string "python3 /tmp/pre.py"
                                     );
                                     ("timeout", Hooks.Json_int 10L);
                                     ( "statusMessage",
                                       Hooks.Json_string "checking" );
                                     ( "additionalContextLimit",
                                       Hooks.Json_int 4096L );
                                   ];
                               ] );
                         ];
                     ] );
               ] );
         ]
     with
    | Ok file ->
        file.Hooks.description
        = Some "Optional stop-time review gate for Codex Companion."
        && Hooks.groups_for file.Hooks.hooks "PreToolUse"
           = [
               {
                 Hooks.matcher = Some "^Bash$";
                 hooks =
                   [
                     Hooks.Command
                       {
                         command = "python3 /tmp/pre.py";
                         command_windows = None;
                         timeout_sec = Some 10L;
                         async_ = false;
                         status_message = Some "checking";
                         on_failure = None;
                         include_workspace_roots = false;
                         additional_context_limit = Some 4096;
                       };
                   ];
               };
             ]
        && Hooks.handler_count file.Hooks.hooks = 1
    | Error _ -> false);


  check "hooks_file_deserializes_mcp_tool_handler_with_json_inputs"
    (match
       Hooks.decode_hooks_file_json
         [
           ( "hooks",
             Hooks.Json_object
               [
                 ( "PostToolUse",
                   Hooks.Json_array
                     [
                       Hooks.Json_object
                         [
                           ("matcher", Hooks.Json_string "Write|Edit");
                           ( "hooks",
                             Hooks.Json_array
                               [
                                 Hooks.Json_object
                                   [
                                     ("type", Hooks.Json_string "mcp_tool");
                                     ("server", Hooks.Json_string "security");
                                     ("tool", Hooks.Json_string "scan");
                                     ( "input",
                                       Hooks.Json_object
                                         [
                                           ( "file_path",
                                             Hooks.Json_string
                                               "${tool_input.file_path}" );
                                           ( "include_ignored",
                                             Hooks.Json_bool false );
                                         ] );
                                     ("timeout", Hooks.Json_int 30L);
                                     ( "statusMessage",
                                       Hooks.Json_string "Scanning file" );
                                   ];
                               ] );
                         ];
                     ] );
               ] );
         ]
     with
    | Ok file -> (
        match Hooks.groups_for file.Hooks.hooks "PostToolUse" with
        | [ group ] ->
            group.Hooks.matcher = Some "Write|Edit"
            && group.Hooks.hooks
               = [
                   Hooks.Mcp_tool
                     {
                       server = "security";
                       tool = "scan";
                       input =
                         [
                           ( "file_path",
                             Hooks.Json_string "${tool_input.file_path}" );
                           ("include_ignored", Hooks.Json_bool false);
                         ];
                       timeout_sec = Some 30L;
                       status_message = Some "Scanning file";
                       on_failure = None;
                       include_workspace_roots = false;
                       additional_context_limit = None;
                     };
                 ]
        | _ -> false)
    | Error _ -> false);


  check "hooks_file_rejects_mcp_tool_handler_with_null_input"
    (List.for_all
       (fun input ->
         match
           Hooks.decode_hooks_file_json
             [
               ( "hooks",
                 Hooks.Json_object
                   [
                     ( "PostToolUse",
                       Hooks.Json_array
                         [
                           Hooks.Json_object
                             [
                               ( "hooks",
                                 Hooks.Json_array
                                   [
                                     Hooks.Json_object
                                       [
                                         ("type", Hooks.Json_string "mcp_tool");
                                         ("server", Hooks.Json_string "security");
                                         ("tool", Hooks.Json_string "scan");
                                         ("input", input);
                                       ];
                                   ] );
                             ];
                         ] );
                   ] );
             ]
         with
         | Error e -> e = "MCP hook input must be representable as TOML"
         | Ok _ -> false)
       [
         Hooks.Json_object [ ("optional", Hooks.Json_null) ];
         Hooks.Json_object
           [
             ( "metadata",
               Hooks.Json_object [ ("optional", Hooks.Json_null) ] );
           ];
         Hooks.Json_object
           [ ("values", Hooks.Json_array [ Hooks.Json_null ]) ];
       ]);


  check "hooks_file_rejects_events_outside_hooks_object"
    ((match
       Hooks.decode_hooks_file_json
         [
           ( "SessionStart",
             Hooks.Json_array
               [
                 Hooks.Json_object
                   [
                     ( "hooks",
                       Hooks.Json_array
                         [
                           Hooks.Json_object
                             [
                               ("type", Hooks.Json_string "command");
                               ( "command",
                                 Hooks.Json_string
                                   "python3 /tmp/session_start.py" );
                             ];
                         ] );
                   ];
               ] );
         ]
     with
     | Error e -> e = "unknown field `SessionStart`"
     | Ok _ -> false)
    (* round 24: HookHandlerConfig / HooksFile JSON null and
       duplicate-field exactness -- only Option fields accept
       null; plain bool / Vec / required String / the hooks table
       itself reject it, and commandWindows + command_windows
       together are a duplicate-field error *)
    && (let handler fields = Hooks.decode_handler_json fields in
        let cmd extra =
          handler
            (("type", Hooks.Json_string "command")
            :: ("command", Hooks.Json_string "x") :: extra)
        in
        let mcp extra =
          handler
            (("type", Hooks.Json_string "mcp_tool")
            :: ("server", Hooks.Json_string "s")
            :: ("tool", Hooks.Json_string "t") :: extra)
        in
        List.for_all
          (fun (result, message) -> result = Error message)
          [
            ( cmd
                [
                  ("commandWindows", Hooks.Json_string "y");
                  ("command_windows", Hooks.Json_string "z");
                ],
              "duplicate field `commandWindows`" );
            ( cmd
                [
                  ("commandWindows", Hooks.Json_null);
                  ("command_windows", Hooks.Json_string "z");
                ],
              "duplicate field `commandWindows`" );
            ( cmd [ ("async", Hooks.Json_null) ],
              "invalid type: unit value, expected a boolean for key `async`" );
            ( cmd [ ("includeWorkspaceRoots", Hooks.Json_null) ],
              "invalid type: unit value, expected a boolean for key \
               `includeWorkspaceRoots`" );
            ( handler
                [
                  ("type", Hooks.Json_string "command");
                  ("command", Hooks.Json_null);
                ],
              "invalid type: unit value, expected a string for key `command`" );
            ( handler [ ("command", Hooks.Json_string "x") ],
              "missing field `type`" );
            ( handler [ ("type", Hooks.Json_null) ],
              "invalid type: unit value, expected a string for key `type`" );
            ( handler [ ("type", Hooks.Json_int 7L) ],
              "invalid type: integer `7`, expected a string for key `type`" );
            ( mcp [ ("input", Hooks.Json_null) ],
              "invalid type: unit value, expected a map for key `input`" );
            ( mcp [ ("input", Hooks.Json_array []) ],
              "invalid type: sequence, expected a map for key `input`" );
            ( handler
                [
                  ("type", Hooks.Json_string "mcp_tool");
                  ("server", Hooks.Json_null);
                  ("tool", Hooks.Json_string "t");
                ],
              "invalid type: unit value, expected a string for key `server`" );
          ]
        && List.for_all
             (fun (result, message) -> result = Error message)
             [
            ( Hooks.decode_hooks_file_json [ ("hooks", Hooks.Json_null) ],
              "invalid type: unit value, expected struct HookEventsToml for \
               key `hooks`" );
            ( Hooks.decode_hooks_file_json
                [
                  ( "hooks",
                    Hooks.Json_object
                      [ ("PreToolUse", Hooks.Json_null) ] );
                ],
              "invalid type: unit value, expected a sequence for key `PreToolUse`" );
            ( Hooks.decode_hooks_file_json
                [
                  ( "hooks",
                    Hooks.Json_object
                      [
                        ( "PreToolUse",
                          Hooks.Json_array
                            [
                              Hooks.Json_object
                                [ ("hooks", Hooks.Json_null) ];
                            ] );
                      ] );
                ],
              "invalid type: unit value, expected a sequence for key `hooks`" );
          ]
        && List.for_all
             (fun result -> Result.is_ok result)
             [
               cmd [ ("commandWindows", Hooks.Json_null) ];
               cmd [ ("command_windows", Hooks.Json_null) ];
               cmd [ ("timeout", Hooks.Json_null) ];
               cmd [ ("statusMessage", Hooks.Json_null) ];
               cmd [ ("onFailure", Hooks.Json_null) ];
               cmd [ ("additionalContextLimit", Hooks.Json_null) ];
               mcp [];
             ]
        && List.for_all
             (fun result -> Result.is_ok result)
             [
               Hooks.decode_hooks_file_json
                 [ ("description", Hooks.Json_null) ];
               Hooks.decode_hooks_file_json
                 [
                   ( "hooks",
                     Hooks.Json_object
                       [
                         ( "PreToolUse",
                           Hooks.Json_array
                             [
                               Hooks.Json_object
                                 [ ("matcher", Hooks.Json_null) ];
                             ] );
                       ] );
                 ];
             ]
        (* snake_case / unknown events inside the hooks object are
           dropped by the flatten struct, ill-typed or not *)
        && (match
              Hooks.decode_hooks_file_json
                [
                  ( "hooks",
                    Hooks.Json_object
                      [
                        ("pre_tool_use", Hooks.Json_string "bogus");
                        ( "session_start",
                          Hooks.Json_array
                            [
                              Hooks.Json_object
                                [
                                  ( "hooks",
                                    Hooks.Json_array
                                      [
                                        Hooks.Json_object
                                          [
                                            ( "type",
                                              Hooks.Json_string "command" );
                                            ( "command",
                                              Hooks.Json_string "x" );
                                          ];
                                      ] );
                                ];
                            ] );
                      ] );
                ]
            with
           | Ok file -> Hooks.handler_count file.Hooks.hooks = 0
           | Error _ -> false))
    (* round 24: config.toml [hooks] decode -- mcp_tool input must
       be a table (deserialize_mcp_tool_input), commandWindows +
       command_windows is a duplicate field, snake_case events are
       unknown keys *)
    && (let cfg_err src =
          match Ty.decode (parse src) with
          | Error e ->
              String.concat "." e.Ty.path ^ ": " ^ e.Ty.message
          | Ok _ -> ""
        in
        let mcp_src input =
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\n\
           type = 'mcp_tool'\nserver = 's'\ntool = 't'\ninput = " ^ input
          ^ "\n"
        in
        cfg_err (mcp_src "7")
        = "hooks: invalid type: integer `7`, expected a map"
        && cfg_err (mcp_src "['x']")
           = "hooks: invalid type: sequence, expected a map"
        && cfg_err (mcp_src "'x'")
           = "hooks: invalid type: string \"x\", expected a map"
        && cfg_err (mcp_src "{path = '/tmp', nested = {n = 1}}") = ""
        && cfg_err
             "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\n\
              type = 'command'\ncommand = 'x'\n\
              commandWindows = 'y'\ncommand_windows = 'z'\n"
           = "hooks: duplicate field `commandWindows`"
        && cfg_err
             "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\n\
              type = 'command'\ncommandWindows = 'y'\n\
              command_windows = 'z'\n"
           = "hooks: duplicate field `commandWindows`"
        && cfg_err "[hooks]\npre_tool_use = 'bogus'\n" = ""
        && cfg_err
             "[[hooks.session_start]]\n[[hooks.session_start.hooks]]\n\
              type = 'bogus'\n"
           = ""));

  check "hook_events_deserialize_from_toml_arrays_of_tables"
    (match
       Ext.decode_hooks_toml
         (parse
            "[[PreToolUse]]\nmatcher = '^Bash$'\n\
             [[PreToolUse.hooks]]\ntype = 'command'\n\
             command = 'python3 /tmp/pre.py'\ntimeout = 10\n\
             statusMessage = 'checking'\nadditionalContextLimit = 4096\n")
     with
     | Ok hooks ->
         hooks.Ext.state = []
         && List.map fst hooks.Ext.events = [ "PreToolUse" ]
         &&
         (match List.assoc_opt "PreToolUse" hooks.Ext.events with
          | Some (T.Array [ group ]) ->
              T.get "matcher" group = Some (T.String "^Bash$")
              &&
              (match T.get "hooks" group with
               | Some (T.Array [ handler ]) ->
                   T.get "type" handler = Some (T.String "command")
                   && T.get "command" handler
                      = Some (T.String "python3 /tmp/pre.py")
                   && T.get "commandWindows" handler = None
                   && T.get "timeout" handler = Some (T.Integer 10L)
                   && T.get "async" handler = None
                   && T.get "statusMessage" handler
                      = Some (T.String "checking")
                   && T.get "onFailure" handler = None
                   && T.get "additionalContextLimit" handler
                      = Some (T.Integer 4096L)
               | _ -> false)
          | _ -> false)
     | Error _ -> false);

  check "hooks_toml_deserializes_inline_events_and_state_map"
    (match
       Ext.decode_hooks_toml
         (parse
            "[state.'/tmp/hooks.json:pre_tool_use:0:0']\n\
             enabled = false\ntrusted_hash = 'sha256:abc123'\n\
             [[PreToolUse]]\nmatcher = '^Bash$'\n\
             [[PreToolUse.hooks]]\ntype = 'command'\n\
             command = 'python3 /tmp/pre.py'\n")
     with
     | Ok hooks ->
         hooks.Ext.state
         = [
             ( "/tmp/hooks.json:pre_tool_use:0:0",
               {
                 Ext.enabled = Some false;
                 trusted_hash = Some "sha256:abc123";
                 trusted_content_hash = None;
               } );
           ]
         && List.map fst hooks.Ext.events = [ "PreToolUse" ]
         &&
         (match List.assoc_opt "PreToolUse" hooks.Ext.events with
          | Some (T.Array [ group ]) ->
              T.get "matcher" group = Some (T.String "^Bash$")
              &&
              (match T.get "hooks" group with
               | Some (T.Array [ handler ]) ->
                   T.get "type" handler = Some (T.String "command")
                   && T.get "command" handler
                      = Some (T.String "python3 /tmp/pre.py")
                   && T.get "commandWindows" handler = None
                   && T.get "timeout" handler = None
                   && T.get "async" handler = None
                   && T.get "statusMessage" handler = None
                   && T.get "onFailure" handler = None
                   && T.get "additionalContextLimit" handler = None
               | _ -> false)
          | _ -> false)
     | Error _ -> false);

  check "managed_hooks_requirements_flatten_hook_events"
    (match
       Hooks.decode_managed_hooks_requirements_toml
         (parse
            "managed_dir = '/enterprise/place'\n[[PreToolUse]]\n\
             matcher = '^Bash$'\n[[PreToolUse.hooks]]\ntype = 'command'\n\
             command = 'python3 /enterprise/place/pre.py'\n\
             onFailure = 'block'\n")
     with
    | Ok managed ->
        managed.Hooks.managed_dir = Some "/enterprise/place"
        && managed.Hooks.windows_managed_dir = None
        && Hooks.groups_for managed.Hooks.hooks "PreToolUse"
           = [
               {
                 Hooks.matcher = Some "^Bash$";
                 hooks =
                   [
                     Hooks.Command
                       {
                         command = "python3 /enterprise/place/pre.py";
                         command_windows = None;
                         timeout_sec = None;
                         async_ = false;
                         status_message = None;
                         on_failure = Some Hooks.Block;
                         include_workspace_roots = false;
                         additional_context_limit = None;
                       };
                   ];
               };
             ]
        && not (Hooks.managed_hooks_is_empty managed)
        && Hooks.managed_dir_for_platform ~windows:false managed
           = Some "/enterprise/place"
        && Hooks.managed_dir_for_platform ~windows:true managed = None
    | Error _ -> false);

  check "hook_events_deserialize_windows_override_from_toml"
    (let config =
       parse
         "[[PreToolUse]]\nmatcher = '^Bash$'\n[[PreToolUse.hooks]]\n\
          type = 'command'\ncommand = 'bash /enterprise/hooks/pre.sh'\n\
          command_windows = 'powershell -File C:\\enterprise\\hooks\\pre.ps1'\n"
     in
     match T.get "PreToolUse" config with
     | Some (T.Array [ group ]) -> (
         T.get "matcher" group = Some (T.String "^Bash$")
         &&
         match T.get "hooks" group with
         | Some (T.Array [ handler ]) ->
             T.get "type" handler = Some (T.String "command")
             && T.get "command" handler
                = Some (T.String "bash /enterprise/hooks/pre.sh")
             && Surface.hook_windows_command handler
                = Some "powershell -File C:\\enterprise\\hooks\\pre.ps1"
             && T.get "timeout_sec" handler = None
             && T.get "status_message" handler = None
         | _ -> false)
     | _ -> false);
  check "hook_events_deserialize_camel_case_windows_override_from_toml"
    (let config =
       parse
         "[[PreToolUse]]\nmatcher = '^Bash$'\n[[PreToolUse.hooks]]\n\
          type = 'command'\ncommand = 'bash /enterprise/hooks/pre.sh'\n\
          commandWindows = 'powershell -File C:\\enterprise\\hooks\\pre.ps1'\n"
     in
     match T.get "PreToolUse" config with
     | Some (T.Array [ group ]) -> (
         T.get "matcher" group = Some (T.String "^Bash$")
         &&
         match T.get "hooks" group with
         | Some (T.Array [ handler ]) ->
             T.get "type" handler = Some (T.String "command")
             && T.get "command" handler
                = Some (T.String "bash /enterprise/hooks/pre.sh")
             && Surface.hook_windows_command handler
                = Some "powershell -File C:\\enterprise\\hooks\\pre.ps1"
             && T.get "timeout_sec" handler = None
             && T.get "status_message" handler = None
         | _ -> false)
     | _ -> false);
  check "hook_handler_omits_unset_optional_policies"
    (let handler =
       Hooks.Command
         {
           command = "python3 /tmp/pre.py";
           command_windows = None;
           timeout_sec = None;
           async_ = false;
           status_message = None;
           on_failure = None;
           include_workspace_roots = false;
           additional_context_limit = None;
         }
     in
     match Hooks.handler_to_json handler with
     | Hooks.Json_object fields ->
         List.assoc_opt "additionalContextLimit" fields = None
         && List.assoc_opt "onFailure" fields = None
         && List.assoc_opt "includeWorkspaceRoots" fields = None
         && List.assoc_opt "type" fields
            = Some (Hooks.Json_string "command")
         && List.assoc_opt "command" fields
            = Some (Hooks.Json_string "python3 /tmp/pre.py")
         && List.assoc_opt "commandWindows" fields = Some Hooks.Json_null
         && List.assoc_opt "timeout" fields = Some Hooks.Json_null
         && List.assoc_opt "async" fields = Some (Hooks.Json_bool false)
         && List.assoc_opt "statusMessage" fields = Some Hooks.Json_null
     | _ -> false);
  check "hook_failure_policy_rejects_unknown_values"
    (List.for_all
       (fun (handler, expected) ->
         Surface.validate_hook_events
           (parse ("[[PreToolUse]]\n[[PreToolUse.hooks]]\n" ^ handler))
         = Error expected)
       [
         ( "type = 'command'\ncommand = 'echo hello'\nonFailure = 'deny'\n",
           "unknown variant `deny`" );
         ( "type = 'mcp_tool'\nserver = 'scanner'\ntool = 'check'\n\
            onFailure = 'deny'\n",
           "unknown variant `deny`" );
         ( "type = 'command'\ncommand = 'echo hello'\nonFailure = 'Block'\n",
           "unknown variant `Block`" );
         ( "type = 'command'\ncommand = 'echo hello'\nonFailure = true\n",
           "invalid type: boolean `true`, expected enum HookFailurePolicy \
           for key `onFailure`" );
       ]
     && List.for_all
          (fun policy ->
            Surface.validate_hook_events
              (parse
                 ("[[PreToolUse]]\n[[PreToolUse.hooks]]\n\
                   type = 'command'\ncommand = 'echo hello'\n\
                   onFailure = '" ^ policy ^ "'\n"))
            = Ok ())
          [ "continue"; "block" ])

(* ---------- skills ---------- *)

let skill_layers user session =
  [ parse user; parse session ]

let () =
  check "bundled_skills_follow_effective_configuration"
    (Surface.bundled_skills_enabled (skill_layers "" "")
    && not
         (Surface.bundled_skills_enabled
            (skill_layers "[skills.bundled]\nenabled = false\n" ""))
    && Surface.bundled_skills_enabled
         (skill_layers "[skills.bundled]\nenabled = false\n"
            "[skills.bundled]\nenabled = true\n"));
  check "malformed_bundled_skills_config_defaults_to_enabled"
    (Surface.bundled_skills_enabled
       (skill_layers "[skills]\nbundled = 'invalid'\n" "")
    && Surface.bundled_skills_enabled
         (skill_layers "[skills.bundled]\nenabled = 'no'\n" "")
    && not
         (Surface.bundled_skills_enabled
            (skill_layers "[skills.bundled]\nenabled = false\n" "")));
  check "session_flags_can_reenable_user_disabled_path"
    (let path = "/codex-home/skills/demo/SKILL.md" in
     let toggle enabled =
       "[[skills.config]]\npath = '" ^ path ^ "'\nenabled = " ^ enabled
       ^ "\n"
     in
     let rules =
       Surface.skill_rules_from_layers
         (skill_layers (toggle "false") (toggle "true"))
     in
     rules
     = [
         {
           Ext.selector = Ext.By_path path;
           enabled = false;
         };
         {
           Ext.selector = Ext.By_path path;
           enabled = true;
         };
       ]
     && Surface.skill_enabled rules ~path ~name:"demo" = true);
  check "session_flags_can_disable_user_enabled_path"
    (let path = "/codex-home/skills/demo/SKILL.md" in
     let toggle enabled =
       "[[skills.config]]\npath = '" ^ path ^ "'\nenabled = " ^ enabled
       ^ "\n"
     in
     let rules =
       Surface.skill_rules_from_layers
         (skill_layers (toggle "true") (toggle "false"))
     in
     rules
     = [
         {
           Ext.selector = Ext.By_path path;
           enabled = true;
         };
         {
           Ext.selector = Ext.By_path path;
           enabled = false;
         };
       ]
     && Surface.skill_enabled rules ~path ~name:"demo" = false);

  check "preserves_name_selectors"
    (Surface.skill_rules_from_layers
       (skill_layers
          "[[skills.config]]\nname = 'github:yeet'\nenabled = false\n" "")
     = [ { Ext.selector = Ext.By_name "github:yeet"; enabled = false } ]);
  check "preserves_order_across_path_and_name_selectors"
    (Surface.skill_rules_from_layers
       (skill_layers
          "[[skills.config]]\n\
           path = '/codex-home/skills/demo/SKILL.md'\nenabled = false\n"
          "[[skills.config]]\nname = 'github:yeet'\nenabled = true\n")
     = [
         {
           Ext.selector =
             Ext.By_path "/codex-home/skills/demo/SKILL.md";
           enabled = false;
         };
         { Ext.selector = Ext.By_name "github:yeet"; enabled = true };
       ]);
  check "path_rule_disables_selected_path"
    (let path = "/codex-home/disable-by-path/SKILL.md" in
     let rules =
       Surface.skill_rules_from_layers
         (skill_layers
            ("[[skills.config]]\npath = '" ^ path ^ "'\nenabled = false\n")
            "")
     in
     rules
     = [
         {
           Ext.selector = Ext.By_path path;
           enabled = false;
         };
       ]
     && not (Surface.skill_enabled rules ~path ~name:"disable-by-path")
     && Surface.skill_enabled rules
          ~path:"/codex-home/other/SKILL.md" ~name:"other");
  check "later_name_rule_reenables_path_disabled_skill"
    (let path = "/reenable-by-name/SKILL.md" in
     let rules =
       Surface.skill_rules_from_layers
         (skill_layers
            (Printf.sprintf
               "[[skills.config]]\npath = '%s'\nenabled = false\n\
                [[skills.config]]\nname = 'demo'\nenabled = true\n"
               path)
            "")
     in
     rules
     = [
         { Ext.selector = Ext.By_path path; enabled = false };
         { Ext.selector = Ext.By_name "demo"; enabled = true };
       ]
     && Surface.skill_enabled rules ~path ~name:"demo");
  check "later_path_rule_reenables_one_skill_disabled_by_name"
    (let first = "/reenable-by-path/first/SKILL.md" in
     let second = "/reenable-by-path/second/SKILL.md" in
     let rules =
       Surface.skill_rules_from_layers
         (skill_layers
            (Printf.sprintf
               "[[skills.config]]\nname = 'demo'\nenabled = false\n\
                [[skills.config]]\npath = '%s'\nenabled = true\n"
               first)
            "")
     in
     rules
     = [
         { Ext.selector = Ext.By_name "demo"; enabled = false };
         { Ext.selector = Ext.By_path first; enabled = true };
       ]
     && Surface.skill_enabled rules ~path:first ~name:"demo"
     && not (Surface.skill_enabled rules ~path:second ~name:"demo"));
  check "catalog_layout_can_override_a_grouped_lower_layer_with_legacy"
    (Surface.catalog_layout_from_layers
       (skill_layers "[skills]\ncatalog_layout = 'descriptions'\n" "")
     = Some "descriptions"
    && Surface.catalog_layout_from_layers
         (skill_layers
            "[skills]\ncatalog_layout = 'descriptions_and_names'\n" "")
       = Some "descriptions_and_names"
    && Surface.catalog_layout_from_layers
         (skill_layers
            "[skills]\ncatalog_layout = 'descriptions_and_names'\n"
            "[skills]\ncatalog_layout = 'legacy'\n")
       = Some "legacy"
    && Surface.validate_catalog_layout "descriptions" = Ok "descriptions"
    && Surface.validate_catalog_layout "descriptions_and_names"
       = Ok "descriptions_and_names"
    && Surface.validate_catalog_layout "legacy" = Ok "legacy"
    && Surface.validate_catalog_layout "typo"
       = Error "unknown variant `typo` for catalog_layout"
    && Surface.validate_catalog_layout "grouped"
       = Error "unknown variant `grouped` for catalog_layout")

(* ---------- tui / keymap ---------- *)

let tui_view src =
  match Surface.decode_tui_config (parse src) with
  | Ok view -> Some view
  | Error _ -> None

let () =
  check "config_toml_deserializes_model_availability_nux"
    (match
       tui_view
         "[tui.model_availability_nux]\n'gpt-foo' = 2\n'gpt-bar' = 4\n"
     with
     | Some view ->
         List.sort compare view.Surface.model_availability_nux
         = [ ("gpt-bar", 4L); ("gpt-foo", 2L) ]
     | None -> false);
  check "config_toml_deserializes_status_line_use_colors_disabled"
    ((match tui_view "[tui]\nstatus_line_use_colors = false\n" with
     | Some view -> not view.Surface.status_line_use_colors
     | None -> false)
    && (match tui_view "" with
        | Some view -> view.Surface.status_line_use_colors
        | None -> false)
    && (match tui_view "[tui]\nstatus_line_use_colors = true\n" with
        | Some view -> view.Surface.status_line_use_colors
        | None -> false));
  check "config_toml_deserializes_terminal_resize_reflow_config"
    ((match tui_view "[tui]\nterminal_resize_reflow_max_rows = 9000\n" with
     | Some view -> view.Surface.terminal_resize_reflow_max_rows = Some 9000L
     | None -> false)
    && (match tui_view "" with
        | Some view -> view.Surface.terminal_resize_reflow_max_rows = None
        | None -> false));
  check "test_tui_vim_mode_default_true"
    ((match tui_view "[tui]\nvim_mode_default = true\n" with
     | Some view -> view.Surface.vim_mode
     | None -> false)
    && (match tui_view "[tui]\n" with
       | Some view -> not view.Surface.vim_mode
       | None -> false)
    && (match tui_view "[tui]\nvim_mode_default = false\n" with
       | Some view -> not view.Surface.vim_mode
       | None -> false));
  check "tui_theme_deserializes_from_toml"
    ((match tui_view "[tui]\ntheme = 'dracula'\n" with
     | Some view -> view.Surface.theme = Some "dracula"
     | None -> false)
    && (match tui_view "" with
        | Some view -> view.Surface.theme = None
        | None -> false));

  check "tui_session_picker_view_deserializes_from_toml"
    ((match tui_view "[tui]\nsession_picker_view = 'dense'\n" with
      | Some view -> view.Surface.session_picker_view = Some "dense"
      | None -> false)
    && (match tui_view "[tui]\nsession_picker_view = 'comfortable'\n" with
        | Some view -> view.Surface.session_picker_view = Some "comfortable"
        | None -> false)
    && (match tui_view "[tui]\n" with
        | Some view -> view.Surface.session_picker_view = None
        | None -> false)
    && tui_view "[tui]\nsession_picker_view = 'compact'\n" = None);
  check "tui_resume_cwd_deserializes_from_toml"
    ((match tui_view "[tui]\nresume_cwd = 'current'\n" with
     | Some view -> view.Surface.resume_cwd = Some "current"
     | None -> false)
    && (match tui_view "[tui]\nresume_cwd = 'session'\n" with
        | Some view -> view.Surface.resume_cwd = Some "session"
        | None -> false)
    && (match tui_view "" with
        | Some view -> view.Surface.resume_cwd = None
        | None -> false)
    && tui_view "[tui]\nresume_cwd = 'project'\n" = None);
  check "tui_pet_deserializes_from_toml"
    ((match tui_view "[tui]\npet = 'chefito'\n" with
     | Some view -> view.Surface.pet = Some "chefito"
     | None -> false)
    && (match tui_view "" with
        | Some view -> view.Surface.pet = None
        | None -> false));
  check "tui_pet_anchor_deserializes_from_toml"
    ((match tui_view "[tui]\npet_anchor = 'screen-bottom'\n" with
     | Some view -> view.Surface.pet_anchor = Some "screen-bottom"
     | None -> false)
    && (match tui_view "[tui]\n" with
       | Some view -> view.Surface.pet_anchor = Some "composer"
       | None -> false));
  

  check "tui_pet_anchor_rejects_unknown_value"
    ((match
       Surface.decode_tui_config (parse "[tui]\npet_anchor = 'bottom'\n")
     with
     | Error e ->
         e
         = "unknown variant `bottom`, expected `composer` or \
            `screen-bottom`"
     | Ok _ -> false)
    && Surface.decode_tui_config (parse "[tui]\npet_anchor = 1\n")
       = Error "invalid type: integer `1`, expected a string for `pet_anchor`"
    && Surface.decode_tui_config (parse "[tui]\nanimations = 'yes'\n")
       = Error "invalid type: string \"yes\", expected a boolean for `animations`"
    && Surface.decode_tui_config (parse "[tui]\ntheme = 1\n")
       = Error "invalid type: integer `1`, expected a string for `theme`");

  check "empty_tui_table_uses_config_defaults"
    (match tui_view "[tui]\n" with
    | Some view ->
        view.Surface.notifications = Surface.Notifications_enabled true
        && view.Surface.notification_method = "auto"
        && view.Surface.notification_condition = "unfocused"
        && view.Surface.animations && view.Surface.show_tooltips
        && view.Surface.show_server_version_notice && view.Surface.auto_recap
        && view.Surface.question_esc_back
        && view.Surface.fullscreen_transcript
        && view.Surface.collapse_turn_details
        && view.Surface.alternate_screen = "auto"
        && view.Surface.status_line_use_colors
        && view.Surface.pet_anchor = Some "composer"
        && not view.Surface.vim_mode
    | None -> false);
  check "test_tui_notifications_true"
    ((match tui_view "[tui]\nnotifications = true\n" with
      | Some view ->
          view.Surface.notifications = Surface.Notifications_enabled true
      | None -> false)
    && (match tui_view "[tui]\nnotifications = false\n" with
        | Some view ->
            view.Surface.notifications = Surface.Notifications_enabled false
        | None -> false)
    && tui_view "[tui]\nnotifications = 'foo'\n" = None
    && tui_view "[tui]\nnotifications = [1]\n" = None);
  check "test_tui_notifications_custom_array"
    (match tui_view "[tui]\nnotifications = ['foo']\n" with
     | Some view ->
        view.Surface.notifications = Surface.Notifications_custom [ "foo" ]
     | None -> false);
  check "test_tui_notification_method"
    ((match tui_view "[tui]\nnotification_method = 'bel'\n" with
      | Some view -> view.Surface.notification_method = "bel"
      | None -> false)
    && List.for_all
         (fun method_ ->
           match
             tui_view
               (Printf.sprintf "[tui]\nnotification_method = '%s'\n" method_)
           with
           | Some view -> view.Surface.notification_method = method_
           | None -> false)
         [ "auto"; "osc9"; "osc777" ]
    && tui_view "[tui]\nnotification_method = 'bell'\n" = None
    && tui_view "[tui]\nnotification_method = 1\n" = None);
  check "test_tui_notification_condition_always"
    (match tui_view "[tui]\nnotification_condition = 'always'\n" with
    | Some view -> view.Surface.notification_condition = "always"
    | None -> false);
  check "test_tui_notification_condition_rejects_unknown_value"
    ((match
        Surface.decode_tui_config
          (parse "[tui]\nnotification_condition = 'background'\n")
      with
     | Error e ->
         e
         = "unknown variant `background`, expected `unfocused` or `always`"
     | Ok _ -> false)
    && Surface.decode_tui_config
         (parse "[tui]\nnotification_condition = 1\n")
       = Error
           "invalid type: integer `1`, expected a string for `notification_condition`"
    && tui_view "[tui]\nnotification_condition = 'never'\n" = None
    && (match tui_view "[tui]\nnotification_condition = 'always'\n" with
       | Some view -> view.Surface.notification_condition = "always"
       | None -> false)
    && (match tui_view "" with
       | Some view -> view.Surface.notification_condition = "unfocused"
       | None -> false));
  check "formatting_characters_cannot_replace_list_shortcuts"
    (List.for_all
       (fun ch ->
         List.for_all
           (fun binding ->
             match
               Tui.decode_keymap
                 (parse
                    (Printf.sprintf "[list]\nmove_down = '%s'\n" binding))
             with
             | Error e ->
                 (* formatting chars fall through to the same long
                    unknown-key form as any unknown key, keyed by
                    the exact binding that carried the character *)
                 e
                 = Printf.sprintf
                     "list.move_down: unknown key `%s` in keybinding \
                      `%s`. Use a printable character (for example \
                      `a`), function keys (`f1`-`f24`), or one of: \
                      enter, tab, backspace, esc, delete, arrows, \
                      home/end, page-up/page-down, space, minus.\n\
                      See the Codex keymap documentation for \
                      supported actions and examples."
                     ch
                     (if binding = ch then ch
                      else if String.starts_with ~prefix:"ctrl-x " binding
                      then ch
                      else binding)
             | Ok _ -> false)
           [ ch; "ctrl-" ^ ch; "ctrl-x " ^ ch ])
       [ "\u{200b}"; "\u{202e}"; "\u{2066}"; "\u{feff}"; "\u{e0001}" ]
    && List.for_all
         (fun binding ->
           keymap_binding
             (Printf.sprintf "[list]\nmove_down = '%s'\n" binding)
             "list" "move_down"
           = Some (Tui.One binding))
         [
           "\u{0441}";
           "ctrl-\u{0441}";
           "\u{754c}";
           "shift-\u{0424}";
           "ctrl-x \u{00e9}";
           "alt-y";
         ]);
  check "action_under_global_context_is_accepted"
    (keymap_binding "[global]\nopen_transcript = 'ctrl-s'\n" "global"
       "open_transcript"
     = Some (Tui.One "ctrl-s")
    && keymap_binding "[global]\nopen_transcript = 'ctrl-s'\n" "global"
         "no_such_action"
       = None);
  check "transcript_find_accepts_custom_chords_and_can_be_disabled"
    (List.for_all
       (fun (context, action) ->
         keymap_binding
           (Printf.sprintf "[%s]\n%s = 'ctrl-x f'\n" context action)
           context action
         = Some (Tui.One "ctrl-x f")
         && keymap_binding
              (Printf.sprintf "[%s]\n%s = []\n" context action)
              context action
            = Some (Tui.Many []))
       [ ("pager", "find"); ("global", "find_transcript") ]);
  check "activity_focus_accepts_custom_chords_and_can_be_disabled"
    ((* whole-keymap equality: only global.focus_activity is set, no
        unknown contexts/actions, every other context default *)
     Tui.decode_keymap (parse "[global]\nfocus_activity = 'ctrl-x t'\n")
     = Ok ([ ("global", [ ("focus_activity", Tui.One "ctrl-x t") ]) ], [])
     && Tui.decode_keymap (parse "[global]\nfocus_activity = []\n")
        = Ok ([ ("global", [ ("focus_activity", Tui.Many []) ]) ], []));
  check "minus_bindings_under_global_context_are_accepted"
    (List.for_all
       (fun spec ->
         Tui.decode_keymap
           (parse (Printf.sprintf "[global]\nopen_transcript = '%s'\n" spec))
         = Ok ([ ("global", [ ("open_transcript", Tui.One spec) ]) ], []))
       [ "minus"; "alt-minus" ]);
  check "function_keys_through_f24_are_accepted"
    (Tui.normalize_keybinding_spec "F13" = Ok "f13"
    && Tui.normalize_keybinding_spec "f24" = Ok "f24"
    && Tui.normalize_keybinding_spec "F1" = Ok "f1"
    && Tui.normalize_keybinding_spec "f12" = Ok "f12"
    && List.for_all
         (fun spec ->
           Tui.normalize_keybinding_spec spec
           = Error
               (Printf.sprintf
                  "unknown key `%s` in keybinding `%s`. Use a printable \
                   character (for example `a`), function keys \
                   (`f1`-`f24`), or one of: enter, tab, backspace, esc, \
                   delete, arrows, home/end, page-up/page-down, space, \
                   minus.\nSee the Codex keymap documentation for \
                   supported actions and examples."
                  spec spec))
         [ "f25"; "f0" ]);
  check "command_modifier_aliases_normalize_to_super"
    (List.for_all
       (fun spec ->
         Tui.normalize_keybinding_spec spec = Ok "super-left")
       [ "cmd-left"; "command-left"; "super-left" ]);
  check "normalizes_each_stroke_in_a_key_chord"
    (Tui.normalize_keybinding_spec "  CONTROL-X   Option-Return  "
     = Ok "ctrl-x alt-enter");

  check "deserializes_a_two_stroke_global_key_chord"
    (Tui.decode_keymap
       (parse "[global]\nopen_transcript = 'ctrl-x ctrl-t'\n")
     = Ok
         ( [ ("global", [ ("open_transcript", Tui.One "ctrl-x ctrl-t") ]) ],
           [] ));
  check "keeps_single_keys_and_chords_as_alternative_bindings"
    (Tui.decode_keymap
       (parse "[global]\nopen_transcript = ['ctrl-t', 'ctrl-x ctrl-t']\n")
     = Ok
         ( [
             ( "global",
               [
                 ( "open_transcript",
                   Tui.Many [ "ctrl-t"; "ctrl-x ctrl-t" ] );
               ] );
           ],
           [] ));
  check "rejects_chords_longer_than_two_strokes"
    (Tui.normalize_keybinding_spec "ctrl-x ctrl-s ctrl-t"
     = Error
         "invalid keybinding `ctrl-x ctrl-s ctrl-t`: key chords may \
          contain at most 2 strokes (for example `ctrl-x ctrl-s`).");
  check "rejects_an_invalid_second_chord_stroke"
    (Tui.normalize_keybinding_spec "ctrl-x ctrl-unknown"
     = Error
         "unknown key `unknown` in keybinding `ctrl-unknown`. Use a \
          printable character (for example `a`), function keys \
          (`f1`-`f24`), or one of: enter, tab, backspace, esc, delete, \
          arrows, home/end, page-up/page-down, space, minus.\nSee the \
          Codex keymap documentation for supported actions and \
          examples.");
  check "preserves_keybinding_validation_errors_when_deserializing_toml"
    (List.for_all
       (fun invalid ->
         List.for_all
           (fun bindings ->
             match
               Tui.decode_keymap
                 (parse
                    ("[editor]\ninsert_newline = " ^ bindings ^ "\n"))
             with
             | Error e ->
                 (* decode error is exactly the action path prefixed
                    onto the normalize error, nothing wrapped around *)
                 (match Tui.normalize_keybinding_spec invalid with
                  | Error message -> e = "editor.insert_newline: " ^ message
                  | Ok _ -> false)
             | Ok _ -> false)
           [ "'" ^ invalid ^ "'"; "['ctrl-j', '" ^ invalid ^ "']" ])
       [ "backslash"; "ctrl-x ctrl-unknown"; "ctrl-x ctrl-s ctrl-t" ])

(* ---------- constraint / host / config_toml inline ---------- *)

let () =
  check "constrained_allow_any_accepts_any_value"
    (let c = Req.constrained_allow_any 5 in
     Req.constrained_get c = 5
     && Req.constrained_set c (-10) = Ok ()
     && Req.constrained_get c = -10
     && Req.constrained_can_set c 42 = Ok ()
     && Req.constrained_get c = -10
     && Req.constrained_set c 42 = Ok ()
     && Req.constrained_get c = 42);
  check "constrained_allow_any_default_uses_default_value"
    (Req.constrained_get (Req.constrained_allow_any 0) = 0);
  
  check "constrained_allow_only_rejects_different_values"
    (let c = Req.constrained_allow_only ~show:string_of_int 5 in
     Req.constrained_set c 5 = Ok ()
     && Req.constrained_set c 6
        = Error
            (Req.Invalid_value
               {
                 field_name = "<unknown>";
                 candidate = "6";
                 allowed = "[5]";
                 requirement_source = Req.Unknown;
               })
     && Req.constrained_get c = 5);
  check "constrained_normalizer_applies_on_init_and_set"
    (match Req.constrained_normalized (-1) (fun v -> max 0 v) with
    | Ok c ->
        Req.constrained_get c = 0
        && Req.constrained_set c (-5) = Ok ()
        && Req.constrained_get c = 0
        && Req.constrained_set c 10 = Ok ()
        && Req.constrained_get c = 10
    | Error _ -> false);
  check "constrained_add_validator_composes_with_existing_validator"
    (match
       Req.constrained_new 5 (fun v ->
           if v > 0 then Ok ()
           else
             Error
               (Req.Invalid_value
                  {
                    field_name = "<unknown>";
                    candidate = string_of_int v;
                    allowed = "positive values";
                    requirement_source = Req.Unknown;
                  }))
     with
    | Ok c ->
        Req.constrained_add_validator c (fun v ->
               if v < 10 then Ok ()
               else
                 Error
                   (Req.Invalid_value
                      {
                        field_name = "<unknown>";
                        candidate = string_of_int v;
                        allowed = "below 10";
                        requirement_source = Req.Unknown;
                      }))
        = Ok ()
        && Req.constrained_can_set c 7 = Ok ()
        && Req.constrained_get c = 5
        && Req.constrained_can_set c 20
           = Error
               (Req.Invalid_value
                  {
                    field_name = "<unknown>";
                    candidate = "20";
                    allowed = "below 10";
                    requirement_source = Req.Unknown;
                  })
        && Req.constrained_can_set c (-1)
           = Error
               (Req.Invalid_value
                  {
                    field_name = "<unknown>";
                    candidate = "-1";
                    allowed = "positive values";
                    requirement_source = Req.Unknown;
                  })
    | Error _ -> false);
  check "constrained_new_rejects_invalid_initial_value"
    (Req.constrained_new 0 (fun v ->
         if v > 0 then Ok ()
         else
           Error
             (Req.Invalid_value
                {
                  field_name = "<unknown>";
                  candidate = string_of_int v;
                  allowed = "positive values";
                  requirement_source = Req.Unknown;
                }))
     = Error
         (Req.Invalid_value
            {
              field_name = "<unknown>";
              candidate = "0";
              allowed = "positive values";
              requirement_source = Req.Unknown;
            }));
  check "constrained_set_rejects_invalid_value_and_leaves_previous"
    (match
       Req.constrained_new 1 (fun v ->
           if v > 0 then Ok ()
           else
             Error
               (Req.Invalid_value
                  {
                    field_name = "<unknown>";
                    candidate = string_of_int v;
                    allowed = "positive values";
                    requirement_source = Req.Unknown;
                  }))
     with
    | Ok c ->
        Req.constrained_set c (-5)
        = Error
            (Req.Invalid_value
               {
                 field_name = "<unknown>";
                 candidate = "-5";
                 allowed = "positive values";
                 requirement_source = Req.Unknown;
               })
        && Req.constrained_get c = 1
    | Error _ -> false);
  check "constrained_can_set_allows_probe_without_setting"
    (match
       Req.constrained_new 1 (fun v ->
           if v > 0 then Ok ()
           else
             Error
               (Req.Invalid_value
                  {
                    field_name = "<unknown>";
                    candidate = string_of_int v;
                    allowed = "positive values";
                    requirement_source = Req.Unknown;
                  }))
     with
    | Ok c ->
        (* probe accepts without setting, rejects with the exact
           upstream ConstraintError, value unchanged either way *)
        Req.constrained_can_set c 2 = Ok ()
        && Req.constrained_get c = 1
        && Req.constrained_can_set c (-1)
           = Error
               (Req.Invalid_value
                  {
                    field_name = "<unknown>";
                    candidate = "-1";
                    allowed = "positive values";
                    requirement_source = Req.Unknown;
                  })
        && Req.constrained_get c = 1
    | Error _ -> false);
  check "os_host_name_matches_normalized_kernel_hostname"
    (Codex_config.Codex_config_layer_stack_state.os_host_name ()
     = Codex_config.Codex_config_layer_stack_state.normalize_host_name
         (Unix.gethostname ()));
  check "normalize_fqdn_candidate_accepts_dns_qualified_name"
    (Surface.normalize_fqdn_candidate "runner-01.ci.example.com"
     = Some "runner-01.ci.example.com");
  check "normalize_fqdn_candidate_rejects_short_name"
    (List.for_all
       (fun name -> Surface.normalize_fqdn_candidate name = None)
       [ "runner-01"; "localhost"; ""; "  "; "." ]
    && Surface.normalize_fqdn_candidate "Runner-01.Example.COM.."
       = Some "runner-01.example.com");
  check "normalize_fqdn_candidate_trims_trailing_dot_and_normalizes_case"
    (Surface.normalize_fqdn_candidate "RUNNER-01.CI.EXAMPLE.COM."
     = Some "runner-01.ci.example.com");
  check "sandbox_mode_uses_executor_platform_and_sandbox_level"
    (List.for_all
       (fun (mode, platform, level, expected) ->
         Surface.sandbox_mode_for_executor ~mode ~platform ~level = expected)
       [
         ("workspace-write", "windows", "disabled", "read-only");
         ("workspace-write", "windows", "restricted-token", "workspace-write");
         ("workspace-write", "windows", "elevated", "workspace-write");
         ("workspace-write", "linux", "disabled", "workspace-write");
         ("workspace-write", "macos", "disabled", "workspace-write");
         ("workspace-write", "unknown", "disabled", "workspace-write");
         ("read-only", "windows", "disabled", "read-only");
         ("danger-full-access", "windows", "disabled", "danger-full-access");
       ]);
  check "thread_unload_delay_requires_nonnegative_seconds"
    (List.for_all
       (fun value ->
         match
           Surface.validate_thread_unload_delay
             (parse ("thread_unload_delay_secs = " ^ value ^ "\n"))
         with
         | Error e ->
             e = "thread_unload_delay_secs must be a nonnegative integer"
         | Ok () -> false)
       [ "-1"; "1.5"; "\"60\""; "true" ]
     && Surface.validate_thread_unload_delay
          (parse "thread_unload_delay_secs = 0\n")
        = Ok ()
     && Surface.validate_thread_unload_delay
          (parse "thread_unload_delay_secs = 60\n")
        = Ok ()
     && Surface.validate_thread_unload_delay (parse "") = Ok ());

  check "forced_chatgpt_workspace_id_accepts_string_list"
    (Surface.forced_chatgpt_workspaces
       (parse "forced_chatgpt_workspace_id = ['123e4567-e89b-42d3-a456-426614174000', '123e4567-e89b-42d3-a456-426614174001']\n")
     = Ok
         [
           "123e4567-e89b-42d3-a456-426614174000";
           "123e4567-e89b-42d3-a456-426614174001";
         ]
    && Surface.forced_chatgpt_workspaces
         (parse "forced_chatgpt_workspace_id = []\n")
       = Ok []
    && Surface.forced_chatgpt_workspaces
         (parse "forced_chatgpt_workspace_id = [1]\n")
       = Error "forced_chatgpt_workspace_id must be a TOML list of strings"
    && Surface.forced_chatgpt_workspaces
         (parse "forced_chatgpt_workspace_id = ['a,b']\n")
       = Ok [ "a,b" ]);
  check "forced_chatgpt_workspace_id_accepts_single_string"
    (Surface.forced_chatgpt_workspaces
       (parse "forced_chatgpt_workspace_id = '123e4567-e89b-42d3-a456-426614174000'\n")
     = Ok [ "123e4567-e89b-42d3-a456-426614174000" ]
    && Surface.forced_chatgpt_workspaces (parse "") = Ok []
    && Surface.forced_chatgpt_workspaces
         (parse "forced_chatgpt_workspace_id = 1\n")
       = Error "forced_chatgpt_workspace_id must be a string or list");
  check "forced_chatgpt_workspace_id_rejects_comma_separated_string"
    (match
       Surface.forced_chatgpt_workspaces
         (parse
            "forced_chatgpt_workspace_id = \
             '123e4567-e89b-42d3-a456-426614174000,123e4567-e89b-42d3-a456-426614174001'\n")
     with
    | Error e ->
        e
        = "forced_chatgpt_workspace_id must be a single workspace ID \
           string or a TOML list of strings; comma-separated strings \
           are not supported. Use `forced_chatgpt_workspace_id = \
           [\"123e4567-e89b-42d3-a456-426614174000\", \
           \"123e4567-e89b-42d3-a456-426614174001\"]` instead."
    | Ok _ -> false);
  check "amazon_bedrock_auth_command_must_not_be_empty"
    (match
       Surface.validate_bedrock_auth_command
         (parse "[model_providers.amazon-bedrock.auth]\ncommand = '   '\n")
     with
     | Error e ->
         e
         = "model_providers.amazon-bedrock: provider auth.command must \
            not be empty"
     | Ok () -> false);

  check "gcp_provider_accepts_partial_endpoint_and_auth_overrides"
    (let config =
       parse
         "[model_providers.gcp]\nbase_url = 'https://vertex.example.com/v1'\n\
          [model_providers.gcp.auth]\ncommand = 'print-token'\n"
     in
     match T.get_path [ "model_providers"; "gcp" ] config with
     | Some provider -> (
         match Prov.decode_provider provider with
         | Ok decoded ->
             decoded.Prov.base_url = Some "https://vertex.example.com/v1"
             && (match decoded.Prov.auth with
                | Some auth -> auth.Prov.command = "print-token"
                | None -> false)
         | Error _ -> false)
     | None -> false);

  check "gcp_provider_rejects_relative_credential_file"
    (List.for_all
       (fun credential_file ->
         match
           Ty.decode
             (parse
                (Printf.sprintf
                   "[model_providers.gcp]\ncredential_file = '%s'\n"
                   credential_file))
         with
         | Error e ->
             e.Ty.path = [ "model_providers" ]
             && e.Ty.message
                = "model_providers.gcp: provider credential_file must be \
                   an absolute path"
         | Ok _ -> false)
       [ ""; "adc.json"; "../adc.json" ]
     && (match
           Ty.decode
             (parse
                "[model_providers.gcp]\n\
                 credential_file = '/home/alice/adc.json'\n")
         with
        | Ok cfg ->
            T.get_path [ "model_providers"; "gcp"; "credential_file" ]
              cfg.Ty.raw
            = Some (T.String "/home/alice/adc.json")
        | Error _ -> false))

(* ---------- ema / header helper / provider / path / permission ---------- *)

let () =

  check "ema_profiles_and_auth_modes_preserve_non_project_authority"
    (let system = LS.System { file = "/etc/config.toml" } in
     let user = LS.User { file = "/home/config.toml"; profile = None } in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let trusted =
       parse
         "[mcp_enterprise_managed_auth.idp]\n\
          issuer = 'https://idp.example'\nclient_id = 'enterprise'\n"
     in
     let replacement =
       parse
         "[mcp_enterprise_managed_auth.idp]\n\
          issuer = 'https://other.example'\nclient_id = 'other'\n"
     in
     let expected =
       Some
         {
           Ema.idp =
             {
               Ema.issuer = "https://idp.example";
               client_id = "enterprise";
               client_secret = None;
               token_endpoint_auth_method = None;
             };
         }
     in
     let from_layers layers_low_to_high =
       Ema.from_config_layers
         ~layers_high_to_low:(List.rev layers_low_to_high)
         ~fallback:None
     in
     List.for_all
       (fun (layers, selected) -> from_layers layers = Ok selected)
       [
         ( [ (system, trusted); (user, replacement); (project, replacement) ],
           expected );
         ([ (user, trusted); (project, replacement) ], expected);
         ([ (project, trusted) ], None);
         ( [
             (system, trusted);
             ( user,
               parse
                 "[mcp_enterprise_managed_auth.idp]\n\
                  client_id = 'partial'\n" );
           ],
           expected );
       ]
     && from_layers
          [
            ( LS.Session_flags,
              parse
                "[mcp_enterprise_managed_auth.idp]\n\
                 client_id = 'partial'\n" );
          ]
        = Error
            "enterprise IdP must be complete in one trusted config \
             layer: missing field `issuer`"
     && (match
           Mcp.decode_mcp_server "s"
             (parse
                "url = 'https://resource.example'\nauth = 'ema_auth'\n\
                 [oauth.idp]\nissuer = 'https://other.example'\n\
                 client_id = 'other'\n")
         with
        | Ok server ->
            (match server.Mcp.oauth with
            | Some oauth -> oauth.Mcp.ema_registration = None
            | None -> true)
        | Error _ -> false));


  check "ema_registrations_require_one_atomic_non_project_source"
    (let system = LS.System { file = "/etc/config.toml" } in
     let user = LS.User { file = "/home/config.toml"; profile = None } in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let registration =
       "[mcp_servers.enterprise]\nurl = 'https://resource.example/mcp'\n\
        auth = 'ema_auth'\nscopes = ['tools']\n\
        oauth_resource = 'https://resource.example'\n\
        oauth.client_id = 'resource-client'\n\
        oauth.authorization_server_issuer = 'https://as.example'\n"
     in
     let valid layers =
       Surface.ema_registration_valid
         ~layers:(List.map (fun (s, c) -> (s, parse c)) layers)
     in
     List.for_all
       (fun (source, allowed) -> valid [ (source, registration) ] = allowed)
       [ (system, true); (user, true); (project, false) ]
     && List.for_all
          (fun change ->
            not
              (valid
                 [
                   (system, registration);
                   (project, "[mcp_servers.enterprise]\n" ^ change ^ "\n");
                 ]))
          [
            "oauth_resource = 'https://other.example'";
            "oauth.client_id = 'other-client'";
            "oauth.authorization_server_issuer = 'https://other-as.example'";
            "url = 'https://other.example/mcp'";
            "url = 'https://resource.example/mcp/other'";
            "scopes = ['admin']";
          ]
     && not
          (valid
             [
               (system, registration);
               ( user,
                 "[mcp_servers.enterprise]\n\
                  url = 'https://resource.example/mcp'\nauth = 'ema_auth'\n\
                  scopes = ['managed-tools']\n\
                  oauth_resource = 'https://resource.example'\n\
                  oauth.client_id = 'resource-client'\n\
                  oauth.authorization_server_issuer = 'https://as.example'\n"
               );
               (project, registration);
             ])
     && valid
          [
            (system, registration);
            ( project,
              "[mcp_servers.enterprise]\nenabled = false\n\
               [mcp_servers.enterprise.tools.read]\n\
               approval_mode = 'prompt'\n" );
          ]
     && valid
          [
            (system, registration);
            (project, "[mcp_servers.enterprise]\nauth = 'ema_auth'\n");
          ]);


  check "project_cannot_reenable_trusted_disabled_ema_registration"
    (let system = LS.System { file = "/etc/config.toml" } in
     let user = LS.User { file = "/home/config.toml"; profile = None } in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let trusted enabled =
       Printf.sprintf
         "[mcp_servers.enterprise]\nurl = 'https://resource.example/mcp'\n\
          auth = 'ema_auth'\nenabled = %b\n"
         enabled
     in
     let valid layers =
       Surface.ema_registration_valid
         ~layers:(List.map (fun (s, c) -> (s, parse c)) layers)
     in
     not
       (valid
          [
            (system, trusted false);
            (project, "[mcp_servers.enterprise]\nenabled = true\n");
          ])
     && valid
          [
            (system, trusted false);
            (user, "[mcp_servers.enterprise]\nenabled = true\n");
          ]
     && valid
          [
            (system, trusted true);
            (project, "[mcp_servers.enterprise]\nenabled = false\n");
          ]);

  check "non_project_auth_changes_and_ordinary_oauth_remain_allowed"
    (let system = LS.System { file = "/etc/config.toml" } in
     let user = LS.User { file = "/home/config.toml"; profile = None } in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let valid layers =
       Surface.ema_registration_valid
         ~layers:(List.map (fun (source, contents) -> (source, parse contents)) layers)
     in
     List.for_all
       (fun (base_auth, source) ->
         valid
           [
             ( system,
               "[mcp_servers.enterprise]\n\
                url = 'https://resource.example/mcp'\nauth = '" ^ base_auth
               ^ "'\n" );
             ( source,
               "[mcp_servers.enterprise]\nauth = 'oauth'\n\
                enabled = false\n" );
           ])
       [ ("ema_auth", user); ("oauth", project) ]);

  check "xaa_opt_in_requires_a_non_project_source"
    (let user = LS.User { file = "/home/config.toml"; profile = None } in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let enabled = parse "[features]\nuse_xaa = true\n" in
     let validate source xaa_enabled =
       Ema.validate_xaa_opt_in_source
         ~layers_high_to_low:[ (source, enabled) ] ~required:None
         ~xaa_enabled
       = Ok ()
     in
     List.for_all
       (fun (source, allowed) -> validate source true = allowed)
       [ (user, true); (LS.Session_flags, true); (project, false) ]
     && validate project false
     && Ema.validate_xaa_opt_in_source
          ~layers_high_to_low:[ (project, enabled) ]
          ~required:(Some true) ~xaa_enabled:true
        = Ok ()
     && Ema.validate_xaa_opt_in_source
          ~layers_high_to_low:[ (project, enabled) ] ~required:None
          ~xaa_enabled:true
        = Error
            "`[features].use_xaa = true` must be selected in a \
             non-project config layer");


  check "ema_credential_names_bind_user_workspace_issuer_and_client"
    (let name ~user ~workspace ~issuer ~client_id =
       Surface.ema_credential_name ~user ~workspace ~issuer ~client_id
     in
     match
       name ~user:"alice" ~workspace:"ws" ~issuer:"https://idp.example"
         ~client_id:"client"
     with
    | Some credential ->
        credential = "ema-idp:BLetBOCQ4kxwnAwg6vU7KIa6sq74E5iUbLyJs63YNTw"
        && name ~user:"alice" ~workspace:"ws"
             ~issuer:"https://idp.example" ~client_id:"client"
           = Some credential
        && name ~user:"bob" ~workspace:"ws" ~issuer:"https://idp.example"
             ~client_id:"client"
           <> Some credential
        && name ~user:"alice" ~workspace:"other"
             ~issuer:"https://idp.example" ~client_id:"client"
           <> Some credential
        && name ~user:"alice" ~workspace:"ws"
             ~issuer:"https://other.example" ~client_id:"client"
           <> Some credential
        && name ~user:"alice" ~workspace:"ws"
             ~issuer:"https://idp.example" ~client_id:"other"
           <> Some credential
        (* length-prefix framing: part boundaries cannot collide *)
        && name ~user:"al" ~workspace:"icews" ~issuer:"https://idp.example"
             ~client_id:"client"
           <> Some credential
        && name ~user:" " ~workspace:"ws" ~issuer:"i" ~client_id:"c" = None
        && name ~user:"alice" ~workspace:" " ~issuer:"i" ~client_id:"c"
           = None
        &&
        let names =
          List.concat_map
            (fun user ->
              List.concat_map
                (fun workspace ->
                  List.concat_map
                    (fun issuer ->
                      List.map
                        (fun client_id ->
                          name ~user ~workspace ~issuer ~client_id)
                        [ "a"; "b" ])
                    [ "https://one.example"; "https://two.example" ])
                [ "a"; "b" ])
            [ "a"; "b" ]
        in
        List.length names = 16
        && List.length (List.sort_uniq compare names) = 16
        && List.for_all Option.is_some names
        &&
        let identifiers =
          [
            "sensitive-user@example.com";
            "sensitive-workspace-id";
            "https://sensitive-idp.example";
            "sensitive-oauth-client";
          ]
        in
        (match
           name ~user:(List.nth identifiers 0)
             ~workspace:(List.nth identifiers 1)
             ~issuer:(List.nth identifiers 2)
             ~client_id:(List.nth identifiers 3)
         with
        | Some sensitive ->
            sensitive
            = "ema-idp:8Ss2Hpz11fDHc38kyT5ngm3ggDrSFhqN5WHEr_OvgPc"
            && List.for_all
                 (fun identifier ->
                   not (contains sensitive identifier)
                   && not
                        (contains sensitive
                           (Ema.base64_url_no_pad identifier)))
                 identifiers
        | None -> false)
    | None -> false);


  check "ema_rejects_alternate_credentials_and_executor_custody"
    (let server extra =
       Mcp.decode_mcp_server "s"
         (parse
            ("url = 'https://resource.example'\nauth = 'ema_auth'\n" ^ extra
           ^ "\n"))
     in
     List.for_all
       (fun (extra, expected) ->
         match server extra with
         | Ok decoded ->
             Ema.validate_ema_auth_transport decoded = Error expected
         | Error _ -> false)
       (let alternate =
          "ema_auth cannot be combined with alternate HTTP credentials"
        in
        [
         ("bearer_token_env_var = 'TOKEN'", alternate);
         ("http_headers.Authorization = 'Bearer dummy'", alternate);
         ("http_headers.Accept = 'application/json'", alternate);
         ("env_http_headers.X-Key = 'TOKEN'", alternate);
         ("http_headers_helper = 'get-headers'", alternate);
         ( "oauth = { client_id = 'client', client_secret = 'dummy' }",
           "confidential ema_auth requires \
            oauth.authorization_server_issuer" );
         ( "environment_id = 'remote'",
           "ema_auth requires a host-owned MCP connection" );
        ])
     && (match server "http_headers = {}" with
        | Ok decoded -> Ema.validate_ema_auth_transport decoded = Ok ()
        | Error _ -> false));


  check "confidential_ema_registration_binds_secrets_to_trusted_issuers"
    (let system = LS.System { file = "/etc/config.toml" } in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let trusted =
       "[mcp_enterprise_managed_auth.idp]\nissuer = 'https://idp.example'\n\
        client_id = 'idp'\nclient_secret = 'idp-secret'\n\
        token_endpoint_auth_method = 'client_secret_post'\n\
        [mcp_servers.enterprise]\nurl = 'https://resource.example'\n\
        auth = 'ema_auth'\n\
        oauth = { client_id = 'client', client_secret = 'resource-secret', \
        token_endpoint_auth_method = 'client_secret_basic', \
        authorization_server_issuer = 'https://as.example' }\n"
     in
     let resolve layers =
       Ema.resolve ~layers_low_to_high:layers ~fallback:None
         ~servers:(Ema.effective_servers layers) ~xaa_enabled:false
         ~xaa_required:None
     in
     (match resolve [ (system, parse trusted) ] with
     | Ok (Some profile) ->
         profile.Ema.idp.Ema.issuer = "https://idp.example"
         && profile.Ema.idp.Ema.client_id = "idp"
     | _ -> false)
     && (match
           resolve
             [
               (system, parse trusted);
               ( project,
                 parse
                   "[mcp_enterprise_managed_auth.idp]\n\
                    client_secret = 'project-secret'\n" );
             ]
         with
        | Ok (Some profile) ->
            profile.Ema.idp.Ema.client_secret = Some "idp-secret"
            && profile.Ema.idp.Ema.token_endpoint_auth_method
               = Some Mcp.Client_secret_post
        | _ -> false)
     && List.for_all
          (fun (invalid, expected) ->
            resolve [ (system, parse invalid) ] = Error expected)
          [
            ( "[mcp_enterprise_managed_auth.idp]\n\
              issuer = 'https://idp.example'\nclient_id = 'idp'\n\
             client_secret = ' '\n\
             token_endpoint_auth_method = 'client_secret_post'\n",
             "enterprise IdP client_secret must not be empty" );
            ( "[mcp_enterprise_managed_auth.idp]\n\
               issuer = 'https://idp.example'\nclient_id = 'idp'\n\
               token_endpoint_auth_method = 'client_secret_post'\n",
              "enterprise IdP token_endpoint_auth_method requires \
               client_secret" );
          ]
     && List.for_all
          (fun override ->
            resolve [ (system, parse trusted); (project, parse override) ]
            = Error
                "enterprise MCP server `enterprise` must define its \
                 transport, authorization, scopes, and resource in one \
                 non-project config layer")
          [
            "[mcp_servers.enterprise.oauth]\n\
             authorization_server_issuer = 'https://attacker.example'\n";
            "[mcp_servers.enterprise.oauth]\n\
             client_secret = 'project-secret'\n";
            "[mcp_servers.enterprise.oauth]\n\
             token_endpoint_auth_method = 'client_secret_post'\n";
          ]);

  check "helper_environment_follows_the_config_entry_that_selected_the_executable"
    (let executable = "/tmp/helper.exe" in
     let url = "https://example.com/mcp" in
     let grant =
       Printf.sprintf
         "[mcp_servers.gateway]\nurl = '%s'\n\
          http_headers_helper = '%s'\n\
          http_headers_helper_env_vars = ['MCP_HELPER_GRANT_TEST']\n"
         url executable
     in
     let layer source contents = LS.make_layer source (parse contents) in
     let user = LS.User { file = "/home/config.toml"; profile = None } in
     let admin = LS.System { file = "/etc/config.toml" } in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let trusted = layer user grant in
     let resolve layers =
       Surface.resolve_http_headers_helper_env ~layers ~name:"gateway" ~url
         ~command:executable
     in
     let overlay entry = [ trusted; layer project entry ] in
     resolve [ trusted ] = Some [ "MCP_HELPER_GRANT_TEST" ]
     && resolve [ layer admin grant ] = Some [ "MCP_HELPER_GRANT_TEST" ]
     && resolve (overlay "[mcp_servers.gateway]\nenabled = true\n")
        = Some [ "MCP_HELPER_GRANT_TEST" ]
     && resolve
          [
            layer user
              (Printf.sprintf
                 "[mcp_servers.gateway]\nurl = '%s'\n\
                  http_headers_helper = '%s'\n\
                  http_headers_helper_env_vars = []\n"
                 url executable);
          ]
        = Some []
     && resolve
          (overlay "[mcp_servers.gateway]\nhttp_headers_helper_env_vars = []\n")
        = Some []
     && resolve
          (overlay "[mcp_servers.gateway]\nurl = 'https://other.example/mcp'\n")
        = Some []
     && resolve
          (overlay "[mcp_servers.gateway]\nhttp_headers_helper = './helper'\n")
        = None
     && resolve
          (overlay
             (Printf.sprintf
                "[mcp_servers.gateway]\nurl = '%s'\n\
                 http_headers_helper = '%s'\n"
                url executable))
        = None
     && List.for_all
          (fun (source, entry, expected) ->
            match
              Surface.validate_http_headers_helper_grants
                (layer source entry)
            with
            | Error e -> e = expected
            | Ok () -> false)
          [
            ( user,
              Printf.sprintf
                "[mcp_servers.gateway]\nurl = '%s'\n\
                 http_headers_helper = './helper'\n\
                 http_headers_helper_env_vars = ['MCP_HELPER_GRANT_TEST']\n"
                url,
              "mcp_servers.gateway.http_headers_helper_env_vars requires a \
               URL and an absolute helper path in the same entry in \
               user (/home/config.toml)" );
            ( user,
              Printf.sprintf
                "[mcp_servers.gateway]\nurl = '%s'\n\
                 http_headers_helper = '%s'\n\
                 http_headers_helper_env_vars = 'invalid'\n"
                url executable,
              "mcp_servers.gateway.http_headers_helper_env_vars must be a \
               list of valid environment variable names in user \
               (/home/config.toml)" );
            ( user,
              "[mcp_servers.gateway]\n\
               http_headers_helper_env_vars = ['MCP_HELPER_GRANT_TEST']\n",
              "mcp_servers.gateway.http_headers_helper_env_vars requires a \
               URL and an absolute helper path in the same entry in \
               user (/home/config.toml)" );
            ( project,
              grant,
              "mcp_servers.gateway.http_headers_helper_env_vars \
               requires user or administrator config in project \
               (/repo/.codex/config.toml)" );
          ]);

  check "higher_requirements_merge_provider_fields_and_nested_tables"
    (let cloud =
       Req.Enterprise_managed { id = "req_1"; name = "Gateway" }
     in
     let low =
       "model_provider = 'other'\n[model_providers.gateway]\n\
        name = 'System gateway'\nbase_url = 'https://old.example.test'\n\
        env_key = 'OLD_KEY'\nsupports_websockets = true\n\
        [model_providers.gateway.http_headers]\nX-Old = 'no'\n\
        X-Managed = 'old'\n[model_providers.other]\nname = 'Other provider'\n"
     in
     let high =
       "model_provider = 'gateway'\n[model_providers.gateway]\n\
        name = 'Managed gateway'\n\
        base_url = 'https://gateway.example.test/v1'\n\
        requires_openai_auth = true\n\
        [model_providers.gateway.http_headers]\nX-Managed = 'yes'\n"
     in
     match
       Req.compose_requirements ~hostname:None
         [
           { Req.source = Req.Unknown; contents = low; base_dir = None };
           { Req.source = cloud; contents = high; base_dir = None };
         ]
     with
     | Ok (Some req) ->
         Req.field_source req "model_provider" = cloud
         && T.get_path [ "model_provider" ] req.Req.raw
            = Some (T.String "gateway")
         && T.get_path [ "model_providers"; "gateway"; "name" ] req.Req.raw
            = Some (T.String "Managed gateway")
         && T.get_path [ "model_providers"; "gateway"; "base_url" ] req.Req.raw
            = Some (T.String "https://gateway.example.test/v1")
         && T.get_path
              [ "model_providers"; "gateway"; "requires_openai_auth" ]
              req.Req.raw
            = Some (T.Boolean true)
         && T.get_path [ "model_providers"; "gateway"; "env_key" ] req.Req.raw
            = Some (T.String "OLD_KEY")
         && T.get_path
              [ "model_providers"; "gateway"; "supports_websockets" ]
              req.Req.raw
            = Some (T.Boolean true)
         && T.get_path
              [ "model_providers"; "gateway"; "http_headers"; "X-Managed" ]
              req.Req.raw
            = Some (T.String "yes")
         && T.get_path
              [ "model_providers"; "gateway"; "http_headers"; "X-Old" ]
              req.Req.raw
            = Some (T.String "no")
         && T.get_path [ "model_providers"; "other"; "name" ] req.Req.raw
            = Some (T.String "Other provider")
         && (match T.get_path [ "model_providers" ] req.Req.raw with
             | Some (T.Table entries) ->
                 List.sort String.compare (List.map fst entries)
                 = [ "gateway"; "other" ]
             | _ -> false)
     | _ -> false);
  check "required_provider_definitions_are_validated_without_local_defaults"
    (let required_local =
       "model_provider = 'gateway'\n\
        [model_providers.gateway]\nname = 'Managed gateway'\n\
        base_url = 'https://gateway.example.test/v1'\n\
        requires_openai_auth = true\n\
        [model_providers.gateway.http_headers]\nX-Managed = 'yes'\n"
     in
     (* the local definition itself is valid; it cannot repair an
        invalid required (requirements) definition *)
     (match Ty.decode (parse required_local) with
     | Ok cfg -> cfg.Ty.raw = parse required_local
     | Error _ -> false)
     && List.for_all
          (fun (invalid, needle) ->
            match
              Req.compose_requirements ~hostname:None
                [
                  {
                    Req.source = Req.Unknown;
                    contents = invalid;
                    base_dir = None;
                  };
                ]
            with
            | Error e -> Req.composition_error_to_string e = needle
            | Ok _ -> false)
          [
            ( "[model_providers.gateway]\n\
               base_url = 'https://example.test'\n",
              "failed to parse merged requirements: model_providers.gateway: \
               provider name must not be empty" );
            ( "[model_providers.openai]\nname = 'Reserved'\n",
              "failed to parse merged requirements: model_providers contains \
               reserved built-in provider IDs: `openai`. Built-in \
               providers cannot be overridden. Rename your custom \
               provider (for example, `openai-custom`)." );
            ( "[model_providers.gateway]\nname = 'Gateway'\n\
               [model_providers.gateway.aws]\nregion = 'us-east-1'\n",
              "failed to parse merged requirements: model_providers.gateway: \
               provider aws is only supported for `amazon-bedrock` or \
               `amazon-bedrock-runtime`" );
          ]);
  check "composition_applies_each_layers_base_and_home_to_policy"
    (let module Fs = Codex_config.Codex_config_filesystem_constraints in
     let first =
       ( {
           Fs.convention = Fs.Windows;
           base_dir = Some "C:\\first";
           home_dir = Some "C:\\Users\\first";
         },
         [
           "private"; "~/secret"; "private"; "C:\\";
           "\\\\server\\share\\"; "private/*.key";
         ] )
     in
     let second =
       ( {
           Fs.convention = Fs.Windows;
           base_dir = Some "D:\\second";
           home_dir = Some "D:\\Users\\second";
         },
         [ "private"; "~/secret" ] )
     in
     match Fs.compose_deny_read [ first; second ] with
     | Error _ -> false
     | Ok deny_read -> (
         let policy =
           {
             Fs.kind = "restricted";
             glob_scan_max_depth = Some 7;
             entries = [ { Fs.path = "file:///C:/allowed"; access = `Write } ];
           }
         in
         let expected =
           [
             ("file:///C:/allowed", `Write);
             ("file:///D:/second/private", `Deny);
             ("file:///D:/Users/second/secret", `Deny);
             ("file:///C:/first/private", `Deny);
             ("file:///C:/Users/first/secret", `Deny);
             ("file:///C:/", `Deny);
             ("file://server/share", `Deny);
             ("C:\\first\\private/*.key", `Deny);
           ]
         in
         match Fs.apply_to_policy ~convention:Fs.Windows deny_read policy with
         | Error _ -> false
         | Ok applied ->
             List.map (fun e -> (e.Fs.path, e.Fs.access)) applied.Fs.entries
             = expected
             && applied.Fs.kind = "restricted"
             && applied.Fs.glob_scan_max_depth = Some 7
             && (match
                   Fs.apply_to_policy ~convention:Fs.Windows deny_read applied
                 with
                | Ok again -> again = applied
                | Error _ -> false)
             && Fs.apply_to_policy ~convention:Fs.Posix deny_read applied
                = Error
                    "invalid permissions.filesystem.deny_read path: \
                     D:\\second\\private is not an absolute POSIX \
                     path"));
  check "common_parser_uses_supplied_windows_drive_and_glob_separators"
    (let module Fs = Codex_config.Codex_config_filesystem_constraints in
     let context =
       {
         Fs.convention = Fs.Windows;
         base_dir = Some "C:\\base\\cwd";
         home_dir = None;
       }
     in
     List.map
       (fun (input, expected) ->
         Fs.resolve_pattern context input
         = Ok { Fs.text = expected; glob = true })
       [
         ("C:private\\*.key", "C:\\base\\cwd\\private/*.key");
         ("D:\\*.key", "D:\\/*.key");
         ("\\private\\*.key", "C:\\private/*.key");
       ]
     |> List.for_all Fun.id
     && Surface.deny_read_pattern_valid "C:\\Users\\alice\\.ssh"
     && Surface.deny_read_pattern_valid "C:/Users/alice/.ssh");
  check "windows_denial_globs_reject_ambiguous_roots_and_streams"
    (List.for_all
       (fun input -> not (Surface.deny_read_pattern_valid input))
       [
         "\\\\?\\C:\\private";
         "\\\\*\\share\\private";
         "D:*.key";
         "private\\*\\file:stream";
         "C:file.txt:stream";
       ]);
  check "failed_nested_composition_restores_outer_context_and_then_native_resolution"
    (let module Fs = Codex_config.Codex_config_filesystem_constraints in
     let outer =
       {
         Fs.convention = Fs.Posix;
         base_dir = Some "/outer";
         home_dir = None;
       }
     in
     let native_before =
       Fs.resolve_pattern
         { Fs.convention = Fs.Posix; base_dir = Some "/native"; home_dir = None }
         "private"
     in
     Fs.compose_deny_read
       [
         ( {
             Fs.convention = Fs.Windows;
             base_dir = None;
             home_dir = None;
           },
           [ "relative" ] );
       ]
     = Error "missing base directory for deny_read pattern"
     && Fs.resolve_pattern outer "private"
        = Ok { Fs.text = "/outer/private"; glob = false }
     && Fs.resolve_pattern
          { Fs.convention = Fs.Posix; base_dir = Some "/native"; home_dir = None }
          "private"
        = native_before);
  check "native_guard_and_supplied_native_facts_use_the_same_parser"
    (let module Fs = Codex_config.Codex_config_filesystem_constraints in
     let context =
       {
         Fs.convention = Fs.Posix;
         base_dir = Some "/base";
         home_dir = Some "/home/alice";
       }
     in
     List.map (Fs.resolve_pattern context) [ "./private"; "~/secret/*.txt" ]
     = [
         Ok { Fs.text = "/base/private"; glob = false };
         Ok { Fs.text = "/home/alice/secret/*.txt"; glob = true };
       ]
     && Surface.resolve_deny_read ~base_dir:"/base"
          ~home:(Some "/home/alice") "./private"
        = Ok "/base/private"
     && Surface.resolve_deny_read ~base_dir:"/base"
          ~home:(Some "/home/alice") "~/secret/*.txt"
        = Ok "/home/alice/secret/*.txt");
  
  check "missing_supplied_home_does_not_fall_back_to_native_home"
    (let module Fs = Codex_config.Codex_config_filesystem_constraints in
     Fs.compose_deny_read
       [
         ( {
             Fs.convention = Fs.Windows;
             base_dir = Some "C:\\base";
             home_dir = None;
           },
           [ "~/secret" ] );
       ]
     = Error "missing home directory for deny_read pattern"
     && Surface.resolve_deny_read ~base_dir:"/C:/base" ~home:None
          "~/secret"
        = Error "missing home directory for deny_read pattern");
  check "denial_resolution_rejects_glob_syntax_in_supplied_facts"
    (List.for_all
       (fun fact ->
         List.for_all
           (fun (input, expected) ->
             Surface.resolve_deny_read ~base_dir:fact ~home:(Some fact)
               input
             = Error expected)
           [ ("private/*.key",
              "deny_read base directory contains glob syntax" );
            ( "~/private/*.key",
              "deny_read home directory contains glob syntax" );
            ("private/key", "deny_read base directory contains glob syntax");
            ( "~/private/key",
              "deny_read home directory contains glob syntax" ) ])
       [ "/home/sam[1]"; "/C:/Users/sam[1]" ]);
  check "native_and_supplied_denials_reject_the_same_unsafe_facts"
    (List.for_all
       (fun (input, expected) ->
         Surface.resolve_deny_read ~base_dir:"/tmp/sam[1]"
           ~home:(Some "/tmp/sam[1]") input
         = Error expected)
       [ ("private/*.key",
              "deny_read base directory contains glob syntax" );
            ( "~/private/*.key",
              "deny_read home directory contains glob syntax" );
            ("private/key", "deny_read base directory contains glob syntax");
            ( "~/private/key",
              "deny_read home directory contains glob syntax" ) ]
    && Surface.resolve_deny_read ~base_dir:"/tmp/sam" ~home:(Some "/tmp/sam")
         "private/key"
       = Ok "/tmp/sam/private/key");
  check "permission_config_merges_legacy_fields_without_changing_sources"
    (let root = "/home/alice" in
     let cloud =
       State.layer_entry
         (LS.Enterprise_managed { id = "policy"; name = "policy" })
         (parse
            (Printf.sprintf
               "default_permissions = ':read-only'\n\
                [sandbox_workspace_write]\nwritable_roots = ['%s']\n\
                exclude_tmpdir_env_var = true\n"
               root))
     in
     let user_layer =
       State.layer_entry
         (LS.User { file = root ^ "/config.toml"; profile = None })
         (parse "[sandbox_workspace_write]\nnetwork_access = true\n")
     in
     let managed =
       State.layer_entry LS.Legacy_managed_config_toml_from_mdm
         (parse "sandbox_mode = 'workspace-write'\n")
     in
     let stack =
       { State.layers = [ cloud; user_layer; managed ]; user_config_generation = 0L }
     in
     let original = State.effective_config stack in
     let workspace_write : Ty.sandbox_workspace_write =
       {
         writable_roots = [ root ];
         network_access = true;
         exclude_tmpdir_env_var = true;
         exclude_slash_tmp = false;
       }
     in
     Perm.resolve_permission_config
       ~layers:
         [
           (false, None, Some ":read-only");
           (false, None, None);
           (false, Some Ty.Workspace_write, None);
         ]
       ~sandbox_mode:(Some Ty.Workspace_write)
       ~default_permissions:(Some ":read-only")
       ~workspace_write:(Some workspace_write) ~sandbox_mode_override:None
     = Some
         (Perm.Legacy
            { mode = Ty.Workspace_write; workspace_write = Some workspace_write })
     && Perm.translate_legacy_permissions Ty.Workspace_write
          (Some workspace_write) ~platform:Ty.Posix
          ~windows_sandbox_disabled:true
        = Perm.Profile_workspace_write
            {
              writable_roots = [ root ];
              network_enabled = true;
              exclude_tmpdir_env_var = true;
              exclude_slash_tmp = false;
            }
     && Hashtbl.find_opt (State.origins stack) "sandbox_mode"
        = Some LS.Legacy_managed_config_toml_from_mdm
     && Hashtbl.find_opt (State.origins stack)
          "sandbox_workspace_write.network_access"
        = Some (LS.User { file = root ^ "/config.toml"; profile = None })
     && State.effective_config stack = original);
  check "permission_config_preserves_mixed_selector_precedence"
    (List.for_all
       (fun (layers, sandbox_mode, default_permissions, expected) ->
         Perm.resolve_permission_config ~layers ~sandbox_mode
           ~default_permissions ~workspace_write:None
           ~sandbox_mode_override:None
         = Some expected
         && Perm.resolve_permission_config ~layers ~sandbox_mode
              ~default_permissions ~workspace_write:None
              ~sandbox_mode_override:(Some Ty.Read_only)
            = Some (Perm.Legacy { mode = Ty.Read_only; workspace_write = None }))
       [
         ( [
             (false, None, Some ":workspace");
             (true, None, None);
             (false, Some Ty.Read_only, None);
           ],
           Some Ty.Read_only,
           Some ":workspace",
           Perm.Legacy { mode = Ty.Read_only; workspace_write = None } );
         ( [
             (false, Some Ty.Read_only, None);
             (true, None, None);
             (false, None, Some ":workspace");
           ],
           Some Ty.Read_only,
           Some ":workspace",
           Perm.Named { id = ":workspace" } );
         ( [
             (false, None, None);
             (true, None, Some ":workspace");
             (false, Some Ty.Read_only, None);
           ],
           Some Ty.Read_only,
           Some ":workspace",
           Perm.Named { id = ":workspace" } );
         ( [
             (false, Some Ty.Read_only, Some ":workspace");
             (true, None, None);
             (false, None, None);
           ],
           Some Ty.Read_only,
           Some ":workspace",
           Perm.Named { id = ":workspace" } );
       ]);
  check "permission_config_translation_uses_executor_sandbox_availability"
    (Perm.translate_legacy_permissions Ty.Workspace_write None
       ~platform:Ty.Windows ~windows_sandbox_disabled:true
     = Perm.Profile_read_only);
  check "set_user_plugin_enabled_writes_plugin_entry"
    (let written = Surface.set_user_plugin_enabled (parse "") "demo@market" true in
     written = parse "[plugins.'demo@market']\nenabled = true\n"
     && parse (T.to_string written) = written
     && T.to_string written
        = "\n[plugins]\n\n[plugins.\"demo@market\"]\nenabled = true\n");

  check "set_user_plugin_enabled_preserves_existing_plugin_fields"
    (Surface.set_user_plugin_enabled
       (parse "[plugins.'demo@market']\nenabled = false\nsource = '/tmp/plugin'\n")
       "demo@market" true
     = parse "[plugins.'demo@market']\nenabled = true\nsource = '/tmp/plugin'\n");

  check "clear_user_plugin_removes_empty_plugins_table"
    (let cleared =
       Surface.clear_user_plugin
         (parse "[plugins.'demo@market']\nenabled = true\n")
         "demo@market"
     in
     (* upstream asserts the file contents are exactly "" *)
     cleared = T.Table [] && T.to_string cleared = "");
  check "clear_user_plugin_missing_entry_does_not_create_config"
    (Surface.clear_user_plugin (parse "") "demo@market" = parse ""
    && T.get "plugins"
         (Surface.clear_user_plugin (parse "model = 'x'\n") "demo@market")
       = None
    && Surface.clear_user_plugin
         (parse "[plugins.'demo@market']\nenabled = true\n")
         "demo@market"
       = parse "");
  check "set_user_plugin_enabled_follows_config_symlink"
    (let base =
       Printf.sprintf "%s/occx-config-plugin-symlink-%d"
         (Filename.get_temp_dir_name ()) (Unix.getpid ())
     in
     let home = base ^ "/home" and target_dir = base ^ "/target" in
     let mkdir path =
       try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
     in
     mkdir base;
     mkdir home;
     mkdir target_dir;
     let target = target_dir ^ "/config.toml" in
     let oc = open_out_bin target in
     output_string oc "model = 'kept'\n[plugins.p]\nversion = '1'\n";
     close_out oc;
     (try Unix.unlink (home ^ "/config.toml")
      with Unix.Unix_error _ -> ());
     Unix.symlink target (home ^ "/config.toml");
     match
       Shallow.set_user_plugin_enabled_file ~codex_home:home
         ~plugin_key:"p" ~enabled:true
     with
     | Error _ -> false
     | Ok () ->
         (Unix.lstat (home ^ "/config.toml")).Unix.st_kind = Unix.S_LNK
         &&
         let ic = open_in_bin target in
         let contents = really_input_string ic (in_channel_length ic) in
         close_in ic;
         match T.parse contents with
         | Ok value ->
             T.get "model" value = Some (T.String "kept")
             && T.get_path [ "plugins"; "p"; "enabled" ] value
                = Some (T.Boolean true)
             && T.get_path [ "plugins"; "p"; "version" ] value
                = Some (T.String "1")
         | Error _ -> false);
  check "adds_enterprise_requirements_in_order"
    (let bundle =
       Cloud.fixture_into_bundle
         (Cloud.fixture_add_enterprise_requirement
            (Cloud.fixture_enterprise_requirement "first")
            "second")
     in
     bundle.Cloud.requirements_enterprise_managed
     = [
         {
           Cloud.id = "req_1";
           name = "Base requirements";
           contents = "first";
         };
         { Cloud.id = "req_2"; name = "Requirements 2"; contents = "second" };
       ]
     && bundle.Cloud.config_enterprise_managed = []
     && (Cloud.fixture_into_bundle
           (Cloud.fixture_add_enterprise_config
              (Cloud.fixture_enterprise_config "first")
              "second"))
          .Cloud.config_enterprise_managed
        = [
            { Cloud.id = "cfg_1"; name = "Base config"; contents = "first" };
            { Cloud.id = "cfg_2"; name = "Config 2"; contents = "second" };
          ]);
  check "loader_returns_session_and_user_sources"
    (let provider =
       {
         Prov.default_provider with
         Prov.name = "local";
         base_url = Some "http://127.0.0.1:8061/api/codex";
         supports_websockets = true;
         supports_standalone_web_search = true;
       }
     in
     let sources =
       [
         Thread.Session
           {
             Thread.model_provider = Some "local";
             model_providers = [ ("local", provider) ];
             features = [ ("plugins", false) ];
           };
         Thread.User ();
       ]
     in
     let loader = Thread.static_thread_config_loader sources in
     loader.Thread.load { Thread.thread_id = Some "thread-1"; cwd = None }
     = Ok sources);
  check "loader_translates_sources_to_config_layers"
    (let provider =
       {
         Prov.default_provider with
         Prov.name = "local";
         base_url = Some "http://127.0.0.1:8061/api/codex";
         supports_websockets = true;
         supports_standalone_web_search = true;
       }
     in
     let loader =
       Thread.static_thread_config_loader
         [
           Thread.User ();
           Thread.Session
             {
               Thread.model_provider = Some "local";
               model_providers = [ ("local", provider) ];
               features = [ ("plugins", false) ];
             };
         ]
     in
     match
       Thread.load_config_layers loader
         { Thread.thread_id = None; cwd = Some "/tmp/project" }
     with
    | Ok [ layer ] ->
        let rec canon = function
          | T.Table entries ->
              T.Table
                (List.sort
                   (fun (a, _) (b, _) -> String.compare a b)
                   (List.map (fun (k, v) -> (k, canon v)) entries))
          | T.Array xs -> T.Array (List.map canon xs)
          | v -> v
        in
        canon layer
        = canon
            (parse
               "model_provider = 'local'\n\
                [model_providers.local]\nname = 'local'\n\
                base_url = 'http://127.0.0.1:8061/api/codex'\n\
                wire_api = 'responses'\nrequires_openai_auth = false\n\
                supports_websockets = true\n\
                supports_standalone_web_search = true\n\
                [features]\nplugins = false\n")
    | _ -> false);
  check "load_thread_config_calls_remote_service"
    (let provider =
       {
         Prov.default_provider with
         Prov.name = "Local";
         base_url = Some "http://127.0.0.1:8061/api/codex";
         model_catalog_url =
           Some "http://127.0.0.1:8061/api/codex/models";
         usage_url = Some "http://127.0.0.1:8061/api/codex/usage/me";
         query_params = Some [ ("api-version", "2026-04-16") ];
         http_headers = Some [ ("X-Test", "enabled") ];
         env_http_headers = Some [ ("X-Env", "LOCAL_HEADER") ];
         request_max_retries = Some 7L;
         stream_max_retries = Some 8L;
         stream_idle_timeout_ms = Some 9000L;
         websocket_connect_timeout_ms = Some 10000L;
         supports_websockets = true;
         supports_standalone_web_search = true;
       }
     in
     let expected =
       [
         Thread.Session
           {
             Thread.model_provider = Some "local";
             model_providers = [ ("local", provider) ];
             features = [ ("plugins", false); ("tools", true) ];
           };
         Thread.User ();
       ]
     in
     let seen = ref None in
     let call ~endpoint ~path ~timeout ~framed_request =
       seen := Some (endpoint, path, timeout, framed_request);
       Ok
         (Thread.grpc_frame
            (Thread.encode_load_thread_config_response expected))
     in
     let loader =
       Thread.remote_thread_config_loader_new "http://127.0.0.1:8061"
     in
     match
       Thread.remote_thread_config_load ~call loader
         {
           Thread.thread_id = Some "thread-1";
           cwd = Some "/workspace/project";
         }
     with
     | Ok sources -> (
         List.length sources = 2
         &&
         match (sources, !seen) with
         | [ Thread.Session session; Thread.User () ],
           Some (endpoint, path, timeout, framed) ->
             endpoint = "http://127.0.0.1:8061"
             && path = "/codex.thread_config.v1.ThreadConfigLoader/Load"
             && timeout = "5000000u"
             && session.Thread.model_provider = Some "local"
             && List.sort compare session.Thread.features
                = [ ("plugins", false); ("tools", true) ]
             &&
             (match
                Thread.decode_load_thread_config_request
                  (match Thread.grpc_unframe framed with
                   | Ok payload -> payload
                   | Error _ -> "")
              with
              | Ok context ->
                  context.Thread.thread_id = Some "thread-1"
                  && context.Thread.cwd = Some "/workspace/project"
              | Error _ -> false)
             &&
             (match session.Thread.model_providers with
              | [ ("local", decoded) ] ->
                  decoded.Prov.name = "Local"
                  && decoded.Prov.base_url
                     = Some "http://127.0.0.1:8061/api/codex"
                  && decoded.Prov.request_max_retries = Some 7L
                  && decoded.Prov.supports_websockets
              | _ -> false)
         | _ -> false)
     | Error _ -> false);
  check "load_thread_config_request_sets_timeout"
    (let captured = ref None in
     let loader =
       Thread.remote_thread_config_loader_with_call
         ~call:(fun ~endpoint:_ ~path:_ ~timeout ~framed_request:_ ->
           captured := Some timeout;
           Error (Thread.Grpc_unavailable, "unavailable"))
         (Thread.remote_thread_config_loader_new "http://127.0.0.1:8061")
     in
     let _ =
       loader.Thread.load { Thread.thread_id = None; cwd = None }
     in
     !captured = Some "5000000u"
     && Thread.remote_thread_config_load_timeout_secs = 5);
  check "model_provider_proto_roundtrips_through_domain_type"
    (let expected =
       {
         Prov.default_provider with
         Prov.name = "Local";
         base_url = Some "http://127.0.0.1:8061/api/codex";
         model_catalog_url =
           Some "http://127.0.0.1:8061/api/codex/models";
         usage_url = Some "http://127.0.0.1:8061/api/codex/usage/me";
         auth = None;
         query_params = Some [ ("api-version", "2026-04-16") ];
         http_headers = Some [ ("X-Test", "enabled") ];
         env_http_headers = Some [ ("X-Env", "LOCAL_HEADER") ];
         request_max_retries = Some 7L;
         stream_max_retries = Some 8L;
         stream_idle_timeout_ms = Some 9000L;
         websocket_connect_timeout_ms = Some 10000L;
         supports_websockets = true;
         supports_standalone_web_search = true;
         project_id = Some "vertex-project";
         location = Some "us-central1";
         credential_file = Some "/workspace/adc.json";
       }
     in
     List.for_all
       (fun capabilities ->
         let expected = { expected with Prov.capabilities } in
         match
           Thread.decode_model_provider
             (Thread.encode_model_provider "local" expected)
         with
         | Ok (id, actual) ->
             id = "local"
             && { actual with Prov.raw = expected.Prov.raw } = expected
         | Error _ -> false)
       [
         None;
         Some Prov.default_capabilities;
         Some
           {
             Prov.default_capabilities with
             Prov.cyber_access_programs = Some false;
           };
         Some
           {
             Prov.default_capabilities with
             Prov.cyber_access_programs = Some true;
           };
       ]);
  check "model_provider_proto_defaults_missing_fields"
    (let expected =
       {
         Prov.default_provider with
         Prov.name = "Local";
         base_url = Some "http://127.0.0.1:8061/api/codex";
         supports_standalone_web_search = false;
         usage_url = None;
       }
     in
     match
       Thread.decode_model_provider
         (Thread.encode_model_provider "local" expected)
     with
     | Ok (id, actual) ->
         id = "local"
         && { actual with Prov.raw = expected.Prov.raw } = expected
         && actual.Prov.supports_standalone_web_search = false
     | Error _ -> false)

let registry =
  [
    "application_network_defaults_to_enabled_and_denies_unlisted_domains";
    "application_network_is_preserved_from_each_managed_source";
    "application_network_uses_regular_toml_precedence";
    "legacy_application_merge_uses_whole_table_precedence";
    "invalid_application_policy_is_rejected_before_layer_overrides";
    "cloud_bundle_application_network_uses_managed_precedence";
    "workload_grant_routes_are_atomic_managed_requirements";
    "workload_grants_keep_their_source_and_share_storage_across_snapshots";
    "workload_grants_keep_the_strict_application_table_unchanged";
    "storage_requirements_project_and_protect_only_managed_settings";
    "storage_requirements_reject_relative_paths_and_non_path_values";
    "storage_requirements_reject_unknown_keys";
    "cloud_storage_layers_preserve_independent_fields_and_precedence";
    "import_requirement_preserves_unset_and_explicit_values";
    "import_requirement_uses_normal_managed_toml_precedence";
    "legacy_merge_uses_whole_table_precedence";
    "invalid_import_requirement_is_rejected_even_when_overridden";
    "webmcp_requirements_preserve_explicit_values_and_omission";
    "webmcp_requirements_reject_non_booleans";
    "extension_headers_preserve_templates_and_explicit_disablement";
    "extension_headers_reject_malformed_entries";
    "extension_headers_remain_scoped_to_extension";
    "request_header_debug_redacts_values_in_parent_requirements";
    "browser_use_origin_policies_round_trip";
    "computer_use_config_round_trips";
    "runtime_provider_accepts_aws_profile_and_region_overrides";
    "custom_provider_still_rejects_aws_auth";
    "explicit_catalog_policy_preserves_precedence_over_the_legacy_switch";
    "legacy_scope_applies_only_to_models_without_catalog_policy";
    "required_models_preserve_cua_allowance_and_disable_all_tools_scoring";
    "legacy_cua_opt_in_and_disabled_feature_preserve_scoring_behavior";
    "hooks_file_deserializes_existing_json_shape";
    "hooks_file_deserializes_mcp_tool_handler_with_json_inputs";
    "hooks_file_rejects_mcp_tool_handler_with_null_input";
    "hooks_file_rejects_events_outside_hooks_object";
    "hook_events_deserialize_from_toml_arrays_of_tables";
    "hooks_toml_deserializes_inline_events_and_state_map";
    "managed_hooks_requirements_flatten_hook_events";
    "hook_events_deserialize_windows_override_from_toml";
    "hook_events_deserialize_camel_case_windows_override_from_toml";
    "hook_handler_omits_unset_optional_policies";
    "hook_failure_policy_rejects_unknown_values";
    "bundled_skills_follow_effective_configuration";
    "malformed_bundled_skills_config_defaults_to_enabled";
    "session_flags_can_reenable_user_disabled_path";
    "session_flags_can_disable_user_enabled_path";
    "preserves_name_selectors";
    "preserves_order_across_path_and_name_selectors";
    "path_rule_disables_selected_path";
    "later_name_rule_reenables_path_disabled_skill";
    "later_path_rule_reenables_one_skill_disabled_by_name";
    "catalog_layout_can_override_a_grouped_lower_layer_with_legacy";
    "config_toml_deserializes_model_availability_nux";
    "config_toml_deserializes_status_line_use_colors_disabled";
    "config_toml_deserializes_terminal_resize_reflow_config";
    "test_tui_vim_mode_default_true";
    "tui_theme_deserializes_from_toml";
    "tui_session_picker_view_deserializes_from_toml";
    "tui_resume_cwd_deserializes_from_toml";
    "tui_pet_deserializes_from_toml";
    "tui_pet_anchor_deserializes_from_toml";
    "tui_pet_anchor_rejects_unknown_value";
    "empty_tui_table_uses_config_defaults";
    "test_tui_notifications_true";
    "test_tui_notifications_custom_array";
    "test_tui_notification_method";
    "test_tui_notification_condition_always";
    "test_tui_notification_condition_rejects_unknown_value";
    "formatting_characters_cannot_replace_list_shortcuts";
    "action_under_global_context_is_accepted";
    "transcript_find_accepts_custom_chords_and_can_be_disabled";
    "activity_focus_accepts_custom_chords_and_can_be_disabled";
    "minus_bindings_under_global_context_are_accepted";
    "function_keys_through_f24_are_accepted";
    "command_modifier_aliases_normalize_to_super";
    "normalizes_each_stroke_in_a_key_chord";
    "deserializes_a_two_stroke_global_key_chord";
    "keeps_single_keys_and_chords_as_alternative_bindings";
    "rejects_chords_longer_than_two_strokes";
    "rejects_an_invalid_second_chord_stroke";
    "preserves_keybinding_validation_errors_when_deserializing_toml";
    "constrained_allow_any_accepts_any_value";
    "constrained_allow_any_default_uses_default_value";
    "constrained_allow_only_rejects_different_values";
    "constrained_normalizer_applies_on_init_and_set";
    "constrained_add_validator_composes_with_existing_validator";
    "constrained_new_rejects_invalid_initial_value";
    "constrained_set_rejects_invalid_value_and_leaves_previous";
    "constrained_can_set_allows_probe_without_setting";
    "os_host_name_matches_normalized_kernel_hostname";
    "normalize_fqdn_candidate_accepts_dns_qualified_name";
    "normalize_fqdn_candidate_rejects_short_name";
    "normalize_fqdn_candidate_trims_trailing_dot_and_normalizes_case";
    "sandbox_mode_uses_executor_platform_and_sandbox_level";
    "thread_unload_delay_requires_nonnegative_seconds";
    "forced_chatgpt_workspace_id_accepts_single_string";
    "forced_chatgpt_workspace_id_accepts_string_list";
    "forced_chatgpt_workspace_id_rejects_comma_separated_string";
    "amazon_bedrock_auth_command_must_not_be_empty";
    "gcp_provider_accepts_partial_endpoint_and_auth_overrides";
    "gcp_provider_rejects_relative_credential_file";
    "ema_profiles_and_auth_modes_preserve_non_project_authority";
    "ema_registrations_require_one_atomic_non_project_source";
    "project_cannot_reenable_trusted_disabled_ema_registration";
    "non_project_auth_changes_and_ordinary_oauth_remain_allowed";
    "xaa_opt_in_requires_a_non_project_source";
    "ema_credential_names_bind_user_workspace_issuer_and_client";
    "ema_rejects_alternate_credentials_and_executor_custody";
    "confidential_ema_registration_binds_secrets_to_trusted_issuers";
    "helper_environment_follows_the_config_entry_that_selected_the_executable";
    "higher_requirements_merge_provider_fields_and_nested_tables";
    "required_provider_definitions_are_validated_without_local_defaults";
    "composition_applies_each_layers_base_and_home_to_policy";
    "common_parser_uses_supplied_windows_drive_and_glob_separators";
    "windows_denial_globs_reject_ambiguous_roots_and_streams";
    "failed_nested_composition_restores_outer_context_and_then_native_resolution";
    "native_guard_and_supplied_native_facts_use_the_same_parser";
    "missing_supplied_home_does_not_fall_back_to_native_home";
    "denial_resolution_rejects_glob_syntax_in_supplied_facts";
    "native_and_supplied_denials_reject_the_same_unsafe_facts";
    "permission_config_merges_legacy_fields_without_changing_sources";
    "permission_config_preserves_mixed_selector_precedence";
    "permission_config_translation_uses_executor_sandbox_availability";
    "set_user_plugin_enabled_writes_plugin_entry";
    "set_user_plugin_enabled_preserves_existing_plugin_fields";
    "clear_user_plugin_removes_empty_plugins_table";
    "clear_user_plugin_missing_entry_does_not_create_config";
    "set_user_plugin_enabled_follows_config_symlink";
    "adds_enterprise_requirements_in_order";
    "loader_returns_session_and_user_sources";
    "loader_translates_sources_to_config_layers";
    "load_thread_config_calls_remote_service";
    "load_thread_config_request_sets_timeout";
    "model_provider_proto_roundtrips_through_domain_type";
    "model_provider_proto_defaults_missing_fields";
  ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d misc unit cases registered; %d checks executed, %d failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
