(* codex dot markdown render checks: body transcription.
   Upstream: dot 25, markdown_copy table 1, markdown_render file_citations 12, followups 6, list_spacing 2, local_links 1
   at 52baeae (47 declarations), as ordered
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

(* ---- src/dot/dot_tests.rs ---- *)

(* src/dot/dot_tests.rs:19 *)
let incoming_cell () =
  scenario
    [ Act "DotMessageCell { quote: Some(super::irc::QuoteStyle::Link), \
      reply_label: None, reaction_status: None, message: \
      std::sync::Arc::new(message), links: Vec::new(), viewer: \
      \"viewer\".into(), show_time: false, receipt: None, }" ]

(* src/dot/dot_tests.rs:33 *)
let typing_pulse_keeps_its_phase_across_heartbeats () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let widget = &mut app.chat_widget;";
      Act "widget.local_settings.tui.animations = true;";
      Act "widget.local_settings.tui.effects.progress = true;";
      Setup "let generation = uuid::Uuid::new_v4();";
      Setup "let mut state = State::default();";
      Setup "let (tx, mut events) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut update = |widget: &mut ChatWidget, revision, inline| { \
      let beat = Heartbeat::from_payload(&json!({ \"source\": \
      {\"role\":\"user\",\"account_user_id\":\"dot\"}, \"typing\": \
      false, \"progress\": \
      {\"request_id\":\"request\",\"revision\":revision,\"inlin...";
      Act "update( widget, 1, \
      json!({\"image\":{\"type\":\"url\",\"url\":\"https://example.com/icon.png\"}}), \
      );";
      Setup "let render = |widget: &ChatWidget| { let width = 76; let area \
      = Rect::new(0, 0, width, widget.desired_height(width)); let \
      mut buffer = Buffer::empty(area); widget.render(area, &mut \
      buffer); buffer };";
      Setup "let initial = render(widget);";
      Act "tokio::time::advance(Duration::from_millis(100)).await;";
      Setup "let advanced = render(widget);";
      Check "assert_ne!(initial, advanced);";
      Act "update(widget, 2, json!({\"emoji\":\"unsupported\"}));";
      Check "assert_eq!(render(widget), advanced);";
      Check "assert_ne!(render(widget), advanced);";
      Check "assert_eq!(render(widget), advanced);";
      Check "assert_eq!(id, generation);";
      Check "assert!(state.expire(until));";
      Check "assert!(widget.active_cell_transcript_key().is_none());" ]

(* src/dot/dot_tests.rs:111 *)
let messages_focus_rail_and_scoped_selection () =
  scenario
    [ Act "use crate::transcript_view::TranscriptView;";
      Act "use crate::transcript_view::ViewAction;";
      Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use crossterm::event::KeyModifiers;";
      Act "use ratatui::buffer::Buffer;";
      Act "use ratatui::layout::Rect;";
      Act "use std::sync::Arc;";
      Setup "let msg = serde_json::from_value(json!({ \"id\": \"reply\", \
      \"account_user_id\": \"viewer\", \"role\": \"user\", \
      \"created_at\": \"2026-10-26T16:00:00Z\", \"content\": { \
      \"text\": \"Ready 🫡 for review\\nSecond line\\nThird line\" }, \
      \"reactions\": { \"dot\": \"🫡\" },...";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(incoming_cell(msg))];";
      Setup "let area = Rect::new(0, 0, 40, 8);";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let mut view = TranscriptView::default();";
      Act "view.render(area, &mut buf, &cells);";
      Check "assert!(view.begin_select_mode(&cells));";
      Act "view.render(area, &mut buf, &cells);";
      Snapshot "insta::assert_snapshot!(\"dot_irc_message_focus\", \
      screen.trim_end());";
      Check "assert_eq!(nick.fg, crate::style::accent_color());";
      Check "assert!(nick.modifier.contains(ratatui::style::Modifier::REVERSED));";
      Check "assert_eq!(clipped_buf[(4, 0)].symbol(), \"›\");";
      Check "assert!( !clipped_buf[(4, 0)] .modifier \
      .contains(ratatui::style::Modifier::DIM) );";
      Check "assert!( matches!(view.handle_key(key(KeyCode::Char('c')), \
      &cells), Some(ViewAction::Copy(text)) if text == \"Ready 🫡 for \
      review\\nSecond line\\nThird line\") );" ]

