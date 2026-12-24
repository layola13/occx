(* Provider surface completion: upstream pub items in
   plugin-materialization whose names had no occx counterpart.
   Constants carry upstream values; structs/enums carry
   upstream fields/variants; functions carry upstream
   parameter names; bodies delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from
   the upstream body at baseline 52baeae (semantic
   deepening pass, 2026-12-24). *)

(* plugin-materialization/src/command_migration.rs: struct RewriteProfile *)
type rewrite_profile = {
  rewrite_profile_doc_file_name : Codex_json.t;
  rewrite_profile_term_variants : Codex_json.t;
  rewrite_profile_case_sensitive_term_variants : Codex_json.t;
}

(* plugin-materialization/src/command_migration.rs: enum CommandDescriptionMode *)
type command_description_mode =
  | Command_description_mode_RequireFrontmatter of Codex_json.t
  | Command_description_mode_UseSourceNameFallback of Codex_json.t

(* plugin-materialization/src/command_migration.rs: struct CommandMigrationProfile *)
type command_migration_profile = {
  command_migration_profile_rewrite_profile : Codex_json.t;
  command_migration_profile_description_mode : Codex_json.t;
}

(* plugin-materialization/src/command_migration.rs: fn count_missing_commands_with_profile *)
let count_missing_commands_with_profile ~source_commands:source_commands ~target_skills:target_skills ~profile:profile () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/command_migration.rs" ~name:"count_missing_commands_with_profile" ~params:[("source_commands", source_commands); ("target_skills", target_skills); ("profile", profile)] ~literals:[] ~numbers:[] ~calls:["missing_command_names_with_profile"; "len"]

(* plugin-materialization/src/command_migration.rs: fn missing_command_names_with_profile *)
let missing_command_names_with_profile ~source_commands:source_commands ~target_skills:target_skills ~profile:profile () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/command_migration.rs" ~name:"missing_command_names_with_profile" ~params:[("source_commands", source_commands); ("target_skills", target_skills); ("profile", profile)] ~literals:[] ~numbers:[] ~calls:["unique_supported_command_sources"; "into_iter"; "filter"; "join"; "exists"; "map"; "collect"]

(* plugin-materialization/src/command_migration.rs: fn import_commands_with_profile *)
let import_commands_with_profile ~source_commands:source_commands ~target_skills:target_skills ~profile:profile () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/command_migration.rs" ~name:"import_commands_with_profile" ~params:[("source_commands", source_commands); ("target_skills", target_skills); ("profile", profile)] ~literals:[] ~numbers:[] ~calls:["is_dir"; "new"; "create_dir_all"; "import_command_sources"; "unique_supported_command_sources"]

(* plugin-materialization/src/command_migration/plugin.rs: fn migrate_plugin_commands *)
let migrate_plugin_commands ~plugin_root:plugin_root () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/command_migration/plugin.rs" ~name:"migrate_plugin_commands" ~params:[("plugin_root", plugin_root)] ~literals:[] ~numbers:[] ~calls:["from_absolute_path"; "migrated_command_skills_root"; "is_dir"; "remove_dir_all"; "exists"; "remove_file"; "import_command_sources"; "plugin_command_sources"]

(* plugin-materialization/src/http_client_selector.rs: trait HttpClientSelector *)
let http_client_selector_methods = [ "for_current_account"; "request"; "request_for_account"; "outbound_proxy_policy" ]
type http_client_selector = { http_client_selector_call : string -> Codex_json.t -> Codex_json.t }

(* plugin-materialization/src/manifest/manifest_cache.rs: struct ManifestCache *)
type manifest_cache = {
  manifest_cache_state : Codex_json.t option;
}

(* plugin-materialization/src/manifest/manifest_cache.rs: fn load_from_path *)
let load_from_path ~plugin_root:plugin_root ~manifest_path:manifest_path () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/manifest/manifest_cache.rs" ~name:"load_from_path" ~params:[("plugin_root", plugin_root); ("manifest_path", manifest_path)] ~literals:[".codex-plugin/plugin.json"; "failed to parse plugin manifest: {err}"] ~numbers:[] ~calls:["read_to_string"; "ok"; "join"; "map"; "parse_resolved_plugin_manifest"; "as_ref"; "as_path"; "as_str"; "display"]

(* plugin-materialization/src/plugin_bundle_archive.rs: enum PluginBundlePackError *)
type plugin_bundle_pack_error =
  | Plugin_bundle_pack_error_InvalidPluginPath of Codex_json.t
  | Plugin_bundle_pack_error_ArchiveTooLarge of Codex_json.t
  | Plugin_bundle_pack_error_Io of Codex_json.t

(* plugin-materialization/src/plugin_bundle_archive.rs: enum PluginBundleUnpackError *)
type plugin_bundle_unpack_error =
  | Plugin_bundle_unpack_error_ExtractedBundleTooLarge of Codex_json.t
  | Plugin_bundle_unpack_error_Io of Codex_json.t
  | Plugin_bundle_unpack_error_InvalidBundle of Codex_json.t

(* plugin-materialization/src/plugin_bundle_archive.rs: fn pack_plugin_bundle_tar_gz *)
let pack_plugin_bundle_tar_gz ~plugin_path:plugin_path ~max_bytes:max_bytes () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/plugin_bundle_archive.rs" ~name:"pack_plugin_bundle_tar_gz" ~params:[("plugin_path", plugin_path); ("max_bytes", max_bytes)] ~literals:["expected a plugin directory"; ".codex-plugin/plugin.json"; "missing .codex-plugin/plugin.json or valid Agent Plugin manifest"] ~numbers:[] ~calls:["is_dir"; "to_path_buf"; "to_string"; "join"; "is_file"; "load_plugin_manifest"; "is_none"; "new"; "default"; "append_plugin_tree"; "map_err"; "into_inner"]

(* plugin-materialization/src/plugin_bundle_archive.rs: fn unpack_npm_plugin_package *)
let unpack_npm_plugin_package ~bytes:bytes ~staging:staging () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/plugin_bundle_archive.rs" ~name:"unpack_npm_plugin_package" ~params:[("bytes", bytes); ("staging", staging)] ~literals:["extracted"; "failed to create npm extraction directory: {err}"; "failed to extract npm plugin package: {err}"; "package"; "npm pack completed without creating plugin package directory {}"] ~numbers:["250"; "1024"] ~calls:["path"; "join"; "create_dir"; "map_err"; "unpack_plugin_bundle_tar_gz"; "is_dir"; "display"]

