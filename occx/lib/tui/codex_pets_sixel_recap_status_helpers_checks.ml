(* codex pets sixel recap status helpers checks: body transcription.
   Upstream: pets sixel, recap, status helpers/rate-limits/remote-connection tests
   at 52baeae (29 declarations), as ordered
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

(* ---- src/pets/sixel.rs ---- *)

(* src/pets/sixel.rs:255 *)
let expected_transparent_background_dcs_const =
  "const EXPECTED_TRANSPARENT_BACKGROUND_DCS: &str = \"\\x1bP9;1;0q\";"

(* src/pets/sixel.rs:258 *)
let encodes_red_pixel_with_palette_and_pixel_data () =
  scenario
    [ Setup "let sixel = encode_rgba(&[255, 0, 0, 255], /*width*/ 1, /*height*/ \
            1).unwrap();";
      Setup "let sixel = String::from_utf8(sixel).unwrap();";
      Check "assert_eq!( sixel, format!(\"{EXPECTED_TRANSPARENT_BACKGROUND_DCS}\\\"1;1;1 \
            ;1#224;2;100;0;0#224@\\x1b\\\\\") );" ]

(* src/pets/sixel.rs:269 *)
let transparent_pixels_do_not_emit_palette_or_pixel_data () =
  scenario
    [ Setup "let sixel = encode_rgba(&[255, 0, 0, 0], /*width*/ 1, /*height*/ 1).unwrap();";
      Setup "let sixel = String::from_utf8(sixel).unwrap();";
      Check "assert_eq!( sixel, format!(\"{EXPECTED_TRANSPARENT_BACKGROUND_DCS}\\\"1;1;1 \
            ;1\\x1b\\\\\") );" ]

(* src/pets/sixel.rs:280 *)
let multi_band_images_advance_to_next_sixel_band () =
  scenario
    [ Setup "let mut rgba = Vec::new();";
      Act "for _ in 0..7 { rgba.extend_from_slice(&[255, 0, 0, 255]); }";
      Setup "let sixel = encode_rgba(&rgba, /*width*/ 1, /*height*/ 7).unwrap();";
      Setup "let sixel = String::from_utf8(sixel).unwrap();";
      Check "assert_eq!( sixel, format!( \
            \"{EXPECTED_TRANSPARENT_BACKGROUND_DCS}\\\"1;1;1;7#224;2;100;0;0#224~$-#224@ \
            \\x1b\\\\\" ) );" ]

(* src/pets/sixel.rs:298 *)
let repeated_cells_use_sixel_run_length_encoding () =
  scenario
    [ Setup "let mut rgba = Vec::new();";
      Act "for _ in 0..4 { rgba.extend_from_slice(&[255, 0, 0, 255]); }";
      Setup "let sixel = encode_rgba(&rgba, /*width*/ 4, /*height*/ 1).unwrap();";
      Setup "let sixel = String::from_utf8(sixel).unwrap();";
      Check "assert!(sixel.contains(\"#224!4@\"));" ]

(* src/pets/sixel.rs:311 *)
let rejects_mismatched_rgba_buffer_length () =
  scenario
    [ Setup "let err = encode_rgba(&[255, 0, 0], /*width*/ 1, /*height*/ 1).unwrap_err();";
      Check "assert_eq!(err.to_string(), \"sixel RGBA buffer has 3 bytes, expected 4\");" ]

(* ---- src/recap/recap_tests.rs ---- *)

(* src/recap/recap_tests.rs:28 *)
let invitation_navigates_with_arrows_and_accepts_with_enter () =
  scenario
    [ Setup "let (mut chat, _tx, mut rx, _ops) = \
            make_chatwidget_manual_with_sender().await;";
      Act "chat.offer_year_recap();";
      Setup "let _ = render_bottom_popup(&chat, /*width*/ 80);";
      Act "chat.handle_key_event(KeyCode::Down.into());";
      Snapshot "insta::assert_snapshot!( \"year_recap_invitation\", \
            normalize_snapshot_paths(render_bottom_popup(&chat, /*width*/ 80)) );";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv(), Ok(AppEvent::YearRecap(Action::Dismiss)) ));";
      Act "chat.handle_key_event(KeyCode::Up.into());";
      Act "chat.handle_key_event(KeyCode::Enter.into());";
      Check "assert!(matches!( rx.try_recv(), Ok(AppEvent::YearRecap(Action::Watch)) ));";
      Act "chat.bottom_pane.set_disable_paste_burst(/*disabled*/ true);";
      Act "chat.handle_key_event(KeyCode::Char('2').into());";
      Check "assert_eq!(chat.bottom_pane.composer_text(), \"2\");" ]

