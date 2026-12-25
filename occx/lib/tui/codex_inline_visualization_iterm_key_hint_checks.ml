(* codex inline visualization iterm key hint checks: body transcription.
   Upstream: inline-visualization, insert-history, iTerm session status and key-hint tests
   at 52baeae (47 declarations), as ordered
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

(* ---- src/inline_visualization.rs ---- *)

(* src/inline_visualization.rs:41 *)
let root_resolutions_static =
  "pub(crate) static ROOT_RESOLUTIONS: std::cell::Cell<usize> = const { s \
        td::cell::Cell::new(0) }"

(* src/inline_visualization.rs:42 *)
let code_block_scans_static =
  "pub(crate) static CODE_BLOCK_SCANS: std::cell::Cell<usize> = const { s \
        td::cell::Cell::new(0) }"

(* ---- src/inline_visualization_tests.rs ---- *)

(* src/inline_visualization_tests.rs:15 *)
let context_with_fragment () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"temp codex home\");";
      Setup "let thread_id = ThreadId::new();";
      Setup "let context = InlineVisualizationContext::new(codex_home.path(), t \
            hread_id) .expect(\"UUIDv7 thread id should provide a timestamp\") \
            ;";
      Act "fs::create_dir_all(&context.thread_dir).expect(\"create visualizat \
            ion directory\");";
      Act "fs::write(context.thread_dir.join(\"chart.html\"), fragment).expec \
            t(\"write fragment\");";
      Act "(codex_home, context)" ]

(* src/inline_visualization_tests.rs:26 *)
let unterminated_visualization_preview_uses_the_stream_context () =
  scenario
    [ Setup "let (codex_home, context) = context_with_fragment(\"<div>chart</di \
            v>\");";
      Setup "let mut controller = StreamController::new_with_inline_visualizati \
            ons( Some(80), codex_home.path(), HistoryRenderMode::Rich, Some(co \
            ntext...";
      Act "controller.push(\"::codex-inline-vis{file=\\\"chart.html\\\"}\");";
      Setup "let lines = crate::terminal_hyperlinks::visible_lines(controller.c \
            urrent_tail_lines());";
      Check "assert_eq!( line_text(&lines[0]), \"Open chart visualization in th \
            e browser\" );";
      Check "assert_eq!(controller.queued_lines(), 0);" ]

(* src/inline_visualization_tests.rs:44 *)
let granted_visualization_root_overrides_thread_id_derived_root () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"temp codex home\");";
      Setup "let granted_context = InlineVisualizationContext::new(codex_home.p \
            ath(), ThreadId::new()) .expect(\"granted context\");";
      Act "fs::create_dir_all(&granted_context.thread_dir).expect(\"create gr \
            anted directory\");";
      Act "fs::write( granted_context.thread_dir.join(\"chart.html\"), \"<div \
            >chart</div>\", ) .expect(\"write fragment\");";
      Setup "let context = InlineVisualizationContext::new_with_writable_roots( \
             codex_home.path(), &relative_thread_dir(ThreadId::new()).expect( \
            \"defau...";
      Check "assert!(context.link_for(\"chart.html\").is_some());" ]

(* src/inline_visualization_tests.rs:67 *)
let viewer_cache_must_be_protected () =
  scenario
    [ Setup "let (codex_home, granted_context) = context_with_fragment(\"<div>c \
            hart</div>\");";
      Setup "let thread_id = ThreadId::new();";
      Act "use crate::legacy_core::config::ConfigBuilder;";
      Act "use codex_config::LoaderOverrides;";
      Act "use codex_protocol::models::PermissionProfile;";
      Act "use codex_protocol::permissions::NetworkSandboxPolicy;";
      Setup "let mut config = ConfigBuilder::default() .codex_home(codex_home.p \
            ath().to_path_buf()) .fallback_cwd(Some(granted_context.thread_dir \
            )) .l...";
      Setup "let profile = PermissionProfile::workspace_write_with( &[], Networ \
            kSandboxPolicy::Restricted, /*exclude_tmpdir_env_var*/ true, /*exc \
            lude_...";
      Act "config.permissions.set_permission_profile(profile)?;";
      Check "assert!(InlineVisualizationContext::from_config(&config, thread_id \
            ).is_some());";
      Act "std::os::unix::fs::symlink(\"x\".repeat(256), config.cwd.join(\".a \
            gents\"))?;";
      Check "assert!(InlineVisualizationContext::from_config(&config, thread_id \
            ).is_none());";
      Act "Ok(())" ]

(* src/inline_visualization_tests.rs:101 *)
let buffer_to_text () =
  scenario
    [ Act "buffer .content .chunks(usize::from(width)) .map(|row| { row.iter( \
            ) .map(|cell| { let symbol = cell.symbol(); symbol .strip_prefix( \
            \"\\x1b]..." ]

(* src/inline_visualization_tests.rs:124 *)
let rewrites_complete_directive_to_trusted_static_file_placeholder () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment(\"<div>chart</d \
            iv>\");";
      Setup "let rewritten = rewrite_inline_visualizations( \"Before\\n::codex- \
            inline-vis{file=\\\"chart.html\\\"}\\nAfter\", Some(&context), );";
      Check "assert!( rewritten .markdown .starts_with(\"Before\\nOpen chart vi \
            sualization in the browser \\n[\") );";
      Check "assert!(rewritten.markdown.ends_with(\")\\nAfter\"));";
      Check "assert_eq!(rewritten.trusted_file_links.len(), 1);";
      Setup "let destination = rewritten .trusted_file_links .values() .next()  \
            .expect(\"trusted destination\");";
      Check "assert_eq!(destination.destination.scheme(), \"file\");";
      Check "assert!( destination .destination .to_file_path() .expect(\"file U \
            RL\") .is_file() );";
      Check "assert_eq!( destination.display_label, \"Open chart visualization  \
            in the browser\" );";
      Check "assert!(rewritten.markdown.contains(&format!( \" \\n[{}](\", desti \
            nation.markdown_destination_label )));" ]

