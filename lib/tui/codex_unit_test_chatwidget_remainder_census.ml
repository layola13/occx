(* Unit-test surface, tui support round 5 line C census
   (2026-12-27).  Chatwidget remainder: the last
   unclaimed chatwidget segments after round 4 --
   recording controls 13, split-flap 11, reasoning
   status 9, plugin catalog 9, status_and_layout tail
   (ambient pet 8, stopped hook 1, vt100 3) 12,
   realtime settings 5, session metrics 5, security
   setup 5, cloud skill 4, misalignment policy 4,
   skills mentions 4, bedrock catalog 3, clipboard
   image job 1 = 85 of 7,407.  Checked by name against
   every prior codex_unit_test_*census*.ml and the
   verdicts registry: none was mapped before, gross =
   net new 85.  Statusline segments (F territory) and
   widgets/markdown (E) deliberately avoided.  Lion
   four-way below; dual caliber A+B versus D snapshot
   entries, never mixed; snapshot format frozen,
   state/wording pinned, no auto-accept.  Census alone
   does not reduce the residual; pins live in
   codex_unit_test_chatwidget_remainder_checks. *)

type classification =
  | Pure_semantic
  | Mock_io
  | Render_frame
  | Snapshot_golden
  | Platform_blocked

let files =
  [
    "src/chatwidget/realtime/recording_controls_tests.rs";
    "src/chatwidget/realtime_split_flap_tests.rs";
    "src/chatwidget/tests/reasoning_status_tests.rs";
    "src/chatwidget/tests/plugin_catalog_tests.rs";
    "src/chatwidget/tests/status_and_layout.rs";
    "src/chatwidget/realtime_settings_tests.rs";
    "src/chatwidget/realtime/session_metrics_tests.rs";
    "src/chatwidget/tests/security_setup_tests.rs";
    "src/chatwidget/tests/cloud_skill_tests.rs";
    "src/chatwidget/tests/misalignment_policy_tests.rs";
    "src/chatwidget/skills.rs";
    "src/chatwidget/tests/bedrock_catalog_tests.rs";
    "src/chatwidget/clipboard_tests.rs";
  ]

