(* codex session logs sleep daemon checks: body transcription.
   Upstream: session_lock, session_logs files, system_sleep linux/macos, manager dependency, suite daemon/directory-trust/external-editor tests
   at 52baeae (23 declarations), as ordered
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

(* ---- src/session_lock/macos_tests.rs ---- *)

(* src/session_lock/macos_tests.rs:7 *)
let screen_saver_stops_voice_when_its_password_grace_period_expires () =
  scenario
    [ Setup "let password_required_at = 1_793_735_319_i64;";
      Setup "let session = CFDictionary::from_CFType_pairs(&[ ( \
            CFString::new(\"CGSSessionScreenIsLocked\"), \
            CFBoolean::true_value().as_CFType(), ), ( \
            CFString::new(\"CGSSessionScreenLockedTime\"), \
            CFNumber::from(password_required_at).as_CFType(), ), ]);";
      Setup "let observed = [password_required_at - 1, \
            password_required_at] .map(|now| \
            requires_authentication(&session, now));";
      Check "assert_eq!(observed, [false, true]);" ]

(* ---- src/session_logs/files_tests.rs ---- *)

(* src/session_logs/files_tests.rs:8 *)
let cleanup_uses_last_activity_for_both_files_in_each_run () =
  scenario
    [ Setup "let root = tempfile::tempdir()?;";
      Setup "let dir = open_dir(root.path())?;";
      Setup "let mut active = Run::new();";
      Setup "let mut crashed = Run::new();";
      Setup "let now = SystemTime::now();";
      Setup "let block = vec![b'a'; SEGMENT_BYTES];";
      Act "for run in [&mut active, &mut crashed] { run.write(&dir, \
          &block, now)?; run.write(&dir, &block, now)?; }";
      Act "active.write(&dir, b\"third\", now)?;";
      Check "assert_eq!( segments(&dir)?, BTreeMap::from([(active.id, \
            vec![2, 3]), (crashed.id, vec![1, 2])]) );";
      Act "drop(crashed);";
      Act "dir.write(\"unrelated.log\", \"keep\")?;";
      Act "active.heartbeat(&dir, now + HEARTBEAT * 2)?;";
      Act "cleanup(&dir, now + RETENTION + HEARTBEAT)?;";
      Check "assert_eq!(segments(&dir)?, BTreeMap::from([(active.id, \
            vec![2, 3])]));";
      Check "assert_eq!(dir.read_to_string(\"unrelated.log\")?, \"keep\");";
      Act "active.heartbeat(&dir, now + RETENTION * 2)?;";
      Act "cleanup(&dir, now + RETENTION * 2)?;";
      Act "active.write(&dir, b\"awake\", now + RETENTION * 2)?;";
      Check "assert_eq!(segments(&dir)?, BTreeMap::from([(active.id, \
            vec![4])]));";
      Act "Ok(())" ]

(* src/session_logs/files_tests.rs:38 *)
let failed_rotation_keeps_both_files () =
  scenario
    [ Setup "let root = tempfile::tempdir()?;";
      Setup "let dir = open_dir(root.path())?;";
      Setup "let mut run = Run::new();";
      Setup "let block = vec![b'x'; SEGMENT_BYTES];";
      Setup "let now = SystemTime::now();";
      Act "run.write(&dir, &block, now)?;";
      Act "run.write(&dir, &block, now)?;";
      Setup "let next = format!(\"{}.3.log\", run.id);";
      Act "dir.create_dir(&next)?;";
      Check "assert!(run.write(&dir, b\"retry\", now).is_err());";
      Act "// An unusable newest entry must not make the previous pair \
          expire. cleanup(&dir, now + RETENTION * 2)?;";
      Act "dir.remove_dir(&next)?;";
      Check "assert_eq!(segments(&dir)?, BTreeMap::from([(run.id, vec![1, \
            2])]));";
      Act "// Simulate an undeletable old segment, then release it before \
          rotation. let old = format!(\"{}.1.log\", run.id);";
      Act "dir.remove_file(&old)?;";
      Act "dir.create_dir(&old)?;";
      Act "run.write(&dir, b\"third\", now)?;";
      Act "run.write(&dir, b\" still writable\", now)?;";
      Check "assert_eq!(dir.read_to_string(next)?, \"third still \
            writable\");";
      Act "dir.remove_dir(&old)?;";
      Act "dir.write(&old, \"old\")?;";
      Act "run.write(&dir, &block, now)?;";
      Check "assert_eq!(segments(&dir)?, BTreeMap::from([(run.id, vec![3, \
            4])]));";
      Act "Ok(())" ]

(* src/session_logs/files_tests.rs:70 *)
let new_log_root_is_private_and_existing_permissions_are_preserved () =
  scenario
    [ Act "use std::os::unix::fs::PermissionsExt;";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let root = home.path().join(\"logs\");";
      Act "open_dir(&root)?;";
      Check "assert_eq!(root.metadata()?.permissions().mode() & 0o777, \
            0o700);";
      Act "std::fs::set_permissions(&root, \
          std::fs::Permissions::from_mode(0o750))?;";
      Act "open_dir(&root)?;";
      Check "assert_eq!(root.metadata()?.permissions().mode() & 0o777, \
            0o750);";
      Act "Ok(())" ]

(* src/session_logs/files_tests.rs:84 *)
let feedback_shares_space_across_recent_runs_without_following_links () =
  scenario
    [ Setup "let root = tempfile::tempdir()?;";
      Setup "let dir = open_dir(root.path())?;";
      Setup "let mut runs = Vec::new();";
      Act "for _ in 0..5 { let mut run = Run::new(); let line = \
          \"x\".repeat(SEGMENT_BYTES - 4) + \"tail\"; run.write(&dir, \
          line.as_bytes(), SystemTime::now())?; run.write(&dir, \
          line.as_bytes(), SystemTime::now())?; runs.push(run); }";
      Act "dir.write(format!(\"{}.1.log\", Uuid::new_v4()), \
          b\"intact\\n\\xe2\\x82\")?;";
      Act "for _ in 0..5 { dir.write(format!(\"{}.1.log\", \
          Uuid::new_v4()), b\"\")?; }";
      Act "dir.create_dir(format!(\"{}.3.log\", runs[0].id))?;";
      Act "dir.write(\"unrelated.log\", \"private\")?;";
      Act "dir.hard_link(\"unrelated.log\", &dir, format!(\"{}.1.log\", \
          Uuid::new_v4()))?;";
      Act "#[cfg(unix)] dir.symlink(\"unrelated.log\", \
          format!(\"{}.1.log\", Uuid::new_v4()))?;";
      Setup "let stale = dir.create(format!(\"{}.1.log\", \
            Uuid::new_v4()))?.into_std();";
      Act "(&stale).write_all(b\"expired\")?;";
      Act "stale.set_modified(SystemTime::now() - RETENTION - \
          HEARTBEAT)?;";
      Act "drop(stale);";
      Setup "let source = Arc::new(Mutex::new(root.path().to_path_buf()));";
      Check "{ let _lock = source.try_lock().unwrap(); assert_eq!( \
            recent_logs(Arc::clone(&source)).now_or_never(), \
            Some(Vec::new()) ); }";
      Setup "let logs = \
            String::from_utf8(recent_logs(source).await).unwrap();";
      Check "assert!(logs.len() <= FEEDBACK_BYTES);";
      Act "for run in runs { for index in 1..=2 { \
          assert!(logs.contains(&format!(\"{}.{index}.log\", run.id))); \
          } }";
      Check "assert_eq!(logs.matches(\"tail\").count(), 10);";
      Check "assert!(logs.contains(\"intact\\n\\u{fffd}\"));";
      Check "assert!(!logs.contains(\"private\"));";
      Check "assert!(!logs.contains(\"expired\"));";
      Act "Ok(())" ]

(* ---- src/system_sleep/linux_tests.rs ---- *)

(* src/system_sleep/linux_tests.rs:18 *)
let only_voice_subscribes_and_recovers_after_disconnect_and_job_control () =
  scenario
    [ Setup "let control = &Control::default();";
      Setup "let subscriptions = &Cell::new(/*value*/ 0);";
      Setup "let task = monitor(control, |generation| async move { \
            subscriptions.set(subscriptions.get() + 1); if \
            subscriptions.get() == 2 { return \
            Err(zbus::Error::InvalidReply); } acquire(control, generation, \
            || std::future::ready(Ok(inhibitor()))).await; if subscript...";
      Act "tokio::pin!(task);";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert_eq!(subscriptions.get(), 0);";
      Setup "let voice = control.start_voice();";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(control.state().held.is_none());";
      Act "for count in [2, 2, 3] { advance(INITIAL_RETRY).await; \
          assert!(poll!(&mut task).is_pending()); \
          assert_eq!(subscriptions.get(), count); }";
      Check "assert!(control.state().held.is_some());";
      Act "control.prepare_for_job_control_suspend();";
      Check "assert!(control.state().held.is_none());";
      Check "assert!(poll!(&mut task).is_pending());";
      Act "control.resume_after_job_control_suspend();";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(control.state().held.is_some());";
      Act "drop(voice);";
      Check "assert!(control.state().held.is_none());";
      Check "assert!(poll!(&mut task).is_pending());";
      Act "advance(MAX_RETRY).await;";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert_eq!(subscriptions.get(), 4);" ]

(* src/system_sleep/linux_tests.rs:60 *)
let denial_keeps_sleep_notifications_without_polling_until_resume () =
  scenario
    [ Setup "let (tx, mut events) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let sender = SystemSleepSender::new(tx);";
      Setup "let control = &sender.linux;";
      Setup "let _voice = control.start_voice();";
      Setup "let generation = control.state().generation;";
      Setup "let (signals, stream) = mpsc::unbounded();";
      Setup "let requests = Cell::new(/*value*/ 0);";
      Setup "let task = listen(&sender, generation, stream, || async { \
            requests.set(requests.get() + 1); if requests.get() == 1 { let \
            call = zbus::Message::method(\"/\", \"Inhibit\")?.build(&())?; \
            let reply = zbus::Message::method_error(&call, \
            \"org.freedesktop.DBus.Error.Ac...";
      Act "tokio::pin!(task);";
      Check "assert!(poll!(&mut task).is_pending());";
      Act "advance(MAX_RETRY * 2).await;";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert_eq!(requests.get(), 1);";
      Check "assert!(control.state().held.is_none());";
      Act "signals.unbounded_send(Ok(true)).unwrap();";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(matches!(events.try_recv(), \
            Ok(AppEvent::SystemSleep)));";
      Check "assert!(sender.observed_at().is_some());";
      Act "signals.unbounded_send(Ok(false)).unwrap();";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(control.state().held.is_some());";
      Act "signals.unbounded_send(Ok(true)).unwrap();";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(control.state().held.is_some());";
      Check "assert!(matches!(events.try_recv(), \
            Ok(AppEvent::SystemSleep)));";
      Act "advance(CLEANUP_TIMEOUT).await;";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(control.state().held.is_none());";
      Check "assert_eq!(requests.get(), 2);" ]

(* src/system_sleep/linux_tests.rs:103 *)
let sleep_holds_inhibitor_until_voice_acknowledges_cleanup () =
  scenario
    [ Setup "let (tx, mut events) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let sender = SystemSleepSender::new(tx);";
      Setup "let control = &sender.linux;";
      Setup "let voice = control.start_voice();";
      Setup "let generation = control.state().generation;";
      Setup "let (signals, stream) = mpsc::unbounded();";
      Setup "let task = listen(&sender, generation, stream, || { \
            std::future::ready(Ok(inhibitor())) });";
      Act "tokio::pin!(task);";
      Check "assert!(poll!(&mut task).is_pending());";
      Act "signals.unbounded_send(Ok(true)).unwrap();";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(matches!(events.try_recv(), \
            Ok(AppEvent::SystemSleep)));";
      Check "assert!(control.state().held.is_some());";
      Act "drop(voice);";
      Check "assert!(control.state().held.is_none());" ]

(* src/system_sleep/linux_tests.rs:124 *)
let sleep_cancels_stalled_acquisition_and_stale_results_cannot_replace_a_new_call () =
  scenario
    [ Setup "let (tx, mut events) = tokio::sync::mpsc::unbounded_channel();";
      Setup "let sender = SystemSleepSender::new(tx);";
      Setup "let control = &sender.linux;";
      Setup "let voice = control.start_voice();";
      Setup "let generation = control.state().generation;";
      Setup "let (signals, stream) = mpsc::unbounded();";
      Setup "let task = listen(&sender, generation, stream, \
            std::future::pending);";
      Act "tokio::pin!(task);";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(control.state().acquiring);";
      Act "signals.unbounded_send(Ok(true)).unwrap();";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(matches!(events.try_recv(), \
            Ok(AppEvent::SystemSleep)));";
      Check "assert!(!control.state().acquiring);";
      Setup "let current = Cell::new(Some(voice));";
      Act "acquire(control, generation, || async { drop(current.take()); \
          current.set(Some(control.start_voice())); Ok(inhibitor()) }) \
          .await;";
      Check "assert!(control.state().held.is_none());" ]

(* src/system_sleep/linux_tests.rs:150 *)
let transient_failure_and_request_timeout_retry_with_backoff () =
  scenario
    [ Setup "let control = Control::default();";
      Setup "let _voice = control.start_voice();";
      Setup "let generation = control.state().generation;";
      Setup "let attempts = Cell::new(/*value*/ 0);";
      Setup "let task = acquire(&control, generation, || async { \
            attempts.set(attempts.get() + 1); match attempts.get() { 1 => \
            Err(zbus::Error::InvalidReply), 2 => \
            std::future::pending().await, _ => Ok(inhibitor()), } });";
      Act "tokio::pin!(task);";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(!control.state().acquiring);";
      Act "advance(INITIAL_RETRY).await;";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(control.state().acquiring);";
      Act "advance(Duration::from_secs(/*secs*/ 3)).await;";
      Check "assert!(poll!(&mut task).is_pending());";
      Check "assert!(!control.state().acquiring);";
      Act "advance(INITIAL_RETRY * 2).await;";
      Check "assert!(poll!(&mut task).is_ready());";
      Check "assert!(control.state().held.is_some());" ]

(* ---- src/system_sleep/macos_tests.rs ---- *)

(* src/system_sleep/macos_tests.rs:11 *)
let power_changes_latch_only_the_first_sleep_in_the_current_call () =
  scenario
    [ Setup "let (tx, mut events) = mpsc::unbounded_channel();";
      Setup "let sender = SystemSleepSender::new(tx);";
      Setup "let start = sender.begin_active_session();";
      Setup "let previous = start - Duration::from_secs(/*secs*/ 1);";
      Setup "let (mut writer, reader) = pipe().unwrap();";
      Setup "let mut times = [None, Some(previous), Some(start), \
            Some(start)].into_iter();";
      Act "for token in 0..times.len() { writer.write_u32(token as \
          u32).await.unwrap(); }";
      Act "drop(writer);";
      Act "listen(sender.clone(), reader, || \
          times.next().unwrap()).await;";
      Check "assert_eq!(times.len(), 0);";
      Check "assert_eq!(sender.observed_at(), Some(start));";
      Check "assert!(matches!(events.try_recv(), \
            Ok(AppEvent::SystemSleep)));";
      Check "assert!(events.try_recv().is_err());" ]

(* src/system_sleep/macos_tests.rs:30 *)
let stopped_tui_can_reconcile_sleep_before_a_queued_wakeup () =
  scenario
    [ Setup "let (tx, _events) = mpsc::unbounded_channel();";
      Setup "let sender = SystemSleepSender::new(tx);";
      Setup "let start = sender.begin_active_session();";
      Check "// A transport error runs first after fg. Sleep happened while \
            we were stopped. assert!(observe(&mut sender.state(), || \
            Some(start)));";
      Check "assert_eq!(sender.observed_at(), Some(start));";
      Act "// A notification from the old call cannot stop a new one. let \
          next = sender.begin_active_session();";
      Setup "let stale = next - Duration::from_secs(/*secs*/ 1);";
      Check "assert!(!observe(&mut sender.state(), || Some(stale)));";
      Check "assert_eq!(sender.state().first, None);" ]

(* ---- tests/manager_dependency_regression.rs ---- *)

(* tests/manager_dependency_regression.rs:6 *)
let rust_sources_under () =
  scenario
    [ Setup "let mut files = Vec::new();";
      Setup "let entries = fs::read_dir(dir).expect(\"source directory \
            should be readable\");";
      Act "for entry in entries { let entry = entry.expect(\"source \
          directory entry should be readable\"); let path = \
          entry.path(); if path.is_dir() { \
          files.extend(rust_sources_under(&path)); } else if \
          path.extension().is_some_and(|ext| ext == \"rs\") { \
          files.push(path); } }";
      Act "files.sort();";
      Act "files" ]

(* tests/manager_dependency_regression.rs:23 *)
let tui_runtime_source_does_not_depend_on_manager_escape_hatches () =
  scenario
    [ Setup "let src_file = \
            codex_utils_cargo_bin::find_resource!(\"src/chatwidget.rs\") \
            .expect(\"chatwidget source runfile should resolve\");";
      Setup "let src_dir = src_file .parent() .expect(\"chatwidget source \
            file should have a parent\");";
      Setup "let sources = rust_sources_under(src_dir);";
      Setup "let forbidden = [ \"AuthManager\", \"ThreadManager\", \
            \"auth_manager(\", \"thread_manager(\", ];";
      Setup "let violations: Vec<String> = sources .iter() .flat_map(|path| \
            { let contents = fs::read_to_string(path).expect(\"Rust source \
            file should be readable\"); let path_display = \
            path.display().to_string(); forbidden .iter() .filter(move \
            |needle| contents.contains(...";
      Check "assert!( violations.is_empty(), \"unexpected manager \
            dependency regression(s):\\n{}\", violations.join(\"\\n\") );" ]

(* ---- tests/suite/daemon_compatibility.rs ---- *)

(* tests/suite/daemon_compatibility.rs:19 *)
let read_version_probe_message () =
  scenario
    [ Setup "let frame = probe .next() .await .context(\"daemon version \
            probe disconnected\")??;";
      Act "Ok(serde_json::from_str(frame.to_text()?)?)" ]

(* tests/suite/daemon_compatibility.rs:29 *)
let featureOverride_decl =
  "enum FeatureOverride { Enable, Disable, None, }"

(* tests/suite/daemon_compatibility.rs:36 *)
let incompatible_daemon_can_run_embedded_for_explicitly_enabled_feature () =
  scenario
    [ Act "FeatureOverride::Enable.check_embedded_fallback().await" ]

(* tests/suite/daemon_compatibility.rs:41 *)
let incompatible_daemon_can_run_embedded_for_explicitly_disabled_feature () =
  scenario
    [ Act "FeatureOverride::Disable.check_embedded_fallback().await" ]

(* tests/suite/daemon_compatibility.rs:46 *)
let failed_handshake_after_compatibility_check_falls_back_to_embedded () =
  scenario
    [ Act "FeatureOverride::None.check_embedded_fallback().await" ]

(* tests/suite/daemon_compatibility.rs:51 *)
let check_embedded_fallback () =
  scenario
    [ Setup "let enabled = matches!(self, Self::Enable);";
      Setup "let fail_handshake = matches!(self, Self::None);";
      Act "// The startup screen displays the cwd, so a checkout named \
          \"warning\" can match early. let workspace = \
          tempfile::tempdir_in(\"/tmp\")?;";
      Setup "let cwd = workspace.path().canonicalize()?;";
      Setup "let home = tempfile::tempdir_in(\"/tmp\")?;";
      Act "// A running daemon has already migrated its databases. \
          prepare_timed_startup(home.path(), &cwd).await?;";
      Setup "let config_path = home.path().join(\"config.toml\");";
      Setup "let config = std::fs::read_to_string(&config_path)?;";
      Act "std::fs::write( config_path, format!(\"tui.status_line = \
          ['thread-id', 'run-state']\\n{config}\"), )?;";
      Setup "let socket = \
            codex_app_server_client::app_server_control_socket_path(home.path())?;";
      Act "std::fs::create_dir_all( socket .parent() .context(\"missing \
          control socket directory\")?, )?;";
      Setup "let listener = UnixListener::bind(socket.as_path())?;";
      Setup "let initialize = InitializeResponse { user_agent: \
            \"daemon-test/0.0.0\".into(), codex_home: \
            home.path().try_into()?, platform_family: \
            std::env::consts::FAMILY.into(), platform_os: \
            std::env::consts::OS.into(), };";
      Setup "let server = tokio::spawn(async move { let mut socket = loop { \
            let (stream, _) = listener.accept().await?; if let Ok(socket) \
            = tokio_tungstenite::accept_async(stream).await { break \
            socket; } }; while let Some(Ok(Message::Text(text))) = \
            socket.next().await {...";
      Act "if fail_handshake { let mut terminal = PtyCodex::start(&cwd, \
          home, &[])?; terminal.wait_for_startup()?; \
          terminal.wait_for_screen(\" · Ready\")?; \
          tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
          5), server).await???; return Ok(()); }";
      Setup "let feature = \
            format!(\"features.api_key_model_discovery={enabled}\");";
      Setup "let mut terminal = PtyCodex::start(&cwd, home, &[\"-c\", \
            &feature])?;";
      Act "terminal.wait_for_screen(\"Background server has incompatible \
          feature settings\")?;";
      Setup "let listener = \
            tokio::time::timeout(std::time::Duration::from_secs(/*secs*/ \
            5), server) .await .context(\"recovery prompt appeared without \
            a completed daemon version probe\")???;";
      Act "terminal.write_input(b\"1\")?;";
      Act "terminal.wait_for_startup()?;";
      Act "terminal.wait_for_screen(\"warning\")?;";
      Act "terminal.write_input(b\"\\x14\")?;";
      Setup "let (snapshot, warning_end) = match self { Self::None => \
            unreachable!(), Self::Enable => ( \"daemon_feature_mismatch\", \
            \"api_key_model_discovery to be enabled.\", ), Self::Disable \
            => ( \"daemon_override_mismatch\", \"api_key_model_discovery \
            to be disabled.\", ), };";
      Act "terminal.wait_for_screen(warning_end)?;";
      Setup "let screen = terminal.screen_contents();";
      Setup "let warning = screen .lines() .find(|line| \
            line.contains(\"Running without the shared background \
            server\")) .context(\"missing warning line\")?;";
      Snapshot "insta::assert_snapshot!(snapshot, warning);";
      Act "terminal.write_input(b\"\\x14\")?;";
      Act "// Attaching the initial thread dismisses any open status \
          panel. The status // line shows the separator only once the \
          thread ID is present. terminal.wait_for_screen(\" · Ready\")?;";
      Act "// Submit the command as one paste event, not a partially \
          buffered key burst. \
          terminal.write_input(b\"\\x1b[200~/status\\x1b[201~\")?;";
      Act "terminal.wait_for_screen(\"/status\")?;";
      Act "terminal.write_input(b\"\\r\")?;";
      Act "terminal.wait_for_screen(\"Model:\")?;";
      Act "ensure!(!terminal.screen_contains(\"unix://\"));";
      Act "// No one has accepted since the probe. Even a retry that \
          immediately disconnected // and fell back to embedded would \
          still be queued on this nonblocking listener. match \
          listener.accept() { Err(err) if err.kind() == \
          std::io::ErrorKind::WouldBlock => {} Err(...";
      Act "Ok(())" ]

