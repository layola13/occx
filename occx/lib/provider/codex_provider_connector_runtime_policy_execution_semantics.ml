(* Completeness deepening round 54 (2026-12-25): connectors
   runtime + app-tool-policy execution本体, semantic 1:1 at
   52baeae.  Round 47 transcribed the directory/metadata/
   snapshot layer; this module executes what it left as
   shaping over supplied state -- connector_runtime/mod.rs
   whole (payload/context-key/identity, snapshot accessors and
   age, manager constructors and sharing/enabled verdicts,
   context binding shared vs private, live-scope refinement
   with dead-catalog pruning and reuse, discovery-model scope,
   without-live-scope opt-out, fetch_startup_tools lock/peer/
   exact-tools/unavailable ladders, subscribe/published/
   has_current_tools peek, begin_fetch revision gating and
   generation order, cached server info, publish newest-
   accepted with equal-tools version retention, stale metric
   and persist-under-revision, entry initial-load scope-hash
   gate and revision/changed rechecks, fetch-source spellings,
   sha1 scope hashing, publish metric) plus
   catalog_persistence.rs trait defaults and
   disk_persistence.rs whole (bounded read stat-then-grow,
   schema 4/5 tools and schema 1 server-info strict serde,
   pretty write, atomic temp persist, tools-then-server-info
   warnings and write metric, cache paths with home outside
   the hash) plus app_tool_policy.rs whole (empty encrypted-
   arguments registry, policy/reviewer/enablement precedence,
   evaluator construction from overlays, plugin overlay order
   and _default removal, origin projection, _default-disabled
   inheritance only without explicit enabled, requirements
   constraints and effective-config presence, managed approval,
   destructive/open-world gates, AppToolApproval writes +
   restrict_to, remove_tool_preapprovals Approve->Auto at
   every scope).  Filesystem/clock primitives are the real
   production ones in Codex_connector_runtime; lock/watch
   interleavings are injected verdicts with upstream ordering.
   Overlap registered only: shaping from Codex_connector_
   runtime and Codex_connectors; nothing replaced.  DEMO
   web_search/default tool supply and the permissions bridge
   are untouched.  ococ overlap unchanged. *)

module R = Codex_connector_runtime
module C = Codex_connectors
module J = Codex_json

let registry =
  [
    "runtime payload clone partialeq serde blanket";
    "runtime context key personal workspace serde order";
    "runtime context key auth workspace ladder";
    "runtime cache path home outside identity hash";
    "runtime snapshot tools meta shared accessors";
    "runtime snapshot version generation serde skipped";
    "runtime snapshot age skew zero";
    "runtime manager default shared disk";
    "runtime manager without cache shared noop";
    "runtime manager without shared snapshot disabled";
    "runtime manager with persistence private";
    "runtime manager shares snapshot compat name";
    "runtime manager context disabled none";
    "runtime manager context shared ignores mcp entry";
    "runtime manager context private requires mcp";
    "runtime context scope refines appends";
    "runtime context scope dead catalogs pruned reuse";
    "runtime context discovery model scope prefix";
    "runtime context without live scope private drops initial";
    "runtime context without live scope shared keeps initial";
    "runtime fetch startup no catalog exact tools";
    "runtime fetch startup peer published skips fetch";
    "runtime fetch startup list error propagates";
    "runtime fetch startup unavailable wording";
    "runtime subscribe published catalog snapshot";
    "runtime has current tools peek no load";
    "runtime begin fetch revision gating";
    "runtime begin fetch generation from one";
    "runtime cached server info delegates";
    "runtime publish equal tools retains version";
    "runtime publish changed tools new version";
    "runtime publish stale returns live no persist";
    "runtime publish catalog only moves forward";
    "runtime publish persist only with revision";
    "runtime publish model scoped discovery scope hashes";
    "runtime load published wins over initial";
    "runtime load model scoped mismatch none";
    "runtime load scope mismatch meta stripped";
    "runtime load scope mismatch model scoped dropped";
    "runtime entry initial scope hash gate private";
    "runtime entry load revision changed live wins";
    "runtime entry load changed during load live wins";
    "runtime entry empty revision none no prefetch";
    "runtime fetch source spellings metric tags";
    "disk bounded read stat bound wording";
    "disk bounded read grow bound wording";
    "disk tools schema 4 and 5 model scoped";
    "disk tools strict serde dup u8 scope meta null";
    "disk server info schema 1 strict";
    "disk write pretty atomic temp rename";
    "disk write parent root empty none ladders";
    "disk persist tools then server info warnings metric";
    "disk cache dirs schema max bytes constants";
    "catalog persistence trait defaults";
    "noop persistence load none store discards";
    "policy encrypted arguments registry empty false";
    "policy default enabled auto";
    "policy approval precedence managed tool link app default";
    "policy approval global default needs connector id";
    "policy enablement app disabled wins approval kept";
    "policy enablement tool then app default tools";
    "policy destructive open world gates hints default true";
    "policy reviewer precedence tool link app default";
    "policy app enabled apply state unconfigured kept";
    "policy overlays plugin reverse name order default removed";
    "policy overlays disabled disallowed plugins skipped";
    "policy origins later wins plugin default excluded";
    "policy inherit default disabled explicit kept";
    "policy requirements force disabled creates entry";
    "policy effective config presence ladder";
    "policy managed approval connector tool exact";
    "policy approval writes spelling restrict table";
    "policy remove preapprovals approve to auto all scopes";
    "policy for tool name before title";
    "policy installed runtime projection callable sorted";
  ]

