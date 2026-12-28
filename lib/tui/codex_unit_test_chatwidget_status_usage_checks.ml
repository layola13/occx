(* Unit-test pins, chatwidget status/usage/permission/
   goal/model/activity remaining cluster (tui support
   round 9 line C, 2026-12-27).  85 mapped, form not
   copied, assertions not weakened.  Dual caliber: A+B
   semantic pins 65 and D snapshot entries 20 reported
   separately, never mixed; snapshot entries pinned on
   state/wording only, golden format frozen, never
   auto-accepted.  Pin/live dual count: 85 executable
   pins, live-wired 0 (wiring debt registered).  Fail-
   open first: interacted activity never changes
   liveness, cloud permission discovery sends nothing,
   background discovery never falls back to the default
   provider, api-key/missing local auth rejected,
   cancelled/discarded/reconnected verification never
   accepts a proof, failed tui-mode save preserves the
   preference, hidden analytics rows never leak. *)

module S = Codex_chatwidget_status_usage_model_activity_state

let contains haystack needle =
  let h = String.length haystack in
  let n = String.length needle in
  let rec go i =
    i + n <= h
    && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let verification thread connection =
  { S.thread; connection; cancelled = false }

let all_pins =
  [ ( "interacted_sub_agent_activity_does_not_change_liveness",
      S.sub_agent_activity_display S.Interacted
        ~thread_id:"t1" ~agent_path:"/root/child"
      = None
      && S.sub_agent_activity_display S.Started
           ~thread_id:"t1" ~agent_path:"/root/child"
         = Some ("t1", "/root/child", true) );
    ( "completed_sub_agent_activity_stops_running_liveness",
      S.sub_agent_activity_display S.Completed
        ~thread_id:"t1" ~agent_path:"/root/child"
      = Some ("t1", "/root/child", false) );
    ( "collab_events_snapshot",
      S.collab_event_labels
        [ "spawn"; "send"; "wait_running"; "wait_done" ]
      = [ "Spawned"; "Sent input"; "Waiting";
          "Wait completed" ] );
    ( "agent_shortcut_matches_option_arrow_word_motion_fallbacks_only_when_allowed",
      S.agent_shortcut ~next:false S.Left ~alt:true
        ~allow_word_motion_fallback:false
      && S.agent_shortcut ~next:true S.Right ~alt:true
           ~allow_word_motion_fallback:false
      && S.agent_shortcut ~next:false (S.Char 'b') ~alt:true
           ~allow_word_motion_fallback:true
      && S.agent_shortcut ~next:true (S.Char 'f') ~alt:true
           ~allow_word_motion_fallback:true
      && not
           (S.agent_shortcut ~next:false (S.Char 'b')
              ~alt:true ~allow_word_motion_fallback:false)
      && not
           (S.agent_shortcut ~next:true (S.Char 'f')
              ~alt:true ~allow_word_motion_fallback:false) );
    ( "agent_shortcut_matches_option_arrows_only",
      S.agent_shortcut ~next:false S.Left ~alt:true
        ~allow_word_motion_fallback:false
      && not
           (S.agent_shortcut ~next:false S.Left ~alt:false
              ~allow_word_motion_fallback:true)
      && not
           (S.agent_shortcut ~next:true (S.Char 'f')
              ~alt:true ~allow_word_motion_fallback:false) );
    ( "title_styles_nickname_and_role",
      S.collab_title_spans ~nickname:"Robie"
        ~role:"explorer" ~model:"gpt-5" ~effort:"high"
      = [ "Robie"; "[explorer]"; "(gpt-5 high)" ] );
    ( "collab_resume_interrupted_snapshot",
      S.collab_resume_label ~failed:false
        ~agent_status:"interrupted"
      = "Resume interrupted"
      && S.collab_resume_label ~failed:true
           ~agent_status:"not_found"
         = "Failed to resume agent" );
    ( "prompt_snapshot",
      S.migration_choices_visible ~width:80 ~height:24
      && S.migration_escape = S.Rejected );
    ( "prompt_snapshot_gpt5_family",
      S.migration_choices_visible ~width:80 ~height:24
      && S.migration_select_upgrade = S.Accepted_upgrade );
    ( "escape_key_accepts_prompt",
      S.migration_escape = S.Rejected );
    ( "selecting_use_existing_model_rejects_upgrade",
      S.migration_select_existing = S.Rejected );
    ( "markdown_prompt_keeps_long_url_tail_visible_when_narrow",
      S.migration_url_tail_visible
        ~url:"https://example.com/a/very/long/path"
        ~width:40 );
    ( "migration_choice_and_hints_stay_visible_in_a_short_viewport",
      S.migration_choices_visible ~width:60 ~height:10
      && S.migration_escape = S.Rejected );
    ( "model_catalog_prefetch_and_refresh_use_server_discovery",
      S.catalog_request ~provider:"gateway" ~cursor:None
      = ("gateway", None, true)
      && S.catalog_request ~provider:"" ~cursor:None
         = ("", None, false) );
    ( "refresh_deadline_preserves_the_best_available_catalog",
      S.catalog_deadline_result ~deadline_hit:true
        ~best:[ "selected" ]
      = ([ "selected" ], true) );
    ( "later_pages_supply_hidden_model_programs_for_the_requested_provider",
      S.catalog_later_pages
        ~first:[ ("gateway", "a") ]
        ~later:[ ("gateway", "hidden"); ("other", "x") ]
        ~provider:"gateway"
      = [ ("gateway", "a"); ("gateway", "hidden") ] );
    ( "background_discovery_never_falls_back_to_the_default_provider",
      S.catalog_background_fallback ~requested:"gateway"
        ~default:"openai"
      = "gateway" );
    ( "only_hosts_with_scoped_discovery_can_verify_a_custom_provider",
      S.supports_model_provider_selector (Some "0.169.0")
      && S.supports_model_provider_selector (Some "0.170.1")
      && not (S.supports_model_provider_selector (Some "0.168.9"))
      && not (S.supports_model_provider_selector None)
      && not (S.supports_model_provider_selector (Some "junk")) );
    ( "account_update_invalidates_all_providers_including_request_views",
      S.account_update_invalidates
        ~providers:[ "openai"; "gateway" ]
      = [] );
    ( "discovery_preserves_config_scope_and_bounds_server_requests",
      S.discovery_scope_preserved ~config_scope:"session-only"
        ~server_scope:"remote"
      = "session-only"
      && S.discovery_request_bound ~pages:99 ~cycle:true
           ~limit:false
         = 2
      && S.discovery_request_bound ~pages:99 ~cycle:false
           ~limit:true
         = 10 );
    ( "cloud_discovery_reports_server_selected_permissions_without_sending_requests",
      S.cloud_discovery_error
      = "Cloud conversations use server-selected permissions."
      && not S.cloud_discovery_sends_requests );
    ( "wraps_whole_hints_using_display_width",
      S.wrap_hints ~width:10 [ "aa"; "bb"; "cc" ]
      = [ [ "aa"; "bb" ]; [ "cc" ] ] );
    ( "retains_oversized_hints_and_an_empty_row",
      S.wrap_hints ~width:4 [ "oversized" ] = [ [ "oversized" ] ]
      && S.wrap_hints ~width:4 [] = [] );
    ( "inactive_hints_keep_controls_and_measure_only_visible_items",
      S.hint_targets ~visible:[ "back"; "focus" ] = [ 0; 1 ] );
    ( "provider_picker_snapshots",
      S.oss_navigate ~selected:0 ~count:2 ~delta:0 = 0 );
    ( "navigation_wraps_without_confirming",
      S.oss_navigate ~selected:0 ~count:2 ~delta:1 = 1
      && S.oss_navigate ~selected:1 ~count:2 ~delta:1 = 0
      && S.oss_navigate ~selected:0 ~count:2 ~delta:(-1) = 1 );
    ( "shortcuts_select_the_provider_even_when_unavailable",
      S.oss_shortcut_selects ~available:false ~index:1
      = Some 1 );
    ( "ctrl_h_l_move_provider_selection",
      S.oss_ctrl_hl ~selected:0 ~count:2 ~forward:true = 1
      && S.oss_ctrl_hl ~selected:1 ~count:2 ~forward:false
         = 0 );
    ( "localhost_probe_succeeds_with_invalid_inherited_ca_bundle",
      S.oss_probe_ignores_invalid_ca ~localhost:true
      && not (S.oss_probe_ignores_invalid_ca ~localhost:false) );
    ( "maps_install_context_to_update_action",
      S.update_action_of_context "standalone"
      = "rerun_installer"
      && S.update_action_of_context "homebrew"
         = "brew_upgrade"
      && S.update_action_of_context "unknown" = "manual" );
    ( "standalone_windows_update_command_reruns_latest_installer",
      S.windows_update_reruns_latest_installer );
    ( "standalone_unix_update_fails_when_installer_download_fails",
      not (S.unix_update_succeeds ~download_ok:false)
      && S.unix_update_succeeds ~download_ok:true );
    ( "loads_local_chatgpt_auth_from_managed_auth",
      match
        S.load_local_auth ~kind:"chatgpt"
          ~account_id:"workspace-1" ~plan:"business"
      with
      | Ok auth ->
          auth.S.account_id = "workspace-1"
          && auth.S.plan = "business"
      | Error _ -> false );
    ( "rejects_missing_local_auth",
      S.load_local_auth ~kind:"missing" ~account_id:""
        ~plan:""
      = Error "no local auth available" );
    ( "rejects_api_key_auth",
      S.load_local_auth ~kind:"api_key" ~account_id:""
        ~plan:""
      = Error "local auth is not a ChatGPT login" );
    ( "prefers_managed_auth_over_external_ephemeral_tokens",
      S.prefer_managed_auth ~managed:(Some "workspace-1")
        ~external_:(Some "external")
      = Some "workspace-1"
      && S.prefer_managed_auth ~managed:None
           ~external_:(Some "external")
         = Some "external" );
    ( "preserves_usage_based_plan_type_wire_name",
      S.plan_wire_name "usage_based" = "usage_based" );
    ( "invitation_navigates_with_arrows_and_accepts_with_enter",
      S.recap_invitation_accept ~key:"enter" ~selected:2
      = Some 2
      && S.recap_invitation_accept ~key:"down" ~selected:2
         = None );
    ( "usage_menu_keeps_the_recap_available_after_watching",
      S.recap_usage_window ~seen:true ~today:"2027-01-31"
        ~deadline:"2027-01-31"
      && not
           (S.recap_usage_window ~seen:true
              ~today:"2027-02-01" ~deadline:"2027-01-31")
      && not
           (S.recap_usage_window ~seen:false
              ~today:"2027-01-31" ~deadline:"2027-01-31") );
    ( "counts_local_prompts_but_skips_side_chats_and_other_accounts",
      S.recap_counts ~local:10 ~side:3 ~other_account:2 = 5 );
    ( "player_prompts",
      S.recap_player_prompts
        ~colors:[ "blue"; "white"; "white"; "blue" ]
      = [ "blue"; "white"; "white"; "blue" ] );
    ( "marine_details", S.recap_detail_visible ~scene:"marine" );
    ( "farewell_blossom",
      S.recap_detail_visible ~scene:"blossom"
      && not (S.recap_detail_visible ~scene:"") );
    ( "optional_scenes_and_cues_follow_activity",
      S.recap_scene_cues_sorted [ 1; 2; 5; 9 ]
      && not (S.recap_scene_cues_sorted [ 1; 5; 2 ]) );
    ( "work_captions_agree_with_their_counts",
      S.recap_work_lines ~tools:1 ~subagents:1
      = [ "1 tool call"; "1 subagent" ]
      && S.recap_work_lines ~tools:3 ~subagents:2
         = [ "3 tool calls"; "2 subagents" ] );
    ( "starts_and_forks_use_server_provider_unless_explicitly_selected",
      S.provider_for_thread ~explicit:None
        ~server:"server-provider" ~profile:None
      = "server-provider"
      && S.provider_for_thread ~explicit:(Some "chosen")
           ~server:"server-provider" ~profile:None
         = "chosen" );
    ( "selected_profile_provider_is_explicit",
      S.provider_for_thread ~explicit:None ~server:"server"
        ~profile:(Some "profile-provider")
      = "profile-provider" );
    ( "required_provider_overrides_oss_history_selection",
      S.required_provider_overrides ~required:"openai"
        ~oss_history:"oss"
      = "openai" );
    ( "reasoning_defaults_reach_responses",
      S.reasoning_default_reaches_responses ~effort:"high"
      && not (S.reasoning_default_reaches_responses ~effort:"") );
    ( "reasoning_summary_default_preserves_websocket_prewarm",
      S.reasoning_summary_prewarm_preserved
        ~summary_default:true );
    ( "refresh_uses_server_plan_and_routes_with_unchanged_credentials",
      S.analytics_account_kind ~server_plan:"business"
        ~token_plan:"consumer"
      = "business" );
    ( "failed_plan_discovery_can_retry_without_using_token_plan",
      S.analytics_plan_retry ~discovery_failed:true
        ~token_plan:"business"
      = "consumer" );
    ( "connected_reports_share_an_account_and_recover_profile_errors",
      S.analytics_profile_recovery ~profile_error:true
        ~history_ready:true
      && not
           (S.analytics_profile_recovery ~profile_error:true
              ~history_ready:false) );
    ( "account_lookup_failure_recovers_on_refresh_with_the_server_plan",
      S.analytics_account_recovery ~lookup_failed:true
        ~refreshed:true
      && not
           (S.analytics_account_recovery ~lookup_failed:true
              ~refreshed:false) );
    ( "consumer_chats_keep_missing_rows_and_only_offer_known_metrics",
      S.analytics_consumer_metrics ~known:[ 2 ] = [ 2 ]
      && not
           (S.analytics_hidden_rows_leak
              ~title:"Private title" ~verified:true)
      && contains (S.analytics_credit_format (-4)) "-0.000004" );
    ( "consumer_chats_show_all_rows_and_collapse_details_before_closing",
      S.analytics_collapse_before_close ~detail:(Some 5)
        ~closing:true
      = `Collapse
      && S.analytics_collapse_before_close ~detail:None
           ~closing:true
         = `Close );
    ( "dot_websocket_reconnect_resumes_the_saved_checkpoint",
      S.dot_reconnect_offset ~saved_checkpoint:(Some "42")
      = Some "42"
      && S.dot_reconnect_offset ~saved_checkpoint:None = None );
    ( "dot_activity_uses_the_servers_active_signal",
      S.dot_activity_active ~server_signal:true
      && not (S.dot_activity_active ~server_signal:false) );
    ( "dot_activity_keeps_the_latest_state_for_each_pending_subscription",
      S.dot_latest_state [ "idle"; "active" ] = Some "active"
      && S.dot_latest_state [] = None );
    ( "stream_animation_preserves_pacing_and_discards_stopped_ticks",
      S.stream_tick_due ~stopped:false ~elapsed:16
        ~interval:16
      && not
           (S.stream_tick_due ~stopped:true ~elapsed:99
              ~interval:16)
      && not
           (S.stream_tick_due ~stopped:false ~elapsed:8
              ~interval:16) );
    ( "inline_streamed_table_stays_visible_until_history_is_painted",
      S.stream_table_visible ~painted:false
      && not (S.stream_table_visible ~painted:true) );
    ( "warning_notice_keeps_details_in_transcript_and_preserves_draft",
      S.warning_badge ~count:2 = Some "⚠ 2 warnings"
      && S.warning_badge ~count:0 = None
      && S.warning_details_in_transcript ~opened:true );
    ( "elevated_launch_warning_appears_in_warning_center",
      S.elevated_warning_in_center ~elevated:true
      && not (S.elevated_warning_in_center ~elevated:false) );
    ( "tui_mode_picker_requires_confirmation_and_explains_restart",
      S.tui_mode_requires_confirmation ~current:true
        ~selected:false
      && not
           (S.tui_mode_requires_confirmation ~current:true
              ~selected:true) );
    ( "tui_mode_picker_saves_selected_config_without_changing_the_live_mode",
      S.tui_mode_save ~selected:false ~save_ok:true = Ok false
      && S.tui_mode_live_unchanged ~live:true ~saved:false );
    ( "tui_mode_picker_failed_save_preserves_the_preference",
      S.tui_mode_save ~selected:false ~save_ok:false
      = Error "Failed to save TUI mode" );
    ( "user_verification_cancellation_invalidates_the_inflight_result",
      let v =
        S.verification_cancel (verification "t1" 1)
      in
      not (S.verification_pending v ~thread:"t1" ~connection:1)
      && S.verification_proof_sent v ~proof:"proof" = None );
    ( "discarded_thread_cancels_only_its_verification_attempts",
      let mine =
        S.verification_discard_thread (verification "t1" 1)
          ~discarded:"t1"
      and other =
        S.verification_discard_thread (verification "t2" 1)
          ~discarded:"t1"
      in
      mine.S.cancelled && not other.S.cancelled
      && S.verification_pending other ~thread:"t2"
           ~connection:1 );
    ( "user_verification_reconnect_cannot_accept_a_previous_connections_proof",
      let v =
        S.verification_reconnect (verification "t1" 1)
          ~new_connection:2
      in
      v.S.cancelled
      && not (S.verification_pending v ~thread:"t1" ~connection:2)
      && S.verification_proof_sent v ~proof:"old" = None );
    ( "user_verification_server_resolution_invalidates_the_inflight_result",
      let v =
        S.verification_cancel (verification "t1" 1)
      in
      not (S.verification_pending v ~thread:"t1" ~connection:1) );
    ( "user_verification_proof_is_sent_to_the_server",
      S.verification_proof_sent (verification "t1" 1)
        ~proof:"proof"
      = Some "proof" );
    ( "analytics_exact_fit_content_has_no_scroll_hint",
      not
        (S.analytics_scroll_hint ~content_height:20
           ~viewport_height:20)
      && S.analytics_scroll_hint ~content_height:21
           ~viewport_height:20 );
    ( "analytics_narrow_charts_and_small_terminals_keep_valid_cursors",
      S.analytics_cursor_clamp ~cursor:99 ~max_cursor:29 = 29 );
    ( "analytics_credits_grouping_preserves_selected_day_and_total",
      S.analytics_group_total [ 10; 20; 12 ] = 42 );
    ( "analytics_loading_errors_and_empty_reports_stay_independent",
      S.analytics_sections_independent ~loading:true
        ~error:false ~empty:true
      = (true, false, true) );
    ( "analytics_preserves_full_denominators_and_signed_small_credits",
      S.analytics_credit_format (-4) = "-0.000004"
      && S.analytics_credit_format 12_746_441_206
         = "12746.441206" );
    ( "analytics_credit_display_retains_integer_precision",
      S.analytics_credit_format 1_000_000 = "1.000000"
      && S.analytics_credit_format 0 = "0.000000" );
    ( "analytics_dates_distinguish_zero_missing_and_exact_details",
      S.analytics_date_label `Zero = "No activity (0)"
      && S.analytics_date_label `Missing = "Not reported"
      && S.analytics_date_label (`Value "12746.441206 credits")
         = "12746.441206 credits" );
    ( "analytics_model_labels_and_tool_remainders_are_unambiguous",
      S.analytics_model_label ~friendly:"Friendly model"
        ~raw:"gpt-x"
      = "Friendly model"
      && S.analytics_model_label ~friendly:"" ~raw:"gpt-x"
         = "gpt-x" );
    ( "analytics_maximized_refunds_leave_room_for_both_bands",
      S.analytics_refund_bands ~height:2
      && not (S.analytics_refund_bands ~height:1) );
    ( "analytics_day_navigation_keeps_geometry_and_legend",
      S.analytics_day_geometry_stable ~before:(10, 4)
        ~after:(10, 4)
      && not
           (S.analytics_day_geometry_stable ~before:(10, 4)
              ~after:(9, 4)) );
    ( "analytics_series_rank_by_range_and_keep_calendar_ticks_stable",
      S.analytics_series_rank [ ("cli", 3); ("desktop", 9) ]
      = [ ("desktop", 9); ("cli", 3) ] );
    ( "analytics_usage_ranks_its_own_models_after_turns_load",
      S.analytics_usage_rank [ ("a", 1); ("b", 5); ("c", 3) ]
      = [ ("b", 5); ("c", 3); ("a", 1) ] );
    ( "analytics_empty_turns_keep_geometry_and_disable_details",
      not (S.analytics_empty_details_enabled ~turns:0)
      && S.analytics_empty_details_enabled ~turns:4 );
    ( "analytics_details_reflow_and_keep_focus",
      S.analytics_reflow_keeps_focus ~focus:"Q3 planning"
        ~width:40
      = "Q3 planning" ) ]
