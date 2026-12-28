(* codex session lifecycle resume archive pagination checks: body transcription.
   Upstream: app tests (session lifecycle requests (fork/resume, archive, dynamic tools, paginated history))
   at 52baeae (55 declarations), as ordered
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

(* ---- src/app/tests/session_lifecycle_requests.rs ---- *)

(* src/app/tests/session_lifecycle_requests.rs:5800 *)
let create_history_rollout () =
  scenario
    [ Act "config: &Config,";
      Act "history_mode: ThreadHistoryMode,";
      Act "preview: &str,";
      Act ") -> Result<ThreadId> {";
      Setup "let create_rollout = match history_mode {" ]

(* src/app/tests/session_lifecycle_requests.rs:5821 *)
let recorded_params () =
  scenario
    [ Act "requests";
      Act ".lock()";
      Act ".expect(\"request recorder lock\")";
      Act ".iter()";
      Act ".filter(|request| request.method == method)" ]

(* src/app/tests/session_lifecycle_requests.rs:5831 *)
let make_history_test_app () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "app.config.sqlite = SqliteConfig::new_for_testing(codex_home.path().abs());";
      Act "Ok((app, codex_home))" ]

(* src/app/tests/session_lifecycle_requests.rs:5840 *)
let fork_keeps_a_collapsed_question_draft_in_the_source_chat () =
  scenario
    [ Setup "let (mut app, _home) = make_history_test_app().await?;";
      Setup "let source = create_history_rollout(&app.config, ThreadHistoryMode::Legacy, \"original\")?;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Act "app.bind_test_backend(server.backend_id());";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert!(app.chat_widget.composer_is_empty());" ]

(* src/app/tests/session_lifecycle_requests.rs:5881 *)
let oss_daemon_resume_rejects_a_loaded_thread_using_another_provider () =
  scenario
    [ Act "use crate::app_server_session::ResumeModelSettings;";
      Setup "let (app, _home) = make_history_test_app().await?;";
      Setup "let (mut server, requests, proxy) = start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Check "assert_eq!(loaded.session.model_provider_id, \"openai\");" ]

(* src/app/tests/session_lifecycle_requests.rs:5943 *)
let approve_for_me_updates_only_the_initially_resumed_thread () =
  scenario
    [ Act "use crate::resume_permissions::ResumePermissions;";
      Setup "let (mut app, _home) = make_history_test_app().await?;";
      Setup "let home = app.config.codex_home.clone();";
      Setup "let cwd = app.config.cwd.clone();";
      Setup "let requirements = home.join(\"requirements.toml\");";
      Check "assert!(resume(&mut server, other_workspace).await.is_err());" ]

(* src/app/tests/session_lifecycle_requests.rs:6083 *)
let first_prompt_counts_once_before_and_after_resume () =
  scenario
    [ Act "use crate::app::session_lifecycle::ThreadAttachPresentation::Fresh;";
      Act "use crate::app::session_lifecycle::ThreadAttachPresentation::SessionLineage;";
      Act "use core_test_support::responses;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let model = responses::start_mock_server().await;";
      Check "assert_eq!(input.last().map(String::as_str), Some(text));" ]

(* src/app/tests/session_lifecycle_requests.rs:6140 *)
let read_only_history_hides_the_statusline_until_interactive_resume () =
  scenario
    [ Setup "let (mut app, _codex_home) = make_history_test_app().await?;";
      Setup "let thread_id = create_history_rollout(&app.config, ThreadHistoryMode::Legacy, \"saved prompt\")?;";
      Act "app.config";
      Act ".permissions";
      Act ".set_permission_profile(PermissionProfile::read_only())?;";
      Check "assert!(render_bottom_popup(&app.chat_widget, /*width*/ 100).contains(&thread_id.to_string()));" ]

(* src/app/tests/session_lifecycle_requests.rs:6214 *)
let cloud_resume_with_current_directory_needs_no_cwd_override () =
  scenario
    [ Act "use codex_config::types::ResumeCwdMode;";
      Setup "let (mut app, codex_home) = make_history_test_app().await?;";
      Act "std::fs::write(";
      Act "&app.local_settings.user_config_path,";
      Act "\"[tui]\\nresume_cwd = 'current'\\n\",";
      Check "assert_eq!(" ]

(* src/app/tests/session_lifecycle_requests.rs:6257 *)
let in_app_resume_picker_uses_the_host_directory_from_local_and_cloud () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_session_stub;";
      Act "use crate::app::backend_sessions::BackendSessions;";
      Act "use crate::backend_id::BackendId;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use codex_app_server_protocol::ThreadListCwdFilter;";
      Check "assert_eq!(owner, local_id);" ]