(* src/inline_visualization_tests.rs:163 *)
let hides_incomplete_streaming_directive () =
  scenario
    [ Setup "let rewritten = rewrite_inline_visualizations( \"Before\\n::codex- \
            inline-vis{file=\\\"chart\", /*context*/ None, );";
      Check "assert_eq!(rewritten.markdown, \"Before\\n\");";
      Check "assert!(rewritten.trusted_file_links.is_empty());" ]

(* src/inline_visualization_tests.rs:174 *)
let hides_incomplete_streaming_content_reference () =
  scenario
    [ Check "for reference in [ \"Before\\n\\u{e200}visualize\\u{e202}{\\\"path \
            \\\":\\\"/tmp/chart\", \"Before\\n\\u{e200}visualize\\u{e202}{\\\" \
            path\\\":\\\"/tmp/chart.ht..." ]

(* src/inline_visualization_tests.rs:187 *)
let unavailable_or_invalid_content_reference_has_explicit_fallback () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment(\"<div>chart</d \
            iv>\");";
      Setup "let outside = tempfile::tempdir().expect(\"outside visualization d \
            irectory\");";
      Setup "let outside_path = outside.path().join(\"chart.html\");";
      Act "fs::write(&outside_path, \"<div>outside</div>\").expect(\"write ou \
            tside fragment\");";
      Setup "let references = [ serde_json::json!({ \"path\": outside_path }).t \
            o_string(), serde_json::json!({ \"path\": \"chart.html\" }).to_str \
            ing(), \"{\\\"...";
      Check "for payload in references { let reference = format!(\"\\u{e200}vis \
            ualize\\u{e202}{payload}\\u{e201}\"); assert_eq!( rewrite_inline_v \
            isualizati..." ]

(* src/inline_visualization_tests.rs:209 *)
let unavailable_artifact_has_explicit_fallback () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"temp codex home\");";
      Setup "let context = InlineVisualizationContext::new(codex_home.path(), T \
            hreadId::new()) .expect(\"UUIDv7 thread id should provide a timest \
            amp\");";
      Check "assert_eq!( rewrite_inline_visualizations(\"::codex-inline-vis{fil \
            e=\\\"missing.html\\\"}\", Some(&context),) .markdown, \"_Visualiz \
            ation unavai..." ]

(* src/inline_visualization_tests.rs:222 *)
let rejects_parent_path_and_non_html_file () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment(\"<div>chart</d \
            iv>\");";
      Check "for file in [\"../chart.html\", \"chart.svg\"] { assert_eq!( rewri \
            te_inline_visualizations( &format!(\"::codex-inline-vis{{file=\\\" \
            {file}\\\"}}\")..." ]

(* src/inline_visualization_tests.rs:238 *)
let rejects_oversized_fragment () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment(\"<div>chart</d \
            iv>\");";
      Setup "let fragment = fs::OpenOptions::new() .write(true) .open(context.t \
            hread_dir.join(\"chart.html\")) .expect(\"open fragment\");";
      Act "fragment .set_len(MAX_FRAGMENT_BYTES + 1) .expect(\"enlarge fragme \
            nt\");";
      Check "assert_eq!( rewrite_inline_visualizations(\"::codex-inline-vis{fil \
            e=\\\"chart.html\\\"}\", Some(&context),) .markdown, \"_Visualizat \
            ion unavaila..." ]

(* src/inline_visualization_tests.rs:256 *)
let viewer_materializes_sandboxed_static_document () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment( \"<div id=\\\" \
            widget\\\"><div class=\\\"viz-controls\\\">controls</div><canvas i \
            d=\\\"chart\\\"></...";
      Setup "let url = context.link_for(\"chart.html\").expect(\"visualization  \
            link\");";
      Check "assert_eq!(url.scheme(), \"file\");";
      Setup "let viewer_path = url.to_file_path().expect(\"viewer file path\");";
      Check "assert_eq!( viewer_path.parent().and_then(Path::file_name), Some(s \
            td::ffi::OsStr::new(\".codex-viewers\")) );";
      Setup "let document = fs::read_to_string(viewer_path).expect(\"read stati \
            c viewer\");";
      Check "assert!(document.contains(\"sandbox=\\\"allow-scripts\\\"\"));";
      Check "assert!(!document.contains(\"allow-same-origin\"));";
      Check "assert!(document.contains(\"script-src 'unsafe-inline' 'unsafe-eva \
            l'\"));";
      Check "assert!(document.contains(\".viz-controls\"));";
      Check "assert!(document.contains(\"https://unpkg.com/@floating-ui/dom@1.7 \
            .4\"));";
      Check "assert!(document.contains(\"https://unpkg.com/lucide@1.17.0\"));";
      Check "assert!(document.contains(\"&lt;canvas id=&quot;chart&quot;&gt;&lt \
            ;/canvas&gt;\"));";
      Check "assert!(document.contains(\"globalThis.chartRendered = true\"));";
      Check "assert!(document.contains(\"Content-Security-Policy\"));";
      Setup "let shell = document .split_once(\" srcdoc=\") .map(|(shell, _)| s \
            hell) .expect(\"viewer shell\");";
      Setup "let contract = format!( \"{shell} srcdoc=\\\"[canonical visualizat \
            ion frame]\\\"></iframe></body></html>\\n\\nembedded frame:\\n- ca \
            nonical contr...";
      Snapshot "insta::assert_snapshot!(\"viewer_document_contract\", contract);" ]

