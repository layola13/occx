(* Multi-select / paste-burst / pending / picker-usage / questions checks: body transcription.
   Upstream: bottom_pane cluster (multi_select_picker 8, paste_burst 5, pending_input_preview 13, pending_thread_approvals 4, picker_usage_tests 5, questions_tests 7)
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

(* ---- src/bottom_pane/multi_select_picker.rs ---- *)

(* src/bottom_pane/multi_select_picker.rs:946 *)
let test_picker () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Act "MultiSelectPicker::builder( \"Test\".to_string(), None, \
      AppEventSender::new(tx), ) .items(items) .enable_ordering() \
      .build()" ]

(* src/bottom_pane/multi_select_picker.rs:969 *)
let non_orderable_items_cannot_move_or_be_crossed () =
  scenario
    [ Setup "let mut picker = test_picker(vec![ item( \"theme-colors\", \
      false, true, ), item( \"model\", true, false, ), item( \"branch\", \
      true, false, ), ]);";
      Check "assert!(!picker.accepts_input_when_disconnected());";
      Act "picker.move_selected_item(Direction::Down);";
      Check "assert_eq!( picker .items .iter() .map(|item| \
      item.id.as_str()) .collect::<Vec<_>>(), vec![\"theme-colors\", \
      \"model\", \"branch\"] );";
      Act "picker.handle_key_event(KeyEvent::from(KeyCode::Down));";
      Act "picker.move_selected_item(Direction::Up);";
      Check "assert_eq!( picker .items .iter() .map(|item| \
      item.id.as_str()) .collect::<Vec<_>>(), vec![\"theme-colors\", \
      \"model\", \"branch\"] );" ]

(* src/bottom_pane/multi_select_picker.rs:1008 *)
let horizontal_list_keys_reorder_orderable_items () =
  scenario
    [ Setup "let mut picker = test_picker(vec![ item( \"model\", true, \
      false, ), item( \"branch\", true, false, ), ]);";
      Act "picker.handle_key_event(KeyEvent::new(KeyCode::Char('l'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!( picker .items .iter() .map(|item| \
      item.id.as_str()) .collect::<Vec<_>>(), vec![\"branch\", \"model\"] \
      );";
      Act "picker.handle_key_event(KeyEvent::new(KeyCode::Char('h'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!( picker .items .iter() .map(|item| \
      item.id.as_str()) .collect::<Vec<_>>(), vec![\"model\", \"branch\"] \
      );" ]

(* src/bottom_pane/multi_select_picker.rs:1040 *)
let section_break_after_item_renders_separator_row () =
  scenario
    [ Setup "let picker = test_picker(vec![ item( \"theme-colors\", \
      false, true, ), item( \"model\", true, false, ), ]);";
      Setup "let rows = picker.build_rows();";
      Check "assert_eq!( rows.rows .iter() .map(|row| \
      row.name.as_str()) .collect::<Vec<_>>(), vec![\"› [ ] \
      theme-colors\", SECTION_BREAK_ROW, \" [ ] model\"] );";
      Check "assert_eq!(rows.state.selected_idx, Some(0));" ]

(* src/bottom_pane/multi_select_picker.rs:1065 *)
let searchable_plain_j_updates_query_instead_of_navigating () =
  scenario
    [ Setup "let mut picker = test_picker(vec![ item( \"alpha\", true, \
      false, ), item( \"jupiter\", true, false, ), ]);";
      Act "picker.handle_key_event(KeyEvent::new(KeyCode::Char('j'), \
      KeyModifiers::NONE));";
      Check "assert_eq!(picker.search_query, \"j\");";
      Check "assert_eq!(picker.filtered_indices, vec![1]);";
      Check "assert_eq!(picker.state.selected_idx, Some(0));" ]

(* src/bottom_pane/multi_select_picker.rs:1083 *)
let page_and_jump_navigation_use_list_keymap () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut keymap = RuntimeKeymap::default_list();";
      Act "keymap.page_down = vec![key_hint::ctrl(KeyCode::Char('d'))];";
      Act "keymap.move_left = keymap.page_down.clone();";
      Act "keymap.page_up = vec![key_hint::ctrl(KeyCode::Char('u'))];";
      Act "keymap.jump_bottom = vec![key_hint::ctrl(KeyCode::Char('e'))];";
      Act "keymap.jump_top = vec![key_hint::ctrl(KeyCode::Char('a'))];";
      Setup "let mut picker = MultiSelectPicker::builder( \
      \"Test\".to_string(), None, AppEventSender::new(tx), ) .items( \
      (0..12) .map(|idx| { item( &format!(\"item-{idx}\"), false, \
      false, ) }) .collect(), ) .list_keymap(keymap) .build();";
      Act "picker.handle_key_event(KeyEvent::from(KeyCode::PageDown));";
      Check "assert_eq!(picker.state.selected_idx, Some(0));";
      Act "picker.handle_key_event(KeyEvent::new(KeyCode::Char('d'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(picker.state.selected_idx, Some(8));";
      Act "picker.handle_key_event(KeyEvent::new(KeyCode::Char('u'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(picker.state.selected_idx, Some(0));";
      Act "picker.handle_key_event(KeyEvent::new(KeyCode::Char('e'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(picker.state.selected_idx, Some(11));";
      Act "picker.handle_key_event(KeyEvent::new(KeyCode::Char('a'), \
      KeyModifiers::CONTROL));";
      Check "assert_eq!(picker.state.selected_idx, Some(0));" ]

