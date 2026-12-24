(* Plugin request processor semantics (T8 appserver): the guard
   order, conversion shapes, error classification and ordered plans
   of app-server/src/request_processors/plugins.rs (2,681 lines) and
   its local/reconcile/search submodules, which earlier rounds only
   registered at catalog level (Plugin_catalog in
   codex_appserver_oauth_feedback_remote_semantics).  Every item is
   an executable pure fold / decision function / ordered plan:
   nothing dials a remote catalog, installs a bundle, runs OAuth,
   or runs a login/dialogue flow (12h hard rule to 2026-12-24
   07:36 CST); live execution and differential execution stay
   deferred past the hard rule.  All 1:1 first, masking later
   (user rule): upstream embedded constants / marketplace names /
   error wordings in scope are copied verbatim below; no credential
   value exists in this surface, so none is registered.

   Upstream (openai/codex 52baeae):
   - Plugin_processor  request_processors/plugins.rs
                       (PluginRequestProcessor: plugin/list,
                       plugin/installed, plugin/read,
                       plugin/skill/read, plugin/share/{save,
                       updateTargets,list,checkout,delete},
                       plugin/install, plugin/uninstall)
   - Plugin_conversion summary/detail/share/app conversions and
                       the curated-conflict filter in the same file
   - Plugin_errors     marketplace / install / uninstall /
                       remote-catalog / bundle / operation error
                       classification in the same file
   - Differential_scan scan registry extension mirrored in
                       COVERAGE.md; registration only, no
                       comparison executed
   - Filename_scan     standing filename-norm scan registry
                       (user rule: no serial/index/vague names)
   - Precision         constants + ordering corners

   Reuse (iron rule, CONTRACT section 6, copy-style only, no dune
   dependency on ocaml_opencode_lib): Codex_json/Codex_rpc (ococ
   lib/json.ml accessor shape, lib/mcp.ml + lib/acp.ml JSON-RPC
   framing ancestry) for wire values and error constructors;
   Codex_appserver_thread_daemon_remote string helpers.  ococ has
   no plugin marketplace/share processor, so those bodies are new
   writes over the reused wire/error shapes. *)

module J = Codex_json
module R = Codex_rpc
module H = Codex_appserver_thread_daemon_remote

let trim = H.trim
let starts_with = H.starts_with
let contains_sub = H.contains_sub
let dedupe_preserve = H.dedupe_preserve
let lowercase = String.lowercase_ascii

let wire_string s = J.String (lowercase s)

(* ---------------------------------------------------------------- *)
(* Plugin_processor: processor shape and method surface.             *)
(* ---------------------------------------------------------------- *)