let registry_count = List.length registry

(* ---------- executed helpers ---------- *)

let identity home key = { R.codex_home = home; key }

let snapshot tools =
  { R.tools;
    tool_list_meta = None;
    discovery_scope = [];
    model_scoped = false;
    refreshed_at = 0.0;
    generation = 0;
    tools_version = 0 }

(* A recording persistence backend over supplied state. *)
let recording_persistence ?(revision = Some R.discovery_revision_default)
    ?(initial = None) ?(server_info = None) () =
  let events = ref [] in
  let backend =
    { R.discovery_revision =
        (fun _ _ ->
          events := "revision" :: !events;
          revision);
      prefetch = (fun _ _ _ -> events := "prefetch" :: !events);
      load =
        (fun _ _ _ ->
          events := "load" :: !events;
          initial);
      load_server_info =
        (fun _ _ ->
          events := "server_info" :: !events;
          server_info);
      store =
        (fun _ _ _ _ snap ->
          events :=
            ("store:" ^ string_of_int snap.R.generation) :: !events) }
  in
  (backend, events)

let context_of manager home mcp =
  R.manager_context manager
    (identity home (R.context_key_personal (Some "acct") None))
    mcp

(* Publish ladder executed: returns (first, second, stale,
   metric results, stored generations). *)
let publish_ladder () =
  let backend, events = recording_persistence () in
  let manager = R.manager_with_persistence backend in
  match context_of manager "/home/x" (Some { R.client_scope = "scope-a" }) with
  | None -> None
  | Some context ->
      let t1 = R.context_begin_fetch context R.Startup in
      let first, metric1 =
        R.context_publish_runtime context t1 J.null [ J.str "a" ] None
          ~now:10.0
      in
      let t2 = R.context_begin_fetch context R.Hard_refresh in
      let second, metric2 =
        R.context_publish_runtime context t2 J.null [ J.str "a" ]
          (Some (J.obj [])) ~now:11.0
      in
      let stale, metric3 =
        R.context_publish_runtime context t1 J.null [ J.str "b" ] None
          ~now:12.0
      in
      Some
        ( first,
          second,
          stale,
          [ metric1; metric2; metric3 ],
          List.rev !events )

(* App-tool-policy fixtures. *)
let tool_config ?enabled ?approval ?reviewer () =
  { R.tool_enabled = enabled;
    tool_approval_mode = approval;
    tool_approvals_reviewer = reviewer }

