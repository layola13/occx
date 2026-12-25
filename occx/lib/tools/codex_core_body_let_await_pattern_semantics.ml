(*
   Completeness deepening round 61 (2026-12-26, tools line): body-level
   non-plain-pattern await let bindings -- tuple destructures
   [let (a, b) = <expr>.await;], mutable bindings
   [let mut x = <expr>.await;] and struct destructures
   [let S { f, .. } = <expr>.await;], optionally fallible
   (504 occurrences over 7 of the 18 owning crates; see
   codex_body_let_await_pattern_semantics for the census definition,
   the 64,250 primary-lens total and the shared semantic core).
   This module bodies core 268 (test-file 231; core/tools 222, core/unified_exec 46)
   occurrences semantic 1:1, each occurrence a record of source,
   line, end_line, pattern_kind ([tuple] / [mut-ident] / [struct]),
   await_kind ([plain-call] / [method-call] / [path-call] /
   [place]), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in source order.
   ococ overlap: OCaml destructures or mutates a synchronously
   produced value with no [.await] suspension point; registered
   only, no replacement.
*)


open Codex_body_let_await_pattern_semantics

let bodied_occurrences = 268

let all_occurrences : await_pattern_let list = [
  { source = "core/src/tools/approvals_tests.rs"; line = 118; end_line = 118;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut session, turn, events) = \
      make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/approvals_tests.rs"; line = 195; end_line = 195;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, events) = \
      make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 123; end_line = 123;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 206; end_line = 206;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 278; end_line = 278;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut session, _) = make_session_and_context().await;" };
  { source = "core/src/tools/code_mode/mod.rs"; line = 525; end_line = 525;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/events.rs"; line = 614; end_line = 614;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut guard = tracker.lock().await;" };
  { source = "core/src/tools/events.rs"; line = 661; end_line = 662;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, rx_event) = \
      make_session_and_context_with_dynamic_tools_and_rx(Vec::new()).await;" };
  { source = "core/src/tools/events.rs"; line = 751; end_line = 752;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, rx_event) = \
      make_session_and_context_with_dynamic_tools_and_rx(Vec::new()).await;" };
  { source = "core/src/tools/events.rs"; line = 808; end_line = 809;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, rx_event) = \
      make_session_and_context_with_dynamic_tools_and_rx(Vec::new()).await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 50; end_line = 50;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 108; end_line = 108;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut step) = \
      recording_context(ToolMode::CodeMode).await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 694; end_line = 694;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, _turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 746; end_line = 746;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 867; end_line = 867;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, step) = \
      recording_context(ToolMode::CodeMode).await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1131; end_line = 1131;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, step) = \
      recording_context(ToolMode::CodeModeOnly).await;" };
  { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1413; end_line = 1413;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, step) = \
      recording_context(ToolMode::Direct).await;" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 112; end_line = 112;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, mut turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 208; end_line = 208;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut turn = connector_result_turn().await;" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 441; end_line = 441;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 517; end_line = 517;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/handlers/apply_patch.rs"; line = 705; end_line = 705;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut diff = tracker.lock().await;" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 45; end_line = 45;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 104; end_line = 104;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 164; end_line = 164;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/apply_patch_tests.rs"; line = 199; end_line = 199;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 315; end_line = 315;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut active = session.active_turn.lock().await;" };
  { source = "core/src/tools/handlers/dynamic.rs"; line = 321; end_line = 321;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut ts = at.turn_state.lock().await;" };
  { source = "core/src/tools/handlers/dynamic_tests.rs"; line = 31; end_line = 31;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, receiver) = \
      crate::session::tests::make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 421; end_line = 425;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context_with_post_tool_use_hook( \
      \"^extension_echo$\", ) .await;" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 471; end_line = 471;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn, rx) = \
      crate::session::tests::make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/handlers/extension_tools.rs"; line = 607; end_line = 607;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, rx) = \
      crate::session::tests::make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/handlers/list_agent_models.rs"; line = 72; end_line = 76;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut models = session .services .models_manager \
      .list_models(refresh, turn.config.http_client_factory()) .await;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 853; end_line = 853;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 887; end_line = 887;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 917; end_line = 917;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/mcp.rs"; line = 973; end_line = 973;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents/wait.rs"; line = 135; end_line = 135;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut updates = \
      local_agent_control.subscribe_thread_status(thread?).await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 253; end_line = 253;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 275; end_line = 275;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 293; end_line = 293;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 321; end_line = 321;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 354; end_line = 354;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 420; end_line = 420;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 483; end_line = 483;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 517; end_line = 517;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 569; end_line = 569;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 604; end_line = 604;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 605; end_line = 607;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut turn = turn .with_model(\"gpt-5.5\".to_string(), \
      &session.services.models_manager) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 661; end_line = 661;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 662; end_line = 664;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut turn = turn .with_model(\"gpt-5.5\".to_string(), \
      &session.services.models_manager) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 715; end_line = 715;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 785; end_line = 785;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 786; end_line = 788;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut turn = turn .with_model(\"gpt-5.5\".to_string(), \
      &session.services.models_manager) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 864; end_line = 864;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 865; end_line = 867;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut turn = turn .with_model(\"gpt-5.5\".to_string(), \
      &session.services.models_manager) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 921; end_line = 921;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 922; end_line = 924;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut turn = turn .with_model(\"gpt-5.5\".to_string(), \
      &session.services.models_manager) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 989; end_line = 989;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1046; end_line = 1046;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1073; end_line = 1073;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1107; end_line = 1107;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1143; end_line = 1143;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1167; end_line = 1167;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1281; end_line = 1281;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1323; end_line = 1323;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1361; end_line = 1361;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1435; end_line = 1435;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1515; end_line = 1515;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1609; end_line = 1609;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1689; end_line = 1689;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1750; end_line = 1750;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1822; end_line = 1822;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1878; end_line = 1878;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 1952; end_line = 1952;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2112; end_line = 2112;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2165; end_line = 2165;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2245; end_line = 2245;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2284; end_line = 2284;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2329; end_line = 2329;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2460; end_line = 2460;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2498; end_line = 2498;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2544; end_line = 2544;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2592; end_line = 2592;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2610; end_line = 2610;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2634; end_line = 2634;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2652; end_line = 2652;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2673; end_line = 2673;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2722; end_line = 2722;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2772; end_line = 2772;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2790; end_line = 2790;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2811; end_line = 2811;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2850; end_line = 2850;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2935; end_line = 2935;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2967; end_line = 2967;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 2988; end_line = 2988;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3006; end_line = 3006;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3024; end_line = 3024;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3114; end_line = 3114;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3161; end_line = 3161;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3196; end_line = 3196;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3251; end_line = 3251;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3291; end_line = 3291;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3321; end_line = 3321;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3356; end_line = 3356;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, events) = \
      make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3409; end_line = 3409;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3452; end_line = 3452;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3490; end_line = 3490;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3538; end_line = 3538;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3629; end_line = 3629;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3711; end_line = 3711;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3803; end_line = 3803;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 3893; end_line = 3893;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4084; end_line = 4090;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn, _) = \
      make_session_and_context_with_auth_config_home_and_rx( \
      CodexAuth::from_api_key(\"Test API Key\"), Vec::new(), \
      codex_home.path(), |_config| {}, ) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4202; end_line = 4202;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4252; end_line = 4252;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4317; end_line = 4317;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4382; end_line = 4382;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4422; end_line = 4428;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_session, turn, _) = \
      make_session_and_context_with_auth_config_home_and_rx( \
      CodexAuth::from_api_key(\"Test API Key\"), Vec::new(), \
      codex_home.path(), |_config| {}, ) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4674; end_line = 4674;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4792; end_line = 4798;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, _, _events) = \
      make_session_and_context_with_auth_config_home_and_rx( \
      CodexAuth::from_api_key(\"test\"), Vec::new(), home.path(), |config| \
      config.code_mode.direct_only_tool_namespaces = \
      vec![\"thread_tools\".into()], ) .await;" };
  { source = "core/src/tools/handlers/multi_agents_tests.rs"; line = 4826; end_line = 4826;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/multi_agents_v2/wait.rs"; line = 66; end_line = 67;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (activity_rx, pending_activity) = \
      subscribe_input_activity(&session, &turn.sub_id).await;" };
  { source = "core/src/tools/handlers/request_plugin_install_tests.rs"; line = 35; end_line = 35;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 26; end_line = 26;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 97; end_line = 97;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, events) = \
      make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/handlers/request_user_input_tests.rs"; line = 217; end_line = 217;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn, events) = \
      make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/handlers/sleep.rs"; line = 107; end_line = 109;
    pattern_kind = "tuple"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut activity_rx, pending_activity) = session \
      .subscribe_input_activity(|current| current.same_execution(&turn)) \
      .await;" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 158; end_line = 158;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut map = barrier_map().lock().await;" };
  { source = "core/src/tools/handlers/test_sync.rs"; line = 189; end_line = 189;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut map = barrier_map().lock().await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 32; end_line = 32;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 361; end_line = 361;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 403; end_line = 413;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, mut turn, _events) = \
      make_session_and_context_with_auth_and_config_and_rx( \
      codex_login::CodexAuth::from_api_key(\"Test API Key\"), Vec::new(), \
      |config| { config .features .enable(Feature::RequestPermissionsTool) \
      .expect(\"test setup should allow request permissions\"); }, ) \
      .await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 486; end_line = 486;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 512; end_line = 512;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 565; end_line = 572;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut invocation = invocation_for_payload( \"exec_command\", \
      \"invalid-cwd\", ToolPayload::Function { arguments: \
      args.to_string(), }, ) .await;" };
  { source = "core/src/tools/handlers/unified_exec_tests.rs"; line = 589; end_line = 589;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 385; end_line = 385;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 435; end_line = 435;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 466; end_line = 466;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/handlers/view_image.rs"; line = 500; end_line = 500;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/network_approval.rs"; line = 530; end_line = 530;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut other_approved_hosts = \
      other.session_approved_hosts.lock().await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 52; end_line = 52;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, _, events) = \
      make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 89; end_line = 89;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_execution_1, _) = \
      register_call_with_default_shell_trigger(service, \
      \"execution-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 151; end_line = 152;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (registration, _) = \
      register_call_with_default_shell_trigger(service, \
      \"execution-2\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 425; end_line = 425;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut approved_hosts = \
      source.session_approved_hosts.lock().await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 503; end_line = 503;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut approved_hosts = \
      target.session_approved_hosts.lock().await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 540; end_line = 540;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, _events) = \
      crate::session::tests::make_session_and_context_with_rx().await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 587; end_line = 588;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_execution_cancellation, \
      execution_cancellation) = \
      register_call_with_default_shell_trigger(&service, \
      \"execution-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 881; end_line = 882;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_1, _) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 883; end_line = 884;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_2, _) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-2\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 898; end_line = 899;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_cancellation_token, cancellation_token) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 925; end_line = 926;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_1, _) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 943; end_line = 944;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_1, _) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 961; end_line = 962;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_cancellation, cancellation) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 978; end_line = 979;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_cancellation, cancellation) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1001; end_line = 1002;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_1, _) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1033; end_line = 1034;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_cancellation_token, cancellation_token) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1058; end_line = 1059;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_cancellation_token, cancellation_token) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1071; end_line = 1072;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_1, _) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1073; end_line = 1074;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_2, _) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-2\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1087; end_line = 1088;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_first, first) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1089; end_line = 1090;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_registration_second, second) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-2\").await;" };
  { source = "core/src/tools/network_approval_tests.rs"; line = 1113; end_line = 1114;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (registration, cancellation_token) = \
      register_call_with_default_shell_trigger(&service, \
      \"registration-1\").await;" };
  { source = "core/src/tools/orchestrator.rs"; line = 355; end_line = 356;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (first_result, first_deferred_network_approval) = \
      Self::run_attempt(tool, req, tool_ctx, &initial_attempt, \
      network_approval_spec).await;" };
  { source = "core/src/tools/orchestrator.rs"; line = 509; end_line = 511;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (retry_result, retry_deferred_network_approval) = \
      Self::run_attempt(tool, req, tool_ctx, &retry_attempt, \
      network_approval_spec) .await;" };
  { source = "core/src/tools/parallel.rs"; line = 861; end_line = 861;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, mut turn_context) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/parallel.rs"; line = 1087; end_line = 1087;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn_context) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/parallel_trace_tests.rs"; line = 40; end_line = 40;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/registry.rs"; line = 848; end_line = 853;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut active = invocation .session .active_turn .lock() \
      .or_cancel_tool(&cancellation_token) .await?;" };
  { source = "core/src/tools/registry.rs"; line = 855; end_line = 859;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut turn_state = active_turn .turn_state .lock() \
      .or_cancel_tool(&cancellation_token) .await?;" };
  { source = "core/src/tools/registry.rs"; line = 1088; end_line = 1103;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut result = otel .log_tool_result_with_tags( &tool_name, \
      &call_id_owned, log_payload.as_ref(), &tool_result_tags, \
      &extra_trace_fields, || handle_any_tool(registered_tool, \
      invocation.clone(), call_state.as_deref()), |result| { ( \
      result.result.log_output(), result.result.success_for_logging(), ) \
      }, ) .await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 397; end_line = 397;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 444; end_line = 444;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, _turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 544; end_line = 547;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context_with_post_tool_use_hook( \
      &format!(\"^{}$\", regex_lite::escape(hook_name)), ) .await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 604; end_line = 604;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 776; end_line = 776;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, mut turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 881; end_line = 881;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 926; end_line = 927;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context_with_post_tool_use_hook(\".*\").await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 945; end_line = 945;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1159; end_line = 1159;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/registry_tests.rs"; line = 1460; end_line = 1460;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/tools/router_tests.rs"; line = 56; end_line = 56;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/router_tests.rs"; line = 218; end_line = 218;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/router_tests.rs"; line = 265; end_line = 265;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/router_tests.rs"; line = 304; end_line = 304;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/router_tests.rs"; line = 341; end_line = 341;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/router_tests.rs"; line = 434; end_line = 434;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/router_tests.rs"; line = 540; end_line = 540;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/router_tests.rs"; line = 565; end_line = 565;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/router_tests.rs"; line = 666; end_line = 666;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/runtimes/mod_tests.rs"; line = 168; end_line = 168;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut config = proxy.current_cfg().await?;" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 308; end_line = 313;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut launch, credential_masking) = \
      remote_network_proxy_launch( &prepared.turn_environment, network, \
      &ctx.step_context.turn, ) .await?;" };
  { source = "core/src/tools/runtimes/unified_exec.rs"; line = 654; end_line = 655;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut process = with_launch_failure_events(launch, req, ctx, \
      &mut self.command_approval).await?;" };
  { source = "core/src/tools/sandboxing.rs"; line = 119; end_line = 119;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut store = services.tool_approvals.lock().await;" };
  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 118; end_line = 118;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_strict_third_party_tests.rs"; line = 168; end_line = 168;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 219; end_line = 219;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 512; end_line = 512;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 582; end_line = 582;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 644; end_line = 644;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 682; end_line = 682;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 737; end_line = 737;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 817; end_line = 817;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1114; end_line = 1114;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (mut session, mut turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1353; end_line = 1353;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1493; end_line = 1493;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 1562; end_line = 1562;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2042; end_line = 2042;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2108; end_line = 2108;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2367; end_line = 2367;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2648; end_line = 2648;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_session, mut first_turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2683; end_line = 2683;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_session, mut second_turn) = \
      make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 2744; end_line = 2744;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3734; end_line = 3734;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3929; end_line = 3949;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut session, _, _) = \
      crate::session::tests::make_session_and_context_with_auth_config_home_and_rx( \
      CodexAuth::create_dummy_chatgpt_auth_for_testing(), Vec::new(), \
      home.path(), |config| { config.chatgpt_base_url = \
      apps_base_url.to_owned(); \
      config.features.enable(Feature::Apps).expect(\"enable Apps\"); \
      config.use_search_mcp = Some(true); config .web_search_mode \
      .set(WebSearchMode::Live) .expect(\"enable ordinary web search\"); \
      config .features .enable(Feature::StandaloneWebSearch) \
      .expect(\"enable the native extension for the fixture\"); \
      configure(config); }, ) .await;" };
  { source = "core/src/tools/spec_plan_tests.rs"; line = 3957; end_line = 3957;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut turn = session.new_default_turn().await;" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 130; end_line = 130;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 225; end_line = 225;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 260; end_line = 260;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/tool_dispatch_trace_tests.rs"; line = 300; end_line = 300;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (mut session, turn) = make_session_and_context().await;" };
  { source = "core/src/tools/user_messaging_tests.rs"; line = 64; end_line = 64;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, mut turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 51; end_line = 51;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn, rx_event) = \
      make_session_and_context_with_rx().await;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 74; end_line = 80;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let StreamingOutputHarness { process, stdout_tx, exit_tx, \
      context, .. } = streaming_output_harness().await?;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 129; end_line = 136;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let StreamingOutputHarness { process, stdout_tx, exit_tx, \
      output_buffer, context, rx_event, } = \
      streaming_output_harness().await?;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 196; end_line = 203;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let StreamingOutputHarness { process, stdout_tx, exit_tx, \
      output_buffer, rx_event, context, } = \
      streaming_output_harness().await?;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 244; end_line = 251;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let StreamingOutputHarness { process, stdout_tx, exit_tx, \
      output_buffer, context, .. } = streaming_output_harness().await?;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 289; end_line = 296;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let StreamingOutputHarness { process, stdout_tx, exit_tx, \
      output_buffer, rx_event, context, } = \
      streaming_output_harness().await?;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 343; end_line = 350;
    pattern_kind = "struct"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let StreamingOutputHarness { mut process, stdout_tx, exit_tx, \
      output_buffer, mut context, rx_event, } = \
      streaming_output_harness().await?;" };
  { source = "core/src/unified_exec/async_watcher_tests.rs"; line = 451; end_line = 451;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, rx_event) = \
      make_session_and_context_with_rx().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 40; end_line = 40;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = make_session_and_context().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 345; end_line = 345;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = test_session_and_turn().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 399; end_line = 399;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = test_session_and_turn().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 466; end_line = 466;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn, events) = \
      make_session_and_context_with_rx().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 523; end_line = 523;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let mut response = write_stdin(&session, &turn, process_id, \
      \"42\\n\", MIN_YIELD_TIME_MS).await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 541; end_line = 541;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = test_session_and_turn().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 591; end_line = 591;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = test_session_and_turn().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 631; end_line = 631;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn) = test_session_and_turn().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 640; end_line = 643;
    pattern_kind = "mut-ident"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut response = write_stdin( &session, &turn, process_id, \
      \"exit\\n\", 2_500, ) .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 678; end_line = 678;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = test_session_and_turn().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 733; end_line = 733;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut store = manager.process_store.lock().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 768; end_line = 768;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn) = test_session_and_turn().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 846; end_line = 846;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut store = manager.process_store.lock().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 887; end_line = 887;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, turn) = make_session_and_context().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 970; end_line = 970;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (_, turn) = make_session_and_context().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1018; end_line = 1028;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, mut turn, events) = \
      make_session_and_context_with_auth_and_config_and_rx( \
      codex_login::CodexAuth::from_api_key(\"Test API Key\"), Vec::new(), \
      |config| { \
      config.features.enable(Feature::WriteStdinApproval).unwrap(); \
      config.permissions.approval_policy = \
      crate::config::Constrained::allow_any(AskForApproval::OnRequest); \
      config.approvals_reviewer = ApprovalsReviewer::AutoReview; }, ) \
      .await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1039; end_line = 1039;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "block-head"; terminator = "semicolon";
    text = "let mut store = manager.process_store.lock().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1125; end_line = 1125;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut store = manager.process_store.lock().await;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1132; end_line = 1140;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (result, reviewed) = \
      tokio::time::timeout(Duration::from_secs( 5), async { tokio::join!( \
      write_stdin( &session, &turn, process_id, input, 250 ), review ) }) \
      .await?;" };
  { source = "core/src/unified_exec/mod_tests.rs"; line = 1193; end_line = 1200;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, turn, _events) = \
      make_session_and_context_with_auth_and_config_and_rx( \
      codex_login::CodexAuth::from_api_key(\"Test API Key\"), Vec::new(), \
      |config| { \
      config.features.enable(Feature::WriteStdinApproval).unwrap(); }, ) \
      .await;" };
  { source = "core/src/unified_exec/oneshot_tests.rs"; line = 11; end_line = 16;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (process, mut observed) = remote_process_with_cleanup( \
      WriteStatus::Accepted, None, None, ) .await;" };
  { source = "core/src/unified_exec/process.rs"; line = 586; end_line = 586;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut guard = output_buffer.lock().await;" };
  { source = "core/src/unified_exec/process.rs"; line = 624; end_line = 624;
    pattern_kind = "mut-ident"; await_kind = "method-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut guard = output_buffer.lock().await;" };
  { source = "core/src/unified_exec/process_manager.rs"; line = 1092; end_line = 1105;
    pattern_kind = "struct"; await_kind = "method-call";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let PreparedProcessHandles { process, output, pause_state, \
      network_approval, call_id, hook_command, tool_cwd, process_id, tty, \
      .. } = self .prepare_process_handles(process_id, locked_process) \
      .await?;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 65; end_line = 66;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (context, terminal, _cleanup) = \
      remote_terminal(codex_exec_server::WriteStatus::Accepted, \
      true).await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 491; end_line = 491;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (session, mut turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 599; end_line = 599;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, _events) = \
      crate::session::tests::make_session_and_context_with_rx().await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 611; end_line = 616;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let (process, observed) = remote_process_with_cleanup( \
      write_status, None, None, ) .await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 654; end_line = 655;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (context, terminal, _cleanup) = \
      remote_terminal(codex_exec_server::WriteStatus::Accepted, \
      true).await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 697; end_line = 701;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (context, terminal, mut observed) = remote_terminal( \
      codex_exec_server::WriteStatus::StdinClosed, false, ) .await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 749; end_line = 749;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (session, turn, rx_event) = \
      crate::session::tests::make_session_and_context_with_rx().await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 785; end_line = 790;
    pattern_kind = "mut-ident"; await_kind = "path-call";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let mut process = \
      crate::unified_exec::process_tests::remote_process( \
      codex_exec_server::WriteStatus::Accepted, None, \
      Some(codex_protocol::sandbox::SandboxType::WindowsMxc), ) .await;" };
  { source = "core/src/unified_exec/process_manager_tests.rs"; line = 901; end_line = 901;
    pattern_kind = "tuple"; await_kind = "path-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_, turn) = \
      crate::session::tests::make_session_and_context().await;" };
  { source = "core/src/unified_exec/process_tests.rs"; line = 176; end_line = 181;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (process, mut observed) = remote_process_with_cleanup( \
      WriteStatus::Accepted, None, None, ) .await;" };
  { source = "core/src/unified_exec/stdin_approval_tests.rs"; line = 105; end_line = 105;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, mut turn) = make_session_and_context().await;" };
  { source = "core/src/unified_exec/stdin_approval_tests.rs"; line = 170; end_line = 170;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, turn) = make_session_and_context().await;" };
  { source = "core/src/unified_exec/stdin_approval_tests.rs"; line = 227; end_line = 227;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, turn) = make_session_and_context().await;" };
  { source = "core/src/unified_exec/stdin_approval_tests.rs"; line = 266; end_line = 266;
    pattern_kind = "tuple"; await_kind = "plain-call";
    context = "block-head"; terminator = "semicolon";
    text = "let (_session, turn) = make_session_and_context().await;" };
]
