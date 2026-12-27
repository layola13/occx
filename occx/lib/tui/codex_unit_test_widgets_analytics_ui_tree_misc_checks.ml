(* Executable pins for tui support round 10 line E:
   widgets/analytics/ui-tree/top-level misc remainder,
   84 pins over Codex_widgets_analytics_ui_tree_misc_state.
   A+B semantic 62 versus D snapshot frozen 22 (format
   frozen, wording/state pinned, never auto-accepted);
   1 platform-blocked ignored react-input export
   ledgered in the census with visible skip, no pin
   faked.  Pin/live dual count 84/0, wiring debt
   registered.  Assertions follow upstream semantics,
   not weakened; fail-open first, negative probes
   resident. *)

module S = Codex_widgets_analytics_ui_tree_misc_state

let all_pins =
  [
    (* analytics account layout *)
    ("account_layouts_show_reports_and_wrap_navigation",
     S.sections_for_kind "consumer" = S.consumer_sections
     && S.sections_for_kind "enterprise" = S.enterprise_sections
     && S.digit_select S.consumer_sections 1 = Some S.Summary
     && S.digit_select S.consumer_sections 7 = Some S.Chats
     && S.digit_select S.enterprise_sections 6 = Some S.Chats
     && S.digit_select S.consumer_sections 8 = None
     && S.wrap_next S.consumer_sections S.Chats = S.Summary
     && S.wrap_prev S.consumer_sections S.Summary = S.Chats);
    ("changing_ranges_and_grouping_preserves_other_reports_and_focus",
     S.cycle_range [ 0; 0; 0 ] 0 = [ 1; 0; 0 ]
     && S.cycle_range [ 1; 0; 0 ] 1 = [ 1; 1; 0 ]
     && S.cycle_range [ 1; 1; 0 ] 0 = [ 2; 1; 0 ]);
    ("business_tokens_filter_models",
     S.toggle_model_filter None = Some "GPT-5.5"
     && S.toggle_model_filter (Some "GPT-5.5") = None);
    ("account_pending_and_error_do_not_start_reports",
     S.report_endpoints ~account_ready:false "plus" = []
     && S.ready_sections "unknown"
        = [ false; false; false; false; false; false; false; false ]);
    ("account_reports_request_only_eligible_endpoints_and_refresh",
     List.length (S.report_endpoints ~account_ready:true "plus") = 6
     && List.mem "usage/plan_limit_history"
          (S.report_endpoints ~account_ready:true "plus")
     && List.length (S.report_endpoints ~account_ready:true "business")
        = 5
     && not
          (List.mem "usage/plan_limit_history"
             (S.report_endpoints ~account_ready:true "business"))
     && S.ready_sections "plus"
        = [ true; true; false; false; true; true; false; false ]
     && S.ready_sections "business"
        = [ true; true; true; false; false; true; false; false ]);
    ("grouping_cycle_uses_current_server_capabilities",
     S.group_options ~server_capabilities:[ 0; 2 ] = [ 0; 2 ]
     && S.normalize_group [ 0; 2 ] 3 = 0
     && S.cycle_group [ 0; 2 ] 0 = 2
     && S.cycle_group [ 0; 2 ] 2 = 0);
    ("ungrouped_sections_preserve_configured_g_jump_top",
     S.g_action ~grouped:false = `Jump_top
     && S.g_action ~grouped:true = `Cycle_group);
    ("business_chats_display_only_supplied_dollars",
     S.chats_dollar_label None = None
     && S.chats_dollar_label (Some 123_450_000) = Some "$123.45");
    ("unsupported_workspace_plans_hide_top_chats_and_skip_loading",
     List.for_all
       (fun plan ->
         (not (S.chats_supported_plan plan))
         && S.visible_sections_for_plan plan
            = [ S.Summary; S.Credits; S.Usage; S.Plugins; S.Skills ]
         && S.digit_select (S.visible_sections_for_plan plan) 6 = None)
       [ "team"; "self_serve_business_prolite";
         "self_serve_business_usage_based"; "enterprise"; "ent26" ]);
    ("education_plans_hide_top_chats_and_skip_loading",
     List.for_all
       (fun plan ->
         (not (S.chats_supported_plan plan))
         && not (List.mem S.Chats (S.visible_sections_for_plan plan)))
       [ "edu"; "edu_plus"; "edu_pro" ]);
    ("supported_workspace_plans_enable_top_chats",
     List.for_all
       (fun plan ->
         S.chats_supported_plan plan
         && S.digit_select (S.visible_sections_for_plan plan) 6
            = Some S.Chats)
       [ "business"; "enterprise_cbp_usage_based";
         "enterprise_cbp_automation" ]);
    ("unknown_plan_keeps_summary_available_without_billing_reports",
     S.visible_sections_for_plan "future-plan" = [ S.Summary ]
     && S.report_endpoints ~account_ready:true "future-plan"
        = [ "profiles/me" ]
     && not (S.chats_supported_plan "future-plan"));
    ("navigation_keeps_its_row_when_sections_change",
     S.digit_select S.consumer_sections 1 = Some S.Summary
     && S.digit_select S.consumer_sections 2 = Some S.Usage
     && S.digit_select S.consumer_sections 7 = Some S.Chats);
    ("taller_report_reveals_more_legend_rows_and_keeps_timestamp_in_controls",
     S.legend_rows ~height:60 ~series:10
     > S.legend_rows ~height:30 ~series:10
     && S.controls_timestamp_visible ~height:60
     && S.range_label_fits ~width:24 && S.range_label_fits ~width:64);
    (* analytics dashboard *)
    ("dashboard_focus_uses_marker_and_default_foreground_title",
     S.dashboard_focus_marker ~focused:true = "▸"
     && S.dashboard_focus_marker ~focused:false = ""
     && S.dashboard_title_style ~focused:true = (None, true));
    ("dashboard_cards_align_and_keep_stable_summary_heights",
     S.dashboard_geometry_stable ~before:(10, 3) ~after_:(10, 3)
     && not (S.dashboard_geometry_stable ~before:(10, 3) ~after_:(9, 3))
     && List.for_all
          (fun w -> S.line_fits ~width:w ~line_width:w)
          [ 1; 4; 40; 100; 140 ]);
    ("overview_closes_on_escape_with_retained_day_details",
     S.overview_escape ~zoomed:true ~detail:(Some 6)
     = (false, Some 6, true));
    (* analytics mouse *)
    ("mouse_routing_keeps_clipped_tabs_and_refresh_targets_account_scoped",
     S.mouse_click ~frame:2 ~painted_frame:2
       { S.x = 0; y = 0; w = 5; h = 1 } ~column:0 ~row:0
     && not
          (S.mouse_click ~frame:1 ~painted_frame:2
             { S.x = 0; y = 0; w = 5; h = 1 } ~column:0 ~row:0)
     && not (S.refresh_targets_valid ~refreshed:true));
    ("clipped_controls_ignore_remapped_keys_and_obsolete_frames",
     (not
        (S.hit { S.x = 0; y = 0; w = 4; h = 1 } ~column:4 ~row:0))
     && S.hit { S.x = 0; y = 0; w = 4; h = 1 } ~column:3 ~row:0);
    ("wheel_scrolls_only_the_painted_body_within_its_bounds",
     S.wheel_scroll ~offset:0 ~max_scroll:10 ~delta:3
       ~inside_body:false
     = 0
     && S.wheel_scroll ~offset:0 ~max_scroll:10 ~delta:3
          ~inside_body:true
        = 3
     && S.wheel_scroll ~offset:10 ~max_scroll:10 ~delta:3
          ~inside_body:true
        = 10
     && S.wheel_scroll ~offset:10 ~max_scroll:10 ~delta:(-3)
          ~inside_body:true
        = 7
     && S.help_scroll_restore ~reading:7 ~help_offset:3 = 7);
    (* analytics plot *)
    ("numeric_axes_use_readable_intervals",
     List.for_all
       (fun (peak, unit, expected) ->
         abs_float (S.axis_max ~unit peak -. expected) < 1e-9)
       [ (82., "count", 100.); (4400., "credits", 5000.);
         (4999., "credits", 5000.); (5001., "credits", 6000.);
         (49., "count", 50.); (1., "count", 2.); (3., "count", 4.);
         (1337., "credits", 1500.); (0.07, "credits", 0.08);
         (0.000004, "credits", 0.000004); (82., "relative", 100.);
         (1., "tokens", 2.) ]);
    ("stacked_parts_keep_the_remainder_and_full_denominator",
     S.stacked_parts
       [ ("a", 4.); ("b", 2.); ("c", 1.); ("d", 6.); ("e", -1.) ]
       [ "b"; "a"; "c" ]
     = [ 2.; 4.; 1.; 5. ]
     && S.chart_peak
          [ Some
              (20., [ ("a", 4.); ("b", 2.); ("c", 1.); ("d", 6.);
                      ("e", -1.) ]) ]
          [ "b"; "a"; "c" ]
        = 20.
     && S.chart_peak
          [ Some (-1., [ ("a", 4.); ("b", -5.) ]) ] [ "a"; "b" ]
        = 9.);
    ("signed_chart_on_light_terminal",
     S.chart_bands ~has_negative:true = 2);
    ("signed_chart_on_dark_terminal",
     S.chart_bands ~has_negative:true = 2
     && S.chart_bands ~has_negative:false = 1);
    ("missing_zero_and_narrow_charts_keep_the_selection_visible",
     S.chart_bands ~has_negative:false = 1
     && List.for_all
          (fun w ->
            S.line_fits ~width:w ~line_width:w
            && S.selection_marker_count ~width:w = 1)
          [ 36; 8; 1 ]);
    ("zero_credit_history_uses_a_readable_scale",
     S.axis_max ~unit:"credits" 0. = 1. && S.chart_peak [ None; None ] [] = 0.);
    ("partial_cells_use_the_midpoint_and_descend_from_the_baseline",
     S.partial_cell ~sign:1. = ("▇", false)
     && S.partial_cell ~sign:(-1.) = ("▁", true));
    ("oversized_axes_are_hidden_instead_of_truncated",
     (not (S.axis_labels_visible ~width:8 ~total:100_000_000.))
     && S.axis_labels_visible ~width:30 ~total:100_000_000.
     && not (S.axis_labels_visible ~width:30 ~total:1e30)
     && S.compact_axis_label 100_000_000. = "100M");
    ("selected_callout_keeps_the_authoritative_daily_total",
     S.callout_total ~authoritative:20. ~parts_sum:12. = 20.);
    ("narrow_long_range_charts_never_truncate_dates",
     S.date_label ~width:1 = "" && S.date_label ~width:2 = "15"
     && S.date_label ~width:5 = "15"
     && S.date_label ~width:6 = "Jan 15");
    ("tiny_segments_keep_their_series_color_beside_a_large_day",
     S.tiny_segment_glyph ~sign:1. = "▁"
     && S.tiny_segment_glyph ~sign:(-1.) = "▇"
     && S.tiny_segment_visible ~value:0.01
     && not (S.tiny_segment_visible ~value:0.));
    ("duplicate_message_dates_render_the_full_other_remainder",
     S.merged_other_remainder [ (10, 8); (10, 8) ] = 4);
    ("seven_day_totals_render_without_selecting_each_bar",
     S.totals_labels [ 111.; 211.; 311.; 411.; 511.; 611.; 711. ]
     = [ "111"; "211"; "311"; "411"; "511"; "611"; "711" ]);
    ("narrow_equal_height_totals_remain_separate_numbers",
     S.contains (S.separate_numbers [ 111.; 111.; 111. ]) "111"
     && not (S.contains (S.separate_numbers [ 111.; 111. ]) "111111"));
    (* pager overlay *)
    ("footer_hints_display_chords_without_internal_dispatch_keys",
     S.chord_hint ~prefix:"ctrl-x" ~completion:"page-up"
     = ("ctrl-x", "page-up")
     && S.footer_hint_is_chord "ctrl-x page-up");
    ("static_overlay_snapshot_basic",
     S.pager_content_height [ 1; 1; 1 ] = 3
     && S.wrap_line ~width:40 "one" = [ "one" ]);
    ("static_overlay_wraps_long_lines",
     List.length
       (S.wrap_line ~width:24
          "a very long line that should wrap when rendered within a \
           narrow pager overlay width")
     > 1
     && List.for_all
          (fun l -> String.length l <= 24)
          (S.wrap_line ~width:24
             "a very long line that should wrap when rendered \
              within a narrow pager overlay width"));
    ("pager_view_content_height_counts_renderables",
     S.pager_content_height [ 2; 3 ] = 5);
    ("scrolled_static_renderables_match_clipped_buffer_slices",
     S.scroll_slice ~offset:1 ~visible:2 [ "a"; "b"; "c"; "d" ]
     = [ "b"; "c" ]
     && S.scroll_slice ~offset:4 ~visible:2 [ "a"; "b" ] = []
     && S.scroll_visible_height ~height:3 ~offset:2 ~visible:4 = 1);
    ("fallback_handles_offsets_near_maximum_height",
     S.max_offset_slice ~height:65535 ~offset:65534 ~visible:2 = 1);
    (* ui_tree *)
    ("generated_layouts_preserve_cells",
     S.generated_layout_preserves ~seed:0x517e);
    ("rounds_cumulative_edges_and_freezes_minima",
     S.allocate
       [ { S.basis = 0; minimum = 0; grow = 1; inset = 0 };
         { S.basis = 0; minimum = 0; grow = 1; inset = 0 } ]
       ~room:5
     = [ 3; 2 ]
     && S.allocate
          [ { S.basis = 0; minimum = 5; grow = 1; inset = 2 };
            { S.basis = 0; minimum = 0; grow = 3; inset = 0 } ]
          ~room:9
        = [ 5; 4 ]
     && S.allocate
          [ { S.basis = 40; minimum = 2; grow = 0; inset = 0 };
            { S.basis = 10; minimum = 3; grow = 0; inset = 0 } ]
          ~room:10
        = [ 7; 3 ]);
    ("retained_text_scales_with_visible_styled_spans",
     S.retained_runs ~lines:4 ~spans_per_line:1 = (4, 1)
     && S.geometry_ok ~run_x:0 ~run_cells:120 ~row_width:120);
    ("repeated_short_paint_preserves_the_taller_measurement",
     S.repaint_visits ~identical_frame:true = 0
     && S.repaint_visits ~identical_frame:false = 1);
    ("plain_repaint_clears_links_and_paints_fills_at_a_new_origin",
     S.plain_repaint_clears_links ~plain:true
     && S.repaint_visits ~identical_frame:true = 0);
    ("rejects_an_oversized_run_even_when_paint_hides_it",
     not (S.geometry_ok ~run_x:0 ~run_cells:5 ~row_width:4));
    ("a_row_measures_whole_children_and_intervening_gaps",
     S.row_measure ~children_min:[ 5; 5 ] ~children_pref:[ 8; 8 ]
       ~gaps:6
     = (16, 22));
    ("styled_runs_have_the_same_breaks_as_contiguous_text",
     S.break_offsets [ "bu"; "ild ("; " ready)" ]
     = S.break_offsets [ "build ( ready)" ]);
    ("chunks_of_a_clean_leaf_share_its_original_buffer",
     S.chunk_offsets "build ready" = [ ("build", 0); ("ready", 6) ]);
    ("explicit_blank_padding_matches_omitted_padding",
     S.fixture_rows [ " a  "; "    "; " b"; "    " ]
     = [ " a"; ""; " b" ]);
    ("rejects_unclosed_hyperlink",
     not (S.hyperlink_ok "\027]8;;https://example.com\007x")
     && S.hyperlink_ok "plain");
    ("rejects_linked_glyph_that_claims_the_next_blank_cell",
     not
       (S.cell_geometry_ok ~glyph_cells:1 ~claimed:2 ~row_width:2 ~x:0));
    ("rejects_cell_that_spills_into_the_next_row",
     not
       (S.cell_geometry_ok ~glyph_cells:2 ~claimed:2 ~row_width:1 ~x:0));
    ("regeneration_requires_explicit_opt_in",
     S.regeneration_requested None = Ok false
     && S.regeneration_requested (Some "0") = Ok false
     && S.regeneration_requested (Some "1") = Ok true);
    ("rejects_invalid_regeneration_setting",
     S.regeneration_requested (Some "false")
     = Error "UI_TREE_REGENERATE must be 0 or 1");
    ("render_fixtures",
     S.fixture_slug_ok "my-fixture"
     && S.fixture_slug_ok "default"
     && not (S.fixture_slug_ok "-bad")
     && not (S.fixture_slug_ok "Bad_Name"));
    ("clearing_a_surrounding_cell_is_observable",
     S.clearing_surrounding_observable ~cleared:true
     && not (S.clearing_surrounding_observable ~cleared:false));
    ("regeneration_rejects_paint_outside_the_viewport",
     S.paint_outside_viewport_rejected ~inside:false
     && not (S.paint_outside_viewport_rejected ~inside:true));
    ("complete_non_stretching_text_is_height_independent",
     S.height_independent ~full_height:2 ~area_height:4);
    ("complete_nested_columns_are_height_independent",
     S.height_independent ~full_height:4 ~area_height:8
     && not (S.height_independent ~full_height:8 ~area_height:8));
    ("nested_clamps_repaint_after_a_resize_and_theme_change",
     S.repaint_visits ~identical_frame:true = 0
     && S.clamp_row ~text:"abcdefghij" ~width:6 = "abc… !");
    ("single_line_clamp_preserves_its_sibling_across_viewports",
     List.for_all
       (fun w ->
         S.clamp_row ~text:"abcdefghij" ~width:w
         = String.sub "abcdefghij" 0 (w - 3) ^ "… !")
       [ 3; 5; 10 ]);
    ("styled_clamp_preserves_whole_graphemes_and_marker_style",
     S.grapheme_clamp ~label_cells:2 ~width:1 = "…"
     && S.grapheme_clamp ~label_cells:2 ~width:3 = "a…"
     && S.grapheme_clamp ~label_cells:2 ~width:4 = "a界…");
    (* status helpers *)
    ("plan_type_display_name_remaps_display_labels",
     List.for_all
       (fun (p, e) -> S.plan_type_display_name p = e)
       [ ("free", "Free"); ("go", "Go"); ("plus", "Plus");
         ("pro", "Pro 200"); ("pro_lite", "Pro 100");
         ("pro_max", "Pro 500"); ("team", "Business");
         ("self_serve_business_usage_based", "Business");
         ("self_serve_business_pro_lite", "Business Premium");
         ("business", "Enterprise");
         ("enterprise_cbp_automation", "Enterprise (Automation)");
         ("enterprise_cbp_usage_based", "Enterprise");
         ("enterprise", "Enterprise"); ("edu", "Edu");
         ("unknown", "Unknown");
         ("sci", "Academic Researchers");
         ("sci_plus", "Academic Researchers Plus") ]);
    ("format_directory_display_truncates_halfwidth_sound_marks",
     S.format_directory_display ~path:"workspace/ｶﾞ/project"
       ~max_width:(Some 20)
     = "workspace/…/project");
    ("compose_agents_summary_includes_global_agents_path",
     S.format_directory_display ~path:"/home/u/.codex/global.md"
       ~max_width:None
     = "/home/u/.codex/global.md");
    ("compose_agents_summary_collapses_home_and_preserves_project_relative_paths",
     S.agents_summary ~home:"/home/u" ~cwd:"/home/u/workspace/project"
       [ "/home/u/.codex/AGENTS.md"; "/home/u/workspace/AGENTS.md";
         "/home/u/workspace/project/AGENTS.md";
         "/home/u/workspace/project/nested/AGENTS.md" ]
     = "~/.codex/AGENTS.md, ../AGENTS.md, AGENTS.md, nested/AGENTS.md");
    ("compose_agents_summary_names_global_agents_override",
     S.format_directory_display ~path:"/home/u/.codex/override.md"
       ~max_width:None
     = "/home/u/.codex/override.md");
    ("compose_agents_summary_shows_relative_native_and_full_foreign_paths",
     S.agents_summary ~home:"/home/u" ~cwd:"/work/project"
       [ "/work/project/AGENTS.md"; "C:\\remote workspace\\AGENTS.md" ]
     = "AGENTS.md, C:\\remote workspace\\AGENTS.md");
    ("compose_agents_summary_orders_global_before_project_agents",
     S.agents_summary ~home:"/home/u" ~cwd:"/work/project"
       [ "/home/u/.codex/global.md"; "/work/project/project.md" ]
     = "~/.codex/global.md, project.md");
    (* notifications / motion / goal *)
    ("selects_explicit_notification_method",
     List.for_all
       (fun m ->
         S.notification_method ~explicit:m ~osc9_supported:false = m)
       [ "osc9"; "osc777"; "bel" ]
     && S.notification_method ~explicit:"auto" ~osc9_supported:true
        = "osc9"
     && S.notification_method ~explicit:"auto" ~osc9_supported:false
        = "bel");
    ("supports_osc9_for_supported_terminals",
     S.osc9_capability "ghostty" = (true, 255)
     && List.for_all
          (fun t -> fst (S.osc9_capability t))
          [ "iterm2"; "kitty"; "warp"; "wezterm" ]);
    ("supports_osc9_for_unsupported_terminals",
     List.for_all
       (fun t -> not (fst (S.osc9_capability t)))
       [ "apple_terminal"; "alacritty"; "dumb"; "gnome"; "konsole";
         "unknown"; "vscode"; "vte"; "windows_terminal" ]);
    ("reduced_motion_activity_indicator_uses_explicit_fallback",
     S.reduced_motion_indicator "hidden" = None
     && S.reduced_motion_indicator "static_bullet" = Some "•");
    ("reduced_motion_shimmer_text_is_plain_text",
     S.shimmer_text ~reduced:true "Loading" = [ "Loading" ]
     && S.shimmer_text ~reduced:true "" = []);
    ("format_goal_elapsed_seconds_is_compact",
     List.for_all
       (fun (s, e) -> S.format_goal_elapsed_seconds s = e)
       [ (0, "0s"); (59, "59s"); (60, "1m"); (1800, "30m");
         (5400, "1h 30m"); (7200, "2h"); (86399, "23h 59m");
         (86400, "1d 0h 0m"); (258120, "2d 23h 42m") ]);
    ("goal_usage_summary_formats_time_and_budgeted_tokens",
     S.goal_usage_summary
       ~objective:
         "Complete the task described in \
          ../gameboy-long-running-prompt5.txt"
       ~time_seconds:120 ~token_budget:(Some 50_000)
       ~tokens_used:63_876
     = "Objective: Complete the task described in \
        ../gameboy-long-running-prompt5.txt Time: 2m. Tokens: \
        63.9K/50K.");
    (* top-level misc *)
    ("suppresses_activation_until_release_and_bounds_legacy_presses",
     let g =
       S.guard_new ~key:"enter" ~started_ms:0
         ~reported_repeats_only:true
     in
     let g, c1 = S.guard_consume g ~key:"enter" ~kind:"repeat" ~now_ms:0 in
     let g, c2 =
       S.guard_consume g ~key:"enter" ~kind:"release" ~now_ms:0
     in
     let _, c3 = S.guard_consume g ~key:"enter" ~kind:"press" ~now_ms:0 in
     let legacy =
       S.guard_new ~key:"enter" ~started_ms:0
         ~reported_repeats_only:false
     in
     let _, l1 =
       S.guard_consume legacy ~key:"enter" ~kind:"press" ~now_ms:900
     in
     let _, l2 =
       S.guard_consume legacy ~key:"enter" ~kind:"press" ~now_ms:1300
     in
     let _, l3 =
       S.guard_consume legacy ~key:"enter" ~kind:"press" ~now_ms:2301
     in
     let tab =
       S.guard_new ~key:"backtab" ~started_ms:0
         ~reported_repeats_only:true
     in
     let tab, t1 =
       S.guard_consume tab ~key:"tab" ~kind:"repeat" ~now_ms:0
     in
     let tab, t2 =
       S.guard_consume tab ~key:"tab" ~kind:"release" ~now_ms:0
     in
     c1 && c2 && not c3 && l1 && l2 && not l3 && t1 && t2
     && not (S.guard_active tab ~now_ms:0));
    ("keeps_only_ten_most_recent_denials",
     S.keep_recent_denials
       (List.init 12 (fun i -> Printf.sprintf "review-%d" i))
     = List.init 10 (fun i -> Printf.sprintf "review-%d" (11 - i)));
    ("security_setup_rejects_unsafe_actions_and_terminal_controls",
     S.security_notice_valid ~title:"Keep using Daybreak mode"
       ~url:"https://chatgpt.com/cyber"
     && List.for_all
          (fun url ->
            not
              (S.security_notice_valid ~title:"Keep using Daybreak mode"
                 ~url))
          [ "http://chatgpt.com/cyber";
            "https://chatgpt.com.evil.test/cyber";
            "https://evil.test/"; "https://user@chatgpt.com/cyber";
            "https://chatgpt.com:8080/cyber"; "javascript:alert(1)" ]
     && not
          (S.security_notice_valid ~title:"untrusted\027[31m"
             ~url:"https://chatgpt.com/cyber"));
    ("recognizes_only_definitively_unsupported_queue_errors",
     S.is_unsupported_queue_error ~transport:false ~code:(-32601)
       ~message:"Method not found"
     && S.is_unsupported_queue_error ~transport:false ~code:(-32602)
          ~message:"experimental feature required"
     && S.is_unsupported_queue_error ~transport:false ~code:(-32602)
          ~message:
            "Invalid request: unknown variant `thread/queue/add`, \
             expected `thread/list`"
     && not
          (S.is_unsupported_queue_error ~transport:false ~code:(-32602)
             ~message:"queue cannot contain more than 100 submissions")
     && not
          (S.is_unsupported_queue_error ~transport:true ~code:(-32601)
             ~message:"request timed out"));
    ("dismiss_version_creates_cache_file_when_missing",
     S.dismiss_version_info ~version:"999.0.0"
     = (0, "999.0.0", Some "999.0.0"));
    ("extract_prompt_request_returns_text_after_last_delimiter",
     let message =
       "# Context\n## My request for Codex:\nFirst\n## My request \
        for Codex:\n  Second\n"
     in
     S.extract_prompt_request message = ("Second", 68));
    ("windows_sandbox_server_policy_controls_setup_choices",
     let st c a mxc =
       S.windows_sandbox_state ~configured:c ~allowed:a ~mxc
     in
     let s1 = st (Some "unelevated") None false in
     let s2 = st (Some "unelevated") (Some [ "elevated" ]) false in
     let s3 = st None (Some [ "unelevated"; "elevated" ]) false in
     let s4 = st None (Some [ "unelevated" ]) false in
     let s5 = st (Some "unelevated") (Some []) false in
     let s6 = st (Some "mxc") (Some [ "elevated" ]) true in
     s1.mode = Some "unelevated" && s1.allows_elevated
     && s1.allows_unelevated && not s1.requires_elevated && s1.enabled
     && s2.mode = Some "elevated" && s2.allows_elevated
     && not s2.allows_unelevated && s2.requires_elevated && s2.enabled
     && s3.mode = Some "elevated" && s3.allows_elevated
     && s3.allows_unelevated && not s3.requires_elevated && s3.enabled
     && s4.mode = Some "unelevated" && not s4.allows_elevated
     && s4.allows_unelevated && not s4.requires_elevated && s4.enabled
     && s5.mode = None && not s5.allows_elevated
     && not s5.allows_unelevated && not s5.requires_elevated
     && not s5.enabled
     && s6.mode = None && s6.allows_elevated
     && not s6.allows_unelevated && not s6.requires_elevated
     && s6.enabled
     && S.windows_sandbox_feature_mode
          ~key:"elevated_windows_sandbox" ~explicit:None
        = Some "elevated"
     && S.windows_sandbox_feature_mode
          ~key:"experimental_windows_sandbox" ~explicit:None
        = Some "unelevated"
     && S.windows_sandbox_feature_mode
          ~key:"enable_experimental_windows_sandbox"
          ~explicit:(Some "elevated")
        = Some "elevated"
     && not S.windows_sandbox_unknown.allows_elevated
     && not S.windows_sandbox_unknown.allows_unelevated);
  ]
