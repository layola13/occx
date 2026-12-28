(* ChatWidget rendering/approval checks: body transcription. Upstream:
   src/chatwidget/rendering_tests.rs (18),
   src/chatwidget/tests.rs (5),
   src/chatwidget/tests/approval_requests.rs (10),
   src/chatwidget/tests/backend_banners_tests.rs (13) at 52baeae
   (46 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   owned rendering/bottom-pane presentation, the chatwidget test
   module tree and snapshot/goal-draft helpers, approval requests
   and backend banners.
   Inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream.
   ococ overlap: mini/tui_input/tui_dialog shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/chatwidget/rendering_tests.rs ---- *)

(* src/chatwidget/rendering_tests.rs:9 *)
type counting_history_cell = {
  desired_height_calls : int ref;
  display_lines_calls : int ref;
  desired_height : int;
  line_count : int;
  stable_height : bool;
}

let make_counting_history_cell ~desired_height_calls
    ~display_lines_calls ~desired_height ~line_count ~stable_height =
  { desired_height_calls; display_lines_calls; desired_height;
    line_count; stable_height }

(* src/chatwidget/rendering_tests.rs:39 *)
let widget_with_counting_cell () =
  scenario
    [ Setup "let (mut widget, _sender, _events, _operations) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let desired_height_calls = Arc::new(AtomicUsize::new(0));";
      Setup "let display_lines_calls = Arc::new(AtomicUsize::new(0));";
      Act "widget.transcript.active_cell = \
       Some(Box::new(CountingHistoryCell { desired_height_calls: \
       Arc::clone(&desired_height_calls), display_lines_calls: A..." ]

(* src/chatwidget/rendering_tests.rs:57 *)
let render_frame () =
  scenario
    [ Setup "let renderable = widget.as_renderable();";
      Setup "let height = renderable.desired_height(width);";
      Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "renderable.render(area, &mut buffer);";
      Act "buffer" ]

(* src/chatwidget/rendering_tests.rs:79 *)
let owned_bottom_pane_preserves_draft_cursor_and_read_only_notice () =
  scenario
    [ Setup "let (mut widget, _sender, _events, _operations) = \
       make_chatwidget_manual_with_sender().await;";
      Act "widget.handle_paste(\"draft stays here\".to_string());";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 8, /*width*/ 60, \
       /*height*/ 8, );";
      Setup "let render_bottom = |widget: &ChatWidget| { let bottom = \
       widget.bottom_pane_renderable(crate::bottom_pane::ComposerRe \
       nderOptions { command_popup_pl..." ]

(* src/chatwidget/rendering_tests.rs:113 *)
type presentation_cell = { presentation_text : string }

let make_presentation_cell presentation_text = { presentation_text }

(* HistoryCell: display "compact {text}", raw "raw {text}",
   transcript "detailed {text}" *)
let presentation_cell_line kind text = kind ^ " " ^ text

(* src/chatwidget/rendering_tests.rs:130 *)
let owned_live_history_keeps_all_sources_in_each_presentation () =
  scenario
    [ Setup "let (mut widget, _sender, _events, _operations) = \
       make_chatwidget_manual_with_sender().await;";
      Act "widget.transcript.active_cell = \
       Some(Box::new(PresentationCell(\"active\")));";
      Act "widget.realtime_conversation.live_transcript_cell = \
       Some(Box::new(PresentationCell(\"voice\")));";
      Act "widget.pending_rate_limit_reset_hint = \
       Some(history_cell::PlainHistoryCell::new(vec![ \"rate limit \
       hint\".into(), ]));";
      Setup "let text = |lines: Option<Vec<HyperlinkLine>>| { lines \
       .unwrap_or_default() .into_iter() .map(|line| \
       line.line.to_string()) .collect::<Vec<_>>() .j...";
      Snapshot "insta::assert_snapshot!(format!(\"{compact}\\n---\\n{raw}\\n \
       ---\\n{detailed}\"), @\" compact active ... - detailed active \
       detailed voice rate limit hint \");";
      Act "widget.realtime_conversation = Default::default();";
      Act "crate::chatwidget::realtime::tests::activate_voice_for_threa \
       d(&mut widget, ThreadId::new());";
      Act "widget.realtime_conversation.pending_history_cells.extend([ \
       Box::new(PresentationCell(\"deferred first\")) as Box<dyn \
       HistoryCell>, Box::new(Presenta...";
      Act "widget.on_realtime_transcript_delta(\"assistant\".into(), \
       \"assistant \".into());";
      Act "for latest_speaker in [\"assistant\", \"user\"] { ... }" ]