(* src/recap/recap_tests.rs:55 *)
let usage_menu_keeps_the_recap_available_after_watching () =
  scenario
    [ Act "use crate::status::remote_connection::RemoteConnectionStatus;";
      Setup "let (mut chat, _tx, mut rx, _ops) = \
            make_chatwidget_manual_with_sender().await;";
      Act "crate::chatwidget::tests::helpers::set_chatgpt_auth(&mut chat);";
      Act "chat.thread_id = Some(ThreadId::new());";
      Setup "let today = \"2026-12-12\".parse()?;";
      Act "chat.remote_connection = Some(RemoteConnectionStatus { address: \
            \"local\".into(), version: None, is_local_daemon: true, is_managed_daemon: \
            false, });";
      Setup "let home = tempfile::tempdir()?;";
      Setup "let path = home.path().join(\"config.toml\");";
      Act "chat.local_settings.codex_home = \
            AbsolutePathBuf::from_absolute_path(home.path())?;";
      Act "chat.local_settings.user_config_path = \
            chat.local_settings.codex_home.join(\"work.config.toml\");";
      Check "assert!(chat.year_recap_idle());";
      Act "chat.record_year_recap_seen().await;";
      Setup "let saved: toml::Value = toml::from_str(&fs::read_to_string(path)?)?;";
      Check "assert_eq!(saved[\"tui\"][\"recap_2026_seen\"].as_bool(), Some(true));";
      Check "assert!(!chat.year_recap_idle());";
      Act "chat.show_selection_view(chat.usage_menu_params(today));";
      Snapshot "insta::assert_snapshot!(\"usage_year_recap\", render_bottom_popup(&chat, \
            /*width*/ 80));";
      Act "chat.handle_key_event(KeyCode::Char('3').into());";
      Check "assert!(matches!( rx.try_recv(), Ok(AppEvent::YearRecap(Action::Replay)) ));";
      Check "assert!(chat.year_recap_usage_item(\"2027-01-31\".parse()?).is_some());";
      Check "assert!(chat.year_recap_usage_item(\"2027-02-01\".parse()?).is_none());";
      Act "chat.set_local_worktree_operations(/*enabled*/ false);";
      Check "assert!(chat.year_recap_usage_item(\"2027-01-31\".parse()?).is_none());";
      Act "chat.set_local_worktree_operations(/*enabled*/ true);";
      Act "chat.remote_connection.as_mut().unwrap().is_local_daemon = false;";
      Check "assert!(chat.year_recap_usage_item(today).is_none());";
      Act "Ok(())" ]

(* src/recap/recap_tests.rs:96 *)
let counts_local_prompts_but_skips_side_chats_and_other_accounts () =
  scenario
    [ Setup "let home = tempfile::tempdir()?;";
      Setup "let sessions = home.path().join(\"sessions\");";
      Setup "let archive = home.path().join(\"archived_sessions\");";
      Act "fs::create_dir(&sessions)?;";
      Act "fs::create_dir(&archive)?;";
      Setup "let first = ThreadId::new();";
      Act "for (directory, id, extra) in [ (&sessions, first, json!({})), (&archive, \
            ThreadId::new(), json!({})), ( &sessions, ThreadId::new(), \
            json!({\"forked_from_id\": first, \"forked_from_ordinal_exclusive\": 3}), ), \
            ( &sessions, ThreadId::new(), json!({\"thread_source\": \"tui_side_chat\"}), \
            ), ( &sessions, ThreadId::new(), json!...";
      Setup "let account = account();";
      Setup "let stats = history::collect(home.path(), &account, |_, _| {}).await?;";
      Check "assert_eq!( (stats.conversations, stats.prompts, stats.streak()), (3, 15, \
            2) );";
      Check "assert_eq!((stats.tokens, stats.images, stats.tools), (300, 6, 21));";
      Check "assert!(stats.eligible());";
      Setup "let cancel = CancellationToken::new();";
      Check "assert!(!history::should_invite(home.path(), &cancel));";
      Check "// The invitation only needs filenames, including those of archived, \
            compressed sessions. for day in [4, 4, 5, 6, 6] { let id = ThreadId::new(); \
            fs::write( archive.join(format!(\"rollout-2026-03-0{day}T13-00-00-{id}.jsonl \
            .zst\")), [], )?; } assert!(!history::should_invite(home.path(), &cancel));";
      Act "fs::write( sessions.join(format!( \"rollout-2026-03-07T13-00-00-{}.jsonl\", \
            ThreadId::new() )), [], )?;";
      Check "assert!(history::should_invite(home.path(), &cancel));";
      Act "cancel.cancel();";
      Check "assert!(!history::should_invite(home.path(), &cancel));";
      Act "// A file in place of a directory forces read_dir to fail even when running \
            as root. fs::rename(&archive, home.path().join(\"saved_archive\"))?;";
      Act "fs::write(&archive, [])?;";
      Setup "let active = history::collect(home.path(), &account, |_, _| {}).await?;";
      Check "assert_eq!((active.conversations, active.prompts), (2, 10));";
      Act "Ok(())" ]

