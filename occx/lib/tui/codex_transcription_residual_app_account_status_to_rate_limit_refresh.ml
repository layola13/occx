(* Transcription residual registry: app declarations (account_status..rate_limit_refresh).
   Upstream codex-rs/tui at 52baeae.  Completeness pass:
   every upstream declaration whose name was absent from
   occx/lib/tui text is registered here with kind, source
   location and semantic detail (fn signature / const or
   type body / struct fields / enum variants / trait
   members, whitespace-collapsed).  Registry transcription
   only; bodies are not claimed implemented.  Generated
   by declaration scan; regenerate on baseline bumps.
   ococ overlap: registry only, no replacement.
   Body round thirty-five (completeness deepening round
   thirty-four): first 23 entries (activity_groups..
   agent_center rename) moved to body modules; 472
   remain.
   Body round thirty-six (completeness deepening round
   thirty-five): next 350 entries (agent_center
   navigation..loaded_threads thread_spawn_source)
   moved to body modules; 122 remain
   (loaded_threads subagent tree..provider_tests). *)

type entry = {
  source : string; kind : string; name : string;
  detail : string;
}

let entries = [
  { source = "src/app/loaded_threads.rs:195"; kind = "fn"; name = "finds_loaded_subagent_tree_for_primary_thread";
    detail = "fn finds_loaded_subagent_tree_for_primary_thread()" };
  { source = "src/app/model_welcome_tests.rs:21"; kind = "fn"; name = "blossom_dots_arrive_before_the_star_stops";
    detail = "fn blossom_dots_arrive_before_the_star_stops()" };
  { source = "src/app/model_welcome_tests.rs:75"; kind = "fn"; name = "settled_welcome_keeps_a_few_lights_moving_even_with_a_draft";
    detail = "fn settled_welcome_keeps_a_few_lights_moving_even_with_a_draft()" };
  { source = "src/app/model_welcome_tests.rs:117"; kind = "fn"; name = "intro_retires_on_a_successor_or_at_midnight_pacific";
    detail = "fn intro_retires_on_a_successor_or_at_midnight_pacific()" };
  { source = "src/app/model_welcome_tests.rs:137"; kind = "fn"; name = "offers_respect_version_family_and_supported_efforts";
    detail = "fn offers_respect_version_family_and_supported_efforts()" };
  { source = "src/app/model_welcome_tests.rs:162"; kind = "fn"; name = "fresh_and_resumed_trials_only_accept_a_visible_action";
    detail = "async fn fresh_and_resumed_trials_only_accept_a_visible_action() -> Result<()>" };
  { source = "src/app/model_welcome_tests.rs:483"; kind = "fn"; name = "launch_models";
    detail = "fn launch_models() -> Vec<ModelPreset>" };
  { source = "src/app/model_welcome_tests.rs:496"; kind = "fn"; name = "new_threads_follow_access_and_preserve_deliberate_choices";
    detail = "async fn new_threads_follow_access_and_preserve_deliberate_choices() -> Result<()>" };
  { source = "src/app/model_welcome_tests.rs:605"; kind = "fn"; name = "restored_threads_preserve_effort_and_require_enterprise_opt_in";
    detail = "async fn restored_threads_preserve_effort_and_require_enterprise_opt_in() -> Result<()>" };
  { source = "src/app/model_welcome_tests.rs:613"; kind = "fn"; name = "check_restored_thread";
    detail = "async fn check_restored_thread(plan: PlanType) -> Result<(String, String)>" };
  { source = "src/app/native_history_tests.rs:9"; kind = "fn"; name = "quota_warnings_are_emitted_once_and_survive_native_replay";
    detail = "async fn quota_warnings_are_emitted_once_and_survive_native_replay() -> Result<()>" };
  { source = "src/app/native_history_tests.rs:49"; kind = "fn"; name = "mcp_tool_call_progress_stays_visible_above_the_active_command";
    detail = "async fn mcp_tool_call_progress_stays_visible_above_the_active_command() -> Result<()>" };
  { source = "src/app/native_history_tests.rs:104"; kind = "fn"; name = "settled_tool_precedes_queued_output_and_is_not_emitted_twice";
    detail = "async fn settled_tool_precedes_queued_output_and_is_not_emitted_twice() -> Result<()>" };
  { source = "src/app/owned_transcript.rs:1952"; kind = "mod"; name = "follow_tests";
    detail = "mod follow_tests;" };
  { source = "src/app/owned_transcript_browsing_tests.rs:11"; kind = "fn"; name = "provider_error_escape_opens_resume_picker";
    detail = "async fn provider_error_escape_opens_resume_picker() -> Result<()>" };
  { source = "src/app/owned_transcript_browsing_tests.rs:88"; kind = "fn"; name = "escape_restores_reading_origin_after_details_navigation_and_resize";
    detail = "async fn escape_restores_reading_origin_after_details_navigation_and_resize() -> Result<()>" };
  { source = "src/app/owned_transcript_browsing_tests.rs:166"; kind = "fn"; name = "browsing_search_and_selection_consume_escape_before_mode_exit";
    detail = "async fn browsing_search_and_selection_consume_escape_before_mode_exit() -> Result<()>" };
  { source = "src/app/owned_transcript_browsing_tests.rs:221"; kind = "fn"; name = "browsing_footer_adapts_to_width";
    detail = "async fn browsing_footer_adapts_to_width() -> Result<()>" };
  { source = "src/app/owned_transcript_browsing_tests.rs:284"; kind = "fn"; name = "inline_browsing_is_compact_and_escape_restores_the_existing_overlay";
    detail = "async fn inline_browsing_is_compact_and_escape_restores_the_existing_overlay() -> Result<()>" };
  { source = "src/app/owned_transcript_browsing_tests.rs:321"; kind = "fn"; name = "browsing_details_use_the_remapped_chord_without_cancelling_preview";
    detail = "async fn browsing_details_use_the_remapped_chord_without_cancelling_preview() -> Result<()>" };
  { source = "src/app/owned_transcript_browsing_tests.rs:430"; kind = "fn"; name = "browsing_requires_fresh_escape_presses_and_ignores_confirmation_repeats";
    detail = "async fn browsing_requires_fresh_escape_presses_and_ignores_confirmation_repeats() -> Result<()>" };
  { source = "src/app/owned_transcript_browsing_tests.rs:553"; kind = "fn"; name = "browsing_arrows_and_vim_keys_navigate_without_editing_the_draft";
    detail = "async fn browsing_arrows_and_vim_keys_navigate_without_editing_the_draft() -> Result<()>" };
  { source = "src/app/owned_transcript_follow_tests.rs:11"; kind = "fn"; name = "follow_control_click_preserves_draft_caret_and_composer_geometry";
    detail = "async fn follow_control_click_preserves_draft_caret_and_composer_geometry() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:67"; kind = "fn"; name = "configured_ctrl_space_submit_wins_over_transcript_selection";
    detail = "async fn configured_ctrl_space_submit_wins_over_transcript_selection() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:137"; kind = "fn"; name = "markdown_shortcut_respects_remapped_find_and_explicit_chords";
    detail = "async fn markdown_shortcut_respects_remapped_find_and_explicit_chords() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:199"; kind = "fn"; name = "default_page_up_still_scrolls_the_transcript";
    detail = "async fn default_page_up_still_scrolls_the_transcript() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:239"; kind = "fn"; name = "complete_plan_turn";
    detail = "fn complete_plan_turn(app: &mut App)" };
  { source = "src/app/owned_transcript_input_tests.rs:288"; kind = "fn"; name = "pointer_event";
    detail = "fn pointer_event(kind: MouseEventKind, column: u16, row: u16) -> TuiEvent" };
  { source = "src/app/owned_transcript_input_tests.rs:298"; kind = "fn"; name = "plan_menu_allows_transcript_wheel_scrolling_and_keeps_keyboard_ownership";
    detail = "async fn plan_menu_allows_transcript_wheel_scrolling_and_keeps_keyboard_ownership() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:397"; kind = "fn"; name = "plan_menu_allows_transcript_selection_and_copy_but_respects_popup_bounds";
    detail = "async fn plan_menu_allows_transcript_selection_and_copy_but_respects_popup_bounds() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:513"; kind = "fn"; name = "empty_enter_returns_to_latest_with_contextual_hints";
    detail = "async fn empty_enter_returns_to_latest_with_contextual_hints() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:613"; kind = "fn"; name = "submitting_a_draft_from_history_queues_once_and_follows_immediately";
    detail = "async fn submitting_a_draft_from_history_queues_once_and_follows_immediately() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:654"; kind = "fn"; name = "enter_preserves_search_backtrack_and_modal_ownership_while_scrolled";
    detail = "async fn enter_preserves_search_backtrack_and_modal_ownership_while_scrolled() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:746"; kind = "fn"; name = "escape_returns_to_latest_without_changing_the_composer_draft";
    detail = "async fn escape_returns_to_latest_without_changing_the_composer_draft() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:818"; kind = "fn"; name = "raw_multiline_paste_defers_rendering_and_submits_once";
    detail = "async fn raw_multiline_paste_defers_rendering_and_submits_once() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:901"; kind = "fn"; name = "slash_popup_paints_pending_text_and_selection_together";
    detail = "async fn slash_popup_paints_pending_text_and_selection_together() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:939"; kind = "fn"; name = "external_editor_waits_for_pending_character_before_handoff";
    detail = "async fn external_editor_waits_for_pending_character_before_handoff() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:971"; kind = "fn"; name = "accepted_find_defers_paste_rendering_but_keeps_enter";
    detail = "async fn accepted_find_defers_paste_rendering_but_keeps_enter() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:1035"; kind = "fn"; name = "composer_paste_releases_selection_and_retains_normal_cursor_movement";
    detail = "async fn composer_paste_releases_selection_and_retains_normal_cursor_movement() -> Result<()>" };
  { source = "src/app/owned_transcript_input_tests.rs:1083"; kind = "fn"; name = "modified_arrows_and_editor_chords_resume_composer_movement";
    detail = "async fn modified_arrows_and_editor_chords_resume_composer_movement() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:37"; kind = "fn"; name = "attach_thread";
    detail = "pub(in crate::app) fn attach_thread(app: &mut App, thread_id: ThreadId)" };
  { source = "src/app/owned_transcript_tests.rs:67"; kind = "fn"; name = "buffer_text";
    detail = "pub(in crate::app) fn buffer_text(buffer: &Buffer) -> String" };
  { source = "src/app/owned_transcript_tests.rs:83"; kind = "fn"; name = "terminal_file_links_require_current_local_thread_metadata";
    detail = "async fn terminal_file_links_require_current_local_thread_metadata()" };
  { source = "src/app/owned_transcript_tests.rs:113"; kind = "fn"; name = "terminal_file_links_recover_on_live_settings_without_recovering_history";
    detail = "async fn terminal_file_links_recover_on_live_settings_without_recovering_history() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:174"; kind = "fn"; name = "external_writer_escape_returns_to_command_center_without_editing";
    detail = "async fn external_writer_escape_returns_to_command_center_without_editing() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:249"; kind = "fn"; name = "list_spacing_completion_preserves_the_scrolled_reader";
    detail = "async fn list_spacing_completion_preserves_the_scrolled_reader() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:293"; kind = "fn"; name = "older_page_loading_uses_the_status_row_without_moving_content_or_cursor";
    detail = "async fn older_page_loading_uses_the_status_row_without_moving_content_or_cursor() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:357"; kind = "fn"; name = "recap_spacing_belongs_to_the_transcript_tail";
    detail = "async fn recap_spacing_belongs_to_the_transcript_tail() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:420"; kind = "fn"; name = "shortcut_action_list_leaves_room_for_the_owned_transcript";
    detail = "async fn shortcut_action_list_leaves_room_for_the_owned_transcript() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:472"; kind = "fn"; name = "shortcut_keyboard_fits_in_owned_transcript_at_80x24";
    detail = "async fn shortcut_keyboard_fits_in_owned_transcript_at_80x24() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:517"; kind = "fn"; name = "owned_transcript_reserves_a_row_above_the_composer";
    detail = "async fn owned_transcript_reserves_a_row_above_the_composer() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:615"; kind = "fn"; name = "owned_drag_stops_when_focus_or_input_ownership_is_lost";
    detail = "async fn owned_drag_stops_when_focus_or_input_ownership_is_lost() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:689"; kind = "fn"; name = "owned_details_keep_the_composer_cursor_and_screen";
    detail = "async fn owned_details_keep_the_composer_cursor_and_screen() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:925"; kind = "fn"; name = "owned_transcript_keeps_text_out_of_the_pet_columns";
    detail = "async fn owned_transcript_keeps_text_out_of_the_pet_columns() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1000"; kind = "fn"; name = "owned_details_escape_interrupts_work_without_starting_backtrack";
    detail = "async fn owned_details_escape_interrupts_work_without_starting_backtrack() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1053"; kind = "fn"; name = "owned_backtrack_keys_edit_the_selected_prompt_and_restore_compact_view";
    detail = "async fn owned_backtrack_keys_edit_the_selected_prompt_and_restore_compact_view() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1113"; kind = "fn"; name = "cancelling_owned_backtrack_returns_arrow_keys_to_the_composer";
    detail = "async fn cancelling_owned_backtrack_returns_arrow_keys_to_the_composer() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1180"; kind = "fn"; name = "owned_search_and_selection_consume_input_before_composer_and_backtrack";
    detail = "async fn owned_search_and_selection_consume_input_before_composer_and_backtrack() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1287"; kind = "fn"; name = "keyboard_select_mode_preserves_the_draft_and_absorbs_enter_repeat";
    detail = "async fn keyboard_select_mode_preserves_the_draft_and_absorbs_enter_repeat() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1362"; kind = "fn"; name = "inline_select_mode_routes_find_and_returns_to_the_preserved_draft";
    detail = "async fn inline_select_mode_routes_find_and_returns_to_the_preserved_draft() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1421"; kind = "fn"; name = "inline_transcript_scroll_burst_moves_once_per_input_on_the_next_frame";
    detail = "async fn inline_transcript_scroll_burst_moves_once_per_input_on_the_next_frame() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1504"; kind = "fn"; name = "inline_scroll_reversal_resumes_following_across_a_prompt_boundary";
    detail = "async fn inline_scroll_reversal_resumes_following_across_a_prompt_boundary() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1544"; kind = "fn"; name = "inline_transcript_search_draws_and_escape_precedes_backtrack";
    detail = "async fn inline_transcript_search_draws_and_escape_precedes_backtrack() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1625"; kind = "fn"; name = "find_owns_editor_chords_without_changing_the_composer_draft";
    detail = "async fn find_owns_editor_chords_without_changing_the_composer_draft() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1734"; kind = "fn"; name = "offline_find_closes_before_the_next_ctrl_c_quits";
    detail = "async fn offline_find_closes_before_the_next_ctrl_c_quits() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1786"; kind = "fn"; name = "offline_backtrack_keeps_the_preview_and_draft_without_reverting";
    detail = "async fn offline_backtrack_keeps_the_preview_and_draft_without_reverting() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1878"; kind = "fn"; name = "slash_picker_overlays_history_without_moving_the_transcript_or_composer";
    detail = "async fn slash_picker_overlays_history_without_moving_the_transcript_or_composer() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:1997"; kind = "fn"; name = "double_escape_browses_prompts_without_reverting_and_explains_editing";
    detail = "async fn double_escape_browses_prompts_without_reverting_and_explains_editing() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2068"; kind = "fn"; name = "find_refreshes_live_details_before_searching_the_first_query";
    detail = "async fn find_refreshes_live_details_before_searching_the_first_query() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2163"; kind = "fn"; name = "row_containing";
    detail = "fn row_containing(tui: &tui::Tui, text: &str) -> u16" };
  { source = "src/app/owned_transcript_tests.rs:2172"; kind = "fn"; name = "chat_scroll_keys_move_one_wrapped_row_and_preserve_the_draft";
    detail = "async fn chat_scroll_keys_move_one_wrapped_row_and_preserve_the_draft() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2233"; kind = "fn"; name = "fullscreen_composer_mouse_copy_and_input_ownership";
    detail = "async fn fullscreen_composer_mouse_copy_and_input_ownership() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2434"; kind = "fn"; name = "user_turn_redraw_handles_terminal_shrink_without_resize_event";
    detail = "async fn user_turn_redraw_handles_terminal_shrink_without_resize_event() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2462"; kind = "fn"; name = "inline_confirmation_preserves_compact_viewport_without_replaying_history";
    detail = "async fn inline_confirmation_preserves_compact_viewport_without_replaying_history() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2495"; kind = "fn"; name = "fullscreen_composer_scrolls_without_moving_caret_or_transcript";
    detail = "async fn fullscreen_composer_scrolls_without_moving_caret_or_transcript() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2589"; kind = "fn"; name = "composer_thumbnails_follow_draft_deletion_and_resize";
    detail = "async fn composer_thumbnails_follow_draft_deletion_and_resize() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2716"; kind = "fn"; name = "fullscreen_composer_remote_images_leave_an_editable_prompt_row";
    detail = "async fn fullscreen_composer_remote_images_leave_an_editable_prompt_row() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2770"; kind = "fn"; name = "clickable_transcript_foreground_follows_mouse_motion";
    detail = "async fn clickable_transcript_foreground_follows_mouse_motion() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2915"; kind = "fn"; name = "link_preview_tracks_repaint_without_mouse_motion";
    detail = "async fn link_preview_tracks_repaint_without_mouse_motion() -> Result<()>" };
  { source = "src/app/owned_transcript_tests.rs:2960"; kind = "fn"; name = "footer_selection_defers_warning_clicks_and_preserves_the_draft";
    detail = "async fn footer_selection_defers_warning_clicks_and_preserves_the_draft() -> Result<()>" };
  { source = "src/app/pending_interactive_replay.rs:251"; kind = "fn"; name = "request_user_input_request";
    detail = "fn request_user_input_request(request_id: i64, item_id: &str) -> ServerRequest" };
  { source = "src/app/pending_interactive_replay.rs:265"; kind = "fn"; name = "exec_approval_request";
    detail = "fn exec_approval_request( call_id: &str, approval_id: Option<&str>, turn_id: &str, ) -> ServerRequest" };
  { source = "src/app/pending_interactive_replay.rs:293"; kind = "fn"; name = "patch_approval_request";
    detail = "fn patch_approval_request(call_id: &str, turn_id: &str) -> ServerRequest" };
  { source = "src/app/pending_interactive_replay.rs:353"; kind = "fn"; name = "request_resolved";
    detail = "fn request_resolved(request_id: AppServerRequestId) -> ServerNotification" };
  { source = "src/app/pending_interactive_replay.rs:361"; kind = "fn"; name = "thread_event_snapshot_keeps_pending_request_user_input";
    detail = "fn thread_event_snapshot_keeps_pending_request_user_input()" };
  { source = "src/app/pending_interactive_replay.rs:381"; kind = "fn"; name = "thread_event_snapshot_drops_resolved_request_user_input_after_user_answer";
    detail = "fn thread_event_snapshot_drops_resolved_request_user_input_after_user_answer()" };
  { source = "src/app/pending_interactive_replay.rs:400"; kind = "fn"; name = "thread_event_snapshot_drops_resolved_request_user_input_after_server_resolution";
    detail = "fn thread_event_snapshot_drops_resolved_request_user_input_after_server_resolution()" };
  { source = "src/app/pending_interactive_replay.rs:423"; kind = "fn"; name = "thread_event_snapshot_drops_resolved_exec_approval_after_outbound_approval_id";
    detail = "fn thread_event_snapshot_drops_resolved_exec_approval_after_outbound_approval_id()" };
  { source = "src/app/pending_interactive_replay.rs:445"; kind = "fn"; name = "thread_event_snapshot_drops_resolved_exec_approval_after_server_resolution";
    detail = "fn thread_event_snapshot_drops_resolved_exec_approval_after_server_resolution()" };
  { source = "src/app/pending_interactive_replay.rs:472"; kind = "fn"; name = "thread_event_snapshot_drops_answered_request_user_input_for_multi_prompt_turn";
    detail = "fn thread_event_snapshot_drops_answered_request_user_input_for_multi_prompt_turn()" };
  { source = "src/app/pending_interactive_replay.rs:499"; kind = "fn"; name = "answering_the_second_question_preserves_the_first_even_with_the_same_item_id";
    detail = "fn answering_the_second_question_preserves_the_first_even_with_the_same_item_id()" };
  { source = "src/app/pending_interactive_replay.rs:519"; kind = "fn"; name = "thread_event_snapshot_drops_resolved_patch_approval_after_outbound_approval";
    detail = "fn thread_event_snapshot_drops_resolved_patch_approval_after_outbound_approval()" };
  { source = "src/app/pending_interactive_replay.rs:536"; kind = "fn"; name = "thread_event_snapshot_drops_pending_approvals_when_turn_completes";
    detail = "fn thread_event_snapshot_drops_pending_approvals_when_turn_completes()" };
  { source = "src/app/pending_interactive_replay.rs:561"; kind = "fn"; name = "thread_event_snapshot_drops_resolved_elicitation_after_outbound_resolution";
    detail = "fn thread_event_snapshot_drops_resolved_elicitation_after_outbound_resolution()" };
  { source = "src/app/pending_interactive_replay.rs:600"; kind = "fn"; name = "thread_event_store_reports_pending_thread_approvals";
    detail = "fn thread_event_store_reports_pending_thread_approvals()" };
  { source = "src/app/pending_interactive_replay.rs:620"; kind = "fn"; name = "request_user_input_does_not_count_as_pending_thread_approval";
    detail = "fn request_user_input_does_not_count_as_pending_thread_approval()" };
  { source = "src/app/pending_interactive_replay.rs:628"; kind = "fn"; name = "thread_event_snapshot_drops_pending_requests_when_thread_closes";
    detail = "fn thread_event_snapshot_drops_pending_requests_when_thread_closes()" };
  { source = "src/app/platform_actions.rs:279"; kind = "fn"; name = "side_return_shortcuts_match_ctrl_c_and_ctrl_d";
    detail = "fn side_return_shortcuts_match_ctrl_c_and_ctrl_d()" };
  { source = "src/app/plugin_mentions.rs:137"; kind = "fn"; name = "plugin_mentions_use_installed_summaries_and_gui_eligibility";
    detail = "fn plugin_mentions_use_installed_summaries_and_gui_eligibility()" };
  { source = "src/app/plugin_mentions.rs:178"; kind = "fn"; name = "cloud_mentions_bind_remote_ids_and_normalize_dotted_names";
    detail = "fn cloud_mentions_bind_remote_ids_and_normalize_dotted_names()" };
  { source = "src/app/plugin_mentions.rs:195"; kind = "fn"; name = "shared_plugin_summary";
    detail = "fn shared_plugin_summary(name: &str) -> PluginSummary" };
  { source = "src/app/plugin_mentions.rs:211"; kind = "fn"; name = "plugin_summary";
    detail = "fn plugin_summary(name: &str) -> PluginSummary" };
  { source = "src/app/provider/editor_tests.rs:29"; kind = "fn"; name = "clearing_configured_url_keeps_the_form_open_until_corrected";
    detail = "async fn clearing_configured_url_keeps_the_form_open_until_corrected()" };
  { source = "src/app/provider/editor_tests.rs:97"; kind = "fn"; name = "hidden_gateway_settings_stay_out_of_rename_patch";
    detail = "fn hidden_gateway_settings_stay_out_of_rename_patch()" };
  { source = "src/app/provider/editor_tests.rs:112"; kind = "fn"; name = "entering_a_key_for_a_legacy_gateway_prompts_for_its_address";
    detail = "async fn entering_a_key_for_a_legacy_gateway_prompts_for_its_address()" };
  { source = "src/app/provider/editor_tests.rs:147"; kind = "fn"; name = "cloud_provider_edits_preserve_credentials";
    detail = "fn cloud_provider_edits_preserve_credentials()" };
  { source = "src/app/provider_tests.rs:30"; kind = "fn"; name = "next_provider_event";
    detail = "async fn next_provider_event(rx: &mut UnboundedReceiver<AppEvent>) -> Event" };
  { source = "src/app/provider_tests.rs:39"; kind = "fn"; name = "loading_survives_initial_attachment_and_refreshes_under_an_overlay";
    detail = "async fn loading_survives_initial_attachment_and_refreshes_under_an_overlay() -> Result<()>" };
  { source = "src/app/provider_tests.rs:102"; kind = "fn"; name = "provider_views_show_reported_endpoints_and_ids_outside_the_catalog";
    detail = "async fn provider_views_show_reported_endpoints_and_ids_outside_the_catalog() -> Result<()>" };
  { source = "src/app/provider_tests.rs:162"; kind = "fn"; name = "space_saves_once_retries_and_preserves_the_current_chat";
    detail = "async fn space_saves_once_retries_and_preserves_the_current_chat() -> Result<()>" };
  { source = "src/app/provider_tests.rs:301"; kind = "fn"; name = "model_discovery_warnings_are_visible_and_failure_is_once_per_switch";
    detail = "async fn model_discovery_warnings_are_visible_and_failure_is_once_per_switch()" };
  { source = "src/app/provider_tests.rs:325"; kind = "fn"; name = "provider_switch_uses_the_gateway_default_for_new_chats";
    detail = "async fn provider_switch_uses_the_gateway_default_for_new_chats() -> Result<()>" };
  { source = "src/app/provider_tests.rs:550"; kind = "fn"; name = "provider_switch_uses_only_the_current_file_catalog";
    detail = "async fn provider_switch_uses_only_the_current_file_catalog() -> Result<()>" };
  { source = "src/app/provider_tests.rs:618"; kind = "fn"; name = "provider_fallback_requires_a_missing_pin_and_a_reliable_default";
    detail = "async fn provider_fallback_requires_a_missing_pin_and_a_reliable_default() -> Result<()>" };
  { source = "src/app/provider_tests.rs:653"; kind = "fn"; name = "provider_switch_preserves_aliases_when_discovery_is_inconclusive";
    detail = "async fn provider_switch_preserves_aliases_when_discovery_is_inconclusive() -> Result<()>" };
  { source = "src/app/provider_tests.rs:763"; kind = "fn"; name = "only_ambiguous_write_failures_invalidate_the_model_catalog";
    detail = "async fn only_ambiguous_write_failures_invalidate_the_model_catalog()" };
  { source = "src/app/provider_tests.rs:844"; kind = "fn"; name = "last_model_request";
    detail = "fn last_model_request(events: &mut UnboundedReceiver<AppEvent>) -> uuid::Uuid" };
  { source = "src/app/provider_tests.rs:855"; kind = "fn"; name = "endpoint_edits_expire_unscoped_models_and_pending_requests";
    detail = "async fn endpoint_edits_expire_unscoped_models_and_pending_requests()" };
  { source = "src/app/provider_tests.rs:872"; kind = "fn"; name = "endpoint_edits_invalidate_models_only_if_they_may_have_committed";
    detail = "async fn endpoint_edits_invalidate_models_only_if_they_may_have_committed()" };
  { source = "src/app/provider_tests.rs:1001"; kind = "fn"; name = "unsupported_list_method_explains_server_compatibility";
    detail = "fn unsupported_list_method_explains_server_compatibility()" };
  { source = "src/app/provider_tests.rs:1025"; kind = "fn"; name = "list_opened_before_first_attachment_shows_the_attached_provider";
    detail = "async fn list_opened_before_first_attachment_shows_the_attached_provider() -> Result<()>" };
  { source = "src/app/provider_tests.rs:1065"; kind = "fn"; name = "adding_a_custom_provider_saves_to_the_server_and_preserves_the_default";
    detail = "async fn adding_a_custom_provider_saves_to_the_server_and_preserves_the_default() -> Result<()>" };
]

let entry_count = List.length entries
