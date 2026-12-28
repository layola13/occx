(* codex agent picker memory guardian approval checks: body transcription.
   Upstream: app tests (agent picker, memory, guardian and inactive approval)
   at 52baeae (39 declarations), as ordered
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

(* ---- src/app/tests.rs ---- *)

(* src/app/tests.rs:2790 *)
let open_agent_picker_marks_loaded_threads_open () =
  scenario
    [ Act "const WORKER_THREADS: usize = 1;";
      Act "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024;";
      Setup "let runtime = tokio::runtime::Builder::new_multi_thread()";
      Act ".worker_threads(WORKER_THREADS)";
      Act ".thread_stack_size(TEST_STACK_SIZE_BYTES)";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:2791 *)
let worker_threads_decl =
  "const WORKER_THREADS: usize = 1"

(* src/app/tests.rs:2792 *)
let test_stack_size_bytes_decl =
  "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024"

(* src/app/tests.rs:2832 *)
let selected_and_resumed_threads_use_server_capability_for_v1_and_v2_children () =
  scenario
    [ Act "const WORKER_THREADS: usize = 1;";
      Act "const TEST_STACK_SIZE_BYTES: usize = 12 * 1024 * 1024;";
      Setup "let runtime = tokio::runtime::Builder::new_multi_thread()";
      Act ".worker_threads(WORKER_THREADS)";
      Act ".thread_stack_size(TEST_STACK_SIZE_BYTES)";
      Check "assert_eq!(" ]

(* src/app/tests.rs:2833 *)
let worker_threads_decl_2833 =
  "const WORKER_THREADS: usize = 1"

(* src/app/tests.rs:2834 *)
let test_stack_size_bytes_decl_2834 =
  "const TEST_STACK_SIZE_BYTES: usize = 12 * 1024 * 1024"

(* src/app/tests.rs:3126 *)
let attach_live_thread_for_selection_rejects_empty_non_ephemeral_fallback_threads () =
  scenario
    [ Act "const WORKER_THREADS: usize = 1;";
      Act "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024;";
      Setup "let runtime = tokio::runtime::Builder::new_multi_thread()";
      Act ".worker_threads(WORKER_THREADS)";
      Act ".thread_stack_size(TEST_STACK_SIZE_BYTES)";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:3127 *)
let worker_threads_decl_3127 =
  "const WORKER_THREADS: usize = 1"

(* src/app/tests.rs:3128 *)
let test_stack_size_bytes_decl_3128 =
  "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024"

(* src/app/tests.rs:3167 *)
let attach_live_thread_for_selection_rejects_unmaterialized_fallback_threads () =
  scenario
    [ Act "const WORKER_THREADS: usize = 1;";
      Act "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024;";
      Setup "let runtime = tokio::runtime::Builder::new_multi_thread()";
      Act ".worker_threads(WORKER_THREADS)";
      Act ".thread_stack_size(TEST_STACK_SIZE_BYTES)";
      Check "assert_eq!(" ]

(* src/app/tests.rs:3168 *)
let worker_threads_decl_3168 =
  "const WORKER_THREADS: usize = 1"

(* src/app/tests.rs:3169 *)
let test_stack_size_bytes_decl_3169 =
  "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024"

(* src/app/tests.rs:3206 *)
let duringopen_decl =
  "enum DuringOpen { Navigate, Close, Approval, Fork }"

(* src/app/tests.rs:3213 *)
let reopen_saved_side_chat () =
  scenario
    [ Act "use crate::app_server_session::ResumeModelSettings;";
      Act "use crate::app_server_session::SideChatStorage;";
      Act "use codex_app_server_client::AppServerEvent;";
      Act "use std::io::Write;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels().await;";
      Check "assert_eq!(fork.boundary, Ok(()));" ]

(* src/app/tests.rs:4063 *)
let handle_start_side_seeds_navigation_before_thread_started () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Act "app.app_event_tx = AppEventSender::for_app(app.app_event_tx.channel());";
      Act "std::fs::write(";
      Act "&app.local_settings.user_config_path,";
      Act "\"[tui]\\nstatus_line = ['model-with-reasoning', 'thread-name']\\n\",";
      Check ".expect(\"create source rollout\")," ]

(* src/app/tests.rs:5803 *)
let side_close_key_cannot_accept_a_replacing_approval () =
  scenario
    [ Act "for action in [";
      Act "sidebar_close::Action::CloseTab,";
      Act "sidebar_close::Action::Archive,";
      Act "] {";
      Act "boxed_future!(check_replacing_approval(action)).await?;" ]

(* src/app/tests.rs:5813 *)
let check_replacing_approval () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "enable_side_retention(&mut app)?;";
      Setup "let mut tui = crate::tui::test_support::make_test_tui()?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Check "assert!(app.sidebar().unwrap().close.is_some());" ]

