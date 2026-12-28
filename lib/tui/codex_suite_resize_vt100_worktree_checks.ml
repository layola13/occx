(* codex suite resize vt100 worktree checks: body transcription.
   Upstream: suite reconnect, resize-reflow, screen-reader, sixel-geometry, startup color/idle, status-indicator/statusline, thread-title, tui-mode-picker, vt100 history/live-commit and worktree-stack tests
   at 52baeae (52 declarations), as ordered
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

(* ---- tests/suite/reconnect.rs ---- *)

(* tests/suite/reconnect.rs:18 *)
let automatic_reconnect_restores_draft_and_routes_new_notifications () =
  scenario
    [ Act "core_test_support::skip_if_sandbox!(Ok(()));";
      Act "// Use a workspace without project-specific permission \
          requirements. let workspace = tempfile::tempdir()?;";
      Setup "let workspace_path = workspace.path().canonicalize()?;";
      Act "// macOS's default temporary directory leaves too little room \
          for the control socket path. let codex_home = \
          tempfile::tempdir_in(\"/tmp\")?;";
      Setup "let sqlite = \
            codex_state::SqliteConfig::new_for_testing(codex_home.path().try_into()?);";
      Setup "let state = sqlite.state_db_path();";
      Act "sqlite.open_read_write_pool(&state).await?.close().await;";
      Setup "let original = std::fs::read(&state)?;";
      Act "write_test_config(codex_home.path(), &workspace_path)?;";
      Setup "let config_path = codex_home.path().join(\"config.toml\");";
      Setup "let config = std::fs::read_to_string(&config_path)?.replace( \
            \"model = \\\"gpt-5.6-terra\\\"\", \"model = \
            \\\"stale-client-model\\\"\", );";
      Act "std::fs::write( config_path, \
          format!(\"{config}\\n[tui]\\nstatus_line = \
          [\\\"thread-id\\\"]\\n\"), )?;";
      Setup "let socket = \
            codex_app_server_client::app_server_control_socket_path(codex_home.path())?;";
      Act "std::fs::create_dir_all(socket.parent().unwrap())?;";
      Setup "let listener = UnixListener::bind(socket.as_path())?;";
      Setup "let (disconnect_tx, mut disconnect_rx) = \
            tokio::sync::oneshot::channel();";
      Setup "let (restore_tx, restore_rx) = \
            tokio::sync::oneshot::channel();";
      Setup "let (complete_tx, mut complete_rx) = \
            tokio::sync::oneshot::channel();";
      Setup "let (submitted_tx, submitted_rx) = \
            tokio::sync::oneshot::channel();";
      Setup "let server_cwd = workspace_path.clone();";
      Setup "let id = \"00000000-0000-0000-0000-000000000001\";";
      Setup "let server = tokio::spawn(async move { let mut methods = \
            Vec::new(); let mut restore_rx = Some(restore_rx); let mut \
            recovered_completed = false; let mut submitted_tx = \
            Some(submitted_tx); let thread = json!({ \"id\": id, \
            \"sessionId\": id, \"preview\": \"\", \"ephem...";
      Setup "let mut terminal = PtyCodex::start( &workspace_path, \
            codex_home, &[ \"--sandbox\", \"read-only\", \
            \"--ask-for-approval\", \"on-request\", \"--no-alt-screen\", \
            ], )?;";
      Act "terminal.wait_for_startup()?;";
      Setup "let mut disconnect_tx = Some(disconnect_tx);";
      Setup "let mut restore_tx = Some(restore_tx);";
      Act "for expected in [ id, // The model label does not establish \
          that the client has attached a thread. \"preserved-draft\", \
          \"Reconnecting\", \"preserved-draft!\", \
          \"fresh-notification-after-reconnect\", ] { let deadline = \
          Instant::now() + Duration::from_secs(/*secs*/ ...";
      Act "// A PTY read can expose the history write before the same \
          terminal update redraws the // composer. Wait for both pieces \
          in the same parsed screen before checking recovery. let \
          deadline = Instant::now() + Duration::from_secs(/*secs*/ 30);";
      Act "while !(terminal.screen_contains(\"preserved-draft!\") && \
          terminal.screen_contains(\"fresh-notification-after-reconnect\")) \
          && Instant::now() < deadline { \
          terminal.read_output(Duration::from_millis(/*millis*/ 20))?; }";
      Act "ensure!( terminal.screen_contains(\"preserved-draft!\") && \
          terminal.screen_contains(\"fresh-notification-after-reconnect\"), \
          \"draft and notification did not remain visible after \
          recovery; screen:\\n{}\", terminal.screen_contents() );";
      Act "complete_tx.send(()).unwrap();";
      Act "terminal.wait_for_screen(\"Recovered turn completed.\")?;";
      Act "terminal.write_input(b\"\\r\")?;";
      Act "// Keep draining redraws so a full PTY cannot block the TUI \
          before it submits. let submitted = \
          tokio::time::timeout(Duration::from_secs(/*secs*/ 10), \
          submitted_rx);";
      Act "tokio::pin!(submitted);";
      Act "loop { tokio::select! { result = &mut submitted => break \
          result??, _ = \
          tokio::time::sleep(Duration::from_millis(/*millis*/ 20)) => { \
          terminal.read_output(Duration::ZERO)?; } } }";
      Check "assert_eq!(std::fs::read(state)?, original);";
      Check "assert!(!sqlite.logs_db_path().exists());";
      Act "drop(terminal);";
      Setup "let methods = \
            tokio::time::timeout(Duration::from_secs(/*secs*/ 5), \
            server).await???;";
      Check "assert_eq!( methods .iter() .filter(|method| *method == \
            \"thread/resume\") .count(), 6 );";
      Check "assert_eq!( methods .iter() .filter(|method| *method == \
            \"turn/start\") .count(), 1 );";
      Act "Ok(())" ]

(* ---- tests/suite/resize_reflow.rs ---- *)

(* tests/suite/resize_reflow.rs:19 *)
let tmux_split_preserves_fresh_session_composer_row_after_resize_reflow () =
  scenario
    [ Act "if cfg!(windows) { return Ok(()); }";
      Act "skip_if_no_network!(Ok(()));";
      Act "if Command::new(\"tmux\").arg(\"-V\").output().is_err() { \
          eprintln!(\"skipping resize smoke because tmux is \
          unavailable\"); return Ok(()); }";
      Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex = codex_binary(&repo_root)?;";
      Setup "let codex_home = tempdir()?;";
      Setup "let server = MockServer::start().await;";
      Setup "let _response_mock = mount_resize_response(&server).await;";
      Act "write_config(codex_home.path(), &repo_root, &server.uri())?;";
      Act "write_auth(codex_home.path())?;";
      Setup "let session_name = format!(\"codex-resize-reflow-smoke-{}\", \
            std::process::id());";
      Setup "let _session = TmuxSession { name: session_name.clone(), };";
      Setup "let prompt = \"Say hi.\";";
      Setup "let start_output = checked_output( Command::new(\"tmux\") \
            .arg(\"new-session\") .arg(\"-d\") .arg(\"-P\") .arg(\"-F\") \
            .arg(\"#{pane_id}\") .arg(\"-x\") .arg(\"120\") .arg(\"-y\") \
            .arg(\"40\") .arg(\"-s\") .arg(&session_name) .arg(\"--\") \
            .arg(\"env\") .arg(format!(\"CODEX_HOME={}\", ...";
      Setup "let codex_pane = \
            stdout_text(&start_output).trim().to_string();";
      Act "anyhow::ensure!(!codex_pane.is_empty(), \"tmux did not report \
          a pane id\");";
      Act "wait_for_capture_contains( &codex_pane, \"resize reflow \
          sentinel\", Duration::from_secs(/*secs*/ 15), )?;";
      Act "wait_for_capture_contains( &codex_pane, \"gpt-5.4 default\", \
          Duration::from_secs(/*secs*/ 15), )?;";
      Setup "let draft = \"Notice where we are here in terms of y \
            location.\";";
      Act "check( Command::new(\"tmux\") .arg(\"send-keys\") .arg(\"-t\") \
          .arg(&codex_pane) .arg(\"-l\") .arg(draft), )?;";
      Setup "let baseline_capture = wait_for_capture_contains(&codex_pane, \
            draft, Duration::from_secs(/*secs*/ 15))?;";
      Setup "let baseline_row = \
            last_composer_row(&baseline_capture).context(\"composer row \
            before split\")?;";
      Setup "let baseline_history_row = \
            first_row_containing(&baseline_capture, \"resize reflow \
            sentinel\") .context(\"history row before split\")?;";
      Setup "let split_output = checked_output( Command::new(\"tmux\") \
            .arg(\"split-window\") .arg(\"-d\") .arg(\"-P\") .arg(\"-F\") \
            .arg(\"#{pane_id}\") .arg(\"-v\") .arg(\"-l\") .arg(\"12\") \
            .arg(\"-t\") .arg(&codex_pane) .arg(\"sleep\") .arg(\"30\"), \
            )?;";
      Setup "let split_pane = \
            stdout_text(&split_output).trim().to_string();";
      Act "sleep(Duration::from_millis(/*millis*/ 250));";
      Setup "let first_capture = capture_pane(&codex_pane)?;";
      Setup "let first_row = \
            last_composer_row(&first_capture).context(\"composer row after \
            split\")?;";
      Act "sleep(Duration::from_millis(/*millis*/ 1_000));";
      Setup "let second_capture = capture_pane(&codex_pane)?;";
      Setup "let second_row = \
            last_composer_row(&second_capture).context(\"composer row \
            after reflow wait\")?;";
      Act "anyhow::ensure!( first_row == second_row, \"composer row \
          drifted after split: before={first_row}, \
          after={second_row}\\n\\ before:\\n{first_capture}\\n\\ \
          after:\\n{second_capture}\" );";
      Act "anyhow::ensure!( second_row <= baseline_row + 1, \"composer \
          row snapped downward after split: baseline={baseline_row}, \
          after={second_row}\\n\\ baseline:\\n{baseline_capture}\\n\\ \
          after:\\n{second_capture}\" );";
      Act "check( Command::new(\"tmux\") .arg(\"kill-pane\") .arg(\"-t\") \
          .arg(&split_pane), )?;";
      Act "sleep(Duration::from_millis(/*millis*/ 500));";
      Setup "let final_capture = capture_pane(&codex_pane)?;";
      Setup "let final_row = \
            last_composer_row(&final_capture).context(\"composer row after \
            closing split\")?;";
      Act "anyhow::ensure!( final_row == baseline_row, \"composer row \
          drifted after closing split: baseline={baseline_row}, \
          after={final_row}\\n\\ capture:\\n{final_capture}\" );";
      Setup "let final_history_row = first_row_containing(&final_capture, \
            \"resize reflow sentinel\") .context(\"history row after \
            closing split\")?;";
      Act "anyhow::ensure!( final_history_row == baseline_history_row, \
          \"history row drifted after closing split: \
          baseline={baseline_history_row}, \\ \
          after={final_history_row}\\n\\ \
          baseline:\\n{baseline_capture}\\n\\ after:\\n{final_capture}\" \
          );";
      Act "Ok(())" ]

(* tests/suite/resize_reflow.rs:166 *)
let tmux_repeated_resizes_do_not_push_composer_down () =
  scenario
    [ Act "if cfg!(windows) { return Ok(()); }";
      Act "skip_if_no_network!(Ok(()));";
      Act "if Command::new(\"tmux\").arg(\"-V\").output().is_err() { \
          eprintln!(\"skipping resize smoke because tmux is \
          unavailable\"); return Ok(()); }";
      Act "run_repeated_resize_smoke().await?;";
      Act "Ok(())" ]

(* tests/suite/resize_reflow.rs:183 *)
let tmux_width_resize_restore_keeps_visible_content_anchored () =
  scenario
    [ Act "if cfg!(windows) { return Ok(()); }";
      Act "skip_if_no_network!(Ok(()));";
      Act "if Command::new(\"tmux\").arg(\"-V\").output().is_err() { \
          eprintln!(\"skipping resize smoke because tmux is \
          unavailable\"); return Ok(()); }";
      Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex = codex_binary(&repo_root)?;";
      Setup "let codex_home = tempdir()?;";
      Setup "let server = MockServer::start().await;";
      Setup "let _response_mock = mount_resize_response(&server).await;";
      Act "write_config(codex_home.path(), &repo_root, &server.uri())?;";
      Act "write_auth(codex_home.path())?;";
      Setup "let session_name = format!(\"codex-resize-width-{}\", \
            std::process::id());";
      Setup "let _session = TmuxSession { name: session_name.clone(), };";
      Setup "let prompt = \"Send me a large paragraph of text for \
            testing.\";";
      Setup "let start_output = checked_output( Command::new(\"tmux\") \
            .arg(\"new-session\") .arg(\"-d\") .arg(\"-P\") .arg(\"-F\") \
            .arg(\"#{pane_id}\") .arg(\"-x\") .arg(\"120\") .arg(\"-y\") \
            .arg(\"40\") .arg(\"-s\") .arg(&session_name) .arg(\"--\") \
            .arg(\"env\") .arg(format!(\"CODEX_HOME={}\", ...";
      Setup "let codex_pane = \
            stdout_text(&start_output).trim().to_string();";
      Act "anyhow::ensure!(!codex_pane.is_empty(), \"tmux did not report \
          a pane id\");";
      Act "wait_for_capture_contains( &codex_pane, \"resize reflow \
          sentinel\", Duration::from_secs(/*secs*/ 15), )?;";
      Act "wait_for_capture_contains( &codex_pane, \"gpt-5.4 default\", \
          Duration::from_secs(/*secs*/ 15), )?;";
      Setup "let draft = \"Notice where we are here in terms of y \
            location.\";";
      Act "check( Command::new(\"tmux\") .arg(\"send-keys\") .arg(\"-t\") \
          .arg(&codex_pane) .arg(\"-l\") .arg(draft), )?;";
      Setup "let baseline_capture = wait_for_capture_contains(&codex_pane, \
            draft, Duration::from_secs(/*secs*/ 15))?;";
      Setup "let baseline_row = \
            last_composer_row(&baseline_capture).context(\"composer row \
            before split\")?;";
      Setup "let baseline_history_row = \
            first_row_containing(&baseline_capture, \"resize reflow \
            sentinel\") .context(\"history row before split\")?;";
      Setup "let split_output = checked_output( Command::new(\"tmux\") \
            .arg(\"split-window\") .arg(\"-d\") .arg(\"-P\") .arg(\"-F\") \
            .arg(\"#{pane_id}\") .arg(\"-h\") .arg(\"-l\") .arg(\"40\") \
            .arg(\"-t\") .arg(&codex_pane) .arg(\"sleep\") .arg(\"30\"), \
            )?;";
      Setup "let split_pane = \
            stdout_text(&split_output).trim().to_string();";
      Act "sleep(Duration::from_millis(/*millis*/ 750));";
      Act "check( Command::new(\"tmux\") .arg(\"kill-pane\") .arg(\"-t\") \
          .arg(&split_pane), )?;";
      Act "sleep(Duration::from_millis(/*millis*/ 1_000));";
      Setup "let restored_capture = capture_pane(&codex_pane)?;";
      Setup "let restored_row = \
            last_composer_row(&restored_capture).context(\"composer row \
            after width restore\")?;";
      Setup "let restored_history_row = \
            first_row_containing(&restored_capture, \"resize reflow \
            sentinel\") .context(\"history row after width restore\")?;";
      Act "anyhow::ensure!( restored_row == baseline_row, \"composer row \
          drifted after width restore: baseline={baseline_row}, \\ \
          restored={restored_row}\\n\\ \
          baseline:\\n{baseline_capture}\\n\\ \
          restored:\\n{restored_capture}\" );";
      Act "anyhow::ensure!( restored_history_row == baseline_history_row, \
          \"history row drifted after width restore: \
          baseline={baseline_history_row}, \\ \
          restored={restored_history_row}\\n\\ \
          baseline:\\n{baseline_capture}\\n\\ \
          restored:\\n{restored_capture}\" );";
      Act "Ok(())" ]

(* tests/suite/resize_reflow.rs:311 *)
let tmux_scrolled_composer_resize_preserves_visible_draft_text () =
  scenario
    [ Act "if cfg!(windows) { return Ok(()); }";
      Act "skip_if_no_network!(Ok(()));";
      Act "if Command::new(\"tmux\").arg(\"-V\").output().is_err() { \
          eprintln!(\"skipping resize smoke because tmux is \
          unavailable\"); return Ok(()); }";
      Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex = codex_binary(&repo_root)?;";
      Setup "let codex_home = tempdir()?;";
      Setup "let server = MockServer::start().await;";
      Act "write_config(codex_home.path(), &repo_root, &server.uri())?;";
      Act "write_auth(codex_home.path())?;";
      Setup "let session_name = \
            format!(\"codex-resize-scrolled-composer-{}\", \
            std::process::id());";
      Setup "let _session = TmuxSession { name: session_name.clone(), };";
      Setup "let start_output = checked_output( Command::new(\"tmux\") \
            .arg(\"new-session\") .arg(\"-d\") .arg(\"-P\") .arg(\"-F\") \
            .arg(\"#{pane_id}\") .arg(\"-x\") .arg(\"44\") .arg(\"-y\") \
            .arg(\"14\") .arg(\"-s\") .arg(&session_name) .arg(\"--\") \
            .arg(\"env\") .arg(format!(\"CODEX_HOME={}\", c...";
      Setup "let codex_pane = \
            stdout_text(&start_output).trim().to_string();";
      Act "anyhow::ensure!(!codex_pane.is_empty(), \"tmux did not report \
          a pane id\");";
      Act "wait_for_capture_contains( &codex_pane, \"gpt-5.6-terra\", \
          Duration::from_secs(/*secs*/ 15), )?;";
      Act "for index in 1..=9 { let line = format!(\"probe-{index:02} \
          clean words\"); check( Command::new(\"tmux\") \
          .arg(\"send-keys\") .arg(\"-t\") .arg(&codex_pane) \
          .arg(\"-l\") .arg(line), )?; check( Command::new(\"tmux\") \
          .arg(\"send-keys\") .arg(\"-t\") .arg(&codex_pane) .arg(\"C...";
      Setup "let final_line = \"q\".repeat(/*n*/ 41);";
      Act "check( Command::new(\"tmux\") .arg(\"send-keys\") .arg(\"-t\") \
          .arg(&codex_pane) .arg(\"-l\") .arg(&final_line), )?;";
      Setup "let baseline = wait_for_capture_contains(&codex_pane, \
            &final_line, Duration::from_secs(/*secs*/ 15))?;";
      Act "for (phase, width, height, minimum_visible_rows) in \
          [(\"narrowed\", \"28\", \"9\", 2), (\"restored\", \"44\", \
          \"14\", 6)] { check( Command::new(\"tmux\") \
          .arg(\"resize-window\") .arg(\"-t\") .arg(&session_name) \
          .arg(\"-x\") .arg(width) .arg(\"-y\") .arg(height), )?; \
          sleep(Durati...";
      Act "Ok(())" ]

(* tests/suite/resize_reflow.rs:443 *)
let run_repeated_resize_smoke () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex = codex_binary(&repo_root)?;";
      Setup "let codex_home = tempdir()?;";
      Setup "let server = MockServer::start().await;";
      Setup "let _response_mock = mount_resize_response(&server).await;";
      Act "write_config(codex_home.path(), &repo_root, &server.uri())?;";
      Act "write_auth(codex_home.path())?;";
      Setup "let session_name = format!(\"codex-resize-repeat-{}\", \
            std::process::id());";
      Setup "let _session = TmuxSession { name: session_name.clone(), };";
      Setup "let prompt = \"Send me a large paragraph of text for \
            testing.\";";
      Setup "let start_output = checked_output( Command::new(\"tmux\") \
            .arg(\"new-session\") .arg(\"-d\") .arg(\"-P\") .arg(\"-F\") \
            .arg(\"#{pane_id}\") .arg(\"-x\") .arg(\"120\") .arg(\"-y\") \
            .arg(\"40\") .arg(\"-s\") .arg(&session_name) .arg(\"--\") \
            .arg(\"env\") .arg(format!(\"CODEX_HOME={}\", ...";
      Setup "let codex_pane = \
            stdout_text(&start_output).trim().to_string();";
      Act "anyhow::ensure!(!codex_pane.is_empty(), \"tmux did not report \
          a pane id\");";
      Act "wait_for_capture_contains( &codex_pane, \"resize reflow \
          sentinel\", Duration::from_secs(/*secs*/ 15), )?;";
      Act "wait_for_capture_contains( &codex_pane, \"gpt-5.4 default\", \
          Duration::from_secs(/*secs*/ 15), )?;";
      Setup "let draft = \"Notice where we are here in terms of y \
            location.\";";
      Act "check( Command::new(\"tmux\") .arg(\"send-keys\") .arg(\"-t\") \
          .arg(&codex_pane) .arg(\"-l\") .arg(draft), )?;";
      Setup "let baseline_capture = wait_for_capture_contains(&codex_pane, \
            draft, Duration::from_secs(/*secs*/ 15))?;";
      Setup "let baseline_row = \
            last_composer_row(&baseline_capture).context(\"composer row \
            before split\")?;";
      Setup "let baseline_history_row = \
            first_row_containing(&baseline_capture, \"resize reflow \
            sentinel\") .context(\"history row before split\")?;";
      Act "for cycle in 1..=3 { let split_output = checked_output( \
          Command::new(\"tmux\") .arg(\"split-window\") .arg(\"-d\") \
          .arg(\"-P\") .arg(\"-F\") .arg(\"#{pane_id}\") .arg(\"-v\") \
          .arg(\"-l\") .arg(\"12\") .arg(\"-t\") .arg(&codex_pane) \
          .arg(\"sleep\") .arg(\"30\"), )?; let split_pane ...";
      Act "Ok(())" ]

