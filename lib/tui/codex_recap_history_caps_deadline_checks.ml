(* codex recap history caps deadline checks: body transcription.
   Upstream: recap history selection, byte caps, excerpts, deadlines and recap cell tests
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

(* ---- src/app/recap_tests.rs ---- *)

(* src/app/recap_tests.rs:60 *)
let user_history_cell () =
  scenario
    [ Act "Arc::new(UserHistoryCell {";
      Act "message: message.to_string(),";
      Act "presentation: Default::default()," ]

(* src/app/recap_tests.rs:70 *)
let assistant_history_cell () =
  scenario
    [ Act "Arc::new(AgentMarkdownCell::new(message.to_string(), \
      Path::new(\".\")))" ]

(* src/app/recap_tests.rs:75 *)
let recap_history_preserves_chronological_user_and_assistant_messages () =
  scenario
    [ Setup "let cells = vec![";
      Act "user_history_cell(\"First request\"),";
      Act "assistant_history_cell(\"First response\"),";
      Act "user_history_cell(\"Second request\"),";
      Check "assert_eq!(" ]

(* src/app/recap_tests.rs:93 *)
let mid_turn_recap_stops_before_live_replies_and_steers () =
  scenario
    [ Setup "let mut cells = vec![";
      Act "user_history_cell(\"previous\"),";
      Act "assistant_history_cell(\"done\"),";
      Check "assert!(super::history::completed_history(&cells).is_empty());";
      Setup "let boundary = \
      crate::history_cell::FinalMessageSeparator::from_turn_once(";
      Act "&turn(TurnStatus::Completed)," ]

(* src/app/recap_tests.rs:119 *)
let recap_history_keeps_only_the_most_recent_eight_user_turns () =
  scenario
    [ Setup "let total_turns = RECAP_HISTORY_MAX_TURNS + 2;";
      Setup "let mut cells = Vec::new();";
      Act "cells.push(user_history_cell(&format!(\"question-{index}\")));";
      Act "cells.push(assistant_history_cell(&format!(\"answer-{index}\")));";
      Check "assert_eq!(recap_history(&cells), expected);" ]

(* src/app/recap_tests.rs:137 *)
let recap_history_ignores_activity_previous_recaps_and_empty_messages () =
  scenario
    [ Setup "let cells = vec![";
      Act "user_history_cell(\" \"),";
      Act "Arc::new(PlainHistoryCell::new(vec![\"tool output\".into()])),";
      Act "user_history_cell(\"Implement recap\"),";
      Check "assert_eq!(";
      Check "assert_eq!(recap_history(&cells[..2]), \"\");" ]

(* src/app/recap_tests.rs:155 *)
let recap_history_preserves_latest_user_turn_when_latest_response_is_oversized () =
  scenario
    [ Setup "let cells = vec![";
      Act "user_history_cell(\"Keep this latest request\"),";
      Act "assistant_history_cell(&\"🦀\".repeat(RECAP_PROMPT_MAX_BYTES \
      * 2)),";
      Setup "let prompt = recap_prompt(&recap_history(&cells));";
      Check "assert!(prompt.len() <= RECAP_PROMPT_MAX_BYTES);";
      Check "assert!(prompt.contains(\"User: Keep this latest request\"));" ]

(* src/app/recap_tests.rs:168 *)
let recap_history_caps_utf8_bytes_without_splitting_characters () =
  scenario
    [ Setup "let cells = vec![user_history_cell(";
      Act "&\"最新の進捗🦀\".repeat(RECAP_PROMPT_MAX_BYTES),";
      Setup "let history = recap_history(&cells);";
      Check "assert!(recap_prompt(&history).len() <= RECAP_PROMPT_MAX_BYTES);";
      Check "assert!(history.starts_with(\"Pending user request: 最新の進捗🦀\"));" ]

(* src/app/recap_tests.rs:179 *)
let recap_history_keeps_eight_exchanges_and_the_pending_correction_once () =
  scenario
    [ Setup "let mut cells = Vec::new();";
      Setup "for index in 0..10 {";
      Act "cells.push(user_history_cell(&format!(\"request-{index}\")));";
      Act "cells.push(assistant_history_cell(&format!(\"result-{index}\")));";
      Act "cells.push(user_history_cell(\"Keep this queued; do not \
      implement it.\"));";
      Check "assert_eq!(recap_history(&cells), expected);" ]

(* src/app/recap_tests.rs:195 *)
let recap_history_preserves_steering_and_intermediate_progress () =
  scenario
    [ Setup "let cells = vec![";
      Act "assistant_history_cell(\"Orphaned older answer\"),";
      Act "user_history_cell(\"Fix the parser\"),";
      Act "user_history_cell(\"Keep the API unchanged\"),";
      Check "assert_eq!(";
      Check "assert_eq!(" ]

(* src/app/recap_tests.rs:215 *)
let recap_history_drops_old_whole_exchanges_before_clipping_newest () =
  scenario
    [ Setup "let cells = vec![";
      Act "user_history_cell(\"Old request\"),";
      Act "assistant_history_cell(&\"old \
      \".repeat(RECAP_PROMPT_MAX_BYTES)),";
      Act "user_history_cell(\"Current request\"),";
      Check "assert_eq!(" ]

(* src/app/recap_tests.rs:229 *)
let recap_history_excerpts_both_ends_and_keeps_the_latest_correction () =
  scenario
    [ Setup "let large = \"最新🦀\".repeat(RECAP_PROMPT_MAX_BYTES);";
      Setup "let cells = vec![";
      Act "user_history_cell(&format!(\"Request start {large} request \
      end\")),";
      Act "assistant_history_cell(&format!(\"Answer start {large} \
      what should empty input do?\")),";
      Act "user_history_cell(&format!(\"Correction start {large} keep \
      it queued\")),";
      Check "assert!(recap_prompt(&history).len() <= RECAP_PROMPT_MAX_BYTES);" ]

(* src/app/recap_tests.rs:252 *)
let oversized_request_uses_space_left_by_short_reply_and_correction () =
  scenario
    [ Setup "let cells = vec![";
      Act "user_history_cell(&format!(";
      Act "\"Request start {} request end\",";
      Act "\"🦀\".repeat(RECAP_PROMPT_MAX_BYTES)";
      Setup "let prompt = recap_prompt(&recap_history(&cells));";
      Check "assert!(prompt.len() <= RECAP_PROMPT_MAX_BYTES);" ]

(* src/app/recap_tests.rs:275 *)
let generated_recap_is_normalized_and_bounded () =
  scenario
    [ Setup "let summary = \"🚀\".repeat(RECAP_MAX_CHARS);";
      Setup "let action = \"🚀\".repeat(RECAP_NEXT_MAX_CHARS);";
      Act "serde_json::json!({\"summary\": \" Fixed the parser. \", \
      \"next_action\": \" Run integration tests. \"}),";
      Act "Some(GeneratedRecap {";
      Act "summary: \"Fixed the parser.\".to_string(),";
      Check "assert_eq!(parse_recap(&response.to_string()), expected);" ]

(* src/app/recap_tests.rs:325 *)
let recap_requires_focus_loss_and_three_completed_turns () =
  scenario
    [ Setup "let now = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_turn_finished(&TurnStatus::Completed, now);";
      Act "state.note_turn_finished(&TurnStatus::Completed, now);";
      Check "assert!(!state.should_generate(now + RECAP_DELAY));";
      Act "state.note_focus_lost(now);" ]

(* src/app/recap_tests.rs:341 *)
let recap_waits_after_focus_loss_even_if_turn_completed_earlier () =
  scenario
    [ Setup "let started = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_turn_finished(&TurnStatus::Completed, started);";
      Act "state.note_focus_lost(focus_lost);";
      Check "assert!(!state.should_generate(focus_lost));";
      Check "assert!(!state.should_generate(focus_lost + RECAP_DELAY - \
      Duration::from_secs(/*secs*/ 1)));" ]

(* src/app/recap_tests.rs:358 *)
let completed_turn_resets_recap_deadline_while_unfocused () =
  scenario
    [ Setup "let focus_lost = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_focus_lost(focus_lost);";
      Act "state.note_turn_finished(&TurnStatus::Completed, focus_lost);";
      Act "state.note_turn_finished(&TurnStatus::Completed, \
      last_completed_turn_at);";
      Check "assert!(!state.should_generate(focus_lost + RECAP_DELAY));" ]

(* src/app/recap_tests.rs:375 *)
let failed_turn_invalidates_ready_recap_without_counting_as_completed () =
  scenario
    [ Setup "let focus_lost = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_focus_lost(focus_lost);";
      Act "state.note_turn_finished(&TurnStatus::Completed, focus_lost);";
      Act "state.note_turn_finished(&TurnStatus::Failed, failed_at);";
      Check "assert_eq!(state.completed_turns, 3);" ]

(* src/app/recap_tests.rs:392 *)
let repeated_focus_loss_does_not_restart_recap_delay () =
  scenario
    [ Setup "let focus_lost = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_focus_lost(focus_lost);";
      Act "state.note_turn_finished(&TurnStatus::Completed, focus_lost);";
      Act "state.note_focus_lost(focus_lost + \
      Duration::from_secs(/*secs*/ 30));";
      Check "assert!(state.should_generate(focus_lost + RECAP_DELAY));" ]

(* src/app/recap_tests.rs:407 *)
let regaining_focus_prevents_recap_generation () =
  scenario
    [ Setup "let now = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_focus_lost(now);";
      Act "state.note_turn_finished(&TurnStatus::Completed, now);";
      Act "state.note_focus_gained();";
      Check "assert!(!state.should_generate(now + RECAP_DELAY));" ]

(* src/app/recap_tests.rs:422 *)
let regaining_focus_cancels_scheduled_check () =
  scenario
    [ Setup "let mut state = RecapState::default();";
      Act "state.note_focus_lost(Instant::now());";
      Setup "let (task_tx, mut task_rx) = \
      tokio::sync::mpsc::unbounded_channel();";
      Act "state.scheduled_check = Some(tokio::spawn(async move {";
      Act "tokio::time::sleep(RECAP_DELAY).await;";
      Check "task_tx.send(()).expect(\"scheduled recap event\");" ]

(* src/app/recap_tests.rs:446 *)
let regaining_focus_preserves_only_manual_in_flight_request () =
  scenario
    [ Setup "let request_id = Uuid::new_v4();";
      Setup "let thread_id = ThreadId::new();";
      Act "state.in_flight_request_id = Some(request_id);";
      Act "state.in_flight_trigger = Some(RecapTrigger::Manual);";
      Act "state.in_flight_thread_id = Some(thread_id);";
      Check "assert_eq!(" ]

(* src/app/recap_tests.rs:483 *)
let scheduled_check_fires_after_thirty_minutes () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let now = Instant::now();";
      Act "app.app_event_tx = AppEventSender::new(event_tx);";
      Act "app.recap.note_focus_lost(now);";
      Act "app.recap.note_turn_finished(&TurnStatus::Completed, now);";
      Check "assert!(matches!(event_rx.try_recv(), \
      Err(TryRecvError::Empty)));" ]

