(* codex config terminal cwd daemon checks: body transcription.
   Upstream: config update, custom terminal, cwd prompt and daemon recovery/startup tests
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

(* ---- src/config_update_tests.rs ---- *)

(* src/config_update_tests.rs:13 *)
let app_scoped_key_path_quotes_dotted_app_ids () =
  scenario
    [ Check "assert_eq!( app_scoped_key_path(\"plugin.linear\", \"enabled\"), \
            \"apps.\\\"plugin.linear\\\".enabled\" );" ]

(* src/config_update_tests.rs:21 *)
let trusted_project_edit_targets_project_trust_level () =
  scenario
    [ Check "assert_eq!( trusted_project_edit(Path::new(\"/workspace/team.project\")), \
            ConfigEdit { key_path: \"projects.\\\"/workspace/team.project\\\".trust_leve \
            l\".to_string(), value: serde_json::json!(\"trusted\"), merge_strategy: \
            MergeStrategy::Replace, } );" ]

(* src/config_update_tests.rs:33 *)
let remote_project_trust_guards_thread_start_and_preserves_repository_decisions () =
  scenario
    [ Setup "let temp_dir = tempfile::tempdir()?;";
      Setup "let codex_home = temp_dir.path().join(\"codex-home\");";
      Setup "let project_root = dunce::canonicalize(temp_dir.path())?.join(\"Project as \
            a trusted project in sibling\");";
      Setup "let project_cwd = project_root.join(\"nested\");";
      Act "std::fs::create_dir_all(&codex_home)?;";
      Act "std::fs::create_dir_all(&project_cwd)?;";
      Act "std::fs::create_dir(project_root.join(\".git\"))?;";
      Act "std::fs::write(project_root.join(\".git/HEAD\"), \"ref: refs/heads/main\\n\")?;";
      Act "std::fs::create_dir(project_cwd.join(\".codex\"))?;";
      Setup "let undecided_config = format!( \"[{}]\\n\", \
            trusted_project_edit(&project_root) .key_path \
            .trim_end_matches(\".trust_level\") );";
      Act "std::fs::write(codex_home.join(\"config.toml\"), &undecided_config)?;";
      Act "std::fs::write( project_cwd.join(\".codex/config.toml\"), \
            \"model_reasoning_effort = \\\"high\\\"\\n\", )?;";
      Setup "let config = ConfigBuilder::default() .codex_home(codex_home.clone()) \
            .harness_overrides(ConfigOverrides { cwd: Some(codex_home.clone()), \
            ..ConfigOverrides::default() }) .build() .await?;";
      Setup "let app_server = AppServerClient::InProcess(crate::tests::start_test_embedd \
            ed_app_server(config).await?);";
      Setup "let read_trust = async |cwd: &Path, host| { \
            read_remote_project_trust(app_server.request_handle(), cwd, host).await };";
      Check "#[cfg(unix)] { use std::os::unix::ffi::OsStringExt; let non_utf8 = \
            project_root.join(std::ffi::OsString::from_vec(vec![0xff])); let error = \
            read_trust(&non_utf8, ProjectTrustHost::Local) .await .expect_err(\"trust \
            checks must not inspect a lossy replacement path\"); assert!( error \
            .to_string() .contains(\"directory pat...";
      Setup "let relative_cwd = pathdiff::diff_paths(&project_cwd, \
            std::env::current_dir()?) .ok_or_else(|| color_eyre::eyre::eyre!(\"failed to \
            calculate relative project path\"))?;";
      Check "assert_eq!( read_trust(&relative_cwd, ProjectTrustHost::Remote).await?, \
            Some(RemoteProjectTrust { trust_level: None, cwd: project_cwd.clone(), \
            trust_target: PathBuf::from(project_trust_key(&project_root)), trust_key: \
            project_trust_key(&project_root), }) );";
      Check "assert_eq!( std::fs::read_to_string(codex_home.join(\"config.toml\"))?, \
            undecided_config );";
      Act "write_trusted_project(app_server.request_handle(), &project_root).await?;";
      Setup "let persisted_config: toml::Value = \
            toml::from_str(&std::fs::read_to_string(codex_home.join(\"config.toml\"))?)?;";
      Check "assert_eq!( persisted_config[\"projects\"][project_trust_key(&project_root) \
            ][\"trust_level\"].as_str(), Some(\"trusted\") );";
      Setup "let _: ThreadStartResponse = app_server \
            .request_typed(ClientRequest::ThreadStart { request_id: \
            RequestId::Integer(1), params: ThreadStartParams { cwd: \
            Some(project_cwd.to_string_lossy().into_owned()), ephemeral: Some(true), \
            ..ThreadStartParams::default() }, }) .await?;";
      Check "assert_eq!( read_trust(&project_cwd, ProjectTrustHost::Remote).await?, None );";
      Setup "let mut untrusted_project = trusted_project_edit(&project_root);";
      Act "untrusted_project.value = serde_json::json!(\"untrusted\");";
      Act "write_config_batch(app_server.request_handle(), vec![untrusted_project]).await?;";
      Check "assert_eq!( read_trust(&project_cwd, ProjectTrustHost::Remote).await?, \
            Some(RemoteProjectTrust { trust_level: Some(TrustLevel::Untrusted), cwd: \
            project_cwd.clone(), trust_target: project_cwd.clone(), trust_key: \
            project_cwd.to_string_lossy().into_owned(), }) );";
      Setup "let response: JsonValue = app_server \
            .request_typed(ClientRequest::ConfigRead { request_id: \
            RequestId::String(\"untrusted-project-warning\".to_string()), params: \
            ConfigReadParams { include_layers: true, exclude_origins: None, cwd: \
            Some(project_cwd.to_string_lossy().into_owned()), }, }) .await?;";
      Setup "let reason = response[\"layers\"] .as_array() .expect(\"config layers\") \
            .iter() .find(|layer| layer[\"name\"][\"type\"] == \"project\") \
            .and_then(|layer| layer[\"disabledReason\"].as_str()) .expect(\"explicitly \
            untrusted project warning\");";
      Setup "let warning = crate::history_cell::new_warning_event( \
            reason.replace(&project_trust_key(&project_root), \"<PROJECT>\"), );";
      Snapshot "insta::assert_snapshot!( warning .transcript_lines(/*width*/ 80) .iter() \
            .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\"), @r\" ⚠ \
            <PROJECT> is marked as untrusted in the effective configuration. To load \
            project-local config, hooks, and exec policies, update its trust setting. If \
            that setting is managed by y...";
      Act "std::fs::create_dir(project_root.join(\".codex\"))?;";
      Act "std::fs::write( project_root.join(\".codex/config.toml\"), \
            \"model_reasoning_effort = \\\"low\\\"\\n\", )?;";
      Check "for (parent, child) in [(\"untrusted\", \"trusted\"), (\"trusted\", \
            \"untrusted\")] { write_config_batch( app_server.request_handle(), \
            vec![replace_config_value( \"projects\", serde_json::json!({ \
            project_trust_key(&project_root): {\"trust_level\": parent}, \
            project_trust_key(&project_cwd): {\"trust_level\": child} }), )], ) .await...";
      Act "std::fs::remove_dir_all(project_root.join(\".codex\"))?;";
      Setup "let untrusted_projects = replace_config_value( \"projects\", \
            serde_json::json!({ project_trust_key(&project_root): {\"trust_level\": \
            \"untrusted\"} }), );";
      Act "write_config_batch( app_server.request_handle(), \
            vec![untrusted_projects.clone()], ) .await?;";
      Act "std::fs::remove_file(project_cwd.join(\".codex/config.toml\"))?;";
      Act "std::fs::remove_dir(project_cwd.join(\".codex\"))?;";
      Setup "let canonical_project_cwd = \
            PathBuf::from(project_trust_key(&project_root)).join(\"nested\");";
      Setup "let error = read_trust(&canonical_project_cwd, ProjectTrustHost::Remote) \
            .await .expect_err(\"an untrusted repository must not be overridden by its \
            subdirectory\");";
      Check "assert!(error.to_string().contains(\"explicitly untrusted project\"));";
      Check "assert_eq!( read_trust(&canonical_project_cwd, \
            ProjectTrustHost::Local).await?, Some(RemoteProjectTrust { trust_level: \
            Some(TrustLevel::Untrusted), cwd: canonical_project_cwd.clone(), \
            trust_target: PathBuf::from(project_trust_key(&project_root)), trust_key: \
            project_trust_key(&project_root), }) );";
      Act "write_trusted_project(app_server.request_handle(), &project_root).await?;";
      Check "assert_eq!( read_trust(&canonical_project_cwd, \
            ProjectTrustHost::Local).await?, None );";
      Setup "let key = project_trust_key(&project_root);";
      Act "#[cfg(windows)] let (legacy_key, lookup_cwd) = (key.to_ascii_uppercase(), \
            canonical_project_cwd.clone());";
      Act "#[cfg(unix)] let (legacy_key, lookup_cwd) = { let alias = \
            temp_dir.path().join(\"project-alias\"); \
            std::os::unix::fs::symlink(&project_root, &alias)?; \
            (alias.to_string_lossy().into_owned(), alias.join(\"nested\")) };";
      Check "for (trust_level, canonical_key) in [ (\"trusted\", true), (\"untrusted\", \
            true), (\"trusted\", false), (\"untrusted\", false), ] { // Canonical \
            decisions win over legacy symlink or case aliases. let mut projects = \
            serde_json::json!({&legacy_key: {\"trust_level\": trust_level}}); \
            projects[&key] = serde_json::json!({}); if can...";
      Act "std::fs::remove_dir_all(project_root.join(\".git\"))?;";
      Act "write_config_batch(app_server.request_handle(), \
            vec![untrusted_projects]).await?;";
      Check "for marked_root in [false, true] { if marked_root { \
            std::fs::write(project_root.join(\".project-root\"), \"\")?; \
            write_config_batch( app_server.request_handle(), vec![replace_config_value( \
            \"project_root_markers\", serde_json::json!([\".project-root\"]), )], ) \
            .await?; } assert_eq!( read_trust(&canonical_project_cwd, Projec...";
      Act "// A gitfile checkout is still a project when configured markers exclude Git. \
            write_config_batch( app_server.request_handle(), vec![replace_config_value( \
            \"project_root_markers\", serde_json::json!([]), )], ) .await?;";
      Act "std::fs::write(project_cwd.join(\".git\"), \"gitdir: ../separate-git-dir\\n\")?;";
      Check "assert!( read_trust(&canonical_project_cwd, ProjectTrustHost::Local) \
            .await? .is_some() );";
      Act "app_server.shutdown().await?;";
      Act "Ok(())" ]

(* src/config_update_tests.rs:318 *)
let format_config_error_preserves_server_validation_message () =
  scenario
    [ Setup "let err = Err::<(), _>(color_eyre::eyre::eyre!( \"config/batchWrite failed: \
            Invalid configuration: features.fast_mode=true violates \\ managed \
            requirements; allowed set [fast_mode=false]\" )) \
            .wrap_err(\"config/batchWrite failed in TUI\") .unwrap_err();";
      Check "assert_eq!( format_config_error(&err), \"config/batchWrite failed in TUI: \
            config/batchWrite failed: Invalid configuration: \\ features.fast_mode=true \
            violates managed requirements; allowed set [fast_mode=false]\" );" ]

(* src/config_update_tests.rs:334 *)
let effective_defaults_accept_foreign_layer_paths () =
  scenario
    [ Setup "let layers = serde_json::json!([ {\"name\": {\"type\": \"system\", \
            \"file\": \"/etc/codex/config.toml\"}, \"version\": \"1\", \"config\": {}}, \
            {\"name\": {\"type\": \"project\", \"dotCodexFolder\": \
            \"C:\\\\work\\\\.codex\"}, \"disabledReason\": \"untrusted\", \"version\": \
            \"1\", \"config\": {}} ]);";
      Setup "let response: EffectiveConfig = serde_json::from_value(serde_json::json!({ \
            \"config\": {\"model\": \"server-model\"}, \"origins\": {\"model\": \
            {\"name\": {\"type\": \"user\", \"file\": \
            \"C:\\\\Users\\\\user\\\\.codex\\\\config.toml\", \"profile\": null}, \
            \"version\": \"1\"}}, \"layers\": layers, }))?;";
      Check "assert_eq!( ( response.config.model.as_deref(), \
            serde_json::to_value(response.layers)? ), (Some(\"server-model\"), layers) );";
      Act "Ok(())" ]

(* ---- src/custom_terminal.rs ---- *)

(* src/custom_terminal.rs:273 *)
let with_screen_size_and_cursor_position_for_test () =
  scenario
    [ Setup "let mut terminal = Self::with_screen_size_and_cursor_position(backend, \
            screen_size, cursor_pos);";
      Act "terminal.screen_size_override = Some(screen_size);";
      Act "terminal" ]

(* src/custom_terminal.rs:285 *)
let set_screen_size_for_test () =
  scenario
    [ Act "self.screen_size_override = Some(size);" ]

(* src/custom_terminal.rs:1097 *)
let shading_mod_decl =
  "#[path = \"shading_tests.rs\"] mod shading;"

(* src/custom_terminal.rs:1099 *)
let captureBackend_decl =
  "struct CaptureBackend { output: Vec<u8>, size: Size, cursor: Position, \
            size_call_count: std::cell::Cell<usize>, }"

(* src/custom_terminal.rs:1133 *)
let transcript_images_survive_unrelated_redraws_and_are_removed_for_overlays () =
  scenario
    [ Setup "let dir = tempfile::tempdir().unwrap();";
      Setup "let path = dir.path().join(\"viewed.png\");";
      Act "image::RgbaImage::from_pixel(32, 32, image::Rgba([10, 110, 200, 255])) \
            .save(&path) .unwrap();";
      Snapshot "for (protocol, tmux_base) in [ (crate::pets::ImageProtocol::Kitty, \
            None), (crate::pets::ImageProtocol::KittyLocalFile, None), \
            (crate::pets::ImageProtocol::Kitty, Some(0x80_0100)), ] { let image = \
            crate::transcript_image::PreparedImage::load_for_cells( \
            &crate::transcript_image::local::ImageFile::at(&path).unwrap(), /..." ]

(* src/custom_terminal.rs:1221 *)
let native_kitty_moves_an_image_without_resending_other_visible_images () =
  scenario
    [ Act "use crate::pets::ImageProtocol;";
      Act "use crate::transcript_image::ImagePlacement;";
      Act "use crate::transcript_image::TranscriptImage;";
      Act "use std::sync::Arc;";
      Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*width*/ 40, \
            /*height*/ 12)).unwrap();";
      Setup "let size = terminal.last_known_screen_size;";
      Act "terminal.set_viewport_area(size.into());";
      Setup "let raster = Arc::new(TranscriptImage { protocol: ImageProtocol::Kitty, \
            survives_history_insertion: ImageProtocol::Kitty.survives_history_insertion( \
            ), columns: 2, rows: 2, pixels: image::RgbaImage::from_pixel(16, 32, \
            image::Rgba([10, 110, 200, 255])), cell_width: 8, cell_height: 16, });";
      Setup "let fixed = ImagePlacement { image: Arc::clone(&raster), area: Rect::new( \
            /*x*/ 2, /*y*/ 2, /*width*/ 2, /*height*/ 2, ), first_row: 0, file: None, \
            terminal_id: None, };";
      Setup "let mut moving = fixed.registration();";
      Act "moving.area.x = 16;";
      Setup "let mut retained = Vec::new();";
      Act "terminal .draw_with_size(size, &mut retained, |frame| { frame \
            .image_placements .extend([fixed.registration(), moving.registration()]); }) \
            .unwrap();";
      Setup "let original_ids: Vec<_> = retained.iter().map(|image| \
            image.terminal_id).collect();";
      Check "assert_eq!(terminal.backend().output().matches(\"_Ga=T\").count(), 2);";
      Act "moving.area.x += 2;";
      Act "terminal .draw_with_size(size, &mut retained, |frame| { frame \
            .image_placements .extend([fixed.registration(), moving.registration()]); }) \
            .unwrap();";
      Setup "let output = terminal.backend().output();";
      Check "assert_eq!(output.matches(\"_Ga=T\").count(), 2);";
      Check "assert_eq!(output.matches(\"_Ga=p\").count(), 1);";
      Check "assert_eq!( retained .iter() .map(|image| image.terminal_id) \
            .collect::<Vec<_>>(), original_ids );";
      Act "terminal .draw_with_size(size, &mut retained, |frame| { \
            frame.image_placements.push(moving.registration()); }) .unwrap();";
      Check "assert_eq!(terminal.backend().output().matches(\"_Ga=T\").count(), 2);";
      Check "assert_eq!(retained[0].terminal_id, original_ids[1]);" ]