(* src/inline_visualization_tests.rs:290 *)
let viewer_embeds_interactive_controls () =
  scenario
    [ Setup "let (_home, context) = context_with_fragment( r#\"<nav class=\"nav \
             nav-pills\" role=\"tablist\"> <button class=\"nav-link btn-sm\" r \
            ole=\"tab\" ar...";
      Setup "let url = context.link_for(\"chart.html\").expect(\"viewer link\") \
            ;";
      Setup "let document = fs::read_to_string(url.to_file_path().expect(\"view \
            er path\")).expect(\"viewer\");";
      Setup "let (_, srcdoc) = document.split_once(\" srcdoc=\\\"\").expect(\"e \
            mbedded frame\");";
      Setup "let (srcdoc, _) = srcdoc.split_once('\"').expect(\"end of frame\") \
            ;";
      Setup "let frame = srcdoc .replace(\"&lt;\", \"<\") .replace(\"&gt;\", \" \
            >\") .replace(\"&quot;\", \"\\\"\") .replace(\"&#39;\", \"'\") .re \
            place(\"&amp;\", \"&\");";
      Setup "let (head, body) = frame.split_once(\"<body>\").expect(\"frame bod \
            y\");";
      Setup "let (fragment, runtime) = body.split_once(\"<script\").expect(\"co \
            ntrol runtime\");";
      Act "// Snapshot the controls shipped with the fragment, without copyin \
            g the entire runtime. let tags = regex_lite::Regex::new( r#\"<scri \
            pt id=...";
      Setup "let controls = tags .find_iter(runtime) .map(|tag| tag.as_str()) . \
            collect::<Vec<_>>() .join(\"\\n\");";
      Setup "let rules = regex_lite::Regex::new(r\"(?m)^([^{}\\n]+) \\{[^{}]*\\ \
            }\").unwrap();";
      Setup "let styles = rules .captures_iter(head) .filter(|rule| { matches!( \
             &rule[1], \".btn-sm\" | \".nav-pills .nav-link.active\" | \".viz- \
            carousel >...";
      Snapshot "insta::assert_snapshot!( \"viewer_controls\", format!(\"{}\\n\\n{c \
            ontrols}\\n\\n{styles}\", fragment.trim()) );" ]

(* src/inline_visualization_tests.rs:344 *)
let viewer_reuses_path_and_refreshes_static_document () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment(\"<div>first</d \
            iv>\");";
      Setup "let first_url = context.link_for(\"chart.html\").expect(\"first vi \
            ewer link\");";
      Setup "let viewer_path = first_url.to_file_path().expect(\"viewer file pa \
            th\");";
      Setup "let original_viewer_metadata = fs::metadata(&viewer_path).expect( \
            \"read viewer metadata\");";
      Check "assert!( fs::read_to_string(&viewer_path) .expect(\"read first vie \
            wer\") .contains(\"first\") );";
      Setup "let reused_url = context.link_for(\"chart.html\").expect(\"reused  \
            viewer link\");";
      Check "assert_eq!(reused_url, first_url);";
      Check "#[cfg(unix)] { use std::os::unix::fs::MetadataExt; assert_eq!( fs: \
            :metadata(&viewer_path) .expect(\"read reused viewer metadata\") . \
            ino(), ...";
      Setup "let second_url = context.link_for(\"chart.html\").expect(\"second  \
            viewer link\");";
      Check "assert_eq!(second_url, first_url);";
      Setup "let refreshed = fs::read_to_string(viewer_path).expect(\"read refr \
            eshed viewer\");";
      Check "assert!(refreshed.contains(\"second\"));";
      Check "assert!(!refreshed.contains(\"first\"));" ]

(* src/inline_visualization_tests.rs:389 *)
let finalized_agent_cell_replays_visualization_link () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment(\"<div>chart</d \
            iv>\");";
      Setup "let fragment_path = context.thread_dir.join(\"chart.html\");";
      Setup "let cell = AgentMarkdownCell::new_with_inline_visualizations( form \
            at!( \"Before\\n\\n\\u{e200}visualize\\u{e202}{}\\u{e201}\\n\\nAft \
            er\", serde_js...";
      Setup "let lines = cell.display_hyperlink_lines(/*width*/ 80);";
      Setup "let text = lines .iter() .map(|line| line_text(&line.line)) .colle \
            ct::<Vec<_>>() .join(\"\\n\");";
      Setup "let snapshot_text = text .lines() .map(|line| { line.find(\"file:/ \
            /\").map_or_else( || line.to_string(), |start| format!(\"{}file:// \
            <viewer-...";
      Snapshot "insta::assert_snapshot!(\"finalized_agent_cell_visualization_link \
            \", snapshot_text);";
      Setup "let title_span = lines .iter() .flat_map(|line| &line.line.spans)  \
            .find(|span| span.content == \"Open chart visualization in the bro \
            wser\")...";
      Check "assert_eq!(title_span.style, Style::new());";
      Setup "let url_span = lines .iter() .flat_map(|line| &line.line.spans) .f \
            ind(|span| span.content.starts_with(\"file://\")) .expect(\"visual \
            ization ...";
      Check "assert_eq!( url_span.style, Style::new() .fg(crate::style::readabl \
            e_color_on( crate::render::highlight::foreground_style_for_scopes( \
            &[\"ma...";
      Setup "let destinations = lines .iter() .flat_map(|line| &line.hyperlinks \
            ) .map(|link| link.destination.as_str()) .collect::<Vec<_>>();";
      Check "assert_eq!(destinations.len(), 1);";
      Check "assert!( destinations .iter() .all(|destination| destination.start \
            s_with(\"file://\")) );";
      Setup "let source = lines .iter() .find(|line| !line.hyperlinks.is_empty( \
            )) .and_then(|line| line.source.clone()) .expect(\"linked line cop \
            y sour...";
      Setup "let start = source.text.find(\"file://\").expect(\"visible file UR \
            L\");";
      Setup "let mut selected = Vec::new();";
      Act "crate::markdown_copy::SelectedLine::append( &mut selected, source, \
             start..start + \"file://\".len(), \"\", );";
      Setup "let (copied, format) = crate::markdown_copy::selection(&selected,  \
            \"file://\", /*rectangle_rows*/ None);";
      Check "assert_eq!( (copied.as_str(), format), (\"file://\", crate::clipbo \
            ard_copy::CopyFormat::Markdown) );";
      Check "assert_eq!( crate::clipboard_html::render_markdown(&copied), \"<p> \
            file://</p>\\n\" );" ]