(* src/recap/recap_tests.rs:225 *)
let player_prompts () =
  scenario
    [ Setup "let film = Film::new(Stats::default());";
      Setup "let mut screen = vt100::Parser::new( /*rows*/ 12, /*cols*/ 72, \
            /*scrollback_len*/ 0, );";
      Setup "let mut screens = Vec::new();";
      Act "for (cols, rows, completed, time, hint) in [ (72, 12, 10_666, 3.9, \
            player::Hint::Mute), (28, 10, 10_666, 3.9, player::Hint::Cancel), (72, 12, \
            10_666, 4., player::Hint::Mute), (72, 12, 15_000, 12., \
            player::Hint::Unmute), (28, 4, 22_674, 18., player::Hint::Cancel), ] { let \
            mut loading = vt100::Parser::new(rows, cols, ...";
      Setup "let mut overlay = display::Overlay::default();";
      Act "player::caption( &mut overlay, film.cards.last().unwrap(), display::viewport( \
            /*columns*/ 72, /*rows*/ 11, /*cell_ratio*/ 0.5, ), )?;";
      Setup "let mut frame = overlay.bytes;";
      Act "player::Hint::Mute.draw(&mut frame, /*cols*/ 72, /*rows*/ 12)?;";
      Act "screen.process(&frame);";
      Setup "let playback = screen.screen().contents();";
      Act "screens.push(playback.clone());";
      Act "frame.clear();";
      Act "player::Hint::Replay.draw(&mut frame, /*cols*/ 72, /*rows*/ 12)?;";
      Act "screen.process(&frame);";
      Act "screens.push(screen.screen().contents());";
      Act "// Sample the lead-in, both ends of /usage, and the replay shortcut. let \
            colors = [1, 19, 24, 42].map(|col| screen.screen().cell(/*row*/ 11, \
            col).unwrap().fgcolor());";
      Setup "let blue = vt100::Color::Rgb(155, 187, 187);";
      Setup "let white = vt100::Color::Rgb(255, 255, 255);";
      Check "assert_eq!(colors, [blue, white, white, blue]);";
      Check "// Replaying and toggling sound in place must replace the whole footer. for \
            hint in [player::Hint::Unmute, player::Hint::Mute] { frame.clear(); \
            hint.draw(&mut frame, /*cols*/ 72, /*rows*/ 12)?; screen.process(&frame); } \
            assert_eq!(screen.screen().contents(), playback);";
      Setup "let mut narrow = vt100::Parser::new(/*rows*/ 1, /*cols*/ 28, \
            /*scrollback_len*/ 0);";
      Act "frame.clear();";
      Act "player::Hint::Replay.draw(&mut frame, /*cols*/ 28, /*rows*/ 1)?;";
      Act "narrow.process(&frame);";
      Act "screens.push(narrow.screen().contents());";
      Snapshot "insta::assert_snapshot!(\"recap_player_prompts\", \
            screens.join(\"\\n---\\n\"));";
      Act "Ok(())" ]

(* src/recap/recap_tests.rs:297 *)
let marine_details () =
  scenario
    [ Act "// Sample the open water, manta, solo bell and both siphonophores. let mut \
            detail = String::new();";
      Act "for (scene, time, left, top, threshold) in [ (film::Scene::Opening, 5., 202, \
            16, 36), (film::Scene::Rays, 0., 232, 40, 44), (film::Scene::Model, 3., 207, \
            29, 100), (film::Scene::Colony, 4., 196, 40, 44), (film::Scene::Curl, 4., \
            180, 38, 80), ] { let frame = ocean::render(scene, time, /*progress*/ 0.5); \
            writeln!(deta...";
      Snapshot "insta::assert_snapshot!(\"recap_marine_details\", detail);" ]

(* src/recap/recap_tests.rs:321 *)
let farewell_blossom () =
  scenario
    [ Act "// Sample the 240-pixel mark at a 1:2 character aspect ratio. let mask = \
            crate::empty_state_animation::blossom_coverage(0.0..240.0, 0.0..240.0);";
      Setup "let mut silhouette = String::new();";
      Act "for row in mask.as_chunks::<240>().0.iter().skip(6).step_by(12) { for \
            &coverage in row.iter().skip(3).step_by(6) { silhouette.push(if coverage >= \
            0.5 { '█' } else { '·' }); } silhouette.push('\\n'); }";
      Snapshot "insta::assert_snapshot!(\"recap_blossom\", silhouette);" ]

