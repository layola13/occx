(* Completeness deepening round 33 (appserver round 32 dispatch):
   executable semantic transcription of the decision core behind
   50 of the 58 blocked census entries in
   app-server/tests/suite/v2/{skills_list,hooks_list,plugin_read,
   model_list}.rs.  The remaining 8 entries assert live
   concurrency/watcher/transport sequencing (config reads alongside
   skills/list, the skills watcher notification, automatic
   marketplace upgrade behind a git gate, hooks/list warming a live
   plugin MCP startup, plugin upgrade / external hook update across
   live turns, remote installed-plugin refresh sequencing, and
   app-metadata batch failure sequencing) and stay blocked in the
   census registry.

   Upstream sources (openai/codex 52baeae):
   - app-server/src/request_processors/catalog_processor.rs
     (skills_list_response, hooks_list_response, list_models,
     skills_extra_roots_set_response, hooks_to_info)
   - app-server/src/request_processors/plugins.rs (plugin_read,
     plugin_read_response, share-context mapping)
   - app-server/src/model_catalog.rs + models-manager/src/manager.rs
     (api_key_model_discovery enablement, catalog source of truth)
   - core-plugins/src/remote/share.rs (share local-path mapping)
   - core/src/config (per-cwd feature/bundled-skills resolution)

   Host/live effects are injected: filesystem contents, remote
   plugin detail/installed payloads, app-metadata batches and model
   catalog payloads arrive as values, and each function below is the
   pure decision the live path makes over them (gating, ordering,
   cache invalidation, name/key derivation, error mapping).  Live
   discovery, watcher timing, HTTP and turn execution stay behind
   these decisions.  ococ overlap (JSON framing) is registered only;
   no ococ code is linked or copied. *)

let transcribed_modules =
  [
    "app-server/src/request_processors/catalog_processor.rs";
    "app-server/src/request_processors/plugins.rs";
    "app-server/src/model_catalog.rs";
    "models-manager/src/manager.rs";
    "core-plugins/src/remote/share.rs";
    "core/src/config/mod.rs";
  ]

(* ================= skills/list ================= *)

type skill_scope = System | User | Repo | Plugin_scope

type skill = {
  name : string;
  description : string;
  scope : skill_scope;
  path : string;
  enabled : bool;
  plugin_id : string option;
}

let make_skill ~name ~scope =
  {
    name;
    description = name ^ " description";
    scope;
    path = "/skills/" ^ name ^ "/SKILL.md";
    enabled = true;
    plugin_id = None;
  }

(* Per-cwd bundled-skills configuration: [skills.bundled] enabled
   and the config_tools feature are resolved from each cwd's own
   project config, not the process config.  System skills appear
   iff bundled is enabled for that cwd; the
   match-settings-to-the-task system skill additionally requires
   config_tools for that cwd. *)
type cwd_skill_config = {
  cwd : string;
  bundled_enabled : bool;
  config_tools : bool;
  plugins_feature : bool;
  plugin_enabled : bool;
}

let system_skills_for config system_skills =
  if not config.bundled_enabled then []
  else
    List.filter
      (fun skill ->
        skill.name <> "match-settings-to-the-task" || config.config_tools)
      system_skills

(* A process with bundled skills disabled lists no System skills
   but must not delete the shared on-disk system-skill cache other
   processes materialized; re-enabling (in this or another process)
   finds the same paths.  A runtime enable after a disabled start
   refreshes the cache: stale system skills not in the bundled set
   are removed, bundled ones materialize. *)
type system_cache = { mutable files : string list }

let list_with_bundled ~bundled_enabled cache bundled_paths =
  if bundled_enabled then (
    cache.files <- bundled_paths;
    bundled_paths)
  else []

let runtime_enable_refresh cache bundled_paths =
  let removed =
    List.filter (fun path -> not (List.mem path bundled_paths)) cache.files
  in
  cache.files <- bundled_paths;
  removed

