(* ChatWidget footer and layout checks: body transcription.
   Upstream: src/chatwidget/tests/status_and_layout.rs declarations 103-203 of 203
   at 52baeae (101 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed pet-width/status-cost/hook/footer/metrics/layout bodies.  Inputs, keys,
   widths, snapshot names and asserted text/styles
   follow upstream.
   ococ overlap: mini/tui_input/tui_dialog shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/chatwidget/tests/status_and_layout.rs ---- *)

(* src/chatwidget/tests/status_and_layout.rs:3608 *)
let sparkle_redraws_leave_the_sixel_pet_intact () =
  scenario
    [ Setup "let (mut chat, _rx, _ops) = \
       make_chatwidget_manual(Some(\"gpt-6-astra\")).await;";
      Act "chat.set_pet_image_support_for_tests(crate::pets::PetImageSupport::Supported( \
       crate::pets::ImageProtocol::Sixel, ));";
      Act "chat.local_settings.tui.animations = true;";
      Act "crate::terminal_palette::with_test_default_colors( \
       crate::terminal_probe::DefaultColors {";
      Act "|| {";
      Check "assert_eq!(terminal.backend().to_string(), plain);";
      Snapshot "assert_chatwidget_snapshot!(\"sixel_pet_with_stars\", active);";
      Setup "let screen = terminal.backend().vt100().screen();";
      Check "assert_eq!( screen.cell(pet.y, pet.x).unwrap().bgcolor(), \
       screen.cell(pet.y, 0).unwrap().bgcolor() );" ]

(* src/chatwidget/tests/status_and_layout.rs:3676 *)
let buffer_row_containing () =
  scenario
    [ Act "(0..buffer.area.height) .map(|y| {";
      Check "(0..buffer.area.width) .map(|x| buffer.cell((x, \
       y)).expect(\"cell should exist\").symbol()) .collect::<String>() \
       }) .find(|row| row.contains(text))" ]

(* src/chatwidget/tests/status_and_layout.rs:3686 *)
let row_tail_is_blank () =
  scenario
    [ Act "row.chars().skip(start_col).all(char::is_whitespace)" ]

(* src/chatwidget/tests/status_and_layout.rs:3692 *)
let ambient_pet_draw_uses_terminal_screen_area_not_short_inline_viewport () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (tx, mut frames) = tokio::sync::broadcast::channel(1);";
      Act "tokio::time::pause();";
      Act "chat.pre_draw_tick();";
      Check "assert!( chat.ambient_pet_draw(short, screen.bottom(), \
       /*shortcut_hud_area*/ None) .is_none() );";
      Setup "let timeout = std::time::Duration::from_secs(1);";
      Check "assert!(tokio::time::timeout(timeout, \
       frames.recv()).await.is_err());";
      Act "tokio::time::timeout(timeout, frames.recv()) .await .unwrap() \
       .unwrap();";
      Check "assert_eq!(draw.y, 18);" ]

(* src/chatwidget/tests/status_and_layout.rs:3735 *)
let ambient_pet_hides_notification_text_overlay () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "enable_test_ambient_pet(&mut chat);";
      Setup "for (kind, label) in [ \
       (crate::pets::PetNotificationKind::Running, \"Running\"), \
       (crate::pets::PetNotificationKind::Waiting, \"Needs input\"), \
       ...";
      Act "chat.set_ambient_pet_notification(kind, /*body*/ None);";
      Check "let mut terminal = Terminal::new(TestBackend::new(60, \
       20)).expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw ambient pet notification\");";
      Check "assert!( \
       !normalized_backend_snapshot(terminal.backend()).contains(label), \
       \"did not expect {label} notification text to render\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:3763 *)
let status_widget_and_approval_modal_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "kind: Default::default(), call_id: \"call-approve-exec\".into(), \
       approval_id: Some(\"call-approve-exec\".into()), turn_id: \
       \"turn-approve-exec\".into(), ...";
      Act "handle_exec_approval_request(&mut chat, \"sub-approve-exec\", \
       ev);";
      Check "let mut terminal = \
       ratatui::Terminal::new(ratatui::backend::TestBackend::new(width, \
       height)) .expect(\"create terminal\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"status_widget_and_approval_modal\", \
       normalized_backend_snapshot(terminal.backend()) );";
      Act "terminal.set_viewport_area(area);";
      Check "assert_eq!(screen.cursor_position(), (height - 2, 1));";
      Setup "let screen = terminal.backend().vt100().screen();";
      Check "assert_eq!( screen.cursor_position(), (compact.top(), \
       compact.right() - 2) );" ]

(* src/chatwidget/tests/status_and_layout.rs:3853 *)
let status_widget_active_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "let mut terminal = \
       ratatui::Terminal::new(ratatui::backend::TestBackend::new(80, \
       height)) .expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw status widget\");";
      Snapshot "assert_chatwidget_snapshot!( \"status_widget_active\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:3873 *)
let stream_error_updates_status_indicator () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Setup "let msg = \"Reconnecting... 2/5\";";
      Setup "let details = \"Idle timeout waiting for SSE\";";
      Act "handle_stream_error(&mut chat, msg, Some(details.to_string()));";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert!( cells.is_empty(), \"expected no history cell for \
       StreamError event\" );";
      Check "assert_eq!(status.header(), msg);";
      Check "assert_eq!(status.details(), Some(details));" ]

(* src/chatwidget/tests/status_and_layout.rs:3894 *)
let stream_error_restores_hidden_status_indicator () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta(\"Preamble line\\n\".to_string());";
      Act "chat.on_commit_tick();";
      Act "chat.bottom_pane.hide_status_indicator();";
      Setup "let details = \"Idle timeout waiting for SSE\";";
      Check "let status = chat .bottom_pane .status_widget() .expect(\"status \
       indicator should be visible\");";
      Check "assert_eq!(status.header(), msg);";
      Check "assert_eq!(status.details(), Some(details));" ]