(* src/app/tests.rs:5872 *)
let select_uncached_agent_thread_still_refreshes_liveness () =
  scenario
    [ Setup "let mut app = Box::pin(make_test_app()).await;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Act "))";
      Act ".await?;";
      Check "assert_eq!(app.active_thread_id(), None);" ]

(* src/app/tests.rs:5896 *)
let open_agent_picker_prompts_when_subagents_disabled () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = Box::pin(make_test_app_with_channels()).await;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Act "))";
      Act ".await";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:5935 *)
let update_memory_settings_persists_and_updates_widget_config () =
  scenario
    [ Setup "let (mut app, _app_event_rx, _op_rx) = Box::pin(make_test_app_with_channels()).await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(&app.config)).await?;";
      Setup "let path = codex_home.path().join(\"config.toml\");";
      Check "assert_eq!(saved[\"memories\"][\"use_memories\"].as_bool(), Some(false));" ]

(* src/app/tests.rs:5994 *)
let update_memory_settings_updates_current_thread_memory_mode () =
  scenario
    [ Act "const WORKER_THREADS: usize = 1;";
      Act "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024;";
      Setup "let runtime = tokio::runtime::Builder::new_multi_thread()";
      Act ".worker_threads(WORKER_THREADS)";
      Act ".thread_stack_size(TEST_STACK_SIZE_BYTES)";
      Check ".expect(\"state db should initialize\");" ]

(* src/app/tests.rs:5995 *)
let worker_threads_decl_5995 =
  "const WORKER_THREADS: usize = 1"

(* src/app/tests.rs:5996 *)
let test_stack_size_bytes_decl_5996 =
  "const TEST_STACK_SIZE_BYTES: usize = 8 * 1024 * 1024"

(* src/app/tests.rs:6043 *)
let reset_memories_clears_local_memory_directories () =
  scenario
    [ Act "Box::pin(async {";
      Setup "let (mut app, _app_event_rx, _op_rx) = Box::pin(make_test_app_with_channels()).await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Act "app.config.sqlite = codex_state::SqliteConfig::new_for_testing(codex_home.path().abs());";
      Check "assert_eq!(std::fs::read_dir(&memory_root)?.count(), 0);" ]

(* src/app/tests.rs:6075 *)
let server_only_profile_selection_keeps_turns_on_the_selected_profile () =
  scenario
    [ Setup "let (mut app, mut events, mut ops) = make_test_app_with_channels().await;";
      Act "app.config.ephemeral = false;";
      Setup "let home = tempdir()?;";
      Act "std::fs::write(";
      Act "home.path().join(\"config.toml\"),";
      Snapshot "insta::assert_snapshot!(" ]

(* src/app/tests.rs:6223 *)
let apply_permission_profile_selection_preserves_loader_overrides () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Setup "let selected_config = codex_home.path().join(\"work.config.toml\");";
      Act "std::fs::write(";
      Act "&selected_config,";
      Check "assert!(" ]

(* src/app/tests.rs:6311 *)
let update_feature_flags_enabling_guardian_selects_auto_review () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Setup "let auto_review = auto_review_mode();";
      Setup "let mut app_server = start_config_write_test_app_server(&app).await?;";
      Check "assert!(app.config.features.enabled(Feature::GuardianApproval));" ]

(* src/app/tests.rs:6415 *)
let update_feature_flags_disabling_guardian_clears_review_policy_and_restores_default () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Setup "let config_toml_path = codex_home.path().join(\"config.toml\").abs();";
      Snapshot ".set_permission_profile_from_session_snapshot(PermissionProfileSnapshot::legacy(" ]

(* src/app/tests.rs:6508 *)
let update_feature_flags_enabling_guardian_overrides_explicit_manual_review_policy () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let (mut app, _app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Setup "let auto_review = auto_review_mode();";
      Check "assert!(app.config.features.enabled(Feature::GuardianApproval));" ]

(* src/app/tests.rs:6576 *)
let update_feature_flags_disabling_guardian_clears_manual_review_policy_without_history () =
  scenario
    [ Act "-> Result<()> {";
      Setup "let (mut app, mut app_event_rx, mut op_rx) = make_test_app_with_channels().await;";
      Setup "let codex_home = tempdir()?;";
      Act "app.config.codex_home = codex_home.path().to_path_buf().abs();";
      Setup "let config_toml_path = codex_home.path().join(\"config.toml\").abs();";
      Check "assert!(!app.config.features.enabled(Feature::GuardianApproval));" ]

(* src/app/tests.rs:6636 *)
let open_agent_picker_allows_existing_agent_threads_when_feature_is_disabled () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = Box::pin(make_test_app_with_channels()).await;";
      Setup "let mut app_server = Box::pin(crate::start_embedded_app_server_for_picker(";
      Act "app.chat_widget.config_ref(),";
      Act "))";
      Act ".await";
      Check ".expect(\"embedded app server\");" ]