(* src/dot/dot_tests.rs:187 *)
let message_navigation_can_return_to_the_first_row_and_exit_after_removal () =
  scenario
    [ Act "use crate::transcript_view::TranscriptView;";
      Act "use crate::transcript_view::ViewAction;";
      Act "use crossterm::event::KeyCode;";
      Act "use ratatui::buffer::Buffer;";
      Act "use ratatui::layout::Rect;";
      Act "use std::sync::Arc;";
      Setup "let first = format!(\"Start here {}\", \"wrap this line \
      \".repeat(14));";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = [first.as_str(), \
      \"Latest note\"] .into_iter() .map(|text| { let message = \
      serde_json::from_value(json!({ \"id\": text, \"role\": \
      \"user\", \"created_at\": \"2026-10-26T16:00:00Z\", \
      \"content\": {\"text\": text} })...";
      Setup "let area = Rect::new(0, 0, 28, 5);";
      Setup "let mut view = TranscriptView::default();";
      Act "view.render(area, &mut Buffer::empty(area), &cells);";
      Check "assert!(view.begin_select_mode(&cells));";
      Act "view.handle_key(KeyCode::Home.into(), &cells);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf, &cells);";
      Setup "let row = buf.content[..usize::from(area.width)] .iter() \
      .map(ratatui::buffer::Cell::symbol) .collect::<String>();";
      Check "assert!(row.contains(\"Start here\"), \"{row:?}\");";
      Check "assert!(matches!( view.handle_key(KeyCode::Esc.into(), \
      &cells[1..]), Some(ViewAction::ExitSelectMode) ));";
      Check "assert!(!view.has_dot_focus());" ]

(* src/dot/dot_tests.rs:229 *)
let moving_down_reveals_the_message_at_the_bottom_edge () =
  scenario
    [ Act "use crate::transcript_view::TranscriptView;";
      Act "use crossterm::event::KeyCode;";
      Act "use crossterm::event::KeyEvent;";
      Act "use ratatui::buffer::Buffer;";
      Act "use ratatui::layout::Rect;";
      Act "use std::sync::Arc;";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = [\"First\", \"Second\", \
      \"Third\", \"Fourth\\n\\nLast line.\"] .into_iter() \
      .map(|text| { let message = serde_json::from_value(json!({ \
      \"id\": text, \"role\": \"user\", \"created_at\": \
      \"2026-10-26T16:00:00Z\", \"conten...";
      Setup "let area = Rect::new(0, 0, 28, 6);";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let mut view = TranscriptView::default();";
      Act "view.jump_to_entry(&cells, /*index*/ 0);";
      Act "view.render(area, &mut buf, &cells);";
      Check "assert!(view.begin_select_mode(&cells));";
      Act "for key in [KeyCode::Home, KeyCode::Down, KeyCode::Char('j')] \
      { view.handle_key(KeyEvent::from(key), &cells); \
      view.render(area, &mut buf, &cells); }";
      Act "// Re-enter from an earlier visible message. The viewport ends \
      with the spacer before Fourth. \
      view.handle_key(KeyCode::Up.into(), &cells);";
      Act "view.render(area, &mut buf, &cells);";
      Check "assert!(view.begin_select_mode(&cells));";
      Snapshot "insta::assert_snapshot!(\"dot_move_down_at_viewport_edge\", \
      rows.join(\"\\n\"));";
      Check "assert!(view.dot_tail_is_visible(&cells));";
      Check "assert!(!view.dot_tail_is_visible(&cells));";
      Check "assert!(view.has_dot_focus() && \
      view.dot_tail_is_visible(&cells));";
      Check "assert_eq!(view.remaining_area().height, 0);" ]

(* src/dot/dot_tests.rs:298 *)
let reaction_picker_previews_the_target_and_confirms_pasted_emoji () =
  scenario
    [ Act "use crate::bottom_pane::BottomPaneView;";
      Act "use crate::bottom_pane::CenteredView;";
      Act "use crate::bottom_pane::ListSelectionView;";
      Act "use crossterm::event::KeyCode;";
      Setup "let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let msg = serde_json::from_value(json!({ \"id\":\"confirmed\", \
      \"role\":\"user\", \"created_at\":\"2026-10-26T16:00:00Z\", \
      \"content\":{\"text\":\"Ready for review?\"}, \
      \"reactions\":{\"viewer\":\"❤️\",\"dot\":\"🫡\"} })) .unwrap();";
      Setup "let generation = uuid::Uuid::new_v4();";
      Setup "let keys = \
      crate::keymap::RuntimeKeymap::from_config(&Default::default()).unwrap();";
      Setup "let open = || { ListSelectionView::new( \
      crate::dot::reactions::picker( generation, &msg, \"viewer\", \
      /*unconfirmed*/ false, &keys, /*vim_enabled*/ true, \
      /*from_composer*/ false, ) .0, \
      AppEventSender::new(tx.clone()), keys.list.clone(), ) };";
      Setup "let mut picker = open();";
      Setup "let area = Rect::new(0, 0, 42, 20);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "CenteredView(&picker).render(area, &mut buf);";
      Check "assert!(CenteredView(&picker).cursor_pos(area).is_some());";
      Setup "let screen = buf .content .chunks(usize::from(area.width)) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() .trim_end() .to_owned() }) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"dot_reaction_picker\", \
      screen.trim_end());";
      Check "assert!(picker.handle_paste(\"👩🏽‍💻\".into()));";
      Check "assert!(rx.try_recv().is_err());";
      Act "picker.handle_key_event(KeyCode::Enter.into());";
      Check "assert!( matches!(rx.try_recv(), \
      Ok(AppEvent::Dot(crate::dot::Event::React(key,id,Some(emoji)))) \
      if (key,id.as_str(),emoji.as_str()) == \
      (generation,\"confirmed\",\"👩🏽‍💻\")) );";
      Check "for (query, expected) in [(\"rocket\", \"🚀\"), \
      (\":thumbsup:\", \"👍\"), (\":+1:\", \"👍\")] { let mut picker = \
      open(); for c in query.chars() { \
      picker.handle_key_event(KeyCode::Char(c).into()); } \
      picker.handle_key_event(KeyCode::Enter.into()); assert..." ]

(* src/dot/dot_tests.rs:360 *)
let irc_pending_reaction_becomes_the_viewers_emoji_in_place () =
  scenario
    [ Setup "let message = serde_json::from_value(json!({ \"id\":\"first\", \
      \"created_at\":\"2026-10-28T10:00:00Z\", \"role\":\"user\", \
      \"account_user_id\":\"dot\", \"content\": {\"text\":\"Ready \
      for review.\"}, \"reactions\":{\"dot\":\"🫡\",\"viewer\":\"👀\"} \
      })) .unwrap();";
      Setup "let mut cell = DotMessageCell { reaction_status: \
      Some(super::irc::ReactionStatus::Pending( \
      super::irc::ReactionSpinner { started: \
      std::time::Instant::now(), motion: \
      crate::motion::MotionMode::Reduced, frames: \
      crate::tui::FrameRequester::...";
      Setup "let render = |cell: &DotMessageCell| { \
      cell.display_lines(/*width*/ 40) .into_iter() .map(|line| \
      line.to_string().trim_end().to_owned()) .collect::<Vec<_>>() \
      .join(\"\\n\") };";
      Setup "let pending = render(&cell);";
      Act "cell.reaction_status = \
      Some(super::irc::ReactionStatus::Failed);";
      Setup "let failed = render(&cell);";
      Act "cell.reaction_status = \
      Some(super::irc::ReactionStatus::Unconfirmed);";
      Setup "let unconfirmed = render(&cell);";
      Act "cell.reaction_status = None;";
      Act "std::sync::Arc::make_mut(&mut cell.message) .reactions \
      .as_mut() .unwrap() .insert(\"viewer\".into(), \"👍\".into());";
      Snapshot "insta::assert_snapshot!( \"irc_reaction_placeholder\", \
      format!( \
      \"{pending}\\n\\n{failed}\\n\\n{unconfirmed}\\n\\n{}\", \
      render(&cell) ) );" ]

(* src/dot/dot_tests.rs:405 *)
let restored_dot_reply_shows_draft_thumbnails_above_editable_text () =
  scenario
    [ Setup "let mut app = crate::app::test_support::make_test_app().await;";
      Setup "let path = \
      app.config.codex_home.join(\"draft.png\").to_path_buf();";
      Act "image::RgbImage::new(32, 16).save(&path)?;";
      Setup "let widget = &mut app.chat_widget;";
      Act "widget.dot_room = Some(\"room\".into());";
      Act "widget.dot_reply = \
      Some(serde_json::from_value(json!({\"message_id\": \
      \"parent\"}))?);";
      Setup "let mut draft: crate::chatwidget::UserMessage = \"[Image \
      #1]\".to_owned().into();";
      Act "draft .local_images \
      .push(crate::bottom_pane::LocalImageAttachment { placeholder: \
      \"[Image #1]\".into(), path, });";
      Act "draft .text_elements \
      .push(codex_protocol::user_input::TextElement::new( \
      (0..10).into(), Some(\"[Image #1]\".into()), ));";
      Act "widget.restore_user_message_to_composer(draft);";
      Setup "let size = ratatui::layout::Size::new(/*width*/ 76, /*height*/ \
      24);";
      Setup "let mut tui = \
      crate::tui::test_support::make_test_tui_with_size(size)?;";
      Act "tui.set_owned_screen(/*owned*/ true)?;";
      Act "tui.probed_kitty_graphics = Some(true);";
      Setup "let mut redraws = \
      crate::tui::test_support::record_frame_requests(&mut tui);";
      Setup "let deadline = tokio::time::Instant::now() + \
      std::time::Duration::from_secs(5);";
      Check "assert!( lines[..tile.area.y as usize] .iter() .any(|line| \
      line.contains(\"Replying to\")) );";
      Check "assert!( lines[tile.area.bottom() as usize..] .iter() \
      .any(|line| line.contains(\"[Image #1]\")) );";
      Check "assert!(tui.retained_images.is_empty());" ]

(* src/dot/dot_tests.rs:466 *)
let attachment_pixels_clip_independently_without_becoming_message_text () =
  scenario
    [ Act "use super::transport::Attachment;";
      Act "use std::sync::Arc;";
      Setup "let mut message: Message = serde_json::from_value(json!({ \
      \"account_user_id\":\"viewer\", \"id\":\"image\", \
      \"created_at\":\"2026-10-23T10:00:00Z\", \"role\":\"user\", \
      \"content\":{\"text\":\"Before and after\",\"attachments\":[ \
      {\"type\":\"file\",\"file\":{\"name\":\"b...";
      Setup "let labels: Vec<Arc<dyn HistoryCell>> = \
      vec![Arc::new(incoming_cell(message.clone()))];";
      Setup "let mut upload = message.clone();";
      Act "for attachment in &mut message.content.attachments { if let \
      Attachment::File { preview, .. } = attachment { *preview = \
      Some(super::transport::Preview::new( \
      image::DynamicImage::new_rgb8(80, 61), /*name*/ None, )); } }";
      Setup "let uploaded = message.content.clone();";
      Setup "let cell = DotMessageCell { receipt: \
      Some(\"Delivered\".into()), ..incoming_cell(message) };";
      Setup "let cells: Vec<Arc<dyn HistoryCell>> = vec![Arc::new(cell)];";
      Setup "let mut view = \
      crate::transcript_view::TranscriptView::default();";
      Act "view.image_protocol = Some(crate::pets::ImageProtocol::Kitty);";
      Act "view.set_dot_test_size(Some((8, 16)));";
      Setup "let area = Rect::new(3, 2, 42, 12);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf, &cells);";
      Setup "let rows = buf .content .chunks(42) .map(|row| { row.iter() \
      .map(ratatui::buffer::Cell::symbol) .collect::<String>() \
      .trim_end() .to_owned() }) .collect::<Vec<_>>() \
      .join(\"\\n\");";
      Check "assert_eq!(pixels.dimensions(), (80, 64));";
      Check "assert_eq!(pixels[(0, 61)][3], 0, \"pad the partial terminal \
      cell\");";
      Snapshot "insta::assert_snapshot!(\"inline_dot_attachments\", \
      format!(\"{rows}\\n{rects:?}\"));";
      Check "assert_eq!(visible, [(Rect::new(9, 2, 10, 2), 2)]);";
      Check "assert!(label.contains(\"before\"), \"{label}\");";
      Check "assert_eq!((images[0].area.y, images[0].first_row), (0, 0));" ]

(* src/dot/dot_tests.rs:612 *)
let image_only_message_keeps_the_filename_with_its_upload_status () =
  scenario
    [ Setup "let message = serde_json::from_value(json!({ \
      \"account_user_id\":\"viewer\",\"id\":\"local:test\", \
      \"created_at\":\"2026-10-23T10:00:00Z\",\"role\":\"user\", \
      \"content\":{\"text\":\"\",\"attachments\":[{\"type\":\"file\",\"file\":{\"name\":\"example.png\"}}]} \
      })) .unwrap();";
      Setup "let message_cell = DotMessageCell { receipt: Some(\"Uploading \
      image 1 of 1…\".into()), ..incoming_cell(message) };";
      Snapshot "insta::assert_snapshot!( \"outgoing_dot_image\", message_cell \
      .display_lines(/*width*/ 42) .iter() .map(ToString::to_string) \
      .collect::<Vec<_>>() .join(\"\\n\") );";
      Setup "let cells: Vec<std::sync::Arc<dyn HistoryCell>> = \
      vec![std::sync::Arc::new(message_cell)];";
      Setup "let area = ratatui::layout::Rect::new(0, 0, 42, 6);";
      Setup "let mut buffer = ratatui::buffer::Buffer::empty(area);";
      Setup "let mut view = \
      crate::transcript_view::TranscriptView::default();";
      Act "view.render(area, &mut buffer, &cells);";
      Check "assert!(view.begin_select_mode(&cells));";
      Check "assert!(matches!( \
      view.handle_key(crossterm::event::KeyCode::Char('c').into(), \
      &cells), Some(crate::transcript_view::ViewAction::Changed) ));" ]

(* ---- src/dot/irc_tests.rs ---- *)

(* src/dot/irc_tests.rs:8 *)
let primary_dot_transcript_reflows () =
  scenario
    [ Setup "let render = |width, author: &str, receipt: Option<&str>| { \
      let message = serde_json::from_value(json!({ \"id\": \"one\", \
      \"role\": \"user\", \"account_user_id\": author, \
      \"created_at\": Local.with_ymd_and_hms(2026, 10, 23, 8, 15, \
      0).unwrap(), \"reac...";
      Setup "let mut frames = vec![ render(75, \"dot-member\", None), \
      render(31, \"dot-member\", None), ];";
      Setup "let header = crate::dot::cell::Header::new(\"My Dot\", \
      Some(crate::dot::live::Activity::Working));";
      Act "frames.push(Text::from(header.display_lines(/*width*/ 75)));";
      Act "for receipt in [\"Sending…\", \"Delivered\", \"Read 08:15\"] { \
      frames.push(render(75, \"viewer\", Some(receipt))); }";
      Snapshot "insta::assert_snapshot!( frames .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() \
      .join(\"\\n---\\n\") );" ]

(* src/dot/irc_tests.rs:47 *)
let reply_cell_shows_parent_and_reply_count () =
  scenario
    [ Setup "let cell = DotMessageCell { quote: Some(QuoteStyle::Link), \
      reaction_status: None, reply_label: \
      Some(ReplyLabel::Count(2)), links: Vec::new(), message: \
      std::sync::Arc::new(serde_json::from_value(json!({ \"id\": \
      \"response\", \"role\": \"user\", \"...";
      Setup "let text = Text::from(cell.display_lines(/*width*/ \
      43)).to_string();";
      Snapshot "insta::assert_snapshot!(text, @r\" dot │ ↪ In reply to you · \
      Meet Friday? │ Friday works. │ 2 replies › \");" ]

(* src/dot/irc_tests.rs:71 *)
let dot_task_label_preserves_source_text_and_shows_status () =
  scenario
    [ Setup "let id = codex_protocol::ThreadId::new();";
      Setup "let body = \"Take a look at the release notes before the team \
      meeting.\";";
      Setup "let message = serde_json::from_value(json!({ \"id\": \"one\", \
      \"role\": \"user\", \"account_user_id\": \"dot-member\", \
      \"created_at\": \"2026-10-23T08:15:00Z\", \"content\": \
      {\"text\": body, \"attachments\": [{\"type\": \"thread\", \
      \"thread_id\": id.to_string()}]} ...";
      Setup "let cell = DotMessageCell { quote: Some(QuoteStyle::Link), \
      reply_label: None, reaction_status: None, message: \
      Arc::new(message), viewer: \"viewer\".into(), show_time: \
      false, receipt: None, links: vec![crate::dot::session::Link { \
      id, title:...";
      Setup "let rows = cell.display_hyperlink_lines(/*width*/ 40);";
      Setup "let (chip, body_rows) = rows.split_last().unwrap();";
      Check "assert!(body_rows.len() > 1);";
      Check "assert!(body_rows.iter().all(|row| { row.source .as_ref() \
      .is_some_and(|source| source.text.as_ref() == body) }));";
      Check "assert!(chip.hyperlinks.is_empty());";
      Snapshot "insta::assert_snapshot!(chip.line.to_string().trim(), @\"│ ›_ \
      Release notes Idle\");" ]

(* ---- src/dot/live_tests.rs ---- *)

(* src/dot/live_tests.rs:9 *)
let dot_websocket_reconnect_resumes_the_saved_checkpoint () =
  scenario
    [ Setup "let (tx, mut batches) = mpsc::channel::<Batch>(/*buffer*/ 4);";
      Setup "let mut offsets = Offsets::default();";
      Check "for (expected, received) in [(None, \"first\"), \
      (Some(\"first\"), \"second\")] { let (client, server) = \
      tokio::io::duplex(/*max_buf_size*/ 4096); let client = \
      WebSocketStream::from_raw_socket(client, Role::Client, \
      /*config*/ None).await; let s..." ]

(* src/dot/live_tests.rs:67 *)
let dot_activity_uses_the_servers_active_signal () =
  scenario
    [ Check "assert_eq!( [ json!({\"stream_state\": \"attached\", \
      \"turn_status\": \"in_progress\", \"is_active\": false}), \
      json!({\"stream_state\": \"attached\", \"turn_status\": \
      \"failed\", \"is_active\": true}), json!({\"stream_state\": \
      \"attached\", \"turn_status\": \"in_p..." ]

(* src/dot/live_tests.rs:81 *)
let dot_activity_keeps_the_latest_state_for_each_pending_subscription () =
  scenario
    [ Setup "let (tx, mut batches) = mpsc::channel::<Batch>(/*buffer*/ 4);";
      Setup "let (leases, mut lease_updates) = \
      mpsc::channel::<Option<String>>(/*buffer*/ 4);";
      Setup "let lease_stream = futures::stream::poll_fn(move |cx| \
      lease_updates.poll_recv(cx));";
      Setup "let (client, server) = tokio::io::duplex(/*max_buf_size*/ \
      4096);";
      Setup "let client = WebSocketStream::from_raw_socket(client, \
      Role::Client, /*config*/ None).await;";
      Setup "let mut offsets = Offsets::default();";
      Check "let server = async { let mut server = \
      WebSocketStream::from_raw_socket(server, Role::Server, \
      /*config*/ None).await; let request = \
      server.next().await.unwrap().unwrap().into_text().unwrap(); \
      let commands: Value = serde_json::from_str(&re...";
      Act "tokio::join!( listen_socket(client, \"room\", &mut offsets, \
      &tx, lease_stream), server );" ]

(* ---- src/dot/transport_tests.rs ---- *)

(* src/dot/transport_tests.rs:20 *)
let primary_room_checks_membership_and_confirms_delivery () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let mut config = \
      core_test_support::load_default_config_for_test(&home).await;";
      Setup "let http = MockServer::start().await;";
      Act "config.chatgpt_base_url = http.uri();";
      Act "Mock::given(path(\"/wham/accounts/check\")) \
      .respond_with(ResponseTemplate::new(200).set_body_json(json!({ \
      \"accounts\": [{\"id\":\"account\", \
      \"structure\":\"workspace\"}] }))) .mount(&http) .await;";
      Setup "let claims = json!({\"https://api.openai.com/auth\": { \
      \"chatgpt_account_id\": \"account\", \
      \"chatgpt_account_user_id\": \"viewer\", \
      \"chatgpt_user_id\":\"user\" }});";
      Setup "let token = URL_SAFE_NO_PAD.encode(claims.to_string());";
      Act "write_chatgpt_auth( config.codex_home.as_path(), \
      ChatGptAuthFixture::new(format!(\"e30.{token}.signature\")) \
      .account_id(\"account\") .chatgpt_account_id(\"account\") \
      .chatgpt_user_id(\"user\"), \
      config.cli_auth_credentials_store_mode, )?;";
      Setup "let server = \
      crate::start_embedded_app_server_for_picker(&config) .await \
      .expect(\"start embedded app-server\");";
      Setup "let client = Client::connect(&config, \
      &server.request_handle()).await?;";
      Setup "let room = Uuid::new_v4().simple().to_string();";
      Setup "let primary = json!({\"profile\": { \"id\": \"dot\", \
      \"display_name\": \"My Dot\", \"messaging_room_id\": room }});";
      Setup "let message = json!({ \"id\": \"message-0\", \"created_at\": \
      \"2026-01-01T00:00:00Z\", \"role\": \"user\", \
      \"account_user_id\": \"dot-member\", \"content\": {\"text\": \
      \"Hello\"}, \"reply_to\": {\"message_id\": \
      \"assistant-parent\", \"message\": {\"role\": \
      \"assistant\",...";
      Setup "let request = Uuid::new_v4();";
      Setup "let sent = json!({ \"id\": \"sent\", \"created_at\": \
      \"2026-01-01T00:00:02Z\", \"role\": \"user\", \
      \"account_user_id\": \"viewer\", \"request_id\": request, \
      \"content\": {\"text\": \"Hi\"} });";
      Setup "let mut items = vec![message.clone()];";
      Check "assert_eq!(profile.display_name, \"My Dot\");";
      Snapshot "for (participant, last_read_at) in [ (\"viewer\", None), \
      (\"viewer\", Some(\"2026-01-01T00:00:02Z\")), \
      (\"another-viewer\", None), ] { let membership = json!({ \
      \"id\": room, \"aeon_id\": \"dot\", \
      \"membership_status\":\"active\", \"read_receipts\": [ \
      {\"acco...";
      Snapshot "insta::assert_snapshot!(receipt_frames.join(\"\\n---\\n\"), \
      @\" you │ Hi │ Delivered --- you │ Hi │ Read \");";
      Check "for (reply_to, reply) in [ (None, \
      ResponseTemplate::new(200).set_body_json(&sent)), ( \
      Some(\"parent\"), \
      ResponseTemplate::new(200).set_body_json(&sent), ), \
      (Some(\"parent\"), ResponseTemplate::new(503)), ] { let mut \
      body = json!({ \"content\":..." ]

(* src/dot/transport_tests.rs:204 *)
let a_different_login_without_user_claims_cannot_reuse_a_room () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let config = \
      core_test_support::load_default_config_for_test(&home).await;";
      Setup "let login = |fixture: ChatGptAuthFixture| { \
      write_chatgpt_auth( config.codex_home.as_path(), \
      fixture.account_id(\"team\"), \
      config.cli_auth_credentials_store_mode, ) };";
      Act "login(ChatGptAuthFixture::new(\"first\"))?;";
      Setup "let server = \
      crate::start_embedded_app_server_for_picker(&config) .await \
      .unwrap();";
      Setup "let client = Client::connect(&config, \
      &server.request_handle()).await?;";
      Act "client.auth_headers().await?;";
      Act "login(ChatGptAuthFixture::new(\"rotated\"))?;";
      Act "client.check_login().await?;";
      Act "login(ChatGptAuthFixture::new(\"second\").refresh_token(\"second-login\"))?;";
      Check "assert!(matches!(client.auth_headers().await, Err(e) if \
      e.is::<LoginChanged>()));";
      Act "server.shutdown().await?;";
      Check "for account in [Some(\"team\"), None] { let save = |token: \
      &str, owner: &str| { let mut auth = \
      ChatGptAuthFixture::new(token).login_owner_id(owner); if let \
      Some(id) = account { auth = auth.account_id(id); } \
      write_chatgpt_auth( config.codex...";
      Act "Ok(())" ]

