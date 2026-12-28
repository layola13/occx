(* Path occurrence semantics surface: new census
   opened round eighty-six after the time occurrence
   census closed the same round, kept as its own
   sequence and not spliced onto the closed
   inline-test, attribute, key-code, AppEvent,
   render-style, widget-layout, buffer-text or time
   curves; this is the filesystem-path construction
   surface those censuses explicitly excluded (they
   counted only their named heads).  Definition:
   every textual occurrence matching regex
   (?<![A-Za-z0-9_])(Path|PathBuf)::([A-Za-z_]+) in
   .rs files under upstream codex-rs/tui (src +
   tests) at 52baeae, ordered by path components,
   then line, then column.  Denominator 662
   occurrences in 157 files across 11 kind::head
   pairs (PathBuf 398, Path 264; PathBuf::from 373,
   Path::new 237, PathBuf::new 24,
   Path::to_path_buf 16, the rest 12).  Exclusions:
   all heads of the closed sequences above, method-
   chain path manipulation without a named head
   (join, parent, file_name, display and friends when
   called on a value), PathBuf values built by
   collect / From / Into without a named head, and
   other path types (AbsolutePathBuf, Component,
   OsStr) under their own names; textual matches
   inside comments or strings, qualified paths such
   as std::path::Path::new and same-named local types
   (Path::Recall, Path::Send, Path::Complete) count
   as occurrences because the caliber is textual.
   This single chunk embodies occurrences 1..662
   (src/additional_dirs.rs:63 PathBuf::from ..
   tests/suite/job_control_tests.rs:85 Path::new),
   each entry carrying source, line, kind, head and
   trimmed source line, with the head ledger in
   codex_path_occurrence_census_registry.  Embodied
   662, residual 0 of 662; sequence opened and closed
   this round.  No cross-track sums; this ledger
   counts path branch occurrences only and says
   nothing about correctness, which the differential
   re-scan verifies.  ococ overlap registered only;
   no replacement. *)

type entry = string * int * string * string * string