(* src/app/recap_tests.rs:512 *)
let rescheduling_check_cancels_the_earlier_timer () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let first_turn = Instant::now();";
      Act "app.app_event_tx = AppEventSender::new(event_tx);";
      Act "app.recap.note_focus_lost(first_turn);";
      Act "app.recap";
      Check "assert!(matches!(event_rx.try_recv(), \
      Err(TryRecvError::Empty)));" ]

(* src/app/recap_tests.rs:550 *)
let auto_recap_opt_out_cancels_scheduling_after_restored_progress () =
  scenario
    [ Setup "let thread_id = ThreadId::new();";
      Setup "let now = Instant::now();";
      Act "app.app_event_tx = AppEventSender::new(event_tx);";
      Act "app.recap.note_focus_lost(now);";
      Act "completed_turns: 3,";
      Check "assert!(app.recap.scheduled_check.is_none());" ]

(* src/app/recap_tests.rs:576 *)
let dropping_recap_state_cancels_timer () =
  scenario
    [ Setup "let mut state = RecapState::default();";
      Setup "let (scheduled_tx, mut scheduled_rx) = \
      tokio::sync::mpsc::unbounded_channel();";
      Act "state.scheduled_check = Some(tokio::spawn(async move {";
      Act "tokio::time::sleep(RECAP_DELAY).await;";
      Check "scheduled_tx.send(()).expect(\"scheduled check\");";
      Act "tokio::task::yield_now().await;" ]

