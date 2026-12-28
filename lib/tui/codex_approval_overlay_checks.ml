(* Approval overlay checks: body transcription.
   Upstream: src/bottom_pane/approval_overlay.rs, src/bottom_pane/approval_overlay/clipping_tests.rs
   at 52baeae (46 declarations), as ordered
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

(* ---- src/bottom_pane/approval_overlay.rs ---- *)

(* src/bottom_pane/approval_overlay.rs:1193 *)
let absolute_path () =
  scenario
    [ Act "AbsolutePathBuf::from_absolute_path(path).expect(\"absolute path\")" ]

(* src/bottom_pane/approval_overlay.rs:1197 *)
let render_overlay_lines () =
  scenario
    [ Setup "let height = view.desired_height(width);";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, width, height));";
      Act "view.render(Rect::new(0, 0, width, height), &mut buf);";
      Act "(0..buf.area.height) .map(|row| { (0..buf.area.width) .map(|col| \
      buf[(col, row)].symbol().to_string()) .collect::<String>() \
      .trim_end() .to_string() }) .collect::<Vec<_>>() .join(\"\\n\")" ]

(* src/bottom_pane/approval_overlay.rs:1213 *)
let render_history_cell_lines () =
  scenario
    [ Act "cell.display_lines(width) .iter() .map(|line| { line.spans .iter() \
      .map(|span| span.content.as_ref()) .collect::<String>() }) \
      .collect()" ]

(* src/bottom_pane/approval_overlay.rs:1228 *)
let normalize_snapshot_paths () =
  scenario
    [ Act "[ (absolute_path(\"/tmp/readme.txt\"), \"/tmp/readme.txt\"), \
      (absolute_path(\"/tmp/out.txt\"), \"/tmp/out.txt\"), ] \
      .into_iter() .fold(rendered, |rendered, (path, normalized)| { \
      rendered.replace(&path.display().to_string(), normalized) })" ]

(* src/bottom_pane/approval_overlay.rs:1254 *)
let make_overlay_with_keymap () =
  scenario
    [ Act "ApprovalOverlay::new( request, app_event_tx, features, \
      approval_keymap, list_keymap, )" ]

(* src/bottom_pane/approval_overlay.rs:1270 *)
let make_exec_request () =
  scenario
    [ Act "ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id: ThreadId::new(), thread_label: \
      None, id: \"test\".to_string(), environment_id: None, command: \
      vec![\"echo\".to_string(), \"hi\".to_string()], reason: \
      Some(\"reason ..." ]

(* src/bottom_pane/approval_overlay.rs:1288 *)
let make_permissions_request () =
  scenario
    [ Act "ApprovalRequest::Permissions(PermissionsApprovalRequest { \
      thread_id: ThreadId::new(), thread_label: None, request_id: \
      RequestId::String(\"test\".to_string()), environment_id: None, \
      reason: Some(\"need workspace access\".to_string()), permiss ..." ]

(* src/bottom_pane/approval_overlay.rs:1307 *)
let make_elicitation_request () =
  scenario
    [ Act "ApprovalRequest::McpElicitation(McpElicitationApprovalRequest { \
      has_required_fields: false, environment_id: None, thread_id: \
      ThreadId::new(), thread_label: None, server_name: \
      \"test-server\".to_string(), request_id: RequestId::String(\"requ \
      ..." ]

(* src/bottom_pane/approval_overlay.rs:1320 *)
let approval_shortcuts_display_chords_in_configured_order () =
  scenario
    [ Setup "let chord = crate::key_hint::ShortcutHint::Chord { prefix: \
      key_hint::ctrl(KeyCode::Char('x')), completion: \
      key_hint::plain(KeyCode::Char('y')), };";
      Setup "let single = \
      crate::key_hint::ShortcutHint::Single(key_hint::plain(KeyCode::Char('y')));";
      Setup "let binding = |spec: &str| KeybindingSpec(spec.to_string());";
      Check "for (specs, expected_shortcut) in [ \
      (KeybindingsSpec::One(binding(\"ctrl-x y\")), chord), ( \
      KeybindingsSpec::Many(vec![binding(\"y\"), binding(\"ctrl-x \
      y\")]), single, ), ( KeybindingsSpec::Many(vec![binding(\"ctrl-x \
      y\"), binding(\"y\")]), chord, ..." ]

(* src/bottom_pane/approval_overlay.rs:1372 *)
let ctrl_c_aborts_and_clears_queue () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut view = make_overlay(make_exec_request(), tx, \
      Features::with_defaults());";
      Act "view.enqueue_request(make_exec_request());";
      Check "assert_eq!(CancellationEvent::Handled, view.on_ctrl_c());";
      Check "assert!(view.queue.is_empty());";
      Check "assert!(view.is_complete());" ]

(* src/bottom_pane/approval_overlay.rs:1383 *)
let configured_list_cancel_aborts_exec_approval () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = \
      (*crate::keymap::RuntimeKeymap::defaults()).clone();";
      Act "keymap.list.cancel = vec![key_hint::plain(KeyCode::Char('q'))];";
      Setup "let mut view = make_overlay_with_keymap( make_exec_request(), tx, \
      Features::with_defaults(), keymap.approval, keymap.list, );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('q'), \
      KeyModifiers::NONE));";
      Check "assert!(view.is_complete());";
      Setup "let mut decision = None;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ExecApproval { decision: d, .. \
      }, .. } = ev { decision = Some(d); break; } } assert_eq!(decision, \
      Some(CommandExecutionApprovalDecision::Cancel));" ]