(* src/chatwidget/tests/status_and_layout.rs:3915 *)
let warning_event_adds_warning_history_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_warning(&mut chat, \"test warning message\");";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected one warning history \
       cell\");";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!( rendered.contains(\"test warning message\"), \"warning \
       cell missing content: {rendered}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:3929 *)
let unsupported_code_mode_warning_renders_as_warning_history_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_warning( &mut chat, \"Code Mode is enabled in \
       configuration, but model `gpt-5.4` does not advertise Code Mode \
       support. This may degrade ...";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected one warning history \
       cell\");";
      Snapshot "insta::assert_snapshot!( \"unsupported_code_mode_warning\", \
       lines_to_single_string(&cells[0]) );" ]

(* src/chatwidget/tests/status_and_layout.rs:3945 *)
let repeated_model_metadata_warning_is_hidden_for_same_slug () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let warning = \"Model metadata for `unknown-model` not found. \
       Defaulting to fallback metadata; this can degrade performance \
       and cause issues.\";";
      Act "handle_warning(&mut chat, warning);";
      Act "handle_warning(&mut chat, warning);";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected one warning history \
       cell\");";
      Setup "let rendered = lines_to_single_string(&cells[0]);";
      Check "assert!( rendered.contains(\"unknown-model\"), \"warning cell \
       missing model slug: {rendered}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:3962 *)
let repeated_generic_warning_is_not_hidden () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_warning(&mut chat, \"test warning message\");";
      Act "handle_warning(&mut chat, \"test warning message\");";
      Setup "let cells = drain_insert_history(&mut rx);";
      Check "assert_eq!(cells.len(), 2, \"expected both warning history \
       cells\");" ]

(* src/chatwidget/tests/status_and_layout.rs:3973 *)
let status_line_invalid_items_warn_once () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"model_name\".to_string(), \"bogus_item\".to_string(), \
       \"lines_changed\".to_string(), ...";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.refresh_status_line();";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Check "assert_eq!(cells.len(), 1, \"expected one warning history \
       cell\");";
      Check "assert!( rendered.contains(\"bogus_item\"), \"warning cell \
       missing invalid item content: {rendered}\" );";
      Setup "let cells = drain_insert_history_transcript(&mut rx);";
      Check "assert!( cells.is_empty(), \"expected invalid status line \
       warning to emit only once\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4001 *)
let status_line_hostname_renders_current_machine_hostname () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"hostname\".to_string()]);";
      Act "chat.refresh_status_line();";
      Check "assert_eq!(status_line_text(&chat), \
       codex_config::os_host_name());";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \"hostname \
       should be accepted as a status line item\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4016 *)
let status_line_context_used_renders_labeled_percent () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"context-used\".to_string()]);";
      Act "chat.refresh_status_line();";
      Check "assert_eq!(status_line_text(&chat), Some(\"Context 0% \
       used\".to_string()));";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \
       \"context-used should remain a valid status line item\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4031 *)
let status_line_context_remaining_renders_labeled_percent () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"context-remaining\".to_string()]);";
      Act "chat.refresh_status_line();";
      Check "assert_eq!( status_line_text(&chat), Some(\"Context 100% \
       left\".to_string()) );";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \
       \"context-remaining should remain a valid status line item\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4049 *)
let status_line_legacy_context_usage_renders_context_used_percent () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"context-usage\".to_string()]);";
      Act "chat.refresh_status_line();";
      Check "assert_eq!(status_line_text(&chat), Some(\"Context 0% \
       used\".to_string()));";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \"legacy \
       context-usage should remain a valid status line item\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4064 *)
let status_line_estimated_thread_cost_fetches_and_renders_backend_estimate () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Check "assert_eq!(status_line_text(&chat), None);";
      Setup "let request_id = match rx.try_recv() {";
      Act "thread_id: requested_thread_id, request_id, }) => {";
      Check "event => panic!(\"expected estimated thread usage refresh, got \
       {event:?}\"), };";
      Check "assert!(rx.try_recv().is_err(), \"idle refresh must not poll\");" ]

(* src/chatwidget/tests/status_and_layout.rs:4101 *)
let status_line_thread_credits_fetches_and_renders_fractional_credits () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"thread-credits\".to_string()]);";
      Check "assert_eq!(status_line_text(&chat), None);";
      Setup "let request_id = match rx.try_recv() {";
      Act "thread_id: requested_thread_id, request_id, }) => {";
      Check "event => panic!(\"expected thread credits refresh, got \
       {event:?}\"), };";
      Check "assert!(rx.try_recv().is_err(), \"idle refresh must not poll\");" ]

(* src/chatwidget/tests/status_and_layout.rs:4138 *)
let status_line_thread_credits_and_cost_share_one_backend_request () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"thread-credits\".to_string(), \
       \"estimated-thread-cost\".to_string(), ]);";
      Setup "let request_id = match rx.try_recv() {";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected a shared thread usage \
       refresh, got {event:?}\"), };";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, request_id, \
       Ok(ThreadUsageOutcome::Available(ThreadUsage {";
      Check "assert!(rx.try_recv().is_err(), \"idle refresh must not poll\");" ]

(* src/chatwidget/tests/status_and_layout.rs:4175 *)
let status_line_thread_credits_remain_visible_when_usd_is_unavailable () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"thread-credits\".to_string(), \
       \"estimated-thread-cost\".to_string(), ]);";
      Setup "let request_id = match rx.try_recv() {";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected a shared thread usage \
       refresh, got {event:?}\"), };";
      Check "assert_eq!(status_line_text(&chat), Some(\"5.2 \
       credits\".to_string()));";
      Check "assert!( rx.try_recv().is_err(), \"credits-only estimates must \
       not trigger retries\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4211 *)
let terminal_title_thread_usage_fetches_and_renders_without_status_line () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = Some(Vec::new());";
      Setup "let request_id = match rx.try_recv() {";
      Check "assert_eq!(requested_thread_id, thread_id);";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, request_id, \
       Ok(ThreadUsageOutcome::Available(ThreadUsage {";
      Check "assert!(rx.try_recv().is_err(), \"title-only refresh must not \
       poll\");" ]

(* src/chatwidget/tests/status_and_layout.rs:4255 *)
let terminal_title_thread_credits_remain_visible_when_usd_is_unavailable () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = Some(Vec::new());";
      Setup "let request_id = match rx.try_recv() {";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected title-only thread usage \
       refresh, got {event:?}\"), };";
      Check "assert_eq!(chat.last_terminal_title, Some(\"5.2 \
       credits\".to_string()));";
      Check "assert!( rx.try_recv().is_err(), \"credits-only title estimates \
       must not trigger retries\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4292 *)
let terminal_title_and_status_line_share_one_thread_usage_request () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Setup "let request_id = match rx.try_recv() {";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected a shared title/footer \
       thread usage request, got ...";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, request_id, \
       Ok(ThreadUsageOutcome::Available(ThreadUsage {";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"~$0.21\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:4327 *)
let status_line_estimated_thread_cost_avoids_unsupported_plan_requests () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.plan_type = Some(PlanType::Pro);";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"estimated-thread-cost\".to_string(), \
       \"run-state\".to_string(), ]);";
      Act "chat.refresh_status_line();";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"Ready\".to_string()));";
      Check "assert!( rx.try_recv().is_err(), \"unsupported plans must not \
       query usage\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4347 *)
let status_line_estimated_thread_cost_stops_after_backend_disables_feature () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(thread_id);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Setup "let request_id = match rx.try_recv() {";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected estimated thread usage \
       refresh, got {event:?}\"), };";
      Check "assert_eq!(status_line_text(&chat), None);";
      Check "assert!(rx.try_recv().is_err(), \"disabled feature must not \
       retry\");" ]

(* src/chatwidget/tests/status_and_layout.rs:4372 *)
let status_line_estimated_thread_cost_preserves_cached_amount_during_settlement () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected initial thread usage \
       refresh, got {event:?}\"), };";
      Act "native_usage_usd_micros: None, thread_id: thread_id.to_string(), \
       estimated_usage_credits_micros: 46_000_000, \
       estimated_usage_usd_micros: ...";
      Setup "let settlement_request_id = match rx.try_recv() {";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected post-turn thread usage \
       refresh, got {event:?}\"), };";
      Check "assert!( rx.try_recv().is_err(), \"settlement must not poll \
       continuously\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4421 *)
let completed_turn_refreshes_estimated_thread_cost () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected initial thread usage \
       refresh, got {event:?}\"), };";
      Act "native_usage_usd_micros: None, thread_id: thread_id.to_string(), \
       estimated_usage_credits_micros: 46_000_000, \
       estimated_usage_usd_micros: ...";
      Setup "let request_id = std::iter::from_fn(|| rx.try_recv().ok()) \
       .find_map(|event| match event {";
      Check "thread_id: requested_thread_id, request_id, } if \
       requested_thread_id == thread_id => Some(request_id), _ => None, \
       }) .expect(\"completed turns ...";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"~$2.10\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:4474 *)
let completed_turn_refreshes_credits_only_terminal_title () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = Some(Vec::new());";
      Act "chat.refresh_terminal_title();";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected title-only thread usage \
       refresh, got {event:?}\"), };";
      Setup "let request_id = std::iter::from_fn(|| rx.try_recv().ok()) \
       .find_map(|event| match event {";
      Check "thread_id: requested_thread_id, request_id, } if \
       requested_thread_id == thread_id => Some(request_id), _ => None, \
       }) .expect(\"completed turns ...";
      Check "assert_eq!(chat.last_terminal_title, Some(\"6.2 \
       credits\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:4528 *)
let interrupted_turn_refreshes_estimated_thread_usage () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Setup "let initial_request_id = match rx.try_recv() {";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected initial thread usage \
       refresh, got {event:?}\"), };";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, \
       initial_request_id, Ok(ThreadUsageOutcome::Available(ThreadUsage \
       {";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()).any(|event| {";
      Act "thread_id: requested_thread_id, .. } if requested_thread_id == \
       thread_id ) }), \"interrupted turns must refresh estimated \
       thread usage\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4570 *)
let failed_turn_refreshes_estimated_thread_usage () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"estimated-thread-cost\".to_string()]);";
      Setup "let initial_request_id = match rx.try_recv() {";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected initial thread usage \
       refresh, got {event:?}\"), };";
      Check "assert!(chat.finish_thread_usage_refresh( thread_id, \
       initial_request_id, Ok(ThreadUsageOutcome::Available(ThreadUsage \
       {";
      Check "assert!( std::iter::from_fn(|| rx.try_recv().ok()).any(|event| {";
      Act "thread_id: requested_thread_id, .. } if requested_thread_id == \
       thread_id ) }), \"failed turns must refresh estimated thread \
       usage\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4615 *)
let status_line_estimated_thread_cost_rejects_stale_thread_completions () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let previous_thread_id = ThreadId::new();";
      Act "chat.thread_id = Some(previous_thread_id);";
      Act "chat.plan_type = Some(PlanType::Business);";
      Act "chat.refresh_status_line();";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected previous-thread usage \
       refresh, got {event:?}\"), };";
      Setup "let active_request_id = match rx.try_recv() {";
      Check "assert!(!chat.finish_thread_usage_refresh( previous_thread_id, \
       previous_request_id, \
       Ok(ThreadUsageOutcome::Available(ThreadUsage {";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"~$0.0004\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:4663 *)
let status_line_estimated_thread_cost_footer_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let thread_id = ThreadId::new();";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.show_welcome_banner = false;";
      Check "Ok(AppEvent::RefreshThreadUsage { request_id, .. }) => \
       request_id, event => panic!(\"expected estimated thread usage \
       refresh, got {event:?}\"), };";
      Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Check "terminal .draw(|frame| chat.render(frame.area(), \
       frame.buffer_mut())) .expect(\"draw estimated-thread-cost \
       footer\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"status_line_estimated_thread_cost_footer\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:4708 *)
let status_line_workspace_headline_renders_cached_value () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"workspace-headline\".to_string()]);";
      Act "chat.status_line_workspace_headline = Some(\"Workspace \
       maintenance starts at 5pm\".to_string());";
      Act "chat.refresh_status_line();";
      Check "assert_eq!( status_line_text(&chat), Some(\"Workspace \
       maintenance starts at 5pm\".to_string()) );";
      Setup "let state = \
       serde_json::to_value(chat.statusline_state()).unwrap();";
      Check "assert_eq!( state[\"account\"][\"workspace\"], \
       serde_json::json!({\"headline\": \"Workspace maintenance starts \
       at 5pm\"}) );";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \
       \"workspace-headline should be a valid status line item\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4732 *)
let status_line_workspace_headline_omits_when_unavailable () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"workspace-headline\".to_string(), \"run-state\".to_string(), \
       ]);";
      Act "chat.refresh_status_line();";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"Ready\".to_string()));";
      Check "assert!( drain_insert_history(&mut rx).is_empty(), \
       \"workspace-headline should be omitted without warning when no \
       headline is cached\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:4750 *)
let workspace_headline_update_applies_feature_disabled_result () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"workspace-headline\".to_string()]);";
      Act "chat.status_line_workspace_headline = Some(\"Old \
       headline\".to_string());";
      Setup "let request_id = uuid::Uuid::new_v4();";
      Act "chat.status_line_workspace_headline_pending_request_id = \
       Some(request_id);";
      Check "assert!(chat.set_status_line_workspace_headline( request_id, \
       Ok(crate::workspace_messages::WorkspaceHeadlineFetchResult::FeatureDisabled), \
       ));";
      Check "assert_eq!(status_line_text(&chat), None);";
      Check "assert!(chat.status_line_workspace_messages_disabled);" ]

(* src/chatwidget/tests/status_and_layout.rs:4767 *)
let workspace_headline_update_applies_available_headline () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"workspace-headline\".to_string()]);";
      Setup "let request_id = uuid::Uuid::new_v4();";
      Act "chat.status_line_workspace_headline_pending_request_id = \
       Some(request_id);";
      Check "assert!(chat.set_status_line_workspace_headline( request_id, Ok( \
       crate::workspace_messages::WorkspaceHeadlineFetchResult::Available(Some( \
       \"Fresh ...";
      Check "assert_eq!( status_line_text(&chat), Some(\"Fresh workspace \
       headline\".to_string()) );";
      Check "assert!(!chat.status_line_workspace_messages_disabled);" ]

(* src/chatwidget/tests/status_and_layout.rs:4790 *)
let account_update_clears_workspace_headline_state () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"workspace-headline\".to_string()]);";
      Act "chat.status_line_workspace_headline = Some(\"Old workspace \
       headline\".to_string());";
      Act "chat.status_line_workspace_headline_pending_request_id = \
       Some(uuid::Uuid::new_v4());";
      Act "chat.status_line_workspace_headline_last_requested_at = \
       Some(Instant::now());";
      Act "chat.status_line_workspace_messages_disabled = true;";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       /*plan_type*/ None, /*has_chatgpt_account*/ false, \
       /*has_codex_backend_auth*/ false, );";
      Check "assert_eq!( ( status_line_text(&chat), \
       chat.status_line_workspace_headline_pending_request_id, ..." ]

(* src/chatwidget/tests/status_and_layout.rs:4815 *)
let workspace_headline_fetch_allows_backend_auth_without_chatgpt_account () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"workspace-headline\".to_string()]);";
      Act "chat.update_account_state( /*status_account_display*/ None, \
       /*plan_type*/ None, /*has_chatgpt_account*/ false, \
       /*has_codex_backend_auth*/ true, );";
      Setup "let request_id = take_workspace_headline_request_id(&mut rx);";
      Check "assert_eq!( \
       chat.status_line_workspace_headline_pending_request_id, \
       Some(request_id) );" ]

(* src/chatwidget/tests/status_and_layout.rs:4832 *)
let replacement_widget_rejects_the_previous_widgets_workspace_headline () =
  scenario
    [ Setup "let request_headline = async || {";
      Setup "let (mut chat, mut rx, _ops) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"workspace-headline\".into()]);";
      Act "chat.has_codex_backend_auth = true;";
      Act "chat.refresh_status_line();";
      Act "(chat, take_workspace_headline_request_id(&mut rx)) };";
      Setup "let (mut replacement, current) = request_headline().await;";
      Check "assert!(!replacement.set_status_line_workspace_headline( stale, \
       Ok(crate::workspace_messages::WorkspaceHeadlineFetchResult::FeatureDisabled), \
       ));";
      Check "assert!(replacement.is_pending_workspace_headline(current));" ]

(* src/chatwidget/tests/status_and_layout.rs:4851 *)
let account_update_discards_stale_workspace_headline_results () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"workspace-headline\".to_string()]);";
      Act "chat.update_account_state( Some(StatusAccountDisplay::ChatGpt {";
      Act "email: Some(\"first@example.com\".to_string()), plan: None, \
       workspace: None, }), /*plan_type*/ None, /*has_chatgpt_account*/ \
       true, ...";
      Act "chat.update_account_state( Some(StatusAccountDisplay::ChatGpt {";
      Setup "let current_request_id = take_workspace_headline_request_id(&mut \
       rx);";
      Check "assert_ne!(stale_request_id, current_request_id);";
      Check "assert_eq!( ( chat.status_line_workspace_headline.clone(), \
       chat.status_line_workspace_headline_pending_request_id, ...";
      Check "assert_eq!( ( status_line_text(&chat), \
       chat.status_line_workspace_headline_pending_request_id, \
       chat.status_line_workspace_messages_disabled, ), ..." ]

(* src/chatwidget/tests/status_and_layout.rs:4920 *)
let status_line_branch_state_resets_when_git_branch_disabled () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.status_line_branch = Some(\"main\".to_string());";
      Act "chat.status_line_branch_pending = true;";
      Act "chat.status_line_branch_lookup_complete = true;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"model_name\".to_string()]);";
      Act "chat.refresh_status_line();";
      Check "assert_eq!(chat.status_line_branch, None);";
      Check "assert!(!chat.status_line_branch_pending);";
      Check "assert!(!chat.status_line_branch_lookup_complete);" ]

(* src/chatwidget/tests/status_and_layout.rs:4935 *)
let status_line_branch_refreshes_after_turn_complete () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "install_workspace_command_runner(&mut chat);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"git-branch\".to_string()]);";
      Act "chat.status_line_branch_lookup_complete = true;";
      Act "chat.status_line_branch_pending = false;";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Check "assert!(chat.status_line_branch_pending);" ]