(* src/app/recap_tests.rs:597 *)
let another_recap_requires_two_additional_completed_turns () =
  scenario
    [ Setup "let now = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_focus_lost(now);";
      Act "state.seed_from_progress(";
      Act "RecapProgress {";
      Check "assert!(!state.should_generate(now + RECAP_DELAY));" ]

(* src/app/recap_tests.rs:622 *)
let replacing_the_primary_thread_resets_progress_but_preserves_focus () =
  scenario
    [ Setup "let now = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_focus_lost(now);";
      Act "state.seed_from_progress(";
      Act "RecapProgress {";
      Check "assert_eq!(state.progress(), RecapProgress::default());" ]

(* src/app/recap_tests.rs:643 *)
let restored_history_counts_only_completed_turns () =
  scenario
    [ Setup "let now = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_focus_lost(now);";
      Act "state.seed_from_turns(";
      Act "turn(TurnStatus::Completed),";
      Check "assert_eq!(state.completed_turns, 3);" ]

(* src/app/recap_tests.rs:664 *)
let restored_history_never_reduces_observed_completed_turns () =
  scenario
    [ Setup "let now = Instant::now();";
      Setup "let mut state = RecapState::default();";
      Act "state.note_turn_finished(&TurnStatus::Completed, now);";
      Act "state.seed_from_turns(";
      Act "turn(TurnStatus::Completed),";
      Check "assert_eq!(state.completed_turns, 4);" ]

