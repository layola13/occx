(* History-cell rendering checks: body transcription.
   Upstream: src/history_cell/tests.rs 132 at 52baeae
   (132 declarations), as ordered setup/act/check/
   snapshot step scenarios over the history-cell and
   transcript bodies already transcribed in the history and
   transcript surfaces.  Inputs, widths, keys, snapshot
   names and asserted text/styles follow upstream.
   ococ overlap: tui_message/mini shapes registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }


(* ---- src/history_cell/tests.rs ---- *)


(* src/history_cell/tests.rs:36: const SMALL_PNG_BASE64: &str = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAF *)
let small_png_base64 =
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8Dw" ^
  "HwAFAAH/iZk9HQAAAABJRU5ErkJggg=="

(* src/history_cell/tests.rs:39 *)
let connected_server_version_notice_snapshot () =
  scenario
    [ Act "socket_path: AbsolutePathBuf::from_absolute_path( \
       std::env::temp_dir().join(\"codex.sock\"), ) \
       .expect(\"absolute socket path\"), },";
      Setup "let (notice, _) = \
       crate::status::remote_connection::pending_server_version_notice( \
       &settings, &target, /*daemon_updates_allowed*/ true, \
       /*server_home*/ None,";
      Snapshot "insta::assert_snapshot!(render_lines(&cell.transcript_lines(/*width*/ \
       100)).join(\"\\n\"))" ]

(* src/history_cell/tests.rs:67 *)
let local_daemon_version_notice_snapshot () =
  scenario
    [ Act "socket_path: AbsolutePathBuf::from_absolute_path( \
       std::env::temp_dir().join(\"codex.sock\"), ) \
       .expect(\"absolute socket path\"), },";
      Setup "for (client, server, updates_allowed, snapshot) in [ ( \
       \"0.153.0\", \"0.152.1\", true, \
       \"local_daemon_version_notice_snapshot\", ( \
       \"0.155.0-alpha.12\", \"0.156.0\",";
      Act "true, \"local_daemon_alpha_mismatch\", (\"0.0.0\", \
       \"0.156.0\", true, \"local_daemon_source_mismatch\"), \
       (\"0.153.0\", \"0.152.1\", false, \
       \"local_daemon_updates_disabled\"),";
      Setup "let (notice, _) = \
       crate::status::remote_connection::pending_server_version_notice( \
       &settings, &target, updates_allowed, /*server_home*/ None, \
       client, Some(server),";
      Snapshot "insta::assert_snapshot!( snapshot, \
       render_lines(&cell.transcript_lines(/*width*/ \
       100)).join(\"\\n\") )" ]

(* src/history_cell/tests.rs:115 *)
let test_config () =
  scenario
    [ Setup "let codex_home = std::env::temp_dir()";
      Act "ConfigBuilder::default() .codex_home(codex_home.clone()) \
       .build() .await .expect(\"config\")" ]

(* src/history_cell/tests.rs:124 *)
let test_cwd () =
  scenario
    [ Check "note: These tests only need a stable absolute cwd; using \
       temp_dir() avoids baking Unix- or Windows-specific root \
       semantics into the fixtures.";
      Act "std::env::temp_dir()" ]

(* src/history_cell/tests.rs:131 *)
let streaming_agent_tail_blank_line_uses_one_viewport_row () =
  scenario
    [ Setup "let cell = StreamingAgentTailCell::new( vec![ \
       HyperlinkLine::from(\"first\"), HyperlinkLine::from(\" \
       \"), HyperlinkLine::from(\"second\"), ], /*is_first_line*/ \
       false,";
      Setup "let rendered = cell.display_hyperlink_lines(/*width*/ 80)";
      Setup "let source = rendered[1].source.as_ref().expect(\"blank \
       row source\")";
      Check "assert_eq!((source.prefix_bytes, source.range.clone()), \
       (0, 0..0))";
      Check "assert_eq!(source.text.as_ref(), \" \")";
      Snapshot "insta::assert_snapshot!(render_lines(&lines).join(\"\\n\"), \
       @\" first";
      Check "assert_eq!(cell.desired_height(/*width*/ 80), 3)" ]

(* src/history_cell/tests.rs:168 *)
let assert_unstyled_lines () =
  scenario
    [ Setup "for line in lines {";
      Check "assert_eq!(line.style, Style::default())";
      Check "assert_eq!(span.style, Style::default())" ]

(* src/history_cell/tests.rs:177 *)
let image_block () =
  scenario
    [ Act "serde_json::to_value(ContentBlock::image(data.to_string(), \
       \"image/png\")) .expect(\"image content should \
       serialize\")" ]

(* src/history_cell/tests.rs:182 *)
let text_block () =
  scenario
    [ Act "serde_json::to_value(ContentBlock::text(text)).expect(\"text \
       content should serialize\")" ]

(* src/history_cell/tests.rs:186 *)
let resource_link_block () =
  scenario
    [ Setup "let mut resource = rmcp::model::Resource::new(uri, name)";
      Act "resource.title = title.map(str::to_string)";
      Act "serde_json::to_value(ContentBlock::resource_link(resource)) \
       .expect(\"resource link content should serialize\")" ]

(* src/history_cell/tests.rs:200 *)
let raw_lines_from_source_preserves_explicit_blank_lines () =
  scenario
    [ Setup "let lines = raw_lines_from_source(\"alpha\\n\\nbeta\\n\")";
      Check "assert_eq!( render_lines(&lines), \
       vec![\"alpha\".to_string(), String::new(), \
       \"beta\".to_string()] )";
      Check "assert_unstyled_lines(&lines)" ]

(* src/history_cell/tests.rs:211 *)
let raw_lines_from_source_preserves_trailing_blank_but_not_trailing_newline () =
  scenario
    [ Check "assert_eq!( \
       render_lines(&raw_lines_from_source(\"alpha\\n\\n\")), \
       vec![\"alpha\".to_string(), String::new()] )";
      Check "assert_eq!(raw_lines_from_source(\"\"), \
       Vec::<Line<'static>>::new())" ]

(* src/history_cell/tests.rs:220 *)
let source_backed_cells_render_raw_source_without_prefix_or_style () =
  scenario
    [ Setup "let user = new_user_prompt( \
       \"hello\\n\\nworld\\n\".to_string(), Vec::new(), \
       Vec::new(), Vec::new(), )";
      Setup "let assistant = AgentMarkdownCell::new( \"- item\\n\\n| A \
       | B |\\n| - | - |\\n| x | y |\\n\".to_string(), \
       &test_cwd(), )";
      Check "assert_eq!( render_lines(&user_lines), \
       vec![\"hello\".to_string(), String::new(), \
       \"world\".to_string()] )";
      Check "assert_unstyled_lines(&user_lines)";
      Check "assert_eq!( render_lines(&assistant_lines), vec![ \"- \
       item\".to_string(), String::new(), \"| A | B \
       |\".to_string(), \"| - | - |\".to_string(), \"| x | y \
       |\".to_string(),";
      Check "assert_unstyled_lines(&assistant_lines)";
      Check "assert_eq!( render_lines(&reasoning_lines), vec![ \"first \
       thought\".to_string(), String::new(), \"second \
       thought\".to_string(), )";
      Check "assert_unstyled_lines(&reasoning_lines)" ]

(* src/history_cell/tests.rs:288 *)
let proposed_plan_cell_renders_markdown_table () =
  scenario
    [ Act "fg: (30, 30, 30), bg: (255, 255, 255), }, || {";
      Setup "let plan = new_proposed_plan( \"## Plan\\n\\n| Step | \
       Owner |\\n| --- | --- |\\n| Verify | Codex \
       |\\n\".to_string(), &test_cwd(), )";
      Setup "let lines = plan.display_lines(/*width*/ 80)";
      Snapshot "insta::assert_debug_snapshot!(lines)";
      Check "assert!( raw.iter().any(|line| line == \"| Step | Owner \
       |\"), \"expected raw mode to preserve table markdown \
       source: {raw:?}\" )" ]

(* src/history_cell/tests.rs:313 *)
let proposed_plan_cell_preserves_wrapped_table_web_links () =
  scenario
    [ Setup "let destination = \
       \"https://example.com/a/very/long/path/to/a/table/artifact\"";
      Setup "let plan = new_proposed_plan( format!(\"| Step | URL |\\n| \
       --- | --- |\\n| Verify | {destination} |\\n\"), \
       &test_cwd(), )";
      Setup "let lines = plan.display_hyperlink_lines(/*width*/ 32)";
      Check "assert!(linked_rows.len() > 1)";
      Check "assert!(linked_rows.iter().all(|line| {" ]

(* src/history_cell/tests.rs:335 *)
let composite_cell_preserves_child_web_links () =
  scenario
    [ Setup "let destination = \"https://chatgpt.com/settings/usage\"";
      Setup "let cell = CompositeHistoryCell::new(vec![ \
       Box::new(PlainHistoryCell::new(vec![Line::from(\"/status\")])), \
       ...";
      Setup "let lines = cell.display_hyperlink_lines(/*width*/ 80)";
      Check "assert_eq!( lines[2].hyperlinks, \
       vec![crate::terminal_hyperlinks::TerminalHyperlink::web( \
       /*columns*/ 0..destination.len(), destination.to_string(), \
       )]" ]

(* src/history_cell/tests.rs:354 *)
let empty_mcp_output_preserves_docs_hyperlink () =
  scenario
    [ Setup "let destination = \
       \"https://developers.openai.com/codex/mcp\"";
      Snapshot "insta::assert_snapshot!(render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\"), @r\"";
      Setup "let expected_link = \
       vec![crate::terminal_hyperlinks::TerminalHyperlink::web( \
       /*columns*/ 12..20, destination.to_string(), )]";
      Check "assert_eq!( cell.display_hyperlink_lines(/*width*/ \
       80)[5].hyperlinks, expected_link )";
      Check "assert_eq!( cell.transcript_hyperlink_lines(/*width*/ \
       80)[5].hyperlinks, expected_link )";
      Act "cell.render(area, &mut buf)";
      Check "assert_eq!( (0..39).map(|x| buf[(x, \
       5)].modifier).collect::<Vec<_>>(), [ vec![Modifier::DIM; \
       12], vec![Modifier::DIM | Modifier::UNDERLINED; 8], \
       vec![Modifier::DIM; 19],";
      Check "assert_eq!(linked_text, \"MCP docs\")" ]