(* Plugin skills in skills/list: a plugin contributes its skills
   (namespaced "<plugin>:<skill>") only when the plugins feature
   and the plugin itself are enabled in that cwd's effective
   config.  The home-level default does not leak into a cwd that
   overrides either switch. *)
let plugin_skill_visible config = config.plugins_feature && config.plugin_enabled

(* Requested cwd order is preserved verbatim in the response, on
   cold, warm and force-reload reads alike; each entry carries its
   own cwd's project skill plus the shared home skill. *)
let skills_list_entries configs ~home_skill ~project_skill_of
    ~plugin_skill =
  List.map
    (fun config ->
      let skills =
        [ home_skill; project_skill_of config.cwd ]
        @ if plugin_skill_visible config then [ plugin_skill ] else []
      in
      (config.cwd, skills))
    configs

(* Runtime remote_plugin toggle: with remote plugins enabled, a
   local curated plugin's skills are served from the remote
   installed set, so the locally cached copy disappears from
   skills/list; with it disabled the local cache serves, and an
   on-disk description edit is visible on both force-reload and
   ordinary reads. *)
let local_curated_skill ~remote_plugin_enabled ~cached_description =
  if remote_plugin_enabled then None
  else
    Some
      {
        (make_skill ~name:"google-calendar:meeting-prep" ~scope:Plugin_scope)
        with
        description = cached_description;
        plugin_id = Some "google-calendar@openai-curated";
      }

(* Environment disabled (CODEX_EXEC_SERVER_URL=none): cwd roots are
   skipped entirely, home skills still list, the entry keeps the
   requested cwd and no errors. *)
let skills_for_environment ~environment_enabled ~home_skills ~repo_skills =
  if environment_enabled then home_skills @ repo_skills else home_skills

(* Relative cwds are accepted and echoed verbatim; resolution for
   config loading happens against the process cwd, but the entry
   cwd is the requested string. *)
let entry_cwd requested = requested

(* Externally updated plugin versions: skills/list observes the
   shared plugin store's current version (including a rollback to
   an older version) without any invalidation callback, on the
   first read and the warm read alike.  The listed skill's path,
   description and file body all come from that version. *)
type plugin_version = { version : string; root : string }

let externally_updated_skill store_current =
  let path = store_current.root ^ "/skills/SKILL.md" in
  ( path,
    "version " ^ store_current.version,
    "---\nname: search\ndescription: version " ^ store_current.version
    ^ "\n---\n" )

(* force_reload refreshes cached plugin roots (a manifest skills
   path change takes effect) and the refreshed root then serves
   other cwds on ordinary reads too.  Without force_reload the
   previously cached root serves. *)
type plugin_root_cache = { mutable skills_dir : string; mutable skill : string }

let plugin_skill_after_read cache ~force_reload ~manifest_skills_dir
    ~manifest_skill =
  if force_reload then (
    cache.skills_dir <- manifest_skills_dir;
    cache.skill <- manifest_skill);
  cache.skill

(* The per-cwd skills cache survives session-default config writes
   (plan_mode_reasoning_effort, service_tier, personality,
   model/model_reasoning_effort): a skill added on disk after the
   cache was seeded stays invisible on ordinary reads until
   force_reload. *)
let session_default_write_invalidates_skills key_path =
  not
    (List.mem key_path
       [
         "plan_mode_reasoning_effort";
         "service_tier";
         "personality";
         "model";
         "model_reasoning_effort";
       ])

type skills_cache = { mutable seeded : string list option }

let skills_cached_read cache ~force_reload ~on_disk =
  match (cache.seeded, force_reload) with
  | Some seeded, false -> seeded
  | _ ->
      cache.seeded <- Some on_disk;
      on_disk

(* skills/extraRoots/set replaces the process runtime roots,
   emits skills/changed on every set (including clearing and
   pointing at a missing root, which simply contributes nothing),
   and is not persisted: a restarted process lists no runtime
   skill. *)