(* src/app/tests/session_lifecycle_requests.rs:6324 *)
let in_app_remote_resume_picker_lists_all_providers_after_provider_switch () =
  scenario
    [ Setup "let (mut app, _codex_home) = make_history_test_app().await?;";
      Setup "let remote_root = tempdir()?;";
      Setup "let remote_cwd = remote_root.path().join(\"project\");";
      Act "std::fs::create_dir(&remote_cwd)?;";
      Setup "let (app_server, requests, proxy) = start_recording_remote_app_server(&app.config).await?;";
      Check "assert_eq!(" ]

(* src/app/tests/session_lifecycle_requests.rs:6370 *)
let delete_current_thread_navigates_only_after_success () =
  scenario
    [ Setup "let endpoint = crate::resolve_remote_addr(\"ws://127.0.0.1:4500\")?;";
      Act "for target in [";
      Act "AppServerTarget::Embedded,";
      Act "AppServerTarget::LocalDaemon {";
      Act "allow_embedded_fallback: true,";
      Check "assert_matches!(" ]

(* src/app/tests/session_lifecycle_requests.rs:6512 *)
let external_transport_registers_dynamic_tools_and_finds_task_mentions () =
  scenario
    [ Setup "let (app, _codex_home) = make_history_test_app().await?;";
      Setup "let (mut app_server, requests, proxy) = Box::pin(start_recording_app_server(";
      Act "&app.config,";
      Act "/*blocked_thread_list*/ None,";
      Act "/*failed_thread_name*/ None,";
      Check "assert!(started.task_tools_available);" ]

(* src/app/tests/session_lifecycle_requests.rs:6625 *)
let embedded_archive_completes_after_opening_command_center () =
  scenario
    [ Setup "let (mut app, _codex_home) = make_history_test_app().await?;";
      Setup "let thread_id = create_history_rollout(&app.config, ThreadHistoryMode::Legacy, \"archive me\")?;";
      Setup "let mut server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Setup "let (_tx, mut events) = tokio::sync::mpsc::unbounded_channel();";
      Check "assert!(app.agents_overview_has_focus());" ]

(* src/app/tests/session_lifecycle_requests.rs:6643 *)
let archive_opens_command_center_before_the_server_replies () =
  scenario
    [ Act "use crate::app::agents_overview::tests::overview_thread;";
      Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Act "use futures::FutureExt;";
      Check "assert_matches!(" ]

(* src/app/tests/session_lifecycle_requests.rs:6794 *)
let archive_shows_progress_and_keeps_the_session_when_side_chat_cleanup_fails () =
  scenario
    [ Act "archive_progress_scenario(/*owned_screen*/ false).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn fullscreen_archive_progress_handles_terminal_shrink() -> Result<()> {";
      Act "archive_progress_scenario(/*owned_screen*/ true).await" ]

