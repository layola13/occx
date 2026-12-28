(* ChatWidget realtime controls checks: body transcription. Upstream:
   src/chatwidget/realtime/recording_controls_tests.rs (13),
   src/chatwidget/realtime/session_metrics_tests.rs (9),
   src/chatwidget/realtime_settings_tests.rs (6),
   src/chatwidget/realtime_split_flap_tests.rs (13) at 52baeae
   (41 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   voice recording controls/meters/footer/title, realtime session
   metrics and sleep/retry outcomes, voice/device settings menus
   and split-flap transcript presentation bounds.
   Inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream.
   ococ overlap: mini/tui_input/tui_dialog shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/chatwidget/realtime/recording_controls_tests.rs ---- *)

(* src/chatwidget/realtime/recording_controls_tests.rs:10 *)
let voice_mute_keymap_updates_the_composer_hint () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "for (binding, hint) in [(\"'f8'\", \"f8 mute\"), (\"[]\", \
       \"/voice mute\")] { ... }";
      Setup "let config = \
       toml::from_str::<codex_config::types::TuiKeymap>(&format!( \
       \"[chat]\\ntoggle_voice_mute = {binding}\" )) .unwrap();";
      Setup "let runtime = \
       crate::keymap::RuntimeKeymap::from_config(&config).unwrap();";
      Act "chat.apply_keymap_update(config, &runtime);";
      Check "assert!(render_bottom_popup(&chat, /*width*/ \
       80).contains(hint));" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:25 *)
let voice_composer_preserves_normal_colors_across_microphone_states () =
  scenario
    [ Act "use crate::render::renderable::Renderable;";
      Act "use ratatui::prelude::Buffer;";
      Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.bottom_pane .set_composer_text(\"typed\".to_string(), \
       Vec::new(), Vec::new());";
      Snapshot "let check = |chat: &mut ChatWidget, recording| { \
       chat.update_realtime_footer(); let area = Rect::new( /*x*/ 0, \
       /*y*/ 0, /*width*/ 47, chat.bottom_p..." ]

(* src/chatwidget/realtime/recording_controls_tests.rs:108 *)
let voice_preserves_the_normal_composer_prompt () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Setup "let prompt = |chat: &mut ChatWidget| { \
       chat.update_realtime_footer(); render_bottom_popup(chat, \
       /*width*/ 80) .lines() .filter_map(|line| line.char...";
      Act "for level in 0..=5 { ... }";
      Act "chat.realtime_conversation.microphone_level = level;";
      Check "assert_eq!(prompt(&mut chat), Some('›'));";
      Act "chat.thread_id = Some(ThreadId::new());";
      Check "assert_eq!(prompt(&mut chat), Some('›'));";
      Act "chat.thread_id = Some(thread_id);";
      Check "assert_eq!(prompt(&mut chat), Some('!'));";
      Check "assert_eq!( render_bottom_popup(&chat, /*width*/ \
       80).chars().next(), Some('›') );" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:144 *)
let voice_meters_do_not_sample_again_on_early_redraws () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Setup "let now = std::time::Instant::now();";
      Setup "let peaks = std::cell::Cell::new((0, 0));";
      Act "for elapsed_ms in [0, 100, 200, 300, 400, 500] { ... }" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:228 *)
let voice_meters_preserve_silence_and_restart_sampling_after_reset () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Setup "let now = std::time::Instant::now();";
      Act "chat.refresh_realtime_audio_meters(now, || (8192, 4096));";
      Act "// A delayed draw adds one real sample, not synthetic catch-up \
       bars. chat.refresh_realtime_audio_meters(now + \
       std::time::Duration::from_secs(1), ||...";
      Check "assert_eq!( chat.realtime_conversation.audio_meter_history, \
       std::collections::VecDeque::from([(255, 119), (0, 0)]) );";
      Act "chat.reset_realtime_conversation();";
      Act "activate_voice(&mut chat);";
      Act "chat.refresh_realtime_audio_meters(now + \
       std::time::Duration::from_millis(1001), || { (4096, 8192)" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:251 *)