(* src/recap/recap_tests.rs:334 *)
let caption_screen () =
  scenario
    [ Setup "let mut overlay = display::Overlay::default();";
      Setup "let view = display::viewport(columns.into(), /*rows*/ 12, /*cell_ratio*/ 0.5);";
      Check "assert!(player::caption(&mut overlay, card, view).unwrap());";
      Setup "let mut screen = vt100::Parser::new(/*rows*/ 12, columns, \
            /*scrollback_len*/ 0);";
      Act "screen.process(&overlay.bytes);";
      Act "screen" ]

(* src/recap/recap_tests.rs:344 *)
let optional_scenes_and_cues_follow_activity () =
  scenario
    [ Setup "let short = Film::new(Stats::default());";
      Check "assert!(short.cues.windows(2).all(|w| w[0] < w[1]));";
      Setup "let mut stats = Stats { tokens: 259_000_000_000, agents: 2, goals: 100, \
            longest_thread: (40, 1234), longest_goal: 2 * 86400 + 5 * 3600, tools: 2, \
            ..Stats::default() };";
      Act "for (name, date, count) in [ (\"first\", \"2026-03-01\", 2), \
            (\"my-custom-model-with-a-long-name\", \"2026-04-01\", 9), (\"later\", \
            \"2026-05-01\", 9), ] { stats.models.insert( name.to_owned(), \
            (format!(\"{date}T12:00:00Z\").parse().unwrap(), count), ); }";
      Setup "let without_work = Film::new(Stats { models: stats.models.clone(), images: \
            1, ..Stats::default() });";
      Setup "let film = Film::new(stats);";
      Setup "let scenes = |film: &Film| film.cards.iter().map(|card| \
            card.scene).collect::<Vec<_>>();";
      Setup "let sparse = Film::new(Stats { weekdays: [1, 0, 0, 0, 0, 0, 0], goals: 1, \
            ..Stats::default() });";
      Setup "let order = format!( \"Minimal: {:?}\\nRhythm and goals: {:?}\\nModels and \
            images: {:?}\\nModels, work and goals: {:?}\", scenes(&short), \
            scenes(&sparse), scenes(&without_work), scenes(&film) );";
      Snapshot "insta::assert_snapshot!(\"recap_scene_order\", order);";
      Setup "let card = |title: &str| film.cards.iter().find(|c| c.title == \
            title).unwrap();";
      Setup "let screen = caption_screen(card(\"Your favorite model\"), /*columns*/ 48);";
      Snapshot "insta::assert_snapshot!(\"recap_favorite_model\", \
            screen.screen().contents());";
      Setup "let screen = caption_screen(card(\"Your persistence\"), /*columns*/ 30);";
      Snapshot "insta::assert_snapshot!(\"recap_narrow_persistence\", \
            screen.screen().contents());";
      Setup "let screen = caption_screen(card(\"Your work\"), /*columns*/ 72);";
      Snapshot "insta::assert_snapshot!(\"recap_work\", screen.screen().contents());";
      Check "assert!(film.seconds > short.seconds);";
      Check "assert!(film.cues.windows(2).all(|w| w[0] < w[1]));" ]

(* src/recap/recap_tests.rs:398 *)
let work_captions_agree_with_their_counts () =
  scenario
    [ Check "for (tokens, expected) in [ (1, \"1 token\"), (1_250_000, \"1.25 million \
            tokens\"), (999_500_000_000, \"1 trillion tokens\"), ] { let film = \
            Film::new(Stats { tokens, tools: 1, agents: 1, ..Stats::default() }); let \
            work = film.cards.iter().find(|c| c.title == \"Your work\").unwrap(); \
            assert_eq!(work.lines, [expected, \"1 too..." ]

(* ---- src/status/helpers.rs ---- *)

(* src/status/helpers.rs:192 *)
let test_config () =
  scenario
    [ Act "ConfigBuilder::default() .codex_home(codex_home.path().to_path_buf()) \
            .fallback_cwd(Some(cwd.path().to_path_buf())) .build() .await .expect(\"load \
            config\")" ]