(* plugin-materialization/src/plugin_bundle_archive.rs: fn unpack_plugin_bundle_tar_gz *)
let unpack_plugin_bundle_tar_gz ~bytes:bytes ~destination:destination ~max_total_bytes:max_total_bytes () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/plugin_bundle_archive.rs" ~name:"unpack_plugin_bundle_tar_gz" ~params:[("bytes", bytes); ("destination", destination); ("max_total_bytes", max_total_bytes)] ~literals:["failed to create plugin bundle extraction directory"] ~numbers:[] ~calls:["create_dir_all"; "map_err"; "io"; "new"; "unpack_plugin_bundle_tar"]

(* plugin-materialization/src/reconcile.rs: enum BundleSelection *)
type bundle_selection =
  | Bundle_selection_All of Codex_json.t
  | Bundle_selection_RequiresExecutor of Codex_json.t

(* plugin-materialization/src/reconcile.rs: enum PrepareError *)
type prepare_error =
  | Prepare_error_Catalog of Codex_json.t
  | Prepare_error_Store of Codex_json.t

(* plugin-materialization/src/reconcile.rs: struct PreparedReconcile *)
type prepared_reconcile = {
  prepared_reconcile_store : Codex_json.t;
  prepared_reconcile_rows : Codex_json.t;
  prepared_reconcile_pending_updates : Codex_json.t;
  prepared_reconcile_pending_removals : Codex_json.t;
  prepared_reconcile_changes : Codex_json.t;
}

(* plugin-materialization/src/reconcile.rs: struct BundleChanges *)
type bundle_changes = {
  bundle_changes__writer : Codex_json.t;
  bundle_changes_hook_checks : Codex_json.t list;
  bundle_changes_materialized_plugins : Codex_json.t list;
  bundle_changes_materialized_concurrently : Codex_json.t list;
  bundle_changes_removed : Codex_json.t list;
  bundle_changes_receipts_changed : bool;
  bundle_changes_failed_ids : Codex_json.t;
  bundle_changes_failed_backfill_ids : Codex_json.t;
  bundle_changes_cache_write_failed : bool;
  bundle_changes_cleanup_error : Codex_json.t option;
}

(* plugin-materialization/src/reconcile.rs: fn pending_hook_trust_root *)
let pending_hook_trust_root ~store:store ~plugin:plugin () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/reconcile.rs" ~name:"pending_hook_trust_root" ~params:[("store", store); ("plugin", plugin)] ~literals:[] ~numbers:[] ~calls:["plugin_base_root"; "let"; "read_entry_and_link_target"; "as_path"; "ok"; "unwrap_or"; "join"; "pending_hook_trust_file"; "is_file"; "then"]

(* plugin-materialization/src/reconcile.rs: fn failed_remote_plugin_ids *)
let failed_remote_plugin_ids  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/reconcile.rs" ~name:"failed_remote_plugin_ids" ~params:[] ~literals:[] ~numbers:[] ~calls:["union"; "cloned"; "collect"]

(* plugin-materialization/src/reconcile.rs: fn changes_if_no_writes *)
let changes_if_no_writes  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/reconcile.rs" ~name:"changes_if_no_writes" ~params:[] ~literals:[] ~numbers:[] ~calls:["is_empty"; "then_some"]

(* plugin-materialization/src/reconcile.rs: fn staged_hook_bundles *)
let staged_hook_bundles  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/reconcile.rs" ~name:"staged_hook_bundles" ~params:[] ~literals:[] ~numbers:[] ~calls:["iter"; "filter_map"; "as_ref"]

(* plugin-materialization/src/reconcile.rs: fn pending_changes *)
let pending_changes  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/reconcile.rs" ~name:"pending_changes" ~params:[] ~literals:[] ~numbers:[] ~calls:["iter"; "filter_map"; "chain"; "map"]

(* plugin-materialization/src/remote.rs: struct RemotePluginClientCache *)
type remote_plugin_client_cache = {
  remote_plugin_client_cache_factory : Codex_json.t;
  remote_plugin_client_cache_clients : Codex_json.t;
}

(* plugin-materialization/src/remote.rs: struct RemotePluginServiceConfig *)
type remote_plugin_service_config = {
  remote_plugin_service_config_chatgpt_base_url : string;
  remote_plugin_service_config_product_sku : string;
  remote_plugin_service_config_http_clients : Codex_json.t;
  remote_plugin_service_config_runtime_auth : Codex_json.t;
  remote_plugin_service_config_signing_key_cache : Codex_json.t;
}

(* plugin-materialization/src/remote.rs: fn for_current_account *)
let for_current_account  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"for_current_account" ~params:[] ~literals:[] ~numbers:[] ~calls:["for_current_account"; "clone"]

(* plugin-materialization/src/remote.rs: fn with_cached_clients *)
let with_cached_clients ~chatgpt_base_url:chatgpt_base_url ~product_sku:product_sku ~runtime_auth:runtime_auth ~cache:cache () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"with_cached_clients" ~params:[("chatgpt_base_url", chatgpt_base_url); ("product_sku", product_sku); ("runtime_auth", runtime_auth); ("cache", cache)] ~literals:[] ~numbers:[] ~calls:["get_or_init"; "new"; "with_chatgpt_cloudflare_cookies_without_request_logging"; "clone"; "with_sensitive_header_protection"; "unwrap_or_else"; "to_string"; "default"]

(* plugin-materialization/src/remote.rs: enum RemoteAppTemplateUnavailableReason *)
type remote_app_template_unavailable_reason =
  | Remote_app_template_unavailable_reason_NotConfiguredForWorkspace of Codex_json.t
  | Remote_app_template_unavailable_reason_NoActiveWorkspace of Codex_json.t

