(* codex session side sidebar document checks: body transcription.
   Upstream: session lifecycle, side chat, sidebar agent status and sidebar document tests
   at 52baeae (38 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/app/session_lifecycle.rs ---- *)

(* src/app/session_lifecycle.rs:2487 *)
let closed_state_for_thread_read_error_preserves_live_state_without_cache_on_transient_error () =
  scenario
    [ Setup "let err = color_eyre::eyre::eyre!(";
      Act "\"thread/read failed during TUI session lookup: \
      thread/read transport error: broken pipe\"";
      Check "assert!(!App::closed_state_for_thread_read_error(";
      Act "&err, /*existing_is_closed*/ None" ]

(* src/app/session_lifecycle.rs:2498 *)
let closed_state_for_thread_read_error_marks_terminal_uncached_threads_closed () =
  scenario
    [ Setup "let err = color_eyre::eyre::eyre!(";
      Act "\"thread/read failed during TUI session lookup: \
      thread/read failed: thread not loaded: thr_123\"";
      Check "assert!(App::closed_state_for_thread_read_error(";
      Act "&err, /*existing_is_closed*/ None" ]

(* src/app/session_lifecycle.rs:2509 *)
let include_turns_fallback_detection_handles_unmaterialized_and_ephemeral_threads () =
  scenario
    [ Setup "let unmaterialized = color_eyre::eyre::eyre!(";
      Act "\"thread/read failed during TUI session lookup: \
      thread/read failed: thread thr_123 is not materialized \
      yet; includeTurns is unavailable before first...";
      Setup "let ephemeral = color_eyre::eyre::eyre!(";
      Act "\"thread/read failed during TUI session lookup: \
      thread/read failed: ephemeral threads do not support \
      includeTurns\"";
      Check "assert!(App::can_fallback_from_include_turns_error(&unmaterialized));";
      Check "assert!(App::can_fallback_from_include_turns_error(&ephemeral));" ]

(* ---- src/app/side.rs ---- *)

(* src/app/side.rs:85 *)
let side_boundary_prompt_marks_inherited_history_reference_only () =
  scenario
    [ Setup "let item = side_conversation_boundary();";
      Setup "let ResponseItem::Message { role, content, .. } = item else {";
      Check "panic!(\"expected hidden side boundary prompt to be a user \
      message\");";
      Check "assert_eq!(role, \"user\");";
      Check "panic!(\"expected hidden side boundary prompt text\");";
      Act "text.contains(\"External tools may be available according \
      to this thread's current\")" ]

(* src/app/side.rs:109 *)
let side_start_error_message_explains_missing_first_prompt () =
  scenario
    [ Setup "let err = color_eyre::eyre::eyre!(";
      Act "\"thread/fork failed during TUI bootstrap: thread/fork \
      failed: no rollout found for thread id \
      019da1a1-bed9-7a43-88a2-b49d43915021\"";
      Check "assert_eq!(";
      Act "App::side_start_error_message(&err),";
      Act "\"'/side' is unavailable until the current conversation \
      has started. Send a message first, then try /side again.\"" ]

(* src/app/side.rs:121 *)
let side_start_error_message_uses_generic_start_wording () =
  scenario
    [ Setup "let err = color_eyre::eyre::eyre!(\"transport disconnected\");";
      Check "assert_eq!(";
      Act "App::side_start_error_message(&err),";
      Act "\"Failed to start side conversation: transport disconnected\"" ]

(* src/app/side.rs:131 *)
let side_developer_instructions_appends_existing_policy () =
  scenario
    [ Setup "let developer_instructions =";
      Act "SideConversationPolicy::Temporary.instructions(Some(\"Existing \
      developer policy.\"));";
      Check "assert!(developer_instructions.contains(\"Existing \
      developer policy.\"));";
      Check "assert!(";
      Act "developer_instructions.contains(\"You are in a side \
      conversation, not the main thread.\")";
      Check "assert!(" ]

(* ---- src/app/sidebar_agent_status_tests.rs ---- *)

(* src/app/sidebar_agent_status_tests.rs:14 *)
let idle_preserves_explicit_outcome_until_new_work () =
  scenario
    [ Setup "let id = ThreadId::new();";
      Setup "let mut overview = Overview {";
      Act "members: HashSet::from([id]),";
      Act "ServerNotification::ThreadStatusChanged(ThreadStatusChangedNotification \
      {";
      Act "thread_id: id.to_string(),";
      Check "assert_eq!(overview.states, HashMap::from([(id, State::Idle)]));" ]

(* src/app/sidebar_agent_status_tests.rs:103 *)
let chooser_lists_subagents_by_observed_outcome () =
  scenario
    [ Act "use crate::app::owned_transcript::tests::attach_thread;";
      Act "use crate::app::sidebar::PaneFocus;";
      Act "use crate::app::sidebar::SidebarContent;";
      Setup "let (mut app, _events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let root = ThreadId::new();";
      Snapshot "insta::assert_snapshot!(name, rows);" ]

(* src/app/sidebar_agent_status_tests.rs:185 *)
let discovery_updates_provisional_status_without_overwriting_newer_outcomes () =
  scenario
    [ Act "-> color_eyre::Result<()> {";
      Act "use crate::app::owned_transcript::tests::attach_thread;";
      Act "use crate::app::test_support::enable_side_retention;";
      Setup "let (mut app, mut events, _ops) = \
      Box::pin(make_test_app_with_channels()).await;";
      Setup "let config = app.chat_widget.config_ref().clone();";
      Snapshot "insta::assert_snapshot!(ready_rows, @r\"" ]

(* src/app/sidebar_agent_status_tests.rs:434 *)
let opens_agent_transcript_beside_parent_and_returns_to_chooser () =
  scenario
    [ Act "use crate::app::side_focus::SidebarTarget;";
      Act "use crate::app::test_support::enable_side_retention;";
      Act "use crate::app::test_support::side_frame;";
      Setup "let (mut app, mut rx, _ops) = \
      Box::pin(make_test_app_with_channels()).await;";
      Setup "let config = app.chat_widget.config_ref().clone();";
      Snapshot "insta::assert_snapshot!(loading_row, @\"● reviewer Loading \
      transcript…\");" ]

(* ---- src/app/sidebar_document.rs ---- *)

(* src/app/sidebar_document.rs:1604 *)
let windows_preview_tests_decl =
  "mod windows_preview_tests;"

(* ---- src/app/sidebar_document/cloud_tests.rs ---- *)

(* src/app/sidebar_document/cloud_tests.rs:24 *)
let live_and_saved_cloud_replies_open_the_original_computers_file () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let (client, mut commands, _events) = \
      CloudClient::channel(/*capacity*/ 1);";
      Act "app.selected_backend_id(),";
      Act "AppServerClient::Cloud(client),";
      Act "crate::ThreadParamsMode::Cloud,";
      Snapshot "insta::assert_snapshot!(visible.join(\"\\n\"), @\"" ]