let voice_footer_renders_the_main_conversation_states () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.thread_name = Some(\"status line stays \
       visible\".to_string());";
      Act "chat.local_settings.tui.status_line = \
       Some(vec![\"thread-title\".to_string()]);";
      Act "chat.refresh_status_surfaces();";
      Act "chat.realtime_conversation.speaker_history = \
       super::super::VoiceAmplitudeHistory::default();";
      Act "for _ in 0..4 { ... }";
      Act "chat.realtime_conversation.microphone_history.push(level);";
      Act "chat.realtime_conversation .speaker_history \
       .push(speaker_level);";
      Check "assert!(rendered.contains(\"status line stays visible\"));";
      Snapshot "insta::assert_snapshot!(states.join(\"\\n\\n\"));" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:350 *)
let narrow_voice_footer_keeps_the_stop_control_before_meters () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = true;";
      Act "activate_voice(&mut chat);";
      Act "chat.realtime_conversation.speaker_active_until = \
       Some(std::time::Instant::now() + \
       super::super::SPEAKER_ACTIVITY_HOLD);";
      Act "chat.update_realtime_footer();";
      Check "assert!(footer.contains(\"voice ● speaking\"));";
      Check "assert_eq!( \
       chat.realtime_conversation.audio_meter_history.back(), \
       Some(&(99, 0)) );";
      Setup "let interrupted = render_bottom_popup(&chat, /*width*/ 45);";
      Check "assert!(interrupted.contains(\"voice ● heard\"));";
      Check "assert!(interrupted.contains(\"/voice stop\"));";
      Check "assert!( \
       super::super::recording_controls::audio_meter_intensity(/*pe \
       ak*/ 542) < super::supe ... \
       ing_controls::audio_meter_intensity(/*peak*/ 543) );" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:422 *)
let voice_acknowledges_only_a_real_interruption_once () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = true;";
      Act "activate_voice(&mut chat);";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \
       \"hello\".to_string());";
      Check "assert!( chat.realtime_conversation \
       .interruption_acknowledged_until .is_none() );";
      Check "assert!(acknowledged.is_some());";
      Act "chat.on_realtime_transcript_delta(\"user\".to_string(), \" \
       please\".to_string());";
      Check "assert_eq!( \
       chat.realtime_conversation.interruption_acknowledged_until, \
       acknowledged );";
      Act "chat.on_realtime_transcript_done(\"user\".to_string(), \"wait \
       please\".to_string());";
      Check "assert!( chat.realtime_conversation \
       .interruption_acknowledged_until .is_none() );";
      Check "assert!( chat.realtime_conversation \
       .interruption_acknowledged_until .is_none() );" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:464 *)
let voice_terminal_title_tracks_capture_activity_and_user_settings () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.local_settings.tui.animations = false;";
      Setup "let check = |chat: &mut ChatWidget, expected: &str| { \
       chat.refresh_terminal_title(); \
       assert_eq!(chat.last_terminal_title.as_deref(), \
       Some(expected)...";
      Act "check(&mut chat, \"● project\");";
      Act "chat.bottom_pane.set_task_running(/*running*/ true);";
      Act "chat.local_settings.tui.animations = true;";
      Act "chat.refresh_terminal_title();";
      Check "assert!(chat.last_terminal_title.as_deref().is_some_and(|tit \
       le| { title.starts_with(\"● \") && title.ends_with(\" \
       project\") && title != \"● project\"" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:514 *)
let stopping_voice_clears_recording_title_without_restoring_cleared_titles () =
  scenario
    [ Act "for (thread_title, clear_title) in [(true, false), (false, \
       false), (true, true)] { ... }";
      Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = false;";
      Act "chat.thread_name = Some(\"voice session\".to_string());";
      Setup "let mut items = vec![\"activity\".to_string()];";
      Act "activate_voice(&mut chat);";
      Act "chat.refresh_terminal_title();";
      Setup "let recording = if thread_title { \"● voice session\" } else { \
       \"●\" };";
      Check "assert_eq!(chat.last_terminal_title.as_deref(), \
       Some(recording));";
      Act "if clear_title { ... }";
      Check "assert_eq!( chat.last_terminal_title.as_deref(), (thread_title \
       && !clear_title).then_some(\"voice session\") );" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:545 *)
let startup_timeout_clears_recording_title_before_backend_closes () =
  scenario
    [ Setup "let (mut chat, _sender, _events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.local_settings.tui.animations = false;";
      Act "chat.refresh_terminal_title();";
      Check "assert_eq!(chat.last_terminal_title.as_deref(), Some(\"● \
       project\"));";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Starting;";
      Act "chat.on_realtime_webrtc_connected( /*attempt_id*/ \
       chat.realtime_conversation.attempt_id, \
       Err(codex_realtime_webrtc::ConnectionError::NegotiationTim.. \
       .";
      Check "assert!(matches!( ops.try_recv(), \
       Ok(AppCommand::RealtimeConversationStop { .." ]