(* src/chatwidget/tests/status_and_layout.rs:4948 *)
let status_line_branch_refreshes_after_interrupt () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "install_workspace_command_runner(&mut chat);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"git-branch\".to_string()]);";
      Act "chat.status_line_branch_lookup_complete = true;";
      Act "chat.status_line_branch_pending = false;";
      Act "handle_turn_interrupted(&mut chat, \"turn-1\");";
      Check "assert!(chat.status_line_branch_pending);" ]

(* src/chatwidget/tests/status_and_layout.rs:4960 *)
let install_workspace_command_runner () =
  scenario
    [ Act "chat.workspace_command_runner = \
       Some(std::sync::Arc::new(FooterCommandRunner));" ]

(* src/chatwidget/tests/status_and_layout.rs:4964: struct FooterCommandRunner; *)
type footer_command_runner = { runner : unit }
let make_footer_command_runner () = { runner = () }

(* src/chatwidget/tests/status_and_layout.rs:4999 *)
let interrupted_turn_clears_visible_running_hook () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"pre-tool-use:0:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::PreToolUse, ...";
      Act "reveal_running_hooks(&mut chat);";
      Setup "let before_interrupt = hook_status_frame(&chat, /*width*/ 80);";
      Act "handle_turn_interrupted(&mut chat, \"turn-1\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"interrupted_turn_clears_visible_running_hook\", format!( \
       \"before interrupt:\\n{before_interrupt}\\nafter ..." ]

(* src/chatwidget/tests/status_and_layout.rs:5026 *)
let completed_turn_clears_visible_running_hook () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"post-tool-use:0:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::PostToolUse, ...";
      Act "reveal_running_hooks(&mut chat);";
      Setup "let before_completion = hook_status_frame(&chat, /*width*/ 80);";
      Act "handle_turn_completed(&mut chat, \"turn-1\", /*duration_ms*/ \
       None);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"completed_turn_clears_visible_running_hook\", format!( \
       \"before completion:\\n{before_completion}\\nafter ..." ]