(* tests/suite/resize_reflow.rs:563 *)
let tmuxSession_decl =
  "struct TmuxSession { name: String, }"

(* tests/suite/resize_reflow.rs:577 *)
let codex_binary () =
  scenario
    [ Act "if let Ok(path) = codex_utils_cargo_bin::cargo_bin(\"codex\") \
          { return Ok(path); }";
      Setup "let fallback = \
            repo_root.join(\"codex-rs/target/debug/codex\");";
      Act "anyhow::ensure!( fallback.is_file(), \"codex binary is \
          unavailable; run `cargo build -p codex-cli` first\" );";
      Act "Ok(fallback)" ]

(* tests/suite/resize_reflow.rs:590 *)
let write_config () =
  scenario
    [ Setup "let repo_root_display = repo_root.display();";
      Setup "let config = format!( r#\"model = \"gpt-5.4\" model_provider = \
            \"resize_mock\" suppress_unstable_features_warning = true # \
            The resize fixture serves HTTP SSE only, not WebSocket \
            upgrades. [model_providers.resize_mock] name = \"Resize mock\" \
            base_url = \"{server_url...";
      Act "std::fs::write(codex_home.join(\"config.toml\"), config)?;";
      Act "Ok(())" ]

(* tests/suite/resize_reflow.rs:616 *)
let write_auth () =
  scenario
    [ Act "std::fs::write( codex_home.join(\"auth.json\"), \
          r#\"{\"OPENAI_API_KEY\":\"dummy\",\"tokens\":null,\"last_refresh\":null}\"#, \
          )?;";
      Act "Ok(())" ]