(* src/custom_terminal.rs:1308 *)
let get_cursor_position () =
  scenario
    [ Act "Ok(self.cursor)" ]

(* src/custom_terminal.rs:1327 *)
let append_lines () =
  scenario
    [ Act "Ok(())" ]

(* src/custom_terminal.rs:1331 *)
let scroll_region_up () =
  scenario
    [ Act "Ok(())" ]

(* src/custom_terminal.rs:1339 *)
let scroll_region_down () =
  scenario
    [ Act "Ok(())" ]

(* src/custom_terminal.rs:1366 *)
let invalidate_viewport_repaints_default_style_spaces_over_stale_terminal_cells () =
  scenario
    [ Setup "let width = 32;";
      Setup "let height = 2;";
      Setup "let area = Rect::new(/*x*/ 0, /*y*/ 0, width, height);";
      Setup "let mut terminal = Terminal::with_options(VT100Backend::new(width, \
            height)).expect(\"terminal\");";
      Act "terminal.set_viewport_area(area);";
      Act "// History insertion writes directly to the terminal, leaving cells that are \
            absent from // the diff buffers. Interior default-style spaces must still \
            overwrite those stale cells. write!( terminal.backend_mut(), \
            \"probe-08tcleantwords stale\\r\\nprobe-09xcleanxwords stale\" ) \
            .expect(\"prefill terminal\");";
      Check "assert!( terminal .backend() .vt100() .screen() .contents() \
            .contains(\"probe-08tcleantwords\") );";
      Act "terminal.invalidate_viewport();";
      Act "terminal .draw(|frame| { Paragraph::new(vec![ Line::from(\"probe-08 clean \
            words\"), Line::from(\"probe-09 clean words\"), ]) .render(area, \
            frame.buffer_mut()); }) .expect(\"redraw invalidated viewport\");";
      Snapshot "assert_snapshot!(terminal.backend().vt100().screen().contents(), @r\" \
            probe-08 clean words probe-09 clean words \");" ]

