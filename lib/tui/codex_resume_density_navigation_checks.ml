(* codex resume density navigation checks: body transcription.
   Upstream: resume picker density, paging, sort/filter and navigation tests
   at 52baeae (33 declarations), as ordered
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

(* src/resume_picker.rs:6575 *)
let toolbar_renders_sort_and_filter_tabs () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.set_repo_filter_available( true);";
      Setup "let width: u16 = 100;";
      Snapshot "assert_snapshot!( \"resume_picker_search_line_sort_filter_tabs \
       \", terminal.backend().to_string() );" ]

(* src/resume_picker.rs:6610 *)
let toolbar_compacts_on_narrow_width () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let state = PickerState::new( crate::backend_id::BackendId::ne \
       w(), FrameRequester::test_dummy(), loader, ProviderFi...";
      Setup "let line = toolbar_for_width(&state, 40).to_string();";
      Check "assert!(line.contains(\"Filter: Cwd \"));";
      Check "assert!(line.contains(\" Active \"));";
      Check "assert!(line.contains(\"Sort: Updated \"));";
      Check "assert!(line.find(\"Filter: Cwd \") < line.find(\"Sort: Update \
       d \"));" ]

(* src/resume_picker.rs:6630 *)
let dense_snapshot_row () =
  scenario
    [ Act "Row";
      Act "backend_id: None, history_mode: None, path: Some(PathBuf::from \
       (\"/tmp/a.jsonl\")), preview: String::from( \"Propose se..." ]

(* src/resume_picker.rs:6651 *)
let render_dense_row_snapshot () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let row = dense_snapshot_row();";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.density = SessionListDensity::Dense;";
      Act "state.all_rows = vec![row.clone()];" ]

(* src/resume_picker.rs:6691 *)
let dense_session_snapshot_omits_cwd_in_cwd_filter () =
  scenario
    [ Snapshot "assert_snapshot!( \"resume_picker_dense_cwd\", render_dense_ro \
       w_snapshot( false, Some(PathBuf::from( \"/Users/felipe.c..." ]

(* src/resume_picker.rs:6705 *)
let dense_session_snapshot_drops_metadata_when_narrow () =
  scenario
    [ Snapshot "assert_snapshot!( \"resume_picker_dense_narrow\", render_dense \
       _row_snapshot( true, None, 48, ) );" ]

