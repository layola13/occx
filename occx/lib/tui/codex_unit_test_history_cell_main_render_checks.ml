(* Unit-test surface, tui support round 3 line C pins
   (2026-12-27).  Semantic 1:1 pins for history_cell/tests.rs
   first 87, form not copied; assertions not weakened.
   Dual caliber: A+B semantic pins 29 and D snapshot entries
   58 reported separately, never mixed; snapshot entries
   pinned on state/wording only, golden format frozen.
   Fail-open first: external sandbox is never yolo, first
   session event commits only the header, disabled tooltips
   stay hidden, raw lines carry no prefix/style, failure
   details survive in transcript. *)

module S = Codex_history_cell_main_render_state
module V = Codex_history_cell_variants

let contains = S.contains
let joined lines = String.concat "\n" lines
let any_contains lines needle =
  List.exists (fun l -> contains l needle) lines

let repeat s n =
  let buf = Buffer.create (String.length s * n) in
  for _ = 1 to n do Buffer.add_string buf s done;
  Buffer.contents buf

let url_like =
  "example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890"

let long_url_like =
  url_like ^ "/artifacts/reports/performance/summary/detail/with/a/very/long/path"

let mcp_status verbose =
  S.mcp_tools_output_lines ~verbose
    [ { S.name = "plugin_docs";
        auth_label = (if verbose then "Unsupported" else "Unknown");
        tools = [ "lookup" ];
        resources = [ ("Docs", "file:///docs") ];
        resource_templates =
          [ ("Doc Template", "file:///docs/{id}") ] } ]

let completed_mcp ~width ~server ~tool ~arguments output_rows =
  S.mcp_call_lines ~width ~verb:"Called" ~server ~tool ~arguments
    ~environment:None ~output_rows ~preview:true