(* tests/suite/resize_reflow.rs:625 *)
let mount_resize_response () =
  scenario
    [ Setup "let _title = responses::mount_sse_once_match( server, \
            body_string_contains(r#\"\\\"thread_source\\\":\\\"system\\\"\"#), \
            responses::sse(vec![ responses::ev_assistant_message( \
            \"resize-title\", r#\"{\"title\":\"Test terminal \
            resizing\"}\"#, ), responses::ev_completed(\"resize-...";
      Act "responses::mount_sse_once_match( server, \
          body_string_contains(r#\"\\\"thread_source\\\":\\\"user\\\"\"#), \
          resize_reflow_sse(), ) .await" ]

(* tests/suite/resize_reflow.rs:646 *)
let resize_reflow_sse () =
  scenario
    [ Setup "let text = \"resize reflow sentinel says hi. This paragraph is \
            intentionally long enough to exercise terminal wrapping, \
            scrollback redraw, and pane resize behavior without requiring \
            a live model response. It includes enough ordinary prose to \
            wrap across seve...";
      Act "responses::sse(vec![ \
          responses::ev_response_created(\"resp-resize-smoke\"), \
          responses::ev_assistant_message(\"msg-resize-smoke\", text), \
          responses::ev_completed(\"resp-resize-smoke\"), ])" ]

(* tests/suite/resize_reflow.rs:655 *)
let wait_for_capture_contains () =
  scenario
    [ Setup "let deadline = Instant::now() + timeout;";
      Setup "let mut last_capture = String::new();";
      Act "while Instant::now() < deadline { last_capture = \
          capture_pane(pane)?; if last_capture.contains(needle) { return \
          Ok(last_capture); } sleep(Duration::from_millis(/*millis*/ \
          100)); }";
      Act "anyhow::bail!(\"timed out waiting for {needle:?}; last \
          capture:\\n{last_capture}\");" ]

(* tests/suite/resize_reflow.rs:669 *)
let capture_pane () =
  scenario
    [ Setup "let output = output( Command::new(\"tmux\") \
            .arg(\"capture-pane\") .arg(\"-p\") .arg(\"-t\") .arg(pane), \
            )?;";
      Act "Ok(String::from_utf8_lossy(&output.stdout).to_string())" ]

(* tests/suite/resize_reflow.rs:680 *)
let last_composer_row () =
  scenario
    [ Act "capture .lines() .enumerate() .filter_map(|(index, line)| { if \
          line.trim_start().starts_with('\\u{203a}') { Some(index) } \
          else { None } }) .last()" ]

(* tests/suite/resize_reflow.rs:694 *)
let first_row_containing () =
  scenario
    [ Act "capture .lines() .enumerate() .find_map(|(index, line)| \
          line.contains(needle).then_some(index))" ]

(* tests/suite/resize_reflow.rs:706 *)
let checked_output () =
  scenario
    [ Setup "let output = output(command)?;";
      Act "anyhow::ensure!( output.status.success(), \"command failed \
          with status {:?}\\nstdout:\\n{}\\nstderr:\\n{}\", \
          output.status.code(), String::from_utf8_lossy(&output.stdout), \
          String::from_utf8_lossy(&output.stderr) );";
      Act "Ok(output)" ]

(* tests/suite/resize_reflow.rs:724 *)
let stdout_text () =
  scenario
    [ Act "String::from_utf8_lossy(&output.stdout).to_string()" ]

(* ---- tests/suite/screen_reader.rs ---- *)

