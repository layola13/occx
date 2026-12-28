(* Completeness deepening round 58 (appserver line, dispatch
   round 57): executable decision core for the environment,
   executor and plugin/marketplace census entries:
   environment_add.rs (connect timeout, connection lifecycle
   notifications), environment_info.rs (probe despite cached
   metadata, remote info, missing cwd), environment_status.rs
   (ready/pending/disconnected/unknown with auto env),
   environment_attach.rs (native child inherits environments
   attached during one tool call), selected_environment.rs
   (thread/start metadata, instruction source, model context,
   command-action paths), auto_env.rs (fixed delay, fixture cwd
   to model, explicit config rejection), executor_mcp.rs
   (browser MCP with executor-only bearer, cached MCP after
   capability downgrade, selected plugin MCPs only to that
   thread), executor_skills.rs + executor_skills_spawn_tests.rs
   (visible/explicit/restricted scenarios, spawn inheritance
   across history modes and disabled plugins), residency.rs
   (managed residency overrides provider headers on http and
   websocket), marketplace_add.rs / marketplace_remove.rs,
   plugin_install.rs (remote cloud+cache, MCP OAuth through
   configured proxy, bundled MCP followup), plugin_reconcile.rs,
   plugin_runtime_auth.rs, plugin_search.rs (local stitching,
   api-key local matches) and recommended_plugins.rs (first
   turn after external login waits) (openai/codex 52baeae).
   Pure decisions, gates, counts and wire shapes are
   transcribed; live executors, model turns, OAuth, bundle
   downloads and plugin services stay behind these decisions.
   Overlap registered only: ococ has no app-server environment
   registry, executor capability roots, plugin marketplace
   search/reconcile or recommended-plugin surface; no ococ code
   linked.  Production deviations fixed this round:
   environment/add returned {environmentId} instead of the
   empty EnvironmentAddResponse, environment/info answered a
   fabricated local shell for unknown ids instead of -32600
   "unknown environment id `...`", and environment/status
   always answered ready instead of unknown + the same wording
   for unconfigured ids. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/environment_add.rs", 289);
    ("app-server/tests/suite/v2/environment_attach.rs", 231);
    ("app-server/tests/suite/v2/environment_info.rs", 325);
    ("app-server/tests/suite/v2/environment_status.rs", 219);
    ("app-server/tests/suite/v2/selected_environment.rs", 323);
    ("app-server/tests/suite/v2/auto_env.rs", 171);
    ("app-server/tests/suite/v2/executor_mcp.rs", 1596);
    ("app-server/tests/suite/v2/executor_skills.rs", 777);
    ("app-server/tests/suite/v2/executor_skills_spawn_tests.rs", 258);
    ("app-server/tests/suite/v2/residency.rs", 190);
    ("app-server/tests/suite/v2/marketplace_add.rs", 57);
    ("app-server/tests/suite/v2/marketplace_remove.rs", 162);
    ("app-server/tests/suite/v2/plugin_install.rs", 3261);
    ("app-server/tests/suite/v2/plugin_reconcile.rs", 328);
    ("app-server/tests/suite/v2/plugin_runtime_auth.rs", 197);
    ("app-server/tests/suite/v2/plugin_search.rs", 814);
    ("app-server/tests/suite/v2/recommended_plugins.rs", 214);
  ]

(* ---------- environment_add / info / status ---------- *)

(* environment/add registers (or replaces) and answers the empty
   EnvironmentAddResponse immediately; the connection attempt
   runs behind it bounded by connectTimeoutMs, so a stalled
   handshake is closed once the timeout elapses. *)
let environment_add_response_fields = []

let connect_attempt_closed ~timeout_ms ~elapsed_ms =
  match timeout_ms with
  | None -> false
  | Some timeout -> elapsed_ms >= timeout

(* Deferred-executor lifecycle: initialize carries no
   resumeSessionId on the first attempt and the issued session
   id on resumes; a resume rejected with -32000 "session no
   longer exists" ends the sequence.  Each selected thread gets
   exactly one connected and one disconnected notification per
   transition, and starting another thread on an already
   connected environment does not replay connected. *)
let resume_session_id ~attempt ~session_id =
  if attempt = 0 then None else Some session_id

