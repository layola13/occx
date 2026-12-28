(* codex suite focus palette startup checks: body transcription.
   Upstream: suite focus_palette, gov-cloud guidance, job-control, live-palette idle-escape, oss-startup and provider-defaults tests
   at 52baeae (43 declarations), as ordered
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

(* ---- tests/suite/focus_palette.rs ---- *)

(* tests/suite/focus_palette.rs:24 *)
let startup_timeout_const =
  "const STARTUP_TIMEOUT: Duration = Duration::from_secs(/*secs*/ \
      30);"

(* tests/suite/focus_palette.rs:25 *)
let focus_input_timeout_const =
  "const FOCUS_INPUT_TIMEOUT: Duration = \
      Duration::from_secs(/*secs*/ 5);"

(* tests/suite/focus_palette.rs:26 *)
let focus_probe_input_const =
  "const FOCUS_PROBE_INPUT: &str = \"focus-palette-24527\";"

(* tests/suite/focus_palette.rs:48 *)
let startup_finishes_when_launcher_restores_blocking_input () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex_home = tempfile::tempdir()?;";
      Act "write_test_config(codex_home.path(), &repo_root)?;";
      Setup "let mut terminal = PtyCodex::start(&repo_root, codex_home, \
            &[])?;";
      Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while !contains_bytes(&terminal.output, b\"\\x1b[6n\") { \
          terminal.ensure_running()?; ensure!(Instant::now() < deadline, \
          \"missing startup cursor query\"); \
          terminal.read_output(Duration::from_millis(/*millis*/ 50))?; }";
      Act "// The launcher shares stdin's file status flags. Answer only \
          the cursor query // so the probe must time out after reading \
          the reply without another keystroke. let fd = \
          terminal.slave.as_raw_fd();";
      Setup "let flags = unsafe { libc::fcntl(fd, libc::F_GETFL) };";
      Act "if flags == -1 || unsafe { libc::fcntl(fd, libc::F_SETFL, \
          flags & !libc::O_NONBLOCK) }";
      Act "== -1 { return Err(std::io::Error::last_os_error().into()); }";
      Act "terminal.write_input(b\"\\x1b[1;1R\")?;";
      Act "while !terminal.screen_contains(\"OpenAI Codex\") { \
          terminal.ensure_running()?; ensure!(Instant::now() < deadline, \
          \"startup hung on blocking input\"); \
          terminal.read_output(Duration::from_millis(/*millis*/ 50))?; }";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:78 *)
let focus_gained_with_unanswered_palette_queries_preserves_immediate_input () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex_home = tempfile::tempdir()?;";
      Act "write_test_config(codex_home.path(), &repo_root)?;";
      Setup "let mut terminal = PtyCodex::start(&repo_root, codex_home, \
            &[\"--no-alt-screen\"])?;";
      Act "terminal.wait_for_startup()?;";
      Setup "let startup_output_len = terminal.output.len();";
      Setup "let focus_started = Instant::now();";
      Act "terminal.write_input(format!(\"\\u{1b}[I{FOCUS_PROBE_INPUT}\").as_bytes())?;";
      Act "terminal.wait_for_focus_input(FOCUS_PROBE_INPUT, \
          focus_started, startup_output_len)?;";
      Setup "let delayed_input = format!(\"{FOCUS_PROBE_INPUT}-delayed\");";
      Setup "let delayed_focus_started = Instant::now();";
      Act "terminal.write_input(b\"\\x1b[I\")?;";
      Act "terminal.read_output(Duration::from_millis(/*millis*/ 20))?;";
      Act "terminal.write_input(delayed_input.as_bytes())?;";
      Act "terminal.wait_for_focus_input(&delayed_input, \
          delayed_focus_started, startup_output_len)?;";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:103 *)
let idle_focus_loss_does_not_write_to_the_terminal () =
  scenario
    [ Setup "let workspace = tempfile::tempdir()?;";
      Setup "let quiet_period = Duration::from_secs(/*secs*/ 1);";
      Act "for fullscreen in [false, true] { let codex_home = \
          tempfile::tempdir()?; write_test_config(codex_home.path(), \
          workspace.path())?; let mut args = vec![ \"--no-daemon\", \
          \"-c\", \"tui.animations=false\", \"-c\", \
          \"check_for_update_on_startup=false\", \"-c\", \
          \"openai_base...";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:157 *)