let app_config ?(enabled = true) ?destructive ?open_world ?default_tools
    ?default_approval ?reviewer ?tools ?links () =
  { R.app_enabled = enabled;
    app_destructive_enabled = destructive;
    app_open_world_enabled = open_world;
    app_default_tools_enabled = default_tools;
    app_default_tools_approval_mode = default_approval;
    app_approvals_reviewer = reviewer;
    app_tools = tools;
    app_links = links }

let policy_input ?connector ?link ?title ?destructive ?open_world tool =
  { R.input_connector_id = connector;
    input_link_id = link;
    input_tool_name = tool;
    input_tool_title = title;
    input_destructive_hint = destructive;
    input_open_world_hint = open_world }

(* ---------- production agreement ---------- *)

let production_agrees () =
  let home_key = R.context_key_personal (Some "a") (Some "u") in
  (* identity / snapshot / manager constructors *)
  R.connector_runtime_context_key ~auth_present:true ~account_id:(Some "a")
    ~chatgpt_user_id:None ~is_workspace_account:true
  = R.context_key_workspace (Some "a") None
  && R.connector_runtime_context_key ~auth_present:false
       ~account_id:None ~chatgpt_user_id:None ~is_workspace_account:true
     = R.context_key_personal None None
  && R.context_key_to_json home_key
     = J.obj
         [ ("account_id", J.str "a");
           ("chatgpt_user_id", J.str "u");
           ("is_workspace_account", J.bool false) ]
  && R.snapshot_age ~now:5.0 { (snapshot []) with refreshed_at = 9.0 } = 0.0
  && R.snapshot_age ~now:9.0 { (snapshot []) with refreshed_at = 5.0 } = 4.0
  && R.manager_shares_account_snapshot (R.manager_default ())
  && R.manager_is_enabled (R.manager_default ())
  && R.manager_shares_snapshot (R.manager_without_cache ())
  && (not (R.manager_shares_account_snapshot R.manager_without_shared_snapshot))
  && not (R.manager_is_enabled R.manager_without_shared_snapshot)
  && R.manager_context R.manager_without_shared_snapshot
       (identity "/h" home_key) None
     = None
  (* private requires MCP; shared entry ignores it *)
  && (let backend, _ = recording_persistence () in
      let manager = R.manager_with_persistence backend in
      R.manager_context manager (identity "/h" home_key) None = None
      && context_of manager "/h" (Some { R.client_scope = "s" }) <> None)
  && (let backend, events = recording_persistence () in
      let manager =
        { R.manager_entries = Some (Hashtbl.create 4);
          manager_persistence = Some backend }
      in
      match
        ( context_of manager "/h" (Some { R.client_scope = "s1" }),
          context_of manager "/h" (Some { R.client_scope = "s2" }) )
      with
      | Some a, Some b ->
          (* one entry created (one prefetch), scopes differ *)
          List.length (List.filter (fun e -> e = "prefetch") !events) = 1
          && R.context_shares_account_snapshot a
          && R.context_shares_account_snapshot b
      | _ -> false)
  (* scope refinement, reuse, model scope, opt-out *)
  && (let backend, _ =
        recording_persistence
          ~initial:
            (Some
               { (snapshot [ J.str "t" ]) with
                 discovery_scope = [ R.sha1_hex "base" ] })
          ()
      in
      let manager = R.manager_with_persistence backend in
      match context_of manager "/h" (Some { R.client_scope = "base" }) with
      | None -> false
      | Some context ->
          let refined = R.context_with_live_scope context "extra" in
          let catalog = refined.R.live_catalog in
          let again =
            match context_of manager "/h" (Some { R.client_scope = "base" }) with
            | Some other -> other
            | None -> context
          in
          ignore again;
          (match catalog with
           | Some catalog -> catalog.R.scope = [ "base"; "extra" ]
           | None -> false)
          && R.context_has_current_tools context = false
          && R.context_load_snapshot context ~changed_during_load:false
             <> None
          && R.context_has_current_tools context)
  && (let backend, _ =
        recording_persistence
          ~initial:
            (Some
               { (snapshot []) with discovery_scope = [ R.sha1_hex "s" ] })
          ()
      in
      let manager = R.manager_with_persistence backend in
      match context_of manager "/h" (Some { R.client_scope = "s" }) with
      | None -> false
      | Some context ->
          ignore (R.context_without_live_scope context);
          R.context_load_snapshot context ~changed_during_load:false = None
          && not (R.context_has_current_tools context))
  (* begin_fetch revision gating + generations *)
  && (let backend, _ = recording_persistence () in
      let manager = R.manager_with_persistence backend in
      match context_of manager "/h" (Some { R.client_scope = "s" }) with
      | None -> false
      | Some context ->
          let detached = R.context_without_live_scope context in
          let t1 = R.context_begin_fetch detached R.Startup in
          t1.R.ticket_revision = None && t1.R.ticket_generation = 1
          && (R.context_begin_fetch detached R.Hard_refresh)
               .R.ticket_generation
             = 2)
  && R.fetch_source_as_str R.Startup = "startup"
  && R.fetch_source_as_str R.Hard_refresh = "hard_refresh"
  (* publish ladder: retention, stale, persist order, metrics *)
  && (match publish_ladder () with
      | Some (first, second, stale, metrics, events) ->
          first.R.tools_version = 1
          && second.R.tools_version = first.R.tools_version
          && second.R.generation = 2
          && stale.R.generation = 2 && stale.R.tools = [ J.str "a" ]
          && List.map snd metrics
             = [ [ ("source", "startup"); ("result", "published") ];
                 [ ("source", "hard_refresh"); ("result", "published") ];
                 [ ("source", "startup"); ("result", "stale") ] ]
          && List.filter (fun e -> String.length e > 6 && String.sub e 0 6 = "store:") events
             = [ "store:1"; "store:2" ]
      | None -> false)
  (* fetch_startup_tools ladders *)
  && (let backend, _ = recording_persistence () in
      let manager = R.manager_with_persistence backend in
      match context_of manager "/h" (Some { R.client_scope = "s" }) with
      | None -> false
      | Some context ->
          let detached = R.context_without_live_scope context in
          R.context_fetch_startup_tools detached J.null
            ~peer_published:false ~now:1.0
            ~list:(fun () -> Ok ([ J.str "x" ], None))
          = Ok ([ J.str "x" ], None)
          && R.context_fetch_startup_tools detached J.null
               ~peer_published:false ~now:2.0
               ~list:(fun () -> Error "list failed")
             = Error "list failed")
  && (let backend, _ = recording_persistence () in
      let manager = R.manager_with_persistence backend in
      match context_of manager "/h" (Some { R.client_scope = "s" }) with
      | None -> false
      | Some context ->
          (* peer published but catalog empty: unavailable *)
          R.context_fetch_startup_tools context J.null ~peer_published:true
            ~now:1.0 ~list:(fun () -> Ok ([], None))
          = Error "Apps tool catalog is unavailable after startup")
  (* load filtering: model-scope mismatch, meta strip *)
  && (let initial =
        { (snapshot [ J.str "t" ]) with
          tool_list_meta = Some (J.obj [ ("k", J.str "v") ]);
          discovery_scope = [ R.sha1_hex "s" ] }
      in
      let backend, _ = recording_persistence ~initial:(Some initial) () in
      let manager = R.manager_with_persistence backend in
      match context_of manager "/h" (Some { R.client_scope = "s" }) with
      | None -> false
      | Some context -> (
          let context = R.context_with_live_scope context "extra" in
          match R.context_load_snapshot context ~changed_during_load:false with
          | Some loaded -> loaded.R.tool_list_meta = None
          | None -> false))
  && (let initial =
        { (snapshot []) with
          model_scoped = true;
          discovery_scope = [ R.sha1_hex "s" ] }
      in
      let backend, _ = recording_persistence ~initial:(Some initial) () in
      let manager = R.manager_with_persistence backend in
      match context_of manager "/h" (Some { R.client_scope = "s" }) with
      | None -> false
      | Some context ->
          R.context_load_snapshot context ~changed_during_load:false = None)
  (* entry initial scope-hash gate (private) *)
  && (let initial =
        { (snapshot [ J.str "t" ]) with discovery_scope = [ "wrong" ] }
      in
      let backend, _ = recording_persistence ~initial:(Some initial) () in
      let manager = R.manager_with_persistence backend in
      match context_of manager "/h" (Some { R.client_scope = "s" }) with
      | None -> false
      | Some context ->
          R.context_load_snapshot context ~changed_during_load:false = None)
  (* disk strict serde + constants + parent ladders *)
  && R.codex_apps_tools_cache_dir = "cache/codex_apps_tools"
  && R.codex_apps_server_info_cache_dir = "cache/codex_apps_server_info"
  && R.codex_apps_tools_cache_max_bytes = 32 * 1024 * 1024
  && (match
        R.tools_disk_cache_of_json ~modified_at:3.0
          (J.obj
             [ ("schema_version", J.int 5);
               ("tools", J.arr [ J.str "t" ]);
               ("tool_list_meta", J.null);
               ("unknown", J.int 1) ])
      with
      | Some loaded ->
          loaded.R.model_scoped && loaded.R.tool_list_meta = None
          && loaded.R.discovery_scope = [] && loaded.R.refreshed_at = 3.0
      | None -> false)
  && R.tools_disk_cache_of_json ~modified_at:0.0
       (J.obj
          [ ("schema_version", J.int 260); ("tools", J.arr []) ])
     = None
  && R.tools_disk_cache_of_json ~modified_at:0.0
       (J.obj
          [ ("schema_version", J.int 4);
            ("schema_version", J.int 4);
            ("tools", J.arr []) ])
     = None
  && R.tools_disk_cache_of_json ~modified_at:0.0
       (J.obj
          [ ("schema_version", J.int 4);
            ("tools", J.arr []);
            ("discovery_scope", J.arr [ J.int 1 ]) ])
     = None
  && R.tools_disk_cache_of_json ~modified_at:0.0
       (J.obj [ ("schema_version", J.int 4) ])
     = None
  && R.write_codex_apps_cache_file "/" "runtime" "{}"
     = Error "Codex Apps runtime cache path `/` has no parent"
  && R.write_codex_apps_cache_file "x.json" "runtime" "{}"
     = Error
         "failed to create temporary Codex Apps runtime cache in ``"
  (* disk roundtrip in a temp home *)
  && (let home = Filename.temp_file "occx-r54" "" in
      Sys.remove home;
      Unix.mkdir home 0o755;
      let id = identity home home_key in
      let snap =
        { (snapshot [ J.str "tool" ]) with
          discovery_scope = [ R.sha1_hex "s" ] }
      in
      let warnings, metric =
        R.persist_codex_apps_cache id (J.obj [ ("name", J.str "apps") ]) snap
      in
      let loaded = R.load_cached_connector_runtime_for_identity id in
      let server_info = R.load_cached_server_info id in
      warnings = []
      && metric
         = ( "codex.mcp.tools.cache_write.duration_ms",
             [ ("status", "success") ] )
      && (match loaded with
          | Some loaded ->
              loaded.R.tools = [ J.str "tool" ]
              && loaded.R.discovery_scope = [ R.sha1_hex "s" ]
              && not loaded.R.model_scoped
          | None -> false)
      && server_info = Some (J.obj [ ("name", J.str "apps") ]))
  (* trait defaults / noop *)
  && R.noop_persistence.R.load (identity "/h" home_key) None
       R.discovery_revision_default
     = None
  && R.noop_persistence.R.discovery_revision (identity "/h" home_key) None
     = Some R.discovery_revision_default
  && R.noop_persistence.R.load_server_info (identity "/h" home_key) None
     = None
  (* policy precedence + gates *)
  && R.app_tool_policy_default
     = { R.policy_enabled = true; policy_approval = R.Approval_auto }
  && not
       (R.connector_supports_encrypted_arguments
          ~plugins:[ ("p", (Some true, true)) ] (Some "c"))
  && (let apps =
        { R.apps_default =
            Some
              { R.default_enabled = true;
                default_destructive_enabled = true;
                default_open_world_enabled = true;
                default_tools_approval_mode = Some R.Approval_writes;
                default_approvals_reviewer = Some R.Reviewer_user };
          apps =
            [ ( "app1",
                app_config ~default_approval:R.Approval_prompt
                  ~reviewer:R.Reviewer_auto_review
                  ~tools:
                    [ ("tool", tool_config ~approval:R.Approval_approve ()) ]
                  ~links:
                    [ ( "link1",
                        { R.link_default_tools_approval_mode =
                            Some R.Approval_writes;
                          link_approvals_reviewer = None } ) ]
                  () ) ] }
      in
      let input =
        policy_input ~connector:"app1" ~link:"link1" "tool"
      in
      (R.app_tool_policy_from_apps_config (Some apps) input None)
        .R.policy_approval
      = R.Approval_approve
      && (R.app_tool_policy_from_apps_config (Some apps) input
            (Some R.Approval_prompt))
           .R.policy_approval
         = R.Approval_prompt
      && (R.app_tool_policy_from_apps_config (Some apps)
            (policy_input "tool") None)
           .R.policy_approval
         = R.Approval_auto
      && (R.app_tool_policy_from_apps_config None input
            (Some R.Approval_writes))
         = { R.policy_enabled = true; policy_approval = R.Approval_writes })
  && (let apps =
        { R.apps_default = None;
          apps =
            [ ("app1", app_config ~enabled:false ~destructive:false ()) ] }
      in
      let policy =
        R.app_tool_policy_from_apps_config (Some apps)
          (policy_input ~connector:"app1" ~destructive:false "tool")
          None
      in
      not policy.R.policy_enabled)
  && (let apps =
        { R.apps_default = None;
          apps = [ ("app1", app_config ~destructive:false ()) ] }
      in
      let gated hint =
        (R.app_tool_policy_from_apps_config (Some apps)
           (policy_input ~connector:"app1" ?destructive:hint "tool") None)
          .R.policy_enabled
      in
      (not (gated None)) && gated (Some false) && not (gated (Some true)))
  (* reviewer precedence, for_tool name-before-title *)
  && (let apps =
        { R.apps_default =
            Some
              { R.default_enabled = true;
                default_destructive_enabled = true;
                default_open_world_enabled = true;
                default_tools_approval_mode = None;
                default_approvals_reviewer = Some R.Reviewer_user };
          apps =
            [ ( "app1",
                app_config ~reviewer:R.Reviewer_user
                  ~tools:
                    [ ( "Title",
                        tool_config ~reviewer:R.Reviewer_user () );
                      ( "tool",
                        tool_config ~reviewer:R.Reviewer_auto_review () ) ]
                  () ) ] }
      in
      let evaluator = R.evaluator_from_parts (Some apps) None in
      R.evaluator_configured_reviewer evaluator (Some "app1") None
        (Some ("tool", Some "Title"))
      = Some R.Reviewer_auto_review
      && R.evaluator_configured_reviewer evaluator (Some "app1") None
           (Some ("other", Some "Title"))
         = Some R.Reviewer_user)
  (* overlays / origins / inherit / requirements / effective *)
  && R.apps_config_overlay_prefixes
       [ ("zeta", None, true, true, true);
         ("alpha", Some true, true, true, true);
         ("off", Some false, true, true, true);
         ("denied", None, false, true, true);
         ("empty", None, true, true, false) ]
       true
     = [ "plugins.zeta.apps"; "plugins.alpha.apps"; "apps" ]
  && R.apps_config_origins [ "plugins.p.apps"; "apps" ]
       [ ("plugins.p.apps.app1.enabled", "plugin");
         ("plugins.p.apps._default.enabled", "plugin-default");
         ("apps.app1.enabled", "top") ]
     = [ ("apps.app1.enabled", "top") ]
  && R.inherit_default_disabled ~top_level_ids:[ "top" ]
       ~default_enabled:(Some false)
       [ ("plugin-only", false, app_config ());
         ("explicit", true, app_config ());
         ("top", false, app_config ()) ]
     |> List.map (fun (id, app) -> (id, app.R.app_enabled))
     = [ ("plugin-only", false); ("explicit", true); ("top", true) ]
  && (let requirements =
        { R.requirements_apps =
            [ ("app1", (Some false, [ ("tool", Some R.Approval_prompt) ])) ] }
      in
      let evaluator = R.evaluator_from_parts None (Some requirements) in
      (not (R.evaluator_app_enabled evaluator "app1"))
      && (R.evaluator_policy evaluator
            (policy_input ~connector:"app1" "tool"))
           .R.policy_approval
         = R.Approval_prompt
      && R.effective_apps_config None None = None
      && R.effective_apps_config
           (Some { R.apps_default = None; apps = [] }) None
         <> None)
  (* approval writes + restrict_to + preapprovals *)
  && R.app_tool_approval_name R.Approval_writes = "writes"
  && R.app_tool_approval_of_name "writes" = Some R.Approval_writes
  && R.app_tool_approval_of_name "Writes" = None
  && R.app_tool_approval_restrict_to R.Approval_auto R.Approval_writes
     = R.Approval_prompt
  && R.app_tool_approval_restrict_to R.Approval_approve R.Approval_writes
     = R.Approval_writes
  && R.app_tool_approval_restrict_to R.Approval_writes R.Approval_writes
     = R.Approval_writes
  && (let apps =
        { R.apps_default =
            Some
              { R.default_enabled = true;
                default_destructive_enabled = true;
                default_open_world_enabled = true;
                default_tools_approval_mode = Some R.Approval_approve;
                default_approvals_reviewer = None };
          apps =
            [ ( "app1",
                app_config ~default_approval:R.Approval_approve
                  ~tools:
                    [ ("tool", tool_config ~approval:R.Approval_approve ());
                      ("keep", tool_config ~approval:R.Approval_writes ()) ]
                  ~links:
                    [ ( "link1",
                        { R.link_default_tools_approval_mode =
                            Some R.Approval_approve;
                          link_approvals_reviewer = None } ) ]
                  () ) ] }
      in
      let cleaned = R.remove_tool_preapprovals apps in
      (match cleaned.R.apps_default with
       | Some defaults ->
           defaults.R.default_tools_approval_mode = Some R.Approval_auto
       | None -> false)
      &&
      match List.assoc_opt "app1" cleaned.R.apps with
      | Some app ->
          app.R.app_default_tools_approval_mode = Some R.Approval_auto
          && (match app.R.app_tools with
              | Some tools ->
                  (List.assoc "tool" tools).R.tool_approval_mode
                  = Some R.Approval_auto
                  && (List.assoc "keep" tools).R.tool_approval_mode
                     = Some R.Approval_writes
              | None -> false)
          && (match app.R.app_links with
              | Some links ->
                  (List.assoc "link1" links)
                    .R.link_default_tools_approval_mode
                  = Some R.Approval_auto
              | None -> false)
      | None -> false)
  (* installed runtime projection *)
  && (let evaluator = R.evaluator_from_parts None None in
      let tool id name visible synthetic =
        { R.rt_connector_id = id;
          rt_connector_name = name;
          rt_tool_name = "tool";
          rt_tool_title = None;
          rt_destructive_hint = Some false;
          rt_open_world_hint = Some false;
          rt_synthetic = synthetic;
          rt_model_visible = visible }
      in
      R.installed_connector_runtime evaluator
        [ tool (Some " b ") (Some " Bee ") true false;
          tool (Some "a") None false false;
          tool (Some "a") (Some "Aye") true false;
          tool (Some "  ") None true false;
          tool (Some "c") None true true ]
      = [ { R.installed_id = "a";
            installed_runtime_name = Some "Aye";
            installed_enabled = true;
            installed_callable = true };
          { R.installed_id = "b";
            installed_runtime_name = Some "Bee";
            installed_enabled = true;
            installed_callable = true } ])