let resume_rejection_ends_sequence ~code ~message =
  code = -32000 && message = "session no longer exists"

type lifecycle_event = Connected | Disconnected

let lifecycle_method = function
  | Connected -> "thread/environment/connected"
  | Disconnected -> "thread/environment/disconnected"

let lifecycle_notifications ~selected_thread_ids ~environment_id =
  List.sort compare selected_thread_ids
  |> List.map (fun thread_id -> (thread_id, environment_id))

let connected_replayed_on_thread_start = false
let lifecycle_events_per_thread_per_transition = 1

(* environment/info always probes the executor, even when the
   initialize result already cached environmentInfo metadata:
   N info calls produce N executor environment/info requests.
   The websocket handshake carries x-request-id only when the
   caller supplied websocketRequestId.  Executor rejection is
   wrapped as internal error -32603; unknown ids are invalid
   request -32600 (see the production fix). *)
let info_probe_count ~info_calls ~metadata_cached =
  ignore metadata_cached;
  info_calls

let handshake_request_id_header = function
  | None -> []
  | Some id -> [ ("x-request-id", id) ]

let unknown_environment_error id =
  Printf.sprintf "unknown environment id `%s`" id

let info_executor_error ~environment_id ~code ~message =
  ( -32603,
    Printf.sprintf
      "failed to get info for environment `%s`: exec-server \
       rejected request (%d): %s"
      environment_id code message )

(* Info response: shell always, cwd only when the executor
   reported one (a missing cwd is accepted as None). *)
type environment_info = {
  shell_name : string;
  shell_path : string;
  info_cwd : string option;
}

let environment_info ~shell_name ~shell_path ~cwd =
  { shell_name; shell_path; info_cwd = cwd }

(* environment/status never errors and never starts or recovers
   an environment: ready (local/auto or answering executor) and
   pending carry no error, disconnected carries the observed
   failure, unknown carries the unknown-id wording. *)
type environment_status =
  | Status_ready
  | Status_pending
  | Status_disconnected of string
  | Status_unknown

let status_response ~environment_id = function
  | Status_ready -> ("ready", None)
  | Status_pending -> ("pending", None)
  | Status_disconnected error -> ("disconnected", Some error)
  | Status_unknown ->
      ("unknown", Some (unknown_environment_error environment_id))

let status_triggers_recovery = false

(* ---------- selected_environment / auto_env / attach ---------- *)

(* thread/start on a selected environment reports the host cwd
   (upstream TODO: native cwd not yet returned), the selected
   workspace roots and no active permission profile (upstream
   TODO: implicit built-in profile not yet reported). *)
let thread_start_metadata ~host_cwd ~selected_workspace_roots =
  (host_cwd, selected_workspace_roots, None)

(* AGENTS.md is read from the selected environment cwd, listed
   as the sole instruction source and rendered for the model
   with the environment-native path. *)
let instruction_source ~environment_cwd = environment_cwd ^ "/AGENTS.md"

let agents_instructions_block ~environment_cwd ~instructions =
  Printf.sprintf "# AGENTS.md instructions for %s\n\n<INSTRUCTIONS>\n%s\n</INSTRUCTIONS>"
    environment_cwd instructions

let environment_context_tags ~shell ~cwd =
  [ Printf.sprintf "<shell>%s</shell>" shell;
    Printf.sprintf "<cwd>%s</cwd>" cwd ]

(* Command actions preserve selected-environment paths: POSIX
   shells parse "cat main.rs" into a read action naming the
   environment path; powershell/cmd stay unknown actions with
   the wrapped command. *)
type command_action =
  | Read_action of string * string * string (* command, name, path *)
  | Unknown_action of string

let command_action ~shell_name ~shell_path ~environment_cwd =
  match shell_name with
  | "powershell" ->
      Unknown_action (shell_path ^ " -Command cat main.rs")
  | "cmd" -> Unknown_action (shell_path ^ " /c cat main.rs")
  | _ ->
      Read_action
        ("cat main.rs", "main.rs", environment_cwd ^ "/main.rs")

let command_action_methods = [ "item/started"; "item/completed" ]

(* Auto env: the builder interposes the requested fixed delay
   before thread/start completes, selects the remote fixture
   environment and exposes its cwd to the model.  The helper
   rejects caller-supplied environments, and an explicit
   environments.toml in codex home rejects auto-env outright. *)