(* src/bottom_pane/multi_select_picker.rs:1127 *)
let short_picker_preserves_selected_row_when_overflow_spacers_yield () =
  scenario
    [ Setup "let mut picker = test_picker( (0..12) .map(|index| { \
      item( &format!(\"field-{index:02}\"), true, false, ) }) \
      .collect(), );";
      Act "picker.header = Box::new(());";
      Act "picker.handle_key_event(KeyEvent::from(KeyCode::End));";
      Setup "let mut snapshots = Vec::new();";
      Act "for height in 1..=7 { let area = Rect::new( 0, 0, 80, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "picker.render(area, &mut buf);";
      Setup "let text = buf .content .chunks(usize::from(area.width)) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() .trim_end() .to_string() }) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Act "if height >= 4 { assert!(text.contains(\"› [ ] field-11\"), \
      \"{text}\");";
      Act "} assert_eq!(picker.state.selected_idx, Some(11));";
      Act "snapshots.push(format!(\"height={height}\\n{text}\"));";
      Act "} picker.toggle_selected();";
      Check "assert_eq!( picker .items .iter() .filter(|item| \
      item.enabled) .map(|item| item.id.as_str()) \
      .collect::<Vec<_>>(), [\"field-11\"] );";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/bottom_pane/multi_select_picker.rs:1178 *)
let picker_appearance_renders_checkboxes_preview_and_overflow () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let mut picker = MultiSelectPicker::builder( \"Status \
      line\".to_string(), None, AppEventSender::new(tx), ) .items( \
      (0..12) .map(|index| MultiSelectItem { id: \
      format!(\"field-{index}\"), name: format!(\"Field {index}\"), \
      description: Some(\"Stat ...";
      Setup "let render = |picker: &MultiSelectPicker| { let area = \
      Rect::new( 0, 0, 48, picker.desired_height( 48), );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "picker.render(area, &mut buf);";
      Act "buf };";
      Setup "let first = render(&picker);";
      Act "picker.handle_key_event(KeyEvent::from(KeyCode::End));";
      Act "picker.toggle_selected();";
      Act "picker.move_selected_item(Direction::Up);";
      Setup "let last = render(&picker);";
      Act "picker.handle_key_event(KeyEvent::new(KeyCode::Char('z'), \
      KeyModifiers::NONE));";
      Setup "let empty = render(&picker);";
      Snapshot "insta::assert_snapshot!(format!( \"First \
      page:\\n{first:?}\\nLast page:\\n{last:?}\\nNo matches:\\n{empty:?}\" \
      ));" ]

(* ---- src/bottom_pane/paste_burst.rs ---- *)

(* src/bottom_pane/paste_burst.rs:526 *)
let ascii_first_char_is_held_then_flushes_as_typed () =
  scenario
    [ Setup "let mut burst = PasteBurst::default();";
      Setup "let t0 = Instant::now();";
      Check "assert!(matches!( burst.on_plain_char('a', t0), \
      CharDecision::RetainFirstChar ));";
      Setup "let t1 = t0 + PasteBurst::recommended_flush_delay() + \
      Duration::from_millis(1);";
      Check "assert!(matches!(burst.flush_if_due(t1), \
      FlushResult::Typed('a')));";
      Check "assert!(!burst.is_active());" ]

(* src/bottom_pane/paste_burst.rs:542 *)
let ascii_two_fast_chars_start_buffer_from_pending_and_flush_as_paste () =
  scenario
    [ Setup "let mut burst = PasteBurst::default();";
      Setup "let t0 = Instant::now();";
      Check "assert!(matches!( burst.on_plain_char('a', t0), \
      CharDecision::RetainFirstChar ));";
      Setup "let t1 = t0 + Duration::from_millis(1);";
      Check "assert!(matches!( burst.on_plain_char('b', t1), \
      CharDecision::BeginBufferFromPending ));";
      Act "burst.append_char_to_buffer('b', t1);";
      Setup "let t2 = t1 + PasteBurst::recommended_active_flush_delay() \
       + Duration::from_millis(1);";
      Check "assert!(matches!( burst.flush_if_due(t2), \
      FlushResult::Paste(ref s) if s == \"ab\" ));" ]

(* src/bottom_pane/paste_burst.rs:567 *)
let flush_before_modified_input_includes_pending_first_char () =
  scenario
    [ Setup "let mut burst = PasteBurst::default();";
      Setup "let t0 = Instant::now();";
      Check "assert!(matches!( burst.on_plain_char('a', t0), \
      CharDecision::RetainFirstChar ));";
      Check "assert_eq!(burst.flush_before_modified_input(), \
      Some(\"a\".to_string()));";
      Check "assert!(!burst.is_active());" ]

(* src/bottom_pane/paste_burst.rs:582 *)
let decide_begin_buffer_only_triggers_for_pastey_prefixes () =
  scenario
    [ Setup "let mut burst = PasteBurst::default();";
      Setup "let now = Instant::now();";
      Check "assert!( burst .decide_begin_buffer(now, \"ab\", 2) \
      .is_none() );";
      Check "assert!(!burst.is_active());";
      Setup "let grab = burst .decide_begin_buffer(now, \"a b\", 2) \
      .expect(\"whitespace should be considered paste-like\");";
      Check "assert_eq!(grab.start_byte, 1);";
      Check "assert_eq!(grab.grabbed, \" b\");";
      Check "assert!(burst.is_active());" ]

(* src/bottom_pane/paste_burst.rs:604 *)
let newline_suppression_window_outlives_buffer_flush () =
  scenario
    [ Setup "let mut burst = PasteBurst::default();";
      Setup "let t0 = Instant::now();";
      Check "assert!(matches!( burst.on_plain_char('a', t0), \
      CharDecision::RetainFirstChar ));";
      Setup "let t1 = t0 + Duration::from_millis(1);";
      Check "assert!(matches!( burst.on_plain_char('b', t1), \
      CharDecision::BeginBufferFromPending ));";
      Act "burst.append_char_to_buffer('b', t1);";
      Setup "let t2 = t1 + PasteBurst::recommended_active_flush_delay() \
       + Duration::from_millis(1);";
      Check "assert!(matches!(burst.flush_if_due(t2), \
      FlushResult::Paste(ref s) if s == \"ab\"));";
      Check "assert!(!burst.is_active());";
      Check "assert!(burst.newline_should_insert_instead_of_submit(t2));";
      Setup "let t3 = t1 + PASTE_ENTER_SUPPRESS_WINDOW + \
      Duration::from_millis(1);";
      Check "assert!(!burst.newline_should_insert_instead_of_submit(t3));" ]

(* ---- src/bottom_pane/pending_input_preview.rs ---- *)

(* src/bottom_pane/pending_input_preview.rs:302 *)
let desired_height_empty () =
  scenario
    [ Setup "let queue = PendingInputPreview::new();";
      Check "assert_eq!(queue.desired_height( 40), 0);" ]

(* src/bottom_pane/pending_input_preview.rs:308 *)
let oversized_preview_urls_keep_complete_destinations () =
  scenario
    [ Setup "let url = \"https://github.com/openai/codex/pull/12345?diff \
      =split\";";
      Act "for section in 0..3 { let mut queue = PendingInputPreview::new();";
      Setup "let messages = match section { 0 => &mut \
      queue.pending_steers, 1 => &mut queue.rejected_steers, 2 => \
      &mut queue.queued_messages, _ => unreachable!(), };";
      Act "messages.push(format!(\"Review {url}\"));";
      Setup "let area = Rect::new(0, 0, 32, queue.desired_height( 32));";
      Setup "let mut buf = Buffer::empty(area);";
      Act "queue.render(area, &mut buf);";
      Setup "let linked = buf .content .iter() .filter(|cell| \
      cell.symbol().contains(\"\\x1b]8;;\")) .map(|cell| { \
      assert!(cell.symbol().starts_with(&format!(\"\\x1b]8;;{url}\\x07\")) \
      ); crate::terminal_hyperlinks::strip_osc8(cell.symbol()) }) \
      .collect::<Str ...";
      Check "assert!(!linked.is_empty() && url.starts_with(&linked));";
      Act "if section == 2 { let visible = buf .content .chunks(32) \
      .map(|row| { row.iter() .map(|cell| \
      crate::terminal_hyperlinks::strip_osc8(cell.symbol())) \
      .collect::<String>() }) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "assert_snapshot!(\"render_oversized_preview_url\", visible);";
      Act "} }" ]

(* src/bottom_pane/pending_input_preview.rs:349 *)
let narrow_preview_clips_the_overflow_and_edit_hint () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue .queued_messages \
      .push(\"First\\nSecond\\nThird\\nFourth\".to_string());";
      Setup "let width = 4;";
      Setup "let area = Rect::new(0, 0, width, queue.desired_height(width));";
      Setup "let mut buf = Buffer::empty(area);";
      Act "queue.render(area, &mut buf);";
      Snapshot "assert_snapshot!(\"render_narrow_preview\", \
      format!(\"{buf:?}\"));" ]

(* src/bottom_pane/pending_input_preview.rs:362 *)
let render_one_message () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue.queued_messages.push(\"Hello, world!\".to_string());";
      Setup "let width = 40;";
      Setup "let height = queue.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!(\"render_one_message\", \
      format!(\"{buf:?}\"));" ]

(* src/bottom_pane/pending_input_preview.rs:373 *)
let render_two_messages () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue.queued_messages.push(\"Hello, world!\".to_string());";
      Act "queue .queued_messages .push(\"This is another \
      message\".to_string());";
      Setup "let width = 40;";
      Setup "let height = queue.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!(\"render_two_messages\", \
      format!(\"{buf:?}\"));" ]

(* src/bottom_pane/pending_input_preview.rs:387 *)
let render_more_than_three_messages () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue.queued_messages.push(\"Hello, world!\".to_string());";
      Act "queue .queued_messages .push(\"This is another \
      message\".to_string());";
      Act "queue .queued_messages .push(\"This is a third \
      message\".to_string());";
      Act "queue .queued_messages .push(\"This is a fourth \
      message\".to_string());";
      Setup "let width = 40;";
      Setup "let height = queue.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!(\"render_more_than_three_messages\", \
      format!(\"{buf:?}\"));" ]

(* src/bottom_pane/pending_input_preview.rs:407 *)
let render_wrapped_message () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue .queued_messages .push(\"This is a longer message \
      that should be wrapped\".to_string());";
      Act "queue .queued_messages .push(\"This is another \
      message\".to_string());";
      Setup "let width = 40;";
      Setup "let height = queue.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!(\"render_wrapped_message\", \
      format!(\"{buf:?}\"));" ]

(* src/bottom_pane/pending_input_preview.rs:423 *)
let render_many_line_message () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue .queued_messages .push(\"This is\\na message\\nwith \
      many\\n\\nlines\".to_string());";
      Setup "let width = 40;";
      Setup "let height = queue.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!(\"render_many_line_message\", \
      format!(\"{buf:?}\"));" ]

(* src/bottom_pane/pending_input_preview.rs:436 *)
let long_url_like_message_does_not_expand_into_wrapped_ellipsis_rows () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue.queued_messages.push( \
      \"example.test/api/v1/projects/alpha-team/releases/2026-02-17/bui \
      lds/1234567890/artifacts/reports/performance/summary/detail/sess \
      ion_id=abc123def456ghi789\" .to_string(), );";
      Setup "let width = 36;";
      Setup "let height = queue.desired_height(width);";
      Check "assert_eq!( height, 3, \"expected header, one message row, \
      and hint row for URL-like token\" );";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Setup "let rendered_rows = (0..height) .map(|y| { (0..width) \
      .map(|x| buf[(x, y)].symbol().chars().next().unwrap_or(' ')) \
      .collect::<String>() }) .collect::<Vec<_>>();";
      Check "assert!( !rendered_rows.iter().any(|row| \
      row.contains('…')), \"expected no wrapped-ellipsis row for \
      URL-like token, got rows: {rendered_rows:?}\" );" ]

(* src/bottom_pane/pending_input_preview.rs:468 *)
let render_one_pending_steer () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue.pending_steers.push(\"Please continue.\".to_string());";
      Setup "let width = 48;";
      Setup "let height = queue.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!(\"render_one_pending_steer\", \
      format!(\"{buf:?}\"));" ]

(* src/bottom_pane/pending_input_preview.rs:479 *)
let render_one_pending_steer_with_remapped_interrupt_binding () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue.pending_steers.push(\"Please continue.\".to_string());";
      Act "queue.set_interrupt_binding(Some(key_hint::plain(KeyCode:: \
      F(12)).into()));";
      Setup "let width = 48;";
      Setup "let height = queue.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!( \"render_one_pending_steer_with_remapped_ \
      interrupt_binding\", format!(\"{buf:?}\") );" ]

(* src/bottom_pane/pending_input_preview.rs:494 *)
let render_pending_steers_above_queued_messages () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue.pending_steers.push(\"Please continue.\".to_string());";
      Act "queue .pending_steers .push(\"Check the last command \
      output.\".to_string());";
      Act "queue .rejected_steers .push(\"Rejected steer that will be \
      retried.\".to_string());";
      Act "queue .queued_messages .push(\"Queued follow-up \
      question\".to_string());";
      Setup "let width = 52;";
      Setup "let height = queue.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!( \"render_pending_steers_above_queued_mess \
      ages\", format!(\"{buf:?}\") );" ]

(* src/bottom_pane/pending_input_preview.rs:517 *)
let render_multiline_pending_steer_uses_single_prefix_and_truncates () =
  scenario
    [ Setup "let mut queue = PendingInputPreview::new();";
      Act "queue .pending_steers .push(\"First line\\nSecond \
      line\\nThird line\\n\\nFourth line\".to_string());";
      Setup "let width = 48;";
      Setup "let height = queue.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "queue.render(Rect::new(0, 0, width, height), &mut buf);";
      Snapshot "assert_snapshot!( \"render_multiline_pending_steer_uses_sin \
      gle_prefix_and_truncates\", format!(\"{buf:?}\") );" ]

(* ---- src/bottom_pane/pending_thread_approvals.rs ---- *)

(* src/bottom_pane/pending_thread_approvals.rs:93 *)
let snapshot_rows () =
  scenario
    [ Setup "let height = widget.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "widget.render(Rect::new(0, 0, width, height), &mut buf);";
      Act "(0..height) .map(|y| { (0..width) .map(|x| buf[(x, \
      y)].symbol().chars().next().unwrap_or(' ')) \
      .collect::<String>() }) .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/bottom_pane/pending_thread_approvals.rs:109 *)
let desired_height_empty_pending_thread_approvals () =
  scenario
    [ Setup "let widget = PendingThreadApprovals::new();";
      Check "assert_eq!(widget.desired_height( 40), 0);" ]

(* src/bottom_pane/pending_thread_approvals.rs:115 *)
let render_single_thread_snapshot () =
  scenario
    [ Setup "let mut widget = PendingThreadApprovals::new();";
      Act "widget.set_threads(vec![\"Robie [explorer]\".to_string()]);";
      Snapshot "assert_snapshot!( snapshot_rows(&widget, 40).replace(' ', \
      \".\"), @r\" ..!.Approval.needed.in.Robie.[explorer]. \
      ..../subagents.to.review.requests....... \" );" ]

(* src/bottom_pane/pending_thread_approvals.rs:129 *)
let render_multiple_threads_snapshot () =
  scenario
    [ Setup "let mut widget = PendingThreadApprovals::new();";
      Act "widget.set_threads(vec![ \"Main [default]\".to_string(), \
      \"Robie [explorer]\".to_string(), \"Inspector\".to_string(), \"Extra \
      agent\".to_string(), ]);";
      Snapshot "assert_snapshot!( snapshot_rows(&widget, 44).replace(' ', \
      \".\"), @r\" ..!.Approval.needed.in.Main.[default]....... \
      ..!.Approval.needed.in.Robie.[explorer]..... \
      ..!.Approval.needed.in.Inspector............ \
      .................................. ..." ]

(* ---- src/bottom_pane/picker_usage_tests.rs ---- *)

(* src/bottom_pane/picker_usage_tests.rs:5 *)
let selection_frequency_persists_after_handoff_and_flush () =
  scenario
    [ Setup "let home = tempfile::tempdir().expect(\"temporary home\");";
      Setup "let mut usage = PickerUsage::load(home.path(), \
      HistoryPersistence::SaveAll);";
      Act "usage.mentions.record(\"skill://status\");";
      Act "usage.mentions.record(\"skill://status\");";
      Act "usage.commands.record(\"status\");";
      Setup "let mut replacement = PickerUsage::load(home.path(), \
      HistoryPersistence::SaveAll);";
      Act "replacement.inherit(&mut usage);";
      Act "replacement.flush().await;";
      Check "assert_eq!( PickerUsage::load(home.path(), \
      HistoryPersistence::SaveAll) .commands .frequencies(), \
      HashMap::from([(\"status\".to_owned(), 1)]) );";
      Check "assert_eq!( PickerUsage::load(home.path(), \
      HistoryPersistence::SaveAll) .mentions .frequencies(), \
      HashMap::from([(\"skill://status\".to_owned(), 2)]) );" ]

(* src/bottom_pane/picker_usage_tests.rs:30 *)
let changing_storage_keeps_usage_separate_and_flushes_prior_writes () =
  scenario
    [ Setup "let first_home = tempfile::tempdir().expect(\"first \
      temporary home\");";
      Setup "let second_home = tempfile::tempdir().expect(\"second \
      temporary home\");";
      Setup "let mut first = PickerUsage::load(first_home.path(), \
      HistoryPersistence::SaveAll);";
      Act "first.mentions.record(\"skill://first\");";
      Setup "let mut second = PickerUsage::load(second_home.path(), \
      HistoryPersistence::SaveAll);";
      Act "second.inherit(&mut first);";
      Act "second.mentions.record(\"skill://second\");";
      Act "second.flush().await;";
      Check "assert_eq!( ( PickerUsage::load(first_home.path(), \
      HistoryPersistence::SaveAll) .mentions .frequencies(), \
      PickerUsage::load(second_home.path(), \
      HistoryPersistence::SaveAll) .mentions .frequencies(), ), ( \
      HashMap::from([(\"skill://first\".t ..." ]

(* src/bottom_pane/picker_usage_tests.rs:57 *)
let old_selections_expire () =
  scenario
    [ Setup "let mut usage = PickerUsage::default();";
      Act "usage.mentions.record(\"skill://status\");";
      Act "for _ in 0..HISTORY_LIMIT { \
      usage.mentions.record(\"skill://other\");";
      Act "} assert_eq!( usage.mentions.frequencies(), \
      HashMap::from([(\"skill://other\".to_owned(), HISTORY_LIMIT)]) );" ]

(* src/bottom_pane/picker_usage_tests.rs:70 *)
let selection_replaces_malformed_history () =
  scenario
    [ Setup "let home = tempfile::tempdir().expect(\"temporary home\");";
      Setup "let path = home.path().join(MENTION_FILE);";
      Act "std::fs::write(&path, \"[\\\"truncated\").expect(\"write \
      malformed history\");";
      Act "persist_selection(&path, \
      \"skill://status\".to_owned()).expect(\"persist selection\");";
      Check "assert_eq!( PickerUsage::load(home.path(), \
      HistoryPersistence::SaveAll) .mentions .frequencies(), \
      HashMap::from([(\"skill://status\".to_owned(), 1)]) );" ]

(* src/bottom_pane/picker_usage_tests.rs:86 *)
let contended_lock_does_not_prevent_later_selections () =
  scenario
    [ Setup "let home = tempfile::tempdir().expect(\"temporary home\");";
      Setup "let path = home.path().join(MENTION_FILE);";
      Setup "let lock = File::create(path.with_extension(\"lock\")).expec \
      t(\"create lock file\");";
      Act "lock.lock().expect(\"hold lock\");";
      Check "assert_eq!( persist_selection(&path, \
      \"skill://blocked\".to_owned()) .expect_err(\"lock contention\") \
      .kind(), io::ErrorKind::WouldBlock );";
      Act "drop(lock);";
      Act "persist_selection(&path, \
      \"skill://status\".to_owned()).expect(\"persist selection\");";
      Check "assert_eq!( PickerUsage::load(home.path(), \
      HistoryPersistence::SaveAll) .mentions .frequencies(), \
      HashMap::from([(\"skill://status\".to_owned(), 1)]) );" ]

(* ---- src/bottom_pane/questions_tests.rs ---- *)

(* src/bottom_pane/questions_tests.rs:8 *)
let preview_pane () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel();";
      Setup "let mut pane = super::tests::test_pane(AppEventSender::new(tx));";
      Act "pane.push_async_questions(\"first\", questions);";
      Act "pane" ]

(* src/bottom_pane/questions_tests.rs:16 *)
let questions_flush_buffered_typing_and_record_activity () =
  scenario
    [ Setup "let mut pane = preview_pane(&[AsyncUserInputQuestion { \
      title: \"Which way?\".into(), options: None, }]);";
      Act "pane.question_editor().set_expanded( true);";
      Act "pane.handle_paste(\"pasted \".into());";
      Check "assert!(pane.last_composer_activity_at.is_some());";
      Act "pane.last_composer_activity_at = None;";
      Act "for ch in \"answer\".chars() { \
      pane.handle_key_event(KeyEvent::from(KeyCode::Char(ch)));";
      Act "} assert!(pane.last_composer_activity_at.is_some());";
      Act "std::thread::sleep(paste_burst::PasteBurst::recommended_ac \
      tive_flush_delay());";
      Check "assert!(pane.flush_paste_burst_if_due());";
      Check "assert_eq!( pane.questions.as_ref().unwrap().composer.curr \
      ent_text(), \"pasted answer\" );" ]

(* src/bottom_pane/questions_tests.rs:38 *)
let collapsed_preview_keeps_the_draft_and_separates_queued_messages () =
  scenario
    [ Setup "let first = format!( \"**Which** `\\x1b[31mrelease\\x1b[0m` \
      should we use\\nfor [testing](https://example.com/{})?\", \
      \"x\".repeat(512), );";
      Setup "let questions = [first.as_str(), \"Why?\", \
      \"When?\"].map(|title| AsyncUserInputQuestion { title: \
      title.into(), options: None, });";
      Setup "let render = |pane: &BottomPane| { let area = \
      Rect::new(0, 0, 48, pane.desired_height( 48));";
      Act "super::tests::render_snapshot(pane, area) .lines() \
      .map(str::trim_end) .take_while_inclusive(|line| \
      !line.starts_with('›')) .join(\"\\n\") };";
      Setup "let mut pane = preview_pane(&questions[..1]);";
      Setup "let single = render(&pane);";
      Check "assert!( pane.question_summary(ComposerRenderOptions { \
      unfocused: true, ..Default::default() }) .is_none() );";
      Act "pane.set_pending_input_preview(vec![\"Run the \
      tests\".into()], vec![], vec![]);";
      Act "pane.handle_paste(\"Look at \".into());";
      Act "pane.attach_images([PathBuf::from(\"preview.png\")]);";
      Act "pane.handle_key_event(KeyCode::Left.into());";
      Setup "let draft = pane.composer.snapshot_draft();";
      Act "pane.push_async_questions(\"more\", &questions[1..]);";
      Setup "let batch_queued = render(&pane);";
      Check "assert_eq!(pane.composer.snapshot_draft(), draft);";
      Setup "let config = toml::from_str(\"[chat]\\nedit_queued_message \
      = ['ctrl-x up']\").unwrap();";
      Act "pane.set_keymap_bindings(&RuntimeKeymap::from_config(&conf \
      ig).unwrap());";
      Setup "let editor = pane.question_editor();";
      Act "editor.set_expanded( true);";
      Act "editor.navigate( true);";
      Act "editor.set_expanded( false);";
      Setup "let summary = pane.question_summary(Default::default()).un \
      wrap();";
      Setup "let narrow = summary.lines( 18, \
      usize::MAX).iter().join(\"\\n\");";
      Check "assert_eq!( summary.lines( 8, 3).iter().join(\"\\n\"), \"2 of \
      3\\nWhy?\\n⌃x ↑\" );";
      Snapshot "insta::assert_snapshot!( \"collapsed_questions_and_queue\", \
      format!(\"{single}\\n\\n{batch_queued}\\n\\n{narrow}\") );" ]

(* src/bottom_pane/questions_tests.rs:92 *)
let collapsed_question_preview_shows_the_last_option_instead_of_a_single_remainder () =
  scenario
    [ Setup "let choices = [\"A\", \"B\", \"C\", \"D\"].map(String::from);";
      Act "for (count, expected) in [ (1, \" 1. A\"), (2, \" 1. A\\n 2. \
      B\"), (3, \" 1. A\\n 2. B\\n 3. C\"), (4, \" 1. A\\n 2. B\\n … 2 more \
      options\"), ] { let pane = preview_pane(&[AsyncUserInputQuestion \
      { title: \"Which?\".into(), options: Some(choices[..coun ...";
      Setup "let summary = pane.question_summary(Default::default()).un \
      wrap();";
      Setup "let lines = summary.lines( 48, usize::MAX);";
      Check "assert_eq!(lines[3..lines.len() - 2].iter().join(\"\\n\"), \
      expected);";
      Act "for height in 3..lines.len() { let clipped = \
      summary.lines( 48, height);";
      Check "assert!(clipped.len() <= height);";
      Check "assert_eq!(clipped.last().unwrap().to_string(), \"⇧← to \
      answer\");";
      Setup "let choices = clipped[2..clipped.len() - \
      1].iter().join(\"\\n\");";
      Setup "let group = if height >= 3 + count.min(3) { expected } \
      else { \"\" };";
      Check "assert_eq!(choices.trim(), group.trim());";
      Act "} }" ]

(* src/bottom_pane/questions_tests.rs:123 *)
let collapsed_question_preview_ends_with_a_tinted_answer_hint () =
  scenario
    [ Setup "let labels = [\"Stable\", \"Beta\", \"Canary\", \"Dev\", \
      \"Nightly\"];";
      Setup "let pane = preview_pane(&[AsyncUserInputQuestion { title: \
      \"Which release?\".into(), options: \
      Some(labels.map(String::from).to_vec()), }]);";
      Setup "let summary = pane.question_summary(Default::default()).un \
      wrap();";
      Snapshot "insta::assert_snapshot!( \"collapsed_question_choices\", \
      summary.lines( 48, usize::MAX).iter().join(\"\\n\") );";
      Act "for (fg, bg) in [ ((0, 0, 0), (255, 255, 255)), ((221, \
      198, 169), (48, 40, 37)), ] { \
      crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg, bg }, || { let gap = \
      ComposerGap::default(); let bottom = ...";
      Act "}" ]

(* src/bottom_pane/questions_tests.rs:172 *)
let question_preview_is_a_bounded_markdown_summary () =
  scenario
    [ Setup "use crate::markdown_render::question_preview;";
      Act "for (source, expected) in [ ( \"Use <main> or \
      <section>?\\n\\n<div>more</div>\", \"Use <main> or <section>?…\", ), \
      ( \"\\x1b[31mUse\\x1b[0m \
      \\x1b]8;;https://hidden\\x1b\\\\Docs\\x1b]8;;\\x1b\\\\?\", \"Use Docs?\", \
      ), (\"[](https://hidden)Read [this](https:// ...";
      Act "} let styled = question_preview(\"**A** *B* ~~C~~ `a b`\");";
      Check "assert_eq!( styled, Line::from(vec![ \"A\".bold(), \" \
      \".into(), \"B\".italic(), \" \".into(), \"C\".crossed_out(), \" \
      \".into(), \"a b\".underlined() ]) );";
      Setup "let long = format!(\"a{}\", \"\\u{301}\".repeat(5000));";
      Check "assert!(question_preview(&long).to_string().len() < 4096);";
      Setup "let link = format!(\"Which [guide](https://hidden/{long})?\");";
      Check "assert_eq!(question_preview(&link).to_string(), \"Which \
      guide…\");" ]

(* src/bottom_pane/questions_tests.rs:222 *)
let short_question_panes_preserve_activity_before_spacing () =
  scenario
    [ Setup "let mut pane = preview_pane(&[\"Which way?\", \
      \"Why?\"].map(|title| AsyncUserInputQuestion { title: \
      title.into(), options: None, }));";
      Setup "let render = |pane: &BottomPane, rows| { let gap = \
      ComposerGap::default();";
      Setup "let bottom = pane.as_renderable_with_options(ComposerRende \
      rOptions { composer_gap: Some(&gap), ..Default::default() });";
      Setup "let height = pane.composer.desired_height( 48) + rows;";
      Act "super::tests::render_snapshot(&bottom, Rect::new(0, 0, \
      48, height)) .lines() .take(usize::from(rows)) .map(str::trim) \
      .join(\"\\n\") };";
      Check "assert_eq!(render(&pane, 1), \"Which way?\");";
      Check "assert_eq!(render(&pane, 2), \"Which way?\\n⇧← to answer · \
      1 of 2\");";
      Act "pane.set_inline_banner(Some(ActionableBanner { actions: \
      vec![SelectionItem { name: \"Keep working\".into(), \
      ..Default::default() }], ..Default::default() }));";
      Check "assert!(render(&pane, 1).contains(\"Keep working\"));";
      Act "pane.set_task_running( true);";
      Act "pane.set_pending_thread_approvals(vec![\"Robie\".into()]);";
      Check "assert!(render(&pane, 1).contains(\"Working\"));";
      Check "assert!(render(&pane, 7).contains(\"Approval needed\"));";
      Act "pane.set_pending_input_preview(vec![\"queued\".into(); 12], \
      vec![], vec![]);";
      Setup "let clipped = render(&pane, 7);";
      Act "for text in [ \"Working\", \"Approval needed\", \"↳ queued\", \
      \"Which way?\", \"⇧← to answer\", ] { \
      assert!(clipped.contains(text), \"{clipped}\");";
      Act "}" ]

let all_scenarios =
  [ test_picker ();
    non_orderable_items_cannot_move_or_be_crossed ();
    horizontal_list_keys_reorder_orderable_items ();
    section_break_after_item_renders_separator_row ();
    searchable_plain_j_updates_query_instead_of_navigating ();
    page_and_jump_navigation_use_list_keymap ();
    short_picker_preserves_selected_row_when_overflow_spacers_yield ();
    picker_appearance_renders_checkboxes_preview_and_overflow ();
    ascii_first_char_is_held_then_flushes_as_typed ();
    ascii_two_fast_chars_start_buffer_from_pending_and_flush_as_paste ();
    flush_before_modified_input_includes_pending_first_char ();
    decide_begin_buffer_only_triggers_for_pastey_prefixes ();
    newline_suppression_window_outlives_buffer_flush ();
    desired_height_empty ();
    oversized_preview_urls_keep_complete_destinations ();
    narrow_preview_clips_the_overflow_and_edit_hint ();
    render_one_message ();
    render_two_messages ();
    render_more_than_three_messages ();
    render_wrapped_message ();
    render_many_line_message ();
    long_url_like_message_does_not_expand_into_wrapped_ellipsis_rows ();
    render_one_pending_steer ();
    render_one_pending_steer_with_remapped_interrupt_binding ();
    render_pending_steers_above_queued_messages ();
    render_multiline_pending_steer_uses_single_prefix_and_truncates ();
    snapshot_rows ();
    desired_height_empty_pending_thread_approvals ();
    render_single_thread_snapshot ();
    render_multiple_threads_snapshot ();
    selection_frequency_persists_after_handoff_and_flush ();
    changing_storage_keeps_usage_separate_and_flushes_prior_writes ();
    old_selections_expire ();
    selection_replaces_malformed_history ();
    contended_lock_does_not_prevent_later_selections ();
    preview_pane ();
    questions_flush_buffered_typing_and_record_activity ();
    collapsed_preview_keeps_the_draft_and_separates_queued_messages ();
    collapsed_question_preview_shows_the_last_option_instead_of_a_single_remainder ();
    collapsed_question_preview_ends_with_a_tinted_answer_hint ();
    question_preview_is_a_bounded_markdown_summary ();
    short_question_panes_preserve_activity_before_spacing () ]

(* ---- executable semantic pins ---- *)
(* Multi-select reorder/rows/filter ordering and the
   five upstream paste-burst tests, against production. *)
let multi_select_pending_pin =
  let module M = Codex_multi_select_picker_surface in
  let item id orderable section_break_after =
    { M.multi_select_item_default with
      M.id; M.name = id; M.orderable; M.section_break_after }
  in
  let picker items selected =
    { M.items;
      M.state = { M.selected_idx = selected; M.scroll_top = 0 };
      M.complete = false; M.search_query = "";
      M.filtered_indices =
        List.init (List.length items) (fun i -> i);
      M.ordering_enabled = true; M.require_selection = false;
      M.accepts_input_when_disconnected_flag = false;
      M.preview_builder = None; M.preview_line = None;
      M.on_change = None; M.on_confirm = None;
      M.on_cancel = None }
  in
  let ids p = List.map (fun i -> i.M.id) p.M.items in
  let no_match _ _ _ = None in
  let blocked =
    picker
      [ item "theme-colors" false true; item "model" true false;
        item "branch" true false ]
      (Some 0)
  in
  let blocked =
    M.move_selected_item blocked M.Direction_down ~sender:""
      ~match_item_fn:no_match
  in
  let crossed =
    picker
      [ item "theme-colors" false true; item "model" true false;
        item "branch" true false ]
      (Some 1)
  in
  let crossed =
    M.move_selected_item crossed M.Direction_up ~sender:""
      ~match_item_fn:no_match
  in
  let swapped =
    picker
      [ item "model" true false; item "branch" true false ]
      (Some 0)
  in
  let swapped =
    M.move_selected_item swapped M.Direction_down ~sender:""
      ~match_item_fn:no_match
  in
  let rows =
    M.build_rows
      (picker
         [ item "theme-colors" false true;
           item "model" true false ]
         (Some 0))
  in
  let filtered =
    let p =
      { (picker
           [ item "zebra" true false; item "beta" true false;
             item "alpha" true false ]
           (Some 0))
        with M.search_query = "x" }
    in
    M.apply_filter p ~match_item_fn:(fun _ name _ ->
        match name with
        | "zebra" -> Some (None, 10)
        | "beta" | "alpha" -> Some (None, 5)
        | _ -> None)
  in
  let module P = Codex_paste_burst in
  let pb, d = P.on_plain_char P.empty ~now_ms:0 'a' in
  let _, flushed = P.flush_if_due pb ~now_ms:10 in
  let pb2, d2 = P.on_plain_char pb ~now_ms:1 'b' in
  let pb2 = P.append_char_to_buffer pb2 ~now_ms:1 'b' in
  let pb3, flushed2 = P.flush_if_due pb2 ~now_ms:11 in
  let _, before_modified = P.flush_before_modified_input pb in
  let pb4, grab =
    P.decide_begin_buffer P.empty ~now_ms:0 ~before:"ab"
      ~retro_chars:2
  in
  let pb5, grab2 =
    P.decide_begin_buffer P.empty ~now_ms:0 ~before:"a b"
      ~retro_chars:2
  in
  let _, grab_nbsp =
    P.decide_begin_buffer P.empty ~now_ms:0
      ~before:"a\xc2\xa0b" ~retro_chars:2
  in
  let cleared = P.clear_window_after_non_char pb2 in
  ids blocked = [ "theme-colors"; "model"; "branch" ]
  && ids crossed = [ "theme-colors"; "model"; "branch" ]
  && ids swapped = [ "branch"; "model" ]
  && not (M.accepts_input_when_disconnected blocked)
  && List.map (fun r -> r.M.row_name) rows.M.rows
     = [ "› [ ] theme-colors"; M.section_break_row;
         "  [ ] model" ]
  && (rows.M.state : M.scroll_state).M.selected_idx = Some 0
  && filtered.M.filtered_indices = [ 2; 1; 0 ]
  && d = P.Hold_first_char && flushed = P.Typed 'a'
  && d2 = P.Begin_buffer_from_pending
  && flushed2 = P.Paste "ab"
  && P.enter_is_newline pb3 ~now_ms:11
  && P.enter_is_newline pb3 ~now_ms:121
  && not (P.enter_is_newline pb3 ~now_ms:122)
  && before_modified = Some "a"
  && grab = None && not (P.is_active pb4)
  && grab2 = Some (1, " b") && P.is_active pb5
  && grab_nbsp = Some (1, "\xc2\xa0b")
  && cleared.P.buffer = "ab"
  && cleared.P.pending_first_char = None