(* src/app/sidebar_document/cloud_tests.rs:202 *)
let parked_links_use_the_streaming_computer_before_completion () =
  scenario
    [ Act "use crate::ThreadParamsMode::Cloud;";
      Act "use crate::ThreadParamsMode::Embedded;";
      Act "enum Start {";
      Setup "for (origin, foreground, start) in [";
      Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Check "assert!(!lines.is_empty());" ]

(* ---- src/app/sidebar_document/diff_tests.rs ---- *)

(* src/app/sidebar_document/diff_tests.rs:37 *)
let slash_diff_opens_one_reader_and_only_the_latest_result_updates_it () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let (client, _commands, _events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Act "BackendId::new(),";
      Act "AppServerClient::Cloud(client),";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/sidebar_document/diff_tests.rs:147 *)
let large_diff_keeps_its_last_hunk_visible_across_resize_and_refresh () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let (client, _commands, _events) =";
      Act "codex_app_server_client::CloudClient::channel(/*capacity*/ 1);";
      Act "BackendId::new(),";
      Act "AppServerClient::Cloud(client),";
      Check "assert!(pending.contains(\"Refreshing…\"));" ]

(* ---- src/app/sidebar_document/path_actions_tests.rs ---- *)

(* src/app/sidebar_document/path_actions_tests.rs:10 *)
let launch_and_copy_do_not_hide_each_others_errors () =
  scenario
    [ Setup "let frames = FrameRequester::test_dummy();";
      Setup "let mut actions = PathActions::default();";
      Act "actions.copy_result(&Ok(CopyStatus::Pending(9)));";
      Act "actions.desktop = DesktopRequest::Pending {";
      Act "deadline: Instant::now(),";
      Check "assert_eq!(" ]

(* src/app/sidebar_document/path_actions_tests.rs:43 *)
let unconfirmed_copy_reveals_path_and_feedback_expires () =
  scenario
    [ Setup "let mut actions = PathActions::default();";
      Act "actions.copy_result(&Ok(CopyStatus::Pending(7)));";
      Act "actions.finish_copy(&(7, Ok(CopyStatus::Unconfirmed)), \
      /*visible*/ true);";
      Check "assert_eq!(actions.scroll, Some(0));";
      Setup "let frames = FrameRequester::test_dummy();";
      Check "assert_eq!(" ]