(* src/chatwidget/rendering_tests.rs:232 *)
let external_writer_view_shows_notice_instead_of_composer () =
  scenario
    [ Setup "let (mut widget, _sender, _events, _operations) = \
       make_chatwidget_manual_with_sender().await;";
      Act "widget.show_external_writer_thread();";
      Setup "let frame = crate::terminal_palette::with_test_default_colors( \
       crate::terminal_probe::DefaultColors { fg: (230, 230, 230), \
       bg: (20, 20, 20)," ]

(* src/chatwidget/rendering_tests.rs:268 *)
let external_writer_fork_progress_restores_the_previous_view () =
  scenario
    [ Setup "let (mut widget, _sender, _events, _operations) = \
       make_chatwidget_manual_with_sender().await;";
      Act "for locked in [false, true] { ... }" ]

(* src/chatwidget/rendering_tests.rs:297 *)
let external_writer_notice_uses_current_transcript_shortcut () =
  scenario
    [ Setup "let (mut widget, _sender, _events, _operations) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let mut keymap = crate::keymap::RuntimeKeymap::defaults();";
      Act "keymap.app.open_transcript = \
       vec![crate::key_hint::ctrl(KeyCode::Char('k'))];";
      Act "widget.bottom_pane.set_keymap_bindings(&keymap);";
      Act "widget.show_external_writer_thread();";
      Check "assert!(contains_text( &render_frame(&widget, /*width*/ 80), \
       \"⌃k transcript\" ));" ]

(* src/chatwidget/rendering_tests.rs:311 *)
let active_transcript_preserves_clipped_markdown_hyperlinks () =
  scenario
    [ Setup "let cell = history_cell::AgentMarkdownCell::new( \"Earlier \
       content\\n\\n[OSC8 label](https://example.com/)\".to_string(), \
       std::path::Path::new(\"/tmp\"), );";
      Setup "let renderable = TranscriptAreaRenderable { bidi_layout: \
       false, child: &cell, top: 1, right: 2, persistent_layout: \
       None, };";
      Setup "let area = Rect::new( /*x*/ 2, /*y*/ 1, /*width*/ 40, \
       /*height*/ 3, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "renderable.render(area, &mut buffer);";
      Setup "let linked_text = buffer .content .iter() \
       .map(ratatui::buffer::Cell::symbol) .filter(|symbol| \
       symbol.starts_with(\"\\x1b]8;;https://example.com/\\x07...";
      Check "assert_eq!(linked_text, \"OSC8 labelhttps://example.com/\");";
      Setup "let visible_rows = buffer .content \
       .chunks(usize::from(area.width)) .map(|row| { row.iter() \
       .map(|cell| crate::terminal_hyperlinks::strip_osc8(cell..." ]