(* src/chatwidget/tests/status_and_layout.rs:5053 *)
let status_line_processing_tier_updates_with_selection () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.local_settings.tui.terminal_title = \
       Some(vec![\"fast-mode\".to_string()]);";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"Standard\".to_string()));";
      Snapshot "insta::assert_snapshot!(chat.last_terminal_title.as_deref().unwrap(), \
       @\"fast\");";
      Check "assert_eq!( (status_line_text(&chat), \
       chat.last_terminal_title.clone()), \
       (Some(\"Standard\".to_string()), Some(\"Standard\".to_string())) \
       );";
      Act "chat.set_model(\"gpt-5.2\");";
      Setup "for provider_id in [ \
       codex_model_provider_info::AMAZON_BEDROCK_PROVIDER_ID, \
       \"remote-only-provider\", ] {";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"Standard\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:5087 *)
let status_line_fast_mode_updates_on_model_change () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"fast-mode\".to_string()]);";
      Act "chat.refresh_status_line();";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"Standard\".to_string()));";
      Act "chat.set_model(\"gpt-5.2\");";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"Standard\".to_string()));";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"Standard\".to_string()));";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"Standard\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:5108 *)
let status_line_fast_mode_footer_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Act "chat.show_welcome_banner = false;";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"model-with-reasoning\".to_string(), \"fast-mode\".to_string(), \
       ]);";
      Act "chat.refresh_status_line();";
      Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw fast-mode footer\");";
      Snapshot "assert_chatwidget_snapshot!( \"status_line_fast_mode_footer\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:5135 *)
let status_line_model_with_reasoning_includes_fast_for_fast_capable_models () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Check "assert!(get_available_model(&chat, \
       \"gpt-5.4\").supports_fast_mode());";
      Act "chat.config.cwd = test_project_path().abs();";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"model-with-reasoning\".to_string(), \
       \"context-used\".to_string(), \"current-dir\".to_string(), ]);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::XHigh));";
      Setup "let test_cwd = test_path_display(\"/tmp/project\");";
      Check "assert_eq!( status_line_text(&chat), Some(format!(\"gpt-5.4 \
       xhigh fast · Context 0% used · {test_cwd}\")) );";
      Check "assert_eq!( status_line_text(&chat), Some(format!(\"gpt-5.2 \
       xhigh · Context 0% used · {test_cwd}\")) );" ]

(* src/chatwidget/tests/status_and_layout.rs:5164 *)
let terminal_title_model_updates_on_model_change_without_manual_refresh () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.local_settings.tui.terminal_title = \
       Some(vec![\"model\".to_string()]);";
      Act "chat.refresh_terminal_title();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"terminal_title_model_display_name\", \
       chat.last_terminal_title.as_deref().expect(\"terminal title\") \
       );";
      Act "chat.set_model(\"gpt-5.2\");";
      Check "assert_eq!(chat.last_terminal_title, \
       Some(\"gpt-5.2\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:5180 *)
let status_line_and_terminal_title_reasoning_render_only_effort () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"reasoning\".to_string()]);";
      Act "chat.local_settings.tui.terminal_title = \
       Some(vec![\"reasoning\".to_string()]);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::XHigh));";
      Act "chat.set_service_tier(Some(ServiceTier::Fast.request_value().to_string()));";
      Act "chat.refresh_status_line();";
      Act "chat.refresh_terminal_title();";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"xhigh\".to_string()));";
      Check "assert_eq!(chat.last_terminal_title, \
       Some(\"xhigh\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:5195 *)
let status_line_reasoning_updates_on_mode_switch_without_manual_refresh () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"reasoning\".to_string()]);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Check "assert_eq!(status_line_text(&chat), Some(\"high\".to_string()));";
      Check "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Check "assert_eq!(status_line_text(&chat), \
       Some(\"medium\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:5211 *)
let status_line_model_with_reasoning_updates_on_mode_switch_without_manual_refresh () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"model-with-reasoning\".to_string()]);";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Check "assert_eq!(status_line_text(&chat), Some(\"gpt-5.2 \
       high\".to_string()));";
      Check "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Check "assert_eq!(status_line_text(&chat), Some(\"gpt-5.2 \
       medium\".to_string()));";
      Check "assert_eq!(status_line_text(&chat), Some(\"gpt-5.2 \
       high\".to_string()));" ]

(* src/chatwidget/tests/status_and_layout.rs:5233 *)
let status_line_model_with_reasoning_plan_mode_footer_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"model-with-reasoning\".to_string()]);";
      Check "let plan_mask = \
       collaboration_modes::plan_mask(chat.model_catalog.as_ref()) \
       .expect(\"expected plan collaboration mode\");";
      Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw plan-mode footer\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"status_line_model_with_reasoning_plan_mode_footer\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:5260 *)
let renamed_thread_footer_title_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.2\")).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::High));";
      Act "chat.thread_id = Some(thread_id);";
      Act "thread_id: thread_id.to_string(), thread_name: Some(\"Roadmap \
       cleanup\".to_string()), },";
      Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw renamed-thread footer\");";
      Snapshot "assert_chatwidget_snapshot!( \"renamed_thread_footer_title\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:5298 *)
let status_line_model_with_reasoning_speed_footer_snapshots () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.show_welcome_banner = false;";
      Act "chat.local_settings.tui.status_line = Some(vec![ \
       \"model-with-reasoning\".to_string(), \
       \"context-used\".to_string(), \"current-dir\".to_string(), ]);";
      Check "let fast_tier = preset .service_tiers .iter_mut() .find(|tier| \
       tier.id == ServiceTier::Fast.request_value()) .expect(\"fast \
       tier\");";
      Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw model-with-reasoning footer\");";
      Snapshot "assert_chatwidget_snapshot!(snapshot, \
       normalized_backend_snapshot(terminal.backend()));";
      Snapshot "insta::assert_snapshot!(status_line_text(&chat).expect(\"status \
       line\"), @\"gpt-5.4 xhigh low latency\");" ]

(* src/chatwidget/tests/status_and_layout.rs:5372 *)
let status_line_model_with_reasoning_context_remaining_footer_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "set_fast_mode_test_catalog(&mut chat);";
      Check "assert!(get_available_model(&chat, \
       \"gpt-5.4\").supports_fast_mode());";
      Act "chat.config.cwd = test_project_path().abs();";
      Act "chat.set_reasoning_effort(Some(ReasoningEffortConfig::XHigh));";
      Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw model-with-reasoning footer\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"status_line_model_with_reasoning_context_remaining_footer\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:5406 *)
let status_line_goal_active_token_budget_footer_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"model-name\".to_string()]);";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadGoalUpdated( \
       codex_app_server_protocol::ThreadGoalUpdatedNotification {";
      Act "), /*replay_kind*/ None, );";
      Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw goal status footer\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"status_line_goal_active_token_budget_footer\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:5443 *)
let status_line_goal_complete_elapsed_footer_snapshot () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.5\")).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"model-name\".to_string()]);";
      Act "goal.time_used_seconds = 2 * 24 * 60 * 60 + 23 * 60 * 60 + 42 * \
       60;";
      Act "thread_id: \"thread-1\".to_string(), turn_id: None, goal, },";
      Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = Terminal::new(TestBackend::new(width, \
       height)).expect(\"create terminal\");";
      Check "terminal .draw(|f| chat.render(f.area(), f.buffer_mut())) \
       .expect(\"draw goal status footer\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"status_line_goal_complete_elapsed_footer\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:5482 *)
let session_configured_clears_goal_status_footer () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadGoalUpdated( \
       codex_app_server_protocol::ThreadGoalUpdatedNotification {";
      Act "thread_id: \"thread-1\".to_string(), turn_id: None, goal: \
       test_thread_goal( \
       codex_app_server_protocol::ThreadGoalStatus::Active, \
       /*token_budget*/ ...";
      Act "), /*replay_kind*/ None, );";
      Check "assert_eq!( chat.current_goal_status_indicator, \
       Some(GoalStatusIndicator::Active {";
      Setup "let rollout_file = NamedTempFile::new().unwrap();";
      Check "assert_eq!(chat.current_goal_status_indicator, None);";
      Check "assert!(chat.turn_lifecycle.budget_limited_turn_ids.is_empty());" ]

(* src/chatwidget/tests/status_and_layout.rs:5543 *)
let thread_goal_update_for_other_thread_is_ignored () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5.4\")).await;";
      Act "chat.set_feature_enabled(Feature::Goals, /*enabled*/ true);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let other_thread_id = ThreadId::new().to_string();";
      Setup "let mut goal = test_thread_goal( \
       codex_app_server_protocol::ThreadGoalStatus::BudgetLimited, \
       /*token_budget*/ Some(50_000), /*tokens_used*/ 50_000, );";
      Act "chat.handle_server_notification( \
       ServerNotification::ThreadGoalUpdated( \
       codex_app_server_protocol::ThreadGoalUpdatedNotification {";
      Check "assert_eq!(chat.current_goal_status_indicator, None);";
      Check "assert!(chat.current_goal_status.is_none());";
      Check "assert!(chat.turn_lifecycle.budget_limited_turn_ids.is_empty());" ]

(* src/chatwidget/tests/status_and_layout.rs:5572 *)
let goal_status_indicator_formats_statuses_and_budgets () =
  scenario
    [ Check "assert_eq!( \
       goal_status_indicator_from_app_goal(&test_thread_goal( \
       codex_app_server_protocol::ThreadGoalStatus::Active, \
       /*token_budget*/ ...";
      Act "usage: Some(\"40K / 50K\".to_string()), }) );";
      Check "assert_eq!( \
       goal_status_indicator_from_app_goal(&test_thread_goal( \
       codex_app_server_protocol::ThreadGoalStatus::Active, \
       /*token_budget*/ None, ...";
      Act "usage: Some(\"30m\".to_string()), }) );";
      Check "assert_eq!( \
       goal_status_indicator_from_app_goal(&test_thread_goal( \
       codex_app_server_protocol::ThreadGoalStatus::Blocked, \
       /*token_budget*/ None, ...";
      Check "assert_eq!( \
       goal_status_indicator_from_app_goal(&test_thread_goal( \
       codex_app_server_protocol::ThreadGoalStatus::UsageLimited, \
       /*token_budget*/ ...";
      Check "assert_eq!( \
       goal_status_indicator_from_app_goal(&test_thread_goal( \
       codex_app_server_protocol::ThreadGoalStatus::BudgetLimited, \
       /*token_budget*/ ...";
      Act "usage: Some(\"51K / 50K tokens\".to_string()), }) );";
      Check "assert_eq!( \
       goal_status_indicator_from_app_goal(&test_thread_goal( \
       codex_app_server_protocol::ThreadGoalStatus::Complete, \
       /*token_budget*/ ..." ]

(* src/chatwidget/tests/status_and_layout.rs:5640 *)
let goal_status_indicator_line_formats_goal_text () =
  scenario
    [ Setup "let cases = [ ( GoalStatusIndicator::Active {";
      Act "usage: Some(\"4K / 5K\".to_string()), },";
      Act "\"Pursuing goal (4K / 5K)\", ), ( \
       GoalStatusIndicator::BudgetLimited {";
      Act "usage: Some(\"4K / 5K tokens\".to_string()), },";
      Act "\"Goal abandoned\", ), ( GoalStatusIndicator::Complete {";
      Act "\"Goal achieved (10h 12m)\", ), ( GoalStatusIndicator::Complete \
       { usage: None },";
      Check "let line = \
       goal_status_indicator_line(Some(&indicator)).expect(\"goal \
       indicator should render\");";
      Setup "let actual = line .spans .iter() .map(|span| \
       span.content.as_ref()) .collect::<String>();";
      Check "assert_eq!(expected, actual);" ]

(* src/chatwidget/tests/status_and_layout.rs:5688 *)
let test_thread_goal () =
  scenario
    [ Act "codex_app_server_protocol::ThreadGoal {";
      Act "thread_id: \"thread-1\".to_string(), objective: \"Keep improving \
       the benchmark\".to_string(), status, token_budget, tokens_used, \
       time_used_seconds: 30 ..." ]

(* src/chatwidget/tests/status_and_layout.rs:5706 *)
let runtime_metrics_websocket_timing_logs_and_final_separator_sums_totals () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.set_feature_enabled(Feature::RuntimeMetrics, /*enabled*/ \
       true);";
      Act "chat.apply_runtime_metrics_delta(RuntimeMetricsSummary {";
      Check "let first_log = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) .find(|line| \
       line.contains(\"WebSocket timing:\")) ...";
      Act "chat.apply_runtime_metrics_delta(RuntimeMetricsSummary {";
      Check "assert!(second_log.contains(\"TTFT: 80ms (iapi)\"));";
      Setup "let mut final_separator = None;";
      Act "if let AppEvent::InsertHistoryCell(cell) = event {";
      Check "assert!(final_separator.contains(\"TBT: 50ms (service)\"));" ]

(* src/chatwidget/tests/status_and_layout.rs:5752 *)
let multiple_agent_messages_in_single_turn_emit_multiple_headers () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let cells = drain_insert_history(&mut rx);";
      Setup "let combined: String = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect();";
      Check "assert!( combined.contains(\"First message\"), \"missing first \
       message: {combined}\" );";
      Check "assert!( combined.contains(\"Second message\"), \"missing second \
       message: {combined}\" );";
      Setup "let first_idx = combined.find(\"First message\").unwrap();";
      Setup "let second_idx = combined.find(\"Second message\").unwrap();";
      Check "assert!(first_idx < second_idx, \"messages out of order: \
       {combined}\");" ]

(* src/chatwidget/tests/status_and_layout.rs:5791 *)
let final_reasoning_then_message_without_deltas_are_rendered () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "complete_assistant_message( &mut chat, \"msg-result\", \"Here is \
       the result.\", /*phase*/ None, );";
      Setup "let combined = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"final_reasoning_then_message_without_deltas_are_rendered\", \
       combined );" ]

(* src/chatwidget/tests/status_and_layout.rs:5816 *)
let deltas_then_same_final_message_are_rendered_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_agent_reasoning_delta(&mut chat, \"first analyze the \");";
      Act "handle_agent_reasoning_delta(&mut chat, \"request.\");";
      Act "handle_agent_reasoning_final(&mut chat);";
      Act "handle_agent_message_delta(&mut chat, \"result.\");";
      Act "complete_assistant_message( &mut chat, \"msg-result\", \"Here is \
       the result.\", /*phase*/ None, );";
      Setup "let combined = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"deltas_then_same_final_message_are_rendered_snapshot\", \
       combined );" ]

(* src/chatwidget/tests/status_and_layout.rs:5850 *)
let unterminated_prose_is_visible_before_completion () =
  scenario
    [ Setup "for mode in [ModeKind::Default, ModeKind::Plan] {";
      Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Check "let mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       mode) .expect(\"plan collaboration mask\");";
      Act "chat.last_rendered_width.set(Some(26));";
      Act "chat.frame_requester = frame_requester;";
      Check "assert_eq!( chat.bottom_pane.status_indicator_visible(), mode != \
       ModeKind::Plan );";
      Snapshot "assert_chatwidget_snapshot!( snapshot, \
       lines_to_single_string(&cell.display_lines(/*width*/ 26)) );";
      Setup "let preview = cell.display_lines(/*width*/ 26);";
      Check "assert_eq!( chat.transcript .active_cell .as_ref() .unwrap() \
       .display_lines(/*width*/ 26), preview, );" ]

(* src/chatwidget/tests/status_and_layout.rs:5909 *)
let unterminated_agent_delta_does_not_redraw_unchanged_stream_tail () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_streaming_delta(\"| Step | Owner \
       |\\n\".to_string());";
      Check "assert!(chat.active_cell_is_stream_tail());";
      Setup "let revision = chat.transcript.active_cell_revision;";
      Setup "let (frame_requester, mut draw_rx) = \
       FrameRequester::test_channel();";
      Act "chat.frame_requester = frame_requester;";
      Act "chat.handle_streaming_delta(\"| partial\".to_string());";
      Check "assert_eq!(chat.transcript.active_cell_revision, revision);";
      Check "assert!(matches!( draw_rx.try_recv(), \
       Err(tokio::sync::mpsc::error::TryRecvError::Empty) ));" ]

(* src/chatwidget/tests/status_and_layout.rs:5927 *)
let newline_agent_delta_redraws_stream_tail_after_noop_catch_up () =
  scenario
    [ Setup "let (frame_requester, mut draw_rx) = \
       FrameRequester::test_channel();";
      Setup "let (mut chat, _rx, _op_rx) = make_chatwidget_manual_with_auth( \
       /*model_override*/ None, /*has_chatgpt_account*/ false, \
       /*has_codex_backend_auth*/ ...";
      Act "chat.on_task_started();";
      Act "chat.handle_streaming_delta(\"Earlier line\\n\".to_string());";
      Act "chat.on_commit_tick();";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Act "while draw_rx.try_recv().is_ok() {}";
      Check "assert!(chat.active_cell_is_stream_tail());";
      Check "assert!( draw_rx.try_recv().is_ok(), \"expected the changed \
       assistant stream tail to schedule a redraw\", );" ]

(* src/chatwidget/tests/status_and_layout.rs:5952 *)
let newline_plan_delta_redraws_stream_tail_after_noop_catch_up () =
  scenario
    [ Setup "let (frame_requester, mut draw_rx) = \
       FrameRequester::test_channel();";
      Setup "let (mut chat, _rx, _op_rx) = make_chatwidget_manual_with_auth( \
       /*model_override*/ Some(\"gpt-5\"), /*has_chatgpt_account*/ \
       false, ...";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Check "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.on_task_started();";
      Act "chat.on_commit_tick();";
      Act "while draw_rx.try_recv().is_ok() {}";
      Check "assert!(chat.active_cell_is_stream_tail());";
      Check "assert!( draw_rx.try_recv().is_ok(), \"expected the changed plan \
       stream tail to schedule a redraw\", );" ]

(* src/chatwidget/tests/status_and_layout.rs:5981 *)
let regular_commit_tick_clears_orphaned_plan_stream_tail () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(Some(\"gpt-5\")).await;";
      Act "chat.set_feature_enabled(Feature::CollaborationModes, \
       /*enabled*/ true);";
      Check "let plan_mask = \
       collaboration_modes::mask_for_kind(chat.model_catalog.as_ref(), \
       ModeKind::Plan) .expect(\"expected plan collaboration mask\");";
      Act "chat.set_collaboration_mask(plan_mask);";
      Act "chat.on_task_started();";
      Act "chat.on_plan_delta(\"| Step | Owner |\\n\".to_string());";
      Check "assert!(chat.active_cell_is_stream_tail());";
      Check "assert!(chat.active_cell_is_stream_tail());";
      Check "assert!(!chat.active_cell_is_stream_tail());" ]

(* src/chatwidget/tests/status_and_layout.rs:5999 *)
let reasoning_delta_redraws_when_latest_usable_line_changes () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let (frame_requester, mut draw_rx) = \
       FrameRequester::test_channel();";
      Act "chat.frame_requester = frame_requester;";
      Act "chat.on_agent_reasoning_delta(\"**Checking\".to_string());";
      Check "assert!(matches!( draw_rx.try_recv(), \
       Err(tokio::sync::mpsc::error::TryRecvError::Empty) ));";
      Check "assert_eq!(chat.reasoning_header, None);";
      Act "chat.on_agent_reasoning_delta(\" files**\".to_string());";
      Check "assert_eq!( chat.reasoning_header.as_ref().unwrap().text, \
       \"Checking files\" );";
      Check "assert!(matches!( draw_rx.try_recv(), \
       Err(tokio::sync::mpsc::error::TryRecvError::Empty) ));" ]

(* src/chatwidget/tests/status_and_layout.rs:6032 *)
let reasoning_delta_does_not_double_schedule_visible_status_redraw () =
  scenario
    [ Setup "let (frame_requester, mut draw_rx) = \
       FrameRequester::test_channel();";
      Setup "let (mut chat, _rx, _op_rx) = make_chatwidget_manual_with_auth( \
       /*model_override*/ None, /*has_chatgpt_account*/ false, \
       /*has_codex_backend_auth*/ ...";
      Act "chat.on_task_started();";
      Check "assert!(chat.bottom_pane.status_indicator_visible());";
      Act "while draw_rx.try_recv().is_ok() {}";
      Act "chat.on_agent_reasoning_delta(\"**Checking \
       files**\".to_string());";
      Check "assert_eq!( chat.reasoning_header.as_ref().unwrap().text, \
       \"Checking files\" );";
      Check "assert!(draw_rx.try_recv().is_ok());";
      Check "assert!(matches!( draw_rx.try_recv(), \
       Err(tokio::sync::mpsc::error::TryRecvError::Empty) ));" ]

(* src/chatwidget/tests/status_and_layout.rs:6059 *)
let reasoning_delta_restores_recreated_status_indicator_header () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Act "chat.on_agent_message_delta(\"Preamble line\\n\".to_string());";
      Act "drain_insert_history(&mut rx);";
      Check "let status = chat .bottom_pane .status_widget() .expect(\"status \
       indicator should be recreated\");";
      Check "let status = chat .bottom_pane .status_widget() .expect(\"status \
       indicator should remain visible\");";
      Setup "let height = chat.desired_height(width);";
      Check "terminal .draw(|frame| chat.render(frame.area(), \
       frame.buffer_mut())) .expect(\"draw restored reasoning \
       status\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"reasoning_delta_restores_recreated_status_indicator\", \
       normalized_backend_snapshot(terminal.backend()) );" ]

(* src/chatwidget/tests/status_and_layout.rs:6098 *)
let user_prompt_submit_app_server_hook_notifications_render_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.handle_server_notification( \
       ServerNotification::HookStarted(AppServerHookStartedNotification \
       {";
      Act "id: \"user-prompt-submit:0:/tmp/hooks.json\".to_string(), \
       event_name: AppServerHookEventName::UserPromptSubmit, \
       handler_type: ...";
      Act "chat.handle_server_notification( \
       ServerNotification::HookCompleted(AppServerHookCompletedNotification \
       {";
      Act "id: \"user-prompt-submit:0:/tmp/hooks.json\".to_string(), \
       event_name: AppServerHookEventName::UserPromptSubmit, \
       handler_type: ...";
      Act "AppServerHookOutputEntry {";
      Setup "let combined = cells .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"user_prompt_submit_app_server_hook_notifications_render_snapshot\", \
       combined );";
      Check "assert!(!chat.bottom_pane.status_indicator_visible());" ]

(* src/chatwidget/tests/status_and_layout.rs:6174 *)
let hook_events_render_consistently () =
  scenario
    [ Setup "for (event_name, run_id, status_message) in [ ( \
       codex_app_server_protocol::HookEventName::Interrupt, \
       \"interrupt:0:/tmp/hooks.json\", \"cleaning up ...";
      Check "assert_hook_events(event_name, run_id, status_message).await;" ]

(* src/chatwidget/tests/status_and_layout.rs:6202 *)
let quiet_hook_cleanup_starts_when_the_hook_is_revealed () =
  scenario
    [ Setup "for delayed_redraw in [false, true] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"post-tool-use:0:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::PostToolUse, ...";
      Act "if delayed_redraw {";
      Act "} else {";
      Check "let cell = chat .active_hook_cell .as_ref() .expect(\"quiet \
       cleanup should linger\");";
      Check "assert!(cell.next_timer_deadline().is_some());";
      Act "expire_quiet_hook_linger(&mut chat);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/status_and_layout.rs:6242 *)
let blocked_and_failed_hooks_render_feedback_and_errors () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_hook_completed( &mut chat, hook_completed_run( \
       \"pre-tool-use:0:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::PreToolUse, ...";
      Act "handle_hook_completed( &mut chat, hook_completed_run( \
       \"post-tool-use:1:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::PostToolUse, ...";
      Act "handle_hook_completed( &mut chat, hook_completed_run( \
       \"pre-tool-use:2:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::PreToolUse, ...";
      Act "codex_app_server_protocol::HookOutputEntry {";
      Setup "let rendered = drain_insert_history(&mut rx) .iter() \
       .map(|lines| lines_to_single_string(lines)) \
       .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!(\"hook_blocked_failed_feedback_history_snapshot\", \
       rendered);";
      Check "assert!( rendered.contains(\"Blocked by hook\\n └ run tests \
       before touching the fixture\"), \"expected blocked hook \
       feedback: {rendered:?}\" );";
      Check "assert!( rendered.contains(\"Hook failed\\n └ hook exited with \
       code 7\"), \"expected failed hook error: {rendered:?}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:6305 *)
let completed_hook_with_output_flushes_immediately () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"pre-tool-use:0:/tmp/hooks.json:tool-call-1\", ...";
      Act "reveal_running_hooks(&mut chat);";
      Setup "let running_snapshot = hook_status_and_history_snapshot(&chat, \
       \"running\", \"\");";
      Act "handle_hook_completed( &mut chat, hook_completed_run( \
       \"pre-tool-use:0:/tmp/hooks.json:tool-call-1\", ...";
      Act "kind: codex_app_server_protocol::HookOutputEntryKind::Feedback, \
       text: \"command blocked by policy\".to_string(), }], ), );";
      Setup "let history = drain_insert_history(&mut rx) .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Setup "let completed_snapshot = hook_status_and_history_snapshot(&chat, \
       \"completed\", &history);";
      Snapshot "assert_chatwidget_snapshot!( \
       \"completed_hook_with_output_flushes_immediately_snapshot\", \
       format!(\"{running_snapshot}\\n\\n{completed_snapshot}\") );" ]

(* src/chatwidget/tests/status_and_layout.rs:6344 *)
let completed_hook_output_precedes_following_assistant_message () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"pre-tool-use:0:/tmp/hooks.json:tool-call-1\", ...";
      Act "reveal_running_hooks(&mut chat);";
      Act "handle_hook_completed( &mut chat, hook_completed_run( \
       \"pre-tool-use:0:/tmp/hooks.json:tool-call-1\", ...";
      Setup "let history = drain_insert_history(&mut rx) .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"completed_hook_output_precedes_following_assistant_message_snapshot\", \
       history );";
      Check "let hook_index = history .find(\"Blocked by hook\") \
       .expect(\"hook feedback should be in history\");";
      Check "let assistant_index = history .find(\"The hook feedback was \
       applied.\") .expect(\"assistant message should be in history\");";
      Check "assert!( hook_index < assistant_index, \"hook output should \
       precede later assistant text: {history:?}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:6398 *)
let completed_same_id_hook_output_survives_restart () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let hook_id = \"stop:0:/tmp/hooks.json\";";
      Act "handle_hook_started( &mut chat, hook_started_run( hook_id, \
       codex_app_server_protocol::HookEventName::Stop, Some(\"checking \
       stop condition\"), ), );";
      Act "reveal_running_hooks(&mut chat);";
      Act "handle_hook_completed( &mut chat, hook_completed_run( hook_id, \
       codex_app_server_protocol::HookEventName::Stop, ...";
      Act "kind: codex_app_server_protocol::HookOutputEntryKind::Stop, \
       text: \"continue with more context\".to_string(), }], ), );";
      Setup "let history = drain_insert_history(&mut rx) .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"completed_same_id_hook_output_survives_restart_snapshot\", \
       hook_status_and_history_snapshot(&chat, \"restarted\", ...";
      Check "assert!( history.contains(\"Hook stopped\\n └ continue with more \
       context\"), \"first hook output should not be overwritten: \
       {history:?}\" );" ]

(* src/chatwidget/tests/status_and_layout.rs:6448 *)
let running_hooks_fit_around_background_activity_and_finish_without_history_snapshot () =
  scenario
    [ Setup "for (messages, snapshot) in [ ( vec![\"checking command \
       policy\"; 3], \"running_hooks_share_background_activity_row\", \
       ), ( vec![ \"checking command ...";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "begin_unified_exec_startup(&mut chat, \"call-1\", \"proc-1\", \
       \"sleep 2\");";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       &format!(\"hook-{index}\"), \
       codex_app_server_protocol::HookEventName::PreToolUse, \
       Some(message), ), );";
      Snapshot "assert_chatwidget_snapshot!( snapshot, format!( \"80 \
       columns:\\n{}\\n120 columns:\\n{}\", hook_status_frame(&chat, \
       /*width*/ 80), ...";
      Setup "let rendered = hook_status_frame(&chat, /*width*/ 120);";
      Check "assert!(rendered.contains(\"1 background terminal running\"));";
      Check "assert!(!rendered.contains(\"checking command policy\"));";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/status_and_layout.rs:6515 *)
let session_end_hook_has_standalone_activity_row () =
  scenario
    [ Setup "for (message, snapshot) in [ (Some(\"saving session summary\"), \
       \"session_end_hook_activity\"), (None, \
       \"session_end_hook_activity_without_message\"), ] {";
      Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"session-end\", \
       codex_app_server_protocol::HookEventName::SessionEnd, message, \
       ), );";
      Setup "let hidden = hook_status_frame(&chat, /*width*/ 80);";
      Act "reveal_running_hooks(&mut chat);";
      Setup "let running = hook_status_frame(&chat, /*width*/ 80);";
      Act "handle_hook_completed( &mut chat, hook_completed_run( \
       \"session-end\", \
       codex_app_server_protocol::HookEventName::SessionEnd, ...";
      Snapshot "assert_chatwidget_snapshot!( snapshot, format!( \"before \
       reveal:\\n{hidden}\\nrunning:\\n{running}\\ncompleted:\\n{}\", \
       hook_status_frame(&chat, ...";
      Check "assert!(drain_insert_history(&mut rx).is_empty());" ]

(* src/chatwidget/tests/status_and_layout.rs:6553 *)
let overlapping_hook_live_cell_tracks_parallel_quiet_hooks () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.on_task_started();";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Thinking\");";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"post-tool-use:1:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::PostToolUse, ...";
      Act "reveal_running_hooks(&mut chat);";
      Check "assert_eq!(chat.status_state.current_status.header, \
       \"Thinking\");";
      Setup "let all_completed_snapshot = \
       hook_status_and_history_snapshot(&chat, \"all completed\", \
       \"\");";
      Check "assert!(chat.active_hook_cell.is_none());";
      Snapshot "assert_chatwidget_snapshot!( \
       \"overlapping_hook_live_cell_snapshot\", format!( ..." ]

(* src/chatwidget/tests/status_and_layout.rs:6627 *)
let running_hook_does_not_displace_active_exec_cell () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let begin = begin_exec(&mut chat, \"call-1\", \"echo done\");";
      Setup "let exec_running = active_blob(&chat);";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"post-tool-use:0:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::PostToolUse, ...";
      Act "end_exec(&mut chat, begin, \"done\", \"\", /*exit_code*/ 0);";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Setup "let quiet_hook_completed = hook_status_frame(&chat, /*width*/ \
       80);";
      Check "assert!(chat.active_hook_cell.is_none());";
      Snapshot "assert_chatwidget_snapshot!( \
       \"hook_runs_while_exec_active_snapshot\", format!( \"exec \
       running:\\n{exec_running}\\nexec and hook ..." ]

(* src/chatwidget/tests/status_and_layout.rs:6674 *)
let running_hook_never_adds_active_transcript_lines () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "begin_exec(&mut chat, \"call-1\", \"echo done\");";
      Check "let exec_only_line_count = chat \
       .active_cell_transcript_lines(/*width*/ 80) .expect(\"active \
       exec transcript lines\") .len();";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"post-tool-use:0:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::PostToolUse, ...";
      Check "let hidden_hook_transcript = chat \
       .active_cell_transcript_lines(/*width*/ 80) .expect(\"active \
       exec transcript lines\");";
      Check "assert_eq!(hidden_hook_transcript.len(), exec_only_line_count);";
      Act "reveal_running_hooks(&mut chat);";
      Check "let visible_hook_transcript = chat \
       .active_cell_transcript_lines(/*width*/ 80) .expect(\"active \
       exec transcript lines\");";
      Check "assert_eq!(visible_hook_transcript.len(), exec_only_line_count);" ]

(* src/chatwidget/tests/status_and_layout.rs:6704 *)
let context_only_hook_completed_before_reveal_stays_out_of_history () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_hook_started( &mut chat, hook_started_run( \
       \"session-start:0:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::SessionStart, ...";
      Act "handle_hook_completed( &mut chat, hook_completed_run( \
       \"session-start:0:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::SessionStart, ...";
      Act "kind: codex_app_server_protocol::HookOutputEntryKind::Context, \
       text: \"session context\\nsecond line\".to_string(), }], ), );";
      Check "assert!(drain_insert_history(&mut rx).is_empty());";
      Check "assert!(chat.active_hook_cell.is_none());" ]

(* src/chatwidget/tests/status_and_layout.rs:6734 *)
let stopped_hook_hides_model_context_and_preserves_stop_reason_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "handle_hook_completed( &mut chat, hook_completed_run( \
       \"session-start:0:/tmp/hooks.json\", \
       codex_app_server_protocol::HookEventName::SessionStart, ...";
      Act "kind: codex_app_server_protocol::HookOutputEntryKind::Context, \
       text: \"This hook context is intentionally long enough to wrap \
       across several ...";
      Act "codex_app_server_protocol::HookOutputEntry {";
      Act "kind: codex_app_server_protocol::HookOutputEntryKind::Stop, \
       text: \"The hook stopped this turn for an important \
       reason.\\nThis second line must ...";
      Setup "let history = drain_insert_history(&mut rx) .iter() .map(|lines| \
       lines_to_single_string(lines)) .collect::<String>();";
      Snapshot "assert_chatwidget_snapshot!( \
       \"stopped_hook_hides_model_context_and_preserves_stop_reason\", \
       history );" ]

(* src/chatwidget/tests/status_and_layout.rs:6768 *)
let hook_started_run () =
  scenario
    [ Act "hook_run_summary( id, event_name, \
       codex_app_server_protocol::HookRunStatus::Running, \
       status_message, Vec::new(), )" ]

(* src/chatwidget/tests/status_and_layout.rs:6782 *)
let hook_completed_run () =
  scenario
    [ Act "hook_run_summary( id, event_name, status, /*status_message*/ \
       None, entries, )" ]

(* src/chatwidget/tests/status_and_layout.rs:6820 *)
let hook_status_and_history_snapshot () =
  scenario
    [ Setup "let history = if history.is_empty() {";
      Act "\"<empty>\" } else {";
      Act "history };";
      Act "format!( \"{phase}\\nactivity:\\n{}\\nhistory:\\n{history}\", \
       hook_status_frame(chat, /*width*/ 80), )" ]

(* src/chatwidget/tests/status_and_layout.rs:6832 *)
let hook_status_frame () =
  scenario
    [ Setup "let height = chat.desired_height(width);";
      Check "let mut terminal = \
       ratatui::Terminal::new(TestBackend::new(width, height)) \
       .expect(\"create terminal for hook activity\");";
      Check "terminal .draw(|frame| chat.render(frame.area(), \
       frame.buffer_mut())) .expect(\"render hook activity frame\");" ]

(* src/chatwidget/tests/status_and_layout.rs:6850 *)
let chatwidget_exec_and_status_layout_vt100_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "complete_assistant_message( &mut chat, \"msg-search\", \"I’m \
       going to search the repo for where “Change Approved” is rendered \
       to update that view.\", ...";
      Act "query: Some(\"Change Approved\".into()), path: None, cmd: \"rg \
       \\\"Change Approved\\\"\".into(), },";
      Act "name: \"diff_render.rs\".into(), cmd: \"cat \
       diff_render.rs\".into(), path: \"diff_render.rs\".into(), },";
      Act "handle_exec_begin( &mut chat, \
       AppServerThreadItemPayload::CommandExecution {";
      Check "let mut term = \
       crate::custom_terminal::Terminal::with_options(backend).expect(\"terminal\");";
      Setup "for lines in drain_insert_history(&mut rx) {";
      Check "crate::insert_history::insert_history_lines(&mut term, lines) \
       .expect(\"Failed to insert history lines in test\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"chatwidget_exec_and_status_layout_vt100_snapshot\", ..." ]

(* src/chatwidget/tests/status_and_layout.rs:6953 *)
let chatwidget_markdown_code_blocks_vt100_snapshot () =
  scenario
    [ Setup "let (mut chat, mut rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Setup "let height: u16 = 50;";
      Check "let mut term = \
       crate::custom_terminal::Terminal::with_options(backend).expect(\"terminal\");";
      Act "``` \"#;";
      Act "loop {";
      Check "crate::insert_history::insert_history_lines(&mut term, lines) \
       .expect(\"Failed to insert history lines in test\");";
      Setup "for lines in drain_insert_history_normalized(&mut rx) {";
      Check "crate::insert_history::insert_history_lines(&mut term, lines) \
       .expect(\"Failed to insert history lines in test\");";
      Snapshot "assert_chatwidget_snapshot!( \
       \"chatwidget_markdown_code_blocks_vt100_snapshot\", \
       normalize_snapshot_paths(term.backend().vt100().screen().contents()) \
       );" ]

(* src/chatwidget/tests/status_and_layout.rs:7034 *)
let chatwidget_tall () =
  scenario
    [ Setup "let (mut chat, _rx, _op_rx) = \
       make_chatwidget_manual(/*model_override*/ None).await;";
      Act "chat.thread_id = Some(ThreadId::new());";
      Act "handle_turn_started(&mut chat, \"turn-1\");";
      Setup "for i in 0..30 {";
      Act "chat.queue_user_message(format!(\"Hello, world! {i}\").into());";
      Check "let mut term = \
       crate::custom_terminal::Terminal::with_options(backend).expect(\"terminal\");";
      Setup "let desired_height = chat.desired_height(width).min(height);";
      Act "term.draw(|f| {";
      Snapshot "assert_chatwidget_snapshot!( \"chatwidget_tall\", \
       normalize_snapshot_paths(term.backend().vt100().screen().contents()) \
       );" ]

let all_scenarios =
  [ sparkle_redraws_leave_the_sixel_pet_intact ();
    buffer_row_containing ();
    row_tail_is_blank ();
    ambient_pet_draw_uses_terminal_screen_area_not_short_inline_viewport ();
    ambient_pet_hides_notification_text_overlay ();
    status_widget_and_approval_modal_snapshot ();
    status_widget_active_snapshot ();
    stream_error_updates_status_indicator ();
    stream_error_restores_hidden_status_indicator ();
    warning_event_adds_warning_history_cell ();
    unsupported_code_mode_warning_renders_as_warning_history_cell ();
    repeated_model_metadata_warning_is_hidden_for_same_slug ();
    repeated_generic_warning_is_not_hidden ();
    status_line_invalid_items_warn_once ();
    status_line_hostname_renders_current_machine_hostname ();
    status_line_context_used_renders_labeled_percent ();
    status_line_context_remaining_renders_labeled_percent ();
    status_line_legacy_context_usage_renders_context_used_percent ();
    status_line_estimated_thread_cost_fetches_and_renders_backend_estimate ();
    status_line_thread_credits_fetches_and_renders_fractional_credits ();
    status_line_thread_credits_and_cost_share_one_backend_request ();
    status_line_thread_credits_remain_visible_when_usd_is_unavailable ();
    terminal_title_thread_usage_fetches_and_renders_without_status_line ();
    terminal_title_thread_credits_remain_visible_when_usd_is_unavailable ();
    terminal_title_and_status_line_share_one_thread_usage_request ();
    status_line_estimated_thread_cost_avoids_unsupported_plan_requests ();
    status_line_estimated_thread_cost_stops_after_backend_disables_feature ();
    status_line_estimated_thread_cost_preserves_cached_amount_during_settlement ();
    completed_turn_refreshes_estimated_thread_cost ();
    completed_turn_refreshes_credits_only_terminal_title ();
    interrupted_turn_refreshes_estimated_thread_usage ();
    failed_turn_refreshes_estimated_thread_usage ();
    status_line_estimated_thread_cost_rejects_stale_thread_completions ();
    status_line_estimated_thread_cost_footer_snapshot ();
    status_line_workspace_headline_renders_cached_value ();
    status_line_workspace_headline_omits_when_unavailable ();
    workspace_headline_update_applies_feature_disabled_result ();
    workspace_headline_update_applies_available_headline ();
    account_update_clears_workspace_headline_state ();
    workspace_headline_fetch_allows_backend_auth_without_chatgpt_account ();
    replacement_widget_rejects_the_previous_widgets_workspace_headline ();
    account_update_discards_stale_workspace_headline_results ();
    status_line_branch_state_resets_when_git_branch_disabled ();
    status_line_branch_refreshes_after_turn_complete ();
    status_line_branch_refreshes_after_interrupt ();
    install_workspace_command_runner ();
    interrupted_turn_clears_visible_running_hook ();
    completed_turn_clears_visible_running_hook ();
    status_line_processing_tier_updates_with_selection ();
    status_line_fast_mode_updates_on_model_change ();
    status_line_fast_mode_footer_snapshot ();
    status_line_model_with_reasoning_includes_fast_for_fast_capable_models ();
    terminal_title_model_updates_on_model_change_without_manual_refresh ();
    status_line_and_terminal_title_reasoning_render_only_effort ();
    status_line_reasoning_updates_on_mode_switch_without_manual_refresh ();
    status_line_model_with_reasoning_updates_on_mode_switch_without_manual_refresh ();
    status_line_model_with_reasoning_plan_mode_footer_snapshot ();
    renamed_thread_footer_title_snapshot ();
    status_line_model_with_reasoning_speed_footer_snapshots ();
    status_line_model_with_reasoning_context_remaining_footer_snapshot ();
    status_line_goal_active_token_budget_footer_snapshot ();
    status_line_goal_complete_elapsed_footer_snapshot ();
    session_configured_clears_goal_status_footer ();
    thread_goal_update_for_other_thread_is_ignored ();
    goal_status_indicator_formats_statuses_and_budgets ();
    goal_status_indicator_line_formats_goal_text ();
    test_thread_goal ();
    runtime_metrics_websocket_timing_logs_and_final_separator_sums_totals ();
    multiple_agent_messages_in_single_turn_emit_multiple_headers ();
    final_reasoning_then_message_without_deltas_are_rendered ();
    deltas_then_same_final_message_are_rendered_snapshot ();
    unterminated_prose_is_visible_before_completion ();
    unterminated_agent_delta_does_not_redraw_unchanged_stream_tail ();
    newline_agent_delta_redraws_stream_tail_after_noop_catch_up ();
    newline_plan_delta_redraws_stream_tail_after_noop_catch_up ();
    regular_commit_tick_clears_orphaned_plan_stream_tail ();
    reasoning_delta_redraws_when_latest_usable_line_changes ();
    reasoning_delta_does_not_double_schedule_visible_status_redraw ();
    reasoning_delta_restores_recreated_status_indicator_header ();
    user_prompt_submit_app_server_hook_notifications_render_snapshot ();
    hook_events_render_consistently ();
    quiet_hook_cleanup_starts_when_the_hook_is_revealed ();
    blocked_and_failed_hooks_render_feedback_and_errors ();
    completed_hook_with_output_flushes_immediately ();
    completed_hook_output_precedes_following_assistant_message ();
    completed_same_id_hook_output_survives_restart ();
    running_hooks_fit_around_background_activity_and_finish_without_history_snapshot ();
    session_end_hook_has_standalone_activity_row ();
    overlapping_hook_live_cell_tracks_parallel_quiet_hooks ();
    running_hook_does_not_displace_active_exec_cell ();
    running_hook_never_adds_active_transcript_lines ();
    context_only_hook_completed_before_reveal_stays_out_of_history ();
    stopped_hook_hides_model_context_and_preserves_stop_reason_snapshot ();
    hook_started_run ();
    hook_completed_run ();
    hook_status_and_history_snapshot ();
    hook_status_frame ();
    chatwidget_exec_and_status_layout_vt100_snapshot ();
    chatwidget_markdown_code_blocks_vt100_snapshot ();
    chatwidget_tall () ]