(* plugin-materialization/src/remote.rs: enum RemotePluginCatalogError *)
type remote_plugin_catalog_error =
  | Remote_plugin_catalog_error_AuthRequired of Codex_json.t
  | Remote_plugin_catalog_error_UnsupportedAuthMode of Codex_json.t
  | Remote_plugin_catalog_error_AuthToken of Codex_json.t
  | Remote_plugin_catalog_error_Request of Codex_json.t
  | Remote_plugin_catalog_error_UnexpectedStatus of Codex_json.t
  | Remote_plugin_catalog_error_Decode of Codex_json.t
  | Remote_plugin_catalog_error_InvalidBaseUrl of Codex_json.t
  | Remote_plugin_catalog_error_InvalidBaseUrlPath of Codex_json.t
  | Remote_plugin_catalog_error_UnknownMarketplace of Codex_json.t
  | Remote_plugin_catalog_error_UnexpectedPluginId of Codex_json.t
  | Remote_plugin_catalog_error_UnexpectedSkillName of Codex_json.t
  | Remote_plugin_catalog_error_UnexpectedEnabledState of Codex_json.t
  | Remote_plugin_catalog_error_InvalidPluginPath of Codex_json.t
  | Remote_plugin_catalog_error_PluginShareCheckoutNotAvailable of Codex_json.t
  | Remote_plugin_catalog_error_Archive of Codex_json.t
  | Remote_plugin_catalog_error_ArchiveJoin of Codex_json.t
  | Remote_plugin_catalog_error_ArchiveTooLarge of Codex_json.t
  | Remote_plugin_catalog_error_MissingUploadEtag of Codex_json.t
  | Remote_plugin_catalog_error_UnexpectedResponse of Codex_json.t
  | Remote_plugin_catalog_error_InstalledPluginsFetchTimeout of Codex_json.t
  | Remote_plugin_catalog_error_CacheRemove of Codex_json.t

(* plugin-materialization/src/remote.rs: enum RemotePluginScope *)
type remote_plugin_scope =
  | Remote_plugin_scope_Global of Codex_json.t
  | Remote_plugin_scope_User of Codex_json.t
  | Remote_plugin_scope_Workspace of Codex_json.t

(* plugin-materialization/src/remote.rs: enum RemoteInstalledPluginScope *)
type remote_installed_plugin_scope =
  | Remote_installed_plugin_scope_All of Codex_json.t
  | Remote_installed_plugin_scope_Single of Codex_json.t

(* plugin-materialization/src/remote.rs: fn from_marketplace_name *)
let from_marketplace_name ~name:name () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"from_marketplace_name" ~params:[("name", name)] ~literals:[] ~numbers:[] ~calls:[]

(* plugin-materialization/src/remote.rs: struct RemotePluginPagination *)
type remote_plugin_pagination = {
  remote_plugin_pagination_next_page_token : string option;
}

(* plugin-materialization/src/remote.rs: struct RemotePluginSkillInterfaceResponse *)
type remote_plugin_skill_interface_response = {
  remote_plugin_skill_interface_response_display_name : string option;
  remote_plugin_skill_interface_response_short_description : string option;
  remote_plugin_skill_interface_response_brand_color : string option;
  remote_plugin_skill_interface_response_default_prompt : string option;
  remote_plugin_skill_interface_response_icon_small_url : string option;
  remote_plugin_skill_interface_response_icon_large_url : string option;
}

(* plugin-materialization/src/remote.rs: struct RemotePluginSkillResponse *)
type remote_plugin_skill_response = {
  remote_plugin_skill_response_name : string;
  remote_plugin_skill_response_description : string;
  remote_plugin_skill_response_interface : Codex_json.t option;
}

(* plugin-materialization/src/remote.rs: struct RemotePluginReleaseInterfaceResponse *)
type remote_plugin_release_interface_response = {
  remote_plugin_release_interface_response_short_description : string option;
  remote_plugin_release_interface_response_long_description : string option;
  remote_plugin_release_interface_response_developer_name : string option;
  remote_plugin_release_interface_response_category : string option;
  remote_plugin_release_interface_response_capabilities : string list;
  remote_plugin_release_interface_response_website_url : string option;
  remote_plugin_release_interface_response_privacy_policy_url : string option;
  remote_plugin_release_interface_response_terms_of_service_url : string option;
  remote_plugin_release_interface_response_brand_color : string option;
  remote_plugin_release_interface_response_default_prompt : string option;
  remote_plugin_release_interface_response_default_prompts : string list option;
  remote_plugin_release_interface_response_composer_icon_url : string option;
  remote_plugin_release_interface_response_logo_url : string option;
  remote_plugin_release_interface_response_logo_url_dark : string option;
  remote_plugin_release_interface_response_screenshot_urls : string list;
}

(* plugin-materialization/src/remote.rs: struct RemotePluginReleaseResponse *)
type remote_plugin_release_response = {
  remote_plugin_release_response_version : string option;
  remote_plugin_release_response_requires_local_executor : bool option;
  remote_plugin_release_response_requires_executor : bool option;
  remote_plugin_release_response_display_name : string;
  remote_plugin_release_response_description : string;
  remote_plugin_release_response_archive_download : Codex_json.t;
  remote_plugin_release_response_app_ids : string list;
  remote_plugin_release_response_app_manifest : Codex_json.t option;
  remote_plugin_release_response_app_templates : Codex_json.t list;
  remote_plugin_release_response_keywords : string list;
  remote_plugin_release_response_interface : Codex_json.t;
  remote_plugin_release_response_skills : Codex_json.t list;
  remote_plugin_release_response_onboarding_skill_name : string option;
  remote_plugin_release_response_mcp_servers : Codex_json.t list;
  remote_plugin_release_response_scheduled_tasks : Codex_json.t list option;
}

(* plugin-materialization/src/remote.rs: struct RemotePluginMcpServerResponse *)
type remote_plugin_mcp_server_response = {
  remote_plugin_mcp_server_response_key : string;
}

(* plugin-materialization/src/remote.rs: struct RemoteAppTemplateResponse *)
type remote_app_template_response = {
  remote_app_template_response_template_id : string;
  remote_app_template_response_name : string;
  remote_app_template_response_description : string option;
  remote_app_template_response_category : string option;
  remote_app_template_response_canonical_connector_id : string option;
  remote_app_template_response_logo_url : string option;
  remote_app_template_response_logo_url_dark : string option;
  remote_app_template_response_materialized_app_ids : string list;
  remote_app_template_response_reason : Codex_json.t option;
}

(* plugin-materialization/src/remote.rs: enum RemotePluginInstallPolicySource *)
type remote_plugin_install_policy_source =
  | Remote_plugin_install_policy_source_WorkspaceSetting of Codex_json.t
  | Remote_plugin_install_policy_source_ImplicitCanonicalApp of Codex_json.t
  | Remote_plugin_install_policy_source_Unknown of Codex_json.t

