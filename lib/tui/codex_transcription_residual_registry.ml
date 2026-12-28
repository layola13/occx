(* Transcription residual registry: completeness summary.
   Upstream codex-rs/tui at 52baeae (1,529 .rs files,
   codex_inventory; 1,789 non-.rs files).  Completeness
   pass (user redirect: completeness before correctness):
   declaration scan over every upstream .rs file --
   fn/struct/enum/trait/type/const/static/mod at line
   start, pub/async/unsafe/const prefixes allowed.
   A declaration counted transcribed when its name already
   occurred in occx/lib/tui text before this pass; every
   other declaration is registered verbatim-by-semantics
   (kind, source file:line, signature / const-type body /
   struct fields / enum variants / trait members) in the
   codex_transcription_residual_* modules below, and every
   non-.rs file (snapshots, themes, fixtures, docs,
   scripts) in the snapshots/assets module.  Registry
   transcription only: presence here does not claim the
   body is implemented or correct.  Name-presence is the
   stated metric; a present name is not proof of a 1:1
   body, and impl-block methods are counted as fn
   declarations like free functions.
   Body round (2026-12-24): 189 registered declarations
   moved to body implementations (mention_codec 49,
   chat_composer_history + search_batch/tests 68,
   streaming/chunking 25, table_detect tests 30,
   activation_key_guard/tests 9, additional_dirs 8) in
   codex_mention_history_codec,
   codex_composer_history_recall,
   codex_streaming_chunking_policy,
   codex_markdown_table_fence_checks,
   codex_activation_key_guard,
   codex_additional_dirs_warning; their registry entries
   are removed, residual is 13,461.
   Body round two (2026-12-24): 257 more registered
   declarations moved to semantic 1:1 bodies, main-path
   whole files, no test-form copying (inline-test
   declarations stay registered): chatwidget
   safety_buffering 20, interrupts 15, turn_lifecycle 16,
   questions 19, service_tiers 18, model_popup_state 17;
   bottom_pane chat_composer/edit_history 17,
   chat_composer/composer_layout 13, bottom_pane_view 18,
   effort_status_line 18, shortcut_hud 13; app/history_ui
   27; markdown_render/table_key_value 19; style 27.
   Modules codex_safety_buffering_state,
   codex_interrupt_queue, codex_turn_lifecycle_state,
   codex_async_question_state, codex_service_tier_state,
   codex_model_popup_state, codex_composer_edit_history,
   codex_composer_layout_rows,
   codex_bottom_pane_view_contract,
   codex_effort_status_line_transition,
   codex_shortcut_hud_layout, codex_app_history_ui,
   codex_markdown_table_key_value,
   codex_style_semantic_surface.  Residual is 13,204.
   Body round three (2026-12-24, completeness deepening
   round two): 320 more, main clusters chat_composer /
   resume_picker / textarea: their non-test subfiles
   whole (textarea vim/mouse/vim_search/paste_anchor/
   vim_counts/wrapping/register/editing/single_line/
   hyperlinks 67; composer draft_state/inline_input/
   attachment_state/status_surface/mouse/passive_hints/
   vim_register/image_paste/agents_navigation/popup_state/
   warning_notice/sparkle_field/vim_search/
   history_search_draft 78; resume page_loading/catalog/
   layout/sources/archive/transcript_preview 32) plus
   main-file slices chat_composer.rs 562-1550 (51),
   textarea.rs 86-520 (26), resume_picker.rs 104-520 +
   2619-2740 + 2891-3335 + 4137-4230 (66).  Modules
   codex_textarea_vim_objects, codex_textarea_core_state,
   codex_textarea_mouse_wrap,
   codex_composer_draft_attachments,
   codex_composer_inline_status, codex_composer_hints_mouse,
   codex_composer_config_catalog,
   codex_resume_picker_pagination,
   codex_resume_picker_archive_preview,
   codex_resume_picker_surface.  Residual is 12,884.
   ococ overlap: registry only, no replacement.
   Body round four (completeness deepening round three,
   2026-12-24): 419 more registered declarations moved to
   body implementations -- the non-test bodies of the four
   largest residual clusters: chat_composer.rs (90 fn),
   resume_picker.rs (114: fn 101, enum 7, struct 4,
   const 1, mod 1), textarea.rs (79 fn) and
   bottom_pane/mod.rs (136: fn 126, const 6, struct 3,
   enum 1); inline-test module declarations stay
   registered.  Modules codex_textarea_editing_surface,
   codex_composer_draft_submission,
   codex_composer_popup_render,
   codex_resume_picker_run_state,
   codex_resume_picker_row_render,
   codex_bottom_pane_view_stack,
   codex_bottom_pane_render_dispatch.  Residual is
   12,465.  ococ overlap: registry only, no
   replacement.
   Body round five (completeness deepening round four,
   2026-12-24): 354 more registered declarations moved
   to body implementations -- whole non-test files
   markdown_render.rs (99), bottom_pane/
   list_selection_view.rs (65), wrapping.rs (55),
   diff_render.rs (51), render/highlight.rs (44) and
   streaming/controller.rs (40); cfg(test) declarations
   (question_math_ranges, TEST_THEME statics) and
   inline-test modules stay registered.  Modules
   codex_highlight_theme_surface,
   codex_stream_controller_core,
   codex_wrapping_url_surface, codex_diff_render_surface,
   codex_list_selection_surface,
   codex_markdown_table_render,
   codex_markdown_event_parser,
   codex_markdown_render_writer.  Residual is 12,111.
   Body round six (completeness deepening round five,
   2026-12-24): 356 more registered declarations moved to
   body implementations -- whole non-test bodies of the
   largest remaining main-path clusters keymap/chords.rs
   (67), app_server_session.rs (55), onboarding/auth.rs
   (43), keymap.rs (40), app.rs (33), bottom_pane/
   approval_overlay.rs (31), chatwidget/slash_dispatch.rs
   (31), bottom_pane/selection_popup_common.rs (28) and
   onboarding/onboarding_screen.rs (28); inline-test
   modules stay registered.  Modules
   codex_keymap_chord_context_surface,
   codex_keymap_runtime_surface,
   codex_approval_overlay_surface,
   codex_selection_popup_common_surface,
   codex_onboarding_screen_surface,
   codex_onboarding_auth_surface,
   codex_slash_dispatch_surface,
   codex_app_event_routing_surface,
   codex_app_server_session_surface.  Residual is 11,755.
   Body round seven (completeness deepening round six,
   2026-12-24): 358 more registered declarations moved to
   body implementations -- whole non-test bodies of the
   largest remaining main-path clusters bottom_pane/footer.rs
   (27), chat_composer/sparkle.rs (24), chatwidget/
   tool_lifecycle.rs (23), status/card.rs (22), bottom_pane/
   multi_select_picker.rs (21), onboarding/bedrock.rs (20),
   status_indicator_widget.rs (19), app_event_sender.rs (18),
   chatwidget.rs constants/init (18), bottom_pane/
   paste_burst.rs (18), analytics/activity_chart.rs (18),
   status/rate_limits.rs (18), markdown_render/local_links.rs
   (18), bottom_pane/skill_popup.rs (16), app/model_welcome/
   launch.rs (16), chatwidget/statusline_state.rs (16),
   bottom_pane/command_popup.rs (16), app_command.rs (15) and
   markdown.rs (15); inline-test modules stay registered.
   Modules codex_footer_surface, codex_sparkle_surface,
   codex_tool_lifecycle_surface, codex_status_card_surface,
   codex_multi_select_picker_surface,
   codex_bedrock_onboarding_surface,
   codex_status_indicator_surface,
   codex_app_command_sender_surface,
   codex_chatwidget_constants_paste_burst_surface,
   codex_activity_rate_limit_surface,
   codex_markdown_links_surface, codex_popup_catalog_surface,
   codex_launch_statusline_surface.  Residual is 11,397.
   Body round eight (completeness deepening round seven,
   2026-12-24): 364 more registered declarations moved to
   body implementations -- whole non-test bodies of the
   largest remaining main-path clusters pager_overlay.rs
   (21), pets/sixel.rs (20), tui/windows_console.rs (20),
   ui_tree.rs (18), terminal_capabilities/images.rs (15),
   app_server_session/user_message_submission.rs (15),
   bottom_pane/async_questions/state.rs (15), bottom_pane/
   picker_usage.rs (14), chatwidget/clipboard.rs (14),
   chatwidget/permission_discovery.rs (14), chatwidget/
   statusline_reader.rs (14), pets/asset_pack.rs (14),
   terminal_probe/windows.rs (14), dot/upload.rs (14),
   bottom_pane/effort_ignition.rs (14) + styles (13),
   local_settings.rs (13), transcript_reflow.rs (13),
   app/agent_center/navigation.rs (13), app/voice_owner.rs
   (13), chatwidget/mcp_startup.rs (13), exec_cell/model.rs
   (13), status/thread_usage.rs (13), session_state.rs
   (12), startup_recovery.rs (12); inline-test modules stay
   registered (keymap_setup.rs 17 non-test deferred: 2,181
   lines, 61 inline-test residual).  Modules
   codex_pager_sixel_surface,
   codex_windows_console_ui_tree_surface,
   codex_image_protocol_submission_surface,
   codex_async_question_picker_usage_surface,
   codex_clipboard_permission_surface,
   codex_statusline_reader_asset_pack_surface,
   codex_windows_probe_dot_upload_surface,
   codex_effort_ignition_surface,
   codex_local_settings_reflow_surface,
   codex_agent_navigation_voice_owner_surface,
   codex_mcp_startup_exec_model_surface,
   codex_thread_usage_session_recovery_surface.
   Residual is 11,033.
   Body round nine (completeness deepening round eight,
   2026-12-24): 357 more registered declarations moved to
   body implementations -- whole non-test bodies of the
   largest remaining main-path clusters app/side.rs (31),
   tui.rs (21), keymap_setup.rs (19), exec_cell/render.rs
   (12), bottom_pane/status_line_style.rs (12),
   keymap_setup/debug.rs (12), ui_tree/theme.rs (12),
   chatwidget/startup_submission.rs (12),
   chatwidget/misalignment_policy.rs (12),
   bottom_pane/startup.rs (12), bottom_pane/questions.rs
   (12), bottom_pane/actionable_banner.rs (12),
   app_server_session/side_chat_history.rs (12),
   app/backend_sessions.rs (12), app/agent_picker.rs (12),
   theme_picker.rs (11), git_action_directives.rs (10
   non-test; its inline test stays registered),
   transcript_view/select_mode/table.rs (11) and blocks.rs
   (11), status/format.rs (11), onboarding/keys.rs (11),
   goal_files.rs (11), chatwidget/warnings.rs (11),
   chatwidget/realtime_split_flap.rs (11),
   chatwidget/exec_state.rs (11), bottom_pane/
   shortcut_overlay/keyboard.rs (11), bottom_pane/
   mentions_v2/render.rs (11) and app/thread_settings.rs
   (11); inline-test modules stay registered.  Modules
   codex_side_thread_surface,
   codex_terminal_handoff_exec_render_surface,
   codex_keymap_setup_capture_surface,
   codex_theme_status_style_surface,
   codex_startup_misalignment_warnings_surface,
   codex_bottom_startup_questions_banner_surface,
   codex_backend_agent_thread_settings_surface,
   codex_git_goal_status_format_surface,
   codex_transcript_select_keyboard_surface,
   codex_realtime_exec_mentions_surface.
   Residual is 10,676.
   Body round ten (completeness deepening round nine,
   2026-12-24): 356 more registered declarations moved to
   body implementations -- whole non-test bodies of the
   largest remaining main-path clusters, chat_composer
   reconnect.rs (10), slash_argument.rs (6) + mcp/named
   consts, completion_target.rs (2), mentions_v2 popup.rs
   (10) and search_catalog.rs (10), file_search.rs (9),
   terminal_palette.rs (9 non-test), tui/terminal_stderr.rs
   (7 non-test), tui/alternate_screen.rs (9),
   terminal_program_status.rs (9), pets catalog.rs (8
   non-test), image_protocol.rs (10), preview.rs (10),
   recap/mod.rs (10), recap/display.rs (9),
   inline_visualization.rs (10 non-test),
   app/app_server_event_targets.rs (2 non-test),
   app/link_hover.rs (10), app/provider.rs (10),
   app/terminal_resume.rs (10), app/model_welcome/star.rs
   (10), app/statusline_picker.rs (9), bottom_pane/
   async_questions/input.rs (10) and layout.rs (2),
   user_verification.rs (10), status_surface_preview.rs
   (10), chatwidget config_panel.rs (10),
   image_submission.rs (10), transcript.rs (10),
   input_receipts.rs (9), windows_sandbox_prompts.rs (10),
   ide_context/windows_pipe.rs (10), transcript_view/
   snapshot.rs (10), analytics report_data.rs (10),
   models.rs (9), sections.rs (9), client.rs (9),
   app/dynamic_tool_tasks.rs (9), app/view_history.rs (9)
   and app_backtrack/browsing.rs (9); inline-test and
   cfg(test) declarations stay registered.  Modules
   codex_composer_reconnect_mentions_surface,
   codex_terminal_palette_stderr_alternate_surface,
   codex_pets_catalog_preview_protocol_surface,
   codex_recap_inline_visualization_surface,
   codex_app_event_link_provider_surface,
   codex_app_terminal_resume_star_statusline_surface,
   codex_bottom_async_questions_verification_surface,
   codex_chatwidget_config_image_transcript_surface,
   codex_windows_sandbox_pipe_snapshot_surface,
   codex_analytics_report_sections_client_surface,
   codex_app_dynamic_tools_view_history_surface.
   Residual is 10,320.
   Body round eleven (completeness deepening round ten,
   2026-12-24): 352 more registered declarations moved to
   semantic 1:1 bodies -- whole non-test bodies of the
   largest remaining main-path clusters (chat_composer /
   resume_picker / textarea residual is inline tests
   only); registry entries removed, residual 10,320 ->
   9,968.  Modules
   codex_structured_session_live_image_surface,
   codex_migration_workspace_worktree_surface,
   codex_palette_agent_status_remote_overview_surface,
   codex_dots_images_account_links_sending_surface,
   codex_pets_platform_paste_tab_strip_surface,
   codex_async_questions_layout_selection_turn_end_surface,
   codex_hook_keymap_model_status_surface,
   codex_worktree_picker_config_bindings_cli_surface,
   codex_gateway_welcome_resume_tier_surface,
   codex_startup_replay_document_history_surface,
   codex_exit_attachment_rename_tips_chooser_surface.
   Residual is 9,968.
   Body round twelve (completeness deepening round
   eleven, 2026-12-24): 357 more registered declarations
   moved to semantic 1:1 bodies -- whole non-test bodies
   of the largest remaining main-path clusters
   (chat_composer / resume_picker / textarea residual is
   inline tests only; the read_only cfg(test) helper
   stays registered); registry entries removed, residual
   9,968 -> 9,611.  Modules
   codex_terminal_input_launch_directive_prompt_surface,
   codex_cloud_ide_permissions_plan_readonly_surface,
   codex_safety_status_export_usage_compaction_surface,
   codex_empty_migration_keyhint_motion_collaboration_surface,
   codex_queue_statusline_commit_contrast_timer_surface,
   codex_thread_copy_tabs_palette_selection_surface,
   codex_decode_updates_chrome_center_backend_surface,
   codex_welcome_provider_recap_resume_backtrack_surface,
   codex_startup_reply_reasoning_model_usage_surface,
   codex_ide_insert_onboarding_pets_surface,
   codex_session_resume_start_footer_scroll_surface.
   Residual is 9,611.
   Body round thirteen (completeness deepening round
   twelve, 2026-12-24): 351 more registered declarations
   moved to semantic 1:1 bodies -- whole non-test bodies
   of the largest remaining main-path clusters (6/5/4-
   declaration files; the frame_requester cfg(test)
   test_dummy stays registered); registry entries
   removed, residual 9,611 -> 9,260.  Modules
   codex_gitdiff_npm_renderable_screenreader_inventory_sleep_surface,
   codex_resize_history_preview_tile_job_analytics_surface,
   codex_center_pins_usage_plugins_provider_ratelimit_surface,
   codex_picker_sidebar_buffer_threadopen_appinfo_account_surface,
   codex_approval_options_mentions_picker_links_title_surface,
   codex_empty_goal_realtime_recourse_status_cd_surface,
   codex_clipboard_dot_catalog_jpeg_copy_math_surface,
   codex_stream_devicecode_lock_portal_header_shimmer_surface,
   codex_macos_replay_tmux_gap_frame_painting_surface,
   codex_summary_task_hints_preload_archived_cloudswitch_surface,
   codex_reactions_loaded_realtime_reconnect_safety_path_surface,
   codex_sidebar_verify_import_preview_provider_readstate_surface.
   Residual is 9,260.
   Body round fourteen (completeness deepening round
   thirteen, 2026-12-24): 332 more registered declarations
   moved to semantic 1:1 bodies -- whole non-test bodies
   of the remaining 4- and main-path 3-declaration files
   (recap/analytics/empty-state decorative clusters and
   the cfg(test)-only terminal_stderr residual stay
   registered); registry entries removed, residual
   9,260 -> 8,928.  Modules
   codex_agent_center_overview_ownership_connector_surface,
   codex_legacy_key_provider_replay_reconnect_surface,
   codex_worktree_cloudpreview_realtime_attachment_surface,
   codex_hooks_mentions_picker_tabs_statusline_surface,
   codex_warnings_hooks_queue_provider_review_surface,
   codex_title_statusline_clipboard_dot_daemon_surface,
   codex_migration_footer_hook_ide_jpeg_viewer_surface,
   codex_named_session_osc_gateway_oss_projectless_surface,
   codex_selection_lock_shimmer_skills_streaming_surface,
   codex_tableholdback_sleep_keyboard_groups_tooltip_surface,
   codex_transcript_search_yank_blocks_images_input_surface,
   codex_screen_size_monitor_windowskey_uitree_surface,
   codex_update_action_prompt_windows_sandbox_surface.
   Residual is 8,928.
   Body round fifteen (completeness deepening round
   fourteen, 2026-12-24): 307 more registered declarations
   moved to semantic 1:1 bodies -- every remaining
   main-path true non-test declaration (the 1- and
   2-declaration files plus terminal_probe/custom_terminal/
   markdown preferences/backend banners; the decorative
   analytics/recap/empty-state clusters and inline-test
   declarations stay registered); registry entries
   removed, residual 8,928 -> 8,621.  Modules
   codex_pets_status_agents_dots_surface,
   codex_app_submission_sidebar_startup_surface,
   codex_bottom_chatwidget_goal_permission_surface,
   codex_chatwidget_statusline_keymap_trust_surface,
   codex_root_approval_terminal_tools_surface,
   codex_root_startup_thread_usage_surface,
   codex_root_selection_session_server_surface,
   codex_dot_markdown_streaming_notify_surface,
   codex_render_terminal_history_transcript_surface.
   Residual is 8,621.
   Body round sixteen (completeness deepening round
   fifteen, 2026-12-25): 57 more registered declarations
   moved to semantic 1:1 bodies -- every remaining true
   non-test declaration, the decorative analytics/recap/
   empty-state clusters (analytics chart/chat/controls/
   dashboard/mouse/normalize/plan/plot annotations/render/
   styles/summary/tasks/tokens 26, recap audio/film/
   history/ocean/score/tools 24, empty-state constants 7);
   registry entries removed, residual 8,621 -> 8,564, now
   entirely inline-test declarations.  Modules
   codex_analytics_dashboard_plot_surface,
   codex_analytics_dashboard_summary_surface,
   codex_recap_empty_state_animation_surface.
   Residual is 8,564.
   Body round seventeen (completeness deepening round
   sixteen, 2026-12-25): 371 more registered declarations
   moved to semantic 1:1 bodies -- whole inline-test files
   ui_tree_tests.rs 120, markdown_render_tests.rs 118,
   keymap/chords_tests.rs 32,
   chatwidget/tests/status_surface_previews.rs 29,
   tests/suite/live_palette_tests.rs 26,
   bottom_pane/chat_composer/vim_register_tests.rs 23 and
   transcript_view/text_tests.rs 23, as ordered step /
   input-size-expected scenario cases; registry entries
   removed, residual 8,564 -> 8,193, still entirely
   inline-test declarations.  Modules
   codex_ui_tree_render_checks,
   codex_markdown_render_checks, codex_keymap_chords_checks,
   codex_status_surface_preview_checks,
   codex_live_palette_checks, codex_vim_register_checks,
   codex_transcript_text_checks.  Residual is 8,193.
   Body round eighteen (completeness deepening round
   seventeen, 2026-12-25): 362 more registered declarations
   moved to semantic 1:1 bodies -- whole inline-test files
   history_cell/tests.rs 132, transcript_view_tests.rs 54,
   transcript_view/select_mode_tests.rs 50,
   transcript_view/search_tests.rs 49,
   transcript_view/markdown_copy_tests.rs 31,
   transcript_view/input_tests.rs 25 and
   transcript_view/copy_mode_tests.rs 21, as ordered
   setup/act/check/snapshot step scenarios; registry
   entries removed, residual 8,193 -> 7,831, still
   entirely inline-test declarations.  Modules
   codex_history_cell_checks,
   codex_transcript_view_select_checks,
   codex_transcript_search_copy_checks,
   codex_transcript_input_copy_mode_checks.
   Residual is 7,831.
   Body round nineteen (completeness deepening round
   eighteen, 2026-12-25): 379 more registered declarations
   moved to semantic 1:1 bodies -- whole inline-test files
   chatwidget/tests/status_and_layout.rs 203 (fn 201,
   struct WidthCell/FooterCommandRunner) and
   chatwidget/tests/slash_commands.rs 176, as ordered
   setup/act/check/snapshot step scenarios; registry
   entries removed, residual 7,831 -> 7,452, still
   entirely inline-test declarations.  Modules
   codex_chatwidget_status_indicator_checks,
   codex_chatwidget_footer_layout_checks,
   codex_chatwidget_slash_queue_goal_checks,
   codex_chatwidget_slash_picker_session_checks.
   Residual is 7,452.
   Body round twenty (completeness deepening round
   nineteen, 2026-12-25): 351 more registered declarations
   moved to semantic 1:1 bodies -- whole inline-test files
   chatwidget/tests/helpers.rs 102 (fn 101, static
   COMPLETION_FOOTER), chatwidget/tests/
   popups_and_settings.rs 102, chatwidget/tests/
   composer_submission.rs 91 and chatwidget/tests/
   permissions.rs 56, as ordered setup/act/check/snapshot
   step scenarios; registry entries removed, residual
   7,452 -> 7,101, still entirely inline-test declarations.
   Modules codex_chatwidget_test_helpers_checks,
   codex_chatwidget_popups_model_checks,
   codex_chatwidget_settings_panel_checks,
   codex_chatwidget_composer_submission_checks,
   codex_chatwidget_permissions_checks.  Residual is 7,101.
   Body round twenty-one (completeness deepening round
   twenty, 2026-12-25): 377 more registered declarations
   moved to semantic 1:1 bodies -- whole inline-test files
   chatwidget/tests/sparkle_submission_tests.rs 1,
   startup_submission_tests.rs 13, status_command_tests.rs
   20, status_surface_command_tests.rs 5,
   statusline_state_tests.rs 3, subagent_activity_tests.rs
   9 (fn 5, const PREFIX/SUFFIX/ACTIVITY, enum
   FinalizedEvent), terminal_program_status.rs 2,
   terminal_title.rs 7, tool_activity_tests.rs 10,
   usage.rs 46 (fn 45, const TEST_OVERLAY_VIEW_ID),
   worktree_picker_tests.rs 5, thread_usage_tests.rs 23,
   transcript.rs 1, turn_lifecycle.rs 2,
   usage_notice_tests.rs 13, plan_mode.rs 70,
   exec_flow.rs 54, questions_tests.rs 48 and
   review_mode.rs 45 (fn 44, const TINY_PNG_BYTES), as
   ordered setup/act/check/snapshot step scenarios; the
   sparkle..worktree_picker registry is emptied, registry
   entries removed, residual 7,101 -> 6,724, still
   entirely inline-test declarations.  Modules
   codex_chatwidget_startup_status_checks,
   codex_chatwidget_activity_terminal_checks,
   codex_chatwidget_usage_checks,
   codex_chatwidget_thread_usage_checks,
   codex_chatwidget_plan_mode_checks,
   codex_chatwidget_exec_flow_checks,
   codex_chatwidget_questions_checks,
   codex_chatwidget_review_mode_checks.  Residual is
   6,724.
   Body round twenty-two (completeness deepening round
   twenty-one, 2026-12-25): 356 more registered declarations
   moved to semantic 1:1 bodies -- the whole chatwidget
   clipboard..composer_submission registry cluster:
   clipboard_tests 1, goal_status 9, input_queue 2,
   interrupts 5, pets_tests 6, read_only 1,
   realtime/recording_controls_tests 13,
   realtime/session_metrics_tests 9, realtime_settings_tests
   6 (fn 5, type OpenMenu), realtime_split_flap_tests 13
   (fn 12, struct PlainTranscriptCell), realtime_tests 9,
   realtime_tests/caption_replay 8, handoff_privacy 13,
   handoffs 9, lifecycle 33, speech_recovery 16,
   transcripts 30, reasoning_shortcuts 6, rendering_tests 18
   (fn 16, struct CountingHistoryCell/PresentationCell),
   skills 4, slash_command_args_tests 2, status_state 2,
   statusline_contract_tests 2, statusline_reader_tests 21
   (fn 20, struct Reader), statusline_state 1 (mod
   contract_tests), tests.rs 5 (fn 2, mod
   completion_styling/config_errors/subagent_activity),
   tests/app_server 59 (fn 58, const
   SAFETY_BUFFERING_HEADER_TEXT), approval_requests 10,
   backend_banners_tests 13, bedrock_catalog_tests 3,
   cloud_skill_tests 5, collaboration_catalog_tests 2,
   compaction_tests 9 and completion_styling_tests 11
   (fn 10, const COMPLETED_AT), as ordered
   setup/act/check/snapshot step scenarios; the
   clipboard..composer_submission registry is emptied,
   registry entries removed, residual 6,724 -> 6,368, still
   entirely inline-test declarations.  Modules
   codex_chatwidget_goal_statusline_checks,
   codex_chatwidget_realtime_controls_checks,
   codex_chatwidget_realtime_lifecycle_checks,
   codex_chatwidget_realtime_transcript_checks,
   codex_chatwidget_rendering_approval_checks,
   codex_chatwidget_app_server_checks,
   codex_chatwidget_compaction_completion_checks.  Residual
   is 6,368.
   Body round twenty-three (completeness deepening round
   twenty-two, 2026-12-25): 352 more registered declarations
   moved to semantic 1:1 bodies -- the whole remaining
   chatwidget computer_activity_tests..skills_summary_tests
   registry cluster (249: fn 246, const ERROR_MESSAGE/DRAFT,
   enum MainInput), the bottom_pane
   unified_exec_footer..warnings_view_tests tail (27: fn 26,
   struct TestPane) and the root
   update_versions..wrapping_reuse_tests tail (76: fn 75,
   mod reuse_tests), as ordered setup/act/check/snapshot
   step scenarios; those three registries are emptied,
   registry entries removed, residual 6,368 -> 6,016, still
   entirely inline-test declarations.  Modules
   codex_chatwidget_activity_copy_goal_checks,
   codex_chatwidget_guardian_history_checks,
   codex_chatwidget_mcp_model_checks,
   codex_chatwidget_permission_plugin_question_checks,
   codex_chatwidget_reasoning_session_side_checks,
   codex_bottom_pane_exec_voice_warnings_checks,
   codex_root_update_width_wrapping_checks.  Residual is
   6,016.
   Body round twenty-four (completeness deepening round
   twenty-three, 2026-12-25): 350 more registered declarations
   moved to semantic 1:1 bodies -- the whole terminal_render
   registry cluster (fn 325, struct 14, const 5, static 2,
   mod 2, type 1, enum 1: custom_terminal cursor/shading,
   notifications, reactive edits, sidebar_file, style
   contrast, render highlight/renderable, terminal_capabilities
   images/keyboard/identity/resize/probe/tmux/replay, tui
   alternate-screen/event-stream/frame/image/owned-screen/
   scrollback/size-monitor/windows console/input/key/startup),
   as ordered setup/act/check/snapshot step scenarios plus
   executable semantic pins for the pure-logic assertions
   (notification capability/OSC sequences, contrast ratio,
   resize-reflow caps, keyboard env parsing, probe colour
   components, frame-rate clamp); that registry is emptied,
   registry entries removed, residual 6,016 -> 5,666, still
   entirely inline-test declarations.  Production deviation
   fixed in codex_notifications: OSC 9 terminal table narrowed
   to ghostty/iterm2/kitty/warp/wezterm, explicit Osc777
   method added, OSC 777 ';' fullwidth and C1-control
   sanitization, ghostty 255-byte cap.  Modules
   codex_custom_terminal_notification_contrast_checks,
   codex_render_highlight_renderable_checks,
   codex_terminal_capability_image_keyboard_checks,
   codex_terminal_probe_tmux_replay_checks,
   codex_tui_alternate_event_frame_checks,
   codex_tui_image_owned_screen_checks,
   codex_tui_windows_console_input_checks.  Residual is
   5,666.
   Body round twenty-five (completeness deepening round
   twenty-four, 2026-12-25): 340 more registered declarations
   moved to semantic 1:1 bodies -- the whole root
   resume_picker_color_tests..update_prompt registry cluster
   (fn 316, const 11, static 6, mod 5, struct 1, type 1:
   resume/session archive, slash aliases, startup draft/hooks,
   status/style/shimmer, terminal capabilities/hyperlinks/
   palette/title, test support/text formatting/theme picker,
   tooltips/tool output/tui startup, turn-end/unarchive/
   update), as ordered setup/act/check/snapshot step
   scenarios plus executable semantic pins for the pure-logic
   assertions (slash clean/pet/approve aliases, terminal-title
   sanitization/truncation/OSC, text-formatting truncation/
   JSON/centre-truncated path/proper_join); that registry is
   emptied, registry entries removed, residual 5,666 -> 5,326,
   still entirely inline-test declarations.  Production
   deviation fixed in codex_text: center_truncate_path was a
   simplified balanced head/tail search (long single segment
   fell back to middle truncation); it now delegates to the
   exact combo-search body in codex_precision_table_text, so
   the upstream long-segment and desired-suffix cases hold;
   codex_precision_table_text format_json_compact sorted
   object keys, now insertion order per serde_json
   preserve_order in the tui crate.
   Modules codex_resume_session_archive_checks,
   codex_startup_draft_hooks_checks,
   codex_status_style_shimmer_checks,
   codex_terminal_hyperlink_palette_checks,
   codex_test_support_text_theme_checks,
   codex_tooltip_tool_tui_startup_checks,
   codex_turn_end_unarchive_update_checks.  Residual is
   5,326.
   Body round twenty-six (completeness deepening round
   twenty-five, 2026-12-25): 370 more registered declarations
   moved to semantic 1:1 bodies -- the whole bottom_pane
   chat_composer slash_argument..mod registry cluster
   (fn 356, struct 10, const 3, mod 1: composer slash
   argument/input/snapshot/sparkle, status surface/vim
   search/warning/effort/enter, command popup/custom
   prompt/effort ignition/status line, experimental
   features/feedback/file search/footer, hooks browser/
   elicitation consent/memories/mentions, list selection
   view, bottom-pane view stack/modals/approval delay), as
   ordered setup/act/check/snapshot step scenarios plus
   executable semantic pins for the pure-logic assertions
   (command-popup alias/debug/apps filtering and exact-
   before-prefix order, effort tier/envelope/animation
   gating, feedback issue-url availability, popup row cap);
   that registry is emptied, registry entries removed,
   residual 5,326 -> 4,956, still entirely inline-test
   declarations.  Production deviation fixed in codex_slash:
   filter_prefix included quit/btw in the empty-filter popup
   list and debug*/apps at every prefix; it now hides the
   Quit/Btw aliases when the filter is empty, excludes
   debug* and Apps from the popup entirely, and orders exact
   matches before prefix matches per command_popup.rs /
   slash_commands.rs commands_for_popup.
   Modules codex_composer_slash_argument_sparkle_checks,
   codex_composer_status_surface_effort_checks,
   codex_command_popup_effort_ignition_checks,
   codex_experimental_feedback_footer_checks,
   codex_hooks_browser_mentions_checks,
   codex_list_selection_view_checks,
   codex_bottom_pane_view_stack_checks.  Residual is
   4,956.
   Body round twenty-seven (completeness deepening round
   twenty-six, 2026-12-25): 355 more registered
   declarations moved to semantic 1:1 bodies -- the
   bottom_pane multi_select_picker..textarea.rs cluster
   (multi_select_picker 8, paste_burst 5,
   pending_input_preview 13, pending_thread_approvals 4,
   picker_usage_tests 5, questions_tests 7,
   request_user_input 102, scroll_state 2, selection/
   skill/slash 64, status_line/banner 39, textarea.rs
   106; fn 354, const 1), transcribed as ordered
   setup/act/check/snapshot scenarios plus executable
   pins; registry entries removed, residual 4,956 ->
   4,601, still entirely inline-test declarations.
   Production deviations fixed: codex_paste_burst
   on_plain_char no longer appends the current char
   itself (upstream caller-append contract, Begin_buffer
   retro decision restored, append_char_to_buffer added,
   clear_window_after_non_char preserves the buffer,
   decide_begin_buffer uses Unicode White_Space);
   codex_multi_select_picker_surface apply_filter sorts
   ascending score with name tie-break and build_rows
   implemented; notes_placeholder_for/submit_tip_label
   and canonical_enabled_ids added.  Modules
   codex_multi_select_pending_picker_checks,
   codex_request_user_input_form_checks,
   codex_request_user_input_question_checks,
   codex_selection_skill_slash_checks,
   codex_status_line_banner_checks,
   codex_textarea_editing_checks,
   codex_textarea_cursor_wrap_checks.  Residual is
   4,601.
   Body round twenty-eight (completeness deepening round
   twenty-seven, 2026-12-25): 357 more registered
   declarations moved to semantic 1:1 bodies -- the
   bottom_pane textarea subtests + title_setup tail (107)
   plus app_link_view/approval_overlay/async_questions
   and chat_composer.rs declarations 1-150 (250; fn 353,
   mod 2, type 1, const 1), transcribed as ordered
   setup/act/check/snapshot scenarios plus executable
   pins; registry entries removed, residual 4,601 ->
   4,244, still entirely inline-test declarations.
   Production gaps fixed: parse_terminal_title_items
   (all-or-nothing, legacy aliases) added to
   codex_statusline; validate_external_url /
   is_allowed_chatgpt_auth_host added to
   codex_bottom_pane_request_input.  Modules
   codex_textarea_image_hyperlink_mouse_checks,
   codex_textarea_vim_motion_operator_checks,
   codex_textarea_vim_text_object_checks,
   codex_textarea_wrapping_title_setup_checks,
   codex_app_link_view_checks,
   codex_approval_overlay_checks,
   codex_async_question_state_checks,
   codex_composer_footer_shell_vim_checks,
   codex_composer_skill_plugin_mention_checks,
   codex_composer_at_token_paste_submit_checks.
   Residual is 4,244.
   Body round twenty-nine (completeness deepening round
   twenty-eight, 2026-12-25): 350 more registered
   declarations moved to semantic 1:1 bodies -- the
   bottom_pane action_required..chat_composer tail
   (259: chat_composer.rs declarations 151-237 plus
   agents_navigation/blockquote_paste/completion_target/
   edit_history/embedded_input/footer_state/history_
   search/history_search_paste/image_completion/
   mentions_layout/mouse/paste/popup_state/reconnect/
   skill_completion subtests) plus onboarding_keymap
   declarations 1-91 (clipboard_copy/clipboard_paste/
   config_panel/keymap conflict-consent-global_find-
   navigation-select_transcript-unicode-voice and
   keymap_setup capture helpers; fn 348, struct 1,
   const 1), transcribed as ordered setup/act/check/
   snapshot scenarios plus executable pins; registry
   entries removed, residual 4,244 -> 3,894, still
   entirely inline-test declarations.  Production gap
   fixed: case_insensitive_match_ranges added to
   codex_composer_history_recall (grapheme-bounded
   case-insensitive history-search highlight ranges,
   U+0130 expansion, prefix_len grapheme split).
   Modules codex_composer_queue_slash_completion_checks,
   codex_composer_paste_image_external_edit_checks,
   codex_composer_agents_blockquote_edit_checks,
   codex_composer_edit_history_search_checks,
   codex_composer_history_mouse_reconnect_checks,
   codex_clipboard_copy_paste_config_checks,
   codex_keymap_conflict_unicode_voice_checks.
   Residual is 3,894.
   Body round thirty (completeness deepening round
   twenty-nine, 2026-12-25): 350 more registered
   declarations moved to semantic 1:1 bodies -- the
   onboarding_keymap tail (70), the whole
   transcript_history cluster (233) and streaming_
   markdown declarations 1-47 (dot/markdown_copy/
   markdown_render file_citations..local_links; fn 346,
   const 2, struct 1, mod 1), transcribed as ordered
   setup/act/check/snapshot scenarios plus executable
   pins; registry entries removed, residual 3,894 ->
   3,544, still entirely inline-test declarations.
   Production deviation fixed in codex_exec_cell_render
   (found via exec_cell/live_output_tests): live output
   retained only 25 head + 25 tail lines, excluded the
   partial line from retained_lines, kept a sliding
   full_output window past the byte cap, put the
   omission marker in lines() and kept CRLF carriage
   returns; it now retains all output until the byte
   budget, then first/last 50 completed lines plus the
   partial line, drops full_output when truncated,
   counts retained as upstream, markers only in
   live_output_transcript_lines (full lines when
   untruncated), CRLF stripped.  Modules
   codex_keymap_setup_onboarding_auth_checks,
   codex_onboarding_screen_trust_exec_checks,
   codex_history_cell_activity_mcp_checks,
   codex_history_separator_transcript_follow_checks,
   codex_transcript_view_layout_footer_checks,
   codex_transcript_view_selection_table_checks,
   codex_dot_markdown_render_checks.  Residual is
   3,544.
   Body round thirty-one (completeness deepening round
   thirty, 2026-12-25): 350 more registered
   declarations moved to semantic 1:1 bodies -- the
   streaming_markdown tail (218) and session_backend
   declarations 1-132 (app_server_session..
   resume_picker archive 1-7; fn 335, const 3, struct
   6, mod 3, static 3), transcribed as ordered
   setup/act/check/snapshot scenarios plus executable
   pins; registry entries removed, residual 3,544 ->
   3,194, still entirely inline-test declarations.
   Production deviations fixed: sidebar_file_link
   (codex_markdown_render_writer) now delegates to the
   exact local_links body -- sandbox cloud/invalid
   shapes, //, ~, query, control and percent-decoded
   backslash reject, location line/column kept;
   codex_markdown_links_surface coordinate overflow
   rejects instead of raising and any URL scheme (not
   only scheme://) is a URL; table_holdback
   (codex_streaming_chunking_holdback) fence tracking
   follows table_detect -- indented fence text is
   plain content, long fences need a >= closer,
   blockquoted other-fences hide tables while
   markdown-fence and blockquoted tables hold back;
   IDE prompt context breaks the open-tab budget at
   the first oversized tab and truncates the selection
   by characters, not bytes.  Modules
   codex_markdown_math_mermaid_link_checks,
   codex_streaming_controller_fence_checks,
   codex_streaming_render_table_checks,
   codex_ui_tree_visual_fixture_checks,
   codex_app_server_session_catalog_checks,
   codex_external_agent_ide_pager_checks,
   codex_pager_transcript_resume_archive_checks.
   Residual is 3,194.
   Body round thirty-two (completeness deepening round
   thirty-one, 2026-12-25): 350 more registered
   declarations moved to semantic 1:1 bodies -- the
   session_backend tail (139) and analytics_status
   declarations 1-211 (analytics account_layout..pets
   preview; fn 336, const 7, struct 4, enum 1, mod 1,
   static 1), transcribed as ordered
   setup/act/check/snapshot scenarios plus executable
   pins; registry entries removed, residual 3,194 ->
   2,844, still entirely inline-test declarations.
   Production deviation fixed: has_complete_attribution
   (codex_analytics_dashboard_plot_surface) accepted
   impossible calendar dates (month 13, Feb 30) as valid
   %Y-%m-%d -- month/day ranges with leap years are now
   checked, matching the upstream NaiveDate parse.
   Modules codex_resume_picker_sources_catalog_checks,
   codex_session_logs_sleep_daemon_checks,
   codex_suite_focus_palette_startup_checks,
   codex_suite_resize_vt100_worktree_checks,
   codex_analytics_account_activity_chat_checks,
   codex_analytics_client_connection_data_checks,
   codex_analytics_navigation_plan_plot_checks,
   codex_analytics_recovery_summary_pets_catalog_checks,
   codex_pets_image_model_picker_checks.
   Residual is 2,844.
   Body round thirty-three (completeness deepening round
   thirty-two, 2026-12-25): 350 more registered
   declarations moved to semantic 1:1 bodies -- the
   analytics_status tail (103, pets sixel..tooltips
   keybinding) and root_activation declarations 1-247
   (analytics_tests..diff_render snapshot_lines_text;
   fn 335, const 1, struct 3, enum 1, mod 8, type 1,
   static 1), transcribed as ordered
   setup/act/check/snapshot scenarios plus executable
   pins; registry entries removed, residual 2,844 ->
   2,494, still entirely inline-test declarations.
   Production deviations fixed: plan_type_display_name
   (codex_status_card) was a simplified label table
   (business read Business, team/edu_plus/sci missing)
   -- it now follows SubscriptionDisplay::Status over
   raw plan values, and subscription_label
   (codex_app_info_backend_cli) follows the Analytics
   collapse (business Business, automation Enterprise,
   edu Education, unknown Account);
   format_credit_micros/format_estimated_usd_micros
   (codex_status_card) were a plain USD formatter --
   credits now round to one decimal with K/M/B/T units
   and estimated USD keeps sub-cent precision / ~$
   wording, matching thread_usage.rs.
   Modules codex_pets_sixel_recap_status_helpers_checks,
   codex_status_card_permissions_limits_checks,
   codex_status_usage_indicator_provider_tooltip_analytics_checks,
   codex_backtrack_command_approval_session_bootstrap_checks,
   codex_session_lifecycle_directives_questions_branch_checks,
   codex_clipboard_copy_html_paste_clock_checks,
   codex_config_terminal_cwd_daemon_checks,
   codex_daybreak_debug_config_device_login_diff_checks.
   Residual is 2,494.
   Body round thirty-four (completeness deepening round
   thirty-three, 2026-12-25): 350 more registered
   declarations moved to semantic 1:1 bodies -- the
   root_activation tail (275, diff_render gallery..keymap
   defaults) and root_keymap_setup declarations 1-75
   (keymap_setup helpers..lib_tests session target label;
   fn 339, struct 5, mod 2, const 2, static 2),
   transcribed as ordered setup/act/check/snapshot
   scenarios plus executable pins; registry entries
   removed, residual 2,494 -> 2,144, still entirely
   inline-test declarations.  Production deviations
   fixed: detect_lang_for_path (codex_diff_render_surface)
   accepted ".rs" and rejected "foo.rs/" -- it now follows
   Path::extension, and wrap_styled_spans counted bytes
   and split UTF-8 -- it now wraps by codepoint display
   width (tab 4, wide 2); truncate_dynamic_response
   (codex_app_info_backend_cli) cut JSON at 8,000 bytes
   with a truncated suffix -- it now implements
   dynamic_tools_response serialize (structural reduction
   of turns/polls/threads, truncated markers, binary
   -searched per-field char limits, metadata-over-budget
   error); shell_quote/strip_bash_lc were simplified
   (extra argv stripped, no -c/PowerShell, unsafe chars
   unquoted) -- they now follow shlex try_join and
   extract_shell_command, with split_command_string
   round-trip rules; preview_size truncated instead of
   rounding; parse_spec (codex_keymap) accepted aliases,
   uppercase modifiers and trimming -- it now follows
   parse_keybinding exactly; matches_binding
   (codex_key) had no shifted-letter/C0/ctrl-5/BackTab
   normalization -- normalize_key_parts is transcribed;
   key capture (codex_keymap_setup_capture_surface)
   rejected C0 control chars -- they serialize as ctrl
   chords; determine_alt_screen_mode was missing -- it
   now lives in codex_terminal.  Modules
   codex_diff_gallery_theme_wrap_checks,
   codex_dynamic_tools_empty_state_exec_checks,
   codex_external_editor_footer_checks,
   codex_git_diff_directives_goal_image_checks,
   codex_inline_visualization_iterm_key_hint_checks,
   codex_keymap_shadowing_pruning_checks,
   codex_keymap_conflict_fixed_parse_checks,
   codex_keymap_setup_picker_debug_checks,
   codex_key_capture_replacement_startup_checks.
   Residual is 2,144.
   Body round thirty-five (completeness deepening round
   thirty-four): 350 more (root_keymap_setup tail 327,
   lib_tests daemon auto-connect..resume_picker esc,
   plus app activity_groups/agent_center first 23) moved
   to semantic 1:1 bodies; production fixes in markdown
   table split_whitespace/HTML-label trimming, OSS
   provider picker key handling, multi-agent shortcut
   matching and sub-agent activity display, and resume
   picker footer/search/truncation, and halfwidth
   sound-mark grapheme/width (FF9E/FF9F Extend +
   zero-width).  Modules
   codex_daemon_lookup_live_wrap_auth_checks,
   codex_local_settings_managed_markdown_copy_checks,
   codex_markdown_copy_render_table_checks,
   codex_markdown_stream_migration_motion_checks,
   codex_multi_agents_named_lookup_oss_checks,
   codex_pager_permission_reactive_resume_footer_checks,
   codex_resume_hint_progress_transcript_checks,
   codex_resume_density_navigation_checks,
   codex_resume_transcript_activity_agent_center_checks.
   Residual is 1,794.
   Body round thirty-six (completeness deepening round
   thirty-five): 350 more (app agent_center navigation..
   loaded_threads thread_spawn_source) moved to semantic
   1:1 bodies; production fixes in plugin remote-section
   error classification and marketplace add-source
   resolution, agent picker Unicode trim / raw agent_path
   label, overview usage group sums and char-counted
   preview truncation.  Modules
   codex_agent_center_navigation_overview_actions_checks,
   codex_overview_discovery_pins_preload_checks,
   codex_overview_rows_details_refresh_checks,
   codex_overview_grouping_command_usage_checks,
   codex_event_targets_requests_background_cloud_checks,
   codex_config_panel_persistence_connector_daemon_checks,
   codex_dots_automation_directory_checks,
   codex_dots_reader_reply_history_checks,
   codex_dots_reply_empty_history_input_checks.
   Residual is 1,444.
   Body round thirty-seven (completeness deepening round
   thirty-six): 350 more (app loaded_threads subagent
   tree..app/tests open_agent_picker terminal read
   errors) moved to semantic 1:1 bodies; production
   fixes in recap excerpt UTF-8 boundaries and budgeted
   recap history, right-click paste status guard order,
   side-return ctrl-c/ctrl-d shortcut, plugin mention
   eligibility/description in app_state.  Modules
   codex_loaded_welcome_native_owned_browsing_input_checks,
   codex_owned_transcript_details_search_scroll_checks,
   codex_pending_replay_plugin_provider_checks,
   codex_recap_history_caps_deadline_checks,
   codex_recap_remote_resize_reply_paste_safety_checks,
   codex_session_side_sidebar_document_checks,
   codex_sidebar_files_startup_statusline_resume_checks,
   codex_test_support_app_replay_checks,
   codex_app_replay_agent_picker_checks.
   Residual is 1,094.
   Body round thirty-eight (completeness deepening
   round thirty-seven): 350 more (app/tests
   open_agent_picker loaded threads..key_chords
   show_passive_sidebar) moved to semantic 1:1
   bodies; production fixes in
   closed_agent_return_target guard order and
   side_fork_config Unicode trim.  Modules
   codex_agent_picker_memory_guardian_approval_checks,
   codex_inactive_approval_side_fork_discard_checks,
   codex_goal_reflow_feedback_turn_race_checks,
   codex_backtrack_resume_cyber_reconnect_checks,
   codex_reconnect_navigation_backend_banner_checks,
   codex_banner_recovery_backend_ownership_exit_checks,
   codex_background_exit_task_defaults_buffered_replay_checks,
   codex_cloud_rows_config_connector_width_disconnect_checks,
   codex_disconnect_fork_sparkle_history_hydration_checks.
   Residual is 744.
   Body round thirty-nine (completeness deepening
   round thirty-eight): final 744 (app/tests key_chords
   RUSSIAN_CTRL_C..warnings_tests, the whole remaining
   realtime tail 120 + new_session registry 624) moved
   to semantic 1:1 bodies; tui inline-test residual
   cleared to zero.  Modules
   codex_key_chords_layout_vim_sidebar_checks,
   codex_local_command_mcp_model_catalog_checks,
   codex_new_session_pagination_patch_permission_checks,
   codex_plugin_projectless_rate_limits_realtime_checks,
   codex_reasoning_recap_safety_buffering_saved_chat_checks,
   codex_session_lifecycle_cloud_recovery_question_checks,
   codex_session_lifecycle_resume_archive_pagination_checks,
   codex_side_chat_sidebar_startup_checks,
   codex_startup_defaults_warnings_transcript_turn_checks,
   codex_unavailable_verification_view_routing_thread_events_checks,
   codex_thread_goal_title_export_verification_warnings_checks.
   Residual is 0.
   ococ overlap: registry only, no replacement. *)

let upstream_rs_files = 1529
let upstream_non_rs_files = 1789
let upstream_declarations = 25710
let declarations_name_present_before = 12060
let declarations_body_implemented_after_registry = 13650
let declarations_registered_residual = 0
let declarations_unregistered = 0

(* Residual by kind after body rounds (13650 implemented):
   fn 0, const 0, struct 0, enum 0, mod 0, type 0,
   static 0, trait 0. *)
let residual_kinds =
  [ ("fn", 0); ("const", 0); ("struct", 0);
    ("enum", 0); ("mod", 0); ("type", 0);
    ("static", 0); ("trait", 0) ]

let residual_modules =
  [ ("codex_transcription_residual_root_activation_key_guard_to_keymap", 0);
    ("codex_transcription_residual_root_keymap_setup_to_resume_picker", 0);
    ("codex_transcription_residual_root_resume_picker_color_tests_to_update_prompt", 0);
    ("codex_transcription_residual_root_update_versions_to_wrapping_reuse_tests", 0);
    ("codex_transcription_residual_bottom_pane_action_required_to_chat_composer", 0);
    ("codex_transcription_residual_bottom_pane_chat_composer_to_mod", 0);
    ("codex_transcription_residual_bottom_pane_multi_select_picker_to_title_setup", 0);
    ("codex_transcription_residual_bottom_pane_unified_exec_footer_to_warnings_view_tests", 0);
    ("codex_transcription_residual_app_account_status_to_rate_limit_refresh", 0);
    ("codex_transcription_residual_app_realtime_delivery_to_navigation_reconnect_tests", 0);
    ("codex_transcription_residual_app_new_session_tests_to_warnings_tests", 0);
    ("codex_transcription_residual_chatwidget_clipboard_to_composer_submission", 0);
    ("codex_transcription_residual_chatwidget_computer_activity_tests_to_slash_commands", 0);
    ("codex_transcription_residual_chatwidget_sparkle_submission_tests_to_worktree_picker", 0);
    ("codex_transcription_residual_transcript_history", 0);
    ("codex_transcription_residual_analytics_status", 0);
    ("codex_transcription_residual_terminal_render", 0);
    ("codex_transcription_residual_onboarding_keymap", 0);
    ("codex_transcription_residual_streaming_markdown", 0);
    ("codex_transcription_residual_session_backend", 0) ]

let registered_residual_total =
  List.fold_left (fun acc (_, n) -> acc + n) 0 residual_modules

let live_residual_total =
  Codex_transcription_residual_root_activation_key_guard_to_keymap.entry_count
  + Codex_transcription_residual_root_keymap_setup_to_resume_picker.entry_count
  + Codex_transcription_residual_root_resume_picker_color_tests_to_update_prompt.entry_count
  + Codex_transcription_residual_root_update_versions_to_wrapping_reuse_tests.entry_count
  + Codex_transcription_residual_bottom_pane_action_required_to_chat_composer.entry_count
  + Codex_transcription_residual_bottom_pane_chat_composer_to_mod.entry_count
  + Codex_transcription_residual_bottom_pane_multi_select_picker_to_title_setup.entry_count
  + Codex_transcription_residual_bottom_pane_unified_exec_footer_to_warnings_view_tests.entry_count
  + Codex_transcription_residual_app_account_status_to_rate_limit_refresh.entry_count
  + Codex_transcription_residual_app_realtime_delivery_to_navigation_reconnect_tests.entry_count
  + Codex_transcription_residual_app_new_session_tests_to_warnings_tests.entry_count
  + Codex_transcription_residual_chatwidget_clipboard_to_composer_submission.entry_count
  + Codex_transcription_residual_chatwidget_computer_activity_tests_to_slash_commands.entry_count
  + Codex_transcription_residual_chatwidget_sparkle_submission_tests_to_worktree_picker.entry_count
  + Codex_transcription_residual_transcript_history.entry_count
  + Codex_transcription_residual_analytics_status.entry_count
  + Codex_transcription_residual_terminal_render.entry_count
  + Codex_transcription_residual_onboarding_keymap.entry_count
  + Codex_transcription_residual_streaming_markdown.entry_count
  + Codex_transcription_residual_session_backend.entry_count

let snapshots_assets_total =
  Codex_transcription_residual_snapshots_assets.asset_count

let registry_pins_hold =
  declarations_name_present_before
  + declarations_body_implemented_after_registry
  + declarations_registered_residual
  = upstream_declarations
  && registered_residual_total
     = declarations_registered_residual
  && live_residual_total = declarations_registered_residual
  && snapshots_assets_total = upstream_non_rs_files
  && declarations_unregistered = 0
  && List.fold_left (fun acc (_, n) -> acc + n) 0
       residual_kinds
     = declarations_registered_residual