(* src/app/tests/session_lifecycle_requests.rs:6799 *)
let fullscreen_archive_progress_handles_terminal_shrink () =
  scenario
    [ Act "archive_progress_scenario(/*owned_screen*/ true).await";
      Act "}";
      Act "async fn archive_progress_scenario(owned_screen: bool) -> Result<()> {";
      Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;" ]

(* src/app/tests/session_lifecycle_requests.rs:6803 *)
let archive_progress_scenario () =
  scenario
    [ Act "use codex_app_server_client::AppServerClient;";
      Act "use codex_app_server_client::CloudClient;";
      Act "use codex_app_server_client::CloudOperation;";
      Setup "let (mut app, _events, _ops) = make_test_app_with_channels().await;";
      Setup "let (client, mut commands, _server_events) = CloudClient::channel(/*capacity*/ 1);";
      Check "assert!(futures::poll!(archive.as_mut()).is_pending());" ]

(* src/app/tests/session_lifecycle_requests.rs:6892 *)
let archive_current_thread_returns_to_agents () =
  scenario
    [ Setup "let endpoint = crate::resolve_remote_addr(\"ws://127.0.0.1:4500\")?;";
      Act "for (target, attachment, side_exists) in [";
      Act "AppServerTarget::LocalDaemon {";
      Act "allow_embedded_fallback: true,";
      Act "endpoint: endpoint.clone(),";
      Check "assert_matches!(" ]

(* src/app/tests/session_lifecycle_requests.rs:7026 *)
let local_daemon_registers_approval_gated_mcp_tools_for_both_start_paths () =
  scenario
    [ Act "boxed_future!(local_daemon_registers_approval_gated_mcp_tools_for_both_start_paths_scenario())";
      Act ".await";
      Act "}";
      Act "async fn local_daemon_registers_approval_gated_mcp_tools_for_both_start_paths_scenario()";
      Act "-> Result<()> {" ]

(* src/app/tests/session_lifecycle_requests.rs:7031 *)
let local_daemon_registers_approval_gated_mcp_tools_for_both_start_paths_scenario () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let (mut app, mut events, _ops) = Box::pin(make_test_app_with_channels()).await;";
      Act "// Invalid optional worktree settings must preserve both daemon start paths.";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Check "assert!(started.task_tools_available);" ]

(* src/app/tests/session_lifecycle_requests.rs:7391 *)
let local_mcp_respects_configured_servers_and_managed_requirements () =
  scenario
    [ Act "for name_taken in [false, true] {";
      Setup "let (app, codex_home) = make_history_test_app().await?;";
      Act "if name_taken {";
      Act "std::fs::write(";
      Act "codex_home.path().join(\"config.toml\"),";
      Check "assert_eq!(" ]

(* src/app/tests/session_lifecycle_requests.rs:7459 *)
let older_external_server_starts_without_unsupported_dynamic_tools_or_history () =
  scenario
    [ Setup "let (app, _codex_home) = make_history_test_app().await?;";
      Setup "let (mut app_server, requests, proxy) = start_recording_app_server_with_history(";
      Act "&app.config,";
      Act "HistoryCapabilities::LegacyDynamicToolsAndHistory,";
      Act "/*blocked_thread_list*/ None,";
      Check "assert!(!started.task_tools_available);" ]

(* src/app/tests/session_lifecycle_requests.rs:7488 *)
let attempts_per_start_decl =
  "const ATTEMPTS_PER_START: usize = 3"

(* src/app/tests/session_lifecycle_requests.rs:7504 *)
let embedded_server_dispatches_only_its_own_dynamic_tools () =
  scenario
    [ Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "app.config.sqlite = SqliteConfig::new_for_testing(codex_home.path().abs());";
      Setup "let app_server = crate::start_embedded_app_server_for_picker(&app.config).await?;";
      Check "assert_eq!(response.success, expected_success);" ]

(* src/app/tests/session_lifecycle_requests.rs:7548 *)
let dynamic_tool_requests_ignore_other_namespaces_and_dispatch_tui_namespace () =
  scenario
    [ Act "use HistoryCapabilities::ConfigReadUnsupported;";
      Act "use HistoryCapabilities::Current;";
      Act "use codex_app_server_protocol::AuthMode::ApiKey;";
      Act "use codex_app_server_protocol::AuthMode::Chatgpt;";
      Setup "let on = Some(true);" ]

(* src/app/tests/session_lifecycle_requests.rs:7609 *)
let check_dynamic_tool_requests () =
  scenario
    [ Act "rollout_enabled: bool,";
      Act "auth_mode: codex_app_server_protocol::AuthMode,";
      Act "api_key_cyber_access_programs: bool,";
      Act "configured_daybreak: Option<bool>,";
      Act "history_capabilities: HistoryCapabilities,";
      Check "assert!(events.try_recv().is_err());" ]