(* src/dot/transport_tests.rs:252 *)
let rotated_daemon_token_must_identify_the_same_dot_user_and_workspace () =
  scenario
    [ Act "use codex_login::token_data::IdTokenInfo;";
      Setup "let local = TokenData { access_token: \
      \"local-access-token\".into(), account_id: \
      Some(\"team\".into()), id_token: IdTokenInfo { \
      chatgpt_user_id: Some(\"alice\".into()), ..Default::default() \
      }, ..Default::default() };";
      Check "for (account, user, expected) in [ (Some(\"team\"), \
      Some(\"alice\"), true), (Some(\"team\"), Some(\"bob\"), \
      false), (Some(\"other-team\"), Some(\"alice\"), false), (None, \
      Some(\"alice\"), false), (Some(\"team\"), None, false), ] { \
      let payload = URL_SAFE..." ]

(* src/dot/transport_tests.rs:283 *)
let room_history_keeps_messages_with_malformed_task_attachments () =
  scenario
    [ Setup "let thread_id = codex_protocol::ThreadId::new();";
      Setup "let page: Page = serde_json::from_value(json!({ \"items\": [ { \
      \"id\": \"first\", \"role\": \"user\", \"created_at\": \
      \"2026-01-02T00:00:00Z\", \"content\": { \"text\": \"First \
      message\", \"attachments\": null } }, { \"id\": \"second\", \
      \"role\": \"user\", \"created_a...";
      Setup "let contents = page .items .iter() .map(|message| { ( \
      message.content.text.as_deref(), \
      message.content.thread_ids().collect::<Vec<_>>(), ) }) \
      .collect::<Vec<_>>();";
      Check "assert_eq!( contents, [ (Some(\"First message\"), vec![]), \
      (Some(\"Second message\"), vec![thread_id]), ] );";
      Act "Ok(())" ]

