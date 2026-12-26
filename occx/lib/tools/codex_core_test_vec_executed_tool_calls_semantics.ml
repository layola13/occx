(* Completeness deepening round 86 (2026-12-26, tools
   line): body-level core executed-tool-calls/code-mode test-file [vec!] macro
   invocations -- 64 occurrences in this module
   (see codex_body_test_vec_semantics for the census
   definition, the 64,250 primary-lens total and the
   shared semantic core).  Each occurrence is a record
   of source, line, end_line, element_count, form
   ([empty] / [list] / [repeat]), context, reference
   and invocation text verbatim with whitespace
   outside string literals collapsed (comments dropped
   where collapsing would let them swallow code), in
   source order.  Elements evaluate left to right
   exactly as written and the vector holds exactly
   those values in that order: a fallible element
   propagates before any later element runs, the
   repeat form clones its value the written number
   of times, and the empty form is an empty vector,
   never a defaulted expected tool list, catalog page
   or plugin path.  ococ overlap: OCaml list literals
   have no Rust [vec!] repeat / move semantics to
   reuse; registered only, no replacement.  *)

open Codex_body_test_vec_semantics

let bodied_occurrences = 64

let all_occurrences : test_vec list =
  [
    { source = "core/src/tools/code_mode/delegate_tests.rs"; line = 301;
      end_line = 301; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![next.clone()]" };
    { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 64;
      end_line = 68; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ namespace(\"First\", \"Read\", 0..1), namespace(\"\
      Second\", \"Write\", 1..2), namespace(\"First\", \"List\
      \", 2..3), ]" };
    { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 106;
      end_line = 109; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ namespace(&instructions, \"\", 0..1), namespace(&i\
      nstructions, \"Read\", 1..1418), ]" };
    { source = "core/src/tools/code_mode/execute_handler_tests.rs"; line = 143;
      end_line = 145; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text: \"\
      [true,1417]\".into(), }]" };
    { source = "core/src/tools/code_mode/output_tests.rs"; line = 10;
      end_line = 21; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ FunctionCallOutputContentItem::InputText { text: \
      \"result\".to_string(), }, FunctionCallOutputContentItem\
      ::InputImage { image: ImageReference::Inline { image_url\
      : Arc::from(\"data:image/png;base64,image\"), }, detail:\
       None, }, FunctionCallOutputContentItem::inline_audio(\"\
      data:audio/wav;base64,audio\".to_string()), ]" };
    { source = "core/src/tools/code_mode/output_tests.rs"; line = 44;
      end_line = 46; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![FunctionCallOutputContentItem::InputText { text: fo\
      rmat!(\"Script failed\\n{expected_timing}\\nOutput:\\n\"\
      ), }]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 164;
      end_line = 164; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![expected]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 222;
      end_line = 222; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(\"exec\"), exec.clone()]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 249;
      end_line = 249; element_count = 1;
      form = "list"; context = "field";
      reference = false;
      text = "vec![json!({\"type\": \"function\", \"name\": \"existing\
      _tool\"})]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 252;
      end_line = 255; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ExecutedToolCall::new( \"exec_command\".into(), jso\
      n!({\"cmd\": \"pwd\"}), )]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 260;
      end_line = 260; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![unbound]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 261;
      end_line = 264; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ExecutedToolCall::new( \"tool_search\".into(), json\
      !({\"query\": \"tools\"}), )]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 387;
      end_line = 387; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(\"exec\"), exec_output(\"exec\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 397;
      end_line = 397; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 448;
      end_line = 448; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![direct, exec_input(\"exec\"), ordinary_code.clone()\
      ]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 504;
      end_line = 504; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![direct.clone()]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 541;
      end_line = 541; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![direct.clone(), exec_input(\"old\"), exec_output(\"\
      old\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 543;
      end_line = 543; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![direct, exec_input(\"old\"), exec_output(\"old\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 559;
      end_line = 559; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(\"exec\"), exec_output(\"exec\"), direct\
      .clone()]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 562;
      end_line = 562; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 564;
      end_line = 564; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![exec_input(\"exec\"), expected, direct]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 584;
      end_line = 584; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call.clone()]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 605;
      end_line = 605; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![resource_only_call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 645;
      end_line = 648; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ExecutedToolCall::new( \"test_tool\".to_string(), j\
      son!({\"argument\": \"kept\"}), )]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 806;
      end_line = 806; element_count = 1;
      form = "list"; context = "call-argument";
      reference = true;
      text = "vec![expected]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 853;
      end_line = 853; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(&origin), exec_output(&origin)]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 860;
      end_line = 860; element_count = 1;
      form = "list"; context = "call-argument";
      reference = true;
      text = "vec![nested]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1050;
      end_line = 1050; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(\"exec\"), exec_output(\"exec\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1077;
      end_line = 1077; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(\"exec\"), exec_output(\"exec\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1102;
      end_line = 1107; element_count = 4;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![ exec_input(\"busy-exec\"), exec_output(\"busy-exec\
      \"), wait_input(\"busy-wait\", &busy_cell), output(\"bus\
      y-wait\"), ]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1211;
      end_line = 1211; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![delayed_call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1217;
      end_line = 1217; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1259;
      end_line = 1269; element_count = 3;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![ RolloutItem::SessionMeta(Box::new(SessionMetaLine \
      { meta: SessionMeta { history_mode: ThreadHistoryMode::P\
      aginated, ..SessionMeta::default() }, git: None, })), Ro\
      lloutItem::ResponseItem(exec_input(\"old-exec\").into())\
      , RolloutItem::ResponseItem(exec_output(\"old-exec\").in\
      to()), ]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1288;
      end_line = 1288; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1300;
      end_line = 1302; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![RolloutItem::ResponseItem( exec_input(\"old-exec\")\
      .into(), )]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1312;
      end_line = 1312; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1334;
      end_line = 1334; element_count = 1;
      form = "list"; context = "match-arm";
      reference = false;
      text = "vec![exec_output(\"exec\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1335;
      end_line = 1335; element_count = 2;
      form = "list"; context = "match-arm";
      reference = false;
      text = "vec![exec_input(\"exec\"), exec_output(\"exec\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1338;
      end_line = 1341; element_count = 2;
      form = "list"; context = "statement";
      reference = false;
      text = "vec![ wait_input(\"first-wait\", &CellId::new(\"other-ru\
      ntime\".to_string())), output(\"first-wait\"), ]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1344;
      end_line = 1344; element_count = 2;
      form = "list"; context = "match-arm";
      reference = false;
      text = "vec![exec_input(\"exec\"), output(\"exec\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1354;
      end_line = 1354; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1479;
      end_line = 1479; element_count = 1;
      form = "list"; context = "call-argument";
      reference = true;
      text = "vec![ExecutedToolCall::new(\"nested_tool\".to_string(), \
      arguments)]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1639;
      end_line = 1639; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![expected_call, call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1699;
      end_line = 1699; element_count = 2;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![first, second]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1728;
      end_line = 1728; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(\"exec\"), exec_output(\"exec\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1754;
      end_line = 1754; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1756;
      end_line = 1756; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![later_call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1786;
      end_line = 1786; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(\"exec\"), exec_output(\"exec\")]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1797;
      end_line = 1797; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1822;
      end_line = 1822; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(\"old-exec\"), exec_output(\"old-exec\")\
      ]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1850;
      end_line = 1850; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1891;
      end_line = 1891; element_count = 2;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![exec_input(\"old-exec\"), exec_output(\"old-exec\")\
      ]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1902;
      end_line = 1902; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![old_call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 1905;
      end_line = 1905; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![new_call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2059;
      end_line = 2059; element_count = 3;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![history[0].clone(), history[1].clone(), history[1].\
      clone()]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2116;
      end_line = 2116; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls/request_metadata_tests.rs"; line = 2161;
      end_line = 2161; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 48;
      end_line = 48; element_count = 1;
      form = "list"; context = "call-argument";
      reference = true;
      text = "vec![call]" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 78;
      end_line = 78; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![old.clone()]" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 89;
      end_line = 89; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![current.clone()]" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 99;
      end_line = 99; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![old]" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 106;
      end_line = 106; element_count = 1;
      form = "list"; context = "binding-or-assignment";
      reference = false;
      text = "vec![current]" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 404;
      end_line = 404; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![call.clone()]" };
    { source = "core/src/tools/executed_tool_calls_direct_tests.rs"; line = 414;
      end_line = 414; element_count = 1;
      form = "list"; context = "call-argument";
      reference = false;
      text = "vec![omitted]" };
  ]