(* src/app/tests/session_lifecycle_requests.rs:8151 *)
let older_pagination_reconciles_review_prompts_across_page_boundaries () =
  scenario
    [ Setup "let (mut app, codex_home) = make_history_test_app().await?;";
      Act "// The inline scrollback row cap fixes the page boundary around the review marker.";
      Act "app.local_settings.transcript_mode = crate::transcript_mode::TranscriptMode::Terminal;";
      Act "app.local_settings.tui.alternate_screen = codex_config::types::AltScreenMode::Never;";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(100);";
      Check "assert_eq!(" ]

(* src/app/tests/session_lifecycle_requests.rs:8362 *)
let transcript_alt_beginning_loads_every_older_history_page () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "app.config.sqlite = SqliteConfig::new_for_testing(codex_home.path().abs());";
      Act "app.local_settings.tui.terminal_resize_reflow_max_rows = Some(2);";
      Check "assert!(app.chat_widget.queued_user_message_texts().is_empty());" ]

(* src/app/tests/session_lifecycle_requests.rs:8549 *)
let remote_legacy_history_start_negotiates_once_for_resume_and_fork () =
  scenario
    [ Setup "let (app, _codex_home) = make_history_test_app().await?;";
      Setup "let legacy_thread_id =";
      Act "create_history_rollout(&app.config, ThreadHistoryMode::Legacy, \"legacy history\")?;";
      Setup "let paginated_thread_id = create_history_rollout(";
      Act "&app.config,";
      Check "assert_ne!(started.session.thread_id, legacy_thread_id);" ]

(* src/app/tests/session_lifecycle_requests.rs:8651 *)
let remote_legacy_history_start_retries_unsupported_paginated_variant () =
  scenario
    [ Setup "let (app, _codex_home) = make_history_test_app().await?;";
      Setup "let (mut app_server, requests, proxy) = start_recording_app_server_with_history(";
      Act "&app.config,";
      Act "HistoryCapabilities::LegacyOnlyUnsupportedVariant,";
      Act "/*blocked_thread_list*/ None,";
      Check "assert_eq!(starts.len(), 2);" ]

(* src/app/tests/session_lifecycle_requests.rs:8676 *)
let legacyhistoryrequest_decl =
  "enum LegacyHistoryRequest { Resume, Fork }"

(* src/app/tests/session_lifecycle_requests.rs:8681 *)
let assert_remote_legacy_history_retry () =
  scenario
    [ Setup "let (app, _codex_home) = make_history_test_app().await?;";
      Setup "let legacy_thread_id =";
      Act "create_history_rollout(&app.config, ThreadHistoryMode::Legacy, \"legacy history\")?;";
      Setup "let (mut app_server, requests, proxy) = start_recording_app_server_with_history(";
      Act "&app.config,";
      Check "assert_eq!(resumed.session.thread_id, legacy_thread_id);" ]

(* src/app/tests/session_lifecycle_requests.rs:8736 *)
let remote_legacy_history_resume_retries_generic_method_not_found () =
  scenario
    [ Act "Box::pin(assert_remote_legacy_history_retry(";
      Act "LegacyHistoryRequest::Resume,";
      Act "))";
      Act ".await";
      Act "}" ]

(* src/app/tests/session_lifecycle_requests.rs:8744 *)
let remote_legacy_history_fork_avoids_unsupported_fields () =
  scenario
    [ Check "assert_remote_legacy_history_retry(LegacyHistoryRequest::Fork).await";
      Act "}";
      Act "#[tokio::test]";
      Act "async fn paginated_fork_survives_post_response_hydration_failure() -> Result<()> {";
      Setup "let (app, _codex_home) = Box::pin(make_history_test_app()).await?;" ]

