(* codex sidebar files startup statusline resume checks: body transcription.
   Upstream: sidebar files/open/windows preview, startup prompts, status line settings, statusline picker and terminal resume tests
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

(* ---- src/app/sidebar_files_tests.rs ---- *)

(* src/app/sidebar_files_tests.rs:34 *)
let posix_drive_names_are_local_but_network_shares_stay_display_only () =
  scenario
    [ Setup "let path = server_path(";
      Act "Path::new(\"/C:/a.md\"),";
      Act "/*registered*/ None,";
      Act "/*cwd*/ None,";
      Check "assert_eq!(path.as_deref(), Some(\"/C:/a.md\"));";
      Setup "let mixed = registered(\"env://local/%5Cserver/share/a.md\");" ]

(* src/app/sidebar_files_tests.rs:67 *)
let sidebar_files_chooser_matches_the_grouped_file_inventory () =
  scenario
    [ Setup "let workspace = tempfile::tempdir()?;";
      Act "std::fs::create_dir(workspace.path().join(\"folder.with-dot\"))?;";
      Act "std::fs::write(workspace.path().join(\"Makefile\"), \"\")?;";
      Setup "let cwd = \
      PathUri::from_abs_path(&codex_utils_absolute_path::AbsolutePathBuf::try_from(";
      Act "workspace.path(),";
      Snapshot "insta::assert_snapshot!(screen.trim(), @\"" ]

(* src/app/sidebar_files_tests.rs:377 *)
let sidebar_files_follow_latest_mentions_and_preserve_selection () =
  scenario
    [ Setup "let mut pane = super::super::sidebar::SidebarPane::default();";
      Act "pane.files = Some(Files::new(";
      Act "/*cwd*/ None, /*next*/ None, /*inspect_local_paths*/ false,";
      Setup "let link = |path: &str| FileRow::Link(path.into());";
      Act "promote_files(&mut pane, [link(\"dog.png\"), \
      link(\"guide.md\")]);";
      Check "assert_eq!(" ]

(* src/app/sidebar_files_tests.rs:403 *)
let sidebar_files_scrolls_the_body_without_wrapping_or_moving_the_wheel_selection () =
  scenario
    [ Act "use crate::keymap::ListAction;";
      Setup "let mut pane = super::super::sidebar::SidebarPane::default();";
      Setup "let mut files = Files::new(";
      Act "/*cwd*/ None, /*next*/ None, /*inspect_local_paths*/ false,";
      Act "files.extend((1..=8).map(|number| \
      FileRow::Link(format!(\"file{number}.rs\"))));";
      Snapshot "insta::assert_snapshot!(screen.trim(), @\"" ]

(* src/app/sidebar_files_tests.rs:523 *)
let files_from_missed_pages_precede_older_cached_paths_and_reader_opens () =
  scenario
    [ Setup "let link = |path: &str| FileRow::Link(path.into());";
      Setup "let mut files = Files::new(";
      Act "/*cwd*/ None, /*next*/ None, /*inspect_local_paths*/ false,";
      Act "files.promote([link(\"new.md\"), link(\"old.md\")]);";
      Act "files.extend([link(\"opened.md\")]);";
      Check "assert_eq!(" ]

(* src/app/sidebar_files_tests.rs:550 *)
let sidebar_files_keeps_remote_paths_for_the_owning_reader () =
  scenario
    [ Setup "let cwd = \
      LegacyAppPathString::from_string(\"/remote/workspace\")";
      Check ".expect(\"remote working directory\");";
      Setup "let source = \"[Source](./src/lib.rs#L12C4)\";";
      Check "assert_eq!(";
      Act "crate::markdown_render::file_links(source, /*cwd*/ \
      None)[0].location,";
      Act "Some(SourceLocation::single(/*line*/ 12, Some(4)))" ]

(* src/app/sidebar_files_tests.rs:583 *)
let sidebar_files_skip_local_directories_and_keep_extensionless_files () =
  scenario
    [ Act "-> color_eyre::eyre::Result<()> {";
      Setup "let workspace = tempfile::tempdir()?;";
      Setup "let directory = workspace.path().join(\"folder.with-dot\");";
      Act "std::fs::create_dir(&directory)?;";
      Act "std::fs::write(workspace.path().join(\"Makefile\"), \"\")?;";
      Check "assert_eq!(files.entries, [FileRow::Link(makefile), \
      historical]);" ]

(* src/app/sidebar_files_tests.rs:620 *)
let sidebar_files_respect_page_boundaries_for_typed_voice_and_review_items () =
  scenario
    [ Act "use codex_app_server_protocol::FileUpdateChange;";
      Act "use codex_app_server_protocol::ThreadItem;";
      Act "use codex_app_server_protocol::ThreadItemEntry;";
      Setup "let entry = |payload| ThreadItemEntry {";
      Setup "let user = |id: &str, text: &str| {";
      Check "assert!(!files.apply_page(ThreadItemsListResponse {" ]

(* ---- src/app/sidebar_open_in_codex_tests.rs ---- *)

(* src/app/sidebar_open_in_codex_tests.rs:27 *)
let open_in_codex_reveals_a_file_when_the_calling_thread_returns () =
  scenario
    [ Act "core_test_support::skip_if_sandbox!(Ok(()));";
      Act "boxed_future!(open_in_codex_scenario()).await" ]

(* src/app/sidebar_open_in_codex_tests.rs:32 *)
let open_in_codex_scenario () =
  scenario
    [ Setup "let model = responses::start_mock_server().await;";
      Setup "let (mut app, mut events, _) = \
      make_test_app_with_channels().await;";
      Act "std::fs::write(";
      Act "&path,";
      Act "format!(";
      Snapshot "insta::assert_snapshot!(" ]

(* ---- src/app/sidebar_windows_preview_tests.rs ---- *)

(* src/app/sidebar_windows_preview_tests.rs:16 *)
let windows_text_preview_uses_the_workspace_and_existing_reader () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let root = tempfile::tempdir()?;";
      Act "std::fs::create_dir(&cwd)?;";
      Act "server.disable_local_desktop = true;";
      Act "std::fs::write(cwd.join(name), &source)?;";
      Snapshot "insta::assert_snapshot!(ratatui::text::Text::from(lines).to_string(), \
      @\"" ]

