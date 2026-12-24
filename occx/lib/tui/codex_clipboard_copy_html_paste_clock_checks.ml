(* codex clipboard copy html paste clock checks: body transcription.
   Upstream: clipboard copy/html/paste and clock-format tests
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

(* ---- src/clipboard_copy.rs ---- *)

(* src/clipboard_copy.rs:375 *)
let remote_environment () =
  scenario
    [ Act "CopyEnvironment { terminal_copy: ClipboardCopyMode::Osc52, forwarded_x11: \
            false, wsl_session: true, }" ]

(* src/clipboard_copy.rs:383 *)
let remote_tmux_environment () =
  scenario
    [ Act "CopyEnvironment { terminal_copy: ClipboardCopyMode::ClientBuffer, \
            ..remote_environment() }" ]

(* src/clipboard_copy.rs:390 *)
let local_environment () =
  scenario
    [ Act "CopyEnvironment { terminal_copy: ClipboardCopyMode::FallbackOsc52, \
            forwarded_x11: false, wsl_session: false, }" ]

(* src/clipboard_copy.rs:398 *)
let local_wsl_environment () =
  scenario
    [ Act "CopyEnvironment { wsl_session: true, ..local_environment() }" ]

(* src/clipboard_copy.rs:406 *)
let osc52_encoding_roundtrips () =
  scenario
    [ Act "use base64::Engine;";
      Setup "let text = \"# Hello\\n\\n```rust\\nfn main() {}\\n```\\n\";";
      Setup "let sequence = osc52_sequence(text, Osc52Target::Direct).expect(\"OSC 52 \
            sequence\");";
      Setup "let encoded = sequence .trim_start_matches(\"\\u{1b}]52;c;\") \
            .trim_end_matches('\\u{7}');";
      Setup "let decoded = base64::engine::general_purpose::STANDARD .decode(encoded) \
            .unwrap();";
      Check "assert_eq!(decoded, text.as_bytes());" ]

(* src/clipboard_copy.rs:420 *)
let osc52_rejects_payload_larger_than_limit () =
  scenario
    [ Setup "let text = \"x\".repeat(OSC52_MAX_RAW_BYTES + 1);";
      Check "assert_eq!( osc52_sequence(&text, Osc52Target::Direct), Err(format!( \"OSC \
            52 payload too large ({} bytes; max {OSC52_MAX_RAW_BYTES})\", \
            OSC52_MAX_RAW_BYTES + 1 )) );" ]

(* src/clipboard_copy.rs:432 *)
let osc52_wraps_tmux_passthrough () =
  scenario
    [ Check "assert_eq!( osc52_sequence(\"hello\", Osc52Target::EscapedDcs), \
            Ok(\"\\u{1b}Ptmux;\\u{1b}\\u{1b}]52;c;aGVsbG8=\\u{7}\\u{1b}\\\\\".to_string( \
            )) );" ]

(* src/clipboard_copy.rs:440 *)
let write_osc52_to_writer_emits_sequence_verbatim () =
  scenario
    [ Setup "let sequence = \"\\u{1b}]52;c;aGVsbG8=\\u{7}\";";
      Setup "let mut output = Vec::new();";
      Check "assert_eq!(write_osc52_to_writer(&mut output, sequence), Ok(()));";
      Check "assert_eq!(output, sequence.as_bytes());" ]

(* src/clipboard_copy.rs:448 *)
let ssh_on_wsl_with_forwarded_x11_uses_native_clipboard () =
  scenario
    [ Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            CopyEnvironment { forwarded_x11: true, ..remote_tmux_environment() }, |_| \
            Ok(()), |_| Ok(()), |_, _| Ok(Some(super::ClipboardLease::test())), |_| \
            panic!(\"forwarded X11 must not write to the Windows host clipboard\"), );";
      Check "assert!(matches!(result, Ok(CopyOutcome::Copied(Some(_)))));" ]

(* src/clipboard_copy.rs:466 *)
let ssh_on_wsl_attempts_windows_and_osc52 () =
  scenario
    [ Setup "let tmux_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"**hello**\", CopyFormat::Markdown, \
            remote_environment(), |_| { tmux_calls.set(tmux_calls.get() + 1); Ok(()) }, \
            |text| { assert_eq!(text, \"**hello**\"); osc_calls.set(osc_calls.get() + \
            1); Ok(()) }, |_, _| { native_calls.set(native_calls.get() + 1); Ok(None) }, \
            |_| { wsl_calls.set(...";
      Check "assert!(matches!(result, Ok(CopyOutcome::Copied(None))));";
      Check "assert_eq!(tmux_calls.get(), 0);";
      Check "assert_eq!(osc_calls.get(), 1);";
      Check "assert_eq!(native_calls.get(), 0);";
      Check "assert_eq!(wsl_calls.get(), 1);" ]

(* src/clipboard_copy.rs:502 *)
let ssh_reports_failure_when_all_backends_fail () =
  scenario
    [ Setup "let tmux_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            remote_environment(), |_| { tmux_calls.set(tmux_calls.get() + 1); Ok(()) }, \
            |_| { osc_calls.set(osc_calls.get() + 1); Err(\"blocked\".into()) }, |_, _| \
            { native_calls.set(native_calls.get() + 1); Err(\"native \
            unavailable\".into()) }, |_| { wsl_calls.se...";
      Setup "let Err(error) = result else { panic!(\"expected OSC 52 error\"); };";
      Check "assert_eq!( error, \"Windows clipboard: powershell unavailable; native \
            clipboard: native unavailable; terminal clipboard: blocked\" );";
      Check "assert_eq!(tmux_calls.get(), 0);";
      Check "assert_eq!(osc_calls.get(), 1);";
      Check "assert_eq!(native_calls.get(), 1);";
      Check "assert_eq!(wsl_calls.get(), 1);" ]

(* src/clipboard_copy.rs:543 *)
let ssh_on_wsl_inside_tmux_attempts_windows_and_tmux () =
  scenario
    [ Setup "let tmux_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            remote_tmux_environment(), |_| { tmux_calls.set(tmux_calls.get() + 1); \
            Ok(()) }, |_| { osc_calls.set(osc_calls.get() + 1); Ok(()) }, |_, _| { \
            native_calls.set(native_calls.get() + 1); Ok(None) }, |_| { \
            wsl_calls.set(wsl_calls.get() + 1); Ok(()) }, );";
      Check "assert!(matches!(result, Ok(CopyOutcome::Copied(None))));";
      Check "assert_eq!(tmux_calls.get(), 1);";
      Check "assert_eq!(osc_calls.get(), 0);";
      Check "assert_eq!(native_calls.get(), 0);";
      Check "assert_eq!(wsl_calls.get(), 1);" ]

(* src/clipboard_copy.rs:578 *)
let ssh_inside_tmux_falls_back_to_osc52_when_tmux_copy_fails () =
  scenario
    [ Setup "let tmux_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            remote_tmux_environment(), |_| { tmux_calls.set(tmux_calls.get() + 1); \
            Err(\"tmux unavailable\".into()) }, |_| { osc_calls.set(osc_calls.get() + \
            1); Ok(()) }, |_, _| { native_calls.set(native_calls.get() + 1); Ok(None) }, \
            |_| { wsl_calls.set(wsl_call...";
      Check "assert!(matches!(result, Ok(CopyOutcome::Copied(None))));";
      Check "assert_eq!(tmux_calls.get(), 1);";
      Check "assert_eq!(osc_calls.get(), 1);";
      Check "assert_eq!(native_calls.get(), 0);";
      Check "assert_eq!(wsl_calls.get(), 1);" ]

(* src/clipboard_copy.rs:613 *)
let ssh_inside_tmux_reports_tmux_and_osc52_errors_when_both_fail () =
  scenario
    [ Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            remote_tmux_environment(), |_| Err(\"tmux unavailable\".into()), |_| \
            Err(\"osc blocked\".into()), |_, _| Err(\"native unavailable\".into()), |_| \
            Err(\"powershell unavailable\".into()), );";
      Setup "let Err(error) = result else { panic!(\"expected tmux and OSC 52 errors\"); };";
      Snapshot "insta::assert_snapshot!(\"all_copy_backends_fail\", error);" ]

(* src/clipboard_copy.rs:631 *)
let local_uses_native_clipboard_first () =
  scenario
    [ Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            local_environment(), |_| Ok(()), |_| { osc_calls.set(osc_calls.get() + 1); \
            Ok(()) }, |_, _| { native_calls.set(native_calls.get() + 1); \
            Ok(Some(super::ClipboardLease::test())) }, |_| { \
            wsl_calls.set(wsl_calls.get() + 1); Ok(()) }, );";
      Check "assert!(matches!(result, Ok(CopyOutcome::Copied(Some(_)))));";
      Check "assert_eq!(osc_calls.get(), 0);";
      Check "assert_eq!(native_calls.get(), 1);";
      Check "assert_eq!(wsl_calls.get(), 0);" ]

(* src/clipboard_copy.rs:661 *)
let local_copy_offers_html_only_for_markdown () =
  scenario
    [ Check "for (text, format, html) in [ ( \"**hello**\", CopyFormat::Markdown, \
            Some(\"<p><strong>hello</strong></p>\\n\"), ), (\"**hello**\", \
            CopyFormat::PlainText, None), ( \"hello /repo/my_notes!.txt\", \
            CopyFormat::MarkdownSelection(r\"**hello** \
            /repo/my\\_notes\\!.txt\".into()), Some(\"<p><strong>hello</strong> \
            /repo/my_notes!.txt</p>\\n..." ]

(* src/clipboard_copy.rs:694 *)
let local_non_wsl_falls_back_to_osc52_when_native_fails () =
  scenario
    [ Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"**hello**\", CopyFormat::Markdown, \
            local_environment(), |_| Ok(()), |text| { assert_eq!(text, \"**hello**\"); \
            osc_calls.set(osc_calls.get() + 1); Ok(()) }, |_, _| { \
            native_calls.set(native_calls.get() + 1); Err(\"native unavailable\".into()) \
            }, |_| { wsl_calls.set(wsl_calls.get() + 1...";
      Check "assert!(matches!(result, Ok(CopyOutcome::Unconfirmed(None))));";
      Check "assert_eq!(osc_calls.get(), 1);";
      Check "assert_eq!(native_calls.get(), 1);";
      Check "assert_eq!(wsl_calls.get(), 0);" ]

(* src/clipboard_copy.rs:725 *)
let local_tmux_fallback_prefers_tmux_when_native_fails () =
  scenario
    [ Setup "let tmux_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            CopyEnvironment { terminal_copy: ClipboardCopyMode::ClientBuffer, \
            ..local_environment() }, |_| { tmux_calls.set(tmux_calls.get() + 1); Ok(()) \
            }, |_| { osc_calls.set(osc_calls.get() + 1); Ok(()) }, |_, _| { \
            native_calls.set(native_calls.get() + 1); ...";
      Check "assert!(matches!(result, Ok(CopyOutcome::Unconfirmed(None))));";
      Check "assert_eq!(tmux_calls.get(), 1);";
      Check "assert_eq!(osc_calls.get(), 0);";
      Check "assert_eq!(native_calls.get(), 1);";
      Check "assert_eq!(wsl_calls.get(), 0);" ]

(* src/clipboard_copy.rs:763 *)
let local_wsl_uses_windows_and_skips_osc52_on_success () =
  scenario
    [ Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            local_wsl_environment(), |_| Ok(()), |_| { osc_calls.set(osc_calls.get() + \
            1); Ok(()) }, |_, _| { native_calls.set(native_calls.get() + 1); \
            Err(\"native unavailable\".into()) }, |_| { wsl_calls.set(wsl_calls.get() + \
            1); Ok(()) }, );";
      Check "assert!(matches!(result, Ok(CopyOutcome::Copied(None))));";
      Check "assert_eq!(osc_calls.get(), 0);";
      Check "assert_eq!(native_calls.get(), 0);";
      Check "assert_eq!(wsl_calls.get(), 1);" ]

(* src/clipboard_copy.rs:793 *)
let local_wsl_falls_back_to_osc52_when_powershell_fails () =
  scenario
    [ Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            local_wsl_environment(), |_| Ok(()), |_| { osc_calls.set(osc_calls.get() + \
            1); Ok(()) }, |_, _| { native_calls.set(native_calls.get() + 1); \
            Err(\"native unavailable\".into()) }, |_| { wsl_calls.set(wsl_calls.get() + \
            1); Err(\"powershell unavailable\".i...";
      Check "assert!(matches!(result, Ok(CopyOutcome::Unconfirmed(None))));";
      Check "assert_eq!(osc_calls.get(), 1);";
      Check "assert_eq!(native_calls.get(), 1);";
      Check "assert_eq!(wsl_calls.get(), 1);" ]

(* src/clipboard_copy.rs:823 *)
let local_reports_both_errors_when_native_and_osc52_fail () =
  scenario
    [ Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            local_environment(), |_| Ok(()), |_| { osc_calls.set(osc_calls.get() + 1); \
            Err(\"osc blocked\".into()) }, |_, _| { native_calls.set(native_calls.get() \
            + 1); Err(\"native unavailable\".into()) }, |_| { \
            wsl_calls.set(wsl_calls.get() + 1); Ok(()) }, );";
      Setup "let Err(error) = result else { panic!(\"expected native and OSC 52 \
            errors\"); };";
      Check "assert_eq!( error, \"native clipboard: native unavailable; terminal \
            clipboard: osc blocked\" );";
      Check "assert_eq!(osc_calls.get(), 1);";
      Check "assert_eq!(native_calls.get(), 1);";
      Check "assert_eq!(wsl_calls.get(), 0);" ]

(* src/clipboard_copy.rs:859 *)
let local_wsl_reports_windows_and_osc52_errors_when_all_fail () =
  scenario
    [ Setup "let osc_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let native_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let wsl_calls = Cell::new(/*value*/ 0_u8);";
      Setup "let result = copy_to_clipboard_with( \"hello\", CopyFormat::PlainText, \
            local_wsl_environment(), |_| Ok(()), |_| { osc_calls.set(osc_calls.get() + \
            1); Err(\"osc blocked\".into()) }, |_, _| { \
            native_calls.set(native_calls.get() + 1); Err(\"native unavailable\".into()) \
            }, |_| { wsl_calls.set(wsl_calls.get() + 1); Err(\"powers...";
      Setup "let Err(error) = result else { panic!(\"expected Windows and OSC 52 \
            errors\"); };";
      Check "assert_eq!( error, \"Windows clipboard: powershell unavailable; native \
            clipboard: native unavailable; terminal clipboard: osc blocked\" );";
      Check "assert_eq!(osc_calls.get(), 1);";
      Check "assert_eq!(native_calls.get(), 1);";
      Check "assert_eq!(wsl_calls.get(), 1);" ]

(* ---- src/clipboard_html_tests.rs ---- *)

(* src/clipboard_html_tests.rs:5 *)
let markdown_clipboard_preserves_rich_formatting () =
  scenario
    [ Setup "let markdown = \"# Findings\\n\\nRead [the \
            source](https://example.com/source?q=1&v=2).\\n\\n\\ - **Bold**, *italic*, \
            ~~removed~~, and `inline <code>`\\n\\n\\ > A quoted finding.\\n\\n\\ \
            ```rust\\nfn main() { println!(\\\"<hello>\\\"); }\\n```\\n\\n\\ | Item | \
            Result |\\n| --- | --- |\\n| Copy | Formatted |\\n\";";
      Snapshot "insta::assert_snapshot!(render_markdown(markdown));" ]

(* src/clipboard_html_tests.rs:15 *)
let markdown_clipboard_preserves_local_link_destinations () =
  scenario
    [ Setup "let markdown = r#\"[parser](/repo/src/parser.rs:42) [**Windows \
            parser**](C:\\repo\\src\\parser.rs:42:7) [`relative \
            parser`](../src/parser.rs#L42-L48) [file \
            URL](file:///repo/src/parser.rs#L42) [escaped \
            path](/repo/a&amp;b/&lt;parser&gt;.rs:42) [Unicode path](</repo/my \
            project/解析.rs:42>) [![diagram](https://example.com/d...";
      Snapshot "insta::assert_snapshot!(render_markdown(markdown));" ]

(* src/clipboard_html_tests.rs:36 *)
let markdown_clipboard_images_are_inert () =
  scenario
    [ Check "assert_eq!( render_markdown( \"![tracking \
            pixel](https://example.com/pixel)\\n\\n\\ [![**Preview** & \
            details](https://example.com/image.png)](https://example.com/page)\" ), \
            \"<p>tracking pixel</p>\\n\\ <p><a \
            href=\\\"https://example.com/page\\\"><strong>Preview</strong> &amp; \
            details</a></p>\\n\" );" ]

(* src/clipboard_html_tests.rs:48 *)
let markdown_clipboard_escapes_raw_html_and_rejects_unsafe_destinations () =
  scenario
    [ Check "assert_eq!( render_markdown(\"<script>alert(1)</script>\\n\\nHello <img \
            src=x onerror=alert(1)>!\"), \
            \"&lt;script&gt;alert(1)&lt;/script&gt;\\n<p>Hello &lt;img src=x \
            onerror=alert(1)&gt;!</p>\\n\" );";
      Check "for (destination, visible_destination) in [ (\"javascript:alert(1)\", \
            \"javascript:alert(1)\"), (\"JaVaScRiPt:alert(1)\", \
            \"JaVaScRiPt:alert(1)\"), (\"jav&#x61;script:alert(1)\", \
            \"javascript:alert(1)\"), (\"data:text/html,unsafe\", \
            \"data:text/html,unsafe\"), ( \
            \"javascript:alert(&quot;&lt;&gt;&amp;&quot;)\", \"javascript:alert(\\\"&lt..." ]

(* src/clipboard_html_tests.rs:71 *)
let markdown_clipboard_unwraps_table_fences_independent_of_tui_preferences () =
  scenario
    [ Setup "let table = \"| Item | Result |\\n| --- | --- |\\n| Copy | Formatted |\\n\";";
      Check "for tables in [true, false] { \
            crate::markdown_render::preferences::init(codex_config::types::TuiRendering \
            { tables, ..Default::default() }); assert_eq!( \
            render_markdown(&format!(\"```markdown\\n{table}```\")), \
            render_markdown(table) ); }" ]

(* ---- src/clipboard_paste.rs ---- *)

(* src/clipboard_paste.rs:545 *)
let pasted_search_query_tests_mod_decl =
  "mod pasted_search_query_tests { ... }"

(* src/clipboard_paste.rs:549 *)
let collapses_whitespace () =
  scenario
    [ Check "assert_eq!( normalize_pasted_search_query(\" alpha\\n\\tbeta\\r\\n gamma \
            \"), Some(String::from(\"alpha beta gamma\")) );" ]

(* src/clipboard_paste.rs:558 *)
let pasted_paths_tests_mod_decl =
  "mod pasted_paths_tests { ... }"

(* src/clipboard_paste.rs:564 *)
let normalize_file_url () =
  scenario
    [ Setup "let input = \"file:///tmp/example.png\";";
      Setup "let result = normalize_pasted_path(input).expect(\"should parse file URL\");";
      Check "assert_eq!(result, PathBuf::from(\"/tmp/example.png\"));" ]

(* src/clipboard_paste.rs:571 *)
let normalize_shell_escaped_single_path () =
  scenario
    [ Setup "let input = \"/home/user/My\\\\ File.png\";";
      Setup "let result = normalize_pasted_path(input).expect(\"should unescape \
            shell-escaped path\");";
      Check "assert_eq!(result, PathBuf::from(\"/home/user/My File.png\"));" ]

(* src/clipboard_paste.rs:578 *)
let normalize_simple_quoted_path_fallback () =
  scenario
    [ Setup "let input = \"\\\"/home/user/My File.png\\\"\";";
      Setup "let result = normalize_pasted_path(input).expect(\"should trim simple \
            quotes\");";
      Check "assert_eq!(result, PathBuf::from(\"/home/user/My File.png\"));" ]

(* src/clipboard_paste.rs:585 *)
let normalize_single_quoted_unix_path () =
  scenario
    [ Setup "let input = \"'/home/user/My File.png'\";";
      Setup "let result = normalize_pasted_path(input).expect(\"should trim single \
            quotes via shlex\");";
      Check "assert_eq!(result, PathBuf::from(\"/home/user/My File.png\"));" ]

(* src/clipboard_paste.rs:592 *)
let normalize_multiple_tokens_returns_none () =
  scenario
    [ Act "// Two tokens after shell splitting → not a single path let input = \
            \"/home/user/a\\\\ b.png /home/user/c.png\";";
      Setup "let result = normalize_pasted_path(input);";
      Check "assert!(result.is_none());" ]

(* src/clipboard_paste.rs:600 *)
let pasted_image_format_png_jpeg_unknown () =
  scenario
    [ Check "assert_eq!( pasted_image_format(Path::new(\"/a/b/c.PNG\")), \
            EncodedImageFormat::Png );";
      Check "assert_eq!( pasted_image_format(Path::new(\"/a/b/c.jpg\")), \
            EncodedImageFormat::Jpeg );";
      Check "assert_eq!( pasted_image_format(Path::new(\"/a/b/c.JPEG\")), \
            EncodedImageFormat::Jpeg );";
      Check "assert_eq!( pasted_image_format(Path::new(\"/a/b/c\")), \
            EncodedImageFormat::Other );";
      Check "assert_eq!( pasted_image_format(Path::new(\"/a/b/c.webp\")), \
            EncodedImageFormat::Other );" ]

(* src/clipboard_paste.rs:624 *)
let normalize_windows_paths_with_spaces () =
  scenario
    [ Setup "let unquoted = r\"C:\\Users\\Alice\\My File.jpeg\";";
      Setup "let expected = Some(PathBuf::from(unquoted));";
      Check "#[cfg(target_os = \"linux\")] let expected = if is_probably_wsl() { use \
            std::os::unix::ffi::OsStringExt; // A container on a WSL kernel may lack the \
            distro's wslpath symlink. let Ok(mut output) = \
            std::process::Command::new(\"/bin/wslpath\") .args([\"-u\", unquoted]) \
            .current_dir(\"/\") .output() else { return; }; output.sta...";
      Check "for input in [ unquoted, r\"'C:\\Users\\Alice\\My File.jpeg'\", \
            r#\"\"C:\\Users\\Alice\\My File.jpeg\"\"#, ] { \
            assert_eq!(normalize_pasted_path(input), expected, \"{input}\"); }" ]

(* src/clipboard_paste.rs:658 *)
let windows_path_fallback_requires_missing_wslpath_and_default_mount () =
  scenario
    [ Setup "let directory = tempfile::tempdir().unwrap();";
      Setup "let missing_wslpath = directory.path().join(\"wslpath\");";
      Setup "let mountinfo = b\"24 23 0:21 / /mnt/c rw - 9p none rw\\n\\ 25 23 0:22 / \
            /mnt/d/Users rw - 9p none rw\\n\";";
      Check "assert_eq!( convert_windows_path(r\"C:\\Users\\Alice/My File.jpeg\", \
            &missing_wslpath, || { Ok(mountinfo.to_vec()) }), \
            Some(PathBuf::from(\"/mnt/c/Users/Alice/My File.jpeg\")) );";
      Check "assert_eq!( convert_windows_path(r\"D:\\Users\\Alice\\My File.jpeg\", \
            &missing_wslpath, || { Ok(mountinfo.to_vec()) }), None );";
      Check "assert_eq!( convert_windows_path(r\"C:\\..\\etc\\image.png\", \
            &missing_wslpath, || { Ok(mountinfo.to_vec()) }), None );" ]

(* src/clipboard_paste.rs:685 *)
let normalize_unc_windows_path () =
  scenario
    [ Setup "let input = r\"\\\\\\\\server\\\\share\\\\folder\\\\file.jpg\";";
      Setup "let result = normalize_pasted_path(input).expect(\"should accept UNC \
            windows path\");";
      Check "assert_eq!( result, PathBuf::from(r\"\\\\\\\\server\\\\share\\\\folder\\\\f \
            ile.jpg\") );" ]

(* src/clipboard_paste.rs:695 *)
let pasted_image_format_with_windows_style_paths () =
  scenario
    [ Check "assert_eq!( pasted_image_format(Path::new(r\"C:\\\\a\\\\b\\\\c.PNG\")), \
            EncodedImageFormat::Png );";
      Check "assert_eq!( pasted_image_format(Path::new(r\"C:\\\\a\\\\b\\\\c.jpeg\")), \
            EncodedImageFormat::Jpeg );";
      Check "assert_eq!( pasted_image_format(Path::new(r\"C:\\\\a\\\\b\\\\noext\")), \
            EncodedImageFormat::Other );" ]

(* ---- src/clipboard_paste_tests.rs ---- *)

(* src/clipboard_paste_tests.rs:8 *)
let clipboard_images_prefer_all_decodable_files_in_clipboard_order () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let first = dir.path().join(\"b.png\");";
      Setup "let second = dir.path().join(\"a.png\");";
      Setup "let invalid = dir.path().join(\"invalid.png\");";
      Setup "let portrait = DynamicImage::new_rgba8(/*width*/ 1, /*height*/ 2);";
      Setup "let landscape = DynamicImage::new_rgba8(/*width*/ 2, /*height*/ 1);";
      Act "portrait.save(&first).unwrap();";
      Act "landscape.save(&second).unwrap();";
      Act "std::fs::write(&invalid, b\"invalid\").unwrap();";
      Setup "let images = clipboard_images(vec![first, invalid.clone(), second], || { \
            panic!(\"a clipboard preview must not duplicate a copied file\") }) .unwrap();";
      Check "assert_eq!(images.collect::<Vec<_>>(), vec![portrait, landscape]);";
      Setup "let preview = DynamicImage::new_rgba8(/*width*/ 1, /*height*/ 1);";
      Setup "let images = clipboard_images(vec![invalid], || Ok(preview.clone())).unwrap();";
      Check "assert_eq!(images.collect::<Vec<_>>(), vec![preview]);" ]

(* src/clipboard_paste_tests.rs:32 *)
let wsl_helper_handles_bitmap_and_raw_png_without_accessing_the_clipboard () =
  scenario
    [ Act "use super::WSL_IMAGE_SCRIPT;";
      Setup "let helper = WSL_IMAGE_SCRIPT \
            .replace(\"[System.Windows.Forms.Clipboard]::GetImage()\", \"$bitmap\") \
            .replace(\"[ClipboardPng]::Read(\", \"Read-SyntheticPng (\");";
      Check "assert!(!helper.contains(\"System.Windows.Forms.Clipboard\"));";
      Check "assert!(!helper.contains(\"[ClipboardPng]::Read\"));";
      Check "for (case, exit_code) in [ (\"bitmap\", 0), (\"image/png\", 0), (\"PNG\", \
            0), (\"corrupt\", 1), (\"corrupt-then-PNG\", 0), (\"oversized\", 1), \
            (\"text\", 1), ] { let script = format!( r#\" $ErrorActionPreference = \
            'Stop' Add-Type -AssemblyName System.Drawing $image = \
            [System.Drawing.Bitmap]::new(12, 7) $image.SetPixel(1, 1, [Syste..." ]

(* ---- src/clock_format_tests.rs ---- *)

(* src/clock_format_tests.rs:7 *)
let time_locale_uses_first_nonempty_setting () =
  scenario
    [ Check "for (values, expected) in [ ( [Some(\"C\"), Some(\"en_US.UTF-8\"), \
            Some(\"de_DE.UTF-8\")], Some(\"C\"), ), ( [Some(\"\"), Some(\"C.UTF-8\"), \
            Some(\"en_US.UTF-8\")], Some(\"C.UTF-8\"), ), ([None, Some(\"\"), \
            Some(\"C.utf8\")], Some(\"C.utf8\")), ([Some(\"invalid\"), Some(\"C\"), \
            None], Some(\"invalid\")), ([None, Some(\"\"), None], None), ] { let..." ]

(* src/clock_format_tests.rs:35 *)
let standard_locales_and_unavailable_locales () =
  scenario
    [ Check "for locale in [\"C\", \"POSIX\", \"C.UTF-8\", \"C.utf8\"] { assert_eq!( \
            detect_time_locale(locale), Some(ClockFormat::TwentyFourHour) ); }";
      Check "for locale in [ \"codex_missing_locale\", \"C.codex_missing_encoding\", \
            \"invalid\\0locale\", ] { assert_eq!(detect_time_locale(locale), None); }";
      Check "#[cfg(not(all(target_os = \"linux\", target_env = \"gnu\")))] \
            assert_eq!(detect_time_locale(\"de_DE.UTF-8\"), None);" ]

(* src/clock_format_tests.rs:54 *)
let strftime_hour_fields_determine_the_clock () =
  scenario
    [ Check "for (pattern, expected) in [ (\"%I:%M:%S %p\", \
            Some(ClockFormat::TwelveHour)), (\"%l:%M %P\", \
            Some(ClockFormat::TwelveHour)), (\"%r\", Some(ClockFormat::TwelveHour)), \
            (\"%H:%M:%S\", Some(ClockFormat::TwentyFourHour)), (\"%k:%M\", \
            Some(ClockFormat::TwentyFourHour)), (\"%R\", \
            Some(ClockFormat::TwentyFourHour)), (\"%T %Z\", Some(Clo..." ]

(* src/clock_format_tests.rs:78 *)
let native_patterns_ignore_literals_and_use_the_first_alternative () =
  scenario
    [ Check "for (pattern, symbols, expected) in [ (\"h:mm tt\", \"hH\", \
            Some(ClockFormat::TwelveHour)), (\"HH:mm\", \"hH\", \
            Some(ClockFormat::TwentyFourHour)), (\"h 'H; o''clock' a\", \"hHKk\", \
            Some(ClockFormat::TwelveHour)), (\"'h' HH:mm;h:mm tt\", \"hH\", \
            Some(ClockFormat::TwentyFourHour)), (\"h:mm tt;HH:mm\", \"hH\", \
            Some(ClockFormat::TwelveHou..." ]

let all_scenarios =
  [ remote_environment ();
    remote_tmux_environment ();
    local_environment ();
    local_wsl_environment ();
    osc52_encoding_roundtrips ();
    osc52_rejects_payload_larger_than_limit ();
    osc52_wraps_tmux_passthrough ();
    write_osc52_to_writer_emits_sequence_verbatim ();
    ssh_on_wsl_with_forwarded_x11_uses_native_clipboard ();
    ssh_on_wsl_attempts_windows_and_osc52 ();
    ssh_reports_failure_when_all_backends_fail ();
    ssh_on_wsl_inside_tmux_attempts_windows_and_tmux ();
    ssh_inside_tmux_falls_back_to_osc52_when_tmux_copy_fails ();
    ssh_inside_tmux_reports_tmux_and_osc52_errors_when_both_fail ();
    local_uses_native_clipboard_first ();
    local_copy_offers_html_only_for_markdown ();
    local_non_wsl_falls_back_to_osc52_when_native_fails ();
    local_tmux_fallback_prefers_tmux_when_native_fails ();
    local_wsl_uses_windows_and_skips_osc52_on_success ();
    local_wsl_falls_back_to_osc52_when_powershell_fails ();
    local_reports_both_errors_when_native_and_osc52_fail ();
    local_wsl_reports_windows_and_osc52_errors_when_all_fail ();
    markdown_clipboard_preserves_rich_formatting ();
    markdown_clipboard_preserves_local_link_destinations ();
    markdown_clipboard_images_are_inert ();
    markdown_clipboard_escapes_raw_html_and_rejects_unsafe_destinations ();
    markdown_clipboard_unwraps_table_fences_independent_of_tui_preferences ();
    collapses_whitespace ();
    normalize_file_url ();
    normalize_shell_escaped_single_path ();
    normalize_simple_quoted_path_fallback ();
    normalize_single_quoted_unix_path ();
    normalize_multiple_tokens_returns_none ();
    pasted_image_format_png_jpeg_unknown ();
    normalize_windows_paths_with_spaces ();
    windows_path_fallback_requires_missing_wslpath_and_default_mount ();
    normalize_unc_windows_path ();
    pasted_image_format_with_windows_style_paths ();
    clipboard_images_prefer_all_decodable_files_in_clipboard_order ();
    wsl_helper_handles_bitmap_and_raw_png_without_accessing_the_clipboard ();
    time_locale_uses_first_nonempty_setting ();
    standard_locales_and_unavailable_locales ();
    strftime_hour_fields_determine_the_clock ();
    native_patterns_ignore_literals_and_use_the_first_alternative () ]

(* ---- executable semantic pins ---- *)
(* OSC 52 exact sequence/tmux wrap/size cap, pasted
   search-query collapsing and clock locale/strftime
   precedence. *)
let clipboard_copy_html_paste_clock_pin =
  let module E = Codex_clipboard_editor in
  let module K = Codex_precision_clock_color_goal in
  E.osc52_sequence "hello" E.Direct
  = Ok "\x1b]52;c;aGVsbG8=\x07"
  && E.osc52_sequence "hello" E.Escaped_dcs
     = Ok "\x1bPtmux;\x1b\x1b]52;c;aGVsbG8=\x07\x1b\\"
  && E.osc52_sequence
       (String.make (E.osc52_max_raw_bytes + 1) 'x')
       E.Direct
     = Error
         (Printf.sprintf "OSC 52 payload too large (%d bytes; max %d)"
            (E.osc52_max_raw_bytes + 1) E.osc52_max_raw_bytes)
  && E.normalize_pasted_search_query " alpha\n\tbeta\r\n gamma "
     = Some "alpha beta gamma"
  && E.normalize_pasted_search_query "  \n " = None
  && K.time_locale ~lc_all:(Some "") ~lc_time:(Some "C.UTF-8")
       ~lang:(Some "en_US.UTF-8")
     = Some "C.UTF-8"
  && K.time_locale ~lc_all:None ~lc_time:(Some "")
       ~lang:None
     = None
  && K.parse_strftime "%I:%M:%S %p" = Some K.Twelve_hour
  && K.parse_strftime "%H:%M:%S" = Some K.Twenty_four_hour
  && K.parse_strftime "%H %I" = None
  && K.parse_strftime "%%H" = None