(* tests/suite/daemon_compatibility.rs:205 *)
let approval_preset_is_scoped_to_the_initial_thread () =
  scenario
    [ Setup "let workspace = tempfile::tempdir()?;";
      Setup "let cwd = workspace.path().canonicalize()?;";
      Act "for (args, shared) in [ (&[\"--approve-for-me\"][..], true), ( \
          &[ \"-s\", \"read-only\", \"-a\", \"never\", \"fork\", \
          \"--last\", \"--all\", \"--not-so-yolo\", ][..], true, ), ( \
          &[\"--approve-for-me\", \"-c\", \
          \"approval_policy='never'\"][..], false, ), ] { let home = \
          tempfile::te...";
      Act "Ok(())" ]

(* ---- tests/suite/directory_trust.rs ---- *)

(* tests/suite/directory_trust.rs:22 *)
let connected_trust_cancellation_and_acceptance_control_task_creation () =
  scenario
    [ Snapshot "for trust_level in [None, Some(\"untrusted\")] { let workspace \
               = tempfile::tempdir()?; let repo_root = \
               workspace.path().canonicalize()?; \
               std::fs::create_dir(repo_root.join(\".git\"))?; \
               std::fs::write(repo_root.join(\".git/HEAD\"), \"ref: \
               refs/heads/main\\n\")?; let ...";
      Act "Ok(())" ]

