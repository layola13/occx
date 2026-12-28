(* Completeness deepening round 28 (appserver round 27 dispatch):
   executable semantic transcription of the plugin install/read
   decision core behind plugin/install and the onboarding-skill
   selection of plugin/read.

   Upstream sources (openai/codex 52baeae):
   - app-server/src/request_processors/plugins.rs
     (plugin_install_response, remote_plugin_install_response,
     track_plugin_install_failed_for_remote_plugin,
     plugin_apps_needing_auth_for_install,
     start_plugin_mcp_oauth_logins, plugin_redirect_mode,
     load_plugin_app_summaries, remote_plugin_detail_to_info,
     remote_plugin_catalog_error_type,
     remote_plugin_bundle_install_failure)
   - core-plugins/src/manager.rs (install_plugin,
     resolve_installable_plugin, track_plugin_install_failed,
     track_plugin_install_resolution_failed, install_resolved_plugin)
   - core-plugins/src/manager_errors.rs (plugin_install_error_type,
     marketplace_error_type, marketplace_error_sub_error_type)
   - core-plugins/src/loader.rs (load_configured_plugin_mcp_servers,
     load_plugin_mcp_servers_with_policy,
     apply_plugin_mcp_server_enablement/policy)
   - core-plugins/src/app_mcp_routing.rs (apps_route_available,
     plugin_supports_apps, apply_app_mcp_routing_policy)
   - plugin-materialization/src/remote_bundle.rs
     (validate_remote_plugin_bundle, is_allowed_bundle_download_url,
     download error-body bound, sub_error_type,
     download_failure_reason)
   - core-plugin-common/src/installed.rs
     (validate_plugin_version_segment)
   - codex-mcp/src/mcp/auth.rs (resolve_oauth_callback,
     oauth_login_candidate, resolve_oauth_scopes,
     should_retry_without_scopes)
   - rmcp-client/src/oauth_callback.rs (callback_mode,
     resolve_mcp_oauth_callback_url, append_callback_id_to_redirect_uri,
     validate_callback_redirect)
   - core/src/config/mod.rs (apply_plugin_mcp_server_requirements,
     filter_plugin_mcp_servers_by_requirements,
     filter_mcp_servers_by_requirements)
   - config/src/types.rs (PluginsConfigToml::allows_plugin)
   - features/src/lib.rs (apps_enabled_for_auth)
   - connectors/src/lib.rs (connector_install_url, slug)
   - app-server/tests/common/analytics_server.rs
     (wait_for_plugin_analytics_payload filtering)

   Live bundle download/install, cloud/cache writes, OAuth discovery
   and login, proxy transport and follow-up MCP runtime availability
   stay behind these decisions; every function here is the pure
   decision the live path makes. *)

let transcribed_modules =
  [
    "app-server/src/request_processors/plugins.rs";
    "core-plugins/src/manager.rs";
    "core-plugins/src/manager_errors.rs";
    "core-plugins/src/loader.rs";
    "core-plugins/src/app_mcp_routing.rs";
    "plugin-materialization/src/remote_bundle.rs";
    "core-plugin-common/src/installed.rs";
    "codex-mcp/src/mcp/auth.rs";
    "rmcp-client/src/oauth_callback.rs";
    "core/src/config/mod.rs";
    "config/src/types.rs";
    "features/src/lib.rs";
    "connectors/src/lib.rs";
    "app-server/tests/common/analytics_server.rs";
  ]

(* ---- small helpers ------------------------------------------------ *)

let trim s =
  let n = String.length s in
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let i = ref 0 in
  while !i < n && is_space s.[!i] do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && is_space s.[!j] do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let starts_with s prefix =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with s suffix =
  let ls = String.length suffix in
  String.length s >= ls
  && String.sub s (String.length s - ls) ls = suffix

let dedupe_preserve items =
  let seen = ref [] in
  List.filter
    (fun item ->
      if List.mem item !seen then false
      else (
        seen := item :: !seen;
        true))
    items

(* ---- activation policy (allows_plugin) ---------------------------- *)

(* PluginsConfigToml::allows_plugin: an explicit per-plugin enabled
   flag wins; a legacy entry without the flag inherits the _default
   entry; with neither, the plugin is allowed. *)
let allows_plugin ~explicit_enabled ~default_enabled =
  match explicit_enabled with
  | Some enabled -> enabled
  | None -> (
      match default_enabled with Some enabled -> enabled | None -> true)