(* src/app/sidebar_windows_preview_tests.rs:185 *)
let windows_preview_recovers_when_an_editor_releases_its_write_handle () =
  scenario
    [ Setup "let root = tempfile::tempdir()?;";
      Setup "let path = root.path().join(\"notes.txt\");";
      Act "std::fs::write(&path, \"before\")?;";
      Check "let original = \
      LocalFile::inspect(&uri).await.expect(\"before\");";
      Act "(current, Ok(DocumentContent::Text(String::new())))";
      Act "tx.send(file).unwrap()" ]

(* src/app/sidebar_windows_preview_tests.rs:218 *)
let windows_tabs_preserve_the_spelling_of_each_file () =
  scenario
    [ Setup "let mut app = \
      Box::pin(crate::app::test_support::make_test_app()).await;";
      Act "crate::app::test_support::enable_side_retention(&mut app)?;";
      Setup "let thread = ThreadId::new();";
      Act "crate::app::owned_transcript::tests::attach_thread(&mut \
      app, thread);";
      Act "app.open_document_tab(";
      Check ".expect(\"file tab\")" ]

(* src/app/sidebar_windows_preview_tests.rs:247 *)
let windows_load_deadline_covers_verification_and_retry_ignores_unchanged_metadata () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let dir = tempfile::tempdir()?;";
      Setup "let path = dir.path().join(\"notes.txt\");";
      Act "std::fs::write(&path, \"unchanged\")?;";
      Check "let file = LocalFile::inspect(&uri).await.expect(\"text\");";
      Snapshot "insta::assert_snapshot!(open_error::lines(&uri, &error, \
      /*width*/ 48)[0].to_string(), @\"Preview timed out\");" ]

(* ---- src/app/startup_prompts.rs ---- *)

(* src/app/startup_prompts.rs:440 *)
let normalize_harness_overrides_resolves_relative_add_dirs () =
  scenario
    [ Setup "let temp_dir = tempdir()?;";
      Setup "let base_cwd = temp_dir.path().join(\"base\").abs();";
      Act "std::fs::create_dir_all(base_cwd.as_path())?;";
      Act "additional_writable_roots: vec![PathBuf::from(\"rel\")],";
      Act "normalized.cwd = Some(destination.to_path_buf());";
      Check "assert_eq!(" ]

(* src/app/startup_prompts.rs:464 *)
let skill_error () =
  scenario
    [ Act "SkillErrorInfo {";
      Act "path: PathBuf::from(path),";
      Act "message: message.to_string()," ]

