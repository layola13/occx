(* Experimental features, feedback, file-search popup and footer checks: body transcription.
   Upstream:
   src/bottom_pane/experimental_features_view_tests.rs (7),
   src/bottom_pane/feedback_note_view_tests.rs (14),
   src/bottom_pane/feedback_view.rs (10),
   src/bottom_pane/file_search_popup.rs (3),
   src/bottom_pane/footer.rs (11) at 52baeae
   (45 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream; executable semantic pins
   for the pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/bottom_pane/experimental_features_view_tests.rs ---- *)

(* src/bottom_pane/experimental_features_view_tests.rs:5 *)
let experimental_features_keep_following_choice_at_wrap_boundary () =
  scenario
    [ Setup "let (app_tx, _app_rx) = \
      tokio::sync::mpsc::unbounded_channel();";
      Setup "let view = ExperimentalFeaturesView::new( vec![ \
      ExperimentalFeatureItem { key: \"first\".into(), name: \"First \
      feature\".into(), description: \"A description that fits exactly at \
      this boundary.\".into(), enabled: true, writable: true, }, Exper ... \
      }";
      Setup "let mut snapshots = Vec::new();";
      Act "for width in [68, 69, 70, 71, 72] { let area = Rect::new( /*x*/ \
      0, /*y*/ 0, width, view.desired_height(width), ); let mut buffer = \
      Buffer::empty(area); view.render(area, &mut buffer); let text = \
      buffer_text(&buffer); assert!( text.contai ... }";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/bottom_pane/experimental_features_view_tests.rs:52 *)
let experimental_features_display_metadata () =
  scenario
    [ Act "for feature in [Feature::LoginShellPackagePath, \
      Feature::RespectSystemProxy] { let stage = feature.stage(); let \
      (app_tx, _app_rx) = tokio::sync::mpsc::unbounded_channel(); let view = \
      ExperimentalFeaturesView::new( vec![ExperimentalFeatur ... }" ]

(* src/bottom_pane/experimental_features_view_tests.rs:73 *)
let server_feature () =
  scenario
    [ Act "ExperimentalFeature { name: name.to_string(), stage: \
      ExperimentalFeatureStage::Beta, display_name: Some(format!(\"Server \
      {name}\")), description: Some(\"Description supplied by the \
      server.\".to_string()), announcement: None, enabled: true, d ... }" ]

(* src/bottom_pane/experimental_features_view_tests.rs:86 *)
let experimental_features_discovery_preserves_server_order_and_accepts_new_keys () =
  scenario
    [ Setup "let (app_tx, mut app_rx) = \
      tokio::sync::mpsc::unbounded_channel();";
      Setup "let (catalog_tx, catalog_rx) = oneshot::channel();";
      Setup "let mut view = ExperimentalFeaturesView::new( Vec::new(), \
      ThreadId::new(), Some(catalog_rx), AppEventSender::new(app_tx), \
      crate::keymap::RuntimeKeymap::default_list(), );";
      Act "view.toggle_selected();";
      Setup "let mut stable = server_feature(\"stable_feature\");";
      Act "stable.stage = ExperimentalFeatureStage::Stable;";
      Act "catalog_tx .send(Ok(vec![ server_feature(\"network_proxy\"), \
      server_feature(\"future_feature\"), \
      server_feature(\"analytics_plan_history\"), \
      server_feature(\"worktrees\"), \
      server_feature(\"realtime_conversation\"), \
      server_feature(\"tui_extensions_s...";
      Check "assert!(view.pre_draw_tick(Instant::now()));";
      Check "assert_eq!( view.features .iter() .map(|item| \
      (item.key.as_str(), item.enabled)) .collect::<Vec<_>>(), vec![ \
      (\"network_proxy\", true), (\"future_feature\", true), \
      (\"prevent_idle_sleep\", true) ] );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 100, \
      view.desired_height(/*width*/ 100), );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "view.render(area, &mut buffer);";
      Snapshot "insta::assert_snapshot!( \
      \"experimental_features_server_discovery\", buffer_text(&buffer) );";
      Act "view.state.selected_idx = Some(1);";
      Act "view.toggle_selected();";
      Check "assert!(!view.features[1].enabled);";
      Act "view.state.selected_idx = Some(0);";
      Act "view.toggle_selected();";
      Act "view.features[2].enabled = false;";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Check "assert!( matches!(app_rx.try_recv().unwrap(), \
      AppEvent::UpdateFeatureFlags { updates } if updates == \
      vec![(Feature::PreventIdleSleep, false)]) );";
      Setup "let AppEvent::SaveExperimentalFeatures { updates, response_tx, \
      .. }";
      Act "= app_rx.try_recv().unwrap() else { panic!(\"expected feature \
      edits\"); }";
      Check "assert_eq!( updates, vec![ (\"network_proxy\".to_string(), \
      false), (\"future_feature\".to_string(), false) ] );";
      Act "snapshot_view(\"experimental_features_saving\", &view);";
      Act "response_tx .send(Err(\"Saved but readback failed\".to_string())) \
      .unwrap();";
      Act "view.pre_draw_tick(Instant::now());";
      Act "snapshot_view(\"experimental_features_save_failed\", &view);";
      Act "view.features[0].enabled = true;";
      Act "view.features[1].enabled = true;";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Enter));";
      Setup "let AppEvent::SaveExperimentalFeatures { updates, response_tx, \
      .. }";
      Act "= app_rx.try_recv().unwrap() else { panic!(\"expected corrective \
      save without repeating special controls\"); }";
      Check "assert_eq!( updates, vec![ (\"network_proxy\".to_string(), \
      true), (\"future_feature\".to_string(), true) ] );";
      Act "response_tx .send(Err(\"Persistent write \
      rejection\".to_string())) .unwrap();";
      Act "view.pre_draw_tick(Instant::now());";
      Act "view.features[2].enabled = true;";
      Act "view.handle_key_event(KeyEvent::from(KeyCode::Esc));";
      Check "assert!(view.is_complete());";
      Check "assert!(app_rx.try_recv().is_err());" ]