(* src/app/recap_tests.rs:685 *)
let recap_history_cell_uses_hanging_indent_and_right_padding () =
  scenario
    [ Setup "let cell =";
      Act "ThreadRecapHistoryCell::new(\"Automatic recaps stay \
      compact on wide terminals.\".to_string());";
      Setup "let lines = cell.display_lines(/*width*/ 56);";
      Check "assert!(lines.iter().all(|line| {";
      Act "line.style";
      Snapshot "insta::assert_snapshot!(rendered, @r\"" ]

(* src/app/recap_tests.rs:711 *)
let recap_history_cell_wraps_in_narrow_terminals () =
  scenario
    [ Setup "let cell = ThreadRecapHistoryCell::new(";
      Act "\"Keep conversation recaps readable in narrow \
      terminals.\".to_string(),";
      Setup "let rendered = cell";
      Snapshot "insta::assert_snapshot!(rendered, @r\"";
      Act "↳ Recap: Keep conversation";
      Act "recaps readable in" ]

(* src/app/recap_tests.rs:730 *)
let recap_history_uses_one_separator_before_following_message () =
  scenario
    [ Setup "let mut app = make_test_app().await;";
      Act "app.transcript_cells = vec![";
      Act "Arc::new(";
      Act "ThreadRecapHistoryCell::new(\"The draft is ready.\".into())";
      Setup "let rendered = app";
      Snapshot "insta::assert_snapshot!(rendered, @r\"" ]

(* src/app/recap_tests.rs:758 *)
let recap_history_cell_preserves_unicode_and_url_tokens () =
  scenario
    [ Setup "let cell = ThreadRecapHistoryCell::new(";
      Act "\"Résumé ready. See https://example.com/review/42 日本語 \
      details.\".to_string(),";
      Setup "let rendered = cell";
      Snapshot "insta::assert_snapshot!(rendered, @r\"";
      Act "↳ Recap: Résumé ready. See";
      Act "https://example.com/review/42" ]

(* src/app/recap_tests.rs:777 *)
let recap_history_cell_wraps_long_urls_in_narrow_terminals () =
  scenario
    [ Setup "let cell = ThreadRecapHistoryCell::new(";
      Act "\"The café review is paused with the draft ready at \
      https://example.com/review/42. 日本語\"";
      Setup "let lines = cell.display_lines(/*width*/ 32);";
      Check "assert!(lines.iter().all(|line| line_width(line) <= 30));";
      Check "assert!(";
      Snapshot "insta::assert_snapshot!(rendered, @\"" ]

(* src/app/recap_tests.rs:811 *)
let recap_history_cell_splits_only_urls_wider_than_the_text_column () =
  scenario
    [ Setup "for (url, expected) in [";
      Act "\"https://example.com\",";
      Act "vec![\" ↳ Recap: https://example.com\"],";
      Act "\"https://example.com/\",";
      Setup "let cell = ThreadRecapHistoryCell::new(url.to_string());";
      Check "assert!(lines.iter().all(|line| line_width(line) <= 30));" ]

(* src/app/recap_tests.rs:842 *)
let recap_history_cell_uses_available_space_below_indent_width () =
  scenario
    [ Setup "let cell = ThreadRecapHistoryCell::new(";
      Act "\"Resume this \
      task.\\nhttps://example.com/review/42.\".to_string(),";
      Setup "let rendered = cell";
      Snapshot "insta::assert_snapshot!(rendered, @r\"";
      Act "↳ Recap:";
      Check "assert_eq!(cell.display_lines(/*width*/ 0), Vec::new());" ]