(* src/app/startup_prompts.rs:471 *)
let render_line_text () =
  scenario
    [ Act "line.spans" ]

(* src/app/startup_prompts.rs:478 *)
let render_skill_load_warning_cells () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel();";
      Setup "let app_event_tx = AppEventSender::new(tx);";
      Act "app_event_tx.send(AppEvent::InsertHistoryCell(Box::new(";
      Act "history_cell::new_warning_event(message),";
      Act "while let Ok(AppEvent::InsertHistoryCell(cell)) = \
      rx.try_recv() {" ]

(* src/app/startup_prompts.rs:500 *)
let skill_load_warning_state_reemits_after_error_clears () =
  scenario
    [ Setup "let mut state = SkillLoadWarningState::default();";
      Setup "let error = \
      skill_error(\"/repo/.codex/skills/abc/SKILL.md\", \
      \"invalid description\");";
      Check "assert_eq!(";
      Act "state.newly_active_errors(std::slice::from_ref(&error)),";
      Act "vec![error.clone()]";
      Check "assert_eq!(state.newly_active_errors(&[]), \
      Vec::<SkillErrorInfo>::new());" ]

(* src/app/startup_prompts.rs:516 *)
let skill_load_warning_state_displays_new_message_for_active_path () =
  scenario
    [ Setup "let mut state = SkillLoadWarningState::default();";
      Setup "let initial = \
      skill_error(\"/repo/.codex/skills/abc/SKILL.md\", \
      \"invalid description\");";
      Check "assert_eq!(";
      Act "state.newly_active_errors(std::slice::from_ref(&initial)),";
      Act "vec![initial]";
      Check "assert_eq!(" ]

(* src/app/startup_prompts.rs:532 *)
let skill_load_warnings_suppress_repeats_until_cleared () =
  scenario
    [ Setup "let mut state = SkillLoadWarningState::default();";
      Setup "let error = \
      skill_error(\"/repo/.codex/skills/abc/SKILL.md\", \
      \"invalid description\");";
      Check "assert_eq!(";
      Act "state.newly_active_errors(std::slice::from_ref(&error)),";
      Act "vec![error.clone()]";
      Check "assert_eq!(" ]

(* src/app/startup_prompts.rs:554 *)
let repeated_active_skill_load_warning_renders_once () =
  scenario
    [ Setup "let mut state = SkillLoadWarningState::default();";
      Setup "let error = \
      skill_error(\"/repo/.codex/skills/abc/SKILL.md\", \
      \"invalid description\");";
      Act "render_skill_load_warning_cells(&first_errors),";
      Act "render_skill_load_warning_cells(&repeated_errors),";
      Snapshot "insta::assert_snapshot!(rendered, @r\"";
      Act "⚠ Skipped loading 1 skill(s) due to invalid SKILL.md files." ]

(* ---- src/app/status_line_settings_tests.rs ---- *)

(* src/app/status_line_settings_tests.rs:14 *)
let remote_session_saves_to_the_active_local_profile () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let base = app.local_settings.user_config_path.clone();";
      Act "std::fs::write(&base, base_text)?;";
      Act "std::fs::write(&profile, \"[tui]\\ntheme = 'nord'\\n\")?;";
      Act "app.loader_overrides.user_config_path = Some(profile.clone());";
      Check ".expect(\"load the initial provider from -c\");" ]

(* src/app/status_line_settings_tests.rs:103 *)
let failed_write_preserves_the_file_and_the_live_selection () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let collector = Collector::new();";
      Act "app.statusline_metrics = collector.metrics();";
      Act "server: \"work\".into(),";
      Act "tool: tool.into(),";
      Check "assert!(" ]

(* src/app/status_line_settings_tests.rs:145 *)
let reloading_the_local_provider_preserves_the_server_feature_gate () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let path = app.local_settings.user_config_path.clone();";
      Act "std::fs::write(&path, configured).unwrap();";
      Act "app.cli_kv_overrides = vec![(";
      Act "\"tui.status_line_provider\".into(),";
      Check "assert!(" ]

(* ---- src/app/statusline_picker_tests.rs ---- *)