(* Remote summary enabled is summary.enabled AND policy allowance;
   the same conjunction gates remote onboarding selection. *)
let remote_summary_enabled ~summary_enabled ~explicit_enabled
    ~default_enabled =
  summary_enabled
  && allows_plugin ~explicit_enabled ~default_enabled

(* ---- install source dispatch -------------------------------------- *)

type install_source =
  | Local_install of string (* marketplace_path *)
  | Remote_install of string (* remote_marketplace_name *)

let install_source ~marketplace_path ~remote_marketplace_name =
  match (marketplace_path, remote_marketplace_name) with
  | Some path, None -> Ok (Local_install path)
  | None, Some name -> Ok (Remote_install name)
  | Some _, Some _ | None, None ->
      Error
        "plugin/install requires exactly one of marketplacePath or \
         remoteMarketplaceName"

(* config_cwd is the marketplace file's parent directory. *)
let config_cwd_of_marketplace_path path =
  match String.rindex_opt path '/' with
  | None -> None
  | Some 0 -> Some "/"
  | Some i -> Some (String.sub path 0 i)

(* Local install ordered plan: install, reload config (failure keeps
   the pre-install config, network policy snapshot retained either
   way), clear caches, reload user config, invalidate MCP runtimes
   and refresh hooks, then OAuth/app auth setup. *)
let local_install_plan ~config_reload_ok ~has_mcp_servers =
  [
    "load_latest_config(parent(marketplace_path))";
    "auth_with_http_client_factory";
    "plugins_manager.install_plugin";
  ]
  @ (if config_reload_ok then
       [ "load_latest_config (keep application_network_policy)" ]
     else [ "warn reload failure; use current config" ])
  @ [
      "clear_plugin_related_caches";
      "reload_user_config";
      "invalidate_mcp_runtimes_for(PluginInstalled)";
      "refresh_hook_runtimes";
      "load_configured_plugin_mcp_servers";
    ]
  @ (if has_mcp_servers then [ "start_plugin_mcp_oauth_logins" ]
     else [])
  @ [ "load_plugin_apps"; "plugin_apps_needing_auth_for_install" ]

(* Remote install ordered plan: runtime auth is validated before the
   install; telemetry fires on success before auth setup; a config
   reload failure (including an invalid activation policy written
   during install) or a disallowing activation policy returns the
   summary auth policy with no apps and skips all auth setup. *)
type remote_auth_setup =
  | Setup_auth
  | Skip_reload_failed
  | Skip_policy_disallows

let remote_auth_setup ~config_reload_ok ~explicit_enabled
    ~default_enabled =
  if not config_reload_ok then Skip_reload_failed
  else if
    not (allows_plugin ~explicit_enabled ~default_enabled)
  then Skip_policy_disallows
  else Setup_auth

let remote_install_plan ~auth_setup ~has_mcp_servers =
  [
    "load_latest_config";
    "runtime_auth_for_config";
    "auth_with_http_client_factory";
    "plugins_manager.install_remote_plugin";
    "telemetry_metadata_for_installed_plugin_with_remote_id";
    "track_plugin_installed";
  ]
  @
  match auth_setup with
  | Skip_reload_failed ->
      [ "warn reload failure; return summary auth_policy, apps=[]" ]
  | Skip_policy_disallows ->
      [ "return summary auth_policy, apps=[]" ]
  | Setup_auth ->
      [ "load_configured_plugin_mcp_servers" ]
      @ (if has_mcp_servers then [ "start_plugin_mcp_oauth_logins" ]
         else [])
      @ [ "apps_needing_auth (remote ids or declarations)" ]

(* ---- remote release validation ------------------------------------ *)

let remote_plugin_bundle_download_timeout_secs = 60
let remote_plugin_bundle_max_download_bytes = 100 * 1024 * 1024
let remote_plugin_bundle_error_body_max_bytes = 8 * 1024
let remote_plugin_bundle_max_extracted_bytes = 512 * 1024 * 1024

let test_allow_loopback_http_env =
  "CODEX_TEST_ALLOW_HTTP_REMOTE_PLUGIN_BUNDLE_DOWNLOADS"

(* validate_plugin_version_segment *)
let validate_plugin_version_segment version =
  if version = "" then
    Error "invalid plugin version: must not be empty"
  else if version = "." || version = ".." then
    Error "invalid plugin version: path traversal is not allowed"
  else if
    not
      (String.for_all
         (fun ch ->
           (ch >= 'a' && ch <= 'z')
           || (ch >= 'A' && ch <= 'Z')
           || (ch >= '0' && ch <= '9')
           || ch = '-' || ch = '_' || ch = '.' || ch = '+')
         version)
  then
    Error
      "invalid plugin version: only ASCII letters, digits, `.`, `+`, \
       `_`, and `-` are allowed"
  else Ok ()

let url_scheme url =
  match String.index_opt url ':' with
  | Some i when i > 0 -> Some (String.sub url 0 i)
  | _ -> None

let url_host url =
  match url_scheme url with
  | None -> None
  | Some scheme ->
      let rest =
        String.sub url
          (String.length scheme + 1)
          (String.length url - String.length scheme - 1)
      in
      if not (starts_with rest "//") then None
      else
        let authority =
          let s = String.sub rest 2 (String.length rest - 2) in
          match String.index_opt s '/' with
          | Some i -> String.sub s 0 i
          | None -> s
        in
        let authority =
          match String.rindex_opt authority '@' with
          | Some i ->
              String.sub authority (i + 1)
                (String.length authority - i - 1)
          | None -> authority
        in
        let host =
          if starts_with authority "[" then
            match String.index_opt authority ']' with
            | Some i -> String.sub authority 1 (i - 1)
            | None -> authority
          else
            match String.index_opt authority ':' with
            | Some i -> String.sub authority 0 i
            | None -> authority
        in
        if host = "" then None else Some host

let is_loopback_host host =
  let lower = String.lowercase_ascii host in
  lower = "localhost" || lower = "::1"
  || starts_with lower "127."

(* is_allowed_bundle_download_url: https always; http only for
   loopback hosts under the debug test allowance. *)
let is_allowed_bundle_download_url ~allow_loopback_http url =
  match url_scheme url with
  | Some "https" -> true
  | Some "http" ->
      allow_loopback_http
      && (match url_host url with
          | Some host -> is_loopback_host host
          | None -> false)
  | Some _ | None -> false

type remote_release_error =
  | Missing_release_version
  | Invalid_release_version of string
  | Missing_bundle_download_url
  | Invalid_bundle_download_url
  | Unsupported_bundle_download_url_scheme of string

let remote_release_error_message ~remote_plugin_id = function
  | Missing_release_version ->
      Printf.sprintf
        "backend did not return a release version for remote plugin \
         `%s`"
        remote_plugin_id
  | Invalid_release_version message ->
      Printf.sprintf
        "backend returned an invalid release version for remote \
         plugin `%s`: %s"
        remote_plugin_id message
  | Missing_bundle_download_url ->
      Printf.sprintf
        "backend did not return a download URL for remote plugin `%s`"
        remote_plugin_id
  | Invalid_bundle_download_url ->
      Printf.sprintf
        "backend returned an invalid download URL for remote plugin \
         `%s`"
        remote_plugin_id
  | Unsupported_bundle_download_url_scheme scheme ->
      Printf.sprintf
        "backend returned an unsupported download URL scheme for \
         remote plugin `%s`: %s"
        remote_plugin_id scheme

(* validate_remote_plugin_bundle decision order: trimmed non-empty
   release version, version segment, trimmed non-empty download URL,
   parseable URL, allowed scheme.  Returns (version, url). *)
let validate_remote_release ~allow_loopback_http ~release_version
    ~bundle_download_url =
  let version =
    match release_version with
    | Some v ->
        let v = trim v in
        if v = "" then None else Some v
    | None -> None
  in
  match version with
  | None -> Error Missing_release_version
  | Some version -> (
      match validate_plugin_version_segment version with
      | Error message -> Error (Invalid_release_version message)
      | Ok () -> (
          let url =
            match bundle_download_url with
            | Some u ->
                let u = trim u in
                if u = "" then None else Some u
            | None -> None
          in
          match url with
          | None -> Error Missing_bundle_download_url
          | Some url -> (
              match url_scheme url with
              | None -> Error Invalid_bundle_download_url
              | Some scheme ->
                  if
                    is_allowed_bundle_download_url
                      ~allow_loopback_http url
                  then Ok (version, url)
                  else
                    Error
                      (Unsupported_bundle_download_url_scheme scheme))))

(* Download status errors keep the status and bound the body at
   8 KiB, appending the truncation marker; a body read error appends
   its own marker after whatever was read. *)
let bounded_error_body ~body ~read_error =
  let truncated =
    String.length body > remote_plugin_bundle_error_body_max_bytes
  in
  let kept =
    if truncated then
      String.sub body 0 remote_plugin_bundle_error_body_max_bytes
    else body
  in
  let kept =
    if truncated then
      kept
      ^ Printf.sprintf "\n[response body truncated after %d bytes]"
          remote_plugin_bundle_error_body_max_bytes
    else kept
  in
  match read_error with
  | Some source ->
      kept ^ Printf.sprintf "\n[failed to read response body: %s]" source
  | None -> kept

let download_status_error ~host ~status ~body =
  Printf.sprintf
    "remote plugin bundle download from %s failed with status %d: %s"
    host status body

(* Only the host is kept in URL error fields; a missing host is
   "unknown-host".  The final (post-redirect) URL scheme is checked
   before the status. *)
let download_error_host url =
  match url_host url with Some host -> host | None -> "unknown-host"

let final_url_allowed ~allow_loopback_http url =
  is_allowed_bundle_download_url ~allow_loopback_http url

let download_size_allowed ~bytes ~max_bytes = bytes <= max_bytes

let effective_download_limit requested =
  match requested with
  | None -> remote_plugin_bundle_max_download_bytes
  | Some limit -> min limit remote_plugin_bundle_max_download_bytes

(* download_failure_reason: only pre-verification download failures
   count; missing URL carries its backend reason or "unknown". *)
let download_failure_reason ~variant ~missing_reason =
  match variant with
  | "MissingBundleDownloadUrl" -> (
      match missing_reason with
      | Some reason -> Some reason
      | None -> Some "unknown")
  | "InvalidBundleDownloadUrl"
  | "UnsupportedBundleDownloadUrlScheme" | "DownloadRequest"
  | "DownloadStatus" | "DownloadBody" | "DownloadTooLarge"
  | "UnsupportedBundleDownloadFinalUrl" ->
      Some "download_error"
  | _ -> None

(* ---- analytics ----------------------------------------------------- *)

let plugin_installed_event = "codex_plugin_installed"
let plugin_install_failed_event = "codex_plugin_install_failed"
let plugin_install_source_manual = "manual"

(* marketplace_error_type *)
let marketplace_error_type = function
  | "Io" -> "marketplace_io"
  | "MarketplaceNotFound" -> "marketplace_not_found"
  | "InvalidMarketplaceFile" -> "invalid_marketplace_file"
  | "PluginNotFound" -> "plugin_not_found"
  | "PluginNotAvailable" -> "plugin_not_available"
  | "PluginsDisabled" -> "plugins_disabled"
  | "InvalidPlugin" -> "invalid_plugin"
  | _ -> "invalid_plugin"

(* plugin_install_error_type: Marketplace/Remote/Store delegate,
   Config and Join are fixed tags. *)
let plugin_install_error_type ~variant ~delegated =
  match variant with
  | "Config" -> "config"
  | "Join" -> "join"
  | _ -> delegated

(* Resolution failures carry a plugin id only for PluginNotFound /
   PluginNotAvailable; every other marketplace error is tracked
   with empty telemetry metadata. *)
let resolution_failure_plugin_id ~variant ~plugin_name
    ~marketplace_name =
  match variant with
  | "PluginNotFound" | "PluginNotAvailable" ->
      Some (plugin_name ^ "@" ^ marketplace_name)
  | _ -> None

(* Remote install failure classification: Catalog, Bundle,
   DisabledByAdmin and NotAvailable are tracked; Sync,
   InvalidRequest and Internal are not. *)
let remote_failure_tracked = function
  | "Catalog" | "Bundle" | "DisabledByAdmin" | "NotAvailable" -> true
  | _ -> false

let remote_failure_classification ~kind ~catalog_error_type
    ~bundle_error_type =
  match kind with
  | "Catalog" -> Some (catalog_error_type, `Catalog_sub_error)
  | "Bundle" -> Some (bundle_error_type, `Bundle_sub_error)
  | "DisabledByAdmin" ->
      Some ("remote_plugin_not_available", `Fixed "disabled_by_admin")
  | "NotAvailable" ->
      Some
        ( "remote_plugin_not_available",
          `Fixed "install_policy_not_available" )
  | _ -> None

(* The tracked marketplace is the resolved plugin id's marketplace
   when present, else the requested remote marketplace name; the
   catalog plugin id is present only for Bundle failures. *)
let tracked_marketplace ~plugin_id_marketplace
    ~requested_marketplace =
  match plugin_id_marketplace with
  | Some name -> name
  | None -> requested_marketplace

let catalog_plugin_id_for_failure ~kind ~catalog_plugin_id =
  if kind = "Bundle" then catalog_plugin_id else None

(* wait_for_plugin_analytics_payload: only POST requests whose path
   ends with /codex/analytics-events/events are considered, and
   within a payload only events of the requested type are kept;
   unrelated requests and batched foreign events are ignored. *)
let analytics_request_matches ~method_ ~path =
  method_ = "POST" && ends_with path "/codex/analytics-events/events"

let filter_analytics_events ~event_type events =
  List.filter (fun event -> event = event_type) events

let analytics_payload_found ~event_type payloads =
  List.exists
    (fun (method_, path, events) ->
      analytics_request_matches ~method_ ~path
      && filter_analytics_events ~event_type events <> [])
    payloads

(* ---- apps needing auth -------------------------------------------- *)

(* apps_enabled_for_auth: Apps feature AND chatgpt auth.  Note the
   install path passes is_chatgpt_auth while app-summary metadata
   loading passes uses_codex_backend. *)
let apps_enabled_for_auth ~apps_feature ~has_chatgpt_auth =
  apps_feature && has_chatgpt_auth

type app_declaration = {
  connector_id : string;
  name : string;
  category : string option;
}

(* app_connector_ids_from_declarations preserves declaration order;
   category map keeps only declarations carrying a category.  No
   formerly-disallowed filtering exists on this path: every declared
   app is a candidate. *)
let app_ids_from_declarations declarations =
  List.map (fun d -> d.connector_id) declarations

let app_category_by_id declarations =
  List.filter_map
    (fun d ->
      match d.category with
      | Some category -> Some (d.connector_id, category)
      | None -> None)
    declarations

(* plugin_apps_needing_auth_for_install decision: empty declarations
   or apps disabled for the auth mode short-circuit to []; an
   accessible-connectors failure falls back to the cached list but
   marks codex_apps not ready, and not-ready always yields [];
   otherwise summaries whose id is not accessible are returned. *)
let apps_needing_auth ~declarations_empty ~apps_enabled
    ~accessible_result ~codex_apps_ready ~summaries ~accessible_ids =
  if declarations_empty || not apps_enabled then []
  else
    let ready =
      match accessible_result with
      | `Ok -> codex_apps_ready
      | `Error_cached_fallback -> false
    in
    if not ready then []
    else
      List.filter
        (fun summary_id -> not (List.mem summary_id accessible_ids))
        summaries

(* Remote path: backend-supplied app ids are used directly; empty
   ids or apps disabled yield []; summaries are loaded for the ids
   with categories from the detail app manifest.  Without backend
   ids, declarations from the installed bundle are used instead. *)
type remote_apps_source =
  | Remote_ids of string list
  | Local_declarations
  | No_apps

let remote_apps_source ~app_ids_needing_auth ~apps_enabled =
  match app_ids_needing_auth with
  | Some [] -> No_apps
  | Some _ when not apps_enabled -> No_apps
  | Some ids -> Remote_ids ids
  | None -> Local_declarations

(* load_plugin_app_summaries: ids deduped first-seen; metadata only
   when auth exists and apps are enabled for uses_codex_backend;
   fresh records first, then chunked reads of APP_READ_MAX_IDS; a
   runtime-auth or read failure stops further chunks; summaries are
   still produced with name=id, description=None fallback. *)
let app_read_max_ids = 100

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

let app_metadata_chunks ~has_auth ~apps_enabled ids =
  if has_auth && apps_enabled then
    chunks_of app_read_max_ids (dedupe_preserve ids)
  else []

(* Number of chunk reads attempted before a failure stops batching:
   the failing chunk is attempted, later chunks are not. *)
let chunk_reads_attempted ~chunk_count ~failing_chunk =
  match failing_chunk with
  | None -> chunk_count
  | Some index -> min chunk_count (index + 1)

(* connector_install_url slug: lowercase alphanumerics kept, every
   other character becomes '-', edge dashes trimmed, empty becomes
   "app"; origin trims trailing '/' then "/backend-api". *)
let connector_name_slug name =
  let mapped =
    String.map
      (fun ch ->
        if
          (ch >= 'a' && ch <= 'z')
          || (ch >= 'A' && ch <= 'Z')
          || (ch >= '0' && ch <= '9')
        then Char.lowercase_ascii ch
        else '-')
      name
  in
  let n = String.length mapped in
  let i = ref 0 in
  while !i < n && mapped.[!i] = '-' do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && mapped.[!j] = '-' do
    decr j
  done;
  if !j < !i then "app" else String.sub mapped !i (!j - !i + 1)

let connector_install_url ~base_url ~name ~connector_id =
  let origin =
    let rec strip_suffix s suffix =
      if ends_with s suffix then
        strip_suffix
          (String.sub s 0 (String.length s - String.length suffix))
          suffix
      else s
    in
    strip_suffix (strip_suffix base_url "/") "/backend-api"
  in
  Printf.sprintf "%s/apps/%s/%s" origin (connector_name_slug name)
    connector_id

type app_summary = {
  id : string;
  name : string;
  description : string option;
  category : string option;
  install_url : string;
}

let app_summary ~base_url ~metadata ~category app_id =
  let name, description =
    match metadata with
    | Some (name, description) -> (name, description)
    | None -> (app_id, None)
  in
  {
    id = app_id;
    name;
    description;
    category;
    install_url =
      connector_install_url ~base_url ~name ~connector_id:app_id;
  }

(* ---- app/MCP routing (dual surface, service-generated) ------------ *)

type auth_mode =
  | Chatgpt
  | Chatgpt_auth_tokens
  | Headers
  | Agent_identity
  | Personal_access_token
  | Api_key
  | Bedrock_api_key
  | Bedrock_access_keys

let uses_codex_backend = function
  | Chatgpt | Chatgpt_auth_tokens | Headers | Agent_identity
  | Personal_access_token ->
      true
  | Api_key | Bedrock_api_key | Bedrock_access_keys -> false

let is_chatgpt_auth = function
  | Chatgpt | Chatgpt_auth_tokens | Personal_access_token
  | Agent_identity ->
      true
  | Headers | Api_key | Bedrock_api_key | Bedrock_access_keys -> false

(* apps_route_available *)
let apps_route_available auth_mode =
  match auth_mode with
  | Some mode -> uses_codex_backend mode
  | None -> false

let remote_global_marketplace_name = "openai-curated-remote"

(* plugin_supports_apps: legacy manifests always; agent plugins
   only from the remote-global marketplace (service-generated app
   declarations). *)
let plugin_supports_apps ~agent_plugin_manifest ~marketplace_name =
  (not agent_plugin_manifest)
  || marketplace_name = remote_global_marketplace_name

(* apply_app_mcp_routing_policy: without an apps route the app
   declarations are cleared and MCP servers stay (OAuth starts);
   with a route, an active plugin's MCP servers named like an app
   declaration are removed (the app surface owns them, OAuth is
   skipped) for both legacy and agent-plugin manifests. *)
let routed_mcp_server_names ~auth_mode ~plugin_active ~app_names
    server_names =
  if not (apps_route_available auth_mode) then server_names
  else if plugin_active && app_names <> [] then
    List.filter (fun name -> not (List.mem name app_names)) server_names
  else server_names

let routed_app_names ~auth_mode app_names =
  if apps_route_available auth_mode then app_names else []

(* load_plugin_mcp_servers_with_policy short-circuit: no apps route
   or no declared servers returns the declared servers untouched. *)
let app_routing_applies ~auth_mode ~server_count =
  apps_route_available auth_mode && server_count > 0

(* ---- MCP server policy / requirements ------------------------------ *)

(* apply_plugin_mcp_server_enablement: policy enabled overrides the
   declared flag, but unsupported EMA auth always disables and
   rewrites auth to EmaAuth. *)
let server_enabled_after_policy ~declared_enabled ~policy_enabled
    ~has_unsupported_ema_auth =
  (match policy_enabled with
   | Some enabled -> enabled
   | None -> declared_enabled)
  && not has_unsupported_ema_auth

(* filter_plugin_mcp_servers_by_requirements: no plugin requirements,
   or requirements with no mcp_servers table anywhere, is a no-op;
   otherwise a server is allowed only when this plugin's table has
   a matching requirement for its name. *)
let plugin_requirements_apply ~has_requirements
    ~any_mcp_servers_table =
  has_requirements && any_mcp_servers_table

let server_allowed_by_plugin_requirements ~requirement_matches =
  requirement_matches

(* filter_mcp_servers_by_requirements (global): only an empty
   allowlist is applied on the plugin-install path; allowed servers
   have their disabled reason cleared (and a requirements denial by
   the same source is undone for upstream-bound servers), others
   are disabled by requirements. *)
type requirements_outcome =
  | Allowed_reason_cleared
  | Allowed_reenabled
  | Disabled_by_requirements

let global_requirements_outcome ~allowed ~has_upstream_url
    ~denied_by_same_source =
  if not allowed then Disabled_by_requirements
  else if has_upstream_url && denied_by_same_source then
    Allowed_reenabled
  else Allowed_reason_cleared

let empty_allowlist_applied ~allowlist_present ~allowlist_empty =
  allowlist_present && allowlist_empty

(* ---- MCP OAuth login start decision -------------------------------- *)

type oauth_store_mode = Store_auto | Store_file | Store_keyring | Store_disabled

(* start_plugin_mcp_oauth_logins per-server decision order: disabled
   credential store aborts everything; requirements filtering runs
   first; disabled and EMA servers are skipped; unowned-environment
   servers are skipped with a warning; runtime resolution failure,
   unsupported discovery and unknown discovery all skip; only a
   supported discovery spawns the silent login. *)
type oauth_start_decision =
  | Start_login
  | Skip_store_disabled
  | Skip_server_disabled
  | Skip_ema_auth
  | Skip_unowned_environment
  | Skip_runtime_unresolved
  | Skip_unsupported
  | Skip_discovery_unknown

let oauth_start_decision ~store_mode ~server_enabled ~ema_auth
    ~local_environment ~runtime_resolved ~login_support =
  if store_mode = Store_disabled then Skip_store_disabled
  else if (not server_enabled) then Skip_server_disabled
  else if ema_auth then Skip_ema_auth
  else if not local_environment then Skip_unowned_environment
  else if not runtime_resolved then Skip_runtime_unresolved
  else
    match login_support with
    | `Supported -> Start_login
    | `Unsupported -> Skip_unsupported
    | `Unknown -> Skip_discovery_unknown

let unowned_environment_warning ~plugin_id ~server_name
    ~environment_id =
  Printf.sprintf
    "skipping plugin MCP OAuth for an unowned environment (plugin=%s \
     server=%s environment_id=%s)"
    plugin_id server_name environment_id

(* oauth_login_candidate: only streamable-HTTP transports without a
   bearer-token env var can require OAuth login. *)
let oauth_login_candidate ~streamable_http ~has_bearer_token_env_var =
  streamable_http && not has_bearer_token_env_var

(* plugin_redirect_mode *)
type redirect_mode = Legacy_redirect | Agent_plugin_v1_redirect

let plugin_redirect_mode ~agent_plugin_manifest =
  if agent_plugin_manifest then Agent_plugin_v1_redirect
  else Legacy_redirect

(* resolve_oauth_scopes precedence: explicit, configured (even
   explicitly empty), non-empty discovered, empty. *)
type scopes_source = Explicit | Configured | Discovered | Empty

let resolve_oauth_scopes ~explicit ~configured ~discovered =
  match explicit with
  | Some scopes -> (scopes, Explicit)
  | None -> (
      match configured with
      | Some scopes -> (scopes, Configured)
      | None -> (
          match discovered with
          | Some scopes when scopes <> [] -> (scopes, Discovered)
          | _ -> ([], Empty)))

(* should_retry_without_scopes: only discovered scopes failing with
   an OAuth provider error retry once with no scopes. *)
let should_retry_without_scopes ~source ~provider_error =
  source = Discovered && provider_error

(* Login completion: success invalidates MCP runtimes with
   PluginOAuthLoginCompleted; the notification carries name, no
   thread/login id, success and the error string on failure. *)
type oauth_completion = {
  name : string;
  thread_id : string option;
  login_id : string option;
  success : bool;
  error : string option;
  invalidate_runtimes : bool;
}

let oauth_completion ~name result =
  match result with
  | Ok () ->
      {
        name;
        thread_id = None;
        login_id = None;
        success = true;
        error = None;
        invalidate_runtimes = true;
      }
  | Error message ->
      {
        name;
        thread_id = None;
        login_id = None;
        success = false;
        error = Some message;
        invalidate_runtimes = false;
      }

(* ---- OAuth callback resolution ------------------------------------- *)

type callback_mode = Callback_specific | Issuer_bound

(* callback_mode: issuer-bound only when metadata advertises
   authorization_response_iss_parameter_supported and carries an
   issuer; advertising support without an issuer is an error. *)
let callback_mode ~iss_supported ~has_issuer =
  if not iss_supported then Ok Callback_specific
  else if not has_issuer then
    Error
      "OAuth authorization server advertises issuer support without \
       a metadata issuer"
  else Ok Issuer_bound

let default_callback_url = "http://127.0.0.1/callback"

(* append_callback_id_to_redirect_uri: idempotent when the last path
   segment already is the callback id. *)
let append_callback_id ~redirect_uri ~callback_id =
  let path_end =
    match String.index_opt redirect_uri '?' with
    | Some i -> i
    | None -> String.length redirect_uri
  in
  let path_part = String.sub redirect_uri 0 path_end in
  let query_part =
    String.sub redirect_uri path_end
      (String.length redirect_uri - path_end)
  in
  if ends_with path_part ("/" ^ callback_id) then redirect_uri
  else if ends_with path_part "/" then
    path_part ^ callback_id ^ query_part
  else path_part ^ "/" ^ callback_id ^ query_part

(* resolve_mcp_oauth_callback_url *)
let resolve_callback_url ~callback_url ~callback_id ~mode =
  let callback_url =
    match callback_url with
    | Some url -> url
    | None -> default_callback_url
  in
  match mode with
  | Issuer_bound -> callback_url
  | Callback_specific -> append_callback_id ~redirect_uri:callback_url
        ~callback_id

(* resolve_oauth_callback: a server-specific registered callback is
   preserved verbatim; without a client id the global callback (or
   none) is the legacy fallback; with a client id the
   callback-specific URL is derived from the global/default base.
   Issuer-bound providers preserve the registered (shared) callback
   through the discovery callback mode instead. *)
type callback_resolution =
  | Registered_callback of string
  | Legacy_global_callback of string option
  | Derived_callback of string

let resolve_oauth_callback ~server_callback_url ~client_id
    ~global_callback_url ~callback_id =
  match server_callback_url with
  | Some url -> Registered_callback url
  | None -> (
      match client_id with
      | None -> Legacy_global_callback global_callback_url
      | Some id when trim id = "" ->
          Legacy_global_callback global_callback_url
      | Some _ ->
          Derived_callback
            (resolve_callback_url ~callback_url:global_callback_url
               ~callback_id ~mode:Callback_specific))

(* validate_callback_redirect *)
let validate_callback_redirect ~redirect_uri ~callback_id ~mode =
  if ends_with redirect_uri ("/" ^ callback_id) then Ok ()
  else if mode = Issuer_bound then Ok ()
  else
    Error
      "OAuth callback requires its expected callback ID or \
       authorization response issuer support"

(* ---- plugin/read onboarding selection ------------------------------ *)

type skill_entry = {
  skill_name : string;
  skill_path : string option;
  skill_enabled : bool;
}

(* Local read: plugin enabled (activation policy over the installed
   entry), onboarding path declared, and a visible enabled skill at
   exactly that path.  Skills are product-restriction filtered
   before selection. *)
let local_onboarding_skill ~explicit_enabled ~default_enabled
    ~onboarding_path skills =
  if
    not (allows_plugin ~explicit_enabled ~default_enabled)
  then None
  else
    match onboarding_path with
    | None -> None
    | Some path ->
        List.find_opt
          (fun skill ->
            skill.skill_enabled && skill.skill_path = Some path)
          skills

let local_plugin_enabled ~explicit_enabled ~default_enabled =
  allows_plugin ~explicit_enabled ~default_enabled

(* Remote read: summary enabled (detail enabled AND activation
   policy), Available availability, onboarding name declared, and
   an enabled skill with that name; remote skill paths are None. *)
let remote_onboarding_skill ~detail_enabled ~explicit_enabled
    ~default_enabled ~availability_available ~onboarding_name skills =
  if
    (not
       (remote_summary_enabled ~summary_enabled:detail_enabled
          ~explicit_enabled ~default_enabled))
    || not availability_available
  then None
  else
    match onboarding_name with
    | None -> None
    | Some name ->
        List.find_opt
          (fun skill ->
            skill.skill_enabled && skill.skill_name = name)
          skills

(* Remote detail conversion corners: local version and hooks only
   when installed; share_url passes through even for
   admin-disabled plugins; mcp_servers and scheduled_tasks pass
   through for uninstalled plugins. *)
let remote_detail_local_parts ~installed =
  if installed then [ "local_version"; "hooks" ] else []

let remote_detail_passthrough_fields =
  [ "share_url"; "mcp_servers"; "scheduled_tasks"; "app_templates" ]