(* src/inline_visualization_tests.rs:479 *)
let transcript_overlay_remeasures_visualization_when_artifact_becomes_available () =
  scenario
    [ Setup "let codex_home = tempfile::tempdir().expect(\"temp codex home\");";
      Setup "let context = InlineVisualizationContext::new(codex_home.path(), T \
            hreadId::new()) .expect(\"UUIDv7 thread id should provide a timest \
            amp\");";
      Act "fs::create_dir_all(&context.thread_dir).expect(\"create visualizat \
            ion directory\");";
      Setup "let cell = AgentMarkdownCell::new_with_inline_visualizations( \":: \
            codex-inline-vis{file=\\\"chart.html\\\"}\".to_string(), Path::new \
            (\"/workspac...";
      Setup "let mut overlay = TranscriptOverlay::new( vec![Arc::new(cell)], Ru \
            ntimeKeymap::defaults().pager.clone(), );";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 240, /*height*/  \
            12, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "overlay.render(area, &mut buffer);";
      Setup "let unavailable = buffer_to_text(&buffer, area.width);";
      Check "assert!(unavailable.contains(\"Visualization unavailable on this d \
            evice\"));";
      Act "fs::write(context.thread_dir.join(\"chart.html\"), \"<div>chart</d \
            iv>\") .expect(\"write visualization fragment\");";
      Act "overlay.insert_cell(Arc::new(AgentMarkdownCell::new( \"next messag \
            e\".to_string(), Path::new(\"/workspace\"), )));";
      Act "buffer = Buffer::empty(area);";
      Act "overlay.render(area, &mut buffer);";
      Setup "let available = buffer_to_text(&buffer, area.width);";
      Check "assert!(available.contains(\"Open chart visualization in the brows \
            er\"));";
      Check "assert!( available.contains(\"file://\"), \"viewer URL was clipped \
            : {available:?}\" );";
      Setup "let available = available .lines() .map(|line| { line.find(\"file: \
            //\").map_or_else( || line.to_string(), |start| format!(\"{}file:/ \
            /<viewer...";
      Snapshot "insta::assert_snapshot!( \"transcript_overlay_visualization_become \
            s_available\", format!(\"before:\\n{unavailable}\\n\\nafter:\\n{av \
            ailable}\") );" ]

(* src/inline_visualization_tests.rs:536 *)
let question_titles_have_independent_code_fences () =
  scenario
    [ Setup "let questions = [ \"Example:\\n```text\", r#\"::codex-inline-vis{f \
            ile=\"chart.html\"}\"#, ] .map(|title| AsyncUserInputQuestion { ti \
            tle: title.i...";
      Setup "let source = format!(\"{}\\n\\n{}\", questions[0].title, questions \
            [1].title);";
      Setup "let (home, context) = context_with_fragment(\"<div>chart</div>\");";
      Setup "let viewer = needs_viewer(&source, &questions).then_some(context);";
      Setup "let cell = AgentMarkdownCell::new_with_inline_visualizations(sourc \
            e, home.path(), viewer) .with_questions(&questions);";
      Setup "let lines = cell.display_hyperlink_lines(/*width*/ 80);";
      Check "assert!( lines .iter() .any(|line| line_text(&line.line).contains( \
            \"Open chart visualization\")) );" ]

(* src/inline_visualization_tests.rs:559 *)
let agent_code_blocks_preserve_visualization_directive_literals () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment(\"<div>chart</d \
            iv>\");";
      Setup "let cell = AgentMarkdownCell::new_with_inline_visualizations( \"Fe \
            nced:\\n\\n```text\\n::codex-inline-vis{file=\\\"chart.html\\\"}\\ \
            n```\\n\\nIndent...";
      Setup "let text = cell .display_hyperlink_lines(/*width*/ 80) .iter() .ma \
            p(|line| line_text(&line.line)) .collect::<Vec<_>>() .join(\"\\n\" \
            );";
      Snapshot "insta::assert_snapshot!(text);" ]

(* src/inline_visualization_tests.rs:579 *)
let streaming_hides_partial_directive_and_renders_completed_link () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment(\"<div>chart</d \
            iv>\");";
      Setup "let mut controller = StreamController::new_with_inline_visualizati \
            ons( /*width*/ Some(80), Path::new(\"/workspace\"), HistoryRenderM \
            ode::Ri...";
      Act "controller.push(\"Before\\n::codex-inline-vis{file=\\\"chart\");";
      Check "assert!( controller .current_tail_lines() .iter() .all(|line| !lin \
            e_text(&line.line).contains(DIRECTIVE_PREFIX)) );";
      Act "controller.push(\".html\\\"}\");";
      Setup "let (cell, source) = controller.finalize();";
      Check "assert_eq!( source.as_deref(), Some(\"Before\\n::codex-inline-vis{ \
            file=\\\"chart.html\\\"}\\n\") );";
      Setup "let cell = cell.expect(\"final streamed cell\");";
      Setup "let lines = cell.display_hyperlink_lines(/*width*/ 80);";
      Check "assert!( lines.iter().any(|line| { line_text(&line.line).contains( \
            \"Open chart visualization in the browser\") }) );" ]