(* src/chatwidget/rendering_tests.rs:381 *)
let initial_session_header_starts_at_the_top_of_the_viewport () =
  scenario
    [ Setup "let (mut widget, _sender, _events, _operations) = \
       make_chatwidget_manual_with_sender().await;";
      Act "widget.transcript.active_cell = \
       Some(ChatWidget::placeholder_session_header_cell(&widget.con \
       fig));";
      Setup "let frame = render_frame(&widget, /*width*/ 48);";
      Setup "let header = frame .content \
       .chunks(usize::from(frame.area.width)) .take(/*n*/ 3) \
       .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
       .coll..." ]

(* src/chatwidget/rendering_tests.rs:411 *)
let active_cell_layout_reuses_heights_without_freezing_animation () =
  scenario
    [ Setup "let (widget, desired_height_calls, display_lines_calls) = \
       widget_with_counting_cell( /*desired_height*/ 2, \
       /*line_count*/ 2, /*stable_height*/ true...";
      Setup "let first = render_frame(&widget, /*width*/ 80);";
      Setup "let second = render_frame(&widget, /*width*/ 80);";
      Check "assert_eq!(desired_height_calls.load(Ordering::Relaxed), 1);";
      Check "assert_eq!(display_lines_calls.load(Ordering::Relaxed), 2);";
      Check "assert!(contains_text(&first, \"frame 1 row 0\"));";
      Check "assert!(contains_text(&second, \"frame 2 row 0\"));";
      Setup "let cached = widget .transcript .active_cell_layout .get() \
       .expect(\"active-cell layout should be cached\");";
      Check "assert_eq!(cached.desired_height, Some(2));";
      Check "assert_eq!(cached.rendered_height, Some(2));" ]

(* src/chatwidget/rendering_tests.rs:434 *)
let active_cell_layout_preserves_custom_height_and_bottom_scroll () =
  scenario
    [ Setup "let (widget, desired_height_calls, _display_lines_calls) = \
       widget_with_counting_cell( /*desired_height*/ 1, \
       /*line_count*/ 3, /*stable_height*/ tru...";
      Setup "let first = render_frame(&widget, /*width*/ 80);";
      Setup "let second = render_frame(&widget, /*width*/ 80);";
      Setup "let mut transcript = second.clone();";
      Act "transcript.resize(Rect { height: 2, ..second.area" ]

(* src/chatwidget/rendering_tests.rs:467 *)
let active_cell_layout_invalidates_width_revision_mode_theme_and_identity () =
  scenario
    [ Setup "let (mut widget, desired_height_calls, _display_lines_calls) = \
       widget_with_counting_cell( /*desired_height*/ 1, \
       /*line_count*/ 1, /*stable_height*/...";
      Act "render_frame(&widget, /*width*/ 80);";
      Act "render_frame(&widget, /*width*/ 80);";
      Check "assert_eq!(desired_height_calls.load(Ordering::Relaxed), 1);";
      Act "render_frame(&widget, /*width*/ 81);";
      Check "assert_eq!(desired_height_calls.load(Ordering::Relaxed), 2);";
      Check "assert_eq!(desired_height_calls.load(Ordering::Relaxed), 3);";
      Check "assert_eq!(desired_height_calls.load(Ordering::Relaxed), 4);";
      Setup "let mut cached = widget .transcript .active_cell_layout .get() \
       .expect(\"active-cell layout should be cached\");";
      Check "assert_eq!(desired_height_calls.load(Ordering::Relaxed), 5);";
      Act "widget.transcript.active_cell = \
       Some(Box::new(CountingHistoryCell { desired_height_calls: \
       Arc::clone(&replacement_height_calls), display_lines_call..." ]

(* src/chatwidget/rendering_tests.rs:511 *)
let externally_mutable_active_cells_bypass_persistent_layout_cache () =
  scenario
    [ Setup "let (widget, desired_height_calls, display_lines_calls) = \
       widget_with_counting_cell( /*desired_height*/ 2, \
       /*line_count*/ 2, /*stable_height*/ fals...";
      Act "render_frame(&widget, /*width*/ 80);";
      Act "render_frame(&widget, /*width*/ 80);";
      Check "assert_eq!(desired_height_calls.load(Ordering::Relaxed), 2);";
      Check "assert_eq!(display_lines_calls.load(Ordering::Relaxed), 2);";
      Check "assert_eq!(widget.transcript.active_cell_layout.get(), None);" ]

(* src/chatwidget/rendering_tests.rs:526 *)
let removing_active_cell_invalidates_layout_before_reusing_its_identity () =
  scenario
    [ Setup "let (mut widget, desired_height_calls, _display_lines_calls) = \
       widget_with_counting_cell( /*desired_height*/ 2, \
       /*line_count*/ 2, /*stable_height*/...";
      Act "render_frame(&widget, /*width*/ 80);";
      Setup "let revision = widget.transcript.active_cell_revision;";
      Setup "let active_cell = widget .transcript .take_active_cell() \
       .expect(\"active cell should exist\");";
      Check "assert_eq!(widget.transcript.active_cell_layout.get(), None);";
      Act "widget.transcript.active_cell = Some(active_cell);";
      Check "assert_eq!(widget.transcript.active_cell_revision, revision);";
      Act "render_frame(&widget, /*width*/ 80);";
      Check "assert_eq!(desired_height_calls.load(Ordering::Relaxed), 2);" ]

(* src/chatwidget/rendering_tests.rs:548 *)
let external_writer_notice_offers_command_center () =
  scenario
    [ Setup "let (mut widget, _sender, _events, _operations) = \
       make_chatwidget_manual_with_sender().await;";
      Act "widget.show_external_writer_thread();";
      Act "for width in [60, 100] { ... }";
      Setup "let rendered = \
       crate::chatwidget::tests::render_bottom_popup(&widget, width);";
      Snapshot "insta::assert_snapshot!(format!(\"external_writer_command_ce \
       nter_{width}\"), rendered);" ]

(* src/chatwidget/rendering_tests.rs:558 *)
let provider_error_preserves_draft_and_survives_thread_navigation () =
  scenario
    [ Act "use codex_app_server_protocol::ModelProviderError;";
      Setup "let mut snapshots = Vec::new();";
      Act "for (kind, error) in [ ( \"\", \
       ModelProviderError::ModelProviderNotConfigured { \
       model_provider: \"old-provider\".into()," ]

(* ---- src/chatwidget/tests.rs ---- *)

(* Full chatwidget test module tree declared in tests.rs *)
let chatwidget_test_modules =
  [
    ("app_server", "tests/app_server.rs");
    ("approval_requests", "tests/approval_requests.rs");
    ("backend_banners_tests", "tests/backend_banners_tests.rs");
    ("bedrock_catalog_tests", "tests/bedrock_catalog_tests.rs");
    ("cloud_skill_tests", "tests/cloud_skill_tests.rs");
    ("collaboration_catalog_tests", "tests/collaboration_catalog_tests.rs");
    ("compaction_tests", "tests/compaction_tests.rs");
    ("completion_styling", "tests/completion_styling_tests.rs");
    ("composer_submission", "tests/composer_submission.rs");
    ("computer_activity_tests", "tests/computer_activity_tests.rs");
    ("config_errors", "tests/config_errors_tests.rs");
    ("copy_export_picker_tests", "tests/copy_export_picker_tests.rs");
    ("dynamic_activity_tests", "tests/dynamic_activity_tests.rs");
    ("exec_flow", "tests/exec_flow.rs");
    ("gateway_organization_notice_tests", "tests/gateway_organization_notice_tests.rs");
    ("goal_menu", "tests/goal_menu.rs");
    ("goal_validation", "tests/goal_validation.rs");
    ("guardian", "tests/guardian.rs");
    ("helpers", "tests/helpers.rs");
    ("history_projection", "tests/history_projection.rs");
    ("history_replay", "tests/history_replay.rs");
    ("home_cleanup_tests", "tests/home_cleanup_tests.rs");
    ("luna_reserve_usage_tests", "tests/luna_reserve_usage_tests.rs");
    ("mcp_startup", "tests/mcp_startup.rs");
    ("misalignment_policy", "tests/misalignment_policy_tests.rs");
    ("model_display_name_tests", "tests/model_display_name_tests.rs");
    ("model_picker_tests", "tests/model_picker_tests.rs");
    ("permission_picker_tests", "tests/permission_picker_tests.rs");
    ("permission_shortcuts_tests", "tests/permission_shortcuts_tests.rs");
    ("permissions", "tests/permissions.rs");
    ("plan_mode", "tests/plan_mode.rs");
    ("plugin_catalog", "tests/plugin_catalog_tests.rs");
    ("popups_and_settings", "tests/popups_and_settings.rs");
    ("program_status", "tests/program_status.rs");
    ("rate_limit_recovery_tests", "tests/rate_limit_recovery_tests.rs");
    ("reasoning_status_tests", "tests/reasoning_status_tests.rs");
    ("replay_render_tests", "tests/replay_render_tests.rs");
    ("review_mode", "tests/review_mode.rs");
    ("review_picker_tests", "tests/review_picker_tests.rs");
    ("session_model_selection_tests", "tests/session_model_selection_tests.rs");
    ("side", "tests/side.rs");
    ("skills_summary_tests", "tests/skills_summary_tests.rs");
    ("slash_commands", "tests/slash_commands.rs");
    ("sparkle_submission_tests", "tests/sparkle_submission_tests.rs");
    ("startup_submission_tests", "tests/startup_submission_tests.rs");
    ("status_and_layout", "tests/status_and_layout.rs");
    ("status_command_tests", "tests/status_command_tests.rs");
    ("status_surface_command_tests", "tests/status_surface_command_tests.rs");
    ("status_surface_previews", "tests/status_surface_previews.rs");
    ("statusline_state", "tests/statusline_state_tests.rs");
    ("subagent_activity", "tests/subagent_activity_tests.rs");
    ("terminal_program_status", "tests/terminal_program_status.rs");
    ("terminal_title", "tests/terminal_title.rs");
    ("tool_activity_tests", "tests/tool_activity_tests.rs");
    ("usage", "tests/usage.rs");
    ("worktree_picker", "tests/worktree_picker_tests.rs");
    ("questions_tests", "tests/questions_tests.rs");
    ("question_turn_end_tests", "tests/question_turn_end_tests.rs");
    ("list_spacing_tests", "tests/list_spacing_tests.rs");
    ("question_notifications_tests", "tests/question_notifications_tests.rs");
    ("security_setup_tests", "tests/security_setup_tests.rs");
    ("quick_dials_tests", "tests/quick_dials_tests.rs") ]

(* src/chatwidget/tests.rs:179 *)
let chatwidget_snapshot_dir () =
  scenario
    [ Setup "let snapshot_file = codex_utils_cargo_bin::find_resource!( \
       \"src/chatwidget/snapshots/codex_tui__chatwidget__tests__cha \
       twidget_tall.snap\" ) .expect(...";
      Act "snapshot_file .parent() .unwrap_or_else(|| panic!(\"snapshot \
       file has no parent: {}\", snapshot_file.display())) \
       .to_path_buf()" ]

(* src/chatwidget/tests.rs:213 *)
let next_goal_draft () =
  scenario
    [ Act "loop { ... }";
      Setup "let event = rx.try_recv().expect(\"expected goal draft \
       event\");";
      Act "if let AppEvent::SetThreadGoalDraft { ... }";
      Act "thread_id, draft, ..";
      Act "= event { assert_eq!(thread_id, expected_thread_id); return \
       draft; }" ]

(* src/chatwidget/tests.rs:242 *)
let completion_styling_module =
  "#[path = \"tests/completion_styling_tests.rs\"] mod completion_styling;"

(* src/chatwidget/tests.rs:247 *)
let config_errors_module =
  "#[path = \"tests/config_errors_tests.rs\"] mod config_errors;"

(* src/chatwidget/tests.rs:311 *)
let subagent_activity_module =
  "#[path = \"tests/subagent_activity_tests.rs\"] mod subagent_activity;"

(* ---- src/chatwidget/tests/approval_requests.rs ---- *)

(* src/chatwidget/tests/approval_requests.rs:8 *)
let exec_approval_emits_proposed_command_and_decision_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "// Trigger an exec approval request with a short, single-line \
       command. let ev = ExecApprovalRequestEvent { kind: \
       Default::default(), call_id: \"call...";
      Act "handle_exec_approval_request(&mut chat, \"sub-short\", ev);";
      Setup "let proposed_cells = drain_insert_history(&mut rx);";
      Check "assert!( proposed_cells.is_empty(), \"expected approval \
       request to render via modal without emitting history cells\" \
       );";
      Setup "let mut buf = ratatui::buffer::Buffer::empty(area);";
      Act "chat.render(area, &mut buf);";
      Snapshot "assert_snapshot!(\"exec_approval_modal_exec\", \
       format!(\"{buf:?}\"));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
       KeyModifiers::NONE));";
      Setup "let decision = drain_insert_history(&mut rx) .pop() \
       .expect(\"expected decision cell in history\");";
      Snapshot "assert_snapshot!( \
       \"exec_approval_history_decision_approved_short\", \
       lines_to_single_string(&decision) );" ]