(* src/bottom_pane/experimental_features_view_tests.rs:200 *)
let experimental_features_empty_error_and_cancel_remain_usable () =
  scenario
    [ Setup "let mut changed_default = server_feature(\"network_proxy\");";
      Act "changed_default.default_enabled = true;";
      Act "for (snapshot, result) in [ (\"experimental_features_empty\", \
      Ok(Vec::new())), ( \"experimental_features_unavailable\", Err(\"method \
      not found\".to_string()), ), ( \
      \"experimental_features_changed_default\", Ok(vec![changed_default]), \
      ), ] { let ... }";
      Setup "let (app_tx, _app_rx) = \
      tokio::sync::mpsc::unbounded_channel();";
      Setup "let (catalog_tx, catalog_rx) = oneshot::channel();";
      Setup "let view = ExperimentalFeaturesView::new( Vec::new(), \
      ThreadId::new(), Some(catalog_rx), AppEventSender::new(app_tx), \
      crate::keymap::RuntimeKeymap::default_list(), );";
      Act "drop(view);";
      Check "assert!(catalog_tx.send(Ok(Vec::new())).is_err());" ]

(* src/bottom_pane/experimental_features_view_tests.rs:254 *)
let buffer_text () =
  scenario
    [ Act "buffer .content .chunks(usize::from(buffer.area.width)) \
      .map(|row| { row.iter() .map(ratatui::buffer::Cell::symbol) \
      .collect::<String>() .trim_end() .to_string() }) .collect::<Vec<_>>() \
      .join(\"\\n\")" ]

(* src/bottom_pane/experimental_features_view_tests.rs:269 *)
let snapshot_view () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      view.desired_height(/*width*/ 80), );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "view.render(area, &mut buffer);";
      Snapshot "insta::assert_snapshot!(name, buffer_text(&buffer));" ]

(* ---- src/bottom_pane/feedback_note_view_tests.rs ---- *)

(* src/bottom_pane/feedback_note_view_tests.rs:13 *)
let render_buffer () =
  scenario
    [ Setup "let mut lines: Vec<String> = (0..area.height) .map(|row| { let \
      mut line = String::new(); for col in 0..area.width { let symbol = \
      buf[(area.x + col, area.y + row)].symbol(); if symbol.is_empty() { \
      line.push(' '); } else { line.push_str(&c ... }";
      Act "while lines.first().is_some_and(|l| l.trim().is_empty()) { \
      lines.remove(0); }";
      Act "while lines.last().is_some_and(|l| l.trim().is_empty()) { \
      lines.pop(); }";
      Act "lines.join(\"\\n\")" ]