(* src/inline_visualization_tests.rs:612 *)
let visualization_link_uses_the_artifact_name () =
  scenario
    [ Setup "let (_codex_home, context) = context_with_fragment(\"<div>chart</d \
            iv>\");";
      Act "fs::rename( context.thread_dir.join(\"chart.html\"), context.threa \
            d_dir.join(\"compound-interest-explorer.html\"), ) .expect(\"renam \
            e fragment\");";
      Setup "let rewritten = rewrite_inline_visualizations( \"::codex-inline-vi \
            s{file=\\\"compound-interest-explorer.html\\\"}\", Some(&context), \
             );";
      Check "assert!( rewritten .markdown .starts_with(\"Open compound\\\\-inte \
            rest\\\\-explorer visualization in the browser \\n[\") );";
      Check "assert_eq!( rewritten .trusted_file_links .values() .next() .expec \
            t(\"trusted destination\") .display_label, \"Open compound-interes \
            t-explor..." ]

(* src/inline_visualization_tests.rs:642 *)
let user_markdown_keeps_directive_literal () =
  scenario
    [ Setup "let rendered = crate::markdown_render::render_markdown_text(\"::co \
            dex-inline-vis{file=\\\"chart.html\\\"}\");";
      Setup "let text = rendered .lines .iter() .flat_map(|line| line.spans.ite \
            r()) .map(|span| span.content.as_ref()) .collect::<String>();";
      Check "assert_eq!(text, \"::codex-inline-vis{file=\\\"chart.html\\\"}\");" ]

(* ---- src/insert_history.rs ---- *)

(* src/insert_history.rs:529 *)
let history_text () =
  scenario
    [ Setup "let source = [HyperlinkLine::new(Line::from(text.to_owned()))];";
      Setup "let rows = wrap_history_hyperlink_lines(&source, width, policy, mo \
            de);";
      Act "rows.iter().map(|row| row.line.to_string()).collect()" ]

(* ---- src/iterm_session_status_tests.rs ---- *)

(* src/iterm_session_status_tests.rs:21 *)
let encodes_iterm_session_status_fields () =
  scenario
    [ Setup "let mut encoded = Vec::new();";
      Act "for (status, detail) in [ (ProgramStatus::Idle, \"\"), (ProgramSta \
            tus::Working, \"Reading source\"), (ProgramStatus::Blocked(Program \
            StatusKin...";
      Setup "let snapshot = encoded .iter() .map(|value| value.escape_debug().t \
            o_string()) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"iterm_session_status_fields\", snapshot) \
            ;" ]

(* src/iterm_session_status_tests.rs:53 *)
let encodes_generic_program_status () =
  scenario
    [ Setup "let mut encoded = String::new();";
      Act "SetTerminalProgramStatus { id: None, status: ProgramStatus::Workin \
            g, iterm_detail: \"ignored\", emit_iterm_status: false, } .write_a \
            nsi(&mu...";
      Check "assert_eq!(encoded, \"\\x1b]7501;state=working:app=codex\\x1b\\\\ \
            \");" ]

(* src/iterm_session_status_tests.rs:68 *)
let detail_is_safe_bounded_osc_text () =
  scenario
    [ Check "assert_eq!( sanitize_iterm_session_detail(\" Read a\\\\b; c\\n\\u{ \
            202e}\\x1b \"), \"Read a\\\\\\\\b\\\\; c\" );";
      Check "assert_eq!( sanitize_iterm_session_detail(&\"x\".repeat(/*n*/ 300) \
            ), \"x\".repeat(/*n*/ 240) );" ]

(* src/iterm_session_status_tests.rs:80 *)
let clear_empties_every_owned_field () =
  scenario
    [ Setup "let mut combined = String::new();";
      Act "ClearTerminalProgramStatus { id: None, emit_iterm_status: true, }  \
            .write_ansi(&mut combined) .expect(\"encode combined terminal prog \
            ram st...";
      Setup "let mut generic = String::new();";
      Act "ClearTerminalProgramStatus { id: None, emit_iterm_status: false, } \
             .write_ansi(&mut generic) .expect(\"encode generic terminal progr \
            am sta...";
      Check "assert_eq!( combined, \"\\x1b]21337;status=;indicator=;status-colo \
            r=;detail=\\x07\\x1b]7501;state=clear\\x1b\\\\\" );";
      Check "assert_eq!(generic, \"\\x1b]7501;state=clear\\x1b\\\\\");" ]

(* src/iterm_session_status_tests.rs:104 *)
let cache_changes_only_after_a_successful_write () =
  scenario
    [ Setup "let state = SessionStatusState::new();";
      Setup "let mut emitted = Vec::new();";
      Setup "let working = CachedStatus::Reported(ProgramStatus::Working);";
      Check "state .update(working, \"Thinking\", || { Err(io::Error::other(\"w \
            rite failed\")) }) .expect_err(\"failed write should be returned\" \
            );";
      Act "state .update(working, \"Thinking\", || { emitted.push(working); O \
            k(()) }) .expect(\"retry status write\");";
      Act "state .update(working, \"Thinking\", || { emitted.push(CachedStatu \
            s::Reported(ProgramStatus::Blocked( ProgramStatusKind::Question, ) \
            )); Ok(...";
      Act "state .update(working, \"Reading\", || { emitted.push(working); Ok \
            (()) }) .expect(\"emit changed detail\");";
      Act "state.invalidate();";
      Act "state .update(working, \"Thinking\", || { emitted.push(working); O \
            k(()) }) .expect(\"re-emit status after terminal handoff\");";
      Act "state .update(CachedStatus::Cleared, \"\", || { emitted.push(Cache \
            dStatus::Cleared); Ok(()) }) .expect(\"clear status\");";
      Check "assert_eq!(emitted, [working, working, working, CachedStatus::Clea \
            red,]);" ]