(* src/bottom_pane/approval_overlay.rs:1414 *)
let configured_list_cancel_cancels_mcp_elicitation () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = \
      (*crate::keymap::RuntimeKeymap::defaults()).clone();";
      Act "keymap.list.cancel = vec![key_hint::plain(KeyCode::Char('q'))];";
      Setup "let mut view = make_overlay_with_keymap( \
      make_elicitation_request(), tx, Features::with_defaults(), \
      keymap.approval, keymap.list, );";
      Check "assert_snapshot!( \"unsupported_optional_form\", \
      render_overlay_lines(&view, 80) );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('q'), \
      KeyModifiers::NONE));";
      Check "assert!(view.is_complete());";
      Setup "let mut decision = None;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ResolveElicitation { decision: \
      d, .. }, .. } = ev { decision = Some(d); break; } } \
      assert_eq!(decision, Some(McpServerElicitationAction::Cancel));" ]

(* src/bottom_pane/approval_overlay.rs:1449 *)
let shortcut_triggers_selection () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut view = make_overlay(make_exec_request(), tx, \
      Features::with_defaults());";
      Check "assert!(!view.is_complete());";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::NONE));";
      Setup "let mut saw_op = false;";
      Check "while let Ok(ev) = rx.try_recv() { if matches!(ev, \
      AppEvent::SubmitThreadOp { .. }) { saw_op = true; break; } } \
      assert!(saw_op, \"expected approval decision to emit an op\");" ]

(* src/bottom_pane/approval_overlay.rs:1467 *)
let deny_shortcut_submits_denied_exec_decision () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut view = make_overlay( \
      ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id: ThreadId::new(), thread_label: \
      None, id: \"test\".to_string(), environment_id: None, command: \
      vec![\"echo\".to_string(), \"hi\".to_st ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('d'), \
      KeyModifiers::NONE));";
      Setup "let mut saw_denied = false;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ExecApproval { decision, .. }, \
      .. } = ev { assert_eq!(decision, \
      CommandExecutionApprovalDecision::Decline); saw_denied = true; \
      break; } } assert!(saw_denied, \"e ..." ]

(* src/bottom_pane/approval_overlay.rs:1508 *)
let approval_headers_preserve_wrapped_url_destinations () =
  scenario
    [ Setup "let url = \
      \"https://github.com/openai/codex/pull/12345?diff=split\";";
      Check "for mut request in [ make_exec_request(), \
      make_permissions_request(), make_elicitation_request(), \
      ApprovalRequest::ApplyPatch(ApplyPatchApprovalRequest { thread_id: \
      ThreadId::new(), thread_label: None, id: \"patch\".into(), reason: \
      None, c ..." ]

(* src/bottom_pane/approval_overlay.rs:1562 *)
let network_deny_shortcut_submits_policy_deny_decision () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let amendment = NetworkPolicyAmendment { host: \
      \"example.com\".to_string(), action: \
      NetworkPolicyRuleAction::Deny, };";
      Setup "let mut view = make_overlay( \
      ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id: ThreadId::new(), thread_label: \
      None, id: \"test\".to_string(), environment_id: None, command: \
      vec![\"curl\".to_string(), \"https://e ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('d'), \
      KeyModifiers::NONE));";
      Setup "let mut saw_deny = false;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ExecApproval { decision, .. }, \
      .. } = ev { assert_eq!( decision, \
      CommandExecutionApprovalDecision::ApplyNetworkPolicyAmendment { \
      network_policy_amendment: amend ..." ]

(* src/bottom_pane/approval_overlay.rs:1620 *)
let resolved_request_dismisses_overlay_without_emitting_abort () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let request = make_exec_request();";
      Setup "let thread_id = request.thread_id();";
      Setup "let mut view = make_overlay(request, tx, \
      Features::with_defaults());";
      Check "assert!( \
      !view.dismiss_app_server_request(&ResolvedAppServerRequest::ExecApproval \
      { thread_id: ThreadId::new().to_string(), id: \
      \"test\".to_string(), }) );";
      Check "assert!(!view.is_complete());";
      Check "assert!( \
      view.dismiss_app_server_request(&ResolvedAppServerRequest::ExecApproval \
      { thread_id: thread_id.to_string(), id: \"test\".to_string(), }) \
      );";
      Check "assert!( view.is_complete(), \"resolved request should close the \
      overlay\" );";
      Check "assert!( rx.try_recv().is_err(), \"dismissing a stale request \
      should not emit an approval op\" );" ]

(* src/bottom_pane/approval_overlay.rs:1651 *)
let o_opens_source_thread_for_cross_thread_approval () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let thread_id = ThreadId::new();";
      Setup "let mut view = make_overlay( \
      ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id, thread_label: Some(\"Robie \
      [explorer]\".to_string()), id: \"test\".to_string(), \
      environment_id: None, command: vec![\"echo\".to_strin ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('o'), \
      KeyModifiers::NONE));";
      Setup "let event = rx.try_recv().expect(\"expected select-agent-thread \
      event\");";
      Check "assert_eq!( matches!(event, AppEvent::SelectAgentThread(id) if id \
      == thread_id), true );" ]