(* src/bottom_pane/feedback_note_view_tests.rs:38 *)
let make_view () =
  scenario
    [ Setup "let (tx_raw, _rx) = \
      tokio::sync::mpsc::unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Act "FeedbackNoteView::new( category, /*turn_id*/ None, tx, \
      FeedbackConsent::SessionLogs, Some(FeedbackAudience::External), \
      /*can_save*/ true, )" ]

(* src/bottom_pane/feedback_note_view_tests.rs:52 *)
let feedback_category_titles () =
  scenario
    [ Act "for (category, title) in [ (FeedbackCategory::BadResult, \"▌ Tell \
      us more (bad result)\"), (FeedbackCategory::GoodResult, \"▌ Tell us \
      more (good result)\"), (FeedbackCategory::Bug, \"▌ Tell us more \
      (bug)\"), (FeedbackCategory::Other, \"▌ Tell u ... }" ]

(* src/bottom_pane/feedback_note_view_tests.rs:65 *)
let feedback_view_bug () =
  scenario
    [ Setup "let view = make_view(FeedbackCategory::Bug);";
      Setup "let rendered = render(&view, /*width*/ 60);";
      Snapshot "insta::assert_snapshot!(\"feedback_view_bug\", rendered);" ]

(* src/bottom_pane/feedback_note_view_tests.rs:72 *)
let feedback_view_safety_check () =
  scenario
    [ Setup "let view = make_view(FeedbackCategory::SafetyCheck);";
      Setup "let rendered = render(&view, /*width*/ 60);";
      Snapshot "insta::assert_snapshot!(\"feedback_view_safety_check\", \
      rendered);" ]

(* src/bottom_pane/feedback_note_view_tests.rs:79 *)
let feedback_disclosure_matches_audience_at_normal_and_narrow_widths () =
  scenario
    [ Setup "let mut rendered = Vec::new();";
      Act "for (audience, name, url, link_label) in [ ( \
      FeedbackAudience::External, \"external\", FEEDBACK_POLICY_URL, \
      \"Learnmore\", ), ( FeedbackAudience::OpenAiEmployee, \"employee\", \
      EMPLOYEE_FEEDBACK_FAQ_URL, \"here\", ), ] { let mut view = make_view( \
      ... }";
      Setup "let mut remote_view = make_view(FeedbackCategory::Bug);";
      Act "remote_view.can_save = false;";
      Act "rendered.push(format!( \"remote server (80 columns)\\n{}\", \
      render(&remote_view, /*width*/ 80) ));";
      Snapshot "insta::assert_snapshot!(\"feedback_disclosures\", \
      rendered.join(\"\\n\\n\"));" ]

(* src/bottom_pane/feedback_note_view_tests.rs:130 *)
let feedback_disclosure_scrolls_without_hiding_input_in_short_panes () =
  scenario
    [ Setup "let mut rendered = Vec::new();";
      Act "for (width, height) in [(40, 12), (80, 8)] { let mut view = \
      make_view(FeedbackCategory::Bug); view.upload_audience = \
      Some(FeedbackAudience::OpenAiEmployee); view.handle_paste(\"A visible \
      note.\".to_string()); let area = Rect::new(/*x*/ 0, ... }";
      Snapshot "insta::assert_snapshot!(\"feedback_disclosure_short_panes\", \
      rendered.join(\"\\n\\n\"));" ]

(* src/bottom_pane/feedback_note_view_tests.rs:165 *)
let feedback_disclosure_keeps_editor_visible_in_four_rows () =
  scenario
    [ Setup "let mut view = make_view(FeedbackCategory::Bug);";
      Act "view.upload_audience = Some(FeedbackAudience::OpenAiEmployee);";
      Act "view.handle_paste(\"A visible note.\".to_string());";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 80, \
      /*height*/ 4, );";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Check "assert!( view.cursor_pos(area) .is_some_and(|(x, y)| \
      area.contains((x, y).into())) );";
      Setup "let initial = render_buffer(area, &buf);";
      Check "assert!( initial.contains(\"Feedback sent to OpenAI may be used \
      to improve our models and products\") );";
      Setup "let mut saw_sensitive_information_notice = false;";
      Act "for _ in view.intro_lines(area.width, IntroContent::Full) { \
      view.handle_key_event(KeyEvent::from(KeyCode::PageDown)); buf = \
      Buffer::empty(area); view.render(area, &mut buf); \
      saw_sensitive_information_notice |= render_buffer(area, &buf).c ... }";
      Setup "let scrolled = render_buffer(area, &buf);";
      Check "assert!(saw_sensitive_information_notice);";
      Check "assert!(scrolled.contains(\"which is not sent to OpenAI\"));";
      Snapshot "insta::assert_snapshot!( \"feedback_disclosure_four_rows\", \
      format!(\"{initial}\\n\\n{scrolled}\") );";
      Setup "let narrow_area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 24, \
      /*height*/ 4, );";
      Act "for audience in [FeedbackAudience::OpenAiEmployee, \
      FeedbackAudience::External] { let mut view = \
      make_view(FeedbackCategory::SafetyCheck); view.upload_audience = \
      Some(audience); let mut buf = Buffer::empty(narrow_area); \
      view.render(narrow ... }" ]

(* src/bottom_pane/feedback_note_view_tests.rs:214 *)
let feedback_paste_burst_preserves_multiline_note_until_submit () =
  scenario
    [ Act "for consent in [FeedbackConsent::NoteOnly, \
      FeedbackConsent::SessionLogs] { for note in [\"x\\nrest\", \
      \"id\\n\\nbody\", \"foo\\nbar\", \"x\\t\\nrest\"] { let (tx, mut rx) = \
      tokio::sync::mpsc::unbounded_channel(); let mut view = \
      FeedbackNoteView::new( ... }" ]

(* src/bottom_pane/feedback_note_view_tests.rs:272 *)
let feedback_bracketed_paste_does_not_reach_chat_composer () =
  scenario
    [ Act "for consent in [FeedbackConsent::NoteOnly, \
      FeedbackConsent::SessionLogs] { let (tx, mut rx) = \
      tokio::sync::mpsc::unbounded_channel(); let tx = \
      AppEventSender::new(tx); let mut pane = \
      super::super::tests::test_pane(tx.clone()); pane.show_ ... }" ]

(* src/bottom_pane/feedback_note_view_tests.rs:311 *)
let remote_save_shortcut_keeps_the_note_for_explicit_upload () =
  scenario
    [ Setup "let (tx_raw, mut rx) = \
      tokio::sync::mpsc::unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = FeedbackNoteView::new( FeedbackCategory::Bug, \
      Some(\"turn-123\".to_string()), tx, FeedbackConsent::SessionLogs, \
      Some(FeedbackAudience::OpenAiEmployee), /*can_save*/ false, );";
      Act "view.textarea.insert_str(\" something broke \");";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('s'), \
      KeyModifiers::CONTROL));";
      Check "assert!(!view.is_complete());";
      Check "assert!(rx.try_recv().is_err());";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Setup "let event = rx.try_recv().expect(\"submit feedback event\");";
      Check "assert!(matches!( event, AppEvent::SubmitFeedback { category: \
      FeedbackCategory::Bug, reason: Some(reason), turn_id: Some(turn_id), \
      consent: FeedbackConsent::SessionLogs, destination: \
      FeedbackDestination::OpenAi(None), } if reason == \"som ... }";
      Check "assert_eq!(view.is_complete(), true);" ]