(* src/status/helpers.rs:202 *)
let plan_type_display_name_remaps_display_labels () =
  scenario
    [ Setup "let cases = [ (PlanType::Free, \"Free\"), (PlanType::Go, \"Go\"), \
            (PlanType::Plus, \"Plus\"), (PlanType::Pro, \"Pro 200\"), \
            (PlanType::ProLite, \"Pro 100\"), (PlanType::ProMax, \"Pro 500\"), \
            (PlanType::Team, \"Business\"), (PlanType::SelfServeBusinessUsageBased, \
            \"Business\"), (PlanType::Business, \"Enterprise\"), (PlanType::Enterpri...";
      Check "for (plan_type, expected) in cases { \
            assert_eq!(plan_type_display_name(plan_type), expected); }";
      Snapshot "insta::assert_snapshot!( \
            plan_type_display_name(PlanType::SelfServeBusinessProLite), @\"Business \
            Premium\" );";
      Snapshot "insta::assert_snapshot!( \"education_plan_display_names\", \
            [PlanType::Edu, PlanType::EduPlus, PlanType::EduPro] \
            .map(plan_type_display_name) .join(\"\\n\") );";
      Snapshot "insta::assert_snapshot!( [PlanType::Sci, PlanType::SciPlus] \
            .map(plan_type_display_name) .join(\"\\n\"), @\"Academic \
            Researchers\\nAcademic Researchers Plus\" );" ]

(* src/status/helpers.rs:242 *)
let format_directory_display_truncates_halfwidth_sound_marks () =
  scenario
    [ Setup "let directory = Path::new(\"workspace\").join(\"ｶﾞ\").join(\"project\");";
      Setup "let max_width = display_width(directory.to_string_lossy().as_ref()) - 1;";
      Setup "let formatted = format_directory_display(&directory, Some(max_width));";
      Snapshot "insta::assert_snapshot!(formatted.replace('\\\\', \"/\"), \
            @\"workspace/…/project\");" ]

(* src/status/helpers.rs:251 *)
let compose_agents_summary_includes_global_agents_path () =
  scenario
    [ Setup "let codex_home = TempDir::new().expect(\"temp codex home\");";
      Setup "let cwd = TempDir::new().expect(\"temp cwd\");";
      Setup "let global_agents_path = codex_home.path().join(\"global.md\");";
      Setup "let config = test_config(&codex_home, &cwd).await;";
      Check "assert_eq!( compose_agents_summary( &config, \
            &[PathUri::from_abs_path(&global_agents_path.abs())] ), \
            format_directory_display(&global_agents_path, /*max_width*/ None) );" ]

(* src/status/helpers.rs:267 *)
let compose_agents_summary_collapses_home_and_preserves_project_relative_paths () =
  scenario
    [ Setup "let Some(home) = dirs::home_dir() else { return; };";
      Setup "let codex_home = TempDir::new().expect(\"temp codex home\");";
      Setup "let cwd = TempDir::new().expect(\"temp cwd\");";
      Setup "let mut config = test_config(&codex_home, &cwd).await;";
      Act "config.cwd = home.join(\"workspace\").join(\"project\").abs();";
      Setup "let paths = [ home.join(\".codex\").join(\"AGENTS.md\"), \
            home.join(\"workspace\").join(\"AGENTS.md\"), \
            config.cwd.join(\"AGENTS.md\").to_path_buf(), \
            config.cwd.join(\"nested\").join(\"AGENTS.md\").to_path_buf(), ] .map(|path| \
            PathUri::from_abs_path(&path.abs()));";
      Setup "let summary = compose_agents_summary(&config, &paths);";
      Snapshot "insta::assert_snapshot!( summary.replace('\\\\', \"/\"), \
            @\"~/.codex/AGENTS.md, ../AGENTS.md, AGENTS.md, nested/AGENTS.md\" );" ]

(* src/status/helpers.rs:293 *)
let compose_agents_summary_names_global_agents_override () =
  scenario
    [ Setup "let codex_home = TempDir::new().expect(\"temp codex home\");";
      Setup "let cwd = TempDir::new().expect(\"temp cwd\");";
      Setup "let override_path = codex_home.path().join(\"override.md\");";
      Setup "let config = test_config(&codex_home, &cwd).await;";
      Check "assert_eq!( compose_agents_summary(&config, \
            &[PathUri::from_abs_path(&override_path.abs())]), \
            format_directory_display(&override_path, /*max_width*/ None) );" ]

(* src/status/helpers.rs:306 *)
let compose_agents_summary_shows_relative_native_and_full_foreign_paths () =
  scenario
    [ Setup "let codex_home = TempDir::new().expect(\"temp codex home\");";
      Setup "let cwd = TempDir::new().expect(\"temp cwd\");";
      Setup "let config = test_config(&codex_home, &cwd).await;";
      Setup "let native_source = PathUri::from_abs_path(&config.cwd.join(\"AGENTS.md\"));";
      Setup "let foreign_source = if cfg!(windows) { \
            PathUri::parse(\"file:///remote%20workspace/AGENTS.md\") .expect(\"POSIX \
            instruction source\") } else { \
            PathUri::parse(\"file:///C:/remote%20workspace/AGENTS.md\") \
            .expect(\"Windows instruction source\") };";
      Setup "let summary = compose_agents_summary(&config, &[native_source, \
            foreign_source]);";
      Snapshot "if cfg!(windows) { insta::assert_snapshot!(summary, @r\"AGENTS.md, \
            /remote workspace/AGENTS.md\"); } else { insta::assert_snapshot!(summary, \
            @r\"AGENTS.md, C:\\remote workspace\\AGENTS.md\"); }" ]