(* src/iterm_session_status_tests.rs:152 *)
let selects_protocols_for_terminal_environment () =
  scenario
    [ Setup "let direct_iterm = TerminalInfo { backend: None, name: TerminalNam \
            e::Iterm2, term_program: Some(\"iTerm.app\".to_string()), version: \
             Some(\"...";
      Setup "let both_protocols = TerminalProgramStatusSupport { osc_7501: true \
            , osc_21337: true, };";
      Setup "let no_protocols = TerminalProgramStatusSupport { osc_7501: false, \
             osc_21337: false, };";
      Setup "let generic_protocol = TerminalProgramStatusSupport { osc_7501: tr \
            ue, osc_21337: false, };";
      Check "assert_eq!( terminal_program_status_support( &direct_iterm, /*stdo \
            ut_is_terminal*/ true, /*screen_active*/ false, ), both_protocols  \
            );";
      Check "assert_eq!( terminal_program_status_support( &direct_iterm, /*stdo \
            ut_is_terminal*/ false, /*screen_active*/ false, ), no_protocols ) \
            ;";
      Check "for terminal in [ TerminalInfo { multiplexer: Some(Multiplexer::Tm \
            ux { version: None }), ..direct_iterm.clone() }, TerminalInfo { na \
            me: T...";
      Check "assert_eq!( terminal_program_status_support( &direct_iterm, /*stdo \
            ut_is_terminal*/ true, /*screen_active*/ true, ), generic_protocol \
             );";
      Check "assert_eq!( terminal_program_status_support( &TerminalInfo { backe \
            nd: Some(TerminalBackend::Vte { version: Some(5204) }), ..direct_i \
            term ..." ]

(* src/iterm_session_status_tests.rs:231 *)
let selects_protocols_for_vte_backends () =
  scenario
    [ Check "for name in [TerminalName::GnomeTerminal, TerminalName::Vte] { for \
             (version, osc_7501) in [ (Some(5204), false), (Some(5300), false) \
            , (So..." ]

(* ---- src/key_hint.rs ---- *)

(* src/key_hint.rs:387 *)
let label_tests_decl =
  "mod label_tests; #[cfg(test)] mod tests { use super::*; #[test] fn is_ \
        press_accepts_press_and_repeat_but_rejects_release() { let binding = c \
        trl(KeyCode::Char('k')); let p"

(* src/key_hint.rs:394 *)
let is_press_accepts_press_and_repeat_but_rejects_release () =
  scenario
    [ Setup "let binding = ctrl(KeyCode::Char('k'));";
      Setup "let press = KeyEvent::new(KeyCode::Char('k'), KeyModifiers::CONTRO \
            L);";
      Setup "let repeat = KeyEvent { kind: KeyEventKind::Repeat, ..press };";
      Setup "let release = KeyEvent { kind: KeyEventKind::Release, ..press };";
      Setup "let wrong_modifiers = KeyEvent::new(KeyCode::Char('k'), KeyModifie \
            rs::NONE);";
      Check "assert!(binding.is_press(press));";
      Check "assert!(binding.is_press(repeat));";
      Check "assert!(!binding.is_press(release));";
      Check "assert!(!binding.is_press(wrong_modifiers));" ]

(* src/key_hint.rs:414 *)
let keybinding_list_ext_matches_any_binding () =
  scenario
    [ Setup "let bindings = [plain(KeyCode::Char('a')), ctrl(KeyCode::Char('b') \
            )];";
      Check "assert!(bindings.is_pressed(KeyEvent::new(KeyCode::Char('a'), KeyM \
            odifiers::NONE)));";
      Check "assert!(bindings.is_pressed(KeyEvent::new(KeyCode::Char('b'), KeyM \
            odifiers::CONTROL)));";
      Check "assert!(!bindings.is_pressed(KeyEvent::new(KeyCode::Char('c'), Key \
            Modifiers::NONE)));" ]

(* src/key_hint.rs:423 *)
let super_char_event_is_not_plain_text () =
  scenario
    [ Check "assert!(!is_plain_text_key_event(KeyEvent::new( KeyCode::Char('j') \
            , KeyModifiers::SUPER, )));" ]

(* src/key_hint.rs:431 *)
let shifted_letter_binding_matches_uppercase_char_events () =
  scenario
    [ Setup "let binding = shift(KeyCode::Char('a'));";
      Check "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('a'), KeyModi \
            fiers::SHIFT)));";
      Check "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('A'), KeyModi \
            fiers::NONE)));";
      Check "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('A'), KeyModi \
            fiers::SHIFT)));" ]

(* src/key_hint.rs:440 *)
let shift_letter_binding_preserves_other_modifiers_with_uppercase_compat () =
  scenario
    [ Setup "let binding = KeyBinding::new( KeyCode::Char('i'), KeyModifiers::C \
            ONTROL | KeyModifiers::SHIFT, );";
      Check "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('I'), KeyModi \
            fiers::CONTROL)));" ]