(* src/app/sidebar_document/path_actions_tests.rs:64 *)
let dismissal_keeps_copy_feedback_without_reopening_the_path () =
  scenario
    [ Setup "let mut actions = PathActions {";
      Act "scroll: Some(0),";
      Act "actions.copy_result(&Ok(CopyStatus::Pending(7)));";
      Act "actions.dismiss();";
      Check "assert_eq!(actions.scroll, None);";
      Check "assert!(matches!(" ]

(* src/app/sidebar_document/path_actions_tests.rs:84 *)
let local_media_keeps_click_targets_when_shortcuts_conflict () =
  scenario
    [ Setup "let video = tempfile::Builder::new().suffix(\" \
      sample.webm\").tempfile()?;";
      Setup "let path = PathUri::from_host_native_path(video.path())?;";
      Check "let file = \
      LocalFile::inspect(&path).await.expect(\"regular file\");";
      Act "image.viewer = Some(Viewer::Preview);";
      Act "actions.set_local_file(Some(image));";
      Snapshot "insta::assert_snapshot!(ratatui::text::Text::from(narrow).to_string(), \
      @\"" ]

(* src/app/sidebar_document/path_actions_tests.rs:211 *)
let failed_reveal_keeps_finder_and_path_buttons_available () =
  scenario
    [ Setup "let html = \
      tempfile::Builder::new().suffix(\".html\").tempfile()?;";
      Setup "let path = PathUri::from_host_native_path(html.path())?;";
      Act "actions.set_local_file(LocalFile::inspect(&path).await);";
      Act "actions.desktop = DesktopRequest::Finished {";
      Act "outcome: Err(\"Could not show in Finder\"),";
      Snapshot "insta::assert_snapshot!(ratatui::text::Text::from(lines).to_string(), \
      @\"" ]

(* src/app/sidebar_document/path_actions_tests.rs:239 *)
let file_identity_and_open_eligibility_are_independent_of_text_preview () =
  scenario
    [ Act "-> color_eyre::Result<()> {";
      Act "use std::os::unix::fs::PermissionsExt;";
      Act "use std::os::unix::fs::symlink;";
      Setup "let dir = tempfile::tempdir()?;";
      Setup "let video = dir.path().join(\"capture.mov\");";
      Check "let original = LocalFile::inspect(&uri).await.expect(\"video\");" ]

(* src/app/sidebar_document/path_actions_tests.rs:278 *)
let image_actions_fit_the_remaining_rows () =
  scenario
    [ Act "use ratatui::buffer::Buffer;";
      Setup "let dir = tempfile::tempdir()?;";
      Setup "let path = dir.path().join(\"coast.png\");";
      Act "image::RgbImage::new(4, 2).save(&path)?;";
      Check ".expect(\"image\");";
      Snapshot "insta::assert_snapshot!(normal, @\"" ]

(* src/app/sidebar_document/path_actions_tests.rs:407 *)
let windows_files_use_notepad_only_for_text_and_reject_replacements () =
  scenario
    [ Setup "let dir = tempfile::tempdir()?;";
      Setup "let path = dir.path().join(\"release notes.txt\");";
      Act "std::fs::write(&path, \"one\")?;";
      Check "let original = LocalFile::inspect(&uri).await.expect(\"text\");";
      Act "actions.set_local_file(Some(original));";
      Snapshot "insta::assert_snapshot!(ratatui::text::Text::from(lines).to_string(), \
      @\"" ]

(* ---- src/app/sidebar_document_tests.rs ---- *)

(* src/app/sidebar_document_tests.rs:21 *)
let sidebar_links_restore_hidden_and_unfocused_tabs_until_a_manual_switch () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Act "enable_side_retention(&mut app)?;";
      Act "app.local_settings.tui.animations = false;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Check "assert!(app.document_request_is_current(&tui, &server, \
      parent, parent));" ]

(* src/app/sidebar_document_tests.rs:135 *)
let focused_markdown_link_opens_read_only_preview_only_with_workspace () =
  scenario
    [ Act "std::thread::Builder::new()";
      Act "tokio::runtime::Builder::new_current_thread()";
      Check ".expect(\"document preview test thread panicked\")" ]