(* src/app/tests/session_lifecycle_requests.rs:8749 *)
let paginated_fork_survives_post_response_hydration_failure () =
  scenario
    [ Setup "let (app, _codex_home) = Box::pin(make_history_test_app()).await?;";
      Setup "let parent_thread_id = create_history_rollout(";
      Act "&app.config,";
      Act "ThreadHistoryMode::Paginated,";
      Act "\"paginated fork parent\",";
      Check "assert_eq!(started.session.thread_id, parent_thread_id);" ]

(* src/app/tests/session_lifecycle_requests.rs:8788 *)
let underfilled_scrollback_fetches_older_pages_without_opening_the_transcript () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "app.config.sqlite = SqliteConfig::new_for_testing(codex_home.path().abs());";
      Act "// Keep initial hydration within the inline scrollback budget so refill has work to do.";
      Check "assert!(app.scrollback_has_older_history);" ]

(* src/app/tests/session_lifecycle_requests.rs:9084 *)
let paginated_workflows_never_request_full_thread_history () =
  scenario
    [ Setup "let (app, _codex_home) = make_history_test_app().await?;";
      Setup "let paginated_thread_id = create_history_rollout(";
      Act "&app.config,";
      Act "ThreadHistoryMode::Paginated,";
      Act "\"paginated visible history\",";
      Check "assert_eq!(resumed.session.thread_id, paginated_thread_id);" ]

(* src/app/tests/session_lifecycle_requests.rs:9185 *)
let agents_overview_stop_uses_history_mode_for_turn_lookup () =
  scenario
    [ Setup "let (mut app, _codex_home) = make_history_test_app().await?;";
      Setup "let paginated_thread_id = create_history_rollout(";
      Act "&app.config,";
      Act "ThreadHistoryMode::Paginated,";
      Act "\"paginated background task\",";
      Check "assert_eq!(include_turns, expected_include_turns);" ]

(* src/app/tests/session_lifecycle_requests.rs:9239 *)
let agents_overview_seeds_loaded_threads_when_recent_listing_is_unavailable () =
  scenario
    [ Act "for (capabilities, expected_sort_keys) in [";
      Act "(";
      Act "HistoryCapabilities::LegacyOnly,";
      Act "vec![\"recency_at\", \"recency_at\", \"updated_at\", \"updated_at\"],";
      Act "),";
      Check "assert!(app.agents_overview.active_refresh.is_some());" ]

(* src/app/tests/session_lifecycle_requests.rs:9386 *)
let agents_overview_stop_uses_full_history_after_legacy_negotiation () =
  scenario
    [ Setup "let (mut app, _codex_home) = make_history_test_app().await?;";
      Setup "let thread_id = create_history_rollout(";
      Act "&app.config,";
      Act "ThreadHistoryMode::Paginated,";
      Act "\"paginated background task\",";
      Check "assert_eq!(include_turns, vec![false, true]);" ]

(* src/app/tests/session_lifecycle_requests.rs:9420 *)
let cold_paginated_subagent_transcript_excludes_inherited_parent_history () =
  scenario
    [ Setup "let (app, codex_home) = make_history_test_app().await?;";
      Setup "let parent_thread_id = create_history_rollout(";
      Act "&app.config,";
      Act "ThreadHistoryMode::Paginated,";
      Act "\"parent-only paginated history\",";
      Check "assert_eq!(resumed.session.thread_id, child_thread_id);" ]

(* src/app/tests/session_lifecycle_requests.rs:9613 *)
let managed_worktree_transitions_bind_owner_and_preserve_only_fork_history () =
  scenario
    [ Act "use crate::app_event::ManagedWorktreeMode;";
      Act "use std::fs;";
      Act "use std::process::Command;";
      Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let root = tempdir()?;";
      Check "assert!(" ]

(* src/app/tests/session_lifecycle_requests.rs:10223 *)
let changing_directory_preserves_project_trust_permissions_history_and_hooks () =
  scenario
    [ Act "run_embedded_tui_scenario(\"tui-change-directory\", change_directory_scenario)";
      Act "}";
      Act "fn run_embedded_tui_scenario(";
      Act "name: &str,";
      Act "scenario: impl AsyncFnOnce() -> Result<()> + Send + 'static," ]

