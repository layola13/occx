(* Unit-test surface, tenth expansion pins (tui line,
   2026-12-26).  Semantic 1:1 pins for chatwidget
   popups_and_settings main-path tests (99), form not
   copied; assertions not weakened.  Fail-open first:
   disabled plugins never open, admin-disabled never
   install/toggle, remote without identity never
   uninstalls, inaccessible apps never callable, stale
   account replies rejected, Ultra never entered by
   shortcut, feedback never shares early or without a
   destination.  Snapshot entries pinned on state/wording
   only.  ococ overlap registered only; no replacement. *)

module S = Codex_chatwidget_popups_settings_state

let row ?(installed = false) ?(enabled = true)
    ?(policy = S.Available) ?(availability = S.Normal_availability)
    ?(marketplace = "OpenAI Curated") ?(remote_id = None)
    ?(description = "") name : S.plugin_row =
  { id = "plugin-" ^ name; name; description; marketplace;
    installed; enabled; policy; availability; remote_id }

let app ?(accessible = true) ?(enabled = true) id name : S.app_row =
  { app_id = id; app_name = name; accessible; app_enabled = enabled }

let model ?(show = true) ?(tiers = []) slug : S.model_row =
  { slug; display_name = slug; show_in_picker = show;
    service_tiers = tiers }

let names rows = List.map (fun (r : S.plugin_row) -> r.name) rows

