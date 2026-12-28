(* codex resume transcript activity agent center checks: body transcription.
   Upstream: resume transcript cells/scrolling, activity groups and agent center tests
   at 52baeae (35 declarations), as ordered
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

(* ---- src/resume_picker.rs ---- *)

(* src/resume_picker.rs:7988 *)
let thread_to_transcript_cells_hides_raw_reasoning_when_not_enabled () =
  scenario
    [ Act "use crate::thread_transcript::thread_to_transcript_cells;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let thread = Thread";
      Act "originator: None, environments: None, id: thread_id.to_string( \
       ), extra: None, session_id: thread_id.to_string(), fo...";
      Setup "let hidden = thread_to_transcript_cells( thread.clone(), RawRe \
       asoningVisibility::Hidden, None, ) .into_iter() .flat...";
      Check "assert!(!hidden.contains(\"private raw chain of thought\"));";
      Check "assert!(visible.contains(\"private raw chain of thought\"));" ]

(* src/resume_picker.rs:8070 *)
let thread_to_transcript_cells_retains_summary_and_raw_reasoning_when_enabled () =
  scenario
    [ Act "use crate::thread_transcript::thread_to_transcript_cells;";
      Setup "let thread_id = ThreadId::new();";
      Setup "let thread = Thread";
      Act "originator: None, environments: None, id: thread_id.to_string( \
       ), extra: None, session_id: thread_id.to_string(), fo...";
      Setup "let rendered = thread_to_transcript_cells( thread, RawReasonin \
       gVisibility::Visible, None, ) .into_iter() .flat_map(...";
      Check "assert_eq!(rendered, \"• public summary\\n \\n raw reasoning c \
       ontent\");" ]

(* src/resume_picker.rs:8141 *)
let moving_to_last_card_scrolls_when_cards_exceed_viewport () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let mut items = Vec::new();";
      Act "for idx in 0..3";
      Check "assert_eq!(state.scroll_top, 1);";
      Check "assert_eq!(state.selected, 2);";
      Check "assert_eq!(state.scroll_top, 2);" ]

(* src/resume_picker.rs:8184 *)
let up_from_bottom_keeps_viewport_stable_when_card_remains_visible () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let mut items = Vec::new();";
      Act "for idx in 0..10";
      Check "assert_eq!(initial_top, state.filtered_rows.len().saturating_s \
       ub(1));";
      Check "assert_eq!(state.scroll_top, initial_top.saturating_sub(1));";
      Check "assert_eq!(state.selected, state.filtered_rows.len().saturatin \
       g_sub(2));" ]

(* src/resume_picker.rs:8227 *)
let up_scrolls_only_after_crossing_top_edge () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let mut items = Vec::new();";
      Act "for idx in 0..10";
      Setup "let ts = format!(\"2025-02-{:02}T00:00:00Z\", idx + 1);";
      Check "assert_eq!(state.selected, 7);";
      Check "assert_eq!(state.scroll_top, 7);" ]

(* src/resume_picker.rs:8266 *)
let list_reports_more_rows_above_and_below () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let mut items = Vec::new();";
      Check "assert!(!state.has_more_above());";
      Check "assert!(state.has_more_below( 5));";
      Check "assert!(state.has_more_above());";
      Check "assert!(state.has_more_below( 5));" ]

(* src/resume_picker.rs:8303 *)
let set_query_loads_until_match_and_respects_scan_cap () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Check "assert_eq!(guard.len(), 1);";
      Check "assert_eq!(recorded_requests.lock().unwrap().len(), 1);";
      Check "assert_eq!(guard.len(), 2);";
      Check "assert!(state.search_state.is_active());";
      Check "assert!(state.filtered_rows.is_empty());" ]

(* src/resume_picker.rs:8454 *)
let paste_appends_to_existing_query () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.query = String::from(\"resize\");";
      Act "state.handle_paste(String::from(\"results\"));";
      Check "assert_eq!(state.query, \"resize results\");" ]