(* src/history_cell/tests.rs:405 *)
let proposed_plan_cell_unwraps_markdown_fenced_table () =
  scenario
    [ Setup "let plan = new_proposed_plan( \"## \
       Plan\\n\\n```markdown\\n| Step | Owner |\\n| --- | --- \
       |\\n| Verify | Codex |\\n```\\n\" .to_string(), \
       &test_cwd(), )";
      Setup "let rendered = render_lines(&plan.display_lines(/*width*/ \
       80))";
      Check "assert!( rendered.iter().any(|line| line.contains('━')), \
       \"expected separated table for markdown-fenced proposed \
       plan output: {rendered:?}\" )";
      Check "assert!( !rendered.iter().any(|line| line.trim() == \
       \"```markdown\"), \"did not expect markdown fence to \
       render as code block: {rendered:?}\" )" ]

(* src/history_cell/tests.rs:425 *)
let structured_tool_cell_renders_raw_plain_text_without_prefix_or_style () =
  scenario
    [ Act "environment_id: None, server: \"search\".into(), tool: \
       \"find_docs\".into(), arguments: Some(json!({\"query\": \
       \"raw mode\"})),";
      Act "content: vec![text_block(\"alpha\\nbeta\")], is_error: \
       None, structured_content: None, meta: None,";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-raw\".to_string(), invocation, \
       /*animations_enabled*/ false, )";
      Check "assert!(rendered[0].starts_with(\"Called \
       search.find_docs(\"))";
      Check "assert_eq!(rendered[1..], [\"alpha\".to_string(), \
       \"beta\".to_string()])";
      Check "assert_unstyled_lines(&lines)" ]

(* src/history_cell/tests.rs:453 *)
let delegated_message_list_spacing_in_scrollback_and_transcript () =
  scenario
    [ Setup "let cell = DeliveredPromptCell::new( \"other\", \"- \
       One\\n- This item has enough words to wrap\\n- \
       Three\".to_string(), )";
      Setup "let width = 32";
      Setup "let scrollback = \
       render_lines(&cell.display_lines(width)).join(\"\\n\")";
      Setup "let transcript = \
       render_lines(&visible_lines(fullscreen_session_lines( \
       &cell, width, /*detailed*/ false, HistoryRenderMode::Rich, \
       ))) .join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(format!( \
       \"Scrollback\\n{scrollback}\\n\\nRedrawable \
       transcript\\n{transcript}\" ))" ]

(* src/history_cell/tests.rs:474 *)
let raw_mode_toggle_transcript_snapshot () =
  scenario
    [ Setup "let mut tool_cell = new_active_mcp_tool_call( \
       \"call-snapshot\".to_string(), McpInvocation {";
      Act "environment_id: None, server: \"workspace\".to_string(), \
       tool: \"inspect\".to_string(), arguments: \
       Some(json!({\"path\": \"README.md\"})), }, \
       /*animations_enabled*/ false,";
      Setup "let cells: Vec<Box<dyn HistoryCell>> = vec![ \
       Box::new(new_user_prompt( \"Please format this\\nfor \
       copying\".to_string(), Vec::new(), Vec::new(), Vec::new(),";
      Act ")), Box::new(AgentMarkdownCell::new( \"- first item\\n- \
       second item\\n\\n| Col | Value |\\n| --- | --- |\\n| code \
       | `x = 1` |\\n\\n```text\\ncopy me\\n```\".to_string(),";
      Setup "let rendered = format!( \"rich before:\\n{}\\n\\nraw \
       on:\\n{}\\n\\nrich after:\\n{}\", \
       render(HistoryRenderMode::Rich), \
       render(HistoryRenderMode::Raw), ...";
      Snapshot "insta::assert_snapshot!(\"raw_mode_toggle_transcript\", \
       rendered)" ]

(* src/history_cell/tests.rs:532 *)
let image_generation_call_renders_saved_path () =
  scenario
    [ Setup "let saved_path = \
       test_path_buf(\"/tmp/generated-image.png\").abs()";
      Setup "let expected_saved_path = format!( \" └ Saved to: {}\", \
       Url::from_file_path(saved_path.as_path()).expect(\"test \
       path should convert to file URL\") )";
      Setup "let cell = crate::test_support::image_generation_cell( \
       \"call-image-generation\".to_string(), \"completed\", \
       Some(\"A tiny blue square\".to_string()), \
       Some(saved_path.clone()),";
      Check "assert_eq!( render_lines(&cell.display_lines(/*width*/ \
       80)), vec![ \"• Generated Image:\".to_string(), \" └ A \
       tiny blue square\".to_string(), expected_saved_path,";
      Setup "let lines = cell.transcript_hyperlink_lines(/*width*/ 80)";
      Setup "let link = &lines.last().unwrap().hyperlinks[0]";
      Check "assert_eq!( link.reader_destination(/*documents*/ true), \
       Some(crate::terminal_hyperlinks::ReaderLink::Document( \
       crate::markdown_render::FileLink {";
      Check "assert_eq!(link.reader_destination(/*documents*/ false), \
       None)" ]

(* src/history_cell/tests.rs:568 *)
let session_configured_event () =
  scenario
    [ Act "ThreadSessionState {";
      Act "thread_id: ThreadId::new(), forked_from_id: None, \
       fork_parent_title: None, thread_name: None, model: \
       model.to_string(), model_provider_id: \
       \"test-provider\".to_string(),";
      Act "active_permission_profile: None, cwd: \
       codex_utils_path_uri::PathUri::parse(\"file:///tmp/project\").unwrap() \
       , runtime_workspace_roots: Vec::new(), ..." ]

(* src/history_cell/tests.rs:599 *)
let unified_exec_interaction_cell_retains_detailed_input () =
  scenario
    [ Setup "let input = (1..=16).map(|line| format!(\"line \
       {line}\\n\")).collect()";
      Setup "let cell = \
       new_unified_exec_interaction(Some(\"cat\".to_string()), \
       input)";
      Setup "let lines = render_lines(&cell.transcript_lines(/*width*/ \
       80))";
      Snapshot "insta::assert_snapshot!(lines.join(\"\\n\"), @\"" ]

(* src/history_cell/tests.rs:625 *)
let unified_exec_interaction_cell_retains_detailed_wait () =
  scenario
    [ Setup "let cell = \
       new_unified_exec_interaction(/*command_display*/ None, \
       String::new())";
      Setup "let lines = render_transcript(&cell)";
      Check "assert_eq!(lines, vec![\"• Waited for background \
       terminal\"])" ]

(* src/history_cell/tests.rs:632 *)
let final_message_separator_preserves_runtime_metrics_for_short_turns () =
  scenario
    [ Act "count: 3, duration_ms: 2_450, }, api_calls: \
       RuntimeMetricTotals {";
      Act "count: 2, duration_ms: 1_200, }, streaming_events: \
       RuntimeMetricTotals {";
      Check "assert_eq!(rendered.len(), 1)";
      Check "assert!(rendered[0].starts_with(\" Worked for 12s • Local \
       tools:\"))";
      Check "assert!(rendered[0].contains(\"Local tools: 3 calls \
       (2.5s)\"))";
      Check "assert!(rendered[0].contains(\"Inference: 2 calls \
       (1.2s)\"))";
      Check "assert!(rendered[0].contains(\"WebSocket: 1 events send \
       (700ms)\"))";
      Check "assert!(rendered[0].contains(\"Streams: 6 events \
       (900ms)\"))" ]

(* src/history_cell/tests.rs:680 *)
let runtime_metrics_label_rounds_fractional_tbt_milliseconds () =
  scenario
    [ Setup "let summary = RuntimeMetricsSummary {";
      Act "responses_api_engine_iapi_tbt_ms: 2.450638, \
       responses_api_engine_service_tbt_ms: 5.267279, \
       ..RuntimeMetricsSummary::default()";
      Snapshot "insta::assert_snapshot!(runtime_metrics_label(summary).expect(\"TBT \
       label\"), @\"TBT: 2ms (iapi) 5ms (service)\")" ]

(* src/history_cell/tests.rs:691 *)
let final_message_separator_includes_worked_label_after_one_minute () =
  scenario
    [ Setup "let cell = FinalMessageSeparator::new(Some(61), \
       /*runtime_metrics*/ None)";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       200))";
      Check "assert_eq!(rendered.len(), 1)";
      Check "assert!(rendered[0].contains(\"Worked for\"))" ]

(* src/history_cell/tests.rs:700 *)
let ps_output_empty_snapshot () =
  scenario
    [ Setup "let cell = new_unified_exec_processes_output(Vec::new())";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       60)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:707 *)