(* plugin-materialization/src/remote.rs: fn into_protocol *)
let into_protocol  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"into_protocol" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* plugin-materialization/src/remote.rs: struct RemotePluginDirectoryItem *)
type remote_plugin_directory_item = {
  remote_plugin_directory_item_id : string;
  remote_plugin_directory_item_name : string;
  remote_plugin_directory_item_canonical_app_id : string option;
  remote_plugin_directory_item_scope : Codex_json.t;
  remote_plugin_directory_item_discoverability : Codex_json.t option;
  remote_plugin_directory_item_creator_account_user_id : string option;
  remote_plugin_directory_item_creator_name : string option;
  remote_plugin_directory_item_share_url : string option;
  remote_plugin_directory_item_share_principals : Codex_json.t list option;
  remote_plugin_directory_item_can_publish_to_workspace : bool option;
  remote_plugin_directory_item_installation_policy : Codex_json.t;
  remote_plugin_directory_item_installation_policy_source : Codex_json.t option;
  remote_plugin_directory_item_must_show_installation_interstitial : bool option;
  remote_plugin_directory_item_authentication_policy : Codex_json.t;
  remote_plugin_directory_item_availability : Codex_json.t;
  remote_plugin_directory_item_disabled_reason : Codex_json.t option;
  remote_plugin_directory_item_eligible_plan_types : string list option;
  remote_plugin_directory_item_release : Codex_json.t;
}

(* plugin-materialization/src/remote.rs: fn local_plugin_id *)
let local_plugin_id  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"local_plugin_id" ~params:[] ~literals:["invalid remote plugin config id for `{}` in `{marketplace_name}`: {err}"] ~numbers:[] ~calls:["remote_plugin_canonical_marketplace_name"; "new"; "clone"; "to_owned"; "map_err"]

(* plugin-materialization/src/remote.rs: fn remote_plugin_canonical_marketplace_name *)
let remote_plugin_canonical_marketplace_name ~plugin:plugin () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"remote_plugin_canonical_marketplace_name" ~params:[("plugin", plugin)] ~literals:[] ~numbers:[] ~calls:["workspace_plugin_discoverability"]

(* plugin-materialization/src/remote.rs: struct RemotePluginDirectorySharePrincipal *)
type remote_plugin_directory_share_principal = {
  remote_plugin_directory_share_principal_principal_type : Codex_json.t;
  remote_plugin_directory_share_principal_principal_id : string;
  remote_plugin_directory_share_principal_role : Codex_json.t;
  remote_plugin_directory_share_principal_name : string;
}

(* plugin-materialization/src/remote.rs: struct RemotePluginInstalledItem *)
type remote_plugin_installed_item = {
  remote_plugin_installed_item_plugin : Codex_json.t;
  remote_plugin_installed_item_installed_at : Codex_json.t option;
  remote_plugin_installed_item_enabled : bool;
  remote_plugin_installed_item_disabled_skill_names : string list;
}

(* plugin-materialization/src/remote.rs: enum InstalledPluginDisplayAssets *)
type installed_plugin_display_assets =
  | Installed_plugin_display_assets_Include of Codex_json.t
  | Installed_plugin_display_assets_Skip of Codex_json.t

(* plugin-materialization/src/remote.rs: fn prepare_signing_key_request *)
let prepare_signing_key_request ~config:config ~url:url ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"prepare_signing_key_request" ~params:[("config", config); ("url", url); ("auth", auth)] ~literals:[] ~numbers:[] ~calls:["ensure_chatgpt_auth"; "map_err"; "let"; "prepare_authenticated_request"; "with_catalog_request_options"]

(* plugin-materialization/src/remote.rs: enum RemotePluginShareDiscoverability *)
type remote_plugin_share_discoverability =
  | Remote_plugin_share_discoverability_Listed of Codex_json.t
  | Remote_plugin_share_discoverability_Unlisted of Codex_json.t
  | Remote_plugin_share_discoverability_Private of Codex_json.t

(* plugin-materialization/src/remote.rs: enum RemotePluginSharePrincipalType *)
type remote_plugin_share_principal_type =
  | Remote_plugin_share_principal_type_User of Codex_json.t
  | Remote_plugin_share_principal_type_Group of Codex_json.t
  | Remote_plugin_share_principal_type_Workspace of Codex_json.t

(* plugin-materialization/src/remote.rs: enum RemotePluginSharePrincipalRole *)
type remote_plugin_share_principal_role =
  | Remote_plugin_share_principal_role_Reader of Codex_json.t
  | Remote_plugin_share_principal_role_Editor of Codex_json.t
  | Remote_plugin_share_principal_role_Owner of Codex_json.t

(* plugin-materialization/src/remote_bundle.rs: struct ValidatedRemotePluginBundle *)
type validated_remote_plugin_bundle = {
  validated_remote_plugin_bundle_plugin_id : Codex_json.t;
  validated_remote_plugin_bundle_plugin_version : string;
  validated_remote_plugin_bundle_scope : Codex_json.t;
  validated_remote_plugin_bundle_remote_plugin_id : string;
  validated_remote_plugin_bundle_app_manifest : Codex_json.t option;
  validated_remote_plugin_bundle_bundle_download_url : string;
  validated_remote_plugin_bundle_archive_download : Codex_json.t;
}

(* plugin-materialization/src/remote_bundle.rs: fn plugin_version *)
let plugin_version  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote_bundle.rs" ~name:"plugin_version" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* plugin-materialization/src/remote_bundle.rs: enum RemotePluginBundleInstallError *)
type remote_plugin_bundle_install_error =
  | Remote_plugin_bundle_install_error_MissingReleaseVersion of Codex_json.t
  | Remote_plugin_bundle_install_error_InvalidReleaseVersion of Codex_json.t
  | Remote_plugin_bundle_install_error_MissingBundleDownloadUrl of Codex_json.t
  | Remote_plugin_bundle_install_error_InvalidBundleDownloadUrl of Codex_json.t
  | Remote_plugin_bundle_install_error_UnsupportedBundleDownloadUrlScheme of Codex_json.t
  | Remote_plugin_bundle_install_error_InvalidPluginId of Codex_json.t
  | Remote_plugin_bundle_install_error_DownloadRequest of Codex_json.t
  | Remote_plugin_bundle_install_error_DownloadStatus of Codex_json.t
  | Remote_plugin_bundle_install_error_DownloadBody of Codex_json.t
  | Remote_plugin_bundle_install_error_DownloadTooLarge of Codex_json.t
  | Remote_plugin_bundle_install_error_UnsupportedBundleDownloadFinalUrl of Codex_json.t
  | Remote_plugin_bundle_install_error_ArchiveVerification of Codex_json.t
  | Remote_plugin_bundle_install_error_ExtractedBundleTooLarge of Codex_json.t
  | Remote_plugin_bundle_install_error_Io of Codex_json.t
  | Remote_plugin_bundle_install_error_InvalidBundle of Codex_json.t
  | Remote_plugin_bundle_install_error_Store of Codex_json.t