(* src/dot/transport_tests.rs:324 *)
let viewer_login () =
  scenario
    [ Setup "let claims = json!({\"https://api.openai.com/auth\": { \
      \"chatgpt_account_id\":account, \"chatgpt_user_id\":\"alice\", \
      \"chatgpt_account_user_id\":membership }});";
      Setup "let token = URL_SAFE_NO_PAD.encode(claims.to_string());";
      Act "ChatGptAuthFixture::new(format!(\"e30.{token}.signature\")) \
      .account_id(account) .chatgpt_account_id(account) \
      .chatgpt_user_id(\"alice\")" ]

(* src/dot/transport_tests.rs:337 *)
let primary_dot_requires_the_selected_account_viewer () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let mut config = \
      core_test_support::load_default_config_for_test(&home).await;";
      Setup "let http = MockServer::start().await;";
      Act "config.chatgpt_base_url = http.uri();";
      Setup "let id = Uuid::new_v4().to_string();";
      Setup "let room_path = format!(\"/messaging/rooms/{id}\");";
      Act "for (endpoint, body) in [ ( \"/tbo/primary\".into(), \
      json!({\"profile\":{ \"id\":\"dot\",\"display_name\":\"My \
      Dot\",\"scope\":\"personal\",\"messaging_room_id\":id }}), ), \
      ( \"/wham/accounts/check\".into(), \
      json!({\"default_account_id\":\"home\",\"accounts\":[ {...";
      Snapshot "for (fixture, expected) in [ (viewer_login(\"home\", \
      Some(\"home-alice\")), Some(\"alice\")), \
      (viewer_login(\"home\", /*membership*/ None), \
      Some(\"alice\")), (viewer_login(\"work\", \
      Some(\"work-alice\")), Some(\"work-alice\")), \
      (viewer_login(\"work\", /*m...";
      Act "Ok(())" ]