(* src/chatwidget/realtime/recording_controls_tests.rs:570 *)
let clipped_voice_composer_keeps_the_draft_and_cursor_visible () =
  scenario
    [ Act "use crate::render::renderable::Renderable;";
      Act "use ratatui::prelude::Buffer;";
      Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = false;";
      Act "activate_voice(&mut chat);";
      Act "chat.bottom_pane .set_composer_text(\"typed\".to_string(), \
       Vec::new(), Vec::new());";
      Act "chat.update_realtime_footer();";
      Setup "let mut layouts = Vec::new();";
      Act "for height in [5, 6, 8] { ... }" ]

(* src/chatwidget/realtime/recording_controls_tests.rs:622 *)
let compact_voice_meters_keep_real_speaker_history_when_the_microphone_is_muted () =
  scenario
    [ Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.tui.animations = true;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "chat.realtime_conversation.audio_meter_history = [ (0, 255), \
       (37, 183), (73, 128), (110, 64), (183, 1), (255, 0), ] \
       .into();";
      Act "chat.update_realtime_footer();";
      Check "assert!(meters.contains(\"mic ▁▃▄▅▇█\"));";
      Check "assert_eq!( live.lines().filter(|line| \
       line.contains(\"codex\")).count(), 1 );";
      Setup "let muted = render_bottom_popup(&chat, /*width*/ 45);";
      Check "assert!(muted.contains(\"mic ▁▁▁▁▁▁\"));";
      Check "assert!(muted.contains(\"codex █▇▅▃▂▁\"));";
      Check "assert!(!render_bottom_popup(&chat, /*width*/ \
       45).contains(\"codex\"));" ]

(* ---- src/chatwidget/realtime/session_metrics_tests.rs ---- *)

(* src/chatwidget/realtime/session_metrics_tests.rs:16 *)
let chat_with_in_memory_metrics () =
  scenario
    [ Setup "let (mut chat, _sender, _events, ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let metrics = MetricsClient::new( MetricsConfig::in_memory( \
       \"test\", \"codex-cli\", env!(\"CARGO_PKG_VERSION\"), \
       InMemoryMetricExporter::default(), ) .w...";
      Act "chat.session_telemetry = chat .session_telemetry .clone() \
       .with_metrics_without_metadata_tags(metrics);";
      Act "(chat, ops)" ]

(* src/chatwidget/realtime/session_metrics_tests.rs:36 *)
let duration_summary () =
  scenario
    [ Act "match data { ... }" ]

(* src/chatwidget/realtime/session_metrics_tests.rs:60 *)
let recorded_duration () =
  scenario
    [ Setup "let metrics = chat .session_telemetry .snapshot_metrics() \
       .expect(\"runtime metrics snapshot should be available\");";
      Setup "let duration = metrics .scope_metrics() \
       .flat_map(opentelemetry_sdk::metrics::data::ScopeMetrics::me \
       trics) .find(|metric| metric.name() == \"codex.v...";
      Act "duration_summary(duration.data())" ]

(* src/chatwidget/realtime/session_metrics_tests.rs:73 *)
let assert_system_sleep_duration () =
  scenario
    [ Check "assert_eq!( recorded_duration(chat), ( BTreeMap::from([ \
       (\"end_reason\".to_string(), \"system_s ... _string(), \
       \"success\".to_string()), ]), 2_000.0, ) );" ]

(* src/chatwidget/realtime/session_metrics_tests.rs:87 *)
let terminal_error_during_retry_cleanup_records_one_failure () =
  scenario
    [ Act "for (retry, expected_failure) in [ \
       (StartupRetry::WaitingForStop, true), (StartupRetry::Used, \
       false), ] { ... }";
      Setup "let (mut chat, _sender, _events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "activate_voice(&mut chat);";
      Act "chat.realtime_conversation.phase = \
       RealtimeConversationPhase::Stopping;";
      Act "chat.realtime_conversation.startup_retry = retry;";
      Act "chat.on_realtime_error( \"connection lost\".into(), \
       RealtimeFailureCause::ConnectionUnknown, );";
      Check "assert_eq!( chat.realtime_conversation.failure_recorded, \
       expected_failure );";
      Act "chat.on_realtime_error( \"duplicate error\".into(), \
       RealtimeFailureCause::ConnectionUnknown, );";
      Check "assert_eq!( chat.realtime_conversation.failure_recorded, \
       expected_failure );" ]