(* src/resume_picker.rs:8473 *)
let whitespace_only_paste_is_ignored () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.query = String::from(\"resize\");";
      Act "state.handle_paste(String::from(\" \\n\\t \"));";
      Check "assert_eq!(state.query, \"resize\");" ]

(* src/resume_picker.rs:8492 *)
let paste_uses_existing_search_loading_path () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader = page_only_loader(move |req: PageLoadRequest| { re \
       quest_sink.lock().unwrap().push(req); });";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert_eq!(state.query, \"target\");";
      Check "assert_eq!(guard.len(), 1);";
      Check "assert!(guard[0].search_token.is_some());" ]

(* src/resume_picker.rs:8530 *)
let esc_with_empty_query_starts_fresh () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let selection = state .handle_key(KeyEvent::new(KeyCode::Esc,  \
       KeyModifiers::NONE)) .await .expect(\"handle key\");";
      Check "assert!(matches!(selection, Some(SessionSelection::StartFresh) \
       ));" ]

(* src/resume_picker.rs:8551 *)
let esc_with_query_clears_search_and_preserves_selected_result () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.reset_pagination();";
      Check "assert!(selection.is_none());";
      Check "assert!(state.query.is_empty());";
      Check "assert_eq!(state.filtered_rows.len(), 2);";
      Check "assert_eq!( state.filtered_rows[state.selected].path.as_deref( \
       ), Some(Path::new(\"/tmp/beta.jsonl\")) );" ]

(* ---- src/app/activity_groups_tests.rs ---- *)

(* src/app/activity_groups_tests.rs:12 *)
let activitykind_decl =
  "enum ActivityKind { Computer, Exploration }"

(* src/app/activity_groups_tests.rs:74 *)
let older_page_hydration_keeps_pending_computer_and_exploration_completion () =
  scenario
    [ Act "for kind in [ActivityKind::Computer, ActivityKind::Exploration \
       ]";
      Setup "let mut app = make_test_app().await;";
      Act "match kind";
      Act "ActivityKind::Computer =>";
      Check "assert!(app.transcript_cells.is_empty());";
      Check "assert!( crate::chatwidget::tests::helpers::render_bottom_popu \
       p( &app.chat_widget, 80 ) .contains(\"Using computer ·...";
      Check "assert_eq!( app.chat_widget .active_cell_transcript_lines( 80) \
        .unwrap(), expected[0].transcript_lines( 80), \"{kind..." ]

(* src/app/activity_groups_tests.rs:148 *)
let trailing_reasoning_identity_rejects_identical_text_from_another_turn () =
  scenario
    [ Act "for kind in [ActivityKind::Computer, ActivityKind::Exploration \
       ]";
      Setup "let mut app = make_test_app().await;";
      Check "assert_eq!(app.transcript_cells.len(), 1);";
      Check "assert_eq!(app.transcript_cells[0].raw_lines(), expected[0].ra \
       w_lines());";
      Check "assert_eq!(app.transcript_cells.len(), 2);";
      Check "assert!(Arc::ptr_eq(&app.transcript_cells[0], &older));";
      Check "assert!(Arc::ptr_eq(&app.transcript_cells[1], &trailing));" ]

(* src/app/activity_groups_tests.rs:193 *)
let every_page_split_folds_reasoning_before_answer_and_completion_boundaries () =
  scenario
    [ Act "for kind in [ActivityKind::Computer, ActivityKind::Exploration \
       ]";
      Act "for answer in [None, Some(\"The answer\")]";
      Setup "let mut app = make_test_app().await;";
      Setup "let mut items = vec![call(\"call\", kind, \"completed\"), reas \
       oning(\"detail\")];";
      Act "if let Some(text) = answer";
      Check "assert_eq!( rendered(&app.transcript_cells), rendered(&expecte \
       d), \"{kind:?}, answer {answer:?}, split {split}\" );";
      Check "assert!(Arc::ptr_eq( app.transcript_cells.last().unwrap(), &se \
       parator ));" ]