(* src/status/helpers.rs:328 *)
let compose_agents_summary_orders_global_before_project_agents () =
  scenario
    [ Setup "let codex_home = TempDir::new().expect(\"temp codex home\");";
      Setup "let cwd = TempDir::new().expect(\"temp cwd\");";
      Setup "let global_agents_path = codex_home.path().join(\"global.md\");";
      Setup "let project_agents_path = cwd.path().join(\"project.md\");";
      Setup "let config = test_config(&codex_home, &cwd).await;";
      Setup "let summary = compose_agents_summary( &config, &[ \
            PathUri::from_abs_path(&global_agents_path.clone().abs()), \
            PathUri::from_abs_path(&project_agents_path.clone().abs()), ], );";
      Setup "let mut paths = summary.split(\", \");";
      Check "assert_eq!( paths.next(), Some(format_directory_display(&global_agents_path \
            , /*max_width*/ None).as_str()) );";
      Setup "let project_path = paths.next().expect(\"project agents path\");";
      Check "assert!(project_path.ends_with(\"project.md\"));";
      Check "assert_eq!(paths.next(), None);" ]

(* ---- src/status/rate_limits.rs ---- *)

(* src/status/rate_limits.rs:553 *)
let non_codex_single_limit_renders_combined_row () =
  scenario
    [ Setup "let now = Local::now();";
      Setup "let codex = RateLimitSnapshotDisplay { limit_id: \"codex\".to_string(), \
            limit_name: \"codex\".to_string(), normal_model_slug: None, captured_at: \
            now, primary: Some(window(/*used_percent*/ 10.0)), secondary: None, credits: \
            Some(CreditsSnapshotDisplay { has_credits: true, unlimited: false, balance: \
            Some(\"25\".to_string()),...";
      Setup "let other = RateLimitSnapshotDisplay { limit_id: \
            \"codex-other\".to_string(), limit_name: \"codex-other\".to_string(), \
            normal_model_slug: None, captured_at: now, primary: \
            Some(window(/*used_percent*/ 20.0)), secondary: None, credits: \
            Some(CreditsSnapshotDisplay { has_credits: true, unlimited: false, balance: \
            Some(\"99\".t...";
      Setup "let rows = match compose_rate_limit_data_many(&[codex, other], now) { \
            StatusRateLimitData::Available(rows) => rows, other => panic!(\"unexpected \
            status: {other:?}\"), };";
      Setup "let labels: Vec<String> = rows.iter().map(|row| row.label.clone()).collect();";
      Check "assert_eq!( labels, vec![ \"5h limit\".to_string(), \
            \"Credits\".to_string(), \"codex-other 5h limit\".to_string(), \
            \"Credits\".to_string(), ] );";
      Check "assert_eq!(rows.iter().filter(|row| row.label == \"Credits\").count(), 2);" ]

(* src/status/rate_limits.rs:603 *)
let non_codex_multi_limit_keeps_group_row () =
  scenario
    [ Setup "let now = Local::now();";
      Setup "let other = RateLimitSnapshotDisplay { limit_id: \
            \"codex-other\".to_string(), limit_name: \"codex-other\".to_string(), \
            normal_model_slug: None, captured_at: now, primary: \
            Some(RateLimitWindowDisplay { captured_at: now, used_percent: 20.0, \
            resets_at_unix: None, resets_at: Some(\"soon\".to_string()), window_minutes: \
            Some(60...";
      Setup "let rows = match compose_rate_limit_data_many(&[other], now) { \
            StatusRateLimitData::Available(rows) => rows, other => panic!(\"unexpected \
            status: {other:?}\"), };";
      Setup "let labels: Vec<String> = rows.iter().map(|row| row.label.clone()).collect();";
      Check "assert_eq!( labels, vec![ \"codex-other limit\".to_string(), \"Usage \
            limit\".to_string(), \"Secondary usage limit\".to_string(), ] );" ]

(* ---- src/status/remote_connection.rs ---- *)