(* tests/suite/screen_reader.rs:11 *)
let startup_records_screen_reader_detection () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let home = tempfile::tempdir()?;";
      Act "write_test_config(home.path(), &repo_root)?;";
      Setup "let path = home.path().join(\"config.toml\");";
      Setup "let contents = std::fs::read_to_string(&path)?;";
      Act "std::fs::write(&path, \
          format!(\"{contents}\\n[tui]\\nanimations = true\\n\"))?;";
      Setup "let mut terminal = PtyCodex::start(&repo_root, home, &[])?;";
      Act "terminal.wait_for_startup()?;";
      Setup "let deadline = Instant::now() + Duration::from_secs(/*secs*/ \
            30);";
      Check "loop { let config: toml::Value = \
            toml::from_str(&std::fs::read_to_string(&path)?)?; if \
            config[\"tui\"].get(\"screen_reader_detection_done\").is_some() \
            { assert_eq!( config[\"tui\"], toml::Value::Table(toml::toml! \
            { animations = true screen_reader_detection_done =..." ]

(* ---- tests/suite/sixel_geometry_tests.rs ---- *)

(* tests/suite/sixel_geometry_tests.rs:71 *)
let wait_for_bytes () =
  scenario
    [ Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while !contains_bytes(&terminal.output[start..], bytes) { \
          ensure!( Instant::now() < deadline, \"missing {bytes:?}; \
          screen:\\n{}\", terminal.screen_contents() ); \
          terminal.read_output(Duration::from_millis(/*millis*/ 20))?; \
          terminal.answer_startup_queries()?; te...";
      Act "Ok(())" ]

(* tests/suite/sixel_geometry_tests.rs:86 *)
let open_preview_without_dimensions () =
  scenario
    [ Act "use core_test_support::responses;";
      Setup "let server = responses::start_mock_server().await;";
      Setup "let (mut terminal, fixture) = start(Some(&server.uri()), \
            /*editor*/ None)?;";
      Setup "let path = fixture.path().join(\"sixel-check.png\");";
      Setup "let _response = responses::mount_sse_once( &server, \
            responses::sse(vec![ responses::ev_assistant_message( \
            \"image\", &format!(\"Open [sixel-check.png]({})\", \
            path.display()), ), responses::ev_completed(\"done\"), ]), ) \
            .await;";
      Act "terminal.wait_for_screen(\"Ask Codex to do anything\")?;";
      Act "terminal.wait_for_screen(\"GPT-5.6 Terra\")?;";
      Act "terminal.write_input(b\"Show the local PNG link\\r\")?;";
      Act "terminal.wait_for_screen(\"sixel-check.png\")?;";
      Setup "let screen = terminal.screen_contents();";
      Setup "let (row, line) = screen .lines() .enumerate() .find(|(_, \
            line)| line.contains(\"sixel-check.png\")) .context(\"missing \
            PNG link\")?;";
      Setup "let column = line .find(\"sixel-check.png\") \
            .context(\"missing link column\")? + 1;";
      Setup "let row = row + 1;";
      Act "terminal.write_input(format!(\"\\x1b[<0;{column};{row}M\\x1b[<0;{column};{row}m\").as_bytes())?;";
      Act "// The click must open the image tab even before the PTY \
          reports pixel dimensions. terminal.wait_for_screen(\"PNG · 32 \
          × 24\")?;";
      Act "terminal.wait_for_screen(\"Image preview unavailable\")?;";
      Check "assert!(!contains_bytes(&terminal.output, b\"\\x1bP9;1;0q\"));";
      Setup "let composer_row = terminal .screen_contents() .lines() \
            .enumerate() .filter(|(_, line)| \
            line.trim_start().starts_with('›')) .map(|(row, _)| row) \
            .last() .context(\"missing composer\")? + 1;";
      Act "terminal \
          .write_input(format!(\"\\x1b[<0;3;{composer_row}M\\x1b[<0;3;{composer_row}m\").as_bytes())?;";
      Act "terminal.write_input(b\"palette-\")?;";
      Act "terminal.wait_for_screen(\"palette-\")?;";
      Act "Ok((terminal, fixture))" ]

(* tests/suite/sixel_geometry_tests.rs:138 *)
let paste_into_preview () =
  scenario
    [ Act "terminal.write_input(b\"\\x1b[200~draft\\x1b[201~\")?;";
      Act "terminal.wait_for_screen(\"palette-draft\")?;";
      Snapshot "insta::assert_snapshot!( \"late_sixel_geometry\", terminal \
               .screen_contents() .lines() .filter(|line| \
               line.contains(\"palette-draft\") || line.contains(\"PNG ·\")) \
               .map(str::trim_end) .collect::<Vec<_>>() .join(\"\\n\") );";
      Act "Ok(())" ]

(* tests/suite/sixel_geometry_tests.rs:174 *)
let os_cell_size_repaints_sixel_and_preserves_the_draft () =
  scenario
    [ Setup "let (mut terminal, _fixture) = \
            open_preview_without_dimensions().await?;";
      Setup "let before_size = terminal.output.len();";
      Act "resize(&terminal, (120, 31), (10, 20))?;";
      Act "wait_for_bytes(&mut terminal, before_size, \
          b\"\\x1bP9;1;0q\")?;";
      Act "paste_into_preview(&mut terminal)?;";
      Act "// Zoom changes pixels independently of the number of rows and \
          columns. resize(&terminal, (120, 31), (0, 0))?;";
      Act "terminal.wait_for_screen(\"Image preview unavailable\")?;";
      Setup "let before_pixels = terminal.output.len();";
      Act "resize(&terminal, (120, 31), (12, 24))?;";
      Act "wait_for_bytes(&mut terminal, before_pixels, \
          b\"\\x1bP9;1;0q\")?;";
      Act "terminal.write_input(b\"-kept\")?;";
      Act "terminal.wait_for_screen(\"palette-draft-kept\")?;";
      Act "Ok(())" ]

(* ---- tests/suite/startup_color_replay_tests.rs ---- *)

(* tests/suite/startup_color_replay_tests.rs:20 *)
let startup_color_reply_completed_during_probe_preserves_input () =
  scenario
    [ Act "check_split_color_reply(Continuation::DuringProbe)" ]

(* tests/suite/startup_color_replay_tests.rs:25 *)
let startup_color_reply_completed_after_replay_preserves_input () =
  scenario
    [ Act "check_split_color_reply(Continuation::AfterReplay)" ]

(* tests/suite/startup_color_replay_tests.rs:30 *)
let startup_color_reply_started_after_probe_preserves_input () =
  scenario
    [ Act "check_split_color_reply(Continuation::EntirelyLate)" ]

(* tests/suite/startup_color_replay_tests.rs:35 *)
let startup_color_reply_consumed_inside_paste_does_not_delay_escape () =
  scenario
    [ Setup "let mut attempt = 0;";
      Setup "let (mut terminal, query_observed_at) = loop { attempt += 1; \
            let (mut terminal, query_observed_at) = \
            prepare_consumed_color_paste().await?; \
            terminal.ensure_running()?; // A stale preparation must not \
            hide a reply that has already leaked into the draft. ensu...";
      Act "ensure!( query_observed_at.elapsed() < \
          Duration::from_millis(/*millis*/ 1500), \"search setup missed \
          the startup color grace window\" );";
      Act "terminal.write_input(b\"\\x1b\")?;";
      Setup "let escape_deadline = Instant::now() + \
            Duration::from_millis(/*millis*/ 250);";
      Act "while terminal.screen_contains(\"reverse-i-search:\") { \
          terminal.ensure_running()?; \
          terminal.read_output(Duration::from_millis(/*millis*/ 5))?; \
          ensure!( Instant::now() < escape_deadline, \"consumed color \
          replies delayed Escape: {}\", terminal.screen_contents(),...";
      Act "ensure!( terminal.screen_contains(\"paste-kept\"), \"paste \
          draft was lost\" );";
      Act "ensure!(!terminal.screen_contains(\";rgb:\"), \"color reply \
          leaked\");";
      Act "Ok(())" ]

(* tests/suite/startup_color_replay_tests.rs:78 *)
let prepare_consumed_color_paste () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex = codex_utils_cargo_bin::cargo_bin(\"codex-tui\") \
            .or_else(|_| codex_utils_cargo_bin::cargo_bin(\"codex\"))?;";
      Setup "let home = tempfile::tempdir()?;";
      Act "prepare_timed_startup(home.path(), &repo_root).await?;";
      Setup "let mut terminal = PtyCodex::start_binary( &codex, &repo_root, \
            home, &[\"--no-daemon\", \"-c\", \
            \"check_for_update_on_startup=false\"], /*editor*/ None, )?;";
      Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while !contains_bytes(&terminal.output, b\"\\x1b]11;?\") { \
          terminal.ensure_running()?; ensure!(Instant::now() < deadline, \
          \"missing startup color query\"); \
          terminal.read_output(Duration::from_millis(/*millis*/ 5))?; }";
      Setup "let query_observed_at = Instant::now();";
      Setup "let mut input = \
            b\"\\x1b[200~paste-\\x1b]10;rgb:ffff/ffff/ffff\\x07kept\\ \
            \\x1b]11;rgb:0000/0000/0000\\x1b\\\\\\x1b[201~\\ \
            \\x1b[1;1R\\x1b[?1;2c\" .to_vec();";
      Act "for (query, reply) in [ (b\"\\x1b[?u\".as_slice(), \
          b\"\\x1b[?7u\".as_slice()), (b\"\\x1b[8$p\", \
          b\"\\x1b[8;2$y\"), (b\"\\x1b[?1007$p\", b\"\\x1b[?1007;2$y\"), \
          ] { if contains_bytes(&terminal.output, query) { \
          input.extend_from_slice(reply); } }";
      Act "terminal.write_input(&input)?;";
      Act "terminal.palette_answered = true;";
      Act "terminal.cursor_answered = true;";
      Act "terminal.keyboard_answered = true;";
      Act "terminal.wait_for_screen(\"paste-kept\")?;";
      Act "terminal.wait_for_screen(\"GPT-5.6 Terra\")?;";
      Act "// Retire the live-palette mode probe without supplying \
          another RGB reply or // handoff marker: neither outstanding \
          startup color slot may be masked here. while \
          !contains_bytes(&terminal.output, b\"\\x1b[?2031$p\") { \
          terminal.ensure_running()?; ensure!(Instant...";
      Act "terminal.write_input(b\"\\x1b[?2031;0$y\")?;";
      Act "terminal.write_input(b\"\\x12\")?;";
      Act "terminal.wait_for_screen(\"reverse-i-search:\")?;";
      Act "Ok((terminal, query_observed_at))" ]

(* tests/suite/startup_color_replay_tests.rs:130 *)
let check_split_color_reply () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex = codex_utils_cargo_bin::cargo_bin(\"codex-tui\") \
            .or_else(|_| codex_utils_cargo_bin::cargo_bin(\"codex\"))?;";
      Setup "let slots: &[u8] = if matches!(continuation, \
            Continuation::EntirelyLate) { &[10, 11] } else { &[11] };";
      Setup "let prefixes: &[&[u8]] = if matches!(continuation, \
            Continuation::EntirelyLate) { &[b\"\\x1b\", b\"\\x1b]\"] } \
            else { &[b\"\\x1b]\"] };";
      Act "for (&slot, &prefix, terminator) in \
          slots.iter().flat_map(|slot| { prefixes.iter().flat_map(move \
          |prefix| { [b\"\\x07\".as_slice(), b\"\\x1b\\\\\"] \
          .into_iter() .map(move |end| (slot, prefix, end)) }) }) { let \
          home = tempfile::tempdir()?; write_test_config_with_bun...";
      Act "Ok(())" ]

(* ---- tests/suite/startup_idle_escape_tests.rs ---- *)

(* tests/suite/startup_idle_escape_tests.rs:16 *)
let startup_color_reply_idle_escape_preserves_open_typing () =
  scenario
    [ Act "check_idle_escape_typing(\"Open\").await" ]

(* tests/suite/startup_idle_escape_tests.rs:21 *)
let startup_color_reply_idle_escape_preserves_x_typing () =
  scenario
    [ Act "check_idle_escape_typing(\"x\").await" ]

(* tests/suite/startup_idle_escape_tests.rs:25 *)
let prepare_idle_escape () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let codex = codex_utils_cargo_bin::cargo_bin(\"codex-tui\") \
            .or_else(|_| codex_utils_cargo_bin::cargo_bin(\"codex\"))?;";
      Setup "let home = tempfile::tempdir()?;";
      Act "prepare_timed_startup(home.path(), &repo_root).await?;";
      Setup "let editor = home.path().join(\"editor.sh\");";
      Act "codex_utils_cargo_bin::write_executable( &editor, \
          \"#!/bin/sh\\ncp \\\"$1\\\" \\\"$0.draft\\\" && : > \
          \\\"$0.invoked\\\"\\n\", )?;";
      Setup "let mut terminal = PtyCodex::start_binary( &codex, &repo_root, \
            home, &[\"--no-daemon\", \"-c\", \
            \"check_for_update_on_startup=false\"], Some(&editor), )?;";
      Setup "let deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while !contains_bytes(&terminal.output, b\"\\x1b]11;?\") { \
          terminal.ensure_running()?; ensure!(Instant::now() < deadline, \
          \"missing startup color query\"); \
          terminal.read_output(Duration::from_millis(/*millis*/ 5))?; }";
      Setup "let query_observed_at = Instant::now();";
      Act "// Complete only OSC 10. The fixture must not automatically \
          answer OSC 11. let mut replies = b\"\\x1b[1;1R\".to_vec();";
      Act "for (query, reply) in [ (b\"\\x1b[?u\".as_slice(), \
          b\"\\x1b[?7u\".as_slice()), (b\"\\x1b[8$p\", \
          b\"\\x1b[8;2$y\"), (b\"\\x1b[?1007$p\", b\"\\x1b[?1007;2$y\"), \
          ] { if contains_bytes(&terminal.output, query) { \
          replies.extend_from_slice(reply); } }";
      Act "// The DA fallback must follow the keyboard report, as it does \
          in query order. // Otherwise an intervening read can \
          permanently mark enhancement unsupported. \
          replies.extend_from_slice(b\"\\x1b[?1;2c\\x1b]10;rgb:ffff/ffff/ffff\\x1b\\\\seed-\");";
      Act "terminal.write_input(&replies)?;";
      Act "terminal.palette_answered = true;";
      Act "terminal.cursor_answered = true;";
      Act "terminal.keyboard_answered = true;";
      Act "terminal.wait_for_screen(\"seed-\")?;";
      Act "terminal.wait_for_screen(\"GPT-5.6 Terra\")?;";
      Act "// Retire the live mode probe so it cannot mask startup-only \
          reply ownership. while !contains_bytes(&terminal.output, \
          b\"\\x1b[?2031$p\") { terminal.ensure_running()?; \
          ensure!(Instant::now() < deadline, \"missing live-palette mode \
          query\"); terminal.read_output(...";
      Act "terminal.write_input(b\"\\x1b[?2031;0$y\")?;";
      Act "terminal.write_input(b\"\\x12\")?;";
      Act "terminal.wait_for_screen(\"reverse-i-search:\")?;";
      Act "Ok((terminal, editor, query_observed_at))" ]

(* tests/suite/startup_idle_escape_tests.rs:82 *)
let check_idle_escape_typing () =
  scenario
    [ Setup "let mut attempt = 0;";
      Setup "let (mut terminal, editor, query_observed_at) = loop { attempt \
            += 1; let (terminal, editor, query_observed_at) = \
            prepare_idle_escape().await?; let query_age = \
            query_observed_at.elapsed(); // Leave the full 250 ms \
            idle-helper allowance inside the 1500 ms gua...";
      Act "terminal.write_input(b\"\\x1b\")?;";
      Setup "let idle = observe_input_idle(&mut terminal)?;";
      Act "ensure!( query_observed_at.elapsed() < \
          Duration::from_millis(/*millis*/ 1500), \"idle Escape setup \
          missed the startup reply budget\" );";
      Act "eprintln!( \"idle Escape before {text:?}: input queue drained, \
          idle for {idle:?}, query age {:?}\", \
          query_observed_at.elapsed() );";
      Act "terminal.write_input(text.as_bytes())?;";
      Setup "let expected = format!(\"seed-{text}\");";
      Act "// Deferred draw work may outlast a keyboard poll. Keep the \
          typing assertion // and subsequent genuine reply inside the \
          original startup query budget. let typing_deadline = \
          query_observed_at + Duration::from_millis(/*millis*/ 1700);";
      Act "loop { terminal.read_output(Duration::from_millis(/*millis*/ \
          5))?; terminal.ensure_running()?; if \
          !terminal.screen_contains(\"reverse-i-search:\") && \
          terminal.screen_contains(&expected) { break; } ensure!( \
          Instant::now() < typing_deadline, \"idle Escape captur...";
      Act "// The key boundary must not retire the genuine outstanding \
          color reply. ensure!( query_observed_at.elapsed() < \
          Duration::from_millis(/*millis*/ 1700), \"post-typing color \
          reply missed the startup reply budget\" );";
      Act "terminal.write_input(b\"\\x1b\")?;";
      Setup "let reply_idle = observe_input_idle(&mut terminal)?;";
      Act "eprintln!(\"post-typing OSC 11 prefix idle for \
          {reply_idle:?}\");";
      Act "terminal.write_input(b\"]11;rgb:0000/0000/0000\\x07\\x1b[200~-paste\\x1b[201~\")?;";
      Setup "let expected = format!(\"{expected}-paste\");";
      Act "terminal.wait_for_screen(&expected)?;";
      Act "ensure!(!terminal.screen_contains(\";rgb:\"), \"color reply \
          leaked\");";
      Act "ensure!( !editor.with_extension(\"sh.invoked\").exists(), \
          \"the color reply's BEL opened the external editor\" );";
      Act "terminal.answer_handoff_queries = true;";
      Act "terminal.write_input(b\"\\x07\")?;";
      Setup "let editor_deadline = Instant::now() + STARTUP_TIMEOUT;";
      Act "while !editor.with_extension(\"sh.invoked\").exists() { \
          terminal.read_output(Duration::from_millis(/*millis*/ 5))?; \
          ensure!( Instant::now() < editor_deadline, \"editor control \
          did not run\" ); }";
      Check "pretty_assertions::assert_eq!( \
            std::fs::read_to_string(editor.with_extension(\"sh.draft\"))?, \
            expected );";
      Act "Ok(())" ]

(* tests/suite/startup_idle_escape_tests.rs:162 *)
let observe_input_idle () =
  scenario
    [ Act "// Observe that the child consumed Escape, then allow an \
          input-free idle poll. // A continuation already queued before \
          that poll is a different case. let idle_deadline = \
          Instant::now() + Duration::from_millis(/*millis*/ 250);";
      Act "loop { let mut unread = 0; // SAFETY: the owned slave PTY and \
          initialized integer are valid for this ioctl. ensure!( unsafe \
          { libc::ioctl(terminal.slave.as_raw_fd(), libc::FIONREAD, &mut \
          unread) } == 0, \"could not observe the terminal input queue\" \
          ); if unr...";
      Setup "let idle_since = Instant::now();";
      Act "while idle_since.elapsed() < Duration::from_millis(/*millis*/ \
          80) { // Repaints do not end the input-free interval seen by \
          the reader. \
          terminal.read_output(Duration::from_millis(/*millis*/ 5))?; \
          terminal.ensure_running()?; ensure!( Instant::now() < \
          idle_dea...";
      Act "Ok(idle_since.elapsed())" ]

(* ---- tests/suite/status_indicator.rs ---- *)

(* tests/suite/status_indicator.rs:10 *)
let ansi_escape_line_strips_escape_sequences () =
  scenario
    [ Setup "let text_in_ansi_red = \"\\x1b[31mRED\\x1b[0m\";";
      Act "// The returned line must contain three printable glyphs and \
          **no** raw // escape bytes. let line = \
          ansi_escape_line(text_in_ansi_red);";
      Setup "let combined: String = line .spans .iter() .map(|span| \
            span.content.to_string()) .collect();";
      Check "assert_eq!(combined, \"RED\");" ]

(* ---- tests/suite/statusline_provider.rs ---- *)

(* tests/suite/statusline_provider.rs:18 *)
let test_home () =
  scenario
    [ Setup "let home = tempfile::tempdir_in(\"/tmp\")?;";
      Act "write_test_config(home.path(), cwd)?;";
      Act "Ok(home)" ]

(* tests/suite/statusline_provider.rs:24 *)
let register_provider () =
  scenario
    [ Setup "let registration = json!({\"mcp_servers\":{\"fixture\":{ \
            \"command\":core_test_support::stdio_server_bin()?, \
            \"env\":{\"MCP_TEST_STATUSLINE_RECORD\":receipt, \
            \"MCP_TEST_INITIALIZE_BARRIER_FILE\":barrier} }}});";
      Act "writeln!( fs::OpenOptions::new() .create(true) .append(true) \
          .open(config)?, \"\\n{}\", toml::to_string(&registration)? )?;";
      Act "Ok(())" ]

(* tests/suite/statusline_provider.rs:48 *)
let statusline_reads_the_selected_stdio_resource_on_the_displayed_thread () =
  scenario
    [ Act "for mode in [Setup::Embedded, Setup::Remote, \
          Setup::ProjectShadow] { let work = \
          tempfile::tempdir_in(\"/tmp\")?; let cwd = \
          work.path().canonicalize()?; \
          fs::create_dir(cwd.join(\".git\"))?; let client = \
          test_home(&cwd)?; let local_config = \
          client.path().join(\"co...";
      Act "Ok(())" ]

(* ---- tests/suite/thread_title.rs ---- *)

(* tests/suite/thread_title.rs:12 *)
let automatic_title_after_continue_anyway () =
  scenario
    [ Act "core_test_support::skip_if_no_network!(Ok(()));";
      Setup "let workspace = tempfile::tempdir()?;";
      Setup "let cwd = workspace.path().canonicalize()?;";
      Setup "let home = tempfile::tempdir()?;";
      Act "write_test_config(home.path(), &cwd)?;";
      Setup "let skill = home.path().join(\"skills/ping\");";
      Act "std::fs::create_dir_all(skill.join(\"agents\"))?;";
      Act "std::fs::write( skill.join(\"SKILL.md\"), \"---\\nname: \
          ping\\ndescription: Ping a service.\\n---\\nCheck the \
          service.\\n\", )?;";
      Act "std::fs::write( skill.join(\"agents/openai.yaml\"), \
          \"dependencies: tools: - type: mcp value: ping transport: \
          streamable_http url: http://127.0.0.1:1/mcp \", )?;";
      Setup "let server = responses::start_mock_server().await;";
      Act "responses::mount_response_handler(&server, |request| { let \
          (id, message) = if \
          request.body_json()[\"text\"][\"format\"][\"type\"] == \
          \"json_schema\" { (\"title\", r#\"{\"title\":\"Check service \
          health\"}\"#) } else { (\"foreground\", \"Foreground turn \
          completed\") }; responses...";
      Setup "let mut config = std::fs::OpenOptions::new() .append(true) \
            .open(home.path().join(\"config.toml\"))?;";
      Act "writeln!( config, \"[model_providers.test] name = 'Mock' \
          base_url = '{}/v1' wire_api = 'responses' [tui] status_line = \
          ['thread-title']\", server.uri(), )?;";
      Setup "let mut terminal = PtyCodex::start( &cwd, home, &[ \
            \"--no-daemon\", \"-c\", \"model_provider='test'\", \"-c\", \
            \"approval_policy='on-request'\", \"$ping the service\", ], \
            )?;";
      Act "terminal.wait_for_screen(\"Continue anyway\")?;";
      Act "// Startup can drain pending input after it first draws the \
          installation prompt. let deadline = Instant::now() + \
          Duration::from_secs(/*secs*/ 30);";
      Act "while terminal.screen_contains(\"1 unanswered\") { \
          anyhow::ensure!(Instant::now() < deadline, \"installation \
          prompt stayed open\"); terminal.write_input(b\"2\")?; \
          terminal.read_output(Duration::from_millis(/*millis*/ 50))?; }";
      Act "terminal.wait_for_screen(\"answer: Continue anyway\")?;";
      Act "terminal.wait_for_screen(\"Foreground turn completed\")?;";
      Act "terminal.wait_for_screen(\"Check service health\")?;";
      Check "assert!( !terminal.screen_contains(\"temporary structured \
            threads cannot request\"), \"{}\", terminal.screen_contents() \
            );";
      Act "Ok(())" ]

(* ---- tests/suite/tui_mode_picker_tests.rs ---- *)

(* tests/suite/tui_mode_picker_tests.rs:7 *)
let tui_mode_picker_applies_only_after_restart () =
  scenario
    [ Setup "let root = codex_utils_cargo_bin::repo_root()?;";
      Setup "let mut home = tempfile::tempdir()?;";
      Act "write_test_config(home.path(), &root)?;";
      Setup "let path = home.path().join(\"config.toml\");";
      Setup "let config = std::fs::read_to_string(&path)?;";
      Act "std::fs::write( &path, format!( \"tui.fullscreen_transcript = \
          false\\ntui.alternate_screen = \
          \\\"always\\\"\\ntui.disable_paste_burst = \
          true\\ntui.status_line = [\\\"thread-id\\\"]\\n{config}\" ), \
          )?;";
      Act "for (launch, current) in [false, true, \
          false].into_iter().enumerate() { let mut terminal = \
          PtyCodex::start(&root, home, &[])?; \
          terminal.wait_for_startup()?; // The header precedes session \
          setup; wait for the thread ID before sending commands. let \
          deadline =...";
      Act "Ok(())" ]

(* ---- tests/suite/vt100_history.rs ---- *)

(* tests/suite/vt100_history.rs:22 *)
let testScenario_decl =
  "struct TestScenario { term: codex_tui::Terminal<VT100Backend>, \
      }"

(* tests/suite/vt100_history.rs:35 *)
let run_insert () =
  scenario
    [ Act "codex_tui::insert_history_lines(&mut self.term, lines) \
          .expect(\"Failed to insert history lines in test\");" ]

(* tests/suite/vt100_history.rs:42 *)
let basic_insertion_no_wrap () =
  scenario
    [ Act "// Screen of 20x6; viewport is the last row (height=1 at y=5) \
          let area = Rect::new( /*x*/ 0, /*y*/ 5, /*width*/ 20, \
          /*height*/ 1, );";
      Setup "let mut scenario = TestScenario::new(/*width*/ 20, /*height*/ \
            6, area);";
      Setup "let lines = vec![\"first\".into(), \"second\".into()];";
      Act "scenario.run_insert(lines);";
      Setup "let rows = \
            scenario.term.backend().vt100().screen().contents();";
      Act "assert_contains!(rows, String::from(\"first\"));";
      Act "assert_contains!(rows, String::from(\"second\"));" ]

(* tests/suite/vt100_history.rs:57 *)
let long_token_wraps () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 5, /*width*/ 20, \
            /*height*/ 1, );";
      Setup "let mut scenario = TestScenario::new(/*width*/ 20, /*height*/ \
            6, area);";
      Setup "let long = \"A\".repeat(45);";
      Act "// > 2 lines at width 20 let lines = \
          vec![long.clone().into()];";
      Act "scenario.run_insert(lines);";
      Setup "let screen = scenario.term.backend().vt100().screen();";
      Act "// Count total A's on the screen let mut count_a = 0usize;";
      Act "for row in 0..6 { for col in 0..20 { if let Some(cell) = \
          screen.cell(row, col) && let Some(ch) = \
          cell.contents().chars().next() && ch == 'A' { count_a += 1; } \
          } }";
      Check "assert_eq!( count_a, long.len(), \"wrapped content did not \
            preserve all characters\" );" ]

(* tests/suite/vt100_history.rs:89 *)
let emoji_and_cjk () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 5, /*width*/ 20, \
            /*height*/ 1, );";
      Setup "let mut scenario = TestScenario::new(/*width*/ 20, /*height*/ \
            6, area);";
      Setup "let text = String::from(\"😀😀😀😀😀 你好世界\");";
      Setup "let lines = vec![text.clone().into()];";
      Act "scenario.run_insert(lines);";
      Setup "let rows = \
            scenario.term.backend().vt100().screen().contents();";
      Act "for ch in text.chars().filter(|c| !c.is_whitespace()) { \
          assert!( rows.contains(ch), \"missing character {ch:?} in \
          reconstructed screen\" ); }" ]