(* src/app/activity_groups_tests.rs:255 *)
let failed_exploration_retains_following_reasoning_at_every_page_split () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let mut failed = call(\"failed\", ActivityKind::Exploration,  \
       \"failed\");";
      Act "if let ThreadItemPayload::CommandExecution";
      Act "exit_code, ..";
      Act "= &mut failed";
      Check "assert_eq!(expected.len(), 1);";
      Check "assert_eq!( rendered(&app.transcript_cells), rendered(&expecte \
       d), \"split {split}\" );" ]

(* ---- src/app/agent_center_tests.rs ---- *)

(* src/app/agent_center_tests.rs:13 *)
let wheel_down_const =
  "const WHEEL_DOWN: MouseEvent = MouseEvent { kind: ScrollDown,  \
   column: 6, row: 5, modifiers: KeyModifiers::NONE, }"

(* src/app/agent_center_tests.rs:20 *)
let painted_row () =
  scenario
    [ Act "text.lines() .position(|line| line.contains(label)) .unwrap_or \
       _else(|| panic!(\"missing {label:?} in rendered screen..." ]

(* src/app/agent_center_tests.rs:46 *)
let starting_task_follows_its_project_and_preserves_the_live_page () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let [first, last] = std::array::from_fn(|_| ThreadId::new());";
      Snapshot "insta::assert_snapshot!(rows(&view), @r\" /tmp/project-a 1 ○ F \
       irst /tmp/project-c 2 › ○ Design review ◌ Starting… ○ ...";
      Check "assert!(scrolled.contains(\"/tmp/project-c 2\"));";
      Check "assert!(scrolled.contains(\"› ○ Design review\"));";
      Check "assert!(scrolled.contains(\"Starting…\"));";
      Snapshot "insta::assert_snapshot!(rows(&view), @r\" /tmp/project-a 1 ○ F \
       irst /tmp/project-b 1 › ○ Design review ◌ Starting… /t..." ]

(* src/app/agent_center_tests.rs:109 *)
let starting_task_respects_the_status_filter () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let id = ThreadId::new();";
      Check "assert!(before.contains(\"› ● Running job\"));";
      Check "assert_eq!(rows, before.rsplit_once('\\n').unwrap().0);";
      Snapshot "insta::assert_snapshot!(footer.trim(), @\"◌ Starting task…\");";
      Check "assert!(ready.contains(\"› ○ Design review\"));";
      Check "assert!(ready.contains(\"Starting…\"));" ]

(* src/app/agent_center_tests.rs:149 *)
let task_progress_follows_the_visible_status () =
  scenario
    [ Act "use crate::app::agents_overview_view::OpeningTask;";
      Setup "let app = make_test_app().await;";
      Check "assert!(starting.contains(\"› ○ Design review\"));";
      Snapshot "insta::assert_snapshot!(starting.lines().last().unwrap().trim( \
       ), @\"◌ Starting task…\");";
      Check "assert!(pending.contains(\"Investigate retry\"));";
      Snapshot "insta::assert_snapshot!(pending.lines().last().unwrap().trim() \
       , @\"◌ Opening task…\");";
      Check "assert_eq!(label.symbol(), \"O\");" ]

(* src/app/agent_center_tests.rs:222 *)
let dot_row_shares_task_columns_before_the_pinned_group () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.config .features .enable(codex_features::Feature::TuiDots) \
        .unwrap();";
      Check "assert!(render(&view).contains(\"› ◈ Shared Dot\"));";
      Check "assert!(render(&view).contains(\"› ○ Pinned task\"));";
      Check "assert!(render(&view).contains(\"› ◈ Shared Dot\"));";
      Check "assert!(render(&view).contains(\"› ◈ Review Dot\"));";
      Check "assert!(searched.contains(\"› ◈ Shared Dot\"));" ]