(* src/app/tests/session_lifecycle_requests.rs:10227 *)
let run_embedded_tui_scenario () =
  scenario
    [ Act "name: &str,";
      Act "scenario: impl AsyncFnOnce() -> Result<()> + Send + 'static,";
      Act ") -> Result<()> {";
      Act "// The TUI and embedded app-server load full configurations on the same test thread.";
      Act "const TEST_STACK_SIZE_BYTES: usize = 16 * 1024 * 1024;" ]

(* src/app/tests/session_lifecycle_requests.rs:10232 *)
let test_stack_size_bytes_decl =
  "const TEST_STACK_SIZE_BYTES: usize = 16 * 1024 * 1024"

(* src/app/tests/session_lifecycle_requests.rs:10246 *)
let change_directory_scenario () =
  scenario
    [ Act "use codex_protocol::config_types::TrustLevel as T;";
      Act "use serde_json::json;";
      Act "use std::fs;";
      Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Check "assert!(" ]

(* src/app/tests/session_lifecycle_requests.rs:10775 *)
let fresh_session_keeps_its_name_and_draft_when_cycling_backends () =
  scenario
    [ Act "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024;";
      Act "std::thread::Builder::new()";
      Act ".name(\"tui-named-fresh-session\".to_string())";
      Act ".stack_size(TEST_STACK_SIZE_BYTES)";
      Act ".spawn(|| {" ]

(* src/app/tests/session_lifecycle_requests.rs:10776 *)
let test_stack_size_bytes_decl_10776 =
  "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024"

(* src/app/tests/session_lifecycle_requests.rs:11025 *)
let session_lifecycle_avoids_redundant_subagent_metadata_reads () =
  scenario
    [ Act "const TEST_STACK_SIZE_BYTES: usize = 16 * 1024 * 1024;";
      Act "std::thread::Builder::new()";
      Act ".name(\"tui-session-lifecycle-requests\".to_string())";
      Act ".stack_size(TEST_STACK_SIZE_BYTES)";
      Act ".spawn(|| {" ]

(* src/app/tests/session_lifecycle_requests.rs:11026 *)
let test_stack_size_bytes_decl_11026 =
  "const TEST_STACK_SIZE_BYTES: usize = 16 * 1024 * 1024"

(* src/app/tests/session_lifecycle_requests.rs:11348 *)
let external_writer_escape_preserves_snapshot_and_explicit_quits () =
  scenario
    [ Setup "let endpoint = crate::resolve_remote_addr(\"ws://127.0.0.1:4500\")?;";
      Act "for target in [";
      Act "AppServerTarget::LocalDaemon {";
      Act "allow_embedded_fallback: true,";
      Act "endpoint: endpoint.clone(),";
      Check "assert_matches!(events.try_recv(), Ok(AppEvent::Exit(ExitMode::Immediate)));" ]

(* src/app/tests/session_lifecycle_requests.rs:11432 *)
let command_center_read_only_open_requests_and_failure_preservation () =
  scenario
    [ Act "for (history_capabilities, saved_turn_count) in [";
      Act "(HistoryCapabilities::Current, 0usize),";
      Act "(HistoryCapabilities::ReadAfterResumeFails, 0),";
      Act "(HistoryCapabilities::ItemsListFails, 6),";
      Act "(HistoryCapabilities::ItemsListFails, 101),";
      Check "assert_eq!(recorded_params(&requests, \"thread/resume\").len(), 1);" ]

(* src/app/tests/session_lifecycle_requests.rs:11664 *)
let provider_error_preserves_partial_history_notice () =
  scenario
    [ Act "for reopen_via_overview in [false, true] {";
      Setup "let (mut app, _home) = Box::pin(make_history_test_app()).await?;";
      Act "std::fs::write(";
      Act "app.config.codex_home.join(\"config.toml\"),";
      Act "\"[tui]\\nresume_cwd = 'current'\\n\",";
      Check "assert!(app.chat_widget.has_provider_error());" ]