type extra_roots_state = { mutable roots : string list }

let extra_roots_set state roots =
  state.roots <- roots;
  [ "skills/changed" ]

let extra_root_skills state ~skills_of_root =
  List.concat_map skills_of_root state.roots

let extra_roots_after_restart () = { roots = [] }

(* ================= hooks/list ================= *)

type hook_handler = Command of string * bool | Mcp_tool of string * string

type hook_source = Hook_user | Hook_project | Hook_plugin

type trust_status = Untrusted | Trusted | Modified

type hook = {
  key : string;
  event_name : string;
  handler : hook_handler;
  matcher : string option;
  timeout_sec : int;
  status_message : string option;
  additional_context_limit : int option;
  source_path : string;
  source : hook_source;
  plugin_id : string option;
  display_order : int;
  enabled : bool;
  is_managed : bool;
  current_hash : string;
  trust_status : trust_status;
}

(* Hook keys: config hooks are "<source_path>:<event>:<group>:<idx>",
   plugin hooks are "<plugin_id>:hooks/hooks.json:<event>:<group>:
   <idx>".  Event names snake_case in keys. *)
let config_hook_key ~source_path ~event ~group ~index =
  Printf.sprintf "%s:%s:%d:%d" source_path event group index

let plugin_hook_key ~plugin_id ~event ~group ~index =
  Printf.sprintf "%s:hooks/hooks.json:%s:%d:%d" plugin_id event group index

(* Defaults when a declaration omits fields: async=false,
   enabled=true, is_managed=false, trust=Untrusted (no recorded
   trusted hash), display_order is the declaration index. *)
let discovered_hook ~key ~event_name ~handler ~source_path ~source =
  {
    key;
    event_name;
    handler;
    matcher = None;
    timeout_sec = 0;
    status_message = None;
    additional_context_limit = None;
    source_path;
    source;
    plugin_id = None;
    display_order = 0;
    enabled = true;
    is_managed = false;
    current_hash = "";
    trust_status = Untrusted;
  }

(* A plugin hooks.json that fails to parse contributes no hooks and
   exactly one warning naming the failure; other sources still
   list. *)
let plugin_hook_load ~parse_ok =
  if parse_ok then ([], [])
  else ([], [ "failed to parse plugin hooks config" ])

(* Per-cwd effective feature enablement: hooks=false at home and
   hooks=true in a trusted workspace lists the project hook only
   for that workspace's entry; the home entry is empty with no
   warnings or errors. *)
let hooks_for_cwd ~hooks_feature hooks = if hooks_feature then hooks else []

(* Linked worktrees resolve project hooks from the root repo: the
   worktree entry shows the root hook with the root key and root
   source_path (its own .codex config is not read), so trusting
   the root key trusts the worktree listing too. *)
let worktree_hook ~root_hook = root_hook

(* hooks.state upserts by key: enabled=false disables the listed
   hook in place (same key, still listed), enabled=true restores
   it; other state fields for the key are preserved. *)
type hook_state = {
  state_enabled : bool option;
  trusted_hash : string option;
  trusted_content_hash : string option;
}

let apply_hook_state hook state =
  {
    hook with
    enabled = Option.value state.state_enabled ~default:hook.enabled;
    trust_status =
      (match state.trusted_hash with
      | None -> hook.trust_status
      | Some hash -> if hash = hook.current_hash then Trusted else Modified);
  }

(* Trust lifecycle for a loaded session: an untrusted hook does not
   run; recording trusted_hash = current_hash makes it Trusted and
   it runs on the next turn of the same session; changing the
   declaration changes current_hash (same key), the status becomes
   Modified and it stops running again. *)
let hook_runs hook = hook.enabled && hook.trust_status = Trusted

(* Disabling via hooks.state likewise takes effect for the loaded
   session's next turn without a restart. *)
let hook_runs_after_state hook state = hook_runs (apply_hook_state hook state)

(* ================= plugin/read ================= *)

(* Remote detail -> summary mapping. *)
type remote_detail = {
  remote_id : string;
  name : string;
  scope : string;
  status : string option;
  share_url : string option;
  discoverability : string option;
  creator_account_user_id : string option;
  creator_name : string option;
  share_principals : (string * string * string * string) list option;
  version : string option;
  description : string option;
  keywords : string list;
  install_policy_source : string option;
  must_show_installation_interstitial : bool option;
  legacy_default_prompt : string option;
  default_prompts : string list;
  logo_url_dark : string option;
  app_manifest_keys : string list;
  mcp_server_keys : string list;
  scheduled_tasks :
    (string * string * string * [ `Weekdays of string
                                | `Hourly of int * string list option ])
    list;
}

(* Marketplace name normalization: the private shared marketplace
   alias resolves to the canonical workspace-shared-with-me name
   in the response (and in summary ids / hook keys). *)
let canonical_marketplace_name = function
  | "workspace-shared-with-me-private" -> "workspace-shared-with-me"
  | name -> name

let summary_id ~name ~marketplace_name = name ^ "@" ^ marketplace_name

(* default_prompt: a non-empty default_prompts list wins; otherwise
   the legacy singular default_prompt is wrapped as a one-element
   list; neither yields None.  The same rule accepts a legacy
   string defaultPrompt in a local manifest interface. *)
let default_prompt_of ~legacy ~prompts =
  match prompts with
  | _ :: _ -> Some prompts
  | [] -> Option.map (fun prompt -> [ prompt ]) legacy

(* MCP servers listed for an uninstalled remote plugin exclude
   servers backed by the app manifest (those surface as apps);
   the remaining declared servers list by key, even uninstalled. *)
let remote_mcp_servers detail =
  List.filter
    (fun key -> not (List.mem key detail.app_manifest_keys))
    detail.mcp_server_keys

(* Availability: status DISABLED_BY_ADMIN maps to disabledByAdmin;
   an admin-disabled installed plugin reports installed=true,
   enabled=false, share_context=None, but the detail share_url is
   still surfaced at plugin level. *)
let availability_of_status = function
  | Some "DISABLED_BY_ADMIN" -> "disabledByAdmin"
  | _ -> "available"

type share_context = {
  ctx_remote_plugin_id : string;
  ctx_remote_version : string option;
  ctx_discoverability : string option;
  ctx_share_url : string option;
  ctx_creator_account_user_id : string option;
  ctx_creator_name : string option;
  ctx_share_principals :
    (string * string * string * string) list option;
  ctx_can_publish_to_workspace : bool option;
}

(* Share context from a remote detail.  When share_principals is
   missing (null), only remote_plugin_id and remote_version
   survive: discoverability, share_url and creator fields are
   dropped even though the detail carries them. *)
let share_context_of_detail detail =
  match detail.share_principals with
  | None ->
      {
        ctx_remote_plugin_id = detail.remote_id;
        ctx_remote_version = detail.version;
        ctx_discoverability = None;
        ctx_share_url = None;
        ctx_creator_account_user_id = None;
        ctx_creator_name = None;
        ctx_share_principals = None;
        ctx_can_publish_to_workspace = None;
      }
  | Some principals ->
      {
        ctx_remote_plugin_id = detail.remote_id;
        ctx_remote_version = detail.version;
        ctx_discoverability =
          Option.map String.lowercase_ascii detail.discoverability;
        ctx_share_url = detail.share_url;
        ctx_creator_account_user_id = detail.creator_account_user_id;
        ctx_creator_name = detail.creator_name;
        ctx_share_principals = Some principals;
        ctx_can_publish_to_workspace = None;
      }

(* Shared local plugin: the summary keeps remote_plugin_id=None
   and the local manifest version; the share context is fetched
   from the mapped remote id.  Without remote auth the context
   falls back to the mapping alone (every remote field None) and
   local_version is None. *)
let local_share_fallback ~remote_plugin_id =
  {
    ctx_remote_plugin_id = remote_plugin_id;
    ctx_remote_version = None;
    ctx_discoverability = None;
    ctx_share_url = None;
    ctx_creator_account_user_id = None;
    ctx_creator_name = None;
    ctx_share_principals = None;
    ctx_can_publish_to_workspace = None;
  }

(* A malformed share local-path mapping is an internal error
   (-32603), not a missing-plugin invalid request. *)
let share_mapping_error =
  (-32603, "failed to load plugin share local path mapping")

(* Hooks of a shared remote plugin are listed only when the
   installed bundle is the same bundle (matching remote id); a
   different installed bundle, or none, lists no hooks.  The hook
   key uses the canonical marketplace name and the manifest hooks
   path. *)
let shared_remote_hooks ~detail_id ~installed_bundle_id ~hooks =
  match installed_bundle_id with
  | Some bundle_id when bundle_id = detail_id -> hooks
  | _ -> []

(* Remote skill read returns the skill_md_contents verbatim. *)
let plugin_skill_read_contents ~skill_md_contents = Some skill_md_contents

(* Agent-plugin bundles (plugin.json at the root) list only direct
   skills under skills/; nested skills/group/<skill> entries are
   excluded.  Names are namespaced "<plugin>:<skill>". *)
let agent_plugin_skills ~plugin_name entries =
  entries
  |> List.filter (fun (depth, _) -> depth = 1)
  |> List.map (fun (_, name) -> plugin_name ^ ":" ^ name)

(* Local bundle contents: the marketplace category overrides the
   manifest interface category; skills whose agents/openai.yaml
   product policy excludes CODEX are hidden; a skills.config
   disablement marks the skill enabled=false but keeps it listed;
   hooks list in event order pre_tool_use before session_start
   with declaration indices; apps get the canonical install URL
   https://chatgpt.com/apps/<id>/<id> when the manifest gives
   none. *)
let bundle_category ~marketplace_category ~manifest_category =
  match marketplace_category with
  | Some _ as category -> category
  | None -> manifest_category

let skill_product_visible products = List.mem "CODEX" products

let app_install_url app_id = "https://chatgpt.com/apps/" ^ app_id ^ "/" ^ app_id

let bundle_hook_summaries ~plugin_id declarations =
  let order = function "pre_tool_use" -> 0 | "session_start" -> 1 | _ -> 2 in
  declarations
  |> List.stable_sort (fun (a, _, _) (b, _, _) -> compare (order a) (order b))
  |> List.map (fun (event, group, index) ->
         ( Printf.sprintf "%s:hooks/hooks.json:%s:%d:%d" plugin_id event group
             index,
           event ))

(* App metadata batching: requests chunk at 100 app ids (101 ids
   take two requests) and the response apps are sorted by id. *)
let app_metadata_batch_size = 100

let app_metadata_chunks app_ids =
  let rec take n = function
    | [] -> ([], [])
    | x :: rest when n > 0 ->
        let taken, remaining = take (n - 1) rest in
        (x :: taken, remaining)
    | rest -> ([], rest)
  in
  let rec loop = function
    | [] -> []
    | ids ->
        let chunk, rest = take app_metadata_batch_size ids in
        chunk :: loop rest
  in
  loop app_ids

let sorted_app_ids app_ids = List.sort String.compare app_ids

(* API-key auth hides apps entirely (no connector metadata) while
   MCP servers from the bundle still list. *)
let plugin_apps_for_auth ~api_key_auth apps = if api_key_auth then [] else apps

(* Uninstalled git/git-subdir source: described, never cloned.
   Description names the source URL and path; installed=false and
   skills/apps/mcp_servers are empty; no staging directory is
   created. *)
let git_source_description ~url ~path =
  Printf.sprintf
    "This is a cross-repo plugin. Install it to view more detailed \
     information. The source of the plugin is %s, path `%s`."
    url path

let git_source_contents = ([], [], [])

(* Admin-disabled remote skill mapping: path=None (remote), and a
   disabled_skill_names entry marks it enabled=false. *)
let remote_skill_enabled ~disabled_skill_names name =
  not (List.mem name disabled_skill_names)

(* App template reason mapping: NOT_CONFIGURED_FOR_WORKSPACE maps
   to notConfiguredForWorkspace; a materialized template has no
   reason. *)
let app_template_reason = function
  | Some "NOT_CONFIGURED_FOR_WORKSPACE" -> Some "notConfiguredForWorkspace"
  | other -> other

(* ================= model/list ================= *)

(* api_key_model_discovery enablement: the user's config wins over
   the app's runtime enablement, which wins over the default (on);
   discovery additionally requires an explicit model_catalog_url
   opt-in.  Enabled serves the remote catalog; disabled with a
   catalog opt-in serves an empty list (bundled models are not
   advertised for that provider); without the opt-in the bundled
   catalog serves.  Only a startup user opt-out (or no catalog
   opt-in) suppresses fetches before the app sends enablement;
   runtime toggles after login take effect. *)
let discovery_enabled ~user_enablement ~app_enablement ~catalog_opt_in =
  let enabled =
    match user_enablement with
    | Some enabled -> enabled
    | None -> Option.value app_enablement ~default:true
  in
  enabled && catalog_opt_in

type catalog_source = Remote_catalog | Empty_catalog | Bundled_catalog

let catalog_source ~user_enablement ~app_enablement ~catalog_opt_in =
  if discovery_enabled ~user_enablement ~app_enablement ~catalog_opt_in then
    Remote_catalog
  else if catalog_opt_in then Empty_catalog
  else Bundled_catalog

let discovery_fetch_suppressed ~user_enablement ~catalog_opt_in =
  user_enablement = Some false || not catalog_opt_in

(* HTTPS gateway discovery: a plain OpenAI-style {data:[{id}]}
   list, or an error response, is not a Codex catalog, so the
   bundled picker is preserved; a ModelsResponse catalog replaces
   the picker with the gateway models. *)
type gateway_response =
  | Openai_style_list
  | Http_error of int
  | Codex_catalog of string list

let gateway_picker ~bundled_ids = function
  | Codex_catalog ids -> ids
  | Openai_style_list | Http_error _ -> bundled_ids

(* Remote catalog as source of truth: models sort by priority even
   when the payload array is reversed; the first picker-visible
   model is the default; upgrade retirement_at converts RFC3339
   to epoch seconds (null stays null); available_access_programs
   maps cyber tiers and daybreak availability to camelCase, with
   unknown or missing availability becoming "default" and a null
   programs object staying null; supported reasoning efforts keep
   payload order. *)
type remote_model = {
  slug : string;
  priority : int;
  visibility_list : bool;
  retirement_at_epoch : int option;
  access_programs : (string list * string) option;
  reasoning_efforts : string list;
  specialty : string option;
}

let sort_remote_models models =
  List.stable_sort (fun a b -> compare a.priority b.priority) models

let mark_picker_default models =
  let rec loop seen = function
    | [] -> []
    | model :: rest ->
        let is_default = (not seen) && model.visibility_list in
        (model, is_default) :: loop (seen || is_default) rest
  in
  loop false models

let daybreak_availability = function
  | "available" -> "available"
  | "unavailable_for_model" -> "unavailableForModel"
  | "enrollment_required" -> "enrollmentRequired"
  | _ -> "default"

let cyber_tier = function
  | "daybreak_blue" -> "daybreakBlue"
  | "daybreak_red" -> "daybreakRed"
  | other -> other

let access_programs_json = function
  | None -> None
  | Some (cyber, availability) ->
      Some (List.map cyber_tier cyber, daybreak_availability availability)

(* 2030-01-01T00:00:00Z in epoch seconds, as asserted on the wire. *)
let retirement_epoch_2030 = 1_893_456_000