let session_info_availability_nux_tooltip_snapshot () =
  scenario
    [ Setup "let cell = new_session_info( &config, \
       &crate::test_support::client_settings(&config), \"gpt-5\", \
       \"gpt-5\", &session_configured_event(\"gpt-5\"), \
       /*is_first_event*/ false,";
      Act "Some(\"Model just became available\".to_string()), \
       Some(PlanType::Free), )";
      Setup "let rendered = render_transcript(&cell).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:725 *)
let session_info_preserves_styled_tooltip_links () =
  scenario
    [ Setup "let cell = new_session_info( &config, \
       &crate::test_support::client_settings(&config), \"gpt-5\", \
       \"gpt-5\", &session_configured_event(\"gpt-5\"), \
       /*is_first_event*/ false,";
      Act "Some( \"Use **/copy** or `ctrl+y`; visit the [Codex \
       community forum](https://example.com).\" .to_string(), \
       Some(PlanType::Free), )";
      Check "assert_eq!(lines, cell.display_hyperlink_lines(/*width*/ \
       30))";
      Check "assert_eq!(lines, cell.compact_hyperlink_lines(/*width*/ \
       30))";
      Check "assert_eq!( visible_lines(lines.clone()), \
       cell.transcript_lines(/*width*/ 30) )";
      Setup "let command = tip_lines .iter() .flat_map(|line| \
       &line.line.spans) .find(|span| span.content == \"/copy\") \
       .unwrap()";
      Check "assert!(command.style.add_modifier.contains(Modifier::BOLD))";
      Snapshot "insta::assert_snapshot!(rendered.join(\"\\n\"))" ]

(* src/history_cell/tests.rs:777 *)
let session_info_first_event_only_commits_the_header () =
  scenario
    [ Setup "let cell = new_session_info( &config, &local_settings, \
       \"requested-model\", \"gpt-5\", \
       &session_configured_event(\"gpt-5\"), /*is_first_event*/ \
       true, Some(\"Model just ...";
      Setup "let rendered = render_transcript(&cell).join(\"\\n\")";
      Check "assert!(!rendered.contains(\"To get started\"))";
      Check "assert!(!rendered.contains(\"Model just became \
       available\"))";
      Check "assert!(!rendered.contains(\"model changed:\"))" ]

(* src/history_cell/tests.rs:801 *)
let session_info_hides_tooltips_when_disabled () =
  scenario
    [ Setup "let cell = new_session_info( &config, &local_settings, \
       \"gpt-5\", \"gpt-5\", \
       &session_configured_event(\"gpt-5\"), /*is_first_event*/ \
       false, Some(\"Model just became ...";
      Setup "let rendered = render_transcript(&cell).join(\"\\n\")";
      Check "assert!(!rendered.contains(\"Model just became \
       available\"))" ]

(* src/history_cell/tests.rs:821 *)
let ps_output_multiline_snapshot () =
  scenario
    [ Act "command_display: \"echo hello\\nand then some extra \
       text\".to_string(), recent_chunks: \
       vec![\"hello\".to_string(), \"done\".to_string()], }, \
       UnifiedExecProcessDetails {";
      Act "command_display: \"(\\n sleep 120\\n)\".to_string(), \
       recent_chunks: Vec::new(), }, UnifiedExecProcessDetails {";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       40)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:845 *)
let ps_output_multiline_long_command_snapshot () =
  scenario
    [ Act "command_display: format!(\"(\\n {}\\n)\", \
       \"x\".repeat(100)), recent_chunks: Vec::new(), }])";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       100)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:855 *)
let cyber_policy_error_event_snapshot () =
  scenario
    [ Setup "let cell = \
       new_cyber_policy_error_event(crate::daybreak::Notice::Apply)";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:862 *)
let cyber_policy_error_event_astra_snapshot () =
  scenario
    [ Setup "let cell = \
       new_cyber_policy_error_event(crate::daybreak::Notice::Astra)";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:869 *)
let cyber_policy_error_event_available_snapshot () =
  scenario
    [ Act "render_lines(&new_cyber_policy_error_event(notice).display_lines(/*wid \
       th*/ 80)).join(\"\\n\")";
      Act "}) .collect::<Vec<_>>() .join(\"\\n\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:884 *)
let safety_access_block_event_snapshot () =
  scenario
    [ Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)";
      Setup "let body = cell.display_lines(u16::MAX)[1].to_string()";
      Check "assert_eq!(cell.raw_lines()[1].to_string(), \
       body.trim_start())" ]

(* src/history_cell/tests.rs:893 *)
let cyber_policy_error_event_narrow_snapshot () =
  scenario
    [ Setup "let cell = \
       new_cyber_policy_error_event(crate::daybreak::Notice::Apply)";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       36)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:900 *)
let ps_output_long_command_snapshot () =
  scenario
    [ Act "command_display: String::from( \"rg \\\"foo\\\" src --glob \
       '**/*.rs' --max-count 1000 --no-ignore --hidden --follow \
       --glob '!target/**'\", recent_chunks: ...";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       36)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:912 *)
let ps_output_halfwidth_sound_marks_snapshot () =
  scenario
    [ Act "command_display: \"echo \
       ｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟ\".to_string(), recent_chunks: \
       vec![\"output ｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟ\".to_string()], }])";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       24)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:922 *)
let ps_output_many_sessions_snapshot () =
  scenario
    [ Setup "let cell = new_unified_exec_processes_output( (0..20) \
       .map(|idx| UnifiedExecProcessDetails {";
      Act "command_display: format!(\"command {idx}\"), \
       recent_chunks: Vec::new(), }) .collect(), )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       32)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:936 *)
let ps_output_chunk_leading_whitespace_snapshot () =
  scenario
    [ Act "command_display: \"just fix\".to_string(), recent_chunks: \
       vec![ \" indented first\".to_string(), \" more \
       indented\".to_string(), ], }])";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       60)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:949 *)
let error_event_oversized_input_snapshot () =
  scenario
    [ Setup "let cell = new_error_event( \"Message exceeds the maximum \
       length of 1048576 characters (1048577 \
       provided).\".to_string(), )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       120)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:958 *)
let error_event_gateway_device_login_snapshot () =
  scenario
    [ Setup "let cell = \
       new_error_event(codex_login::OAuthSessionError::DeviceLoginRequired.to \
       _string())";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered, @\"" ]

(* src/history_cell/tests.rs:969 *)
let error_event_bedrock_expired_signature_snapshot () =
  scenario
    [ Act "status: StatusCode::UNAUTHORIZED, body: \"Signature \
       expired: 20260609T133205Z is now earlier than \
       20260614T062525Z \\";
      Act "(20260614T063025Z - 5 min.)\" .to_string(), user_message: \
       Some( \"Amazon Bedrock rejected the request because its \
       AWS signature has expired. \\";
      Act "Refresh your AWS credentials and retry. If \
       `AWS_BEARER_TOKEN_BEDROCK` is set, update or \\";
      Act "unset it, then restart Codex\" .to_string(), url: \
       Some(\"https://bedrock-mantle.us-east-2.api.aws/openai/v1/responses\". \
       to_string()), cf_ray: None, request_id: None,";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       100)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:994 *)
let mcp_tools_output_from_statuses_renders_status_only_servers () =
  scenario
    [ Act "environment_id: None, server_capabilities: None, \
       tool_list_meta: None, tools_error: None, name: \
       \"plugin_docs\".to_string(), runtime_status: None, \
       plugin_id: None,";
      Act "http_origin: None, http_url: None, server_info: None, \
       tools: HashMap::from([( \"lookup\".to_string(), Tool {";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       120)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1032 *)
let mcp_tools_output_from_statuses_renders_verbose_inventory () =
  scenario
    [ Act "environment_id: None, server_capabilities: None, \
       tool_list_meta: None, tools_error: None, name: \
       \"plugin_docs\".to_string(), runtime_status: None, \
       plugin_id: None,";
      Act "http_origin: None, http_url: None, server_info: None, \
       tools: HashMap::from([( \"lookup\".to_string(), Tool {";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       120)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1086 *)
let empty_agent_message_cell_transcript () =
  scenario
    [ Setup "let cell = AgentMessageCell::new(vec![Line::default()], \
       /*is_first_line*/ false)";
      Check "assert_eq!(cell.transcript_lines(/*width*/ 80), \
       vec![Line::from(\" \")])" ]

(* src/history_cell/tests.rs:1092 *)
let prefixed_wrapped_history_cell_indents_wrapped_lines () =
  scenario
    [ Setup "let summary = Line::from(vec![ \"You \".into(), \
       \"approved\".bold(), \" codex to run \".into(), \"echo \
       something really long to ensure wrapping happens\".dim(),";
      Act "\" this time\".bold(), ])";
      Setup "let cell = PrefixedWrappedHistoryCell::new(summary, \"✔ \
       \".green(), \" \")";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       24))";
      Check "assert_eq!( rendered, vec![ \"✔ You approved codex \
       to\".to_string(), \" run echo something\".to_string(), \" \
       really long to ensure\".to_string(), \" wrapping happens \
       ..." ]

(* src/history_cell/tests.rs:1115 *)
let prefixed_wrapped_history_cell_does_not_split_url_like_token () =
  scenario
    [ Setup "let url_like = \
       \"example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1 \
       234567890\"";
      Setup "let cell = \
       PrefixedWrappedHistoryCell::new(Line::from(url_like), \"✔ \
       \".green(), \" \")";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       24))";
      Check "assert_eq!( rendered .iter() .filter(|line| \
       line.contains(url_like)) .count(), 1, \"expected full \
       URL-like token in one rendered line, got: {rendered:?}\"" ]

(* src/history_cell/tests.rs:1131 *)
let unified_exec_interaction_details_do_not_split_url_like_stdin_token () =
  scenario
    [ Setup "let url_like = \
       \"example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1 \
       234567890\"";
      Setup "let cell = \
       UnifiedExecInteractionCell::new(Some(\"true\".to_string()), \
       url_like.to_string())";
      Setup "let rendered = \
       render_lines(&cell.transcript_lines(/*width*/ 24))";
      Check "assert_eq!( rendered .iter() .filter(|line| \
       line.contains(url_like)) .count(), 1, \"expected full \
       URL-like token in one rendered line, got: {rendered:?}\"" ]

(* src/history_cell/tests.rs:1147 *)
let prefixed_wrapped_history_cell_height_matches_wrapped_rendering () =
  scenario
    [ Setup "let url_like = \
       \"example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1 \
       234567890/artifacts/reports/performance/summary/detail/with/a/very/lon \
       g/path\"";
      Setup "let cell: Box<dyn HistoryCell> = \
       Box::new(PrefixedWrappedHistoryCell::new( \
       Line::from(url_like), \"✔ \".green(), \" \", ))";
      Setup "let width: u16 = 24";
      Setup "let logical_height = cell.display_lines(width).len() as \
       u16";
      Check "assert!( wrapped_height > logical_height, \"expected \
       wrapped height to exceed logical line count \
       ({logical_height}), got {wrapped_height}\" )";
      Setup "let area = Rect::new(0, 0, width, wrapped_height)";
      Act "cell.render(area, &mut buf)";
      Check "assert!( first_row.contains(\"✔\"), \"expected first \
       rendered row to keep the prefix visible, got: \
       {first_row:?}\" )" ]