let interactive_startup_honors_codex_home_symlink_opt_out () =
  scenario
    [ Act "use core_test_support::responses;";
      Act "use wiremock::matchers::body_string_contains;";
      Act "core_test_support::skip_if_sandbox!(Ok(()));";
      Setup "let workspace = tempfile::tempdir()?;";
      Setup "let workspace_path = workspace.path().canonicalize()?;";
      Setup "let codex_home = tempfile::tempdir()?;";
      Setup "let target = tempfile::tempdir()?;";
      Setup "let visualizations = \
            codex_home.path().join(\"visualizations\");";
      Act "std::os::unix::fs::symlink(target.path(), &visualizations)?;";
      Act "write_test_config(codex_home.path(), &workspace_path)?;";
      Setup "let server = responses::start_mock_server().await;";
      Act "// Automatic thread-title requests must not consume the tool \
          responses. let _title_mock = responses::mount_sse_once_match( \
          &server, \
          body_string_contains(r#\"\\\"thread_source\\\":\\\"system\\\"\"#), \
          responses::sse(vec![ \
          responses::ev_assistant_message(\"title\", r#\"{\"t...";
      Setup "let _write_mock = responses::mount_sse_once_match( &server, \
            body_string_contains(r#\"\\\"thread_source\\\":\\\"user\\\"\"#), \
            responses::sse(vec![ \
            responses::ev_exec_command_call_with_args( \"write\", \
            &serde_json::json!({ \"cmd\": \"printf ready > ready.txt\", \
            \"workdir\": vi...";
      Setup "let completion_mock = responses::mount_sse_once_match( \
            &server, \
            body_string_contains(r#\"\\\"thread_source\\\":\\\"user\\\"\"#), \
            responses::sse(vec![ \
            responses::ev_assistant_message(\"ready\", \
            \"symlink-opt-out-ready\"), \
            responses::ev_completed(\"complete\"), ]), ) .await;";
      Setup "let base_url = server.uri();";
      Setup "let visualizations = \
            toml::Value::String(visualizations.display().to_string());";
      Setup "let config_path = codex_home.path().join(\"config.toml\");";
      Setup "let config = std::fs::read_to_string(&config_path)?;";
      Act "std::fs::write( config_path, format!( \
          \"allow_symlinked_codex_home = true\\n\\ sandbox_mode = \
          \\\"workspace-write\\\"\\n\\ approval_policy = \
          \\\"never\\\"\\n\\ {config}\\n\\ \
          [sandbox_workspace_write]\\nwritable_roots = \
          [{visualizations}]\\n\\ [model_providers.test]\\nname = \
          \\\"M...";
      Act "// A fresh home has no daemon. Writing through the link \
          exercises the embedded server's // local executor and its \
          sandbox policy. let mut terminal = PtyCodex::start( \
          &workspace_path, codex_home, &[ \"--no-alt-screen\", \"-c\", \
          \"model_provider=\\\"test\\\"\", \"Write ...";
      Act "terminal.wait_for_startup()?;";
      Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while Instant::now() < deadline { \
          terminal.read_output(Duration::from_millis(/*millis*/ 50))?; \
          if terminal.screen_contains(\"symlink-opt-out-ready\") { let \
          tool_output = completion_mock \
          .function_call_output_text(\"write\") .context(\"missing \
          symlink write tool ...";
      Act "bail!( \"interactive startup did not honor the symlink \
          opt-out; screen:\\n{}\", terminal.screen_contents(), );" ]

(* tests/suite/focus_palette.rs:263 *)
let default_owned_screen_entry_paints_before_sync_ends_and_exit_clears_inline_draft () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex_home = tempfile::tempdir()?;";
      Act "write_test_config(codex_home.path(), &repo_root)?;";
      Setup "let mut terminal = PtyCodex::start(&repo_root, codex_home, \
            &[])?;";
      Act "terminal.wait_for_startup()?;";
      Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while !terminal.parser.screen().alternate_screen() && \
          Instant::now() < deadline { \
          terminal.read_output(Duration::from_millis(/*millis*/ 50))?; \
          terminal.answer_startup_queries()?; \
          terminal.ensure_running()?; }";
      Act "ensure!( terminal.parser.screen().alternate_screen(), \"owned \
          screen did not open\" );";
      Act "terminal.wait_for_screen(\"GPT-5.6 Terra\")?;";
      Act "ensure!( terminal.parser.screen().alternate_screen(), \
          \"fullscreen did not survive application startup\" );";
      Setup "let enter_alt = b\"\\x1b[?1049h\";";
      Setup "let begin_sync = b\"\\x1b[?2026h\";";
      Setup "let end_sync = b\"\\x1b[?2026l\";";
      Setup "let entry = terminal .output .windows(enter_alt.len()) \
            .position(|bytes| bytes == enter_alt) .context(\"missing \
            owned-screen entry\")?;";
      Setup "let begin = terminal.output[..entry] \
            .windows(begin_sync.len()) .rposition(|bytes| bytes == \
            begin_sync) .context(\"missing synchronized update before \
            owned-screen entry\")?;";
      Act "ensure!( !terminal.output[begin..entry] \
          .windows(end_sync.len()) .any(|bytes| bytes == end_sync), \
          \"owned-screen entry happened outside a synchronized update\" \
          );";
      Setup "let end = entry + terminal.output[entry..] \
            .windows(end_sync.len()) .position(|bytes| bytes == end_sync) \
            .context(\"missing synchronized update end after owned-screen \
            entry\")?;";
      Setup "let (rows, cols) = terminal.parser.screen().size();";
      Setup "let mut first_frame = vt100::Parser::new(rows, cols, \
            /*scrollback_len*/ 0);";
      Act "first_frame.process(&terminal.output[..end]);";
      Setup "let first_contents = first_frame.screen().contents();";
      Act "ensure!( first_contents.contains(\"OpenAI Codex\") && \
          first_contents.contains(\"Ask Codex to do anything\"), \
          \"owned-screen synchronization ended before its first complete \
          loading frame:\\n{first_contents}\" );";
      Setup "let composer_row = first_contents .lines() .position(|line| \
            line.contains(\"Ask Codex to do anything\")) \
            .context(\"missing composer in first owned-screen frame\")?;";
      Check "assert_eq!( ( first_contents.matches(\"Ask Codex to do \
            anything\").count(), first_frame.screen().cursor_position(), \
            first_frame.screen().hide_cursor(), ), (1, \
            (u16::try_from(composer_row)?, 2), false), \"first \
            owned-screen frame must contain one composer with ...";
      Act "terminal.write_input(b\"\\x1b[99;5u\")?;";
      Act "check_exit_reports(&mut terminal, b\"\\x1b[c\", \
          b\"\\x1b[?1;2c\")" ]

(* tests/suite/focus_palette.rs:334 *)
let quit_drains_mouse_reports_when_startup_da1_is_late () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex_home = tempfile::tempdir()?;";
      Act "write_test_config(codex_home.path(), &repo_root)?;";
      Setup "let mut terminal = PtyCodex::start(&repo_root, codex_home, \
            &[])?;";
      Act "// Withhold the startup DA1 until the TUI has entered the \
          alternate screen. terminal.keyboard_answered = true;";
      Act "terminal.wait_for_screen(\"GPT-5.6 Terra\")?;";
      Act "// The popup can show \"exit Codex\" after just /q. Paste the \
          whole command as one // event so Enter cannot arrive while the \
          remaining keys are buffered. \
          terminal.write_input(b\"\\x1b[?1;2c\\x1b[200~/quit\\x1b[201~\")?;";
      Act "terminal.wait_for_screen(\"exit Codex\")?;";
      Act "terminal.write_input(b\"\\r\")?;";
      Act "check_exit_reports(&mut terminal, b\"\\x1b[5n\", \
          b\"\\x1b[0n\")" ]