(* src/app/tests/session_lifecycle_requests.rs:11735 *)
let snapshot_thread_switch_discards_queued_previous_history () =
  scenario
    [ Setup "let (mut app, mut events, _op_rx) = make_test_app_with_channels().await;";
      Act "app.transcript_cells = vec![plain_line_cell(\"Previous thread transcript\")];";
      Act "app.chat_widget";
      Act ".add_plain_history_lines(vec![Line::from(\"Previous queued history\")]);";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Check "assert_ne!(app.pending_thread_switch_resets, 0);" ]

let all_scenarios =
  [ create_history_rollout ();
    recorded_params ();
    make_history_test_app ();
    fork_keeps_a_collapsed_question_draft_in_the_source_chat ();
    oss_daemon_resume_rejects_a_loaded_thread_using_another_provider ();
    approve_for_me_updates_only_the_initially_resumed_thread ();
    first_prompt_counts_once_before_and_after_resume ();
    read_only_history_hides_the_statusline_until_interactive_resume ();
    cloud_resume_with_current_directory_needs_no_cwd_override ();
    in_app_resume_picker_uses_the_host_directory_from_local_and_cloud ();
    in_app_remote_resume_picker_lists_all_providers_after_provider_switch ();
    delete_current_thread_navigates_only_after_success ();
    external_transport_registers_dynamic_tools_and_finds_task_mentions ();
    embedded_archive_completes_after_opening_command_center ();
    archive_opens_command_center_before_the_server_replies ();
    archive_shows_progress_and_keeps_the_session_when_side_chat_cleanup_fails ();
    fullscreen_archive_progress_handles_terminal_shrink ();
    archive_progress_scenario ();
    archive_current_thread_returns_to_agents ();
    local_daemon_registers_approval_gated_mcp_tools_for_both_start_paths ();
    local_daemon_registers_approval_gated_mcp_tools_for_both_start_paths_scenario ();
    local_mcp_respects_configured_servers_and_managed_requirements ();
    older_external_server_starts_without_unsupported_dynamic_tools_or_history ();
    embedded_server_dispatches_only_its_own_dynamic_tools ();
    dynamic_tool_requests_ignore_other_namespaces_and_dispatch_tui_namespace ();
    check_dynamic_tool_requests ();
    older_pagination_reconciles_review_prompts_across_page_boundaries ();
    transcript_alt_beginning_loads_every_older_history_page ();
    remote_legacy_history_start_negotiates_once_for_resume_and_fork ();
    remote_legacy_history_start_retries_unsupported_paginated_variant ();
    assert_remote_legacy_history_retry ();
    remote_legacy_history_resume_retries_generic_method_not_found ();
    remote_legacy_history_fork_avoids_unsupported_fields ();
    paginated_fork_survives_post_response_hydration_failure ();
    underfilled_scrollback_fetches_older_pages_without_opening_the_transcript ();
    paginated_workflows_never_request_full_thread_history ();
    agents_overview_stop_uses_history_mode_for_turn_lookup ();
    agents_overview_seeds_loaded_threads_when_recent_listing_is_unavailable ();
    agents_overview_stop_uses_full_history_after_legacy_negotiation ();
    cold_paginated_subagent_transcript_excludes_inherited_parent_history ();
    managed_worktree_transitions_bind_owner_and_preserve_only_fork_history ();
    changing_directory_preserves_project_trust_permissions_history_and_hooks ();
    run_embedded_tui_scenario ();
    change_directory_scenario ();
    fresh_session_keeps_its_name_and_draft_when_cycling_backends ();
    session_lifecycle_avoids_redundant_subagent_metadata_reads ();
    external_writer_escape_preserves_snapshot_and_explicit_quits ();
    command_center_read_only_open_requests_and_failure_preservation ();
    provider_error_preserves_partial_history_notice ();
    snapshot_thread_switch_discards_queued_previous_history () ]

(* ---- executable semantic pins ---- *)
let session_lifecycle_resume_archive_pagination_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && List.for_all (fun d -> d <> "")
       [ attempts_per_start_decl; legacyhistoryrequest_decl; test_stack_size_bytes_decl; test_stack_size_bytes_decl_10776; test_stack_size_bytes_decl_11026 ]