(* src/chatwidget/realtime/session_metrics_tests.rs:118 *)
let completed_voice_duration_uses_terminal_success_or_failure_outcome () =
  scenario
    [ Act "for (failed, expected_outcome) in [(false, \"success\"), \
       (true, \"failure\")] { ... }" ]

(* src/chatwidget/realtime/session_metrics_tests.rs:182 *)
let system_sleep_records_success_duration_with_end_reason () =
  scenario
    [ Setup "let (mut chat, mut ops) = chat_with_in_memory_metrics().await;";
      Setup "let thread_id = activate_voice(&mut chat);";
      Act "#[cfg(target_os = \"linux\")] { \
       chat.realtime_conversation.sleep_session = \
       Some(chat.app_event_tx.system_sleep.linux.start_voice()); } \
       publish(&chat....";
      Setup "let observed = \
       chat.app_event_tx.system_sleep.observed_at().unwrap();";
      Act "chat.realtime_conversation.active_since = Some(observed - \
       Duration::from_secs(2));";
      Act "// Another app starting a session must not consume or reset \
       our observation. let (mut other, _) = \
       chat_with_in_memory_metrics().await;";
      Act "activate_voice(&mut other);";
      Act "other.on_system_sleep();";
      Check "assert_eq!( other.realtime_conversation.phase, \
       RealtimeConversationPhase::Active );";
      Act "chat.on_system_sleep();";
      Check "assert!(matches!( ops.try_recv(), \
       Ok(AppCommand::RealtimeConversationStop { thread_id: stopped" ]

(* src/chatwidget/realtime/session_metrics_tests.rs:230 *)
let realtime_terminal_after_latched_system_sleep_records_the_observation_time () =
  scenario
    [ Act "for disconnect in [false, true] { ... }" ]

(* src/chatwidget/realtime/session_metrics_tests.rs:257 *)
let queued_terminal_outcome_precedes_sleep_even_when_reconnect_resets_the_session () =
  scenario
    [ Act "for (failure, reconnect) in [(true, true), (false, true), \
       (false, false)] { ... }" ]

(* ---- src/chatwidget/realtime_settings_tests.rs ---- *)

(* src/chatwidget/realtime_settings_tests.rs:13 *)
let voice_settings_selects_a_voice_without_starting_audio () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.dispatch_command_with_args(SlashCommand::Voice, \
       \"settings\".to_string(), Vec::new());";
      Check "assert!( std::iter::from_fn(|| events.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::OpenRealtimeSettings)) \
       );";
      Act "chat.open_realtime_settings();";
      Snapshot "insta::assert_snapshot!(\"voice_settings\", \
       render_bottom_popup(&chat, /*width*/ 80));";
      Act "chat.bottom_pane \
       .handle_key_event(KeyEvent::new(KeyCode::Down, \
       KeyModifiers::NONE));";
      Act "chat.bottom_pane \
       .handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!( std::iter::from_fn(|| events.try_recv().ok()) \
       .any(|event| matches!(event, AppEvent::OpenRealtimeVoices)) );";
      Act "chat.open_realtime_voices(AccountVoiceSettingsReadResponse { \
       selected: \"maple\".into(), voices: [\"juniper\", \"maple\"] \
       .into_iter() .map(|voice| Accou..." ]

(* src/chatwidget/realtime_settings_tests.rs:57 *)
let microphone_channel_picker_routes_selection_without_starting_audio () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "chat.local_settings.audio.as_mut().unwrap().microphone = \
       Some(\"Zen Go Synergy Core Playback\".to_string());";
      Act "chat.local_settings .audio .as_mut() .unwrap() \
       .microphone_channel = std::num::NonZeroU16::new(/*n*/ 1) \
       .map(codex_config::config_toml::MicrophoneC...";
      Act "chat.open_realtime_settings();";
      Act "chat.bottom_pane \
       .handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!( std::iter::from_fn(|| events.try_recv().ok()) \
       .any(|event| matches!(event, \
       AppEvent::OpenRealtimeSoundDevices)) );";
      Act "chat.open_realtime_sound_devices();";
      Snapshot "insta::assert_snapshot!( \"voice_settings_input_channel\", \
       render_bottom_popup(&chat, /*width*/ 90) );";
      Act "chat.bottom_pane \
       .handle_key_event(KeyEvent::new(KeyCode::Home, \
       KeyModifiers::NONE));";
      Act "chat.bottom_pane \
       .handle_key_event(KeyEvent::new(KeyCode::Enter, \
       KeyModifiers::NONE));";
      Check "assert!( std::iter::from_fn(|| \
       events.try_recv().ok()).any(|event| matches!( event, \
       AppEvent::OpenRealtimeDevicePicker { kind: \
       AudioDeviceKind::Input" ]