(* src/dot/transport_tests.rs:451 *)
let rotated_dot_membership_matters_only_in_workspaces () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let mut config = \
      core_test_support::load_default_config_for_test(&home).await;";
      Setup "let http = MockServer::start().await;";
      Act "config.chatgpt_base_url = http.uri();";
      Check "for structure in [\"personal\", \"workspace\"] { let save = \
      |membership| { write_chatgpt_auth( \
      config.codex_home.as_path(), viewer_login(\"account\", \
      membership), config.cli_auth_credentials_store_mode, ) }; \
      save(Some(\"original\"))?; // Keep th...";
      Act "Ok(())" ]

(* ---- src/dot/upload_tests.rs ---- *)

(* src/dot/upload_tests.rs:5 *)
let a_busy_preview_decoder_does_not_delay_an_upload () =
  scenario
    [ Setup "let decoder = PreviewDecoder::default();";
      Setup "let _busy = decoder.0.try_acquire_many(/*n*/ 2).unwrap();";
      Setup "let mut png = std::io::Cursor::new(Vec::new());";
      Act "image::RgbImage::new(8, 8) .write_to(&mut png, \
      ImageFormat::Png) .unwrap();";
      Check "assert!(decoder.decode_upload(png.get_ref(), \
      \"image.png\").is_none());" ]

(* src/dot/upload_tests.rs:16 *)
let room_download_credentials_are_scoped_to_backend_content () =
  scenario
    [ Setup "let base = \"https://chatgpt.com/backend-api\";";
      Check "assert!(matches!( download_location(base, \
      \"/backend-api/estuary/content?id=file\"), \
      Some(Download::Content(_)) ));";
      Check "assert!(matches!( download_location(base, \
      \"https://files.oaiusercontent.com/item?sig=test\"), \
      Some(Download::Storage(_)) ));";
      Setup "let Some(Download::Content(url)) = download_location( base, \
      \"https://chatgpt-staging.com/__codex-api/estuary/decryption_proxy?token=a%2Fb\", \
      ) else { panic!(\"missing content\") };";
      Check "assert_eq!( url.as_str(), \
      \"https://chatgpt.com/backend-api/estuary/decryption_proxy?token=a%2Fb\" \
      );";
      Setup "let proxy = \"https://chatgpt.com/backend-api/proxy\";";
      Check "for link in [ \"/backend-api/proxy/estuary/content?id=file\", \
      \"estuary/content?id=file\", ] { let \
      Some(Download::Content(url)) = download_location(proxy, link) \
      else { panic!(\"configured backend prefix\"); }; assert_eq!( \
      url.as_str(), \"https:...";
      Check "for link in [ \"//files.oaiusercontent.com/item\", \
      \"https://example.org/backend-api/estuary/decryption_proxy?token=abc\", \
      \"https://example.org/backend-api/estuary/content\", \
      \"/backend-api/messaging/rooms/other\", \
      \"http://files.oaiusercontent...." ]