(* src/bottom_pane/approval_overlay.rs:1685 *)
let configured_open_thread_shortcut_opens_source_thread () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let thread_id = ThreadId::new();";
      Setup "let mut keymap = \
      (*crate::keymap::RuntimeKeymap::defaults()).clone();";
      Act "keymap.approval.open_thread = \
      vec![key_hint::plain(KeyCode::Char('x'))];";
      Setup "let mut view = make_overlay_with_keymap( \
      ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id, thread_label: Some(\"Robie \
      [explorer]\".to_string()), id: \"test\".to_string(), \
      environment_id: None, command: vec![\"ec ...";
      Act "view.handle_key_event(KeyEvent::new( KeyCode::Char('o'), \
      KeyModifiers::NONE, ));";
      Check "assert!(rx.try_recv().is_err());";
      Act "view.handle_key_event(KeyEvent::new( KeyCode::Char('x'), \
      KeyModifiers::NONE, ));";
      Setup "let event = rx.try_recv().expect(\"expected select-agent-thread \
      event\");";
      Check "assert!(matches!(event, AppEvent::SelectAgentThread(id) if id == \
      thread_id));" ]

(* src/bottom_pane/approval_overlay.rs:1728 *)
let cross_thread_footer_hint_mentions_o_shortcut () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let view = make_overlay( \
      ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id: ThreadId::new(), thread_label: \
      Some(\"Robie [explorer]\".to_string()), id: \"test\".to_string(), \
      environment_id: None, command: vec![\"e ...";
      Check "assert_snapshot!( \"approval_overlay_cross_thread_prompt\", \
      render_overlay_lines(&view, 80) );" ]

(* src/bottom_pane/approval_overlay.rs:1758 *)
let exec_prefix_option_emits_execpolicy_amendment () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut view = make_overlay( \
      ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id: ThreadId::new(), thread_label: \
      None, id: \"test\".to_string(), environment_id: None, command: \
      vec![\"echo\".to_string()], reason: N ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('p'), \
      KeyModifiers::NONE));";
      Setup "let mut saw_op = false;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ExecApproval { decision, .. }, \
      .. } = ev { assert_eq!( decision, \
      CommandExecutionApprovalDecision::AcceptWithExecpolicyAmendment { \
      execpolicy_amendment: ExecPol ..." ]

(* src/bottom_pane/approval_overlay.rs:1812 *)
let network_deny_forever_shortcut_is_not_bound () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut view = make_overlay( \
      ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id: ThreadId::new(), thread_label: \
      None, id: \"test\".to_string(), environment_id: None, command: \
      vec![\"curl\".to_string(), \"https://e ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('d'), \
      KeyModifiers::NONE));";
      Check "assert!( rx.try_recv().is_err(), \"unexpected approval event \
      emitted for hidden network deny shortcut\" );" ]

(* src/bottom_pane/approval_overlay.rs:1853 *)
let header_includes_command_snippet () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let command = vec![\"echo\".into(), \"hello\".into(), \
      \"world\".into()];";
      Setup "let exec_request = ApprovalRequest::Exec(ExecApprovalRequest { \
      kind: Default::default(), thread_id: ThreadId::new(), \
      thread_label: None, id: \"test\".into(), environment_id: None, \
      command, reason: None, available_decisions: vec![ CommandEx ...";
      Setup "let view = make_overlay(exec_request, tx, \
      Features::with_defaults());";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, 80, \
      view.desired_height( 80)));";
      Act "view.render( Rect::new(0, 0, 80, view.desired_height( 80)), &mut \
      buf, );";
      Setup "let rendered: Vec<String> = (0..buf.area.height) .map(|row| { \
      (0..buf.area.width) .map(|col| buf[(col, \
      row)].symbol().to_string()) .collect() }) .collect();";
      Check "assert!( rendered .iter() .any(|line| line.contains(\"echo hello \
      world\")), \"expected header to include command snippet, got \
      {rendered:?}\" );" ]

(* src/bottom_pane/approval_overlay.rs:1896 *)
let network_exec_options_use_expected_labels_and_hide_execpolicy_amendment () =
  scenario
    [ Setup "let network_context = NetworkApprovalContext { host: \
      \"example.com\".to_string(), protocol: \
      NetworkApprovalProtocol::Https, };";
      Setup "let keymap = crate::keymap::RuntimeKeymap::defaults();";
      Setup "let options = exec_options( &[ \
      CommandExecutionApprovalDecision::Accept, \
      CommandExecutionApprovalDecision::AcceptForSession, \
      CommandExecutionApprovalDecision::ApplyNetworkPolicyAmendment { \
      network_policy_amendment: NetworkPolicyAmendment ...";
      Setup "let labels: Vec<String> = options.into_iter().map(|option| \
      option.label).collect();";
      Check "assert_eq!( labels, vec![ \"Yes, just this once\".to_string(), \
      \"Yes, and allow this host for this conversation\".to_string(), \
      \"Yes, and allow this host in the future\".to_string(), \"No, and \
      tell Codex what to do differently\".to_string(), ] );" ]