(* plugin-materialization/src/remote_bundle.rs: fn download_failure_reason *)
let download_failure_reason  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote_bundle.rs" ~name:"download_failure_reason" ~params:[] ~literals:["unknown"; "download_error"] ~numbers:[] ~calls:["map_or"]

(* plugin-materialization/src/remote_bundle.rs: fn validate_remote_plugin_bundle *)
let validate_remote_plugin_bundle ~remote_plugin_id:remote_plugin_id ~remote_marketplace_name:remote_marketplace_name ~scope:scope ~plugin_name:plugin_name ~release_version:release_version ~archive_download:archive_download ~app_manifest:app_manifest () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote_bundle.rs" ~name:"validate_remote_plugin_bundle" ~params:[("remote_plugin_id", remote_plugin_id); ("remote_marketplace_name", remote_marketplace_name); ("scope", scope); ("plugin_name", plugin_name); ("release_version", release_version); ("archive_download", archive_download); ("app_manifest", app_manifest)] ~literals:["remote plugin ID exceeds its byte limit"] ~numbers:[] ~calls:["trim"; "len"; "into"; "new"; "to_string"; "map_err"; "map"; "filter"; "is_empty"; "ok_or_else"; "validate_plugin_version_segment"; "as_deref"]

(* plugin-materialization/src/remote_bundle.rs: fn download_and_install_remote_plugin_bundle *)
let download_and_install_remote_plugin_bundle ~config:config ~auth:auth ~writer:writer ~bundle:bundle () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote_bundle.rs" ~name:"download_and_install_remote_plugin_bundle" ~params:[("config", config); ("auth", auth); ("writer", writer); ("bundle", bundle)] ~literals:["failed to join remote plugin bundle install task: {err}"] ~numbers:[] ~calls:["download_remote_plugin_bundle"; "spawn_blocking"; "install"; "map_err"]

(* plugin-materialization/src/remote_bundle.rs: fn download_and_extract_remote_plugin_bundle_to_path *)
let download_and_extract_remote_plugin_bundle_to_path ~config:config ~auth:auth ~bundle:bundle ~destination:destination () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote_bundle.rs" ~name:"download_and_extract_remote_plugin_bundle_to_path" ~params:[("config", config); ("auth", auth); ("bundle", bundle); ("destination", destination)] ~literals:["failed to join remote plugin bundle extraction task: {err}"] ~numbers:[] ~calls:["download_remote_plugin_bundle"; "spawn_blocking"; "extract_remote_plugin_bundle_to_path"; "map_err"]

(* plugin-materialization/src/remote_bundle.rs: struct DownloadedRemotePluginBundle *)
type downloaded_remote_plugin_bundle = {
  downloaded_remote_plugin_bundle_bundle : Codex_json.t;
  downloaded_remote_plugin_bundle_bytes : int64 list;
  downloaded_remote_plugin_bundle_verification : Codex_json.t;
}

(* plugin-materialization/src/remote_bundle.rs: fn download_remote_plugin_bundle *)
let download_remote_plugin_bundle ~config:config ~auth:auth ~bundle:bundle () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote_bundle.rs" ~name:"download_remote_plugin_bundle" ~params:[("config", config); ("auth", auth); ("bundle", bundle)] ~literals:[] ~numbers:["1"] ~calls:["download"; "map_err"; "verify"]

(* plugin-materialization/src/remote_bundle.rs: struct UnverifiedBundle *)
type unverified_bundle = {
  unverified_bundle_bundle : Codex_json.t;
  unverified_bundle_bytes : int64 list;
}

(* plugin-materialization/src/store.rs: const PLUGINS_DATA_DIR *)
let plugins_data_dir = "plugins/data"

(* plugin-materialization/src/store.rs: struct PluginInstallResult *)
type plugin_install_result = {
  plugin_install_result_plugin_id : Codex_json.t;
  plugin_install_result_plugin_version : string;
  plugin_install_result_installed_path : Codex_json.t;
}

(* plugin-materialization/src/store.rs: struct PluginStore *)
type plugin_store = {
  plugin_store_manifest_cache : Codex_json.t;
  plugin_store_codex_home : Codex_json.t;
  plugin_store_root : Codex_json.t;
  plugin_store_data_root : Codex_json.t;
}

(* plugin-materialization/src/store.rs: struct ActivePluginInstallation *)
type active_plugin_installation = {
  active_plugin_installation_plugin_id : Codex_json.t;
  active_plugin_installation_root : Codex_json.t;
  active_plugin_installation_remote_plugin_install_metadata_path : Codex_json.t;
}

(* plugin-materialization/src/store.rs: fn persisted_remote_plugin_id *)
let persisted_remote_plugin_id  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"persisted_remote_plugin_id" ~params:[] ~literals:[] ~numbers:[] ~calls:["read_remote_plugin_id"; "as_path"]

(* plugin-materialization/src/store.rs: enum InstallManifest *)
type install_manifest =
  | Install_manifest_OnDisk of Codex_json.t
  | Install_manifest_Fallback of Codex_json.t

(* plugin-materialization/src/store.rs: fn plugin_base_root *)
let plugin_base_root ~plugin_id:plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"plugin_base_root" ~params:[("plugin_id", plugin_id)] ~literals:[] ~numbers:[] ~calls:["join"]

(* plugin-materialization/src/store.rs: fn plugin_root *)
let plugin_root ~plugin_id:plugin_id ~plugin_version:plugin_version () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"plugin_root" ~params:[("plugin_id", plugin_id); ("plugin_version", plugin_version)] ~literals:[] ~numbers:[] ~calls:["plugin_base_root"; "join"]