(* src/custom_terminal.rs:1408 *)
let leaving_alternate_screen_repaints_restored_inline_viewport () =
  scenario
    [ Setup "let mut tui = crate::tui::test_support::make_test_tui().expect(\"test tui\");";
      Setup "let size = tui.terminal.last_known_screen_size;";
      Setup "let inline = Rect::new(/*x*/ 0, /*y*/ 3, size.width, /*height*/ 6);";
      Act "tui.terminal.set_viewport_area(inline);";
      Act "tui.enter_alt_screen().expect(\"enter alternate screen\");";
      Act "tui.terminal .draw(|frame| { Paragraph::new(vec![ Line::from(\" Resume a \
            previous session\"), Line::default(), Line::from(\" Type to search\".dim()), \
            ]) .render(frame.area(), frame.buffer_mut()); }) .expect(\"draw picker\");";
      Act "tui.leave_alt_screen().expect(\"leave alternate screen\");";
      Setup "let mut terminal = Terminal::with_options(VT100Backend::new(size.width, \
            size.height)) .expect(\"physical terminal\");";
      Act "write!(terminal.backend_mut(), \"Previous conversation\").expect(\"write \
            history\");";
      Act "terminal.set_viewport_area(inline);";
      Act "terminal .draw(|frame| { Paragraph::new(vec![ Line::default(), \
            Line::default(), Line::from(vec![\"›\".bold(), \" \".into(), \
            \"/resume\".dim()]), ]) .render(frame.area(), frame.buffer_mut()); }) \
            .expect(\"draw submitted command\");";
      Act "// Apply the real Tui screen-return baseline to the unchanged physical main \
            screen. // Matching spaces and letters in the picker must not leave /resume \
            cells behind. *terminal.previous_buffer_mut() = \
            tui.terminal.previous_buffer().clone();";
      Act "for _ in 0..2 { terminal .draw(|frame| { Paragraph::new(vec![ \
            Line::default(), Line::default(), Line::from(vec![ \"›\".bold(), \" \
            \".into(), \"Ask Codex to do anything\".dim(), ]), ]) .render(frame.area(), \
            frame.buffer_mut()); }) .expect(\"restore composer\"); }";
      Setup "let visible = terminal .backend() .vt100() .screen() .contents() .lines() \
            .map(str::trim_end) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "assert_snapshot!(visible.trim_end(), @r\" Previous conversation › Ask \
            Codex to do anything \");" ]

(* src/custom_terminal.rs:1482 *)
let terminal_size_tracks_pty_resizes_and_falls_back_for_non_terminals () =
  scenario
    [ Act "use std::os::fd::FromRawFd;";
      Act "use std::os::fd::OwnedFd;";
      Setup "let terminal = Terminal::with_options(CaptureBackend::new(/*width*/ 80, \
            /*height*/ 24))?;";
      Setup "let mut master = -1;";
      Setup "let mut slave = -1;";
      Setup "let mut size = libc::winsize { ws_row: 31, ws_col: 101, ws_xpixel: 0, \
            ws_ypixel: 0, };";
      Act "// SAFETY: openpty initializes both descriptors and reads the supplied size. \
            let result = unsafe { libc::openpty( &mut master, &mut slave, \
            std::ptr::null_mut(), std::ptr::null_mut(), &mut size, ) };";
      Check "assert_eq!(result, 0, \"openpty: {}\", io::Error::last_os_error());";
      Act "// SAFETY: successful openpty returned two distinct, owned descriptors. let \
            (_master, slave) = unsafe { (OwnedFd::from_raw_fd(master), \
            OwnedFd::from_raw_fd(slave)) };";
      Check "assert_eq!( terminal.size_from_fd_or_backend(&slave)?, Size::new(/*width*/ \
            101, /*height*/ 31) );";
      Act "size.ws_col = 72;";
      Check "// SAFETY: the slave is open and TIOCSWINSZ reads one winsize. assert_eq!( \
            unsafe { libc::ioctl(slave.as_raw_fd(), libc::TIOCSWINSZ, &raw const size) \
            }, 0 );";
      Check "assert_eq!( terminal.size_from_fd_or_backend(&slave)?, Size::new(/*width*/ \
            72, /*height*/ 31) );";
      Check "// Construction is the only backend query so far. \
            assert_eq!(terminal.backend().size_call_count.get(), 1);";
      Check "assert_eq!( terminal.size_from_fd_or_backend(&tempfile::tempfile()?)?, \
            Size::new(/*width*/ 80, /*height*/ 24) );";
      Check "assert_eq!(terminal.backend().size_call_count.get(), 2);";
      Act "Ok(())" ]

(* src/custom_terminal.rs:1535 *)
let ordinary_redraws_with_known_size_do_not_query_backend_size () =
  scenario
    [ Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*width*/ 80, \
            /*height*/ 24)) .expect(\"terminal\");";
      Setup "let screen_size = terminal.last_known_screen_size;";
      Act "for _ in 0..3 { terminal .draw_with_size(screen_size, &mut Vec::new(), |_| \
            {}) .expect(\"draw\"); }";
      Act "terminal.set_viewport_area(Rect::new( /*x*/ 0, /*y*/ 23, /*width*/ 80, \
            /*height*/ 1, ));";
      Act "crate::insert_history::insert_history_lines(&mut terminal, \
            vec![Line::from(\"history\")]) .expect(\"insert history\");";
      Check "assert_eq!(terminal.backend().size_call_count.get(), 1);" ]