(* src/resume_picker.rs:6715 *)
let dense_session_line_prefers_thread_name_over_preview () =
  scenario
    [ Setup "let mut row = dense_snapshot_row();";
      Act "row.preview = String::from(\"Raw conversation preview\");";
      Act "row.thread_name = Some(String::from(\"Named session\"));";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert!(rendered.contains(\"Named session\"));";
      Check "assert!(!rendered.contains(\"Raw conversation preview\"));" ]

(* src/resume_picker.rs:6747 *)
let dense_selected_summary_line_uses_full_width_selection_style () =
  scenario
    [ Setup "let line = dense_summary_line(DenseSummaryInput { unread: fals \
       e, marker: selection_marker( true, false), date: \"15m...";
      Check "assert_eq!(line.width(), 80);";
      Check "assert_eq!(line.style.fg, selected_session_style().fg);";
      Check "assert_eq!(line.spans[0].content, \"› \");" ]

(* src/resume_picker.rs:6767 *)
let dense_zebra_summary_line_uses_full_width_background () =
  scenario
    [ Setup "let line = dense_summary_line(DenseSummaryInput { unread: fals \
       e, marker: selection_marker( false, false), date: \"15...";
      Check "assert_eq!(line.width(), 80);";
      Check "assert_eq!(line.style.bg, dense_zebra_style().bg);" ]

(* src/resume_picker.rs:6786 *)
let comfortable_zebra_lines_use_full_width_background () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.relative_time_reference = Some(parse_timestamp_str(\"202 \
       6-05-02T12:00:00Z\").expect(\"timestamp\"));";
      Setup "let row = make_row( \"/tmp/a.jsonl\", \"2026-05-02T11:45:00Z\" \
       , \"Zebra comfortable row\", );";
      Check "assert_eq!(lines.len(), 2);";
      Check "assert!(lines.iter().all(|line| line.width() == 100));";
      Check "assert!( lines .iter() .all(|line| line.style.bg == dense_zebr \
       a_style().bg) );" ]

(* src/resume_picker.rs:6820 *)
let dense_session_snapshot_uses_no_blank_lines_between_rows () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut first = dense_snapshot_row();";
      Act "first.preview = String::from(\"First dense row\");";
      Setup "let mut second = dense_snapshot_row();";
      Snapshot "assert_snapshot!( \"resume_picker_dense_no_blank_lines\", term \
       inal.backend().to_string() );" ]

(* src/resume_picker.rs:6866 *)
let expanded_session_snapshot () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let thread_id = ThreadId::from_string(\"019dabc1-0ef5-7431-b81 \
       c-03037f51f62c\").expect(\"thread id\");";
      Setup "let row = Row";
      Act "backend_id: None, history_mode: None, path: Some(PathBuf::from \
       (\"/tmp/a.jsonl\")), preview: String::from(\"Investigate...";
      Snapshot "assert_snapshot!(\"resume_picker_expanded_session\", rendered) \
       ;" ]

(* src/resume_picker.rs:6941 *)
let narrow_session_snapshot () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let row = Row";
      Act "backend_id: None, history_mode: None, path: Some(PathBuf::from \
       (\"/tmp/a.jsonl\")), preview: String::from(\"Investigate...";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Snapshot "assert_snapshot!( \"resume_picker_narrow_session\", terminal.b \
       ackend().to_string() );" ]

(* src/resume_picker.rs:6994 *)
let session_list_more_indicators_snapshot () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let now = parse_timestamp_str(\"2026-04-28T16:30:00Z\").expect \
       (\"timestamp\");";
      Act "state.all_rows = (0..5) .map(|idx| Row { backend_id: None, his \
       tory_mode: None, path: Some(PathBuf::from(format!(\"/t...";
      Snapshot "assert_snapshot!( \"resume_picker_more_indicators\", terminal. \
       backend().to_string() );" ]

(* src/resume_picker.rs:7049 *)
let density_toggle_clears_stale_more_indicator () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let now = parse_timestamp_str(\"2026-04-28T16:30:00Z\").expect \
       (\"timestamp\");";
      Check "assert!(terminal.backend().to_string().contains(\"↓ more\"));";
      Check "assert!(!terminal.backend().to_string().contains(\"↓ more\"));" ]

(* src/resume_picker.rs:7110 *)
let pageless_scrolling_deduplicates_and_keeps_order () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.reset_pagination();";
      Act "state.ingest_page(page( vec![ make_row(\"/tmp/a.jsonl\", \"202 \
       5-01-03T00:00:00Z\", \"third\"), make_row(\"/tmp/b.jsonl\", \" \
       ...";
      Act "state.ingest_page(page( vec![ make_row(\"/tmp/a.jsonl\", \"202 \
       5-01-03T00:00:00Z\", \"duplicate\"), make_row(\"/tmp/c.jsonl.. \
       .";
      Check "assert_eq!(previews, vec![\"third\", \"second\", \"first\", \" \
       very old\"]);";
      Check "assert_eq!(unique_paths.len(), 4);" ]

(* src/resume_picker.rs:7166 *)
let page_ingestion_globally_sorts_rows_and_preserves_selection () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.sort_key = ThreadSortKey::CreatedAt;";
      Check "assert_eq!( state .filtered_rows .iter() .map(|row| row.previe \
       w.as_str()) .collect::<Vec<_>>(), vec![\"newest create...";
      Check "assert_eq!(state.filtered_rows[state.selected].preview, \"sele \
       cted\");";
      Check "assert_eq!( state .filtered_rows .iter() .map(|row| row.previe \
       w.as_str()) .collect::<Vec<_>>(), vec![\"newest update...";
      Check "assert_eq!(state.filtered_rows[state.selected].preview, \"sele \
       cted\");" ]

(* src/resume_picker.rs:7239 *)
let ensure_minimum_rows_prefetches_when_underfilled () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader = page_only_loader(move |req: PageLoadRequest| { re \
       quest_sink.lock().unwrap().push(req); });";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert!(recorded_requests.lock().unwrap().is_empty());";
      Check "assert_eq!(guard.len(), 1);";
      Check "assert!(guard[0].search_token.is_none());" ]

(* src/resume_picker.rs:7274 *)
let ensure_minimum_rows_does_not_prefetch_when_comfortable_cards_fill_view () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader = page_only_loader(move |req: PageLoadRequest| { re \
       quest_sink.lock().unwrap().push(req); });";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.reset_pagination();";
      Act "state.ingest_page(page( vec![ make_row(\"/tmp/a.jsonl\", \"202 \
       5-01-01T00:00:00Z\", \"one\"), make_row(\"/tmp/b.jsonl\", \"20 \
       ...";
      Check "assert!(recorded_requests.lock().unwrap().is_empty());" ]

(* src/resume_picker.rs:7310 *)
let ensure_minimum_rows_still_prefetches_when_dense_rows_underfill_view () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader = page_only_loader(move |req: PageLoadRequest| { re \
       quest_sink.lock().unwrap().push(req); });";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.density = SessionListDensity::Dense;";
      Check "assert_eq!(guard.len(), 1);";
      Check "assert!(guard[0].search_token.is_none());" ]

