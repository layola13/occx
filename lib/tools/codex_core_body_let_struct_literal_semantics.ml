(* Completeness deepening round 45 (2026-12-25, tools
   line): body-level remaining struct-literal let
   bindings [let <name> = <Path> { .. };] (534
   occurrences over 17 of the 18 owning crates; see
   codex_body_let_struct_literal_semantics for the
   census definition, the 64,250 primary-lens total
   and the shared semantic core).  This module bodies
   the remaining core share: 190 occurrences (test-file 123; core/tools 157, core/unified_exec 33)
   semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([ident] /
   [mut-ident]), head_kind ([plain] / [qualified] /
   [self] / [turbofish]), context (what immediately
   precedes the binding), terminator ([semicolon] /
   [try-semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed
   (comments dropped where collapsing would let them
   swallow code), in source order.  ococ overlap:
   OCaml record construction [{ field = value; .. }]
   has no struct-update spread and no variant
   struct-literal form; registered only, no
   replacement. *)

open Codex_body_let_struct_literal_semantics

let bodied_occurrences = 190

let all_occurrences : let_struct_literal list = [

  { source = "core/src/tools/approvals.rs"; line = 754; end_line = 757;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let reasons = ApprovalRequestReasons { approval: ctx.approval_re\
      ason.clone(), retry: ctx.retry_reason.clone(), };" };
  { source = "core/src/tools/approvals.rs"; line = 758; end_line = 764;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let options = GuardianReviewOptions { require_guardian: ctx.stri\
      ct_auto_review, plugin_attribution_override: None, approval_requ\
      est_source: GuardianApprovalRequestSource::MainTurn, external_ca\
      ncel: ctx.cancellation_token.clone(), require_synchronous_review\
      : context.encrypted_mcp_call.is_some(), };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 12; end_line = 21;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let resolution = ApprovalResolution { decision: ReviewDecision::\
      NetworkPolicyAmendment { network_policy_amendment: NetworkPolicy\
      Amendment { host: \"denied.example.com\".to_string(), action: Ne\
      tworkPolicyRuleAction::Deny, }, }, source: ApprovalResolutionSou\
      rce::User, cancellation_reason: None, };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 31; end_line = 35;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let resolution = ApprovalResolution { decision: ReviewDecision::\
      ApprovedMcpPolicyAmendment, source: ApprovalResolutionSource::Us\
      er, cancellation_reason: None, };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 45; end_line = 49;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let resolution = ApprovalResolution { decision: ReviewDecision::\
      Abort, source: ApprovalResolutionSource::User, cancellation_reas\
      on: None, };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 73; end_line = 77;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let resolution = ApprovalResolution { decision: ReviewDecision::\
      TimedOut, source: ApprovalResolutionSource::Guardian, cancellati\
      on_reason: None, };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 132; end_line = 142;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = ApprovalContext { exec_requirement: None, review_c\
      ontext, cancellation_token: None, call_id: \"non-utf8-cwd\".to_s\
      tring(), tool_name: ToolName::plain(\"exec_command\"), strict_au\
      to_review: false, approval_reason: None, retry_reason: None, net\
      work_approval_context: None, };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 143; end_line = 158;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let action = ApprovalAction::ExecCommand { id: context.call_id.c\
      lone(), environment_id: codex_exec_server::LOCAL_ENVIRONMENT_ID.\
      to_string(), command: vec![\"npm\".to_string(), \"install\".to_s\
      tring()], hook_command: \"npm install\".to_string(), cwd: cwd.cl\
      one(), sandbox_permissions: if reviewer == ApprovalsReviewer::Us\
      er { SandboxPermissions::RequireEscalated } else { SandboxPermis\
      sions::UseDefault }, additional_permissions: None, justification\
      : None, tty: false, proposed_execpolicy_amendment: None, };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 196; end_line = 217;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let action = ApprovalAction::McpToolCall { id: \"mcp-override\".\
      to_string(), environment_id: test_environment_id(&turn).to_owned\
      (), server: \"example\".to_string(), server_key: McpServerKey::u\
      nscoped(\"example\"), tool_name: \"dangerous\".to_string(), argu\
      ments: None, connector_id: None, connector_name: None, connector\
      _description: None, connected_account_email: None, tool_title: N\
      one, tool_description: None, annotations: None, hook_tool_name: \
      HookToolName::new(\"mcp__example__dangerous\"), approval_policy:\
       AskForApproval::OnRequest, reviewer: ApprovalsReviewer::User, a\
      pproval_mode: AppToolApproval::Prompt, allow_session_remember: f\
      alse, allow_persistent_approval: false, prompt_permissions: None\
      , };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 221; end_line = 231;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = ApprovalContext { exec_requirement: None, review_c\
      ontext, cancellation_token: None, call_id: \"mcp-override\".to_s\
      tring(), tool_name: ToolName::plain(\"dangerous\"), strict_auto_\
      review: false, approval_reason: None, retry_reason: None, networ\
      k_approval_context: None, };" };
  { source = "core/src/tools/approvals_tests.rs"; line = 272; end_line = 294;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let action = ApprovalAction::NetworkAccess { id: \"network-1\".i\
      nto(), turn_id: \"turn-1\".into(), environment_id: environment_i\
      d.into(), target: \"https://example.com:443\".into(), host: \"ex\
      ample.com\".into(), protocol: NetworkApprovalProtocol::Https, po\
      rt: 443, trigger: uri.map(|_| GuardianNetworkAccessTrigger { cal\
      l_id: \"exec-1\".into(), tool_name: \"exec_command\".into(), com\
      mand: vec![\"curl\".into(), \"https://example.com\".into()], cwd\
      : expected_cwd.clone(), sandbox_permissions: SandboxPermissions:\
      :UseDefault, additional_permissions: None, justification: None, \
      tty: None, }), hook_command: \"curl https://example.com\".into()\
      , hook_run_id: \"hook-1\".into(), command: vec![\"network-access\
      \".into(), \"https://example.com:443\".into()], cwd: local_cwd.c\
      lone(), };" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 149; end_line = 152;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = CodeModeCellDelegate { broker: Arc::clone(&broker\
      ), step_context: Arc::clone(&step), };" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 213; end_line = 216;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let delegate = CodeModeCellDelegate { broker: Arc::clone(&broker\
      ), step_context: StepContext::for_test(Arc::clone(&turn)), };" };
  { source = "core/src/tools/code_mode/execute_handler.rs"; line = 126; end_line = 129;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let exec = ExecContext { session, turn: Arc::clone(&step_context\
      .turn), };" };
  { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 46; end_line = 49;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let config = IndirectDescriptionPrefixes { namespaces: Some([(\"\
      sample\".into(), \"Prefix\".into())].into()), ..IndirectDescript\
      ionPrefixes::default() };" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 412; end_line = 418;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name, call_id, payload, encrypted_fun\
      ction_args: None, native_call: None, };" };
  { source = "core/src/tools/code_mode/wait_handler.rs"; line = 122; end_line = 122;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec = ExecContext { session, turn };" };
  { source = "core/src/tools/context.rs"; line = 596; end_line = 606;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let result = UnifiedExecCodeModeResult { chunk_id: (!self.chunk_\
      id.is_empty()).then(|| self.chunk_id.clone()), wall_time_seconds\
      : self.wall_time.as_secs_f64(), exit_code: self.exit_code, sessi\
      on_id: self.process_id, original_token_count: self.original_toke\
      n_count, output: match self.max_output_tokens { Some(max_tokens)\
       => self.truncated_output(max_tokens), None => self.raw_output.t\
      ext.clone(), }, };" };
  { source = "core/src/tools/context_tests.rs"; line = 13; end_line = 15;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = ToolPayload::Custom { input: \"patch\".to_string()\
      , };" };
  { source = "core/src/tools/context_tests.rs"; line = 34; end_line = 36;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = ToolPayload::Function { arguments: \"{}\".to_strin\
      g(), };" };
  { source = "core/src/tools/context_tests.rs"; line = 53; end_line = 66;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let output = CallToolResult { content: vec![serde_json::json!({ \
      \"type\": \"text\", \"text\": \"ignored\", })], structured_conte\
      nt: Some(serde_json::json!({ \"threadId\": \"thread_123\", \"con\
      tent\": \"done\", })), is_error: Some(false), meta: Some(serde_j\
      son::json!({ \"source\": \"mcp\", })), };" };
  { source = "core/src/tools/context_tests.rs"; line = 91; end_line = 108;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let output = McpToolOutput { result: CallToolResult { content: v\
      ec![serde_json::json!({ \"type\": \"text\", \"text\": \"done\", \
      })], structured_content: None, is_error: Some(false), meta: None\
      , }, tool_input: json!({}), output_mode: Default::default(), res\
      ult_metadata_capture_allowed: false, result_capture: Default::de\
      fault(), wall_time: std::time::Duration::from_millis(1250), orig\
      inal_image_detail_supported: false, truncation_policy: Truncatio\
      nPolicy::Bytes(1024), };" };
  { source = "core/src/tools/context_tests.rs"; line = 164; end_line = 183;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let output = McpToolOutput { result: CallToolResult { content: v\
      ec![serde_json::json!({ \"type\": \"text\", \"text\": \"Addition\
      al details\", })], structured_content: Some(serde_json::json!({ \
      \"items\": \"large structured value \".repeat(1_000), })), is_er\
      ror: Some(false), meta: None, }, tool_input: json!({}), output_m\
      ode, result_metadata_capture_allowed: false, result_capture: Def\
      ault::default(), wall_time: std::time::Duration::from_millis(125\
      0), original_image_detail_supported: false, truncation_policy: T\
      runcationPolicy::Bytes(128), };" };
  { source = "core/src/tools/context_tests.rs"; line = 213; end_line = 221;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = CallToolResult { content: vec![ json!({\"type\": \"\
      text\", \"text\": r#\"{ \"changed\": true }\"#}), json!({\"type\
      \": \"text\", \"text\": \"Additional details\"}), ], structured_\
      content: Some(json!({\"changed\": true})), is_error: Some(false)\
      , meta: Some(json!({\"id\": \"private-result\"})), };" };
  { source = "core/src/tools/context_tests.rs"; line = 222; end_line = 231;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = McpToolOutput { result: result.clone(), tool_input:\
       json!({}), output_mode: mcp_output_mode(&features), result_meta\
      data_capture_allowed: false, result_capture: Default::default(),\
       wall_time: std::time::Duration::ZERO, original_image_detail_sup\
      ported: false, truncation_policy: TruncationPolicy::Bytes(4096),\
       };" };
  { source = "core/src/tools/context_tests.rs"; line = 245; end_line = 259;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = McpToolOutput { result: CallToolResult { content: v\
      ec![link.clone()], structured_content: Some(json!({\"size\": 42}\
      )), is_error: Some(false), meta: None, }, output_mode: Default::\
      default(), tool_input: json!({}), result_metadata_capture_allowe\
      d: false, result_capture: None, wall_time: std::time::Duration::\
      ZERO, original_image_detail_supported: false, truncation_policy:\
       TruncationPolicy::Bytes(1024), };" };
  { source = "core/src/tools/context_tests.rs"; line = 279; end_line = 297;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = McpToolOutput { result: CallToolResult { content: v\
      ec![serde_json::json!({ \"type\": \"image\", \"mimeType\": \"ima\
      ge/png\", \"data\": \"AAA\", })], structured_content: None, is_e\
      rror: Some(false), meta: None, }, tool_input: json!({}), output_\
      mode: Default::default(), result_metadata_capture_allowed: false\
      , result_capture: Default::default(), wall_time: std::time::Dura\
      tion::from_millis(500), original_image_detail_supported: false, \
      truncation_policy: TruncationPolicy::Bytes(1024), };" };
  { source = "core/src/tools/context_tests.rs"; line = 340; end_line = 361;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = McpToolOutput { result: CallToolResult { content: v\
      ec![serde_json::json!({ \"type\": \"text\", \"text\": \"ignored\
      \", })], structured_content: Some(serde_json::json!({ \"content\
      \": large_content, })), is_error: Some(false), meta: Some(serde_\
      json::json!({ \"hive_dispatch_id\": \"private-dispatch-id\", }))\
      , }, tool_input: json!({}), output_mode: Default::default(), res\
      ult_metadata_capture_allowed: false, result_capture: Default::de\
      fault(), wall_time: std::time::Duration::from_millis(1250), orig\
      inal_image_detail_supported: false, truncation_policy, };" };
  { source = "core/src/tools/context_tests.rs"; line = 363; end_line = 365;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let payload = ToolPayload::Function { arguments: \"{}\".to_strin\
      g(), };" };
  { source = "core/src/tools/context_tests.rs"; line = 389; end_line = 391;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = ToolPayload::Custom { input: \"patch\".to_string()\
      , };" };
  { source = "core/src/tools/context_tests.rs"; line = 440; end_line = 445;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = ToolPayload::ToolSearch { arguments: SearchToolCal\
      lParams { query: \"calendar\".to_string(), limit: None, }, };" };
  { source = "core/src/tools/context_tests.rs"; line = 446; end_line = 460;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = ToolSearchOutput { tools: vec![LoadableToolSpec::\
      Function(codex_tools::ResponsesApiTool { name: \"create_event\".\
      to_string(), description: String::new(), strict: false, defer_lo\
      ading: Some(true), parameters: codex_tools::JsonSchema::object( \
        Default::default(),   None,   None, ), output_schema: None, })\
      ], } .to_response_item(\"search-1\", &payload);" };
  { source = "core/src/tools/context_tests.rs"; line = 509; end_line = 511;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = ToolPayload::Function { arguments: \"{}\".to_strin\
      g(), };" };
  { source = "core/src/tools/context_tests.rs"; line = 512; end_line = 524;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ExecCommandToolOutput { event_call_id: \"call-42\".\
      to_string(), chunk_id: \"abc123\".to_string(), wall_time: std::t\
      ime::Duration::from_millis(1250), raw_output: \"token one token \
      two token three token four token five\".into(), truncation_polic\
      y: TruncationPolicy::Tokens(10_000), max_output_tokens: Some(4),\
       process_id: None, exit_code: Some(0), original_token_count: Som\
      e(10), hook_command: None, tool_cwd: None, };" };
  { source = "core/src/tools/context_tests.rs"; line = 557; end_line = 559;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = ToolPayload::Function { arguments: \"{}\".to_strin\
      g(), };" };
  { source = "core/src/tools/context_tests.rs"; line = 568; end_line = 581;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let response = ExecCommandToolOutput { event_call_id: \"call-42\
      \".to_string(), chunk_id: \"abc123\".to_string(), wall_time: std\
      ::time::Duration::from_millis(  1250), raw_output: raw_output.as\
      _str().into(), truncation_policy: policy, max_output_tokens: Non\
      e, process_id: None, exit_code: Some(0), original_token_count: S\
      ome(123), hook_command: None, tool_cwd: None, } .to_response_ite\
      m(\"call-42\", &payload);" };
  { source = "core/src/tools/context_tests.rs"; line = 602; end_line = 604;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = ToolPayload::Function { arguments: \"{}\".to_strin\
      g(), };" };
  { source = "core/src/tools/context_tests.rs"; line = 611; end_line = 626;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut output = ExecCommandToolOutput { event_call_id: \"call-o\
      mitted\".to_string(), chunk_id: \"abc123\".to_string(), wall_tim\
      e: std::time::Duration::from_millis(  1250), raw_output: Capture\
      dStream { text: raw_output.clone(), omitted_bytes: 123_456, }, t\
      runcation_policy: TruncationPolicy::Tokens(10_000), max_output_t\
      okens: Some(4), process_id: None, exit_code: Some(0), original_t\
      oken_count: Some(42_000), hook_command: None, tool_cwd: None, };" };
  { source = "core/src/tools/events.rs"; line = 166; end_line = 183;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let item = CommandExecutionItem { id: ctx.call_id.to_string(), m\
      odel_context: ctx.model_context.cloned(), sandbox_type: ctx.sand\
      box_type, executor_environment_id: None, plugin_id, script_path,\
       process_id: exec_input.process_id.map(str::to_owned), command: \
      exec_input.command.to_vec(), cwd: exec_input.cwd.clone(), parsed\
      _cmd: exec_input.parsed_cmd.to_vec(), source: exec_input.source,\
       interaction_input: exec_input.interaction_input.map(str::to_own\
      ed), status: CommandExecutionStatus::InProgress, aggregated_outp\
      ut: None, exit_code: None, duration: None, };" };
  { source = "core/src/tools/events.rs"; line = 390; end_line = 393;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let event = ToolEventStage::Success { output, applied_patch_delt\
      a, };" };
  { source = "core/src/tools/events.rs"; line = 514; end_line = 523;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let exec_result = ExecCommandResult { aggregated_output: output.\
      aggregated_output.text, exit_code: output.exit_code, duration: o\
      utput.duration, status: if output.exit_code == 0 { ExecCommandSt\
      atus::Completed } else { ExecCommandStatus::Failed }, };" };
  { source = "core/src/tools/events.rs"; line = 528; end_line = 533;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_result = ExecCommandResult { aggregated_output: text, e\
      xit_code: -1, duration: Duration::ZERO, status: ExecCommandStatu\
      s::Failed, };" };
  { source = "core/src/tools/events.rs"; line = 538; end_line = 543;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_result = ExecCommandResult { aggregated_output: text, e\
      xit_code: -1, duration: Duration::ZERO, status: ExecCommandStatu\
      s::Declined, };" };
  { source = "core/src/tools/events.rs"; line = 726; end_line = 729;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let output = ExecToolCallOutput { exit_code: 1, ..Default::defau\
      lt() };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 126; end_line = 141;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name: codex_tools::ToolName::plain(na\
      me), call_id: \"nested\".into(), payload: if name == \"apply_pat\
      ch\" { ToolPayload::Custom { input: \"private-patch\".to_string(\
      ), } } else { ToolPayload::Function { arguments: json!({\"cmd\":\
       \"private-command\", \"ignored\": \"private-extra\"}) .to_strin\
      g(), } }, encrypted_function_args: None, native_call: None, };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 315; end_line = 318;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: id.into(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 381; end_line = 384;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"nested\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 437; end_line = 440;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"nested\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 517; end_line = 520;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: \"recent\".to_s\
      tring(), runtime_tool_call_id: \"runtime\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 773; end_line = 781;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name: codex_tools::ToolName::plain(\"\
      test_tool\"), call_id: format!(\"call-{index}\").into(), payload\
      : ToolPayload::Function { arguments: r#\"{\"value\":7}\"#.to_str\
      ing(), }, encrypted_function_args: None, native_call: None, };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 834; end_line = 837;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"runtime-nested\".to_string()\
      , };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1515; end_line = 1518;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: origin.to_strin\
      g(), runtime_tool_call_id: id.to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1685; end_line = 1688;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"runtime\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1732; end_line = 1735;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"nested\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1789; end_line = 1792;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"nested\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1825; end_line = 1828;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"nested\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1930; end_line = 1933;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"runtime\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1978; end_line = 1981;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"nested\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2003; end_line = 2006;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"runtime\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2047; end_line = 2050;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let source = ToolCallSource::CodeMode { cell_id: cell.as_str().t\
      o_string(), runtime_tool_call_id: \"runtime\".to_string(), };" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 446; end_line = 454;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name: codex_tools::ToolName::plain(\"\
      test_tool\"), call_id: \"direct\".into(), payload: ToolPayload::\
      Function { arguments: json!({ \"argument\": \"kept\" }).to_strin\
      g(), }, encrypted_function_args: None, native_call: None, };" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 525; end_line = 533;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name: codex_tools::ToolName::plain(\"\
      test_tool\"), call_id: \"direct\".into(), payload: ToolPayload::\
      Function { arguments: invalid_json.clone(), }, encrypted_functio\
      n_args: None, native_call: None, };" };
  { source = "core/src/tools/network_approval.rs"; line = 536; end_line = 540;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let registration = NetworkApprovalRegistration { registration_id\
      : call.registration_id.clone(), calls: Arc::downgrade(&self.call\
      s), finish_outcome: SyncOnceLock::new(), };" };
  { source = "core/src/tools/network_approval.rs"; line = 821; end_line = 829;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let pending_key = PendingHostApprovalKey { host: key.clone(), tu\
      rn_id: owner_call .as_ref() .map_or_else(|| turn_context.sub_id.\
      clone(), |call| call.turn_id.clone()), execution_id: owner_call \
      .as_ref() .map(|owner_call| owner_call.registration_id.clone()),\
       };" };
  { source = "core/src/tools/network_approval.rs"; line = 879; end_line = 882;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let network_approval_context = NetworkApprovalContext { host: re\
      quest.host.clone(), protocol, };" };
  { source = "core/src/tools/network_approval.rs"; line = 916; end_line = 929;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let action = ApprovalAction::NetworkAccess { id: guardian_approv\
      al_id, turn_id: turn_context.sub_id.clone(), environment_id, tar\
      get, host: request.host.clone(), protocol, port: key.port, trigg\
      er: owner_call.as_ref().map(|call| call.trigger.clone()), hook_c\
      ommand: command, hook_run_id: hook_run_id_suffix, command: promp\
      t_command, cwd, };" };
  { source = "core/src/tools/network_approval.rs"; line = 930; end_line = 940;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let approval_context = ApprovalContext { exec_requirement: None,\
       review_context, cancellation_token: None, call_id: approval_cal\
      l_id, tool_name: telemetry_tool_name.clone(), strict_auto_review\
      , approval_reason: Some(prompt_reason), retry_reason: Some(polic\
      y_denial_message.clone()), network_approval_context: Some(networ\
      k_approval_context.clone()), };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 90; end_line = 102;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = NetworkPolicyRequest { protocol: NetworkProtocol::\
      Http, host: \"example.com\".to_string(), port: 80, environment_i\
      d: Some(\"local\".to_string()), execution_id: Some(\"execution-1\
      \".to_string()), client_addr: None, method: None, command: None,\
       exec_policy_hint: None, disconnect: None, cancellation: None, }\
      ;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 319; end_line = 324;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_host = HostApprovalKey { environment_id: \"local\".to_\
      string(), host: \"example.com\".to_string(), protocol: \"https\"\
      , port: 443, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 325; end_line = 328;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_host = HostApprovalKey { port: 8443, ..first_host.clo\
      ne() };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 343; end_line = 348;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let first_host = HostApprovalKey { environment_id: \"local\".to_\
      string(), host: \"example.com\".to_string(), protocol: \"https\"\
      , port: 443, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 349; end_line = 352;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let second_host = HostApprovalKey { environment_id: \"remote\".t\
      o_string(), ..first_host.clone() };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 367; end_line = 372;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let host = HostApprovalKey { environment_id: \"remote\".to_strin\
      g(), host: \"example.com\".to_string(), protocol: \"https\", por\
      t: 443, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 391; end_line = 396;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let local_key = HostApprovalKey { environment_id: \"local\".to_s\
      tring(), host: \"example.com\".to_string(), protocol: \"https\",\
       port: 443, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 397; end_line = 400;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let remote_key = HostApprovalKey { environment_id: \"remote\".to\
      _string(), ..local_key.clone() };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 495; end_line = 500;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let key = HostApprovalKey { environment_id: \"local\".to_string(\
      ), host: \"source.example.com\".to_string(), protocol: \"https\"\
      , port: 443, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 543; end_line = 548;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let host = HostApprovalKey { environment_id: \"local\".to_string\
      (), host: \"example.com\".to_string(), protocol: \"https\", port\
      : 443, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 589; end_line = 593;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deferred = DeferredNetworkApproval { registration: Arc::new(\
      _registration_execution_cancellation), cancellation_token: execu\
      tion_cancellation.clone(), _execution_proxy: None, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 810; end_line = 819;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected = GuardianNetworkAccessTrigger { call_id: \"call-1\
      \".to_string(), tool_name: tool_name.to_string(), command: vec![\
      \"curl\".to_string(), \"https://example.com\".to_string()], cwd:\
       PathUri::parse(\"file:///C:/repo\").expect(\"valid Windows path\
       URI\"), sandbox_permissions: SandboxPermissions::UseDefault, ad\
      ditional_permissions: None, justification: Some(\"fetch release \
      metadata\".to_string()), tty: None, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 834; end_line = 846;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = NetworkPolicyRequest { protocol: NetworkProtocol::\
      Http, host: \"example.com\".to_string(), port: 80, execution_id:\
       Some(\"registration-1\".to_string()), environment_id: Some(\"re\
      mote\".to_string()), client_addr: None, method: None, command: N\
      one, exec_policy_hint: None, disconnect: None, cancellation: Non\
      e, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1035; end_line = 1039;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deferred = DeferredNetworkApproval { registration: Arc::new(\
      _registration_cancellation_token), cancellation_token, _executio\
      n_proxy: None, };" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1115; end_line = 1119;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let deferred = DeferredNetworkApproval { registration: Arc::new(\
      registration), cancellation_token: cancellation_token.clone(), _\
      execution_proxy: None, };" };
  { source = "core/src/tools/orchestrator.rs"; line = 78; end_line = 84;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempt_tool_ctx = ToolCtx { session: tool_ctx.session.clone\
      (), step_context: Arc::clone(&tool_ctx.step_context), cancellati\
      on_token: tool_ctx.cancellation_token.clone(), call_id: tool_ctx\
      .call_id.clone(), tool_name: tool_ctx.tool_name.clone(), };" };
  { source = "core/src/tools/orchestrator.rs"; line = 85; end_line = 93;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempt_with_network_approval = SandboxAttempt { network_den\
      ial_cancellation_token: network_approval .as_ref() .map(ActiveNe\
      tworkApproval::cancellation_token), network_proxy: network_appro\
      val .as_ref() .map(ActiveNetworkApproval::execution_proxy), ..*a\
      ttempt };" };
  { source = "core/src/tools/orchestrator.rs"; line = 306; end_line = 309;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let platform_selection = SandboxSelection::Platform { preference\
      : sandbox_preference, windows_sandbox: windows_sandbox_type, };" };
  { source = "core/src/tools/orchestrator.rs"; line = 336; end_line = 352;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let initial_attempt = SandboxAttempt { sandbox_override, local_s\
      election, sandbox_requested, permissions: initial_permissions, e\
      xec_server_permissions: escalated_profile.as_ref().unwrap_or(per\
      mission_profile), enforce_managed_network: managed_network_activ\
      e, manager: &sandbox_manager, sandbox_cwd: &sandbox_policy_cwd, \
      workspace_roots, sandbox_exe: codex_sandbox_exe, use_legacy_land\
      lock: sandbox_config.use_legacy_landlock, windows_sandbox_type, \
      windows_sandbox_level: sandbox_config.windows_sandbox_level, net\
      work_denial_cancellation_token: None, network_proxy: None, };" };
  { source = "core/src/tools/orchestrator.rs"; line = 492; end_line = 496;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let approval_ctx = ApprovalContext { retry_reason: Some(retry_re\
      ason), network_approval_context, ..approval_context() };" };
  { source = "core/src/tools/parallel.rs"; line = 721; end_line = 725;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handler = ImmediateHandler { tool_name: name.clone(), suppor\
      ts_parallel: false, calls: AtomicUsize::default(), };" };
  { source = "core/src/tools/parallel.rs"; line = 752; end_line = 760;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name: codex_tools::ToolName::plain(\"\
      test_tool\"), call_id: \"call-1\".into(), payload: ToolPayload::\
      Function { arguments: \"{}\".to_string(), }, encrypted_function_\
      args: None, native_call: None, };" };
  { source = "core/src/tools/parallel.rs"; line = 807; end_line = 815;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name: codex_tools::ToolName::plain(\"\
      exec\"), call_id: \"call-1\".into(), payload: ToolPayload::Custo\
      m { input: \"text('ready')\".to_string(), }, encrypted_function_\
      args: None, native_call: None, };" };
  { source = "core/src/tools/parallel.rs"; line = 929; end_line = 937;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name, call_id: \"call-1\".into(), pay\
      load: ToolPayload::Function { arguments: \"{}\".to_string(), }, \
      encrypted_function_args: None, native_call: None, };" };
  { source = "core/src/tools/parallel.rs"; line = 1135; end_line = 1143;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name, call_id: \"call-1\".into(), pay\
      load: ToolPayload::Function { arguments: \"{}\".to_string(), }, \
      encrypted_function_args: None, native_call: None, };" };
  { source = "core/src/tools/parallel.rs"; line = 1145; end_line = 1149;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let queued_call = ToolCall { tool_name: queued_name, call_id: \"\
      call-2\".into(), ..call.clone() };" };
  { source = "core/src/tools/parallel.rs"; line = 1150; end_line = 1153;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let held_call = ToolCall { call_id: \"held-at-start\".into(), ..\
      call.clone() };" };
  { source = "core/src/tools/parallel.rs"; line = 1168; end_line = 1174;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_abort = ResponseInputItem::FunctionCallOutput { cal\
      l_id: queued_call.call_id.to_string(), output: FunctionCallOutpu\
      tPayload { body: FunctionCallOutputBody::Text(\"aborted before d\
      ispatch\".to_string()), success: None, }, };" };
  { source = "core/src/tools/parallel.rs"; line = 1183; end_line = 1186;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let usage = codex_protocol::protocol::TokenUsage { output_tokens\
      : 2, ..Default::default() };" };
  { source = "core/src/tools/parallel.rs"; line = 1216; end_line = 1222;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let expected_response = ResponseInputItem::FunctionCallOutput { \
      call_id: \"call-1\".to_string(), output: FunctionCallOutputPaylo\
      ad { body: FunctionCallOutputBody::Text(\"ok\".to_string()), suc\
      cess: Some(true), }, };" };
  { source = "core/src/tools/parallel_observation_tests.rs"; line = 22; end_line = 30;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name: codex_tools::ToolName::plain(\"\
      tool\"), call_id: \"call\".into(), payload: ToolPayload::Functio\
      n { arguments: \"{}\".into(), }, encrypted_function_args: None, \
      native_call: None, };" };
  { source = "core/src/tools/registry.rs"; line = 1047; end_line = 1054;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = AnyToolResult { call_id: invocation.call_id.clone()\
      , payload: invocation.payload.clone(), result: Box::new(AbortedT\
      oolOutput { message: format!(\"aborted before handler start: {re\
      ason}\"), }), post_tool_use_payload: None, };" };
  { source = "core/src/tools/registry.rs"; line = 1233; end_line = 1238;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = AnyToolResult { call_id, payload, result: output, p\
      ost_tool_use_payload, };" };
  { source = "core/src/tools/registry_tests.rs"; line = 206; end_line = 210;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let record = RecordedToolLifecycle::Start { call_id: input.call_\
      id.to_string(), tool_name: input.tool_name.clone(), root_turn_id\
      : input.root_turn_id.map(str::to_owned), };" };
  { source = "core/src/tools/registry_tests.rs"; line = 224; end_line = 228;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let record = RecordedToolLifecycle::Finish { call_id: input.call\
      _id.to_string(), tool_name: input.tool_name.clone(), outcome: in\
      put.outcome, };" };
  { source = "core/src/tools/registry_tests.rs"; line = 549; end_line = 551;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handler = TestHandler { tool_name: tool_name.clone(), };" };
  { source = "core/src/tools/registry_tests.rs"; line = 552; end_line = 557;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = ToolInvocation { payload: ToolPayload::Function\
       { arguments: serde_json::json!({ \"message\": \"hello\" }).to_s\
      tring(), }, ..test_invocation(Arc::new(session), Arc::new(turn),\
       \"call-1\", tool_name) };" };
  { source = "core/src/tools/registry_tests.rs"; line = 590; end_line = 593;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let unmatched = ToolInvocation { tool_name: codex_tools::ToolNam\
      e::plain(\"other\"), ..invocation };" };
  { source = "core/src/tools/registry_tests.rs"; line = 606; end_line = 608;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let handler = TestHandler { tool_name: tool_name.clone(), };" };
  { source = "core/src/tools/registry_tests.rs"; line = 609; end_line = 614;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = ToolInvocation { payload: ToolPayload::Function\
       { arguments: \"  \".to_string(), }, ..test_invocation(Arc::new(\
      session), Arc::new(turn), \"call-1\", tool_name) };" };
  { source = "core/src/tools/registry_tests.rs"; line = 892; end_line = 894;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let handler = TestHandler { tool_name: tool_name.clone(), };" };
  { source = "core/src/tools/registry_tests.rs"; line = 895; end_line = 900;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = ToolInvocation { payload: ToolPayload::Function\
       { arguments: serde_json::json!({ \"message\": \"inspect this re\
      po\" }).to_string(), }, ..test_invocation(Arc::clone(&session), \
      Arc::clone(&turn), \"call-1\", tool_name) };" };
  { source = "core/src/tools/registry_tests.rs"; line = 964; end_line = 991;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let result = AnyToolResult { call_id: \"call-1\".into(), payload\
      : ToolPayload::Function { arguments: \"{}\".to_string(), }, resu\
      lt: Box::new(PostToolUseFeedbackOutput { original: Box::new(crat\
      e::tools::context::McpToolOutput { result: codex_protocol::mcp::\
      CallToolResult { content: Vec::new(), structured_content: None, \
      is_error: None, meta: None, }, tool_input: serde_json::json!({})\
      , output_mode: Default::default(), result_metadata_capture_allow\
      ed: false, result_capture: Default::default(), wall_time: Durati\
      on::ZERO, original_image_detail_supported: false, truncation_pol\
      icy, }), model_visible: crate::tools::context::FunctionToolOutpu\
      t::from_text( \"hook feedback\".to_string(),   None, ), }), post\
      _tool_use_payload: None, };" };
  { source = "core/src/tools/registry_tests.rs"; line = 1011; end_line = 1036;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let result = AnyToolResult { call_id: \"clip\".into(), payload: \
      ToolPayload::Function { arguments: \"{}\".into(), }, result: Box\
      ::new(crate::tools::context::McpToolOutput { result: codex_proto\
      col::mcp::CallToolResult { content: vec![serde_json::json!({ \"t\
      ype\": \"audio\", \"mimeType\": \"audio/wav\", \"data\": \"UklGR\
      iYAAABXQVZFZm10IBAAAAABAAEAwF0AAIC7AAACABAAZGF0YQIAAAAAAA==\", }\
      )], structured_content: None, is_error: None, meta: None, }, too\
      l_input: serde_json::json!({}), output_mode: Default::default(),\
       result_metadata_capture_allowed: false, result_capture: Default\
      ::default(), wall_time: Duration::ZERO, original_image_detail_su\
      pported: false, truncation_policy: TruncationPolicy::Tokens(100)\
      , }), post_tool_use_payload: None, };" };
  { source = "core/src/tools/registry_tests.rs"; line = 1051; end_line = 1066;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let result = AnyToolResult { call_id: \"call-1\".into(), payload\
      : ToolPayload::Function { arguments: \"{}\".to_string(), }, resu\
      lt: Box::new(PostToolUseFeedbackOutput { original: Box::new(code\
      x_tools::JsonToolOutput::new( serde_json::json!({ \"typed\": tru\
      e }), )), model_visible: crate::tools::context::FunctionToolOutp\
      ut::from_text( \"hook feedback\".to_string(),   None, ), }), pos\
      t_tool_use_payload: None, };" };
  { source = "core/src/tools/registry_tests.rs"; line = 1081; end_line = 1096;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = AnyToolResult { call_id: \"call-1\".into(), payload\
      : ToolPayload::Function { arguments: \"{}\".to_string(), }, resu\
      lt: Box::new(PostToolUseFeedbackOutput { original: Box::new(code\
      x_tools::JsonToolOutput::new( serde_json::json!({ \"typed\": tru\
      e }), )), model_visible: crate::tools::context::FunctionToolOutp\
      ut::from_text( \"hook feedback\".to_string(),   None, ), }), pos\
      t_tool_use_payload: None, };" };
  { source = "core/src/tools/registry_tests.rs"; line = 1113; end_line = 1136;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let result = PostToolUseFeedbackOutput { original: Box::new(crat\
      e::tools::context::McpToolOutput { result: codex_protocol::mcp::\
      CallToolResult { content: vec![serde_json::json!({ \"type\": \"t\
      ext\", \"text\": \"original result\", })], structured_content: N\
      one, is_error: Some(tool_error), meta: Some(live_metadata.clone(\
      )), }, tool_input: serde_json::json!({ \"query\": \"rewritten qu\
      ery\" }), output_mode: Default::default(), result_metadata_captu\
      re_allowed: true, result_capture: Default::default(), wall_time:\
       std::time::Duration::ZERO, original_image_detail_supported: fal\
      se, truncation_policy: codex_utils_output_truncation::Truncation\
      Policy::Bytes(64), }), model_visible: FunctionToolOutput::from_t\
      ext( \"unrelated hook feedback\".to_string(),   None, ), };" };
  { source = "core/src/tools/registry_tests.rs"; line = 1137; end_line = 1139;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let payload = ToolPayload::Function { arguments: \"{}\".to_strin\
      g(), };" };
  { source = "core/src/tools/router.rs"; line = 156; end_line = 164;
    pattern_kind = "mut-ident"; head_kind = "self";
    context = "block-head"; terminator = "semicolon";
    text = "let mut router = Self { registry, model_visible_specs: model_vis\
      ible_specs.into(), tool_mode, code_mode_tool_names, exec_definit\
      ions, tool_namespaces_info, can_manage_children: false, };" };
  { source = "core/src/tools/router.rs"; line = 485; end_line = 496;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let invocation = ToolInvocation { session, step_context, cancell\
      ation_token, tracker, call_id, tool_name, source, payload, nativ\
      e_call, environments: Default::default(), };" };
  { source = "core/src/tools/router_tests.rs"; line = 105; end_line = 107;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let payload = ToolPayload::Function { arguments: json!({\"target\
      \": \"/root/worker\", \"message\": \"secret message\"}).to_strin\
      g(), };" };
  { source = "core/src/tools/router_tests.rs"; line = 269; end_line = 279;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call_item = ResponseItem::FunctionCall { status: None, encry\
      pted_content: None, id: None, name: tool_name.clone(), namespace\
      : Some(\"mcp__codex_apps__calendar\".to_string()), arguments: \"\
      {}\".to_string(), encrypted_function_args: Some(Vec::new()), cal\
      l_id: \"call-namespace\".to_string(), internal_chat_message_meta\
      data_passthrough: None, };" };
  { source = "core/src/tools/router_tests.rs"; line = 308; end_line = 317;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call_item = ResponseItem::CustomToolCall { encrypted_content\
      : None, id: None, status: None, call_id: \"call-namespace\".to_s\
      tring(), name: tool_name.clone(), namespace: Some(\"mcp__python\
      \".to_string()), input: \"print('hello')\".to_string(), internal\
      _chat_message_metadata_passthrough: None, };" };
  { source = "core/src/tools/router_tests.rs"; line = 344; end_line = 354;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let function_call_item = ResponseItem::FunctionCall { status: No\
      ne, encrypted_content: None, id: None, name: \"lookup\".to_strin\
      g(), namespace: namespace.map(str::to_string), arguments: \"{}\"\
      .to_string(), encrypted_function_args: None, call_id: \"call-fun\
      ction\".to_string(), internal_chat_message_metadata_passthrough:\
       None, };" };
  { source = "core/src/tools/router_tests.rs"; line = 359; end_line = 368;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let custom_call_item = ResponseItem::CustomToolCall { encrypted_\
      content: None, id: None, status: None, call_id: \"call-custom\".\
      to_string(), name: \"apply_patch\".to_string(), namespace: names\
      pace.map(str::to_string), input: \"patch\".to_string(), internal\
      _chat_message_metadata_passthrough: None, };" };
  { source = "core/src/tools/router_tests.rs"; line = 478; end_line = 486;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call = ToolCall { tool_name: ToolName::namespaced(\"mcp__ech\
      o__\", \"query_with_delay\"), call_id: \"call-handler\".into(), \
      payload: ToolPayload::Function { arguments: \"{}\".to_string(), \
      }, encrypted_function_args: None, native_call: None, };" };
  { source = "core/src/tools/router_tests.rs"; line = 495; end_line = 503;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let different_server_call = ToolCall { tool_name: ToolName::name\
      spaced(\"mcp__hello_echo__\", \"query_with_delay\"), call_id: \"\
      call-other-server\".into(), payload: ToolPayload::Function { arg\
      uments: \"{}\".to_string(), }, encrypted_function_args: None, na\
      tive_call: None, };" };
  { source = "core/src/tools/router_tests.rs"; line = 512; end_line = 520;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let hidden_call = ToolCall { tool_name: ToolName::namespaced(\"m\
      cp__hidden_echo__\", \"query_with_delay\"), call_id: \"call-hidd\
      en\".into(), payload: ToolPayload::Function { arguments: \"{}\".\
      to_string(), }, encrypted_function_args: None, native_call: None\
      , };" };
  { source = "core/src/tools/router_tests.rs"; line = 524; end_line = 532;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let nested_only_call = ToolCall { tool_name: ToolName::namespace\
      d(\"mcp__nested_echo__\", \"query_with_delay\"), call_id: \"call\
      -nested-only-server\".into(), payload: ToolPayload::Function { a\
      rguments: \"{}\".to_string(), }, encrypted_function_args: None, \
      native_call: None, };" };
  { source = "core/src/tools/router_tests.rs"; line = 670; end_line = 680;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let history_item = ResponseItem::Message { status: None, encrypt\
      ed_content: None, id: None, role: \"user\".to_string(), content:\
       vec![ContentItem::InputText { text: \"extension history\".to_st\
      ring(), }], phase: None, internal_chat_message_metadata_passthro\
      ugh: None, };" };
  { source = "core/src/tools/router_tests.rs"; line = 718; end_line = 728;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let call_item = ResponseItem::FunctionCall { status: None, encry\
      pted_content: None, id: None, name: \"echo\".to_string(), namesp\
      ace: Some(\"extension/\".to_string()), arguments: json!({ \"mess\
      age\": \"hello\" }).to_string(), call_id: \"call-extension\".to_\
      string(), encrypted_function_args: None, internal_chat_message_m\
      etadata_passthrough: None, };" };
  { source = "core/src/tools/runtimes/apply_patch.rs"; line = 228; end_line = 235;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ExecToolCallOutput { exit_code, aggregated_output: \
      StreamOutput::new(format!(\"{stdout}{stderr}\")), stdout: Stream\
      Output::new(stdout), stderr: StreamOutput::new(stderr), duration\
      : started_at.elapsed(), timed_out: false, };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 86; end_line = 97;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = ApplyPatchRequest { turn_environment: test_turn_en\
      vironment(codex_exec_server::LOCAL_ENVIRONMENT_ID), action, file\
      _paths: vec![path.clone()], changes: Arc::new(HashMap::new()), e\
      xec_approval_requirement: ExecApprovalRequirement::NeedsApproval\
       { reason: None, proposed_execpolicy_amendment: None, }, additio\
      nal_permissions: None, permissions_preapproved: false, };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 123; end_line = 134;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req = ApplyPatchRequest { turn_environment: test_turn_enviro\
      nment(codex_exec_server::LOCAL_ENVIRONMENT_ID), action, file_pat\
      hs: vec![PathUri::from_abs_path(&path)], changes: Arc::new(HashM\
      ap::new()), exec_approval_requirement: ExecApprovalRequirement::\
      NeedsApproval { reason: None, proposed_execpolicy_amendment: Non\
      e, }, additional_permissions: None, permissions_preapproved: fal\
      se, };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 156; end_line = 167;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req = ApplyPatchRequest { turn_environment: test_turn_enviro\
      nment(\"remote\"), action: ApplyPatchAction::new_add_for_test(&p\
      ath_uri, \"hello\".to_string()), file_paths: vec![path_uri.clone\
      ()], changes: Arc::new(HashMap::new()), exec_approval_requiremen\
      t: ExecApprovalRequirement::Skip { bypass_sandbox: false, propos\
      ed_execpolicy_amendment: None, }, additional_permissions: None, \
      permissions_preapproved: false, };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 192; end_line = 206;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req = ApplyPatchRequest { turn_environment: test_turn_enviro\
      nment(codex_exec_server::LOCAL_ENVIRONMENT_ID), action: ApplyPat\
      chAction::new_add_for_test( &PathUri::from_abs_path(&path), \"he\
      llo\".to_string(), ), file_paths: vec![PathUri::from_abs_path(&p\
      ath)], changes: Arc::new(HashMap::new()), exec_approval_requirem\
      ent: ExecApprovalRequirement::Skip { bypass_sandbox: false, prop\
      osed_execpolicy_amendment: None, }, additional_permissions: None\
      , permissions_preapproved: false, };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 216; end_line = 222;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let additional_permissions = AdditionalPermissionProfile { netwo\
      rk: None, file_system: Some(FileSystemPermissions::from_read_wri\
      te_roots( Some(vec![path.clone()]), Some(Vec::new()), )), };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 223; end_line = 237;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req = ApplyPatchRequest { turn_environment: test_turn_enviro\
      nment(codex_exec_server::LOCAL_ENVIRONMENT_ID), action: ApplyPat\
      chAction::new_add_for_test( &PathUri::from_abs_path(&path), \"he\
      llo\".to_string(), ), file_paths: vec![PathUri::from_abs_path(&p\
      ath)], changes: Arc::new(HashMap::new()), exec_approval_requirem\
      ent: ExecApprovalRequirement::Skip { bypass_sandbox: false, prop\
      osed_execpolicy_amendment: None, }, additional_permissions: Some\
      (additional_permissions.clone()), permissions_preapproved: false\
      , };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 245; end_line = 261;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempt = SandboxAttempt { sandbox_override: SandboxOverride\
      ::NoOverride, local_selection: SandboxSelection::Explicit(Sandbo\
      xType::MacosSeatbelt), sandbox_requested: true, permissions: &pe\
      rmissions, exec_server_permissions: &exec_server_permissions, en\
      force_managed_network: false, manager: &manager, sandbox_cwd: &s\
      andbox_policy_cwd, workspace_roots: std::slice::from_ref(&sandbo\
      x_policy_cwd), sandbox_exe: None, use_legacy_landlock: true, win\
      dows_sandbox_type: SandboxType::WindowsRestrictedToken, windows_\
      sandbox_level: WindowsSandboxLevel::RestrictedToken, network_den\
      ial_cancellation_token: None, network_proxy: None, };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 295; end_line = 309;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut req = ApplyPatchRequest { turn_environment: test_turn_en\
      vironment(codex_exec_server::LOCAL_ENVIRONMENT_ID), action: Appl\
      yPatchAction::new_add_for_test( &PathUri::from_abs_path(&path), \
      \"hello\".to_string(), ), file_paths: vec![PathUri::from_abs_pat\
      h(&path)], changes: Arc::new(HashMap::new()), exec_approval_requ\
      irement: ExecApprovalRequirement::Skip { bypass_sandbox: false, \
      proposed_execpolicy_amendment: None, }, additional_permissions: \
      None, permissions_preapproved: false, };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 313; end_line = 329;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempt = SandboxAttempt { sandbox_override: SandboxOverride\
      ::NoOverride, local_selection: SandboxSelection::Explicit(Sandbo\
      xType::None), sandbox_requested: false, permissions: &permission\
      s, exec_server_permissions: &permissions, enforce_managed_networ\
      k: false, manager: &manager, sandbox_cwd: &sandbox_policy_cwd, w\
      orkspace_roots: std::slice::from_ref(&sandbox_policy_cwd), sandb\
      ox_exe: None, use_legacy_landlock: false, windows_sandbox_type: \
      SandboxType::None, windows_sandbox_level: WindowsSandboxLevel::D\
      isabled, network_denial_cancellation_token: None, network_proxy:\
       None, };" };
  { source = "core/src/tools/runtimes/apply_patch_tests.rs"; line = 340; end_line = 347;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempt = SandboxAttempt { sandbox_requested: true, permissi\
      ons: &permissions, exec_server_permissions: &permissions, sandbo\
      x_cwd: &cwd, workspace_roots: std::slice::from_ref(&cwd), ..atte\
      mpt };" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 201; end_line = 208;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let command = codex_sandboxing::SandboxCommand { program: \"/bin\
      /echo\".into(), args: vec![\"ok\".to_string()], cwd: PathUri::fr\
      om_abs_path(&command_cwd), env: exec_env_for_sandbox_permissions\
      (&env, SandboxPermissions::RequireEscalated), managed_network: N\
      one, additional_permissions: None, };" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 211; end_line = 214;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let options = ExecOptions { expiration: ExecExpiration::DefaultT\
      imeout, capture_policy: ExecCapturePolicy::ShellTool, };" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 217; end_line = 233;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let attempt = SandboxAttempt { sandbox_override: SandboxOverride\
      ::NoOverride, local_selection: SandboxSelection::Explicit(Sandbo\
      xType::None), sandbox_requested: false, permissions: &permission\
      s, exec_server_permissions: &permissions, enforce_managed_networ\
      k: false, manager: &manager, sandbox_cwd: &sandbox_policy_cwd, w\
      orkspace_roots: std::slice::from_ref(&sandbox_policy_cwd), sandb\
      ox_exe: None, use_legacy_landlock: false, windows_sandbox_type: \
      SandboxType::None, windows_sandbox_level: WindowsSandboxLevel::D\
      isabled, network_denial_cancellation_token: None, network_proxy:\
       None, };" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 623; end_line = 630;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let command = SandboxCommand { program: program.as_str().into(),\
       args: args.to_vec(), cwd: prepared.cwd.clone(), env, managed_ne\
      twork: prepared_route, additional_permissions, };" };
  { source = "core/src/tools/runtimes/unified_exec/launch.rs"; line = 62; end_line = 90;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let item = CommandExecutionItem { id: ctx.call_id.clone(), model\
      _context: Some(ctx.step_context.model_context()), sandbox_type, \
      executor_environment_id, plugin_id: None, script_path: None, pro\
      cess_id: Some(request.reservation.id().to_string()), command: re\
      q .resolved .command .iter() .map(|arg| redact_command_history(a\
      rg)) .collect(), cwd: if redact_command_history(&cwd) == cwd { r\
      eq.cwd.clone() } else { PathUri::parse(\"file:///[REDACTED_SECRE\
      T]\") .map_err(|err| ToolError::Rejected(err.to_string()))? }, p\
      arsed_cmd: Vec::new(), source: ExecCommandSource::UnifiedExecSta\
      rtup, interaction_input: None, status: CommandExecutionStatus::I\
      nProgress,   aggregated_output: Some(\"Command denied by sandbox\
      \".to_string()), exit_code: Some(output.exit_code), duration: So\
      me(started.elapsed()), };" };
  { source = "core/src/tools/sandboxing.rs"; line = 542; end_line = 556;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = SandboxExecRequest { native_program: None, attache\
      d_fds: Vec::new(), command: argv, cwd, env, network: None, netwo\
      rk_environment_id: None, sandbox: SandboxType::None, sandbox_ove\
      rride: self.sandbox_override, sandbox_policy_cwd: self.sandbox_c\
      wd.clone(), windows_sandbox_level: self.windows_sandbox_level, p\
      ermission_profile: exec_server_permissions.clone(), arg0: None, \
      };" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 302; end_line = 318;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut attempt = SandboxAttempt { sandbox_override: SandboxOver\
      ride::NoOverride, local_selection: SandboxSelection::Explicit(Sa\
      ndboxType::WindowsRestrictedToken), sandbox_requested: true, per\
      missions: &permissions, exec_server_permissions: &permissions, e\
      nforce_managed_network: false, manager: &manager, sandbox_cwd: &\
      cwd_uri, workspace_roots: std::slice::from_ref(&cwd_uri), sandbo\
      x_exe: None, use_legacy_landlock: false, windows_sandbox_type: S\
      andboxType::WindowsRestrictedToken, windows_sandbox_level: codex\
      _protocol::config_types::WindowsSandboxLevel::Elevated, network_\
      denial_cancellation_token: None, network_proxy: None, };" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 378; end_line = 394;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut attempt = SandboxAttempt { sandbox_override: SandboxOver\
      ride::NoOverride, local_selection: SandboxSelection::Explicit(Sa\
      ndboxType::None), sandbox_requested: true, permissions: &permiss\
      ions, exec_server_permissions: &exec_server_permissions, enforce\
      _managed_network: true, manager: &manager, sandbox_cwd: &cwd_uri\
      , workspace_roots: std::slice::from_ref(&cwd_uri), sandbox_exe: \
      None, use_legacy_landlock: false, windows_sandbox_type: SandboxT\
      ype::None, windows_sandbox_level: codex_protocol::config_types::\
      WindowsSandboxLevel::Disabled, network_denial_cancellation_token\
      : None, network_proxy: None, };" };
  { source = "core/src/tools/sandboxing_tests.rs"; line = 395; end_line = 399;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_network = ManagedNetworkSandboxContext { loopback_po\
      rts: vec![43123], allow_local_binding: false, ..Default::default\
      () };" };
  { source = "core/src/tools/spec_plan.rs"; line = 225; end_line = 236;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = CoreToolPlanContext { tool_policy: &tool_policy, c\
      an_defer_tools, turn_context, model_info, environments, mcp, too\
      l_suggest_candidates, wait_for_environment_tool_config: wait_for\
      _environment_tool_config.as_ref(), default_agent_type_descriptio\
      n: &default_agent_type_description, wait_agent_timeouts: wait_ag\
      ent_timeout_options(turn_context), };" };
  { source = "core/src/tools/spec_plan.rs"; line = 488; end_line = 499;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let context = CoreToolPlanContext { tool_policy: &Default::defau\
      lt(), can_defer_tools: tool_search_enabled(model_info, &registry\
      ), turn_context, model_info, environments, mcp, tool_suggest_can\
      didates, wait_for_environment_tool_config, default_agent_type_de\
      scription: &default_agent_type_description, wait_agent_timeouts:\
       wait_agent_timeout_options(turn_context), };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1559; end_line = 1570;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let options = ExecCommandHandlerOptions { allow_tty: features.en\
      abled(Feature::UnifiedExecTty), exec_permission_approvals_enable\
      d, environment_id_description: context.executor_environment_id_d\
      escription(), include_windows_shell_guidance: should_include_win\
      dows_shell_guidance(context.environments), has_powershell: conte\
      xt.environments.turn_environments().any(|environment| { environm\
      ent .shell .as_ref() .is_some_and(|shell| shell.shell_type == cr\
      ate::shell::ShellType::PowerShell) }), };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1668; end_line = 1670;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let handler = RequestUserInputHandler { available_modes: request\
      _user_input_available_modes(features), };" };
  { source = "core/src/tools/spec_plan.rs"; line = 1762; end_line = 1764;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let handler = RequestPermissionsHandler { per_environment_contex\
      t: features.enabled(Feature::PerEnvironmentContext), };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 435; end_line = 445;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let function = codex_protocol::dynamic_tools::DynamicToolFunctio\
      nSpec { name: name.to_string(), description: format!(\"{name} dy\
      namic tool\"), input_schema: json!({ \"type\": \"object\", \"pro\
      perties\": {}, \"additionalProperties\": false, }), output_schem\
      a: None, defer_loading, };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 795; end_line = 797;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "block-head"; terminator = "semicolon";
    text = "let external = codex_protocol::models::PermissionProfile::Extern\
      al { network: codex_protocol::permissions::NetworkSandboxPolicy:\
      :Restricted, };" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2981; end_line = 2988;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let input = ToolPlanInputs { dynamic_tools: vec![dynamic_tool( S\
      ome(\"codex_app\"), \"lookup\",   false, )], ..ToolPlanInputs::d\
      efault() };" };
  { source = "core/src/tools/user_messaging.rs"; line = 138; end_line = 145;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let message = RetainedUserMessage { origin: codex_history::UserI\
      nputOrigin::User, turn_id: turn_id.to_owned(), message_id: Some(\
      call_id.to_owned()), text, complete: true, phase: None, };" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 62; end_line = 67;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let emitter = Emitter { remaining_deltas: MAX_EXEC_OUTPUT_DELTAS\
      _PER_CALL, session: Arc::clone(&context.session), turn: Arc::clo\
      ne(&context.step_context.turn), call_id: context.call_id.clone()\
      , };" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 290; end_line = 294;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let event = ExecCommandOutputDeltaEvent { call_id: call_id.clone\
      (), stream: ExecOutputStream::Stdout, chunk, };" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 325; end_line = 331;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ExecToolCallOutput { exit_code, aggregated_output: \
      StreamOutput::new(aggregated_output), duration, timed_out, ..Def\
      ault::default() };" };
  { source = "core/src/unified_exec/async_watcher.rs"; line = 385; end_line = 392;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = ExecToolCallOutput { exit_code: -1, stdout: StreamO\
      utput::new(stdout), stderr: StreamOutput::new(message), aggregat\
      ed_output: StreamOutput::new(aggregated_output), duration, timed\
      _out: false, };" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 452; end_line = 460;
    pattern_kind = "mut-ident"; head_kind = "turbofish";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut output = Buffer::<8> { pending: Vec::new(), emitter: Emi\
      tter { remaining_deltas: 2, session, turn, call_id: \"bounded-ou\
      tput-test\".to_string(), }, };" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 139; end_line = 162;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let entry = ProcessEntry { process: Arc::clone(&process), plugin\
      _metrics_sidecar: None, call_id: context.call_id.clone(), proces\
      s_id, cwd: cwd.clone().into(), initial_exec_command_active: Arc:\
      :new(std::sync::atomic::AtomicBool::new(true)), hook_command: cm\
      d.to_string(), tty, environment_id: codex_exec_server::LOCAL_ENV\
      IRONMENT_ID.to_string(), permissions: TerminalPermissions::for_l\
      aunch( turn.initial_environments .resolve_env(  None) .expect(\"\
      turn environment\"), turn, TerminalSandboxSource::Native, Sandbo\
      xPermissions::UseDefault,   None,   None, ), network_approval: N\
      one, session: Arc::downgrade(session), last_used: started_at, };" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 482; end_line = 486;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = ExecCommandRequest { prepared, reservation: manage\
      r.reserve_process_id().await, network: None, };" };
  { source = "core/src/unified_exec/oneshot.rs"; line = 73; end_line = 77;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut completion = Completion { timeout, timed_out: false, pro\
      cess: &process, };" };
  { source = "core/src/unified_exec/oneshot_tests.rs"; line = 19; end_line = 23;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let completion = Completion { timeout: Duration::from_secs(1), t\
      imed_out: false, process: &slot, };" };
  { source = "core/src/unified_exec/process.rs"; line = 129; end_line = 136;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let output = OutputHandles { output_buffer: Arc::new(Mutex::new(\
      OutputBuffers::default())), output_notify: Arc::new(Notify::new(\
      )), output_closed: CancellationToken::new(), cancellation_token:\
       CancellationToken::new(), drain_policy, collection_finished: Ca\
      ncellationToken::new(), };" };
  { source = "core/src/unified_exec/process.rs"; line = 411; end_line = 416;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let exec_output = ExecToolCallOutput { exit_code, stderr: Stream\
      Output::new(text.to_string()), aggregated_output: StreamOutput::\
      new(text.to_string()), ..Default::default() };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 235; end_line = 253;
    pattern_kind = "mut-ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut params = codex_exec_server::ExecParams { process_id: exe\
      c_server_process_id.into(), metadata: tool_ctx.map(|ctx| codex_e\
      xec_server::ExecMetadata { thread_id: Some(ctx.session.thread_id\
      ()), tool_call_id: Some(ctx.call_id.clone()), }), argv: request.\
      argv().to_vec(), cwd: request.cwd().clone(), env_policy, shell_s\
      napshot: request.exec_server_shell_snapshot.clone(), env, tty, p\
      ipe_stdin: false, arg0: request.arg0().clone(), sandbox, enforce\
      _managed_network: request.exec_server_enforce_managed_network, m\
      anaged_network: request.exec_server_managed_network.clone(), net\
      work_proxy: request.exec_server_network_proxy.clone(), };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 497; end_line = 500;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let child = UnifiedExecContext { cancellation_token: context.can\
      cellation_token.child_token(), ..context.clone() };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 508; end_line = 510;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mode = ExecMode::Resumable { publishing: &publishing, };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 685; end_line = 689;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut initial_exec_command_guard = InitialExecCommandGuard { a\
      ctive: None, metrics_sidecar, collection_finished: process.outpu\
      t_handles().collection_finished.clone(), };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 952; end_line = 970;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = ExecCommandToolOutput { event_call_id: context.ca\
      ll_id.clone(), chunk_id, wall_time, raw_output: collected, trunc\
      ation_policy: context .step_context .settings .model_info .trunc\
      ation_policy .into(), max_output_tokens: prepared.max_output_tok\
      ens, process_id: response_process_id, exit_code, original_token_\
      count: Some(original_token_count), hook_command: Some(prepared.h\
      ook_command.clone()), tool_cwd: (!prepared.turn_environment.envi\
      ronment().is_remote()) .then(|| prepared.cwd.clone()), };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1072; end_line = 1082;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let approval_context = ApprovalContext { exec_requirement: None,\
       review_context: GuardianReviewContext::from(&context.step_conte\
      xt), cancellation_token: Some(context.cancellation_token.clone()\
      ), call_id: context.call_id.clone(), tool_name: ToolName::plain(\
      \"write_stdin\"), strict_auto_review, approval_reason: Some(appr\
      oval_reason), retry_reason: None, network_approval_context: None\
      , };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1213; end_line = 1225;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let response = ExecCommandToolOutput { event_call_id, chunk_id, \
      wall_time, raw_output: collected, truncation_policy: request.tru\
      ncation_policy, max_output_tokens: request.max_output_tokens, pr\
      ocess_id, exit_code, original_token_count: Some(original_token_c\
      ount), hook_command: Some(hook_command), tool_cwd, };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1231; end_line = 1238;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let interaction = TerminalInteractionEvent { call_id: response.e\
      vent_call_id.clone(), process_id: response .process_id .unwrap_o\
      r(request.terminal.process_id) .to_string(), stdin: request.inpu\
      t.to_string(), };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1357; end_line = 1371;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let entry = ProcessEntry { process: Arc::clone(&process), plugin\
      _metrics_sidecar: plugin_metrics_sidecar.clone(), call_id: conte\
      xt.call_id.clone(), process_id, cwd: cwd.clone(), initial_exec_c\
      ommand_active, hook_command, tty, environment_id, permissions, n\
      etwork_approval, session: Arc::downgrade(&context.session), last\
      _used: started_at, };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1604; end_line = 1607;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let exec_server_env_config = ExecServerEnvConfig { policy: exec_\
      env_policy_from_shell_policy(shell_environment_policy), local_po\
      licy_env, };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1614; end_line = 1623;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let req = UnifiedExecToolRequest { prepared, reservation: &reque\
      st.reservation, env, exec_server_env_config: Some(exec_server_en\
      v_config), shell_snapshot, explicit_env_overrides, network: requ\
      est.network.clone(), exec_approval_requirement, };" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1624; end_line = 1630;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let tool_ctx = ToolCtx { session: context.session.clone(), step_\
      context: Arc::clone(&context.step_context), cancellation_token: \
      context.cancellation_token.clone(), call_id: context.call_id.clo\
      ne(), tool_name: ToolName::plain(\"exec_command\"), };" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 153; end_line = 175;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let policy = ShellEnvironmentPolicy { r#set: HashMap::from([ (\"\
      codex_version\".to_string(), \"stale-version\".to_string()), ( \
      \"codex_permission_profile\".to_string(), \"stale-profile\".to_s\
      tring(), ), ( \"openai_identity_token_file\".to_string(), \"/run\
      /identity-token\".to_string(), ), ( \"codex_apply_patch_preserve\
      _line_endings\".to_string(), \"1\".to_string(), ), ( \"codex_plu\
      gin_metrics_output\".to_string(), \"/stale/sidecar\".to_string()\
      , ), (\"KEEP\".to_string(), \"value\".to_string()), ]), ..Defaul\
      t::default() };" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 199; end_line = 204;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let managed_network = ManagedNetworkSandboxContext { loopback_po\
      rts: vec![43123], allow_local_binding: false, transparent_tcp: t\
      rue, ..Default::default() };" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 205; end_line = 232;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let launch = SandboxExecRequest { command: vec![\"bash\".to_stri\
      ng(), \"-lc\".to_string(), \"true\".to_string()], native_program\
      : None, attached_fds: Vec::new(), cwd: command_cwd.clone(), sand\
      box_policy_cwd: policy_cwd.clone(), env: HashMap::from([ (\"HOME\
      \".to_string(), \"/client-home\".to_string()), (\"PATH\".to_stri\
      ng(), \"/sandbox-path\".to_string()), (\"CODEX_THREAD_ID\".to_st\
      ring(), \"thread-1\".to_string()), ( \"HTTP_PROXY\".to_string(),\
       \"http://127.0.0.1:43123\".to_string(), ), (\"CODEX_NETWORK_PRO\
      XY_ACTIVE\".to_string(), \"1\".to_string()), ( \"SSL_CERT_FILE\"\
      .to_string(), \"/client/custom-ca.pem\".to_string(), ), ]), netw\
      ork: None, network_environment_id: None, sandbox: SandboxType::N\
      one, sandbox_override: SandboxOverride::NoOverride, windows_sand\
      box_level: WindowsSandboxLevel::Disabled, permission_profile: pe\
      rmission_profile.clone(), arg0: None, };" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 394; end_line = 401;
    pattern_kind = "ident"; head_kind = "plain";
    context = "block-head"; terminator = "semicolon";
    text = "let output = OutputHandles { output_buffer: Arc::new(tokio::sync\
      ::Mutex::new(OutputBuffers::<10>::default())), output_notify: Ar\
      c::new(Notify::new()), output_closed: CancellationToken::new(), \
      cancellation_token: CancellationToken::new(), collection_finishe\
      d: CancellationToken::new(), drain_policy: OutputDrainPolicy::Bo\
      undedAfterExit, };" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 447; end_line = 454;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let output = OutputHandles { output_buffer, output_notify, outpu\
      t_closed: CancellationToken::new(), cancellation_token: Cancella\
      tionToken::new(), collection_finished: CancellationToken::new(),\
       drain_policy: OutputDrainPolicy::BoundedAfterExit, };" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 769; end_line = 777;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let request = ExecCommandRequest { prepared, reservation: sessio\
      n .services .unified_exec_manager .reserve_process_id() .await, \
      network: None, };" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 112; end_line = 124;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let started = StartedExecProcess { process: Arc::new(MockExecPro\
      cess { process_id: \"test-process\".to_string().into(), write_re\
      sponse: WriteResponse { status: write_status, }, read_responses:\
       Mutex::new(VecDeque::new()), terminate_error, wake_tx, cleanup,\
       }), sandbox_type: sandbox_type.into(), };" };
  { source = "core/src/unified_exec/shell_snapshot.rs"; line = 130; end_line = 159;
    pattern_kind = "ident"; head_kind = "plain";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let params = ExecParams { process_id: format!(\"shell-snapshot-w\
      armup-{}\", Uuid::new_v4()).into(), metadata: None,     argv: sh\
      ell.derive_exec_args(\"\",   true), cwd: environment.cwd().clone\
      (), env_policy: Some(exec_env_policy_from_shell_policy( environm\
      ent.shell_environment_policy(), )), shell_snapshot: Some(ShellSn\
      apshotRequest { scope_id: format!( \"{}:{}\", session.thread_id(\
      ), environment.selection.environment_id ), shell: ShellInfo { na\
      me: shell.name().to_string(), path: shell.shell_path.to_string_l\
      ossy().into_owned(), }, }), env, tty: false, pipe_stdin: false, \
      arg0: None, sandbox, enforce_managed_network: false, managed_net\
      work: None, network_proxy: None, };" };
  { source = "core/src/unified_exec/stdin_approval.rs"; line = 274; end_line = 286;
    pattern_kind = "ident"; head_kind = "qualified";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let action = ApprovalAction::WriteStdin { id: self.call_id.clone\
      (), approval_id: context.call_id.clone(), environment_id: self.e\
      nvironment_id.clone(), process_id: self.process_id, original_com\
      mand: self.hook_command.clone(), input: input.to_string(), cwd: \
      self.cwd.clone(), tty: self.tty, sandbox_permissions, additional\
      _permissions: permissions.additional_permissions.clone(), additi\
      onal_permissions_preapproved, };" };
  { source = "core/src/unified_exec/stdin_approval_tests.rs"; line = 113; end_line = 116;
    pattern_kind = "mut-ident"; head_kind = "plain";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut proxy = NetworkProxyConfig { enabled: true, ..Default::d\
      efault() };" };
]