let remote_environment_id = "remote"
let auto_env_thread_start_elapsed_ok ~requested_ms ~elapsed_ms =
  elapsed_ms >= requested_ms

let auto_env_helper_error ~environments_supplied =
  if environments_supplied then
    Some
      "send_thread_start_request_with_auto_env requires \
       params.environments to be omitted"
  else None

let auto_env_explicit_config_error ~environments_toml_path =
  Printf.sprintf "automatic environment cannot be used when %s exists"
    environments_toml_path

(* thread/environment/attach during one tool call: the native
   child gains B and C on top of its initial environment for
   the rest of the turn and for follow-up turns, while the
   parent keeps only its own selection.  Attach answers {}. *)
let attach_response_fields = []

let child_environments_after_attach ~initial ~attached =
  initial :: attached

let parent_environments_after_child_attach ~initial = [ initial ]

let environment_marker environment_id = "workspace-" ^ environment_id

(* ---------- residency ---------- *)

(* Managed residency (requirements enforce_residency) wins over
   both static and env provider headers of the same name on
   http and websocket transports alike, warns once via
   configWarning naming the provider, and leaves other provider
   headers untouched. *)
let residency_header_name = "x-openai-internal-codex-residency"

type model_transport = Http_transport | Websocket_transport

let residency_warning ~provider =
  Printf.sprintf
    "Ignoring `%s` in `model_providers.%s` because managed \
     residency is required."
    residency_header_name provider

let effective_residency_header ~managed ~provider_static ~provider_env =
  ignore (provider_static, provider_env);
  managed

let residency_applies_to = function
  | Http_transport | Websocket_transport -> true

(* ---------- executor_mcp ---------- *)

(* Browser MCP: only executor-config servers whose identity is
   allow-listed by requirements are discovered with tools; the
   bearer token resolves in the executor environment only
   (absent on the host), stdio executor servers are ignored and
   policy-unlisted servers are listed with no tools. *)
type executor_mcp_server = {
  server_name : string;
  transport : [ `Http | `Stdio ];
  policy_listed : bool;
}