(* src/history_cell/tests.rs:1184 *)
let unified_exec_interaction_details_wrap_long_input () =
  scenario
    [ Setup "let url_like = \
       \"example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1 \
       234567890/artifacts/reports/performance/summary/detail/with/a/very/lon \
       g/path\"";
      Setup "let cell: Box<dyn HistoryCell> = \
       Box::new(UnifiedExecInteractionCell::new( \
       Some(\"true\".to_string()), url_like.to_string(), ))";
      Setup "let width: u16 = 24";
      Setup "let logical_height = lines.len() as u16";
      Setup "let wrapped_height = \
       u16::try_from(paragraph.line_count(width)).unwrap()";
      Check "assert!( wrapped_height > logical_height, \"expected \
       wrapped height to exceed logical line count \
       ({logical_height}), got {wrapped_height}\" )";
      Act "paragraph.render(area, &mut buf)";
      Check "assert!( first_row.contains(\"Interacted with\"), \
       \"expected first rendered row to keep the header visible, \
       got: {first_row:?}\" )" ]

(* src/history_cell/tests.rs:1222 *)
let web_search_history_cell_snapshot () =
  scenario
    [ Setup "let query = \"example search query with several generic \
       words to exercise wrapping\".to_string()";
      Setup "let cell = new_web_search_call( \"call-1\".to_string(), \
       query.clone(), WebSearchAction::Search {";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       64)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1238 *)
let standalone_unix_update_available_history_cell_snapshot () =
  scenario
    [ Setup "let cell = \
       UpdateAvailableHistoryCell::new(\"9.9.9\".to_string(), \
       Some(UpdateAction::StandaloneUnix))";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       110)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1247 *)
let standalone_windows_update_available_history_cell_snapshot () =
  scenario
    [ Setup "let cell = \
       UpdateAvailableHistoryCell::new(\"9.9.9\".to_string(), \
       Some(UpdateAction::StandaloneWindows))";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       110)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1256 *)
let pnpm_update_available_history_cell_snapshot () =
  scenario
    [ Setup "let cell = \
       UpdateAvailableHistoryCell::new(\"9.9.9\".to_string(), \
       Some(UpdateAction::PnpmGlobalLatest))";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       110)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1265 *)
let web_search_history_cell_without_detail_snapshot () =
  scenario
    [ Setup "let cell = new_web_search_call(\"call-1\".to_string(), \
       String::new(), WebSearchAction::Other)";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       64)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1273 *)
let web_search_history_cell_truncates () =
  scenario
    [ Setup "let query = \"example search query with several generic \
       words to exercise wrapping\".to_string()";
      Setup "let cell = new_web_search_call( \"call-1\".to_string(), \
       query.clone(), WebSearchAction::Search {";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       64))";
      Check "assert_eq!( rendered, vec![\"• Searched the web for \
       example search query with several generi…\".to_string(),] \
       )" ]

(* src/history_cell/tests.rs:1292 *)
let web_search_history_cell_short_query_does_not_wrap () =
  scenario
    [ Setup "let query = \"short query\".to_string()";
      Setup "let cell = new_web_search_call( \"call-1\".to_string(), \
       query.clone(), WebSearchAction::Search {";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       64))";
      Check "assert_eq!( rendered, vec![\"• Searched the web for short \
       query\".to_string()] )" ]