(* tests/suite/vt100_history.rs:108 *)
let mixed_ansi_spans () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 5, /*width*/ 20, \
            /*height*/ 1, );";
      Setup "let mut scenario = TestScenario::new(/*width*/ 20, /*height*/ \
            6, area);";
      Setup "let line = vec![\"red\".red(), \"+plain\".into()].into();";
      Act "scenario.run_insert(vec![line]);";
      Setup "let rows = \
            scenario.term.backend().vt100().screen().contents();";
      Act "assert_contains!(rows, String::from(\"red+plain\"));" ]

(* tests/suite/vt100_history.rs:121 *)
let cursor_restoration () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 5, /*width*/ 20, \
            /*height*/ 1, );";
      Setup "let mut scenario = TestScenario::new(/*width*/ 20, /*height*/ \
            6, area);";
      Setup "let lines = vec![\"x\".into()];";
      Act "scenario.run_insert(lines);";
      Check "assert_eq!(scenario.term.last_known_cursor_pos, (0, \
            0).into());" ]

(* tests/suite/vt100_history.rs:133 *)
let word_wrap_no_mid_word_split () =
  scenario
    [ Act "// Screen of 40x10; viewport is the last row let area = \
          Rect::new( /*x*/ 0, /*y*/ 9, /*width*/ 40, /*height*/ 1, );";
      Setup "let mut scenario = TestScenario::new(/*width*/ 40, /*height*/ \
            10, area);";
      Setup "let sample = \"Years passed, and Willowmere thrived in peace \
            and friendship. Mira’s herb garden flourished with both \
            ordinary and enchanted plants, and travelers spoke of the \
            kindness of the woman who tended them.\";";
      Act "scenario.run_insert(vec![sample.into()]);";
      Setup "let joined = \
            scenario.term.backend().vt100().screen().contents();";
      Check "assert!( !joined.contains(\"bo\\nth\"), \"word 'both' should \
            not be split across lines:\\n{joined}\" );" ]