(* src/chatwidget/realtime_settings_tests.rs:171 *)
let submenus_return_to_their_parent_with_back_or_escape () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "type OpenMenu = fn(&mut ChatWidget);";
      Setup "let menus: [(OpenMenu, bool); 3] = [ ( |chat| { \
       chat.open_realtime_voices(AccountVoiceSettingsReadResponse { \
       selected: String::new(), voices: Vec::..." ]

(* src/chatwidget/realtime_settings_tests.rs:173 *)
type chat_widget

(* type OpenMenu = fn(&mut ChatWidget) *)
type open_menu = chat_widget -> unit

(* src/chatwidget/realtime_settings_tests.rs:227 *)
let device_pickers_route_selection_and_only_offer_channels_for_multichannel_inputs () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, mut ops) = \
       make_chatwidget_manual_with_sender().await;";
      Act "for (kind, channels, microphone, snapshot) in [ ( \
       AudioDeviceKind::Input, 2, None, \
       \"voice_stereo_input_devices\", ), ( AudioDeviceKind::Input, \
       4, No..." ]

(* src/chatwidget/realtime_settings_tests.rs:299 *)
let ambiguous_device_names_cannot_select_the_wrong_device () =
  scenario
    [ Setup "let (mut chat, _sender, mut events, _ops) = \
       make_chatwidget_manual_with_sender().await;";
      Setup "let devices = [2, 4] .map(|channels| AudioDevice { name: \"USB \
       microphone\".into(), channels, is_default: false," ]

(* ---- src/chatwidget/realtime_split_flap_tests.rs ---- *)

(* src/chatwidget/realtime_split_flap_tests.rs:12 *)
type plain_transcript_cell = { plain_text : string }

let make_plain_transcript_cell plain_text = { plain_text }

(* HistoryCell: display_lines prefixes "› ", raw_lines is the text *)
let plain_transcript_cell_display_prefix = "› "

(* src/chatwidget/realtime_split_flap_tests.rs:24 *)
let plain_transcript () =
  scenario
    [ Act "Box::new(PlainTranscriptCell(text.to_string()))" ]

(* src/chatwidget/realtime_split_flap_tests.rs:53 *)
let split_flap_frames_assemble_a_transcript_from_dark_tiles () =
  scenario
    [ Setup "let board = cell(\"GATE 73\", MotionMode::Animated);";
      Setup "let frames = [0, 45, 90, 180, 285, 675] .into_iter() \
       .map(|milliseconds| format!(\"{milliseconds:>3}ms {}\", \
       frame(&board, milliseconds))) .collect::...";
      Snapshot "insta::assert_snapshot!(frames, @r\" 0ms › 45ms › T 90ms › \
       ATGG AG 180ms › GGTT ET GAT 285ms › GATE 73 TEG 675ms › GATE \
       73 \");";
      Setup "let punctuated = cell(\"HELLO, WORLD?!\", \
       MotionMode::Animated);";
      Check "assert!(!frame(&punctuated, /*milliseconds*/ \
       90).contains(','));";
      Check "assert!(!frame(&punctuated, /*milliseconds*/ \
       180).contains(','));";
      Check "assert_eq!(frame(&punctuated, /*milliseconds*/ 285), \"› \
       HELLO, WORLD?!\");";
      Setup "let lowercase = cell(\"please keep going\", \
       MotionMode::Animated);";
      Check "assert!(lowercase.flap_sample.iter().all(u8::is_ascii_lowerc \
       ase));";
      Act "for elapsed in [90, 285] { ... }";
      Check "assert!( frame(&lowercase, elapsed) .chars() .all(|ch| \
       !ch.is_ascii_uppercase()) );" ]