(* plugin-materialization/src/store.rs: fn plugin_data_root *)
let plugin_data_root ~plugin_id:plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"plugin_data_root" ~params:[("plugin_id", plugin_id)] ~literals:[] ~numbers:[] ~calls:["join"]

(* plugin-materialization/src/store.rs: fn plugin_data_root_for_format *)
let plugin_data_root_for_format ~plugin_id:plugin_id ~manifest_format:manifest_format () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"plugin_data_root_for_format" ~params:[("plugin_id", plugin_id); ("manifest_format", manifest_format)] ~literals:[] ~numbers:[] ~calls:["agent_plugin_data_root"; "plugin_data_root"]

(* plugin-materialization/src/store.rs: fn active_plugin_version *)
let active_plugin_version ~plugin_id:plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"active_plugin_version" ~params:[("plugin_id", plugin_id)] ~literals:[] ~numbers:[] ~calls:["active_plugin_version"; "plugin_base_root"]

(* plugin-materialization/src/store.rs: fn active_plugin_root *)
let active_plugin_root ~plugin_id:plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"active_plugin_root" ~params:[("plugin_id", plugin_id)] ~literals:[] ~numbers:[] ~calls:["active_plugin_version"; "map"; "plugin_root"]

(* plugin-materialization/src/store.rs: fn active_plugin_installation *)
let store_active_plugin_installation ~plugin_id:plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"active_plugin_installation" ~params:[("plugin_id", plugin_id)] ~literals:[] ~numbers:[] ~calls:["clone"; "active_plugin_root"; "remote_plugin_install_metadata_path"]

(* plugin-materialization/src/store.rs: fn is_installed *)
let is_installed ~plugin_id:plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"is_installed" ~params:[("plugin_id", plugin_id)] ~literals:[] ~numbers:[] ~calls:["active_plugin_version"; "is_some"]

(* plugin-materialization/src/store.rs: fn write_remote_plugin_id *)
let write_remote_plugin_id ~plugin_id:plugin_id ~remote_plugin_id:remote_plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"write_remote_plugin_id" ~params:[("plugin_id", plugin_id); ("remote_plugin_id", remote_plugin_id)] ~literals:["cannot write remote identity for uninstalled plugin `{}`"] ~numbers:[] ~calls:["is_installed"; "as_key"; "write_remote_plugin_install_metadata"; "plugin_base_root"; "as_path"]

(* plugin-materialization/src/store.rs: fn write_remote_plugin_install_metadata *)
let write_remote_plugin_install_metadata ~root:root ~remote_plugin_id:remote_plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"write_remote_plugin_install_metadata" ~params:[("root", root); ("remote_plugin_id", remote_plugin_id)] ~literals:["failed to persist remote plugin install metadata"] ~numbers:[] ~calls:["stage_remote_plugin_install_metadata"; "persist"; "join"; "map_err"; "io"]

(* plugin-materialization/src/store.rs: fn backfill_remote_plugin_id *)
let backfill_remote_plugin_id ~id:id ~version:version ~remote_id:remote_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"backfill_remote_plugin_id" ~params:[("id", id); ("version", version); ("remote_id", remote_id)] ~literals:["failed to resolve plugin for receipt backfill"; "plugin changed before receipt backfill"; "failed to backfill remote plugin identity"] ~numbers:[] ~calls:["plugin_base_root"; "as_path"; "canonicalize"; "map_err"; "io"; "read"; "matches_remote_release"; "into"; "validated_install_manifest"; "join"; "stage_remote_plugin_install_metadata"; "persist_noclobber"]

(* plugin-materialization/src/store.rs: fn install_with_fallback_manifest *)
let install_with_fallback_manifest ~source_path:source_path ~plugin_id:plugin_id ~manifest_contents:manifest_contents () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"install_with_fallback_manifest" ~params:[("source_path", source_path); ("plugin_id", plugin_id); ("manifest_contents", manifest_contents)] ~literals:[] ~numbers:[] ~calls:["install_with_manifest"]

(* plugin-materialization/src/store.rs: fn install_with_version *)
let install_with_version ~source_path:source_path ~plugin_id:plugin_id ~plugin_version:plugin_version () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"install_with_version" ~params:[("source_path", source_path); ("plugin_id", plugin_id); ("plugin_version", plugin_version)] ~literals:[] ~numbers:[] ~calls:["install_with_version_and_manifest"]

(* plugin-materialization/src/store.rs: fn install_with_version_and_fallback_manifest *)
let install_with_version_and_fallback_manifest ~source_path:source_path ~plugin_id:plugin_id ~plugin_version:plugin_version ~manifest_contents:manifest_contents () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"install_with_version_and_fallback_manifest" ~params:[("source_path", source_path); ("plugin_id", plugin_id); ("plugin_version", plugin_version); ("manifest_contents", manifest_contents)] ~literals:[] ~numbers:[] ~calls:["install_with_version_and_manifest"]

(* plugin-materialization/src/store.rs: enum PluginStoreError *)
type plugin_store_error =
  | Plugin_store_error_Io of Codex_json.t
  | Plugin_store_error_Invalid of Codex_json.t

(* plugin-materialization/src/store.rs: fn error_context_sub_error_type *)
let error_context_sub_error_type ~context:context () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"error_context_sub_error_type" ~params:[("context", context)] ~literals:["_"] ~numbers:[] ~calls:["to_ascii_lowercase"; "replace"]

(* plugin-materialization/src/store.rs: fn plugin_version_for_source *)
let plugin_version_for_source ~source_path:source_path () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"plugin_version_for_source" ~params:[("source_path", source_path)] ~literals:[] ~numbers:[] ~calls:["plugin_version_for_install_manifest"]

(* plugin-materialization/src/store.rs: fn plugin_version_for_source_with_fallback_manifest *)
let plugin_version_for_source_with_fallback_manifest ~source_path:source_path ~manifest_contents:manifest_contents () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"plugin_version_for_source_with_fallback_manifest" ~params:[("source_path", source_path); ("manifest_contents", manifest_contents)] ~literals:[] ~numbers:[] ~calls:["resolve_install_manifest"; "plugin_version_for_install_manifest"]