(* tests/suite/vt100_history.rs:150 *)
let em_dash_and_space_word_wrap () =
  scenario
    [ Act "// Repro from report: ensure we break before \"inside\", not \
          mid-word. let area = Rect::new( /*x*/ 0, /*y*/ 9, /*width*/ \
          40, /*height*/ 1, );";
      Setup "let mut scenario = TestScenario::new(/*width*/ 40, /*height*/ \
            10, area);";
      Setup "let sample = \"Mara found an old key on the shore. Curious, \
            she opened a tarnished box half-buried in sand—and inside lay \
            a single, glowing seed.\";";
      Act "scenario.run_insert(vec![sample.into()]);";
      Setup "let joined = \
            scenario.term.backend().vt100().screen().contents();";
      Check "assert!( !joined.contains(\"insi\\nde\"), \"word 'inside' \
            should not be split across lines:\\n{joined}\" );" ]

(* ---- tests/suite/vt100_live_commit.rs ---- *)

(* tests/suite/vt100_live_commit.rs:6 *)
let live_001_commit_on_overflow () =
  scenario
    [ Setup "let backend = VT100Backend::new(/*width*/ 20, /*height*/ 6);";
      Setup "let mut term = \
            codex_tui::Terminal::with_options(backend).expect(\"terminal \
            should be constructed\");";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 5, /*width*/ 20, \
            /*height*/ 1, );";
      Act "term.set_viewport_area(area);";
      Act "// Build 5 explicit rows at width 20. let mut rb = \
          codex_tui::RowBuilder::new(/*target_width*/ 20);";
      Act "rb.push_fragment(\"one\\n\");";
      Act "rb.push_fragment(\"two\\n\");";
      Act "rb.push_fragment(\"three\\n\");";
      Act "rb.push_fragment(\"four\\n\");";
      Act "rb.push_fragment(\"five\\n\");";
      Act "// Keep the last 3 in the live ring; commit the first 2. let \
          commit_rows = rb.drain_commit_ready(/*max_keep*/ 3);";
      Setup "let lines: Vec<Line<'static>> = \
            commit_rows.into_iter().map(|r| r.text.into()).collect();";
      Act "codex_tui::insert_history_lines(&mut term, lines) \
          .expect(\"Failed to insert history lines in test\");";
      Setup "let screen = term.backend().vt100().screen();";
      Act "// The words \"one\" and \"two\" should appear above the \
          viewport. let joined = screen.contents();";
      Check "assert!( joined.contains(\"one\"), \"expected committed 'one' \
            to be visible\\n{joined}\" );";
      Check "assert!( joined.contains(\"two\"), \"expected committed 'two' \
            to be visible\\n{joined}\" );";
      Act "// The last three (three,four,five) remain in the live ring, \
          not committed here." ]