(* src/chatwidget/tests/approval_requests.rs:53 *)
let app_server_exec_approval_request_splits_shell_wrapped_command () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let script = r#\"python3 -c 'print(\"Hello, world!\")'\"#;";
      Setup "let request = exec_approval_request_from_params( \
       AppServerCommandExecutionRequestApprovalParams { kind: \
       Default::default(), thread_id: \"thread-1\".t..." ]

(* src/chatwidget/tests/approval_requests.rs:98 *)
let app_server_write_stdin_approval_renders_terminal_input () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let event = exec_approval_request_from_params( \
       AppServerCommandExecutionRequestApprovalParams { kind: \
       codex_app_server_protocol::CommandExecutionAp..." ]

(* src/chatwidget/tests/approval_requests.rs:138 *)
let app_server_exec_approval_request_preserves_permissions_context () =
  scenario
    [ Setup "let read_path = \
       AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\" \
       /tmp/read-only\"))) .expect(\"absolute read path\");";
      Setup "let write_path = \
       AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\" \
       /tmp/write\"))) .expect(\"absolute write path\");";
      Setup "let read_api_path = \
       LegacyAppPathString::from_abs_path(&read_path);";
      Setup "let write_api_path = \
       LegacyAppPathString::from_abs_path(&write_path);";
      Setup "let request = exec_approval_request_from_params( \
       AppServerCommandExecutionRequestApprovalParams { kind: \
       Default::default(), thread_id: \"thread-1\".t..." ]

(* src/chatwidget/tests/approval_requests.rs:204 *)
let network_exec_approval_history_describes_session_host_allowance () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request = exec_approval_request_from_params( \
       AppServerCommandExecutionRequestApprovalParams { kind: \
       Default::default(), thread_id: \"thread-1\".t..." ]

(* src/chatwidget/tests/approval_requests.rs:251 *)
let network_exec_approval_history_describes_one_time_host_allowance () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request = exec_approval_request_from_params( \
       AppServerCommandExecutionRequestApprovalParams { kind: \
       Default::default(), thread_id: \"thread-1\".t..." ]

(* src/chatwidget/tests/approval_requests.rs:294 *)
let network_exec_approval_history_describes_canceled_host_request () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let request = exec_approval_request_from_params( \
       AppServerCommandExecutionRequestApprovalParams { kind: \
       Default::default(), thread_id: \"thread-1\".t..." ]

(* src/chatwidget/tests/approval_requests.rs:337 *)
let app_server_request_permissions_preserves_file_system_permissions () =
  scenario
    [ Setup "let read_path = \
       AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\" \
       /tmp/read-only\"))) .expect(\"absolute read path\");";
      Setup "let write_path = \
       AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\" \
       /tmp/write\"))) .expect(\"absolute write path\");";
      Setup "let read_api_path = \
       LegacyAppPathString::from_abs_path(&read_path);";
      Setup "let write_api_path = \
       LegacyAppPathString::from_abs_path(&write_path);";
      Setup "let cwd = \
       AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\" \
       /tmp\"))).expect(\"absolute cwd\");";
      Setup "let thread_id = codex_protocol::ThreadId::new();";
      Setup "let params = AppServerPermissionsRequestApprovalParams { \
       thread_id: thread_id.to_string(), turn_id: \
       \"turn-1\".to_string(), item_id: \"item-1\".to_stri..." ]

(* src/chatwidget/tests/approval_requests.rs:396 *)
let exec_approval_uses_approval_id_when_present () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_exec_approval_request( &mut chat, \"sub-short\", \
       ExecApprovalRequestEvent { kind: Default::default(), call_id: \
       \"call-parent\".into(), approval_..." ]

(* src/chatwidget/tests/approval_requests.rs:443 *)
let exec_approval_decision_truncates_multiline_and_long_commands () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let ev_multi = ExecApprovalRequestEvent { kind: \
       Default::default(), call_id: \"call-multi\".into(), \
       approval_id: Some(\"call-multi\".into()), turn_id:...";
      Act "handle_exec_approval_request(&mut chat, \"sub-multi\", \
       ev_multi);";
      Setup "let proposed_multi = drain_insert_history(&mut rx);";
      Check "assert!( proposed_multi.is_empty(), \"expected multiline \
       approval request to render via modal without emitting history \
       cells\" );";
      Act "saw_first_line = true;";
      Act "break;";
      Check "assert!( saw_first_line, \"expected modal to show first line \
       of multiline snippet\" );";
      Snapshot "assert_snapshot!( \
       \"exec_approval_history_decision_aborted_multiline\", \
       lines_to_single_string(&aborted_multi) );";
      Check "assert!( proposed_long.is_empty(), \"expected long approval \
       request to avoid emitting history cells before decision\" );";
      Snapshot "assert_snapshot!( \
       \"exec_approval_history_decision_aborted_long\", \
       lines_to_single_string(&aborted_long) );" ]

(* ---- src/chatwidget/tests/backend_banners_tests.rs ---- *)

(* src/chatwidget/tests/backend_banners_tests.rs:6 *)
let banner_response () =
  scenario
    [ Setup "let mut banner = json!({ \"banner_type\": \
       \"selected_model_limit\", \"model_slug\": \"test-model-a\", \
       \"title\": \"Selected model usage exhausted\", \"descripti..." ]

(* src/chatwidget/tests/backend_banners_tests.rs:29 *)
let backend_banner_presentation_and_cta_do_not_imply_recovery () =
  scenario
    [ Act "for presentation in [None, Some(\"inline\"), \
       Some(\"dismissible\")] { ... }" ]

(* src/chatwidget/tests/backend_banners_tests.rs:105 *)
let backend_banner_zero_actions_preserve_guidance_and_composer_input () =
  scenario
    [ Act "for presentation in [None, Some(\"inline\"), \
       Some(\"dismissible\")] { ... }" ]

(* src/chatwidget/tests/backend_banners_tests.rs:142 *)
let backend_banner_dismissal_tracks_occurrence_not_copy_or_model () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Setup "let mut response = banner_response(Some(\"dismissible\"), \
       json!([]));";
      Act "chat.update_backend_banner(&response);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Selected model usage exhausted\"));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Updated backend copy\"));";
      Act "response.rate_limit_upsell.as_mut().unwrap()[\"reset_at\"] = \
       json!(2000000000);";
      Act "chat.update_backend_banner(&response);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Updated backend copy\"));";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Updated backend copy\"));" ]

(* src/chatwidget/tests/backend_banners_tests.rs:165 *)
let backend_banner_occurrence_uses_explicit_or_legacy_source_model () =
  scenario
    [ Act "for explicit_source in [false, true] { ... }";
      Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Setup "let mut response = banner_response(Some(\"dismissible\"), \
       json!([]));";
      Act "if explicit_source { ... }";
      Act "response.rate_limit_upsell.as_mut().unwrap()[\"blocked_model \
       _slug\"] = json!(\"test-model-a\");";
      Check "assert!( render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Selected model usage exhausted\") );";
      Act "chat.handle_key_event(KeyEvent::new(KeyCode::Esc, \
       KeyModifiers::NONE));";
      Act "response.rate_limit_upsell.as_mut().unwrap()[\"model_slug\"] = \
       json!(\"test-model-b\");";
      Act "chat.update_backend_banner(&response);";
      Act "chat.set_model(\"test-model-b\");";
      Check "assert_eq!( render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Selected model usage exhausted\"), \
       !explicit_source );" ]

(* src/chatwidget/tests/backend_banners_tests.rs:189 *)
let backend_banner_turn_on_another_model_preserves_hidden_occurrence () =
  scenario
    [ Setup "let (mut chat, _rx, mut ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.update_backend_banner(&banner_response(Some(\"dismissib \
       le\"), json!([])));";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Selected model usage exhausted\"));";
      Act "chat.set_model(\"test-model-b\");";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Selected model usage exhausted\"));";
      Act "chat.submit_user_message(UserMessage::from(\"hello\"));";
      Check "assert!( ops.try_recv() .is_ok_and(|op| matches!(op, \
       Op::UserTurn { .." ]

(* src/chatwidget/tests/backend_banners_tests.rs:208 *)
let backend_banner_restores_only_programmatically_displaced_switch_prompt () =
  scenario
    [ Act "for user_dismissed in [false, true] { ... }";
      Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Act "chat.on_rate_limit_snapshot(Some(snapshot(/*percent*/ 95.0)));";
      Act "chat.maybe_show_pending_rate_limit_prompt();";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       90).contains(\"Approaching rate limits\"));";
      Setup "let mut response = banner_response(Some(\"inline\"), \
       json!([]));";
      Act "response.rate_limit_upsell.as_mut().unwrap()[\"model_slug\"] = \
       json!(\"gpt-5\");";
      Act "chat.update_backend_banner(&response);";
      Check "assert!( render_bottom_popup(&chat, /*width*/ \
       90).contains(\"Selected model usage exhausted\") );";
      Check "assert_eq!( render_bottom_popup(&chat, /*width*/ \
       90).contains(\"Approaching rate limits\"), !user_dismissed );" ]

(* src/chatwidget/tests/backend_banners_tests.rs:234 *)
let owner_notification_completion_cannot_cross_account_change () =
  scenario
    [ Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let previous = chat \
       .start_add_credits_nudge_email_request(AddCreditsNudgeCredit \
       Type::Credits) .expect(\"start previous account request\");";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       /*plan_type*/ None, /*has_chatgpt_account*/ true, \
       /*has_codex_backend_auth*/ true, );";
      Setup "let current = chat \
       .start_add_credits_nudge_email_request(AddCreditsNudgeCredit \
       Type::UsageLimit) .expect(\"new account must be actionable\");";
      Act "drain_insert_history(&mut rx);";
      Act "chat.finish_add_credits_nudge_email_request(previous, \
       Ok(AddCreditsNudgeEmailStatus::Sent));";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!( \
       chat.start_add_credits_nudge_email_request(AddCreditsNudgeCr \
       editType::UsageLimit) .is_none() );";
      Act "chat.finish_add_credits_nudge_email_request(current, \
       Ok(AddCreditsNudgeEmailStatus::Sent));";
      Setup "let rendered = drain_insert_history(&mut rx) .into_iter() \
       .map(|lines| lines_to_single_string(&lines)) \
       .collect::<String>();";
      Snapshot "insta::assert_snapshot!(\"owner_notification_after_account_c \
       hange\", rendered);" ]

(* src/chatwidget/tests/backend_banners_tests.rs:262 *)
let backend_banner_new_turn_dismisses_only_shown_dismissible_content () =
  scenario
    [ Act "for (presentation, show_before_submit) in [ (None, true), \
       (Some(\"inline\"), true), (Some(\"dismissible\"), true), \
       (Some(\"dismissible\"), false), ] { ... }" ]

(* src/chatwidget/tests/backend_banners_tests.rs:292 *)
let backend_banner_invalid_content_and_absence_restore_fallback () =
  scenario
    [ Act "for replacement in [ serde_json::Value::Null, \
       json!({\"presentation\":\"future_mode\"" ]

(* src/chatwidget/tests/backend_banners_tests.rs:322 *)
let backend_banner_fallback_candidates_and_notice_follow_selected_model () =
  scenario
    [ Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Act "chat.has_chatgpt_account = true;";
      Setup "let template = \
       chat.model_catalog.try_list_models().unwrap()[0].clone();";
      Setup "let models = [\"hidden-model\", \"test-model-b\", \
       \"test-model-c\"].map(|model| ModelPreset { model: \
       model.into(), show_in_picker: model != \"hidden-model..." ]

(* src/chatwidget/tests/backend_banners_tests.rs:373 *)
let backend_banner_sparse_updates_preserve_visible_and_dismissed_occurrences () =
  scenario
    [ Act "for dismiss in [false, true] { ... }";
      Setup "let (mut chat, _events, _ops) = \
       make_chatwidget_manual(Some(\"test-model-a\")).await;";
      Act "chat.update_backend_banner(&banner_response(Some(\"dismissib \
       le\"), json!([])));";
      Check "assert!( render_bottom_popup(&chat, /*width*/ \
       70).contains(\"Selected model usage exhausted\") );";
      Act "if dismiss { ... }";
      Setup "let before = render_bottom_popup(&chat, /*width*/ 70);";
      Act "chat.on_rolling_rate_limit_snapshot(snapshot(/*percent*/ \
       60.0));";
      Check "assert_eq!(render_bottom_popup(&chat, /*width*/ 70), before);";
      Act "// A model-scoped banner can coexist with an absent aggregate \
       reached type. let mut exhausted = snapshot(/*percent*/ 100.0);";
      Act "exhausted.rate_limit_reached_type = \
       Some(RateLimitReachedType::WorkspaceMemberCreditsDepleted);";
      Check "assert_eq!(render_bottom_popup(&chat, /*width*/ 70), before);" ]

(* src/chatwidget/tests/backend_banners_tests.rs:396 *)
let backend_banner_changed_remedy_keeps_fallback_until_applicable_replacement () =
  scenario
    [ Act "for rolling_update in [false, true] { ... }" ]

let all_scenarios =
  [ widget_with_counting_cell ();
    render_frame ();
    owned_bottom_pane_preserves_draft_cursor_and_read_only_notice ();
    owned_live_history_keeps_all_sources_in_each_presentation ();
    external_writer_view_shows_notice_instead_of_composer ();
    external_writer_fork_progress_restores_the_previous_view ();
    external_writer_notice_uses_current_transcript_shortcut ();
    active_transcript_preserves_clipped_markdown_hyperlinks ();
    initial_session_header_starts_at_the_top_of_the_viewport ();
    active_cell_layout_reuses_heights_without_freezing_animation ();
    active_cell_layout_preserves_custom_height_and_bottom_scroll ();
    active_cell_layout_invalidates_width_revision_mode_theme_and_identity ();
    externally_mutable_active_cells_bypass_persistent_layout_cache ();
    removing_active_cell_invalidates_layout_before_reusing_its_identity ();
    external_writer_notice_offers_command_center ();
    provider_error_preserves_draft_and_survives_thread_navigation ();
    chatwidget_snapshot_dir ();
    next_goal_draft ();
    exec_approval_emits_proposed_command_and_decision_history ();
    app_server_exec_approval_request_splits_shell_wrapped_command ();
    app_server_write_stdin_approval_renders_terminal_input ();
    app_server_exec_approval_request_preserves_permissions_context ();
    network_exec_approval_history_describes_session_host_allowance ();
    network_exec_approval_history_describes_one_time_host_allowance ();
    network_exec_approval_history_describes_canceled_host_request ();
    app_server_request_permissions_preserves_file_system_permissions ();
    exec_approval_uses_approval_id_when_present ();
    exec_approval_decision_truncates_multiline_and_long_commands ();
    banner_response ();
    backend_banner_presentation_and_cta_do_not_imply_recovery ();
    backend_banner_zero_actions_preserve_guidance_and_composer_input ();
    backend_banner_dismissal_tracks_occurrence_not_copy_or_model ();
    backend_banner_occurrence_uses_explicit_or_legacy_source_model ();
    backend_banner_turn_on_another_model_preserves_hidden_occurrence ();
    backend_banner_restores_only_programmatically_displaced_switch_prompt ();
    owner_notification_completion_cannot_cross_account_change ();
    backend_banner_new_turn_dismisses_only_shown_dismissible_content ();
    backend_banner_invalid_content_and_absence_restore_fallback ();
    backend_banner_fallback_candidates_and_notice_follow_selected_model ();
    backend_banner_sparse_updates_preserve_visible_and_dismissed_occurrences ();
    backend_banner_changed_remedy_keeps_fallback_until_applicable_replacement () ]