(* src/chatwidget/realtime_split_flap_tests.rs:91 *)
let split_flap_paints_the_entire_transcript_row_black () =
  scenario
    [ Setup "let cell = cell(\"GATE\", MotionMode::Animated);";
      Setup "let mut source_lines = \
       cell.inner.display_hyperlink_lines(/*width*/ 12);";
      Act "source_lines[0].source = \
       Some(crate::terminal_hyperlinks::LogicalLineSource::from_lin \
       e( &source_lines[0].line, ));";
      Setup "let lines = cell.animate_lines(source_lines, /*width*/ 12, \
       Duration::ZERO);";
      Check "assert!(lines[0].source.is_none());";
      Setup "let area = Rect::new( /*x*/ 0, /*y*/ 0, /*width*/ 12, \
       /*height*/ 1, );";
      Setup "let mut buffer = Buffer::empty(area);";
      Act "Paragraph::new(visible_lines(lines)).render(area, &mut \
       buffer);";
      Check "assert!(buffer.content.iter().all(|tile| tile.bg == \
       Color::Black));";
      Check "assert_eq!(buffer[(0, 0)].fg, Color::Cyan);" ]

(* src/chatwidget/realtime_split_flap_tests.rs:110 *)
let settled_tiles_briefly_glow_in_the_speakers_color () =
  scenario
    [ Act "for (role, motion_mode, expected) in [ (\"user\", \
       MotionMode::Animated, Some(Color::Cyan)), (\"assistant\", \
       MotionMode::Animated, Some(Color::Magenta))...";
      Setup "let cell = SplitFlapTranscriptCell::new( plain_transcript, \
       role, \"A\", /*previous*/ None, /*discarded_prefix_bytes*/ 0, \
       motion_mode, FrameRequester:...";
      Setup "let tile_color = |elapsed| { cell.animate_lines( \
       cell.inner.display_hyperlink_lines(/*width*/ 8), /*width*/ 8, \
       elapsed, )[0] .line .spans .iter() ....";
      Check "assert_eq!(tile_color(TILE_SETTLE_DURATION), expected);";
      Check "assert_eq!( tile_color(TILE_SETTLE_DURATION + \
       TILE_AFTERGLOW_DURATION), (motion_mode == \
       MotionMode::Animated).then_some(Color::Gray) );" ]

(* src/chatwidget/realtime_split_flap_tests.rs:147 *)
let reduced_motion_keeps_the_original_transcript_and_requests_no_frames () =
  scenario
    [ Setup "let (frame_requester, mut requests) = \
       FrameRequester::test_channel();";
      Setup "let cell = SplitFlapTranscriptCell::new( plain_transcript, \
       \"user\", \"GATE 73\", /*previous*/ None, \
       /*discarded_prefix_bytes*/ 0, MotionMode::Reduced,...";
      Check "assert_eq!(cell.display_lines(/*width*/ 16)[0].to_string(), \
       \"› GATE 73\");";
      Check "assert_eq!(cell.transcript_animation_tick(), None);";
      Check "assert!(requests.try_recv().is_err());" ]

(* src/chatwidget/realtime_split_flap_tests.rs:165 *)
let appended_transcript_keeps_the_previous_words_settled () =
  scenario
    [ Setup "let mut first = cell(\"GATE\", MotionMode::Animated);";
      Act "for arrival in &mut first.tile_arrivals { ... }";
      Act "*arrival -= ANIMATION_DURATION;";
      Setup "let appended = SplitFlapTranscriptCell::new( plain_transcript, \
       \"user\", \"GATE 73\", Some(&first), \
       /*discarded_prefix_bytes*/ 0, MotionMode::Animated,...";
      Check "assert!(frame(&appended, /*milliseconds*/ 0).starts_with(\"› \
       GATE \"));";
      Check "assert_eq!(appended.phase_started_at, first.phase_started_at);";
      Check "assert_eq!(appended.tile_arrivals[..4], first.tile_arrivals);" ]