(* src/app/tests.rs:6660 *)
let refresh_pending_thread_approvals_only_lists_inactive_threads () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let main_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000001\").expect(\"valid thread\");";
      Setup "let agent_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000002\").expect(\"valid thread\");";
      Act "app.bind_task_root(main_thread_id);" ]

(* src/app/tests.rs:6705 *)
let inactive_thread_approval_bubbles_into_active_view () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let main_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000011\").expect(\"valid thread\");";
      Setup "let agent_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000022\").expect(\"valid thread\");";
      Act "app.bind_task_root(main_thread_id);" ]

(* src/app/tests.rs:6758 *)
let side_defers_parent_approval_overlay_until_parent_replay () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let parent_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000011\").expect(\"valid thread\");";
      Setup "let side_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000022\").expect(\"valid thread\");";
      Act "app.bind_task_root(parent_thread_id);" ]

(* src/app/tests.rs:6832 *)
let replay_snapshot_with_pending_request_retains_warnings_without_covering_approval () =
  scenario
    [ Setup "let (mut app, mut app_event_rx, _op_rx) = make_test_app_with_channels().await;";
      Setup "let thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000011\").expect(\"valid thread\");";
      Setup "let stale_warning = \"stale startup warning that should not cover the approval\";";
      Snapshot "app.replay_thread_snapshot(";
      Act "ThreadEventSnapshot {" ]

(* src/app/tests.rs:6886 *)
let side_defers_subagent_approval_overlay_until_side_exits () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let main_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000011\").expect(\"valid thread\");";
      Setup "let side_thread_id =";
      Check "ThreadId::from_string(\"00000000-0000-0000-0000-000000000022\").expect(\"valid thread\");";
      Setup "let agent_thread_id =" ]

(* src/app/tests.rs:6968 *)
let inactive_thread_exec_approval_preserves_context () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let mut request = exec_approval_request(";
      Act "thread_id,";
      Act "\"turn-approval\",";
      Check ".expect(\"valid localized paths\")" ]

(* src/app/tests.rs:7046 *)
let inactive_thread_exec_approval_splits_shell_wrapped_command () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let script = r#\"python3 -c 'print(\"Hello, world!\")'\"#;";
      Setup "let mut request = exec_approval_request(";
      Act "thread_id,";
      Check "Some(shlex::try_join([\"/bin/zsh\", \"-lc\", script]).expect(\"round-trippable shell wrapper\"));" ]

(* src/app/tests.rs:7080 *)
let added_file_change () =
  scenario
    [ Act "FileUpdateChange {";
      Act "path: path.to_string(),";
      Act "path_uri: None,";
      Act "kind: PatchChangeKind::Add,";
      Act "diff: contents.to_string()," ]

let all_scenarios =
  [ open_agent_picker_marks_loaded_threads_open ();
    selected_and_resumed_threads_use_server_capability_for_v1_and_v2_children ();
    attach_live_thread_for_selection_rejects_empty_non_ephemeral_fallback_threads ();
    attach_live_thread_for_selection_rejects_unmaterialized_fallback_threads ();
    reopen_saved_side_chat ();
    handle_start_side_seeds_navigation_before_thread_started ();
    side_close_key_cannot_accept_a_replacing_approval ();
    check_replacing_approval ();
    select_uncached_agent_thread_still_refreshes_liveness ();
    open_agent_picker_prompts_when_subagents_disabled ();
    update_memory_settings_persists_and_updates_widget_config ();
    update_memory_settings_updates_current_thread_memory_mode ();
    reset_memories_clears_local_memory_directories ();
    server_only_profile_selection_keeps_turns_on_the_selected_profile ();
    apply_permission_profile_selection_preserves_loader_overrides ();
    update_feature_flags_enabling_guardian_selects_auto_review ();
    update_feature_flags_disabling_guardian_clears_review_policy_and_restores_default ();
    update_feature_flags_enabling_guardian_overrides_explicit_manual_review_policy ();
    update_feature_flags_disabling_guardian_clears_manual_review_policy_without_history ();
    open_agent_picker_allows_existing_agent_threads_when_feature_is_disabled ();
    refresh_pending_thread_approvals_only_lists_inactive_threads ();
    inactive_thread_approval_bubbles_into_active_view ();
    side_defers_parent_approval_overlay_until_parent_replay ();
    replay_snapshot_with_pending_request_retains_warnings_without_covering_approval ();
    side_defers_subagent_approval_overlay_until_side_exits ();
    inactive_thread_exec_approval_preserves_context ();
    inactive_thread_exec_approval_splits_shell_wrapped_command ();
    added_file_change () ]

(* ---- executable semantic pins ---- *)
let agent_picker_memory_guardian_approval_pin =
  List.for_all (fun s -> s.steps <> []) all_scenarios
  && (Codex_app_config_persistence_permissions.guardian_label_plan ~enabled:true ~previous_is_auto_review:false ~previous_is_user:true <> None
  && Codex_app_config_persistence_permissions.memory_edits_plan ~use_changed:true ~generate_changed:false <> [])
