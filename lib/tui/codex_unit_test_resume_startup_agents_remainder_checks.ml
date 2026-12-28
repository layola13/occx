(* Executable pins for tui support round 9 line F:
   resume-picker sources/archive/preview, MCP startup and
   login, session resume, agents navigation, keymap gate
   and first-screen animation remainder, 86 pins over
   Codex_resume_startup_agents_remainder_state.
   A+B semantic versus D snapshot frozen are counted in
   the census; pin/live dual count 86/0, wiring debt
   registered.  Assertions follow upstream semantics, not
   weakened; fail-open first (stale generations, foreign
   owners, missing metadata and unrechecked login never
   act). *)

module S = Codex_resume_startup_agents_remainder_state

let src ?(owns = false) ?(mode = S.Store_default)
    ?(cursor = None) ?(pending = false) ?(failed = false)
    ?(disconnected = false) ?(generation = 1) backend =
  { S.backend; owns_directory = owns; mode; cursor;
    pending_cursor = pending; failed; disconnected;
    generation }

let row thread row_backend = { S.thread; row_backend }

let login ?(generation = 1) ?(pending = false)
    ?(result = None) ?(browser = None) () =
  { S.login_generation = generation; pending;
    last_result = result; browser_opened_for = browser }

let anim ?(visible = true) ?(spin = 0) ?(opacity = 1.0)
    ?(replaying = false) ?(settled = false) () =
  { S.stage_visible = visible; spin_elapsed = spin; opacity;
    replaying; settled }

let guard ?(sandbox = false) ?(lost = false)
    ?(archived = false) () =
  { S.pending_sandbox_setup = sandbox; lost_events = lost;
    externally_archived = archived }