(* src/chatwidget/realtime_split_flap_tests.rs:186 *)
let sliding_a_full_window_animates_only_new_tiles_even_when_text_repeats () =
  scenario
    [ Setup "let text = \"A\".repeat(/*n*/ 1024);";
      Act "for motion_mode in [MotionMode::Animated, MotionMode::Reduced] \
       { ... }";
      Setup "let mut first = cell(&text, motion_mode);";
      Act "for arrival in &mut first.tile_arrivals { ... }";
      Act "*arrival -= ANIMATION_DURATION;";
      Setup "let shifted = SplitFlapTranscriptCell::new( plain_transcript, \
       \"user\", &text, Some(&first), /*discarded_prefix_bytes*/ 2, \
       motion_mode, frame_request...";
      Check "assert_eq!(shifted.tile_arrivals[..1022], \
       first.tile_arrivals[2..]);";
      Check "assert_eq!( shifted.tile_arrivals[1022..], [ \
       shifted.started_at - FRAME_INTERVAL, shifted.st ... INTERVAL + \
       Duration::from_millis(/*millis*/ 8), ] );";
      Check "assert_eq!(shifted.raw_lines(), first.raw_lines());";
      Check "assert_eq!( requests.try_recv().is_ok(), motion_mode == \
       MotionMode::Animated );";
      Check "assert_eq!( shifted.display_lines(/*width*/ 16), \
       first.inner.display_lines(/*width*/ 16) );" ]

(* src/chatwidget/realtime_split_flap_tests.rs:227 *)
let retained_words_stay_visible_while_the_new_window_tail_flips () =
  scenario
    [ Setup "let mut first = cell(\"OLD GATE\", MotionMode::Animated);";
      Act "for arrival in &mut first.tile_arrivals { ... }";
      Act "*arrival -= ANIMATION_DURATION;";
      Setup "let mut shifted = SplitFlapTranscriptCell::new( \
       plain_transcript, \"user\", \"GATE 73\", Some(&first), \
       /*discarded_prefix_bytes*/ 4, MotionMode::Animat...";
      Check "assert_eq!(shifted.phase_started_at, first.phase_started_at);";
      Act "// Fix the shared phase for deterministic frames without \
       changing tile arrivals. shifted.phase_started_at = \
       shifted.started_at;";
      Setup "let frames = [0, 180, 285, 675] .into_iter() \
       .map(|milliseconds| format!(\"{milliseconds:>3}ms {}\", \
       frame(&shifted, milliseconds))) .collect::<Vec<_...";
      Snapshot "insta::assert_snapshot!(frames, @r\" 0ms › GATE E GAT 180ms › \
       GATE 73 GAT 285ms › GATE 73 TEG 675ms › GATE 73 \");" ]

(* src/chatwidget/realtime_split_flap_tests.rs:259 *)
let sliding_uses_rendered_glyphs_instead_of_raw_byte_offsets () =
  scenario
    [ Setup "let markdown = |text: &str| -> Box<dyn HistoryCell> { \
       Box::new(crate::history_cell::AgentMarkdownCell::new_spoken( \
       text.to_string(), std::path::Pat...";
      Act "for (render, text, discarded_bytes, discarded_tiles) in [ ( \
       plain_transcript as fn(&str) -> Box<dyn HistoryCell>, \"éGA \
       東京B\", 4, 2, ), (markdown, \"D...";
      Setup "let first = SplitFlapTranscriptCell::new( render, \"user\", \
       text, /*previous*/ None, /*discarded_prefix_bytes*/ 0, \
       MotionMode::Animated, FrameRequest...";
      Setup "let target = format!(\"{} 9\", &text[discarded_bytes..]);";
      Setup "let shifted = SplitFlapTranscriptCell::new( render, \"user\", \
       &target, Some(&first), discarded_bytes, MotionMode::Animated, \
       FrameRequester::test_dumm...";
      Setup "let retained_tiles = first.tile_arrivals.len() - \
       discarded_tiles;";
      Check "assert_eq!( shifted.tile_arrivals[..retained_tiles], \
       first.tile_arrivals[discarded_tiles..] );";
      Check "assert_eq!(shifted.raw_lines(), render(&target).raw_lines());" ]

(* src/chatwidget/realtime_split_flap_tests.rs:305 *)
let replaced_or_changed_speaker_windows_start_fresh () =
  scenario
    [ Setup "let first = cell(\"éGATE\", MotionMode::Animated);";
      Act "for (role, target, discarded_bytes) in [ (\"user\", \"éGATE\", \
       6), (\"user\", \"éGATE\", 12), (\"assistant\", \"GATE 73\", \
       2), (\"user\", \"OTHER\", 2), (\"user\", \"...";
      Setup "let replaced = SplitFlapTranscriptCell::new( plain_transcript, \
       role, target, Some(&first), discarded_bytes, \
       MotionMode::Animated, FrameRequester::t...";
      Check "assert_eq!(replaced.phase_started_at, replaced.started_at);";
      Check "assert!( replaced .tile_arrivals .iter() .all(|arrival| \
       *arrival >= replaced.started_at) );" ]

