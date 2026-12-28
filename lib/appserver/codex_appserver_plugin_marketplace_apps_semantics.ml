(* Completeness deepening round 10 (overall round 9, appserver
   line): behavioral 1:1 transcription of the plugin / marketplace /
   apps Partial modules that earlier rounds only noted generically
   (backend/long-tail notes): marketplace_processor,
   plugin_config_reload, plugins/local, plugins/reconcile,
   effective_plugin_change, plugin_mcp_launch, protocol v2/plugin,
   protocol v2/apps, apps_processor (+installed/read), codex-mcp
   plugin_config and agent_plugin_config (openai/codex 52baeae).
   Wire spellings/defaults, guard order and error wordings, share /
   reconcile / hook-trust decision tables, plugin MCP declaration
   normalization (native + Agent Plugins), launch-override
   validation and the app list/read/installed state machines; live
   remote catalog, bundle install, OAuth, git, filesystem and
   connector backends stay in COVERAGE.md.  Overlap registered
   only: plugins.rs body was deepened in
   codex_appserver_plugin_request_processor.ml; no ococ code
   linked. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server/src/request_processors/marketplace_processor.rs", 145);
    ("app-server/src/plugin_config_reload.rs", 37);
    ("app-server/src/request_processors/plugins/local.rs", 82);
    ("app-server/src/request_processors/plugins/reconcile.rs", 114);
    ("app-server/src/effective_plugin_change.rs", 228);
    ("app-server/src/plugin_mcp_launch.rs", 140);
    ("app-server-protocol/src/protocol/v2/plugin.rs", 1063);
    ("app-server-protocol/src/protocol/v2/apps.rs", 271);
    ("app-server/src/request_processors/apps_processor.rs", 497);
    ("app-server/src/request_processors/apps_processor/installed.rs", 299);
    ("app-server/src/request_processors/apps_processor/read.rs", 108);
    ("codex-mcp/src/plugin_config.rs", 340);
    ("codex-mcp/src/agent_plugin_config.rs", 532);
  ]

(* ---------- shared helpers ---------- *)

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let contains_sub hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let contains_char s c =
  let rec go i = i < String.length s && (s.[i] = c || go (i + 1)) in
  go 0

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r')
  do
    incr i
  done;
  while
    !j >= !i
    && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r')
  do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let lower = String.lowercase_ascii
let upper = String.uppercase_ascii

let dedupe_preserve items =
  let rec go seen = function
    | [] -> []
    | x :: rest ->
        if List.mem x seen then go seen rest else x :: go (x :: seen) rest
  in
  go [] items

let is_absolute_path s = starts_with "/" s

let join_path root rel =
  if is_absolute_path rel then rel
  else if ends_with "/" root then root ^ rel
  else root ^ "/" ^ rel

(* Lexical normalization: CurDir dropped, ParentDir pops one
   component (popping past the root is a no-op, matching
   PathBuf::pop on "/"). *)
let lexical_normalize path =
  let absolute = is_absolute_path path in
  let parts = String.split_on_char '/' path in
  let stack =
    List.fold_left
      (fun stack part ->
        match part with
        | "" | "." -> stack
        | ".." -> ( match stack with [] -> [] | _ :: rest -> rest)
        | part -> part :: stack)
      [] parts
  in
  let body = String.concat "/" (List.rev stack) in
  if absolute then "/" ^ body else if body = "" then "." else body

let path_within ~root path =
  let root = lexical_normalize root and path = lexical_normalize path in
  path = root || starts_with (root ^ "/") path

type rpc_error_kind = Invalid_request | Invalid_params | Internal_error

let rpc_error_kind_name = function
  | Invalid_request -> "invalid_request"
  | Invalid_params -> "invalid_params"
  | Internal_error -> "internal_error"

(* ---------- protocol v2/plugin.rs: wire spellings ---------- *)

let marketplace_kind_wire = function
  | "Local" -> Some "local"
  | "Vertical" -> Some "vertical"
  | "WorkspaceDirectory" -> Some "workspace-directory"
  | "SharedWithMe" -> Some "shared-with-me"
  | "CreatedByMeRemote" -> Some "created-by-me-remote"
  | _ -> None

let marketplace_kind_of_wire = function
  | "local" -> Some "Local"
  | "vertical" -> Some "Vertical"
  | "workspace-directory" -> Some "WorkspaceDirectory"
  | "shared-with-me" -> Some "SharedWithMe"
  | "created-by-me-remote" -> Some "CreatedByMeRemote"
  | _ -> None

let share_discoverability_wire = function
  | "Listed" -> Some "LISTED"
  | "Unlisted" -> Some "UNLISTED"
  | "Private" -> Some "PRIVATE"
  | _ -> None

(* PluginShareUpdateDiscoverability declares Unlisted, Private,
   Listed (in that order); the wire spellings are the same set. *)
let share_update_discoverability_order = [ "UNLISTED"; "PRIVATE"; "LISTED" ]

let share_principal_type_wire = function
  | "User" -> Some "user"
  | "Group" -> Some "group"
  | "Workspace" -> Some "workspace"
  | _ -> None

(* Target roles are reader/editor only; principal roles add owner.
   Both serialize lowercase. *)
let share_target_role_wire = function
  | "Reader" -> Some "reader"
  | "Editor" -> Some "editor"
  | _ -> None

let share_principal_role_wire = function
  | "Reader" -> Some "reader"
  | "Editor" -> Some "editor"
  | "Owner" -> Some "owner"
  | _ -> None

let skill_scope_wire = function
  | "User" -> Some "user"
  | "Repo" -> Some "repo"
  | "System" -> Some "system"
  | "Admin" -> Some "admin"
  | _ -> None

let install_policy_wire = function
  | "NotAvailable" -> Some "NOT_AVAILABLE"
  | "Available" -> Some "AVAILABLE"
  | "InstalledByDefault" -> Some "INSTALLED_BY_DEFAULT"
  | _ -> None

let install_policy_source_wire = function
  | "WorkspaceSetting" -> Some "WORKSPACE_SETTING"
  | "ImplicitCanonicalApp" -> Some "IMPLICIT_CANONICAL_APP"
  | _ -> None

let auth_policy_wire = function
  | "OnInstall" -> Some "ON_INSTALL"
  | "OnUse" -> Some "ON_USE"
  | _ -> None

(* Availability defaults to AVAILABLE; the plugin-service spelling
   ENABLED is accepted as a decode alias but never emitted. *)
let availability_default = "AVAILABLE"

let availability_of_wire = function
  | "AVAILABLE" | "ENABLED" -> Some "Available"
  | "DISABLED_BY_ADMIN" -> Some "DisabledByAdmin"
  | _ -> None

let availability_wire = function
  | "Available" -> Some "AVAILABLE"
  | "DisabledByAdmin" -> Some "DISABLED_BY_ADMIN"
  | _ -> None