(* src/app/agent_center_tests.rs:345 *)
let live_center_jumps_preserve_selection_across_refreshes () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let (tx, mut events) = tokio::sync::mpsc::unbounded_channel();";
      Act "app.app_event_tx = AppEventSender::new(tx);";
      Setup "let thread = overview_thread( ThreadId::from_u128( 42), None,  \
       \"Task\", ThreadStatus::Idle, );";
      Check "assert!(screen(&view(), 88, 14).contains(\"› Show more\"));";
      Check "assert!(!screen(&view(), 88, 14).contains(\"› Show more\"));";
      Check "assert!( std::iter::from_fn(|| events.try_recv().ok()) .any(|e \
       vent| matches!(event, AppEvent::ShowMoreAgentsOvervie..." ]

(* src/app/agent_center_tests.rs:374 *)
let live_center_keeps_status_order_across_progress_refreshes () =
  scenario
    [ Setup "let mut app = make_test_app_with_chat().await;";
      Act "app.agents_overview.view_state.lock().unwrap().grouping = Agen \
       tsOverviewGrouping::Status;";
      Check "assert_eq!(view.thread_ids(), expected);";
      Check "assert_eq!(app.agents_overview.visible_thread_ids[1], id);";
      Check "assert_eq!(app.agents_overview.visible_thread_ids[selected], i \
       ds[0]);";
      Check "assert!( view.rows[view.selected_index().unwrap()] .details .l \
       ines .is_empty() );";
      Snapshot "insta::assert_snapshot!(format!( \"Initial display:\\n{before} \
       \\n\\nAfter subagents fail under Alpha and Ready task:\\n{..." ]

(* src/app/agent_center_tests.rs:468 *)
let failed_background_worker_only_needs_attention_for_a_pending_request () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let worker_id = ThreadId::new();";
      Check "assert_eq!(view.rows[0].group, AgentsOverviewGroup::Finished);";
      Check "assert!(view.rows[0].details.lines.is_empty());";
      Check "assert_eq!(view.rows[0].group, AgentsOverviewGroup::NeedsYou);";
      Check "assert!(rendered.contains(\"● Needs input\"));";
      Check "assert!(rendered.contains(\"Waiting for approval.\"));" ]

(* src/app/agent_center_tests.rs:498 *)
let live_center_sorts_arrivals_and_status_transitions_by_update_time () =
  scenario
    [ Setup "let (app, mut events, _ops) = make_test_app_with_channels().aw \
       ait;";
      Act "app.agents_overview.view_state.lock().unwrap().grouping = Agen \
       tsOverviewGrouping::Status;";
      Check "assert_eq!( app.agents_overview_view(threads.clone(), Some(bra \
       vo)) .thread_ids(), vec![alpha, bravo, charlie] );";
      Check "assert_eq!( app.agents_overview_view(threads.clone(), Some(bra \
       vo)) .thread_ids(), vec![delta, alpha, bravo, charlie...";
      Check "assert_eq!(view.thread_ids(), vec![delta, alpha, bravo, charli \
       e]);";
      Check "assert_eq!(selected.group, AgentsOverviewGroup::Ready);";
      Check "assert!(selected.details.lines.is_empty());" ]

(* src/app/agent_center_tests.rs:630 *)
let live_center_status_order_tracks_updates_while_filtered_and_pinned () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.agents_overview.view_state.lock().unwrap().grouping = Agen \
       tsOverviewGrouping::Status;";
      Check "assert_eq!(rendered_titles(&view), vec![\"Bravo\"]);";
      Check "assert_eq!(rendered_titles(&view), vec![\"Charlie\", \"Alpha\" \
       , \"Bravo\"]);";
      Check "assert_eq!(app.agents_overview.view().revealed_threads.len(),  \
       3);";
      Check "assert!(app.agents_overview.view().revealed_threads.is_empty() \
       );";
      Check "assert!(rendered_titles(&view).is_empty());" ]

(* src/app/agent_center_tests.rs:693 *)
let live_center_columns () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let current = ThreadId::from_u128( 42);";
      Check "assert!(app.backend_registry.observe(cloud, current));";
      Check "assert!( app.backend_registry .observe(cloud, ThreadId::from_u \
       128( 43)) );";
      Check "assert!( app.backend_registry .observe(cloud, ThreadId::from_u \
       128( 47)) );";
      Check "assert!(narrow.contains(\"● Error: ☁️ Failed task\"));";
      Check "assert!( narrow .lines() .any(|line| { line.contains(\"☁️ A lo \
       nger task title\") && line.contains('…') }) );" ]