(* ---- src/markdown_copy/table_tests.rs ---- *)

(* src/markdown_copy/table_tests.rs:8 *)
let table_layouts_preserve_cell_fragments () =
  scenario
    [ Check "for (markdown, expected) in [ ( \"| **alpha head** | B \
      |\\n|---|---|\\n| **one two three four** | `value` |\\n| | \
      last |\", BTreeMap::from([ ((0, 0), \"**alpha head**\"), ((0, \
      1), \"B\"), ((1, 0), \"**one two three four**\"), ((1, 1), \
      \"`value`\"), (..." ]

(* ---- src/markdown_render/file_citations_tests.rs ---- *)

(* src/markdown_render/file_citations_tests.rs:10 *)
let rendered_text () =
  scenario
    [ Act "render_markdown_agent_with_links_and_cwd(markdown, /*width*/ \
      None, cwd) .into_iter() .map(|line| line.line.to_string()) \
      .join(\"\\n\")" ]

(* src/markdown_render/file_citations_tests.rs:18 *)
let web_file_citations_preserve_rendered_labels_and_destinations () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Check "for cwd in [None, Some(cwd.as_path())] { for destination in [ \
      \"https://docs.google.com/spreadsheets/d/example/edit?tab=Q1%20Plan#gid=123\", \
      \"http://example.com/report%2Ffinal?download=1&name=a%20b#section\", \
      \"https://example.com/report:10:..." ]

(* src/markdown_render/file_citations_tests.rs:59 *)
let web_file_citation_snapshot () =
  scenario
    [ Setup "let markdown = \
      r#\":codex-file-citation{path=\"https://docs.google.com/spreadsheets/d/example/edit?tab=Q1%20Plan#gid=123\" \
      purpose=\"output\"}\"#;";
      Setup "let rendered = \
      render_markdown_agent_with_links_and_cwd(markdown, /*width*/ \
      None, /*cwd*/ None);";
      Snapshot "insta::assert_debug_snapshot!(rendered);" ]

(* src/markdown_render/file_citations_tests.rs:67 *)
let file_citation_paths_preserve_markdown_significant_characters () =
  scenario
    [ Check "for path in [ \"/tmp/a*b*.txt\", \"/tmp/$x$/report.md\", \
      \"/tmp/a`b`.txt\", \"/tmp/a<b>.txt\", \"/tmp/report#L10\", \
      \"/tmp/report:10\", \"/tmp/report%20final.xlsx\", \
      \"/tmp/report?final.xlsx\", \"file://[\", ] { let markdown = \
      format!(\":codex-file-citatio..." ]

(* src/markdown_render/file_citations_tests.rs:85 *)
let file_url_citation_preserves_literal_query_delimiters_snapshot () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let directory = url::Url::from_directory_path(&cwd).unwrap();";
      Snapshot "for (cwd, directory) in [ (cwd.as_path(), directory.as_str()), \
      (Path::new(\"C:/repo\"), \"file:///C:/repo/\"), \
      (Path::new(\"C:/repo\"), \"file://localhost/C:/repo/\"), ] { \
      let markdown = \
      format!(\":codex-file-citation{{path=\\\"{directory}report?fi..." ]

(* src/markdown_render/file_citations_tests.rs:101 *)
let file_citations_inside_code_existing_links_and_html_remain_literal () =
  scenario
    [ Setup "let citation = \
      r#\":codex-file-citation{path=\"/tmp/report.xlsx\" \
      purpose=\"output\"}\"#;";
      Check "for markdown in [ format!(\"`{citation}`\"), \
      format!(\"```text\\n{citation}\\n```\\n\"), ] { \
      assert_eq!(rendered_text(&markdown, /*cwd*/ None), citation); \
      }";
      Check "for markdown in [ format!(\"<span title='{citation}'>\"), \
      format!(\"<!-- {citation} -->\"), ] { \
      assert_eq!(rendered_text(&markdown, /*cwd*/ None), markdown); \
      }";
      Check "assert_eq!( rendered_text( \
      &format!(\"[{citation}](https://example.com)\"), /*cwd*/ None \
      ), format!(\"{citation} (https://example.com)\"), );" ]

(* src/markdown_render/file_citations_tests.rs:126 *)
let file_citations_accept_unquoted_paths_and_trailing_windows_separators () =
  scenario
    [ Check "for (citation, expected) in [ ( \
      r#\":codex-file-citation{path=\"C:\\Users\\me\\.codex\\report.xlsx\"}\"#, \
      \"C:/Users/me/.codex/report.xlsx\", ), ( \
      \":codex-file-citation{path=/tmp/a*b*.txt purpose=output}\", \
      \"/tmp/a*b*.txt\", ), ( r#\":codex-file-cita..." ]

(* src/markdown_render/file_citations_tests.rs:150 *)
let file_citations_preserve_escaped_nested_and_reference_directives () =
  scenario
    [ Setup "let citation = \
      \":codex-file-citation{path=/tmp/report.xlsx}\";";
      Check "assert_eq!( rendered_text(&format!(r\"\\{citation}\"), /*cwd*/ \
      None), citation, );";
      Check "assert_eq!( rendered_text(&format!(r\"\\{citation} and \
      {citation}\"), /*cwd*/ None), format!(\"{citation} and \
      /tmp/report.xlsx\"), );";
      Check "for literal in [ \
      format!(r#\":unsupported{{value=\"{citation}\"}}\"#), \
      format!(\":::{citation}\"), format!(\"codex-file-citation \
      {}\", \":x{v=\".repeat(16_000)), format!(\"codex-file-citation \
      {}}}\", \":x{v=a v=\".repeat(16_000)), format!( \
      \"codex-file...";
      Act "// Normal Markdown escaping still applies, but the nested \
      citation is not rendered. let literal = \
      format!(r#\":unsupported{{path=\"C:\\repo\\\" \
      value=\"{citation}\"}}\"#);";
      Setup "let rendered = rendered_text(&literal, /*cwd*/ None);";
      Snapshot "insta::assert_snapshot!(rendered, \
      @r#\":unsupported{path=\"C:\\repo\" \
      value=\":codex-file-citation{path=/tmp/report.xlsx}\"}\"#);";
      Check "assert_eq!( rendered_text( \
      &format!(\"`{citation}`\\n\\n[report][file]\\n\\n[file]: \
      {citation}\\n\\n{citation}\"), /*cwd*/ None, ), \
      format!(\"{citation}\\n\\nreport \
      ({citation})\\n\\n/tmp/report.xlsx\"), );" ]

(* src/markdown_render/file_citations_tests.rs:190 *)
let multiple_file_citations_render_without_interpreting_encoded_source () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let second = cwd.join(\"second.xlsx\");";
      Setup "let markdown = format!( \
      r#\"&#58;codex-file-citation{{path=\"ignored.xlsx\"}} \
      :codex-file-citation{{artifact_kind=\"workbook\" \
      path=\"reports/final%20report.xlsx\" purpose=\"output\" \
      sheet=\"Dashboard\" range=\"A1:D8\"}} and \
      ::codex-file-citation{{pa...";
      Check "assert_eq!( rendered_text(&markdown, Some(&cwd)), \
      r#\":codex-file-citation{path=\"ignored.xlsx\"} \
      reports/final%20report.xlsx and second.xlsx\"#, );";
      Act "// A work budget must not become a fixed count limit on \
      legitimate citations. let many = \
      [\":codex-file-citation{path=/tmp/report.xlsx}\"; 512].join(\" \
      \");";
      Check "assert_eq!( rendered_text(&many, /*cwd*/ None), \
      [\"/tmp/report.xlsx\"; 512].join(\" \"), );" ]