(* src/resume_picker.rs:7347 *)
let list_viewport_width_matches_rendered_list_inset () =
  scenario
    [ Check "assert_eq!(list_viewport_width( 80), 76);";
      Check "assert_eq!(list_viewport_width( 3), 0);" ]

(* src/resume_picker.rs:7353 *)
let toggle_sort_key_reloads_with_new_sort () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader = page_only_loader(move |req: PageLoadRequest| { re \
       quest_sink.lock().unwrap().push(req); });";
      Check "assert_eq!(guard.len(), 1);";
      Check "assert_eq!(guard[0].sort_key, ThreadSortKey::UpdatedAt);";
      Check "assert_eq!(guard.len(), 2);";
      Check "assert_eq!(guard[1].sort_key, ThreadSortKey::CreatedAt);" ]

(* src/resume_picker.rs:7396 *)
let default_filter_focus_arrows_reload_with_new_filter () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Check "assert_eq!(guard.len(), 1);";
      Check "assert_eq!(guard[0].cwd_filter, Some(PathBuf::from(\"/tmp/proj \
       ect\")));";
      Check "assert_eq!(state.filter_mode, SessionFilterMode::All);";
      Check "assert_eq!(state.filter_mode, SessionFilterMode::All);";
      Check "assert_eq!( (request.filter_mode, request.cwd_filter.as_deref( \
       )), (filter_mode, expected_cwd) );" ]

(* src/resume_picker.rs:7449 *)
let all_filter_can_switch_back_to_cwd_when_cwd_candidate_exists () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader = page_only_loader(move |req: PageLoadRequest| { re \
       quest_sink.lock().unwrap().push(req); });";
      Check "assert_eq!(guard.len(), 1);";
      Check "assert_eq!(guard[0].cwd_filter, None);";
      Check "assert_eq!(guard.len(), 2);";
      Check "assert_eq!(guard[1].cwd_filter, Some(PathBuf::from(\"/tmp/proj \
       ect\")));" ]

(* src/resume_picker.rs:7484 *)
let status_changes_when_directory_filter_is_unavailable () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Check "assert_eq!( toolbar_for_width(&state, 80) .to_string() .matche \
       s(\"Cwd\") .count(), 0 );";
      Check "assert_eq!(guard.len(), 2);";
      Check "assert_eq!(guard[0].status, SessionStatus::Active);";
      Check "assert_eq!(guard[0].cwd_filter, None);";
      Check "assert_eq!(guard[1].status, SessionStatus::Archived);" ]

(* src/resume_picker.rs:7532 *)
let page_navigation_uses_view_rows () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert_eq!(state.selected, 0);";
      Check "assert_eq!(state.selected, 5);";
      Check "assert_eq!(state.selected, 10);";
      Check "assert_eq!(state.selected, 5);";
      Check "assert_eq!(state.selected, 19);" ]

(* src/resume_picker.rs:7613 *)
let page_and_jump_navigation_use_list_keymap () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert_eq!(state.selected, 0);";
      Check "assert_eq!(state.selected, 5);";
      Check "assert_eq!(state.selected, 0);";
      Check "assert_eq!(state.selected, 19);";
      Check "assert_eq!(state.selected, 0);" ]

(* src/resume_picker.rs:7676 *)
let ctrl_c_exits_even_when_cancel_is_remapped_to_ctrl_c () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.keymap.list.cancel = vec![crate::key_hint::ctrl(KeyCode: \
       :Char('c'))];";
      Setup "let selection = state .handle_key(KeyEvent::new(KeyCode::Char( \
       'c'), KeyModifiers::CONTROL)) .await .unwrap();";
      Check "assert!(matches!(selection, Some(SessionSelection::Exit)));" ]

(* src/resume_picker.rs:7698 *)
let end_jumps_to_last_known_row_and_starts_loading_more () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader = page_only_loader(move |req: PageLoadRequest| { re \
       quest_sink.lock().unwrap().push(req); });";
      Check "assert_eq!(state.selected, 9);";
      Check "assert!(state.pagination.is_loading());";
      Check "assert_eq!(recorded_requests.lock().unwrap().len(), 1);";
      Check "assert_eq!( picker_footer_progress_label(&state, 5, 80), \" 10 \
        / 10… · 100% \" );" ]

(* src/resume_picker.rs:7747 *)
let enter_on_row_without_resolvable_thread_id_shows_inline_error () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let row = Row";
      Act "backend_id: None, history_mode: None, path: Some(PathBuf::from \
       (\"/tmp/missing.jsonl\")), preview: String::from(\"missi...";
      Act "state.all_rows = vec![row.clone()];";
      Check "assert!(selection.is_none());";
      Check "assert_eq!( state.inline_error, Some(String::from( \"Failed to \
        read session metadata from /tmp/missing.jsonl\" )) );" ]