(* src/bottom_pane/approval_overlay.rs:1932 *)
let generic_exec_options_can_offer_allow_for_session () =
  scenario
    [ Setup "let keymap = crate::keymap::RuntimeKeymap::defaults();";
      Setup "let options = exec_options( &[ \
      CommandExecutionApprovalDecision::Accept, \
      CommandExecutionApprovalDecision::AcceptForSession, \
      CommandExecutionApprovalDecision::Cancel, ], None, None, \
      &keymap.approval, );";
      Setup "let labels: Vec<String> = options.into_iter().map(|option| \
      option.label).collect();";
      Check "assert_eq!( labels, vec![ \"Yes, proceed\".to_string(), \"Yes, \
      and don't ask again for this command in this \
      session\".to_string(), \"No, and tell Codex what to do \
      differently\".to_string(), ] );" ]

(* src/bottom_pane/approval_overlay.rs:1957 *)
let additional_permissions_exec_options_hide_execpolicy_amendment () =
  scenario
    [ Setup "let keymap = crate::keymap::RuntimeKeymap::defaults();";
      Setup "let additional_permissions = AdditionalPermissionProfile { \
      network: None, file_system: Some( \
      FileSystemPermissions::from_read_write_roots( \
      Some(vec![absolute_path(\"/tmp/readme.txt\")]), \
      Some(vec![absolute_path(\"/tmp/out.txt\")]), ) .into() ...";
      Setup "let options = exec_options( &[ \
      CommandExecutionApprovalDecision::Accept, \
      CommandExecutionApprovalDecision::Cancel, ], None, \
      Some(&additional_permissions), &keymap.approval, );";
      Setup "let labels: Vec<String> = options.into_iter().map(|option| \
      option.label).collect();";
      Check "assert_eq!( labels, vec![ \"Yes, proceed\".to_string(), \"No, and \
      tell Codex what to do differently\".to_string(), ] );" ]

(* src/bottom_pane/approval_overlay.rs:1990 *)
let permissions_options_use_expected_labels () =
  scenario
    [ Setup "let keymap = crate::keymap::RuntimeKeymap::defaults();";
      Setup "let labels: Vec<String> = permissions_options(&keymap.approval) \
      .into_iter() .map(|option| option.label) .collect();";
      Check "assert_eq!( labels, vec![ \"Yes, grant these permissions for this \
      turn\".to_string(), \"Yes, grant for this turn with strict auto \
      review\".to_string(), \"Yes, grant these permissions for this \
      session\".to_string(), \"No, continue without permis ..." ]

(* src/bottom_pane/approval_overlay.rs:2008 *)
let additional_permissions_rule_shows_non_path_file_system_entries () =
  scenario
    [ Setup "let additional_permissions = AdditionalPermissionProfile { \
      network: None, file_system: Some(AdditionalFileSystemPermissions { \
      read: None, write: None, entries: Some(vec![ \
      FileSystemSandboxEntry { path: FileSystemPath::Special { value: Fi \
      ...";
      Check "assert_eq!( \
      format_additional_permissions_rule(&additional_permissions), \
      Some(\"write `:root`; deny read glob `**/*.env`\".to_string()) );" ]

(* src/bottom_pane/approval_overlay.rs:2039 *)
let additional_permissions_rule_uses_workspace_roots_label () =
  scenario
    [ Setup "let additional_permissions = AdditionalPermissionProfile { \
      network: None, file_system: Some(AdditionalFileSystemPermissions { \
      read: None, write: None, entries: Some(vec![FileSystemSandboxEntry \
      { path: FileSystemPath::Special { value: Fil ...";
      Check "assert_eq!( \
      format_additional_permissions_rule(&additional_permissions), \
      Some(\"read `:workspace_roots/.git`\".to_string()) );" ]

(* src/bottom_pane/approval_overlay.rs:2066 *)
let permissions_session_shortcut_submits_session_scope () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut view = make_overlay(make_permissions_request(), tx, \
      Features::with_defaults());";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('a'), \
      KeyModifiers::NONE));";
      Setup "let Ok(AppEvent::SubmitThreadOp { op: \
      Op::RequestPermissionsResponse { id, response }, .. }) = \
      rx.try_recv() else { panic!(\"expected a permission response\"); \
      };";
      Check "assert_eq!(id, RequestId::String(\"test\".into()));";
      Check "assert_eq!(response.scope, PermissionGrantScope::Session);";
      Check "assert!(rx.try_recv().is_err(), \"history waits for a live \
      reply\");" ]

(* src/bottom_pane/approval_overlay.rs:2086 *)
let permissions_deny_shortcut_uses_deny_keymap () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut keymap = \
      (*crate::keymap::RuntimeKeymap::defaults()).clone();";
      Act "keymap.approval.deny = vec![key_hint::plain(KeyCode::Char('x'))];";
      Act "keymap.approval.decline = Vec::new();";
      Setup "let mut view = make_overlay_with_keymap( \
      make_permissions_request(), tx, Features::with_defaults(), \
      keymap.approval, keymap.list, );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('x'), \
      KeyModifiers::NONE));";
      Setup "let mut saw_op = false;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::RequestPermissionsResponse { \
      response, .. }, .. } = ev { \
      assert!(response.permissions.is_empty()); \
      assert_eq!(response.scope, PermissionGrantScope::Turn); asser ..." ]

