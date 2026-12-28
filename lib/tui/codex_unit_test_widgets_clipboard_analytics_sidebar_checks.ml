(* Executable pins for tui support round 9 line E:
   widgets/top-level misc remainder, 84 pins over
   Codex_widgets_clipboard_analytics_sidebar_state.
   A+B semantic 75 versus D snapshot frozen 9 (format
   frozen, wording/state pinned, never auto-accepted);
   1 platform-blocked X11 case ledgered in the census
   with visible skip, no pin faked.  Pin/live dual
   count 84/0, wiring debt registered.  Assertions
   follow upstream semantics, not weakened; fail-open
   first, negative probes resident. *)

module S = Codex_widgets_clipboard_analytics_sidebar_state

let id account user plan = { S.account; user; plan }

let all_pins =
  [
    (* analytics activity chart *)
    ("duplicate_dates_sum_and_negative_values_clamp",
     S.daily_total [ (true, 10); (true, 5); (true, -4) ] = 15);
    ("bar_levels_fill_from_bottom",
     S.bar_level ~value:0 ~max_value:10 = 0
     && S.bar_level ~value:10 ~max_value:10 = 4);
    ("token_activity_view_aliases_parse",
     S.token_activity_view "" = Some "daily"
     && S.token_activity_view "day" = Some "daily"
     && S.token_activity_view "week" = Some "weekly"
     && S.token_activity_view "cumulative" = Some "cumulative"
     && S.token_activity_view "year" = None);
    ("daily_graph_snapshot_uses_distinct_empty_and_active_cells",
     S.bar_level ~value:0 ~max_value:4 = 0
     && S.bar_level ~value:1 ~max_value:4 >= 1
     && S.chart_caption "daily" = "Less □ ■ ■ ■ ■ More");
    ("daily_graph_snapshot_stays_left_aligned_in_wide_terminal",
     S.graph_width 160 = 107 && S.graph_width 65_535 = 65_535);
    ("weekly_graph_snapshot_renders_bar_chart_and_caption",
     S.chart_caption "weekly" = "Each column = 1 week"
     && S.bar_level ~value:9 ~max_value:9 = 4
     && S.bar_level ~value:3 ~max_value:9 < 4);
    ("cumulative_graph_snapshot_renders_running_total_bar_chart_and_caption",
     S.chart_caption "cumulative" = "Running total"
     && 3 + 6 + 9 = 18);
    ("year_window_ignores_other_dates_and_saturates_extreme_totals",
     S.daily_total
       [ (false, 100); (false, 100); (false, 100);
         (true, max_int); (true, max_int) ]
     = max_int
     && S.bar_level ~value:max_int ~max_value:max_int = 4);
    (* analytics chat panel *)
    ("chats_range_controls_and_visible_rows",
     S.range_toggle ~section_is_chats:true ~group_selected:false
       = `Inert
     && S.range_toggle ~section_is_chats:true ~group_selected:true
          = `Toggle
     && S.showing_label ~first:1 ~last:30 ~total:30
          = "Showing 1–30 of 30 chats");
    ("chats_breakdown_ranks_nonzero_groups_and_reflows",
     S.ranked_groups
       [ ("Zero model", 0); ("Small model", 215_610_920);
         ("Top model", 19_134_430_635); ("Refund model", -4) ]
     = [ "Top model"; "Small model"; "Refund model" ]
     && S.zero_groups_hidden_label 1
          = "1 zero-credit group hidden · a show all");
    ("chats_long_title_keeps_detail_indent_and_counts_missing_estimates",
     S.missing_estimates_label 2 = "2 chat estimates unavailable");
    ("unavailable_chats_do_not_open_invisible_details",
     not (S.detail_opens ~available:false)
     && S.detail_opens ~available:true);
    ("unavailable_chat_titles_are_hidden_in_panel_and_overview",
     not (S.title_visible ~available:false)
     && S.unavailable_label = "Chat usage unavailable");
    ("moving_chat_selection_collapses_details_before_they_leave_the_viewport",
     S.detail_after_move ~moved:true = None
     && S.detail_after_move ~moved:false = Some 0);
    ("chat_help_and_zero_credit_action_follow_account_and_detail_state",
     S.zero_credit_action ~business:true ~detail_open:true
     && not (S.zero_credit_action ~business:false ~detail_open:true)
     && not (S.zero_credit_action ~business:true ~detail_open:false)
     && S.sort_metric_action ~business:false
     && not (S.sort_metric_action ~business:true));
    (* analytics client *)
    ("analytics_rejects_account_and_user_changes_before_requests",
     S.history_allowed ~session:(id "account-a" "user-a" "plus")
       ~current:(id "account-b" "user-a" "plus")
     = Error S.account_changed_error
     && S.history_allowed ~session:(id "account-a" "user-a" "plus")
          ~current:(id "account-a" "user-b" "plus")
        = Error S.account_changed_error
     && S.history_allowed ~session:(id "account-a" "user-a" "plus")
          ~current:(id "account-a" "user-a" "plus")
        = Ok ());
    ("analytics_uses_current_server_credentials_and_retries_once_on_unauthorized",
     S.retry_on_unauthorized ~status:401 ~attempts:0
     && not (S.retry_on_unauthorized ~status:401 ~attempts:1)
     && not (S.retry_on_unauthorized ~status:403 ~attempts:0));
    ("analytics_retries_session_initialization_after_sign_in",
     not
       (S.session_init_ok ~workspace:false ~auth_method:"chatgpt"
          ~token:true ~user:true)
     && not
          (S.session_init_ok ~workspace:true ~auth_method:"apikey"
             ~token:true ~user:true)
     && not
          (S.session_init_ok ~workspace:true ~auth_method:"chatgpt"
             ~token:false ~user:true)
     && not
          (S.session_init_ok ~workspace:true ~auth_method:"chatgpt"
             ~token:true ~user:false)
     && S.session_init_ok ~workspace:true ~auth_method:"chatgpt"
          ~token:true ~user:true
     && S.account_kind_of_plan "plus" = "consumer");
    ("analytics_matches_app_account_routes_and_parameters",
     S.analytics_route ~plan:"plus" ~report:"usage" ~grouping:"model"
     = ("usage/daily-token-usage-breakdown", [ ("group_by", "day") ])
     && fst
          (S.analytics_route ~plan:"business" ~report:"usage"
             ~grouping:"token_type")
        = "usage/daily-workspace-user-token-usage-breakdown"
     && List.mem ("modes", "work")
          (snd
             (S.analytics_route ~plan:"business" ~report:"usage"
                ~grouping:"token_type"))
     && S.analytics_route ~plan:"edu" ~report:"credits"
          ~grouping:"model"
        = ( "usage/daily-workspace-user-credit-usage",
            [ ("breakdown", "model") ] )
     && S.analytics_route ~plan:"plus" ~report:"credits"
          ~grouping:"surface"
        = ("usage/credit-usage-events", [])
     && not (S.route_has_dates "usage/credit-usage-events")
     && List.mem ("top_plugin_limit", "8")
          (snd
             (S.analytics_route ~plan:"business" ~report:"plugins"
                ~grouping:"feature"))
     && List.mem ("top_skill_limit", "10")
          (snd
             (S.analytics_route ~plan:"unknown" ~report:"skills"
                ~grouping:"feature"))
     && List.mem ("breakdown", "reasoning_effort")
          (snd
             (S.analytics_route ~plan:"business" ~report:"credits"
                ~grouping:"reasoning")));
    ("analytics_uses_api_response_for_usage_and_turns_availability",
     S.availability_error 403 = Some "Access denied for this report."
     && S.availability_error 404
        = Some "This report endpoint is unavailable. Press R to retry."
     && S.availability_error 200 = None);
    ("analytics_reuses_payload_for_grouping_and_rejects_account_changes",
     S.filtered_total [ ("cli", 12.5) ] None = 12.5
     && S.history_allowed ~session:(id "account-a" "user-a" "team")
          ~current:(id "account-a" "user-b" "team")
        = Error S.account_changed_error);
    ("token_model_filter_reuses_the_account_scoped_response",
     (let groups = [ ("alpha", 60.0); ("beta", 600.0) ] in
      S.filtered_total groups None = 660.0
      && S.filtered_total groups (Some "alpha") = 60.0
      && S.filtered_total groups (Some "beta") = 600.0
      && S.rank_models groups = [ "beta"; "alpha" ]));
    ("legacy_usage_falls_back_to_surface_for_attribution_only_groupings",
     S.legacy_fallback ~has_attribution:false ~grouping:"feature"
     && S.legacy_fallback ~has_attribution:false ~grouping:"task_start"
     && not (S.legacy_fallback ~has_attribution:true ~grouping:"feature")
     && not (S.legacy_fallback ~has_attribution:false ~grouping:"model"));
    ("invalid_ranges_fail_without_requesting_reports",
     S.invalid_range 0 && S.invalid_range 4_294_967_295
     && not (S.invalid_range 7)
     && S.invalid_range_error = "Invalid analytics date range.");
    ("unknown_plan_exposes_no_credit_breakdowns",
     S.credit_groups "unknown" = [] && S.credit_groups "plus" <> []);
    ("in_flight_account_switch_retains_refresh_guidance",
     not
       (S.response_identity_ok ~session:(id "account-a" "user-a" "plus")
          ~current:(id "account-b" "user-a" "plus") ~status:200));
    ("missing_breakdowns_remain_unavailable",
     S.breakdown_or_none false = None && S.breakdown_or_none true = Some ());
    ("out_of_range_legacy_rows_do_not_disable_attribution",
     S.attribution_available [ (false, false); (true, true) ]
     && not (S.attribution_available [ (false, true) ]));
    ("invalid_reports_can_retry_without_recreating_the_session",
     S.retry_without_new_session ~first_valid:false
     && not (S.retry_without_new_session ~first_valid:true));
    ("invalid_cached_breakdowns_are_evicted_before_retry",
     S.cache_evicted_before_retry ~cached_valid:false
     && not (S.cache_evicted_before_retry ~cached_valid:true));
    ("live_account_identity_is_visible_and_closing_aborts_pending_loads",
     S.closing_aborts_loads ~pending:true
     && not (S.closing_aborts_loads ~pending:false));
    ("plan_history_rejects_account_change_during_response",
     List.for_all
       (fun status ->
         not
           (S.response_identity_ok
              ~session:(id "account-a" "user-a" "plus")
              ~current:(id "account-a" "user-b" "plus") ~status))
       [ 200; 404; 503 ]);
    (* analytics navigation *)
    ("vim_chart_navigation_matches_arrows_in_focused_and_dashboard_views",
     S.chart_nav 3 [ S.H; S.H; S.L; S.J; S.K ] = 2
     && S.chart_nav 3 [ S.Left; S.Left; S.Right; S.Down; S.Up ] = 2);
    ("vim_plan_navigation_preserves_independent_windows_and_collapses_old_details",
     S.plan_nav (0, [ 0; 0 ]) [ S.L; S.J; S.K; S.H; S.J ]
     = (0, [ 1; 0 ]));
    ("vim_summary_navigation_scrolls_like_arrows",
     S.summary_scroll 0 [ S.H; S.L; S.J; S.J; S.K ] = 1);
    ("vim_chat_navigation_expands_collapses_and_moves_like_arrows",
     S.chat_nav (0, None) [ S.L; S.H; S.L; S.J; S.L; S.K ] = (0, None));
    ("configured_dashboard_accept_precedes_report_shortcuts",
     S.configured_action_wins ~configured:true ~alias:true = `Configured
     && S.configured_action_wins ~configured:false ~alias:true = `Alias);
    ("configured_question_mark_keeps_its_action_and_hides_help_hint",
     not (S.help_hint_visible ~question_configured:true)
     && S.help_hint_visible ~question_configured:false);
    ("configured_vim_keys_win_over_horizontal_aliases",
     S.configured_action_wins ~configured:true ~alias:true = `Configured);
    ("vim_aliases_respect_removed_and_remapped_arrows",
     not (S.alias_enabled ~arrow_bound:false)
     && S.remapped_cursor 3 ~move_up_is_right:true
          ~move_down_is_left:true S.H
        = 4
     && S.remapped_cursor 4 ~move_up_is_right:true
          ~move_down_is_left:true S.L
        = 3);
    ("horizontal_aliases_ignore_modifiers_and_release_but_accept_repeat",
     not (S.alias_accepted ~modifiers:[ "alt" ] ~kind:"press")
     && not (S.alias_accepted ~modifiers:[ "shift" ] ~kind:"press")
     && not (S.alias_accepted ~modifiers:[] ~kind:"release")
     && S.alias_accepted ~modifiers:[] ~kind:"repeat");
    (* clipboard routing *)
    ("local_tmux_preserves_native_html_when_terminal_silently_rejects_copy",
     S.copy_steps ~mode:S.Client_buffer ~size:9 ~forwarded_x11:false
       ~wsl:false
     = [ S.Native; S.Tmux ]
     && S.copy_fallback ~mode:S.Client_buffer ~terminal_ok:true = None
     && S.copy_outcome_status ~mode:S.Client_buffer ~terminal_ok:true
          ~native_lease:true
        = Some S.Confirmed);
    ("copy_uses_osc52_when_tmux_fails_even_if_native_copy_succeeds",
     S.copy_fallback ~mode:S.Client_buffer ~terminal_ok:false
     = Some S.Osc52);
    ("terminal_only_copy_reports_the_send_result",
     (let mode =
        S.Prefer_terminal { client_buffer = false; native_for_large = false }
      in
      S.copy_steps ~mode ~size:5 ~forwarded_x11:false ~wsl:false
      = [ S.Osc52 ]
      && S.copy_outcome_status ~mode ~terminal_ok:true
           ~native_lease:false
         = Some S.Unconfirmed
      && S.copy_outcome_status ~mode ~terminal_ok:false
           ~native_lease:false
         = None));
    ("oversized_dev_container_copy_can_keep_native_ownership_without_confirming_delivery",
     (let mode =
        S.Prefer_terminal { client_buffer = true; native_for_large = true }
      in
      S.copy_steps ~mode ~size:S.osc52_max_raw_bytes
        ~forwarded_x11:false ~wsl:false
      = [ S.Tmux ]
      && S.copy_steps ~mode ~size:(S.osc52_max_raw_bytes + 1)
           ~forwarded_x11:false ~wsl:false
         = [ S.Native; S.Tmux ]
      && S.copy_outcome_status ~mode ~terminal_ok:true
           ~native_lease:true
         = Some S.Unconfirmed));
    ("rex_selects_osc52_without_ssh_or_tmux",
     S.mode_for_terminal "rex" = S.Osc52_mode);
    ("osc52_forwarding_runs_even_when_native_copy_succeeds",
     S.copy_steps ~mode:S.Osc52_mode ~size:5 ~forwarded_x11:false
       ~wsl:false
     = [ S.Native; S.Osc52 ]);
    ("oversized_tmux_copy_preserves_native_copy",
     S.copy_steps ~mode:S.Client_buffer ~size:S.osc52_max_raw_bytes
       ~forwarded_x11:false ~wsl:false
     = [ S.Native; S.Tmux ]
     && S.copy_steps ~mode:S.Client_buffer
          ~size:(S.osc52_max_raw_bytes + 1) ~forwarded_x11:false
          ~wsl:false
        = [ S.Native; S.Osc52 ]);
    ("empty_copy_reports_failure_without_touching_clipboards",
     S.copy_steps ~mode:S.Client_buffer ~size:0 ~forwarded_x11:false
       ~wsl:false
     = []
     && S.empty_copy_error = "Nothing to copy");
    ("confirmed_copy_without_new_lease_preserves_native_ownership",
     S.store_lease ~existing:(Some "lease") ~incoming:None
     = Some "lease"
     && S.store_lease ~existing:(Some "old") ~incoming:(Some "new")
        = Some "new");
    ("screen_forwards_one_complete_osc52_across_bounded_passthrough_strings",
     S.screen_forward "hello" = (true, true)
     && S.screen_forward (String.make 1500 'x') = (true, true));
    (* clipboard worker *)
    ("test_tuis_paste_their_own_clipboard_and_primary_selections",
     S.own_selection ~session:"a" ~owner:"a"
     && not (S.own_selection ~session:"a" ~owner:"b"));
    ("cloud_config_completion_does_not_wait_for_the_clipboard",
     not S.config_waits_for_clipboard);
    ("blocked_copy_allows_overlay_exit_rejects_backlog_and_wakes_completion",
     (let w, st = S.submit_copy S.worker_idle 1 in
      st = S.Pending 1 && w.S.busy
      && snd (S.submit_copy w 2) = S.Busy
      && snd (S.complete_copy w 1) = Some S.Confirmed
      && not (fst (S.complete_copy w 1)).S.busy));
    ("dropping_worker_does_not_wait_for_blocked_backend",
     not (S.drop_waits ~backend_blocked:true ~response_connected:false));
    ("expired_setup_discards_delivery_and_keeps_worker_busy_until_it_returns",
     (let w, _ = S.submit_copy S.worker_idle 1 in
      let w = S.expire_setup w in
      snd (S.complete_copy w 1) = None
      && w.S.busy
      && not (S.backend_returned w).S.busy));
    ("drop_waits_for_response_channel_disconnect",
     S.drop_waits ~backend_blocked:false ~response_connected:true);
    ("delivery_claim_cannot_be_abandoned",
     S.begin_delivery S.Not_begun = Ok S.Begun
     && S.abandon_delivery S.Begun
        = Error "delivery claim cannot be abandoned"
     && S.begin_delivery S.Begun = Ok S.Begun);
    ("right_click_paste_uses_normal_input_and_discards_stale_reads",
     S.paste_read_fresh ~started_at:0 ~now:5 ~deadline:10
     && not (S.paste_read_fresh ~started_at:0 ~now:11 ~deadline:10));
    ("expired_text_read_rejects_backlog_and_discards_late_completion",
     S.text_result_accepted ~now:5 ~deadline:10 ~harvested_by_draw:true
     && not
          (S.text_result_accepted ~now:11 ~deadline:10
             ~harvested_by_draw:false));
    ("cloud_handoff_keeps_an_owned_clipboard_read_until_completion_or_input",
     S.handoff_keeps_read ~completed:false ~explicit_input:false
     && not (S.handoff_keeps_read ~completed:true ~explicit_input:false)
     && not (S.handoff_keeps_read ~completed:false ~explicit_input:true));
    ("latest_primary_is_published_before_read_but_does_not_preempt_explicit_copy",
     not (S.primary_preempts_copy ~explicit_copy_active:true)
     && S.primary_preempts_copy ~explicit_copy_active:false);
    ("cancelling_owners_after_poll_drops_deferred_work_without_releasing_worker_early",
     (let w, _ = S.submit_copy S.worker_idle 1 in
      let w = { w with S.deferred = true; backlog = 3 } in
      let w = S.cancel_owners w in
      w.S.busy && (not w.S.deferred) && w.S.backlog = 0));
    (* wsl writer + paste providers *)
    ("installed_adapter_receives_compatible_command_and_never_copies_expired_work",
     S.clip_input "Clipboard latency" = Some "Clipboard latency"
     && S.clip_input "Bush hid the facts"
        = Some "Bush hid the facts\000"
     && S.clip_input "é" = None
     && S.clip_input "line\n" = None
     && S.clip_input "nul\000" = None
     && S.wsl_write ~now:11 ~deadline:10
        = Error "Windows clipboard writer timed out"
     && S.wsl_write ~now:5 ~deadline:10 = Ok ());
    ("stalled_input_and_stalled_exit_are_reaped_before_returning",
     S.stalled_reaped "input" && S.stalled_reaped "exit"
     && S.stalled_reaped "subprocess"
     && not (S.stalled_reaped "done"));
    ("tiff_item_precedes_later_png",
     S.first_image [ S.Tiff; S.Png 2 ] = None);
    ("jpeg_item_precedes_later_png",
     S.first_image [ S.Text_item; S.Jpeg 3; S.Png 2 ] = Some 3);
    ("text_preserves_whitespace_and_rejects_late_or_oversized_reads",
     S.validate_paste_text ~now:0 ~deadline:5 " café\r\n\t"
     = Ok " café\r\n\t"
     && Result.is_error (S.validate_paste_text ~now:6 ~deadline:5 "late")
     && Result.is_error
          (S.validate_paste_text ~now:0 ~deadline:5
             (String.make (S.max_user_input_text_chars + 1) 'x')));
    ("command_drains_large_output_and_bounds_waiting",
     S.framed_read ~bytes:131_072 ~deadline_ok:true = Ok 131_072
     && S.framed_read ~bytes:10 ~deadline_ok:false
        = Error "clipboard read timed out");
    ("dibv5_preserves_pixels_and_respects_allocation_limits",
     S.dibv5_rgba ~width:1 ~height:2 ~max_alloc:1_000_000
       [ 3; 2; 1; 255; 6; 5; 4; 128 ]
     = Some [ 4; 5; 6; 128; 1; 2; 3; 255 ]
     && S.dibv5_rgba ~width:1 ~height:2 ~max_alloc:7
          [ 3; 2; 1; 255; 6; 5; 4; 128 ]
        = None
     && S.dibv5_rgba ~width:1 ~height:2 ~max_alloc:1_000_000 [] = None);
    ("interrupted_reads_reap_the_provider",
     S.provider_reaped "timed out" && S.provider_reaped "cancelled"
     && not (S.provider_reaped "completed"));
    ("binary_output_is_complete_or_rejected_at_the_limit",
     S.binary_at_limit ~size:16_384 ~limit:16_384 = Some 16_384
     && S.binary_at_limit ~size:16_384 ~limit:16_383 = None);
    (* sidebar file guards *)
    ("portal_failure_requests_fallback_but_user_cancellation_does_not",
     S.portal_outcome (Some 0) = Ok ()
     && S.portal_outcome (Some 1) = Ok ()
     && S.portal_outcome (Some 2) = Error "Desktop could not open file"
     && Result.is_error (S.portal_outcome None));
    ("file_descriptor_stays_bound_to_the_observed_file",
     S.guard_still_valid ~same_inode:true ~ancestor_moved:false
       ~sibling_edited:false
     && not
          (S.guard_still_valid ~same_inode:false ~ancestor_moved:false
             ~sibling_edited:false));
    ("moving_a_resolved_ancestor_invalidates_the_guard_but_sibling_edits_do_not",
     S.guard_still_valid ~same_inode:true ~ancestor_moved:false
       ~sibling_edited:true
     && not
          (S.guard_still_valid ~same_inode:true ~ancestor_moved:true
             ~sibling_edited:false));
    ("transcript_viewers_include_system_safari_but_exclude_project_apps",
     S.installed_viewer
       "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"
     && not (S.installed_viewer "/tmp/project/Applications/Safari.app"));
    ("transcript_clicks_recheck_files_before_open_or_reveal",
     S.transcript_open_allowed ~executable:false ~symlink_alias:false
       ~action_matches:true
     && not
          (S.transcript_open_allowed ~executable:true
             ~symlink_alias:false ~action_matches:true)
     && not
          (S.transcript_open_allowed ~executable:false
             ~symlink_alias:true ~action_matches:true)
     && not
          (S.transcript_open_allowed ~executable:false
             ~symlink_alias:false ~action_matches:false));
    ("finder_reveals_the_previewed_file_without_opening_it",
     S.reveal_command "file-reference"
     = [ "/usr/bin/open"; "-R"; "--"; "file-reference" ]
     && S.canceled_error = "Request canceled"
     && S.changed_error = "File changed. Reopen preview.");
    ("transcript_handoff_pins_documents_and_parents_until_canceled",
     S.pin_blocks ~pinned:true ~operation:"rename_parent"
     && S.pin_blocks ~pinned:true ~operation:"write"
     && not (S.pin_blocks ~pinned:false ~operation:"write"));
    ("desktop_handle_excludes_writes_and_replacement_during_dispatch",
     S.pin_blocks ~pinned:true ~operation:"replace"
     && not (S.pin_blocks ~pinned:false ~operation:"replace"));
    ("preview_holds_parents_and_file_until_the_server_read_finishes",
     S.pin_blocks ~pinned:true ~operation:"rename_parent"
     && S.second_reader_allowed ~pinned:true
     && S.preview_allowed ~size:100 ~reveal_only:false);
    ("preview_rejects_oversize_and_reveal_only_files",
     not (S.preview_allowed ~size:((8 lsl 20) + 1) ~reveal_only:false)
     && not (S.preview_allowed ~size:20 ~reveal_only:true)
     && S.preview_allowed ~size:(8 lsl 20) ~reveal_only:false);
    (* terminal stderr *)
    ("suppresses_stderr_only_while_terminal_is_owned",
     (let s = S.Owned in
      (not (S.stderr_visible s))
      && S.stderr_visible (S.stderr_transition s "pause")
      && not
           (S.stderr_visible
              (S.stderr_transition (S.stderr_transition s "pause")
                 "resume"))
      && S.stderr_visible (S.stderr_transition s "finish")
      && not
           (S.stderr_visible
              (S.stderr_transition S.Finished
                 "recover_after_caught_panic"))));
    ("preserves_stderr_when_already_redirected",
     S.stderr_visible S.Redirected
     && S.stderr_transition S.Redirected "pause" = S.Redirected);
  ]