(* src/bottom_pane/feedback_note_view_tests.rs:344 *)
let submit_feedback_omits_empty_note () =
  scenario
    [ Setup "let (tx_raw, mut rx) = \
      tokio::sync::mpsc::unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = FeedbackNoteView::new( \
      FeedbackCategory::GoodResult, /*turn_id*/ None, tx, \
      FeedbackConsent::NoteOnly, Some(FeedbackAudience::External), \
      /*can_save*/ true, );";
      Act "view.handle_key_event(KeyCode::Enter.into());";
      Setup "let event = rx.try_recv().expect(\"submit feedback event\");";
      Check "assert!(matches!( event, AppEvent::SubmitFeedback { category: \
      FeedbackCategory::GoodResult, reason: None, turn_id: None, consent: \
      FeedbackConsent::NoteOnly, destination: \
      FeedbackDestination::OpenAi(None), } ));" ]

(* src/bottom_pane/feedback_note_view_tests.rs:372 *)
let save_shortcut_keeps_note_and_consent_with_or_without_uploads () =
  scenario
    [ Act "for audience in [None, Some(FeedbackAudience::External)] { let \
      (tx, mut rx) = tokio::sync::mpsc::unbounded_channel(); let mut view = \
      FeedbackNoteView::new( FeedbackCategory::Bug, \
      Some(\"turn-123\".into()), AppEventSender::new(tx), Feedback ... }" ]

(* src/bottom_pane/feedback_note_view_tests.rs:406 *)
let feedback_note_cancel_does_not_submit () =
  scenario
    [ Setup "let (tx_raw, mut rx) = \
      tokio::sync::mpsc::unbounded_channel::<AppEvent>();";
      Setup "let mut view = FeedbackNoteView::new( FeedbackCategory::Bug, \
      /*turn_id*/ None, AppEventSender::new(tx_raw), \
      FeedbackConsent::NoteOnly, Some(FeedbackAudience::OpenAiEmployee), \
      /*can_save*/ true, );";
      Act "view.textarea.insert_str(\"unfinished feedback\");";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Check "assert_eq!(view.is_complete(), true);";
      Check "assert!(rx.try_recv().is_err());" ]

(* ---- src/bottom_pane/feedback_view.rs ---- *)

(* src/bottom_pane/feedback_view.rs:350 *)
let render_renderable () =
  scenario
    [ Setup "let height = renderable.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "renderable.render(area, &mut buf);";
      Act "render_buffer(area, &buf)" ]

(* src/bottom_pane/feedback_view.rs:358 *)
let feedback_view_render_buffer () =
  scenario
    [ Setup "let mut lines: Vec<String> = (0..area.height) .map(|row| { let \
      mut line = String::new(); for col in 0..area.width { let symbol = \
      buf[(area.x + col, area.y + row)].symbol(); if symbol.is_empty() { \
      line.push(' '); } else { line.push_str(&c ... }";
      Act "while lines.first().is_some_and(|l| l.trim().is_empty()) { \
      lines.remove(0); }";
      Act "while lines.last().is_some_and(|l| l.trim().is_empty()) { \
      lines.pop(); }";
      Act "lines.join(\"\\n\")" ]

(* src/bottom_pane/feedback_view.rs:399 *)
let feedback_upload_consent_lists_doctor_report () =
  scenario
    [ Setup "let params = feedback_consent_params( /*share*/ None, \
      FeedbackCategory::Bug, \
      Some(std::path::PathBuf::from(\"rollout.jsonl\")), \
      Some(\"auto-review-rollout.jsonl\".to_string()), \
      /*include_windows_sandbox_log*/ false, /*can_save*/ true, &Feedb...";
      Setup "let rendered = render_renderable(params.header.as_ref(), \
      /*width*/ 60);";
      Snapshot "insta::assert_snapshot!(\"feedback_upload_consent_lists_doctor_report\", \
      rendered);" ]

(* src/bottom_pane/feedback_view.rs:416 *)
let feedback_upload_consent_lists_windows_sandbox_log_when_included () =
  scenario
    [ Setup "let params = feedback_consent_params( /*share*/ None, \
      FeedbackCategory::Bug, \
      Some(std::path::PathBuf::from(\"rollout.jsonl\")), \
      Some(\"auto-review-rollout.jsonl\".to_string()), \
      /*include_windows_sandbox_log*/ true, /*can_save*/ true, &Feedba...";
      Setup "let rendered = render_renderable(params.header.as_ref(), \
      /*width*/ 60);";
      Snapshot "insta::assert_snapshot!( \
      \"feedback_upload_consent_lists_windows_sandbox_log_when_included\", \
      rendered );" ]