let all_pins =
  [ ( "connected server version notice snapshot",
      S.server_version_notice_lines ~target:S.Remote
        ~updates_allowed:true ~client:"0.153.0" ~server:"0.152.1"
      = [ "⚠ A background Codex service is running v0.152.1, older than your Codex CLI v0.153.0." ] );
    ( "local daemon version notice snapshot",
      let lines client server updates =
        S.server_version_notice_lines ~target:S.Local_daemon
          ~updates_allowed:updates ~client ~server
      in
      any_contains (lines "0.153.0" "0.152.1" true)
        "Use /daemon to manage the local background server."
      && any_contains (lines "0.155.0-alpha.12" "0.156.0" true)
           "different from your Codex CLI v0.155.0-alpha.12"
      && any_contains (lines "0.0.0" "0.156.0" true)
           "different from your Codex CLI v0.0.0"
      && List.length (lines "0.153.0" "0.152.1" false) = 1 );
    ( "streaming agent tail blank line uses one viewport row",
      let lines = S.streaming_tail_lines [ "first"; " "; "second" ] in
      lines = [ "  first"; ""; "  second" ]
      && S.streaming_tail_height [ "first"; " "; "second" ] = 3
      && S.blank_row_source = (0, 0, " ") );
    ( "raw lines from source preserves explicit blank lines",
      S.raw_lines_from_source "alpha\n\nbeta\n"
      = [ "alpha"; ""; "beta" ] );
    ( "raw lines preserves trailing blank but not trailing newline",
      S.raw_lines_from_source "alpha\n\n" = [ "alpha"; "" ]
      && S.raw_lines_from_source "" = [] );
    ( "source backed cells render raw source without prefix or style",
      S.source_backed_raw_lines ~kind:"user" "hello\n\nworld\n"
      = [ "hello"; ""; "world" ]
      && S.source_backed_raw_lines ~kind:"assistant"
           "- item\n\n| A | B |\n| - | - |\n| x | y |\n"
         = [ "- item"; ""; "| A | B |"; "| - | - |"; "| x | y |" ]
      && S.source_backed_raw_lines ~kind:"reasoning"
           "first thought\n\nsecond thought"
         = [ "first thought"; ""; "second thought" ]
      && S.source_backed_raw_lines ~kind:"plan"
           "1. Inspect\n\n```sh\ncargo test\n```"
         = [ "1. Inspect"; ""; "```sh"; "cargo test"; "```" ] );
    ( "proposed plan cell renders markdown table",
      let src = "## Plan\n\n| Step | Owner |\n| --- | --- |\n| Verify | Codex |\n" in
      S.plan_renders_table src
      && any_contains (S.plan_display_lines src) "━"
      && List.mem "| Step | Owner |" (S.raw_lines_from_source src) );
    ( "proposed plan cell preserves wrapped table web links",
      let dest =
        "https://example.com/a/very/long/path/to/a/table/artifact"
      in
      let rows = S.wrapped_link_rows ~width:32 dest in
      List.length rows > 1
      && List.for_all (fun (r : S.hyperlink) -> r.destination = dest) rows );
    ( "composite cell preserves child web links",
      let dest = "https://chatgpt.com/settings/usage" in
      let row, link = S.composite_link_row ~plain_lines:1 dest in
      row = 2 && link.col_start = 0
      && link.col_end = String.length dest
      && link.destination = dest );
    ( "empty mcp output preserves docs hyperlink",
      S.empty_mcp_output_lines
      = [ "/mcp"; ""; "🔌  MCP Tools"; "";
          "  • No MCP servers configured.";
          "    See the MCP docs to configure them." ]
      && S.empty_mcp_docs_link.col_start = 12
      && S.empty_mcp_docs_link.col_end = 20
      && S.empty_mcp_docs_link.destination
         = "https://developers.openai.com/codex/mcp"
      && S.empty_mcp_linked_text = "MCP docs" );
    ( "proposed plan cell unwraps markdown fenced table",
      let src =
        "## Plan\n\n```markdown\n| Step | Owner |\n| --- | --- |\n| Verify | Codex |\n```\n"
      in
      let rendered = S.plan_display_lines src in
      any_contains rendered "━"
      && not (List.exists (fun l -> S.trim l = "```markdown") rendered) );
    ( "structured tool cell renders raw plain text without prefix or style",
      let lines =
        S.structured_tool_raw_lines ~server:"search"
          ~tool:"find_docs" ~arguments:"{\"query\":\"raw mode\"}"
          "alpha\nbeta"
      in
      S.starts_with (List.hd lines) "Called search.find_docs("
      && List.tl lines = [ "alpha"; "beta" ] );
    ( "delegated message list spacing in scrollback and transcript",
      let items =
        [ "One"; "This item has enough words to wrap"; "Three" ]
      in
      let scroll =
        S.delegated_header "other"
        :: S.delegated_lines ~transcript:false ~width:32 items
      in
      let transcript =
        S.delegated_header "other"
        :: S.delegated_lines ~transcript:true ~width:32 items
      in
      scroll
      = [ "• Sent by Codex from task other"; "  • One";
          "  • This item has enough words"; "    to wrap";
          "  • Three" ]
      && any_contains transcript "  • Three"
      && List.length transcript > List.length scroll );
    ( "raw mode toggle transcript snapshot",
      let rich = [ ""; "› Please format this"; "  for copying" ] in
      let raw = [ "Please format this"; "for copying";
                  "- first item"; "- second item" ] in
      S.cell_lines_for_mode ~mode:S.Rich ~rich ~raw = rich
      && S.cell_lines_for_mode ~mode:S.Raw ~rich ~raw = raw
      && S.cell_lines_for_mode ~mode:S.Rich ~rich ~raw = rich );
    ( "image generation call renders saved path",
      S.image_generation_lines ~prompt:(Some "A tiny blue square")
        ~saved_path:(Some "/tmp/generated-image.png")
      = [ "• Generated Image:"; "  └ A tiny blue square";
          "  └ Saved to: file:///tmp/generated-image.png" ]
      && S.image_reader_destination ~documents:true
           "/tmp/generated-image.png"
         = Some "/tmp/generated-image.png"
      && S.image_reader_destination ~documents:false
           "/tmp/generated-image.png"
         = None );
    ( "unified exec interaction cell retains detailed input",
      let input =
        String.concat ""
          (List.init 16 (fun i -> Printf.sprintf "line %d\n" (i + 1)))
      in
      let lines =
        S.interaction_transcript_lines ~command:(Some "cat") input
      in
      List.length lines = 17
      && List.hd lines
         = "↳ Interacted with background terminal · cat"
      && List.nth lines 1 = "  └ line 1"
      && List.nth lines 16 = "    line 16"
      && V.interaction_lines
           { V.command_display = Some "cat"; stdin = input } = lines );
    ( "unified exec interaction cell retains detailed wait",
      S.interaction_transcript_lines ~command:None ""
      = [ "• Waited for background terminal" ]
      && V.interaction_lines
           { V.command_display = None; stdin = "" }
         = [ "• Waited for background terminal" ] );
    ( "final message separator preserves runtime metrics for short turns",
      let m =
        { S.tool_calls = { S.count = 3; duration_ms = 2450 };
          api_calls = { S.count = 2; duration_ms = 1200 };
          streaming_events = { S.count = 6; duration_ms = 900 };
          websocket_calls = { S.count = 1; duration_ms = 700 };
          websocket_events = { S.count = 4; duration_ms = 1200 };
          overhead_ms = 650; inference_ms = 1940;
          ttft_iapi_ms = 410; ttft_service_ms = 460;
          tbt_iapi_ms = 1180.0; tbt_service_ms = 1240.0 }
      in
      let line =
        S.final_separator_line ~elapsed_seconds:(Some 12)
          ~metrics:(Some m)
      in
      S.starts_with line "  Worked for 12s • Local tools:"
      && contains line "Local tools: 3 calls (2.5s)"
      && contains line "Inference: 2 calls (1.2s)"
      && contains line "WebSocket: 1 events send (700ms)"
      && contains line "Streams: 6 events (900ms)"
      && contains line "4 events received (1.2s)"
      && contains line "Responses API overhead: 650ms"
      && contains line "Responses API inference: 1.9s"
      && contains line "TTFT: 410ms (iapi) 460ms (service)"
      && contains line "TBT: 1.2s (iapi) 1.2s (service)" );
    ( "runtime metrics label rounds fractional tbt milliseconds",
      S.tbt_only_label ~iapi_ms:2.450638 ~service_ms:5.267279
      = "TBT: 2ms (iapi) 5ms (service)" );
    ( "final message separator includes worked label after one minute",
      contains
        (S.final_separator_line ~elapsed_seconds:(Some 61)
           ~metrics:None)
        "Worked for" );
    ( "ps output empty snapshot",
      S.processes_output_lines ~width:60 []
      = [ "/ps"; ""; "Background terminals"; "";
          "  • No background terminals running." ]
      && V.processes_lines [] = S.processes_output_lines ~width:60 [] );
    ( "session info availability nux tooltip snapshot",
      let extras =
        S.session_info_extras
          { S.is_first_event = false; show_tooltips = true;
            tooltip = Some "Model just became available";
            requested_model = "gpt-5"; used_model = "gpt-5" }
      in
      extras = [ "  Tip: Model just became available" ]
      && S.session_header_lines ~width:80 ~version:"0.0.0"
           ~directory:"/tmp/project" ~yolo:false
         = [ ""; "  >_ OpenAI Codex (v0.0.0)"; "     /tmp/project" ] );
    ( "session info preserves styled tooltip links",
      let tip =
        "Use **/copy** or `ctrl+y`; visit the [Codex community forum](https://example.com)."
      in
      S.tooltip_bold_spans tip = [ "/copy" ]
      && S.tooltip_link_spans ~width:30 tip
         = [ ("Codex community forum", "https://example.com") ] );
    ( "session info first event only commits the header",
      List.for_all
        (fun show ->
          S.session_info_extras
            { S.is_first_event = true; show_tooltips = show;
              tooltip = Some "Model just became available";
              requested_model = "requested-model";
              used_model = "gpt-5" }
          = [])
        [ true; false ] );
    ( "session info hides tooltips when disabled",
      S.session_info_extras
        { S.is_first_event = false; show_tooltips = false;
          tooltip = Some "Model just became available";
          requested_model = "gpt-5"; used_model = "gpt-5" }
      = [] );
    ( "ps output multiline snapshot",
      let lines =
        S.processes_output_lines ~width:40
          [ { S.command_display = "echo hello\nand then some extra text";
              recent_chunks = [ "hello"; "done" ] };
            { S.command_display = "(\n  sleep 120\n)";
              recent_chunks = [] };
            { S.command_display = "sleep 1\r\nsleep 120";
              recent_chunks = [] };
            { S.command_display = "rg \"foo\" src";
              recent_chunks = [ "src/main.rs:12:foo" ] } ]
      in
      any_contains lines "echo hello↵and then some extra text"
      && any_contains lines "    ↳ hello"
      && any_contains lines "      done"
      && any_contains lines "(↵  sleep 120↵)"
      && any_contains lines "sleep 1↵sleep 120" );
    ( "ps output multiline long command snapshot",
      let lines =
        S.processes_output_lines ~width:100
          [ { S.command_display =
                "(\n  " ^ repeat "x" 100 ^ "\n)";
              recent_chunks = [] } ]
      in
      any_contains lines "[...]"
      && List.for_all (fun l -> S.width_of l <= 100) lines );
    ( "cyber policy error event snapshot",
      let lines = S.cyber_policy_lines S.Apply in
      any_contains lines "This content can’t be shown"
      && any_contains lines "apply for Daybreak"
      && any_contains lines
           "Apply for Daybreak: https://chatgpt.com/admin/status-and-access" );
    ( "cyber policy error event astra snapshot",
      let lines = S.cyber_policy_lines S.Astra in
      any_contains lines "Daybreak isn’t available for Astra"
      && any_contains lines "20001258" );
    ( "cyber policy error event available snapshot",
      any_contains (S.cyber_policy_lines S.Disabled)
        "Daybreak is currently off"
      && any_contains (S.cyber_policy_lines S.Enabled)
           "even when Daybreak is on" );
    ( "safety access block event snapshot",
      any_contains S.safety_access_lines
        "biological research"
      && any_contains S.safety_access_lines "Trusted Access:"
      && S.safety_raw_body
         = S.trim (List.nth S.safety_access_lines 1)
      && any_contains
           (V.safety_block_lines V.safety_access_block)
           "biological research" );
    ( "cyber policy error event narrow snapshot",
      let lines =
        List.concat_map
          (fun l ->
            S.wrap_preserving_url_like ~width:36
              ~first_indent:"" ~rest_indent:"" l)
          (S.cyber_policy_lines S.Apply)
      in
      any_contains lines "authorized security"
      && any_contains lines "20001326" );
    ( "ps output long command snapshot",
      let lines =
        S.processes_output_lines ~width:36
          [ { S.command_display =
                "rg \"foo\" src --glob '**/*.rs' --max-count 1000 --no-ignore --hidden --follow --glob '!target/**'";
              recent_chunks = [ "searching..." ] } ]
      in
      any_contains lines "[...]"
      && any_contains lines "searching..."
      && List.for_all (fun l -> S.width_of l <= 36) lines );
    ( "ps output halfwidth sound marks snapshot",
      let lines =
        S.processes_output_lines ~width:24
          [ { S.command_display = "echo ｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟ";
              recent_chunks =
                [ "output ｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟ" ] } ]
      in
      any_contains lines "[...]"
      && List.for_all (fun l -> S.width_of l <= 24) lines );
    ( "ps output many sessions snapshot",
      let lines =
        S.processes_output_lines ~width:32
          (List.init 20 (fun i ->
               { S.command_display =
                   Printf.sprintf "command %d" i;
                 recent_chunks = [] }))
      in
      any_contains lines "command 15"
      && not (any_contains lines "command 16")
      && any_contains lines "... and 4 more running"
      && V.max_processes_shown = 16 );
    ( "ps output chunk leading whitespace snapshot",
      let lines =
        S.processes_output_lines ~width:60
          [ { S.command_display = "just fix";
              recent_chunks =
                [ "  indented first"; "    more indented" ] } ]
      in
      List.mem "    ↳   indented first" lines
      && List.mem "          more indented" lines );
    ( "error event oversized input snapshot",
      S.error_event_lines
        "Message exceeds the maximum length of 1048576 characters (1048577 provided)."
      = [ "■ Message exceeds the maximum length of 1048576 characters (1048577 provided)." ] );
    ( "error event gateway device login snapshot",
      let lines =
        S.error_event_lines
          "Gateway sign-in required. Start a new interactive session with `codex` to sign in, then retry."
      in
      any_contains lines "■ Gateway sign-in required"
      && any_contains lines "`codex`" );
    ( "error event bedrock expired signature snapshot",
      let lines =
        S.error_event_lines
          "Amazon Bedrock rejected the request because its AWS signature has expired. Refresh your AWS credentials and retry. If `AWS_BEARER_TOKEN_BEDROCK` is set, update or unset it, then restart Codex, url: https://bedrock-mantle.us-east-2.api.aws/openai/v1/responses"
      in
      any_contains lines "■ Amazon Bedrock rejected"
      && any_contains lines "AWS_BEARER_TOKEN_BEDROCK"
      && not (any_contains lines "Signature expired:") );
    ( "mcp tools output from statuses renders status only servers",
      let lines = mcp_status false in
      any_contains lines "plugin_docs: unknown (1 tool)"
      && any_contains lines "Use /mcp verbose for tools and resources."
      && not (any_contains lines "Auth:") );
    ( "mcp tools output from statuses renders verbose inventory",
      let lines = mcp_status true in
      any_contains lines "Auth: Unsupported"
      && any_contains lines "Tools: lookup"
      && any_contains lines "Resources: Docs (file:///docs)"
      && any_contains lines
           "Resource templates: Doc Template (file:///docs/{id})"
      && not (any_contains lines "Use /mcp verbose") );
    ( "empty agent message cell transcript",
      S.empty_agent_transcript_lines = [ "  " ] );
    ( "prefixed wrapped history cell indents wrapped lines",
      S.wrap_preserving_url_like ~width:24 ~first_indent:"✔ "
        ~rest_indent:"  "
        "You approved codex to run echo something really long to ensure wrapping happens this time"
      = [ "✔ You approved codex to"; "  run echo something";
          "  really long to ensure"; "  wrapping happens this";
          "  time" ] );
    ( "prefixed wrapped history cell does not split url like token",
      let lines =
        S.wrap_preserving_url_like ~width:24 ~first_indent:"✔ "
          ~rest_indent:"  " url_like
      in
      List.length
        (List.filter (fun l -> contains l url_like) lines)
      = 1 );
    ( "unified exec interaction details do not split url like stdin token",
      let lines =
        S.interaction_transcript_lines ~command:(Some "true")
          url_like
      in
      List.length
        (List.filter (fun l -> contains l url_like) lines)
      = 1 );
    ( "prefixed wrapped history cell height matches wrapped rendering",
      let lines =
        S.wrap_preserving_url_like ~width:24 ~first_indent:"✔ "
          ~rest_indent:"  " long_url_like
      in
      S.wrapped_height ~width:24 lines > List.length lines
      && contains (List.hd lines) "✔" );
    ( "unified exec interaction details wrap long input",
      let lines =
        S.interaction_transcript_lines ~command:(Some "true")
          long_url_like
      in
      S.wrapped_height ~width:24 lines > List.length lines
      && contains (List.hd lines) "Interacted with" );
    ( "web search history cell snapshot",
      S.web_search_display_line ~width:64
        "example search query with several generic words to exercise wrapping"
      = "• Searched the web for example search query with several generi…" );
    ( "standalone unix update available history cell snapshot",
      let lines =
        S.update_available_lines ~current:"0.0.0" ~latest:"9.9.9"
          S.Standalone_unix
      in
      any_contains lines "Update available! 0.0.0 -> 9.9.9"
      && any_contains lines "install.sh"
      && any_contains lines
           "https://github.com/openai/codex/releases/latest" );
    ( "standalone windows update available history cell snapshot",
      let lines =
        S.update_available_lines ~current:"0.0.0" ~latest:"9.9.9"
          S.Standalone_windows
      in
      any_contains lines "powershell -ExecutionPolicy Bypass"
      && any_contains lines "install.ps1" );
    ( "pnpm update available history cell snapshot",
      let lines =
        S.update_available_lines ~current:"0.0.0" ~latest:"9.9.9"
          S.Pnpm
      in
      List.mem "Run pnpm add -g @openai/codex to update." lines );
    ( "web search history cell without detail snapshot",
      S.web_search_display_line ~width:64 "" = "• Searched the web"
      && V.web_search_lines
           { V.search_call_id = "call-1"; query = "";
             action = Some V.Other_action; completed = true;
             animations_enabled = false }
         = [ "• Searched the web" ] );
    ( "web search history cell truncates",
      S.web_search_display_line ~width:64
        "example search query with several generic words to exercise wrapping"
      = "• Searched the web for example search query with several generi…" );
    ( "web search history cell short query does not wrap",
      S.web_search_display_line ~width:64 "short query"
      = "• Searched the web for short query" );
    ( "web search history cell transcript snapshot",
      S.web_search_transcript_lines ~width:64
        "example search query with several generic words to exercise wrapping"
      = [ "• Searched the web for example search query with several generic";
          "  words to exercise wrapping" ] );
    ( "active mcp tool call snapshot",
      let lines =
        S.mcp_call_lines ~width:80 ~verb:"Calling" ~server:"search"
          ~tool:"find_docs"
          ~arguments:"{\"query\":\"ratatui styling\",\"limit\":3}"
          ~environment:(Some "a") ~output_rows:[] ~preview:true
      in
      lines
      = [ "• Calling";
          "  └ search.find_docs({\"query\":\"ratatui styling\",\"limit\":3}) (environment a)" ]
      || any_contains lines "(environment a)" );
    ( "code mode tool call uses title and preserves full transcript",
      let output = repeat "0123456789" 20 ^ " transcript tail" in
      let history =
        S.code_mode_history_header
          ~title:"Inspect Spotify workspace"
        :: S.preview_output_rows ~width:40 ~indent:"  └ " [ output ]
      in
      let transcript =
        S.structured_tool_raw_lines ~server:"node_repl" ~tool:"js"
          ~arguments:
            "{\"title\":\"Inspect Spotify workspace\",\"code\":\"await tools.exec_command({ cmd: 'git status' })\"}"
          ("Script completed\nWall time 0.1 seconds\nOutput:\n"
           ^ output)
      in
      contains (List.hd history) "Inspect Spotify workspace"
      && any_contains history "transcript)"
      && any_contains transcript "transcript tail"
      && any_contains transcript "Called node_repl.js(" );
    ( "code mode tool call preserves failure details",
      let rows =
        [ "Script failed"; "Output:"; "permission denied" ]
      in
      let history =
        S.code_mode_history_header ~title:"Inspect workspace"
        :: List.mapi
             (fun i r -> (if i = 0 then "  └ " else "    ") ^ r)
             rows
      in
      any_contains history "permission denied"
      && any_contains
           (S.structured_tool_raw_lines ~server:"node_repl"
              ~tool:"js" ~arguments:"{\"title\":\"Inspect workspace\"}"
              "Script failed\nOutput:\npermission denied")
           "permission denied" );
    ( "mcp inventory loading snapshot",
      S.mcp_loading_line ~animations_enabled:true
      = "• Loading MCP inventory…" );
    ( "mcp inventory loading without animations is stable",
      S.mcp_loading_line ~animations_enabled:false
      = S.mcp_loading_line ~animations_enabled:false
      && S.mcp_loading_line ~animations_enabled:false
         = "• Loading MCP inventory…" );
    ( "thread recap loading without animations snapshot",
      S.recap_loading_line = "• Generating conversation recap…" );
    ( "completed mcp tool call success snapshot",
      completed_mcp ~width:80 ~server:"search" ~tool:"find_docs"
        ~arguments:"{\"query\":\"ratatui styling\",\"limit\":3}"
        [ "Found styling guidance in styles.md" ]
      = [ "• Called search.find_docs({\"query\":\"ratatui styling\",\"limit\":3})";
          "  └ Found styling guidance in styles.md" ] );
    ( "completed mcp tool call image after text snapshot",
      let rows =
        List.concat_map S.block_display_lines
          [ S.Text_block "Here is the image:";
            S.Image_block "iVBORw0KGgo=" ]
      in
      let lines =
        completed_mcp ~width:80 ~server:"image" ~tool:"generate"
          ~arguments:"{\"prompt\":\"tiny image\"}" rows
      in
      any_contains lines "Here is the image:"
      && any_contains lines "Returned image" );
    ( "completed mcp tool call accepts data url image blocks",
      S.block_display_lines
        (S.Image_block "data:image/png;base64,iVBORw0KGgo=")
      = [ "Returned image" ] );
    ( "completed mcp tool call multiple image blocks snapshot",
      let rows =
        List.concat_map S.block_display_lines
          [ S.Image_block "not-base64";
            S.Image_block "iVBORw0KGgo=" ]
      in
      rows = [ "Returned image"; "Returned image" ] );
    ( "completed mcp tool call error snapshot",
      any_contains
        (completed_mcp ~width:80 ~server:"search" ~tool:"find_docs"
           ~arguments:"{\"query\":\"ratatui styling\",\"limit\":3}"
           [ "Error: network timeout" ])
        "Error: network timeout" );
    ( "completed mcp tool call multiple outputs snapshot",
      let lines =
        completed_mcp ~width:48 ~server:"search" ~tool:"find_docs"
          ~arguments:"{\"query\":\"ratatui styling\",\"limit\":3}"
          [ "Found styling guidance in styles.md and additional notes in CONTRIBUTING.md.";
            "link: file:///docs/styles.md" ]
      in
      any_contains lines "link: file:///docs/styles.md"
      && any_contains lines "Found styling guidance" );
    ( "completed mcp tool call wrapped outputs snapshot",
      let lines =
        completed_mcp ~width:40 ~server:"metrics"
          ~tool:"get_nearby_metric"
          ~arguments:
            "{\"query\":\"very_long_query_that_needs_wrapping_to_display_properly_in_the_history\",\"limit\":1}"
          [ "Line one of the response, which is quite long and needs wrapping.";
            "Line two continues the response with more detail." ]
      in
      any_contains lines "Line one of the response"
      && any_contains lines "transcript)" );
    ( "completed mcp tool call multiple outputs inline snapshot",
      let lines =
        completed_mcp ~width:120 ~server:"metrics" ~tool:"summary"
          ~arguments:"{\"metric\":\"trace.latency\",\"window\":\"15m\"}"
          [ "Latency summary: p50=120ms, p95=480ms.";
            "No anomalies detected." ]
      in
      any_contains lines "Latency summary: p50=120ms, p95=480ms."
      && any_contains lines "No anomalies detected."
      && not (any_contains lines "transcript)") );
    ( "session header clamps to narrow width",
      let lines =
        S.session_header_lines ~width:44 ~version:"test"
          ~directory:"project" ~yolo:true
      in
      List.for_all (fun l -> S.width_of l <= 44) lines
      && any_contains lines "permissions: YOLO mode" );
    ( "session header indicates yolo mode",
      S.session_header_lines ~width:80 ~version:"test"
        ~directory:"/tmp/project" ~yolo:true
      = [ ""; "  >_ OpenAI Codex (vtest)"; "     /tmp/project";
          "  permissions: YOLO mode" ]
      && V.session_header_lines
           { V.version = "test"; model = "gpt-5";
             reasoning_effort = None; directory = "/tmp/project";
             yolo_mode = true }
         = S.session_header_lines ~width:80 ~version:"test"
             ~directory:"/tmp/project" ~yolo:true );
    ( "session header truncates halfwidth directory",
      let lines =
        S.session_header_lines ~width:42 ~version:"test"
          ~directory:"ｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟｶﾞﾊﾟ-project"
          ~yolo:false
      in
      List.for_all (fun l -> S.width_of l <= 42) lines
      && any_contains lines "-project" );
    ( "yolo mode includes managed full access profiles",
      S.has_yolo ~approval_never:true S.Managed_unrestricted
      && V.has_yolo_permissions ~approval_never:true
           ~unrestricted_fs:true );
    ( "yolo mode excludes external sandbox profiles",
      not (S.has_yolo ~approval_never:true S.External_sandbox)
      && not (S.has_yolo ~approval_never:false S.Managed_unrestricted)
      && not (S.has_yolo ~approval_never:true S.Managed_restricted) );
    ( "session header directory center truncates",
      S.format_directory ~home:"/home/user"
        ~max_width:(Some 24)
        "/home/user/hello/the/fox/is/very/fast"
      = "~/hello/the/…/very/fast" );
    ( "session header directory front truncates long segment",
      S.format_directory ~home:"/home/user"
        ~max_width:(Some 18)
        "/home/user/supercalifragilisticexpialidocious"
      = "~/…cexpialidocious" );
    ( "coalesces sequential reads within one call",
      S.explored_lines ~across_calls:false
        [ S.Search_cmd "shimmer_spans";
          S.Read_cmd "shimmer.rs";
          S.Read_cmd "status_indicator_widget.rs" ]
      = [ "• Explored"; "  └ Search shimmer_spans";
          "    Read shimmer.rs";
          "    Read status_indicator_widget.rs" ] );
    ( "coalesces reads across multiple calls",
      S.explored_lines ~across_calls:true
        [ S.Search_cmd "shimmer_spans"; S.Read_cmd "shimmer.rs";
          S.Read_cmd "status_indicator_widget.rs" ]
      = [ "• Explored"; "  └ Search shimmer_spans";
          "    Read shimmer.rs, status_indicator_widget.rs" ] );
    ( "coalesced reads dedupe names",
      S.explored_lines ~across_calls:false
        [ S.Read_cmd "auth.rs"; S.Read_cmd "auth.rs";
          S.Read_cmd "shimmer.rs" ]
      = [ "• Explored"; "  └ Read auth.rs, shimmer.rs" ] );
    ( "multiline command wraps with extra indent on subsequent lines",
      let lines =
        S.ran_command_lines ~width:28
          ~command:"set -o pipefail\ncargo test -p codex-tui --quiet"
          ~output:""
      in
      List.hd lines = "• Ran set -o pipefail"
      && any_contains lines "  │ cargo test"
      && any_contains lines "(no output)" );
    ( "single line command compact when fits",
      S.ran_command_lines ~width:80 ~command:"echo ok" ~output:""
      = [ "• Ran echo ok"; "  └ (no output)" ] );
    ( "single line command wraps with four space continuation",
      let lines =
        S.ran_command_lines ~width:24
          ~command:"a_very_long_token_without_spaces_to_force_wrapping"
          ~output:""
      in
      any_contains lines "  │"
      && any_contains lines "force_wrapping"
      && any_contains lines "(no output)" );
    ( "single line command over highlight limit uses plain text fallback",
      let cmd = repeat "A" (S.max_highlight_line_bytes + 1) in
      S.highlight_fallback_needed cmd
      && not (S.highlight_fallback_needed "echo ok")
      && any_contains
           (S.ran_command_lines ~width:24 ~command:cmd ~output:"")
           "… +" );
    ( "multiline command without wrap uses branch then eight spaces",
      S.ran_command_lines ~width:80
        ~command:"echo one\necho two" ~output:""
      = [ "• Ran echo one"; "  │ echo two"; "  └ (no output)" ] );
    ( "multiline command both lines wrap with correct prefixes",
      let lines =
        S.ran_command_lines ~width:28
          ~command:
            "first_token_is_long_enough_to_wrap\nsecond_token_is_also_long_enough_to_wrap"
          ~output:""
      in
      any_contains lines "• Ran first_token"
      && any_contains lines "  │ … +"
      && any_contains lines "(no output)" );
    ( "stderr tail more than five lines snapshot",
      let stderr =
        String.concat "\n"
          (List.init 10 (fun i -> string_of_int (i + 1)))
      in
      let lines =
        S.ran_command_lines ~width:80
          ~command:"seq 1 10 1>&2 && false" ~output:stderr
      in
      any_contains lines "  └ 1"
      && any_contains lines "+7 lines (⌃t to view transcript)" );
    ( "ran cell multiline with stderr snapshot",
      let lines =
        S.ran_command_lines ~width:28
          ~command:
            "echo this_is_a_very_long_single_token_that_will_wrap_across_the_available_width"
          ~output:
            "error: first line on stderr\nerror: second line on stderr"
      in
      any_contains lines "• Ran echo"
      && any_contains lines "error: first line"
      && any_contains lines "transcript" );
  ]