(* src/chatwidget/realtime_split_flap_tests.rs:335 *)
let unicode_graphemes_and_terminal_width_are_preserved () =
  scenario
    [ Setup "let text = \"a\\u{301} 東京 👩‍💻 B\";";
      Setup "let cell = cell(text, MotionMode::Animated);";
      Setup "let lines = cell.animate_lines( \
       cell.inner.display_hyperlink_lines(/*width*/ 24), /*width*/ \
       24, Duration::ZERO, );";
      Check "assert!(lines[0].line.to_string().contains(\"a\\u{301} 東京 \
       👩‍💻\"));";
      Check "assert_eq!(lines[0].width(), 24);";
      Check "assert_eq!(cell.raw_lines()[0].to_string(), text);" ]

(* src/chatwidget/realtime_split_flap_tests.rs:350 *)
let settled_split_flap_stops_scheduling_animation_frames () =
  scenario
    [ Setup "let (frame_requester, mut requests) = \
       FrameRequester::test_channel();";
      Setup "let mut cell = SplitFlapTranscriptCell::new( plain_transcript, \
       \"user\", \"GATE\", /*previous*/ None, \
       /*discarded_prefix_bytes*/ 0, MotionMode::Animate...";
      Check "assert!(requests.try_recv().is_ok());";
      Act "cell.started_at = Instant::now() - ANIMATION_DURATION;";
      Act "for arrival in &mut cell.tile_arrivals { ... }";
      Act "*arrival -= ANIMATION_DURATION;";
      Check "assert_eq!(cell.transcript_animation_tick(), None);";
      Check "assert_eq!( cell.display_lines(/*width*/ \
       12)[0].to_string().trim_end(), \"› GATE\" );";
      Check "assert!(requests.try_recv().is_err());" ]

let all_scenarios =
  [ voice_mute_keymap_updates_the_composer_hint ();
    voice_composer_preserves_normal_colors_across_microphone_states ();
    voice_preserves_the_normal_composer_prompt ();
    voice_meters_do_not_sample_again_on_early_redraws ();
    voice_meters_preserve_silence_and_restart_sampling_after_reset ();
    voice_footer_renders_the_main_conversation_states ();
    narrow_voice_footer_keeps_the_stop_control_before_meters ();
    voice_acknowledges_only_a_real_interruption_once ();
    voice_terminal_title_tracks_capture_activity_and_user_settings ();
    stopping_voice_clears_recording_title_without_restoring_cleared_titles ();
    startup_timeout_clears_recording_title_before_backend_closes ();
    clipped_voice_composer_keeps_the_draft_and_cursor_visible ();
    compact_voice_meters_keep_real_speaker_history_when_the_microphone_is_muted ();
    chat_with_in_memory_metrics ();
    duration_summary ();
    recorded_duration ();
    assert_system_sleep_duration ();
    terminal_error_during_retry_cleanup_records_one_failure ();
    completed_voice_duration_uses_terminal_success_or_failure_outcome ();
    system_sleep_records_success_duration_with_end_reason ();
    realtime_terminal_after_latched_system_sleep_records_the_observation_time ();
    queued_terminal_outcome_precedes_sleep_even_when_reconnect_resets_the_session ();
    voice_settings_selects_a_voice_without_starting_audio ();
    microphone_channel_picker_routes_selection_without_starting_audio ();
    submenus_return_to_their_parent_with_back_or_escape ();
    device_pickers_route_selection_and_only_offer_channels_for_multichannel_inputs ();
    ambiguous_device_names_cannot_select_the_wrong_device ();
    plain_transcript ();
    split_flap_frames_assemble_a_transcript_from_dark_tiles ();
    split_flap_paints_the_entire_transcript_row_black ();
    settled_tiles_briefly_glow_in_the_speakers_color ();
    reduced_motion_keeps_the_original_transcript_and_requests_no_frames ();
    appended_transcript_keeps_the_previous_words_settled ();
    sliding_a_full_window_animates_only_new_tiles_even_when_text_repeats ();
    retained_words_stay_visible_while_the_new_window_tail_flips ();
    sliding_uses_rendered_glyphs_instead_of_raw_byte_offsets ();
    replaced_or_changed_speaker_windows_start_fresh ();
    unicode_graphemes_and_terminal_width_are_preserved ();
    settled_split_flap_stops_scheduling_animation_frames () ]