(* src/bottom_pane/approval_overlay.rs:2123 *)
let permissions_strict_auto_review_shortcut_submits_turn_scope_with_strict_review () =
  scenario
    [ Setup "let (tx, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut view = make_overlay(make_permissions_request(), tx, \
      Features::with_defaults());";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('r'), \
      KeyModifiers::NONE));";
      Setup "let mut saw_op = false;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::RequestPermissionsResponse { \
      response, .. }, .. } = ev { assert_eq!(response.scope, \
      PermissionGrantScope::Turn); assert!(response.strict_auto_review); \
      saw_op =  ..." ]

(* src/bottom_pane/approval_overlay.rs:2150 *)
let additional_permissions_prompt_shows_permission_rule_line () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let exec_request = ApprovalRequest::Exec(ExecApprovalRequest { \
      kind: Default::default(), thread_id: ThreadId::new(), \
      thread_label: None, id: \"test\".into(), environment_id: None, \
      command: vec![\"cat\".into(), \"/tmp/readme.txt\".into()], reas \
      ...";
      Setup "let view = make_overlay(exec_request, tx, \
      Features::with_defaults());";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, 100, \
      view.desired_height( 100)));";
      Act "view.render( Rect::new(0, 0, 100, view.desired_height( 100)), &mut \
      buf, );";
      Setup "let rendered: Vec<String> = (0..buf.area.height) .map(|row| { \
      (0..buf.area.width) .map(|col| buf[(col, \
      row)].symbol().to_string()) .collect() }) .collect();";
      Check "assert!( rendered .iter() .any(|line| line.contains(\"Permission \
      rule:\")), \"expected permission-rule line, got {rendered:?}\" );";
      Check "assert!( rendered.iter().any(|line| line.contains(\"network;\")), \
      \"expected network permission text, got {rendered:?}\" );" ]

(* src/bottom_pane/approval_overlay.rs:2208 *)
let additional_permissions_prompt_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let exec_request = ApprovalRequest::Exec(ExecApprovalRequest { \
      kind: Default::default(), thread_id: ThreadId::new(), \
      thread_label: None, id: \"test\".into(), environment_id: None, \
      command: vec![\"cat\".into(), \"/tmp/readme.txt\".into()], reas \
      ...";
      Setup "let view = make_overlay(exec_request, tx, \
      Features::with_defaults());";
      Check "assert_snapshot!( \
      \"approval_overlay_additional_permissions_prompt\", \
      normalize_snapshot_paths(render_overlay_lines(&view, 120)) );" ]

(* src/bottom_pane/approval_overlay.rs:2246 *)
let permissions_prompt_snapshot () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let view = make_overlay(make_permissions_request(), tx, \
      Features::with_defaults());";
      Check "assert_snapshot!( \"approval_overlay_permissions_prompt\", \
      normalize_snapshot_paths(render_overlay_lines(&view, 120)) );" ]

(* src/bottom_pane/approval_overlay.rs:2257 *)
let apply_patch_prompt_with_thread_label_omits_command_line () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let mut changes = HashMap::new();";
      Act "changes.insert( PathBuf::from(\"bug1.txt\"), FileChange::Add { \
      content: \"one\\ntwo\\nthree\\n\".to_string(), }, );";
      Act "changes.insert( PathBuf::from(\"old.txt\"), FileChange::Update { \
      unified_diff: String::new(), move_path: \
      Some(PathBuf::from(\"new.txt\")), }, );";
      Act "#[cfg(windows)] let (foreign_path, foreign_move_path) = \
      (\"/remote/old.txt\", \"/remote/new.txt\");";
      Act "#[cfg(not(windows))] let (foreign_path, foreign_move_path) = \
      (r\"C:\\workspace\\old.txt\", r\"C:\\workspace\\new.txt\");";
      Act "changes.insert( PathBuf::from(foreign_path), FileChange::Update { \
      unified_diff: String::new(), move_path: \
      Some(PathBuf::from(foreign_move_path)), }, );";
      Setup "let remote = codex_app_server_protocol::FileUpdateChange { path: \
      \"old.txt\".into(), path_uri: \
      Some(\"env://build/work/old.txt\".to_owned().try_into().unwrap()), \
      kind: codex_app_server_protocol::PatchChangeKind::Update { \
      move_path: Some(\"new ...";
      Setup "let mut changes = \
      codex_app_server_protocol::convert_patch_changes( &changes, None, \
      );";
      Act "changes.push(codex_app_server_protocol::FileUpdateChange { kind: \
      codex_app_server_protocol::PatchChangeKind::Update { move_path: \
      Some(\"/C:/a.md\".into()), move_path_uri: None, }, \
      ..remote.clone() });";
      Act "changes.push(codex_app_server_protocol::FileUpdateChange { \
      path_uri: Some( \"env://local/%5Cserver/share/a.md\" .to_owned() \
      .try_into() .unwrap(), ), path: r\"/\\server/share/a.md\".into(), \
      kind: codex_app_server_protocol::PatchChangeKind::Ad ...";
      Act "changes.push(remote);";
      Setup "let local = changes .iter_mut() .find(|change| change.path == \
      \"bug1.txt\") .unwrap();";
      Setup "let file = test_path_buf(\"/tmp/bug1.txt\").abs();";
      Act "local.path_uri = Some(EnvironmentPathUri::new(\"local\".into(), \
      PathUri::from_abs_path(&file)).unwrap());";
      Setup "let cwd = test_path_buf(\"/tmp\").abs();";
      Setup "let transcript = crate::diff_render::create_diff_summary( \
      &changes, cwd.as_path(), 120, );";
      Check "assert!(transcript.iter().any(|line| { line.to_string() \
      .contains(\"env://build/work/old.txt → [build] /C:/a.md\") }));";
      Setup "let pager: Box<dyn Renderable> = \
      DiffSummary::new(changes.clone(), Some(cwd.to_path_buf())).into();";
      Setup "let labels = render_overlay_lines(pager.as_ref(), 120);";
      Check "assert!(labels.lines().any(|line| line.starts_with(\"bug1.txt \
      \")));";
      Check "assert!(labels.contains(\"env://build/work/old.txt → \
      env://build/work/new.txt\"));";
      Setup "let request = \
      ApprovalRequest::ApplyPatch(ApplyPatchApprovalRequest { thread_id: \
      ThreadId::new(), thread_label: Some(\"Banach \
      [worker]\".to_string()), id: \"test\".to_string(), reason: None, \
      cwd: Some(cwd.to_path_buf()), changes, });";
      Setup "let keymap = crate::keymap::RuntimeKeymap::defaults();";
      Setup "let view = ApprovalOverlay::new( request, tx, \
      Features::with_defaults(), keymap.approval.clone(), \
      keymap.list.clone(), );";
      Setup "let rendered = render_overlay_lines(&view, 120);";
      Check "assert!(rendered.contains(\"Thread: Banach [worker]\"));";
      Check "assert!(rendered.contains(\"Description: Apply proposed file \
      edits\"));";
      Check "for destination in [ \
      test_path_buf(\"/tmp/bug1.txt\").display().to_string(), \"old.txt \
      → new.txt\".to_string(), format!(\"{foreign_path} → \
      {foreign_move_path}\"), \"env://build/work/old.txt → \
      env://build/work/new.txt\".to_string(), \"env://build/ ...";
      Check "assert!(!rendered.contains(\"$ apply_patch\"));" ]