(* src/custom_terminal.rs:1557 *)
let resize_draw_applies_event_dimensions_without_querying_backend_size () =
  scenario
    [ Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*width*/ 12, \
            /*height*/ 4)) .expect(\"terminal\");";
      Setup "let mut snapshots = Vec::new();";
      Act "for width in [12, 8] { let size = Size::new(width, /*height*/ 4); let area = \
            Rect::new(/*x*/ 0, /*y*/ 0, size.width, size.height); \
            terminal.set_viewport_area(area); terminal .draw_with_size(size, &mut \
            Vec::new(), |frame| { Paragraph::new(\"alpha beta\") .wrap(Wrap { trim: \
            false }) .render(area, frame.buffer_mut()); })...";
      Check "assert_eq!(terminal.backend().size_call_count.get(), 1);";
      Check "assert_eq!( terminal.last_known_screen_size, Size::new(/*width*/ 8, \
            /*height*/ 4) );";
      Snapshot "assert_snapshot!(snapshots.join(\"\\n\\n\"), @r\" alpha beta alpha beta \
            \");" ]

(* src/custom_terminal.rs:1602 *)
let diff_buffers_only_updates_changed_cells_when_row_tails_are_unchanged () =
  scenario
    [ Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 10, /*height*/ 2, );";
      Setup "let mut previous = Buffer::empty(area);";
      Act "previous.set_string(0, 0, \"-\", Style::default());";
      Act "previous.set_string(0, 1, \"中\", Style::default());";
      Check "assert_eq!(diff_buffers(&previous, &previous).len(), 0);";
      Setup "let mut next = previous.clone();";
      Act "next.set_string(0, 0, \"\\\\\", Style::default());";
      Setup "let commands = diff_buffers(&previous, &next);";
      Check "assert_eq!(commands.len(), 1, \"unexpected draw commands: {commands:?}\");";
      Check "assert!(matches!( commands.as_slice(), [DrawCommand::Put { x: 0, y: 0, cell \
            }] if cell.symbol() == \"\\\\\" ));" ]

(* src/custom_terminal.rs:1624 *)
let diff_buffers_does_not_emit_clear_to_end_for_full_width_row () =
  scenario
    [ Setup "let area = Rect::new(0, 0, 3, 2);";
      Setup "let previous = Buffer::empty(area);";
      Setup "let mut next = Buffer::empty(area);";
      Act "next.cell_mut((2, 0)) .expect(\"cell should exist\") .set_symbol(\"X\");";
      Setup "let commands = diff_buffers(&previous, &next);";
      Setup "let clear_count = commands .iter() .filter(|command| matches!(command, \
            DrawCommand::ClearToEnd { y, .. } if *y == 0)) .count();";
      Check "assert_eq!( 0, clear_count, \"expected diff_buffers not to emit ClearToEnd; \
            commands: {commands:?}\", );";
      Check "assert!( commands .iter() .any(|command| matches!(command, DrawCommand::Put \
            { x: 2, y: 0, .. })), \"expected diff_buffers to update the final cell; \
            commands: {commands:?}\", );" ]

(* src/custom_terminal.rs:1652 *)
let diff_buffers_clear_to_end_starts_after_wide_char () =
  scenario
    [ Setup "let area = Rect::new(0, 0, 10, 1);";
      Check "for (before, after) in [(\"中文\", \"中\"), (\"ｶﾞﾞ\", \"ｶﾞ\")] { let mut \
            previous = Buffer::empty(area); let mut next = Buffer::empty(area); \
            previous.set_string(0, 0, before, Style::default()); next.set_string(0, 0, \
            after, Style::default()); let commands = diff_buffers(&previous, &next); \
            assert!( commands .iter() .any(|command...";
      Setup "let mut terminal = Terminal::with_options(VT100Backend::new(area.width, \
            area.height)).expect(\"terminal\");";
      Act "terminal.set_viewport_area(area);";
      Act "for text in [\"ｶﾞﾞ\", \"ｶﾞ\"] { terminal .draw(|frame| \
            Paragraph::new(text).render(area, frame.buffer_mut())) .expect(\"draw\"); }";
      Snapshot "assert_snapshot!(terminal.backend().vt100().screen().contents(), @\"ｶﾞ\");" ]