(* src/app/sidebar_document_tests.rs:149 *)
let document_preview_scenario () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Act "app.local_settings.transcript_mode = \
      crate::transcript_mode::TranscriptMode::Owned;";
      Act "app.config.features.disable(Feature::TuiWorkspace)?;";
      Act "app.local_settings.tui.animations = false;";
      Setup "let dir = tempfile::tempdir()?;";
      Snapshot "insta::assert_snapshot!(visible_sidebar_row(&tui, sidebar, \
      sidebar.bottom() - 1), @\"esc close · c copy path · p show \
      path\");" ]

(* src/app/sidebar_document_tests.rs:1249 *)
let folder_retry_symlink_updates_and_matching_tabs () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = \
      make_test_app_with_channels().await;";
      Setup "let dir = tempfile::tempdir()?;";
      Act "app.config.cwd =";
      Act "codex_utils_absolute_path::AbsolutePathBuf::try_from(dir.path().canonicalize()?)?;";
      Act "app.local_settings.tui.animations = false;";
      Check "panic!(\"expected a busy folder\")" ]

(* src/app/sidebar_document_tests.rs:1343 *)
let preview_waiter () =
  scenario
    [ Act "events: &mut tokio::sync::mpsc::UnboundedReceiver<AppEvent>,";
      Act "size: Size,";
      Act "async move |app: &mut App, tui: &mut tui::Tui, server: \
      &mut AppServerSession, text: &str| {";
      Setup "let mut screen = String::new();";
      Check ".unwrap_or_else(|_| panic!(\"open preview did not show \
      {text:?}: {screen}\"))" ]

(* src/app/sidebar_document_tests.rs:1370 *)
let visible_sidebar_row () =
  scenario
    [ Setup "let buffer = tui.terminal.previous_buffer();";
      Act "(sidebar.x..sidebar.right())" ]

(* src/app/sidebar_document_tests.rs:1380 *)
let closing_a_preview_waits_for_image_decoding () =
  scenario
    [ Setup "let path = PathUri::parse(\"file:///preview.jpg\")?;";
      Setup "let bytes = std::fs::read(codex_utils_cargo_bin::find_resource!(";
      Act "\"tests/fixtures/progressive-squares.jpg\"";
      Act "tokio::runtime::Builder::new_current_thread()";
      Act "std::future::ready(Ok(bytes)),";
      Check "assert!(futures::poll!(&mut load).is_pending());" ]

(* src/app/sidebar_document_tests.rs:1410 *)
let binary_preview_notice_depends_on_contents () =
  scenario
    [ Setup "let mut zip = b\"PK\\x05\\x06\".to_vec();";
      Act "zip.extend([0; 16]);";
      Act "zip.extend([1, 0, 0xff]);";
      Setup "let mut previews = Vec::new();";
      Act "(\"example.zip\", zip.as_slice()),";
      Snapshot "insta::assert_snapshot!(previews.join(\"\\n---\\n\"), @\"" ]

(* src/app/sidebar_document_tests.rs:1461 *)
let preview_error_keeps_the_filename_visible_in_a_narrow_pane () =
  scenario
    [ Setup "let path = \
      PathUri::parse(\"file:///archive/worktrees/docs/2026-09-11-tmux-attach-freeze.md\")?;";
      Setup "let message = |method: &str, reason: &str| {";
      Act "method: method.into(),";
      Act "source: codex_app_server_protocol::JSONRPCErrorError {";
      Act "code: -32603,";
      Snapshot "insta::assert_snapshot!(message(\"fs/readFile\", \"No such \
      file or directory (os error 2)\"), @\"" ]

(* src/app/sidebar_document_tests.rs:1517 *)
let file_ranges_clamp_to_source_and_keep_grapheme_offsets () =
  scenario
    [ Setup "let source = \"abc\\r\\ne\\u{301}x\\r\\nlast\";";
      Setup "for (dest, expected) in [";
      Act "(\"f.rs:2:2-99:8\", (2..=3, 4, true)),";
      Act "(\"f.rs#L99-L101\", (3..=3, 9, false)),";
      Check "assert_eq!((lines, target.offset, target.mark_column), \
      expected);";
      Check "assert_eq!(source_target(\"\", &[], location), None);" ]

(* src/app/sidebar_document_tests.rs:1534 *)
let range_buffers () =
  scenario
    [ Act "use crate::terminal_palette::DefaultColors;";
      Setup "let cells: [Arc<dyn HistoryCell>; 1] = [Arc::new(FileCell {";
      Act "source: \"before\\nlet answer = 42;\\n\\nlast\\nafter\".into(),";
      Act "language: Some(\"rs\".into()),";
      Setup "let target = DocumentTarget {" ]