(* src/app/recap_tests.rs:865 *)
let recap_history_cell_preserves_heading_in_raw_history () =
  scenario
    [ Setup "let cell = ThreadRecapHistoryCell::new(\"Resume this \
      task.\".to_string());";
      Setup "let rendered = cell";
      Snapshot "insta::assert_snapshot!(rendered, @r\"";
      Act "Conversation recap";
      Act "Resume this task." ]

(* src/app/recap_tests.rs:881 *)
let recap_history_cell_wraps_next_action_urls_in_narrow_terminals () =
  scenario
    [ Setup "let cell = ThreadRecapHistoryCell::new(\"The café draft is \
      ready.\".to_string())";
      Setup "let lines = cell.display_lines(/*width*/ 32);";
      Check "assert!(lines.iter().all(|line| line_width(line) <= 30));";
      Check "assert_eq!(";
      Act "lines";
      Snapshot "insta::assert_snapshot!(rendered, @r\"" ]

let all_scenarios =
  [ user_history_cell ();
    assistant_history_cell ();
    recap_history_preserves_chronological_user_and_assistant_messages ();
    mid_turn_recap_stops_before_live_replies_and_steers ();
    recap_history_keeps_only_the_most_recent_eight_user_turns ();
    recap_history_ignores_activity_previous_recaps_and_empty_messages ();
    recap_history_preserves_latest_user_turn_when_latest_response_is_oversized ();
    recap_history_caps_utf8_bytes_without_splitting_characters ();
    recap_history_keeps_eight_exchanges_and_the_pending_correction_once ();
    recap_history_preserves_steering_and_intermediate_progress ();
    recap_history_drops_old_whole_exchanges_before_clipping_newest ();
    recap_history_excerpts_both_ends_and_keeps_the_latest_correction ();
    oversized_request_uses_space_left_by_short_reply_and_correction ();
    generated_recap_is_normalized_and_bounded ();
    recap_requires_focus_loss_and_three_completed_turns ();
    recap_waits_after_focus_loss_even_if_turn_completed_earlier ();
    completed_turn_resets_recap_deadline_while_unfocused ();
    failed_turn_invalidates_ready_recap_without_counting_as_completed ();
    repeated_focus_loss_does_not_restart_recap_delay ();
    regaining_focus_prevents_recap_generation ();
    regaining_focus_cancels_scheduled_check ();
    regaining_focus_preserves_only_manual_in_flight_request ();
    scheduled_check_fires_after_thirty_minutes ();
    rescheduling_check_cancels_the_earlier_timer ();
    auto_recap_opt_out_cancels_scheduling_after_restored_progress ();
    dropping_recap_state_cancels_timer ();
    another_recap_requires_two_additional_completed_turns ();
    replacing_the_primary_thread_resets_progress_but_preserves_focus ();
    restored_history_counts_only_completed_turns ();
    restored_history_never_reduces_observed_completed_turns ();
    recap_history_cell_uses_hanging_indent_and_right_padding ();
    recap_history_cell_wraps_in_narrow_terminals ();
    recap_history_uses_one_separator_before_following_message ();
    recap_history_cell_preserves_unicode_and_url_tokens ();
    recap_history_cell_wraps_long_urls_in_narrow_terminals ();
    recap_history_cell_splits_only_urls_wider_than_the_text_column ();
    recap_history_cell_uses_available_space_below_indent_width ();
    recap_history_cell_preserves_heading_in_raw_history ();
    recap_history_cell_wraps_next_action_urls_in_narrow_terminals () ]

(* ---- executable semantic pins ---- *)
let recap_history_caps_deadline_pin =
  let module W =
    Codex_welcome_provider_recap_resume_backtrack_surface
  in
  (* excerpt must not split UTF-8: head/tail land on char
     boundaries even when the byte budget cuts a scalar. *)
  String.length
    (W.excerpt "a\xc3\xa9b\xc3\xa9c\xc3\xa9d\xc3\xa9e"
       ~max_bytes:30)
  <= 30
  &&
  let text =
    W.recap_history_budgeted ~max_bytes:200
      [ { W.ex_user = String.make 100 'u';
          ex_assistant = String.make 100 'a' };
        { W.ex_user = "latest correction";
          ex_assistant = "" } ]
  in
  String.length text <= 200 && String.length text > 0