(* src/markdown_render/file_citations_tests.rs:212 *)
let file_citations_preserve_adjacent_entities_and_escaped_punctuation () =
  scenario
    [ Check "assert_eq!( rendered_text( \
      r\"$\\alpha$:codex-file-citation{path=/tmp/$x$/report.md}$\\beta$\", \
      /*cwd*/ None ), \"α/tmp/$x$/report.mdβ\", );";
      Setup "let cwd = std::env::temp_dir();";
      Check "for (markdown, expected) in [ ( r#\"Préface \
      &amp;:codex-file-citation{path=\"first&amp;.txt\"}&#x1F642;:codex-file-citation{path=\"second.txt\"}&lt;fin&gt;\"#, \
      \"Préface &first&amp;.txt🙂second.txt<fin>\", ), ( \
      r#\"\\[:codex-file-citation{path=\"fir..." ]

(* src/markdown_render/file_citations_tests.rs:236 *)
let file_citation_after_local_link_soft_break_starts_a_new_line_snapshot () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let markdown = format!( \
      \"[first](<{}>)\\n:codex-file-citation{{path=\\\"second.txt\\\"}}\", \
      cwd.join(\"first.txt\").display(), );";
      Setup "let rendered = rendered_text(&markdown, Some(&cwd));";
      Snapshot "insta::assert_snapshot!(rendered, @r\" first (first.txt) \
      second.txt \");" ]

(* src/markdown_render/file_citations_tests.rs:251 *)
let generic_markdown_keeps_assistant_directives_literal () =
  scenario
    [ Setup "let citation = \
      r#\":codex-file-citation{path=\"/tmp/report.xlsx\"}\"#;";
      Check "assert_eq!( render_markdown_lines_with_width_and_cwd(citation, \
      /*width*/ None, /*cwd*/ None) .into_iter() .map(|line| \
      line.line.to_string()) .join(\"\\n\"), citation, );" ]

(* ---- src/markdown_render/followups_tests.rs ---- *)

(* src/markdown_render/followups_tests.rs:11 *)
let followup_labels_render_like_ordinary_markdown_snapshot () =
  scenario
    [ Setup "let source = concat!( \"Next actions:\\n\\n\", \"- \
      :codex-followup[Add **revenue charts**]{prompt=\\\"Add a \
      \\\\\\\"Q3\\\\\\\" chart with } labels\\\"}\\n\", \"- \
      :codex-followup[Format `Sheet1`]{prompt=\\\"Format the \
      spreadsheet\\\"}\\n\\n\", \"Or :codex-followup[e...";
      Setup "let plain = \"Next actions:\\n\\n- Add **revenue charts**\\n- \
      Format `Sheet1`\\n\\nOr explain café totals.\\n\";";
      Setup "let streamed = \
      render_streaming_markdown_lines_with_width_and_cwd( source, \
      Some(32), /*cwd*/ None, &|_| false, \
      ListSpacing::AfterMultiline, );";
      Setup "let rendered = Text::from(visible_lines(streamed.lines));";
      Check "assert_eq!( rendered, \
      Text::from(visible_lines(render_markdown_agent_with_links_and_cwd( \
      plain, Some(32), /*cwd*/ None ))) );";
      Check "assert_eq!(streamed.last_top_level_block_start, \
      source.find(\"Or \"));";
      Snapshot "insta::assert_snapshot!(rendered.to_string(), @\" Next \
      actions: • Add revenue charts • Format Sheet1 Or explain café \
      totals. \");" ]

(* src/markdown_render/followups_tests.rs:48 *)
let followups_preserve_literal_and_malformed_source () =
  scenario
    [ Setup "let directive = r#\":codex-followup[Add charts]{prompt=\"Add \
      charts\"}\"#;";
      Check "for source in [ format!(\"`{directive}`\"), \
      format!(\"```text\\n{directive}\\n```\"), \
      format!(r\"\\{directive}\"), format!(\"<!-- {directive} \
      -->\"), format!(\"[{directive}](https://example.com)\"), \
      format!(\"[ref]: /first\\n[ref]: /second '{directive}..." ]

(* src/markdown_render/followups_tests.rs:69 *)
let followups_do_not_consume_neighbors_or_nested_directives () =
  scenario
    [ Setup "let source = concat!( \"&amp; \
      :codex-followup[**First**]{prompt=\\\"Use \
      :codex-file-citation{path=\\\\\\\"/tmp/private\\\\\\\"}\\\"} \
      \", \":codex-followup[*Second*]{prompt=\\\"Then continue\\\"} \
      &copy;\\n\", );";
      Check "assert_eq!( render_markdown_agent_with_links_and_cwd(source, \
      /*width*/ None, /*cwd*/ None), \
      render_markdown_agent_with_links_and_cwd( \"&amp; **First** \
      *Second* &copy;\\n\", /*width*/ None, /*cwd*/ None ), );";
      Setup "let source = \
      format!(\"{source}\\n:codex-file-citation{{path=\\\"/tmp/report.pdf\\\"}}\\n\");";
      Setup "let rendered = \
      crate::markdown::render_markdown_agent_with_links_and_cwd( \
      &source, /*width*/ None, /*cwd*/ None, );";
      Check "assert_eq!( Text::from(visible_lines(rendered)).to_string(), \
      \"& First Second ©\\n\\n/tmp/report.pdf\" );" ]

(* src/markdown_render/followups_tests.rs:93 *)
let followup_labels_cannot_introduce_blocks () =
  scenario
    [ Check "for label in [ \"# Heading\", \"- List item\", \"---\", \" \
      Indented\", \"~~Old~~ new\", \"Inspect `items[0]`\", \"Inspect \
      ``items[`key`]``\", \"Type a ` character\", \"Type a ` \
      character and ``items]``\", r\"Type a \\` character\", \
      \"Inspect [nested [labels]]..." ]

(* src/markdown_render/followups_tests.rs:122 *)
let unmatched_label_backticks_render_and_copy_as_literal_text () =
  scenario
    [ Setup "let source = \":codex-followup[Type a ` \
      character]{prompt=action}\\n\";";
      Snapshot "insta::assert_snapshot!( \
      Text::from(visible_lines(render_markdown_agent_with_links_and_cwd( \
      source, /*width*/ None, /*cwd*/ None ))).to_string(), @\"Type \
      a ` character\" );";
      Check "assert_eq!(super::followup_labels(source), \"Type a ` \
      character\\n\");" ]