(* src/bottom_pane/feedback_view.rs:436 *)
let should_show_feedback_connectivity_details_only_for_non_good_result_with_diagnostics () =
  scenario
    [ Setup "let diagnostics = \
      FeedbackDiagnostics::new(vec![FeedbackDiagnostic { headline: \"Proxy \
      environment variables are set and may affect connectivity.\" \
      .to_string(), details: vec![\"HTTP_PROXY = http: }]);";
      Check "assert_eq!( \
      should_show_feedback_connectivity_details(FeedbackCategory::Bug, \
      &diagnostics), true );";
      Check "assert_eq!( \
      should_show_feedback_connectivity_details(FeedbackCategory::GoodResult, \
      &diagnostics), false );";
      Check "assert_eq!( should_show_feedback_connectivity_details( \
      FeedbackCategory::BadResult, &FeedbackDiagnostics::default() ), false \
      );" ]

(* src/bottom_pane/feedback_view.rs:461 *)
let issue_url_available_for_bug_bad_result_safety_check_and_other () =
  scenario
    [ Setup "let bug_url = issue_url_for_category( FeedbackCategory::Bug, \
      \"thread-1\", FeedbackAudience::OpenAiEmployee, );";
      Setup "let expected_slack_url = \"http:";
      Check "assert_eq!(bug_url.as_deref(), \
      Some(expected_slack_url.as_str()));";
      Setup "let bad_result_url = issue_url_for_category( \
      FeedbackCategory::BadResult, \"thread-2\", \
      FeedbackAudience::OpenAiEmployee, );";
      Check "assert!(bad_result_url.is_some());";
      Setup "let other_url = issue_url_for_category( \
      FeedbackCategory::Other, \"thread-3\", \
      FeedbackAudience::OpenAiEmployee, );";
      Check "assert!(other_url.is_some());";
      Setup "let safety_check_url = issue_url_for_category( \
      FeedbackCategory::SafetyCheck, \"thread-4\", \
      FeedbackAudience::OpenAiEmployee, );";
      Check "assert!(safety_check_url.is_some());";
      Check "assert!( issue_url_for_category( FeedbackCategory::GoodResult, \
      \"t\", FeedbackAudience::OpenAiEmployee ) .is_none() );";
      Setup "let bug_url_non_employee = \
      issue_url_for_category(FeedbackCategory::Bug, \"t\", \
      FeedbackAudience::External);";
      Setup "let expected_external_url = \"https:";
      Check "assert_eq!(bug_url_non_employee.as_deref(), \
      Some(expected_external_url));" ]

(* src/bottom_pane/feedback_view.rs:506 *)
let feedback_success_cell_matches_external_bug_copy () =
  scenario
    [ Setup "let rendered = render_cell( &feedback_success_cell( \
      FeedbackCategory::Bug, /*include_logs*/ true, \"thread-1\", \
      /*cloud_feedback_id*/ None, FeedbackAudience::External, ), /*width*/ \
      120, );";
      Check "assert_eq!( rendered, \"• Feedback uploaded. Please open an \
      issue using the following URL:\\n\\n https: );" ]

(* src/bottom_pane/feedback_view.rs:524 *)
let feedback_success_cell_matches_employee_bug_copy () =
  scenario
    [ Setup "let render = |cloud_feedback_id| { render_cell( \
      &feedback_success_cell( FeedbackCategory::Bug, /*include_logs*/ true, \
      \"thread-2\", cloud_feedback_id, FeedbackAudience::OpenAiEmployee, ), \
      /*width*/ 120, ) }";
      Setup "let rendered = render(/*cloud_feedback_id*/ None);";
      Snapshot "insta::assert_snapshot!(\"feedback_success_employee\", \
      rendered);";
      Setup "let rendered = \
      render(Some(\"1234567890abcdef1234567890abcdef\"));";
      Snapshot "insta::assert_snapshot!(\"feedback_success_employee_cloud\", \
      rendered);" ]

(* src/bottom_pane/feedback_view.rs:544 *)
let feedback_success_cell_matches_good_result_copy () =
  scenario
    [ Setup "let rendered = render_cell( &feedback_success_cell( \
      FeedbackCategory::GoodResult, /*include_logs*/ false, \"thread-3\", \
      /*cloud_feedback_id*/ None, FeedbackAudience::External, ), /*width*/ \
      120, );";
      Check "assert_eq!( rendered, \"• Feedback recorded (no logs). Thanks \
      for the feedback!\\n\\n Thread ID: thread-3\" );" ]

(* src/bottom_pane/feedback_view.rs:562 *)
let feedback_success_cell_uses_issue_links_for_remaining_categories () =
  scenario
    [ Act "for category in [ FeedbackCategory::BadResult, \
      FeedbackCategory::SafetyCheck, FeedbackCategory::Other, ] { let \
      rendered = render_cell( &feedback_success_cell( category, \
      /*include_logs*/ false, \"thread-4\", /*cloud_feedback_id*/ None, Feed \
      ... }" ]

(* ---- src/bottom_pane/file_search_popup.rs ---- *)

(* src/bottom_pane/file_search_popup.rs:196 *)
let file_match () =
  scenario
    [ Act "FileMatch { score: index as u32, path: \
      PathBuf::from(format!(\"src/file_{index:02}.rs\")), match_type: \
      MatchType::File, root: PathBuf::from(\"/tmp/repo\"), indices: None, }" ]

(* src/bottom_pane/file_search_popup.rs:207 *)
let long_paths_keep_distinguishing_filenames_and_original_selection () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Act "for components in [ vec![\"src\", \"shared\", \
      \"long_directory\"], vec![\"long_directory_name_that_fills_row\"], \
      vec![\"長いディレクトリ名\", \"e\\u{301}tudes\"], ] { let parent: PathBuf = \
      components.iter().collect(); let paths: Vec<PathBuf> = \
      [\"parser_alpha. ... }";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/bottom_pane/file_search_popup.rs:284 *)