(* ---- tests/suite/worktree_stack.rs ---- *)

(* tests/suite/worktree_stack.rs:21 *)
let picker_side_worktree_fork_and_cd_run_on_the_production_stack () =
  scenario
    [ Setup "let start = if \
            codex_utils_cargo_bin::cargo_bin(\"codex\").is_ok() { \
            PtyCodex::start_cli } else { PtyCodex::start };";
      Setup "let repository = tempfile::tempdir_in(\"/tmp\")?;";
      Setup "let root = repository.path().canonicalize()?;";
      Setup "let status = Command::new(\"git\") .args([\"init\", \"-q\", \
            \"-b\", \"main\"]) .arg(&root) .status()?;";
      Act "ensure!(status.success(), \"initialize test repository\");";
      Act "fs::write(root.join(\"README.md\"), \"stack transition \
          test\\n\")?;";
      Act "ensure!( Command::new(\"git\") .args([\"-C\"]) .arg(&root) \
          .args([\"add\", \"README.md\"]) .status()? .success(), \"stage \
          test repository\" );";
      Act "ensure!( Command::new(\"git\") .args([\"-C\"]) .arg(&root) \
          .args([ \"-c\", \"user.name=Codex Test\", \"-c\", \
          \"user.email=test@example.invalid\" ]) .args([\"commit\", \
          \"--no-gpg-sign\", \"-qm\", \"initial\"]) .status()? \
          .success(), \"commit test repository\" );";
      Setup "let codex_home = tempfile::tempdir_in(\"/tmp\")?;";
      Act "write_test_config(codex_home.path(), &root)?;";
      Setup "let server = responses::start_mock_server().await;";
      Setup "let config_path = codex_home.path().join(\"config.toml\");";
      Setup "let config = fs::read_to_string(&config_path)? \
            .replace(\"model_provider = \\\"openai\\\"\", \"model_provider \
            = \\\"test\\\"\");";
      Act "fs::write( &config_path, format!( \
          \"{config}\\n[model_providers.test]\\nname = \
          \\\"Mock\\\"\\nbase_url = \\\"{}/v1\\\"\\nwire_api = \
          \\\"responses\\\"\\nrequires_openai_auth = \
          false\\nsupports_websockets = false\\n\", server.uri() ), )?;";
      Act "// Title generation can include the user prompt and race the \
          actual user turn. let _title = \
          responses::mount_sse_once_match( &server, \
          body_string_contains(r#\"\\\"thread_source\\\":\\\"thread_title\\\"\"#), \
          responses::sse(vec![ \
          responses::ev_assistant_message(\"title\"...";
      Setup "let _reply = responses::mount_sse_once_match( &server, \
            body_string_contains(r#\"\\\"thread_source\\\":\\\"user\\\"\"#), \
            responses::sse(vec![ \
            responses::ev_assistant_message(\"saved\", \
            \"STACK_SAVED_HISTORY\"), \
            responses::ev_completed(\"saved-response\"), ]), ) .await;";
      Setup "let worktrees = \
            WorktreeManager::new(WorktreeSettings::for_cli( \
            codex_home.path(), /*desktop*/ None, )?);";
      Act "// Both launchers give codex-main and Tokio workers explicit \
          16 MiB stacks. let mut terminal = start( &root, codex_home, &[ \
          \"--no-alt-screen\", \"-c\", \"features.worktrees=true\", \
          \"-c\", \"features.shell_snapshot=false\", \"-c\", \
          \"tui.status_line=['thread-id','run-s...";
      Act "terminal.wait_for_startup()?;";
      Act "terminal.wait_for_screen(\"STACK_SAVED_HISTORY\")?;";
      Act "terminal.wait_for_screen(\"Worked for\")?;";
      Act "terminal.wait_for_screen(\"Ask Codex to do anything\")?;";
      Act "// A second rewind gesture is already buffered when the first \
          is confirmed. // A trailing bare Escape must not consume the \
          first character of the fresh edit. \
          terminal.write_input(b\"\\x1b[27u\\x1b[27u\\r\\x1b[27u\\x1b[27u\\r\\x1b\")?;";
      Act "terminal.wait_for_screen(\"Conversation reverted to this \
          point\")?;";
      Act "// Leave the leading space unmarked to exercise Escape, then \
          explicitly // end the paste so the next Enter is an \
          unambiguous submit. terminal.write_input(b\" \
          \\x1b[200~Revised.\\x1b[201~\")?;";
      Act "terminal.wait_for_screen(\"Reply with the marker requested by \
          this test. Revised.\")?;";
      Setup "let _edited_reply = responses::mount_sse_once_match( &server, \
            body_string_contains(\"Reply with the marker requested by this \
            test. Revised.\"), responses::sse(vec![ \
            responses::ev_assistant_message(\"edited\", \
            \"STACK_SAVED_HISTORY_EDITED\"), responses::ev_complet...";
      Act "terminal.write_input(b\"\\r\")?;";
      Act "terminal.wait_for_screen(\"STACK_SAVED_HISTORY_EDITED\")?;";
      Act "terminal.wait_for_screen(\"Worked for\")?;";
      Act "// Starting and closing a side conversation both rebuild the \
          displayed chat widget. // Repeat through the real event loop, \
          whose dev-build frames share the production stack. for attempt \
          in 1..=3 { submit(&mut terminal, \"/side\")?; \
          terminal.wait_for_screen(\"f...";
      Act "submit(&mut terminal, \"/resume\")?;";
      Act "terminal.wait_for_screen(\"Resume a previous session\")?;";
      Act "terminal.ensure_running()?;";
      Act "terminal.write_input(b\"\\x1b\")?;";
      Act "terminal.wait_for_screen(\"Ask Codex to do anything\")?;";
      Act "submit(&mut terminal, \"/worktree\")?;";
      Act "terminal.wait_for_screen(\"Continue current conversation\")?;";
      Act "terminal.write_input(b\"1\")?;";
      Setup "let forked = wait_for_owned_worktrees(&mut terminal, \
            &worktrees, &root, /*count*/ 1)?;";
      Act "// The header changes before the queued history replay has \
          finished attaching. // Wait for the transition acknowledgement \
          before submitting another command. \
          terminal.wait_for_screen(&format!( \"Working directory changed \
          to: {}\", forked[0].root.display() ))?;";
      Act "terminal.ensure_running()?;";
      Act "// The directory acknowledgement can precede the end of \
          startup for the fork. let owner = \
          worktrees.owner(&forked[0].root)?.expect(\"bound fork\");";
      Setup "let ready = format!(\"{owner} · Ready\");";
      Setup "let command = format!(\"/cd {}\", root.display());";
      Setup "let changed = format!(\"Working directory changed to: {}\", \
            root.display());";
      Setup "let deadline = Instant::now() + Duration::from_secs(/*secs*/ \
            30);";
      Act "terminal.wait_for_screen(&ready)?;";
      Act "paste(&mut terminal, &command)?;";
      Setup "let mut rejections_at_submit = None;";
      Act "loop { let screen = terminal.screen_contents(); // A PTY read \
          can end partway through a path. Decide only after // the TUI \
          has finished its synchronized update. let begin = \
          b\"\\x1b[?2026h\"; let end = b\"\\x1b[?2026l\"; let complete = \
          terminal .output .windows(b...";
      Act "terminal.ensure_running()?;";
      Act "submit(&mut terminal, \"/worktree\")?;";
      Act "terminal.wait_for_screen(\"Start new conversation\")?;";
      Act "terminal.write_input(b\"2\")?;";
      Setup "let created = wait_for_owned_worktrees(&mut terminal, \
            &worktrees, &root, /*count*/ 2)?;";
      Act "ensure!( created .iter() .any(|checkout| checkout.root == \
          forked[0].root) );";
      Setup "let second = created .iter() .find(|checkout| checkout.root != \
            forked[0].root) .expect(\"second checkout\");";
      Act "ensure!( worktrees.owner(&forked[0].root)? != \
          worktrees.owner(&second.root)?, \"new worktree reused the \
          forked thread owner\" );";
      Act "terminal.wait_for_screen(&format!( \"Working directory changed \
          to: {}\", second.root.display() ))?;";
      Act "terminal.ensure_running()?;";
      Act "Ok(())" ]