(* src/markdown_render/followups_tests.rs:134 *)
let malformed_directives_leave_budget_for_followups () =
  scenario
    [ Check "for prefix in [\":x0[:x1[\", \":codex-followup[` \"] { let \
      source = \
      format!(\"{prefix}:codex-followup[Open]{{prompt=secret}}\"); \
      let expected = format!(\"{prefix}Open\"); \
      assert_eq!(super::followup_labels(&source), expected); \
      assert_eq!( render_..." ]

(* ---- src/markdown_render/list_spacing_tests.rs ---- *)

(* src/markdown_render/list_spacing_tests.rs:8 *)
let list_spacing_is_uniform_per_list_and_preserves_item_paragraphs () =
  scenario
    [ Setup "let sources = [ \"1. One\\n2. This item has enough words to \
      wrap\\n3. Three\\n4. Four\", \"- Parent\\n - Short\\n - \
      Small\\n- Other\\n\\n> - Quote\\n> - This quoted item has \
      enough words to wrap\\n> - End\", \"- First paragraph\\n\\n \
      Second paragraph\\n\\n...";
      Setup "let mut stages = Vec::new();";
      Act "for source in sources { for spacing in [ListSpacing::Compact, \
      ListSpacing::Uniform] { let lines = \
      render_markdown_agent_with_list_spacing( source, Some(24), \
      /*cwd*/ None, /*inline_visualization_context*/ None, spacing, \
      ); stages.push(for...";
      Snapshot "insta::assert_snapshot!(stages.join(\"\\n\\n---\\n\\n\"));" ]

(* src/markdown_render/list_spacing_tests.rs:40 *)
let list_spacing_preserves_links_and_source_when_removing_separators () =
  scenario
    [ Setup "let source = \"- [One](https://example.com/one)\\n- \
      [Two](https://example.com/two)\\n- Three\";";
      Setup "let render = |spacing| { \
      render_markdown_agent_with_list_spacing( source, Some(100), \
      /*cwd*/ None, /*inline_visualization_context*/ None, spacing, \
      ) };";
      Setup "let compact = render(ListSpacing::Compact);";
      Setup "let uniform = render(ListSpacing::Uniform);";
      Check "assert_eq!(&compact, &uniform);";
      Check "assert_eq!( compact.iter().map(|line| \
      &line.source).collect::<Vec<_>>(), uniform.iter().map(|line| \
      &line.source).collect::<Vec<_>>() );" ]

(* ---- src/markdown_render/local_links_tests.rs ---- *)

(* src/markdown_render/local_links_tests.rs:10 *)
let trailing_separator_trimming_preserves_local_roots () =
  scenario
    [ Setup "let paths = [\"/\", \"//\", \"C:/\", \"dir/\", \
      \"//server/share/\", \"C:/dir/\"];";
      Check "assert_eq!( paths.map(trim_trailing_local_path_separator), \
      [\"/\", \"//\", \"C:/\", \"dir\", \"//server/share\", \
      \"C:/dir\"] );";
      Check "for path in [\"./src\", \"/repo/folder.with-dot\", \
      \"file:///repo/my%20folder\"] { let folder = \
      sidebar_file_link(&format!(\"{path}/\")).unwrap(); \
      assert!(folder.path.ends_with('/')); assert!( \
      crate::markdown_render::file_links(&format!(\"[folder...";
      Check "assert_eq!(sidebar_file_link(\"//server/share/\"), None);";
      Check "for path in [ \"./notes.md/#L1\", \"./notes.md/:1\", \
      \"./notes.md%2F#L1\", \"file:///repo/notes.md/#L1\", ] { \
      assert_eq!(sidebar_file_link(path), None, \"{path}\"); }";
      Check "for path in [ \"./report.html/\", \"./report.html%2F\", \
      \"file:///repo/report.html/\", \"./photo.png/\", ] { let link \
      = sidebar_file_link(path).unwrap(); assert_eq!( \
      crate::sidebar_file::transcript_action(&link, \
      /*image_preview*/ false), None, \"..." ]

let all_scenarios =
  [ incoming_cell ();
    typing_pulse_keeps_its_phase_across_heartbeats ();
    messages_focus_rail_and_scoped_selection ();
    message_navigation_can_return_to_the_first_row_and_exit_after_removal ();
    moving_down_reveals_the_message_at_the_bottom_edge ();
    reaction_picker_previews_the_target_and_confirms_pasted_emoji ();
    irc_pending_reaction_becomes_the_viewers_emoji_in_place ();
    restored_dot_reply_shows_draft_thumbnails_above_editable_text ();
    attachment_pixels_clip_independently_without_becoming_message_text ();
    image_only_message_keeps_the_filename_with_its_upload_status ();
    primary_dot_transcript_reflows ();
    reply_cell_shows_parent_and_reply_count ();
    dot_task_label_preserves_source_text_and_shows_status ();
    dot_websocket_reconnect_resumes_the_saved_checkpoint ();
    dot_activity_uses_the_servers_active_signal ();
    dot_activity_keeps_the_latest_state_for_each_pending_subscription ();
    primary_room_checks_membership_and_confirms_delivery ();
    a_different_login_without_user_claims_cannot_reuse_a_room ();
    rotated_daemon_token_must_identify_the_same_dot_user_and_workspace ();
    room_history_keeps_messages_with_malformed_task_attachments ();
    viewer_login ();
    primary_dot_requires_the_selected_account_viewer ();
    rotated_dot_membership_matters_only_in_workspaces ();
    a_busy_preview_decoder_does_not_delay_an_upload ();
    room_download_credentials_are_scoped_to_backend_content ();
    table_layouts_preserve_cell_fragments ();
    rendered_text ();
    web_file_citations_preserve_rendered_labels_and_destinations ();
    web_file_citation_snapshot ();
    file_citation_paths_preserve_markdown_significant_characters ();
    file_url_citation_preserves_literal_query_delimiters_snapshot ();
    file_citations_inside_code_existing_links_and_html_remain_literal ();
    file_citations_accept_unquoted_paths_and_trailing_windows_separators ();
    file_citations_preserve_escaped_nested_and_reference_directives ();
    multiple_file_citations_render_without_interpreting_encoded_source ();
    file_citations_preserve_adjacent_entities_and_escaped_punctuation ();
    file_citation_after_local_link_soft_break_starts_a_new_line_snapshot ();
    generic_markdown_keeps_assistant_directives_literal ();
    followup_labels_render_like_ordinary_markdown_snapshot ();
    followups_preserve_literal_and_malformed_source ();
    followups_do_not_consume_neighbors_or_nested_directives ();
    followup_labels_cannot_introduce_blocks ();
    unmatched_label_backticks_render_and_copy_as_literal_text ();
    malformed_directives_leave_budget_for_followups ();
    list_spacing_is_uniform_per_list_and_preserves_item_paragraphs ();
    list_spacing_preserves_links_and_source_when_removing_separators ();
    trailing_separator_trimming_preserves_local_roots () ]

(* ---- executable semantic pins ---- *)
let dot_markdown_render_pin =
  let module M = Codex_markdown_links_surface in
  List.map M.trim_trailing_local_path_separator
    [ "/"; "//"; "C:/"; "dir/"; "//server/share/"; "C:/dir/" ]
  = [ "/"; "//"; "C:/"; "dir"; "//server/share"; "C:/dir" ]