(* tests/suite/focus_palette.rs:350 *)
let check_exit_reports () =
  scenario
    [ Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "terminal.wait_for_exit_query(query, deadline)?;";
      Check "assert_eq!( terminal.parser.screen().mouse_protocol_mode(), \
            vt100::MouseProtocolMode::None );";
      Act "// Make either reply straddle the first 1 KiB of in-flight \
          input. let mut reports = b\"\\x1b[<51;23;56M\".repeat(85);";
      Act "reports.push(b'x');";
      Act "reports.extend_from_slice(reply);";
      Act "terminal.write_input(&reports)?;";
      Act "loop { terminal.read_output(Duration::from_millis(/*millis*/ \
          50))?; if let Some(status) = terminal.child.try_wait()? { \
          ensure!(status.success(), \"owned screen exited with \
          {status}\"); break; } ensure!( Instant::now() < deadline, \
          \"owned screen did not exit; s...";
      Act "terminal.read_output(Duration::ZERO)?;";
      Act "ensure!( !contains_bytes(&terminal.output, b\"\\x1b[0 q\"), \
          \"default session reset the host cursor shape\" );";
      Act "terminal.write_input(b\"shell\\n\")?;";
      Setup "let mut shell_input = [0; 6];";
      Act "terminal.slave.read_exact(&mut shell_input)?;";
      Check "assert_eq!(&shell_input, b\"shell\\n\");";
      Act "ensure!( !terminal.parser.screen().alternate_screen(), \
          \"alternate screen was not restored\" );";
      Act "ensure!( !terminal .screen_contents() .contains(\"Ask Codex to \
          do anything\"), \"owned-screen exit left the inline composer \
          visible\" );";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:397 *)
let fullscreen_transcript_can_opt_out_to_terminal_scrollback () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex_home = tempfile::tempdir()?;";
      Act "write_test_config(codex_home.path(), &repo_root)?;";
      Setup "let mut terminal = PtyCodex::start( &repo_root, codex_home, \
            &[\"-c\", \"tui.fullscreen_transcript=false\"], )?;";
      Act "terminal.wait_for_startup()?;";
      Act "terminal.wait_for_screen(\"GPT-5.6 Terra\")?;";
      Act "ensure!( !terminal .output .windows(b\"\\x1b[?1049h\".len()) \
          .any(|bytes| bytes == b\"\\x1b[?1049h\"), \"fullscreen opt-out \
          entered the alternate screen\" );";
      Act "ensure!( !contains_bytes(&terminal.output, b\"\\x1b[0 q\"), \
          \"scrollback composer reset the host cursor shape\" );";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:449 *)
let start_cli () =
  scenario
    [ Setup "let codex = codex_utils_cargo_bin::cargo_bin(\"codex\") \
            .context(\"build codex-cli and set CARGO_BIN_EXE_codex to its \
            executable\")?;";
      Act "Self::start_binary( &codex, repo_root, codex_home, extra_args, \
          /*editor*/ None, )" ]

(* tests/suite/focus_palette.rs:461 *)
let start_binary () =
  scenario
    [ Setup "let mut command = Command::new(codex);";
      Act "command.env(\"TERM_PROGRAM\", \"kitty\");";
      Act "Self::start_command(command, repo_root, codex_home, \
          extra_args, editor)" ]

(* tests/suite/focus_palette.rs:473 *)
let start_command () =
  scenario
    [ Setup "let mut master_fd = -1;";
      Setup "let mut slave_fd = -1;";
      Setup "let mut window_size = libc::winsize { ws_row: 32, ws_col: 120, \
            ws_xpixel: 0, ws_ypixel: 0, };";
      Act "// SAFETY: `openpty` initializes both file descriptors on \
          success, and the supplied window // size remains valid for the \
          duration of the call. let result = unsafe { libc::openpty( \
          &mut master_fd, &mut slave_fd, /*name*/ std::ptr::null_mut(), \
          /*termp*/ std::...";
      Act "if result == -1 { return \
          Err(std::io::Error::last_os_error()).context(\"open focus-test \
          pseudo-terminal\"); }";
      Act "// SAFETY: a successful `openpty` transfers ownership of both \
          unique file descriptors. let master = File::from(unsafe { \
          OwnedFd::from_raw_fd(master_fd) });";
      Act "// SAFETY: `slave_fd` is the second unique descriptor \
          initialized by `openpty`. let slave = File::from(unsafe { \
          OwnedFd::from_raw_fd(slave_fd) });";
      Setup "let stdin = slave.try_clone().context(\"clone pseudo-terminal \
            stdin\")?;";
      Setup "let stdout = slave.try_clone().context(\"clone pseudo-terminal \
            stdout\")?;";
      Act "if let Some(editor) = editor { command.env(\"VISUAL\", \
          editor); }";
      Setup "let child = command .args(extra_args) .arg(\"-C\") \
            .arg(repo_root) .env(\"TERM\", \"xterm-256color\") // This PTY \
            answers its own capability probes; it is not inside the \
            caller's mux. .env_remove(\"TMUX\") .env_remove(\"TMUX_PANE\") \
            .env_remove(\"STY\") .env_remove(\"SS...";
      Act "Ok(Self { master, slave, child, parser: vt100::Parser::new( \
          /*rows*/ 32, /*cols*/ 120, /*scrollback_len*/ 0, ), output: \
          Vec::new(), cursor_answered: false, palette_answered: false, \
          keyboard_answered: false, answer_handoff_queries: false, \
          _codex_home: codex_..." ]