(* src/bottom_pane/approval_overlay.rs:2376 *)
let apply_patch_prompt_without_changes_shows_unavailable_destination () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let request = \
      ApprovalRequest::ApplyPatch(ApplyPatchApprovalRequest { thread_id: \
      ThreadId::new(), thread_label: None, id: \"test\".to_string(), \
      reason: None, cwd: None, changes: Vec::new(), });";
      Setup "let view = make_overlay(request, tx, Features::with_defaults());";
      Check "assert_snapshot!( \
      \"approval_overlay_patch_destination_unavailable\", \
      normalize_snapshot_paths(render_overlay_lines(&view, 120)) );" ]

(* src/bottom_pane/approval_overlay.rs:2395 *)
let network_exec_prompt_title_includes_host () =
  scenario
    [ Setup "let (tx, _rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx);";
      Setup "let exec_request = ApprovalRequest::Exec(ExecApprovalRequest { \
      kind: Default::default(), thread_id: ThreadId::new(), \
      thread_label: None, id: \"test\".into(), environment_id: None, \
      command: vec![\"curl\".into(), \"https://example.com\".into()], \
      ...";
      Setup "let view = make_overlay(exec_request, tx, \
      Features::with_defaults());";
      Setup "let mut buf = Buffer::empty(Rect::new(0, 0, 100, \
      view.desired_height( 100)));";
      Act "view.render( Rect::new(0, 0, 100, view.desired_height( 100)), &mut \
      buf, );";
      Check "assert_snapshot!(\"network_exec_prompt\", format!(\"{buf:?}\"));";
      Setup "let rendered: Vec<String> = (0..buf.area.height) .map(|row| { \
      (0..buf.area.width) .map(|col| buf[(col, \
      row)].symbol().to_string()) .collect() }) .collect();";
      Check "assert!( rendered.iter().any(|line| { line.contains(\"Do you want \
      to approve network access to \\\"example.com\\\"?\") }), \
      \"expected network title to include host, got {rendered:?}\" );";
      Check "assert!( !rendered.iter().any(|line| line.contains(\"$ curl\")), \
      \"network prompt should not show command line, got {rendered:?}\" \
      );";
      Check "assert!( !rendered.iter().any(|line| line.contains(\"don't ask \
      again\")), \"network prompt should not show execpolicy option, got \
      {rendered:?}\" );" ]

(* src/bottom_pane/approval_overlay.rs:2457 *)
let ctrl_shift_a_opens_fullscreen () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = make_overlay(make_exec_request(), tx, \
      Features::with_defaults());";
      Act "view.handle_key_event(KeyEvent::new( KeyCode::Char('a'), \
      KeyModifiers::CONTROL | KeyModifiers::SHIFT, ));";
      Setup "let mut saw_fullscreen = false;";
      Check "while let Ok(ev) = rx.try_recv() { if matches!(ev, \
      AppEvent::FullScreenApprovalRequest(_)) { saw_fullscreen = true; \
      break; } } assert!(saw_fullscreen, \"expected ctrl+shift+a to open \
      fullscreen\");" ]