(* src/custom_terminal.rs:1682 *)
let terminal_draw_coalesces_wrapped_hyperlink_output () =
  scenario
    [ Setup "let auth_url = format!( \"https://auth.openai.com/oauth/authorize?response_ \
            type=code&state={}\", \"x\".repeat(/*n*/ 400) );";
      Setup "let width = 44;";
      Setup "let height = 20;";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(width, \
            height)).expect(\"terminal\");";
      Act "terminal.set_viewport_area(area);";
      Act "terminal .draw(|frame| { Paragraph::new(vec![ Line::from(vec![\" \".into(), \
            auth_url.as_str().cyan().underlined()]), \"\".into(), \" Press Esc to \
            cancel\".into(), ]) .wrap(Wrap { trim: false }) .render(area, \
            frame.buffer_mut()); crate::terminal_hyperlinks::mark_url_hyperlink(frame.bu \
            ffer_mut(), area, &auth_url); }) .expec...";
      Setup "let output = terminal.backend().output();";
      Setup "let open = format!(\"\\x1b]8;;{auth_url}\\x07\");";
      Setup "let close = \"\\x1b]8;;\\x07\";";
      Check "assert_eq!(output.matches(&open).count(), 1);";
      Check "assert_eq!(output.matches(close).count(), 1);";
      Setup "let footer = output.find(\"Press\").expect(\"footer\");";
      Check "assert!(output.find(close).expect(\"hyperlink close\") < footer);" ]

(* src/custom_terminal.rs:1717 *)
let diff_buffers_emits_always_update_cells () =
  scenario
    [ Act "use ratatui::buffer::CellDiffOption;";
      Check "for text in [\"abc\", \"a \"] { let mut previous = \
            Buffer::with_lines([text]); let mut next = Buffer::with_lines([text]); \
            previous[(1, 0)].set_diff_option(CellDiffOption::AlwaysUpdate); next[(1, \
            0)].set_diff_option(CellDiffOption::AlwaysUpdate); let commands = \
            diff_buffers(&previous, &next); assert!( commands .iter() .a..." ]

(* src/custom_terminal.rs:1739 *)
let diff_buffers_clears_styled_trailing_cell_replaced_by_forced_width_cell () =
  scenario
    [ Act "use ratatui::buffer::CellDiffOption;";
      Setup "let area = Rect::new(0, 0, 7, 1);";
      Setup "let mut previous = Buffer::empty(area);";
      Setup "let mut next = Buffer::empty(area);";
      Act "previous.set_string( 0, 0, \"漢 tail\", Style::default() .bg(Color::Blue) \
            .add_modifier(Modifier::UNDERLINED), );";
      Act "next.set_string(0, 0, \"a tail\", Style::default());";
      Act "next[(0, 0)] .set_symbol(\"\\x1b]8;;https://example.com\\x07a\\x1b]8;;\\x07\" \
            ) .set_diff_option(CellDiffOption::ForcedWidth(NonZeroU16::MIN));";
      Setup "let commands = diff_buffers(&previous, &next);";
      Check "assert!( commands .iter() .any(|command| matches!(command, DrawCommand::Put \
            { x: 1, y: 0, .. })), \"expected the styled trailing cell to be cleared; \
            commands: {commands:?}\" );" ]

(* src/custom_terminal.rs:1769 *)
let terminal_draw_moves_cursor_before_showing_it () =
  scenario
    [ Setup "let cursor_position = Position { x: 1, y: 0 };";
      Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*width*/ 2, \
            /*height*/ 1)) .expect(\"terminal\");";
      Act "terminal.set_viewport_area(Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 2, \
            /*height*/ 1, ));";
      Act "terminal .draw(|frame| frame.set_cursor_position(cursor_position)) \
            .expect(\"draw\");";
      Setup "let mut expected_move = Vec::new();";
      Act "queue!(expected_move, MoveTo(cursor_position.x, \
            cursor_position.y)).expect(\"queue move\");";
      Setup "let expected_move = String::from_utf8(expected_move).expect(\"move utf8\");";
      Setup "let mut expected_show = Vec::new();";
      Act "queue!(expected_show, crossterm::cursor::Show).expect(\"queue show\");";
      Setup "let expected_show = String::from_utf8(expected_show).expect(\"show utf8\");";
      Setup "let actual = terminal.backend().output();";
      Setup "let move_index = actual.find(&expected_move).expect(\"cursor move\");";
      Setup "let show_index = actual.find(&expected_show).expect(\"cursor show\");";
      Check "assert!( move_index < show_index, \"expected cursor move before show, got \
            {actual:?}\" );";
      Snapshot "assert_snapshot!( actual[move_index..].escape_debug().to_string(), \
            @r\"\\u{1b}[1;2H\\u{1b}[?25h\" );" ]

(* src/custom_terminal.rs:1803 *)
let reset_cursor_style_emits_default_user_shape () =
  scenario
    [ Setup "let mut output = Vec::new();";
      Setup "let mut terminal = Terminal::with_options(CaptureBackend::new(/*width*/ 2, \
            /*height*/ 1)) .expect(\"terminal\");";
      Act "terminal.reset_cursor_style().expect(\"reset cursor style\");";
      Act "ratatui::backend::Backend::flush(terminal.backend_mut()).expect(\"flush \
            backend\");";
      Act "queue!(output, SetCursorStyle::DefaultUserShape).expect(\"queue style\");";
      Setup "let expected = String::from_utf8(output).expect(\"utf8\");";
      Setup "let actual = terminal.backend().output();";
      Check "assert!( actual.contains(&expected), \"expected terminal output to contain \
            cursor style reset {expected:?}, got {actual:?}\" );" ]

(* ---- src/custom_terminal_test_support.rs ---- *)

(* src/custom_terminal_test_support.rs:13 *)
let rendered_frames_static =
  "pub(crate) static RENDERED_FRAMES: tokio::sync::mpsc::UnboundedSender<Buffer>;"

(* src/custom_terminal_test_support.rs:16 *)
let last_rendered_buffer () =
  scenario
    [ Act "terminal.previous_buffer()" ]

(* ---- src/cwd_prompt.rs ---- *)

(* src/cwd_prompt.rs:364 *)
let new_prompt () =
  scenario
    [ Act "CwdPromptScreen::new( FrameRequester::test_dummy(), CwdPromptAction::Resume, \
            \"/Users/example/current\".to_string(), \
            \"/Users/example/session\".to_string(), \
            \"/Users/example/current\".to_string(), /*allow_remember_current*/ true, )" ]