(* src/key_hint.rs:450 *)
let shift_letter_binding_does_not_match_plain_lowercase_or_other_uppercase () =
  scenario
    [ Setup "let binding = shift(KeyCode::Char('o'));";
      Check "assert!(!binding.is_press(KeyEvent::new(KeyCode::Char('o'), KeyMod \
            ifiers::NONE)));";
      Check "assert!(!binding.is_press(KeyEvent::new(KeyCode::Char('P'), KeyMod \
            ifiers::NONE)));" ]

(* src/key_hint.rs:458 *)
let ctrl_letter_binding_matches_c0_control_char_events () =
  scenario
    [ Setup "let binding = ctrl(KeyCode::Char('p'));";
      Check "assert!(binding.is_press(KeyEvent::new(KeyCode::Char('\\u{0010}'), \
             KeyModifiers::NONE)));";
      Check "assert!(!binding.is_press(KeyEvent::new(KeyCode::Char('\\u{0010}') \
            , KeyModifiers::ALT)));" ]

(* src/key_hint.rs:466 *)
let ctrl_bindings_match_all_supported_c0_control_char_events () =
  scenario
    [ Setup "let cases = [ (' ', '\\u{0000}'), ('a', '\\u{0001}'), ('b', '\\u{0 \
            002}'), ('c', '\\u{0003}'), ('d', '\\u{0004}'), ('e', '\\u{0005}') \
            , ('f', '\\u...";
      Check "for (ctrl_char, c0_char) in cases { assert!( ctrl(KeyCode::Char(ct \
            rl_char)) .is_press(KeyEvent::new(KeyCode::Char(c0_char), KeyModif \
            iers:..." ]

(* src/key_hint.rs:517 *)
let ctrl_binding_does_not_match_ambiguous_c0_escape_or_delete () =
  scenario
    [ Check "assert!( !ctrl(KeyCode::Char('[')) .is_press(KeyEvent::new(KeyCode \
            ::Char('\\u{001b}'), KeyModifiers::NONE,)) );";
      Check "assert!( !ctrl(KeyCode::Char('?')) .is_press(KeyEvent::new(KeyCode \
            ::Char('\\u{007f}'), KeyModifiers::NONE,)) );" ]

(* src/key_hint.rs:529 *)
let history_search_ctrl_bindings_match_c0_control_char_events () =
  scenario
    [ Check "assert!( ctrl(KeyCode::Char('r')) .is_press(KeyEvent::new(KeyCode: \
            :Char('\\u{0012}'), KeyModifiers::NONE)) );";
      Check "assert!( ctrl(KeyCode::Char('s')) .is_press(KeyEvent::new(KeyCode: \
            :Char('\\u{0013}'), KeyModifiers::NONE)) );" ]

(* src/key_hint.rs:541 *)
let ctrl_alt_sets_both_modifiers () =
  scenario
    [ Check "assert_eq!( ctrl_alt(KeyCode::Char('v')).parts(), ( KeyCode::Char( \
            'v'), KeyModifiers::CONTROL | KeyModifiers::ALT ) );" ]

(* src/key_hint.rs:552 *)
let has_ctrl_or_alt_checks_supported_modifier_combinations () =
  scenario
    [ Check "assert!(!has_ctrl_or_alt(KeyModifiers::NONE));";
      Check "assert!(has_ctrl_or_alt(KeyModifiers::CONTROL));";
      Check "assert!(has_ctrl_or_alt(KeyModifiers::ALT));";
      Check "#[cfg(windows)] assert!(!has_ctrl_or_alt(KeyModifiers::CONTROL | K \
            eyModifiers::ALT));";
      Check "#[cfg(not(windows))] assert!(has_ctrl_or_alt(KeyModifiers::CONTROL \
             | KeyModifiers::ALT));" ]

(* ---- src/key_hint_label_tests.rs ---- *)

(* src/key_hint_label_tests.rs:11 *)
let modifier_combinations_stay_compact_inside_chords () =
  scenario
    [ Setup "let cases = [ (KeyModifiers::CONTROL, \"⌃t\"), (KeyModifiers::ALT, \
             \"⌥t\"), (KeyModifiers::CONTROL | KeyModifiers::SHIFT, \"⌃⇧t\"),  \
            (KeyModifie...";
      Check "for (modifiers, expected) in cases { let prefix = KeyBinding::new( \
            KeyCode::Char('t'), modifiers); let chord = ShortcutHint::Chord {  \
            prefi..." ]

(* src/key_hint_label_tests.rs:33 *)
let hint_cells_remain_readable_across_terminal_palettes () =
  scenario
    [ Check "for (name, fg, bg, key_rgb) in [ (\"light\", (32, 32, 32), (255, 2 \
            55, 255), (65, 65, 65)), (\"dark\", (240, 240, 240), (18, 20, 30), \
             (240, 24..." ]