let all_pins =
  [ ("experimental mode plan ignored on startup",
     S.startup_mode ~experimental_mode:(Some "plan")
       ~collaboration_enabled:true
     = S.Default_mode
     && S.startup_model ~resolved:"gpt-test" = "gpt-test");
    ("plugins loading then disabled failed stale arms",
     S.plugins_open_decision ~feature_enabled:true
       ~check_in_flight:false
     = S.Plugins_loading
     && S.plugins_loading_message = "Loading available plugins..."
     && S.plugins_open_decision ~feature_enabled:true
          ~check_in_flight:true
        = S.Plugins_stale_ignored
     && S.plugins_checked_decision ~invalidated:false (Ok false)
        = S.Plugins_disabled_notice
     && S.plugins_disabled_message = "Plugins are disabled."
     && S.plugins_checked_decision ~invalidated:false
          (Error "timed out")
        = S.Plugins_check_failed "timed out"
     && S.plugins_checked_decision ~invalidated:true (Ok true)
        = S.Plugins_stale_ignored);
    ("marketplace upgrade loading lines",
     S.upgrade_loading_lines "debug"
     = [ "Upgrading debug marketplace...";
         "›    Upgrading debug marketplace...  This updates when \
          marketplace upgrade completes" ]);
    ("marketplace upgrade failure backend messages",
     S.upgrade_failure_message
       [ ("debug",
          "git ls-remote marketplace source failed with status \
           128: authentication failed");
         ("tools",
          "failed to validate upgraded marketplace root: \
           marketplace root does not contain a supported manifest") ]
     = "■ Failed to upgrade 2 marketplaces: debug: git ls-remote \
        marketplace source failed with status 128: authentication \
        failed; tools: failed to validate upgraded marketplace \
        root: marketplace root does not contain a supported manifest");
    ("hooks popup list diagnostics verbatim",
     S.hooks_diagnostic_lines
       ~warnings:[ "skipped invalid matcher for PreToolUse" ]
       ~errors:[ ("/tmp/hooks.json", "failed to parse hooks config") ]
     = [ "skipped invalid matcher for PreToolUse";
         "/tmp/hooks.json: failed to parse hooks config" ]);
    ("plugins sort installed then name all marketplaces",
     names
       (S.sort_plugin_rows
          [ row "Bravo Search";
            row ~installed:true ~enabled:false "Alpha Sync";
            row ~enabled:false ~policy:S.Installed_by_default
              "Starter";
            row ~marketplace:"Repo" "Hidden Repo Plugin" ])
     = [ "Alpha Sync"; "Bravo Search"; "Hidden Repo Plugin";
         "Starter" ]);
    ("plugins keep loaded state with load errors",
     S.empty_marketplace_message ~loaded:true ~load_errors:1
     = "No marketplace plugins available");
    ("plugins truncate long descriptions in rows",
     S.truncate_row_description ~width:18
       "This description keeps going and going until the row \
        would normally wrap."
     = "This description …");
    ("add marketplace tab prompt submits source",
     S.add_marketplace_tab_text
     = "Add a marketplace from a Git repo or local root."
     && S.add_marketplace_prompt
        = "owner/repo, git URL, or local marketplace path"
     && S.add_marketplace_submit ~cwd:"/cwd" ~source:"owner/repo"
        = [ S.Open_marketplace_add_loading "owner/repo";
            S.Fetch_marketplace_add ("/cwd", "owner/repo") ]);
    ("upgrade user configured git marketplace once",
     S.marketplace_actions S.User_configured_git
     = [ "⌃u upgrade"; "⌃r remove" ]
     && S.upgrade_marketplace_events ~already_loading:false
          ~cwd:"/cwd" ~name:"repo"
        = [ S.Open_marketplace_upgrade_loading (Some "repo");
            S.Fetch_marketplace_upgrade ("/cwd", Some "repo") ]
     && S.upgrade_marketplace_events ~already_loading:true
          ~cwd:"/cwd" ~name:"repo"
        = []);
    ("marketplace add success new tab reopen normal header",
     S.add_success_header "Debug Marketplace"
     = "Debug Marketplace installed successfully."
     && S.header_after_reopen ~display_name:"Debug Marketplace"
          [ row "Debug Plugin" ]
        = "Installed 0 of 1 Debug Marketplace plugins."
     && not
          (S.contains
             (S.header_after_reopen
                ~display_name:"Debug Marketplace"
                [ row "Debug Plugin" ])
             "installed successfully"));
    ("remove user configured marketplace flow",
     S.remove_marketplace_confirmation "Repo Marketplace"
     = [ "Remove Repo Marketplace marketplace?";
         "Remove marketplace"; "Back to plugins" ]
     && S.remove_marketplace_events ~cwd:"/cwd" ~name:"repo"
          ~display_name:"Repo Marketplace"
        = [ S.Open_marketplace_remove_loading "Repo Marketplace";
            S.Fetch_marketplace_remove
              ("/cwd", "repo", "Repo Marketplace") ]
     && S.remove_loading_lines "Repo Marketplace"
        = [ "Removing Repo Marketplace...";
            "Removing marketplace..." ]);
    ("personal marketplace labelled local",
     S.marketplace_label S.Personal_marketplace = "Local");
    ("plugins stay disabled when feature disabled",
     S.plugins_open_decision ~feature_enabled:false
       ~check_in_flight:false
     = S.Plugins_disabled_notice);
    ("detail collapses blank lines preserves wrapping",
     S.collapse_blank_lines "Work from your conversation.\n\n\n\
                             Find and summarize Jira issues with\n\
                             full context."
     = "Work from your conversation.\nFind and summarize Jira \
        issues with\nfull context.");
    ("detail preserves plain text and dim style",
     S.detail_plain_text_preserved
       "Literal **bold**  *italic* `code`. [link](https://example.com)."
     = "Literal **bold**  *italic* `code`. [link](https://example.com)."
     && S.detail_dim_style && S.detail_no_bold_italic);
    ("detail description fallbacks blank suppresses",
     S.detail_description ~detail:(Some "  Detail text.  ")
       ~long:(Some "Long fallback.") ~short:(Some "Short fallback.")
     = Some "Detail text."
     && S.detail_description ~detail:None
          ~long:(Some "Long fallback.")
          ~short:(Some "Short fallback.")
        = Some "Long fallback."
     && S.detail_description ~detail:None ~long:None
          ~short:(Some "Short fallback.")
        = Some "Short fallback."
     && S.detail_description ~detail:None ~long:None ~short:None
        = None
     && S.detail_description ~detail:(Some " \r\n ")
          ~long:(Some "Long fallback.")
          ~short:(Some "Short fallback.")
        = None
     && S.detail_description ~detail:None ~long:(Some "")
          ~short:(Some "Short fallback.")
        = None
     && S.data_shared_shown ~installed:false
     && not (S.data_shared_shown ~installed:true));
    ("detail long description keeps actions short viewport",
     S.detail_actions_visible ~height:12
     = [ "Back to plugins"; "Install plugin" ]);
    ("detail snapshot shows npm source label",
     (let ctx : S.detail_context =
        { row = row "Figma"; admin_installed = false;
          share_context_read_only = false;
          source_label = Some "npm" }
      in
      ctx.source_label = Some "npm"
      && S.detail_actions ctx
         = [ S.Install_plugin; S.Back_to_plugins ]));
    ("detail admin installed vs enabled by admin",
     (let installed_ctx : S.detail_context =
        { row = row ~installed:true "Figma"; admin_installed = true;
          share_context_read_only = false; source_label = None }
      in
      let assigned_ctx : S.detail_context =
        { row = row ~policy:S.Admin_assigned "Figma";
          admin_installed = false; share_context_read_only = false;
          source_label = None }
      in
      S.detail_status_line installed_ctx = Some "Installed by admin"
      && not (List.mem S.Uninstall_plugin (S.detail_actions installed_ctx))
      && S.detail_status_line assigned_ctx = Some "Enabled by Admin"
      && List.mem S.Install_plugin (S.detail_actions assigned_ctx)));
    ("remote row opens remote detail identity",
     (let f =
        S.remote_fetch ~marketplace_name:"workspace"
          ~remote_id:"plugins~Plugin_calendar"
          ~display_name:"Calendar"
      in
      f.marketplace_path = None
      && f.plugin_name = "plugins~Plugin_calendar"
      && S.remote_row_hint (row "Calendar")
         = "Available · Press Enter to install or view plugin details"));
    ("unmaterialized default uses remote install path",
     (let f =
        S.remote_fetch
          ~marketplace_name:"workspace-shared-with-me-private"
          ~remote_id:"plugins~Plugin_linear" ~display_name:"Linear"
      in
      f.marketplace_name = "workspace-shared-with-me-private"
      && f.plugin_name = "plugins~Plugin_linear"
      && List.mem S.Install_plugin
           (S.detail_actions
              { row = row ~policy:S.Installed_by_default "Linear";
                admin_installed = false;
                share_context_read_only = false; source_label = None })));
    ("remote uninstall uses remote plugin id",
     (S.remote_fetch ~marketplace_name:"workspace"
        ~remote_id:"plugins~Plugin_linear" ~display_name:"Linear")
       .plugin_name
     = "plugins~Plugin_linear"
     && List.mem S.Uninstall_plugin
          (S.detail_actions
             { row =
                 row ~installed:true ~marketplace:"remote"
                   ~remote_id:(Some "plugins~Plugin_linear") "Linear";
               admin_installed = false;
               share_context_read_only = false; source_label = None }));
    ("remote without remote id disables uninstall",
     S.remote_no_uninstall_message
     = "This remote plugin did not provide an uninstall identity"
     && not
          (List.mem S.Uninstall_plugin
             (S.detail_actions
                { row =
                    row ~installed:true ~marketplace:"remote" "Linear";
                  admin_installed = false;
                  share_context_read_only = false;
                  source_label = None })));
    ("local share context read only",
     S.detail_actions
       { row = row "Docs"; admin_installed = false;
         share_context_read_only = true; source_label = None }
     = [ S.View_only; S.Back_to_plugins ]);
    ("admin disabled detail blocks install",
     S.admin_disabled_detail_message
     = "This plugin is disabled by your workspace admin"
     && S.detail_actions
          { row =
              row ~availability:S.Disabled_by_admin "Admin Blocked";
            admin_installed = false; share_context_read_only = false;
            source_label = None }
        = [ S.View_only; S.Back_to_plugins ]);
    ("admin disabled installed no toggle hint",
     S.toggle_hint ~installed:true ~enabled:false
       ~tab_configured:false ~availability:S.Disabled_by_admin
     = "Press Enter to view plugin details"
     && S.toggle_decision ~key:S.Tab_key ~installed:true
          ~search_active:false ~tab_configured:false
        = Some ()
     && S.detail_actions
          { row =
              row ~installed:true ~availability:S.Disabled_by_admin
                "Admin Blocked";
            admin_installed = false; share_context_read_only = false;
            source_label = None }
        = [ S.View_only; S.Back_to_plugins ]);
    ("admin disabled available view only hint",
     S.remote_row_hint
       (row ~availability:S.Disabled_by_admin "Admin Blocked")
     = "Press Enter to view plugin details");
    ("remote section fallback states",
     S.remote_section ~name:"Workspace" ~disabled:false
       ~loaded:false ~empty:false ~error:false
     = S.Section_loading "Loading Workspace plugins."
     && S.remote_section ~name:"Shared with me" ~disabled:false
          ~loaded:true ~empty:true ~error:false
        = S.Section_hidden
     && S.remote_section ~name:"Workspace" ~disabled:false
          ~loaded:true ~empty:false ~error:true
        = S.Section_unavailable "Workspace unavailable."
     && S.remote_section ~name:"Workspace" ~disabled:true
          ~loaded:false ~empty:false ~error:false
        = S.Section_unavailable "Workspace unavailable.");
    ("remote detail physical vs policy install state",
     (let installed_remote =
        row ~installed:true ~marketplace:"remote"
          ~remote_id:(Some "plugins~Plugin_docs") "Docs"
      in
      let assigned_remote =
        row ~policy:S.Admin_assigned ~marketplace:"remote"
          ~remote_id:(Some "plugins~Plugin_docs") "Docs"
      in
      S.plugins_header [ installed_remote ]
      = "Installed 1 of 1 available plugins."
      && S.in_installed_tab installed_remote
      && S.plugins_header [ assigned_remote ]
         = "Installed 0 of 1 available plugins."
      && not (S.in_installed_tab assigned_remote)
      && S.detail_status_line
           { row = assigned_remote; admin_installed = false;
             share_context_read_only = false; source_label = None }
         = Some "Enabled by Admin"));
    ("detail error popup skips disabled numbering",
     S.detail_error_message = "Failed to load plugin details."
     && S.enabled_action_numbers
          [ (S.View_only, "Disabled row");
            (S.Install_plugin, "Install plugin");
            (S.Back_to_plugins, "Back to plugins") ]
        = [ (1, "Install plugin"); (2, "Back to plugins") ]);
    ("plugins refresh preserves selected row position",
     S.refresh_selected_index ~index:1
       [ row "Airtable"; row "Notion"; row "Slack" ]
     = Some 1
     && S.refresh_selected_index ~index:5 [ row "Only" ] = Some 0
     && S.refresh_selected_index ~index:0 [] = None);
    ("plugins refresh installed counts after install",
     S.plugins_header [ row ~installed:true "A"; row "B" ]
     = "Installed 1 of 2 available plugins."
     && S.plugins_header
          [ row ~installed:true "A"; row ~installed:true "B" ]
        = "Installed 2 of 2 available plugins."
     && S.toggle_hint ~installed:true ~enabled:true
          ~tab_configured:false ~availability:S.Normal_availability
        = "Installed   Tab to disable; Enter view details");
    ("toggle keys preserve search and selection",
     S.toggle_decision ~key:S.Space_key ~installed:true
       ~search_active:false ~tab_configured:false
     = Some ()
     && S.enabled_after_toggle_result ~before:true (Ok (Some false))
        = false
     && S.toggle_result_applies ~tracked_id:"plugin-drive"
          ~result_id:"plugin-drive"
     && not
          (S.toggle_result_applies ~tracked_id:"plugin-drive"
             ~result_id:"plugin-calendar")
     && S.enabled_after_toggle_result ~before:true
          (Error "write failed")
        = true);
    ("tab configured hides toggle hint",
     S.toggle_hint ~installed:true ~enabled:true ~tab_configured:true
       ~availability:S.Normal_availability
     = "Installed   Press Enter to view plugin details"
     && S.toggle_decision ~key:S.Tab_key ~installed:true
          ~search_active:false ~tab_configured:true
        = None);
    ("space uninstalled does not start search",
     S.toggle_decision ~key:S.Space_key ~installed:false
       ~search_active:false ~tab_configured:false
     = None);
    ("space active search does not toggle installed",
     S.toggle_decision ~key:S.Space_key ~installed:true
       ~search_active:true ~tab_configured:false
     = None);
    ("search filters visible rows",
     names
       (S.filter_search ~query:"sla"
          [ row "Slack"; row "Calendar"; row "Drive" ])
     = [ "Slack" ]);
    ("search matches plugin descriptions",
     names
       (S.filter_search ~query:"document"
          [ row ~description:"Document storage" "Drive";
            row ~description:"Events" "Calendar" ])
     = [ "Drive" ]);
    ("installed tab filters and clears search",
     names
       (S.installed_tab_rows
          [ row ~installed:true "Calendar"; row "Slack" ])
     = [ "Calendar" ]
     && S.search_after_tab_switch = "");
    ("curated tab omits marketplace in rows",
     S.row_marketplace_suffix ~tab:S.Curated_marketplace
       (row "Calendar")
     = ""
     && S.row_marketplace_suffix ~tab:S.User_configured_git
          (row ~marketplace:"Repo" "Repo Plugin")
        = " · Repo");
    ("refresh preserves duplicate tab by path",
     S.duplicate_tab_label ~display_name:"Duplicate Marketplace"
       ~index:2 ~total:2
     = "Duplicate Marketplace (2/2).");
    ("search no matches backspace restores",
     S.search_status ~query:"zzz" [] = Some "no matches"
     && S.backspace_query "zzz" = "zz"
     && names
          (S.filter_search ~query:""
             [ row "Calendar"; row "Slack" ])
        = [ "Calendar"; "Slack" ]
     && S.search_status ~query:"" [ row "Calendar" ] = None);
    ("apps loading until final snapshot",
     S.connectors_loaded ~cache:S.Uninitialized ~partial:true
       (Ok [ app "notion" "Notion" ])
     = S.Uninitialized
     && S.apps_loading_message
        = "Loading installed and available apps..."
     && S.apps_header [ app "notion" "Notion"; app "linear" "Linear" ]
        = "Installed 2 of 2 available apps.");
    ("apps notification excludes inaccessible mentions",
     List.map
       (fun (a : S.app_row) -> a.app_name)
       (S.mention_apps
          [ app "google_drive" "Google Drive";
            app ~enabled:false "arabica_uae" "% Arabica UAE" ])
     = [ "Google Drive" ]
     && S.mention_apps [ app ~accessible:false "x" "Directory" ] = []);
    ("apps mentions revoke and reject stale account",
     S.mentions_after_disable = Some []
     && S.mention_refresh_force ~enabled:false = false
     && S.mention_refresh_force ~enabled:true = true
     && not
          (S.scope_reply_accepted ~current_generation:2
             ~reply_generation:1)
     && S.cache_after_account_change = S.Uninitialized
     && S.mentions_after_account_change = None);
    ("apps refresh failure keeps full snapshot",
     (let full = [ app "notion" "Notion"; app ~accessible:false "linear" "Linear" ] in
      S.connectors_loaded ~cache:(S.Ready full) ~partial:false
        (Error "failed to load apps")
      = S.Ready full
      && S.apps_header full = "Installed 1 of 2 available apps."));
    ("apps preserves selected across refresh",
     S.refresh_selected_app ~selected_id:"slack"
       [ app "notion" "Notion"; app "slack" "Slack" ]
     = Some "slack"
     && S.refresh_selected_app ~selected_id:"gone"
          [ app "notion" "Notion" ]
        = None);
    ("apps cached failure pending force refetch",
     S.pending_force_refetch_after_failure ~pending:true = false
     && S.prefetch_stays_in_flight ~in_flight:true);
    ("apps keeps full while partial loads",
     (let full = [ app "notion" "Notion"; app ~accessible:false "linear" "Linear" ] in
      S.connectors_loaded ~cache:(S.Ready full) ~partial:true
        (Ok [ app "hidden" "Hidden OpenAI" ])
      = S.Ready full));
    ("apps initial failure replaces loading generic",
     S.connectors_loaded ~cache:S.Loading_apps ~partial:false
       (Error "403 Forbidden")
     = S.Failed_apps
     && S.apps_failed_message = "Failed to load apps."
     && not (S.contains S.apps_failed_message "403"));
    ("apps failure without full falls back installed",
     S.connectors_fallback ~cache:S.Failed_apps
       ~installed:[ app "notion" "Notion" ]
     = S.Ready [ app "notion" "Notion" ]
     && S.apps_header [ app "notion" "Notion" ]
        = "Installed 1 of 1 available apps.");
    ("apps disabled status installed but disabled",
     S.app_selected_description (app ~enabled:false "a" "App")
     = "Installed · Disabled · Press Enter to open the app page"
     && S.app_enable_disable_hint (app "a" "App")
        = Some "enable/disable this app");
    ("apps refresh preserves toggled enabled",
     (match
        S.apply_toggled_enabled ~toggled:[ ("connector_1", false) ]
          [ app "connector_1" "App" ]
      with
      | [ r ] -> not r.app_enabled
      | _ -> false));
    ("apps not installed install only description",
     S.app_selected_description
       (app ~accessible:false "a" "App")
     = "Can be installed · Press Enter to open the app page to install"
     && S.app_enable_disable_hint (app ~accessible:false "a" "App")
        = None);
    ("experimental features popup items chords",
     (let items : S.feature_item list =
        [ { feature_key = "js_repl"; feature_name = "JavaScript REPL";
            feature_enabled = false; writable = true };
          { feature_key = "shell_tool"; feature_name = "Shell tool";
            feature_enabled = true; writable = true } ]
      in
      S.experimental_toggle_events ~saved:true items
      = [ ("js_repl", false); ("shell_tool", true) ]));
    ("experimental cancel discards toggle",
     S.experimental_toggle_events ~saved:false
       [ { feature_key = "js_repl";
           feature_name = "JavaScript REPL"; feature_enabled = true;
           writable = true } ]
     = []);
    ("experimental loading needs thread escape drops reply",
     S.experimental_open_decision ~has_thread:false
     = S.Experimental_needs_thread
     && S.experimental_open_decision ~has_thread:true
        = S.Experimental_loading
     && not S.experimental_reply_after_escape);
    ("experimental available popup features",
     S.experimental_open_decision ~has_thread:true
     = S.Experimental_loading);
    ("feature enable prompts emit enable events",
     S.feature_enable_event "Collab"
     = "EnableFeatureForNewThreads:Collab"
     && S.feature_enable_event "MemoryTool"
        = "EnableFeatureForNewThreads:MemoryTool");
    ("memories settings popup state",
     S.memories_header = "Choose how Codex uses"
     && S.memories_save ~confirmed:false
          ({ use_memories = true; generate_memories = false } : S.memories_settings)
        = None);
    ("memories reset confirmation escape returns",
     S.memories_reset_event ~confirmed:false = None
     && S.memories_header = "Choose how Codex uses");
    ("memories toggle saves on enter",
     S.memories_save ~confirmed:true
       ({ use_memories = true; generate_memories = true } : S.memories_settings)
     = Some ({ use_memories = true; generate_memories = true } : S.memories_settings));
    ("memories reset sends event on confirm",
     S.memories_reset_event ~confirmed:true = Some "ResetMemories");
    ("model selection popup picker models",
     List.map
       (fun (m : S.model_row) -> m.slug)
       (S.picker_models [ model "gpt-5.5" ])
     = [ "gpt-5.5" ]);
    ("model refresh rejects obsolete unusable",
     not
       (S.model_reply_applies ~request_current:false
          ~account_boundary:false
          (S.Reply_changed [ model "gpt-5.5" ]))
     && not
          (S.model_reply_applies ~request_current:true
             ~account_boundary:true
             (S.Reply_changed [ model "gpt-5.5" ]))
     && not
          (S.model_reply_applies ~request_current:true
             ~account_boundary:false S.Reply_error)
     && not
          (S.model_reply_applies ~request_current:true
             ~account_boundary:false S.Reply_empty)
     && not
          (S.model_reply_applies ~request_current:true
             ~account_boundary:false S.Reply_same)
     && S.model_reply_applies ~request_current:true
          ~account_boundary:false
          (S.Reply_changed [ model "gpt-5.5" ])
     && not (S.model_request_current_after_reply ~applied:false));
    ("model refreshes startup catalog",
     S.model_reply_applies ~request_current:true
       ~account_boundary:false
       (S.Reply_changed [ model "gpt-5.5"; model "codex-auto-test" ]));
    ("queued all models uses refreshed catalog",
     List.map
       (fun (m : S.model_row) -> m.slug)
       (S.picker_models [ model "gpt-5.5"; model "codex-auto-test" ])
     = [ "gpt-5.5"; "codex-auto-test" ]);
    ("model refresh preserves highlight by slug",
     S.highlight_after_refresh ~selected_slug:"gpt-5.6-terra"
       [ model "gpt-5.6-terra"; model "gpt-5.5" ]
     = "gpt-5.6-terra"
     && S.highlight_after_refresh ~selected_slug:"gpt-5.6-terra"
          [ model "gpt-5.5" ]
        = "gpt-5.5");
    ("model refresh service tier controls",
     S.service_tier_after_refresh ~tier:(Some "fast")
       [ model "gpt-5.5" ]
     = None
     && S.service_tier_after_refresh ~tier:(Some "fast")
          [ model ~tiers:[ "fast" ] "gpt-5.5" ]
        = Some "fast");
    ("model refresh preserves dismissal submenu",
     S.model_reply_applies ~request_current:true
       ~account_boundary:false
       (S.Reply_changed [ model "gpt-5.5" ])
     && S.escape_from_reasoning = "Select Model");
    ("model refresh dismisses empty choices",
     S.refresh_dismisses ~rows:[ model ~show:false "gpt-5.5" ]
     && S.empty_choices_message
        = "• No additional models are available right now.");
    ("skills menu default mentions shortcut",
     S.skills_menu_mentions_shortcut = "$");
    ("model picker hides show in picker false",
     List.map
       (fun (m : S.model_row) -> m.slug)
       (S.picker_models
          [ model "test-visible-model";
            model ~show:false "test-hidden-model" ])
     = [ "test-visible-model" ]);
    ("server overloaded does not switch models",
     not S.server_overloaded_switches_model);
    ("reasoning selection popup labels",
     List.map S.effort_label
       [ S.High; S.X_high; S.Max; S.Ultra; S.Persistent ]
     = [ "High"; "Extra high"; "Max"; "Ultra"; "Persistent" ]);
    ("advanced reasoning selection popup",
     S.is_advanced S.Ultra && S.is_advanced S.Max
     && not (S.is_advanced S.High));
    ("reasoning popup applies custom effort",
     S.custom_selection_event ~model:"gpt-5.5"
       (S.Custom "future")
     = `Apply_model_selection ("gpt-5.5", Some (S.Custom "future")));
    ("ultra warns high multi agent concurrency",
     S.ultra_warning_count ~max_threads:8 = 1);
    ("ultra skips warning below threshold",
     S.ultra_warning_count ~max_threads:7 = 0);
    ("max selection persists model selection",
     S.max_selection_event ~model:"gpt-5.5"
     = `Apply_model_selection ("gpt-5.5", Some S.Max));
    ("reasoning up shortcuts raise effort",
     S.shortcut_events ~popup_open:false
       ~supported:[ S.Low; S.Medium; S.High ] S.Medium 1
     = [ `Update_reasoning S.High ]
     && not S.shortcut_persists && not S.shortcut_updates_model);
    ("reasoning down shortcuts lower effort",
     S.shortcut_events ~popup_open:false
       ~supported:[ S.Low; S.Medium; S.High ] S.Medium (-1)
     = [ `Update_reasoning S.Low ]);
    ("reasoning shortcut clears armed quit",
     S.shortcut_clears_quit
     && S.shortcut_events ~popup_open:false
          ~supported:[ S.Medium; S.High ] S.Medium 1
        = [ `Update_reasoning S.High ]);
    ("reasoning shortcut ignored model popup open",
     S.shortcut_events ~popup_open:true
       ~supported:[ S.Medium; S.High ] S.Medium 1
     = []);
    ("reasoning up reaches max default and plan",
     S.step_effort
       ~supported:[ S.X_high; S.Max; S.Ultra ] S.X_high 1
     = Some S.Max);
    ("reasoning up never silently enters ultra",
     S.step_effort ~supported:[ S.Max; S.Ultra ] S.Max 1 = None
     && S.ultra_shortcut_notice "All models → gpt-5.5"
        = "• Ultra is available under /model → All models → \
           gpt-5.5 → More reasoning…");
    ("reasoning down leaves advanced effort",
     S.step_effort ~supported:[ S.X_high; S.Max; S.Ultra ] S.Ultra
       (-1)
     = Some S.Max
     && S.step_effort ~supported:[ S.X_high; S.Max ] S.Max (-1)
        = Some S.X_high);
    ("reasoning popup extra high with space",
     S.effort_label S.X_high = "Extra high");
    ("single reasoning option skips selection",
     S.reasoning_open_decision ~supported:[ S.High ]
     = S.Apply_effort_now S.High);
    ("advanced only requires explicit selection",
     S.reasoning_open_decision ~supported:[ S.Ultra ]
     = S.Open_advanced_picker);
    ("auto model advanced opens reasoning picker",
     S.reasoning_open_decision
       ~supported:[ S.Medium; S.High; S.Ultra ]
     = S.Open_reasoning_picker);
    ("feedback selection popup opens",
     S.feedback_destination ~mode:S.Embedded ~has_thread:true
       ~uploads_enabled:true ~local_app_server:true
     = Ok ());
    ("cloud feedback each disclosure before sharing",
     not (S.cloud_consent_can_share ~pages_rendered:2 ~pages_total:3)
     && S.cloud_consent_can_share ~pages_rendered:3 ~pages_total:3);
    ("feedback no destination stops before note",
     S.feedback_destination ~mode:S.Cloud ~has_thread:false
       ~uploads_enabled:true ~local_app_server:true
     = Error "• Open a Cloud thread to send feedback."
     && S.feedback_destination ~mode:S.Cloud ~has_thread:true
          ~uploads_enabled:false ~local_app_server:false
        = Error
            "• Feedback uploads are disabled, and saving a ZIP \
             requires a local app server."
     && S.feedback_destination ~mode:S.Remote ~has_thread:true
          ~uploads_enabled:false ~local_app_server:false
        = Error
            "• Feedback uploads are disabled, and saving a ZIP \
             requires a local app server.");
    ("feedback upload consent share pin note only",
     S.feedback_submit ~consent:S.Note_only ~share_target:None
     = (S.Note_only, None)
     && S.feedback_submit ~consent:S.Session_logs
          ~share_target:(Some "turn-1")
        = (S.Session_logs, Some "turn-1")
     && List.mem "auto-review-rollout-thread-1.jsonl"
          (S.feedback_consent_files ~rollout:"rollout.jsonl"
             ~auto_review_rollout:
               (Some "auto-review-rollout-thread-1.jsonl")
             ~windows_sandbox_log:true ~diagnostics:[]));
    ("feedback good result connectivity diagnostics file",
     List.mem S.connectivity_diagnostics_filename
       (S.feedback_consent_files ~rollout:"rollout.jsonl"
          ~auto_review_rollout:
            (Some "auto-review-rollout-thread-1.jsonl")
          ~windows_sandbox_log:false
          ~diagnostics:[ S.connectivity_diagnostics_filename ]));
    ("reasoning escape returns to model popup",
     S.reasoning_popup_title = "Select Reasoning Level"
     && S.escape_from_reasoning = "Select Model");
    ("account change dismisses app directory",
     S.cache_after_account_change = S.Uninitialized
     && S.mentions_after_account_change = None);
  ]