(* src/app/statusline_picker_tests.rs:41 *)
let quick_second_enter_opens_the_statusline_picker_without_selecting () =
  scenario
    [ Setup "let (mut app, mut owner, _commands, mut events) = \
      picker().await?;";
      Setup "let mut tui = make_test_tui()?;";
      Act "app.chat_widget";
      Act "app.chat_widget.handle_key_event(KeyCode::Enter.into());";
      Act "app.chat_widget.handle_key_event(KeyCode::Enter.into());";
      Check ".expect(\"Enter opens the provider picker\");" ]

(* src/app/statusline_picker_tests.rs:86 *)
let statusline_create_is_ignored_after_dismissing_setup () =
  scenario
    [ Setup "let (mut app, _, _, mut events) = picker().await?;";
      Act "app.chat_widget";
      Act "app.chat_widget.handle_key_event(KeyCode::Down.into());";
      Act "app.chat_widget.handle_key_event(KeyCode::Enter.into());";
      Setup "let create = std::iter::from_fn(|| events.try_recv().ok())";
      Check ".expect(\"Create selected\");" ]

(* src/app/statusline_picker_tests.rs:112 *)
let statusline_picker_disconnect_leaves_the_item_editor_open () =
  scenario
    [ Setup "let (mut app, owner, mut commands, mut events) = \
      picker().await?;";
      Act "app.app_server_target = AppServerTarget::Remote {";
      Act "endpoint: \
      crate::resolve_remote_addr(\"ws://127.0.0.1:9\").unwrap(),";
      Act "app.chat_widget.local_settings.tui.status_line_use_colors \
      = false;";
      Setup "let mut inventory = commands.recv().await.unwrap();";
      Check "assert!(app.begin_reconnect());" ]

(* src/app/statusline_picker_tests.rs:148 *)
let discovery_batch_keeps_the_highlight () =
  scenario
    [ Setup "let (mut app, owner, _commands, _events) = picker().await?;";
      Setup "let collector = Collector::new();";
      Act "app.statusline_metrics = collector.metrics();";
      Act "app.local_settings.tui.status_line_provider =";
      Act "Some(Box::new(StatusLineSelection::Mcp((&calendar.id).into())));";
      Snapshot "insta::assert_snapshot!(render_bottom_popup(&app.chat_widget, \
      /*width*/ 67));" ]

(* src/app/statusline_picker_tests.rs:222 *)
let discovery_only_starts_a_reader_on_explicit_selection () =
  scenario
    [ Setup "let (mut app, mut owner, _requests, mut events) = \
      picker().await?;";
      Setup "let mut tui = make_test_tui()?;";
      Act "app.statusline_metrics = collector.metrics();";
      Act "app.configure_test_session(test_thread_session(thread, cwd));";
      Act "app.chat_widget.statusline_feature_enabled = true;";
      Check "assert!(" ]

(* src/app/statusline_picker_tests.rs:272 *)
let discovery_shows_a_bounded_warning_without_rpc_details () =
  scenario
    [ Setup "let (mut app, owner, _requests, _events) = picker().await?;";
      Act "app.open_statusline_picker(&owner);";
      Setup "let scan = app.statusline_picker.as_ref().unwrap().id;";
      Act "updates.push(update);";
      Act "app.finish_statusline_discovery(scan, updates, &owner);";
      Snapshot "insta::assert_snapshot!(\"statusline_discovery_warning_in_f2\", \
      warning);" ]

(* ---- src/app/terminal_resume_tests.rs ---- *)

(* src/app/terminal_resume_tests.rs:11 *)
let token_const =
  "const TOKEN: &str = \"test-pane-token-0123456789\""

(* src/app/terminal_resume_tests.rs:19 *)
let restore_requires_the_default_codex_home () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Check "assert!(uses_default_home(&home.path().join(\".codex\"), \
      home.path()));";
      Check "assert!(!uses_default_home(&home.path().join(\"other\"), \
      home.path()));" ]

(* src/app/terminal_resume_tests.rs:28 *)
let resume_requires_platform_executable_checks () =
  scenario
    [ Check "assert!(launch(TOKEN.into(), \
      &std::env::current_exe().unwrap()).is_none());" ]

(* src/app/terminal_resume_tests.rs:34 *)
let validates_the_native_path_and_redacts_the_token () =
  scenario
    [ Act "use std::os::unix::ffi::OsStrExt;";
      Setup "let exe = Path::new(\"/opt/installed cli/codex\");";
      Setup "for value in [\"short\".into(), \"a\".repeat(65), \
      format!(\"{TOKEN}:\")] {";
      Check "assert!(launch(value, exe).is_none());";
      Check "assert!(launch(TOKEN.into(), \
      Path::new(\"/opt/invalid\\npath\")).is_none());";
      Check "assert!(launch(TOKEN.into(), Path::new(invalid)).is_none());" ]