(* DisabledReason is snake_case with #[serde(other)] Unknown. *)
let disabled_reason_of_wire = function
  | "disabled_by_admin" -> "DisabledByAdmin"
  | "plan_not_eligible" -> "PlanNotEligible"
  | "required_app_unavailable" -> "RequiredAppUnavailable"
  | _ -> "Unknown"

let disabled_reason_wire = function
  | "DisabledByAdmin" -> Some "disabled_by_admin"
  | "PlanNotEligible" -> Some "plan_not_eligible"
  | "RequiredAppUnavailable" -> Some "required_app_unavailable"
  | "Unknown" -> Some "unknown"
  | _ -> None

let scheduled_weekday_wire = function
  | "Mo" -> Some "MO"
  | "Tu" -> Some "TU"
  | "We" -> Some "WE"
  | "Th" -> Some "TH"
  | "Fr" -> Some "FR"
  | "Sa" -> Some "SA"
  | "Su" -> Some "SU"
  | _ -> None

let app_template_unavailable_reason_wire = function
  | "NotConfiguredForWorkspace" -> Some "NOT_CONFIGURED_FOR_WORKSPACE"
  | "NoActiveWorkspace" -> Some "NO_ACTIVE_WORKSPACE"
  | _ -> None

(* PluginSource is tagged by "type", camelCase variants; Remote
   carries no fields (download metadata stays server-side). *)
let plugin_source_fields = function
  | "local" -> Some [ "type"; "path" ]
  | "git" -> Some [ "type"; "url"; "path"; "refName"; "sha" ]
  | "npm" -> Some [ "type"; "package"; "version"; "registry" ]
  | "remote" -> Some [ "type" ]
  | _ -> None

(* ScheduledTaskSchedule is tagged by "type", camelCase. *)
let scheduled_schedule_fields = function
  | "hourly" -> Some [ "type"; "intervalHours"; "days" ]
  | "daily" -> Some [ "type"; "time" ]
  | "weekdays" -> Some [ "type"; "time" ]
  | "weekly" -> Some [ "type"; "days"; "time" ]
  | _ -> None

(* HookHandlerMetadata is flattened into HookMetadata and tagged
   by "handlerType"; command async defaults to false. *)
let hook_handler_fields = function
  | "command" -> Some [ "handlerType"; "command"; "async" ]
  | "mcpTool" -> Some [ "handlerType"; "server"; "tool" ]
  | "prompt" -> Some [ "handlerType" ]
  | "agent" -> Some [ "handlerType" ]
  | _ -> None

let hook_handler_async_default = false

(* additionalContextLimit: null means 2,500 approximate tokens;
   only command hooks support 0 (no spill) or values above
   10,000. *)
let hook_additional_context_default_tokens = 2500

let hook_additional_context_gate ~handler_type limit =
  match limit with
  | None -> Ok hook_additional_context_default_tokens
  | Some 0 ->
      if handler_type = "command" then Ok 0
      else Error "only command hooks support additionalContextLimit 0"
  | Some n when n > 10_000 -> Ok n
  | Some _ ->
      Error "additionalContextLimit must be 0 or above 10000 for command hooks"

(* ---------- protocol v2/plugin.rs: params/response defaults --- *)

(* skip_serializing_if: empty cwds / false flags are omitted. *)
let skills_list_params_serialize ~cwds ~force_reload =
  (if cwds = [] then [] else [ ("cwds", J.Array (List.map J.str cwds)) ])
  @ if force_reload then [ ("forceReload", J.Bool true) ] else []

let hooks_list_params_serialize ~cwds ~thread_id =
  (if cwds = [] then [] else [ ("cwds", J.Array (List.map J.str cwds)) ])
  @ [ ("threadId", J.opt_string thread_id) ]

let plugin_list_params_serialize ~cwds ~marketplace_kinds ~force_refetch =
  [
    ( "cwds",
      match cwds with
      | None -> J.Null
      | Some cwds -> J.Array (List.map J.str cwds) );
    ( "marketplaceKinds",
      match marketplace_kinds with
      | None -> J.Null
      | Some kinds -> J.Array (List.map J.str kinds) );
  ]
  @ if force_refetch then [ ("forceRefetch", J.Bool true) ] else []

(* PluginListResponse / PluginInstalledResponse: load errors and
   featured ids default to empty when absent on decode. *)
let plugin_list_response_defaults fields =
  let get name =
    match J.find name (J.Object fields) with
    | Some (J.Array items) -> items
    | _ -> []
  in
  ( get "marketplaces",
    get "marketplaceLoadErrors",
    get "featuredPluginIds" )

let plugin_installed_response_defaults fields =
  let get name =
    match J.find name (J.Object fields) with
    | Some (J.Array items) -> items
    | _ -> []
  in
  (get "marketplaces", get "marketplaceLoadErrors")

(* PluginReconcileResponse and ChangedPlugin derive Default: every
   list empty, every capability flag false. *)
let plugin_reconcile_response_default =
  ([], [], [])

let plugin_reconcile_changed_default id = (id, false, false, false, false)

(* PluginSummary serde defaults: version, localVersion,
   installedAt, mustShowInstallationInterstitial, availability,
   disabledReason, eligiblePlanTypes and keywords may be absent. *)
let plugin_summary_default_fields =
  [
    "version";
    "localVersion";
    "installedAt";
    "mustShowInstallationInterstitial";
    "availability";
    "disabledReason";
    "eligiblePlanTypes";
    "keywords";
  ]

let plugin_summary_availability fields =
  match J.string_field "availability" (J.Object fields) with
  | None -> availability_default
  | Some wire -> (
      match availability_of_wire wire with
      | Some variant -> (
          match availability_wire variant with
          | Some emitted -> emitted
          | None -> availability_default)
      | None -> availability_default)

let plugin_summary_keywords fields =
  match J.find "keywords" (J.Object fields) with
  | Some (J.Array items) ->
      List.filter_map (function J.String s -> Some s | _ -> None) items
  | _ -> []

(* PluginDetail onboardingSkill defaults to None.  PluginInterface
   defaultPrompt is capped at 3 entries of at most 512 chars. *)
let plugin_interface_default_prompt_cap = (3, 512)

let cap_default_prompt prompts =
  let max_entries, max_chars = plugin_interface_default_prompt_cap in
  let truncate s =
    if String.length s <= max_chars then s else String.sub s 0 max_chars
  in
  let rec take n = function
    | [] -> []
    | _ when n = 0 -> []
    | x :: rest -> truncate x :: take (n - 1) rest
  in
  take max_entries prompts

(* Legacy string defaultPrompt (manifest) becomes a one-element
   list; an array stays as-is. *)
let default_prompt_of_manifest = function
  | J.String s -> Some [ s ]
  | J.Array items ->
      Some
        (List.filter_map (function J.String s -> Some s | _ -> None) items)
  | _ -> None

(* SkillMetadata shortDescription/interface/dependencies are
   omitted when None; pluginId is always present (nullable).
   Core conversion forces enabled=true and pluginId=None, and
   SkillInterface core conversion drops the remote icon URLs. *)
let skill_metadata_serialize ~name ~description ~short_description
    ~has_interface ~has_dependencies ~path ~scope ~enabled ~plugin_id =
  [ ("name", J.str name); ("description", J.str description) ]
  @ (match short_description with
     | Some s -> [ ("shortDescription", J.str s) ]
     | None -> [])
  @ (if has_interface then [ ("interface", J.Object []) ] else [])
  @ (if has_dependencies then [ ("dependencies", J.Object []) ] else [])
  @ [
      ("path", J.str path);
      ("scope", J.str scope);
      ("enabled", J.Bool enabled);
      ("pluginId", J.opt_string plugin_id);
    ]

let core_skill_metadata_conversion = (true, None)

let core_skill_interface_icon_urls = (None, None)

(* SkillToolDependency optional fields are omitted when None;
   the dependency kind serializes as "type". *)
let skill_tool_dependency_serialize ~kind ~value ~description ~transport
    ~command ~url =
  [ ("type", J.str kind); ("value", J.str value) ]
  @ List.filter_map
      (fun (name, value) ->
        match value with Some v -> Some (name, J.str v) | None -> None)
      [
        ("description", description);
        ("transport", transport);
        ("command", command);
        ("url", url);
      ]

(* PluginShareSaveResponse canPublishToWorkspace defaults None;
   PluginShareContext remoteVersion / canPublishToWorkspace too. *)
let share_save_response_defaults fields =
  match J.find "canPublishToWorkspace" (J.Object fields) with
  | Some (J.Bool b) -> Some b
  | _ -> None

(* Empty response structs serialize as {}. *)
let empty_response_fields = function
  | "SkillsExtraRootsSetResponse" | "PluginShareDeleteResponse"
  | "PluginUninstallResponse" | "SkillsChangedNotification" ->
      Some []
  | _ -> None

(* ---------- protocol v2/apps.rs ---------- *)

(* AppsListParams / AppsInstalledParams / AppsReadParams: the
   boolean flags default false and are omitted when false; the
   nullable options are always present on the wire. *)
let apps_list_params_serialize ~cursor ~limit ~thread_id ~force_refetch =
  [
    ("cursor", J.opt_string cursor);
    ( "limit",
      match limit with None -> J.Null | Some n -> J.int n );
    ("threadId", J.opt_string thread_id);
  ]
  @ if force_refetch then [ ("forceRefetch", J.Bool true) ] else []

let apps_installed_params_serialize ~thread_id ~force_refresh =
  [ ("threadId", J.opt_string thread_id) ]
  @ if force_refresh then [ ("forceRefresh", J.Bool true) ] else []

let apps_read_params_serialize ~app_ids ~thread_id ~include_tools =
  [
    ("appIds", J.Array (List.map J.str app_ids));
    ("threadId", J.opt_string thread_id);
  ]
  @ if include_tools then [ ("includeTools", J.Bool true) ] else []

(* AppInfo defaults: isAccessible false, isEnabled true
   (default_enabled), pluginDisplayNames empty.  AppToolSummary:
   isEnabled true, isReadOnly false.  ConnectorMetadata
   pluginDisplayNames empty. *)
let app_info_defaults fields =
  let obj = J.Object fields in
  let is_accessible =
    match J.bool_field "isAccessible" obj with Some b -> b | None -> false
  in
  let is_enabled =
    match J.bool_field "isEnabled" obj with Some b -> b | None -> true
  in
  let plugin_display_names =
    match J.find "pluginDisplayNames" obj with
    | Some (J.Array items) ->
        List.filter_map (function J.String s -> Some s | _ -> None) items
    | _ -> []
  in
  (is_accessible, is_enabled, plugin_display_names)

let app_tool_summary_defaults fields =
  let obj = J.Object fields in
  ( (match J.bool_field "isEnabled" obj with Some b -> b | None -> true),
    match J.bool_field "isReadOnly" obj with Some b -> b | None -> false )

(* AppScreenshot accepts snake_case aliases file_id / user_prompt
   for fileId / userPrompt. *)
let app_screenshot_field fields camel snake =
  match J.string_field camel (J.Object fields) with
  | Some _ as found -> found
  | None -> J.string_field snake (J.Object fields)

(* AppInfo.category: trimmed non-empty branding category wins,
   else the first trimmed non-empty metadata category. *)
let non_empty_category = function
  | None -> None
  | Some raw ->
      let trimmed = trim raw in
      if trimmed = "" then None else Some trimmed

let app_category ~branding_category ~metadata_categories =
  match non_empty_category branding_category with
  | Some _ as found -> found
  | None -> (
      match metadata_categories with
      | None -> None
      | Some categories ->
          let rec go = function
            | [] -> None
            | c :: rest -> (
                match non_empty_category (Some c) with
                | Some _ as found -> found
                | None -> go rest)
          in
          go categories)

(* AppSummary::from(AppInfo) keeps id/name/description/
   installUrl and the derived category only. *)
let app_summary_fields = [ "id"; "name"; "description"; "installUrl"; "category" ]

(* ---------- marketplace_processor.rs ---------- *)

(* All three methods load the non-project (global) config first;
   a reload failure is internal with this wording. *)
let marketplace_load_config_error err =
  (Internal_error, "failed to reload config: " ^ err)

(* add/remove: InvalidRequest -> invalid_request, Internal ->
   internal_error, message passed through unchanged. *)
let marketplace_add_error = function
  | `Invalid_request message -> (Invalid_request, message)
  | `Internal message -> (Internal_error, message)

let marketplace_remove_error = marketplace_add_error

(* add: sparsePaths defaults to the empty list; the response is
   marketplaceName / installedRoot / alreadyAdded. *)
let marketplace_add_request ~source ~ref_name ~sparse_paths =
  (source, ref_name, match sparse_paths with Some paths -> paths | None -> [])

let marketplace_add_response_fields =
  [ "marketplaceName"; "installedRoot"; "alreadyAdded" ]

(* remove: installedRoot is nullable (None when only the config
   entry was removed). *)
let marketplace_remove_response_fields = [ "marketplaceName"; "installedRoot" ]

(* upgrade: runs on a blocking worker; a join failure is internal
   "failed to upgrade marketplaces: {err}", a worker error is
   invalid_request.  Cache invalidation happens only when at
   least one root was upgraded, in this order. *)
let marketplace_upgrade_join_error err =
  (Internal_error, "failed to upgrade marketplaces: " ^ err)

let marketplace_upgrade_worker_error message = (Invalid_request, message)

let marketplace_upgrade_side_effects upgraded_roots =
  if upgraded_roots = [] then []
  else
    [
      "clear_plugins_cache";
      "clear_skills_cache";
      "invalidate_mcp_runtimes:MarketplaceUpgraded";
      "refresh_hook_runtimes";
    ]

let marketplace_upgrade_response_fields =
  [ "selectedMarketplaces"; "upgradedRoots"; "errors" ]

let marketplace_upgrade_error_fields = [ "marketplaceName"; "message" ]

(* Upgrade selection: no name selects every configured git
   marketplace; a name selects only that one (unknown or non-git
   names are rejected by the core worker as invalid_request). *)
let marketplace_upgrade_selection ~configured ~marketplace_name =
  match marketplace_name with
  | None -> Ok configured
  | Some name ->
      if List.mem name configured then Ok [ name ]
      else Error (Invalid_request, "unknown marketplace: " ^ name)

(* ---------- plugin_config_reload.rs ---------- *)

(* PluginStartupConfig is Current | Defaults.  Reload closures
   must reuse the same entry point as the initial load:
   for_cwd -> load_config_layers_for_cwd, global ->
   load_non_project_config (project context never derived from
   the process cwd), defaults -> load_default_config; the latter
   two project to config_layer_stack. *)
type plugin_startup_config = Startup_current | Startup_defaults

let plugin_reload_entry_point = function
  | `For_cwd -> "load_config_layers_for_cwd"
  | `Global -> "load_non_project_config"
  | `Defaults -> "load_default_config"

let plugin_reload_projects_layer_stack = function
  | `For_cwd -> false
  | `Global | `Defaults -> true

(* ---------- plugins/local.rs ---------- *)

let config_load_concurrency = 5

(* load_catalog_config: empty cwds load the non-project config
   (internal error on failure); otherwise the latest config. *)
let catalog_config_source cwds =
  if cwds = [] then `Non_project else `Latest

(* load_marketplace_context: empty cwds yield exactly one scope
   with cwd None, the global config and no load errors. *)
let marketplace_context_empty global_config =
  (global_config, [ (None, global_config) ], [])

(* Per-cwd outcomes are collected with buffered concurrency 5 in
   request order, then partitioned: scopes and load errors each
   keep their relative order; a failed cwd reports
   "failed to reload config: {err}" against that cwd and does
   not drop the valid scopes. *)
let marketplace_context_partition outcomes =
  let scopes =
    List.filter_map (function Ok scope -> Some scope | Error _ -> None) outcomes
  in
  let load_errors =
    List.filter_map (function Ok _ -> None | Error e -> Some e) outcomes
  in
  (scopes, load_errors)

let marketplace_scope_load_error ~cwd err =
  (cwd, "failed to reload config: " ^ err)

(* ---------- plugins/reconcile.rs ---------- *)

(* Gate: plugins disabled or auth not using the Codex backend
   returns the default (empty) response.  The remote_plugin
   feature controls catalog visibility, not sync, so it is not
   part of this gate. *)
let plugin_reconcile_gate ~plugins_enabled ~uses_codex_backend =
  if plugins_enabled && uses_codex_backend then `Reconcile
  else `Default_response

let plugin_reconcile_sync_error err =
  ( Internal_error,
    "failed to reconcile remote installed plugins: " ^ err )

(* The hook-trust queue (Global "config", Exclusive) is entered
   only when a changed plugin has hooks or a materialized plugin
   is Workspace + Listed; other changes skip the queue.  Inside
   the queue, hook runtimes refresh after the trust attempt
   (even on failure) only when hooks changed. *)
let plugin_reconcile_queue_key = ("Global", "config", "Exclusive")

let plugin_reconcile_needs_hook_queue ~changed_has_hooks ~materialized =
  changed_has_hooks
  || List.exists
       (fun (scope, discoverability) ->
         scope = "Workspace" && discoverability = Some "Listed")
       materialized

let plugin_reconcile_refresh_hooks ~hooks_changed = hooks_changed

let plugin_reconcile_trust_cancelled_error err =
  (Internal_error, "plugin hook trust update was cancelled: " ^ err)

let plugin_reconcile_trust_error err =
  (Internal_error, "failed to trust materialized plugin hooks: " ^ err)

(* Changed-plugin mapping: id plus the four capability flags;
   failed ids and the materialization-failure subset pass
   through in outcome order. *)
let plugin_reconcile_changed_fields =
  [ "id"; "hasMcps"; "hasApps"; "hasHooks"; "hasSkills" ]

(* ---------- effective_plugin_change.rs ---------- *)

(* Callback plan: hook_trust_only changes skip cache clearing,
   the SkillsChanged notification and the MCP/hook refresh.
   Otherwise plugins+skills caches clear, SkillsChanged is sent,
   and MCP runtimes invalidate with InstalledPluginMetadata when
   a metadata change id is present, else EffectivePluginsChanged,
   followed by a hook-runtime refresh.  Materialized plugins
   additionally enqueue hook trust on Global "config" Exclusive;
   an empty materialization list returns after the refresh. *)
let effective_change_plan ~hook_trust_only ~metadata_change_id
    ~materialized_count =
  let refresh =
    if hook_trust_only then []
    else
      [
        "clear_plugins_cache";
        "clear_skills_cache";
        "notify_skills_changed";
        "invalidate_mcp_runtimes:"
        ^ (match metadata_change_id with
           | Some _ -> "InstalledPluginMetadata"
           | None -> "EffectivePluginsChanged");
        "refresh_hook_runtimes";
      ]
  in
  refresh
  @ if materialized_count = 0 then [] else [ "enqueue_hook_trust" ]

(* Only Workspace + Listed materializations authenticated as the
   current account are eligible; keyed by plugin id in a BTreeMap
   (sorted keys, later duplicates overwrite earlier ones). *)
let workspace_listed_plugins ~current_account_id materializations =
  let eligible =
    List.filter
      (fun (_id, scope, discoverability, account_id) ->
        scope = "Workspace"
        && discoverability = Some "Listed"
        && account_id = Some current_account_id)
      materializations
  in
  let sorted =
    List.sort
      (fun (a, _, _, _) (b, _, _, _) -> String.compare a b)
      eligible
  in
  let rec dedupe_last = function
    | [] -> []
    | [ x ] -> [ x ]
    | (id, _, _, _) :: ((next_id, _, _, _) :: _ as rest) when id = next_id ->
        dedupe_last rest
    | x :: rest -> x :: dedupe_last rest
  in
  dedupe_last sorted

(* hook_trusted_hash_edit: backslash and quote in the hook key
   are escaped (backslash first), the edit targets only the
   escaped leaf, value is the current hash, merge Replace. *)
let escape_hook_key key =
  let buf = Buffer.create (String.length key + 8) in
  String.iter
    (fun c ->
      match c with
      | '\\' -> Buffer.add_string buf "\\\\"
      | '"' -> Buffer.add_string buf "\\\""
      | c -> Buffer.add_char buf c)
    key;
  Buffer.contents buf

let hook_trusted_hash_edit ~hook_key ~current_hash =
  ( "hooks.state.\"" ^ escape_hook_key hook_key ^ "\".trusted_hash",
    current_hash,
    "Replace" )

(* verified_hook_edits: any staged/live divergence (changed or
   missing hooks) prevents trust for the entire bundle; equal
   maps produce one edit per entry in sorted key order. *)
let verified_hook_edits ~staged ~live =
  let sort_map entries =
    List.sort (fun (a, _) (b, _) -> String.compare a b) entries
  in
  if sort_map staged <> sort_map live then None
  else
    Some
      (List.map
         (fun (hook_key, current_hash) ->
           hook_trusted_hash_edit ~hook_key ~current_hash)
         (sort_map staged))

(* trust_materialized_plugin_hooks gates, in order: no current
   account -> Ok; no staged hook hashes at all -> Ok; config
   reload failure -> "failed to reload config: {err}"; hook
   discovery join failure -> "hook discovery task failed: {err}";
   no verified edits -> Ok; account changed since the start ->
   skip with a warning; otherwise one batch write with
   filePath/expectedVersion unset and reloadUserConfig true,
   whose failure is "failed to write hook trust: {message}". *)
let hook_trust_early_exit ~has_account ~any_staged_hashes =
  if not has_account then Some `No_account
  else if not any_staged_hashes then Some `Nothing_staged
  else None

let hook_trust_config_error err = "failed to reload config: " ^ err
let hook_trust_discovery_error err = "hook discovery task failed: " ^ err
let hook_trust_write_error message = "failed to write hook trust: " ^ message

let hook_trust_account_changed_warning =
  "skipping materialized plugin hook trust after account changed"

let hook_trust_batch_write_params edits =
  (edits, None, None, true)

(* Live hook hashes are grouped only for eligible plugin ids;
   hooks without a plugin id or for other plugins are ignored. *)
let live_hook_hashes ~eligible_ids hooks =
  List.filter_map
    (fun (plugin_id, key, current_hash) ->
      match plugin_id with
      | Some id when List.mem id eligible_ids -> Some (id, key, current_hash)
      | _ -> None)
    hooks

(* ---------- plugin_mcp_launch.rs ---------- *)

(* Hidden host flags, each taking exactly 3 values.  Overrides
   are process-local and never written to shared config. *)
let plugin_mcp_launch_flags =
  [
    ("--plugin-mcp-launch-cwd", [ "PLUGIN_ID"; "SERVER"; "DIRECTORY" ]);
    ( "--plugin-mcp-launch-command",
      [ "PLUGIN_ID"; "SERVER"; "EXECUTABLE" ] );
    ( "--plugin-mcp-launch-env",
      [ "PLUGIN_ID"; "SERVER"; "NON_SECRET_ENV_JSON" ] );
    ("--mcp-launch-cwd", [ "SERVER"; "EXECUTABLE"; "DIRECTORY" ]);
  ]

(* Processing order: plugin cwds, then commands, then envs, then
   configured entries; fields compose per (plugin, server). *)
let plugin_mcp_launch_order =
  [ "plugin_cwds"; "plugin_commands"; "plugin_envs"; "configured_entries" ]

let launch_server_name name =
  if name = "" then Error "server name must be nonempty UTF-8" else Ok name

(* PluginId::parse gate (name@marketplace shape); the parse error
   itself is passed through as InvalidInput. *)
let launch_plugin_id id =
  match String.split_on_char '@' id with
  | [ name; marketplace ] when name <> "" && marketplace <> "" -> Ok id
  | _ -> Error ("invalid plugin id: " ^ id)

let launch_executable path =
  if is_absolute_path path then Ok path
  else Error ("executable must be an absolute path: " ^ path)

let launch_directory path =
  if is_absolute_path path then Ok path
  else Error ("directory must be an absolute path: " ^ path)

(* Duplicate command/env overrides for the same (plugin, server)
   are rejected; duplicate cwds and configured entries simply
   overwrite (no duplicate check upstream). *)
let launch_duplicate_command_error ~plugin_id ~server =
  "duplicate --plugin-mcp-launch-command for \"" ^ plugin_id ^ "\" and \""
  ^ server ^ "\""

let launch_duplicate_env_error ~plugin_id ~server =
  "duplicate --plugin-mcp-launch-env for \"" ^ plugin_id ^ "\" and \"" ^ server
  ^ "\""

let launch_field_decision ~field ~already_set ~plugin_id ~server =
  if not already_set then Ok `Set
  else
    match field with
    | "command" ->
        Error (launch_duplicate_command_error ~plugin_id ~server)
    | "env" -> Error (launch_duplicate_env_error ~plugin_id ~server)
    | _ -> Ok `Overwrite

(* parse_launch_env: a JSON object of string->string; keys must
   be non-empty without '=' or NUL, values without NUL, and on
   Windows keys must be unique case-insensitively.  Any violation
   is the single wording "invalid launch environment". *)
let launch_env_gate ~windows entries =
  let key_ok key =
    key <> "" && not (contains_char key '=') && not (contains_char key '\000')
  in
  let value_ok value = not (contains_char value '\000') in
  let windows_unique =
    if not windows then true
    else
      let keys = List.map (fun (k, _) -> upper k) entries in
      List.length (dedupe_preserve keys) = List.length keys
  in
  if
    List.for_all (fun (k, v) -> key_ok k && value_ok v) entries
    && windows_unique
  then Ok entries
  else Error "invalid launch environment"

(* ---------- codex-mcp plugin_config.rs ---------- *)

(* Declaration shapes: a wrapped {"mcpServers": {...}} object or
   a plain server map.  The wrapped shape wins when it matches;
   a plain map may therefore still carry a server literally
   named "mcp_servers" (snake_case does not match the wrapper
   key), and a wrapped file preserves a server named
   "mcpServers" inside the wrapper. *)
let plugin_mcp_declaration_shape fields =
  match J.find "mcpServers" (J.Object fields) with
  | Some (J.Object servers) when List.length fields = 1 -> `Wrapped servers
  | _ -> `Plain fields

(* Per-server normalization.  A non-object server value becomes
   an empty object (and then fails config parsing as a
   per-server error, siblings preserved). *)
let plugin_mcp_server_object = function
  | J.Object fields -> fields
  | _ -> []

(* The "type" discriminator is removed when it is a string;
   http/streamable_http/streamable-http/stdio are known, any
   other string only warns.  A non-string type is left in place. *)
let plugin_mcp_known_transport_types =
  [ "http"; "streamable_http"; "streamable-http"; "stdio" ]

let plugin_mcp_type_decision fields =
  match List.assoc_opt "type" fields with
  | Some (J.String kind) ->
      if List.mem kind plugin_mcp_known_transport_types then `Remove_known
      else `Remove_with_warning kind
  | _ -> `Keep

(* oauth camelCase keys are renamed to snake_case, but an
   existing snake_case key wins (or_insert); an oauth object
   left empty is dropped entirely. *)
let plugin_mcp_oauth_renames =
  [
    ("callbackUrl", "callback_url");
    ("callbackPort", "callback_port");
    ("clientId", "client_id");
    ("clientSecret", "client_secret");
  ]

let normalize_oauth_fields fields =
  let renamed =
    List.fold_left
      (fun acc (camel, snake) ->
        match List.assoc_opt camel acc with
        | None -> acc
        | Some value ->
            let without = List.remove_assoc camel acc in
            if List.mem_assoc snake without then without
            else without @ [ (snake, value) ])
      fields plugin_mcp_oauth_renames
  in
  if renamed = [] then None else Some renamed

(* Host source: a relative string cwd is joined onto the plugin
   root; absolute cwds and non-string cwds are untouched.
   http_headers_helper_env_vars is always removed: only host
   config layers can declare helper environment grants. *)
let plugin_mcp_host_cwd ~root fields =
  match List.assoc_opt "cwd" fields with
  | Some (J.String cwd) when not (is_absolute_path cwd) ->
      Some (join_path root cwd)
  | _ -> None

let plugin_mcp_stripped_fields = [ "http_headers_helper_env_vars" ]

(* Environment source: environment_id is forced to the executor
   id.  For stdio (command present) a string cwd must stay
   within the plugin root, a null/absent cwd defaults to the
   root, and a non-string cwd is preserved for the config parser
   to reject.  HTTP servers get no cwd injection. *)
let environment_cwd_decision ~root ~configured_cwd =
  match configured_cwd with
  | None -> Ok root
  | Some cwd ->
      let resolved =
        if is_absolute_path cwd then lexical_normalize cwd
        else lexical_normalize (join_path root cwd)
      in
      if path_within ~root resolved then Ok resolved
      else
        Error
          ("cwd `" ^ cwd ^ "` must remain within plugin root `" ^ root ^ "`")

let environment_cwd_field ~root ~has_command fields =
  if not has_command then `Untouched
  else
    match List.assoc_opt "cwd" fields with
    | Some (J.String cwd) -> (
        match environment_cwd_decision ~root ~configured_cwd:(Some cwd) with
        | Ok resolved -> `Set resolved
        | Error message -> `Reject message)
    | Some J.Null | None -> `Set root
    | Some _ -> `Preserve_for_parser

(* Native plugin declarations cannot self-declare EMA auth. *)
let plugin_mcp_ema_auth_error =
  "plugin MCP declarations cannot select ema_auth; configure enterprise \
   authentication in host policy"

let plugin_mcp_auth_gate auth =
  if auth = "ema_auth" then Error plugin_mcp_ema_auth_error else Ok ()

(* bind_environment_env_vars (environment source only):
   - HTTP: bearer-token env references resolve on the executor
     and are preserved; env_http_headers on a non-local
     environment is rejected, on local it is left alone.
   - Stdio name-only entries become remote-sourced on non-local
     environments; explicit sources must match the environment
     kind, an absent source is filled with "remote" off-local. *)
let env_http_headers_gate ~is_local_environment ~has_env_http_headers =
  if is_local_environment || not has_env_http_headers then Ok ()
  else
    Error
      "`env_http_headers` requires executor-side environment resolution for \
       an executor-owned HTTP MCP"

let bind_env_var ~is_local_environment ~name ~source =
  match (is_local_environment, source) with
  | true, None -> Ok (name, None)
  | true, Some "local" -> Ok (name, Some "local")
  | true, Some "remote" ->
      Error
        ("env_vars entry `" ^ name
       ^ "` cannot use source `remote` in a local environment")
  | false, None -> Ok (name, Some "remote")
  | false, Some "remote" -> Ok (name, Some "remote")
  | false, Some "local" ->
      Error
        ("env_vars entry `" ^ name
       ^ "` cannot use source `local` in an executor-owned plugin")
  | _, Some other -> Error ("validated env_vars source `" ^ other ^ "`")

(* Outcome assembly: servers keyed in BTreeMap (sorted) order,
   errors in declaration order, valid siblings never discarded
   because another server failed. *)
let plugin_mcp_outcome results =
  let servers =
    List.filter_map
      (function Ok (name, config) -> Some (name, config) | Error _ -> None)
      results
  in
  let errors =
    List.filter_map
      (function Ok _ -> None | Error e -> Some e)
      results
  in
  ( List.sort (fun (a, _) (b, _) -> String.compare a b) servers,
    errors )

(* ---------- codex-mcp agent_plugin_config.rs ---------- *)

let agent_plugin_mcp_schema_uri =
  "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json"

let supported_agent_plugin_mcp_schema_uris = [ agent_plugin_mcp_schema_uri ]

let agent_plugin_schema_gate schema =
  if List.mem schema supported_agent_plugin_mcp_schema_uris then Ok ()
  else
    Error
      ("unsupported Agent Plugins MCP schema `" ^ schema
     ^ "`; supported schemas: "
      ^ String.concat ", " supported_agent_plugin_mcp_schema_uris)

(* The file and each server deny unknown fields; the server is
   tagged by "type" with exactly stdio / streamable-http / sse.
   Explicit null cwd (stdio) or headers (http/sse) is rejected
   before decoding; other explicit nulls fail decoding. *)
let agent_plugin_server_fields = function
  | "stdio" -> Some [ "type"; "command"; "args"; "env"; "cwd" ]
  | "streamable-http" -> Some [ "type"; "url"; "headers" ]
  | "sse" -> Some [ "type"; "url"; "headers" ]
  | _ -> None

let agent_plugin_explicit_null_gate ~kind fields =
  let field =
    match kind with
    | "stdio" -> Some "cwd"
    | "streamable-http" | "sse" -> Some "headers"
    | _ -> None
  in
  match field with
  | Some name when List.assoc_opt name fields = Some J.Null ->
      Error
        ("Agent Plugins MCP `" ^ name
       ^ "` must use its declared type when present")
  | _ -> Ok ()

let agent_plugin_sse_error =
  "Agent Plugins legacy SSE transport is not supported by Codex"

let agent_plugin_non_object_error =
  "Agent Plugins MCP server must be an object"

(* Stdio command: a bare executable name (non-empty, no slash or
   backslash, no Windows drive prefix) or a contained "./" path
   with a portable suffix (non-empty, no backslash).  Drive-
   relative Windows commands are rejected by the same gate. *)
let is_portable_path_suffix value =
  value <> "" && not (contains_char value '\\')

let is_portable_relative_path value =
  starts_with "./" value
  && is_portable_path_suffix
       (String.sub value 2 (String.length value - 2))

let agent_plugin_command_gate ~windows command =
  let has_windows_prefix =
    windows && String.length command >= 2 && command.[1] = ':'
  in
  let is_bare =
    command <> "" && not (contains_char command '/')
    && not (contains_char command '\\')
    && not has_windows_prefix
  in
  if is_bare || is_portable_relative_path command then Ok ()
  else
    Error
      "Agent Plugins stdio command must be a bare executable name or a \
       contained `./` path"

(* Reserved env names PLUGIN_ROOT / PLUGIN_DATA cannot be
   overridden (case-insensitively on Windows); on Windows the
   whole env map is uppercased and case-insensitive duplicates
   are rejected.  The reserved values are then injected. *)
let agent_plugin_reserved_env = [ "PLUGIN_ROOT"; "PLUGIN_DATA" ]

let env_names_match ~windows left right =
  if windows then upper left = upper right else left = right

let agent_plugin_reserved_env_gate ~windows names =
  let rec go = function
    | [] -> Ok ()
    | reserved :: rest ->
        if List.exists (fun name -> env_names_match ~windows name reserved) names
        then
          Error
            ("Agent Plugins stdio `env` cannot override reserved variable `"
           ^ reserved ^ "`")
        else go rest
  in
  go agent_plugin_reserved_env

let agent_plugin_windows_env entries =
  let rec go seen = function
    | [] -> Ok []
    | (name, value) :: rest ->
        let normalized = upper name in
        if List.mem normalized seen then
          Error
            ("duplicate case-insensitive Agent Plugins environment variable `"
           ^ name ^ "`")
        else (
          match go (normalized :: seen) rest with
          | Ok tail -> Ok ((normalized, value) :: tail)
          | Error _ as err -> err)
  in
  go [] entries

(* Placeholder expansion is single-pass: ${PLUGIN_ROOT} and
   ${PLUGIN_DATA} are replaced left-to-right, and replacement
   text is never rescanned.  Args and env values are opaque
   after expansion. *)
let expand_agent_plugin_placeholders ~plugin_root ~plugin_data value =
  let root_ph = "${PLUGIN_ROOT}" and data_ph = "${PLUGIN_DATA}" in
  let find_from needle start =
    let n = String.length needle and h = String.length value in
    let rec go i =
      if i + n > h then None
      else if String.sub value i n = needle then Some i
      else go (i + 1)
    in
    go start
  in
  let buf = Buffer.create (String.length value) in
  let rec go pos =
    match (find_from root_ph pos, find_from data_ph pos) with
    | None, None ->
        Buffer.add_substring buf value pos (String.length value - pos)
    | Some i, None -> emit pos i root_ph plugin_root
    | None, Some i -> emit pos i data_ph plugin_data
    | Some i, Some j ->
        if i <= j then emit pos i root_ph plugin_root
        else emit pos j data_ph plugin_data
  and emit pos index placeholder replacement =
    Buffer.add_substring buf value pos (index - pos);
    Buffer.add_string buf replacement;
    go (index + String.length placeholder)
  in
  go 0;
  Buffer.contents buf

(* cwd must be "./", a contained "./suffix", ${PLUGIN_ROOT} or
   ${PLUGIN_DATA} (each optionally followed by "/suffix"); the
   default is ${PLUGIN_ROOT}.  The expanded cwd must resolve
   within its root, resolving the existing path prefix first so
   a missing descendant below an escaping symlink is rejected. *)
type agent_plugin_cwd_root = Cwd_package | Cwd_data

let parse_agent_plugin_cwd value =
  if value = "./" then Some Cwd_package
  else if is_portable_relative_path value then Some Cwd_package
  else
    let placeholder_root placeholder root =
      if value = placeholder then Some root
      else if starts_with (placeholder ^ "/") value then
        let relative =
          String.sub value
            (String.length placeholder + 1)
            (String.length value - String.length placeholder - 1)
        in
        if relative = "" || is_portable_path_suffix relative then Some root
        else None
      else None
    in
    match placeholder_root "${PLUGIN_ROOT}" Cwd_package with
    | Some _ as found -> found
    | None -> placeholder_root "${PLUGIN_DATA}" Cwd_data

let agent_plugin_cwd_error =
  "Agent Plugins stdio `cwd` must be a contained `./`, `${PLUGIN_ROOT}`, or \
   `${PLUGIN_DATA}` path"

let agent_plugin_cwd_gate value =
  match parse_agent_plugin_cwd value with
  | Some root -> Ok root
  | None -> Error agent_plugin_cwd_error

let agent_plugin_default_cwd = "${PLUGIN_ROOT}"

(* Contained host path: relative values join the root, the
   result is lexically normalized after existing-prefix
   resolution and must stay within the allowed root. *)
let resolve_contained_host_path ~value ~root ~allowed_root =
  let path =
    lexical_normalize
      (if is_absolute_path value then value else join_path root value)
  in
  if path_within ~root:allowed_root path then Ok path
  else
    Error
      ("expanded path `" ^ value ^ "` must remain within `" ^ allowed_root
     ^ "`")

(* Windows verbatim prefixes are stripped for display:
   \\?\C:\... -> C:\..., \\?\UNC\server\... -> \\server\... *)
let host_path_string ~windows path =
  if not windows then path
  else if starts_with "\\\\?\\UNC\\" path then
    "\\\\" ^ String.sub path 8 (String.length path - 8)
  else if starts_with "\\\\?\\" path then
    String.sub path 4 (String.length path - 4)
  else path

(* HTTP servers: URL must be non-empty absolute http/https with
   a host, no userinfo or fragment, and plain http only for
   loopback (localhost / 127.0.0.0/8 / ::1). *)
let url_host url =
  let after_scheme =
    match String.index_opt url ':' with
    | Some i when starts_with "://" (String.sub url i (min 3 (String.length url - i))) ->
        Some (String.sub url (i + 3) (String.length url - i - 3))
    | _ -> None
  in
  match after_scheme with
  | None -> None
  | Some rest ->
      let end_at =
        List.fold_left
          (fun acc c ->
            match String.index_opt rest c with
            | Some i -> min acc i
            | None -> acc)
          (String.length rest) [ '/'; '?'; '#'; ':' ]
      in
      let host = String.sub rest 0 end_at in
      if host = "" then None else Some host

let is_loopback_host host =
  host = "localhost" || host = "::1" || host = "[::1]"
  || starts_with "127." host

let agent_plugin_url_gate url =
  if url = "" then
    Error "Agent Plugins HTTP server requires a non-empty `url`"
  else
    let scheme =
      match String.index_opt url ':' with
      | Some i -> lower (String.sub url 0 i)
      | None -> ""
    in
    match url_host url with
    | None -> Error "Agent Plugins MCP URL must be absolute HTTP or HTTPS"
    | Some host ->
        if scheme <> "http" && scheme <> "https" then
          Error "Agent Plugins MCP URL must be absolute HTTP or HTTPS"
        else if
          (let authority =
             match String.index_opt url ':' with
             | Some i ->
                 let rest =
                   String.sub url (i + 3) (String.length url - i - 3)
                 in
                 let end_at =
                   List.fold_left
                     (fun acc c ->
                       match String.index_opt rest c with
                       | Some j -> min acc j
                       | None -> acc)
                     (String.length rest) [ '/'; '?'; '#' ]
                 in
                 String.sub rest 0 end_at
             | None -> ""
           in
           contains_char authority '@')
          || contains_char url '#'
        then
          Error
            "Agent Plugins MCP URL must not contain user information or a \
             fragment"
        else if scheme = "http" && not (is_loopback_host host) then
          Error "non-loopback Agent Plugins MCP endpoints must use HTTPS"
        else Ok ()

(* Headers: case-insensitive duplicates rejected, names must be
   HTTP tokens, values must not contain control bytes other than
   tab; client-owned headers are then stripped
   case-insensitively, and an empty remainder omits http_headers. *)
let client_owned_http_headers =
  [
    "accept";
    "authorization";
    "connection";
    "content-encoding";
    "content-length";
    "content-type";
    "host";
    "last-event-id";
    "mcp-protocol-version";
    "mcp-session-id";
    "proxy-authorization";
    "te";
    "trailer";
    "transfer-encoding";
    "upgrade";
    "user-agent";
  ]

let is_valid_http_header_name name =
  let token_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || contains_char "!#$%&'*+-.^_`|~" c
  in
  name <> ""
  &&
  let rec go i =
    i = String.length name || (token_char name.[i] && go (i + 1))
  in
  go 0

let agent_plugin_headers_gate headers =
  let rec go seen = function
    | [] -> Ok ()
    | (name, value) :: rest ->
        if List.mem (lower name) seen then
          Error
            ("duplicate case-insensitive Agent Plugins HTTP header `" ^ name
           ^ "`")
        else if not (is_valid_http_header_name name) then
          Error ("invalid Agent Plugins HTTP header name `" ^ name ^ "`")
        else if
          let rec bad i =
            i < String.length value
            &&
            let code = Char.code value.[i] in
            ((code < 32 && value.[i] <> '\t') || code = 127 || bad (i + 1))
          in
          bad 0
        then
          Error
            ("invalid Agent Plugins HTTP header value for `" ^ name ^ "`")
        else go (lower name :: seen) rest
  in
  go [] headers

let agent_plugin_http_headers headers =
  let kept =
    List.filter
      (fun (name, _) -> not (List.mem (lower name) client_owned_http_headers))
      headers
  in
  if kept = [] then None else Some kept

(* ---------- apps_processor.rs (app/list) ---------- *)

let app_list_load_timeout_secs = 90
let apps_installed_duration_metric = "codex.apps.installed.duration_ms"

(* Gate: when apps are not enabled for the auth kind the list is
   an immediate empty response (no task spawned).  A thread id
   overrides the Apps feature from that thread's config, and
   forceRefetch reloads cached auth unless external auth is in
   use.  Otherwise the response is deferred to a spawned task
   (None payload now), cancelled on shutdown. *)
let apps_list_gate ~apps_enabled_for_auth =
  if apps_enabled_for_auth then `Spawn_task else `Empty_response

let apps_list_auth_reload ~force_refetch ~has_external_auth =
  force_refetch && not has_external_auth

let apps_list_empty_response = ([], None)

(* Cursor is a decimal start index; anything else is
   invalid_request "invalid cursor: {cursor}". *)
let apps_list_cursor = function
  | None -> Ok 0
  | Some cursor -> (
      match int_of_string_opt cursor with
      | Some idx when idx >= 0 -> Ok idx
      | _ -> Error (Invalid_request, "invalid cursor: " ^ cursor))

(* paginate_apps: start past the end is invalid_request; the
   effective limit defaults to the total and is at least 1;
   nextCursor is the end index while more remain. *)
let paginate_apps ~total ~start ~limit =
  if start > total then
    Error
      ( Invalid_request,
        "cursor " ^ string_of_int start ^ " exceeds total apps "
        ^ string_of_int total )
  else
    let effective_limit =
      max 1 (match limit with Some n -> n | None -> total)
    in
    let end_index = min total (start + effective_limit) in
    Ok
      ( start,
        end_index,
        if end_index < total then Some (string_of_int end_index) else None )

(* merge_loaded_apps passes whether the directory list loaded;
   interim updates notify only when some connector is accessible
   or both lists have loaded (no empty interim updates). *)
let should_send_app_list_updated ~any_accessible ~accessible_loaded
    ~all_loaded =
  any_accessible || (accessible_loaded && all_loaded)

(* Interim force-refetch updates substitute the cached directory
   list and hide the not-yet-loaded accessible list; the final
   merged list always uses the fresh loads.  A notification is
   sent when the merged list changed, or once at completion for
   a non-refetch first page even if unchanged. *)
let apps_list_interim_sources ~force_refetch ~accessible_loaded ~all_loaded
    ~has_cached_all =
  let showing_interim = force_refetch && not (accessible_loaded && all_loaded) in
  ( (if showing_interim && has_cached_all then `Cached_directory
     else `Directory),
    if showing_interim && not accessible_loaded then `Hidden else `Accessible )

let apps_list_notify_decision ~should_send ~changed ~force_refetch ~start
    ~accessible_loaded ~all_loaded ~already_sent =
  should_send
  && (changed
     || ((not force_refetch) && start = 0 && accessible_loaded && all_loaded
        && not already_sent))

(* Load failures and the 90s deadline are internal errors; a
   closed result channel is "failed to load app lists".  When
   codex-apps was not ready and the request was not itself a
   force-refetch, one background retry runs with forceRefetch
   set (its failure only warns). *)
let apps_list_load_error message = (Internal_error, message)

let apps_list_timeout_error =
  ( Internal_error,
    "timed out waiting for app lists after "
    ^ string_of_int app_list_load_timeout_secs ^ " seconds" )

let apps_list_channel_closed_error =
  (Internal_error, "failed to load app lists")

let apps_list_retry_decision ~codex_apps_ready ~force_refetch =
  (not codex_apps_ready) && not force_refetch

let apps_list_retry_warning err =
  "failed to refresh app list after codex-apps readiness retry: " ^ err

(* load_thread: unparsable id and missing thread are both
   invalid_request, with distinct wordings. *)
let apps_load_thread_error = function
  | `Invalid_id err -> (Invalid_request, "invalid thread id: " ^ err)
  | `Not_found thread_id ->
      (Invalid_request, "thread not found: " ^ thread_id)

let apps_runtime_auth_error err = (Internal_error, err)

let apps_runtime_not_initialized_error =
  (Internal_error, "runtime authentication is not initialized")

(* ---------- apps_processor/read.rs (app/read) ---------- *)

let app_read_max_ids = 100
let apps_read_duration_metric = "codex.apps.read.duration_ms"

(* At most 100 ids (checked before dedupe) as invalid_params;
   duplicates are removed preserving first-request order. *)
let apps_read_ids_gate app_ids =
  if List.length app_ids > app_read_max_ids then
    Error
      ( Invalid_params,
        "app/read accepts at most " ^ string_of_int app_read_max_ids
        ^ " appIds" )
  else Ok (dedupe_preserve app_ids)

(* Disabled apps: every requested (deduped) id is missing.
   Enabled but unauthenticated: internal "app/read requires
   ChatGPT auth".  Metadata failures wrap as internal. *)
let apps_read_disabled_response app_ids = ([], app_ids)

let apps_read_auth_error =
  (Internal_error, "app/read requires ChatGPT auth")

let apps_read_metadata_error err =
  (Internal_error, "failed to read app metadata: " ^ err)

(* ---------- apps_processor/installed.rs (app/installed) ------ *)

let connector_runtime_refresh_timeout_secs = 30
let apps_installed_submit_id = "app-installed"

let apps_installed_metrics =
  [
    "codex.apps.installed.response_bytes";
    "codex.apps.installed.connector_count";
    "codex.apps.installed.tool_count";
    "codex.apps.snapshot.age_ms";
  ]

(* Refresh disposition: not_requested / not_started (force
   requested) -> success / error / skipped_apps_disabled.  A
   failed refresh retains the previous snapshot for metrics but
   still errors; force-refresh while apps are disabled serves
   the previous snapshot (or empty). *)
let apps_installed_disposition ~force_refresh ~runtime_enabled ~outcome =
  match (force_refresh, runtime_enabled, outcome) with
  | false, _, _ -> "not_requested"
  | true, false, _ -> "skipped_apps_disabled"
  | true, true, `Success -> "success"
  | true, true, `Error -> "error"
  | true, true, `Pending -> "not_started"

let apps_installed_refresh_error err =
  ( Internal_error,
    "failed to refresh installed connector runtime state: " ^ err )

let apps_installed_no_snapshot_error =
  "hosted connector refresh completed without publishing a snapshot"

let apps_installed_refresh_failed_error server_name =
  "failed to refresh tools for MCP server '" ^ server_name ^ "'"

let apps_installed_server_disabled_error server_name =
  "host-owned MCP server '" ^ server_name ^ "' is not enabled"

(* Startup timeout: the server's configured timeout wins, else
   30s.  Only the host-owned codex-apps server is retained for
   the threadless refresh, with eager-without-apps-reconnect
   startup so a background reconnect cannot publish over a
   failed refresh. *)
let apps_installed_startup_timeout configured =
  match configured with
  | Some secs -> secs
  | None -> connector_runtime_refresh_timeout_secs

let apps_installed_startup_policy = "EagerWithoutAppsReconnect"

(* InstalledApp enabled/callable are ANDed with runtime_enabled;
   a thread snapshot's model-visible set further ANDs each
   tool's model visibility. *)
let installed_app_flags ~runtime_enabled ~enabled ~callable =
  (runtime_enabled && enabled, runtime_enabled && callable)

let connector_tool_model_visible ~tool_visible ~snapshot_names ~tool_name =
  tool_visible
  &&
  match snapshot_names with
  | None -> true
  | Some names -> List.mem tool_name names

(* ---------- plugins.rs guard tables (verdict support) -------- *)

(* plugin/read and plugin/install require exactly one source. *)
let plugin_exactly_one_source ~marketplace_path ~remote_marketplace_name
    ~method_name =
  match (marketplace_path, remote_marketplace_name) with
  | Some _, None -> Ok `Local
  | None, Some _ -> Ok `Remote
  | Some _, Some _ | None, None ->
      Error
        ( Invalid_request,
          method_name
          ^ " requires exactly one of marketplacePath or \
             remoteMarketplaceName" )

(* plugin/list rejects relative cwds. *)
let plugin_list_cwds_gate cwds =
  if List.for_all is_absolute_path cwds then Ok ()
  else Error (Invalid_request, "plugin/list cwds must be absolute paths")

(* Share guards, in order: plugins feature off ->
   "plugin sharing is not enabled" (config load); sharing
   feature off -> "plugin sharing is disabled"; malformed remote
   id -> "invalid remote plugin id".  Delete skips the sharing
   feature check. *)
let plugin_share_config_gate ~plugins_feature =
  if plugins_feature then Ok ()
  else Error (Invalid_request, "plugin sharing is not enabled")

let plugin_share_feature_gate ~sharing_feature =
  if sharing_feature then Ok ()
  else Error (Invalid_request, "plugin sharing is disabled")

let remote_plugin_id_gate ~is_valid id =
  if id <> "" && is_valid id then Ok ()
  else Error (Invalid_request, "invalid remote plugin id")

(* Share save: discoverability/shareTargets with an existing
   remote id, and LISTED discoverability on save, are rejected;
   workspace principals are never accepted from clients. *)
let plugin_share_save_gate ~remote_plugin_id ~discoverability ~share_targets =
  if
    remote_plugin_id <> None
    && (discoverability <> None || share_targets <> None)
  then
    Error
      ( Invalid_request,
        "discoverability and shareTargets are only supported when creating \
         a plugin share; use plugin/share/updateTargets to update share \
         settings" )
  else if discoverability = Some "LISTED" then
    Error
      ( Invalid_request,
        "discoverability LISTED is not supported for plugin/share/save; use \
         UNLISTED or PRIVATE" )
  else Ok ()

let plugin_share_targets_gate principal_types =
  if List.mem "workspace" principal_types then
    Error
      ( Invalid_request,
        "shareTargets cannot include workspace principals; use \
         discoverability UNLISTED for workspace link access" )
  else Ok ()

(* Skill read: plugins feature gate names the marketplace, then
   remote id validation, then the empty skill name check. *)
let plugin_skill_read_gate ~plugins_feature ~remote_marketplace_name
    ~skill_name =
  if not plugins_feature then
    Error
      ( Invalid_request,
        "remote plugin skill read is not enabled for marketplace "
        ^ remote_marketplace_name )
  else if skill_name = "" then
    Error
      (Invalid_request, "invalid remote plugin skill name: cannot be empty")
  else Ok ()

(* Uninstall routing: a valid remote id goes remote, a parsable
   local plugin id (name@marketplace) goes local, anything else
   is "invalid remote plugin id". *)
let plugin_uninstall_route ~parses_as_plugin_id ~valid_remote_id =
  if valid_remote_id then Ok `Remote
  else if parses_as_plugin_id then Ok `Local
  else Error (Invalid_request, "invalid remote plugin id")

(* Install/uninstall error classification: invalid-request
   errors pass through; config/remote/join/store failures are
   internal with per-operation wordings. *)
let plugin_install_error = function
  | `Invalid_request message -> (Invalid_request, message)
  | `Config err ->
      (Internal_error, "failed to persist installed plugin config: " ^ err)
  | `Remote err -> (Internal_error, "failed to enable remote plugin: " ^ err)
  | `Join err | `Store err ->
      (Internal_error, "failed to install plugin: " ^ err)

let plugin_uninstall_error = function
  | `Invalid_request message -> (Invalid_request, message)
  | `Config err ->
      (Internal_error, "failed to clear plugin config: " ^ err)
  | `Remote err ->
      (Internal_error, "failed to uninstall remote plugin: " ^ err)
  | `Join err | `Store err ->
      (Internal_error, "failed to uninstall plugin: " ^ err)

(* Marketplace errors: not-found / invalid-file / plugin-not-
   found / not-available / disabled / invalid-plugin are
   invalid_request; IO is internal "failed to {action}: {err}". *)
let marketplace_error_kind = function
  | "MarketplaceNotFound" | "InvalidMarketplaceFile" | "PluginNotFound"
  | "PluginNotAvailable" | "PluginsDisabled" | "InvalidPlugin" ->
      Invalid_request
  | _ -> Internal_error

let marketplace_io_error ~action err =
  (Internal_error, "failed to " ^ action ^ ": " ^ err)

(* Remote catalog/bundle/operation errors: unknown marketplace
   and invalid-request kinds are invalid_request, cache removal
   and bundle install failures are internal. *)
let remote_catalog_error_kind = function
  | "UnknownMarketplace" | "InvalidRequest" -> Invalid_request
  | _ -> Internal_error

let remote_bundle_install_error message =
  (Internal_error, "install remote plugin bundle: " ^ message)

(* Installed-plugin name set / curated conflict filter inputs:
   only installed summaries contribute names. *)
let installed_plugin_names summaries =
  List.filter_map
    (fun (name, installed) -> if installed then Some name else None)
    summaries