(* src/cwd_prompt.rs:376 *)
let cwd_prompt_snapshot () =
  scenario
    [ Setup "let screen = new_prompt();";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ 80, /*height*/ \
            14)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget_ref(&screen, frame.area())) \
            .expect(\"render cwd prompt\");";
      Snapshot "insta::assert_snapshot!(\"cwd_prompt_modal\", terminal.backend());" ]

(* src/cwd_prompt.rs:387 *)
let cwd_prompt_fork_snapshot () =
  scenario
    [ Setup "let screen = CwdPromptScreen::new( FrameRequester::test_dummy(), \
            CwdPromptAction::Fork, \"/Users/example/current\".to_string(), \
            \"/Users/example/session\".to_string(), \
            \"/Users/example/current\".to_string(), /*allow_remember_current*/ true, );";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ 80, /*height*/ \
            14)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget_ref(&screen, frame.area())) \
            .expect(\"render cwd prompt\");";
      Snapshot "insta::assert_snapshot!(\"cwd_prompt_fork_modal\", terminal.backend());" ]

(* src/cwd_prompt.rs:405 *)
let cwd_prompt_remote_exec_snapshot () =
  scenario
    [ Setup "let screen = CwdPromptScreen::new( FrameRequester::test_dummy(), \
            CwdPromptAction::Resume, \"/Users/example/current\".to_string(), \
            \"/Users/example/session\".to_string(), \
            \"/Users/example/current\".to_string(), /*allow_remember_current*/ false, );";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ 80, /*height*/ \
            13)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget_ref(&screen, frame.area())) \
            .expect(\"render remote exec cwd prompt\");";
      Setup "let rendered = terminal.backend().to_string();";
      Setup "let rendered = rendered .lines() .map(str::trim_end) .collect::<Vec<_>>() \
            .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"cwd_prompt_remote_exec_modal\", rendered);" ]

(* src/cwd_prompt.rs:429 *)
let cwd_prompt_remembered_current_snapshot () =
  scenario
    [ Setup "let screen = CwdPromptScreen::new( FrameRequester::test_dummy(), \
            CwdPromptAction::Resume, \"/Users/example/current\".to_string(), \
            \"/Users/example/session\".to_string(), \
            \"/Users/example/launched\".to_string(), /*allow_remember_current*/ true, );";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ 80, /*height*/ \
            14)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget_ref(&screen, frame.area())) \
            .expect(\"render remembered current cwd prompt\");";
      Setup "let rendered = terminal.backend().to_string();";
      Setup "let rendered = rendered .lines() .map(str::trim_end) .collect::<Vec<_>>() \
            .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"cwd_prompt_remembered_current_modal\", rendered);" ]

(* src/cwd_prompt.rs:453 *)
let cwd_prompt_selects_session_by_default () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));";
      Check "assert_eq!(screen.selection(), Some(CwdSelection::Session));" ]

(* src/cwd_prompt.rs:460 *)
let cwd_prompt_can_select_current () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Down, KeyModifiers::NONE));";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Enter, KeyModifiers::NONE));";
      Check "assert_eq!(screen.selection(), Some(CwdSelection::Current));" ]

(* src/cwd_prompt.rs:468 *)
let narrow_picker_keeps_selected_choice_and_escape_uses_session () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.session_cwd = \"/workspace/projects/design-system/日本語/session\".to_str \
            ing();";
      Act "screen.current_cwd = \"/workspace/projects/design-system/Português/current\". \
            to_string();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));";
      Setup "let (width, height) = (40, 16);";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(width, \
            height)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget_ref(&screen, frame.area())) \
            .expect(\"render resized directory picker\");";
      Setup "let rendered = terminal.backend().to_string();";
      Check "assert!(rendered.contains(\"› 4. Always use current directory\"));";
      Check "assert!(rendered.contains(\"esc use session\"));";
      Check "assert_eq!(screen.selection(), None);";
      Snapshot "insta::assert_snapshot!(format!(\"cwd_picker_selected_{width}x{height}\" \
            ), rendered);";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Esc, KeyModifiers::NONE));";
      Check "assert_eq!(screen.selection(), Some(CwdSelection::Session));" ]

(* src/cwd_prompt.rs:488 *)
let cwd_prompt_omits_unusable_remembered_current_choice () =
  scenario
    [ Setup "let mut screen = CwdPromptScreen::new( FrameRequester::test_dummy(), \
            CwdPromptAction::Resume, \"/Users/example/current\".to_string(), \
            \"/Users/example/session\".to_string(), \
            \"/Users/example/current\".to_string(), /*allow_remember_current*/ false, );";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('4'), KeyModifiers::NONE));";
      Check "assert_eq!(screen.selection(), None);";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Up, KeyModifiers::NONE));";
      Check "assert_eq!(screen.highlighted, CwdSelection::SessionAndRemember);" ]

(* src/cwd_prompt.rs:505 *)
let cwd_prompt_ctrl_c_exits_instead_of_selecting () =
  scenario
    [ Setup "let mut screen = new_prompt();";
      Act "screen.handle_key(KeyEvent::new(KeyCode::Char('c'), KeyModifiers::CONTROL));";
      Check "assert_eq!(screen.selection(), None);";
      Check "assert!(screen.is_done());" ]

(* src/cwd_prompt.rs:513 *)
let cwd_prompt_remembered_choices_select_and_persist_matching_directory () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = ConfigBuilder::default() \
            .codex_home(temp_dir.path().to_path_buf()) .build() .await?;";
      Setup "let current_cwd = Path::new(\"/Users/example/current\");";
      Setup "let session_cwd = Path::new(\"/Users/example/session\");";
      Setup "let remembered_current_cwd = Path::new(\"/Users/example/launched\");";
      Check "for (key, expected_selection, expected_mode, expected_cwd) in [ ( '3', \
            CwdSelection::SessionAndRemember, \"session\", session_cwd, ), ( '4', \
            CwdSelection::CurrentAndRemember, \"current\", remembered_current_cwd, ), ] \
            { let mut screen = new_prompt(); \
            screen.handle_key(KeyEvent::new(KeyCode::Char(key), KeyModifiers::NONE)...";
      Act "Ok(())" ]

(* src/cwd_prompt.rs:564 *)
let cwd_prompt_persistence_failure_snapshot () =
  scenario
    [ Setup "let temp_dir = TempDir::new()?;";
      Setup "let config = ConfigBuilder::default() \
            .codex_home(temp_dir.path().to_path_buf()) .build() .await?;";
      Setup "let config_path = temp_dir.path().join(\"config.toml\");";
      Act "std::fs::create_dir(&config_path)?;";
      Setup "let error_line = persist_remembered_cwd_selection( \
            &crate::test_support::client_settings(&config), \
            CwdSelection::CurrentAndRemember, ) .await .expect(\"saving to a directory \
            should fail\");";
      Setup "let mut terminal = Terminal::new(VT100Backend::new(/*width*/ 100, \
            /*height*/ 1)).expect(\"terminal\");";
      Act "terminal .draw(|frame| frame.render_widget(error_line, frame.area())) \
            .expect(\"render persistence error\");";
      Setup "let rendered = terminal.backend().to_string();";
      Snapshot "insta::assert_snapshot!(\"cwd_prompt_persistence_failure\", rendered);";
      Act "Ok(())" ]