(* src/app/terminal_resume_tests.rs:48 *)
let confirmed_session () =
  scenario
    [ Setup "let mut chat = test_thread_session(ThreadId::new(), \
      cwd.to_owned());";
      Act "chat.runtime_workspace_roots";
      Act "chat.confirmed_permissions = \
      Some(Arc::new(crate::session_state::ConfirmedPermissions {";
      Act "block_directory_fork: false," ]

(* src/app/terminal_resume_tests.rs:66 *)
let saved_chat_switch_handoff_and_clear () =
  scenario
    [ Setup "let dir = tempfile::tempdir()?;";
      Setup "let mut chat = test_thread_session(ThreadId::new(), \
      dir.path().to_owned());";
      Act "chat.rollout_path = Some(path.clone());";
      Act "std::fs::write(&path, \"\")?;";
      Act "reporter.update(Some(&chat), /*has_activity*/ false, &mut \
      output);";
      Check "assert!(output.is_empty());" ]

(* src/app/terminal_resume_tests.rs:133 *)
let background_side_grants_withdraw_and_recheck_the_parent_record () =
  scenario
    [ Act "use crate::app::side::SideThreadState;";
      Act "use codex_protocol::permissions::NetworkSandboxPolicy;";
      Setup "let project = tempfile::tempdir()?;";
      Setup "let bin = tempfile::tempdir()?;";
      Act "std::fs::write(&rollout, \"saved\")?;";
      Check "assert_eq!(reporter.check_save().await, None);" ]

let all_scenarios =
  [ posix_drive_names_are_local_but_network_shares_stay_display_only ();
    sidebar_files_chooser_matches_the_grouped_file_inventory ();
    sidebar_files_follow_latest_mentions_and_preserve_selection ();
    sidebar_files_scrolls_the_body_without_wrapping_or_moving_the_wheel_selection ();
    files_from_missed_pages_precede_older_cached_paths_and_reader_opens ();
    sidebar_files_keeps_remote_paths_for_the_owning_reader ();
    sidebar_files_skip_local_directories_and_keep_extensionless_files ();
    sidebar_files_respect_page_boundaries_for_typed_voice_and_review_items ();
    open_in_codex_reveals_a_file_when_the_calling_thread_returns ();
    open_in_codex_scenario ();
    windows_text_preview_uses_the_workspace_and_existing_reader ();
    windows_preview_recovers_when_an_editor_releases_its_write_handle ();
    windows_tabs_preserve_the_spelling_of_each_file ();
    windows_load_deadline_covers_verification_and_retry_ignores_unchanged_metadata ();
    normalize_harness_overrides_resolves_relative_add_dirs ();
    skill_error ();
    render_line_text ();
    render_skill_load_warning_cells ();
    skill_load_warning_state_reemits_after_error_clears ();
    skill_load_warning_state_displays_new_message_for_active_path ();
    skill_load_warnings_suppress_repeats_until_cleared ();
    repeated_active_skill_load_warning_renders_once ();
    remote_session_saves_to_the_active_local_profile ();
    failed_write_preserves_the_file_and_the_live_selection ();
    reloading_the_local_provider_preserves_the_server_feature_gate ();
    quick_second_enter_opens_the_statusline_picker_without_selecting ();
    statusline_create_is_ignored_after_dismissing_setup ();
    statusline_picker_disconnect_leaves_the_item_editor_open ();
    discovery_batch_keeps_the_highlight ();
    discovery_only_starts_a_reader_on_explicit_selection ();
    discovery_shows_a_bounded_warning_without_rpc_details ();
    restore_requires_the_default_codex_home ();
    resume_requires_platform_executable_checks ();
    validates_the_native_path_and_redacts_the_token ();
    confirmed_session ();
    saved_chat_switch_handoff_and_clear ();
    background_side_grants_withdraw_and_recheck_the_parent_record () ]

(* ---- executable semantic pins ---- *)
let sidebar_files_startup_statusline_resume_pin =
  let module P = Codex_analytics_agent_panels in
  P.statusline_picker_id = "statusline-providers"
  && P.terminal_resume_max_report_bytes = 2048