let embodied_entries : entry list =
  [
  ("src/additional_dirs.rs", 63, "PathBuf", "from", "let dirs = vec![PathBuf::from(\"/tmp/example\")];");
  ("src/additional_dirs.rs", 65, "Path", "new", "add_dir_warning_message(&dirs, &profile, Path::new(\"/tmp/project\")),");
  ("src/additional_dirs.rs", 73, "PathBuf", "from", "let dirs = vec![PathBuf::from(\"/tmp/example\")];");
  ("src/additional_dirs.rs", 75, "Path", "new", "add_dir_warning_message(&dirs, &profile, Path::new(\"/tmp/project\")),");
  ("src/additional_dirs.rs", 85, "PathBuf", "from", "let dirs = vec![PathBuf::from(\"/tmp/example\")];");
  ("src/additional_dirs.rs", 87, "Path", "new", "add_dir_warning_message(&dirs, &profile, Path::new(\"/tmp/project\")),");
  ("src/additional_dirs.rs", 95, "PathBuf", "from", "let dirs = vec![PathBuf::from(\"relative\"), PathBuf::from(\"/abs\")];");
  ("src/additional_dirs.rs", 95, "PathBuf", "from", "let dirs = vec![PathBuf::from(\"relative\"), PathBuf::from(\"/abs\")];");
  ("src/additional_dirs.rs", 96, "Path", "new", "let message = add_dir_warning_message(&dirs, &profile, Path::new(\"/tmp/project\"))");
  ("src/additional_dirs.rs", 132, "PathBuf", "from", "let dirs = vec![PathBuf::from(\"/tmp/extra\")];");
  ("src/additional_dirs.rs", 135, "Path", "new", "add_dir_warning_message(&dirs, &profile, Path::new(\"/tmp/project\")),");
  ("src/additional_dirs.rs", 145, "Path", "new", "add_dir_warning_message(&dirs, &profile, Path::new(\"/tmp/project\")),");
  ("src/app/agent_center/navigation.rs", 114, "PathBuf", "new", "let fallback = (task.cwd.clone(), PathBuf::new());");
  ("src/app/agents_overview.rs", 1808, "Path", "new", ".unwrap_or(Path::new(\".\")),");
  ("src/app/agents_overview_actions.rs", 199, "Path", "to_owned", ".map(std::path::Path::to_owned);");
  ("src/app/agents_overview_pins_tests.rs", 157, "PathBuf", "new", "file: PathBuf::new(),");
  ("src/app/agents_overview_view.rs", 157, "PathBuf", "new", "key: (cwd.to_path_buf(), PathBuf::new()),");
  ("src/app/app_server_requests.rs", 811, "PathBuf", "from", "let cwd = AbsolutePathBuf::try_from(PathBuf::from(if cfg!(windows) {");
  ("src/app/app_server_requests.rs", 855, "PathBuf", "from", "AbsolutePathBuf::try_from(PathBuf::from(path)).expect(\"path must be absolute\")");
  ("src/app/background_requests.rs", 1626, "PathBuf", "from", "AbsolutePathBuf::try_from(PathBuf::from(path)).expect(\"absolute test path\")");
  ("src/app/background_requests.rs", 1632, "PathBuf", "from", "PathBuf::from(r\"C:\\workspace\\project\")");
  ("src/app/background_requests.rs", 1634, "PathBuf", "from", "PathBuf::from(\"/workspace/project\")");
  ("src/app/background_requests.rs", 1638, "Path", "new", "assert!(std::path::Path::new(&resolved).is_absolute());");
  ("src/app/background_requests.rs", 1797, "PathBuf", "from", "let rollout_path = PathBuf::from(\"/tmp/rollout.jsonl\");");
  ("src/app/background_requests.rs", 1828, "PathBuf", "from", "Some(PathBuf::from(\"/tmp/rollout.jsonl\")),");
  ("src/app/config_persistence.rs", 2029, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/app/event_dispatch/legacy.rs", 186, "Path", "to_path_buf", "app_server.remote_cwd_override().map(Path::to_path_buf)");
  ("src/app/event_dispatch/legacy.rs", 1067, "Path", "to_path_buf", ".map(std::path::Path::to_path_buf)");
  ("src/app/feedback_upload.rs", 81, "PathBuf", "from", "paths.push(PathBuf::from(path.as_str()));");
  ("src/app/feedback_upload.rs", 85, "PathBuf", "from", "Ok(()) => paths.push(PathBuf::from(path.as_str())),");
  ("src/app/new_session.rs", 442, "Path", "new", "app_server.remote_cwd_override().unwrap_or(Path::new(\".\"))");
  ("src/app/owned_transcript_input_tests.rs", 164, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/app/recap_tests.rs", 71, "Path", "new", "Arc::new(AgentMarkdownCell::new(message.to_string(), Path::new(\".\")))");
  ("src/app/reconnect/background.rs", 42, "Path", "to_path_buf", "session.remote_cwd_override().map(Path::to_path_buf),");
  ("src/app/reconnect.rs", 237, "Path", "to_path_buf", "session.remote_cwd_override().map(Path::to_path_buf),");
  ("src/app/remote_control.rs", 303, "Path", "parent", ".and_then(std::path::Path::parent)");
  ("src/app/resume_config.rs", 119, "Path", "to_path_buf", "let remote_cwd = app_server.remote_cwd_override().map(Path::to_path_buf);");
  ("src/app/sidebar_files.rs", 126, "Path", "new", "&& Path::new(path).is_absolute()");
  ("src/app/sidebar_files.rs", 127, "Path", "new", "&& Path::new(path).is_dir()");
  ("src/app/sidebar_files.rs", 273, "Path", "new", "} => (Path::new(&change.path), change.path_uri.as_ref()),");
  ("src/app/sidebar_files_tests.rs", 26, "Path", "new", "Path::new(\"report.png\"),");
  ("src/app/sidebar_files_tests.rs", 36, "Path", "new", "Path::new(\"/C:/a.md\"),");
  ("src/app/sidebar_files_tests.rs", 43, "Path", "new", "server_path(Path::new(\"a.md\"), Some(mixed.path()), /*cwd*/ None),");
  ("src/app/sidebar_files_tests.rs", 49, "Path", "new", "Path::new(\"/work/a.md\"),");
  ("src/app/sidebar_files_tests.rs", 58, "Path", "new", "Path::new(r\"C:\\NUL.txt\"),");
  ("src/app/startup.rs", 42, "Path", "to_path_buf", "let remote_cwd_override = app_server.remote_cwd_override().map(Path::to_path_buf);");
  ("src/app/startup.rs", 92, "Path", "new", ".unwrap_or(Path::new(\".\")),");
  ("src/app/startup.rs", 93, "Path", "new", "AppServerTarget::Cloud => app_server.remote_cwd_override().unwrap_or(Path::new(\".\")),");
  ("src/app/startup_prompts.rs", 446, "PathBuf", "from", "additional_writable_roots: vec![PathBuf::from(\"rel\")],");
  ("src/app/startup_prompts.rs", 466, "PathBuf", "from", "path: PathBuf::from(path),");
  ("src/app/terminal_resume.rs", 197, "Path", "to_owned", "self.path = path.map(Path::to_owned);");
  ("src/app/terminal_resume_tests.rs", 36, "Path", "new", "let exe = Path::new(\"/opt/installed cli/codex\");");
  ("src/app/terminal_resume_tests.rs", 40, "Path", "new", "assert!(launch(TOKEN.into(), Path::new(\"/opt/invalid\\npath\")).is_none());");
  ("src/app/terminal_resume_tests.rs", 42, "Path", "new", "assert!(launch(TOKEN.into(), Path::new(invalid)).is_none());");
  ("src/app/tests/new_session_tests.rs", 2809, "PathBuf", "from", "(Some(PathBuf::from(\".\")), HistoryCapabilities::Current),");
  ("src/app/tests/pagination_completion_tests.rs", 740, "Path", "new", "std::path::Path::new(file.as_str())");
  ("src/app/tests/realtime_requests.rs", 46, "Path", "new", "normalize_voice_snapshot_directory(rendered, Path::new(\"C:\\\\tmp\\\\project\")),");
  ("src/app/tests/recap_generation_tests.rs", 129, "Path", "new", "std::path::Path::new(\".\"),");
  ("src/app/tests/recap_generation_tests.rs", 449, "PathBuf", "from", "PathBuf::from(r\"C:\\remote\\project\")");
  ("src/app/tests/recap_generation_tests.rs", 451, "PathBuf", "from", "PathBuf::from(\"/srv/remote/project\")");
  ("src/app/tests/startup.rs", 310, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/restore\")),");
  ("src/app/tests/startup.rs", 322, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/fork\")),");
  ("src/app/tests/startup.rs", 336, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/restore\")),");
  ("src/app/tests/startup.rs", 343, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/fork\")),");
  ("src/app/tests/startup.rs", 349, "PathBuf", "from", "let initial_images = vec![PathBuf::from(\"/tmp/image.png\")];");
  ("src/app/tests/startup.rs", 414, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/restore\")),");
  ("src/app/tests/startup.rs", 427, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/fork\")),");
  ("src/app/tests/startup_defaults_tests.rs", 654, "Path", "to_path_buf", "server.remote_cwd_override().map(Path::to_path_buf),");
  ("src/app/tests/startup_defaults_tests.rs", 1106, "Path", "to_path_buf", "server.remote_cwd_override().map(Path::to_path_buf),");
  ("src/app/tests/startup_warnings_tests.rs", 280, "PathBuf", "from", "cwd: PathBuf::from(server_cwd),");
  ("src/app/tests/startup_warnings_tests.rs", 283, "PathBuf", "from", "path: PathBuf::from(\"bad/SKILL.md\"),");
  ("src/app/tests/transcript_selection.rs", 193, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/app/tests.rs", 287, "PathBuf", "from", "AbsolutePathBuf::try_from(PathBuf::from(path)).expect(\"absolute test path\")");
  ("src/app/tests.rs", 8951, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/app/tests.rs", 9696, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/app/tests.rs", 9955, "Path", "new", "Path::new(\"/tmp\"),");
  ("src/app/tests.rs", 10036, "Path", "new", "Path::new(\"/tmp\"),");
  ("src/app/tests.rs", 10152, "Path", "new", "Path::new(\"/tmp\"),");
  ("src/app/tests.rs", 10213, "Path", "new", "AgentMarkdownCell::new(String::new(), Path::new(\"/tmp\")),");
  ("src/app/tests.rs", 10260, "Path", "new", "Path::new(\"/tmp\"),");
  ("src/app/tests.rs", 10522, "PathBuf", "from", "Some(PathBuf::from(\"existing-rollout.jsonl\")),");
  ("src/app/tests.rs", 10562, "PathBuf", "from", "PathBuf::from(\"existing-rollout.jsonl\"),");
  ("src/app/tests.rs", 10564, "PathBuf", "from", "PathBuf::from(path).with_file_name(\"tui-logs.txt\"),");
  ("src/app/tests.rs", 10571, "PathBuf", "from", "Some(vec![PathBuf::from(\"existing-rollout.jsonl\")])");
  ("src/app/tests.rs", 10651, "PathBuf", "from", "let path = PathBuf::from(path);");
  ("src/app/tests.rs", 10964, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/app/tests.rs", 10985, "PathBuf", "from", "let edited_local_image_paths = vec![PathBuf::from(\"/tmp/fake-image.png\")];");
  ("src/app/tests.rs", 11040, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/app/tests.rs", 11743, "PathBuf", "from", "vec![PathBuf::from(\"/tmp/fake-image.png\")],");
  ("src/app/tests.rs", 11749, "PathBuf", "from", "vec![PathBuf::from(\"/tmp/fake-image.png\")],");
  ("src/app/tests.rs", 11944, "PathBuf", "from", "path: PathBuf::from(\"/tmp/fake-image.png\"),");
  ("src/app/tests.rs", 12469, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/app/tests.rs", 13269, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/app/thread_events.rs", 1134, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/app/thread_routing.rs", 589, "Path", "new", "request.cwd.as_deref().unwrap_or_else(|| Path::new(\"\")),");
  ("src/app/thread_session_state.rs", 201, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/app/transcript_export_tests.rs", 77, "Path", "new", "std::path::Path::new(\".\"),");
  ("src/app/transcript_export_tests.rs", 81, "Path", "new", "std::path::Path::new(\".\"),");
  ("src/app/transcript_export_tests.rs", 246, "Path", "new", "let requested = std::path::Path::new(\"~\")");
  ("src/app_backtrack.rs", 1302, "PathBuf", "from", "path: PathBuf::from(\"/tmp/skills/skill/SKILL.md\"),");
  ("src/app_server_approval_conversions.rs", 42, "PathBuf", "from", "AbsolutePathBuf::try_from(PathBuf::from(path)).expect(\"path must be absolute\")");
  ("src/app_server_session/provider_selection.rs", 76, "Path", "new", "std::path::Path::new(&cwd),");
  ("src/app_server_session.rs", 4659, "PathBuf", "from", "Some(std::path::PathBuf::from(\"/local/workspace\")),");
  ("src/app_server_session.rs", 4745, "Path", "new", "Some(std::path::Path::new(\"/local/workspace\")),");
  ("src/app_server_session.rs", 5266, "PathBuf", "from", "std::path::PathBuf::from(\"/srv/remote/project\")");
  ("src/app_server_session.rs", 5268, "PathBuf", "from", "std::path::PathBuf::from(r\"C:\\remote\\project\")");
  ("src/app_server_session.rs", 5383, "PathBuf", "from", "let remote_cwd = PathBuf::from(\"repo/on/server\");");
  ("src/bottom_pane/apply_patch_header.rs", 40, "Path", "new", "std::iter::once(std::path::Path::new(&change.path)).chain(change.move_path())");
  ("src/bottom_pane/approval_overlay.rs", 2048, "Path", "new", "subpath: Some(LegacyAppPathString::from_path(std::path::Path::new(");
  ("src/bottom_pane/approval_overlay.rs", 2262, "PathBuf", "from", "PathBuf::from(\"bug1.txt\"),");
  ("src/bottom_pane/approval_overlay.rs", 2268, "PathBuf", "from", "PathBuf::from(\"old.txt\"),");
  ("src/bottom_pane/approval_overlay.rs", 2271, "PathBuf", "from", "move_path: Some(PathBuf::from(\"new.txt\")),");
  ("src/bottom_pane/approval_overlay.rs", 2279, "PathBuf", "from", "PathBuf::from(foreign_path),");
  ("src/bottom_pane/approval_overlay.rs", 2282, "PathBuf", "from", "move_path: Some(PathBuf::from(foreign_move_path)),");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 298, "PathBuf", "from", "let path = PathBuf::from(\"example.png\");");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 344, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"example.png\"));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 613, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"example.png\"));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 643, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"killed.png\"));");
  ("src/bottom_pane/chat_composer/edit_history_tests.rs", 645, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"existing.png\"));");
  ("src/bottom_pane/chat_composer/mouse_tests.rs", 50, "PathBuf", "from", "let path = PathBuf::from(path);");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 120, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"local.png\"));");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 149, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"local.png\"));");
  ("src/bottom_pane/chat_composer/reconnect_tests.rs", 544, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"local.png\"));");
  ("src/bottom_pane/chat_composer/status_surface_tests.rs", 362, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"preview.png\"));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 30, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"/original/photo.png\"));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 46, "PathBuf", "from", "vec![PathBuf::from(\"/original/photo.png\"); 3]");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 88, "PathBuf", "from", "vec![PathBuf::from(\"/original/photo.png\")]");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 124, "PathBuf", "from", "vec![PathBuf::from(\"/original/photo.png\"); 2]");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 154, "PathBuf", "from", "vec![PathBuf::from(\"/original/photo.png\"); 2]");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 227, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"/original/other.png\"));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 289, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"/original/photo.png\"));");
  ("src/bottom_pane/chat_composer/vim_register_tests.rs", 542, "PathBuf", "from", "vec![PathBuf::from(\"/original/photo.png\")]");
  ("src/bottom_pane/chat_composer.rs", 6688, "PathBuf", "from", "let path = PathBuf::from(\"example.png\");");
  ("src/bottom_pane/chat_composer.rs", 6740, "PathBuf", "from", "let local_image_path = PathBuf::from(\"/tmp/local-draft.png\");");
  ("src/bottom_pane/chat_composer.rs", 6777, "PathBuf", "from", "let local_image_path = PathBuf::from(\"/tmp/local-draft.png\");");
  ("src/bottom_pane/chat_composer.rs", 9377, "PathBuf", "from", "previous.attach_image(PathBuf::from(\"/tmp/image1.png\"));");
  ("src/bottom_pane/chat_composer.rs", 9389, "PathBuf", "from", "PathBuf::from(\"/tmp/image1.png\"),");
  ("src/bottom_pane/chat_composer.rs", 9390, "PathBuf", "from", "PathBuf::from(\"/tmp/image2.png\"),");
  ("src/bottom_pane/chat_composer.rs", 9640, "PathBuf", "from", "let image_path = PathBuf::from(\"/tmp/killed-image.png\");");
  ("src/bottom_pane/chat_composer.rs", 9653, "PathBuf", "from", "let other_image_path = PathBuf::from(\"/tmp/other-image.png\");");
  ("src/bottom_pane/chat_composer.rs", 10344, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"/tmp/plan.png\"));");
  ("src/bottom_pane/chat_composer.rs", 10388, "PathBuf", "from", "path: PathBuf::from(\"src/main.rs\"),");
  ("src/bottom_pane/chat_composer.rs", 10390, "PathBuf", "from", "root: PathBuf::from(\"/tmp\"),");
  ("src/bottom_pane/chat_composer.rs", 10432, "Path", "to_path_buf", ".map(std::path::Path::to_path_buf)");
  ("src/bottom_pane/chat_composer.rs", 10433, "PathBuf", "from", ".unwrap_or_else(|| PathBuf::from(\"/tmp\"));");
  ("src/bottom_pane/chat_composer.rs", 10459, "PathBuf", "from", "PathBuf::from(\"src/main.rs\"),");
  ("src/bottom_pane/chat_composer.rs", 10522, "PathBuf", "from", "PathBuf::from(\"src/main.rs\"),");
  ("src/bottom_pane/chat_composer.rs", 10549, "PathBuf", "from", "PathBuf::from(\"src/main.rs\"),");
  ("src/bottom_pane/chat_composer.rs", 10564, "PathBuf", "from", "PathBuf::from(\"@scope/main.rs\"),");
  ("src/bottom_pane/chat_composer.rs", 10587, "PathBuf", "from", "PathBuf::from(\"@scope/main.rs\"),");
  ("src/bottom_pane/chat_composer.rs", 10986, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image1.png\");");
  ("src/bottom_pane/chat_composer.rs", 11060, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image1.png\");");
  ("src/bottom_pane/chat_composer.rs", 11335, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image1.png\");");
  ("src/bottom_pane/chat_composer.rs", 11357, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image_with_paste.png\");");
  ("src/bottom_pane/chat_composer.rs", 11400, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image_with_trim.png\");");
  ("src/bottom_pane/chat_composer.rs", 11443, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image_crlf.png\");");
  ("src/bottom_pane/chat_composer.rs", 11535, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image2.png\");");
  ("src/bottom_pane/chat_composer.rs", 11574, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image_dup.png\");");
  ("src/bottom_pane/chat_composer.rs", 11603, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image3.png\");");
  ("src/bottom_pane/chat_composer.rs", 11648, "PathBuf", "from", "let path = PathBuf::from(\"/tmp/image_multibyte.png\");");
  ("src/bottom_pane/chat_composer.rs", 11673, "PathBuf", "from", "let path1 = PathBuf::from(\"/tmp/image_dup1.png\");");
  ("src/bottom_pane/chat_composer.rs", 11674, "PathBuf", "from", "let path2 = PathBuf::from(\"/tmp/image_dup2.png\");");
  ("src/bottom_pane/chat_composer.rs", 11733, "PathBuf", "from", "let path1 = PathBuf::from(\"/tmp/image_first.png\");");
  ("src/bottom_pane/chat_composer.rs", 11734, "PathBuf", "from", "let path2 = PathBuf::from(\"/tmp/image_second.png\");");
  ("src/bottom_pane/chat_composer.rs", 11796, "PathBuf", "from", "let path1 = PathBuf::from(\"/tmp/image_first.png\");");
  ("src/bottom_pane/chat_composer.rs", 11797, "PathBuf", "from", "let path2 = PathBuf::from(\"/tmp/image_second.png\");");
  ("src/bottom_pane/chat_composer.rs", 12310, "PathBuf", "from", "path: PathBuf::from(\"img.png\"),");
  ("src/bottom_pane/chat_composer.rs", 12414, "PathBuf", "from", "path: PathBuf::from(\"img.png\"),");
  ("src/bottom_pane/chat_composer.rs", 12435, "PathBuf", "from", "let first_path = PathBuf::from(\"img1.png\");");
  ("src/bottom_pane/chat_composer.rs", 12436, "PathBuf", "from", "let second_path = PathBuf::from(\"img2.png\");");
  ("src/bottom_pane/chat_composer.rs", 12529, "PathBuf", "from", "path: PathBuf::from(\"img.png\"),");
  ("src/bottom_pane/chat_composer.rs", 12578, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"/tmp/local.png\"));");
  ("src/bottom_pane/chat_composer.rs", 12608, "PathBuf", "from", "vec![PathBuf::from(\"/tmp/local.png\")],");
  ("src/bottom_pane/chat_composer.rs", 12660, "PathBuf", "from", "composer.attach_image(PathBuf::from(\"/tmp/local.png\"));");
  ("src/bottom_pane/feedback_view.rs", 403, "PathBuf", "from", "Some(std::path::PathBuf::from(\"rollout.jsonl\")),");
  ("src/bottom_pane/feedback_view.rs", 420, "PathBuf", "from", "Some(std::path::PathBuf::from(\"rollout.jsonl\")),");
  ("src/bottom_pane/file_search_popup.rs", 199, "PathBuf", "from", "path: PathBuf::from(format!(\"src/file_{index:02}.rs\")),");
  ("src/bottom_pane/file_search_popup.rs", 201, "PathBuf", "from", "root: PathBuf::from(\"/tmp/repo\"),");
  ("src/bottom_pane/hooks_browser_view.rs", 71, "PathBuf", "new", "cwd: std::path::PathBuf::new(),");
  ("src/bottom_pane/mod.rs", 3109, "PathBuf", "from", "pane.attach_images([PathBuf::from(\"first.png\"), PathBuf::from(\"second.png\")]);");
  ("src/bottom_pane/mod.rs", 3109, "PathBuf", "from", "pane.attach_images([PathBuf::from(\"first.png\"), PathBuf::from(\"second.png\")]);");
  ("src/bottom_pane/questions_tests.rs", 66, "PathBuf", "from", "pane.attach_images([PathBuf::from(\"preview.png\")]);");
  ("src/bottom_pane/skill_popup.rs", 207, "Path", "new", "let skill = Path::new(path);");
  ("src/bottom_pane/skill_popup.rs", 223, "Path", "new", "let mut key = Path::new(marketplace).join(plugin).join(\"*\");");
  ("src/branch_summary.rs", 573, "Path", "new", "let stats = branch_diff_stats_to_default_branch(&runner, Path::new(\"/repo\"))");
  ("src/branch_summary.rs", 597, "Path", "new", "Path::new(\"/repo\"),");
  ("src/branch_summary.rs", 627, "Path", "new", "open_pull_request(&runner, Path::new(\"/repo\"), &lookup).await,");
  ("src/branch_summary.rs", 673, "Path", "new", "Path::new(\"/repo\"),");
  ("src/chatwidget/input_submission.rs", 458, "PathBuf", "from", "path: PathBuf::from(skill.path.as_str()),");
  ("src/chatwidget/input_submission.rs", 473, "PathBuf", "from", "path: PathBuf::from(skill.path.as_str()),");
  ("src/chatwidget/plugin_catalog.rs", 1643, "Path", "new", "let root = Path::new(root);");
  ("src/chatwidget/realtime_split_flap_tests.rs", 263, "Path", "new", "std::path::Path::new(\".\"),");
  ("src/chatwidget/rendering_tests.rs", 314, "Path", "new", "std::path::Path::new(\"/tmp\"),");
  ("src/chatwidget/rendering_tests.rs", 615, "PathBuf", "from", "restored.current_rollout_path = Some(PathBuf::from(\"/tmp/saved-conversation.jsonl\"));");
  ("src/chatwidget/slash_dispatch.rs", 797, "PathBuf", "from", "grant_root: Some(PathBuf::from(\"/tmp\")),");
  ("src/chatwidget/slash_dispatch.rs", 987, "PathBuf", "from", "PathBuf::from(trimmed),");
  ("src/chatwidget/status_surfaces.rs", 604, "Path", "to_path_buf", "dot_codex_folder.as_path().parent().map(Path::to_path_buf)");
  ("src/chatwidget/statusline_contract_tests.rs", 21, "Path", "new", "Path::new(&destination).join(\"statusline.d.ts\"),");
  ("src/chatwidget/streaming.rs", 773, "PathBuf", "from", "let branch_cwd = PathBuf::from(cwd);");
  ("src/chatwidget/tests/approval_requests.rs", 139, "PathBuf", "from", "let read_path = AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\"/tmp/read-only\")))");
  ("src/chatwidget/tests/approval_requests.rs", 141, "PathBuf", "from", "let write_path = AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\"/tmp/write\")))");
  ("src/chatwidget/tests/approval_requests.rs", 338, "PathBuf", "from", "let read_path = AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\"/tmp/read-only\")))");
  ("src/chatwidget/tests/approval_requests.rs", 340, "PathBuf", "from", "let write_path = AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\"/tmp/write\")))");
  ("src/chatwidget/tests/approval_requests.rs", 345, "PathBuf", "from", "AbsolutePathBuf::try_from(PathBuf::from(test_path_display(\"/tmp\"))).expect(\"absolute cwd\");");
  ("src/chatwidget/tests/composer_submission.rs", 1057, "PathBuf", "from", "let path = PathBuf::from(\"image.png\");");
  ("src/chatwidget/tests/composer_submission.rs", 1241, "PathBuf", "from", "let local_images = vec![PathBuf::from(\"/tmp/submitted.png\")];");
  ("src/chatwidget/tests/composer_submission.rs", 1471, "PathBuf", "from", "let local_images = vec![PathBuf::from(\"/tmp/submitted-mixed.png\")];");
  ("src/chatwidget/tests/composer_submission.rs", 1950, "PathBuf", "from", "path: PathBuf::from(\"/tmp/blocked.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2014, "PathBuf", "from", "path: PathBuf::from(\"/tmp/blocked-first.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2018, "PathBuf", "from", "path: PathBuf::from(\"/tmp/blocked-second.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2129, "PathBuf", "from", "let image_path = PathBuf::from(\"/tmp/initial-prompt.png\");");
  ("src/chatwidget/tests/composer_submission.rs", 2394, "PathBuf", "from", "path: PathBuf::from(\"/tmp/queued-first.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2398, "PathBuf", "from", "path: PathBuf::from(\"/tmp/queued-second.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2421, "PathBuf", "from", "let retry_image = PathBuf::from(\"/tmp/retry.png\");");
  ("src/chatwidget/tests/composer_submission.rs", 2422, "PathBuf", "from", "let draft_image = PathBuf::from(\"/tmp/draft.png\");");
  ("src/chatwidget/tests/composer_submission.rs", 2529, "PathBuf", "from", "path: PathBuf::from(\"/tmp/one.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2533, "PathBuf", "from", "path: PathBuf::from(\"/tmp/two.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2565, "PathBuf", "from", "path: PathBuf::from(\"/tmp/one.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2569, "PathBuf", "from", "path: PathBuf::from(\"/tmp/two.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2595, "PathBuf", "from", "path: PathBuf::from(\"/tmp/one.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2599, "PathBuf", "from", "path: PathBuf::from(\"/tmp/two.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2631, "PathBuf", "from", "path: PathBuf::from(\"/tmp/one.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 2635, "PathBuf", "from", "path: PathBuf::from(\"/tmp/two.png\"),");
  ("src/chatwidget/tests/composer_submission.rs", 3439, "PathBuf", "from", "let local_image = PathBuf::from(\"/tmp/local.png\");");
  ("src/chatwidget/tests/composer_submission.rs", 3457, "PathBuf", "from", "path: PathBuf::from(\"/tmp/skill/SKILL.md\"),");
  ("src/chatwidget/tests/composer_submission.rs", 3835, "PathBuf", "from", "let local_image = PathBuf::from(\"/tmp/context-image.png\");");
  ("src/chatwidget/tests/copy_export_picker_tests.rs", 186, "PathBuf", "from", "assert_eq!(exported, Some(PathBuf::from(filename)));");
  ("src/chatwidget/tests/exec_flow.rs", 1610, "PathBuf", "from", "PathBuf::from(\"README.md\"),");
  ("src/chatwidget/tests/exec_flow.rs", 1736, "PathBuf", "from", "PathBuf::from(\"foo.txt\"),");
  ("src/chatwidget/tests/exec_flow.rs", 1759, "PathBuf", "from", "PathBuf::from(\"foo.txt\"),");
  ("src/chatwidget/tests/exec_flow.rs", 1791, "PathBuf", "from", "PathBuf::from(\"foo.txt\"),");
  ("src/chatwidget/tests/exec_flow.rs", 1816, "PathBuf", "from", "PathBuf::from(\"foo.txt\"),");
  ("src/chatwidget/tests/exec_flow.rs", 1839, "PathBuf", "from", "PathBuf::from(\"foo.txt\"),");
  ("src/chatwidget/tests/exec_flow.rs", 1861, "PathBuf", "from", "PathBuf::from(\"foo.txt\"),");
  ("src/chatwidget/tests/exec_flow.rs", 1888, "PathBuf", "from", "PathBuf::from(\"foo.txt\"),");
  ("src/chatwidget/tests/exec_flow.rs", 1910, "PathBuf", "from", "PathBuf::from(\"file.rs\"),");
  ("src/chatwidget/tests/exec_flow.rs", 1956, "PathBuf", "from", "PathBuf::from(\"pkg.rs\"),");
  ("src/chatwidget/tests/exec_flow.rs", 2003, "PathBuf", "from", "PathBuf::from(\"pkg.rs\"),");
  ("src/chatwidget/tests/exec_flow.rs", 2009, "PathBuf", "from", "PathBuf::from(\"pkg.rs\"),");
  ("src/chatwidget/tests/exec_flow.rs", 2033, "PathBuf", "from", "PathBuf::from(\"a.rs\"),");
  ("src/chatwidget/tests/exec_flow.rs", 2087, "PathBuf", "from", "PathBuf::from(\"README.md\"),");
  ("src/chatwidget/tests/helpers.rs", 33, "PathBuf", "from", "config.cwd = PathBuf::from(test_path_display(\"/tmp/project\")).abs();");
  ("src/chatwidget/tests/helpers.rs", 40, "PathBuf", "from", "PathBuf::from(test_path_display(\"/tmp/project\"))");
  ("src/chatwidget/tests/helpers.rs", 1803, "PathBuf", "from", "source_path: PathBuf::from(test_path_display(\"/tmp/hooks.json\"))");
  ("src/chatwidget/tests/history_replay.rs", 623, "PathBuf", "from", "let local_images = vec![PathBuf::from(\"/tmp/replay.png\")];");
  ("src/chatwidget/tests/history_replay.rs", 1051, "PathBuf", "from", "let local_images = [PathBuf::from(\"/tmp/replay-local-only.png\")];");
  ("src/chatwidget/tests/permissions.rs", 1264, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/chatwidget/tests/permissions.rs", 1718, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/chatwidget/tests/permissions.rs", 1776, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/chatwidget/tests/questions_tests.rs", 122, "PathBuf", "from", "path: PathBuf::from(skill.path.as_str())");
  ("src/chatwidget/tests/questions_tests.rs", 161, "Path", "Send", "for path in [Path::Send, Path::Complete, Path::Recall] {");
  ("src/chatwidget/tests/questions_tests.rs", 161, "Path", "Complete", "for path in [Path::Send, Path::Complete, Path::Recall] {");
  ("src/chatwidget/tests/questions_tests.rs", 161, "Path", "Recall", "for path in [Path::Send, Path::Complete, Path::Recall] {");
  ("src/chatwidget/tests/questions_tests.rs", 184, "Path", "Send", "Path::Send => {}");
  ("src/chatwidget/tests/questions_tests.rs", 185, "Path", "Complete", "Path::Complete => {");
  ("src/chatwidget/tests/questions_tests.rs", 190, "Path", "Recall", "Path::Recall => {");
  ("src/chatwidget/tests/questions_tests.rs", 196, "Path", "Recall", "if matches!(path, Path::Recall) {");
  ("src/chatwidget/tests/questions_tests.rs", 659, "PathBuf", "from", "vec![PathBuf::from(\"/tmp/image.png\")],");
  ("src/chatwidget/tests/review_mode.rs", 17, "PathBuf", "from", "let first_images = [PathBuf::from(\"/tmp/first.png\")];");
  ("src/chatwidget/tests/review_mode.rs", 25, "PathBuf", "from", "let second_images = [PathBuf::from(\"/tmp/second.png\")];");
  ("src/chatwidget/tests/review_mode.rs", 33, "PathBuf", "from", "let existing_images = vec![PathBuf::from(\"/tmp/existing.png\")];");
  ("src/chatwidget/tests/review_mode.rs", 1172, "PathBuf", "from", ".attach_images([PathBuf::from(\"/tmp/preview.png\")]);");
  ("src/chatwidget/tests/review_mode.rs", 1194, "PathBuf", "from", "assert_eq!(vec![PathBuf::from(\"/tmp/preview.png\")], images);");
  ("src/chatwidget/tests/slash_commands.rs", 1262, "PathBuf", "from", "let local_image = PathBuf::from(\"/tmp/goal-menu-local.png\");");
  ("src/chatwidget/tests/slash_commands.rs", 1505, "PathBuf", "from", "let local_image = PathBuf::from(\"/tmp/current-draft-local.png\");");
  ("src/chatwidget/tests/slash_commands.rs", 1610, "PathBuf", "from", "path: PathBuf::from(\"/tmp/first.png\"),");
  ("src/chatwidget/tests/slash_commands.rs", 1623, "PathBuf", "from", "path: PathBuf::from(\"/tmp/second.png\"),");
  ("src/chatwidget/tests/slash_commands.rs", 4270, "Path", "new", "if actual == thread_id && requested_cwd == std::path::Path::new(expected)");
  ("src/chatwidget/tests/slash_commands.rs", 4345, "PathBuf", "from", "let rollout_path = PathBuf::from(\"/tmp/codex-test-rollout.jsonl\");");
  ("src/chatwidget/tests/status_and_layout.rs", 6111, "PathBuf", "from", "source_path: PathBuf::from(test_path_display(\"/tmp/hooks.json\"))");
  ("src/chatwidget/tests/status_and_layout.rs", 6136, "PathBuf", "from", "source_path: PathBuf::from(test_path_display(\"/tmp/hooks.json\"))");
  ("src/chatwidget/tests/status_and_layout.rs", 6806, "PathBuf", "from", "source_path: PathBuf::from(test_path_display(\"/tmp/hooks.json\"))");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 147, "PathBuf", "from", "root: PathBuf::from(\"/repo/worktree\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 148, "PathBuf", "from", "cwd: PathBuf::from(\"/repo/worktree\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 205, "PathBuf", "from", "chat.confirm_managed_worktree_removal(request.clone(), PathBuf::from(\"/repo/worktree\"));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 212, "PathBuf", "from", "chat.confirm_managed_worktree_removal(request, PathBuf::from(\"/repo/worktree\"));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 222, "Path", "new", "assert_matches!(chat.managed_worktree_action(&selected, action), Some(AppEvent::RemoveManagedWorktree { root, .. }) if root.as_path() == std::path::Path::new(\"/repo/worktree\"));");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 253, "PathBuf", "from", "root: PathBuf::from(\"/repo/archived\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 254, "PathBuf", "from", "cwd: PathBuf::from(\"/repo/archived\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 262, "PathBuf", "from", "root: PathBuf::from(\"/repo/missing\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 263, "PathBuf", "from", "cwd: PathBuf::from(\"/repo/missing\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 267, "PathBuf", "from", "root: PathBuf::from(\"/repo/empty\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 268, "PathBuf", "from", "cwd: PathBuf::from(\"/repo/empty\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 281, "PathBuf", "from", "root: PathBuf::from(\"/repo/archived\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 282, "PathBuf", "from", "cwd: PathBuf::from(\"/repo/archived\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 311, "PathBuf", "from", "root: PathBuf::from(\"/repo/\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e\"),");
  ("src/chatwidget/tests/worktree_picker_tests.rs", 312, "PathBuf", "from", "cwd: PathBuf::from(\"/repo/\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e/src\"),");
  ("src/chatwidget/transcript_export.rs", 198, "PathBuf", "from", "destination: TranscriptExportDestination::File(PathBuf::from(filename)),");
  ("src/chatwidget/working_directory.rs", 70, "PathBuf", "from", "requested_cwd: PathBuf::from(path),");
  ("src/clipboard_copy/wsl_tests.rs", 42, "Path", "new", "Some(std::path::Path::new(\"/usr/bin/true\")),");
  ("src/clipboard_copy/wsl_tests.rs", 52, "Path", "new", "Some(std::path::Path::new(\"/usr/bin/true\")),");
  ("src/clipboard_paste/wsl_image_tests.rs", 36, "Path", "new", "assert!(!std::path::Path::new(&format!(\"/proc/{pid}\")).exists());");
  ("src/clipboard_paste.rs", 61, "Path", "new", ".map(|file| self.register(file, Path::new(\"image.png\")))");
  ("src/clipboard_paste.rs", 317, "Path", "new", ".map(|name| crate::command_output::wsl_command(Path::new(name)));");
  ("src/clipboard_paste.rs", 326, "Path", "new", "let mut command = crate::command_output::wsl_command(Path::new(\"/bin/sh\"));");
  ("src/clipboard_paste.rs", 425, "PathBuf", "from", "Some(PathBuf::from(path))");
  ("src/clipboard_paste.rs", 446, "Path", "new", "convert_windows_path(input, Path::new(\"/bin/wslpath\"), || {");
  ("src/clipboard_paste.rs", 489, "Path", "new", "let path = Path::new(OsStr::from_bytes(output.strip_suffix(b\"\\n\")?));");
  ("src/clipboard_paste.rs", 506, "PathBuf", "from", "let mut path = PathBuf::from(&mount_point);");
  ("src/clipboard_paste.rs", 511, "Path", "new", "if path == Path::new(&mount_point) {");
  ("src/clipboard_paste.rs", 567, "PathBuf", "from", "assert_eq!(result, PathBuf::from(\"/tmp/example.png\"));");
  ("src/clipboard_paste.rs", 574, "PathBuf", "from", "assert_eq!(result, PathBuf::from(\"/home/user/My File.png\"));");
  ("src/clipboard_paste.rs", 581, "PathBuf", "from", "assert_eq!(result, PathBuf::from(\"/home/user/My File.png\"));");
  ("src/clipboard_paste.rs", 588, "PathBuf", "from", "assert_eq!(result, PathBuf::from(\"/home/user/My File.png\"));");
  ("src/clipboard_paste.rs", 602, "Path", "new", "pasted_image_format(Path::new(\"/a/b/c.PNG\")),");
  ("src/clipboard_paste.rs", 606, "Path", "new", "pasted_image_format(Path::new(\"/a/b/c.jpg\")),");
  ("src/clipboard_paste.rs", 610, "Path", "new", "pasted_image_format(Path::new(\"/a/b/c.JPEG\")),");
  ("src/clipboard_paste.rs", 614, "Path", "new", "pasted_image_format(Path::new(\"/a/b/c\")),");
  ("src/clipboard_paste.rs", 618, "Path", "new", "pasted_image_format(Path::new(\"/a/b/c.webp\")),");
  ("src/clipboard_paste.rs", 626, "PathBuf", "from", "let expected = Some(PathBuf::from(unquoted));");
  ("src/clipboard_paste.rs", 641, "PathBuf", "from", "PathBuf::from(std::ffi::OsString::from_vec(output.stdout))");
  ("src/clipboard_paste.rs", 668, "PathBuf", "from", "Some(PathBuf::from(\"/mnt/c/Users/Alice/My File.jpeg\"))");
  ("src/clipboard_paste.rs", 690, "PathBuf", "from", "PathBuf::from(r\"\\\\\\\\server\\\\share\\\\folder\\\\file.jpg\")");
  ("src/clipboard_paste.rs", 697, "Path", "new", "pasted_image_format(Path::new(r\"C:\\\\a\\\\b\\\\c.PNG\")),");
  ("src/clipboard_paste.rs", 701, "Path", "new", "pasted_image_format(Path::new(r\"C:\\\\a\\\\b\\\\c.jpeg\")),");
  ("src/clipboard_paste.rs", 705, "Path", "new", "pasted_image_format(Path::new(r\"C:\\\\a\\\\b\\\\noext\")),");
  ("src/config_update.rs", 359, "Path", "new", "normalized_project_trust_keys(Path::new(&cwd))");
  ("src/config_update.rs", 444, "PathBuf", "from", "let mut display_target = PathBuf::from(trust_target);");
  ("src/config_update.rs", 460, "Path", "new", "&& (root.as_path() != Path::new(&cwd)");
  ("src/config_update.rs", 473, "PathBuf", "from", "cwd: PathBuf::from(&cwd),");
  ("src/config_update_tests.rs", 23, "Path", "new", "trusted_project_edit(Path::new(\"/workspace/team.project\")),");
  ("src/config_update_tests.rs", 99, "PathBuf", "from", "trust_target: PathBuf::from(project_trust_key(&project_root)),");
  ("src/config_update_tests.rs", 216, "PathBuf", "from", "let canonical_project_cwd = PathBuf::from(project_trust_key(&project_root)).join(\"nested\");");
  ("src/config_update_tests.rs", 227, "PathBuf", "from", "trust_target: PathBuf::from(project_trust_key(&project_root)),");
  ("src/config_update_tests.rs", 293, "PathBuf", "from", "trust_target: PathBuf::from(project_trust_key(&project_root)),");
  ("src/cwd_prompt.rs", 519, "Path", "new", "let current_cwd = Path::new(\"/Users/example/current\");");
  ("src/cwd_prompt.rs", 520, "Path", "new", "let session_cwd = Path::new(\"/Users/example/session\");");
  ("src/cwd_prompt.rs", 521, "Path", "new", "let remembered_current_cwd = Path::new(\"/Users/example/launched\");");
  ("src/debug_config.rs", 1429, "PathBuf", "from", "std::path::PathBuf::from(r\"C:\\enterprise\\hooks\")");
  ("src/debug_config.rs", 1431, "PathBuf", "from", "std::path::PathBuf::from(\"/enterprise/hooks\")");
  ("src/debug_config.rs", 1433, "PathBuf", "from", "windows_managed_dir: Some(std::path::PathBuf::from(r\"C:\\enterprise\\hooks\")),");
  ("src/diff_render.rs", 488, "Path", "new", ".unwrap_or_else(|| Path::new(&r.change.path));");
  ("src/diff_render.rs", 775, "PathBuf", "from_iter", ".map(|p| PathBuf::from_iter([Path::new(\"~\"), p.as_path()]))");
  ("src/diff_render.rs", 775, "Path", "new", ".map(|p| PathBuf::from_iter([Path::new(\"~\"), p.as_path()]))");
  ("src/diff_render.rs", 1384, "PathBuf", "from", "render_patch(changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 80)");
  ("src/diff_render.rs", 1446, "PathBuf", "from", "PathBuf::from(\"src/lib.rs\"),");
  ("src/diff_render.rs", 1457, "PathBuf", "from", "PathBuf::from(\"scripts/calc.txt\"),");
  ("src/diff_render.rs", 1460, "PathBuf", "from", "move_path: Some(PathBuf::from(\"scripts/calc.py\")),");
  ("src/diff_render.rs", 1465, "PathBuf", "from", "PathBuf::from(\"assets/banner.txt\"),");
  ("src/diff_render.rs", 1471, "PathBuf", "from", "PathBuf::from(\"examples/new_sample.rs\"),");
  ("src/diff_render.rs", 1479, "PathBuf", "from", "PathBuf::from(\"tmp/obsolete.log\"),");
  ("src/diff_render.rs", 1485, "PathBuf", "from", "PathBuf::from(\"legacy/old_script.py\"),");
  ("src/diff_render.rs", 1497, "PathBuf", "from", "&PathBuf::from(\"/\"),");
  ("src/diff_render.rs", 1506, "PathBuf", "from", "PathBuf::from(r\"C:\\workspace\\codex\")");
  ("src/diff_render.rs", 1508, "PathBuf", "from", "PathBuf::from(\"/workspace/codex\")");
  ("src/diff_render.rs", 1516, "PathBuf", "from", "PathBuf::from(\"tui\")");
  ("src/diff_render.rs", 1555, "PathBuf", "from", "PathBuf::from(\"example.txt\"),");
  ("src/diff_render.rs", 1580, "PathBuf", "from", "PathBuf::from(\"old_name.rs\"),");
  ("src/diff_render.rs", 1583, "PathBuf", "from", "move_path: Some(PathBuf::from(\"new_name.rs\")),");
  ("src/diff_render.rs", 1605, "PathBuf", "from", "PathBuf::from(\"a.txt\"),");
  ("src/diff_render.rs", 1614, "PathBuf", "from", "PathBuf::from(\"b.txt\"),");
  ("src/diff_render.rs", 1634, "PathBuf", "from", "PathBuf::from(\"new_file.txt\"),");
  ("src/diff_render.rs", 1649, "PathBuf", "from", "let narrow = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 3);");
  ("src/diff_render.rs", 1660, "PathBuf", "from", "PathBuf::from(\"tmp_delete_example.txt\"),");
  ("src/diff_render.rs", 1684, "PathBuf", "from", "PathBuf::from(\"long_example.txt\"),");
  ("src/diff_render.rs", 1691, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 72);");
  ("src/diff_render.rs", 1712, "PathBuf", "from", "PathBuf::from(\"wrap_demo.txt\"),");
  ("src/diff_render.rs", 1719, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 28);");
  ("src/diff_render.rs", 1739, "PathBuf", "from", "PathBuf::from(\"hundreds.txt\"),");
  ("src/diff_render.rs", 1746, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 80);");
  ("src/diff_render.rs", 1752, "PathBuf", "from", "let cwd = std::env::current_dir().unwrap_or_else(|_| PathBuf::from(\"/\"));");
  ("src/diff_render.rs", 2178, "PathBuf", "from", "PathBuf::from(\"highlight_add.rs\"),");
  ("src/diff_render.rs", 2184, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 80);");
  ("src/diff_render.rs", 2215, "PathBuf", "from", "PathBuf::from(format!(\"math.{extension}\")),");
  ("src/diff_render.rs", 2223, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 80);");
  ("src/diff_render.rs", 2247, "PathBuf", "from", "PathBuf::from(\"math.unknown-extension\"),");
  ("src/diff_render.rs", 2253, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 80);");
  ("src/diff_render.rs", 2271, "PathBuf", "from", "PathBuf::from(\"highlight_delete.py\"),");
  ("src/diff_render.rs", 2277, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 80);");
  ("src/diff_render.rs", 2294, "Path", "new", "assert!(detect_lang_for_path(Path::new(\"foo.rs\")).is_some());");
  ("src/diff_render.rs", 2295, "Path", "new", "assert!(detect_lang_for_path(Path::new(\"bar.py\")).is_some());");
  ("src/diff_render.rs", 2296, "Path", "new", "assert!(detect_lang_for_path(Path::new(\"app.tsx\")).is_some());");
  ("src/diff_render.rs", 2299, "Path", "new", "assert!(detect_lang_for_path(Path::new(\"Makefile\")).is_none());");
  ("src/diff_render.rs", 2300, "Path", "new", "assert!(detect_lang_for_path(Path::new(\"randomfile\")).is_none());");
  ("src/diff_render.rs", 2441, "PathBuf", "from", "PathBuf::from(\"huge.rs\"),");
  ("src/diff_render.rs", 2450, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 80);");
  ("src/diff_render.rs", 2484, "Path", "new", "let cwd = Path::new(\"/work\");");
  ("src/diff_render.rs", 2509, "PathBuf", "from", "PathBuf::from(\"foo.xyzzy\"),");
  ("src/diff_render.rs", 2512, "PathBuf", "from", "move_path: Some(PathBuf::from(\"foo.rs\")),");
  ("src/diff_render.rs", 2516, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 80);");
  ("src/diff_render.rs", 2544, "PathBuf", "from", "PathBuf::from(\"demo.rs\"),");
  ("src/diff_render.rs", 2563, "PathBuf", "from", "let lines = render_patch(&changes, &PathBuf::from(\"/\"), /*wrap_cols*/ 120);");
  ("src/diff_render.rs", 2577, "Path", "new", "Path::new(\"/\"),");
  ("src/exec_cell/transcript_tests.rs", 40, "Path", "new", "Path::new(\".\"),");
  ("src/exec_cell/transcript_tests.rs", 70, "Path", "new", "Path::new(\".\"),");
  ("src/external_agent_config_migration/flow_tests.rs", 86, "PathBuf", "from", "path: PathBuf::from(\"/sessions/alpha.jsonl\"),");
  ("src/external_agent_config_migration/flow_tests.rs", 87, "PathBuf", "from", "cwd: PathBuf::from(\"/workspace/project\"),");
  ("src/external_agent_config_migration/flow_tests.rs", 91, "PathBuf", "from", "path: PathBuf::from(\"/sessions/beta.jsonl\"),");
  ("src/external_agent_config_migration/flow_tests.rs", 92, "PathBuf", "from", "cwd: PathBuf::from(\"/workspace/project\"),");
  ("src/external_agent_config_migration/flow_tests.rs", 96, "PathBuf", "from", "path: PathBuf::from(\"/sessions/gamma.jsonl\"),");
  ("src/external_agent_config_migration/flow_tests.rs", 97, "PathBuf", "from", "cwd: PathBuf::from(\"/workspace/project\"),");
  ("src/external_agent_config_migration/flow_tests.rs", 169, "PathBuf", "from", "cwd: Some(PathBuf::from(\"/workspace/project\")),");
  ("src/external_agent_config_migration/mod.rs", 220, "Path", "new", "display_path_for(std::path::Path::new(left), cwd),");
  ("src/external_agent_config_migration/mod.rs", 222, "Path", "new", "display_path_for(std::path::Path::new(right), cwd)");
  ("src/external_agent_config_migration/mod.rs", 243, "Path", "new", "display_path_for(std::path::Path::new(source), cwd)");
  ("src/external_agent_config_migration/mod.rs", 763, "PathBuf", "from", "PathBuf::from(r\"C:\\workspace\\project\")");
  ("src/external_agent_config_migration/mod.rs", 768, "PathBuf", "from", "PathBuf::from(\"/workspace/project\")");
  ("src/external_agent_config_migration/mod.rs", 792, "PathBuf", "from", "path: PathBuf::from(\"/Users/alex/.claude/projects/project/session.jsonl\"),");
  ("src/external_editor.rs", 36, "PathBuf", "from", "which::which(program).unwrap_or_else(|_| std::path::PathBuf::from(program))");
  ("src/external_editor.rs", 82, "PathBuf", "from", ".map(PathBuf::from)");
  ("src/get_git_diff.rs", 432, "PathBuf", "from", "let cwd = PathBuf::from(\"/workspace\");");
  ("src/get_git_diff.rs", 457, "Path", "new", "let error = get_git_diff(&runner, Path::new(\"/linked\"), Some(\":workspace\"))");
  ("src/get_git_diff.rs", 468, "PathBuf", "from", "let cwd = PathBuf::from(\"/workspace\");");
  ("src/get_git_diff.rs", 576, "PathBuf", "from", "let cwd = PathBuf::from(\"/workspace\");");
  ("src/get_git_diff.rs", 676, "PathBuf", "from", "let cwd = PathBuf::from(\"/workspace\");");
  ("src/get_git_diff.rs", 737, "PathBuf", "from", "let cwd = PathBuf::from(\"/workspace\");");
  ("src/git_action_directives.rs", 119, "Path", "new", "let file_path = Path::new(file);");
  ("src/git_action_directives.rs", 218, "Path", "new", "Path::new(\"/repo\"),");
  ("src/git_action_directives.rs", 245, "Path", "new", "let parsed = parse_assistant_markdown(\"Done ::git-push{cwd=\\\"/repo\\\"}\", Path::new(\"/repo\"));");
  ("src/git_action_directives.rs", 253, "Path", "new", "let cwd = Path::new(\"/repo\");");
  ("src/git_action_directives.rs", 279, "Path", "new", "Path::new(\"/repo\"),");
  ("src/git_action_directives.rs", 294, "Path", "new", "let parsed = parse_assistant_markdown(markdown, Path::new(\"/repo\"));");
  ("src/git_action_directives.rs", 303, "Path", "new", "Path::new(\"/repo\"),");
  ("src/history_cell/messages_tests.rs", 111, "PathBuf", "from", "vec![PathBuf::from(\"fixture.png\")],");
  ("src/history_cell/messages_tests.rs", 129, "PathBuf", "from", "vec![PathBuf::from(\"one.png\"), PathBuf::from(\"two.png\")],");
  ("src/history_cell/messages_tests.rs", 129, "PathBuf", "from", "vec![PathBuf::from(\"one.png\"), PathBuf::from(\"two.png\")],");
  ("src/history_cell/messages_tests.rs", 271, "Path", "new", "let cell = AgentMarkdownCell::new(\"finalized **markdown**\".to_string(), Path::new(\"/tmp\"));");
  ("src/history_cell/messages_tests.rs", 304, "Path", "new", "let cell = AgentMarkdownCell::new(\"finalized **markdown**\".to_string(), Path::new(\"/tmp\"));");
  ("src/history_cell/messages_tests.rs", 327, "Path", "new", "let cell = AgentMarkdownCell::new(source.to_string(), Path::new(\"/tmp\"));");
  ("src/history_cell/messages_tests.rs", 345, "Path", "new", "let cell = AgentMarkdownCell::new(markdown.to_string(), Path::new(\"/tmp\"));");
  ("src/history_cell/patches_tests.rs", 13, "PathBuf", "from", "PathBuf::from(\"new.txt\"),");
  ("src/history_cell/patches_tests.rs", 19, "PathBuf", "from", "PathBuf::from(\"existing.txt\"),");
  ("src/history_cell/patches_tests.rs", 28, "Path", "new", "Path::new(\".\"),");
  ("src/history_cell/patches_tests.rs", 116, "Path", "new", "Path::new(\"/C:/a.md\")");
  ("src/history_cell/plans_tests.rs", 6, "Path", "new", "let cell = new_proposed_plan(\"1. Inspect **markdown**\".to_string(), Path::new(\"/tmp\"));");
  ("src/history_cell/tests.rs", 594, "PathBuf", "new", "rollout_path: Some(PathBuf::new()),");
  ("src/history_cell/tests.rs", 1725, "PathBuf", "from", "PathBuf::from(\"project\"),");
  ("src/history_cell/tests.rs", 1760, "PathBuf", "from", "PathBuf::from(\"\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f-project\"),");
  ("src/ide_context/ipc.rs", 195, "PathBuf", "from", "PathBuf::from(r\"\\\\.\\pipe\\codex-ipc\")");
  ("src/ide_context/ipc.rs", 200, "PathBuf", "new", "PathBuf::new()");
  ("src/ide_context/ipc.rs", 946, "Path", "new", "Path::new(\"/repo\"),");
  ("src/ide_context/ipc.rs", 963, "Path", "new", "let codex_home = Path::new(\"/home/test/.codex\");");
  ("src/ide_context/ipc.rs", 1066, "Path", "new", "Path::new(\"/repo\"),");
  ("src/ide_context/ipc.rs", 1093, "Path", "new", "Path::new(\"/repo\"),");
  ("src/ide_context/prompt.rs", 160, "PathBuf", "from", "path: std::path::PathBuf::from(\"route/SKILL.md\"),");
  ("src/ide_context/prompt.rs", 251, "PathBuf", "from", "path: PathBuf::from(\"/tmp/screenshot.png\"),");
  ("src/ide_context/prompt.rs", 275, "PathBuf", "from", "path: PathBuf::from(\"/tmp/screenshot.png\"),");
  ("src/ide_context/windows_pipe_tests.rs", 20, "PathBuf", "from", "let pipe_path = PathBuf::from(format!(");
  ("src/inline_visualization.rs", 130, "Path", "new", "let path = Path::new(file);");
  ("src/inline_visualization.rs", 168, "PathBuf", "from", "Some(PathBuf::from(created_at.format(\"%Y/%m/%d\").to_string()).join(thread_id))");
  ("src/inline_visualization.rs", 337, "Path", "new", "let name = Path::new(file)");
  ("src/inline_visualization.rs", 379, "Path", "new", "Path::new(path)");
  ("src/inline_visualization_tests.rs", 264, "Path", "file_name", "viewer_path.parent().and_then(Path::file_name),");
  ("src/inline_visualization_tests.rs", 397, "Path", "new", "Path::new(\"/workspace\"),");
  ("src/inline_visualization_tests.rs", 487, "Path", "new", "Path::new(\"/workspace\"),");
  ("src/inline_visualization_tests.rs", 507, "Path", "new", "Path::new(\"/workspace\"),");
  ("src/inline_visualization_tests.rs", 564, "Path", "new", "Path::new(\"/workspace\"),");
  ("src/inline_visualization_tests.rs", 583, "Path", "new", "Path::new(\"/workspace\"),");
  ("src/insert_history.rs", 612, "Path", "new", "let reply = AgentMarkdownCell::new(\"\xd7\x90\xe2\x89\x85\xd7\x90\xd7\x90\xd7\x90\".into(), std::path::Path::new(\".\"));");
  ("src/insert_history.rs", 1383, "Path", "new", ".with_async_replies(vec![reply], std::path::Path::new(\".\"))");
  ("src/insert_history.rs", 1411, "Path", "new", "let cwd = std::path::Path::new(\".\");");
  ("src/lib_tests.rs", 628, "Path", "to_path_buf", "cwd: cwd_override.map(Path::to_path_buf),");
  ("src/lib_tests.rs", 729, "Path", "new", "Some(Path::new(\"/remote-only/project\")),");
  ("src/lib_tests.rs", 1118, "Path", "new", "let cwd = Path::new(\"repo/on/server\");");
  ("src/lib_tests.rs", 1139, "Path", "new", "let remote_cwd = Path::new(\"repo/on/server\");");
  ("src/lib_tests.rs", 1328, "Path", "new", "Path::new(r\"C:\\definitely\\not\\local\\to\\this\\test\")");
  ("src/lib_tests.rs", 1330, "Path", "new", "Path::new(\"/definitely/not/local/to/this/test\")");
  ("src/lib_tests.rs", 1428, "Path", "new", "Path::new(r\"C:\\definitely\\not\\local\\to\\this\\test\")");
  ("src/lib_tests.rs", 1430, "Path", "new", "Path::new(\"/definitely/not/local/to/this/test\")");
  ("src/managed_worktree_model_tests.rs", 180, "PathBuf", "from", "let root = PathBuf::from(created[\"worktree\"][\"root\"].as_str().unwrap());");
  ("src/managed_worktree_tools.rs", 214, "PathBuf", "from", "let source_cwd = PathBuf::from(environments[0].cwd.as_str());");
  ("src/managed_worktree_tools_tests.rs", 228, "PathBuf", "from", "let checkout = PathBuf::from(created[\"worktree\"][\"root\"].as_str().unwrap());");
  ("src/markdown_copy_tests.rs", 91, "Path", "new", "Some(Path::new(\"/\")),");
  ("src/markdown_render/file_citations_tests.rs", 90, "Path", "new", "(Path::new(\"C:/repo\"), \"file:///C:/repo/\"),");
  ("src/markdown_render/file_citations_tests.rs", 91, "Path", "new", "(Path::new(\"C:/repo\"), \"file://localhost/C:/repo/\"),");
  ("src/markdown_render/local_links.rs", 135, "Path", "new", "let path = Path::new(&link.path);");
  ("src/markdown_render/local_links.rs", 141, "Path", "new", "let resolved = cwd.unwrap_or_else(|| Path::new(\"\")).join(path);");
  ("src/markdown_render.rs", 718, "Path", "to_path_buf", "cwd: cwd.map(Path::to_path_buf),");
  ("src/markdown_render_tests.rs", 1229, "Path", "new", "Path::new(\"/Users/example/code/codex\"),");
  ("src/markdown_render_tests.rs", 1247, "Path", "new", "Path::new(\"/home/dev-user/code/openai\"),");
  ("src/markdown_render_tests.rs", 1288, "Path", "new", "let text = render_markdown_text_for_cwd(markdown, Path::new(\"/home/alice/project\"));");
  ("src/markdown_render_tests.rs", 1338, "Path", "new", "let text = render_markdown_text_for_cwd(markdown, Path::new(\"/repo\"));");
  ("src/markdown_render_tests.rs", 1351, "Path", "new", "Path::new(\"/Users/example/code/codex\"),");
  ("src/markdown_render_tests.rs", 1369, "Path", "new", "Path::new(\"/repo\"),");
  ("src/markdown_render_tests.rs", 1378, "Path", "new", "Path::new(\"/repo\"),");
  ("src/markdown_render_tests.rs", 1386, "Path", "new", "render_markdown_text_for_cwd(\"[other/src/lib.rs](/repo/src/lib.rs)\", Path::new(\"/repo\"));");
  ("src/markdown_render_tests.rs", 1412, "Path", "new", "let text = render_markdown_text_for_cwd(&markdown, Path::new(\"/repo\"));");
  ("src/markdown_render_tests.rs", 1427, "Path", "new", "Path::new(\"/Users/example/code/codex/codex-rs/tui\"),");
  ("src/markdown_render_tests.rs", 1455, "Path", "new", "Path::new(cwd),");
  ("src/markdown_render_tests.rs", 1472, "Path", "new", "Path::new(\"/Users/example/code/codex\"),");
  ("src/markdown_render_tests.rs", 1512, "Path", "new", "let text = render_markdown_text_for_cwd(markdown, Path::new(\"/tmp/codex-link-repro\"));");
  ("src/markdown_render_tests.rs", 1521, "Path", "new", "Some(Path::new(\"/Users/example/code/codex\")),");
  ("src/markdown_render_tests.rs", 1548, "Path", "new", "Some(Path::new(\"/Users/example/code/codex\")),");
  ("src/markdown_render_tests.rs", 1571, "Path", "new", "Some(Path::new(\"/Users/example/code/codex\")),");
  ("src/markdown_render_tests.rs", 2224, "Path", "new", "Some(Path::new(\"/Users/example/code/codex\")),");
  ("src/onboarding/directory_trust.rs", 62, "Path", "to_path_buf", ".map(Path::to_path_buf)");
  ("src/onboarding/directory_trust.rs", 102, "Path", "new", "let remote_trust_key = (connected || project.trust_target != Path::new(&project.trust_key))");
  ("src/onboarding/onboarding_screen.rs", 1133, "PathBuf", "from", "cwd: PathBuf::from(\"/workspace/project\"),");
  ("src/onboarding/onboarding_screen.rs", 1134, "PathBuf", "from", "trust_target: PathBuf::from(\"/workspace/project\"),");
  ("src/onboarding/onboarding_screen.rs", 1200, "PathBuf", "from", "cwd: PathBuf::from(\"/workspace/project\"),");
  ("src/onboarding/onboarding_screen.rs", 1201, "PathBuf", "from", "trust_target: PathBuf::from(\"/workspace/project\"),");
  ("src/onboarding/onboarding_screen.rs", 1231, "PathBuf", "from", "cwd: PathBuf::from(\"/workspace/project\"),");
  ("src/onboarding/onboarding_screen.rs", 1232, "PathBuf", "from", "trust_target: PathBuf::from(\"/workspace/project\"),");
  ("src/onboarding/trust_directory.rs", 297, "PathBuf", "from", "cwd: PathBuf::from(\"/workspace/project\"),");
  ("src/onboarding/trust_directory.rs", 298, "PathBuf", "from", "trust_target: PathBuf::from(\"/workspace/project\"),");
  ("src/onboarding/trust_directory.rs", 313, "PathBuf", "from", "cwd: PathBuf::from(\".\"),");
  ("src/onboarding/trust_directory.rs", 314, "PathBuf", "from", "trust_target: PathBuf::from(\".\"),");
  ("src/onboarding/trust_directory.rs", 360, "PathBuf", "from", "widget.cwd = PathBuf::from(r\"C:\\Example\\Project\");");
  ("src/onboarding/trust_directory.rs", 413, "PathBuf", "from", "cwd: PathBuf::from(\"/srv/remote/project/nested\"),");
  ("src/onboarding/trust_directory.rs", 414, "PathBuf", "from", "trust_target: PathBuf::from(\"/srv/remote/project\"),");
  ("src/onboarding/trust_directory.rs", 478, "PathBuf", "from", "cwd: PathBuf::from(\"/workspace/project/long-nested-folder\"),");
  ("src/pager_overlay/transcript_tests.rs", 107, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/pager_overlay/transcript_tests.rs", 753, "Path", "new", "std::path::Path::new(\"/tmp\"),");
  ("src/pager_overlay/transcript_tests.rs", 804, "PathBuf", "from", "std::path::PathBuf::from(\"/project\"),");
  ("src/pager_overlay/transcript_tests.rs", 846, "Path", "new", "history_cell::AgentMarkdownCell::new(destination.to_string(), std::path::Path::new(\"/tmp\"));");
  ("src/pager_overlay/transcript_tests.rs", 1044, "Path", "new", "let cwd = std::path::Path::new(\"/workspace\");");
  ("src/permission_discovery_tests.rs", 49, "Path", "new", "let thread_cwd = (case == \"thread\").then_some(std::path::Path::new(\"/thread\"));");
  ("src/permission_discovery_tests.rs", 118, "PathBuf", "from", ".with_remote_cwd_override(remote_cwd.map(std::path::PathBuf::from));");
  ("src/pets/ambient.rs", 482, "PathBuf", "from", "spritesheet_path: PathBuf::from(\"spritesheet.webp\"),");
  ("src/pets/ambient.rs", 492, "PathBuf", "from", ".map(|i| PathBuf::from(format!(\"frame-{i}.png\")))");
  ("src/pets/ambient.rs", 494, "PathBuf", "new", "sixel_dir: PathBuf::new(),");
  ("src/pets/ambient.rs", 587, "PathBuf", "from", "assert_eq!(pet.current_frame_path(), Some(PathBuf::from(\"frame-0.png\")));");
  ("src/pets/mod.rs", 343, "PathBuf", "new", "sixel_dir: PathBuf::new(),");
  ("src/pets/mod.rs", 374, "PathBuf", "new", "sixel_dir: PathBuf::new(),");
  ("src/pets/mod.rs", 433, "PathBuf", "new", "sixel_dir: PathBuf::new(),");
  ("src/pets/mod.rs", 535, "PathBuf", "new", "sixel_dir: PathBuf::new(),");
  ("src/pets/model.rs", 303, "Path", "new", "let path = Path::new(spritesheet_path);");
  ("src/pets/model.rs", 371, "Path", "new", "|| Path::new(value).is_absolute()");
  ("src/pets/model.rs", 380, "PathBuf", "from", "return Ok(PathBuf::from(home));");
  ("src/pets/model.rs", 382, "PathBuf", "from", "return Ok(PathBuf::from(home).join(&value[2..]));");
  ("src/pets/model.rs", 385, "PathBuf", "from", "Ok(PathBuf::from(value))");
  ("src/render/highlight.rs", 1572, "Path", "new", "assert!(validate_theme_name(Some(\"nord\"), Some(Path::new(\"/nonexistent\"))).is_none());");
  ("src/resume_picker/archive_tests.rs", 216, "PathBuf", "from", "Some(PathBuf::from(\"/tmp/project\")),");
  ("src/resume_picker/archive_tests.rs", 257, "PathBuf", "from", "(SessionStatus::Archived, Some(PathBuf::from(\"/tmp/project\")),),");
  ("src/resume_picker/sources_tests.rs", 88, "PathBuf", "from", "let cwd = PathBuf::from(\"/tmp/project\");");
  ("src/resume_picker.rs", 908, "Path", "to_path_buf", "remote_cwd_override.map(Path::to_path_buf)");
  ("src/resume_picker.rs", 4393, "PathBuf", "from", "path: Some(PathBuf::from(path)),");
  ("src/resume_picker.rs", 4476, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/a.jsonl\")),");
  ("src/resume_picker.rs", 4544, "PathBuf", "from", "state.filtered_rows[0].cwd = Some(PathBuf::from(\"/repo/linked\"));");
  ("src/resume_picker.rs", 4697, "Path", "new", "Path::new(\"/tmp/project\"),");
  ("src/resume_picker.rs", 4859, "PathBuf", "from", "row.cwd = Some(PathBuf::from(\"/tmp/saved-cwd\"));");
  ("src/resume_picker.rs", 4873, "PathBuf", "from", "updated_row.cwd = Some(PathBuf::from(\"/tmp/saved-cwd\"));");
  ("src/resume_picker.rs", 4892, "Path", "new", "})) if selected_thread_id == thread_id && cwd == Path::new(\"/tmp/saved-cwd\")");
  ("src/resume_picker.rs", 4903, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/a.jsonl\")),");
  ("src/resume_picker.rs", 4909, "PathBuf", "from", "cwd: Some(PathBuf::from(\"/tmp/codex-session-picker\")),");
  ("src/resume_picker.rs", 4967, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/a.jsonl\")),");
  ("src/resume_picker.rs", 4973, "PathBuf", "from", "cwd: Some(PathBuf::from(\"/Users/felipe.coury/code/codex\")),");
  ("src/resume_picker.rs", 5165, "PathBuf", "from", "let remote_cwd = Some(PathBuf::from(\"/srv/link-project\"));");
  ("src/resume_picker.rs", 5196, "PathBuf", "from", "cwd: Some(PathBuf::from(\"/srv/real-project\")),");
  ("src/resume_picker.rs", 5224, "PathBuf", "from", "cwd: Some(PathBuf::from(\"/srv/remote-project\")),");
  ("src/resume_picker.rs", 5250, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/a.jsonl\")),");
  ("src/resume_picker.rs", 5262, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/b.jsonl\")),");
  ("src/resume_picker.rs", 5274, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/c.jsonl\")),");
  ("src/resume_picker.rs", 6067, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/a.jsonl\")),");
  ("src/resume_picker.rs", 6586, "PathBuf", "from", "Some(PathBuf::from(\"/tmp/project\")),");
  ("src/resume_picker.rs", 6618, "PathBuf", "from", "Some(PathBuf::from(\"/tmp/project\")),");
  ("src/resume_picker.rs", 6634, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/a.jsonl\")),");
  ("src/resume_picker.rs", 6644, "PathBuf", "from", "cwd: Some(PathBuf::from(");
  ("src/resume_picker.rs", 6696, "PathBuf", "from", "Some(PathBuf::from(");
  ("src/resume_picker.rs", 6836, "PathBuf", "from", "Some(PathBuf::from(");
  ("src/resume_picker.rs", 6876, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/a.jsonl\")),");
  ("src/resume_picker.rs", 6882, "PathBuf", "from", "cwd: Some(PathBuf::from(\"/tmp/codex\")),");
  ("src/resume_picker.rs", 6949, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/a.jsonl\")),");
  ("src/resume_picker.rs", 6957, "PathBuf", "from", "cwd: Some(PathBuf::from(\"/tmp/codex\")),");
  ("src/resume_picker.rs", 7013, "PathBuf", "from", "path: Some(PathBuf::from(format!(\"/tmp/{idx}.jsonl\"))),");
  ("src/resume_picker.rs", 7068, "PathBuf", "from", "path: Some(PathBuf::from(format!(\"/tmp/{idx}.jsonl\"))),");
  ("src/resume_picker.rs", 7409, "PathBuf", "from", "Some(PathBuf::from(\"/tmp/project\")),");
  ("src/resume_picker.rs", 7417, "PathBuf", "from", "assert_eq!(guard[0].cwd_filter, Some(PathBuf::from(\"/tmp/project\")));");
  ("src/resume_picker.rs", 7428, "Path", "new", "let cwd_filter = Some(Path::new(\"/tmp/project\"));");
  ("src/resume_picker.rs", 7462, "PathBuf", "from", "Some(PathBuf::from(\"/tmp/project\")),");
  ("src/resume_picker.rs", 7480, "PathBuf", "from", "assert_eq!(guard[1].cwd_filter, Some(PathBuf::from(\"/tmp/project\")));");
  ("src/resume_picker.rs", 7762, "PathBuf", "from", "path: Some(PathBuf::from(\"/tmp/missing.jsonl\")),");
  ("src/resume_picker.rs", 8584, "Path", "new", "Some(Path::new(\"/tmp/beta.jsonl\"))");
  ("src/resume_picker_color_tests.rs", 165, "PathBuf", "from", "Some(PathBuf::from(\"/tmp/codex\")),");
  ("src/resume_picker_color_tests.rs", 179, "PathBuf", "from", "cwd: Some(PathBuf::from(\"/tmp/codex\")),");
  ("src/resume_picker_color_tests.rs", 276, "PathBuf", "from", "Some(PathBuf::from(\"/tmp/codex\")),");
  ("src/resume_picker_transcript_preview_tests.rs", 297, "Path", "new", "Path::new(\"/tmp\"),");
  ("src/session_start_tests.rs", 176, "PathBuf", "from", "path: Some(std::path::PathBuf::from(");
  ("src/sidebar_file/linux.rs", 73, "Path", "new", "watch(Path::new(&fd_path), libc::IN_ATTRIB | libc::IN_MODIFY)?;");
  ("src/sidebar_file/macos_tests.rs", 9, "Path", "new", "let safari = Path::new(\"/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app\");");
  ("src/sidebar_file/macos_tests.rs", 11, "Path", "new", "assert!(!installed_viewer(Path::new(");
  ("src/sidebar_file/windows.rs", 53, "PathBuf", "new", "let mut current = PathBuf::new();");
  ("src/sidebar_file/windows.rs", 182, "PathBuf", "from", "let windows = PathBuf::from(OsString::from_wide(&buffer[..end]));");
  ("src/sidebar_file.rs", 52, "Path", "new", "default_action(Path::new(&link.path), image_preview)");
  ("src/sidebar_file.rs", 69, "Path", "new", ".and_then(|stem| Path::new(stem).extension())");
  ("src/startup_draft.rs", 618, "PathBuf", "from", "cwd.map_or_else(|| PathBuf::from(\"loading\"), Path::to_path_buf),");
  ("src/startup_draft.rs", 618, "Path", "to_path_buf", "cwd.map_or_else(|| PathBuf::from(\"loading\"), Path::to_path_buf),");
  ("src/startup_draft_tests.rs", 217, "Path", "new", "pump.header = startup_session_header(Some(std::path::Path::new(\"workspace\")));");
  ("src/status/helpers.rs", 243, "Path", "new", "let directory = Path::new(\"workspace\").join(\"\xef\xbd\xb6\xef\xbe\x9e\").join(\"project\");");
  ("src/terminal_capabilities/primary.rs", 36, "PathBuf", "from", "|number| same_listener(PathBuf::from(wayland), number).unwrap_or(false),");
  ("src/terminal_capabilities/primary.rs", 67, "PathBuf", "from", "wayland = PathBuf::from(std::env::var_os(\"XDG_RUNTIME_DIR\")?).join(wayland);");
  ("src/terminal_hyperlinks.rs", 217, "Path", "new", "let path = Path::new(&normalized);");
  ("src/terminal_hyperlinks.rs", 1270, "Path", "new", "assert_eq!(file_url(Path::new(name)), None);");
  ("src/terminal_hyperlinks.rs", 1278, "PathBuf", "from", "let path = std::path::PathBuf::from(format!(\"/{name}/work/chart.png\"));");
  ("src/theme_picker.rs", 321, "Path", "to_path_buf", "let codex_home_owned = codex_home.map(Path::to_path_buf);");
  ("src/thread_transcript/other_items_tests.rs", 42, "PathBuf", "from", "move_path: Some(PathBuf::from(\"src/after.rs\")),");
  ("src/transcript_view/copy_mode_tests.rs", 32, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 42, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 134, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 200, "Path", "new", "Arc::new(AgentMarkdownCell::new(\"Response\".into(), Path::new(\"/\"))),");
  ("src/transcript_view/copy_mode_tests.rs", 234, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 312, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 326, "Path", "new", "let displayed = crate::git_action_directives::parse_assistant_markdown(source, Path::new(\"/\"))");
  ("src/transcript_view/copy_mode_tests.rs", 333, "Path", "new", "AgentMarkdownCell::new(displayed.clone(), Path::new(\"/\"))");
  ("src/transcript_view/copy_mode_tests.rs", 351, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 399, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 453, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 578, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 582, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 625, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 648, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 689, "Path", "new", "vec![Arc::new(AgentMarkdownCell::new(source, Path::new(\"/\")))];");
  ("src/transcript_view/copy_mode_tests.rs", 738, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 743, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_mode_tests.rs", 789, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/copy_on_select_tests.rs", 182, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/diff_source_tests.rs", 19, "PathBuf", "from", "PathBuf::from(\"test.rs\"),");
  ("src/transcript_view/diff_source_tests.rs", 26, "Path", "new", "Path::new(\"/project\"),");
  ("src/transcript_view/diff_source_tests.rs", 41, "PathBuf", "from", "PathBuf::from(\"test.rs\"),");
  ("src/transcript_view/diff_source_tests.rs", 49, "Path", "new", "Path::new(\"/project\"),");
  ("src/transcript_view/diff_source_tests.rs", 65, "PathBuf", "from", "convert_patch_changes(&HashMap::from([(PathBuf::from(\"example.txt\"), FileChange::Update {");
  ("src/transcript_view/diff_source_tests.rs", 69, "Path", "new", "Path::new(\"/project\"),");
  ("src/transcript_view/input_tests.rs", 119, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/input_tests.rs", 296, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/markdown_copy_tests.rs", 22, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/markdown_copy_tests.rs", 73, "Path", "new", "let cell = AgentMarkdownCell::new(markdown.into(), Path::new(\"/\"));");
  ("src/transcript_view/markdown_copy_tests.rs", 328, "Path", "new", ".with_async_replies(vec![reply], Path::new(\"/\"))");
  ("src/transcript_view/markdown_copy_tests.rs", 460, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/markdown_copy_tests.rs", 479, "Path", "new", "cells[0] = Arc::new(AgentMarkdownCell::new(\"replacement\".into(), Path::new(\"/\")));");
  ("src/transcript_view/markdown_copy_tests.rs", 653, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/markdown_copy_tests.rs", 691, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/markdown_element_copy_tests.rs", 201, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/search_tests.rs", 386, "Path", "new", "Path::new(\".\"),");
  ("src/transcript_view/search_tests.rs", 1223, "PathBuf", "from", "std::path::PathBuf::from(\"/project\"),");
  ("src/transcript_view/search_tests.rs", 1303, "PathBuf", "from", "std::path::PathBuf::from(\"/project\"),");
  ("src/transcript_view/select_mode_tests.rs", 42, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 462, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1208, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1231, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1295, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1313, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1351, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1368, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1407, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1429, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1465, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1524, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1785, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/select_mode_tests.rs", 1851, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/selection_tests.rs", 32, "Path", "new", "let cell = AgentMarkdownCell::new(\"A \xd7\x90\xd7\x91\xd7\x92 B\".into(), std::path::Path::new(\".\"));");
  ("src/transcript_view/selection_tests.rs", 56, "Path", "new", "let cell = AgentMarkdownCell::new(format!(\"\xd7\x93\xd7\x94\xd7\x95  \\n{text}\"), std::path::Path::new(\".\"));");
  ("src/transcript_view/selection_tests.rs", 446, "Path", "new", "std::path::Path::new(\".\"),");
  ("src/transcript_view/source_cell_tests.rs", 25, "Path", "new", "Path::new(\"/project\"),");
  ("src/transcript_view/table_copy_tests.rs", 22, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/table_copy_tests.rs", 332, "Path", "new", "Path::new(\"/\"),");
  ("src/transcript_view/text_tests.rs", 39, "Path", "new", "std::path::Path::new(\"/\"),");
  ("src/transcript_view/text_tests.rs", 369, "Path", "new", "std::path::Path::new(\".\"),");
  ("src/transcript_view/text_tests.rs", 392, "Path", "new", "std::path::Path::new(\".\"),");
  ("src/transcript_view.rs", 660, "Path", "new", "std::path::Path::new(destination),");
  ("src/transcript_view_tests.rs", 209, "Path", "new", "Path::new(\".\"),");
  ("src/transcript_view_tests.rs", 1127, "Path", "new", "std::path::Path::new(\".\"),");
  ("src/transcript_view_tests.rs", 1395, "Path", "new", "std::path::Path::new(\"/workspace\"),");
  ("src/transcript_view_tests.rs", 1550, "PathBuf", "from", "vec![PathBuf::from(\"screenshot.png\")],");
  ("src/transcript_view_tests.rs", 1749, "Path", "new", "std::path::Path::new(\".\"),");
  ("src/tui_startup_tests.rs", 203, "PathBuf", "from", "let signals = PathBuf::from(signals);");
  ("src/ui_tree/visual_fixture_tests.rs", 347, "PathBuf", "from", ".or_else(|| std::env::var_os(\"UI_TREE_REVIEW_OUTPUT\").map(PathBuf::from))");
  ("src/ui_tree/visual_fixture_tests.rs", 350, "PathBuf", "from", ".map(|dir| PathBuf::from(dir).join(\"ui-tree-review\"))");
  ("src/ui_tree_tests.rs", 19, "Path", "new", "std::path::Path::new(&destination).join(\"version\"),");
  ("src/ui_tree_tests.rs", 23, "Path", "new", "std::path::Path::new(&destination).join(\"ui-extensions.d.ts\"),");
  ("src/worktree_startup.rs", 244, "PathBuf", "from", "let cwd = latest_thread_cwd(thread.path, PathBuf::from(thread.cwd.into_string())).await;");
  ("src/worktree_startup_tests.rs", 9, "PathBuf", "from", "root: PathBuf::from(\"checkout with spaces\"),");
  ("tests/suite/job_control_tests.rs", 85, "Path", "new", "Path::new(\"python3\"),");
]

let count_kind kind =
  List.fold_left
    (fun acc (_, _, k, _, _) ->
      if k = kind then acc + 1 else acc)
    0 embodied_entries

let count_head kind head =
  List.fold_left
    (fun acc (_, _, k, h, _) ->
      if k = kind && h = head then acc + 1 else acc)
    0 embodied_entries

let distinct_files =
  List.fold_left
    (fun acc (path, _, _, _, _) ->
      if List.mem path acc then acc else path :: acc)
    [] embodied_entries

let path_additional_dirs_job_control_pin =
  List.length embodied_entries = 662
  && count_kind "PathBuf" = 398
  && count_kind "Path" = 264
  && List.length distinct_files = 157
  && count_head "PathBuf" "from" = 373
  && count_head "Path" "new" = 237
  && count_head "PathBuf" "new" = 24
  && count_head "Path" "to_path_buf" = 16
  && count_head "Path" "Recall" = 3
  && count_head "Path" "to_owned" = 2
  && count_head "Path" "Send" = 2
  && count_head "Path" "Complete" = 2
  && count_head "Path" "parent" = 1
  && count_head "PathBuf" "from_iter" = 1
  && count_head "Path" "file_name" = 1
  && (match embodied_entries with
      | (path, line, kind, head, _) :: _ ->
          path = "src/additional_dirs.rs" && line = 63
          && kind = "PathBuf" && head = "from"
      | [] -> false)
  && (match List.nth embodied_entries 661 with
      | path, line, kind, head, _ ->
          path = "tests/suite/job_control_tests.rs"
          && line = 85 && kind = "Path" && head = "new"
      | exception _ -> false)