(* src/resume_picker.rs:7789 *)
let enter_on_pathless_thread_uses_thread_id () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let thread_id = ThreadId::new();";
      Setup "let row = Row";
      Act "backend_id: None, history_mode: None, path: None, preview: Str \
       ing::from(\"pathless thread\"), thread_id: Some(thread_...";
      Act "state.all_rows = vec![row.clone()];";
      Act "state.filtered_rows = vec![row];" ]

(* src/resume_picker.rs:7834 *)
let app_server_row_keeps_pathless_threads () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let thread = Thread";
      Act "originator: None, environments: None, id: thread_id.to_string( \
       ), extra: None, session_id: thread_id.to_string(), fo...";
      Setup "let row = row_from_app_server_thread(thread).expect(\"row shou \
       ld be preserved\");";
      Check "assert_eq!(row.path, None);";
      Check "assert_eq!(row.thread_id, Some(thread_id));";
      Check "assert_eq!(row.thread_name, Some(String::from(\"Named thread\" \
       )));" ]

(* src/resume_picker.rs:7881 *)
let thread_to_transcript_cells_renders_core_message_types () =
  scenario
    [ Act "use crate::thread_transcript::thread_to_transcript_cells;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert!(rendered.contains(\"hello from user\"));";
      Check "assert!(rendered.contains(\"hello from assistant\"));";
      Check "assert!(rendered.contains(\"Proposed Plan\"));";
      Check "assert!(rendered.contains(\"Do the thing\"));";
      Snapshot "insta::assert_snapshot!(rendered.lines().last().unwrap(), @\"■ \
        Connection lost\");" ]

let all_scenarios =
  [ toolbar_renders_sort_and_filter_tabs ();
    toolbar_compacts_on_narrow_width ();
    dense_snapshot_row ();
    render_dense_row_snapshot ();
    dense_session_snapshot_omits_cwd_in_cwd_filter ();
    dense_session_snapshot_drops_metadata_when_narrow ();
    dense_session_line_prefers_thread_name_over_preview ();
    dense_selected_summary_line_uses_full_width_selection_style ();
    dense_zebra_summary_line_uses_full_width_background ();
    comfortable_zebra_lines_use_full_width_background ();
    dense_session_snapshot_uses_no_blank_lines_between_rows ();
    expanded_session_snapshot ();
    narrow_session_snapshot ();
    session_list_more_indicators_snapshot ();
    density_toggle_clears_stale_more_indicator ();
    pageless_scrolling_deduplicates_and_keeps_order ();
    page_ingestion_globally_sorts_rows_and_preserves_selection ();
    ensure_minimum_rows_prefetches_when_underfilled ();
    ensure_minimum_rows_does_not_prefetch_when_comfortable_cards_fill_view ();
    ensure_minimum_rows_still_prefetches_when_dense_rows_underfill_view ();
    list_viewport_width_matches_rendered_list_inset ();
    toggle_sort_key_reloads_with_new_sort ();
    default_filter_focus_arrows_reload_with_new_filter ();
    all_filter_can_switch_back_to_cwd_when_cwd_candidate_exists ();
    status_changes_when_directory_filter_is_unavailable ();
    page_navigation_uses_view_rows ();
    page_and_jump_navigation_use_list_keymap ();
    ctrl_c_exits_even_when_cancel_is_remapped_to_ctrl_c ();
    end_jumps_to_last_known_row_and_starts_loading_more ();
    enter_on_row_without_resolvable_thread_id_shows_inline_error ();
    enter_on_pathless_thread_uses_thread_id ();
    app_server_row_keeps_pathless_threads ();
    thread_to_transcript_cells_renders_core_message_types () ]

(* ---- executable semantic pins ---- *)
(* Density/navigation surface: relative-time wording,
   scroll percent rounding and completion, list
   viewport inset, and search truncation. *)
let resume_density_navigation_pin =
  let module R = Codex_resume_picker_surface in
  R.list_viewport_width 80 = 76
  && R.list_viewport_width 2 = 0
  && R.format_relative_time 100000 (Some (100000 - 3600))
     = "1h ago"
  && R.format_relative_time 100000 (Some (100000 - 86400))
     = "1d ago"
  && R.format_relative_time_long 100000 (100000 - 3600)
     = "1 hour ago"
  && R.format_relative_time_long 100000 100000 = "now"
  && R.picker_footer_scroll_percent ~rows_empty:false
       ~content_rows:10 ~total_height:110
       ~remaining_height:110 ~skipped_height:0
     = 0
  && R.picker_footer_scroll_percent ~rows_empty:false
       ~content_rows:10 ~total_height:110
       ~remaining_height:60 ~skipped_height:50
     = 50
  && R.picker_footer_scroll_percent ~rows_empty:false
       ~content_rows:10 ~total_height:110
       ~remaining_height:10 ~skipped_height:100
     = 100
  && R.search_line ~inline_error:None ~query:"abcdefghij" 12
     = "Search: a..."