let entries =
  [
    ("recording_controls_tests.rs", 9, "voice_mute_keymap_updates_the_composer_hint", Pure_semantic);
    ("recording_controls_tests.rs", 24, "voice_composer_preserves_normal_colors_across_microphone_states", Snapshot_golden);
    ("recording_controls_tests.rs", 107, "voice_preserves_the_normal_composer_prompt", Pure_semantic);
    ("recording_controls_tests.rs", 143, "voice_meters_do_not_sample_again_on_early_redraws", Mock_io);
    ("recording_controls_tests.rs", 227, "voice_meters_preserve_silence_and_restart_sampling_after_reset", Pure_semantic);
    ("recording_controls_tests.rs", 250, "voice_footer_renders_the_main_conversation_states", Snapshot_golden);
    ("recording_controls_tests.rs", 349, "narrow_voice_footer_keeps_the_stop_control_before_meters", Pure_semantic);
    ("recording_controls_tests.rs", 421, "voice_acknowledges_only_a_real_interruption_once", Pure_semantic);
    ("recording_controls_tests.rs", 463, "voice_terminal_title_tracks_capture_activity_and_user_settings", Mock_io);
    ("recording_controls_tests.rs", 513, "stopping_voice_clears_recording_title_without_restoring_cleared_titles", Mock_io);
    ("recording_controls_tests.rs", 544, "startup_timeout_clears_recording_title_before_backend_closes", Mock_io);
    ("recording_controls_tests.rs", 569, "clipped_voice_composer_keeps_the_draft_and_cursor_visible", Snapshot_golden);
    ("recording_controls_tests.rs", 621, "compact_voice_meters_keep_real_speaker_history_when_the_microphone_is_muted", Snapshot_golden);
    ("realtime_split_flap_tests.rs", 52, "split_flap_frames_assemble_a_transcript_from_dark_tiles", Snapshot_golden);
    ("realtime_split_flap_tests.rs", 90, "split_flap_paints_the_entire_transcript_row_black", Snapshot_golden);
    ("realtime_split_flap_tests.rs", 109, "settled_tiles_briefly_glow_in_the_speakers_color", Snapshot_golden);
    ("realtime_split_flap_tests.rs", 146, "reduced_motion_keeps_the_original_transcript_and_requests_no_frames", Pure_semantic);
    ("realtime_split_flap_tests.rs", 164, "appended_transcript_keeps_the_previous_words_settled", Pure_semantic);
    ("realtime_split_flap_tests.rs", 185, "sliding_a_full_window_animates_only_new_tiles_even_when_text_repeats", Pure_semantic);
    ("realtime_split_flap_tests.rs", 226, "retained_words_stay_visible_while_the_new_window_tail_flips", Snapshot_golden);
    ("realtime_split_flap_tests.rs", 258, "sliding_uses_rendered_glyphs_instead_of_raw_byte_offsets", Pure_semantic);
    ("realtime_split_flap_tests.rs", 304, "replaced_or_changed_speaker_windows_start_fresh", Pure_semantic);
    ("realtime_split_flap_tests.rs", 334, "unicode_graphemes_and_terminal_width_are_preserved", Pure_semantic);
    ("realtime_split_flap_tests.rs", 349, "settled_split_flap_stops_scheduling_animation_frames", Mock_io);
    ("reasoning_status_tests.rs", 44, "finishes_the_visible_heading_when_the_next_heading_arrives_before_a_draw", Pure_semantic);
    ("reasoning_status_tests.rs", 79, "a_split_bold_opener_waits_for_the_heading_text", Pure_semantic);
    ("reasoning_status_tests.rs", 96, "reasoning_status_accepts_bold_text_with_a_plain_suffix", Snapshot_golden);
    ("reasoning_status_tests.rs", 135, "reasoning_status_tracks_items_and_restores_after_tool_activity", Mock_io);
    ("reasoning_status_tests.rs", 218, "voice_handoff_preserves_typed_reasoning_and_ignores_private_items", Pure_semantic);
    ("reasoning_status_tests.rs", 247, "reasoning_status_preserves_an_explicit_wait_and_restores_the_heading", Pure_semantic);
    ("reasoning_status_tests.rs", 272, "reasoning_status_replay_retains_last_usable_heading", Pure_semantic);
    ("reasoning_status_tests.rs", 302, "reasoning_status_accepts_plain_lines_and_ignores_empty_sections", Pure_semantic);
    ("reasoning_status_tests.rs", 330, "completed_reasoning_stays_in_expanded_transcript_for_live_and_replay", Snapshot_golden);
    ("plugin_catalog_tests.rs", 4, "cloud_plugins_picker_resolves_beneath_another_modal", Mock_io);
    ("plugin_catalog_tests.rs", 27, "cloud_plugin_autocomplete_submits_the_selected_hosted_link", Mock_io);
    ("plugin_catalog_tests.rs", 70, "cloud_plugins_picker_preserves_draft_and_autocomplete_submits", Mock_io);
    ("plugin_catalog_tests.rs", 223, "desktop_cloud_plugin_link_renders_as_a_mention", Snapshot_golden);
    ("plugin_catalog_tests.rs", 263, "cloud_recall_resubmits_desktop_links_and_legacy_mentions", Pure_semantic);
    ("plugin_catalog_tests.rs", 455, "plugins_popup_uses_product_labels_for_remote_and_personal_tabs", Snapshot_golden);
    ("plugin_catalog_tests.rs", 567, "plugins_popup_preserves_workspace_tab_across_load_and_detail_navigation", Mock_io);
    ("plugin_catalog_tests.rs", 626, "plugins_popup_remote_local_dedupe_prefers_installed_remote_after_mapped_shares", Pure_semantic);
    ("plugin_catalog_tests.rs", 694, "plugin_detail_not_installable_plugin_disables_install_action", Pure_semantic);
    ("status_and_layout.rs", 3398, "ambient_pet_stays_hidden_until_a_pet_is_selected", Pure_semantic);
    ("status_and_layout.rs", 3439, "ambient_pet_screen_bottom_anchor_uses_terminal_bottom", Pure_semantic);
    ("status_and_layout.rs", 3472, "ambient_pet_can_be_disabled", Pure_semantic);
    ("status_and_layout.rs", 3536, "ambient_pet_reserves_history_wrap_width", Pure_semantic);
    ("status_and_layout.rs", 3549, "ambient_pet_reduces_stream_width_and_composer_text_width", Snapshot_golden);
    ("status_and_layout.rs", 3606, "sparkle_redraws_leave_the_sixel_pet_intact", Snapshot_golden);
    ("status_and_layout.rs", 3690, "ambient_pet_draw_uses_terminal_screen_area_not_short_inline_viewport", Mock_io);
    ("status_and_layout.rs", 3733, "ambient_pet_hides_notification_text_overlay", Snapshot_golden);
    ("status_and_layout.rs", 6733, "stopped_hook_hides_model_context_and_preserves_stop_reason_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 6849, "chatwidget_exec_and_status_layout_vt100_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 6952, "chatwidget_markdown_code_blocks_vt100_snapshot", Snapshot_golden);
    ("status_and_layout.rs", 7033, "chatwidget_tall", Snapshot_golden);
    ("realtime_settings_tests.rs", 12, "voice_settings_selects_a_voice_without_starting_audio", Mock_io);
    ("realtime_settings_tests.rs", 56, "microphone_channel_picker_routes_selection_without_starting_audio", Mock_io);
    ("realtime_settings_tests.rs", 170, "submenus_return_to_their_parent_with_back_or_escape", Mock_io);
    ("realtime_settings_tests.rs", 226, "device_pickers_route_selection_and_only_offer_channels_for_multichannel_inputs", Mock_io);
    ("realtime_settings_tests.rs", 298, "ambiguous_device_names_cannot_select_the_wrong_device", Mock_io);
    ("session_metrics_tests.rs", 86, "terminal_error_during_retry_cleanup_records_one_failure", Mock_io);
    ("session_metrics_tests.rs", 117, "completed_voice_duration_uses_terminal_success_or_failure_outcome", Mock_io);
    ("session_metrics_tests.rs", 181, "system_sleep_records_success_duration_with_end_reason", Mock_io);
    ("session_metrics_tests.rs", 229, "realtime_terminal_after_latched_system_sleep_records_the_observation_time", Mock_io);
    ("session_metrics_tests.rs", 256, "queued_terminal_outcome_precedes_sleep_even_when_reconnect_resets_the_session", Mock_io);
    ("security_setup_tests.rs", 22, "security_setup_preserves_draft_action_and_dismissal_across_widgets", Mock_io);
    ("security_setup_tests.rs", 68, "security_setup_dismissal_survives_usage_banner_replacement", Mock_io);
    ("security_setup_tests.rs", 125, "security_setup_after_cutoff_wraps_in_narrow_terminal", Snapshot_golden);
    ("security_setup_tests.rs", 138, "security_setup_after_persona_grace_wraps_in_narrow_terminal", Snapshot_golden);
    ("security_setup_tests.rs", 151, "security_setup_respects_applicable_backend_banner", Pure_semantic);
    ("cloud_skill_tests.rs", 7, "cloud_skill_picker_distinguishes_same_named_builtin_and_hosted_skills_without_plugins_enabled", Mock_io);
    ("cloud_skill_tests.rs", 97, "cloud_skill_picker_shows_plugin_skills_and_submits_the_selected_uri", Mock_io);
    ("cloud_skill_tests.rs", 164, "cloud_skill_recall_reconciles_structured_and_linked_duplicates", Pure_semantic);
    ("cloud_skill_tests.rs", 214, "cloud_skill_recall_preserves_the_desktop_link_and_its_exact_span", Pure_semantic);
    ("misalignment_policy_tests.rs", 7, "misalignment_precaution_retires_voice_and_keeps_late_turn_blocked", Mock_io);
    ("misalignment_policy_tests.rs", 49, "misalignment_policy_failure_stops_the_thread_and_renders_once", Mock_io);
    ("misalignment_policy_tests.rs", 173, "misalignment_turn_end_discards_history_search_and_question_drafts", Mock_io);
    ("misalignment_policy_tests.rs", 255, "misalignment_review_requires_current_findings", Pure_semantic);
    ("skills.rs", 453, "question_quotes_are_inert_but_answers_can_still_mention_skills", Pure_semantic);
    ("skills.rs", 465, "question_mentions_cannot_cross_answers_or_come_from_a_title", Pure_semantic);
    ("skills.rs", 479, "find_app_mentions_requires_accessible_enabled_apps_for_slugs", Pure_semantic);
    ("skills.rs", 500, "find_app_mentions_requires_accessible_enabled_apps_for_bound_paths", Pure_semantic);
    ("bedrock_catalog_tests.rs", 10, "bedrock_astra_model_and_reasoning_pickers", Snapshot_golden);
    ("bedrock_catalog_tests.rs", 93, "bedrock_govcloud_model_pickers", Snapshot_golden);
    ("bedrock_catalog_tests.rs", 121, "bedrock_ultrafast_slash_command_selects_and_clears_tier", Mock_io);
    ("clipboard_tests.rs", 18, "image_job_typing_submission_timeout_and_stale_completion", Mock_io);
  ]

let count cls =
  List.fold_left
    (fun acc (_, _, _, c) -> if c = cls then acc + 1 else acc)
    0 entries

let census_pin =
  List.length entries = 85
  && count Pure_semantic = 32
  && count Mock_io = 30
  && count Render_frame = 0
  && count Snapshot_golden = 23
  && count Platform_blocked = 0