let set_matches_keeps_only_the_first_page_of_results () =
  scenario
    [ Setup "let mut popup = FileSearchPopup::new();";
      Act "popup.set_query(\"file\");";
      Act "popup.set_matches(\"file\", (0..(MAX_POPUP_ROWS + \
      2)).map(file_match).collect());";
      Check "assert_eq!( popup.matches, \
      (0..MAX_POPUP_ROWS).map(file_match).collect::<Vec<_>>() );";
      Check "assert_eq!(popup.calculate_required_height(), MAX_POPUP_ROWS as \
      u16 + 2);" ]

(* ---- src/bottom_pane/footer.rs ---- *)

(* src/bottom_pane/footer.rs:982 *)
let voice_live_microphone_indicator_is_red () =
  scenario
    [ Setup "let line = footer_hint_items_line(&[(\"voice\".into(), \"● \
      listen\".into())]);";
      Check "assert_eq!(line.spans[1].style.fg, \
      Some(ratatui::style::Color::Red));" ]

(* src/bottom_pane/footer.rs:988 *)
let voice_footer_rendering_preserves_text_and_styles () =
  scenario
    [ Setup "let items = [ (\"voice\".into(), \"● listen\".into()), \
      (\"ctrl+m\".into(), \"mute\".into()), ];";
      Setup "let mut terminal = Terminal::new(TestBackend::new(/*width*/ 40, \
      /*height*/ 1)).expect(\"create terminal\");";
      Act "terminal .draw(|frame| render_footer_hint_items(frame.area(), \
      frame.buffer_mut(), &items)) .expect(\"render voice footer\");";
      Setup "let backend = terminal.backend();";
      Setup "let mut previous_style = None;";
      Setup "let style_runs = (0..40) .filter_map(|x| { let cell = \
      backend.buffer().cell((x, 0))?; let style = cell.style(); if \
      previous_style == Some(style) { None } else { previous_style = \
      Some(style); Some((x, style)) } }) .collect::<Vec<_>>();";
      Snapshot "insta::assert_debug_snapshot!( \
      \"voice_footer_rendered_styles\", (backend.to_string(), style_runs) \
      );" ]

(* src/bottom_pane/footer.rs:1018 *)
let snapshot_footer () =
  scenario
    [ Act "snapshot_footer_with_mode_indicator( name, /*width*/ 80, &props, \
      /*collaboration_mode_indicator*/ None, );" ]

(* src/bottom_pane/footer.rs:1024 *)
let snapshot_footer_with_context () =
  scenario
    [ Act "snapshot_footer_with_mode_indicator_and_context( name, /*width*/ \
      80, &props, /*collaboration_mode_indicator*/ None, \
      context_window_line(percent, used_tokens), );" ]

(* src/bottom_pane/footer.rs:1039 *)
let draw_footer_frame () =
  scenario
    [ Act "terminal .draw(|f| { let area = Rect::new(0, 0, f.area().width, \
      height); let show_cycle_hint = !props.is_task_running; let \
      show_shortcuts_hint = match props.mode { FooterMode::ComposerEmpty => \
      true, FooterMode::ComposerHasDraft => false, ... }" ]

(* src/bottom_pane/footer.rs:1217 *)
let snapshot_footer_with_mode_indicator () =
  scenario
    [ Act "snapshot_footer_with_mode_indicator_and_context( name, width, \
      props, collaboration_mode_indicator, context_window_line(/*percent*/ \
      None, /*used_tokens*/ None), );" ]

(* src/bottom_pane/footer.rs:1232 *)
let snapshot_footer_with_mode_indicator_and_context () =
  scenario
    [ Setup "let height = footer_height(props, width).max(/*other*/ 1);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(width, \
      height)).unwrap();";
      Act "draw_footer_frame( &mut terminal, height, props, \
      collaboration_mode_indicator, /*ide_context_active*/ false, \
      context_line, );";
      Snapshot "assert_snapshot!(name, terminal.backend());" ]

(* src/bottom_pane/footer.rs:1252 *)
let render_footer_with_mode_indicator_and_context () =
  scenario
    [ Setup "let height = footer_height(props, width).max(/*other*/ 1);";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(width, \
      height)).expect(\"terminal\");";
      Act "draw_footer_frame( &mut terminal, height, props, \
      collaboration_mode_indicator, /*ide_context_active*/ false, \
      context_line, );";
      Act "terminal.backend().vt100().screen().contents()" ]

(* src/bottom_pane/footer.rs:1271 *)
let snapshot_footer_with_indicators () =
  scenario
    [ Setup "let height = footer_height(props, width).max(/*other*/ 1);";
      Setup "let mut terminal = Terminal::new(TestBackend::new(width, \
      height)).unwrap();";
      Act "draw_footer_frame( &mut terminal, height, props, \
      collaboration_mode_indicator, ide_context_active, \
      context_window_line(/*percent*/ None, /*used_tokens*/ None), );";
      Snapshot "assert_snapshot!(name, terminal.backend());" ]

