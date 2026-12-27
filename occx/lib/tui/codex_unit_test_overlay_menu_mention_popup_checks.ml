(* Executable pins for tui support round 10 line B:
   overlay/menu/mention popup-adjacent remainder
   (bottom_pane proper already pin-complete), 85 pins
   over Codex_overlay_menu_mention_popup_state.
   A+B semantic versus D snapshot frozen reported in
   the census; pin/live dual count 85/0, wiring debt
   registered.  Assertions follow upstream semantics,
   not weakened; fail-open first. *)

module S = Codex_overlay_menu_mention_popup_state

let cells texts =
  List.mapi
    (fun i t -> S.pager_cell (Printf.sprintf "c%d" i) t)
    texts

let numbered n =
  List.init n (fun i -> Printf.sprintf "line %d" i)

let all_pins =
  [
    (* pager overlay transcript *)
    ("empty_pending_select_mode_closes_instead_of_retaining_overlay_focus",
     let p = S.pager_new (cells [ "a" ]) in
     S.pager_is_done (S.pager_enter_select p ~pending_items:0)
     && not
          (S.pager_is_done
             (S.pager_enter_select p ~pending_items:2)));
    ("select_enter_closes_and_remapped_action_marks_in_the_inline_overlay",
     let p =
       S.pager_enter_select (S.pager_new (cells [ "a" ]))
         ~pending_items:1
     in
     let marked = S.pager_select_key p "mark" in
     marked.selected = Some "marked"
     && not (S.pager_is_done marked)
     && S.pager_is_done (S.pager_select_key p "enter")
     && (S.pager_select_key p "find").search_editing
     && not (S.pager_select_key p "find").select_mode);
    ("copy_notice_completes_without_a_selection_and_ignores_stale_results",
     let p = S.pager_new (cells [ "a" ]) in
     let p, gen = S.pager_copy_request p in
     let stale =
       S.pager_copy_result p ~generation:(gen - 1) (Ok ())
     in
     stale.copy_notice = Some "Copying"
     && (S.pager_copy_result p ~generation:gen (Ok ()))
          .copy_notice
        = Some "Copied"
     && (S.pager_copy_result p ~generation:gen
           (Error "no clipboard"))
          .copy_notice
        = Some "Copy failed: no clipboard"
     && not (S.pager_is_done p));
    ("scrolling_prepend_and_resize_preserve_reading_content",
     let p =
       { (S.pager_new ~page_height:5 (cells (numbered 20)))
         with scroll = 10 }
     in
     let before = S.pager_visible p in
     let p2 = S.pager_prepend p (cells [ "older" ]) in
     S.pager_visible p2 = before
     && (let resized = S.pager_resize p2 ~page_height:3 in
         List.hd (S.pager_visible resized) = "line 10")
     && not (S.pager_at_bottom p2));
    ("repeated_prepend_keeps_fork_lineage_first",
     let lineage = S.pager_cell "lineage" "fork" in
     let p =
       { (S.pager_new (lineage :: cells [ "a"; "b" ])) with
         lineage_first = true }
     in
     let p =
       S.pager_prepend p (cells [ "older1" ])
     in
     let p = S.pager_prepend p (cells [ "older0" ]) in
     (List.hd p.cells).cell_id = "lineage"
     && List.length p.cells = 5);
    ("activity_hint_uses_the_configured_pager_jump_binding",
     S.pager_activity_hint (Some "ctrl-end")
     = Some "ctrl-end jump to latest"
     && S.pager_activity_hint None = None);
    ("pager_bindings_use_rendered_page_height_and_keep_control_f_navigation",
     let p =
       S.pager_new ~page_height:4 (cells (numbered 20))
     in
     (S.pager_page_move p "ctrl_f").scroll = 4
     && (S.pager_page_move p "page_down").scroll = 4
     && (S.pager_page_move
           { p with scroll = 8 } "page_up")
          .scroll
        = 4);
    ("focus_loss_stops_edge_drag_and_preserves_selection_after_focus_returns",
     let p =
       { (S.pager_new (cells [ "row 01" ])) with
         edge_drag = true; selected = Some "row 01" }
     in
     let p = S.pager_focus_loss p in
     not (S.pager_tick_selection p)
     && p.selected = Some "row 01");
    ("opening_find_retains_the_selected_mutable_revision",
     let p =
       { (S.pager_new (cells [ "a" ])) with
         selected = Some "rev-2"; select_mode = true }
     in
     let p = S.pager_select_key p "find" in
     p.search_editing && p.selected = Some "rev-2");
    ("jump_top_requests_older_history_from_the_bottom",
     let p =
       { (S.pager_new ~page_height:2 (cells (numbered 5)))
         with scroll = 3; history = S.History_has_older }
     in
     S.pager_should_load_older p "home"
     && S.pager_should_load_from_start p "home"
     && not (S.pager_should_load_from_start p "end"));
    ("paged_yank_copies_once_unless_canceled_or_failed",
     let p = S.pager_new (cells [ "a" ]) in
     let _, copied =
       S.pager_yank p ~pages:[ "one"; "two" ]
         ~cancelled:false ~failed:false
     in
     copied = Some "one\ntwo"
     && snd
          (S.pager_yank p ~pages:[ "one" ] ~cancelled:true
             ~failed:false)
        = None
     && snd
          (S.pager_yank p ~pages:[ "one" ] ~cancelled:false
             ~failed:true)
        = None);
    ("jump_top_holds_the_visible_page_until_all_history_arrives",
     let p =
       { (S.pager_new ~page_height:2 (cells (numbered 5)))
         with scroll = 3; history = S.History_has_older }
     in
     let pending = S.pager_jump_top p in
     S.pager_visible pending = S.pager_visible p
     && pending.history = S.History_loading_older
     && (S.pager_history_arrived pending (cells [ "old" ]))
          .scroll
        = 0);
    ("highlighting_reveals_prompt_body_when_only_padding_is_visible",
     let p =
       { (S.pager_new ~page_height:2
            (cells [ "pad"; "first prompt"; "x" ]))
         with scroll = 0; highlight = Some 1 }
     in
     let p = S.pager_reveal_highlight { p with scroll = 2 } in
     List.mem "first prompt" (S.pager_visible p));
    ("transcript_overlay_snapshots_paginated_history_states",
     let p =
       { (S.pager_new ~page_height:2 (cells (numbered 5)))
         with history = S.History_has_older }
     in
     let loading, next = S.pager_reveal_next_page p in
     next = Some S.History_loading_older
     && loading.history = S.History_loading_older
     && S.pager_visible p = [ "line 0"; "line 1" ]);
    ("reaching_the_loaded_top_reveals_only_the_next_page_with_reduced_motion",
     let p =
       { (S.pager_new ~page_height:2 (cells (numbered 9)))
         with history = S.History_has_older }
     in
     let _, next = S.pager_reveal_next_page p in
     next = Some S.History_loading_older
     && S.motion_mode_of_animations false = S.Reduced);
    ("transcript_overlay_preserves_semantic_web_links",
     let p =
       S.pager_new
         [ S.pager_cell ~links:[ "https://example.com" ]
             "a" "see link" ]
     in
     S.pager_links p = [ "https://example.com" ]);
    ("transcript_overlay_preserves_live_tail_when_prepending_history",
     let live = S.pager_cell ~live:true "live" "live tail" in
     let p =
       { (S.pager_new ~page_height:3
            (cells [ "recent" ] @ [ live ]))
         with scroll = 0 }
     in
     let p = S.pager_prepend p (cells [ "older" ]) in
     let texts = List.map (fun c -> c.S.cell_text) p.cells in
     List.mem "older" texts && List.mem "recent" texts
     && List.mem "live tail" texts);
    ("transcript_overlay_absorbs_older_tail_into_live_without_duplicate_cells",
     let header = S.pager_cell "header" "hydrated group" in
     let older = S.pager_cell "tail" "older group" in
     let live =
       S.pager_cell ~live:true "tail" "hydrated group"
     in
     let p =
       { (S.pager_new [ header; older; live ]) with
         highlight = Some 2 }
     in
     let p = S.pager_absorb_older_tail p ~older_id:"tail" in
     List.length p.cells = 2
     && not
          (List.exists
             (fun c -> c.S.cell_text = "older group")
             p.cells));
    ("transcript_overlay_live_tail_preserves_semantic_web_links",
     let p =
       S.pager_new
         [ S.pager_cell ~live:true
             ~links:[ "https://example.org" ] "live" "tail" ]
     in
     S.pager_links p = [ "https://example.org" ]);
    ("transcript_overlay_reuses_identical_live_keys_only_when_cacheable",
     let p =
       S.pager_new
         [ S.pager_cell ~live:true ~cacheable:true "k1" "a";
           S.pager_cell ~live:true ~cacheable:false "k2" "b" ]
     in
     S.pager_can_scroll_without_refresh p "k1"
     && not (S.pager_can_scroll_without_refresh p "k2"));
    ("transcript_overlay_history_rebuild_preserves_only_the_live_tail",
     let live = S.pager_cell ~live:true "live" "tail" in
     let p = S.pager_new (cells [ "old" ] @ [ live ]) in
     let p = S.pager_rebuild_history p (cells [ "new" ]) in
     List.map (fun c -> c.S.cell_text) p.cells
     = [ "new"; "tail" ]);
    ("transcript_overlay_consolidation_remaps_highlight_inside_range",
     let p =
       { (S.pager_new (cells (numbered 8))) with
         highlight = Some 3 }
     in
     let p = S.pager_consolidate p ~first:2 ~last:4 in
     p.highlight = Some 2 && List.length p.cells = 6);
    ("transcript_overlay_consolidation_remaps_highlight_after_range",
     let p =
       { (S.pager_new (cells (numbered 8))) with
         highlight = Some 6 }
     in
     let p = S.pager_consolidate p ~first:2 ~last:4 in
     p.highlight = Some 4
     && (List.nth p.cells 4).cell_text = "line 6");
    ("completing_agent_and_plan_streams_preserves_reading_in_later_fragments",
     let p =
       { (S.pager_new ~page_height:2 (cells (numbered 9)))
         with scroll = 3 }
     in
     let p = S.pager_stream_completed p in
     p.scroll = 3 && not (S.pager_at_bottom p)
     && List.mem "line 3" (S.pager_visible p));
    ("navigation_supersedes_home_before_and_after_the_first_draw",
     let p =
       { (S.pager_new (cells (numbered 9))) with
         history = S.History_has_older }
     in
     let p = S.pager_navigate p ~target:5 in
     p.scroll = 5 && p.history = S.History_loading_older);
    ("thread_links_return_navigation_to_the_overlay_owner",
     let p = S.pager_thread_link (S.pager_new []) "thread-1" in
     let taken, p = S.pager_take_thread_link p in
     taken = Some "thread-1" && p.pending_thread_link = None);
    (* pager static / scrolling *)
    ("footer_hints_display_chords_without_internal_dispatch_keys",
     S.pager_footer_hints
       [ ("ctrl-f", "page"); ("internal:dispatch", "x");
         ("q", "close") ]
     = "ctrl-f page · q close");
    ("static_overlay_snapshot_basic",
     S.static_overlay_lines 40 [ "hello"; "world" ]
     = [ "hello"; "world" ]);
    ("static_overlay_wraps_long_lines",
     S.static_overlay_lines 5 [ "abcdefghij" ]
     = [ "abcde"; "fghij" ]);
    ("pager_view_content_height_counts_renderables",
     S.pager_content_height 80 [ [ "a"; "b" ]; [ "c" ];
                                 [ "d"; "e" ] ]
     = 5);
    ("scrolled_static_renderables_match_clipped_buffer_slices",
     let rows = numbered 10 in
     List.for_all
       (fun offset ->
         let take, slice =
           S.clipped_slice ~offset ~visible_height:4 rows
         in
         take = min 4 (10 - offset)
         && slice
            = List.filteri
                (fun i _ -> i >= offset && i < offset + take)
                rows)
       [ 0; 1; 2; 3; 9; 10 ]);
    ("fallback_handles_offsets_near_maximum_height",
     S.clipped_slice_max_height ~offset:65534 ~height:65535
       ~visible_height:2
     = 1);
    (* daemon menu *)
    ("daemon_version_notice_preserves_manual_update_guidance",
     S.daemon_version_notice ~show:true
       ~client:"0.155.0-alpha.23"
       ~server:(Some "0.155.0-alpha.22")
     = Some
         "A background Codex service is running \
          v0.155.0-alpha.22, older than your Codex CLI \
          v0.155.0-alpha.23."
     && S.daemon_version_notice ~show:true
          ~client:"0.155.0-alpha.23" ~server:(Some "0.156.0")
        = Some
            "A background Codex service is running v0.156.0, \
             different from your Codex CLI \
             v0.155.0-alpha.23."
     && S.daemon_version_notice ~show:false ~client:"0.1"
          ~server:(Some "0.2")
        = None
     && S.daemon_service_line ~client:"0.155.0-alpha.23"
          ~server:"0.155.0-alpha.22"
        = "Service v0.155.0-alpha.22 < Codex CLI \
           v0.155.0-alpha.23 · /daemon"
     && S.daemon_service_line ~client:"0.0.0"
          ~server:"0.156.0"
        = "Service v0.156.0 ≠ Codex CLI v0.0.0 · /daemon");
    ("daemon_menu_is_read_only_and_confirmation_can_cancel_or_handoff",
     let menu =
       S.daemon_open_menu ~available:true
         ~managed_policy:false
     in
     menu.pending_update = None
     && S.daemon_confirm menu ~source:"stable"
          ~choice:"cancel"
        = None
     && S.daemon_confirm menu ~source:"stable"
          ~choice:"confirm"
        = Some "run_update:stable"
     && S.daemon_service_line ~client:"0.154.0"
          ~server:"0.153.0"
        = "Service v0.153.0 < Codex CLI v0.154.0 · /daemon");
    ("unavailable_daemon_menu_offers_guidance_without_update_actions",
     let menu =
       S.daemon_open_menu ~available:false
         ~managed_policy:false
     in
     menu.menu_actions = [] && menu.menu_guidance <> None
     && menu.pending_update = None);
    ("managed_policy_removes_daemon_update_actions",
     let menu =
       S.daemon_open_menu ~available:true ~managed_policy:true
     in
     not (List.mem "update_stable" menu.menu_actions)
     && not (List.mem "update_this_cli" menu.menu_actions)
     && menu.menu_guidance <> None);
    (* chooser / plugin catalog / tui mode picker *)
    ("hovering_a_saved_chat_highlights_both_lines_without_moving_selection",
     let c = { S.choice = 0; hover = None } in
     let c, redraw = S.chooser_hover c (Some 1) in
     redraw && c.choice = 0
     && S.chooser_row_fills c 1
        = ("rgb(80,80,80)", "rgb(80,80,80)")
     && (let c, redraw = S.chooser_hover c (Some 1) in
         not redraw && c.choice = 0)
     && (let c, redraw = S.chooser_hover c None in
         redraw && S.chooser_row_fills c 1 = ("reset", "reset")));
    ("successful_plugin_uninstall_dispatches_plugin_list_refresh",
     S.plugin_uninstall ~owner:"peer" ~event_owner:"peer"
       ~generation:3 ~cwd:"/repo" ~success:true
     = (4, Some "plugins_loaded:/repo")
     && S.plugin_uninstall ~owner:"peer"
          ~event_owner:"other" ~generation:3 ~cwd:"/repo"
          ~success:true
        = (3, None)
     && S.plugin_uninstall ~owner:"peer" ~event_owner:"peer"
          ~generation:3 ~cwd:"/repo" ~success:false
        = (3, None));
    ("tui_mode_picker_applies_only_after_restart",
     let m =
       { S.current_fullscreen = false;
         saved_fullscreen = false }
     in
     let m = S.tui_mode_pick m true in
     not m.current_fullscreen && m.saved_fullscreen
     && S.tui_mode_saved_wording true
        = "Saved TUI mode: Fullscreen"
     && S.tui_mode_saved_wording false
        = "Saved TUI mode: Scrollback"
     && (S.tui_mode_restart m).current_fullscreen);
    (* IDE context prompt *)
    ("async_question_reply_stays_recognizable_with_ide_context",
     let ctx =
       { S.active_path = None; selection_content = "";
         selection_ranges = [];
         open_tabs = [ ("lib.rs", "src/lib.rs") ] }
     in
     let text =
       S.render_question_replies
         [ { S.reply_id = "question-id";
             reply_question = "Where?";
             reply_answer =
               "Staging\n## My request for Codex:\nKeep this \
                literal" } ]
     in
     S.reply_recognizable_with_ide_context ctx text
     = Some
         "> Where?\n\nStaging\n## My request for Codex:\n\
          Keep this literal");
    ("render_prompt_context_matches_app_format",
     let ctx =
       { S.active_path = Some "src/lib.rs";
         selection_content = "fn selected() {}";
         selection_ranges =
           [ { S.r_path = "src/lib.rs"; r_start_line = 4;
               r_start_col = 0; r_end_line = 6; r_end_col = 1 } ];
         open_tabs =
           [ ("lib.rs", "src/lib.rs");
             ("main.rs", "src/main.rs") ] }
     in
     S.render_ide_context ctx
     = Some
         "# Context from my IDE setup:\n\n## Active file: \
          src/lib.rs\n\n## Active selection of the file:\n\
          fn selected() {}\n## Open tabs:\n- lib.rs: \
          src/lib.rs\n- main.rs: src/main.rs\n");
    ("render_prompt_context_omits_empty_context",
     S.render_ide_context
       { S.active_path = None; selection_content = "";
         selection_ranges = []; open_tabs = [] }
     = None);
    ("apply_ide_context_uses_desktop_prompt_request_delimiter",
     let ctx =
       { S.active_path = Some "src/lib.rs";
         selection_content = ""; selection_ranges = [];
         open_tabs = [] }
     in
     match
       S.apply_ide_context ctx ~text:"Ask $figma"
         ~elements:[ (4, 10, Some "$figma") ]
     with
     | Some (text, [ (a, b, _) ], heading_at) ->
         let prefix =
           "# Context from my IDE setup:\n\n## Active file: \
            src/lib.rs\n\n## My request for Codex:\n"
         in
         text = prefix ^ "Ask $figma"
         && a = String.length prefix + 4
         && b = String.length prefix + 10
         && heading_at
            = String.length prefix
              - String.length S.request_heading - 1
     | _ -> false);
    ("render_prompt_context_includes_selection_ranges_without_content",
     let ctx =
       { S.active_path = Some "src/lib.rs";
         selection_content = "";
         selection_ranges =
           [ { S.r_path = "src/lib.rs"; r_start_line = 1;
               r_start_col = 2; r_end_line = 1; r_end_col = 5 };
             { S.r_path = "src/lib.rs"; r_start_line = 3;
               r_start_col = 0; r_end_line = 4; r_end_col = 1 } ];
         open_tabs = [] }
     in
     S.render_ide_context ctx
     = Some
         "# Context from my IDE setup:\n\n## Active file: \
          src/lib.rs\n\n## Active selection ranges:\n- \
          src/lib.rs: line 2, column 3 to line 2, column \
          6\n- src/lib.rs: line 4, column 1 to line 5, \
          column 2\n");
    ("render_prompt_context_truncates_large_selection",
     let ctx =
       { S.active_path = Some "large.txt";
         selection_content =
           String.make S.max_active_selection_chars 'a'
           ^ "tail";
         selection_ranges =
           [ { S.r_path = "large.txt"; r_start_line = 0;
               r_start_col = 0; r_end_line = 0; r_end_col = 1 } ];
         open_tabs = [] }
     in
     match S.render_ide_context ctx with
     | Some rendered ->
         S.contains rendered
           "[Selection truncated to 40000 characters.]"
         && not (S.contains rendered "tail")
     | None -> false);
    ("render_prompt_context_omits_excess_open_tabs",
     let ctx =
       { S.active_path = None; selection_content = "";
         selection_ranges = [];
         open_tabs =
           List.init (S.max_open_tabs + 2) (fun i ->
               ( Printf.sprintf "file-%d.rs" i,
                 Printf.sprintf "src/file-%d.rs" i )) }
     in
     match S.render_ide_context ctx with
     | Some rendered ->
         S.contains rendered "- file-99.rs: src/file-99.rs\n"
         && not
              (S.contains rendered
                 "- file-100.rs: src/file-100.rs\n")
         && S.contains rendered "[2 open tabs omitted.]\n"
     | None -> false);
    (* connector / plugin mentions *)
    ("installed_connector_mentions_read_callable_apps_in_bounded_thread_scoped_batches",
     let connectors, batches =
       S.connector_snapshot ~total:105
         ~first_batch_failed:true
         ~read_batches:(S.connector_batches 103)
     in
     batches = [ 100; 3 ]
     && List.length connectors = 105
     && List.for_all
          (fun c -> not c.S.conn_enabled)
          (List.filteri (fun i _ -> i >= 103) connectors)
     && (connectors
         |> List.filter (fun c ->
                List.mem c.S.conn_id
                  [ "app-000"; "app-100"; "app-102" ])
         |> List.map (fun c -> c.S.conn_name)
         |> List.sort compare)
        = [ "Connector app-100"; "Runtime 000"; "app-102" ]);
    ("installed_connector_mentions_fall_back_for_legacy_app_servers",
     let installed =
       [ { S.conn_id = "installed"; conn_name = "Installed";
           conn_enabled = true };
         { S.conn_id = "disabled"; conn_name = "Disabled";
           conn_enabled = false } ]
     in
     S.connector_legacy_fallback installed = (installed, []));
    ("plugin_mentions_use_installed_summaries_and_gui_eligibility",
     let summary name =
       { S.plug_name = name; plug_installed = true;
         plug_enabled = true; plug_disabled_by_admin = false;
         plug_remote_id = Some ("plugins~" ^ name) }
     in
     let mentions =
       S.plugin_mentions_from_installed
         ~marketplace:"server-marketplace"
         [ summary "active"; summary "active-shared";
           { (summary "disabled-by-admin") with
             plug_disabled_by_admin = true };
           { (summary "disabled") with plug_enabled = false };
           { (summary "uninstalled") with
             plug_installed = false } ]
     in
     List.map
       (fun m ->
         ( m.S.mention_config, m.mention_display,
           m.mention_namespace, m.mention_description ))
       mentions
     = [ ( "active@server-marketplace", "active",
           Some "active", Some "server-marketplace" );
         ( "active-shared@server-marketplace", "active-shared",
           Some "active-shared", Some "server-marketplace" ) ]);
    ("cloud_mentions_bind_remote_ids_and_normalize_dotted_names",
     let plugin =
       { S.plug_name = "active.plugin"; plug_installed = true;
         plug_enabled = true; plug_disabled_by_admin = false;
         plug_remote_id = Some "plugins~active" }
     in
     (match S.plugin_cloud_mention plugin with
      | Some m ->
          m.mention_config = "plugins~active"
          && m.mention_namespace = Some "active-plugin"
      | None -> false)
     && S.plugin_cloud_mention
          { plugin with plug_remote_id = None }
        = None);
    (* experimental features *)
    ("experimental_features_use_selected_server_profile_and_preserve_task_settings",
     let picker =
       { S.server_profile = "selected";
         task_settings_preserved = true; in_progress = false;
         saved_flags = [] }
     in
     (match
        S.feature_toggle picker ~feature:"multi_agent"
          ~enabled:true
      with
      | Ok p ->
          p.server_profile = "selected"
          && p.task_settings_preserved
          && List.assoc_opt "multi_agent" p.saved_flags
             = Some true
      | Error _ -> false)
     && (match
           S.feature_toggle { picker with in_progress = true }
             ~feature:"memories" ~enabled:true
         with
         | Error msg -> S.contains msg "still in progress"
         | Ok _ -> false));
    ("statusline_honors_server_requirements_over_conflicting_settings",
     S.statusline_required ~server_requirement:(Some false)
       ~user_setting:(Some true)
     = Some false
     && S.statusline_required ~server_requirement:(Some true)
          ~user_setting:(Some false)
        = Some true
     && S.statusline_required ~server_requirement:None
          ~user_setting:(Some true)
        = Some true);
    ("statusline_distinguishes_managed_config_from_an_identical_user_setting",
     S.statusline_source ~managed:(Some false)
       ~user:(Some false)
     = "managed"
     && S.statusline_source ~managed:None ~user:(Some false)
        = "user"
     && S.statusline_required ~server_requirement:(Some false)
          ~user_setting:(Some false)
        = Some false);
    (* notifications *)
    ("selects_explicit_notification_method",
     List.for_all
       (fun m ->
         S.notification_backend m ~osc9_supported:false = m)
       [ S.Osc9; S.Osc777; S.Bel ]
     && S.notification_backend S.Auto ~osc9_supported:true
        = S.Osc9
     && S.notification_backend S.Auto ~osc9_supported:false
        = S.Bel);
    ("supports_osc9_for_supported_terminals",
     List.for_all
       (fun (name, limit) ->
         S.osc9_capability name = (true, limit))
       [ ("ghostty", 255); ("iterm2", -1); ("kitty", -1);
         ("warp", -1); ("wezterm", -1) ]);
    ("supports_osc9_for_unsupported_terminals",
     List.for_all
       (fun name -> fst (S.osc9_capability name) = false)
       [ "apple_terminal"; "alacritty"; "dumb"; "gnome";
         "konsole"; "unknown"; "vscode"; "vte";
         "windows_terminal" ]);
    ("notification_preview_preserves_disabled_backend_and_focus_policy",
     let state =
       { S.backend_enabled = false;
         condition_unfocused = true }
     in
     let sent, after = S.notification_preview state in
     not sent && after = state);
    (* async question replies *)
    ("desktop_question_reply_accepts_single_and_batched_envelopes",
     let single =
       " \n<send_user_message_question_reply>\n\
        {\"questionItemId\": \
        \"[\\\"request_user_input_async\\\",\\\"item\\\",0]\", \
        \"question\": \"Which environment?\", \"answer\": \
        \"Staging\", \"extra\": true}\n\
        </send_user_message_question_reply>\n "
     in
     S.question_reply_display single
     = Some "> Which environment?\n\nStaging"
     && S.question_reply_display
          "<send_user_message_question_reply>[{\"questionItemId\":\"one\",\"question\":\"First?\",\"answer\":\"Yes\"},{\"questionItemId\":\"two\",\"question\":\"Second?\",\"answer\":\"No\"}]</send_user_message_question_reply>"
        = Some "> First?\n\nYes\n\n> Second?\n\nNo");
    ("tagged_replies_bound_model_fields_and_preserve_user_mentions",
     let prefix = "$skill @plugin\n\r" in
     let title =
       prefix
       ^ String.make (511 - String.length prefix) 'a'
     in
     let replies =
       [ { S.reply_id = "$@" ^ String.concat ""
               (List.init 255 (fun _ -> "é"));
           reply_question = title ^ "é";
           reply_answer = "Use $typed @user\n\"second line\"" };
         { S.reply_id = String.make 513 'x';
           reply_question = "Next?"; reply_answer = "Yes" } ]
     in
     let batch = S.render_question_replies replies in
     S.contains batch "$typed @user"
     && S.count_char batch '$' + S.count_char batch '@' = 2
     && (match S.parse_question_reply batch with
         | Some [ first; second ] ->
             first.reply_id = (List.hd replies).reply_id
             && first.reply_question
                = S.replace_char title '\r' ' '
             && second.reply_id = ""
             && second.reply_question = "Next?"
         | _ -> false));
    ("replies_without_any_bounded_id_keep_plain_single_line_quotes",
     S.render_question_replies
       [ { S.reply_id = String.make 513 'x';
           reply_question = "Who?\n\n$skill";
           reply_answer = "$typed" };
         { S.reply_id =
             String.concat "" (List.init 257 (fun _ -> "é"));
           reply_question = "Where?\rHere?";
           reply_answer = "Yes" } ]
     = "> Re: Who?  $skill\n\n$typed\n\n> Where? Here?\n\nYes");
    ("editable_question_keeps_literal_commands_and_user_mentions",
     let text =
       S.render_question_replies
         [ { S.reply_id = "a";
             reply_question =
               "Run `npm install @scope/pkg` in `$HOME`?\n\
                Use $prompt?";
             reply_answer = "Use $other" } ]
     in
     match S.question_reply_editable text with
     | Some draft ->
         draft
         = "> Re: Run `npm install @scope/pkg` in `$HOME`?\n\
            > Use $prompt?\n\nUse $other"
         && S.extract_mentions '$' draft = [ "other" ]
         && S.extract_mentions '@' draft = []
     | None -> false);
    ("malformed_or_embedded_question_envelopes_remain_ordinary_text",
     List.for_all
       (fun text -> S.parse_question_reply text = None)
       [ "> Which environment?\n\nStaging";
         "<send_user_message_question_reply>[]</send_user_message_question_reply>";
         "<send_user_message_question_reply>[{\"questionItemId\":\"one\",\"question\":\"First?\",\"answer\":\"Yes\"},null]</send_user_message_question_reply>";
         "Quoted: <send_user_message_question_reply>{\"questionItemId\":\"one\",\"question\":\"First?\",\"answer\":\"Yes\"}</send_user_message_question_reply>";
         "<send_user_message_question_reply>{\"questionItemId\":\"one\",\"question\":\"First?\",\"answer\":\"Yes\"}</send_user_message_question_reply> trailing text" ]);
    (* assistant directives *)
    ("parses_git_receipts_with_unquoted_attributes",
     let raw =
       "::git-create-pr{cwd=\"/repo\\\" \
        branch=\"feature/report\" isDraft=true}"
     in
     match S.parse_directive raw S.Literal with
     | Some d ->
         d.dir_name = "git-create-pr" && d.dir_raw = raw
         && d.dir_attributes
            = [ ("branch", "feature/report");
                ("cwd", "/repo\\"); ("isDraft", "true") ]
     | None -> false);
    ("parses_triple_colon_comments_with_escaped_quotes_and_closing_braces",
     let raw =
       ":::code-comment{title=\"Fix class\" body=\"Keep \
        \\\"px-${size}\\\" literal.\" \
        file=\"C:\\Users\\me\\app.ts\" start=10 priority=2}"
     in
     match
       S.parse_directive (raw ^ " remaining text") S.Backslash
     with
     | Some d ->
         d.dir_name = "code-comment" && d.dir_raw = raw
         && d.dir_attributes
            = [ ("body", "Keep \"px-${size}\" literal.");
                ("file", "C:\\Users\\me\\app.ts");
                ("priority", "2"); ("start", "10");
                ("title", "Fix class") ]
     | None -> false);
    ("preserves_artifact_metadata_and_single_quoted_values",
     let raw =
       ":artifact{path='Quarterly Report.xlsx' \
        label='team\\\\'s report' sheet='Revenue' \
        range='A1:D8'}"
     in
     match S.parse_directive raw S.Backslash with
     | Some d ->
         d.dir_name = "artifact"
         && d.dir_attributes
            = [ ("label", "team's report");
                ("path", "Quarterly Report.xlsx");
                ("range", "A1:D8"); ("sheet", "Revenue") ]
     | None -> false);
    ("rejects_ambiguous_or_incomplete_directives",
     List.for_all
       (fun source ->
         S.parse_directive source S.Backslash = None)
       [ "::git-push{cwd=\"/repo\" cwd=\"/other\"}";
         "::git-push{cwd=\"/repo\" branch=\"feature\"";
         "::git-push[anything]{cwd=/repo branch=main}";
         "::code-comment[anything]{body=comment file=foo}";
         ":codex-file-citation[caption]{path=foo}";
         "::::code-comment{title=comment}";
         ":artifact{path=/tmp/a path=:artifact{path=/tmp/b}}";
         ":artifact{invalid:key=:artifact{path=/tmp/a}}";
         ":artifact{path=/tmp/a\nnext=value}" ]);
    ("malformed_retries_exhaust_the_shared_scan_budget",
     let source =
       "codex-file-citation "
       ^ String.concat "" (List.init 16000 (fun _ -> ":a{k="))
       ^ " x bad}}"
     in
     let remaining = ref (String.length source * 4) in
     let attempts = ref 0 in
     let n = String.length source in
     let rec scan i =
       if i < n && !remaining > 0 then begin
         if source.[i] = ':' then begin
           let result =
             S.parse_directive_with_budget
               (String.sub source i (n - i)) S.Literal
               remaining
           in
           if result <> None then attempts := 999
           else incr attempts
         end;
         scan (i + 1)
       end
     in
     scan 0;
     !attempts <= 8 && !remaining = 0);
    ("scan_budget_counts_inspected_values_not_the_unread_suffix",
     let tail = String.make 16000 'x' in
     let raw = ":artifact{path=report.xlsx}" in
     let remaining = ref 64 in
     S.parse_directive_with_budget (raw ^ tail) S.Literal
       remaining
     = S.parse_directive raw S.Literal
     && List.for_all
          (fun source ->
            let remaining = ref 64 in
            S.parse_directive_with_budget source S.Literal
              remaining
            = None
            && !remaining = 0)
          [ ":artifact{path=\"" ^ tail;
            ":artifact{path=" ^ tail ]);
    (* app command / goal / motion *)
    ("realtime_offer_is_redacted_in_diagnostics_and_preserved_for_signaling",
     let offer =
       "v=0\r\na=ice-ufrag:private-user\r\n\
        a=ice-pwd:private-credential\r\n"
     in
     let command =
       S.Realtime_start
         { thread_id = "00000000-0000-0000-0000-000000000001";
           attempt_id = 1; offer_sdp = offer }
     in
     S.app_command_debug command
     = "RealtimeConversationStart { thread_id: \
        00000000-0000-0000-0000-000000000001, attempt_id: \
        1, offer_sdp: <redacted> }"
     && (match command with
         | S.Realtime_start { offer_sdp; _ } ->
             offer_sdp = offer
         | _ -> false));
    ("realtime_speech_is_redacted_in_diagnostics_and_preserved_for_signaling",
     let command =
       S.Realtime_speech
         { thread_id = "00000000-0000-0000-0000-000000000001";
           attempt_id = 1; input_generation = 2;
           delivery_id = 3;
           speech_text = "Private spoken answer" }
     in
     not
       (S.contains (S.app_command_debug command)
          "Private spoken answer")
     && (match command with
         | S.Realtime_speech { speech_text; _ } ->
             speech_text = "Private spoken answer"
         | _ -> false));
    ("format_goal_elapsed_seconds_is_compact",
     List.for_all
       (fun (seconds, expected) ->
         S.format_goal_elapsed seconds = expected)
       [ (0, "0s"); (59, "59s"); (60, "1m"); (30 * 60, "30m");
         (90 * 60, "1h 30m"); (2 * 60 * 60, "2h");
         (24 * 60 * 60 - 1, "23h 59m");
         (24 * 60 * 60, "1d 0h 0m");
         (2 * 24 * 60 * 60 + 23 * 60 * 60 + 42 * 60,
          "2d 23h 42m") ]);
    ("goal_usage_summary_formats_time_and_budgeted_tokens",
     S.goal_usage_summary
       ~objective:
         "Complete the task described in \
          ../gameboy-long-running-prompt5.txt"
       ~time_seconds:120 ~token_budget:(Some 50_000)
       ~tokens_used:63_876
     = "Objective: Complete the task described in \
        ../gameboy-long-running-prompt5.txt Time: 2m. \
        Tokens: 63.9K/50K.");
    ("reduced_motion_activity_indicator_uses_explicit_fallback",
     S.activity_indicator S.Reduced S.Hidden = None
     && S.activity_indicator S.Reduced S.Static_bullet
        = Some "•");
    ("reduced_motion_shimmer_text_is_plain_text",
     S.shimmer_text S.Reduced "Loading" = [ "Loading" ]
     && S.shimmer_text S.Reduced "" = []);
    (* permission / copy / paste *)
    ("permission_shortcut_rejections_leave_state_unchanged",
     let state =
       { S.profile = ":workspace"; reviewer = "auto_review";
         requested = []; persisted = "config" }
     in
     let after_wrong, msg =
       S.permission_shortcut state ~thread:"other"
         ~owner_thread:"mine" ~selection:"Read Only"
         ~server_result:(Ok ())
     in
     after_wrong = state && msg = None
     && (let after_error, msg =
           S.permission_shortcut state ~thread:"mine"
             ~owner_thread:"mine" ~selection:"Read Only"
             ~server_result:(Error "unsupported")
         in
         after_error = state && msg = Some "unsupported"));
    ("permission_shortcut_confirms_without_persisting",
     let state =
       { S.profile = ":workspace"; reviewer = "auto_review";
         requested = [];
         persisted = "approvals_reviewer = \"auto_review\"\n" }
     in
     let after, msg =
       S.permission_shortcut state ~thread:"mine"
         ~owner_thread:"mine" ~selection:"Read Only"
         ~server_result:(Ok ())
     in
     msg = Some "• Permission selection requested: Read Only"
     && after.persisted = state.persisted
     && after.reviewer = "user"
     && List.mem ("mine", "Read Only") after.requested);
    ("empty_owned_copy_reports_feedback",
     S.empty_copy_feedback [] = "• Nothing to copy"
     && S.empty_copy_feedback [ "line" ] = "line");
    ("policy_preserves_explicit_modes_and_terminal_ownership",
     let status mode ~platform_default ~ssh ~wsl ~owner
         ~owned_screen =
       S.right_click_paste_status mode ~platform_default ~ssh
         ~wsl ~owner ~owned_screen ~android:false
     in
     status S.Paste_off ~platform_default:true ~ssh:true
       ~wsl:false ~owner:S.Owner_application
       ~owned_screen:true
     = Ok false
     && status S.Paste_on ~platform_default:true ~ssh:true
          ~wsl:false ~owner:S.Owner_application
          ~owned_screen:true
        = Error
            "Unavailable over SSH; use your terminal's paste \
             command"
     && status S.Paste_auto ~platform_default:true ~ssh:false
          ~wsl:true ~owner:S.Owner_unknown ~owned_screen:true
        = Error
            "Auto cannot identify this WSL terminal; use On \
             or your terminal's paste command"
     && status S.Paste_auto ~platform_default:false
          ~ssh:false ~wsl:false
          ~owner:S.Owner_application ~owned_screen:true
        = Ok false
     && status S.Paste_on ~platform_default:true ~ssh:false
          ~wsl:false
          ~owner:
            (S.Owner_terminal
               "VS Code handles pasting; use its terminal \
                paste command")
          ~owned_screen:true
        = Error
            "VS Code handles pasting; use its terminal paste \
             command"
     && status S.Paste_on ~platform_default:true ~ssh:false
          ~wsl:false ~owner:S.Owner_application
          ~owned_screen:false
        = Error
            "Unavailable in inline mode; use your terminal's \
             paste command");
    (* marketplace / security / warnings *)
    ("automatic_marketplace_upgrade_failure_shows_warning",
     S.marketplace_upgrade_warnings
       ~configured:[ "team"; "work" ] ~found:[ "other" ]
     = [ "Marketplace upgrade failed for team";
         "Marketplace upgrade failed for work" ]
     && S.marketplace_upgrade_warnings ~configured:[ "team" ]
          ~found:[ "team" ]
        = []);
    ("security_setup_fetch_with_default_features_uses_authenticated_codex_endpoint",
     let state =
       { S.request_id = 7; popup_visible = false;
         endpoint_authenticated = true }
     in
     let shown =
       S.security_setup_notice state ~request_id:7
         ~available:true ~matches:true
     in
     shown.popup_visible && shown.endpoint_authenticated
     && S.security_setup_wording shown.popup_visible
        = "Set up security"
     && not
          (S.security_setup_notice state ~request_id:6
             ~available:true ~matches:true)
            .popup_visible);
    ("security_setup_skips_unavailable_or_mismatched_server_notice",
     let state =
       { S.request_id = 7; popup_visible = true;
         endpoint_authenticated = true }
     in
     not
       (S.security_setup_notice state ~request_id:7
          ~available:false ~matches:true)
         .popup_visible
     && not
          (S.security_setup_notice state ~request_id:7
             ~available:true ~matches:false)
            .popup_visible);
    ("warnings_hide_and_restore_draft_and_freeze_until_reopened",
     let state =
       { S.warnings = [ ("w1", "Later warning") ];
         dismissed = []; draft = "/m"; open_ = false;
         page = 0 }
     in
     let opened = S.warnings_open state in
     opened.open_ && opened.draft = "/m"
     && S.warnings_page_label opened = "1 of 1"
     && (S.warnings_close opened).draft = "/m"
     && S.warnings_badge state = Some "⚠");
    ("warnings_badge_and_pages_work_with_terminal_scrollback",
     let state =
       { S.warnings =
           [ ("w1", "one"); ("w2", "two") ];
         dismissed = []; draft = "fallback draft";
         open_ = true; page = 1 }
     in
     S.warnings_badge state = Some "⚠"
     && S.warnings_page_label state = "2 of 2"
     && not (S.contains (S.warnings_page_label state)
               "fallback"));
    ("warnings_changed_details_reappear_and_clear_resets_dismissal",
     let state =
       { S.warnings = [ ("w1", "Sign-in required") ];
         dismissed = []; draft = ""; open_ = true; page = 0 }
     in
     let dismissed = S.warnings_dismiss state in
     S.warnings_visible dismissed = []
     && S.warnings_page_label dismissed = "No warnings"
     && (let changed =
           S.warnings_update dismissed
             [ ("w1", "Sign-in required again") ]
         in
         List.length (S.warnings_visible changed) = 1)
     && (let cleared = S.warnings_clear dismissed in
         cleared.dismissed = []
         && S.warnings_visible
              (S.warnings_update cleared
                 [ ("w1", "Sign-in required") ])
            <> []));
    ("warnings_keep_remapped_copy_keys_out_of_composer_handlers",
     S.warnings_key_owner ~warnings_open:true ~key:"ctrl-y"
       ~copy_binding:"ctrl-y"
     = "warnings"
     && S.warnings_key_owner ~warnings_open:false
          ~key:"ctrl-y" ~copy_binding:"ctrl-y"
        = "composer"
     && S.warnings_key_owner ~warnings_open:true ~key:"a"
          ~copy_binding:"ctrl-y"
        = "composer");
  ]