(* src/status/remote_connection.rs:182 *)
let remote_connection_status_value_formats_display_value () =
  scenario
    [ Check "assert_eq!( remote_connection_status_value(&AppServerTarget::Embedded, \
            Some(\"1.2.3\")), None );";
      Setup "let websocket_target = AppServerTarget::Remote { endpoint: \
            RemoteAppServerEndpoint::WebSocket { websocket_url: \
            \"ws://user:secret@127.0.0.1:4500/?token=abc#frag\".to_string(), auth_token: \
            Some(\"abc\".to_string()), }, };";
      Check "assert_eq!( remote_connection_status_value(&websocket_target, \
            Some(\"1.2.3\")), Some(RemoteConnectionStatus { address: \
            \"ws://127.0.0.1:4500/\".to_string(), version: Some(\"v1.2.3\".to_string()), \
            is_local_daemon: false, is_managed_daemon: false, }) );";
      Setup "let socket_path = AbsolutePathBuf::relative_to_current_dir(\"codex.sock\")?;";
      Setup "let daemon_target = AppServerTarget::LocalDaemon { allow_embedded_fallback: \
            true, endpoint: RemoteAppServerEndpoint::UnixSocket { socket_path: \
            socket_path.clone(), }, };";
      Check "assert_eq!( remote_connection_status_value(&daemon_target, \
            /*server_version*/ None), Some(RemoteConnectionStatus { address: \
            format!(\"unix://{}\", socket_path.display()), version: None, \
            is_local_daemon: true, is_managed_daemon: false, }) );";
      Setup "let remote_socket_target = AppServerTarget::Remote { endpoint: \
            RemoteAppServerEndpoint::UnixSocket { socket_path: socket_path.clone(), }, };";
      Check "assert_eq!( remote_connection_status_value(&remote_socket_target, \
            Some(\"1.2.3\")), Some(RemoteConnectionStatus { address: \
            format!(\"unix://{}\", socket_path.display()), version: \
            Some(\"v1.2.3\".to_string()), is_local_daemon: false, is_managed_daemon: \
            false, }) );";
      Act "Ok(())" ]

(* src/status/remote_connection.rs:238 *)
let server_version_notice_uses_client_release_policy () =
  scenario
    [ Check "assert_eq!( server_version_notice(\"0.153.0\", Some(\"0.152.1\")), Some(\"A \
            background Codex service is running v0.152.1, older than your Codex CLI \
            v0.153.0.\".to_string()) );";
      Check "assert_eq!(server_version_notice(\"0.153.0\", Some(\"0.153.0\")), None);";
      Check "assert_eq!( server_version_notice(\"0.0.0\", Some(\"0.152.1\")), Some(\"A \
            background Codex service is running v0.152.1, different from your Codex CLI \
            v0.0.0.\".to_string()) );";
      Check "assert_eq!(server_version_notice(\"0.153.0\", /*server*/ None), None);";
      Check "assert_eq!( server_version_notice(\"0.153.0-alpha.10\", \
            Some(\"0.153.0-alpha.9\")), Some(\"A background Codex service is running \
            v0.153.0-alpha.9, older than your Codex CLI \
            v0.153.0-alpha.10.\".to_string()) );";
      Check "for server in [\"0.153.0-alpha.10\", \"0.153.0-alpha.11\", \"0.153.0\"] { \
            assert_eq!( server_version_notice(\"0.153.0-alpha.10\", Some(server)), None \
            ); }";
      Check "assert_eq!( server_version_notice(\"0.155.0-alpha.12\", Some(\"0.156.0\")), \
            Some(\"A background Codex service is running v0.156.0, different from your \
            Codex CLI v0.155.0-alpha.12.\".to_string()) );" ]

(* src/status/remote_connection.rs:266 *)
let update_command_is_only_suggested_for_implicit_local_daemon () =
  scenario
    [ Setup "let endpoint = RemoteAppServerEndpoint::UnixSocket { socket_path: \
            AbsolutePathBuf::relative_to_current_dir(\"codex.sock\")?, };";
      Setup "let local = AppServerTarget::LocalDaemon { allow_embedded_fallback: true, \
            endpoint: endpoint.clone(), };";
      Setup "let remote = AppServerTarget::Remote { endpoint };";
      Setup "let settings = codex_config::types::Tui { show_server_version_notice: true, \
            ..Default::default() };";
      Setup "let notice = |target| { pending_server_version_notice( &settings, target, \
            /*daemon_updates_allowed*/ true, /*server_home*/ None, \
            \"0.153.0-alpha.10.1\", Some(\"0.153.0-alpha.9.2\"), /*last_shown*/ None, ) \
            .map(|(notice, _)| notice) };";
      Setup "let remote_notice = server_version_notice(\"0.153.0-alpha.10.1\", \
            Some(\"0.153.0-alpha.9.2\")).unwrap();";
      Check "assert_eq!( notice(&remote), Some(ServerVersionNotice { message: \
            remote_notice.clone(), offer_update: false, }) );";
      Check "assert_eq!( notice(&local), Some(ServerVersionNotice { message: \
            remote_notice, offer_update: true, }) );";
      Act "Ok(())" ]

