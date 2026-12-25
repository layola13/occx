(* Completeness deepening round 49 (appserver line, dispatch
   round 48): executable decision core for the plugin/app catalog
   census entries: plugin_list.rs (startup bundle download
   without discovery, remote bundle sync upgrade/remove, hook
   trust on install/sync/startup, modified hooks during pending
   verification, force-refetch waiting on a same-path local
   upgrade), plugin_share.rs (feature gates, remote-id and
   access-policy validation order, save/list/checkout/
   updateTargets/delete decisions), marketplace_upgrade.rs
   (all/named git marketplace selection, first-list new-version
   installs, automatic-upgrade git isolation vs explicit-install
   configuration preservation, installed-revision reuse),
   app_list.rs / app_read.rs / app_installed.rs (directory and
   accessible list loading order, force-refetch cache patching
   and failure retention, plugin-app and app-only-tool
   inclusion, metadata-only refetch, effective thread config,
   account/network policy preservation, installed snapshot
   refresh scope) and plugin_uninstall.rs (plugin-id
   classification, detail-fetch failure before POST, cache and
   config removal, analytics, detail-scope cache namespace,
   cloud write) (openai/codex 52baeae).  Pure decisions, gates,
   counts and wire shapes are transcribed; live remote catalog,
   bundle install, OAuth, git clone/upgrade, connector
   directory/cache and filesystem mutation stay behind these
   decisions.  Overlap registered only: ococ has plugin loading
   for opencode but no app-server plugin/share, marketplace/
   upgrade or app/list|read|installed dispatch; no ococ code
   linked.  Production deviations fixed this round:
   plugin/uninstall accepted any pluginId and silently
   succeeded; it now rejects ids that are neither a parseable
   <plugin>@<marketplace> key nor a valid remote plugin id with
   -32600 "invalid remote plugin id".  plugin/share/* validated
   access policy before the feature gates and always reported
   sharing disabled/not enabled although both features default
   on; validation now follows upstream order (gates, remote id,
   access-policy conflict, LISTED, workspace targets) and a
   fully valid request reaches the remote-service auth error. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/plugin_list.rs", 5423);
    ("app-server/tests/suite/v2/plugin_share.rs", 1406);
    ("app-server/tests/suite/v2/marketplace_upgrade.rs", 703);
    ("app-server/tests/suite/v2/app_list.rs", 1794);
    ("app-server/tests/suite/v2/app_read.rs", 941);
    ("app-server/tests/suite/v2/app_installed.rs", 644);
    ("app-server/tests/suite/v2/plugin_uninstall.rs", 541);
  ]

(* ---------- plugin id classification (shared) ---------- *)

(* is_valid_remote_plugin_id: non-empty, ASCII alphanumerics
   plus '-', '_' and '~' only. *)
let valid_remote_plugin_id id =
  id <> ""
  && String.for_all
       (fun ch ->
         (ch >= 'a' && ch <= 'z')
         || (ch >= 'A' && ch <= 'Z')
         || (ch >= '0' && ch <= '9')
         || ch = '-' || ch = '_' || ch = '~')
       id

(* PluginId::parse: <plugin>@<marketplace> split at the last
   '@'; plugin segment allows dots separating non-empty parts
   (never "." / ".." / leading / trailing / doubled dots),
   marketplace segment is alphanumerics plus '-' and '_'. *)
let valid_segment ~allow_dots segment =
  segment <> ""
  && (not allow_dots
     || (segment <> "." && segment <> ".."
        && segment.[0] <> '.'
        && segment.[String.length segment - 1] <> '.'
        && (let rec no_double i =
              i + 1 >= String.length segment
              || (not (segment.[i] = '.' && segment.[i + 1] = '.'))
                 && no_double (i + 1)
            in
            no_double 0)))
  && String.for_all
       (fun ch ->
         (ch >= 'a' && ch <= 'z')
         || (ch >= 'A' && ch <= 'Z')
         || (ch >= '0' && ch <= '9')
         || ch = '-' || ch = '_' || (allow_dots && ch = '.'))
       segment

let parse_plugin_id key =
  match String.rindex_opt key '@' with
  | None -> None
  | Some at ->
      let plugin = String.sub key 0 at in
      let marketplace =
        String.sub key (at + 1) (String.length key - at - 1)
      in
      if
        valid_segment ~allow_dots:true plugin
        && valid_segment ~allow_dots:false marketplace
      then Some (plugin, marketplace)
      else None

type uninstall_route = Reject_invalid_remote_id | Remote | Local

(* plugin_uninstall_response: an id that is neither parseable
   nor a valid remote id is rejected before anything else; a
   valid remote id (which by construction contains no '@')
   routes remote, a parseable key routes local. *)
let uninstall_route plugin_id =
  if parse_plugin_id plugin_id = None && not (valid_remote_plugin_id plugin_id)
  then Reject_invalid_remote_id
  else if valid_remote_plugin_id plugin_id then Remote
  else Local

let invalid_remote_plugin_id_error = (-32600, "invalid remote plugin id")

(* ---------- plugin/list: bundle sync and hook trust ---------- *)

(* Startup downloads installed remote bundles without
   discovery: the bundle lands on disk (manifest and skills),
   no config entry is written for it, and plugin/list still
   reports the openai-curated-remote marketplace entry. *)
let startup_bundle_marketplace = "openai-curated-remote"
let startup_bundle_writes_config_entry = false
let startup_bundle_skill_path = "skills/plan-work/SKILL.md"
let startup_bundle_manifest_matches_remote = true

type bundle_sync_action = Upgrade_bundle | Remove_bundle | Keep_bundle

(* plugin/list sync upgrades a remote installed bundle whose
   remote version moved and removes one that is no longer
   installed remotely; an unchanged bundle is kept. *)
let bundle_sync_action ~installed_version ~remote_version ~still_installed =
  if not still_installed then Remove_bundle
  else if installed_version <> remote_version then Upgrade_bundle
  else Keep_bundle

let sync_removes_config_entry = true

(* Force refetch waits for a same-path local plugin upgrade:
   the response shows the upgraded plugin installed and enabled
   at the new local version, and the installed manifest on disk
   carries that version. *)
let force_refetch_upgraded_version = "1.1.0"
let force_refetch_plugin_installed = true
let force_refetch_plugin_enabled = true
let force_refetch_marketplace = "sample-marketplace"
let force_refetch_plugin = "sample-plugin"

type hook_trust_outcome =
  | Trusted_with_hashes
  | Stays_untrusted
  | Modified_pending

(* Installing a new workspace-listed plugin trusts its hooks:
   declaration and content hashes are written to hook state; a
   hook the user disabled stays disabled.  If the trust write
   fails the hook stays untrusted (no trusted_hash in config)
   while the plugin itself still lists installed, enabled per
   config. *)
let hook_trust_on_install ~write_succeeds =
  if write_succeeds then Trusted_with_hashes else Stays_untrusted

let disabled_hook_stays_disabled = true
let trust_write_failure_writes_trusted_hash = false
let trust_failure_marketplace = "workspace-directory"
let trust_failure_plugin = "workspace-linear"
let trust_failure_plugin_installed = true
let trust_failure_plugin_enabled = false

(* Sync trusts pending hooks even when no plugin changed (all
   three cases): changedPlugins stays empty, no skills/changed
   notification fires, and the pending marker is consumed.
   Startup likewise verifies pending executor hooks. *)
let pending_hook_sync_cases = [ "case1"; "case2"; "case3" ]
let pending_hook_sync_changed_plugins = []
let pending_hook_sync_notifies_skills_changed = false
let pending_hook_marker_consumed = true
let startup_verifies_pending_executor_hooks = true

(* During pending verification a thread still lists the
   modified hook exactly once with trustStatus modified. *)
let pending_verification_hook_count = 1
let pending_verification_trust_status = "modified"

(* ---------- plugin/share ---------- *)

(* load_plugin_share_config_and_auth gates on Feature::Plugins
   ("plugin sharing is not enabled"); save/updateTargets/
   checkout additionally gate on Feature::PluginSharing
   ("plugin sharing is disabled"); list and delete do not.
   Both features default on. *)
let plugins_feature_default = true
let plugin_sharing_feature_default = true
let share_plugins_gate_error = (-32600, "plugin sharing is not enabled")
let share_sharing_gate_error = (-32600, "plugin sharing is disabled")

let share_method_gates_on_sharing = function
  | "plugin/share/save" | "plugin/share/updateTargets"
  | "plugin/share/checkout" ->
      true
  | _ -> false

type share_save_rejection =
  | Sharing_disabled
  | Invalid_remote_id
  | Access_policy_for_existing
  | Listed_not_supported
  | Workspace_target

(* plugin_share_save validation order: sharing gate, remote id
   shape, discoverability/shareTargets only when creating,
   LISTED unsupported, workspace principals rejected. *)
let share_save_rejection ~sharing_enabled ~remote_plugin_id ~discoverability
    ~has_share_targets ~has_workspace_target =
  if not sharing_enabled then Some Sharing_disabled
  else if
    match remote_plugin_id with
    | Some id -> not (valid_remote_plugin_id id)
    | None -> false
  then Some Invalid_remote_id
  else if
    Option.is_some remote_plugin_id
    && (Option.is_some discoverability || has_share_targets)
  then Some Access_policy_for_existing
  else if discoverability = Some "LISTED" then Some Listed_not_supported
  else if has_workspace_target then Some Workspace_target
  else None

let share_save_rejection_message = function
  | Sharing_disabled -> "plugin sharing is disabled"
  | Invalid_remote_id -> "invalid remote plugin id"
  | Access_policy_for_existing ->
      "discoverability and shareTargets are only supported when \
       creating a plugin share; use plugin/share/updateTargets to \
       update share settings"
  | Listed_not_supported ->
      "discoverability LISTED is not supported for plugin/share/save; \
       use UNLISTED or PRIVATE"
  | Workspace_target ->
      "shareTargets cannot include workspace principals; use \
       discoverability UNLISTED for workspace link access"

(* A valid save uploads the local plugin and forwards the
   access policy (discoverability plus share targets); the
   response and later list carry the share context with the
   remote id and the local plugin path. *)
let share_save_remote_plugin_id = "plugins_123"
let share_save_forwards_access_policy = true
let share_list_includes_local_plugin_path = true
let share_list_marketplace = "codex-curated"
let share_list_plugin = "demo-plugin"

(* Checkout adds a personal marketplace entry pointing at the
   checked-out path; a non-share remote plugin is rejected as
   not available for checkout and nothing is written; when the
   marketplace update fails (plugin already present) the
   checked-out path is cleaned up. *)
let share_checkout_marketplace = "codex-curated"
let share_checkout_non_share_error_contains =
  "not available for plugin/share/checkout"

let share_checkout_non_share_writes_path = false
let share_checkout_duplicate_error_contains =
  "marketplace already contains plugin `demo-plugin`"

let share_checkout_failure_cleans_up_path = true

(* updateTargets replaces share targets, and publishing to the
   workspace flips discoverability; delete returns the empty
   response and removes the created workspace plugin. *)
let share_update_targets_replaces = true
let share_update_targets_publishes_workspace = true
let share_delete_response_empty = true
let share_delete_removes_workspace_plugin = true

(* With no ChatGPT auth a fully valid share request reaches the
   remote service and reports the catalog auth error under the
   per-method context. *)
let share_auth_error_context = function
  | "plugin/share/save" -> "save remote plugin share"
  | "plugin/share/updateTargets" -> "update remote plugin share targets"
  | "plugin/share/list" -> "list remote plugin shares"
  | "plugin/share/checkout" -> "checkout plugin share"
  | "plugin/share/delete" -> "delete remote plugin share"
  | _ -> "remote plugin catalog"

let share_auth_error_suffix =
  "chatgpt authentication required for remote plugin catalog"

(* ---------- marketplace/upgrade ---------- *)

(* Named upgrade selects exactly that marketplace; unnamed
   selects every configured git marketplace.  Config is left
   byte-identical by an upgrade. *)
let upgrade_selection ~configured ~named =
  match named with Some name -> [ name ] | None -> configured

let upgrade_preserves_config = true
let upgrade_errors_empty_on_success = true

(* The first full plugin/list installs only new plugin
   versions: already-installed versions are not reinstalled,
   and abandoned staging roots are removed. *)
let first_list_installs_only_new_versions = true
let first_list_removes_abandoned_staging = true

type upgrade_git_isolation = Automatic_isolated | Explicit_preserves

(* Automatic upgrade isolates git (user git configuration such
   as an untrusted alternate-refs command is not honored, in
   both the user-config and invalid-user-config-fallback cases)
   while an explicit install preserves the user's git
   configuration. *)
let automatic_upgrade_honors_user_git_config = false
let explicit_install_preserves_git_config = true
let automatic_upgrade_cases = [ "user config"; "invalid user config fallback" ]
let isolated_git_config_key = "core.alternateRefsCommand"

(* Upgrade reuses the installed revision when git supports it:
   the fetch advertises have <installed revision>, never a
   private revision; git 2.20.0 without alternate-refs support
   is the excluded case. *)
let upgrade_advertises_installed_revision = true
let upgrade_advertises_private_revision = false
let upgrade_reuse_excluded_git_version = "git version 2.20.0"
let upgrade_reuse_cases = [ "installed Git" ]

(* ---------- app/list ---------- *)

(* app/list emits app-list updates and returns only after both
   the directory and accessible lists have loaded; directory
   updates are not emitted before accessible data arrives. *)
let app_list_waits_for_both_lists = true
let app_list_directory_update_before_accessible = false
let app_list_emits_updates = true

(* Force refetch patches updates from cached snapshots, and a
   failed refetch preserves the previous cache. *)
let app_list_force_refetch_patches_from_cache = true
let app_list_failed_refetch_preserves_cache = true

(* Plugin apps are included for ChatGPT auth (including
   external ChatGPT auth), and apps whose tools are app-only
   stay accessible. *)
let app_list_includes_plugin_apps ~chatgpt_auth = chatgpt_auth
let app_list_external_chatgpt_auth_counts = true
let app_list_keeps_app_only_tools_accessible = true

(* ---------- app/read ---------- *)

(* app/read adds plugin display names without starting MCP,
   refetches metadata-only cache entries when tools are
   requested, preserves fresh cached records on backend
   failure, applies the reloaded network policy to the cached
   client, uses the effective thread config for a threadId,
   and connector requests preserve account policy. *)
let app_read_starts_mcp_for_display_names = false
let app_read_refetches_metadata_only_when_tools_requested = true
let app_read_backend_failure_preserves_fresh_cache = true
let app_read_applies_network_policy_after_reload = true
let app_read_thread_uses_effective_config = true
let connector_requests_preserve_account_policy = true
let app_read_max_ids = 100

(* ---------- app/installed ---------- *)

(* Force refresh refreshes only the tools snapshot; a failed
   force refresh retains the previous snapshot.  A thread
   refresh updates that thread's live tools and retains them
   on failure; a threadless refresh updates existing threads'
   tools; a threadId uses the effective thread config. *)
let installed_force_refresh_scope = "tools_snapshot_only"
let installed_failed_force_refresh_retains_snapshot = true
let installed_thread_refresh_updates_live_tools = true
let installed_thread_refresh_failure_retains_tools = true
let installed_threadless_refresh_updates_existing_threads = true
let installed_thread_uses_effective_config = true

(* ---------- plugin/uninstall ---------- *)

(* Remote uninstall fetches plugin detail first: a detail
   fetch failure rejects before any POST.  Success removes the
   plugin cache (under the detail scope's cache namespace) and
   the config entry, tracks the analytics event, and writes
   the remote plugin to cloud when remote plugins are enabled. *)
let uninstall_detail_failure_posts = false
let uninstall_removes_cache = true
let uninstall_removes_config_entry = true
let uninstall_tracks_analytics_event = true
let uninstall_cache_namespace_from_detail_scope = true

let uninstall_writes_cloud ~remote_plugin_enabled = remote_plugin_enabled