let all_pins =
  [
    (* resume picker sources *)
    ("directory_filters_only_query_the_backend_that_owns_the_directory",
     S.queried_backends ~filter:S.Cwd_filter
       [ src "cloud"; src ~owns:true "local" ]
     = [ "local" ]
     && S.queried_backends ~filter:S.Repo_filter
          [ src "cloud"; src ~owns:true "local" ]
        = [ "local" ]
     && S.queried_backends ~filter:S.All_sessions
          [ src "cloud"; src ~owns:true "local" ]
        = [ "cloud"; "local" ]
     && S.toolbar_filter_label S.Cwd_filter = "Filter: Cwd"
     && S.empty_state_line ~filter:S.Cwd_filter ~any_rows:false
          ~loading:false
        = "Could not load sessions. Switch to All to see \
           other backends."
     && S.older_sessions_error_label ~has_rows:true
        = "Could not load older sessions. Try All.");
    ("mixed_sources_keep_indexed_and_recovery_modes_separate",
     S.mode_after_failure S.State_db_only = S.Store_default
     && S.on_source_failure ~mode:S.State_db_only
          ~error:"indexed listing failed"
        = S.Retry_with_store
     && S.mode_after_failure S.Store_default = S.Store_default);
    ("sources_stream_rows_and_route_actions_to_each_source",
     S.selection_target (row "t1" "second") = ("t1", "second")
     && S.selection_target (row "t1" "first") = ("t1", "first")
     && S.reply_accepted ~current_generation:2
          ~reply_generation:2
     && not
          (S.reply_accepted ~current_generation:2
             ~reply_generation:1));
    ("late_source_failure_clears_pending_cursor",
     let s = S.late_failure (src ~pending:true "a") in
     (not s.S.pending_cursor) && s.S.failed);
    ("late_source_failure_finishes_catalog_progress",
     S.catalog_progress_finished
       [ src ~failed:true "a"; src "b" ]
     && not
          (S.catalog_progress_finished
             [ src ~pending:true "a"; src "b" ]));
    ("single_source_initial_failure_preserves_fallback_error",
     S.on_source_failure ~mode:S.Store_default
       ~error:"store listing failed"
     = S.Terminal_error "store listing failed");
    ("reset_rejects_old_replies_and_missing_sources_never_fall_back",
     (match S.reset_sources [ src ~generation:1 "a" ] with
      | [ s ] -> s.S.generation = 2 && s.S.cursor = None
      | _ -> false)
     && not (S.fallback_for_missing_source ~present:false)
     && not
          (S.reply_accepted ~current_generation:2
             ~reply_generation:1));
    ("reset_does_not_restore_a_disconnected_source",
     match
       S.reset_sources
         [ src ~disconnected:true ~generation:1 "gone";
           src ~generation:1 "live" ]
     with
     | [ gone; live ] ->
         gone.S.disconnected && gone.S.generation = 1
         && live.S.generation = 2
     | _ -> false);
    ("detached_picker_cleanup_drains_accepted_mutations",
     S.drained_mutations ~accepted:[ "archive t1" ]
       ~queued_after_detach:[ "archive t2" ]
     = [ "archive t1" ]);
    ("partial_failure_keeps_healthy_rows_visible",
     let p = S.partial_failure_progress ~healthy_rows:1 in
     (not p.S.loading) && p.S.search_idle
     && p.S.visible_rows = 1);
    ("queued_partial_page_from_previous_listing_is_ignored",
     not
       (S.reply_accepted ~current_generation:3
          ~reply_generation:2));
    (* catalog / page loading *)
    ("sources_progress_independently_and_retry_their_own_cursor",
     let entries =
       [ { S.entry_backend = "failed";
           entry_cursor = Some "failed-next"; entry_done = false;
           entry_generation = 1 };
         { S.entry_backend = "healthy"; entry_cursor = None;
           entry_done = true; entry_generation = 1 };
         { S.entry_backend = "slow";
           entry_cursor = Some "slow-next"; entry_done = false;
           entry_generation = 1 } ]
     in
     S.retry_cursor entries "failed" = Some "failed-next"
     && S.begin_page entries "healthy" = None
     && S.retry_cursor entries "missing" = None);
    ("reset_rejects_old_completions_without_finishing_new_requests",
     S.completion_accepted ~current_generation:2
       ~completion_generation:2
     && not
          (S.completion_accepted ~current_generation:2
             ~completion_generation:1));
    ("picker_selections_retain_each_rows_source",
     S.selection_target (row "t" "owner") = ("t", "owner")
     && S.selection_target (row "u" "other") = ("u", "other"));
    ("directory_scope_changes_only_affect_the_next_listing_cycle",
     (S.apply_scope_change { S.cycle_scope = Some "/a" }
        ~next_scope:(Some "/b"))
       .S.cycle_scope
     = Some "/a"
     && S.next_cycle_scope ~pending_scope:(Some "/b")
        = Some "/b");
    (* archive *)
    ("archive_shortcut_archives_selected_session_once",
     S.archive_request ~state:S.Archive_idle ~thread:"t"
       ~is_current:false
     = Some "t"
     && S.archive_request ~state:(S.Archiving "t") ~thread:"t"
          ~is_current:false
        = None);
    ("archive_request_rejects_current_session",
     S.archive_request ~state:S.Archive_idle ~thread:"t"
       ~is_current:true
     = None);
    ("archive_failure_preserves_session_and_reports_server_error",
     let o = S.archive_failed ~error:"server error" in
     o.S.outcome_state = S.Archive_idle && o.S.row_preserved
     && o.S.error_reported = Some "server error"
     && not o.S.resumes_after);
    ("archive_shortcut_preserves_configured_list_binding",
     not
       (S.archive_shortcut_available ~status_archived:false
          ~configured_list_binding:true)
     && S.archive_shortcut_available ~status_archived:false
          ~configured_list_binding:false);
    ("archive_footer_shows_shortcut_for_resume_sessions",
     S.archive_footer ~status_archived:false
       ~shortcut_available:true
     = "enter resume · ctrl+a archive · esc back");
    ("archived_status_preserves_directory_filter_and_hides_archive_shortcut",
     S.archived_listing_params
       ~directory_filter:(Some "/tmp/project")
     = (true, Some "/tmp/project")
     && not
          (S.archive_shortcut_available ~status_archived:true
             ~configured_list_binding:false)
     && S.archive_footer ~status_archived:true
          ~shortcut_available:false
        = "enter resume · esc back");
    ("archived_session_restore_resumes_after_completion",
     S.restore_completed.S.resumes_after
     && S.restore_completed.S.outcome_state = S.Archive_idle);
    ("archived_session_restore_failure_preserves_session_and_allows_retry",
     let o = S.restore_failed ~error:"restore failed" in
     o.S.row_preserved && not o.S.resumes_after
     && o.S.outcome_state = S.Archive_idle);
    ("archive_cloud_preserves_same_id_current_local_row_and_transcript",
     S.rows_after_cloud_archive ~archived_backend:"cloud"
       ~archived_thread:"t"
       [ row "t" "cloud"; row "t" "local" ]
     = [ row "t" "local" ]
     && S.preview_key_retained ~archived_backend:"cloud"
          ~archived_thread:"t" ("local", "t")
     && not
          (S.preview_key_retained ~archived_backend:"cloud"
             ~archived_thread:"t" ("cloud", "t")));
    (* transcript preview *)
    ("legacy_transcript_preview_scans_tail_across_compaction",
     S.scan_preview_tail ~budget:10
       [ S.Visible_line "new"; S.Compaction_marker;
         S.Visible_line "old" ]
     = S.Preview_lines [ "new"; "old" ]);
    ("legacy_transcript_preview_falls_back_when_rollback_is_in_the_tail",
     S.scan_preview_tail ~budget:10
       [ S.Rollback_marker; S.Visible_line "x" ]
     = S.Preview_fallback);
    ("legacy_transcript_preview_stops_before_rollback_outside_the_tail",
     S.scan_preview_tail ~budget:10
       [ S.Visible_line "a"; S.Visible_line "b";
         S.Rollback_marker; S.Visible_line "rolled" ]
     = S.Preview_lines [ "a"; "b" ]);
    ("legacy_transcript_preview_falls_back_for_oversized_visible_record",
     S.scan_preview_tail ~budget:10
       [ S.Visible_line (String.make 70_000 'x') ]
     = S.Preview_fallback);
    ("legacy_transcript_preview_falls_back_for_oversized_hidden_record",
     S.scan_preview_tail ~budget:10
       [ S.Hidden_record 70_000; S.Visible_line "x" ]
     = S.Preview_fallback);
    ("legacy_transcript_preview_falls_back_when_scan_budget_is_exhausted",
     S.scan_preview_tail ~budget:1
       [ S.Hidden_record 10; S.Visible_line "x" ]
     = S.Preview_fallback);
    ("transcript_preview_reverse_scan_stops_before_older_items",
     S.scan_preview_tail ~budget:100
       (List.init 10 (fun i ->
            S.Visible_line (string_of_int i)))
     = S.Preview_lines [ "0"; "1"; "2"; "3"; "4"; "5" ]);
    ("transcript_preview_preserves_legacy_and_paginated_output",
     S.paginated_preview ~page_size:2 [ "a"; "b"; "c" ]
     = [ "a"; "b"; "c" ]);
    ("paginated_transcript_preview_pages_past_old_item_budget",
     List.length
       (S.paginated_preview ~page_size:2
          (List.init 20 string_of_int))
     = 6);
    (* MCP startup *)
    ("remote_mcp_startup_settles_when_attaching_mid_round",
     S.mcp_settled
       { S.expected = [ "a"; "b" ]; terminal = [ "a"; "b" ];
         deferred_cached = [] }
     && not
          (S.mcp_settled
             { S.expected = [ "a"; "b" ]; terminal = [ "a" ];
               deferred_cached = [] }));
    ("remote_mcp_startup_reports_terminal_only_failures_and_cancellations",
     S.mcp_warning (S.Mcp_failed "srv")
     = Some "srv failed to start"
     && S.mcp_warning S.Mcp_cancelled
        = Some "MCP startup cancelled"
     && S.mcp_warning S.Mcp_running = None
     && S.mcp_warning S.Mcp_ready = None);
    ("subagent_mcp_startup_settles_while_cached_servers_remain_deferred",
     S.mcp_settled
       { S.expected = [ "cached" ]; terminal = [];
         deferred_cached = [ "cached" ] });
    ("resumed_subagent_mcp_startup_settles_while_cached_servers_remain_deferred",
     S.mcp_settled
       { S.expected = [ "cached"; "live" ];
         terminal = [ "live" ];
         deferred_cached = [ "cached" ] });
    ("side_conversations_settle_despite_unreported_locally_configured_servers",
     S.side_conversation_settled ~reported_terminal:[]);
    ("app_scoped_mcp_startup_notifications_do_not_render_in_active_thread",
     not
       (S.notification_renders_in_thread ~app_scoped:true
          ~same_thread:true)
     && S.notification_renders_in_thread ~app_scoped:false
          ~same_thread:true
     && not
          (S.notification_renders_in_thread ~app_scoped:false
             ~same_thread:false));
    (* MCP login *)
    ("overlapping_mcp_login_preserves_first_start",
     let first = S.start_login (login ()) in
     let second = S.start_login first in
     second = first && second.S.pending);
    ("mcp_login_retry_suppresses_old_completion_and_late_browser_open",
     let state = login ~generation:2 ~pending:true () in
     not (S.login_completion_accepted state ~generation:1)
     && S.login_completion_accepted state ~generation:2
     && not (S.browser_open_allowed state ~generation:1)
     && S.browser_open_allowed state ~generation:2);
    ("mcp_login_results_survive_thread_switch_and_session_refresh",
     S.login_result_visible ~stored_for:(Some "ok")
       ~visible_thread:"other"
     = Some "ok");
    ("rejected_mcp_login_retry_preserves_previous_result",
     let state =
       S.rejected_retry
         (login ~pending:true ~result:(Some "previous") ())
     in
     (not state.S.pending)
     && state.S.last_result = Some "previous");
    ("resolved_sign_in_ignores_stale_back_and_late_reply",
     S.stale_back_ignored ~resolved:[ "github" ]
       ~back_for:"github"
     && not
          (S.stale_back_ignored ~resolved:[ "github" ]
             ~back_for:"calendar"));
    (* startup typeahead *)
    ("startup_preserves_typeahead_and_discards_buffered_action_key_after_first_draw",
     S.startup_typeahead
       [ S.Typeahead_char 'h'; S.Action_key "enter";
         S.Typeahead_char 'i' ]
     = [ 'h'; 'i' ]);
    (* session resume *)
    ("configured_resume_cwd_skips_prompt",
     S.resolve_resume_cwd ~mode:S.Cwd_current ~current:"/cur"
       ~session_cwd:(Some "/old")
     = S.Continue_with "/cur"
     && S.resolve_resume_cwd ~mode:S.Cwd_session
          ~current:"/cur" ~session_cwd:(Some "/old")
        = S.Continue_with "/old");
    ("matching_resume_cwd_skips_prompt_without_configured_mode",
     S.resolve_resume_cwd ~mode:S.Cwd_prompt ~current:"/cur"
       ~session_cwd:(Some "/cur")
     = S.Continue_with "/cur"
     && S.resolve_resume_cwd ~mode:S.Cwd_prompt
          ~current:"/cur" ~session_cwd:(Some "/elsewhere")
        = S.Prompt_for_cwd);
    ("configured_session_cwd_rejects_missing_metadata",
     S.resolve_resume_cwd ~mode:S.Cwd_session ~current:"/cur"
       ~session_cwd:None
     = S.Reject_missing_metadata);
    ("only_direct_launch_choices_override_saved_permissions",
     S.effective_permission_profile ~saved:":read-only"
       ~direct_launch_choice:None
     = ":read-only"
     && S.effective_permission_profile ~saved:":read-only"
          ~direct_launch_choice:(Some ":workspace")
        = ":workspace");
    ("resumed_reasoning_without_start_accepts_deltas_and_completion",
     let state =
       S.reasoning_complete
         (S.reasoning_delta
            { S.active_item = None; deltas = [];
              completed = false }
            "thinking")
     in
     state.S.completed && state.S.deltas = [ "thinking" ]);
    ("resumed_trailing_reasoning_is_kept_when_no_more_reasoning_arrives",
     S.trailing_reasoning_kept
       { S.active_item = Some "r"; deltas = [ "tail" ];
         completed = false }
     = [ "tail" ]);
    (* cloud rows *)
    ("resume_picker_revokes_a_pending_cloud_selection",
     S.cloud_selection_revoked ~picker_open:false
       ~row_present:true
     && S.cloud_selection_revoked ~picker_open:true
          ~row_present:false
     && not
          (S.cloud_selection_revoked ~picker_open:true
             ~row_present:true));
    ("resuming_the_terminal_rechecks_cloud_login_before_installing_history",
     S.install_history_allowed ~login_rechecked:true
       ~logged_in:true
     && not
          (S.install_history_allowed ~login_rechecked:false
             ~logged_in:true)
     && not
          (S.install_history_allowed ~login_rechecked:true
             ~logged_in:false));
    ("editor_return_rechecks_cloud_login_before_installing_history",
     not
       (S.install_history_allowed ~login_rechecked:false
          ~logged_in:true));
    (* rollout history *)
    ("remote_resume_restores_saved_server_profile_without_permission_overrides",
     let plan =
       S.remote_resume_plan ~saved_profile:"srv"
         ~history_mode:"paginated"
     in
     plan.S.profile = "srv"
     && plan.S.permission_overrides = []);
    ("legacy_resume_preserves_history_mode_after_picker_server_replacement",
     (S.legacy_resume_plan ~history_mode:"legacy"
        ~migration_changed:false ~maintenance_contended:false
        ~stale:false)
       .S.history_mode
     = "legacy");
    ("cached_legacy_resume_revalidates_history_across_migration_settings",
     (S.legacy_resume_plan ~history_mode:"legacy"
        ~migration_changed:true ~maintenance_contended:false
        ~stale:false)
       .S.revalidated);
    ("rollout_maintenance_contention_disables_cached_legacy_resume_shortcut",
     not
       (S.legacy_resume_plan ~history_mode:"legacy"
          ~migration_changed:false ~maintenance_contended:true
          ~stale:false)
         .S.shortcut_used);
    ("stale_legacy_history_mode_is_revalidated_before_resume",
     (S.legacy_resume_plan ~history_mode:"legacy"
        ~migration_changed:false ~maintenance_contended:false
        ~stale:true)
       .S.revalidated);
    (* startup catalog / provider *)
    ("startup_keeps_discovered_models_on_page_failure_or_repeated_cursor",
     S.startup_catalog ~discovered:[ "m1"; "m2" ]
       ~page_failed:true ~repeated_cursor:true
     = [ "m1"; "m2" ]);
    ("legacy_servers_and_failed_discovery_keep_the_startup_catalog_unscoped",
     not
       (S.catalog_scoped ~legacy_server:true
          ~discovery_failed:false)
     && not
          (S.catalog_scoped ~legacy_server:false
             ~discovery_failed:true)
     && S.catalog_scoped ~legacy_server:false
          ~discovery_failed:false);
    ("resume_discovers_and_reopens_the_saved_gateway",
     S.reopen_gateway ~saved_gateway:(Some "gw") = Some "gw"
     && S.reopen_gateway ~saved_gateway:None = None);
    (* keymap gate / startup flags *)
    ("app_keymap_shortcuts_are_disabled_while_keymap_view_is_active",
     not (S.app_shortcut_enabled ~keymap_view_active:true)
     && S.app_shortcut_enabled ~keymap_view_active:false);
    ("terminal_output_disclosure_follows_live_history_and_keymap",
     S.disclosure_open ~live_history_open:true
       ~binding_pressed:true
     && not
          (S.disclosure_open ~live_history_open:false
             ~binding_pressed:true));
    ("startup_warning_keeps_first_visible_header_in_place",
     S.first_visible_header ~headers:[ "h1"; "h2" ]
       ~warning_shown:true
     = Some "h1");
    ("statusline_uses_the_startup_flag_until_restart",
     S.statusline_enabled ~startup_flag:true
       ~current_flag:false
     && not
          (S.statusline_enabled ~startup_flag:false
             ~current_flag:true));
    (* first-screen animation *)
    ("first_screen_stage_ignores_notices_and_hides_instead_of_shrinking",
     S.stage_fits ~width:44 ~height:36
     && not (S.stage_fits ~width:43 ~height:36)
     && not (S.stage_fits ~width:80 ~height:20)
     && S.stage_after_notice ~width:44 ~height:36
          ~notice:"hi");
    ("first_screen_single_click_replays_the_visible_blossom",
     S.click_replays ~stage_visible:true ~on_blossom:true
       ~already_replaying:false
     && not
          (S.click_replays ~stage_visible:true
             ~on_blossom:false ~already_replaying:false)
     && not
          (S.click_replays ~stage_visible:false
             ~on_blossom:true ~already_replaying:false)
     && not
          (S.click_replays ~stage_visible:true
             ~on_blossom:true ~already_replaying:true));
    ("loop_closes_and_light_themes_preserve_coverage",
     S.loop_frame ~period:12 ~tick:12 = S.loop_frame ~period:12
       ~tick:0
     && S.coverage_preserved [ 0; 3; 0 ]
     && not (S.coverage_preserved [ 0; 0 ]));
    ("background_only_keeps_logo_visible_and_composer_shaded",
     S.background_only_presentation
     = ("Logo {Reset}", "composer Some(Rgb(201, 212, 225))"));
    ("faded_presentation_settles_without_redraws_then_resumes",
     not (S.faded_redraw_needed (anim ~settled:true ()))
     && S.faded_redraw_needed (anim ~settled:false ()));
    ("skipped_frames_preserve_spin_until_visible_time_resumes",
     S.spin_after_frames (anim ~spin:100 ()) ~visible_frames:0
       ~frame_interval:16
     = 100
     && S.spin_after_frames (anim ~spin:100 ())
          ~visible_frames:1 ~frame_interval:16
        = 116);
    ("hidden_and_clipped_frames_preserve_spin_budget_without_restarting",
     S.spin_after_frames (anim ~spin:64 ()) ~visible_frames:0
       ~frame_interval:16
     = 64);
    ("onboarding_keeps_full_color_after_budget_and_pause",
     S.onboarding_opacity ~budget_exhausted:true ~paused:true
     = 1.0);
    (* agents navigation *)
    ("passive_parent_receives_late_branch_headline_and_copy_feedback_once",
     S.headline_deliveries ~already_delivered:false = 1
     && S.headline_deliveries ~already_delivered:true = 0);
    ("selecting_loaded_threads_keeps_local_history_and_the_edit_position",
     S.selection_keeps_draft ~loaded:true ~lost_events:false
     && not (S.selection_refreshes (guard ())));
    ("selecting_a_thread_after_lost_events_refreshes_it_and_keeps_the_draft",
     S.selection_refreshes (guard ~lost:true ())
     && S.selection_keeps_draft ~loaded:false ~lost_events:true);
    ("clearing_focus_keeps_unread_events_on_the_original_thread",
     S.unread_owner ~original:"first" ~new_focus:"second"
     = "first");
    ("agents_navigation_opens_the_command_center_on_every_target",
     S.command_center_opens ~target_present:true
     && S.agents_footer_hint = "← for agents · ? for shortcuts");
    ("held_vim_open_key_cannot_trigger_a_remapped_stop",
     not
       (S.held_key_triggers_stop ~is_dispatch_token:true
          ~remapped:true));
    ("externally_archived_thread_keeps_advertised_agents_navigation",
     S.navigation_advertised (guard ~archived:true ()));
    ("provider_error_opens_command_center_with_left",
     S.provider_error_opens_center ~left_pressed:true
     && not (S.provider_error_opens_center ~left_pressed:false));
    ("pending_windows_sandbox_setup_blocks_thread_replacement",
     not (S.thread_replacement_allowed (guard ~sandbox:true ()))
     && S.thread_replacement_allowed (guard ())
     && S.sandbox_setup_notice
        = "• Finish Windows sandbox setup before switching \
           threads.");
    ("refresh_agent_picker_thread_liveness_prunes_closed_metadata_only_threads",
     S.pruned_by_liveness ~closed:true ~metadata_only:true
     && not (S.pruned_by_liveness ~closed:true
               ~metadata_only:false)
     && not (S.pruned_by_liveness ~closed:false
               ~metadata_only:true));
    ("thread_links_navigate_and_missing_threads_preserve_the_draft",
     S.link_navigation ~thread_exists:true ~draft:"d"
     = `Navigate
     && S.link_navigation ~thread_exists:false ~draft:"d"
        = `Preserve_draft "d");
    ("collab_history_resolves_replayed_and_live_names_in_background",
     S.collab_name ~replayed:(Some "old") ~live:(Some "new")
     = Some "new"
     && S.collab_name ~replayed:(Some "old") ~live:None
        = Some "old"
     && S.collab_name ~replayed:None ~live:None = None);
  ]