(* src/bottom_pane/footer.rs:1292 *)
let footer_snapshots () =
  scenario
    [ Act "snapshot_footer( \"footer_shortcuts_default\", FooterProps { \
      mode: FooterMode::ComposerEmpty, supports_modifier_key_reporting: \
      false, esc_backtrack_hint: false, is_task_running: false, \
      queue_submissions: false, collaboration_modes_enabled: ... }";
      Act "snapshot_footer( \"footer_shortcuts_shift_and_esc\", FooterProps \
      { mode: FooterMode::ShortcutOverlay(Default::default()), \
      supports_modifier_key_reporting: false, esc_backtrack_hint: true, \
      is_task_running: false, queue_submissions: false, c ... }";
      Act "snapshot_footer( \
      \"footer_shortcuts_collaboration_modes_enabled\", FooterProps { mode: \
      FooterMode::ShortcutOverlay(Default::default()), \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submis ... }";
      Act "snapshot_footer( \"footer_shortcuts_running\", FooterProps { \
      mode: FooterMode::ShortcutOverlay(Default::default()), \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: true, queue_submissions: false, collabo ... }";
      Act "snapshot_footer( \"footer_ctrl_c_quit_idle\", FooterProps { mode: \
      FooterMode::QuitShortcutReminder, supports_modifier_key_reporting: \
      false, esc_backtrack_hint: false, is_task_running: false, \
      queue_submissions: false, collaboration_modes_en ... }";
      Act "snapshot_footer( \"footer_esc_hint_idle\", FooterProps { mode: \
      FooterMode::EscHint, supports_modifier_key_reporting: false, \
      esc_backtrack_hint: false, is_task_running: false, queue_submissions: \
      false, collaboration_modes_enabled: false, qu ... }";
      Act "snapshot_footer( \"footer_esc_hint_primed\", FooterProps { mode: \
      FooterMode::EscHint, supports_modifier_key_reporting: false, \
      esc_backtrack_hint: true, is_task_running: false, queue_submissions: \
      false, collaboration_modes_enabled: false, q ... }";
      Act "snapshot_footer_with_context( \
      \"footer_shortcuts_context_running\", FooterProps { mode: \
      FooterMode::ComposerEmpty, supports_modifier_key_reporting: false, \
      esc_backtrack_hint: false, is_task_running: true, queue_submissions: \
      false, collabor ... }";
      Act "snapshot_footer_with_context( \"footer_context_tokens_used\", \
      FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, collaboration ... }";
      Act "snapshot_footer( \
      \"footer_composer_has_draft_queue_hint_enabled\", FooterProps { mode: \
      FooterMode::ComposerHasDraft, supports_modifier_key_reporting: false, \
      esc_backtrack_hint: false, is_task_running: true, queue_submissions: \
      false, collab ... }";
      Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: true, quit_shortcut_key: key_hin ... }";
      Act "snapshot_footer_with_mode_indicator( \
      \"footer_mode_indicator_wide\", /*width*/ 120, &props, \
      Some(CollaborationModeIndicator::Plan), );";
      Act "snapshot_footer_with_mode_indicator( \
      \"footer_mode_indicator_narrow_overlap_hides\", /*width*/ 40, &props, \
      Some(CollaborationModeIndicator::Plan), );";
      Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: true, queue_submissions: false, \
      collaboration_modes_enabled: true, quit_shortcut_key: key_hint ... }";
      Act "snapshot_footer_with_mode_indicator( \
      \"footer_mode_indicator_running_hides_hint\", /*width*/ 120, &props, \
      Some(CollaborationModeIndicator::Plan), );";
      Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: false, quit_shortcut_key: key_hi ... }";
      Act "snapshot_footer(\"footer_status_line_overrides_shortcuts\", \
      props);";
      Setup "let props = FooterProps { mode: FooterMode::ComposerHasDraft, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: true, queue_submissions: false, \
      collaboration_modes_enabled: false, quit_shortcut_key: key_ ... }";
      Act "snapshot_footer(\"footer_status_line_yields_to_queue_hint\", \
      props);";
      Setup "let props = FooterProps { mode: FooterMode::ComposerHasDraft, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: false, quit_shortcut_key: key ... }";
      Act "snapshot_footer(\"footer_status_line_overrides_draft_idle\", \
      props);";
      Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: true, quit_shortcut_key: key_hin ... }";
      Act "snapshot_footer_with_mode_indicator_and_context( \
      \"footer_status_line_enabled_mode_right\", /*width*/ 120, &props, \
      Some(CollaborationModeIndicator::Plan), context_window_line(Some(50), \
      /*used_tokens*/ None), );";
      Act "snapshot_footer_with_indicators( \
      \"footer_status_line_enabled_mode_and_ide_context_right\", /*width*/ \
      120, &props, Some(CollaborationModeIndicator::Plan), \
      /*ide_context_active*/ true, );";
      Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: true, quit_shortcut_key: key_hin ... }";
      Act "snapshot_footer_with_mode_indicator_and_context( \
      \"footer_status_line_disabled_context_right\", /*width*/ 120, &props, \
      Some(CollaborationModeIndicator::Plan), context_window_line(Some(50), \
      /*used_tokens*/ None), );";
      Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: false, quit_shortcut_key: key_hi ... }";
      Act "snapshot_footer_with_mode_indicator_and_context( \
      \"footer_status_line_enabled_no_mode_right\", /*width*/ 120, &props, \
      /*collaboration_mode_indicator*/ None, context_window_line(Some(50), \
      /*used_tokens*/ None), );";
      Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: true, quit_shortcut_key: key_hin ... }";
      Act "snapshot_footer_with_mode_indicator_and_context( \
      \"footer_status_line_truncated_with_gap\", /*width*/ 40, &props, \
      Some(CollaborationModeIndicator::Plan), context_window_line(Some(50), \
      /*used_tokens*/ None), );";
      Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: false, quit_shortcut_key: key_hi ... }";
      Act "snapshot_footer(\"footer_active_agent_label\", props);";
      Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: false, quit_shortcut_key: key_hi ... }";
      Act "snapshot_footer(\"footer_status_line_with_active_agent_label\", \
      props);" ]