let executor_mcp_discovery server =
  match server.transport with
  | `Stdio -> `Ignored
  | `Http ->
      if server.policy_listed then `Tools_exposed else `Listed_no_tools

let bearer_token_resolved_on_host = false
let browser_mcp_echo message = "ECHOING: " ^ message

(* Capability downgrade: a cached executor MCP connection must
   not read the host token after downgrade; it reconnects fresh,
   forwards only the env-var name in headers, and the model
   sees the executor-side credential resolution error without
   the host token anywhere in requests or output. *)
let downgrade_requires_fresh_connection = true
let host_token_reaches_executor = false
let host_token_reaches_model = false

let downgrade_model_error =
  "requires executor-side environment credential resolution"

let reconnect_barrier_output = "Process exited with code 0\ncredential-boundary-ready"

(* Selected executor plugin MCPs belong to that thread only:
   the selected thread owns the plugin servers (http, stdio,
   oauth, pre-registered oauth) plus host servers, an
   unselected thread sees none of the plugin servers, executor
   OAuth credentials authenticate executor requests and persist
   separately from host credentials, and a config refresh is
   picked up by follow-up tool calls. *)
let selected_plugin_server_owners =
  [
    ("executor-disabled-plugin", None);
    ("executor-http", Some "executor-demo@1");
    ("executor-mcp", Some "executor-demo@1");
    ("executor-oauth", Some "executor-demo@1");
    ("executor-pre-registered-oauth", Some "executor-demo@1");
    ("refresh-probe", None);
  ]

let plugin_servers_visible_to_unselected_thread = []

let oauth_credential_owner ~executor_owned =
  if executor_owned then "executor" else "host"

(* ---------- executor_skills (+ spawn) ---------- *)

(* Scenario table: implicit invocation follows
   allow_implicit_invocation; explicit-only and restricted
   scenarios hide the skill from skills.list (empty) but carry
   resource_access metadata in the injected fragment, while
   visible scenarios list it and omit resource_access.  The
   executor copy shadows a colliding local skill. *)
type skill_scenario =
  | Visible_with_budget_warning
  | Explicit_only
  | Restricted_permitted_reference
  | Restricted_denied_reference
  | Restricted_visible

let skill_allow_implicit = function
  | Visible_with_budget_warning | Restricted_visible -> true
  | Explicit_only | Restricted_permitted_reference
  | Restricted_denied_reference ->
      false

let skill_listed scenario = skill_allow_implicit scenario
let skill_fragment_has_resource_access scenario =
  not (skill_allow_implicit scenario)

let skill_reference_size = function
  | Visible_with_budget_warning -> 600 * 1024
  | Restricted_permitted_reference | Restricted_denied_reference -> 1024
  | Explicit_only | Restricted_visible -> 40 * 1024

let skill_name = "demo-plugin:deploy"
let executor_skill_shadows_local = true
let skills_budget_warning_prefix = "Exceeded skills context budget."
let budget_warning_next_cursor = true
let restricted_visible_next_cursor = false
let denied_skill_listed = false

(* Reference reads paginate under the tool-output budget
   (250 tokens -> 1200 bytes); continuation pages reassemble
   the snapshot taken at first read even if the file changes,
   a fresh read sees the new contents, and replaying an evicted
   cursor is stale.  A restricted reference outside the
   permitted roots fails without leaking its marker until a
   turn-scoped permission grant approves it, and fails again
   after that grant expires. *)
let reference_page_budget_bytes ~tool_output_token_limit =
  tool_output_token_limit * 1200 / 250

let stale_cursor_error =
  "skills.read cursor is stale; restart from the first page"

let denied_reference_error = "failed to read skill resource"

let reference_readable ~permitted ~grant_active =
  permitted || grant_active

let skill_invocation_analytics =
  [ ("explicit", "demo-plugin@1", "user");
    ("implicit", "demo-plugin@1", "user") ]

(* Spawn inheritance: capability roots and the parent's plugin
   choices apply to the child regardless of forked history
   (none/all); a disabled plugin empties both catalogs, blocks
   the read and registers no plugin MCP server, while enabled
   parent and child catalogs are identical. *)
type fork_history = Fork_none | Fork_all

let spawned_catalog ~disabled ~fork =
  ignore fork;
  if disabled then [] else [ "spawn-plugin:deploy" ]

let spawned_read_ok ~disabled ~fork =
  ignore fork;
  not disabled

let spawned_plugin_mcp_registered ~disabled = not disabled
let parent_child_catalogs_equal = true

(* ---------- marketplace_add / remove ---------- *)

(* Local directory source: the marketplace name comes from its
   manifest, the installed root is the canonicalized source
   itself (contents served in place) and already_added is
   false on first add. *)
let marketplace_add_local ~manifest_name ~canonical_source =
  (manifest_name, canonical_source, false)

(* Remove deletes the user config entry (when present) and the
   installed snapshot root, returns the removed root, and
   never touches project config: a marketplace only in startup
   project config still removes its snapshot and leaves the
   project file byte-identical.  Unknown names reject -32600. *)
let marketplace_remove_outcome ~user_entry ~snapshot ~project_entry =
  ignore project_entry;
  (user_entry, snapshot)

let marketplace_remove_unknown_error name =
  (-32600, Printf.sprintf "marketplace `%s` is not configured or installed" name)

let marketplace_remove_touches_project_config = false

(* ---------- plugin_install ---------- *)

(* Remote install writes the bundle to the cache under the
   plugin name (never the remote id), stamps the release
   version into the manifest, replaces the bundled app
   manifest with the remote one, then posts an empty-body
   install to the cloud exactly once; the bundle is fetched
   exactly once. *)
let plugin_cache_path ~plugin_name ~version =
  Printf.sprintf "plugins/cache/openai-curated-remote/%s/%s" plugin_name
    version

let installed_manifest_version ~bundle_version ~release_version =
  ignore bundle_version;
  release_version

let app_manifest_source = "remote"
let cloud_install_body = ""
let cloud_install_posts = 1
let bundle_fetches = 1
let plugin_install_auth_policy = "onUse"

(* MCP OAuth on install goes through the configured HTTP proxy
   for resource metadata, authorization-server discovery and
   client registration; the registered redirect URI uses the
   plugin's own callback port/path (not the global callback
   port) with its stable suffix. *)
let oauth_redirect_uri ~plugin_callback_port =
  Printf.sprintf "http://127.0.0.1:%d/plugin/callback/Jb0pRxZ4-luq"
    plugin_callback_port

let oauth_discovery_via_proxy =
  [ "/mcp"; "/oauth-resource"; "/.well-known/oauth-authorization-server";
    "/oauth/register" ]

(* Bundled MCP servers become available to follow-up requests
   in the same thread without a config entry; status lists
   exactly the bundled server under its plugin id, and OAuth
   login against the stdio server rejects -32600. *)
let bundled_mcp_config_entry_written = false
let bundled_mcp_status ~plugin_name ~marketplace ~server =
  (server, Some (plugin_name ^ "@" ^ marketplace))

let stdio_oauth_login_error =
  (-32600, "OAuth login is only supported for streamable HTTP servers.")

(* ---------- plugin_reconcile ---------- *)

(* Reconcile reports the union of old and new capabilities for
   changed plugins, downloads only on first sync or version
   change (enablement toggles report cached capabilities),
   reports nothing when unchanged, reports the last
   capabilities on uninstall, and lists bundle-less plugins in
   both failure lists.  With plugins disabled in the latest
   config it answers the empty response without contacting the
   plugin service.  Hooks run on the host only for workspace
   scope, enabled, hook-bearing bundles. *)
type plugin_capabilities = {
  has_mcps : bool;
  has_apps : bool;
  has_hooks : bool;
  has_skills : bool;
}

let capabilities_union a b =
  {
    has_mcps = a.has_mcps || b.has_mcps;
    has_apps = a.has_apps || b.has_apps;
    has_hooks = a.has_hooks || b.has_hooks;
    has_skills = a.has_skills || b.has_skills;
  }

type reconcile_step =
  | First_sync
  | Unchanged
  | Enablement_toggle
  | Version_change
  | Uninstall

let reconcile_downloads = function
  | First_sync | Version_change -> 1
  | Unchanged | Enablement_toggle | Uninstall -> 0

let reconcile_reports_change = function
  | Unchanged -> false
  | First_sync | Enablement_toggle | Version_change | Uninstall -> true

let reconcile_scope_marketplace = function
  | "WORKSPACE" -> "workspace-directory"
  | _ -> "openai-curated-remote"

let reconcile_hook_runs ~scope ~enabled ~capabilities =
  if scope = "WORKSPACE" && enabled && capabilities.has_hooks then 1 else 0

let reconcile_active_plugin_ids ~enabled ~remote_plugin_id =
  if enabled then [ remote_plugin_id ] else []

let reconcile_missing_bundle_failures id = ([ id ], [ id ])
let reconcile_plugins_disabled_contacts_service = false
let reconcile_reason = "tooling_changed"

(* ---------- plugin_runtime_auth ---------- *)

(* Direct install/uninstall after a config reload that enables
   runtime auth initializes the runtime first (one register),
   then makes exactly two authenticated plugin requests
   (detail + mutation) whose proof claims the runtime instance.
   Dual-header keeps the bearer and adds the assertion header;
   assertion-only sends the assertion as the authorization and
   no assertion header. *)
type runtime_auth_mode = Dual_header | Assertion_only

let runtime_proof_shape = function
  | Dual_header -> ("Bearer", Some "x-openai-agent-assertion")
  | Assertion_only -> ("AgentAssertion", None)

let runtime_register_calls = 1
let runtime_plugin_requests = 2
let runtime_claim_instance = "runtime-a"

let direct_mutation_cache_after ~operation =
  match operation with
  | "install" -> Some "plugins/cache/openai-curated-remote/linear/1.2.3/.codex-plugin/plugin.json"
  | _ -> None

(* ---------- plugin_search ---------- *)

(* Local matching is token based: a term with no alphanumeric
   tokens matches nothing; otherwise name/keyword/description
   substring tiers rank exact name, name prefix, name
   substring, keyword, then description. *)
let search_tokens term =
  let lower = String.lowercase_ascii term in
  let buf = Buffer.create 8 in
  let tokens = ref [] in
  let flush () =
    if Buffer.length buf > 0 then begin
      tokens := Buffer.contents buf :: !tokens;
      Buffer.clear buf
    end
  in
  String.iter
    (fun c ->
      if (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || Char.code c >= 128
      then Buffer.add_char buf c
      else flush ())
    lower;
  flush ();
  List.rev !tokens

let contains_substring haystack needle =
  let h = String.lowercase_ascii haystack in
  let n = String.lowercase_ascii needle in
  let hl = String.length h and nl = String.length n in
  let rec go i =
    i + nl <= hl && (String.sub h i nl = n || go (i + 1))
  in
  nl > 0 && go 0

type local_plugin = {
  plugin_name : string;
  keywords : string list;
  description : string;
  source : [ `Curated | `Bundled_alpha | `Personal ];
}

