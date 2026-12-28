(*
   Completeness deepening round 48 (2026-12-25, tools line):
   body-level remaining let-else bindings [let <pat> = <expr>
   else { <diverge> };] with constructor, struct, slice or
   tuple patterns (336 occurrences over 14 of the 18 owning
   crates, closing the let-else lens; see
   codex_body_let_else_destructure_semantics for the census
   definition, the 64,250 primary-lens total and the shared
   semantic core). This module bodies the remaining crates 88
   occurrences (test-file 64; code-mode-runtime 44, code-mode-
   host 16, code-mode 9, tools 7, shell-command 4, ext/goal 2,
   file-search 2, git-utils 2, apply-patch 1, file-system 1)
   semantic 1:1, each occurrence a record of source, line,
   end_line, pattern_kind ([ctor] / [struct] / [slice] /
   [tuple]), divergence_kind (the else block's first statement
   head), context (what immediately precedes the binding),
   terminator ([semicolon]) and binding text verbatim with
   whitespace outside string literals collapsed (comments
   dropped where collapsing would let them swallow code), in
   source order. ococ overlap: OCaml has no Rust let-else
   surface; registered only, no replacement.
*)

open Codex_body_let_else_destructure_semantics

let bodied_occurrences = 88

let all_occurrences : let_else_destructure list = [
  { source = "apply-patch/src/invocation.rs"; line = 423; end_line = 425;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Some(m) = matches.next() else { return Err(ExtractHer\
      edocError::CommandDidNotStartWithApplyPatch); };" };
  { source = "code-mode-host/src/grpc/service_tests.rs"; line = 152; end_line = 159;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let [ proto::ContentItem { item: Some(proto::content_item\
      ::Item::Text(text)), }, ] = items else { panic!(\"expected one \
      text item, got {items:?}\"); };" };
  { source = "code-mode-host/src/grpc/session.rs"; line = 336; end_line = 340;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let Entry::Vacant(entry) = state.cells.entry(cell_id.clon\
      e()) else { return Err(Status::internal( \"code-mode runtime r\
      eused an active cell ID\", )); };" };
  { source = "code-mode-host/tests/capacity.rs"; line = 170; end_line = 177;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let WaitOutcome::LiveCell(RuntimeResponse::Result { conte\
      nt_items, error_text, .. }) = result else { panic!(\"expected \
      completed cell: {result:?}\"); };" };
  { source = "code-mode-host/tests/grpc.rs"; line = 280; end_line = 287;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text: \
      None, .. } = response else { panic!(\"unexpected response {res\
      ponse:?}\"); };" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1489; end_line = 1495;
    pattern_kind = "struct"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { cell_id: callback_cell_id, \
      .. } = &callback_response else { anyhow::bail!(\"reconnected t\
      ool call did not complete\"); };" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1506; end_line = 1512;
    pattern_kind = "struct"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { cell_id: concurrent_cell_id\
      , .. } = &concurrent_response else { anyhow::bail!(\"concurren\
      t reconnected cell did not complete\"); };" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1671; end_line = 1678;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text: \
      None, .. } = actual else { panic!(\"catalog execution failed: \
      {actual:?}\"); };" };
  { source = "code-mode-host/tests/grpc.rs"; line = 1679; end_line = 1681;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [FunctionCallOutputContentItem::InputText { text }] = \
      content_items.as_slice() else { panic!(\"unexpected catalog ou\
      tput: {content_items:?}\"); };" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 245; end_line = 247;
    pattern_kind = "struct"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { error_text, .. } = actual e\
      lse { anyhow::bail!(\"session did not finish\"); };" };
  { source = "code-mode-host/tests/grpc/admission_tests.rs"; line = 345; end_line = 347;
    pattern_kind = "struct"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { cell_id, .. } = &actual els\
      e { anyhow::bail!(\"execution did not finish\"); };" };
  { source = "code-mode-host/tests/grpc/session_recovery_tests.rs"; line = 357; end_line = 365;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { cell_id, content_items, err\
      or_text: Some(diagnostic), .. } = response else { panic!(\"exp\
      ected a script failure\"); };" };
  { source = "code-mode-host/tests/grpc_timing.rs"; line = 168; end_line = 170;
    pattern_kind = "struct"; divergence_kind = "bail";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { error_text, .. } = response \
      else { anyhow::bail!(\"expected completed execution\"); };" };
  { source = "code-mode-host/tests/settled.rs"; line = 99; end_line = 101;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let RuntimeResponse::Yielded { content_items, .. } = resp\
      onse else { panic!(\"cell completed before the slow tool was r\
      eleased: {response:?}\"); };" };
  { source = "code-mode-host/tests/settled.rs"; line = 103; end_line = 105;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let FunctionCallOutputContentItem::InputText { text } = i\
      tem else { panic!(\"unexpected output: {item:?}\"); };" };
  { source = "code-mode-host/tests/settled.rs"; line = 111; end_line = 124;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let WaitOutcome::LiveCell(next) = session .wait( WaitRequ\
      est { cell_id: cell_id.clone(), yield_time_ms: 10, max_output_\
      tokens: None, }, None, ) .await .expect(\"wait for partial res\
      ults\") else { panic!(\"cell disappeared while the slow tool w\
      as pending\"); };" };
  { source = "code-mode-host/tests/stdio.rs"; line = 947; end_line = 954;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text: \
      Some(error), .. } = response else { panic!(\"expected complete\
      d error within the gRPC message limit\"); };" };
  { source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs"; line = 85; end_line = 87;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeCommand::ToolError { id, error_text } = comman\
      d else { panic!(\"expected a tool error command\"); };" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 506; end_line = 508;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "block-head"; terminator = "semicolon";
    text = "let CellEvent::Yielded { content_items } = event else { u\
      nreachable!(\"yield delivery returned a different event\"); };" };
  { source = "code-mode-runtime/src/cell_actor/mod.rs"; line = 525; end_line = 531;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "block-head"; terminator = "semicolon";
    text = "let CellEvent::Pending { content_items, pending_tool_call\
      _ids: returned_ids, } = event else { unreachable!(\"pending de\
      livery returned a different event\"); };" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 190; end_line = 192;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let RuntimeEventSender::Bounded(tx) = &harness.event_tx e\
      lse { panic!(\"server runtime must use a bounded sender\"); };" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 744; end_line = 746;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CellEvent::Yielded { content_items } = rx.try_recv().\
      unwrap().unwrap() else { panic!(\"expected a yield\"); };" };
  { source = "code-mode-runtime/src/cell_actor/tests.rs"; line = 751; end_line = 758;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [ OutputItem::InputImage { image_url, .. }, OutputIte\
      m::InputText { text: notice }, OutputItem::InputText { text }, \
      ] = items.as_slice() else { panic!(\"expected image, omission \
      notice, and subsequent text\"); };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 131; end_line = 133;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let OutputItem::InputText { text: retained } = &mut outpu\
      t.items[item_index] else { unreachable!(\"a split suffix follo\
      ws its text prefix\"); };" };
  { source = "code-mode-runtime/src/output/output_collection.rs"; line = 456; end_line = 458;
    pattern_kind = "ctor"; divergence_kind = "unreachable";
    context = "block-head"; terminator = "semicolon";
    text = "let Retention::HeadTail(output) = &mut self.state else { \
      unreachable!(\"an oversized error must enter head/tail retenti\
      on\"); };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 59; end_line = 61;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [gap] = snapshot.gaps.as_slice() else { panic!(\"expe\
      cted one item-limit gap\") };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 109; end_line = 111;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let Retention::HeadTail(split) = &output.state else { pan\
      ic!(\"expected truncated output\") };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 124; end_line = 126;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [gap] = snapshot.gaps.as_slice() else { panic!(\"expe\
      cted one split\") };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 151; end_line = 153;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [gap] = snapshot.gaps.as_slice() else { panic!(\"expe\
      cted one middle gap\") };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 170; end_line = 172;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [gap] = snapshot.gaps.as_slice() else { panic!(\"expe\
      cted one rejected image\") };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 214; end_line = 216;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [gap] = snapshot.gaps.as_slice() else { panic!(\"expe\
      cted one omitted byte\") };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 248; end_line = 250;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [OutputItem::InputImage { image_url, .. }] = snapshot\
      .items.as_slice() else { panic!(\"expected the original image\
      \") };" };
  { source = "code-mode-runtime/src/output/output_collection_tests.rs"; line = 291; end_line = 293;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [before, after] = snapshot.gaps.as_slice() else { pan\
      ic!(\"expected gaps around the image\") };" };
  { source = "code-mode-runtime/src/output/output_render.rs"; line = 163; end_line = 165;
    pattern_kind = "struct"; divergence_kind = "unreachable";
    context = "block-head"; terminator = "semicolon";
    text = "let OutputItem::InputText { text } = &mut formatted[index\
      ] else { unreachable!(\"only text has an inner byte position\"\
      ); };" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 176; end_line = 178;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [Item::InputText { text: prefix }, notice, suffix] = \
      rendered.as_slice() else { panic!(\"expected a split\") };" };
  { source = "code-mode-runtime/src/output/output_render_tests.rs"; line = 262; end_line = 275;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-close-brace"; terminator = "semicolon";
    text = "let [ first, Item::InputText { text: left }, between, Ite\
      m::InputText { text: right }, last, preserved, tail @ .., ] = \
      rendered.as_slice() else { panic!( \"expected three notices ar\
      ound split text, neighbor={neighbor:?}, budget={budget}\" ) };" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 13; end_line = 15;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeEventSender::Bounded(raw) = tx.clone() else { \
      panic!(\"expected bounded sender\"); };" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 48; end_line = 50;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeEvent::ContentItem(item) = event else { panic!\
      (\"expected raw content\"); };" };
  { source = "code-mode-runtime/src/runtime/event_channel_tests.rs"; line = 89; end_line = 91;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeEventSender::Bounded(tx) = tx else { panic!(\"\
      expected bounded sender\"); };" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 457; end_line = 459;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeEvent::Result { error_text, .. } = result_even\
      t else { panic!(\"expected runtime result after termination\")\
      ; };" };
  { source = "code-mode-runtime/src/runtime/mod.rs"; line = 521; end_line = 523;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeEvent::ContentItem(OutputItem::InputText { tex\
      t }) = content_event else { panic!(\"expected resumed runtime \
      output\"); };" };
  { source = "code-mode-runtime/src/runtime/value.rs"; line = 83; end_line = 87;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let OutputItem::InputImage { image_url, detail } = parse_\
      mcp_media_block(scope, value, \"image\", IMAGE_HELPER_EXPECTS_\
      MESSAGE)? else { return Err(IMAGE_HELPER_EXPECTS_MESSAGE.to_st\
      ring()); };" };
  { source = "code-mode-runtime/src/service_audio_tests.rs"; line = 204; end_line = 211;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text, \
      .. } = response else { panic!(\"expected completed cell\"); };" };
  { source = "code-mode-runtime/src/service_contract_tests.rs"; line = 411; end_line = 413;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, .. } = respo\
      nse else { panic!(\"expected stored-value probe to complete\")\
      ; };" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 65; end_line = 72;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text, \
      .. } = response else { panic!(\"expected completed cell\"); };" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 104; end_line = 111;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Yielded { cell_id, content_items, .. \
      } = response else { panic!(\"expected yielded cell\"); };" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 140; end_line = 147;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let WaitOutcome::LiveCell(RuntimeResponse::Result { conte\
      nt_items, error_text, .. }) = response else { panic!(\"expecte\
      d completed cell\"); };" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 167; end_line = 174;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text, \
      .. } = response else { panic!(\"expected completed cell\"); };" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 208; end_line = 215;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Yielded { cell_id, content_items, .. \
      } = response else { panic!(\"expected yielded cell\"); };" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 241; end_line = 248;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text, \
      .. } = response else { panic!(\"expected failed cell\"); };" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 297; end_line = 299;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Yielded { cell_id, .. } = response e\
      lse { panic!(\"expected yield before error\"); };" };
  { source = "code-mode-runtime/src/service_output_collection_tests.rs"; line = 300; end_line = 317;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let WaitOutcome::LiveCell(RuntimeResponse::Result { conte\
      nt_items, error_text, .. }) = session .wait( WaitRequest { cel\
      l_id, yield_time_ms: 60_000, max_output_tokens: Some(max_outpu\
      t_tokens), }, None, ) .await .unwrap() else { panic!(\"expecte\
      d completed cell\"); };" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1049; end_line = 1056;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text, \
      .. } = response else { panic!(\"unexpected response: {response\
      :?}\"); };" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1448; end_line = 1455;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text: \
      None, .. } = response else { panic!(\"catalog lookup failed: {\
      response:?}\"); };" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1501; end_line = 1508;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text: \
      None, .. } = response else { panic!(\"catalog lookup failed: {\
      response:?}\"); };" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1533; end_line = 1540;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text: \
      None, .. } = response else { panic!(\"global scope inspection \
      failed unexpectedly: {response:?}\"); };" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1541; end_line = 1543;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [FunctionCallOutputContentItem::InputText { text }] = \
      content_items.as_slice() else { panic!(\"global scope inspecti\
      on returned unexpected output: {content_items:?}\"); };" };
  { source = "code-mode-runtime/src/service_tests.rs"; line = 1868; end_line = 1874;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { error_text: Some(error_text\
      ), .. } = &response else { panic!(\"serialization unexpectedly \
      succeeded: {response:?}\"); };" };
  { source = "code-mode-runtime/tests/settled.rs"; line = 37; end_line = 44;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let RuntimeResponse::Result { content_items, error_text: \
      None, .. } = response else { panic!(\"unexpected cell response\
      : {response:?}\"); };" };
  { source = "code-mode-runtime/tests/settled.rs"; line = 48; end_line = 50;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "block-head"; terminator = "semicolon";
    text = "let FunctionCallOutputContentItem::InputText { text } = i\
      tem else { panic!(\"unexpected output: {item:?}\"); };" };
  { source = "code-mode-runtime/tests/settled.rs"; line = 242; end_line = 244;
    pattern_kind = "struct"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let ExecuteToPendingOutcome::Pending { cell_id, .. } = re\
      sponse else { panic!(\"expected pending helper: {response:?}\"\
      ); };" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 83; end_line = 85;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackAdmission::Active(_, actual, _) = state.admit\
      _invocation(&call).unwrap() else { panic!(\"callback should be \
      admitted before the execute response\"); };" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 89; end_line = 92;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackAdmission::Active(_, actual, _) = state.admit\
      _notification(&notice).unwrap() else { panic!(\"notification s\
      hould be admitted before the execute response\"); };" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 110; end_line = 112;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackAdmission::Active(first_cancellation, ..) = f\
      irst else { panic!(\"first callback was not admitted\"); };" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 113; end_line = 118;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackAdmission::Active(notification_cancellation, \
      ..) = state .admit_notification(&notification(\"execution\", 1\
      )) .expect(\"admit notification\") else { panic!(\"notificatio\
      n was not admitted\"); };" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 267; end_line = 272;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackAdmission::Active(invocation, ..) = state .ad\
      mit_invocation(&tool_call(\"execution\", 1)) .expect(\"admit c\
      allback before execution starts\") else { panic!(\"invocation \
      was not admitted\"); };" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 312; end_line = 317;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackAdmission::Active(cancellation, ..) = state .\
      admit_invocation(&invocation) .expect(\"accept invocation\") e\
      lse { panic!(\"invocation was not admitted\"); };" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 532; end_line = 537;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackAdmission::Active(cancellation, ..) = state .\
      admit_notification(&notification(\"execution\", 1)) .expect(\"\
      admit notification\") else { panic!(\"notification was not adm\
      itted\"); };" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 554; end_line = 559;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackAdmission::Active(cancellation, ..) = state .\
      admit_invocation(&tool_call(\"execution\", 1)) .expect(\"accep\
      t invocation\") else { panic!(\"invocation was not admitted\")\
      ; };" };
  { source = "code-mode/src/grpc_session/state_tests.rs"; line = 560; end_line = 565;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let CallbackAdmission::Active(notification_cancellation, \
      ..) = state .admit_notification(&notification(\"execution\", 1\
      )) .expect(\"admit notification\") else { panic!(\"notificatio\
      n was not admitted\"); };" };
  { source = "ext/goal/tests/steering.rs"; line = 47; end_line = 49;
    pattern_kind = "ctor"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let TurnInput::ResponseItem(ResponseItem::Message { conte\
      nt, .. }) = request.input else { panic!(\"expected goal contin\
      uation message\"); };" };
  { source = "ext/goal/tests/steering.rs"; line = 50; end_line = 52;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [ContentItem::InputText { text }] = content.as_slice(\
      ) else { panic!(\"expected goal continuation text\"); };" };
  { source = "file-search/src/lib_tests.rs"; line = 116; end_line = 118;
    pattern_kind = "slice"; divergence_kind = "panic";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [matched] = result.matches.as_slice() else { panic!(\
      \"expected one match for {query}\"); };" };
  { source = "file-search/src/snapshot.rs"; line = 168; end_line = 170;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let Utf32String::Ascii(path) = &item.matcher_columns[0] e\
      lse { return None; };" };
  { source = "file-system/src/lib.rs"; line = 561; end_line = 567;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ExecPermissionProfile::Managed { file_system: ExecMan\
      agedFileSystemPermissions::Restricted { entries, .. }, .. } = \
      &self.permissions else { return false; };" };
  { source = "git-utils/src/info.rs"; line = 237; end_line = 239;
    pattern_kind = "slice"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [owner, repo, ..] = components.as_slice() else { retu\
      rn None; };" };
  { source = "git-utils/src/trust.rs"; line = 23; end_line = 25;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let TrustPath::Native(root) = find_checkout(fs, TrustPath\
      ::Native(dir.clone())).await? else { return None; };" };
  { source = "shell-command/src/bash.rs"; line = 104; end_line = 106;
    pattern_kind = "slice"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let [shell, flag, script] = command else { return None; }\
      ;" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 316; end_line = 318;
    pattern_kind = "slice"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [literal] = decoded.as_slice() else { return None; };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 419; end_line = 421;
    pattern_kind = "slice"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [word] = decoded.as_slice() else { return None; };" };
  { source = "shell-command/src/shell_snapshot_literals.rs"; line = 522; end_line = 524;
    pattern_kind = "slice"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let [word] = words.as_slice() else { return None; };" };
  { source = "tools/src/indirect_namespace_prefixes.rs"; line = 184; end_line = 186;
    pattern_kind = "ctor"; divergence_kind = "continue";
    context = "block-head"; terminator = "semicolon";
    text = "let LoadableToolSpec::Namespace(namespace) = spec else { \
      continue; };" };
  { source = "tools/src/indirect_namespace_prefixes_tests.rs"; line = 129; end_line = 131;
    pattern_kind = "ctor"; divergence_kind = "unreachable";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let LoadableToolSpec::Namespace(namespace) = &mut expecte\
      d[0] else { unreachable!() };" };
  { source = "tools/src/json_schema.rs"; line = 287; end_line = 289;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let JsonValue::Object(map) = value else { return; };" };
  { source = "tools/src/json_schema.rs"; line = 385; end_line = 387;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let JsonValue::Object(map) = value else { return None; };" };
  { source = "tools/src/json_schema/compaction.rs"; line = 75; end_line = 77;
    pattern_kind = "ctor"; divergence_kind = "return";
    context = "after-semicolon"; terminator = "semicolon";
    text = "let JsonValue::Object(map) = value else { return; };" };
  { source = "tools/src/response_history.rs"; line = 44; end_line = 46;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ResponseItem::Message { role, content, .. } = item el\
      se { return true; };" };
  { source = "tools/src/response_history.rs"; line = 52; end_line = 54;
    pattern_kind = "struct"; divergence_kind = "return";
    context = "block-head"; terminator = "semicolon";
    text = "let ContentItem::OutputText { text, .. } = content_item e\
      lse { return true; };" };
]