(* src/bottom_pane/footer.rs:1704 *)
let footer_status_line_truncates_to_keep_mode_indicator () =
  scenario
    [ Setup "let props = FooterProps { mode: FooterMode::ComposerEmpty, \
      supports_modifier_key_reporting: false, esc_backtrack_hint: false, \
      is_task_running: false, queue_submissions: false, \
      collaboration_modes_enabled: true, quit_shortcut_key: key_hin ... }";
      Setup "let screen = render_footer_with_mode_indicator_and_context( \
      /*width*/ 80, &props, Some(CollaborationModeIndicator::Plan), \
      context_window_line(Some(50), /*used_tokens*/ None), );";
      Setup "let collapsed = \
      screen.split_whitespace().collect::<Vec<_>>().join(\" \");";
      Check "assert!( collapsed.contains(\"Plan mode\"), \"mode indicator \
      should remain visible\" );";
      Check "assert!( !collapsed.contains(\"⇧tab to cycle\"), \"compact mode \
      indicator should be used when space is tight\" );";
      Check "assert!( screen.contains('…'), \"status line should be \
      truncated with ellipsis to keep mode indicator\" );" ]

let all_scenarios =
  [ experimental_features_keep_following_choice_at_wrap_boundary ();
    experimental_features_display_metadata ();
    server_feature ();
    experimental_features_discovery_preserves_server_order_and_accepts_new_keys ();
    experimental_features_empty_error_and_cancel_remain_usable ();
    buffer_text ();
    snapshot_view ();
    render_buffer ();
    make_view ();
    feedback_category_titles ();
    feedback_view_bug ();
    feedback_view_safety_check ();
    feedback_disclosure_matches_audience_at_normal_and_narrow_widths ();
    feedback_disclosure_scrolls_without_hiding_input_in_short_panes ();
    feedback_disclosure_keeps_editor_visible_in_four_rows ();
    feedback_paste_burst_preserves_multiline_note_until_submit ();
    feedback_bracketed_paste_does_not_reach_chat_composer ();
    remote_save_shortcut_keeps_the_note_for_explicit_upload ();
    submit_feedback_omits_empty_note ();
    save_shortcut_keeps_note_and_consent_with_or_without_uploads ();
    feedback_note_cancel_does_not_submit ();
    render_renderable ();
    feedback_view_render_buffer ();
    feedback_upload_consent_lists_doctor_report ();
    feedback_upload_consent_lists_windows_sandbox_log_when_included ();
    should_show_feedback_connectivity_details_only_for_non_good_result_with_diagnostics ();
    issue_url_available_for_bug_bad_result_safety_check_and_other ();
    feedback_success_cell_matches_external_bug_copy ();
    feedback_success_cell_matches_employee_bug_copy ();
    feedback_success_cell_matches_good_result_copy ();
    feedback_success_cell_uses_issue_links_for_remaining_categories ();
    file_match ();
    long_paths_keep_distinguishing_filenames_and_original_selection ();
    set_matches_keeps_only_the_first_page_of_results ();
    voice_live_microphone_indicator_is_red ();
    voice_footer_rendering_preserves_text_and_styles ();
    snapshot_footer ();
    snapshot_footer_with_context ();
    draw_footer_frame ();
    snapshot_footer_with_mode_indicator ();
    snapshot_footer_with_mode_indicator_and_context ();
    render_footer_with_mode_indicator_and_context ();
    snapshot_footer_with_indicators ();
    footer_snapshots ();
    footer_status_line_truncates_to_keep_mode_indicator () ]

(* ---- executable semantic pins ---- *)
(* Feedback issue-url availability (feedback_view.rs) and the
   file-search popup first-page cap (MAX_POPUP_ROWS). *)
let feedback_footer_pin =
  let module F = Codex_feedback_archive in
  F.issue_url_for_category F.Bug "thread-1" F.Openai_employee
  = Some "http://go/codex-feedback-internal"
  && F.issue_url_for_category F.Bad_result "thread-2" F.Openai_employee
     <> None
  && F.issue_url_for_category F.Other "thread-3" F.Openai_employee <> None
  && F.issue_url_for_category F.Safety_check "thread-4" F.Openai_employee
     <> None
  && F.issue_url_for_category F.Good_result "t" F.Openai_employee = None
  && F.issue_url_for_category F.Bug "t" F.External
     = Some
         "https://github.com/openai/codex/issues/new?template=3-cli.yml&steps=Uploaded%20thread:%20t"
  && Codex_composer.max_popup_rows = 8