let match_tier ~term plugin =
  let name = String.lowercase_ascii plugin.plugin_name in
  let t = String.lowercase_ascii term in
  if search_tokens term = [] then None
  else if name = t then Some 0
  else if String.length name >= String.length t
          && String.sub name 0 (String.length t) = t
  then Some 1
  else if contains_substring name t then Some 2
  else if
    List.exists
      (fun keyword ->
        contains_substring keyword t
        || List.for_all (contains_substring keyword) (search_tokens term))
      plugin.keywords
  then Some 3
  else if contains_substring plugin.description t then Some 4
  else None

let rank_local ~term plugins =
  plugins
  |> List.mapi (fun index plugin -> (index, plugin, match_tier ~term plugin))
  |> List.filter_map (fun (index, plugin, tier) ->
         Option.map (fun tier -> (tier, index, plugin)) tier)
  |> List.sort (fun (t1, i1, _) (t2, i2, _) -> compare (t1, i1) (t2, i2))
  |> List.map (fun (_, _, plugin) -> plugin)

(* Api-key auth never contacts the remote search service:
   global/default scope searches curated + bundled-alpha,
   personal searches the personal marketplace, workspace finds
   no local matches; next_cursor is always None. *)
type search_scope = Scope_global | Scope_personal | Scope_workspace | Scope_default