(* src/bottom_pane/approval_overlay.rs:2478 *)
let exec_history_cell_wraps_with_two_space_indent () =
  scenario
    [ Setup "let command = vec![ \"/bin/zsh\".into(), \"-lc\".into(), \"git \
      add tui/src/render/mod.rs tui/src/render/renderable.rs\".into(), \
      ];";
      Setup "let cell = history_cell::new_approval_decision_cell( \
      history_cell::ApprovalDecisionSubject::Command(command), \
      ReviewDecision::Approved, \
      history_cell::ApprovalDecisionActor::User, );";
      Setup "let lines = cell.display_lines( 28);";
      Setup "let rendered: Vec<String> = lines .iter() .map(|line| { \
      line.spans .iter() .map(|span| span.content.as_ref()) \
      .collect::<String>() }) .collect();";
      Setup "let expected = vec![ \"✔ You approved codex to run\".to_string(), \
      \" git add tui/src/render/\".to_string(), \" mod.rs \
      tui/src/render/\".to_string(), \" renderable.rs this \
      time\".to_string(), ];";
      Check "assert_eq!(rendered, expected);" ]

(* src/bottom_pane/approval_overlay.rs:2509 *)
let exec_history_cell_does_not_render_blank_action_for_empty_command () =
  scenario
    [ Setup "let approved = history_cell::new_approval_decision_cell( \
      history_cell::ApprovalDecisionSubject::Command(Vec::new()), \
      ReviewDecision::Approved, \
      history_cell::ApprovalDecisionActor::User, );";
      Check "assert_eq!( render_history_cell_lines(approved.as_ref(), 80), \
      vec![\"✔ You approved this request this time\".to_string()] );";
      Setup "let approved_for_session = \
      history_cell::new_approval_decision_cell( \
      history_cell::ApprovalDecisionSubject::Command(Vec::new()), \
      ReviewDecision::ApprovedForSession, \
      history_cell::ApprovalDecisionActor::User, );";
      Check "assert_eq!( \
      render_history_cell_lines(approved_for_session.as_ref(), 80), \
      vec![\"✔ You approved this request every time this \
      session\".to_string()] );" ]

(* src/bottom_pane/approval_overlay.rs:2532 *)
let network_access_command_history_uses_target_without_structured_context () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = make_overlay( \
      ApprovalRequest::Exec(ExecApprovalRequest { kind: \
      Default::default(), thread_id: ThreadId::new(), thread_label: \
      None, id: \"test\".into(), environment_id: None, command: vec![ \
      \"network-access\".to_string(), \"htt ...";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::NONE));";
      Setup "let mut decision = None;";
      Act "while let Ok(event) = rx.try_recv() { if let \
      AppEvent::InsertHistoryCell(cell) = event { decision = Some(cell); \
      break; } } let decision = decision.expect(\"expected decision cell \
      in history\");";
      Check "assert_eq!( render_history_cell_lines(decision.as_ref(), 80), \
      vec![ \"✔ You approved codex network access to \
      https://example.com:8443 this time\" .to_string(), ] );" ]

(* src/bottom_pane/approval_overlay.rs:2578 *)
let esc_cancels_mcp_elicitation () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut request = make_elicitation_request();";
      Act "if let ApprovalRequest::McpElicitation(form) = &mut request { \
      form.has_required_fields = true; } let mut view = \
      make_overlay(request, tx, Features::with_defaults());";
      Check "assert_snapshot!( \"unsupported_required_form\", \
      render_overlay_lines(&view, 80) );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('y'), \
      KeyModifiers::NONE));";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Setup "let mut decision = None;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ResolveElicitation { decision: \
      d, .. }, .. } = ev { decision = Some(d); break; } } \
      assert_eq!(decision, Some(McpServerElicitationAction::Cancel));" ]

(* src/bottom_pane/approval_overlay.rs:2609 *)
let esc_still_cancels_elicitation_with_custom_overlap () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = \
      (*crate::keymap::RuntimeKeymap::defaults()).clone();";
      Act "keymap.approval.decline = vec![ key_hint::plain(KeyCode::Esc), \
      key_hint::plain(KeyCode::Char('n')), ];";
      Act "keymap.approval.cancel = vec![key_hint::plain(KeyCode::Char('x'))];";
      Setup "let mut view = make_overlay_with_keymap( \
      make_elicitation_request(), tx, Features::with_defaults(), \
      keymap.approval, keymap.list, );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Esc, \
      KeyModifiers::NONE));";
      Setup "let mut esc_decision = None;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ResolveElicitation { decision, \
      .. }, .. } = ev { esc_decision = Some(decision); break; } } \
      assert_eq!(esc_decision, \
      Some(McpServerElicitationAction::Cancel));";
      Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut keymap = \
      (*crate::keymap::RuntimeKeymap::defaults()).clone();";
      Act "keymap.approval.decline = vec![ key_hint::plain(KeyCode::Esc), \
      key_hint::plain(KeyCode::Char('n')), ];";
      Act "keymap.approval.cancel = vec![key_hint::plain(KeyCode::Char('x'))];";
      Setup "let mut view = make_overlay_with_keymap( \
      make_elicitation_request(), tx, Features::with_defaults(), \
      keymap.approval, keymap.list, );";
      Setup "let ambiguous = toml::from_str(\"[approval]\\napprove = \
      'т'\").unwrap();";
      Check "assert!(crate::keymap::RuntimeKeymap::from_config(&ambiguous).is_err());";
      Check "assert!(render_overlay_lines(&view, 80).contains(\"Decline and \
      continue (n)\"));";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('т'), \
      KeyModifiers::NONE));";
      Check "assert!(!view.is_complete());";
      Check "assert!( !std::iter::from_fn(|| rx.try_recv().ok()).any(|event| \
      matches!( event, AppEvent::SubmitThreadOp { op: \
      Op::ResolveElicitation { .. }, .. } )) );";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('n'), \
      KeyModifiers::NONE));";
      Setup "let mut n_decision = None;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ResolveElicitation { decision, \
      .. }, .. } = ev { n_decision = Some(decision); break; } } \
      assert_eq!(n_decision, Some(McpServerElicitationAction::Decline));" ]