module Plugin_processor = struct
  (* PluginRequestProcessor fields, declaration order. *)
  let processor_fields =
    [ "auth_manager"; "thread_manager"; "outgoing";
      "analytics_events_client"; "config_manager";
      "on_effective_plugins_changed" ]

  (* Public entry points: each maps the *_response result into
     Some(ClientResponsePayload); errors pass through unchanged. *)
  let methods =
    [ ("plugin/list", "plugin_list_response");
      ("plugin/installed", "plugin_installed_response");
      ("plugin/read", "plugin_read_response");
      ("plugin/skill/read", "plugin_skill_read_response");
      ("plugin/share/save", "plugin_share_save_response");
      ("plugin/share/updateTargets",
       "plugin_share_update_targets_response");
      ("plugin/share/list", "plugin_share_list_response");
      ("plugin/share/checkout", "plugin_share_checkout_response");
      ("plugin/share/delete", "plugin_share_delete_response");
      ("plugin/install", "plugin_install_response");
      ("plugin/uninstall", "plugin_uninstall_response") ]

  let method_count = List.length methods

  let response_payload_present = function
    | Ok _ -> true
    | Error _ -> false

  (* plugin_redirect_mode: agent-plugin manifests redirect as
     AgentPluginV1, everything else Legacy. *)
  type redirect_mode = Agent_plugin_v1 | Legacy

  let plugin_redirect_mode ~is_agent_plugin_manifest =
    if is_agent_plugin_manifest then Agent_plugin_v1 else Legacy

  let redirect_mode_wire = function
    | Agent_plugin_v1 -> "AgentPluginV1"
    | Legacy -> "Legacy"

  (* on_effective_plugins_changed: clear caches first, then
     invalidate MCP runtimes for the reason, then refresh hooks. *)
  let effective_plugins_changed_plan =
    [ "clear_plugin_related_caches:plugins_manager.clear_cache";
      "clear_plugin_related_caches:skills_service.clear_cache";
      "thread_manager.invalidate_mcp_runtimes_for(reason)";
      "thread_manager.refresh_hook_runtimes" ]

  let clear_plugin_related_caches_plan =
    [ "plugins_manager.clear_cache"; "skills_service.clear_cache" ]

  (* load_latest_config error mapping. *)
  let load_latest_config_error err =
    R.internal_error ("failed to reload config: " ^ err)

  (* load_shared_plugin_ids_by_local_path error mapping. *)
  let shared_plugin_ids_error err =
    R.internal_error
      ("failed to load plugin share local path mapping: " ^ err)

  (* remote_plugin_service_config: runtime auth is resolved first
     (its error is internal, verbatim) and discarded; the service
     config derives from config.plugins_config_input(). *)
  let remote_service_config_plan =
    [ "thread_manager.runtime_auth_for_config(config)?";
      "plugins_manager.remote_plugin_service_config\
       (config.plugins_config_input())" ]

  let remote_service_config_auth_error err = R.internal_error err

  (* ---- plugin/list --------------------------------------------- *)

  type marketplace_kind = Local | Vertical | Workspace_directory
                        | Shared_with_me | Created_by_me_remote

  (* PluginListMarketplaceKind serde renames, verbatim. *)
  let marketplace_kind_wire = function
    | Local -> "local"
    | Vertical -> "vertical"
    | Workspace_directory -> "workspace-directory"
    | Shared_with_me -> "shared-with-me"
    | Created_by_me_remote -> "created-by-me-remote"

  (* cwds defaults to []; marketplaceKinds defaults to [Local] and
     explicitness is remembered for the global-remote inclusion. *)
  let list_defaults ~cwds ~marketplace_kinds =
    let roots = match cwds with Some roots -> roots | None -> [] in
    let explicit = marketplace_kinds <> None in
    let kinds =
      match marketplace_kinds with Some kinds -> kinds | None -> [ Local ]
    in
    (roots, explicit, kinds)

  let include_local kinds = List.mem Local kinds

  (* Empty response shape when plugins are disabled and there are
     no load errors: all three lists empty, Ok. *)
  let list_empty_response =
    J.Object
      [ ("marketplaces", J.Array []);
        ("marketplaceLoadErrors", J.Array []);
        ("featuredPluginIds", J.Array []) ]

  let list_short_circuits ~plugins_enabled ~load_error_count =
    (not plugins_enabled) && load_error_count = 0

  (* Local context is loaded only when Local is included; otherwise
     an empty-scope context over the global config. *)
  let list_context_plan ~include_local =
    if include_local then [ "load_marketplace_context(roots, config)" ]
    else
      [ "PluginMarketplaceContext{global_config:\
         config.plugins_config_input(), scopes:[], load_errors:[]}" ]

  (* forceRefetch refreshes the non-curated cache only for local
     listings, and only a true refresh fires the effective-change
     hook with NonCuratedPluginCacheRefreshed. *)
  let list_force_refetch_plan ~include_local ~force_refetch ~refreshed =
    if include_local && force_refetch && refreshed then
      [ "refresh_non_curated_plugin_cache_for_context";
        "on_effective_plugins_changed(\
         McpRefreshReason::NonCuratedPluginCacheRefreshed)" ]
    else if include_local && force_refetch then
      [ "refresh_non_curated_plugin_cache_for_context" ]
    else []

  (* Inclusion gates, in source order. *)
  type list_gates = {
    include_vertical : bool;
    include_shared_with_me : bool;
    include_created_by_me_remote : bool;
    include_workspace_directory : bool;
    include_global_remote : bool;
  }

  let list_gates ~plugins_enabled ~remote_plugins_enabled
      ~explicit_marketplace_kinds kinds =
    { include_vertical =
        plugins_enabled && List.mem Vertical kinds;
      include_shared_with_me =
        plugins_enabled && List.mem Shared_with_me kinds;
      include_created_by_me_remote =
        remote_plugins_enabled && List.mem Created_by_me_remote kinds;
      include_workspace_directory =
        plugins_enabled && List.mem Workspace_directory kinds;
      include_global_remote =
        remote_plugins_enabled && not explicit_marketplace_kinds }

  (* Catalog cache mode from forceRefetch. *)
  let catalog_cache_mode ~force_refetch =
    if force_refetch then "ForceRefetch" else "PreferCache"

  (* The vertical collection is fetched directly (ForceRefetch, no
     cache root) only while RemotePlugin is still off. *)
  let vertical_collection_plan ~include_vertical ~remote_plugin_feature =
    if include_vertical && not remote_plugin_feature then
      [ "fetch_openai_curated_remote_collection_marketplace(\
         cache_root=None, ForceRefetch)" ]
    else []

  (* Local listing runs on a blocking task; a marketplace error is
     classified with action "list marketplace plugins", a join
     error is internal with the failed-to wording. *)
  let list_local_error = function
    | `Marketplace err -> ("marketplace_error", "list marketplace plugins", err)
    | `Join err ->
        ("internal", "failed to list marketplace plugins: " ^ err, err)

  (* ---- plugin/read --------------------------------------------- *)

  type read_source = Marketplace_path of string
                   | Remote_marketplace_name of string

  (* Exactly one of marketplacePath / remoteMarketplaceName. *)
  let read_source ~marketplace_path ~remote_marketplace_name =
    match (marketplace_path, remote_marketplace_name) with
    | Some path, None -> Ok (Marketplace_path path)
    | None, Some name -> Ok (Remote_marketplace_name name)
    | Some _, Some _ | None, None ->
        Error
          (R.invalid_request
             "plugin/read requires exactly one of marketplacePath or \
              remoteMarketplaceName")

  (* Config cwd is the marketplace path's parent, local reads only. *)
  let parent_path path =
    match String.rindex_opt path '/' with
    | Some 0 -> Some "/"
    | Some i -> Some (String.sub path 0 i)
    | None -> None

  let read_config_cwd = function
    | Marketplace_path path -> parent_path path
    | Remote_marketplace_name _ -> None

  (* Auth with http factory replaces the application network
     policy before the read; absent auth leaves config untouched. *)
  let read_auth_plan ~has_auth_with_factory =
    if has_auth_with_factory then
      [ "config.application_network_policy = factory.network_policy" ]
    else []

  (* Remote read guard order: Plugins feature, service config,
     remote plugin id validation, fetch. *)
  let remote_read_guard ~plugins_feature ~remote_marketplace_name =
    if not plugins_feature then
      Error
        (R.invalid_request
           ("remote plugin read is not enabled for marketplace "
            ^ remote_marketplace_name))
    else Ok ()

  let remote_read_plan =
    [ "remote_plugin_service_config";
      "validate_remote_plugin_id(plugin_name)";
      "fetch_remote_plugin_detail";
      "load_plugin_app_summaries";
      "convert_remote_plugins(remote_plugin_detail_to_info)" ]

  let remote_read_fetch_context = "read remote plugin details"

  (* Local share-context hydration never fails the read: missing
     principals keep the local mapping plus remote version and
     can-publish flag; missing context or fetch error keeps the
     local mapping unchanged. *)
  type share_hydration =
    | Hydrated_with_principals
    | Local_plus_remote_version
    | Local_unchanged_no_context
    | Local_unchanged_fetch_error
    | No_local_share_context

  let share_hydration ~has_local_context ~fetch_outcome =
    if not has_local_context then No_local_share_context
    else
      match fetch_outcome with
      | `Some_with_principals -> Hydrated_with_principals
      | `Some_without_principals -> Local_plus_remote_version
      | `None -> Local_unchanged_no_context
      | `Error -> Local_unchanged_fetch_error

  let share_hydration_warning = function
    | Local_plus_remote_version ->
        Some
          "remote shared plugin detail did not include share \
           principals; returning local share mapping context with \
           remote version"
    | Local_unchanged_no_context ->
        Some
          "remote shared plugin detail did not include share \
           context; returning local share mapping context"
    | Local_unchanged_fetch_error ->
        Some
          "failed to hydrate local plugin share context; returning \
           local share mapping context"
    | Hydrated_with_principals | No_local_share_context -> None

  (* Onboarding skill (local): plugin enabled, onboarding path
     present, and a visible enabled skill at exactly that path. *)
  let local_onboarding_skill ~plugin_enabled ~onboarding_path skills =
    if not plugin_enabled then None
    else
      match onboarding_path with
      | None -> None
      | Some path ->
          List.find_opt
            (fun (enabled, skill_path) -> enabled && skill_path = Some path)
            skills

  (* ---- plugin/skill/read --------------------------------------- *)

  (* Guard order: config load, Plugins feature, remote id, empty
     skill name, auth, service config, fetch. *)
  let skill_read_guard ~plugins_feature ~remote_marketplace_name
      ~remote_plugin_id_valid ~skill_name =
    if not plugins_feature then
      Error
        (R.invalid_request
           ("remote plugin skill read is not enabled for marketplace "
            ^ remote_marketplace_name))
    else if not remote_plugin_id_valid then
      Error (R.invalid_request "invalid remote plugin id")
    else if skill_name = "" then
      Error
        (R.invalid_request
           "invalid remote plugin skill name: cannot be empty")
    else Ok ()

  let skill_read_fetch_context = "read remote plugin skill details"

  (* ---- plugin/share/* ------------------------------------------ *)

  (* load_plugin_share_config_and_auth: PluginSharing feature is
     the gate, with the "is not enabled" wording (distinct from
     the per-handler "is disabled" wording). *)
  let share_config_guard ~plugin_sharing_feature =
    if not plugin_sharing_feature then
      Error (R.invalid_request "plugin sharing is not enabled")
    else Ok ()

  let share_disabled_error () =
    R.invalid_request "plugin sharing is disabled"

  let invalid_remote_plugin_id_error () =
    R.invalid_request "invalid remote plugin id"

  (* share/save guard order: sharing feature, remote id shape,
     discoverability/shareTargets only on create, LISTED rejected,
     workspace principals rejected. *)
  type discoverability = Listed | Unlisted | Private

  let discoverability_wire = function
    | Listed -> "LISTED"
    | Unlisted -> "UNLISTED"
    | Private -> "PRIVATE"

  let share_save_guard ~plugin_sharing_feature ~remote_plugin_id
      ~remote_plugin_id_valid ~discoverability ~has_share_targets
      ~share_targets_have_workspace =
    if not plugin_sharing_feature then Error (share_disabled_error ())
    else if
      match remote_plugin_id with
      | Some id -> id = "" || not remote_plugin_id_valid
      | None -> false
    then Error (invalid_remote_plugin_id_error ())
    else if
      remote_plugin_id <> None
      && (discoverability <> None || has_share_targets)
    then
      Error
        (R.invalid_request
           "discoverability and shareTargets are only supported when \
            creating a plugin share; use plugin/share/updateTargets \
            to update share settings")
    else if discoverability = Some Listed then
      Error
        (R.invalid_request
           "discoverability LISTED is not supported for \
            plugin/share/save; use UNLISTED or PRIVATE")
    else if share_targets_have_workspace then
      Error
        (R.invalid_request
           "shareTargets cannot include workspace principals; use \
            discoverability UNLISTED for workspace link access")
    else Ok ()

  (* validate_client_plugin_share_targets is the workspace check
     alone, reused by updateTargets. *)
  let validate_share_targets ~has_workspace_principal =
    if has_workspace_principal then
      Error
        (R.invalid_request
           "shareTargets cannot include workspace principals; use \
            discoverability UNLISTED for workspace link access")
    else Ok ()

  (* Share handlers that re-check the feature and id, in order. *)
  let share_handler_guards =
    [ ("plugin/share/save", [ "sharing_disabled"; "remote_id_shape";
                              "create_only_fields"; "listed_rejected";
                              "workspace_targets" ]);
      ("plugin/share/updateTargets",
       [ "sharing_disabled"; "remote_id_shape"; "workspace_targets" ]);
      ("plugin/share/list", [ "sharing_disabled" ]);
      ("plugin/share/checkout",
       [ "sharing_disabled"; "remote_id_shape" ]);
      ("plugin/share/delete", [ "remote_id_shape" ]) ]

  (* ---- plugin/install + uninstall ------------------------------ *)

  (* Uninstall dispatch: an id that parses as neither a local
     PluginId nor a valid remote id is invalid; a valid remote id
     takes the remote path even if it also parses locally. *)
  type uninstall_route = Remote_uninstall | Local_uninstall

  let uninstall_route ~parses_as_plugin_id ~valid_remote_id =
    if (not parses_as_plugin_id) && not valid_remote_id then
      Error (invalid_remote_plugin_id_error ())
    else if valid_remote_id then Ok Remote_uninstall
    else Ok Local_uninstall

  (* Local uninstall: uninstall, then reload config; reload success
     fires PluginUninstalled, reload failure only clears caches
     and still returns Ok. *)
  let local_uninstall_plan ~config_reload_ok =
    [ "plugins_manager.uninstall_plugin(plugin_id)" ]
    @
    if config_reload_ok then
      [ "on_effective_plugins_changed(\
         McpRefreshReason::PluginUninstalled)" ]
    else [ "clear_plugin_related_caches" ]

  let local_uninstall_reload_warning err =
    "failed to reload config after plugin uninstall, clearing \
     plugin-related caches only: " ^ err

  (* Remote uninstall: config, runtime auth, uninstall, telemetry,
     effective-change hook only when changed, cache-removal error
     reported after telemetry/hook. *)
  let remote_uninstall_plan ~effective_plugins_changed
      ~has_cache_removal_error =
    [ "load_latest_config"; "runtime_auth_for_config";
      "uninstall_remote_plugin(effective_plugins_changed_callback)";
      "track_plugin_uninstalled(telemetry)" ]
    @ (if effective_plugins_changed then
         [ "on_effective_plugins_changed(\
            McpRefreshReason::RemotePluginUninstalled)" ]
       else [])
    @
    if has_cache_removal_error then
      [ "remote_plugin_catalog_error_to_jsonrpc(\
         \"uninstall remote plugin\")" ]
    else [ "Ok(PluginUninstallResponse)" ]

  (* Install-side refresh reasons named by the processor. *)
  let refresh_reasons =
    [ "NonCuratedPluginCacheRefreshed"; "PluginInstalled";
      "RemotePluginInstalled"; "PluginUninstalled";
      "RemotePluginUninstalled" ]
end

(* ---------------------------------------------------------------- *)
(* Plugin_conversion: summary/detail/share/app shapes.               *)
(* ---------------------------------------------------------------- *)

module Plugin_conversion = struct
  (* plugin_skills_to_info: interface icon urls are always None,
     path is the SKILL.md path, enabled is absence from the
     disabled-path set. *)
  let skill_summary_fields =
    [ "name"; "description"; "shortDescription"; "interface"; "path";
      "enabled" ]

  let skill_interface_url_fields_always_none =
    [ "iconSmallUrl"; "iconLargeUrl" ]

  let skill_enabled ~disabled_paths path =
    not (List.mem path disabled_paths)

  (* local_plugin_interface_to_info: url fields None, screenshot
     urls empty, everything else copied. *)
  let local_interface_none_fields =
    [ "composerIconUrl"; "logoUrl"; "logoUrlDark" ]

  let local_interface_empty_fields = [ "screenshotUrls" ]

  (* marketplace_plugin_source_to_info arms. *)
  let source_kinds = [ "Local{path}"; "Git{url,path,refName,sha}";
                       "Npm{package,version,registry}"; "Remote" ]

  (* share_context_for_source: only Local sources can carry a
     share context, and only via the local-path mapping; every
     other context field starts None. *)
  let share_context_for_source ~source_kind ~mapped_remote_id =
    match (source_kind, mapped_remote_id) with
    | "Local", Some remote_plugin_id -> Some remote_plugin_id
    | _ -> None

  let share_context_initial_none_fields =
    [ "remoteVersion"; "discoverability"; "shareUrl";
      "creatorAccountUserId"; "creatorName"; "sharePrincipals";
      "canPublishToWorkspace" ]

  (* convert_configured_marketplace_plugin_to_plugin_summary fixed
     fields. *)
  let configured_summary_fixed =
    [ ("remotePluginId", "None"); ("version", "None");
      ("installedAt", "None"); ("installPolicySource", "None");
      ("mustShowInstallationInterstitial", "None");
      ("availability", "Available"); ("disabledReason", "None");
      ("eligiblePlanTypes", "None") ]

  (* remote_installed_plugin_visible_marketplaces order: catalog
     remote marketplaces, created-by-me (RemotePlugin feature),
     workspace (always), shared-with-me trio (PluginSharing). *)
  let visible_marketplaces ~catalog_remote ~remote_plugin_feature
      ~plugin_sharing_feature =
    catalog_remote
    @ (if remote_plugin_feature then [ "REMOTE_CREATED_BY_ME" ] else [])
    @ [ "REMOTE_WORKSPACE" ]
    @
    if plugin_sharing_feature then
      [ "REMOTE_WORKSPACE_SHARED_WITH_ME";
        "REMOTE_WORKSPACE_SHARED_WITH_ME_PRIVATE";
        "REMOTE_WORKSPACE_SHARED_WITH_ME_UNLISTED" ]
    else []

  let openai_curated_marketplace_name = "openai-curated"
  let openai_api_curated_marketplace_name = "openai-api-curated"

  (* filter_openai_curated_installed_conflicts: names installed in
     both a curated marketplace and the remote-global marketplace
     are dropped (installed copies only) from every marketplace
     the catalog shadows; marketplaces left empty are removed.
     No conflicts: no change at all. *)
  let installed_names plugins =
    List.filter_map
      (fun (name, installed) -> if installed then Some name else None)
      plugins

  let conflicting_names ~curated_installed ~remote_global_installed =
    List.filter
      (fun name -> List.mem name remote_global_installed)
      curated_installed

  let retain_after_conflict_filter ~shadows_installed ~conflicts plugins =
    if conflicts = [] || not shadows_installed then plugins
    else
      List.filter
        (fun (name, installed) ->
          (not installed) || not (List.mem name conflicts))
        plugins

  let drop_empty_marketplaces marketplaces =
    List.filter (fun (_, plugins) -> plugins <> []) marketplaces

  (* Discoverability / role conversions are identity maps between
     the protocol and core enums. *)
  let discoverability_identity = [ "Listed"; "Unlisted"; "Private" ]
  let share_target_roles = [ "Reader"; "Editor" ]
  let share_principal_roles = [ "Reader"; "Editor"; "Owner" ]
  let share_principal_types = [ "User"; "Group"; "Workspace" ]

  (* remote_plugin_summary_to_info: enabled is summary.enabled AND
     policy allowance; installed_at becomes a unix timestamp;
     source is Remote; local version only for installed plugins. *)
  let remote_summary_enabled ~summary_enabled ~policy_allows =
    summary_enabled && policy_allows

  let remote_local_version ~installed ~local_version =
    if installed then local_version else None

  (* remote_plugin_detail_to_info: hooks/local version only when
     installed; onboarding skill needs summary enabled, Available
     availability, and an enabled skill with the onboarding name;
     remote skill path is None. *)
  let detail_local_parts ~installed =
    if installed then [ "local_version"; "hooks" ] else []

  let remote_onboarding_skill ~summary_enabled ~availability_available
      ~onboarding_name skills =
    if (not summary_enabled) || not availability_available then None
    else
      match onboarding_name with
      | None -> None
      | Some name ->
          List.find_opt
            (fun (enabled, skill_name) -> enabled && skill_name = name)
            skills

  let app_template_unavailable_reasons =
    [ "NotConfiguredForWorkspace"; "NoActiveWorkspace" ]

  (* load_plugin_app_summaries: ids deduped in first-seen order;
     metadata only when auth exists and apps are enabled for that
     auth; fresh records first, then chunked reads of
     APP_READ_MAX_IDS; a runtime-auth or read failure warns and
     stops further chunks but summaries are still produced, with
     name falling back to the app id and description None. *)
  let app_read_max_ids = 100

  let dedupe_app_ids ids = dedupe_preserve ids

  let rec chunks_of size = function
    | [] -> []
    | items ->
        let rec take n acc = function
          | [] -> (List.rev acc, [])
          | x :: rest ->
              if n = 0 then (List.rev acc, x :: rest)
              else take (n - 1) (x :: acc) rest
        in
        let chunk, rest = take size [] items in
        chunk :: chunks_of size rest

  let app_summary_fallback app_id = (app_id, None)

  let app_metadata_plan ~has_auth ~apps_enabled_for_auth =
    if has_auth && apps_enabled_for_auth then
      [ "fresh_records(app_ids, include_tools=false)";
        "read_connector_metadata in chunks of 100" ]
    else []

  (* plugin_app_category_by_id_from_value keeps only declarations
     that carry a category. *)
  let app_categories declarations =
    List.filter_map
      (fun (connector_id, category) ->
        match category with
        | Some category -> Some (connector_id, category)
        | None -> None)
      declarations

  (* plugin_hook_summary_to_info copies key and converts event. *)
  let hook_summary_fields = [ "key"; "eventName" ]

  let summary_wire sample =
    J.Object
      [ ("id", J.String sample);
        ("availability", wire_string "available") ]
end

(* ---------------------------------------------------------------- *)
(* Plugin_errors: error classification tables.                       *)
(* ---------------------------------------------------------------- *)

module Plugin_errors = struct
  (* marketplace_error: only Io is internal (failed to {action});
     every other variant is invalid_request with verbatim text. *)
  let marketplace_error ~variant ~action ~message =
    match variant with
    | "Io" -> R.internal_error ("failed to " ^ action ^ ": " ^ message)
    | "MarketplaceNotFound" | "InvalidMarketplaceFile"
    | "PluginNotFound" | "PluginNotAvailable" | "PluginsDisabled"
    | "InvalidPlugin" ->
        R.invalid_request message
    | _ -> R.internal_error message

  let marketplace_actions =
    [ "list marketplace plugins"; "read plugin details";
      "install plugin" ]

  (* plugin_install_error: invalid-request errors pass through
     first; Marketplace delegates to marketplace_error with the
     inner marketplace variant (only Io is internal, the rest are
     invalid_request); the rest are internal with per-variant
     prefixes. *)
  let install_error ~is_invalid_request ~variant
      ?(marketplace_variant = "Io") ~message () =
    if is_invalid_request then R.invalid_request message
    else
      match variant with
      | "Marketplace" ->
          marketplace_error ~variant:marketplace_variant
            ~action:"install plugin" ~message
      | "Config" ->
          R.internal_error
            ("failed to persist installed plugin config: " ^ message)
      | "Remote" ->
          R.internal_error ("failed to enable remote plugin: " ^ message)
      | "Join" | "Store" ->
          R.internal_error ("failed to install plugin: " ^ message)
      | _ -> R.internal_error message

  (* plugin_uninstall_error mirrors install; InvalidPluginId is
     unreachable because ids are validated before dispatch. *)
  let uninstall_error ~is_invalid_request ~variant ~message =
    if is_invalid_request then R.invalid_request message
    else
      match variant with
      | "Config" ->
          R.internal_error ("failed to clear plugin config: " ^ message)
      | "Remote" ->
          R.internal_error
            ("failed to uninstall remote plugin: " ^ message)
      | "Join" | "Store" ->
          R.internal_error ("failed to uninstall plugin: " ^ message)
      | "InvalidPluginId" ->
          R.internal_error "invalid plugin ids are handled above"
      | _ -> R.internal_error message

  (* remote_plugin_catalog_error_type: telemetry tag per variant. *)
  let catalog_error_types =
    [ ("AuthRequired", "remote_catalog_auth_required");
      ("UnsupportedAuthMode", "remote_catalog_unsupported_auth_mode");
      ("AuthToken", "remote_catalog_auth_token");
      ("Request", "remote_catalog_request");
      ("UnexpectedStatus", "remote_catalog_unexpected_status");
      ("Decode", "remote_catalog_decode");
      ("InvalidBaseUrl", "remote_catalog_invalid_base_url");
      ("InvalidBaseUrlPath", "remote_catalog_invalid_base_url_path");
      ("UnknownMarketplace", "remote_catalog_unknown_marketplace");
      ("UnexpectedPluginId", "remote_catalog_unexpected_plugin_id");
      ("UnexpectedSkillName", "remote_catalog_unexpected_skill_name");
      ("UnexpectedEnabledState",
       "remote_catalog_unexpected_enabled_state");
      ("InvalidPluginPath", "remote_catalog_invalid_plugin_path");
      ("PluginShareCheckoutNotAvailable",
       "remote_catalog_plugin_share_checkout_not_available");
      ("Archive", "remote_catalog_archive");
      ("ArchiveJoin", "remote_catalog_archive_join");
      ("ArchiveTooLarge", "remote_catalog_archive_too_large");
      ("MissingUploadEtag", "remote_catalog_missing_upload_etag");
      ("UnexpectedResponse", "remote_catalog_unexpected_response");
      ("InstalledPluginsFetchTimeout", "remote_catalog_timeout");
      ("CacheRemove", "remote_catalog_cache_remove") ]

  let catalog_error_type variant =
    List.assoc_opt variant catalog_error_types

  (* remote_plugin_catalog_error_to_jsonrpc: message is
     "{context}: {err}"; invalid_request only for auth-required,
     unsupported-auth, 404 status, invalid path, checkout
     unavailable, archive-too-large and unknown marketplace. *)
  let catalog_error_is_invalid_request ~variant ~status =
    match variant with
    | "AuthRequired" | "UnsupportedAuthMode" | "InvalidPluginPath"
    | "PluginShareCheckoutNotAvailable" | "ArchiveTooLarge"
    | "UnknownMarketplace" ->
        true
    | "UnexpectedStatus" -> status = Some 404
    | _ -> false

  let catalog_error_to_jsonrpc ~variant ~status ~context ~message =
    let message = context ^ ": " ^ message in
    if catalog_error_is_invalid_request ~variant ~status then
      R.invalid_request message
    else R.internal_error message

  (* remote_plugin_bundle_install_failure telemetry tags; missing
     download url and archive verification return early with
     dedicated telemetry instead of the default. *)
  let bundle_failure_types =
    [ ("MissingReleaseVersion", "remote_bundle_missing_release_version");
      ("InvalidReleaseVersion", "remote_bundle_invalid_release_version");
      ("MissingBundleDownloadUrl", "remote_bundle_missing_download_url");
      ("InvalidBundleDownloadUrl",
       "remote_bundle_invalid_download_url");
      ("UnsupportedBundleDownloadUrlScheme",
       "remote_bundle_unsupported_download_url_scheme");
      ("InvalidPluginId", "remote_bundle_invalid_plugin_id");
      ("DownloadRequest", "remote_bundle_download_request");
      ("DownloadStatus", "remote_bundle_download_status");
      ("DownloadBody", "remote_bundle_download_body");
      ("DownloadTooLarge", "remote_bundle_download_too_large");
      ("UnsupportedBundleDownloadFinalUrl",
       "remote_bundle_unsupported_download_final_url");
      ("ExtractedBundleTooLarge", "remote_bundle_extracted_too_large");
      ("Io", "remote_bundle_io");
      ("InvalidBundle", "remote_bundle_invalid_bundle");
      ("Store", "remote_bundle_store") ]

  let bundle_failure_early_telemetry = function
    | "MissingBundleDownloadUrl" -> Some "missing_download_url"
    | "ArchiveVerification" -> Some "archive_failed"
    | _ -> None

  (* Bundle install errors are always internal at the RPC layer. *)
  let bundle_install_error message =
    R.internal_error ("install remote plugin bundle: " ^ message)

  (* remote_plugin_operation_error_to_jsonrpc dispatch. *)
  let operation_error ~kind ~context ~message =
    match kind with
    | "Catalog" ->
        catalog_error_to_jsonrpc ~variant:"Request" ~status:None
          ~context ~message
    | "Bundle" -> bundle_install_error message
    | "Sync" -> R.internal_error (context ^ ": " ^ message)
    | "DisabledByAdmin" | "NotAvailable" | "InvalidRequest" ->
        R.invalid_request message
    | "Internal" -> R.internal_error message
    | _ -> R.internal_error message

  let operation_error_kinds =
    [ "Catalog"; "Bundle"; "Sync"; "DisabledByAdmin"; "NotAvailable";
      "InvalidRequest"; "Internal" ]
end

(* ---------------------------------------------------------------- *)
(* Differential_scan: registry extension, registration only.         *)
(* ---------------------------------------------------------------- *)

module Differential_scan = struct
  let entries =
    [ "plugin list defaults|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|kinds default local explicitness remembered";
      "plugin list empty short circuit|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|disabled plus no load errors returns empty ok";
      "plugin list force refetch|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|notification-order|hook only when refresh returns true";
      "plugin list inclusion gates|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|state-compare|global remote only without explicit kinds";
      "plugin list vertical collection|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|direct fetch only while remote plugin off";
      "plugin read source xor|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|exactly one source wording pinned";
      "plugin read share hydration|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|hydration failure never fails read";
      "plugin read onboarding skill|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|enabled skill at exact path only";
      "plugin skill read guards|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|feature id empty-name order pinned";
      "plugin share save guards|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|listed rejected create-only fields";
      "plugin share workspace targets|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|unlisted wording pinned";
      "plugin share disabled wordings|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|not enabled vs disabled split";
      "plugin uninstall route|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|jsonrpc-bytes|valid remote id wins over local parse";
      "plugin uninstall reload failure|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|state-compare|caches only still ok";
      "plugin remote uninstall order|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|notification-order|telemetry before cache error";
      "plugin curated conflict filter|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|state-compare|installed copies only empty marketplaces dropped";
      "plugin visible marketplaces|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|state-compare|workspace always shared trio gated";
      "plugin summary fixed fields|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|jsonrpc-bytes|availability available nulls pinned";
      "plugin remote summary enabled|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|jsonrpc-bytes|policy allowance anded";
      "plugin app summaries chunking|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|jsonrpc-bytes|dedupe first seen chunks of 100";
      "plugin app metadata failure|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|jsonrpc-bytes|warn and stop summaries still produced";
      "plugin marketplace error class|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_errors|jsonrpc-bytes|only io internal";
      "plugin install error prefixes|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_errors|jsonrpc-bytes|invalid request passes through first";
      "plugin uninstall error prefixes|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_errors|jsonrpc-bytes|invalid id unreachable wording";
      "plugin catalog error types|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_errors|state-compare|21 telemetry tags pinned";
      "plugin catalog error class|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_errors|jsonrpc-bytes|404 invalid other status internal";
      "plugin bundle failure types|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_errors|state-compare|early telemetry arms pinned";
      "plugin operation error dispatch|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_errors|jsonrpc-bytes|sync context prefix internal";
      "plugin redirect mode|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|state-compare|agent manifest selects v1 redirect";
      "plugin effective change order|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|notification-order|caches mcp hooks order pinned";
      "filename norm scan|occx/lib/appserver|codex_appserver_plugin_request_processor Filename_scan|file-compare|no serial index vague filenames";
      "plugin detail installed parts|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|jsonrpc-bytes|hooks only when installed";
      "plugin share context source|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|jsonrpc-bytes|local source mapping only";
      "plugin skill summary shape|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|jsonrpc-bytes|icon urls always null";
      "plugin interface url fields|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_conversion|jsonrpc-bytes|screenshot urls empty";
      "plugin catalog cache mode|app-server/src/request_processors/plugins.rs|codex_appserver_plugin_request_processor Plugin_processor|state-compare|force refetch selects force mode" ]

  let entry_count = List.length entries
  let first_index = 187
  let last_index = first_index + entry_count - 1
end

(* ---------------------------------------------------------------- *)
(* Filename_scan: standing filename-norm registry.                   *)
(* ---------------------------------------------------------------- *)

module Filename_scan = struct
  (* User rule: filenames must be true semantic class/module
     names.  No serial numbers, round/index suffixes, or vague
     suffixes (tail/longtail/deep/misc/extra/body/host/live alone
     and similar).  This scan is a standing registry item: every
     round re-checks the directory and registers the result;
     execution is a local directory listing, never a network or
     differential run. *)
  let forbidden_patterns =
    [ "round[0-9]"; "_r[0-9]"; "semantics[0-9]"; "precision[0-9]";
      "_[0-9]+\\.ml$"; "part[0-9]"; "_v[0-9]+\\.ml$"; "longtail";
      "_tail\\.ml$"; "_deep\\.ml$"; "misc"; "extra"; "_body\\.ml$";
      "_bodies\\.ml$"; "_host\\.ml$"; "_live\\.ml$";
      "_backends\\.ml$"; "_interpreter\\.ml$" ]

  let is_digit c = c >= '0' && c <= '9'

  let contains_digit_suffix stem =
    let n = String.length stem in
    n > 0 && is_digit stem.[n - 1]

  let vague_suffixes =
    [ "_longtail"; "_tail"; "_deep"; "_misc"; "_extra"; "_body";
      "_bodies"; "_host"; "_live"; "_backends"; "_interpreter" ]

  let has_vague_suffix stem =
    List.exists
      (fun suffix ->
        let n = String.length stem and m = String.length suffix in
        n >= m && String.sub stem (n - m) m = suffix)
      vague_suffixes

  let filename_is_normative filename =
    let stem =
      if Filename.check_suffix filename ".ml" then
        Filename.chop_suffix filename ".ml"
      else filename
    in
    (not (contains_sub stem "round"))
    && (not (contains_digit_suffix stem))
    && not (has_vague_suffix stem)

  let scan filenames =
    List.filter (fun name -> not (filename_is_normative name)) filenames

  let standing_item =
    "filename-norm scan: every round lists occx/lib/appserver \
     filenames and registers any serial/index/vague name; zero \
     residue required"
end

(* ---------------------------------------------------------------- *)
(* Precision: constants + ordering corners.                          *)
(* ---------------------------------------------------------------- *)

module Precision = struct
  let constants =
    [ ("APP_READ_MAX_IDS", "100");
      ("OPENAI_CURATED_MARKETPLACE_NAME", "openai-curated");
      ("OPENAI_API_CURATED_MARKETPLACE_NAME", "openai-api-curated");
      ("plugin_method_count", "11");
      ("catalog_error_type_count", "21");
      ("bundle_failure_type_count", "15") ]

  let ordering_corners =
    [ "share/save checks sharing feature before remote id shape";
      "share/save checks create-only fields before LISTED";
      "skill/read checks feature before id before empty name";
      "uninstall validates id before choosing remote or local";
      "remote uninstall reports cache error after telemetry";
      "list gates read explicitness before defaulting kinds";
      "curated conflict filter is a no-op without conflicts";
      "app summaries dedupe before chunking metadata reads";
      "catalog 404 is invalid_request, other statuses internal";
      "install invalid-request errors bypass variant prefixes" ]

  let self_check_values =
    [ Plugin_processor.method_count;
      List.length Plugin_errors.catalog_error_types;
      List.length Plugin_errors.bundle_failure_types;
      Differential_scan.entry_count;
      List.length Filename_scan.forbidden_patterns ]

  let trim_sample = trim "  plugin/list  "
  let starts_sample = starts_with "plugin/" "plugin/list"
end