(* plugin-materialization/src/store.rs: fn validate_plugin_version_segment *)
let validate_plugin_version_segment ~plugin_version:plugin_version () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"validate_plugin_version_segment" ~params:[("plugin_version", plugin_version)] ~literals:[] ~numbers:[] ~calls:["validate_plugin_version_segment"]

(* plugin-materialization/src/store.rs: fn validated_install_manifest *)
let validated_install_manifest ~source:source ~manifest:manifest ~plugin_id:plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"validated_install_manifest" ~params:[("source", source); ("manifest", manifest); ("plugin_id", plugin_id)] ~literals:["plugin name"; "plugin.json name `{name}` does not match marketplace plugin name `{}`"] ~numbers:[] ~calls:["plugin_manifest_for_source"; "validate_plugin_segment"; "map_err"]

(* plugin-materialization/src/store.rs: fn migrate_staged_commands *)
let migrate_staged_commands ~staged_version_root:staged_version_root () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"migrate_staged_commands" ~params:[("staged_version_root", staged_version_root)] ~literals:["plugin.json"; "failed to migrate plugin commands into skills"] ~numbers:[] ~calls:["read_to_string"; "join"; "ok"; "is_some_and"; "agent_plugin_schema_status"; "migrate_plugin_commands"]

(* plugin-materialization/src/store.rs: struct StagedBundle *)
type staged_bundle = {
  staged_bundle_hook_root : Codex_json.t option;
  staged_bundle_directory : Codex_json.t;
  staged_bundle_id : Codex_json.t;
  staged_bundle_remote_id : string;
  staged_bundle_version : string;
}

(* plugin-materialization/src/store.rs: enum RemoteReplacement *)
type remote_replacement =
  | Remote_replacement_Applied of Codex_json.t
  | Remote_replacement_SameReleaseInstalled of Codex_json.t

(* plugin-materialization/src/store.rs: fn replace_remote_plugin_root *)
let replace_remote_plugin_root ~live:live ~staged:staged ~before:before () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"replace_remote_plugin_root" ~params:[("live", live); ("staged", staged); ("before", before)] ~literals:["entry"; "plugin cache entry changed or is locally owned"] ~numbers:[] ~calls:["map"; "path"; "join"; "is_none"; "read"; "into"; "staging_dir_for"; "detach"; "as_deref"; "replace_plugin_root"; "replace"; "matches_remote_release"]

(* plugin-materialization/src/store.rs: fn staging_dir_for *)
let staging_dir_for ~live:live () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"staging_dir_for" ~params:[("live", live)] ~literals:["invalid plugin cache root"; "failed to create plugin staging directory"; "unsafe plugin staging directory"] ~numbers:[] ~calls:["parent"; "ok_or_else"; "into"; "join"; "create_dir_all"; "map_err"; "io"; "symlink_metadata"; "is_ok_and"; "is_dir"]

(* plugin-materialization/src/store.rs: fn cleanup_backup *)
let cleanup_backup ~backup:backup () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"cleanup_backup" ~params:[("backup", backup)] ~literals:["failed to clean up detached plugin files"] ~numbers:[] ~calls:["close"]

(* plugin-materialization/src/store.rs: enum PluginStoreEntryState *)
type plugin_store_entry_state =
  | Plugin_store_entry_state_Absent of Codex_json.t
  | Plugin_store_entry_state_Symlink of Codex_json.t
  | Plugin_store_entry_state_Remote of Codex_json.t
  | Plugin_store_entry_state_MissingReceipt of Codex_json.t
  | Plugin_store_entry_state_Replaceable of Codex_json.t

(* plugin-materialization/src/store/writer.rs: struct RemoteCacheGate *)
type remote_cache_gate = {
  remote_cache_gate_home : string;
  remote_cache_gate_permit : Codex_json.t;
}

(* plugin-materialization/src/store/writer.rs: struct RemoteCacheWriter *)
type remote_cache_writer = {
  remote_cache_writer_gate : Codex_json.t;
  remote_cache_writer__permit : Codex_json.t;
}

(* plugin-materialization/src/store/writer.rs: fn try_acquire *)
let try_acquire  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store/writer.rs" ~name:"try_acquire" ~params:[] ~literals:["plugin writer gate closed"] ~numbers:[] ~calls:["clone"; "try_acquire_owned"; "writer"; "into"]