(* src/history_cell/tests.rs:1311 *)
let web_search_history_cell_transcript_snapshot () =
  scenario
    [ Setup "let query = \"example search query with several generic \
       words to exercise wrapping\".to_string()";
      Setup "let cell = new_web_search_call( \"call-1\".to_string(), \
       query.clone(), WebSearchAction::Search {";
      Setup "let rendered = \
       render_lines(&cell.transcript_lines(/*width*/ \
       64)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1327 *)
let active_mcp_tool_call_snapshot () =
  scenario
    [ Act "environment_id: Some(\"a\".to_string()), server: \
       \"search\".into(), tool: \"find_docs\".into(), arguments: \
       Some(json!({";
      Act "\"query\": \"ratatui styling\", \"limit\": 3, })),";
      Setup "let cell = new_active_mcp_tool_call( \"call-1\".into(), \
       invocation, /*animations_enabled*/ true, )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1349 *)
let code_mode_tool_call_uses_title_and_preserves_full_transcript () =
  scenario
    [ Setup "let output = format!(\"{} transcript tail\", \
       \"0123456789\".repeat(20))";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-code-mode\".into(), McpInvocation {";
      Setup "let history = render_lines(&cell.display_lines(/*width*/ \
       40)).join(\"\\n\")";
      Setup "let transcript = \
       render_lines(&cell.transcript_lines(/*width*/ \
       180)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(format!(\"history:\\n{history}\\n\\ntranscript \
       :\\n{transcript}\"), @r#\"" ]

(* src/history_cell/tests.rs:1401 *)
let code_mode_tool_call_preserves_failure_details () =
  scenario
    [ Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-code-mode-failed\".into(), McpInvocation {";
      Act "environment_id: None, server: \"node_repl\".into(), tool: \
       \"js\".into(), arguments: Some(json!({\"title\": \"Inspect \
       workspace\", \"code\": \"throw Error('denied')\"})),";
      Setup "let history = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Setup "let transcript = \
       render_lines(&cell.transcript_lines(/*width*/ \
       120)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(format!(\"history:\\n{history}\\n\\ntranscript \
       :\\n{transcript}\"), @r#\"" ]

(* src/history_cell/tests.rs:1440 *)
let mcp_inventory_loading_snapshot () =
  scenario
    [ Setup "let cell = \
       new_mcp_inventory_loading(/*animations_enabled*/ true)";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1448 *)
let mcp_inventory_loading_without_animations_is_stable () =
  scenario
    [ Setup "let first = render_lines(&cell.display_lines(/*width*/ \
       80))";
      Setup "let second = render_lines(&cell.display_lines(/*width*/ \
       80))";
      Check "assert_eq!(first, second)";
      Check "assert_eq!(first, vec![\"• Loading MCP \
       inventory…\".to_string()])" ]

(* src/history_cell/tests.rs:1458 *)
let thread_recap_loading_without_animations_snapshot () =
  scenario
    [ Setup "let cell = \
       ThreadRecapLoadingCell::new(/*animations_enabled*/ false)";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered, @\"• Generating \
       conversation recap…\")" ]

(* src/history_cell/tests.rs:1466 *)
let completed_mcp_tool_call_success_snapshot () =
  scenario
    [ Act "environment_id: None, server: \"search\".into(), tool: \
       \"find_docs\".into(), arguments: Some(json!({";
      Act "\"query\": \"ratatui styling\", \"limit\": 3, })),";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-2\".into(), invocation, /*animations_enabled*/ \
       true, )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1497 *)
let completed_mcp_tool_call_image_after_text_snapshot () =
  scenario
    [ Act "environment_id: None, server: \"image\".into(), tool: \
       \"generate\".into(), arguments: Some(json!({";
      Act "\"prompt\": \"tiny image\", })),";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-image\".into(), invocation, /*animations_enabled*/ \
       true, )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1529 *)
let completed_mcp_tool_call_accepts_data_url_image_blocks () =
  scenario
    [ Act "environment_id: None, server: \"image\".into(), tool: \
       \"generate\".into(), arguments: Some(json!({";
      Act "\"prompt\": \"tiny image\", })),";
      Setup "let data_url = \
       format!(\"data:image/png;base64,{SMALL_PNG_BASE64}\")";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-image-data-url\".into(), invocation, \
       /*animations_enabled*/ true, )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1559 *)
let completed_mcp_tool_call_multiple_image_blocks_snapshot () =
  scenario
    [ Act "environment_id: None, server: \"image\".into(), tool: \
       \"generate\".into(), arguments: Some(json!({";
      Act "\"prompt\": \"tiny image\", })),";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-image-2\".into(), invocation, \
       /*animations_enabled*/ true, )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1588 *)
let completed_mcp_tool_call_error_snapshot () =
  scenario
    [ Act "environment_id: None, server: \"search\".into(), tool: \
       \"find_docs\".into(), arguments: Some(json!({";
      Act "\"query\": \"ratatui styling\", \"limit\": 3, })),";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-3\".into(), invocation, /*animations_enabled*/ \
       true, )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1612 *)
let completed_mcp_tool_call_multiple_outputs_snapshot () =
  scenario
    [ Act "environment_id: None, server: \"search\".into(), tool: \
       \"find_docs\".into(), arguments: Some(json!({";
      Act "\"query\": \"ratatui styling\", \"limit\": 3, })),";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-4\".into(), invocation, /*animations_enabled*/ \
       true, )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       48)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1653 *)
let completed_mcp_tool_call_wrapped_outputs_snapshot () =
  scenario
    [ Act "environment_id: None, server: \"metrics\".into(), tool: \
       \"get_nearby_metric\".into(), arguments: Some(json!({";
      Act "\"query\": \
       \"very_long_query_that_needs_wrapping_to_display_properly_in_the_histo \
       ry\", \"limit\": 1, })),";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-5\".into(), invocation, /*animations_enabled*/ \
       true, )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       40)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1686 *)
let completed_mcp_tool_call_multiple_outputs_inline_snapshot () =
  scenario
    [ Act "environment_id: None, server: \"metrics\".into(), tool: \
       \"summary\".into(), arguments: Some(json!({";
      Act "\"metric\": \"trace.latency\", \"window\": \"15m\", })),";
      Setup "let mut cell = new_active_mcp_tool_call( \
       \"call-6\".into(), invocation, /*animations_enabled*/ \
       true, )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       120)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1720 *)
let session_header_clamps_to_narrow_width () =
  scenario
    [ Setup "const WIDTH: u16 = 44";
      Setup "let cell = SessionHeaderHistoryCell::new( \
       \"gpt-5.6-sol\".to_string(), \
       Some(ReasoningEffortConfig::XHigh), \
       PathBuf::from(\"project\"), \"test\", ) ...";
      Check "assert!(widths.iter().all(|width| *width <= \
       usize::from(WIDTH)))";
      Snapshot "insta::assert_snapshot!(render_lines(&lines).join(\"\\n\"))" ]

(* src/history_cell/tests.rs:1721: const WIDTH: u16 = 44 *)
let width = 44

(* src/history_cell/tests.rs:1742 *)
let session_header_indicates_yolo_mode () =
  scenario
    [ Setup "let cell = SessionHeaderHistoryCell::new( \
       \"gpt-5\".to_string(), /*reasoning_effort*/ None, \
       test_path_buf(\"/tmp/project\").abs().to_path_buf(), \
       \"test\", )";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1756 *)
let session_header_truncates_halfwidth_directory () =
  scenario
    [ Setup "let cell: Box<dyn HistoryCell> = \
       Box::new(SessionHeaderHistoryCell::new( \
       \"gpt-5\".to_string(), /*reasoning_effort*/ None, ...";
      Act "\"test\", ))";
      Setup "let width = 42";
      Setup "let area = Rect::new(0, 0, width, height)";
      Act "cell.render(area, &mut buf)";
      Snapshot "insta::assert_snapshot!(\"session_header_halfwidth_directory\", \
       format!(\"{buf:?}\"))" ]

(* src/history_cell/tests.rs:1774 *)
let yolo_mode_includes_managed_full_access_profiles () =
  scenario
    [ Setup "let permission_profile: PermissionProfile = \
       PermissionProfile::Managed {";
      Act "network: NetworkSandboxPolicy::Enabled, file_system: \
       ManagedFileSystemPermissions::Unrestricted,";
      Check "assert!(has_yolo_permissions( AskForApproval::Never, \
       &permission_profile ))" ]

(* src/history_cell/tests.rs:1787 *)
let yolo_mode_excludes_external_sandbox_profiles () =
  scenario
    [ Setup "let permission_profile: PermissionProfile = \
       PermissionProfile::External {";
      Act "network: NetworkSandboxPolicy::Enabled,";
      Check "assert!(!has_yolo_permissions( AskForApproval::Never, \
       &permission_profile ))" ]

(* src/history_cell/tests.rs:1799 *)
let session_header_directory_center_truncates () =
  scenario
    [ Setup "let mut dir = home_dir().expect(\"home directory\")";
      Setup "for part in [\"hello\", \"the\", \"fox\", \"is\", \
       \"very\", \"fast\"] {";
      Act "dir.push(part)";
      Setup "let formatted = \
       SessionHeaderHistoryCell::format_directory_inner(&dir, \
       Some(24))";
      Setup "let expected = \
       format!(\"~{sep}hello{sep}the{sep}…{sep}very{sep}fast\")";
      Check "assert_eq!(formatted, expected)" ]

(* src/history_cell/tests.rs:1812 *)
let session_header_directory_front_truncates_long_segment () =
  scenario
    [ Setup "let mut dir = home_dir().expect(\"home directory\")";
      Act "dir.push(\"supercalifragilisticexpialidocious\")";
      Setup "let formatted = \
       SessionHeaderHistoryCell::format_directory_inner(&dir, \
       Some(18))";
      Setup "let expected = format!(\"~{sep}…cexpialidocious\")";
      Check "assert_eq!(formatted, expected)" ]

(* src/history_cell/tests.rs:1823 *)
let coalesces_sequential_reads_within_one_call () =
  scenario
    [ Setup "let call_id = \"c1\".to_string()";
      Act "call_id: call_id.clone(), command: vec![\"bash\".into(), \
       \"-lc\".into(), \"echo\".into()], parsed: vec![ \
       ParsedCommand::Search {";
      Setup "let lines = cell.display_lines(/*width*/ 80)";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1864 *)
let coalesces_reads_across_multiple_calls () =
  scenario
    [ Act "call_id: \"c1\".to_string(), command: \
       vec![\"bash\".into(), \"-lc\".into(), \"echo\".into()], \
       parsed: vec![ParsedCommand::Search {";
      Act "query: Some(\"shimmer_spans\".into()), path: None, cmd: \
       \"rg shimmer_spans\".into(), }], output: None, source: \
       ExecCommandSource::Agent, start_time: \
       Some(Instant::now()),";
      Check "assert!(cell.add_call( \"c2\".into(), \
       vec![\"bash\".into(), \"-lc\".into(), \"echo\".into()], \
       vec![ParsedCommand::Read {";
      Check "assert!(cell.add_call( \"c3\".into(), \
       vec![\"bash\".into(), \"-lc\".into(), \"echo\".into()], \
       vec![ParsedCommand::Read {";
      Setup "let lines = cell.display_lines(/*width*/ 80)";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1917 *)
let coalesced_reads_dedupe_names () =
  scenario
    [ Act "call_id: \"c1\".to_string(), command: \
       vec![\"bash\".into(), \"-lc\".into(), \"echo\".into()], \
       parsed: vec![ ParsedCommand::Read {";
      Act "name: \"auth.rs\".into(), cmd: \"cat auth.rs\".into(), \
       path: \"auth.rs\".into(), }, ParsedCommand::Read {";
      Setup "let lines = cell.display_lines(/*width*/ 80)";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1954 *)
let multiline_command_wraps_with_extra_indent_on_subsequent_lines () =
  scenario
    [ Setup "let cmd = \"set -o pipefail\\ncargo test -p codex-tui \
       --quiet\".to_string()";
      Setup "let call_id = \"c1\".to_string()";
      Setup "let width: u16 = 28";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:1982 *)
let single_line_command_compact_when_fits () =
  scenario
    [ Setup "let call_id = \"c1\".to_string()";
      Act "call_id: call_id.clone(), command: vec![\"echo\".into(), \
       \"ok\".into()], parsed: Vec::new(), output: None, source: \
       ExecCommandSource::Agent, start_time: \
       Some(Instant::now()),";
      Setup "let lines = cell.display_lines(/*width*/ 80)";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2005 *)
let single_line_command_wraps_with_four_space_continuation () =
  scenario
    [ Setup "let call_id = \"c1\".to_string()";
      Setup "let long = \
       \"a_very_long_token_without_spaces_to_force_wrapping\".to_string()";
      Setup "let lines = cell.display_lines(/*width*/ 24)";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2028 *)
let single_line_command_over_highlight_limit_uses_plain_text_fallback () =
  scenario
    [ Setup "let call_id = \"c1\".to_string()";
      Setup "let base64_like = \"A\".repeat(MAX_HIGHLIGHT_LINE_BYTES + \
       1)";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       24)).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2052 *)
let multiline_command_without_wrap_uses_branch_then_eight_spaces () =
  scenario
    [ Setup "let call_id = \"c1\".to_string()";
      Setup "let cmd = \"echo one\\necho two\".to_string()";
      Setup "let lines = cell.display_lines(/*width*/ 80)";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2075 *)
let multiline_command_both_lines_wrap_with_correct_prefixes () =
  scenario
    [ Setup "let call_id = \"c1\".to_string()";
      Setup "let cmd = \
       \"first_token_is_long_enough_to_wrap\\nsecond_token_is_also_long_enoug \
       h_to_wrap\".to_string()";
      Setup "let lines = cell.display_lines(/*width*/ 28)";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2099 *)
let stderr_tail_more_than_five_lines_snapshot () =
  scenario
    [ Check "note: Build an exec cell with a non-zero exit and 10 lines \
       on stderr to exercise the three-line preview, hidden-line \
       count, and gutter prefixes.";
      Setup "let call_id = \"c_err\".to_string()";
      Setup "let stderr: String = (1..=10) .map(|n| n.to_string()) \
       .collect::<Vec<_>>() .join(\"\\n\")";
      Setup "let rendered = cell .display_lines(/*width*/ 80) .iter() \
       .map(|l| {";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2141 *)
let ran_cell_multiline_with_stderr_snapshot () =
  scenario
    [ Check "note: Build an exec cell that completes (so it renders as \
       \"Ran\") with a command long enough that it must render on \
       its own line under the";
      Setup "let call_id = \"c_wrap_err\".to_string()";
      Setup "let long_cmd = \"echo \
       this_is_a_very_long_single_token_that_will_wrap_across_the_available_w \
       idth\"";
      Setup "let stderr = \"error: first line on stderr\\nerror: second \
       line on stderr\".to_string()";
      Setup "let width: u16 = 28";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2186 *)
let user_history_cell_wraps_and_prefixes_each_line_snapshot () =
  scenario
    [ Setup "let msg = \"_count_r\\x1b[13;2:3uows\"";
      Check "note: Small width to force wrapping more clearly. \
       Effective wrap width is width-2 due to the ▌ prefix and \
       trailing space.";
      Setup "let width: u16 = 12";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Check "assert_eq!(render_lines(&cell.raw_lines()), \
       [\"_count_rows\"])";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2206 *)
let user_history_cell_wraps_long_urls_inside_the_message_gutter () =
  scenario
    [ Setup "let url = \
       \"https://example.test/forwarded/threads/10930?page=1&search=&filter=a \
       ll&queue=customer_support_unprocessed&sort=latest_desc&forwardedScope= \
       all\"";
      Setup "let message = format!( \"Skip tests.\\n\\nI just \
       reprocessed\\n{url}\\ncan you check where we are with \
       it?\\n\\n[Image #1]\" )";
      Check "assert!( hyperlink_lines .iter() .all(|line| line.width() \
       <= usize::from(width)), \"every user-message row must fit \
       its viewport: {hyperlink_lines:?}\" )";
      Check "assert!(linked_rows.len() > 1, \"expected the long URL to \
       wrap\")";
      Check "assert!( linked_rows.iter().all(|line| {";
      Check "assert!( linked_rows.iter().all(|line| {";
      Act "}), \"each wrapped URL fragment must preserve the complete \
       clickable destination\" )";
      Snapshot "insta::assert_snapshot!( \
       \"user_history_cell_wraps_long_urls_inside_the_message_gutter\", \
       render_lines(&cell.display_lines(width)).join(\"\\n\") )" ]

(* src/history_cell/tests.rs:2262 *)
let user_history_cell_renders_remote_image_urls () =
  scenario
    [ Act "presentation: Default::default(), message: \"describe \
       these\".to_string(), text_elements: Vec::new(), \
       local_image_paths: Vec::new(), remote_image_urls: ...";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Check "assert!(rendered.contains(\"[Image #1]\"))";
      Check "assert!(rendered.contains(\"describe these\"))";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2279 *)
let user_image_labels_follow_the_painted_prompt_surface () =
  scenario
    [ Setup "let placeholder = \"[Image #1]\"";
      Act "presentation: Default::default(), message: \
       format!(\"{placeholder} describe these\"), text_elements: \
       vec![TextElement::new( (0..placeholder.len()).into(),";
      Setup "let mut snapshots = Vec::new()";
      Setup "for (fg, bg) in [ ((30, 30, 30), (255, 255, 255)), ((235, \
       235, 235), (18, 20, 30)), ((150, 150, 150), (95, 95, 95)), \
       ] {";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 32, \
       /*height*/ 5, )";
      Act "Paragraph::new(cell.display_lines(area.width)).render(area, \
       &mut buffer)";
      Act "snapshots.push(format!(\"{bg:?}: {buffer:?}\"))";
      Snapshot "insta::assert_snapshot!(snapshots.join(\"\\n\"))" ]

(* src/history_cell/tests.rs:2319 *)
let user_history_cell_summarizes_inline_data_urls () =
  scenario
    [ Act "presentation: Default::default(), message: \"describe \
       inline image\".to_string(), text_elements: Vec::new(), \
       local_image_paths: Vec::new(), remote_image_urls: ...";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Check "assert!(rendered.contains(\"[Image #1]\"))";
      Check "assert!(rendered.contains(\"describe inline image\"))";
      Setup "let placeholder = \"[Image #1]\"";
      Snapshot "insta::assert_snapshot!( \"portable_image_raw_output\", \
       render_lines(&cell.raw_lines()).join(\"\\n\") )" ]

(* src/history_cell/tests.rs:2345 *)
let user_history_cell_numbers_multiple_remote_images () =
  scenario
    [ Act "presentation: Default::default(), message: \"describe \
       both\".to_string(), text_elements: Vec::new(), \
       local_image_paths: Vec::new(), remote_image_urls: vec![";
      Act "Arc::from(\"https://example.com/one.png\"), \
       Arc::from(\"https://example.com/two.png\"), ],";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80)).join(\"\\n\")";
      Check "assert!(rendered.contains(\"[Image #1]\"))";
      Check "assert!(rendered.contains(\"[Image #2]\"))";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2365 *)
let user_history_cell_height_matches_rendered_lines_with_remote_images () =
  scenario
    [ Act "presentation: Default::default(), message: \"line \
       one\\nline two\".to_string(), text_elements: Vec::new(), \
       local_image_paths: Vec::new(), remote_image_urls: vec![";
      Act "Arc::from(\"https://example.com/one.png\"), \
       Arc::from(\"https://example.com/two.png\"), ],";
      Setup "let width = 80";
      Setup "let rendered_len: u16 = cell .display_lines(width) .len() \
       .try_into() .unwrap_or(u16::MAX)";
      Check "assert_eq!(cell.desired_height(width), rendered_len)";
      Check "assert_eq!(cell.transcript_lines(width), \
       cell.display_lines(width))" ]

(* src/history_cell/tests.rs:2388 *)
let user_history_cell_trims_trailing_blank_message_lines () =
  scenario
    [ Act "presentation: Default::default(), message: \"line \
       one\\n\\n \\n\\t \\n\".to_string(), text_elements: \
       Vec::new(), local_image_paths: Vec::new(), \
       remote_image_urls: ...";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80))";
      Check "assert_eq!(trailing_blank_count, 1)";
      Check "assert!(rendered.iter().any(|line| line.contains(\"line \
       one\")))" ]

(* src/history_cell/tests.rs:2408 *)
let user_history_cell_trims_trailing_blank_message_lines_with_text_elements () =
  scenario
    [ Setup "let message = \"tokenized\\n\\n\\n\".to_string()";
      Act "presentation: Default::default(), message, text_elements: \
       vec![TextElement::new( (0..8).into(), \
       Some(\"tokenized\".to_string()), )], local_image_paths: \
       Vec::new(),";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       80))";
      Check "assert_eq!(trailing_blank_count, 1)";
      Check "assert!(rendered.iter().any(|line| \
       line.contains(\"tokenized\")))" ]

(* src/history_cell/tests.rs:2432 *)
let render_uses_wrapping_for_long_url_like_line () =
  scenario
    [ Setup "let url = ...";
      Setup "let width: u16 = 52";
      Check "assert!( height > 1, \"expected wrapped height for long \
       URL, got {height}\" )";
      Setup "let area = Rect::new(0, 0, width, height)";
      Act "cell.render(area, &mut buf)";
      Setup "let rendered = (0..area.height) .map(|y| {";
      Check "assert_eq!( rendered_url, url, \"wrapped URL must preserve \
       every character\" )";
      Check "assert!( non_empty_rows > 3, \"expected long URL to span \
       multiple visible rows, got:\\n{rendered_blob}\" )" ]

(* src/history_cell/tests.rs:2494 *)
let plan_update_with_note_and_wrapping_snapshot () =
  scenario
    [ Setup "let update = UpdatePlanArgs {";
      Act "explanation: Some( \"I’ll update Grafana call error \
       handling by adding retries and clearer messages when the \
       backend is unreachable.\" .to_string(), plan: vec![";
      Setup "let cell = new_plan_update(update)";
      Setup "let lines = cell.display_lines(/*width*/ 32)";
      Setup "let compact = \
       render_lines(&visible_lines(cell.compact_hyperlink_lines(/*width*/ \
       32))).join(\"\\n\")";
      Setup "let rendered = format!( \
       \"Compact\\n{compact}\\n\\nFull\\n{}\", \
       render_lines(&lines).join(\"\\n\") )";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2531 *)
let plan_update_without_note_snapshot () =
  scenario
    [ Setup "let update = UpdatePlanArgs {";
      Act "step: \"Define error taxonomy\".into(), status: \
       StepStatus::InProgress, }, PlanItemArg {";
      Setup "let cell = new_plan_update(update)";
      Setup "let lines = cell.display_lines(/*width*/ 40)";
      Setup "let rendered = render_lines(&lines).join(\"\\n\")";
      Snapshot "insta::assert_snapshot!(rendered)" ]

(* src/history_cell/tests.rs:2553 *)
let plan_update_does_not_split_url_like_tokens_in_note_or_step () =
  scenario
    [ Setup "let note_url = \
       \"example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1 \
       234567890\"";
      Setup "let step_url = \
       \"example.test/api/v1/projects/beta-team/releases/2026-02-17/builds/09 \
       87654321/artifacts/reports/performance\"";
      Setup "let update = UpdatePlanArgs {";
      Setup "let cell = new_plan_update(update)";
      Setup "let rendered = render_lines(&cell.display_lines(/*width*/ \
       30))";
      Check "assert_eq!( rendered .iter() .filter(|line| \
       line.contains(note_url)) .count(), 1, \"expected full note \
       URL-like token in one rendered line, got: {rendered:?}\"";
      Check "assert_eq!( rendered .iter() .filter(|line| \
       line.contains(step_url)) .count(), 1, \"expected full step \
       URL-like token in one rendered line, got: {rendered:?}\"" ]

(* src/history_cell/tests.rs:2588 *)
let reasoning_summary_block () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( vec![\"**High \
       level reasoning**\\n\\nDetailed reasoning goes \
       here.\".to_string()], &test_cwd(), )";
      Setup "let rendered_display = \
       render_lines(&cell.display_lines(/*width*/ 80))";
      Check "assert_eq!(rendered_display, Vec::<String>::new())";
      Check "assert_eq!(rendered_transcript, vec![\"• Detailed \
       reasoning goes here.\"])" ]

(* src/history_cell/tests.rs:2602 *)
let reasoning_summary_height_matches_wrapped_rendering_for_url_like_content () =
  scenario
    [ Setup "let summary = ...";
      Setup "let cell: Box<dyn HistoryCell> = \
       Box::new(ReasoningSummaryCell::new( \"High level \
       reasoning\".to_string(), summary.to_string(), &test_cwd(), \
       /*transcript_only*/ false,";
      Setup "let width: u16 = 24";
      Check "assert_eq!(wrapped_height, expected_wrapped_height)";
      Check "assert!( wrapped_height >= logical_height, \"expected \
       wrapped height to be at least logical line count \
       ({logical_height}), got {wrapped_height}\" )";
      Check "assert_eq!(cell.transcript_lines(width), \
       cell.display_lines(width))";
      Act "cell.render(area, &mut buf)";
      Check "assert!( first_row.contains(\"•\"), \"expected first \
       rendered row to keep summary bullet visible, got: \
       {first_row:?}\" )" ]

(* src/history_cell/tests.rs:2646 *)
let reasoning_summary_block_returns_reasoning_cell_when_feature_disabled () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( vec![\"Detailed \
       reasoning goes here.\".to_string()], &test_cwd(), )";
      Setup "let rendered = render_transcript(cell.as_ref())";
      Check "assert_eq!(rendered, vec![\"• Detailed reasoning goes \
       here.\"])" ]

(* src/history_cell/tests.rs:2657 *)
let reasoning_summary_block_respects_config_overrides () =
  scenario
    [ Act "config.model = Some(\"gpt-3.5-turbo\".to_string())";
      Setup "let cell = new_reasoning_summary_block( vec![\"**High \
       level reasoning**\\n\\nDetailed reasoning goes \
       here.\".to_string()], &test_cwd(), )";
      Setup "let rendered_display = \
       render_lines(&cell.display_lines(/*width*/ 80))";
      Check "assert_eq!(rendered_display, Vec::<String>::new())" ]

(* src/history_cell/tests.rs:2670 *)
let reasoning_summary_block_falls_back_when_header_is_missing () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( vec![\"**High \
       level reasoning without closing\".to_string()], \
       &test_cwd(), )";
      Setup "let rendered = render_transcript(cell.as_ref())";
      Check "assert_eq!(rendered, vec![\"• **High level reasoning \
       without closing\"])" ]

(* src/history_cell/tests.rs:2681 *)
let reasoning_summary_block_falls_back_when_summary_is_missing () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( vec![\"**High \
       level reasoning without closing**\".to_string()], \
       &test_cwd(), )";
      Check "assert_eq!(rendered, vec![\"• High level reasoning without \
       closing\"])";
      Setup "let cell = new_reasoning_summary_block( vec![\"**High \
       level reasoning without closing**\\n\\n \".to_string()], \
       &test_cwd(), )";
      Check "assert_eq!(rendered, vec![\"• High level reasoning without \
       closing\"])" ]

(* src/history_cell/tests.rs:2700 *)
let reasoning_summary_block_keeps_title_only_summary_in_expanded_transcript () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( \
       vec![\"**Confirming backend JSONL source**\".to_string()], \
       &test_cwd(), )";
      Setup "let rendered_display = \
       render_lines(&cell.display_lines(/*width*/ 80))";
      Check "assert_eq!(rendered_display, Vec::<String>::new())";
      Check "assert_eq!( rendered_transcript, vec![\"• Confirming \
       backend JSONL source\"] )" ]

(* src/history_cell/tests.rs:2717 *)
let reasoning_summary_block_splits_header_and_summary_when_present () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( vec![\"**High \
       level plan**\\n\\nWe should fix the bug \
       next.\".to_string()], &test_cwd(), )";
      Setup "let rendered_display = \
       render_lines(&cell.display_lines(/*width*/ 80))";
      Check "assert_eq!(rendered_display, Vec::<String>::new())";
      Check "assert_eq!(rendered_transcript, vec![\"• We should fix the \
       bug next.\"])" ]

(* src/history_cell/tests.rs:2731 *)
let reasoning_summary_block_hides_empty_html_comment_parts () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( vec![ \"**Checking \
       the first thing**\\n\\n<!-- -->\".to_string(), \
       \"**Checking the second thing**\\n\\n<!-- \
       -->\".to_string(),";
      Setup "let rendered_display = \
       render_lines(&cell.display_lines(/*width*/ 80))";
      Check "assert_eq!(rendered_display, Vec::<String>::new())";
      Check "assert_eq!(rendered_transcript, Vec::<String>::new())" ]

(* src/history_cell/tests.rs:2748 *)
let reasoning_summary_block_preserves_bold_content_after_empty_html_comment_part () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( vec![ \
       \"**Status**\\n\\n<!-- -->\".to_string(), \"**Important \
       conclusion**\".to_string(), \"<!-- -->\".to_string(), ],";
      Setup "let rendered_display = \
       render_lines(&cell.display_lines(/*width*/ 80))";
      Check "assert_eq!(rendered_display, Vec::<String>::new())";
      Check "assert_eq!(rendered_transcript, vec![\"• Important \
       conclusion\"])";
      Setup "let cell = new_reasoning_summary_block( vec![ \
       \"**Status**\\n\\n<!-- -->\".to_string(), \"**Result:** \
       keep **this**\".to_string(), ], &test_cwd(), )";
      Check "assert_eq!(rendered_transcript, vec![\"• Result: keep \
       this\"])" ]

(* src/history_cell/tests.rs:2777 *)
let reasoning_summary_block_strips_header_after_leading_empty_part () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( vec![ \
       \"**Status**\\n\\n<!-- -->\".to_string(), \"**Checking \
       tests**\\n\\nTests passed\".to_string(), ], &test_cwd(), )";
      Setup "let rendered_display = \
       render_lines(&cell.display_lines(/*width*/ 80))";
      Check "assert_eq!(rendered_display, Vec::<String>::new())";
      Check "assert_eq!(rendered_transcript, vec![\"• Tests passed\"])" ]

(* src/history_cell/tests.rs:2794 *)
let reasoning_summary_block_drops_empty_part_after_real_content () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( vec![ \
       \"**Plan**\\n\\ndone\".to_string(), \"**Checking \
       tests**\\n\\n<!-- -->\".to_string(), ], &test_cwd(), )";
      Setup "let rendered_display = \
       render_lines(&cell.display_lines(/*width*/ 80))";
      Check "assert_eq!(rendered_display, Vec::<String>::new())";
      Check "assert_eq!(rendered_transcript, vec![\"• done\"])" ]

(* src/history_cell/tests.rs:2811 *)
let reasoning_summary_block_preserves_literal_html_comment () =
  scenario
    [ Setup "let cell = new_reasoning_summary_block( \
       vec![\"**Plan**\\n\\nUse `<!-- -->` in \
       JSX.\".to_string()], &test_cwd(), )";
      Setup "let rendered_display = \
       render_lines(&cell.display_lines(/*width*/ 80))";
      Check "assert_eq!(rendered_display, Vec::<String>::new())";
      Check "assert_eq!(rendered_transcript, vec![\"• Use <!-- --> in \
       JSX.\"])" ]

(* src/history_cell/tests.rs:2825 *)
let deprecation_notice_renders_summary_with_details () =
  scenario
    [ Setup "let cell = new_deprecation_notice( \"Feature flag \
       `foo`\".to_string(), Some(\"Use flag `bar` \
       instead.\".to_string()), )";
      Setup "let lines = cell.transcript_lines(/*width*/ 80)";
      Check "assert!(cell.display_lines(/*width*/ 80).is_empty())";
      Check "assert!(cell.live_raw_lines().is_empty())";
      Check "assert_eq!( rendered, vec![ \"⚠ Feature flag \
       `foo`\".to_string(), \"Use flag `bar` \
       instead.\".to_string(), )" ]

(* src/history_cell/tests.rs:2844 *)
let legacy_zsh_migration_notice_snapshot () =
  scenario
    [ Act "features.record_legacy_usage_force(\"shell_zsh_fork\", \
       codex_features::Feature::ShellZshFork)";
      Setup "let usage = features .legacy_feature_usages() .next() \
       .expect(\"migration notice\")";
      Snapshot "insta::assert_snapshot!(render_lines(&cell.transcript_lines(/*width*/ \
       80)).join(\"\\n\"))" ]

(* src/history_cell/tests.rs:2856 *)
let agent_markdown_cell_renders_source_at_different_widths () =
  scenario
    [ Setup "let source = \"A long agent message that should wrap \
       differently when the terminal width changes.\\n\"";
      Setup "let lines_80 = render_lines(&cell.display_lines(/*width*/ \
       80))";
      Check "assert!( lines_80.first().is_some_and(|line| \
       line.starts_with(\"• \")), \"first line should start with \
       bullet prefix: {:?}\", lines_80[0] )";
      Setup "let lines_32 = render_lines(&cell.display_lines(/*width*/ \
       32))";
      Check "assert!( lines_32.len() > lines_80.len(), \"narrower width \
       should produce more wrapped lines: {lines_32:?}\", )" ]

(* src/history_cell/tests.rs:2876 *)
let agent_markdown_cell_does_not_split_words_after_inline_markdown () =
  scenario
    [ Setup "let source = \"This paragraph is intentionally long so you \
       can inspect soft wrapping behavior while also checking \
       inline formatting like **bold text**, *italic text*, ...";
      Setup "let lines = render_lines(&cell.display_lines(/*width*/ \
       190))";
      Check "assert!( lines[0].ends_with(\"inline code,\"), \"expected \
       wrapping to stop before 'strikethrough': {lines:?}\", )";
      Check "assert!( lines[1].starts_with(\" strikethrough,\"), \
       \"expected the next line to resume with the full word: \
       {lines:?}\", )" ]

(* src/history_cell/tests.rs:2892 *)
let streamed_agent_list_paragraph_preserves_item_indent_when_wrapped () =
  scenario
    [ Setup "let cell = AgentMessageCell::new( vec![ Line::from(\"1. \
       Correctness issue: server tool-search completions are \
       rejected.\"), Line::default(), Line::from(";
      Act "\" In next_prompt_suggestion.rs, ToolSearchCall records \
       its call id, but a paired output is ignored and suppresses \
       suggestions.\", ], /*is_first_line*/ true,";
      Setup "let lines = render_lines(&cell.display_lines(/*width*/ \
       64))";
      Check "assert!( lines .iter() .filter(|line| \
       line.contains(\"paired output\") || \
       line.contains(\"suggestions.\")) .all(|line| \
       line.starts_with(\" \")), \"expected all wrapped ...";
      Snapshot "insta::assert_snapshot!(lines.join(\"\\n\"))" ]

(* src/history_cell/tests.rs:2916 *)
let agent_markdown_cell_narrow_width_shows_prefix_only () =
  scenario
    [ Setup "let source = \"narrow width coverage\\n\"";
      Setup "let lines = render_lines(&cell.display_lines(/*width*/ 2))";
      Check "assert_eq!(lines, vec![\"• \".to_string()])" ]

(* src/history_cell/tests.rs:2925 *)
let wrapped_and_prefixed_cells_handle_tiny_widths () =
  scenario
    [ Act "presentation: Default::default(), message: \"tiny width \
       coverage for wrapped user history\".to_string(), \
       text_elements: Vec::new(), local_image_paths: Vec::new(),";
      Setup "let agent_message_cell = AgentMessageCell::new( \
       vec![\"tiny width agent line\".into()], /*is_first_line*/ \
       true, )";
      Setup "let reasoning_cell = ReasoningSummaryCell::new( \
       \"Plan\".to_string(), \"Reasoning summary content for tiny \
       widths.\".to_string(), &test_cwd(), /*transcript_only*/ \
       false,";
      Setup "let agent_markdown_cell = AgentMarkdownCell::new(\"tiny \
       width agent markdown line\\n\".to_string(), &test_cwd())";
      Check "assert!( !user_cell.display_lines(width).is_empty(), \
       \"user cell should render at width {width}\", )";
      Check "assert!( \
       !agent_message_cell.display_lines(width).is_empty(), \
       \"agent message cell should render at width {width}\", )";
      Check "assert!( !reasoning_cell.display_lines(width).is_empty(), \
       \"reasoning cell should render at width {width}\", )";
      Check "assert!( \
       !agent_markdown_cell.display_lines(width).is_empty(), \
       \"agent markdown cell should render at width {width}\", )" ]

(* src/history_cell/tests.rs:2967 *)
let render_clears_area_when_cell_content_shrinks () =
  scenario
    [ Setup "let area = Rect::new(0, 0, 40, 6)";
      Setup "let first: Box<dyn HistoryCell> = \
       Box::new(PlainHistoryCell::new(vec![ Line::from(\"STALE \
       ROW 1\"), Line::from(\"STALE ROW 2\"), Line::from(\"STALE \
       ROW 3\"),";
      Act "first.render(area, &mut buf)";
      Act "second.render(area, &mut buf)";
      Act "row.push_str(buf.cell((x, y)).expect(\"cell should \
       exist\").symbol())";
      Act "rendered_rows.push(row)";
      Check "assert!( rendered_rows.iter().all(|row| \
       !row.contains(\"STALE\")), \"rendered buffer should not \
       retain stale glyphs: {rendered_rows:?}\", )";
      Check "assert!( rendered_rows .first() .is_some_and(|row| \
       row.contains(\"fresh\")), \"expected fresh content in \
       first row: {rendered_rows:?}\", )" ]

(* src/history_cell/tests.rs:3004 *)
let agent_markdown_cell_survives_insert_history_rewrap () =
  scenario
    [ Setup "let source = \"\\";
      Act "Canary rollout remained at limited traffic longer than \
       planned because p95";
      Setup "let width: u16 = 80";
      Check "note: Simulate what insert_history_lines does: \
       word_wrap_lines with the terminal width and no indent.";
      Check "assert_eq!( before, after, \"word_wrap_lines should not \
       alter lines that already fit within width\" )" ]

(* src/history_cell/tests.rs:3029 *)
let consolidation_walker_replaces_agent_message_cells () =
  scenario
    [ Act "presentation: Default::default(), message: \
       \"hello\".to_string(), text_elements: Vec::new(), \
       local_image_paths: Vec::new(), remote_image_urls: \
       Vec::new(),";
      Setup "let head = Arc::new(AgentMessageCell::new( \
       vec![Line::from(\"line 1\")], /*is_first_line*/ true, )) \
       as Arc<dyn HistoryCell>";
      Setup "let cont1 = Arc::new(AgentMessageCell::new( \
       vec![Line::from(\"line 2\")], /*is_first_line*/ false, )) \
       as Arc<dyn HistoryCell>";
      Check "assert_eq!( start, 1, \"should find all 3 agent cells \
       starting at index 1\" )";
      Check "assert_eq!(end, 4)";
      Check "assert_eq!(transcript_cells.len(), 2, \"should be [user, \
       consolidated]\")";
      Check "assert!( \
       transcript_cells[0].as_any().is::<UserHistoryCell>(), \
       \"first cell should be UserHistoryCell\" )";
      Check "assert!( \
       transcript_cells[1].as_any().is::<AgentMarkdownCell>(), \
       \"second cell should be AgentMarkdownCell\" )" ]

let all_scenarios =
  [ connected_server_version_notice_snapshot ();
    local_daemon_version_notice_snapshot ();
    test_config ();
    test_cwd ();
    streaming_agent_tail_blank_line_uses_one_viewport_row ();
    assert_unstyled_lines ();
    image_block ();
    text_block ();
    resource_link_block ();
    raw_lines_from_source_preserves_explicit_blank_lines ();
    raw_lines_from_source_preserves_trailing_blank_but_not_trailing_newline ();
    source_backed_cells_render_raw_source_without_prefix_or_style ();
    proposed_plan_cell_renders_markdown_table ();
    proposed_plan_cell_preserves_wrapped_table_web_links ();
    composite_cell_preserves_child_web_links ();
    empty_mcp_output_preserves_docs_hyperlink ();
    proposed_plan_cell_unwraps_markdown_fenced_table ();
    structured_tool_cell_renders_raw_plain_text_without_prefix_or_style ();
    delegated_message_list_spacing_in_scrollback_and_transcript ();
    raw_mode_toggle_transcript_snapshot ();
    image_generation_call_renders_saved_path ();
    session_configured_event ();
    unified_exec_interaction_cell_retains_detailed_input ();
    unified_exec_interaction_cell_retains_detailed_wait ();
    final_message_separator_preserves_runtime_metrics_for_short_turns ();
    runtime_metrics_label_rounds_fractional_tbt_milliseconds ();
    final_message_separator_includes_worked_label_after_one_minute ();
    ps_output_empty_snapshot ();
    session_info_availability_nux_tooltip_snapshot ();
    session_info_preserves_styled_tooltip_links ();
    session_info_first_event_only_commits_the_header ();
    session_info_hides_tooltips_when_disabled ();
    ps_output_multiline_snapshot ();
    ps_output_multiline_long_command_snapshot ();
    cyber_policy_error_event_snapshot ();
    cyber_policy_error_event_astra_snapshot ();
    cyber_policy_error_event_available_snapshot ();
    safety_access_block_event_snapshot ();
    cyber_policy_error_event_narrow_snapshot ();
    ps_output_long_command_snapshot ();
    ps_output_halfwidth_sound_marks_snapshot ();
    ps_output_many_sessions_snapshot ();
    ps_output_chunk_leading_whitespace_snapshot ();
    error_event_oversized_input_snapshot ();
    error_event_gateway_device_login_snapshot ();
    error_event_bedrock_expired_signature_snapshot ();
    mcp_tools_output_from_statuses_renders_status_only_servers ();
    mcp_tools_output_from_statuses_renders_verbose_inventory ();
    empty_agent_message_cell_transcript ();
    prefixed_wrapped_history_cell_indents_wrapped_lines ();
    prefixed_wrapped_history_cell_does_not_split_url_like_token ();
    unified_exec_interaction_details_do_not_split_url_like_stdin_token ();
    prefixed_wrapped_history_cell_height_matches_wrapped_rendering ();
    unified_exec_interaction_details_wrap_long_input ();
    web_search_history_cell_snapshot ();
    standalone_unix_update_available_history_cell_snapshot ();
    standalone_windows_update_available_history_cell_snapshot ();
    pnpm_update_available_history_cell_snapshot ();
    web_search_history_cell_without_detail_snapshot ();
    web_search_history_cell_truncates ();
    web_search_history_cell_short_query_does_not_wrap ();
    web_search_history_cell_transcript_snapshot ();
    active_mcp_tool_call_snapshot ();
    code_mode_tool_call_uses_title_and_preserves_full_transcript ();
    code_mode_tool_call_preserves_failure_details ();
    mcp_inventory_loading_snapshot ();
    mcp_inventory_loading_without_animations_is_stable ();
    thread_recap_loading_without_animations_snapshot ();
    completed_mcp_tool_call_success_snapshot ();
    completed_mcp_tool_call_image_after_text_snapshot ();
    completed_mcp_tool_call_accepts_data_url_image_blocks ();
    completed_mcp_tool_call_multiple_image_blocks_snapshot ();
    completed_mcp_tool_call_error_snapshot ();
    completed_mcp_tool_call_multiple_outputs_snapshot ();
    completed_mcp_tool_call_wrapped_outputs_snapshot ();
    completed_mcp_tool_call_multiple_outputs_inline_snapshot ();
    session_header_clamps_to_narrow_width ();
    session_header_indicates_yolo_mode ();
    session_header_truncates_halfwidth_directory ();
    yolo_mode_includes_managed_full_access_profiles ();
    yolo_mode_excludes_external_sandbox_profiles ();
    session_header_directory_center_truncates ();
    session_header_directory_front_truncates_long_segment ();
    coalesces_sequential_reads_within_one_call ();
    coalesces_reads_across_multiple_calls ();
    coalesced_reads_dedupe_names ();
    multiline_command_wraps_with_extra_indent_on_subsequent_lines ();
    single_line_command_compact_when_fits ();
    single_line_command_wraps_with_four_space_continuation ();
    single_line_command_over_highlight_limit_uses_plain_text_fallback ();
    multiline_command_without_wrap_uses_branch_then_eight_spaces ();
    multiline_command_both_lines_wrap_with_correct_prefixes ();
    stderr_tail_more_than_five_lines_snapshot ();
    ran_cell_multiline_with_stderr_snapshot ();
    user_history_cell_wraps_and_prefixes_each_line_snapshot ();
    user_history_cell_wraps_long_urls_inside_the_message_gutter ();
    user_history_cell_renders_remote_image_urls ();
    user_image_labels_follow_the_painted_prompt_surface ();
    user_history_cell_summarizes_inline_data_urls ();
    user_history_cell_numbers_multiple_remote_images ();
    user_history_cell_height_matches_rendered_lines_with_remote_images ();
    user_history_cell_trims_trailing_blank_message_lines ();
    user_history_cell_trims_trailing_blank_message_lines_with_text_elements ();
    render_uses_wrapping_for_long_url_like_line ();
    plan_update_with_note_and_wrapping_snapshot ();
    plan_update_without_note_snapshot ();
    plan_update_does_not_split_url_like_tokens_in_note_or_step ();
    reasoning_summary_block ();
    reasoning_summary_height_matches_wrapped_rendering_for_url_like_content ();
    reasoning_summary_block_returns_reasoning_cell_when_feature_disabled ();
    reasoning_summary_block_respects_config_overrides ();
    reasoning_summary_block_falls_back_when_header_is_missing ();
    reasoning_summary_block_falls_back_when_summary_is_missing ();
    reasoning_summary_block_keeps_title_only_summary_in_expanded_transcript ();
    reasoning_summary_block_splits_header_and_summary_when_present ();
    reasoning_summary_block_hides_empty_html_comment_parts ();
    reasoning_summary_block_preserves_bold_content_after_empty_html_comment_part ();
    reasoning_summary_block_strips_header_after_leading_empty_part ();
    reasoning_summary_block_drops_empty_part_after_real_content ();
    reasoning_summary_block_preserves_literal_html_comment ();
    deprecation_notice_renders_summary_with_details ();
    legacy_zsh_migration_notice_snapshot ();
    agent_markdown_cell_renders_source_at_different_widths ();
    agent_markdown_cell_does_not_split_words_after_inline_markdown ();
    streamed_agent_list_paragraph_preserves_item_indent_when_wrapped ();
    agent_markdown_cell_narrow_width_shows_prefix_only ();
    wrapped_and_prefixed_cells_handle_tiny_widths ();
    render_clears_area_when_cell_content_shrinks ();
    agent_markdown_cell_survives_insert_history_rewrap ();
    consolidation_walker_replaces_agent_message_cells () ]