let all_scenarios =
  [ context_with_fragment ();
    unterminated_visualization_preview_uses_the_stream_context ();
    granted_visualization_root_overrides_thread_id_derived_root ();
    viewer_cache_must_be_protected ();
    buffer_to_text ();
    rewrites_complete_directive_to_trusted_static_file_placeholder ();
    hides_incomplete_streaming_directive ();
    hides_incomplete_streaming_content_reference ();
    unavailable_or_invalid_content_reference_has_explicit_fallback ();
    unavailable_artifact_has_explicit_fallback ();
    rejects_parent_path_and_non_html_file ();
    rejects_oversized_fragment ();
    viewer_materializes_sandboxed_static_document ();
    viewer_embeds_interactive_controls ();
    viewer_reuses_path_and_refreshes_static_document ();
    finalized_agent_cell_replays_visualization_link ();
    transcript_overlay_remeasures_visualization_when_artifact_becomes_available ();
    question_titles_have_independent_code_fences ();
    agent_code_blocks_preserve_visualization_directive_literals ();
    streaming_hides_partial_directive_and_renders_completed_link ();
    visualization_link_uses_the_artifact_name ();
    user_markdown_keeps_directive_literal ();
    history_text ();
    encodes_iterm_session_status_fields ();
    encodes_generic_program_status ();
    detail_is_safe_bounded_osc_text ();
    clear_empties_every_owned_field ();
    cache_changes_only_after_a_successful_write ();
    selects_protocols_for_terminal_environment ();
    selects_protocols_for_vte_backends ();
    is_press_accepts_press_and_repeat_but_rejects_release ();
    keybinding_list_ext_matches_any_binding ();
    super_char_event_is_not_plain_text ();
    shifted_letter_binding_matches_uppercase_char_events ();
    shift_letter_binding_preserves_other_modifiers_with_uppercase_compat ();
    shift_letter_binding_does_not_match_plain_lowercase_or_other_uppercase ();
    ctrl_letter_binding_matches_c0_control_char_events ();
    ctrl_bindings_match_all_supported_c0_control_char_events ();
    ctrl_binding_does_not_match_ambiguous_c0_escape_or_delete ();
    history_search_ctrl_bindings_match_c0_control_char_events ();
    ctrl_alt_sets_both_modifiers ();
    has_ctrl_or_alt_checks_supported_modifier_combinations ();
    modifier_combinations_stay_compact_inside_chords ();
    hint_cells_remain_readable_across_terminal_palettes () ]

(* ---- executable semantic pins ---- *)
(* Inline-visualization directive parsing/guards, iTerm
   session-status encoding and protocol selection, and
   key-hint matching compatibility (shifted letters, C0
   control chars, super is not plain text). *)
let inline_visualization_iterm_key_hint_pin =
  let module V = Codex_recap_inline_visualization_surface in
  let module T = Codex_terminal_title_status in
  V.parse_directive_file "::codex-inline-vis{file=\"chart.html\"}"
    ~json_path:None
  = Some "chart.html"
  && V.parse_directive_file "::codex-inline-vis{file=\"\"}"
       ~json_path:None
     = None
  && V.parse_directive_file "plain text" ~json_path:None = None
  && V.link_for_allowed ~extension:(Some "html")
       ~single_component:true ~thread_inside:true
       ~fragment_inside:true
  && not
       (V.link_for_allowed ~extension:(Some "txt")
          ~single_component:true ~thread_inside:true
          ~fragment_inside:true)
  && V.rewrite_decision ~is_code:true ~trimmed:"::codex-inline-vis{}"
       ~parsed_file:None ~destination:false
     = V.Keep_line
  && V.visualization_link_labels ~file_stem:(Some "chart")
     = ( "Open chart visualization in the browser",
         "Open chart visualization in the browser" )
  && T.set_program_status_ansi ~id:None ~status:T.Working
       ~iterm_detail:"building" ~emit_iterm_status:true
     = "\x1b]21337;status=Working;indicator=#ff9500;status-color=;\
        detail=building\x07\x1b]7501;state=working:app=codex\x1b\\"
  && T.set_program_status_ansi ~id:(Some "startup/trust")
       ~status:(T.Blocked T.Permission) ~iterm_detail:""
       ~emit_iterm_status:false
     = "\x1b]7501;state=blocked:app=codex:kind=permission:\
        id=startup/trust\x1b\\"
  && T.clear_program_status_ansi ~id:None ~emit_iterm_status:true
     = "\x1b]21337;status=;indicator=;status-color=;detail=\x07\
        \x1b]7501;state=clear\x1b\\"
  && T.sanitize_iterm_session_detail "a;b\\c" = "a\\;b\\\\c"
  && (T.terminal_program_status_support ~name:T.Iterm2
        ~backend_vte_version:None ~has_multiplexer:false
        ~stdout_is_terminal:true ~screen_active:false)
       .osc_21337
  && not
       (T.terminal_program_status_support ~name:T.Iterm2
          ~backend_vte_version:None ~has_multiplexer:true
          ~stdout_is_terminal:true ~screen_active:false)
         .osc_21337
  && not
       (T.terminal_program_status_support ~name:T.Vte
          ~backend_vte_version:(Some (Some 5399))
          ~has_multiplexer:false ~stdout_is_terminal:true
          ~screen_active:false)
         .osc_7501
  && Codex_key.matches_binding
       { Codex_keymap.modifiers = "shift"; key = "a" }
       (Codex_key.plain (Codex_key.Char 'A'))
  && not
       (Codex_key.matches_binding
          { Codex_keymap.modifiers = "shift"; key = "a" }
          (Codex_key.plain (Codex_key.Char 'a')))
  && Codex_key.matches_binding
       { Codex_keymap.modifiers = "ctrl"; key = "j" }
       (Codex_key.plain (Codex_key.Char '\n'))
  && not
       (Codex_key.matches_binding
          { Codex_keymap.modifiers = "ctrl"; key = "[" }
          (Codex_key.plain (Codex_key.Char '\x1b')))
  && Codex_key_hint.is_plain_text_key_event
       (Codex_key.plain (Codex_key.Char 'x'))
  && not
       (Codex_key_hint.is_plain_text_key_event
          { Codex_key.code = Codex_key.Char 'x';
            modifiers =
              { Codex_key.no_mods with super_ = true } })
  && Codex_key_hint.has_ctrl_or_alt Codex_key.ctrl
  && not (Codex_key_hint.has_ctrl_or_alt Codex_key.shift)
  && Codex_key_hint.display_label
       (Codex_key.with_ctrl (Codex_key.Char 't'))
     = "^t"