(* ---- src/daemon_recovery_tests.rs ---- *)

(* src/daemon_recovery_tests.rs:11 *)
let daemon_recovery_requires_explicit_restart_and_defaults_to_cancel () =
  scenario
    [ Setup "let issue = CompatibilityError { reason: \"This session requires \
            api_key_model_discovery to be enabled\".to_string(), restart_features: \
            Some(BTreeMap::from([ (\"api_key_model_discovery\".to_string(), true), \
            (\"code_mode_host\".to_string(), true), (\"instant_interrupt\".to_string(), \
            true), (\"mcp_oauth_refresh_coordination\".t...";
      Setup "let non_restartable = CompatibilityError { reason: \"code-mode host \
            fallback policy requires embedded mode\".to_string(), restart_features: \
            None, };";
      Snapshot "for (issue, managed, snapshot) in [ (&issue, true, \
            \"daemon_recovery_menu\"), (&issue, false, \
            \"unmanaged_daemon_recovery_menu\"), ( &non_restartable, true, \
            \"non_restartable_daemon_recovery_menu\", ), ] { let mut view = \
            recovery_view(issue, managed, &RuntimeKeymap::defaults()); let area = \
            Rect::new( /*x*/ 0, /*y*/ 0, /*w..." ]

(* ---- src/daemon_startup_tests.rs ---- *)

(* src/daemon_startup_tests.rs:9 *)
let feature_overrides_allow_daemon_without_allowing_arbitrary_config () =
  scenario
    [ Check "for (raw, eligible) in [ (\"features.app_server_websocket_compression=true \
            \", true), (\"features.app_server_websocket_compression=false\", true), \
            (\"features.worktrees='true'\", false), \
            (\"features={worktrees=true,shell_tool=false}\", true), \
            (\"suppress_unstable_features_warning=true\", true), \
            (\"suppress_unstable_features_war..." ]

(* src/daemon_startup_tests.rs:51 *)
let daemon_launch_telemetry_counts_one_failure_without_exposing_unknown_os_codes () =
  scenario
    [ Act "use opentelemetry_sdk::metrics::data::AggregatedMetrics;";
      Act "use opentelemetry_sdk::metrics::data::MetricData;";
      Act "use opentelemetry_sdk::metrics::data::ScopeMetrics;";
      Setup "let metrics = codex_otel::MetricsClient::new( \
            codex_otel::MetricsConfig::in_memory(\"test\", \"test\", \"1\", \
            Default::default()) .with_runtime_reader(), ) .unwrap();";
      Setup "let error = anyhow::Error::from(std::io::Error::from_raw_os_error(i32::MAX));";
      Setup "let home = TempDir::new().unwrap();";
      Act "daemon_telemetry::record_attempt(&metrics, home.path(), \
            &Err(error.into())).await;";
      Setup "let snapshot = metrics.snapshot().unwrap();";
      Setup "let mut counters = snapshot.scope_metrics().flat_map(ScopeMetrics::metrics);";
      Setup "let counter = counters.next().unwrap();";
      Check "assert_eq!(counter.name(), \"codex.daemon.start\");";
      Check "assert!(counters.next().is_none());";
      Setup "let AggregatedMetrics::U64(MetricData::Sum(sum)) = counter.data() else { \
            panic!(\"expected daemon attempt counter\"); };";
      Setup "let mut points = sum.data_points();";
      Setup "let point = points.next().unwrap();";
      Check "assert!(points.next().is_none());";
      Check "assert_eq!(point.value(), 1);";
      Setup "let tags: std::collections::BTreeMap<_, _> = point .attributes() .map(|a| \
            (a.key.as_str(), a.value.to_string())) .collect();";
      Check "assert_eq!(tags[\"outcome\"], \"failed\");";
      Check "assert_eq!(tags[\"failure_reason\"], \"other\");";
      Check "assert_eq!(tags[\"failure_stage\"], \"unknown\");";
      Check "assert_eq!(tags[\"os_error_kind\"], \"other\");" ]

(* src/daemon_startup_tests.rs:88 *)
let daemon_launch_telemetry_records_once_on_connection_update_or_early_return () =
  scenario
    [ Check "for mode in [Some(\"in_process\"), Some(\"update_requested\"), None] { let \
            observations = std::cell::RefCell::new(Vec::new()); let launch = \
            daemon_telemetry::Launch(Some(|actual| { \
            observations.borrow_mut().push(actual); Default::default() })); if let \
            Some(mode) = mode { launch.record(mode); } else { drop(launch); } ass..." ]

(* src/daemon_startup_tests.rs:108 *)
let daemon_feature_compatibility_respects_required_and_optional_attachment () =
  scenario
    [ Act "use codex_app_server_protocol::JSONRPCMessage;";
      Act "use futures::SinkExt;";
      Act "use futures::StreamExt;";
      Act "use serde_json::json;";
      Act "use tokio_tungstenite::tungstenite::Message;";
      Snapshot "for allow_embedded_fallback in [false, true] { for scenario in [ \
            \"matching\", \"search preference\", \"unreachable daemon\", \"conflicting \
            client\", \"explicit enable\", \"mixed flags\", \"missing enabled\", \
            \"managed\", \"legacy managed\", \"old requirements server\", \"unsupported \
            RPC\", ] { let cli_overrides = codex_utils_cli::CliCon...";
      Act "Ok(())" ]

(* src/daemon_startup_tests.rs:289 *)
let daemon_connection_rejects_unprotected_socket_before_handshake () =
  scenario
    [ Setup "let home = TempDir::new()?;";
      Setup "let parent = home.path().join(\"control\");";
      Act "std::fs::create_dir(&parent)?;";
      Setup "let socket_path = AbsolutePathBuf::from_absolute_path_checked(parent.join( \
            \"server.sock\"))?;";
      Setup "let mut listener = codex_uds::UnixListener::bind(socket_path.as_path()).awa \
            it?;";
      Setup "let target = AppServerTarget::LocalDaemon { allow_embedded_fallback: true, \
            endpoint: RemoteAppServerEndpoint::UnixSocket { socket_path }, };";
      Check "tokio::select! { result = app_server_connection::connect(&target) => \
            assert!(result.is_err()), _ = listener.accept() => panic!(\"unprotected \
            listener must not receive a connection\"), } Ok(())" ]

(* src/daemon_startup_tests.rs:307 *)
let daemon_startup_falls_back_only_for_implicit_endpoints () =
  scenario
    [ Check "for scenario in [ \"missing socket\", \"failed handshake\", \"explicit \
            endpoint\", \"required daemon\", ] { let home = TempDir::new()?; let mut \
            config = ConfigBuilder::default() .codex_home(home.path().to_path_buf()) \
            .build() .await?; config.sqlite = \
            codex_state::SqliteConfig::new_for_testing(config.codex_home.clone()); let...";
      Act "Ok(())" ]

