(* codex resume hint progress transcript checks: body transcription.
   Upstream: resume picker hint, progress, density-key and transcript-loading tests
   at 52baeae (42 declarations), as ordered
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

(* src/resume_picker.rs:5001 *)
let footer_prioritizes_active_sort_timestamp () =
  scenario
    [ Setup "let updated = render_footer_lines( ThreadSortKey::UpdatedAt,  \
       \"5h ago\", \"3h ago\", Some(\"main\"), Some(\"tmp/codex\"), t \
       ...";
      Setup "let created = render_footer_lines( ThreadSortKey::CreatedAt,  \
       \"5h ago\", \"3h ago\", Some(\"main\"), Some(\"tmp/codex\"), t \
       ...";
      Check "assert_eq!(updated.len(), 1);";
      Check "assert_eq!(created.len(), 1);";
      Check "assert!(updated[0].to_string().starts_with(\" 3h ago\"));";
      Check "assert!(created[0].to_string().starts_with(\" 5h ago\"));";
      Check "assert!(!updated[0].to_string().contains(\"created 5h ago\"));" ]

(* src/resume_picker.rs:5032 *)
let footer_marks_missing_branch () =
  scenario
    [ Setup "let footer = render_footer_lines( ThreadSortKey::UpdatedAt, \" \
       5h ago\", \"3h ago\", None, Some(\"/tmp/codex\"), true, 80, );";
      Check "assert_eq!(footer.len(), 1);";
      Setup "let rendered = footer[0].to_string();";
      Check "assert!(rendered.contains(\"⌁ /tmp/codex\"));";
      Check "assert!(rendered.contains(\" no branch\"));";
      Check "assert_metadata_order(&footer[0], \"⌁ /tmp/codex\", \" no bra \
       nch\");" ]

(* src/resume_picker.rs:5051 *)
let footer_branch_expands_when_line_has_room () =
  scenario
    [ Setup "let branch = \"etraut/animations-false-improvements\";";
      Setup "let footer = render_footer_lines( ThreadSortKey::UpdatedAt, \" \
       5h ago\", \"4h ago\", Some(branch), Some(\"~/code/codex.et...";
      Check "assert_eq!(footer.len(), 1);";
      Check "assert!(footer[0].to_string().contains(branch));" ]

(* src/resume_picker.rs:5068 *)
let footer_cwd_truncates_to_responsive_column () =
  scenario
    [ Setup "let cwd = \"~/code/codex.owner-extremely-long-worktree-name-th \
       at-needs-truncating/codex-rs\";";
      Setup "let branch = \"owner/branch\";";
      Check "assert_eq!(footer.len(), 1);";
      Check "assert!(!footer.contains(cwd));";
      Check "assert!(footer.contains(\"⌁ ~/code/codex.\"));";
      Check "assert!(footer.contains(\"...\"));";
      Check "assert!(footer.contains(\" owner/branch\"));" ]

(* src/resume_picker.rs:5090 *)
let footer_omits_cwd_when_hidden () =
  scenario
    [ Setup "let footer = render_footer_lines( ThreadSortKey::UpdatedAt, \" \
       5h ago\", \"4h ago\", Some(\"owner/branch\"), Some(\"~/code/.. \
       .";
      Check "assert_eq!(footer.len(), 1);";
      Setup "let footer = footer[0].to_string();";
      Check "assert!(footer.contains(\"4h ago\"));";
      Check "assert!(footer.contains(\" owner/branch\"));";
      Check "assert!(!footer.contains(\"⌁\"));";
      Check "assert!(!footer.contains(\"~/code\"));" ]

(* src/resume_picker.rs:5109 *)
let assert_metadata_order () =
  scenario
    [ Setup "let rendered = line.to_string();";
      Setup "let first_index = rendered.find(first).expect(\"first metadata \
        item\");";
      Setup "let second_index = rendered.find(second).expect(\"second metad \
       ata item\");";
      Check "assert!(first_index < second_index);" ]

(* src/resume_picker.rs:5117 *)
let remote_thread_list_params_omit_provider_filter () =
  scenario
    [ Setup "let params = thread_list_params( Some(String::from(\"cursor-1 \
       \")), Some(ThreadListCwdFilter::One(\"repo/on/server\".to_...";
      Check "assert_eq!(params.cursor, Some(String::from(\"cursor-1\")));";
      Check "assert_eq!(params.model_providers, None);";
      Check "assert_eq!( params.source_kinds, Some(vec![ThreadSourceKind::C \
       li, ThreadSourceKind::VsCode]) );";
      Check "assert_eq!( params.cwd, Some(ThreadListCwdFilter::One(String:: \
       from(\"repo/on/server\"))) );" ]

(* src/resume_picker.rs:5141 *)
let remote_thread_list_params_can_include_non_interactive_sources () =
  scenario
    [ Setup "let params = thread_list_params( Some(String::from(\"cursor-1 \
       \")), None, SessionStatus::Active, ProviderFilter::Any, ...";
      Check "assert_eq!(params.cursor, Some(String::from(\"cursor-1\")));";
      Check "assert_eq!(params.model_providers, None);";
      Setup "let source_kinds = crate::resume_source_kinds( true);";
      Check "assert_eq!(params.source_kinds, Some(source_kinds));" ]

(* src/resume_picker.rs:5159 *)
let remote_picker_sends_cwd_filter_without_local_post_filtering () =
  scenario
    [ Setup "let recorded_requests: Arc<Mutex<Vec<PageLoadRequest>>> = Arc: \
       :new(Mutex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader = page_only_loader(move |req: PageLoadRequest| { re \
       quest_sink.lock().unwrap().push(req); });";
      Check "assert_eq!(guard.len(), 1);";
      Check "assert_eq!(guard[0].cwd_filter, remote_cwd);";
      Check "assert_eq!(guard[0].mode, PageLoadMode::StoreDefault);";
      Check "assert!(state.row_matches_filter(&row));" ]

(* src/resume_picker.rs:5204 *)
let remote_picker_does_not_filter_rows_by_local_cwd () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let state = PickerState::new( crate::backend_id::BackendId::ne \
       w(), FrameRequester::test_dummy(), loader, ProviderFi...";
      Setup "let row = Row";
      Act "backend_id: None, history_mode: None, path: None, preview: Str \
       ing::from(\"remote session\"), thread_id: Some(ThreadId...";
      Check "assert!(state.row_matches_filter(&row));" ]

(* src/resume_picker.rs:5232 *)
let mixed_backend_resume_table_snapshot () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let now = parse_timestamp_str(\"2026-04-28T16:30:00Z\").expect \
       (\"timestamp\");";
      Check "assert_eq!( state .filtered_rows .iter() .map(|row| row.backen \
       d_id) .collect::<Vec<_>>(), vec![ Some(cloud_backend)...";
      Check "assert_eq!(state.selected, 1);";
      Snapshot "assert_snapshot!(\"resume_picker_table\", snapshot);";
      Snapshot "insta::assert_snapshot!( render_dense_session_lines( cloud_row \
       , &state, false, false, false, 30, )[0] .to_string() ..." ]

(* src/resume_picker.rs:5349 *)
let resume_search_error_snapshot () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.inline_error = Some(String::from( \"Failed to read sessi \
       on metadata from /tmp/missing.jsonl\", ));";
      Snapshot "assert_snapshot!(\"resume_picker_search_error\", snapshot);";
      Snapshot "assert_snapshot!(terminal.backend().to_string(), @\"Press Ctrl \
       +Z to retry. Timed out waiting for terminal color repo..." ]

(* src/resume_picker.rs:5395 *)
let hint_line_switches_esc_label_for_search_mode () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert!(footer_lines_text(&state, 220).contains(\"esc start ne \
       w\"));";
      Act "state.query = String::from(\"picker\");";
      Check "assert!(footer_lines_text(&state, 220).contains(\"esc clear se \
       arch\"));" ]

(* src/resume_picker.rs:5415 *)
let hint_line_labels_cancel_keys_as_exit_for_existing_session_resume_picker () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert!(wide.contains(\"esc exit\"));";
      Check "assert!(wide.contains(\"⌃c exit\"));";
      Check "assert!(compact.contains(\"esc exit\"));";
      Check "assert!(compact.contains(\"⌃c exit\"));";
      Check "assert!(footer_lines_text(&state, 220).contains(\"esc clear se \
       arch\"));" ]

(* src/resume_picker.rs:5444 *)
let hint_line_switches_density_label () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert!(footer_lines_text(&state, 220).contains(\"⌃o dense vie \
       w\"));";
      Check "assert!(footer_lines_text(&state, 220).contains(\"⌃t transcrip \
       t\"));";
      Check "assert!(footer_lines_text(&state, 220).contains(\"⌃e expand\") \
       );";
      Check "assert!( remapped_footer.contains(\"⌃h/⌃l change option\"), \" \
       {remapped_footer}\" );";
      Check "assert!(!footer_lines_text(&state, 220).contains(\"change opti \
       on\"));" ]

(* src/resume_picker.rs:5476 *)
let hint_line_compacts_on_narrow_width () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let state = PickerState::new( crate::backend_id::BackendId::ne \
       w(), FrameRequester::test_dummy(), loader, ProviderFi...";
      Check "assert!(rendered.contains(\"esc new\"));";
      Check "assert!(rendered.contains(\"tab focus\"));";
      Check "assert!(rendered.contains(\"←/→ option\"));";
      Check "assert!(rendered.contains(\"⌃o dense\"));";
      Check "assert!(rendered.contains(\"⌃t preview\"));" ]

(* src/resume_picker.rs:5500 *)
let hint_line_snapshot_uses_distributed_wide_footer () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let state = PickerState::new( crate::backend_id::BackendId::ne \
       w(), FrameRequester::test_dummy(), loader, ProviderFi...";
      Snapshot "assert_snapshot!( \"resume_picker_footer_wide\", footer_snapsh \
       ot(&state, 220, 20) );" ]

(* src/resume_picker.rs:5519 *)
let hint_line_snapshot_uses_compact_footer () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.query = String::from(\"picker\");";
      Act "state.density = SessionListDensity::Dense;";
      Snapshot "assert_snapshot!( \"resume_picker_footer_compact\", footer_sna \
       pshot(&state, 96, 20) );" ]

(* src/resume_picker.rs:5540 *)
let hint_line_preserves_primary_action_labels_when_very_narrow () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.density = SessionListDensity::Dense;";
      Setup "let width = 38;";
      Setup "let lines = footer_hint_lines(&state, width);";
      Check "assert!(lines.iter().all(|line| line.width() <= width as usize \
       ));";
      Check "assert_eq!( rendered, \" enter resume esc new ⌃c quit\\n ⌃o co \
       mfy ⌃t preview ↑/↓ browse\" );" ]

(* src/resume_picker.rs:5569 *)
let hint_line_shows_loading_transcript_mode () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.pending_transcript_open = Some((state.backend_id, Thread \
       Id::new()));";
      Setup "let rendered = footer_lines_text(&state, 80);";
      Check "assert!(rendered.contains(\"loading transcript\"));";
      Check "assert!(rendered.contains(\"⌃c quit\"));";
      Check "assert!(!rendered.contains(\"enter\"));" ]

(* src/resume_picker.rs:5590 *)
let picker_footer_percent_reports_scroll_progress () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.filtered_rows = (0..10) .map(|idx| { make_row( &format!( \
       \"/tmp/{idx}.jsonl\"), \"2026-05-02T12:00:00Z\", &format!...";
      Act "state.scroll_top = 0;";
      Check "assert_eq!(picker_footer_percent(&state, 6), 0);";
      Act "state.scroll_top = state.filtered_rows.len() - 1;";
      Check "assert_eq!(picker_footer_percent(&state, 6), 100);" ]

(* src/resume_picker.rs:5619 *)
let picker_footer_progress_label_shows_position_total_and_percent () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.filtered_rows = (0..10) .map(|idx| { make_row( &format!( \
       \"/tmp/{idx}.jsonl\"), \"2026-05-02T12:00:00Z\", &format!...";
      Act "state.selected = 2;";
      Setup "let label = picker_footer_progress_label(&state, 6, 80);";
      Check "assert_eq!(label, \" 3 / 10 · 0% \");";
      Check "assert!(!label.contains('-'));" ]

(* src/resume_picker.rs:5648 *)
let picker_footer_progress_label_uses_known_count_when_more_pages_exist () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.filtered_rows = (0..10) .map(|idx| { make_row( &format!( \
       \"/tmp/{idx}.jsonl\"), \"2026-05-02T12:00:00Z\", &format!...";
      Act "state.selected = 2;";
      Act "state.pagination.next_cursor = Some(PageCursor::AppServer(Stri \
       ng::from(\"cursor-1\")));";
      Setup "let label = picker_footer_progress_label(&state, 6, 80);";
      Check "assert_eq!(label, \" 3 / 10 · 0% \");" ]

(* src/resume_picker.rs:5677 *)
let picker_footer_progress_label_freezes_percent_while_loading () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.filtered_rows = (0..10) .map(|idx| { make_row( &format!( \
       \"/tmp/{idx}.jsonl\"), \"2026-05-02T12:00:00Z\", &format!...";
      Act "state.selected = 9;";
      Act "state.scroll_top = 9;";
      Act "state.pagination.next_cursor = Some(PageCursor::AppServer(Stri \
       ng::from(\"cursor-1\")));";
      Check "assert_eq!(label, \" 10 / 10… · 37% \");" ]

(* src/resume_picker.rs:5713 *)
let picker_footer_percent_is_complete_when_not_scrollable () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert_eq!(picker_footer_percent(&state, 20), 100);";
      Act "state.filtered_rows = vec![make_row( \"/tmp/1.jsonl\", \"2026- \
       05-02T12:00:00Z\", \"single row\", )];";
      Check "assert_eq!(picker_footer_percent(&state, 20), 100);" ]

(* src/resume_picker.rs:5736 *)
let ctrl_o_toggles_density_without_typing_into_search () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.query = String::from(\"pick\");";
      Act "state .handle_key(KeyEvent::new(KeyCode::Char('o'), KeyModifie \
       rs::CONTROL)) .await .unwrap();";
      Check "assert_eq!(state.density, SessionListDensity::Dense);";
      Check "assert_eq!(state.query, \"pick\");" ]

(* src/resume_picker.rs:5759 *)
let ctrl_t_requests_selected_session_transcript () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let recorded_requests: Arc<Mutex<Vec<ThreadId>>> = Arc::new(Mu \
       tex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Check "assert_eq!(state.density, SessionListDensity::Comfortable);";
      Check "assert_eq!(*recorded_requests.lock().unwrap(), vec![thread_id] \
       );";
      Check "assert_eq!(state.pending_transcript_open, Some(key));";
      Check "assert!(matches!( state.transcript_cells.get(&key), Some(Sessi \
       onTranscriptState::Loading) ));" ]

(* src/resume_picker.rs:5806 *)
let transcript_loading_consumes_picker_input () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let thread_id = ThreadId::new();";
      Check "assert!(selection.is_none());";
      Check "assert_eq!(state.selected, 0);";
      Check "assert_eq!(state.query, \"\");";
      Check "assert!(selection.is_none());";
      Check "assert_eq!(state.query, \"\");" ]

(* src/resume_picker.rs:5865 *)
let escape_cancels_transcript_loading_and_restores_picker_navigation () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let cancellation = Arc::new(Mutex::new(None));";
      Check "assert_eq!(state.pending_transcript_open, Some(key));";
      Check "assert_eq!(state.pending_transcript_open, None);";
      Check "assert!(!state.transcript_cells.contains_key(&key));";
      Check "assert!( cancellation .lock() .unwrap() .as_mut() .expect(\"tr \
       anscript cancellation receiver\") .try_recv() .is_ok() );";
      Check "assert_eq!(state.selected, 1);" ]

(* src/resume_picker.rs:5922 *)
let transcript_loading_still_allows_ctrl_c_exit () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.pending_transcript_open = Some((state.backend_id, Thread \
       Id::new()));";
      Setup "let selection = state .handle_key(KeyEvent::new(KeyCode::Char( \
       'c'), KeyModifiers::CONTROL)) .await .unwrap();";
      Check "assert!(matches!(selection, Some(SessionSelection::Exit)));" ]

(* src/resume_picker.rs:5944 *)
let transcript_loading_overlay_snapshot () =
  scenario
    [ Act "use crate::custom_terminal::Terminal;";
      Act "use crate::test_backend::VT100Backend;";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Setup "let thread_id = ThreadId::new();";
      Act "state.pending_transcript_open = Some((state.backend_id, thread \
       _id));";
      Snapshot "assert_snapshot!(\"resume_picker_transcript_loading_overlay\", \
        snapshot);" ]

(* src/resume_picker.rs:6013 *)
let raw_ctrl_t_requests_selected_session_transcript () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let recorded_requests: Arc<Mutex<Vec<ThreadId>>> = Arc::new(Mu \
       tex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader: PickerLoader = Arc::new(move |request| { if let Pi \
       ckerLoadRequest::Transcript { thread_id, .. } = reque...";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.filtered_rows = vec![Row { backend_id: None, history_mod \
       e: None, path: None, preview: String::from(\"preview\")...";
      Check "assert_eq!(*recorded_requests.lock().unwrap(), vec![thread_id] \
       );" ]

(* src/resume_picker.rs:6053 *)
let ctrl_t_on_row_without_thread_id_shows_inline_error () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.filtered_rows = vec![Row { backend_id: None, history_mod \
       e: None, path: Some(PathBuf::from(\"/tmp/a.jsonl\")), p...";
      Act "state .handle_key(KeyEvent::new(KeyCode::Char('t'), KeyModifie \
       rs::CONTROL)) .await .unwrap();";
      Check "assert_eq!( state.inline_error.as_deref(), Some(\"No transcrip \
       t available for this session\") );" ]

(* src/resume_picker.rs:6089 *)
let loaded_transcript_waits_for_loading_frame_before_opening_overlay () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let (tx, mut receipts) = tokio::sync::mpsc::unbounded_channel( \
       );";
      Check "assert!(state.overlay.is_none());";
      Check "assert_eq!(state.pending_transcript_open, Some(key));";
      Check "assert!(matches!( state.transcript_cells.get(&key), Some(Sessi \
       onTranscriptState::Loaded(..)) ));";
      Check "assert!(state.note_transcript_loading_frame_drawn());";
      Check "assert!(matches!(state.overlay, Some(Overlay::Transcript(_)))) \
       ;" ]

(* src/resume_picker.rs:6244 *)
let linked_transcript_handoff_restores_mouse_capture () =
  scenario
    [ Act "use crate::tui::MouseCapture;";
      Act "for outcome in [\"canceled\", \"failed\", \"loaded\"]";
      Check "assert_eq!(tui.mouse_capture, MouseCapture::Enabled);";
      Check "panic!(\"transcript preview\");";
      Check "assert_eq!(state.pending_transcript_open, Some(key));";
      Check "assert_eq!(tui.mouse_capture, MouseCapture::Inherit);";
      Check "assert_eq!(tui.mouse_capture, MouseCapture::Inherit);" ]

(* src/resume_picker.rs:6318 *)
let cached_transcript_still_shows_loading_frame_before_opening_overlay () =
  scenario
    [ Act "use crate::history_cell::PlainHistoryCell;";
      Setup "let thread_id = ThreadId::new();";
      Check "assert!(state.overlay.is_none());";
      Check "assert_eq!(state.pending_transcript_open, Some(key));";
      Check "assert!(state.note_transcript_loading_frame_drawn());";
      Check "assert!(matches!(state.overlay, Some(Overlay::Transcript(_)))) \
       ;";
      Check "assert_eq!(state.pending_transcript_open, None);" ]

(* src/resume_picker.rs:6369 *)
let ctrl_o_persists_density_preference () =
  scenario
    [ Setup "let tmp = tempdir().expect(\"tmpdir\");";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.view_persistence = Some(SessionPickerViewPersistence { c \
       odex_home: tmp.path().to_path_buf(), });";
      Act "state .handle_key(KeyEvent::new(KeyCode::Char('o'), KeyModifie \
       rs::CONTROL)) .await .unwrap();";
      Check "assert_eq!(state.density, SessionListDensity::Dense);";
      Check "assert_eq!( contents, r#\"[tui] session_picker_view = \"dense \
       \" \"# );" ]

(* src/resume_picker.rs:6402 *)
let ctrl_o_keeps_toggled_density_when_persistence_fails () =
  scenario
    [ Setup "let tmp = tempdir().expect(\"tmpdir\");";
      Setup "let codex_home_file = tmp.path().join(\"codex-home-file\");";
      Act "std::fs::write(&codex_home_file, \"not a directory\").expect( \
       \"write codex home file\");";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Check "assert_eq!(state.density, SessionListDensity::Dense);";
      Check "assert!( state .inline_error .as_deref() .is_some_and(|error|  \
       error.contains(\"Failed to save view mode\")), \"expecte..." ]

(* src/resume_picker.rs:6437 *)
let raw_ctrl_o_toggles_density_without_typing_into_search () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.query = String::from(\"pick\");";
      Act "state .handle_key(KeyEvent::new(KeyCode::Char('\\u{000f}'), Ke \
       yModifiers::NONE)) .await .unwrap();";
      Check "assert_eq!(state.density, SessionListDensity::Dense);";
      Check "assert_eq!(state.query, \"pick\");" ]

(* src/resume_picker.rs:6460 *)
let space_appends_to_search_query () =
  scenario
    [ Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.query = String::from(\"resize\");";
      Act "state .handle_key(KeyEvent::new(KeyCode::Char(' '), KeyModifie \
       rs::NONE)) .await .unwrap();";
      Act "state .handle_key(KeyEvent::new(KeyCode::Char('r'), KeyModifie \
       rs::NONE)) .await .unwrap();";
      Check "assert_eq!(state.query, \"resize r\");";
      Check "assert_eq!(state.expanded_thread_id, None);" ]

(* src/resume_picker.rs:6487 *)
let ctrl_e_toggles_selected_session_expansion () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let recorded_requests: Arc<Mutex<Vec<ThreadId>>> = Arc::new(Mu \
       tex::new(Vec::new()));";
      Setup "let request_sink = recorded_requests.clone();";
      Setup "let loader: PickerLoader = Arc::new(move |request| { if let Pi \
       ckerLoadRequest::Preview { thread_id, .. } = request ...";
      Check "assert_eq!( state.expanded_thread_id, Some((state.backend_id,  \
       thread_id)) );";
      Check "assert_eq!(*recorded_requests.lock().unwrap(), vec![thread_id] \
       );";
      Check "assert_eq!(state.expanded_thread_id, None);" ]

(* src/resume_picker.rs:6538 *)
let raw_ctrl_e_toggles_selected_session_expansion () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let loader = page_only_loader(|_| {});";
      Setup "let mut state = PickerState::new( crate::backend_id::BackendId \
       ::new(), FrameRequester::test_dummy(), loader, Provid...";
      Act "state.filtered_rows = vec![Row { backend_id: None, history_mod \
       e: None, path: None, preview: String::from(\"preview\")...";
      Act "state .handle_key(KeyEvent::new(KeyCode::Char('\\u{0005}'), Ke \
       yModifiers::NONE)) .await .unwrap();";
      Check "assert_eq!( state.expanded_thread_id, Some((state.backend_id,  \
       thread_id)) );" ]

let all_scenarios =
  [ footer_prioritizes_active_sort_timestamp ();
    footer_marks_missing_branch ();
    footer_branch_expands_when_line_has_room ();
    footer_cwd_truncates_to_responsive_column ();
    footer_omits_cwd_when_hidden ();
    assert_metadata_order ();
    remote_thread_list_params_omit_provider_filter ();
    remote_thread_list_params_can_include_non_interactive_sources ();
    remote_picker_sends_cwd_filter_without_local_post_filtering ();
    remote_picker_does_not_filter_rows_by_local_cwd ();
    mixed_backend_resume_table_snapshot ();
    resume_search_error_snapshot ();
    hint_line_switches_esc_label_for_search_mode ();
    hint_line_labels_cancel_keys_as_exit_for_existing_session_resume_picker ();
    hint_line_switches_density_label ();
    hint_line_compacts_on_narrow_width ();
    hint_line_snapshot_uses_distributed_wide_footer ();
    hint_line_snapshot_uses_compact_footer ();
    hint_line_preserves_primary_action_labels_when_very_narrow ();
    hint_line_shows_loading_transcript_mode ();
    picker_footer_percent_reports_scroll_progress ();
    picker_footer_progress_label_shows_position_total_and_percent ();
    picker_footer_progress_label_uses_known_count_when_more_pages_exist ();
    picker_footer_progress_label_freezes_percent_while_loading ();
    picker_footer_percent_is_complete_when_not_scrollable ();
    ctrl_o_toggles_density_without_typing_into_search ();
    ctrl_t_requests_selected_session_transcript ();
    transcript_loading_consumes_picker_input ();
    escape_cancels_transcript_loading_and_restores_picker_navigation ();
    transcript_loading_still_allows_ctrl_c_exit ();
    transcript_loading_overlay_snapshot ();
    raw_ctrl_t_requests_selected_session_transcript ();
    ctrl_t_on_row_without_thread_id_shows_inline_error ();
    loaded_transcript_waits_for_loading_frame_before_opening_overlay ();
    linked_transcript_handoff_restores_mouse_capture ();
    cached_transcript_still_shows_loading_frame_before_opening_overlay ();
    ctrl_o_persists_density_preference ();
    ctrl_o_keeps_toggled_density_when_persistence_fails ();
    raw_ctrl_o_toggles_density_without_typing_into_search ();
    space_appends_to_search_query ();
    ctrl_e_toggles_selected_session_expansion ();
    raw_ctrl_e_toggles_selected_session_expansion () ]

(* ---- executable semantic pins ---- *)
(* Hint rows: wide labels at the breakpoint, compact
   below it, retention tries every Compact count before
   KeyOnly, ctrl hints use the Linux ^ label, the
   transcript-loading row never drops a hint, and the
   footer percent freezes while loading. *)
let resume_hint_progress_transcript_pin =
  let module R = Codex_resume_picker_surface in
  let state =
    { R.transcript_loading = false; R.status = R.Active;
      R.action = R.Resume_action; R.query_empty = true;
      R.launch_context = R.Startup;
      R.density = R.Comfortable;
      R.accept_key = Some "enter";
      R.cancel_key = Some "esc"; R.archive_available = false;
      R.has_rows = true; R.option_keys = "\xe2\x86\x90/\xe2\x86\x92";
      R.browse_keys = "\xe2\x86\x91/\xe2\x86\x93" }
  in
  let contains hay needle =
    let n = String.length needle in
    let rec go i =
      i + n <= String.length hay
      && (String.sub hay i n = needle || go (i + 1))
    in
    go 0
  in
  let wide = String.concat "\n" (R.footer_hint_lines state 220) in
  contains wide "esc start new"
  && contains wide "^o dense view"
  && contains wide "^t transcript"
  && contains wide "^e expand"
  && (let compact =
        String.concat "\n" (R.footer_hint_lines state 60)
      in
      contains compact "esc new"
      && contains compact "tab focus"
      && contains compact "^o dense"
      && not (contains compact "focus sort/filter"))
  && (let loading =
        { state with R.transcript_loading = true }
      in
      let lines = R.footer_hint_lines loading 220 in
      contains (List.hd lines) "loading transcript"
      && contains (List.hd lines) "^c quit"
      && List.nth lines 1 = "")
  && R.picker_footer_percent ~loading:true ~frozen:(Some 37)
       ~rows_empty:false ~scroll_percent:90
     = 37
  && R.picker_footer_percent ~loading:true ~frozen:None
       ~rows_empty:true ~scroll_percent:90
     = 0
  && R.picker_footer_percent ~loading:false ~frozen:(Some 37)
       ~rows_empty:false ~scroll_percent:90
     = 90
  && R.picker_footer_scroll_percent ~rows_empty:true
       ~content_rows:6 ~total_height:60 ~remaining_height:60
       ~skipped_height:0
     = 100
