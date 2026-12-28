(* codex history cell activity mcp checks: body transcription.
   Upstream: history_cell base 2, computer_activity 5, dynamic 2, mcp 13, messages 16, patches 6, plans 2, request_user_input 1, search 4
   at 52baeae (51 declarations), as ordered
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

(* ---- src/history_cell/base_tests.rs ---- *)

(* src/history_cell/base_tests.rs:8 *)
let prefixed_wrapping_retains_one_source_line_across_widths_and_gutters () =
  scenario
    [ Setup "let source = \" let result = compute(alpha, beta, gamma); \
      print(result);\";";
      Setup "let styled = Line::from(vec![ \" let result = \".into(), \
      \"compute\".red().bold(), \"(alpha, beta, gamma); \
      print(result);\".into(), ]) .cyan() .italic();";
      Setup "let cell = PrefixedWrappedHistoryCell::new(styled, \"✔ \
      \".green(), \" \");";
      Check "for width in [16, 24, 48] { let lines = \
      cell.transcript_hyperlink_lines(width); let first = lines \
      .first() .expect(\"wrapped source\") .source .as_ref() \
      .expect(\"source range\"); assert_eq!(first.text.as_ref(), \
      source); assert_eq!( first.st..." ]

(* src/history_cell/base_tests.rs:77 *)
let prefixed_wrapping_keeps_hard_lines_distinct_even_when_their_text_repeats () =
  scenario
    [ Setup "let cell = PrefixedWrappedHistoryCell::new( Text::from(vec![ \
      Line::from(\"repeated text\"), Line::from(\"repeated text\"), \
      ]), \"✔ \", \" \", );";
      Setup "let lines = cell.transcript_hyperlink_lines(/*width*/ 40);";
      Setup "let first = lines[0].source.as_ref().expect(\"first source\");";
      Setup "let second = lines[1].source.as_ref().expect(\"second \
      source\");";
      Check "assert_eq!( (first.text.as_ref(), second.text.as_ref()), \
      (\"repeated text\", \"repeated text\") );";
      Check "assert!(!Arc::ptr_eq(&first.text, &second.text));";
      Check "assert!(cell.display_hyperlink_lines(/*width*/ 0).is_empty());" ]

(* ---- src/history_cell/computer_activity_tests.rs ---- *)

(* src/history_cell/computer_activity_tests.rs:37 *)
let prepending_completed_history_preserves_the_pending_call_clock () =
  scenario
    [ Setup "let mut older = ComputerActivityCell::default();";
      Act "older.complete( call(\"older\", \"Read the page\"), \
      Duration::ZERO, result(\"read\"), );";
      Setup "let mut live = ComputerActivityCell::default();";
      Act "live.start(call(\"pending\", \"Inspect selection\"));";
      Setup "let start_time = live.group.calls[0].start_time;";
      Act "live.prepend(older);";
      Check "assert_eq!( ( live.call_ids().collect::<Vec<_>>(), \
      live.group.calls[1].start_time, live.is_active() ), \
      (vec![\"older\", \"pending\"], start_time, true), );";
      Act "live.complete( call(\"pending\", \"Inspect selection\"), \
      Duration::ZERO, result(\"inspected\"), );";
      Check "assert_eq!( (live.call_ids().collect::<Vec<_>>(), \
      live.is_active()), (vec![\"older\", \"pending\"], false), );" ]

(* src/history_cell/computer_activity_tests.rs:69 *)
let computer_activity_active_and_interrupted () =
  scenario
    [ Setup "let mut cell = ComputerActivityCell::default();";
      Act "cell.complete(call(\"1\", \"Opened Chrome\"), Duration::ZERO, \
      result(\"ready\"));";
      Act "cell.start(call(\"2\", \"Load the terminal\"));";
      Act "cell.start(call(\"2\", \"Duplicate start\"));";
      Snapshot "insta::assert_snapshot!(\"computer_activity_active\", \
      render(&cell, /*width*/ 80));";
      Act "cell.mark_failed();";
      Snapshot "insta::assert_snapshot!(\"computer_activity_interrupted\", \
      render(&cell, /*width*/ 80));";
      Check "assert_eq!( cell.group .calls .iter() \
      .map(McpToolCallCell::success) .collect::<Vec<_>>(), \
      vec![Some(true), Some(false)] );" ]

(* src/history_cell/computer_activity_tests.rs:88 *)
let computer_activity_prioritizes_errors_and_images_without_reordering () =
  scenario
    [ Setup "let mut cell = ComputerActivityCell::default();";
      Act "cell.complete( call(\"1\", \"Open browser\"), Duration::ZERO, \
      Err(\"No browser is available\\n\\n## Computer Use\\nFull tool \
      documentation\".to_string()), );";
      Act "cell.complete( call(\"2\", \"Connect to Chrome\"), \
      Duration::ZERO, result(\"connected\"), );";
      Act "cell.complete( call(\"3\", \"Reproduce the clear-command \
      bug\"), Duration::ZERO, result(\"reproduced\"), );";
      Setup "let mut image = result(\"screenshot metadata\").unwrap();";
      Act "image.content.push(json!({\"type\": \"image\", \"mimeType\": \
      \"image/png\", \"data\": \
      \"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==\"}));";
      Act "cell.complete( call(\"4\", \"Capture the reproduced bug\"), \
      Duration::ZERO, Ok(image), );";
      Act "cell.complete( call(\"5\", \"Check the final page\"), \
      Duration::ZERO, result(\"checked\"), );";
      Snapshot "insta::assert_snapshot!(\"computer_activity_mixed\", \
      render(&cell, /*width*/ 90));";
      Snapshot "insta::assert_snapshot!(\"computer_activity_narrow\", \
      render(&cell, /*width*/ 24));";
      Snapshot "insta::assert_snapshot!( \"computer_activity_compact\", \
      cell.compact_hyperlink_lines(/*width*/ 24) .iter() .map(|line| \
      line.line.to_string()) .collect::<Vec<_>>() .join(\"\\n\") );";
      Setup "let transcript = cell .transcript_lines(/*width*/ 100) .iter() \
      .map(|line| line.to_string().trim_end().to_owned()) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"computer_activity_expanded\", \
      transcript);";
      Check "assert!(transcript.contains(\"Full tool documentation\"));";
      Check "assert_eq!( cell.raw_lines(), \
      plain_lines(cell.transcript_lines(u16::MAX)) );";
      Check "assert!( cell.display_lines(/*width*/ 24) .iter() .all(|line| \
      line.width() <= 24) );" ]

(* src/history_cell/computer_activity_tests.rs:147 *)
let computer_activity_completed_and_transport_errors_keep_full_details () =
  scenario
    [ Setup "let mut cell = ComputerActivityCell::default();";
      Act "cell.complete( call(\"1\", \"Inspect page\"), Duration::ZERO, \
      result(\"A successful result with details\"), );";
      Act "cell.complete(call(\"2\", \"Reload page\"), Duration::ZERO, \
      result(\"Loaded\"));";
      Snapshot "insta::assert_snapshot!(\"computer_activity_success\", \
      render(&cell, /*width*/ 80));";
      Setup "let mut failure = result(\"Browser state changed\\nRe-query \
      the browser before continuing\").unwrap();";
      Act "failure.is_error = Some(true);";
      Act "cell.complete( call(\"3\", \"Inspect refreshed page\"), \
      Duration::ZERO, Ok(failure), );";
      Snapshot "insta::assert_snapshot!( \"computer_activity_failed_result\", \
      render(&cell, /*width*/ 90) );";
      Act "cell.mark_failed();";
      Check "assert_eq!( cell.group .calls .iter() \
      .map(McpToolCallCell::success) .collect::<Vec<_>>(), \
      vec![Some(true), Some(true), Some(false)] );" ]

(* src/history_cell/computer_activity_tests.rs:180 *)
let computer_activity_preview_handles_unicode_and_long_diagnostics () =
  scenario
    [ Check "assert_eq!(preview(\" 你好\\nworld \", /*width*/ 6), \"你好 …\");";
      Setup "let mut cell = ComputerActivityCell::default();";
      Act "cell.complete( call(\"1\", \"检查浏览器\"), Duration::ZERO, \
      Err(\"diagnostic \".repeat(200)), );";
      Snapshot "insta::assert_snapshot!(\"computer_activity_unicode\", \
      render(&cell, /*width*/ 24));";
      Check "assert!( cell.display_lines(/*width*/ 24) .iter() .all(|line| \
      line.width() <= 24) );";
      Check "assert!(cell.transcript_lines(/*width*/ 100).len() > 20);" ]

(* ---- src/history_cell/dynamic_tests.rs ---- *)

(* src/history_cell/dynamic_tests.rs:29 *)
let dynamic_status_and_output_match_persisted_presentations () =
  scenario
    [ Setup "let cwd = test_path_buf(\"/workspace\").abs();";
      Setup "let mut snapshots = Vec::new();";
      Snapshot "for (label, status, output) in [ (\"pending\", \
      DynamicToolCallStatus::InProgress, None), ( \"success\", \
      DynamicToolCallStatus::Completed, Some(\"Found the \
      definition\"), ), ( \"failure\", \
      DynamicToolCallStatus::Failed, Some(\"Permission denied\"),...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/history_cell/dynamic_tests.rs:80 *)
let dynamic_preview_reports_hidden_lines_and_retains_full_output () =
  scenario
    [ Setup "let mut snapshots = Vec::new();";
      Snapshot "for count in [3, 4] { let output = (1..=count) .map(|index| \
      format!(\"Result line {index}: retained content\")) \
      .collect::<Vec<_>>() .join(\"\\n\"); let cell = \
      DynamicToolCallCell::from_item(item(DynamicToolCallStatus::Completed, \
      Some(&output...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* ---- src/history_cell/mcp_tests.rs ---- *)

(* src/history_cell/mcp_tests.rs:12 *)
let mcp_inventory_connection_states () =
  scenario
    [ Act "use McpServerConnectionStatus as Status;";
      Setup "let mut statuses = [ (\"unknown\", None), (\"starting\", \
      Some(Status::Starting)), (\"failed\", Some(Status::Failed)), \
      (\"disabled\", Some(Status::Disabled)), (\"deferred\", \
      Some(Status::NotStarted)), (\"connected-empty\", \
      Some(Status::Connected)), (...";
      Act "for environment in [\"env-a\", \"env-b\"] { let mut status = \
      statuses[0].clone(); status.name = \"notes\".to_string(); \
      status.environment_id = Some(environment.to_string()); \
      statuses.push(status); }";
      Setup "let cell = new_mcp_tools_output_from_statuses(&statuses, \
      McpServerStatusDetail::ToolsAndAuthOnly);";
      Setup "let rendered = cell .display_lines(/*width*/ 100) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(rendered);";
      Check "for (name, expected) in [ (\"auth\", \
      status_style(StatusTone::Attention)), (\"cancelled\", \
      Style::default().dim()), (\"connected-empty\", \
      status_style(StatusTone::Success)), (\"deferred\", \
      Style::default().dim()), (\"disabled\", Style::default().d..." ]

(* src/history_cell/mcp_tests.rs:81 *)
let mcp_inventory_older_app_server_authentication () =
  scenario
    [ Setup "let statuses = \
      serde_json::from_value::<Vec<McpServerStatus>>(json!([ { \
      \"name\": \"legacy-auth\", \"tools\": {}, \"resources\": [], \
      \"resourceTemplates\": [], \"authStatus\": \"notLoggedIn\" }, \
      { \"name\": \"legacy-healthy\", \"tools\": {\"lookup\": \
      {\"name\":...";
      Setup "let cell = new_mcp_tools_output_from_statuses(&statuses, \
      McpServerStatusDetail::ToolsAndAuthOnly);";
      Setup "let rendered = cell .display_lines(/*width*/ 100) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(rendered);";
      Setup "let styles = cell .lines .iter() .filter(|line| { line.spans \
      .get(1) .is_some_and(|span| statuses.iter().any(|status| \
      span.content == status.name)) }) .map(|line| \
      (line.spans[0].style, line.spans[3].style)) \
      .collect::<Vec<_>>();";
      Setup "let attention = status_style(StatusTone::Attention);";
      Setup "let neutral = Style::default().dim();";
      Check "assert_eq!( styles, vec![ (attention, attention), (neutral, \
      neutral), (neutral, neutral) ] );" ]

(* src/history_cell/mcp_tests.rs:148 *)
let mcp_preview_shares_one_limit_across_blocks_and_preserves_transcript () =
  scenario
    [ Setup "let mut cell = new_active_mcp_tool_call( \
      \"call-preview\".into(), McpInvocation { environment_id: None, \
      server: \"search\".into(), tool: \"lookup\".into(), arguments: \
      Some(json!({\"title\": \"Search query\"})), }, \
      /*animations_enabled*/ false, );";
      Act "cell.complete( Duration::ZERO, Ok(result(vec![ \
      json!({\"type\": \"text\", \"text\": \"first\\nsecond\"}), \
      json!({\"type\": \"text\", \"text\": \
      \"third\\nfourth\\nfifth\"}), ])), );";
      Check "assert_eq!(cell.tool_call_labels(), [\"Called \
      search.lookup\"]);";
      Setup "let display = cell.display_lines(/*width*/ 80);";
      Setup "let transcript = cell.transcript_lines(/*width*/ 80);";
      Snapshot "insta::assert_snapshot!(format!( \
      \"compact:\\n{}\\n\\nhistory:\\n{}\\n\\ntranscript:\\n{}\", \
      visible_lines(cell.compact_hyperlink_lines(/*width*/ 80)) \
      .iter() .map(ToString::to_string) .collect::<Vec<_>>() \
      .join(\"\\n\"), display .iter() .map(ToStri...";
      Check "assert_eq!( cell.raw_lines() .iter() .map(ToString::to_string) \
      .collect::<Vec<_>>(), [ \"Called \
      search.lookup({\\\"title\\\":\\\"Search query\\\"})\", \
      \"first\", \"second\", \"third\", \"fourth\", \"fifth\" ], );" ]

(* src/history_cell/mcp_tests.rs:204 *)
let code_mode_output_shares_a_row_budget_across_blocks () =
  scenario
    [ Setup "let mut cell = new_active_mcp_tool_call( \
      \"browser-call\".to_string(), McpInvocation { environment_id: \
      None, server: \"node_repl\".to_string(), tool: \
      \"js\".to_string(), arguments: Some(json!({\"title\": \
      \"Inspect page\", \"code\": \"await tab.snapsh...";
      Act "cell.complete( Duration::ZERO, Ok(result(vec![ \
      json!({\"type\": \"text\", \"text\": \"Script \
      completed\\nOutput:\\n\"}), json!({\"type\": \"text\", \
      \"text\": \"Page title\\nNavigation\\nMain content\"}), \
      json!({\"type\": \"text\", \"text\": \
      \"Button\\nLink\\nFooter\"...";
      Setup "let display = cell .display_lines(/*width*/ 40) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(display, @\" • Inspect page └ Page \
      title Navigation Main content +3 lines (⌃t to view transcript) \
      \");";
      Setup "let transcript = cell .transcript_lines(/*width*/ 100) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "assert!(transcript.contains(\"await tab.snapshot()\"));";
      Check "assert!(transcript.ends_with(\" Button\\n Link\\n Footer\"));" ]

(* src/history_cell/mcp_tests.rs:248 *)
let code_mode_output_preserves_trailing_failure_diagnostics_in_transcript () =
  scenario
    [ Setup "let mut cell = new_active_mcp_tool_call( \
      \"browser-error\".to_string(), McpInvocation { environment_id: \
      None, server: \"node_repl\".to_string(), tool: \
      \"js\".to_string(), arguments: Some(json!({\"title\": \
      \"Inspect page\"})), }, /*animations_enabl...";
      Act "cell.complete( Duration::ZERO, Ok(CallToolResult { is_error: \
      Some(true), ..result(vec![ json!({\"type\": \"text\", \
      \"text\": \"Script failed\"}), json!({\"type\": \"text\", \
      \"text\": \"Page title\\nNavigation\\nMain \
      content\\nButton\\nLink\\nFooter\"}), json...";
      Setup "let display = cell .display_lines(/*width*/ 40) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(display, @\" • Inspect page └ Script \
      failed Page title Navigation +6 lines (⌃t to view transcript) \
      \");";
      Setup "let transcript = cell .transcript_lines(/*width*/ 80) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Check "assert!(transcript.ends_with(\" Script error:\\n permission \
      denied\"));" ]

(* src/history_cell/mcp_tests.rs:293 *)
let code_mode_output_row_budget_applies_after_wrapping_and_to_errors () =
  scenario
    [ Setup "let output = format!(\"{}\\ntranscript tail\", \"Browser 页面 \
      👩‍💻\\n\".repeat(40));";
      Check "for server in [\"node_repl\", \"cua_repl\"] { for completion \
      in [ Ok(result(vec![json!({\"type\": \"text\", \"text\": \
      output})])), Ok(result(vec![json!({ \"type\": \"text\", \
      \"text\": format!(\"https://example.com/{}\\ntranscript \
      tail\", \"页面\".repeat(100)),..." ]

(* src/history_cell/mcp_tests.rs:357 *)
let projected_content_preserves_full_rendering () =
  scenario
    [ Setup "let text = \"{\\\"result\\\": [1, 2, 3], \\\"text\\\": \
      \\\"long output 🦀\\\"}\";";
      Setup "let malformed = json!({\"type\": \"image\", \"data\": PNG});";
      Setup "let invalid_metadata = json!({\"type\": \"text\", \"text\": \
      \"not a valid block\", \"annotations\": {\"priority\": \
      \"high\"}});";
      Setup "let unknown = json!({\"type\": \"future_block\", \"text\": \
      \"unknown output 🦀\"});";
      Setup "let projected = McpToolResult::new( result(vec![ \
      json!({\"type\": \"text\", \"text\": text}), json!({\"type\": \
      \"image\", \"mimeType\": \"image/png\", \"data\": PNG}), \
      json!({\"type\": \"audio\", \"mimeType\": \"audio/wav\", \
      \"data\": \"audio data\"}), json!({\"type...";
      Setup "let format_text = |text: &str| \
      format_json_compact(text).unwrap_or_else(|| text.to_owned());";
      Check "assert_eq!( projected .content .iter() \
      .map(result::McpContentBlock::render) .collect::<Vec<_>>(), \
      vec![ format_text(text), \"Returned image\".to_string(), \
      \"<audio content>\".to_string(), \"embedded resource: \
      file:///text.txt\".to_string(), \"..." ]

(* src/history_cell/mcp_tests.rs:400 *)
let projected_image_marker_still_requires_a_complete_image () =
  scenario
    [ Setup "let bytes = base64::engine::general_purpose::STANDARD \
      .decode(PNG) .expect(\"decode PNG fixture\");";
      Setup "let truncated = \
      base64::engine::general_purpose::STANDARD.encode(&bytes[..33]);";
      Setup "let invalid = json!({\"type\": \"image\", \"mimeType\": \
      \"image/png\", \"data\": truncated});";
      Setup "let valid = json!({\"type\": \"image\", \"mimeType\": \
      \"image/png\", \"data\": \
      format!(\"data:image/png;base64,{PNG}\")});";
      Setup "let projected = \
      McpToolResult::new(result(vec![invalid.clone()]), \
      McpResultKind::Standard);";
      Check "assert!(!projected.has_image);";
      Check "assert_eq!(projected.content[0].render(), \"Returned image\");";
      Setup "let projected = McpToolResult::new(result(vec![invalid, \
      valid]), McpResultKind::Standard);";
      Check "assert!(projected.has_image);" ]

(* src/history_cell/mcp_tests.rs:417 *)
let code_mode_preserves_text_fields_on_nontext_and_unknown_blocks () =
  scenario
    [ Setup "let mut cell = new_active_mcp_tool_call( \
      \"call-code-mode\".to_string(), McpInvocation { \
      environment_id: None, server: \"node_repl\".to_string(), tool: \
      \"js\".to_string(), arguments: Some(json!({\"title\": \
      \"Inspect results\"})), }, /*animations_e...";
      Setup "let unknown = json!({\"type\": \"future_block\", \"text\": \
      \"Script completed\\nOutput:\\nunknown-side output\"});";
      Setup "let tool_result = result(vec![ json!({\"type\": \"image\", \
      \"mimeType\": \"image/png\", \"data\": PNG, \"text\": \"Script \
      completed\\nOutput:\\nimage-side output\"}), unknown, ]);";
      Act "cell.complete(Duration::ZERO, Ok(tool_result.clone()));";
      Setup "let narrow = cell.display_lines(/*width*/ 16);";
      Check "assert!(narrow.iter().all(|line| line.width() <= 16));";
      Check "assert_eq!( narrow .iter() .skip(1) .take(2) \
      .map(ToString::to_string) .collect::<Vec<_>>(), vec![\" └ \
      Returned\", \" image\"], );";
      Setup "let compact = cell.compact_hyperlink_lines(/*width*/ 80);";
      Setup "let compact = visible_lines(compact) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Setup "let narrow_compact = cell.compact_hyperlink_lines(/*width*/ \
      16);";
      Check "assert!(narrow_compact.iter().all(|line| line.width() <= 16));";
      Setup "let display = cell .display_lines(/*width*/ 200) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Setup "let transcript = cell .transcript_lines(/*width*/ 200) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(format!(\"compact:\\n{compact}\\n\\nhistory:\\n{display}\\n\\ntranscript:\\n{transcript}\"), \
      @r#\" compact: • Called Inspect results └ Returned image \
      image-side output unknown-side output history: • Inspect \
      results └ Return...";
      Check "assert_eq!( cell.raw_lines(), vec![ Line::from(\"Called \
      node_repl.js({\\\"title\\\":\\\"Inspect results\\\"})\"), \
      Line::from(\"Script completed\"), Line::from(\"Output:\"), \
      Line::from(\"image-side output\"), Line::from(\"Script \
      completed\"), Line::from(\"O...";
      Setup "let mut cua_cell = new_active_mcp_tool_call( \
      \"call-cua-repl\".to_string(), McpInvocation { environment_id: \
      None, server: \"cua_repl\".to_string(), tool: \
      \"js\".to_string(), arguments: None, }, /*animations_enabled*/ \
      false, );";
      Act "cua_cell.complete(Duration::ZERO, Ok(tool_result));";
      Setup "let display = cua_cell .display_lines(/*width*/ 200) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Setup "let transcript = cua_cell .transcript_lines(/*width*/ 200) \
      .iter() .map(ToString::to_string) .collect::<Vec<_>>() \
      .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(format!(\"history:\\n{display}\\n\\ntranscript:\\n{transcript}\"), \
      @r\" history: • Called cua_repl.js └ Returned image image-side \
      output unknown-side output transcript: • Called cua_repl.js() \
      └ Returned image Script comp..." ]

(* src/history_cell/mcp_tests.rs:548 *)
let titled_image_call_keeps_error_and_full_title_when_narrow () =
  scenario
    [ Setup "let title = \"Inspect a very long screenshot title 🦀\";";
      Setup "let mut cell = new_active_mcp_tool_call( \"call\".into(), \
      McpInvocation { environment_id: None, server: \
      \"node_repl\".into(), tool: \"js\".into(), arguments: \
      Some(json!({\"title\": title})), }, /*animations_enabled*/ \
      false, );";
      Check "assert_eq!(cell.tool_call_labels(), [format!(\"Calling \
      {title}\")]);";
      Check "assert_eq!( cell.display_lines(/*width*/ 80)[0].to_string(), \
      format!(\"• {title}\") );";
      Act "cell.complete( Duration::ZERO, Ok(CallToolResult { is_error: \
      Some(true), ..result(vec![ json!({\"type\": \"text\", \
      \"text\": \"Screenshot partially failed\"}), json!({\"type\": \
      \"image\", \"mimeType\": \"image/png\", \"data\": PNG}), ]) \
      }), );";
      Setup "let lines = cell.display_lines(/*width*/ 32);";
      Check "assert!(lines[0].width() <= 32);";
      Check "assert_eq!(lines[0].spans[0].style, \"•\".red().bold().style);";
      Snapshot "insta::assert_snapshot!( lines .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\") \
      );";
      Check "assert!(cell.raw_lines()[0].to_string().contains(title));";
      Check "assert!( cell.transcript_lines(/*width*/ 200)[0] .to_string() \
      .contains(title) );";
      Act "cell.invocation.arguments = Some(json!({\"title\": \" \"}));";
      Check "assert_eq!(cell.tool_call_labels(), [\"Failed \
      node_repl.js\"]);" ]

(* src/history_cell/mcp_tests.rs:596 *)
let source_lines () =
  scenario
    [ Setup "let mut sources: Vec<Arc<str>> = Vec::new();";
      Check "for line in lines { let source = \
      line.source.as_ref().expect(\"MCP row source\"); let visible = \
      line.line.to_string(); assert_eq!( \
      &visible[source.prefix_bytes..source.prefix_bytes + \
      source.range.len()], &source.text[source.range.clone()],...";
      Act "sources .into_iter() .map(|source| source.to_string()) \
      .collect()" ]

(* src/history_cell/mcp_tests.rs:619 *)
let code_mode_transcript_preserves_long_code_and_indentation_across_wrapping () =
  scenario
    [ Setup "let code = \"const values = await tools.fetch_values({ \
      project: 'selected-project', include_details: true });\\n \
      const total = values.reduce((sum, item) => sum + item.value, \
      0);\\n\\ntext({ total, label: 'exact code output' });\";";
      Setup "let mut cell = new_active_mcp_tool_call( \
      \"call-code\".to_owned(), McpInvocation { environment_id: \
      None, server: \"node_repl\".to_owned(), tool: \
      \"js\".to_owned(), arguments: None, }, /*animations_enabled*/ \
      false, );";
      Act "cell.complete( Duration::ZERO, Ok(result(vec![json!({\"type\": \
      \"text\", \"text\": code})])), );";
      Setup "let expected = \
      code.split('\\n').map(str::to_owned).collect::<Vec<_>>();";
      Check "for width in [16, 24, 40, 80] { let lines = \
      cell.transcript_hyperlink_lines(width); let source = \
      source_lines(&lines); assert!(source.ends_with(&expected), \
      \"{source:?}\"); assert!( lines.len() > expected.len(), \"long \
      code should wrap at w..." ]

(* src/history_cell/mcp_tests.rs:648 *)
let mcp_result_preview_preserves_source_text_and_excludes_tree_gutters () =
  scenario
    [ Setup "let text = \"one long result line with repeated spaces and \
      enough content to wrap across several narrow rows\";";
      Setup "let mut cell = new_active_mcp_tool_call( \
      \"call-mcp\".to_owned(), McpInvocation { environment_id: None, \
      server: \"docs\".to_owned(), tool: \"read\".to_owned(), \
      arguments: None, }, /*animations_enabled*/ false, );";
      Act "cell.complete( Duration::ZERO, Ok(result(vec![json!({\"type\": \
      \"text\", \"text\": text})])), );";
      Check "for width in [16, 24, 40, 80] { let lines = \
      cell.display_hyperlink_lines(width); let backed = lines \
      .into_iter() .filter(|line| line.source.is_some()) \
      .collect::<Vec<_>>(); let source = source_lines(&backed); let \
      output = source .iter() ..." ]

(* ---- src/history_cell/messages_tests.rs ---- *)

(* src/history_cell/messages_tests.rs:7 *)
let typed_prompt_markdown_keeps_the_prompt_gutter_and_links () =
  scenario
    [ Setup "let message = \"**testing** _hello_ [example \
      documentation](https://example.test/docs)\\n\\n- Try the \
      command\\n\\n```sh\\necho '*literal*'\\n```\";";
      Setup "let cell = new_user_prompt(message.into(), Vec::new(), \
      Vec::new(), Vec::new());";
      Setup "let mut snapshots = Vec::new();";
      Snapshot "for width in [64, 20] { let lines = \
      cell.display_hyperlink_lines(width); assert_eq!(lines, \
      cell.transcript_hyperlink_lines(width)); \
      assert!(lines.iter().all(|line| line.width() < \
      usize::from(width))); for (text, modifier) in \
      [(\"testing\",...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/history_cell/messages_tests.rs:51 *)
let user_prompt_urls_keep_destinations_across_widths () =
  scenario
    [ Setup "let url = \
      \"https://example.test/terminal-link-wrapping/solid-octants\";";
      Setup "let placeholder = \"[Image #1]\";";
      Setup "let message = format!( \"from this site, write out the ascii \
      for solid octants 18 columns {url}\\n{placeholder} See \
      (https://example.test/a).\" );";
      Setup "let image_start = message.find(placeholder).unwrap();";
      Setup "let cell = new_user_prompt( message, vec![TextElement::new( \
      (image_start..image_start + placeholder.len()).into(), \
      Some(placeholder.to_string()), )], Vec::new(), Vec::new(), );";
      Setup "let mut snapshots = Vec::new();";
      Snapshot "for width in [120, 60, 24] { let lines = \
      cell.display_hyperlink_lines(width); let transcript = \
      cell.transcript_hyperlink_lines(width); assert_eq!( transcript \
      .into_iter() .map(HyperlinkLine::resolve_span_styles) \
      .collect::<Vec<_>>(), lin...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/history_cell/messages_tests.rs:107 *)
let local_image_only_user_message_remains_visible () =
  scenario
    [ Setup "let cell = new_user_prompt( String::new(), Vec::new(), \
      vec![PathBuf::from(\"fixture.png\")], Vec::new(), );";
      Setup "let display = cell.display_lines(/*width*/ 40);";
      Check "assert_eq!(cell.transcript_lines(/*width*/ 40), display);";
      Snapshot "insta::assert_snapshot!(ratatui::text::Text::from(display));" ]

(* src/history_cell/messages_tests.rs:121 *)
let mixed_image_labels_preserve_existing_placeholders_without_duplicates () =
  scenario
    [ Setup "let placeholder = \"[Image #2]\";";
      Setup "let cell = new_user_prompt( format!(\"{placeholder} \
      **compare** these\"), vec![TextElement::new( \
      (0..placeholder.len()).into(), Some(placeholder.to_string()), \
      )], vec![PathBuf::from(\"one.png\"), \
      PathBuf::from(\"two.png\")], vec![Arc::from(\"ht...";
      Snapshot "insta::assert_snapshot!(ratatui::text::Text::from(cell.display_lines(/*width*/ \
      40)));" ]

(* src/history_cell/messages_tests.rs:137 *)
let sanitizer_borrows_clean_text_and_removes_control_sequences () =
  scenario
    [ Check "for (text, expected) in [ (\"clean\\ttext\\n\", \
      \"clean\\ttext\\n\"), (\"\\x07before\", \"before\"), \
      (\"before\\x07\", \"before\"), (\"\\x1b[31mbefore\", \
      \"before\"), (\"before\\x1b[31m\", \"before\"), \
      (\"before\\x1b[31\", \"before\"), \
      (\"\\x1b]8;;https://example.com\\x07h...";
      Check "assert_matches!( \
      sanitize_user_text(\"before\\x1b[31mafter\\x07\".into()), \
      Cow::Owned(sanitized) => assert_eq!(sanitized, \
      \"beforeafter\") );";
      Check "assert_eq!(sanitize_user_text(\"é\\u{85}中\".into()), \"é中\");";
      Check "assert_eq!(sanitize_user_text(\"before\\x1bafter\".into()), \
      \"beforeafter\");" ]

(* src/history_cell/messages_tests.rs:171 *)
let sanitizer_preserves_owned_buffer_for_clean_and_edge_trimmed_text () =
  scenario
    [ Check "for (text, expected) in [ (\"clean\\ttext\\n\", \
      \"clean\\ttext\\n\"), (\"\\x07before\", \"before\"), \
      (\"before\\x07\", \"before\"), (\"\\x07before\\x07\", \
      \"before\"), (\"\\x1b[31mbefore\", \"before\"), \
      (\"before\\x1b[31m\", \"before\"), (\"\\x07\", \"\"), ] { let \
      owned = tex..." ]

(* src/history_cell/messages_tests.rs:194 *)
let sanitizer_preallocates_owned_multi_fragment_text () =
  scenario
    [ Setup "let text = \"before\\x1b[31mafter\\x07\".to_string();";
      Setup "let original_length = text.len();";
      Check "assert_matches!(sanitize_user_text(text.into()), \
      Cow::Owned(sanitized) => { assert_eq!(sanitized, \
      \"beforeafter\"); assert!(sanitized.capacity() >= \
      original_length, \"{} >= {}\", sanitized.capacity(), \
      original_length); })" ]

(* src/history_cell/messages_tests.rs:205 *)
let spoken_user_messages_have_a_red_chevron_without_changing_raw_text () =
  scenario
    [ Setup "let message = \" hello from voice\";";
      Setup "let spoken = new_spoken_user_prompt(message.to_string());";
      Setup "let typed = new_user_prompt(message.to_string(), Vec::new(), \
      Vec::new(), Vec::new());";
      Setup "let marker = spoken .display_hyperlink_lines(/*width*/ 40) \
      .into_iter() .flat_map(|line| line.line.spans) .find(|span| \
      span.content == \"› \") .expect(\"spoken user marker\");";
      Check "assert!( spoken .display_lines(/*width*/ 40) .iter() \
      .any(|line| line.to_string() == \"› hello from voice\") );";
      Check "assert_eq!(typed.raw_lines(), vec![Line::from(message)]);";
      Check "assert!( typed .display_lines(/*width*/ 40) .iter() \
      .any(|line| line.to_string() == \"› hello from voice\") );";
      Check "assert_eq!(marker.style.fg, Some(Color::Red));";
      Check "assert!(marker.style.add_modifier.contains(Modifier::BOLD));";
      Check "assert_eq!(spoken.raw_lines(), vec![Line::from(message)]);";
      Check "assert_eq!( spoken.display_lines_for_mode(/*width*/ 40, \
      HistoryRenderMode::Raw), vec![Line::from(message)] );";
      Check "assert!(typed.display_lines(/*width*/ 40).iter().any(|line| { \
      line.spans .iter() .any(|span| span.content == \"› \" && \
      span.style.fg != Some(Color::Red)) }));";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 40, \
      /*height*/ 3, );";
      Setup "let mut buf = Buffer::empty(area);";
      Setup "let lines = \
      crate::terminal_palette::with_test_default_colors(/*colors*/ \
      None, || { spoken.display_lines(area.width) });";
      Act "Paragraph::new(lines).render(area, &mut buf);";
      Snapshot "insta::assert_snapshot!(\"spoken_user_prompt\", \
      format!(\"{buf:?}\"));" ]

(* src/history_cell/messages_tests.rs:253 *)
let replace_cached_lines () =
  scenario
    [ Setup "let rendered_lines = cell .rendered_lines .as_ref() \
      .expect(\"ordinary markdown should be cacheable\");";
      Setup "let mut rendered_lines = \
      rendered_lines.cached.lock().expect(\"render cache lock\");";
      Setup "let (key, lines) = rendered_lines .as_mut() .expect(\"render \
      cache should be populated\");";
      Act "*lines = vec![HyperlinkLine::from(\"cached\")];";
      Act "update_key(key);" ]

(* src/history_cell/messages_tests.rs:270 *)
let finalized_markdown_reuses_rendered_transcript_lines () =
  scenario
    [ Setup "let cell = AgentMarkdownCell::new(\"finalized \
      **markdown**\".to_string(), Path::new(\"/tmp\"));";
      Setup "let width = 48;";
      Check "assert_eq!( \
      visible_lines(cell.transcript_hyperlink_lines(width)), \
      cell.display_lines(width) );";
      Act "replace_cached_lines(&cell, |_| {});";
      Check "assert_eq!( \
      visible_lines(cell.transcript_hyperlink_lines(width)), \
      vec![Line::from(\"cached\")] );" ]

(* src/history_cell/messages_tests.rs:287 *)
let finalized_assistant_file_citation_renders_as_local_path_snapshot () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let output = cwd.join(\"Quarterly \
      Report.xlsx\").display().to_string();";
      Setup "let cell = AgentMarkdownCell::new( format!( r#\"Generated \
      :codex-file-citation{{artifact_kind=\"workbook\" \
      path=\"{output}\" purpose=\"output\"}}.\"# ), &cwd, );";
      Setup "let rendered = \
      ratatui::text::Text::from(cell.display_lines(/*width*/ 80));";
      Snapshot "insta::assert_snapshot!(rendered, @\"• Generated Quarterly \
      Report.xlsx.\");" ]

(* src/history_cell/messages_tests.rs:303 *)
let finalized_markdown_cache_misses_when_width_or_render_style_changes () =
  scenario
    [ Setup "let cell = AgentMarkdownCell::new(\"finalized \
      **markdown**\".to_string(), Path::new(\"/tmp\"));";
      Setup "let width = 48;";
      Setup "let expected = cell.display_lines(width);";
      Act "replace_cached_lines(&cell, |key| key.width = \
      key.width.saturating_sub(1));";
      Check "assert_eq!(cell.display_lines(width), expected);";
      Act "replace_cached_lines(&cell, |key| { key.syntax_theme_revision \
      = key.syntax_theme_revision.wrapping_sub(1); });";
      Check "assert_eq!(cell.display_lines(width), expected);";
      Act "replace_cached_lines(&cell, |key| { key.terminal_fg = key \
      .terminal_fg .map_or(Some((1, 2, 3)), |(r, g, b)| Some((r ^ 1, \
      g, b))); });";
      Check "assert_eq!(cell.display_lines(width), expected);" ]

(* src/history_cell/messages_tests.rs:325 *)
let raw_markdown_bypasses_the_rich_render_cache () =
  scenario
    [ Setup "let source = \"finalized **markdown**\";";
      Setup "let cell = AgentMarkdownCell::new(source.to_string(), \
      Path::new(\"/tmp\"));";
      Setup "let width = 48;";
      Act "cell.display_lines(width);";
      Act "replace_cached_lines(&cell, |_| {});";
      Check "assert_eq!( cell.display_lines_for_mode(width, \
      HistoryRenderMode::Raw), vec![Line::from(source)] );" ]

(* src/history_cell/messages_tests.rs:340 *)
let visualization_directives_are_not_cached () =
  scenario
    [ Check "for markdown in [ \
      \"::codex-inline-vis{file=\\\"chart.html\\\"}\", \
      \"\\u{e200}visualize\\u{e202}{\\\"path\\\":\\\"/tmp/chart.html\\\"}\\u{e201}\", \
      ] { let cell = AgentMarkdownCell::new(markdown.to_string(), \
      Path::new(\"/tmp\")); cell.display_lines(/*width*/ ..." ]

(* src/history_cell/messages_tests.rs:354 *)
let spoken_artifacts_link_only_real_workspace_files_and_preserve_existing_urls () =
  scenario
    [ Setup "let workspace = tempfile::tempdir().expect(\"workspace\");";
      Setup "let source_directory = workspace.path().join(\"src\");";
      Act "std::fs::create_dir(&source_directory).expect(\"source \
      directory\");";
      Setup "let source_file = source_directory.join(\"lib.rs\");";
      Act "std::fs::write(&source_file, \"fn example() \
      {}\\n\").expect(\"source file\");";
      Setup "let markdown = \"中 src/lib.rs:42 and https://example.com\";";
      Setup "let spoken = \
      AgentMarkdownCell::new_spoken(markdown.to_string(), \
      workspace.path());";
      Setup "let lines = spoken.display_hyperlink_lines(/*width*/ 90);";
      Setup "let line = &lines[0];";
      Setup "let expected_destination = \
      url::Url::from_file_path(source_file.canonicalize().expect(\"canonical \
      source file\")) .expect(\"workspace file URL\") .to_string();";
      Check "assert_eq!( line.hyperlinks .iter() .map(|link| \
      (link.columns.clone(), link.destination.as_str())) \
      .collect::<Vec<_>>(), vec![ (5..18, \
      expected_destination.as_str()), (23..42, \
      \"https://example.com\"), ] );";
      Check "assert!(line.line.spans.iter().any(|span| { span.content == \
      \"src/lib.rs:42\" && \
      span.style.add_modifier.contains(Modifier::UNDERLINED) }));";
      Check "assert_eq!(spoken.raw_lines(), vec![Line::from(markdown)]);";
      Check "for width in [90, 24] { for line in \
      spoken.display_hyperlink_lines(width) { let source = \
      line.source.expect(\"spoken source\"); assert!( source \
      .styled_range(0..source.text.len()) .spans .iter() .any(|span| \
      { span.content == \"src/lib.rs:42...";
      Snapshot "insta::assert_snapshot!( format!( \"{}\\n{:?} -> \
      <workspace>/src/lib.rs\\n{:?} -> https://example.com\", \
      line.line, line.hyperlinks[0].columns, \
      line.hyperlinks[1].columns ), @r\" • 中 src/lib.rs:42 and \
      https://example.com 5..18 -> <workspace>/...";
      Setup "let ordinary = AgentMarkdownCell::new(markdown.to_string(), \
      workspace.path());";
      Check "assert_eq!( ordinary.display_hyperlink_lines(/*width*/ \
      90)[0].hyperlinks[0].destination, \"https://example.com\" );";
      Check "assert_eq!( linked.display_hyperlink_lines(/*width*/ 90)[0] \
      .hyperlinks .iter() \
      .filter_map(crate::terminal_hyperlinks::TerminalHyperlink::terminal_destination) \
      .collect::<Vec<_>>(), vec![expected], );";
      Check "assert_eq!( bare.display_hyperlink_lines(/*width*/ 40)[0] \
      .hyperlinks .len(), 1 );" ]

(* src/history_cell/messages_tests.rs:439 *)
let spoken_windows_relative_paths_keep_original_text_and_link_the_workspace_file () =
  scenario
    [ Setup "let workspace = tempfile::tempdir().expect(\"workspace\");";
      Setup "let source_directory = workspace.path().join(\"src\");";
      Act "std::fs::create_dir(&source_directory).expect(\"source \
      directory\");";
      Setup "let source_file = source_directory.join(\"lib.rs\");";
      Act "std::fs::write(&source_file, \"fn example() \
      {}\\n\").expect(\"source file\");";
      Setup "let markdown = \"Updated src\\\\lib.rs:42\";";
      Setup "let spoken = \
      AgentMarkdownCell::new_spoken(markdown.to_string(), \
      workspace.path());";
      Setup "let lines = spoken.display_hyperlink_lines(/*width*/ 80);";
      Setup "let line = &lines[0];";
      Check "assert_eq!(spoken.raw_lines(), vec![Line::from(markdown)]);";
      Check "assert_eq!(line.hyperlinks.len(), 1);";
      Check "assert_eq!(line.hyperlinks[0].columns, 10..23);";
      Check "assert_eq!( line.hyperlinks[0].destination, \
      url::Url::from_file_path(source_file.canonicalize().expect(\"canonical \
      source file\")) .expect(\"workspace file URL\") .to_string() \
      );";
      Check "assert!(line.line.spans.iter().any(|span| { span.content == \
      \"src\\\\lib.rs:42\" && \
      span.style.add_modifier.contains(Modifier::UNDERLINED) }));";
      Snapshot "insta::assert_snapshot!(line.line.to_string(), @\"• Updated \
      src\\\\lib.rs:42\");" ]

(* ---- src/history_cell/patches_tests.rs ---- *)

(* src/history_cell/patches_tests.rs:8 *)
let compact_patches_retain_full_changes_and_failure_details () =
  scenario
    [ Setup "let patch = new_patch_event( convert_patch_changes( \
      &HashMap::from([ ( PathBuf::from(\"new.txt\"), FileChange::Add \
      { content: \"one\\ntwo\\nthree\\nfour\\nfive\\n\".into(), }, \
      ), ( PathBuf::from(\"existing.txt\"), FileChange::Update { \
      unified_diff:...";
      Check "assert_eq!(patch.tool_call_labels(), [\"Edited files\"]);";
      Setup "let failure = \
      new_patch_apply_failure(\"first\\nsecond\\nthird\\nfourth \
      diagnostic\".into());";
      Setup "let missing = new_patch_apply_failure(String::new());";
      Setup "let mut snapshots = Vec::new();";
      Act "for (label, cell) in [ (\"patch\", &patch as &dyn \
      HistoryCell), (\"failure\", &failure), (\"missing \
      diagnostics\", &missing), ] { let compact = \
      visible_lines(cell.compact_hyperlink_lines(/*width*/ 40)); let \
      full = visible_lines(cell.transcript...";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\\n\"));" ]

(* src/history_cell/patches_tests.rs:51 *)
let generated_images_keep_the_label_without_linking_a_different_machine () =
  scenario
    [ Check "let saved = |wire: &str, server| { let item = \
      serde_json::from_value(serde_json::json!({ \"id\": \"image\", \
      \"status\": \"completed\", \"result\": \"\", \"savedPath\": if \
      cfg!(windows) { \"D:/work/report.png\" } else { \
      \"/work/report.png\" }, \"savedPathUr...";
      Setup "let linked = |cell: &ImageGenerationHistoryCell| { \
      cell.display_hyperlink_lines(/*width*/ 120) .iter() \
      .any(|line| !line.hyperlinks.is_empty()) };";
      Setup "let unowned = serde_json::from_value(serde_json::json!({ \
      \"id\": \"old\", \"status\": \"completed\", \"result\": \"\", \
      \"savedPath\": if cfg!(windows) { \"D:/work/report.png\" } \
      else { \"/work/report.png\" } })) .unwrap();";
      Setup "let unowned = new_image_generation_call(unowned, \
      Some(PathConvention::native()));";
      Check "assert!(!linked(&unowned));";
      Check "assert_eq!(unowned.image_path(), None);";
      Setup "let remote = saved(\"env://build/work/report.png\", \
      PathConvention::native());";
      Check "assert!(!linked(&remote));";
      Check "assert_eq!(remote.image_path(), None);";
      Setup "let (wire, server) = if cfg!(windows) { \
      (\"env://local/work/report.png\", PathConvention::Posix) } \
      else { (\"env://local/D:/work/report.png\", \
      PathConvention::Windows) };";
      Setup "let foreign = saved(wire, server);";
      Check "assert!(linked(&foreign));";
      Check "assert_eq!(foreign.image_path(), None);";
      Check "assert!(!linked(&saved(wire, PathConvention::native())));";
      Setup "let share = saved(\"env://local//server/share/a.png\", \
      PathConvention::Windows);";
      Check "assert!(!linked(&share));";
      Check "assert_eq!(share.image_path(), None);";
      Setup "let raw = saved(\"env://local/work/%FF\", \
      PathConvention::Posix);";
      Check "assert!(!linked(&raw));";
      Check "#[cfg(unix)] assert_eq!( raw.image_path() .unwrap() .as_path() \
      .as_os_str() .as_encoded_bytes(), b\"/work/\\xff\" );" ]

(* src/history_cell/patches_tests.rs:109 *)
let a_display_name_is_not_a_local_image () =
  scenario
    [ Setup "let path = LegacyAppPathString::from_string(\"/C:/a.md\");";
      Setup "let local = image_preview(Some(&path), /*owner*/ \
      None).unwrap();";
      Check "assert_eq!(reader_path(&local).as_deref(), \
      Some(\"/C:/a.md\"));";
      Check "#[cfg(unix)] assert_eq!( \
      local.to_abs_path().unwrap().as_path(), \
      Path::new(\"/C:/a.md\") );";
      Check "for wire in [ \"env://build/work/a.md\", \
      \"env://local//server/share/a.md\", \
      \"env://local/C:/NUL.txt\", ] { let owner = \
      EnvironmentPathUri::try_from(wire.to_owned()).unwrap(); let \
      cell = new_view_image_tool_call(\"view\".into(), path.clone(), \
      S..." ]

(* src/history_cell/patches_tests.rs:131 *)
let viewed_image_retains_original_path_in_details () =
  scenario
    [ Check "for path in [ \"/workspace/assets/example.png\", \
      \"c:/workspace/assets/example.png\", \
      r\"C:\\workspace\\assets\\example.png\", ] { let cell = \
      new_view_image_tool_call( \"view\".to_string(), \
      LegacyAppPathString::from_string(path), /*owner*/ None, );..." ]

(* src/history_cell/patches_tests.rs:165 *)
let viewed_image_narrow_summary () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"very-long-screenshot #5.png\");";
      Act "image::RgbaImage::new(1, 1).save(&path).unwrap();";
      Setup "let url = \
      Url::from_file_path(path.canonicalize().unwrap()).unwrap();";
      Setup "let mut cell = new_view_image_tool_call( \"view\".into(), \
      LegacyAppPathString::from_path(&path), \
      Some(&crate::test_support::local_image_uri(&path)), );";
      Act "cell.link_local_image();";
      Setup "let compact = cell.compact_hyperlink_lines(/*width*/ 32);";
      Setup "let expanded = cell.expanded_hyperlink_lines(u16::MAX);";
      Check "for row in [&compact[0], &expanded[0]] { let [link] = \
      row.hyperlinks.as_slice() else { panic!(\"expected one image \
      link\") }; assert_eq!( (link.columns.clone(), \
      link.terminal_destination()), (15..row.width(), \
      Some(url.to_string())) ); }";
      Snapshot "insta::assert_snapshot!(compact[0].line.to_string());" ]

(* src/history_cell/patches_tests.rs:191 *)
let failed_patch_keeps_diagnostics_beyond_the_legacy_preview () =
  scenario
    [ Setup "let diagnostics = (1..=12) .map(|line| format!(\"diagnostic \
      line {line}\")) .collect::<Vec<_>>() .join(\"\\n\");";
      Setup "let cell = new_patch_apply_failure(diagnostics.clone());";
      Check "assert_eq!( cell.raw_lines(), \
      std::iter::once(Line::from(\"Failed to apply patch\")) \
      .chain(diagnostics.lines().map(|line| \
      Line::from(line.to_owned()))) .collect::<Vec<_>>() );" ]

(* ---- src/history_cell/plans_tests.rs ---- *)

(* src/history_cell/plans_tests.rs:5 *)
let finalized_plan_reuses_rendered_transcript_lines () =
  scenario
    [ Setup "let cell = new_proposed_plan(\"1. Inspect \
      **markdown**\".to_string(), Path::new(\"/tmp\"));";
      Setup "let width = 48;";
      Check "assert_eq!( \
      visible_lines(cell.transcript_hyperlink_lines(width)), \
      cell.display_lines(width) );";
      Act "cell.rendered_lines .cached .lock() .expect(\"render cache \
      lock\") .as_mut() .expect(\"render cache should be \
      populated\") .1 = vec![HyperlinkLine::from(\"cached\")];";
      Check "assert_eq!( \
      visible_lines(cell.transcript_hyperlink_lines(width)), \
      vec![Line::from(\"cached\")] );" ]

(* src/history_cell/plans_tests.rs:28 *)
let finalized_plan_file_citation_renders_as_local_path_snapshot () =
  scenario
    [ Setup "let cwd = std::env::temp_dir();";
      Setup "let output = cwd.join(\"Quarterly \
      Report.xlsx\").display().to_string();";
      Setup "let plan = new_proposed_plan( format!( \"- \
      :codex-file-citation{{path=\\\"{output}\\\" \
      purpose=\\\"output\\\" artifact_kind=\\\"workbook\\\"}}\\n\" \
      ), &cwd, );";
      Setup "let rendered = \
      ratatui::text::Text::from(plan.display_lines(/*width*/ 80));";
      Snapshot "insta::assert_snapshot!(rendered, @\"• Proposed Plan\\n \\n \
      \\n • Quarterly Report.xlsx\");" ]

(* ---- src/history_cell/request_user_input_tests.rs ---- *)

(* src/history_cell/request_user_input_tests.rs:9 *)
let completed_and_interrupted_results () =
  scenario
    [ Setup "let question = ToolRequestUserInputQuestion { id: \
      \"choice\".into(), header: \"Approach\".into(), question: \
      \"Which approach should we use for the next step?\".into(), \
      is_other: true, is_secret: false, options: \
      Some(vec![ToolRequestUserInputOp...";
      Setup "let mut cell = RequestUserInputResultCell { questions: \
      vec![question], answers: HashMap::from([( \"choice\".into(), \
      ToolRequestUserInputAnswer { answers: vec![ \"Keep it \
      small\".into(), \"user_note: Preserve the behavior\".into(), \
      ], }, )]), i...";
      Snapshot "crate::terminal_palette::with_test_default_colors( \
      crate::terminal_probe::DefaultColors { fg: (240, 240, 240), \
      bg: (24, 24, 24), }, || { let mut snapshots = Vec::new(); for \
      state in [\"completed\", \"interrupted\"] { let lines = \
      cell.display..." ]

(* ---- src/history_cell/search_tests.rs ---- *)

(* src/history_cell/search_tests.rs:5 *)
let web_action_labels_and_missing_details () =
  scenario
    [ Setup "let url = \"https://example.com/docs\";";
      Setup "let actions = [ WebSearchAction::OpenPage { url: \
      Some(url.into()), }, WebSearchAction::OpenPage { url: None }, \
      WebSearchAction::FindInPage { url: Some(url.into()), pattern: \
      Some(\"needle\".into()), }, WebSearchAction::FindInPage { url: \
      Non...";
      Setup "let rendered = actions .into_iter() .flat_map(|action| { \
      new_web_search_call(\"call\".into(), String::new(), action) \
      .display_lines(/*width*/ 80) }) .map(|line| line.to_string()) \
      .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(rendered);" ]

(* src/history_cell/search_tests.rs:42 *)
let web_action_compact_display_preserves_transcript_and_raw_details () =
  scenario
    [ Setup "let url = \
      \"https://example.com/docs/very-long-page?section=narrowing#details\";";
      Setup "let cell = new_web_search_call( \"call\".into(), \
      String::new(), WebSearchAction::FindInPage { url: \
      Some(url.into()), pattern: Some(\"日本語 🦀 needle\".into()), }, \
      );";
      Setup "let display = cell.display_lines(/*width*/ 32);";
      Check "assert_eq!(display.len(), 1);";
      Check "assert!(display[0].width() <= 32);";
      Snapshot "insta::assert_snapshot!(display[0].to_string());";
      Setup "let full = format!(\"Searched for '日本語 🦀 needle' in {url}\");";
      Check "assert_eq!(cell.raw_lines(), vec![Line::from(full.clone())]);";
      Check "assert_eq!( cell.transcript_lines(/*width*/ 200) .iter() \
      .map(ToString::to_string) .collect::<Vec<_>>(), \
      vec![format!(\"• {full}\")] );" ]

(* src/history_cell/search_tests.rs:68 *)
let pending_web_action_and_legacy_query () =
  scenario
    [ Setup "let cell = new_active_web_search_call( \"call\".into(), \
      String::new(), /*animations_enabled*/ false, );";
      Snapshot "insta::assert_snapshot!(cell.display_lines(/*width*/ \
      80)[0].to_string(), @\"• Browsing the web\");";
      Setup "let legacy = new_web_search_call(\"call\".into(), \"old \
      query\".into(), WebSearchAction::Other);";
      Check "assert_eq!( legacy.raw_lines(), vec![Line::from(\"Searched the \
      web for old query\")] );" ]

(* src/history_cell/search_tests.rs:83 *)
let batched_search_retains_each_query () =
  scenario
    [ Setup "let cell = new_web_search_call( \"call\".into(), \
      String::new(), WebSearchAction::Search { query: None, queries: \
      Some(vec![\"first query\".into(), \"second query\".into()]), \
      }, );";
      Check "assert_eq!( cell.raw_lines(), vec![Line::from(\"Searched the \
      web for first query, second query\")] );";
      Snapshot "insta::assert_snapshot!(cell.display_lines(/*width*/ \
      80)[0].to_string(), @\"• Searched the web for first query, \
      second query\");" ]

let all_scenarios =
  [ prefixed_wrapping_retains_one_source_line_across_widths_and_gutters ();
    prefixed_wrapping_keeps_hard_lines_distinct_even_when_their_text_repeats ();
    prepending_completed_history_preserves_the_pending_call_clock ();
    computer_activity_active_and_interrupted ();
    computer_activity_prioritizes_errors_and_images_without_reordering ();
    computer_activity_completed_and_transport_errors_keep_full_details ();
    computer_activity_preview_handles_unicode_and_long_diagnostics ();
    dynamic_status_and_output_match_persisted_presentations ();
    dynamic_preview_reports_hidden_lines_and_retains_full_output ();
    mcp_inventory_connection_states ();
    mcp_inventory_older_app_server_authentication ();
    mcp_preview_shares_one_limit_across_blocks_and_preserves_transcript ();
    code_mode_output_shares_a_row_budget_across_blocks ();
    code_mode_output_preserves_trailing_failure_diagnostics_in_transcript ();
    code_mode_output_row_budget_applies_after_wrapping_and_to_errors ();
    projected_content_preserves_full_rendering ();
    projected_image_marker_still_requires_a_complete_image ();
    code_mode_preserves_text_fields_on_nontext_and_unknown_blocks ();
    titled_image_call_keeps_error_and_full_title_when_narrow ();
    source_lines ();
    code_mode_transcript_preserves_long_code_and_indentation_across_wrapping ();
    mcp_result_preview_preserves_source_text_and_excludes_tree_gutters ();
    typed_prompt_markdown_keeps_the_prompt_gutter_and_links ();
    user_prompt_urls_keep_destinations_across_widths ();
    local_image_only_user_message_remains_visible ();
    mixed_image_labels_preserve_existing_placeholders_without_duplicates ();
    sanitizer_borrows_clean_text_and_removes_control_sequences ();
    sanitizer_preserves_owned_buffer_for_clean_and_edge_trimmed_text ();
    sanitizer_preallocates_owned_multi_fragment_text ();
    spoken_user_messages_have_a_red_chevron_without_changing_raw_text ();
    replace_cached_lines ();
    finalized_markdown_reuses_rendered_transcript_lines ();
    finalized_assistant_file_citation_renders_as_local_path_snapshot ();
    finalized_markdown_cache_misses_when_width_or_render_style_changes ();
    raw_markdown_bypasses_the_rich_render_cache ();
    visualization_directives_are_not_cached ();
    spoken_artifacts_link_only_real_workspace_files_and_preserve_existing_urls ();
    spoken_windows_relative_paths_keep_original_text_and_link_the_workspace_file ();
    compact_patches_retain_full_changes_and_failure_details ();
    generated_images_keep_the_label_without_linking_a_different_machine ();
    a_display_name_is_not_a_local_image ();
    viewed_image_retains_original_path_in_details ();
    viewed_image_narrow_summary ();
    failed_patch_keeps_diagnostics_beyond_the_legacy_preview ();
    finalized_plan_reuses_rendered_transcript_lines ();
    finalized_plan_file_citation_renders_as_local_path_snapshot ();
    completed_and_interrupted_results ();
    web_action_labels_and_missing_details ();
    web_action_compact_display_preserves_transcript_and_raw_details ();
    pending_web_action_and_legacy_query ();
    batched_search_retains_each_query () ]

(* ---- executable semantic pins ---- *)
let history_activity_mcp_pin =
  let module E = Codex_exec_cell_render in
  E.ellipsis_text 1 = "\xe2\x80\xa6 +1 line"
  && E.ellipsis_text 80 = "\xe2\x80\xa6 +80 lines"
  && E.tool_call_max_lines = 5
  && E.max_interaction_preview_chars = 80