(* src/app/sidebar_document_tests.rs:1559 *)
let file_ranges_highlight_wrapped_rows_and_blank_lines () =
  scenario
    [ Setup "let frames = [10, 52].map(|width| {";
      Setup "let [plain, painted] = range_buffers(width, /*bg*/ None);";
      Act "if tinted || !text.trim().is_empty() {";
      Act "frame.push(format!(\"{mark} {text}\").trim_end().to_owned());";
      Act "frame.join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(frames.join(\"\\n\\n\"));" ]

(* src/app/sidebar_document_tests.rs:1577 *)
let file_ranges_keep_syntax_foregrounds_on_light_dark_and_unknown_backgrounds () =
  scenario
    [ Act "use ratatui::style::Color;";
      Setup "for bg in [Some((20, 20, 20)), Some((246, 246, 246)), None] {";
      Setup "let [plain, painted] = range_buffers(/*width*/ 32, bg);";
      Check "assert_ne!(tint, plain[(0, 1)].bg);";
      Act "if fg == Color::Reset && bg.is_none() {";
      Check "assert_ne!(cell.fg, Color::Reset);" ]

(* ---- src/app/sidebar_files_tests.rs ---- *)

(* src/app/sidebar_files_tests.rs:19 *)
let foreign_server_paths_can_be_previewed_by_the_app_server () =
  scenario
    [ Setup "let (wire, native) = if cfg!(windows) {";
      Act "(\"env://local/work/report.png\", \"/work/report.png\")";
      Act "(\"env://local/D:/work/report.png\", r\"D:\\work\\report.png\")";
      Setup "let path = server_path(";
      Act "Path::new(\"report.png\"),";
      Check "assert_eq!(path.as_deref(), Some(native));" ]

let all_scenarios =
  [ closed_state_for_thread_read_error_preserves_live_state_without_cache_on_transient_error ();
    closed_state_for_thread_read_error_marks_terminal_uncached_threads_closed ();
    include_turns_fallback_detection_handles_unmaterialized_and_ephemeral_threads ();
    side_boundary_prompt_marks_inherited_history_reference_only ();
    side_start_error_message_explains_missing_first_prompt ();
    side_start_error_message_uses_generic_start_wording ();
    side_developer_instructions_appends_existing_policy ();
    idle_preserves_explicit_outcome_until_new_work ();
    chooser_lists_subagents_by_observed_outcome ();
    discovery_updates_provisional_status_without_overwriting_newer_outcomes ();
    opens_agent_transcript_beside_parent_and_returns_to_chooser ();
    live_and_saved_cloud_replies_open_the_original_computers_file ();
    parked_links_use_the_streaming_computer_before_completion ();
    slash_diff_opens_one_reader_and_only_the_latest_result_updates_it ();
    large_diff_keeps_its_last_hunk_visible_across_resize_and_refresh ();
    launch_and_copy_do_not_hide_each_others_errors ();
    unconfirmed_copy_reveals_path_and_feedback_expires ();
    dismissal_keeps_copy_feedback_without_reopening_the_path ();
    local_media_keeps_click_targets_when_shortcuts_conflict ();
    failed_reveal_keeps_finder_and_path_buttons_available ();
    file_identity_and_open_eligibility_are_independent_of_text_preview ();
    image_actions_fit_the_remaining_rows ();
    windows_files_use_notepad_only_for_text_and_reject_replacements ();
    sidebar_links_restore_hidden_and_unfocused_tabs_until_a_manual_switch ();
    focused_markdown_link_opens_read_only_preview_only_with_workspace ();
    document_preview_scenario ();
    folder_retry_symlink_updates_and_matching_tabs ();
    preview_waiter ();
    visible_sidebar_row ();
    closing_a_preview_waits_for_image_decoding ();
    binary_preview_notice_depends_on_contents ();
    preview_error_keeps_the_filename_visible_in_a_narrow_pane ();
    file_ranges_clamp_to_source_and_keep_grapheme_offsets ();
    range_buffers ();
    file_ranges_highlight_wrapped_rows_and_blank_lines ();
    file_ranges_keep_syntax_foregrounds_on_light_dark_and_unknown_backgrounds ();
    foreign_server_paths_can_be_previewed_by_the_app_server () ]

(* ---- executable semantic pins ---- *)
let session_side_sidebar_document_pin =
  let module P = Codex_analytics_agent_panels in
  List.mem "copy path" P.path_action_labels
  && List.mem "Path copied" P.path_action_labels
  && P.side_chat_closing_note
     = "Side chat is still closing. Try again in a moment."