(* src/daemon_startup_tests.rs:391 *)
let daemon_eligibility_preserves_launch_options_and_explains_exclusions () =
  scenario
    [ Act "use clap::Parser;";
      Check "for (args, expected) in [ (\"--no-daemon\", Some(\"--no-daemon\")), \
            (\"--worktree\", None), (\"--search\", None), (\"--search --no-daemon\", \
            Some(\"--no-daemon\")), (\"--worktree --no-daemon\", Some(\"--no-daemon\")), \
            (\"--oss\", None), (\"--oss --local-provider ollama -m custom\", None), \
            (\"--oss --local-provider lmstudio\", None), (\"--...";
      Setup "let cli = Cli::parse_from([\"codex\"]);";
      Check "for var in [\"CODEX_OSS_BASE_URL\", \"CODEX_OSS_PORT\"] { for (cli, \
            expected) in [ (&cli, None), ( &Cli::parse_from([\"codex\", \"--oss\"]), \
            Some(daemon_startup::OSS_ENDPOINT_EXCLUSION), ), ] { assert_eq!( \
            daemon_startup::exclusion( cli, &[], &LoaderOverrides::default(), \
            /*workload_identity_selected*/ false, |name| name == ...";
      Setup "let cli = Cli::parse_from([\"codex\", \"--search\"]);";
      Setup "let overrides = [(\"web_search\".into(), \
            toml::Value::String(\"live\".into()))];";
      Setup "let loader = LoaderOverrides { ignore_user_config: true, \
            ..Default::default() };";
      Check "for (kv, loader, workload, executor, expected) in [ ( &overrides[..], \
            LoaderOverrides::default(), false, None, \
            daemon_startup::CONFIG_OVERRIDE_EXCLUSION, ), (&[][..], loader, false, None, \
            \"custom configuration loader\"), ( &[][..], LoaderOverrides::default(), \
            true, None, \"workload identity\", ), ( &[][..], LoaderOverr..." ]

(* src/daemon_startup_tests.rs:485 *)
let daemon_exclusion_warning_snapshot () =
  scenario
    [ Act "use crate::history_cell::HistoryCell;";
      Setup "let cell = crate::history_cell::StartupWarningsCell::new(vec![ \"Running \
            without the shared background server: --strict-config requires embedded \
            mode.\" .into(), format!( \"Running without the shared background server: {} \
            requires embedded mode.\", daemon_startup::WSL_DRVFS_EXCLUSION ), format!( \
            \"Running without the sha...";
      Setup "let text = cell .transcript_lines(/*width*/ 80) .iter() \
            .map(ToString::to_string) .collect::<Vec<_>>() .join(\"\\n\");";
      Snapshot "insta::assert_snapshot!(\"daemon_exclusion_warning\", text);" ]

let all_scenarios =
  [ app_scoped_key_path_quotes_dotted_app_ids ();
    trusted_project_edit_targets_project_trust_level ();
    remote_project_trust_guards_thread_start_and_preserves_repository_decisions ();
    format_config_error_preserves_server_validation_message ();
    effective_defaults_accept_foreign_layer_paths ();
    with_screen_size_and_cursor_position_for_test ();
    set_screen_size_for_test ();
    transcript_images_survive_unrelated_redraws_and_are_removed_for_overlays ();
    native_kitty_moves_an_image_without_resending_other_visible_images ();
    get_cursor_position ();
    append_lines ();
    scroll_region_up ();
    scroll_region_down ();
    invalidate_viewport_repaints_default_style_spaces_over_stale_terminal_cells ();
    leaving_alternate_screen_repaints_restored_inline_viewport ();
    terminal_size_tracks_pty_resizes_and_falls_back_for_non_terminals ();
    ordinary_redraws_with_known_size_do_not_query_backend_size ();
    resize_draw_applies_event_dimensions_without_querying_backend_size ();
    diff_buffers_only_updates_changed_cells_when_row_tails_are_unchanged ();
    diff_buffers_does_not_emit_clear_to_end_for_full_width_row ();
    diff_buffers_clear_to_end_starts_after_wide_char ();
    terminal_draw_coalesces_wrapped_hyperlink_output ();
    diff_buffers_emits_always_update_cells ();
    diff_buffers_clears_styled_trailing_cell_replaced_by_forced_width_cell ();
    terminal_draw_moves_cursor_before_showing_it ();
    reset_cursor_style_emits_default_user_shape ();
    last_rendered_buffer ();
    new_prompt ();
    cwd_prompt_snapshot ();
    cwd_prompt_fork_snapshot ();
    cwd_prompt_remote_exec_snapshot ();
    cwd_prompt_remembered_current_snapshot ();
    cwd_prompt_selects_session_by_default ();
    cwd_prompt_can_select_current ();
    narrow_picker_keeps_selected_choice_and_escape_uses_session ();
    cwd_prompt_omits_unusable_remembered_current_choice ();
    cwd_prompt_ctrl_c_exits_instead_of_selecting ();
    cwd_prompt_remembered_choices_select_and_persist_matching_directory ();
    cwd_prompt_persistence_failure_snapshot ();
    daemon_recovery_requires_explicit_restart_and_defaults_to_cancel ();
    feature_overrides_allow_daemon_without_allowing_arbitrary_config ();
    daemon_launch_telemetry_counts_one_failure_without_exposing_unknown_os_codes ();
    daemon_launch_telemetry_records_once_on_connection_update_or_early_return ();
    daemon_feature_compatibility_respects_required_and_optional_attachment ();
    daemon_connection_rejects_unprotected_socket_before_handshake ();
    daemon_startup_falls_back_only_for_implicit_endpoints ();
    daemon_eligibility_preserves_launch_options_and_explains_exclusions ();
    daemon_exclusion_warning_snapshot () ]

(* ---- executable semantic pins ---- *)
(* custom-terminal rect geometry, trust-entry quoting
   for dotted cwd paths, and daemon recovery defaulting
   to Cancel (never the destructive choice). *)
let config_terminal_cwd_daemon_pin =
  let module T = Codex_custom_terminal_paint in
  T.rect_intersection
    { T.rx = 0; T.ry = 0; T.rwidth = 10; T.rheight = 4 }
    { T.rx = 8; T.ry = 2; T.rwidth = 10; T.rheight = 4 }
  = { T.rx = 8; T.ry = 2; T.rwidth = 2; T.rheight = 2 }
  && T.rect_contains
       { T.rx = 2; T.ry = 3; T.rwidth = 4; T.rheight = 2 }
       { T.x = 5; T.y = 4 }
  && not
       (T.rect_contains
          { T.rx = 2; T.ry = 3; T.rwidth = 4; T.rheight = 2 }
          { T.x = 6; T.y = 4 })
  && Codex_onboarding_resume_pager.trust_config_entry
       "/tmp/a.b"
     = "[projects.\"/tmp/a.b\"]\ntrust_level = \"trusted\"\n"