(* tests/suite/focus_palette.rs:562 *)
let wait_for_startup () =
  scenario
    [ Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while Instant::now() < deadline { \
          self.read_output(Duration::from_millis(/*millis*/ 50))?; \
          self.answer_startup_queries()?; if self.palette_answered && \
          self.screen_contains(\"OpenAI Codex\") { return Ok(()); } if \
          let Some(status) = self.child.try_wait()? { bai...";
      Act "bail!( \"Codex did not initialize within {:?}; screen:\\n{}\", \
          STARTUP_TIMEOUT, self.screen_contents(), );" ]

(* tests/suite/focus_palette.rs:587 *)
let wait_for_focus_input () =
  scenario
    [ Act "while focus_started.elapsed() < FOCUS_INPUT_TIMEOUT { \
          self.read_output(Duration::from_millis(/*millis*/ 20))?; let \
          focus_output = &self.output[startup_output_len..]; ensure!( \
          !contains_bytes(focus_output, b\"\\x1b]10;?\") && \
          !contains_bytes(focus_output, b\"\\x1...";
      Act "bail!( \"focus-time palette refresh blocked or discarded \
          {input:?} for more than {:?}; \\ screen:\\n{}\", \
          FOCUS_INPUT_TIMEOUT, self.screen_contents(), );" ]

(* tests/suite/focus_palette.rs:639 *)
let read_output () =
  scenario
    [ Setup "let timeout_ms = timeout.as_millis().min(libc::c_int::MAX as \
            u128) as libc::c_int;";
      Setup "let mut descriptor = libc::pollfd { fd: \
            self.master.as_raw_fd(), events: libc::POLLIN, revents: 0, };";
      Act "// SAFETY: `descriptor` points to one initialized poll \
          descriptor. let ready = unsafe { libc::poll(&mut descriptor, \
          /*nfds*/ 1, timeout_ms) };";
      Act "if ready == -1 { let error = std::io::Error::last_os_error(); \
          if error.kind() == std::io::ErrorKind::Interrupted { return \
          Ok(()); } return Err(error).context(\"poll focus-test \
          pseudo-terminal\"); }";
      Act "if ready == 0 || descriptor.revents & libc::POLLIN == 0 { \
          return Ok(()); }";
      Setup "let mut chunk = [0_u8; 8192];";
      Setup "let count = self.master.read(&mut chunk)?;";
      Setup "let start = self.output.len().saturating_sub(2);";
      Act "self.output.extend_from_slice(&chunk[..count]);";
      Act "self.parser.process(&chunk[..count]);";
      Act "if self.answer_handoff_queries && \
          contains_bytes(&self.output[start..], b\"\\x1b[c\") { \
          self.write_input(b\"\\x1b[?1;2c\")?; }";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:673 *)
let write_input () =
  scenario
    [ Act "self.master.write_all(bytes)?;";
      Act "self.master.flush()?;";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:683 *)
let screen_contents () =
  scenario
    [ Act "self.parser.screen().contents()" ]

(* tests/suite/focus_palette.rs:687 *)
let wait_for_exit () =
  scenario
    [ Act "while Instant::now() < deadline { \
          self.read_output(Duration::from_millis(/*millis*/ 50))?; \
          self.answer_startup_queries()?; if let Some(status) = \
          self.child.try_wait()? { // The final diagnostic may have \
          arrived between read and exit. loop { let before = sel...";
      Act "bail!(\"Codex did not exit: {}\", self.screen_contents())" ]

(* tests/suite/focus_palette.rs:705 *)
let wait_for_exit_query () =
  scenario
    [ Setup "let exit_start = self.output.len();";
      Act "while !contains_bytes(&self.output[exit_start..], query) { \
          self.ensure_running()?; ensure!( Instant::now() < deadline, \
          \"missing exit query {query:?}\\n{}\", self.screen_contents() \
          ); self.read_output(Duration::from_millis(/*millis*/ 50))?; }";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:734 *)
let ensure_running () =
  scenario
    [ Act "ensure!( self.child.try_wait()?.is_none(), \"Codex exited \
          unexpectedly; screen:\\n{}\", self.screen_contents() );";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:756 *)
let contains_bytes () =
  scenario
    [ Act "buffer.windows(needle.len()).any(|window| window == needle)" ]

(* tests/suite/focus_palette.rs:761 *)
let prepare_timed_startup () =
  scenario
    [ Act "write_test_config_with_bundled_models(codex_home, repo_root)?;";
      Setup "let sqlite = \
            SqliteConfig::new_for_testing(codex_home.try_into()?);";
      Act "StateRuntime::init(sqlite, OPENAI_PROVIDER_ID.to_owned()) \
          .await? .close() .await;";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:772 *)
let write_test_config_with_bundled_models () =
  scenario
    [ Act "write_test_config(codex_home, repo_root)?;";
      Act "// Model fetches must not delay the startup screens this PTY \
          is waiting for. let catalog = \
          codex_home.join(\"models.json\");";
      Act "std::fs::write( &catalog, \
          serde_json::to_vec(&codex_models_manager::bundled_models_response()?)?, \
          )?;";
      Setup "let catalog = serde_json::to_string(&catalog)?;";
      Setup "let path = codex_home.join(\"config.toml\");";
      Setup "let config = std::fs::read_to_string(&path)?;";
      Act "std::fs::write(path, format!(\"model_catalog_json = \
          {catalog}\\n{config}\"))?;";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:790 *)
let write_test_config () =
  scenario
    [ Setup "let repo_root = repo_root.display();";
      Setup "let config = format!( \"model = \
            \\\"gpt-5.6-terra\\\"\\nmodel_provider = \\\"openai\\\"\\n\\ \
            suppress_unstable_features_warning = true\\nanalytics.enabled \
            = false\\n\\ features.daemon_auto_start = false\\n\\ \
            notice.model_migrations.\\\"gpt-5.6-terra\\\" = \
            \\\"gpt-6-sol\\\"\\n\\n\\ [pr...";
      Act "std::fs::write(codex_home.join(\"config.toml\"), config) \
          .context(\"write focus-test Codex configuration\")?;";
      Act "std::fs::write( codex_home.join(\"auth.json\"), \
          r#\"{\"OPENAI_API_KEY\":\"focus-palette-test\",\"tokens\":null,\"last_refresh\":null}\"#, \
          ) .context(\"write focus-test API-key authentication\")" ]

(* tests/suite/focus_palette.rs:808 *)
let directory_trust_prompt () =
  scenario
    [ Setup "let workspace = tempfile::tempdir()?;";
      Act "std::fs::create_dir(workspace.path().join(\".git\"))?;";
      Act "std::fs::write(workspace.path().join(\".git/HEAD\"), \"ref: \
          refs/heads/main\\n\")?;";
      Setup "let home = tempfile::tempdir()?;";
      Act "write_test_config_with_bundled_models(home.path(), \
          home.path())?;";
      Setup "let mut terminal = PtyCodex::start(workspace.path(), home, \
            &[\"--no-daemon\", \"--no-alt-screen\"])?;";
      Act "terminal.wait_for_screen(\"Trust and continue\")?;";
      Act "// Wait for the protected prompt to accept fresh input. let \
          deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while !terminal.screen_contains(\"› 2.\") { ensure!( \
          Instant::now() < deadline, \"trust prompt did not accept \
          input\" ); terminal.ensure_running()?; \
          terminal.write_input(b\"\\x1b[B\")?; \
          terminal.read_output(Duration::from_millis(/*millis*/ 50))?; }";
      Act "Ok((workspace, terminal))" ]

(* tests/suite/focus_palette.rs:832 *)
let ctrl_c_exits_startup_directory_trust () =
  scenario
    [ Setup "let (_workspace, mut terminal) = directory_trust_prompt()?;";
      Setup "let config = \
            terminal._codex_home.path().join(\"config.toml\");";
      Setup "let before = std::fs::read_to_string(&config)?;";
      Act "terminal.write_input(b\"\\x03\")?;";
      Check "loop { terminal.read_output(Duration::from_millis(/*millis*/ \
            50))?; terminal.answer_startup_queries()?; \
            ensure!(!terminal.screen_contains(\"Agent command center\")); \
            if let Some(status) = terminal.child.try_wait()? { \
            ensure!(status.success(), \"Codex exited wi..." ]

(* tests/suite/focus_palette.rs:852 *)
let ctrl_c_interrupts_embedded_storage_reopen_after_trust () =
  scenario
    [ Setup "let (_workspace, mut terminal) = directory_trust_prompt()?;";
      Setup "let storage = tempfile::tempdir()?;";
      Setup "let sqlite = \
            SqliteConfig::new_for_testing(storage.path().try_into()?);";
      Act "// Hold the backfill lease to block the replacement server. \
          Recreating // the logs database signals that it has started \
          opening the new store. let runtime = \
          StateRuntime::init(sqlite.clone(), \
          OPENAI_PROVIDER_ID.to_owned()).await?;";
      Act "ensure!(runtime.try_claim_backfill(/*lease_seconds*/ \
          60).await?);";
      Act "runtime.close().await;";
      Act "std::fs::remove_file(sqlite.logs_db_path())?;";
      Setup "let sqlite_home = serde_json::to_string(storage.path())?;";
      Act "std::fs::write( \
          terminal._codex_home.path().join(\"config.toml\"), format!( \
          r#\"sqlite_home = {sqlite_home} model_provider = \"fixture\" \
          analytics.enabled = false [model_providers.fixture] name = \
          \"fixture\" base_url = \"http://127.0.0.1:1/v1\" wire_api = \
          \"responses...";
      Act "terminal.write_input(b\"\\x1b[A\")?;";
      Act "terminal.wait_for_screen(\"› 1.\")?;";
      Act "terminal.write_input(b\"\\r\")?;";
      Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while !sqlite.logs_db_path().is_file() { ensure!( \
          Instant::now() < deadline, \"embedded server did not \
          reconnect\" ); terminal.ensure_running()?; \
          terminal.read_output(Duration::from_millis(/*millis*/ 50))?; \
          terminal.answer_startup_queries()?; }";
      Act "terminal.write_input(b\"\\x03\")?;";
      Setup "let status = terminal.wait_for_exit(deadline)?;";
      Act "ensure!(status.success(), \"Codex exited with {status}\");";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:896 *)
let no_daemon_skips_startup_and_discovery () =
  scenario
    [ Act "for running in [false, true] { let workspace = \
          tempfile::tempdir()?; let home = tempfile::tempdir()?; \
          write_test_config_with_bundled_models(home.path(), \
          workspace.path())?; let config = \
          home.path().join(\"config.toml\"); let contents = \
          std::fs::read_to_string...";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:949 *)
let resume_shows_loading_until_connection_fails () =
  scenario
    [ Setup "let workspace = tempfile::tempdir()?;";
      Setup "let home = tempfile::tempdir_in(\"/tmp\")?;";
      Act "write_test_config(home.path(), workspace.path())?;";
      Setup "let socket = home.path().join(\"server.sock\");";
      Setup "let listener = \
            std::os::unix::net::UnixListener::bind(&socket)?;";
      Setup "let endpoint = format!(\"unix://{}\", socket.display());";
      Setup "let mut terminal = PtyCodex::start_cli( workspace.path(), \
            home, &[\"resume\", \"--no-alt-screen\", \"--remote\", \
            &endpoint], )?;";
      Act "terminal.wait_for_screen(\"Loading sessions…\")?;";
      Snapshot "insta::assert_snapshot!(terminal.screen_contents(), @\"Loading \
               sessions…\");";
      Act "drop(listener);";
      Act "ensure!(!terminal.child.wait()?.success());";
      Act "terminal.wait_for_screen(\"Error:\")?;";
      Act "ensure!(terminal.screen_contents().starts_with(\"Error:\"));";
      Act "Ok(())" ]

(* tests/suite/focus_palette.rs:971 *)
let auto_daemon_start_failure_exits_with_manual_fallback_hint () =
  scenario
    [ Setup "let workspace = tempfile::tempdir()?;";
      Setup "let home = tempfile::tempdir()?;";
      Act "write_test_config(home.path(), workspace.path())?;";
      Setup "let config = home.path().join(\"config.toml\");";
      Setup "let contents = std::fs::read_to_string(&config)?;";
      Act "std::fs::write( config, \
          contents.replace(\"features.daemon_auto_start = false\\n\", \
          \"\"), )?;";
      Act "// An incomplete selected package must fail without installing \
          a replacement. \
          std::fs::create_dir_all(home.path().join(\"packages/app-server-daemon/current\"))?;";
      Setup "let mut terminal = PtyCodex::start( workspace.path(), home, &[ \
            \"--not-so-yolo\", \"-c\", \
            \"features.api_key_model_discovery=true\", \"-c\", \
            \"suppress_unstable_features_warning=true\", ], )?;";
      Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Snapshot "while Instant::now() < deadline { \
               terminal.read_output(Duration::from_millis(/*millis*/ 50))?; \
               terminal.answer_startup_queries()?; if let Some(status) = \
               terminal.child.try_wait()? { ensure!(!status.success()); let \
               output = String::from_utf8_lossy(&terminal....";
      Act "bail!(\"auto-start did not fail: {}\", \
          terminal.screen_contents())" ]

(* ---- tests/suite/gov_cloud_guidance_tests.rs ---- *)

(* tests/suite/gov_cloud_guidance_tests.rs:7 *)
let gov_cloud_startup_persists_only_acknowledgment () =
  scenario
    [ Setup "let cwd = codex_utils_cargo_bin::repo_root()?;";
      Setup "let args = [ \"--no-daemon\", \"-c\", \
            \"features.api_key_model_discovery=false\", ];";
      Act "for action in [\"quit\", \"acknowledge\"] { let home = \
          tempfile::tempdir()?; write_test_config(home.path(), &cwd)?; \
          let path = home.path().join(\"config.toml\"); let config = \
          std::fs::read_to_string(&path)?.replace( \"model_provider = \
          \\\"openai\\\"\", \"model_provider ...";
      Act "Ok(())" ]

(* ---- tests/suite/job_control_tests.rs ---- *)

(* tests/suite/job_control_tests.rs:15 *)
let background_continue_leaves_terminal_untouched_until_foregrounded () =
  scenario
    [ Act "background_continue(\"fg\")" ]

(* tests/suite/job_control_tests.rs:22 *)
let background_continue_exits_quietly_when_the_terminal_is_detached () =
  scenario
    [ Act "background_continue(\"detach\")" ]

(* tests/suite/job_control_tests.rs:26 *)
let background_continue () =
  scenario
    [ Act "// Act as the shell to control when the job gets the terminal \
          back. let shell = r#\" import fcntl, os, signal, sys, termios \
          os.setsid() fcntl.ioctl(0, termios.TIOCSCTTY, 0) \
          signal.signal(signal.SIGTTOU, signal.SIG_IGN) job = os.fork() \
          if job == 0: os.setpgid...";
      Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let home = tempfile::tempdir()?;";
      Act "write_test_config_with_bundled_models(home.path(), \
          &repo_root)?;";
      Setup "let codex = codex_utils_cargo_bin::cargo_bin(\"codex-tui\") \
            .or_else(|_| codex_utils_cargo_bin::cargo_bin(\"codex\"))?;";
      Setup "let mut terminal = PtyCodex::start_binary( \
            Path::new(\"python3\"), &repo_root, home, &[ \"-I\", \"-c\", \
            shell, handoff, codex.to_str().context(\"TUI path\")?, \
            \"--no-alt-screen\", \"-c\", \
            r#\"tui.status_line=[\"thread-id\",\"run-state\"]\"#, ], \
            /*editor*/ None, )?;";
      Act "terminal.wait_for_startup()?;";
      Act "terminal.answer_handoff_queries = true;";
      Act "// The /status palette can appear during startup. The \
          separator only appears // once an attached thread has an ID \
          alongside its run state. terminal.wait_for_screen(\" · \
          Ready\")?;";
      Act "terminal.write_input(b\"/status\")?;";
      Act "terminal.wait_for_screen(\"show current session \
          configuration\")?;";
      Setup "let before_suspend = terminal.output.len();";
      Act "// Use the Ctrl-Z encoding of the keyboard protocol negotiated \
          by this PTY. terminal.write_input(b\"\\x1b[122;5u\")?;";
      Act "terminal.wait_for_screen(\"<bg>\")?;";
      Act "// Observe the background interval before allowing the shell \
          to hand off the terminal. \
          terminal.read_output(Duration::from_millis(/*millis*/ 200))?;";
      Setup "let shell_pid = terminal.child.id().try_into()?;";
      Act "// SAFETY: the shell is our own unreaped child. ensure!(unsafe \
          { libc::kill(shell_pid, libc::SIGUSR1) } == 0);";
      Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Setup "let mut notified = false;";
      Act "loop { terminal.read_output(Duration::from_millis(/*millis*/ \
          50))?; if let Some(status) = terminal.child.try_wait()? { \
          ensure!( status.success(), \"job control failed: {}\", \
          terminal.screen_contents() ); break; } let output = \
          String::from_utf8_lossy(&terminal...";
      Act "ensure!( contains_bytes(&terminal.output, \
          format!(\"<bg><{handoff}>\").as_bytes()), \"TUI wrote to the \
          background terminal\" );";
      Act "Ok(())" ]

(* ---- tests/suite/live_palette_idle_escape_tests.rs ---- *)

(* tests/suite/live_palette_idle_escape_tests.rs:8 *)
let live_query_idle_escape_preserves_open_typing () =
  scenario
    [ Act "check_idle_escape_typing(\"Open\")" ]

(* tests/suite/live_palette_idle_escape_tests.rs:13 *)
let live_query_idle_escape_preserves_x_typing () =
  scenario
    [ Act "check_idle_escape_typing(\"x\")" ]

(* tests/suite/live_palette_idle_escape_tests.rs:17 *)
let check_idle_escape_typing () =
  scenario
    [ Setup "let mut terminal = start()?;";
      Act "terminal.write_input(RESET)?;";
      Act "terminal.expect_report_query(QUERY)?;";
      Act "terminal.write_input(&[BLACK, SET, \"λ \
          seed-\".as_bytes()].concat())?;";
      Act "terminal.wait_for_screen(\"λ seed-\")?;";
      Setup "let dark = terminal .draft_color() .context(\"missing initial \
            draft color\")?;";
      Setup "let query_started_at = Instant::now();";
      Act "terminal.write_input(NOTICE)?;";
      Act "terminal.expect_report_query(QUERY)?;";
      Act "terminal.write_input(b\"\\x12\")?;";
      Act "terminal.wait_for_screen(\"reverse-i-search:\")?;";
      Act "terminal.write_input(b\"\\x1b\")?;";
      Setup "let idle = observe_input_idle(&mut terminal)?;";
      Act "eprintln!(\"live query Escape before {text:?}: input drained, \
          idle {idle:?}\");";
      Act "ensure!( query_started_at.elapsed() < \
          Duration::from_millis(/*millis*/ 1500), \"live Escape setup \
          missed the reply budget\" );";
      Act "terminal.write_input(text.as_bytes())?;";
      Setup "let expected = format!(\"λ seed-{text}\");";
      Setup "let deadline = Instant::now() + \
            Duration::from_millis(/*millis*/ 250);";
      Act "while terminal.screen_contains(\"reverse-i-search:\") || \
          !terminal.screen_contains(&expected) { \
          terminal.ensure_running()?; ensure!( Instant::now() < \
          deadline, \"live query idle Escape captured later typing \
          {text:?}: {}\", terminal.screen_contents() ); terminal...";
      Act "// The ordinary key must leave the outstanding color batch \
          available for a split reply. \
          terminal.write_input(b\"\\x1b\")?;";
      Setup "let reply_idle = observe_input_idle(&mut terminal)?;";
      Act "eprintln!( \"live query OSC prefix idle {reply_idle:?}, query \
          age {:?}\", query_started_at.elapsed() );";
      Act "ensure!( query_started_at.elapsed() < \
          Duration::from_millis(/*millis*/ 1800), \"split live reply \
          missed its query budget\" );";
      Act "terminal.write_input(&[&WHITE[1..], SET, \
          b\"\\x1b[200~-paste\\x1b[201~\"].concat())?;";
      Setup "let expected = format!(\"{expected}-paste\");";
      Act "terminal.wait_for_screen(&expected)?;";
      Act "terminal.wait_for_palette(|t| \
          t.draft_color().is_some_and(|color| color != dark))?;";
      Act "ensure!( !terminal.screen_contains(\";rgb:\"), \"live color \
          reply leaked\" );";
      Setup "let editor_seed = \
            terminal._codex_home.path().join(\"editor.seed\");";
      Act "ensure!(!editor_seed.exists(), \"live color BEL opened the \
          editor\");";
      Act "terminal.answer_handoff_queries = true;";
      Act "terminal.write_input(b\"\\x07\")?;";
      Act "terminal.wait_for_screen(\"editor ready\")?;";
      Check "assert_eq!(std::fs::read_to_string(&editor_seed)?, expected);";
      Act "terminal.write_input(b\"k\\n\")?;";
      Act "terminal.expect_report_query(STATUS)?;";
      Act "terminal.write_input(RESET)?;";
      Act "terminal.expect_report_query(QUERY)?;";
      Act "terminal.write_input(&[BLACK, SET].concat())?;";
      Act "terminal.wait_for_screen(\"λ edited\")?;";
      Act "// Interrupt keys remain usable even while a fresh live query \
          is unanswered. let interrupts_started_at = Instant::now();";
      Act "terminal.write_input(NOTICE)?;";
      Act "terminal.expect_report_query(QUERY)?;";
      Act "ensure!( interrupts_started_at.elapsed() < \
          Duration::from_millis(/*millis*/ 500), \"interrupt setup \
          missed the live query budget\" );";
      Act "terminal.write_input(b\"\\x03\")?;";
      Setup "let deadline = Instant::now() + \
            Duration::from_millis(/*millis*/ 250);";
      Act "while terminal.screen_contains(\"λ edited\") { \
          terminal.ensure_running()?; ensure!(Instant::now() < deadline, \
          \"live query delayed Ctrl+C\"); \
          terminal.read_output(Duration::from_millis(/*millis*/ 5))?; }";
      Act "ensure!( interrupts_started_at.elapsed() < \
          Duration::from_millis(/*millis*/ 800), \"Ctrl+D setup missed \
          the live query budget\" );";
      Act "// Ctrl+D renders shutdown feedback before the app waits for \
          the backend and // drains terminal reports. Measure the key \
          response while the query is live. \
          terminal.answer_handoff_queries = false;";
      Setup "let start = terminal.output.len();";
      Setup "let deadline = Instant::now() + Duration::from_secs(/*secs*/ \
            1);";
      Act "terminal.write_input(b\"\\x04\")?;";
      Act "while !contains_bytes(&terminal.output[start..], b\"Shutting \
          down\") { \
          terminal.read_output(Duration::from_millis(/*millis*/ 5))?; \
          ensure!(Instant::now() < deadline, \"live query delayed \
          Ctrl+D\"); }";
      Act "// Backend shutdown has its own timeouts. Wait for the exit \
          DA1 as in the // other handoff tests, including when it \
          arrived in the feedback read. let deadline = Instant::now() + \
          STARTUP_TIMEOUT;";
      Setup "let query = b\"\\x1b[c\";";
      Setup "let before_query = loop { let output = \
            &terminal.output[start..]; if let Some(index) = \
            output.windows(query.len()).position(|bytes| bytes == query) { \
            break &output[..index]; } terminal.ensure_running()?; \
            ensure!(Instant::now() < deadline, \"missing exit quer...";
      Act "ensure!( contains_bytes(before_query, b\"Shutting down\"), \
          \"terminal drain started before Ctrl+D feedback\" );";
      Act "// A clean exit must follow the reply before the two-second \
          drain timeout. let deadline = Instant::now() + \
          Duration::from_secs(/*secs*/ 1);";
      Act "terminal.write_input(b\"\\x1b[?1;2c\")?;";
      Act "loop { if let Some(status) = terminal.child.try_wait()? { \
          ensure!(status.success(), \"Ctrl+D exited unsuccessfully: \
          {status}\"); break; } ensure!(Instant::now() < deadline, \
          \"Ctrl+D exit stalled after DA1\"); \
          terminal.read_output(Duration::from_millis(/*millis*...";
      Act "Ok(())" ]

(* ---- tests/suite/oss_startup_tests.rs ---- *)

(* tests/suite/oss_startup_tests.rs:20 *)
let ollama_pull_waits_for_embedded_storage () =
  scenario
    [ Act "for blocked in [true, false] { let server = \
          MockServer::start().await; Mock::given(method(\"GET\")) \
          .respond_with(ResponseTemplate::new(200).set_body_json(serde_json::json!({ \
          \"version\": \"0.20.0\", \"models\": [], \"data\": [] }))) \
          .mount(&server) .await; Mock::giv...";
      Act "Ok(())" ]

(* ---- tests/suite/provider_defaults.rs ---- *)

(* tests/suite/provider_defaults.rs:14 *)
let resume_lists_all_providers_and_fork_keeps_provider_filter () =
  scenario
    [ Setup "let cwd = codex_utils_cargo_bin::repo_root()?;";
      Act "for action in [\"resume\", \"fork\"] { for (embedded, last, \
          explicit) in [ (false, false, false), (true, false, false), \
          (false, true, false), (true, true, false), (false, true, \
          true), (false, false, true), ] { let home = \
          tempfile::tempdir_in(\"/tmp\")?; write_tes...";
      Act "Ok(())" ]

(* tests/suite/provider_defaults.rs:124 *)
let fresh_startup_uses_the_saved_providers_catalog_on_the_first_turn () =
  scenario
    [ Act "use core_test_support::responses;";
      Act "for source in [\"url\", \"file\", \"filtered-file\"] { let \
          home = tempfile::tempdir()?; let workspace = \
          tempfile::tempdir()?; let cwd = \
          workspace.path().canonicalize()?; let trusted = \
          toml::Value::String(cwd.display().to_string()); let gateway = \
          wiremock::MockSer...";
      Act "Ok(())" ]

(* tests/suite/provider_defaults.rs:199 *)
let selected_gateway_authenticates_before_its_first_chat () =
  scenario
    [ Act "use core_test_support::responses;";
      Setup "let server = responses::start_mock_server().await;";
      Setup "let reply = responses::mount_sse_once_match( &server, \
            wiremock::matchers::body_string_contains(r#\"\\\"thread_source\\\":\\\"user\\\"\"#), \
            responses::sse(vec![ responses::ev_assistant_message(\"msg\", \
            \"gateway handoff verified\"), \
            responses::ev_completed(\"resp\"), ]), ) ...";
      Setup "let workspace = tempfile::tempdir()?;";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let cwd = workspace.path().canonicalize()?;";
      Setup "let profile = home.path().join(\"work.config.toml\");";
      Setup "let auth = home.path().join(\"auth.json\");";
      Setup "let url = server.uri();";
      Setup "let trusted = toml::Value::String(cwd.display().to_string());";
      Act "std::fs::write( &profile, format!( r#\" model_provider = \
          \"openai\" model = \"gpt-5.1\" forced_login_method = \"api\" \
          cli_auth_credentials_store = \"file\" \
          suppress_unstable_features_warning = true [features] \
          bedrock_setup_wizard = false gcp_setup_wizard = false api...";
      Setup "let mut terminal = PtyCodex::start( &cwd, home, \
            &[\"--profile\", \"work\", \"--no-daemon\", \"verify the \
            gateway\"], )?;";
      Act "terminal .wait_for_screen(\"Sign in another way\") \
          .with_context(|| terminal.screen_contents())?;";
      Act "// Startup drains input after its first draw. Retry the menu \
          shortcut until it is accepted. let deadline = \
          std::time::Instant::now() + Duration::from_secs(/*secs*/ 30);";
      Act "while !terminal.screen_contains(\"Use a custom provider or \
          gateway\") { ensure!( std::time::Instant::now() < deadline, \
          \"gateway option missing: {}\", terminal.screen_contents() ); \
          terminal.write_input(b\"2\")?; \
          terminal.read_output(Duration::from_millis(/*millis...";
      Act "// Arrow navigation avoids carrying the menu shortcut across \
          two screens. terminal.write_input(b\"\\x1b[B\\r\")?;";
      Act "terminal.wait_for_screen(\"Office gateway\")?;";
      Act "terminal.write_input(b\"\\x1b[H\\r\")?;";
      Act "terminal.wait_for_screen(\"Paste or type your API key\")?;";
      Setup "let deadline = std::time::Instant::now() + \
            Duration::from_secs(/*secs*/ 30);";
      Act "while !auth.is_file() && terminal.screen_contains(\"Paste or \
          type your API key\") { ensure!( std::time::Instant::now() < \
          deadline, \"API key was not saved: {}\", \
          terminal.screen_contents() ); terminal.write_input(b\"\\r\")?; \
          terminal.read_output(Duration::from_mil...";
      Act "terminal.wait_for_screen(\"gateway handoff verified\")?;";
      Setup "let first_chat = reply .requests() .into_iter() \
            .find(|request| { request .message_input_texts(\"user\") \
            .iter() .any(|text| text == \"verify the gateway\") }) \
            .context(\"the selected gateway received the first chat\")?;";
      Check "assert_eq!( first_chat.header(\"authorization\").as_deref(), \
            Some(\"Bearer focus-palette-test\") );";
      Act "Ok(())" ]

let all_scenarios =
  [ startup_finishes_when_launcher_restores_blocking_input ();
    focus_gained_with_unanswered_palette_queries_preserves_immediate_input ();
    idle_focus_loss_does_not_write_to_the_terminal ();
    interactive_startup_honors_codex_home_symlink_opt_out ();
    default_owned_screen_entry_paints_before_sync_ends_and_exit_clears_inline_draft ();
    quit_drains_mouse_reports_when_startup_da1_is_late ();
    check_exit_reports ();
    fullscreen_transcript_can_opt_out_to_terminal_scrollback ();
    start_cli ();
    start_binary ();
    start_command ();
    wait_for_startup ();
    wait_for_focus_input ();
    read_output ();
    write_input ();
    screen_contents ();
    wait_for_exit ();
    wait_for_exit_query ();
    ensure_running ();
    contains_bytes ();
    prepare_timed_startup ();
    write_test_config_with_bundled_models ();
    write_test_config ();
    directory_trust_prompt ();
    ctrl_c_exits_startup_directory_trust ();
    ctrl_c_interrupts_embedded_storage_reopen_after_trust ();
    no_daemon_skips_startup_and_discovery ();
    resume_shows_loading_until_connection_fails ();
    auto_daemon_start_failure_exits_with_manual_fallback_hint ();
    gov_cloud_startup_persists_only_acknowledgment ();
    background_continue_leaves_terminal_untouched_until_foregrounded ();
    background_continue_exits_quietly_when_the_terminal_is_detached ();
    background_continue ();
    live_query_idle_escape_preserves_open_typing ();
    live_query_idle_escape_preserves_x_typing ();
    check_idle_escape_typing ();
    ollama_pull_waits_for_embedded_storage ();
    resume_lists_all_providers_and_fork_keeps_provider_filter ();
    fresh_startup_uses_the_saved_providers_catalog_on_the_first_turn ();
    selected_gateway_authenticates_before_its_first_chat () ]

(* ---- executable semantic pins ---- *)
(* activity palette blending: alpha mixes toward the first
   color with rounding, light backgrounds are luminance
   > 127, and low-color Daily glyphs stay hollow. *)
let suite_focus_palette_startup_pin =
  let module P = Codex_palette_agent_status_remote_overview_surface in
  P.blend (255, 0, 0) (0, 0, 255) 0.5 = (128, 0, 128)
  && P.blend (10, 20, 30) (200, 210, 220) 1.0 = (10, 20, 30)
  && P.is_light_bg (255, 255, 255)
  && not (P.is_light_bg (0, 0, 0))
  && P.agent_status_preview_lines = 3
  && P.agent_status_preview_items = 6