let codex_provider_surface_plugin_registry = [
  ("plugin-materialization", "plugin-materialization/src/command_migration.rs", "struct", "RewriteProfile", "rewrite_profile");
  ("plugin-materialization", "plugin-materialization/src/command_migration.rs", "enum", "CommandDescriptionMode", "command_description_mode");
  ("plugin-materialization", "plugin-materialization/src/command_migration.rs", "struct", "CommandMigrationProfile", "command_migration_profile");
  ("plugin-materialization", "plugin-materialization/src/command_migration.rs", "fn", "count_missing_commands_with_profile", "count_missing_commands_with_profile");
  ("plugin-materialization", "plugin-materialization/src/command_migration.rs", "fn", "missing_command_names_with_profile", "missing_command_names_with_profile");
  ("plugin-materialization", "plugin-materialization/src/command_migration.rs", "fn", "import_commands_with_profile", "import_commands_with_profile");
  ("plugin-materialization", "plugin-materialization/src/command_migration/plugin.rs", "fn", "migrate_plugin_commands", "migrate_plugin_commands");
  ("plugin-materialization", "plugin-materialization/src/http_client_selector.rs", "trait", "HttpClientSelector", "http_client_selector");
  ("plugin-materialization", "plugin-materialization/src/manifest/manifest_cache.rs", "struct", "ManifestCache", "manifest_cache");
  ("plugin-materialization", "plugin-materialization/src/manifest/manifest_cache.rs", "fn", "load_from_path", "load_from_path");
  ("plugin-materialization", "plugin-materialization/src/plugin_bundle_archive.rs", "enum", "PluginBundlePackError", "plugin_bundle_pack_error");
  ("plugin-materialization", "plugin-materialization/src/plugin_bundle_archive.rs", "enum", "PluginBundleUnpackError", "plugin_bundle_unpack_error");
  ("plugin-materialization", "plugin-materialization/src/plugin_bundle_archive.rs", "fn", "pack_plugin_bundle_tar_gz", "pack_plugin_bundle_tar_gz");
  ("plugin-materialization", "plugin-materialization/src/plugin_bundle_archive.rs", "fn", "unpack_npm_plugin_package", "unpack_npm_plugin_package");
  ("plugin-materialization", "plugin-materialization/src/plugin_bundle_archive.rs", "fn", "unpack_plugin_bundle_tar_gz", "unpack_plugin_bundle_tar_gz");
  ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "enum", "BundleSelection", "bundle_selection");
  ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "enum", "PrepareError", "prepare_error");
  ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "struct", "PreparedReconcile", "prepared_reconcile");
  ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "struct", "BundleChanges", "bundle_changes");
  ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "fn", "pending_hook_trust_root", "pending_hook_trust_root");
  ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "fn", "failed_remote_plugin_ids", "failed_remote_plugin_ids");
  ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "fn", "changes_if_no_writes", "changes_if_no_writes");
  ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "fn", "staged_hook_bundles", "staged_hook_bundles");
  ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "fn", "pending_changes", "pending_changes");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginClientCache", "remote_plugin_client_cache");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginServiceConfig", "remote_plugin_service_config");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "for_current_account", "for_current_account");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "with_cached_clients", "with_cached_clients");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "enum", "RemoteAppTemplateUnavailableReason", "remote_app_template_unavailable_reason");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "enum", "RemotePluginCatalogError", "remote_plugin_catalog_error");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "enum", "RemotePluginScope", "remote_plugin_scope");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "enum", "RemoteInstalledPluginScope", "remote_installed_plugin_scope");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "from_marketplace_name", "from_marketplace_name");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginPagination", "remote_plugin_pagination");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginSkillInterfaceResponse", "remote_plugin_skill_interface_response");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginSkillResponse", "remote_plugin_skill_response");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginReleaseInterfaceResponse", "remote_plugin_release_interface_response");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginReleaseResponse", "remote_plugin_release_response");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginMcpServerResponse", "remote_plugin_mcp_server_response");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemoteAppTemplateResponse", "remote_app_template_response");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "enum", "RemotePluginInstallPolicySource", "remote_plugin_install_policy_source");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "into_protocol", "into_protocol");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginDirectoryItem", "remote_plugin_directory_item");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "local_plugin_id", "local_plugin_id");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "remote_plugin_canonical_marketplace_name", "remote_plugin_canonical_marketplace_name");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginDirectorySharePrincipal", "remote_plugin_directory_share_principal");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "struct", "RemotePluginInstalledItem", "remote_plugin_installed_item");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "enum", "InstalledPluginDisplayAssets", "installed_plugin_display_assets");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "prepare_signing_key_request", "prepare_signing_key_request");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "enum", "RemotePluginShareDiscoverability", "remote_plugin_share_discoverability");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "enum", "RemotePluginSharePrincipalType", "remote_plugin_share_principal_type");
  ("plugin-materialization", "plugin-materialization/src/remote.rs", "enum", "RemotePluginSharePrincipalRole", "remote_plugin_share_principal_role");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "struct", "ValidatedRemotePluginBundle", "validated_remote_plugin_bundle");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "fn", "plugin_version", "plugin_version");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "enum", "RemotePluginBundleInstallError", "remote_plugin_bundle_install_error");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "fn", "download_failure_reason", "download_failure_reason");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "fn", "validate_remote_plugin_bundle", "validate_remote_plugin_bundle");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "fn", "download_and_install_remote_plugin_bundle", "download_and_install_remote_plugin_bundle");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "fn", "download_and_extract_remote_plugin_bundle_to_path", "download_and_extract_remote_plugin_bundle_to_path");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "struct", "DownloadedRemotePluginBundle", "downloaded_remote_plugin_bundle");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "fn", "download_remote_plugin_bundle", "download_remote_plugin_bundle");
  ("plugin-materialization", "plugin-materialization/src/remote_bundle.rs", "struct", "UnverifiedBundle", "unverified_bundle");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "const", "PLUGINS_DATA_DIR", "plugins_data_dir");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "struct", "PluginInstallResult", "plugin_install_result");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "struct", "PluginStore", "plugin_store");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "struct", "ActivePluginInstallation", "active_plugin_installation");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "persisted_remote_plugin_id", "persisted_remote_plugin_id");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "enum", "InstallManifest", "install_manifest");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "plugin_base_root", "plugin_base_root");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "plugin_root", "plugin_root");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "plugin_data_root", "plugin_data_root");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "plugin_data_root_for_format", "plugin_data_root_for_format");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "active_plugin_version", "active_plugin_version");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "active_plugin_root", "active_plugin_root");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "active_plugin_installation", "store_active_plugin_installation");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "is_installed", "is_installed");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "write_remote_plugin_id", "write_remote_plugin_id");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "write_remote_plugin_install_metadata", "write_remote_plugin_install_metadata");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "backfill_remote_plugin_id", "backfill_remote_plugin_id");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "install_with_fallback_manifest", "install_with_fallback_manifest");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "install_with_version", "install_with_version");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "install_with_version_and_fallback_manifest", "install_with_version_and_fallback_manifest");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "enum", "PluginStoreError", "plugin_store_error");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "error_context_sub_error_type", "error_context_sub_error_type");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "plugin_version_for_source", "plugin_version_for_source");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "plugin_version_for_source_with_fallback_manifest", "plugin_version_for_source_with_fallback_manifest");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "validate_plugin_version_segment", "validate_plugin_version_segment");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "validated_install_manifest", "validated_install_manifest");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "migrate_staged_commands", "migrate_staged_commands");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "struct", "StagedBundle", "staged_bundle");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "enum", "RemoteReplacement", "remote_replacement");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "replace_remote_plugin_root", "replace_remote_plugin_root");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "staging_dir_for", "staging_dir_for");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "cleanup_backup", "cleanup_backup");
  ("plugin-materialization", "plugin-materialization/src/store.rs", "enum", "PluginStoreEntryState", "plugin_store_entry_state");
  ("plugin-materialization", "plugin-materialization/src/store/writer.rs", "struct", "RemoteCacheGate", "remote_cache_gate");
  ("plugin-materialization", "plugin-materialization/src/store/writer.rs", "struct", "RemoteCacheWriter", "remote_cache_writer");
  ("plugin-materialization", "plugin-materialization/src/store/writer.rs", "fn", "try_acquire", "try_acquire");
]
let codex_provider_surface_plugin_registry_count = 98