(* src/app/agent_center_tests.rs:805 *)
let holding_stop_after_wheeling_reveals_the_task_until_a_fresh_press () =
  scenario
    [ Act "use crossterm::event::KeyEventKind;";
      Setup "let (mut app, mut events, _ops) = make_test_app_with_channels( \
       ).await;";
      Act "crate::app::test_support::enable_side_retention(&mut app)?;";
      Check "assert!(!page(&app).contains(\"Working task 0\"));";
      Check "assert_eq!(page(&app), first);";
      Check "assert!(events.try_recv().is_err());";
      Check "assert_matches!(events.try_recv(), Ok(AppEvent::StopAgentsOver \
       viewThread { thread_id }) if thread_id == id);" ]

(* src/app/agent_center_tests.rs:876 *)
let live_center_pages_visible_rows_without_wrapping () =
  scenario
    [ Act "for (count, offline) in [(5, false), (30, true)]";
      Setup "let mut app = make_test_app().await;";
      Check "assert!(frame.contains(\"Paging task\"), \"{frame}\");";
      Check "assert!( !pages.ends_with(&frame), \"stationary wheel at heigh \
       t {height}\" );";
      Snapshot "insta::assert_snapshot!(archive_page, @r\" Archived ○ Paging t \
       ask 29 \");";
      Check "assert!(pages.contains(&format!(\"Paging task {index:02}\")));";
      Check "assert!( pages.contains(&branch), \"missing {branch} at height \
        {height}\" );" ]

(* src/app/agent_center_tests.rs:1071 *)
let live_center_pages_full_task_rows_and_restores_the_first_heading () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let ids = (100..130).map(ThreadId::from_u128).collect::<Vec<_> \
       >();";
      Check "assert!(first_page.contains(\"Paging task 1 \"));";
      Check "assert!(first_page.contains(\"Paging task 10 \"));";
      Check "assert_eq!(selected(&view), expected);";
      Check "assert_eq!(selected(&view), ids[0]);";
      Check "assert_eq!(selected(&view), ids[29]);" ]

(* src/app/agent_center_tests.rs:1154 *)
let live_center_navigates_sections () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Setup "let config: TuiKeymap = toml::from_str(\"[agents]\\nnext_group \
        = ['shift-down', 'shift-j', 'f8']\").unwrap();";
      Act "app.keymap = RuntimeKeymap::from_config(&config).unwrap();";
      Setup "let threads = (0..6) .map(|index| { let mut thread = overview_ \
       thread( ThreadId::from_u128(100 + index), None, &form...";
      Check "assert_eq!(selected(&view), ThreadId::from_u128(expected));";
      Check "assert!(screen(&view, 80, 18).contains(\"Search › J\"));";
      Check "assert_eq!(selected(&view), ThreadId::from_u128( 100));" ]

(* src/app/agent_center_tests.rs:1201 *)
let live_center_metadata_clips_at_grapheme_boundaries () =
  scenario
    [ Setup "let app = make_test_app().await;";
      Setup "let mut view = app.agents_overview_view( vec![overview_thread( \
        ThreadId::new(), None, \"Retained task\", ThreadStatus...";
      Check "assert!(prompt.contains(\"e\\u{301}\"));";
      Check "assert!(prompt.ends_with(\"👩\\u{200d}💻\"));";
      Check "assert_eq!( view.cursor_pos(Rect::new( 0, 0, 40, 18 )), Some(( \
       36, 3)) );";
      Check "assert!(cursor.0 < 24);";
      Snapshot "insta::assert_snapshot!(\"live_center_narrow_rename\", rendere \
       d);" ]