(* ---- tests/suite/external_editor_tests.rs ---- *)

(* tests/suite/external_editor_tests.rs:12 *)
let external_editors_keep_the_screen_and_return_the_draft () =
  scenario
    [ Setup "let repo_root = codex_utils_cargo_bin::repo_root()?;";
      Snapshot "for (editor_output, fullscreen) in [ (\"\", true), (\"printf \
               '\\\\033[?1049h\\\\033[2J\\\\033[Hterminal editor'\", true), \
               (\"printf '\\\\033[2J\\\\033[Hterminal editor'\", true), \
               (\"printf '\\\\033[?1049l\\\\033[2J\\\\033[Hterminal \
               editor'\", true), (\"\", false), ] { let home = tem...";
      Act "Ok(())" ]

let all_scenarios =
  [ screen_saver_stops_voice_when_its_password_grace_period_expires ();
    cleanup_uses_last_activity_for_both_files_in_each_run ();
    failed_rotation_keeps_both_files ();
    new_log_root_is_private_and_existing_permissions_are_preserved ();
    feedback_shares_space_across_recent_runs_without_following_links ();
    only_voice_subscribes_and_recovers_after_disconnect_and_job_control ();
    denial_keeps_sleep_notifications_without_polling_until_resume ();
    sleep_holds_inhibitor_until_voice_acknowledges_cleanup ();
    sleep_cancels_stalled_acquisition_and_stale_results_cannot_replace_a_new_call ();
    transient_failure_and_request_timeout_retry_with_backoff ();
    power_changes_latch_only_the_first_sleep_in_the_current_call ();
    stopped_tui_can_reconcile_sleep_before_a_queued_wakeup ();
    rust_sources_under ();
    tui_runtime_source_does_not_depend_on_manager_escape_hatches ();
    read_version_probe_message ();
    incompatible_daemon_can_run_embedded_for_explicitly_enabled_feature ();
    incompatible_daemon_can_run_embedded_for_explicitly_disabled_feature ();
    failed_handshake_after_compatibility_check_falls_back_to_embedded ();
    check_embedded_fallback ();
    approval_preset_is_scoped_to_the_initial_thread ();
    connected_trust_cancellation_and_acceptance_control_task_creation ();
    external_editors_keep_the_screen_and_return_the_draft () ]

(* ---- executable semantic pins ---- *)
(* session_logs/files.rs budgets and system_sleep/linux.rs
   retry backoff: 1MiB segments, hourly heartbeat, 72h
   retention, 8MiB feedback share; sleep retry doubles
   from 1s and caps at 30s. *)
let session_logs_sleep_daemon_pin =
  let module A = Codex_analytics_agent_panels in
  A.log_segment_bytes = 1024 * 1024
  && A.log_heartbeat_seconds = 3600
  && A.log_retention_seconds = 72 * 3600
  && A.log_feedback_bytes = 8 * 1024 * 1024
  && List.map A.sleep_retry_delay [ 0; 1; 2; 3; 4; 5; 9 ]
     = [ 1; 2; 4; 8; 16; 30; 30 ]