(* src/bottom_pane/approval_overlay.rs:2688 *)
let enter_sets_last_selected_index_without_dismissing () =
  scenario
    [ Setup "let (tx_raw, mut rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let mut view = make_overlay(make_exec_request(), tx, \
      Features::with_defaults());";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Enter, \
      KeyModifiers::NONE));";
      Check "assert!( view.is_complete(), \"exec approval should complete \
      without queued requests\" );";
      Setup "let mut decision = None;";
      Check "while let Ok(ev) = rx.try_recv() { if let \
      AppEvent::SubmitThreadOp { op: Op::ExecApproval { decision: d, .. \
      }, .. } = ev { decision = Some(d); break; } } assert_eq!(decision, \
      Some(CommandExecutionApprovalDecision::Accept));" ]

(* ---- src/bottom_pane/approval_overlay/clipping_tests.rs ---- *)

(* src/bottom_pane/approval_overlay/clipping_tests.rs:8 *)
let clipped_exec_approval_opens_the_complete_command () =
  scenario
    [ Setup "let command = format!( \"{}printf destructive_suffix\", \"printf \
      benign\\n\".repeat( 20) );";
      Setup "let reason = format!( \"{}reason_suffix\", \"A reason requiring \
      review.\\n\".repeat( 20) );";
      Setup "let mut snapshots = Vec::new();";
      Check "for binding in [Some(key_hint::ctrl(KeyCode::Char('g'))), None] { \
      let (tx, mut rx) = tokio::sync::mpsc::unbounded_channel(); let mut \
      keymap = (*RuntimeKeymap::defaults()).clone(); \
      keymap.approval.open_fullscreen = binding.into_iter().col ..." ]

let all_scenarios =
  [ absolute_path ();
    render_overlay_lines ();
    render_history_cell_lines ();
    normalize_snapshot_paths ();
    make_overlay_with_keymap ();
    make_exec_request ();
    make_permissions_request ();
    make_elicitation_request ();
    approval_shortcuts_display_chords_in_configured_order ();
    ctrl_c_aborts_and_clears_queue ();
    configured_list_cancel_aborts_exec_approval ();
    configured_list_cancel_cancels_mcp_elicitation ();
    shortcut_triggers_selection ();
    deny_shortcut_submits_denied_exec_decision ();
    approval_headers_preserve_wrapped_url_destinations ();
    network_deny_shortcut_submits_policy_deny_decision ();
    resolved_request_dismisses_overlay_without_emitting_abort ();
    o_opens_source_thread_for_cross_thread_approval ();
    configured_open_thread_shortcut_opens_source_thread ();
    cross_thread_footer_hint_mentions_o_shortcut ();
    exec_prefix_option_emits_execpolicy_amendment ();
    network_deny_forever_shortcut_is_not_bound ();
    header_includes_command_snippet ();
    network_exec_options_use_expected_labels_and_hide_execpolicy_amendment ();
    generic_exec_options_can_offer_allow_for_session ();
    additional_permissions_exec_options_hide_execpolicy_amendment ();
    permissions_options_use_expected_labels ();
    additional_permissions_rule_shows_non_path_file_system_entries ();
    additional_permissions_rule_uses_workspace_roots_label ();
    permissions_session_shortcut_submits_session_scope ();
    permissions_deny_shortcut_uses_deny_keymap ();
    permissions_strict_auto_review_shortcut_submits_turn_scope_with_strict_review ();
    additional_permissions_prompt_shows_permission_rule_line ();
    additional_permissions_prompt_snapshot ();
    permissions_prompt_snapshot ();
    apply_patch_prompt_with_thread_label_omits_command_line ();
    apply_patch_prompt_without_changes_shows_unavailable_destination ();
    network_exec_prompt_title_includes_host ();
    ctrl_shift_a_opens_fullscreen ();
    exec_history_cell_wraps_with_two_space_indent ();
    exec_history_cell_does_not_render_blank_action_for_empty_command ();
    network_access_command_history_uses_target_without_structured_context ();
    esc_cancels_mcp_elicitation ();
    esc_still_cancels_elicitation_with_custom_overlap ();
    enter_sets_last_selected_index_without_dismissing ();
    clipped_exec_approval_opens_the_complete_command () ]

(* ---- executable semantic pins ---- *)
(* Approval decision mapping (approval_overlay.rs):
   command decisions map to review decisions. *)
let approval_overlay_pin =
  let module A = Codex_approval_overlay_surface in
  A.command_decision_to_review_decision A.Command_accept
  = A.Review_approved
  && A.command_decision_to_review_decision
       A.Command_accept_for_session
     = A.Review_approved_for_session
  && A.command_decision_to_review_decision A.Command_decline
     = A.Review_denied
  && A.command_decision_to_review_decision A.Command_cancel
     = A.Review_abort