(* src/status/remote_connection.rs:311 *)
let notice_key_identifies_socket_and_server_home_across_connection_modes () =
  scenario
    [ Setup "let socket = |path| -> anyhow::Result<RemoteAppServerEndpoint> { \
            Ok(RemoteAppServerEndpoint::UnixSocket { socket_path: \
            AbsolutePathBuf::from_absolute_path(path)?, }) };";
      Setup "let local = AppServerTarget::LocalDaemon { allow_embedded_fallback: true, \
            endpoint: socket(\"/c\")?, };";
      Setup "let remote = AppServerTarget::Remote { endpoint: socket(\"/c\")?, };";
      Setup "let key = |target: &AppServerTarget, server_home| { \
            server_version_notice_key(target, server_home, \"0.153.0\", \
            Some(\"0.152.0\")) };";
      Check "assert_eq!(key(&local, Some(\"/a\")), key(&remote, Some(\"/a\")));";
      Setup "let other = AppServerTarget::Remote { endpoint: socket(\"/bunix:/c\")?, };";
      Check "assert_ne!(key(&remote, Some(\"/aunix:/b\")), key(&other, Some(\"/a\")));";
      Act "Ok(())" ]

let all_scenarios =
  [ encodes_red_pixel_with_palette_and_pixel_data ();
    transparent_pixels_do_not_emit_palette_or_pixel_data ();
    multi_band_images_advance_to_next_sixel_band ();
    repeated_cells_use_sixel_run_length_encoding ();
    rejects_mismatched_rgba_buffer_length ();
    invitation_navigates_with_arrows_and_accepts_with_enter ();
    usage_menu_keeps_the_recap_available_after_watching ();
    counts_local_prompts_but_skips_side_chats_and_other_accounts ();
    player_prompts ();
    marine_details ();
    farewell_blossom ();
    caption_screen ();
    optional_scenes_and_cues_follow_activity ();
    work_captions_agree_with_their_counts ();
    test_config ();
    plan_type_display_name_remaps_display_labels ();
    format_directory_display_truncates_halfwidth_sound_marks ();
    compose_agents_summary_includes_global_agents_path ();
    compose_agents_summary_collapses_home_and_preserves_project_relative_paths ();
    compose_agents_summary_names_global_agents_override ();
    compose_agents_summary_shows_relative_native_and_full_foreign_paths ();
    compose_agents_summary_orders_global_before_project_agents ();
    non_codex_single_limit_renders_combined_row ();
    non_codex_multi_limit_keeps_group_row ();
    remote_connection_status_value_formats_display_value ();
    server_version_notice_uses_client_release_policy ();
    update_command_is_only_suggested_for_implicit_local_daemon ();
    notice_key_identifies_socket_and_server_home_across_connection_modes () ]

(* ---- executable semantic pins ---- *)
(* sixel encoder exact bytes (red/transparent/multi-band/
   run-length/mismatched buffer) and the status plan-label
   remapping incl. team/business/edu/sci detail. *)
let pets_sixel_recap_status_helpers_pin =
  let module S = Codex_pager_sixel_surface in
  let module C = Codex_status_card in
  S.encode_rgba "\xff\x00\x00\xff" 1 1
  = Ok "\x1bP9;1;0q\"1;1;1;1#224;2;100;0;0#224@\x1b\\"
  && S.encode_rgba "\xff\x00\x00\x00" 1 1
     = Ok "\x1bP9;1;0q\"1;1;1;1\x1b\\"
  && S.encode_rgba
       (String.init 28 (fun i -> if i mod 4 = 0 || i mod 4 = 3 then '\xff' else '\x00'))
       1 7
     = Ok
         "\x1bP9;1;0q\"1;1;1;7#224;2;100;0;0#224~$-#224@\x1b\\"
  && S.encode_rgba "\xff\x00\x00" 1 1
     = Error "sixel RGBA buffer has 3 bytes, expected 4"
  && C.plan_type_display_name "team" = "Business"
  && C.plan_type_display_name "business" = "Enterprise"
  && C.plan_type_display_name "self_serve_business_prolite"
     = "Business Premium"
  && C.plan_type_display_name "edu_plus" = "Edu Plus"
  && C.plan_type_display_name "sci_plus"
     = "Academic Researchers Plus"
  && C.plan_type_display_name "mystery" = "Unknown"
  && C.format_tokens_compact 999_500 = "1M"
  && C.compose_agents_summary [] = "<none>"