let api_key_search ~scope ~term plugins =
  let sources =
    match scope with
    | Scope_global | Scope_default -> [ `Curated; `Bundled_alpha ]
    | Scope_personal -> [ `Personal ]
    | Scope_workspace -> []
  in
  rank_local ~term
    (List.filter (fun p -> List.mem p.source sources) plugins)
  |> List.map (fun p -> p.plugin_name)

let api_key_remote_requests = 0

(* ChatGPT auth stitches local results into the first remote
   page only, ranked together by tier, with the local
   contribution capped at 100; later pages are remote-only and
   the remote next-page token passes through. *)
let local_stitch_cap = 100

let stitch_first_page ~term ~local ~remote_names =
  let ranked_local =
    rank_local ~term local
    |> List.filteri (fun index _ -> index < local_stitch_cap)
    |> List.map (fun p ->
           ( Option.value (match_tier ~term p) ~default:4,
             p.plugin_name ))
  in
  let ranked_remote =
    List.map
      (fun name ->
        let probe =
          { plugin_name = name; keywords = []; description = "";
            source = `Personal }
        in
        (Option.value (match_tier ~term probe) ~default:4, name))
      remote_names
  in
  List.stable_sort
    (fun (t1, _) (t2, _) -> compare t1 t2)
    (ranked_remote @ ranked_local)
  |> List.map snd

let later_pages_include_local = false

(* ---------- recommended_plugins ---------- *)

(* The first turn after an external login waits for the
   recommended-plugin refresh (either feature flag) and
   injects exactly one recommended_plugins block; the
   request_plugin_install tool appears only under tool_suggest
   and list_available_plugins_to_install never appears. *)
type recommendation_feature = Tool_suggest | Recommended_plugins_feature

let recommended_block ~display_name ~name =
  Printf.sprintf
    "<recommended_plugins>\nHere is a list of plugins that are \
     available but not installed.\n\n- %s (%s@openai-curated-remote)\n</recommended_plugins>"
    display_name name

let first_turn_waits_for_recommendations = function
  | Tool_suggest | Recommended_plugins_feature -> true

let request_plugin_install_tool = function
  | Tool_suggest -> true
  | Recommended_plugins_feature -> false

let list_available_plugins_tool = false
let recommendation_scope_query = "GLOBAL"