(* src/app/agent_center_tests.rs:1240 *)
let live_center_rename_retains_target_when_status_leaves_filter () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.chat_widget.toggle_vim_mode_and_notify();";
      Check "assert_eq!( view.cursor_style(Rect::default()), crossterm::cur \
       sor::SetCursorStyle::SteadyBar );";
      Check "assert_eq!( view.cursor_style(Rect::default()), crossterm::cur \
       sor::SetCursorStyle::DefaultUserShape );";
      Check "assert_eq!(view.rows[view.selected_index().unwrap()].thread_id \
       , other);";
      Check "assert!( matches!(&rename, AppEvent::RenameAgentsOverviewThrea \
       d { thread_id, name } if *thread_id == id && name == ...";
      Check "assert_eq!(retry.rows[retry.selected_index().unwrap()].thread_ \
       id, id);" ]

let all_scenarios =
  [ thread_to_transcript_cells_hides_raw_reasoning_when_not_enabled ();
    thread_to_transcript_cells_retains_summary_and_raw_reasoning_when_enabled ();
    moving_to_last_card_scrolls_when_cards_exceed_viewport ();
    up_from_bottom_keeps_viewport_stable_when_card_remains_visible ();
    up_scrolls_only_after_crossing_top_edge ();
    list_reports_more_rows_above_and_below ();
    set_query_loads_until_match_and_respects_scan_cap ();
    paste_appends_to_existing_query ();
    whitespace_only_paste_is_ignored ();
    paste_uses_existing_search_loading_path ();
    esc_with_empty_query_starts_fresh ();
    esc_with_query_clears_search_and_preserves_selected_result ();
    older_page_hydration_keeps_pending_computer_and_exploration_completion ();
    trailing_reasoning_identity_rejects_identical_text_from_another_turn ();
    every_page_split_folds_reasoning_before_answer_and_completion_boundaries ();
    failed_exploration_retains_following_reasoning_at_every_page_split ();
    painted_row ();
    starting_task_follows_its_project_and_preserves_the_live_page ();
    starting_task_respects_the_status_filter ();
    task_progress_follows_the_visible_status ();
    dot_row_shares_task_columns_before_the_pinned_group ();
    live_center_jumps_preserve_selection_across_refreshes ();
    live_center_keeps_status_order_across_progress_refreshes ();
    failed_background_worker_only_needs_attention_for_a_pending_request ();
    live_center_sorts_arrivals_and_status_transitions_by_update_time ();
    live_center_status_order_tracks_updates_while_filtered_and_pinned ();
    live_center_columns ();
    holding_stop_after_wheeling_reveals_the_task_until_a_fresh_press ();
    live_center_pages_visible_rows_without_wrapping ();
    live_center_pages_full_task_rows_and_restores_the_first_heading ();
    live_center_navigates_sections ();
    live_center_metadata_clips_at_grapheme_boundaries ();
    live_center_rename_retains_target_when_status_leaves_filter () ]

(* ---- executable semantic pins ---- *)
(* Agent naming for the center/overview rows and the
   resume transcript time/search wording. *)
let resume_transcript_activity_agent_center_pin =
  let module A = Codex_app_agent_navigation_workspace in
  let module R = Codex_resume_picker_surface in
  A.format_agent_picker_item_name (Some " Robie ")
    (Some "explorer") false
  = "Robie [explorer]"
  && A.format_agent_picker_item_name None (Some "explorer") false
     = "[explorer]"
  && A.format_agent_picker_item_name None None false = "Agent"
  && A.format_agent_picker_item_name None None true
     = "Main [default]"
  && R.loading_sessions_line () = "Loading sessions\xe2\x80\xa6"
  && R.render_empty_state_line ~directory_load_failed:false
       ~query:"" ~search_active:false
       ~loading_with_cursor:false
     = "No sessions yet."
  && R.render_empty_state_line ~directory_load_failed:false
       ~query:"x" ~search_active:true
       ~loading_with_cursor:false
     = "Searching\xe2\x80\xa6"
  && R.render_empty_state_line ~directory_load_failed:true
       ~query:"" ~search_active:false
       ~loading_with_cursor:false
     = "Could not load sessions. Switch to All to see other \
        backends."