(* tests/suite/worktree_stack.rs:263 *)
let wait_for_owned_worktrees () =
  scenario
    [ Setup "let deadline = Instant::now() + Duration::from_secs(/*secs*/ \
            30);";
      Act "while Instant::now() < deadline { \
          terminal.read_output(Duration::from_millis(/*millis*/ 50))?; \
          let checkouts = manager.list(source).unwrap_or_default(); if \
          checkouts.len() == count && checkouts .iter() .all(|checkout| \
          manager.owner(&checkout.root).ok().flat...";
      Act "anyhow::bail!( \"did not bind {count} managed checkouts; \
          screen:\\n{}\", terminal.screen_contents() )" ]

let all_scenarios =
  [ automatic_reconnect_restores_draft_and_routes_new_notifications ();
    tmux_split_preserves_fresh_session_composer_row_after_resize_reflow ();
    tmux_repeated_resizes_do_not_push_composer_down ();
    tmux_width_resize_restore_keeps_visible_content_anchored ();
    tmux_scrolled_composer_resize_preserves_visible_draft_text ();
    run_repeated_resize_smoke ();
    codex_binary ();
    write_config ();
    write_auth ();
    mount_resize_response ();
    resize_reflow_sse ();
    wait_for_capture_contains ();
    capture_pane ();
    last_composer_row ();
    first_row_containing ();
    checked_output ();
    stdout_text ();
    startup_records_screen_reader_detection ();
    wait_for_bytes ();
    open_preview_without_dimensions ();
    paste_into_preview ();
    os_cell_size_repaints_sixel_and_preserves_the_draft ();
    startup_color_reply_completed_during_probe_preserves_input ();
    startup_color_reply_completed_after_replay_preserves_input ();
    startup_color_reply_started_after_probe_preserves_input ();
    startup_color_reply_consumed_inside_paste_does_not_delay_escape ();
    prepare_consumed_color_paste ();
    check_split_color_reply ();
    startup_color_reply_idle_escape_preserves_open_typing ();
    startup_color_reply_idle_escape_preserves_x_typing ();
    prepare_idle_escape ();
    check_idle_escape_typing ();
    observe_input_idle ();
    ansi_escape_line_strips_escape_sequences ();
    test_home ();
    register_provider ();
    statusline_reads_the_selected_stdio_resource_on_the_displayed_thread ();
    automatic_title_after_continue_anyway ();
    tui_mode_picker_applies_only_after_restart ();
    run_insert ();
    basic_insertion_no_wrap ();
    long_token_wraps ();
    emoji_and_cjk ();
    mixed_ansi_spans ();
    cursor_restoration ();
    word_wrap_no_mid_word_split ();
    em_dash_and_space_word_wrap ();
    live_001_commit_on_overflow ();
    picker_side_worktree_fork_and_cd_run_on_the_production_stack ();
    wait_for_owned_worktrees () ]

(* ---- executable semantic pins ---- *)
(* resize_reflow_cap.rs: per-terminal caps, the VS Code
   env probe wins over the terminal name, unknown terminals
   use the fallback, and max_rows = 0 disables limiting. *)
let suite_resize_vt100_worktree_pin =
  let module R = Codex_resize_history_preview_tile_job_analytics_surface in
  let auto name vscode =
    R.auto_resize_reflow_max_rows ~fallback:1234 name
      ~running_in_vscode_terminal:vscode
  in
  auto "VsCode" false = 1000
  && auto "WindowsTerminal" false = 9001
  && auto "WezTerm" false = 3500
  && auto "Alacritty" false = 10000
  && auto "Ghostty" false = 1234
  && auto "WezTerm" true = 1000
  && R.resize_reflow_max_rows_for ~fallback:1234 `Disabled "WezTerm"
       ~running_in_vscode_terminal:false
     = None
  && R.resize_reflow_max_rows_for ~fallback:1234 (`Limit 42) "WezTerm"
       ~running_in_vscode_terminal:false
     = Some 42
