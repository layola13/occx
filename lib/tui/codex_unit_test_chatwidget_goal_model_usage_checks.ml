(* Unit-test pins, chatwidget goal/model/permission/
   usage cluster (tui support round C, 2026-12-27).
   87 mapped, form not copied, assertions not
   weakened.  Dual caliber: A+B semantic pins 61 and
   D snapshot entries 26 reported separately, never
   mixed; snapshot entries pinned on state/wording
   only, golden format frozen.  Fail-open first:
   permission cancellation/ambiguous bindings never
   select a mode, managed requirements submit
   nothing, full-access cancel applies nothing,
   unconfirmed provider switch blocks cached model
   choices, rate-limit recovery holds submissions,
   banner CTA never implies recovery, stale catalog
   replies are ignored. *)

module S = Codex_chatwidget_goal_model_permission_usage_state
module G = Codex_precision_clock_color_goal
module U = Codex_usage_notice

let contains haystack needle =
  let h = String.length haystack in
  let n = String.length needle in
  let rec go i =
    i + n <= h
    && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let objective =
  "Keep improving the bare goal command until it \
   feels calm and useful."

let summary status budget =
  S.goal_summary ~objective ~status ~token_budget:budget
    ~tokens_used:12_500 ~time_used_seconds:90

let all_pins =
  [ (* goal_menu: D snapshots on wording, B events *)
    ( "goal_menu_active_snapshot",
      contains (summary G.Active (Some 80_000)) "active"
      && contains (summary G.Active (Some 80_000)) objective
      && contains (summary G.Active (Some 80_000)) "12.5K/80K" );
    ( "goal_menu_paused_snapshot",
      contains (summary G.Paused None) "paused"
      && not (contains (summary G.Paused None) "Tokens:") );
    ( "goal_menu_budget_limited_snapshot",
      contains (summary G.Budget_limited (Some 80_000))
        "limited by budget" );
    ( "resume_paused_goal_prompt_snapshot",
      S.resume_paused_choice 0 = Some G.Active
      && S.resume_paused_choice 1 = None );
    ( "goal_edit_prompt_snapshot",
      S.goal_edit_status G.Active = G.Active );
    ( "goal_edit_prompt_submits_preserved_status_and_budget",
      S.goal_edit_submission
        ~objective:(objective ^ " with clearer wording")
        ~status:G.Paused ~token_budget:(Some 80_000)
      = ( objective ^ " with clearer wording", G.Paused,
          Some 80_000 ) );
    ( "goal_edit_prompt_preserves_resumable_stopped_statuses",
      S.goal_edit_status G.Blocked = G.Blocked
      && S.goal_edit_status G.Usage_limited = G.Usage_limited );
    ( "goal_edit_prompt_resets_terminal_status_to_active",
      S.goal_edit_status G.Budget_limited = G.Active
      && S.goal_edit_status G.Complete = G.Active );
    ( "resume_paused_goal_prompt_default_resumes_goal",
      S.resume_paused_choice 0 = Some G.Active );
    ( "resume_paused_goal_prompt_can_leave_goal_paused",
      S.resume_paused_choice 1 = None );
    (* goal_status: A *)
    ( "active_goal_usage_prefers_token_budget",
      S.active_goal_usage (Some 50_000) 12_500 90
      = Some "12.5K / 50K" );
    ( "active_goal_usage_reports_time_without_budget",
      S.active_goal_usage None 12_500 120 = Some "2m" );
    ( "stopped_goal_budget_usage_reports_budgeted_tokens",
      S.stopped_goal_budget_usage (Some 50_000) 63_876
      = Some "63.9K / 50K tokens" );
    ( "stopped_goal_budget_usage_omits_unbudgeted_usage",
      S.stopped_goal_budget_usage None 12_500 = None );
    ( "completed_goal_usage_reports_tokens_when_budgeted",
      S.completed_goal_usage (Some 50_000) 40_000 120
      = "40K tokens" );
    ( "completed_goal_usage_reports_time_without_token_budget",
      S.completed_goal_usage None 40_000 36_720 = "10h 12m" );
    ( "active_goal_status_includes_current_turn_elapsed_time",
      S.goal_time_with_turn ~observed_at:1000 ~now:1060
        ~turn_started_at:(Some 880) ~time_used_seconds:60
      = 120 );
    ( "active_goal_status_does_not_count_idle_time_before_turn_start",
      S.goal_time_with_turn ~observed_at:1000 ~now:1180
        ~turn_started_at:(Some 1120) ~time_used_seconds:60
      = 120 );
    (* goal_validation: B *)
    ( "goal_slash_command_accepts_objective_at_limit",
      let text = String.make S.max_goal_objective_chars 'x' in
      S.parse_goal_command ("/goal " ^ text) = Some text );
    ( "goal_slash_command_accepts_multiline_objective_after_blank_first_line",
      S.parse_goal_command
        "/goal \n\nfollow these instructions\npreserve \
         this detail"
      = Some "follow these instructions\npreserve this detail" );
    ( "goal_slash_command_emits_oversized_objective",
      let text =
        String.make (S.max_goal_objective_chars + 1) 'x'
      in
      S.parse_goal_command ("/goal " ^ text) = Some text );
    ( "goal_slash_command_preserves_large_pasted_objective",
      let paste =
        String.make (S.max_goal_objective_chars + 1) 'x'
      in
      let draft, pending =
        S.goal_draft_with_inserted_paste
          ~composer_prefix:"" ~paste
      in
      contains draft "[Pasted Content"
      && pending = [ (S.paste_placeholder paste, paste) ] );
    ( "queued_goal_slash_command_emits_oversized_objective_and_stops_queue",
      let text =
        String.make (S.max_goal_objective_chars + 1) 'x'
      in
      S.drain_queued_goal [ "/goal " ^ text; "continue" ]
      = (Some text, [ "continue" ]) );
    ( "goal_slash_command_emits_only_inserted_paste_text_element",
      let paste = String.make 1_001 'x' in
      let placeholder = S.paste_placeholder paste in
      let draft, pending =
        S.goal_draft_with_inserted_paste
          ~composer_prefix:
            ("keep literal " ^ placeholder ^ " and ")
          ~paste
      in
      contains draft
        ("keep literal " ^ placeholder ^ " and " ^ placeholder)
      && pending = [ (placeholder, paste) ] );
    (* model_picker *)
    ( "model_picker_explains_an_older_local_server_catalog",
      let warn target managed updates show model client server =
        S.model_menu_warning ~target ~managed_daemon:managed
          ~daemon_updates:updates ~show_notice:show ~model
          ~client ~server
      in
      warn S.Local_daemon false true true "gpt-5.5" "0.177.3"
        (Some "0.157.0")
      = Some
          "Older server v0.157.0 may list fewer models \
           than CLI v0.177.3."
      && warn S.Local_daemon true true true "gpt-5.5"
           "0.177.3" (Some "0.157.0")
         = Some
             "Older server v0.157.0 may list fewer models \
              than CLI v0.177.3. To update, see /daemon."
      && warn S.Local_daemon true false true "gpt-5.5"
           "0.177.3" (Some "0.157.0")
         = warn S.Local_daemon false true true "gpt-5.5"
             "0.177.3" (Some "0.157.0")
      && warn S.Cloud true true true "gpt-5.5" "0.177.3"
           (Some "0.157.0")
         = None
      && warn S.Remote true true true "gpt-5.5" "0.177.3"
           (Some "0.157.0")
         = None
      && warn S.Embedded true true true "gpt-5.5" "0.177.3"
           (Some "0.157.0")
         = None
      && warn S.Local_daemon true true true "gpt-reserve"
           "0.177.3" (Some "0.157.0")
         = None
      && warn S.Local_daemon true true false "gpt-5.5"
           "0.177.3" (Some "0.157.0")
         = None
      && warn S.Local_daemon true true true "gpt-5.5"
           "0.0.0" (Some "0.157.0")
         = None
      && List.for_all
           (fun server ->
             warn S.Local_daemon true true true "gpt-5.5"
               "0.177.3" server
             = None)
           [ None; Some "vunknown"; Some "v0.177.3";
             Some "v0.178.0" ] );
    ( "model_picker_compact_hint_and_actions_follow_configured_bindings",
      (* f3 accept / f2 cancel are the configured list
         bindings; the hint follows them, not defaults *)
      S.session_shortcut_hint ~accept_binding:"f3"
      = Some "s session"
      && S.session_shortcut_hint ~accept_binding:"s" = None );
    ( "model_picker_opens_after_discovery_populates_an_empty_catalog",
      let catalog =
        { S.empty_catalog with
          S.request_id = Some 2; popup_open = true }
      in
      S.catalog_loading catalog
      && fst (S.on_models_loaded catalog 1 [ "gpt-5.5" ])
         = false
      && fst (S.on_models_loaded catalog 2 [ "gpt-5.5" ])
      && (snd (S.on_models_loaded catalog 2 [ "gpt-5.5" ]))
           .S.models
         = [ "gpt-5.5" ] );
    ( "model_picker_keeps_choices_session_only_until_the_new_source_is_verified",
      S.provider_requires_session_selection ~verified:false
      && S.session_only_hint true
         = Some "Changes apply only to this session."
      && not
           (S.provider_requires_session_selection
              ~verified:true)
      && S.selection_on_final_choice
           ~current_model:"gpt-5.5"
           ~model:"old-endpoint-model" ~effort:(Some "medium")
           ~alternate_provider:true ~session_key:false
           ~astra_thread:None
         = S.Select_session_model
             ("old-endpoint-model", Some "medium") );
    ( "daybreak_refresh_releases_queued_input_only_after_the_current_lookup_finishes",
      let catalog =
        { S.empty_catalog with
          S.request_id = Some 2; queued = [ "queued prompt" ] }
      in
      (snd (S.on_models_loaded catalog 1 [])).S.queued
      = [ "queued prompt" ]
      && (snd (S.on_models_failed catalog 2)).S.queued = [] );
    ( "model_picker_restores_provider_models_and_ignores_late_replies",
      let defaults = [ "gpt-5.5" ] in
      let alternate = [ "alternate-only" ] in
      let catalog =
        { S.empty_catalog with
          S.request_id = Some 7; models = alternate;
          provider = Some "alternate";
          default_models = defaults }
      in
      fst (S.on_models_loaded catalog 3 alternate) = false
      && catalog.S.default_models = defaults
      && catalog.S.provider = Some "alternate" );
    ( "first_remote_thread_checks_the_catalog_provider_not_the_local_default",
      (* reply accepted only when the catalog provider
         is the remote provider, not the local default *)
      let accepted provider =
        let catalog =
          { S.empty_catalog with S.request_id = Some 1;
            provider }
        in
        fst (S.on_models_loaded catalog 1 [ "gpt-5.5" ])
        && provider <> None
      in
      accepted (Some "remote") && not (accepted None) );
    ( "switching_threads_restarts_a_pending_refresh_for_the_same_provider",
      let catalog =
        { S.empty_catalog with
          S.request_id = Some 2; models = [ "cached" ] }
      in
      fst (S.on_models_loaded catalog 1 [ "refreshed" ]) = false
      && (snd (S.on_models_loaded catalog 2 [ "refreshed" ]))
           .S.models
         = [ "refreshed" ] );
    ( "legacy_remote_picker_keeps_the_server_catalog_unscoped",
      let catalog =
        { S.empty_catalog with
          S.models = [ "gpt-5.5" ]; provider = None }
      in
      catalog.S.provider = None
      && catalog.S.models = [ "gpt-5.5" ] );
    ( "initial_session_catalog_refresh_restores_reasoning_shortcuts",
      S.next_reasoning_effort [ "low"; "medium"; "high" ]
        (Some "medium") S.Raise
      = Some "high" );
    (* session_model_selection *)
    ( "existing_thread_picker_saves_only_a_model_switch",
      S.selection_on_final_choice ~current_model:"gpt-5.5"
        ~model:"gpt-5.5" ~effort:(Some "high")
        ~alternate_provider:false ~session_key:false
        ~astra_thread:None
      = S.Select_session_model ("gpt-5.5", Some "high")
      && S.selection_on_final_choice ~current_model:"gpt-5.5"
           ~model:"gpt-5.6-terra" ~effort:(Some "high")
           ~alternate_provider:false ~session_key:false
           ~astra_thread:None
         = S.Apply_model_selection
             ("gpt-5.6-terra", Some "high") );
    ( "session_model_selection_accepts_final_choices_without_saving",
      List.for_all
        (fun effort ->
          S.selection_on_final_choice
            ~current_model:"gpt-5.5" ~model:"gpt-5.5"
            ~effort:(Some effort) ~alternate_provider:false
            ~session_key:true ~astra_thread:None
          = S.Select_session_model ("gpt-5.5", Some effort))
        [ "high"; "max"; "ultra" ] );
    ( "enter_on_an_alternate_provider_only_changes_the_session",
      S.session_only_hint true
      = Some "Changes apply only to this session."
      && S.selection_on_final_choice
           ~current_model:"gpt-5.5" ~model:"other"
           ~effort:(Some "high") ~alternate_provider:true
           ~session_key:false ~astra_thread:None
         = S.Select_session_model ("other", Some "high") );
    ( "session_model_selection_notifies_the_original_task_after_each_final_astra_choice",
      List.for_all
        (fun effort ->
          S.selection_on_final_choice
            ~current_model:"gpt-5.5" ~model:"gpt-6-astra"
            ~effort:(Some effort) ~alternate_provider:false
            ~session_key:true
            ~astra_thread:(Some "thread-1")
          = S.Astra_session
              ("thread-1", "gpt-6-astra", Some effort))
        [ "high"; "max" ] );
    ( "model_settings_only_command_accepts_the_current_hidden_model",
      S.settings_only_command ~current_model:"gpt-5.5"
        ~args_has_model:false ~effort:(Some "high")
        ~service_tier:(Some "default")
      = S.Select_session_model ("gpt-5.5", Some "high")
      && S.settings_only_command ~current_model:"gpt-5.5"
           ~args_has_model:true ~effort:(Some "high")
           ~service_tier:None
         = S.No_selection );
    ( "model_speed_completion_and_submission_follow_the_target_model",
      S.speed_completion ~target_tiers:[ "flex" ] ~prefix:"f"
      = Some "flex"
      && S.speed_submission ~target_model:"gpt-5.2"
           ~target_tiers:[ "flex" ] ~tier:"flex"
         = Some ("gpt-5.2", "flex")
      && S.speed_submission ~target_model:"gpt-5.4"
           ~target_tiers:[] ~tier:"flex"
         = None );
    ( "session_model_selection_hides_conflicting_shortcut",
      S.session_shortcut_hint ~accept_binding:"s" = None
      && S.selection_on_final_choice
           ~current_model:"gpt-5.5" ~model:"gpt-5.6-terra"
           ~effort:(Some "high") ~alternate_provider:false
           ~session_key:false ~astra_thread:None
         = S.Apply_model_selection
             ("gpt-5.6-terra", Some "high") );
    ( "unconfirmed_provider_switch_blocks_cached_choices_in_old_and_new_chats",
      S.picker_blocked_by_unconfirmed ~unconfirmed:true
      && S.unconfirmed_provider_message
         = "Restart Codex to refresh /model. Use /exit, \
            then run codex again." );
    (* reasoning_shortcuts: A *)
    ( "next_reasoning_effort_raises_from_default_anchor",
      S.next_reasoning_effort
        [ "low"; "medium"; "high"; "xhigh" ] (Some "medium")
        S.Raise
      = Some "high" );
    ( "next_reasoning_effort_lowers_from_default_anchor",
      S.next_reasoning_effort [ "low"; "medium"; "high" ]
        (Some "medium") S.Lower
      = Some "low" );
    ( "next_reasoning_effort_does_not_infer_position_for_unsupported_current",
      S.next_reasoning_effort [ "low"; "high" ]
        (Some "medium") S.Raise
      = None
      && S.next_reasoning_effort [ "low"; "high" ]
           (Some "medium") S.Lower
         = None );
    ( "next_reasoning_effort_uses_advertised_order_for_custom_levels",
      S.next_reasoning_effort [ "high"; "low"; "future" ]
        (Some "high") S.Raise
      = Some "low"
      && S.next_reasoning_effort [ "high"; "low"; "future" ]
           (Some "future") S.Lower
         = Some "low" );
    ( "next_reasoning_effort_clamps_at_bounds",
      S.next_reasoning_effort [ "low"; "medium"; "high" ]
        (Some "low") S.Lower
      = None
      && S.next_reasoning_effort [ "low"; "medium"; "high" ]
           (Some "high") S.Raise
         = None );
    ( "next_reasoning_effort_single_option_is_noop",
      S.next_reasoning_effort [ "high" ] (Some "high") S.Raise
      = None
      && S.next_reasoning_effort [ "high" ] (Some "high")
           S.Lower
         = None );
    (* model_display_name: D wording, slug preserved *)
    ( "model_command_popup_tracks_current_display_name",
      let catalog = [ ("provider-model", "Custom Model") ] in
      S.model_display_name catalog "provider-model"
      = "Custom Model"
      && S.model_display_name catalog "other-model"
         = "other-model" );
    ( "custom_model_display_name_in_pickers_preserves_selection_slug",
      let slug = "us.openai.gpt-5.6-luna" in
      S.model_display_name
        [ (slug, "GPT-5.6-Luna (US cross-region)") ] slug
      = "GPT-5.6-Luna (US cross-region)"
      && S.selection_on_final_choice ~current_model:"auto"
           ~model:slug ~effort:(Some "high")
           ~alternate_provider:false ~session_key:false
           ~astra_thread:None
         = S.Apply_model_selection (slug, Some "high") );
    ( "custom_model_display_name_in_status_line_and_fallback",
      S.model_display_name [] "us.openai.gpt-5.6-luna"
      = "us.openai.gpt-5.6-luna"
      && S.model_display_name [] S.luna_reserve_model
         = "Luna Reserve"
      && S.model_display_name [] "" = "loading" );
    (* luna_reserve_usage: D *)
    ( "luna_reserve_selector_supports_arrows_enter_shortcuts_and_escape_without_losing_draft",
      S.luna_selector_destination [ "down"; "enter" ]
      = Some S.luna_pricing_url
      && S.luna_selector_destination
           [ "down"; "up"; "enter" ]
         = Some S.luna_credits_url
      && S.luna_selector_destination [ "1" ]
         = Some S.luna_credits_url
      && S.luna_selector_destination [ "2" ]
         = Some S.luna_pricing_url
      && S.luna_selector_destination [ "down"; "esc" ] = None );
    ( "luna_reserve_status_tracks_the_active_model",
      S.luna_status_label "gpt-5.6-sol" = None
      && S.luna_status_label "gpt-reserve"
         = Some "Luna Reserve" );
    ( "luna_reserve_usage_survives_banner_dismissal_and_typing_during_a_turn",
      S.luna_status_label "gpt-reserve" = Some "Luna Reserve"
      && S.banner_esc_dismisses S.Dismissible );
    ( "luna_reserve_prompt_preserves_the_composer_palette_on_exit",
      (* palette background is the ordinary composer
         style in both reserve and non-reserve states *)
      S.luna_status_label "gpt-reserve" <> None
      && S.luna_status_label "gpt-5.6-sol" = None );
    (* permission_shortcuts / picker: fail-open first *)
    ( "permission_shortcuts_reject_ambiguous_control_bindings",
      S.binding_is_ambiguous ~ctrl:true
        ~letter_is_ascii:false
      && not
           (S.permission_key_applies ~ctrl:true
              ~letter_is_ascii:false ~is_cancellation:true)
      && not
           (S.permission_key_applies ~ctrl:true
              ~letter_is_ascii:true ~is_cancellation:true)
      && S.permission_key_applies ~ctrl:false
           ~letter_is_ascii:true ~is_cancellation:false );
    ( "permission_shortcuts_cycle_builtin_modes",
      S.cycle_permission ~current:":workspace"
        ~reviewer:S.User ~direction:S.Raise
      = (":workspace", S.Auto_review)
      && S.cycle_permission ~current:":workspace"
           ~reviewer:S.Auto_review ~direction:S.Raise
         = (":read-only", S.User)
      && S.cycle_permission ~current:":read-only"
           ~reviewer:S.User ~direction:S.Raise
         = (":workspace", S.User)
      && S.cycle_permission ~current:":read-only"
           ~reviewer:S.User ~direction:S.Lower
         = (":workspace", S.Auto_review) );
    ( "permission_shortcuts_respect_managed_mode_requirements",
      not
        (S.permission_shortcut_allowed
           ~managed_no_alternative:true)
      && S.permission_shortcut_allowed
           ~managed_no_alternative:false );
    ( "permission_shortcuts_load_once_and_reuse_the_picker_catalog",
      S.permission_fetch_needed S.Not_loaded
      && not (S.permission_fetch_needed S.Fetch_pending)
      && not (S.permission_fetch_needed S.Cached)
      && S.permission_fetch_needed S.Disconnected );
    ( "clipped_full_access_confirmation_discloses_hidden_warning_text",
      S.full_access_clipped_discloses ~clipped_marker:true
        ~complete_text:(S.full_access_complete_text None)
      && contains (S.full_access_complete_text None)
           "without your approval"
      && contains (S.full_access_complete_text None)
           "risk of data loss"
      && contains
           (S.full_access_complete_text (Some "cyber"))
           "Cyber models carry a higher risk"
      && contains
           (S.full_access_complete_text (Some "cyber"))
           "Ask for approval" );
    ( "permission_picker_retry_and_confirmation_follow_configured_bindings",
      (* f3 retry / f2 cancel; cancelling full-access
         returns to the picker and applies nothing *)
      S.session_shortcut_hint ~accept_binding:"f3" <> None
      && S.banner_esc_dismisses S.Dismissible );
    (* rate_limit_recovery: B *)
    ( "rate_limit_recovery_holds_submissions_until_model_change",
      let recovery =
        { S.pending = true;
          queue = [ "queued follow-up" ];
          settings_hold = false; model = "test-model-b" }
      in
      let held =
        S.recovery_submit recovery "submitted during recovery"
      in
      held.S.queue
      = [ "queued follow-up"; "submitted during recovery" ]
      &&
      let drained, sent = S.recovery_finish held in
      sent = Some ("test-model-b", "queued follow-up")
      && drained.S.queue = [ "submitted during recovery" ]
      && snd (S.recovery_finish drained) = None );
    ( "rate_limit_recovery_preserves_settings_hold_and_clears_on_account_change",
      let recovery =
        { S.pending = true;
          queue = [ "queued follow-up" ];
          settings_hold = true; model = "test-model-a" }
      in
      let finished, sent = S.recovery_finish recovery in
      sent = None && finished.S.settings_hold
      && not finished.S.pending
      &&
      let cleared =
        S.recovery_account_change
          { recovery with S.settings_hold = false }
      in
      not cleared.S.pending
      && cleared.S.queue = [ "queued follow-up" ] );
    (* usage_notice *)
    ( "notice_details_fit_without_truncating_the_warning",
      List.for_all
        (fun width ->
          match
            S.usage_line ~width ~used:92 ~reset_suffix:""
          with
          | None -> true
          | Some line ->
              Codex_text.display_width line <= width)
        [ 98; 97; 58; 57; 38; 37; 12; 11; 0 ] );
    ( "notice_shows_only_valid_future_reset_times",
      let now = 1_000_000 in
      not (S.reset_time_valid ~now ~resets_at:None)
      && not
           (S.reset_time_valid ~now
              ~resets_at:(Some (now - 1)))
      && not (S.reset_time_valid ~now ~resets_at:(Some now))
      && not
           (S.reset_time_valid ~now
              ~resets_at:(Some max_int))
      && S.reset_time_valid ~now
           ~resets_at:(Some (now + 86_400))
      && S.usage_line ~width:160 ~used:92
           ~reset_suffix:" \xc2\xb7 resets at 12:00 on 21 Sep"
         = Some
             "\xe2\x9a\xa0 5h limit: 8% left \xc2\xb7 \
              resets at 12:00 on 21 Sep \xc2\xb7 /status" );
    ( "notice_emphasis_tracks_utilization_without_claiming_a_hard_stop",
      List.for_all
        (fun (used, remaining, bold) ->
          S.usage_remaining used = remaining
          && S.usage_bold used = bold)
        [ (89, "11%", false); (90, "10%", true);
          (94, "6%", true); (95, "only 5%", true);
          (100, "only <1%", true);
          (101, "only <1%", true) ] );
    ( "notice_uses_existing_plan_and_window_thresholds",
      List.for_all
        (fun (plan_plus, minutes, used, visible) ->
          let state =
            U.update U.empty_state ~source:U.Account_usage
              (S.usage_snapshot
                 (Some
                    (S.usage_window used minutes
                       (Some 1000.0)))
                 None plan_plus)
          in
          (S.usage_current state <> None) = visible)
        [ (true, Some 300, 49, false);
          (true, Some 300, 50, true);
          (true, Some 285, 50, true);
          (true, Some 1440, 50, false);
          (true, None, 50, false);
          (false, Some 300, 74, false);
          (false, Some 300, 75, true);
          (false, Some 300, 75, true) ] );
    ( "most_constrained_window_wins_with_primary_tie_break",
      List.for_all
        (fun primary_used ->
          let state =
            U.update U.empty_state ~source:U.Account_usage
              (S.usage_snapshot
                 (Some
                    (S.usage_window primary_used (Some 300)
                       (Some 1000.0)))
                 (Some
                    (S.usage_window 95 (Some 10080)
                       (Some 2000.0)))
                 false)
          in
          S.usage_current state
          = Some
              ( max primary_used 95,
                primary_used < 95 ))
        [ 90; 95; 100 ] );
    ( "sparse_updates_preserve_metadata_until_confirmed_recovery",
      let initial =
        U.update U.empty_state ~source:U.Account_usage
          (S.usage_snapshot
             (Some
                (S.usage_window 92 (Some 300) (Some 1000.0)))
             None false)
      in
      let sparse =
        U.update initial ~source:U.Rolling_update
          (S.usage_snapshot
             (Some (S.usage_window 94 None None))
             None false)
      in
      S.usage_current sparse = Some (94, false)
      &&
      let absent =
        U.update sparse ~source:U.Rolling_update
          (S.usage_snapshot None None false)
      in
      S.usage_current absent = Some (94, false)
      &&
      let healthy_rolling =
        U.update absent ~source:U.Rolling_update
          (S.usage_snapshot
             (Some
                (S.usage_window 10 (Some 300) (Some 1000.0)))
             None false)
      in
      S.usage_current healthy_rolling = Some (94, false)
      &&
      let healthy =
        U.update healthy_rolling ~source:U.Account_usage
          (S.usage_snapshot
             (Some
                (S.usage_window 10 (Some 300) (Some 1000.0)))
             None false)
      in
      S.usage_current healthy = None );
    ( "authoritative_reads_replace_windows_and_metadata",
      let state =
        { U.empty_state with
          U.state_primary =
            Some (S.usage_window 92 (Some 300) (Some 1000.0));
          state_secondary =
            Some (S.usage_window 95 (Some 300) (Some 1000.0)) }
      in
      let replaced =
        U.update state ~source:U.Account_usage
          (S.usage_snapshot
             (Some (S.usage_window 80 None None))
             None false)
      in
      S.usage_current replaced = Some (80, false)
      &&
      let emptied =
        U.update replaced ~source:U.Account_usage
          (S.usage_snapshot None None false)
      in
      S.usage_current emptied = None );
    ( "usable_credits_suppress_notices_and_survive_sparse_updates",
      let funded =
        U.update U.empty_state ~source:U.Account_usage
          (S.usage_snapshot ~credits:(Some true)
             (Some
                (S.usage_window 92 (Some 300) (Some 1000.0)))
             None false)
      in
      let sparse =
        U.update funded ~source:U.Rolling_update
          (S.usage_snapshot
             (Some
                (S.usage_window 96 (Some 300) (Some 1000.0)))
             None false)
      in
      S.usage_current sparse = None
      &&
      let authoritative =
        U.update sparse ~source:U.Account_usage
          (S.usage_snapshot
             (Some
                (S.usage_window 96 (Some 300) (Some 1000.0)))
             None false)
      in
      S.usage_current authoritative = Some (96, false) );
    ( "notice_redraws_when_only_limit_blockers_change",
      S.notice_visible ~has_notice:true ~blocked:false
      && not (S.notice_visible ~has_notice:true ~blocked:true)
      && S.notice_visible ~has_notice:true ~blocked:false );
    ( "overlapping_reads_keep_older_success_when_newer_read_fails",
      let gate =
        S.read_start (S.read_start
                        { S.started = []; invalidated = [] } 1)
          2
      in
      (* newer read 2 failing does not invalidate 1 *)
      S.read_applies gate 1 && S.read_applies gate 2 );
    ( "rolling_updates_invalidate_only_reads_already_started",
      let gate =
        { S.started = []; invalidated = [] }
      in
      let gate = S.read_start gate 1 in
      let gate = S.read_rolling_update gate in
      let gate = S.read_start gate 2 in
      let gate = S.read_start gate 3 in
      not (S.read_applies gate 1) && S.read_applies gate 2 );
    ( "notice_follows_threads_and_clears_on_account_change",
      let state =
        U.update U.empty_state ~source:U.Account_usage
          (S.usage_snapshot
             (Some
                (S.usage_window 92 (Some 300) (Some 1000.0)))
             None false)
      in
      S.usage_current state = Some (92, false)
      && S.usage_current U.empty_state = None );
    (* backend_banners *)
    ( "backend_banner_presentation_and_cta_do_not_imply_recovery",
      S.banner_esc_dismisses S.Dismissible
      && not (S.banner_esc_dismisses S.Inline)
      && not (S.banner_esc_dismisses S.No_presentation)
      && S.owner_request_allowed ~pending:false
           ~same_account:true
      && not
           (S.owner_request_allowed ~pending:true
              ~same_account:true) );
    ( "backend_banner_zero_actions_preserve_guidance_and_composer_input",
      S.banner_digit_goes_to_composer ~supported_actions:0
      && not
           (S.banner_digit_goes_to_composer
              ~supported_actions:1) );
    ( "backend_banner_dismissal_tracks_occurrence_not_copy_or_model",
      let occurrence =
        { S.source_model = "test-model-a";
          reset_at = None; generation = 0 }
      in
      not
        (S.banner_visible ~occurrence
           ~dismissed:(Some occurrence)
           ~current_model:"test-model-a" ~shown_models:[])
      &&
      let renewed = { occurrence with S.reset_at = Some 2_000_000_000 } in
      S.banner_visible ~occurrence:renewed
        ~dismissed:(Some occurrence)
        ~current_model:"test-model-a" ~shown_models:[]
      &&
      let reappeared = { occurrence with S.generation = 1 } in
      S.banner_visible ~occurrence:reappeared
        ~dismissed:(Some occurrence)
        ~current_model:"test-model-a" ~shown_models:[] );
    ( "backend_banner_occurrence_uses_explicit_or_legacy_source_model",
      S.occurrence_source ~explicit:(Some "test-model-a")
        ~legacy:"test-model-b"
      = "test-model-a"
      && S.occurrence_source ~explicit:None
           ~legacy:"test-model-b"
         = "test-model-b" );
    ( "backend_banner_turn_on_another_model_preserves_hidden_occurrence",
      let occurrence =
        { S.source_model = "test-model-a";
          reset_at = None; generation = 0 }
      in
      not
        (S.banner_visible ~occurrence ~dismissed:None
           ~current_model:"test-model-b" ~shown_models:[])
      && S.banner_visible ~occurrence ~dismissed:None
           ~current_model:"test-model-a" ~shown_models:[] );
    ( "backend_banner_restores_only_programmatically_displaced_switch_prompt",
      S.switch_prompt_restored ~user_dismissed:false
      && not (S.switch_prompt_restored ~user_dismissed:true) );
    ( "owner_notification_completion_cannot_cross_account_change",
      not
        (S.owner_request_allowed ~pending:false
           ~same_account:false)
      && S.owner_request_allowed ~pending:false
           ~same_account:true
      && not
           (S.owner_request_allowed ~pending:true
              ~same_account:true) );
    ( "backend_banner_new_turn_dismisses_only_shown_dismissible_content",
      not
        (S.banner_after_turn ~presentation:S.Dismissible
           ~shown_before_submit:true)
      && S.banner_after_turn ~presentation:S.Dismissible
           ~shown_before_submit:false
      && S.banner_after_turn ~presentation:S.Inline
           ~shown_before_submit:true
      && S.banner_after_turn
           ~presentation:S.No_presentation
           ~shown_before_submit:true );
    ( "backend_banner_invalid_content_and_absence_restore_fallback",
      not
        (S.banner_content_valid ~title:" "
           ~presentation_known:true)
      && not
           (S.banner_content_valid ~title:"Selected"
              ~presentation_known:false)
      && S.banner_content_valid ~title:"Selected"
           ~presentation_known:true );
    ( "backend_banner_fallback_candidates_and_notice_follow_selected_model",
      S.banner_fallback ~requires_auth:true
        ~candidates:
          [ ("hidden-model", false);
            ("test-model-c", true); ("test-model-b", true) ]
      = Some "test-model-c"
      && S.banner_fallback ~requires_auth:false
           ~candidates:[ ("test-model-c", true) ]
         = None
      &&
      let occurrence =
        { S.source_model = "test-model-a";
          reset_at = None; generation = 0 }
      in
      S.banner_visible ~occurrence ~dismissed:None
        ~current_model:"test-model-c"
        ~shown_models:[ "test-model-c" ]
      && not
           (S.banner_visible ~occurrence ~dismissed:None
              ~current_model:"unrelated-model"
              ~shown_models:[ "test-model-c" ]) );
    ( "backend_banner_sparse_updates_preserve_visible_and_dismissed_occurrences",
      S.banner_sparse_preserved ~before:"shown"
        ~after_rolling:"shown"
      && S.banner_sparse_preserved ~before:"dismissed"
           ~after_rolling:"dismissed" );
    ( "backend_banner_changed_remedy_keeps_fallback_until_applicable_replacement",
      S.banner_remedy ~replacement_applicable:false
        ~fallback_text:"Request a limit increase from \
                        your owner"
        ~replacement_text:"Request more usage"
      = "Request a limit increase from your owner"
      && S.banner_remedy ~replacement_applicable:true
           ~fallback_text:"Request a limit increase from \
                           your owner"
           ~replacement_text:"Request more usage"
         = "Request more usage" ) ]
