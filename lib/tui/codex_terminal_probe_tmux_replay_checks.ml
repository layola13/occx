(* Terminal probe, startup/windows replay, tmux and term-program checks: body transcription. Upstream:
   src/terminal_capabilities/terminal_probe.rs (15),
   src/terminal_capabilities/terminal_probe/exit_report_tests.rs (1),
   src/terminal_capabilities/terminal_probe/startup_replay_tests.rs (9),
   src/terminal_capabilities/terminal_probe/windows_replay_tests.rs (9),
   src/terminal_capabilities/terminal_probe/windows_tests.rs (12),
   src/terminal_capabilities/tmux_clipboard_tests.rs (4),
   src/terminal_capabilities/tmux_tests.rs (6),
   src/terminal_capabilities/windows_term_program_tests.rs (5) at 52baeae
   (61 declarations), as ordered setup/act/check/snapshot
   step scenarios over the already-transcribed bodies:
   inputs, keys, widths, snapshot names and asserted
   text/styles follow upstream; executable semantic pins
   for the pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty shapes
   registered only. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/terminal_capabilities/terminal_probe.rs ---- *)

(* src/terminal_capabilities/terminal_probe.rs:664 *)
let tty_with_buffered_input () =
  scenario
    [ Setup "let (reader, mut writer) = UnixStream::pair().expect(\"create \
      terminal input pair\");";
      Act "writer.write_all(input).expect(\"buffer terminal input\");";
      Setup "let reader: OwnedFd = reader.into();";
      Setup "let writer: OwnedFd = writer.into();";
      Act "Tty::new(reader.into(), writer.into()).expect(\"create terminal \
      probe\")" ]

(* src/terminal_capabilities/terminal_probe.rs:674 *)
let terminal_probe_stops_reading_when_its_deadline_expires () =
  scenario
    [ Setup "let mut tty = tty_with_buffered_input(b\"still queued\");";
      Setup "let mut buffer = Vec::new();";
      Act "tty.read_available(&mut buffer, Instant::now(), \
      MAX_TERMINAL_PROBE_BYTES) .expect(\"respect terminal probe  \
      deadline\");";
      Check "assert_eq!(buffer, Vec::<u8>::new());";
      Setup "let mut queued = [0; 12];";
      Setup "let count = unsafe { libc::read( tty.reader.as_raw_fd(), \
      queued.as_mut_ptr().cast::<libc::c_void>(), queued.len(), ) };";
      Check "assert_eq!(count, queued.len() as isize);";
      Check "assert_eq!(&queued, b\"still queued\");" ]

(* src/terminal_capabilities/terminal_probe.rs:695 *)
let terminal_probe_leaves_input_queued_after_reaching_its_byte_budget () =
  scenario
    [ Act "for max_bytes in [MAX_TERMINAL_PROBE_BYTES, \
      MAX_STARTUP_PROBE_BYTES] { ... }" ]

(* src/terminal_capabilities/terminal_probe.rs:723 *)
let parses_cursor_position_as_zero_based () =
  scenario
    [ Check "assert_eq!( parse_cursor_position(b\"\\x1B[20;10R\"), \
      Some(Position { x: 9, y: 19 }) );";
      Check "assert_eq!( parse_cursor_position(b\"\\x1B[I\\x1B[20;10R\"), \
      Some(Position { x: 9, y: 19 }) );" ]

(* src/terminal_capabilities/terminal_probe.rs:735 *)
let parses_keyboard_enhancement_flags_and_pda_fallback () =
  scenario
    [ Check "assert_eq!( parse_keyboard_enhancement_support(b\"\\x1B[?7u\"), \
      KeyboardProbeState::Supported );";
      Check "assert_eq!( parse_keyboard_enhancement_support(b\"\\x1B[?64;1;2c\"\
      ), KeyboardProbeState::UnsupportedFallback );";
      Check "assert_eq!( parse_keyboard_enhancement_support(b\"\\x1B[?64;1;2c\
      \\x1B[?7u\"), KeyboardProbeState::SupportedAndFallback );";
      Check "assert_eq!( parse_keyboard_enhancement_support(b\"\\x1B[?7u\\x1B[?\
      64;1;2c\"), KeyboardProbeState::SupportedAndFallback );";
      Check "assert_eq!( parse_keyboard_enhancement_support(b\"\"), \
      KeyboardProbeState::Pending );" ]

(* src/terminal_capabilities/terminal_probe.rs:759 *)
let startup_probe_parses_batched_terminal_responses () =
  scenario
    [ Setup "let mut probe = StartupProbe { alternate_scroll_enabled: None, \
      cursor_position: None, default_colors: None,  \
      keyboard_enhancement_supported: None, prefer_inline_screen:  \
      Some(false), implicit_bidi: None, kitty_graphics: false, };";
      Setup "let mut saw_supported_keyboard = false;";
      Setup "let mut input = b\"\\x1B[?1007;1$y\\x1B[20;10R\\x1B]11;rgb:1111/11\
      11/1111\\x07\\x1B[?64;1;2c\\x1B[?7u\" .to_vec();";
      Act "update_startup_probe( &mut probe, &mut saw_supported_keyboard, \
      &input, StartupKeyboardEnhancementProbe::Query, );";
      Check "assert!(!startup_probe_complete( &probe, \
      StartupKeyboardEnhancementProbe::Query ));";
      Act "input.extend_from_slice(b\"\\x1B]10;rgb:eeee/eeee/eeee\\x1B\\\\\")\
      ;";
      Act "update_startup_probe( &mut probe, &mut saw_supported_keyboard, \
      &input, StartupKeyboardEnhancementProbe::Query, );";
      Check "assert_eq!( probe, StartupProbe { alternate_scroll_enabled: \
      Some(true), cursor_position: Some(Position { x: 9, y: 19 }),  \
      default_colors: Some(DefaultColors { fg: Some((238, 238, 238)),  \
      bg: (17, 17, 17), }), keyboard_enhancement_supported...";
      Check "assert!(startup_probe_complete( &probe, \
      StartupKeyboardEnhancementProbe::Query ));" ]

(* src/terminal_capabilities/terminal_probe.rs:813 *)
let startup_probe_waits_for_identity_even_when_keyboard_probe_is_skipped () =
  scenario
    [ Setup "let mut probe = StartupProbe { alternate_scroll_enabled: None, \
      cursor_position: None, default_colors: None,  \
      keyboard_enhancement_supported: None, prefer_inline_screen: None,  \
      implicit_bidi: None, kitty_graphics: false, };";
      Setup "let mut supported_keyboard = false;";
      Setup "let input = b\"\\x1b[1;1R\\x1b]10;rgb:eeee/eeee/eeee\\x07\\x1b]11;\
      rgb:1111/1111/1111\\x07\\x1b[?1;2c\";";
      Act "update_startup_probe( &mut probe, &mut supported_keyboard, input, \
      StartupKeyboardEnhancementProbe::Skip, );";
      Check "assert!(!startup_probe_complete( &probe, \
      StartupKeyboardEnhancementProbe::Skip ));";
      Setup "let mut input = input.to_vec();";
      Act "input.extend_from_slice(b\"\\x1b[>1;95;0c\");";
      Act "update_startup_probe( &mut probe, &mut supported_keyboard, &input, \
      StartupKeyboardEnhancementProbe::Skip, );";
      Check "assert_eq!(probe.prefer_inline_screen, Some(true));";
      Check "assert!(startup_probe_complete( &probe, \
      StartupKeyboardEnhancementProbe::Skip ));" ]

(* src/terminal_capabilities/terminal_probe.rs:852 *)
let startup_deadline_preserves_background_without_foreground_or_identity () =
  scenario
    [ Setup "let mut tty = tty_with_buffered_input(b\"\");";
      Setup "let mut buffer = b\"\\x1b[?1;2c\\x1b]11;rgb:1b1b/1b1b/1b1b\\x07\".\
      to_vec();";
      Setup "let probe = read_startup_probe( &mut tty, Duration::ZERO, \
      StartupKeyboardEnhancementProbe::Skip, /*query_identity*/ true,  \
      /*probe_kitty_graphics*/ false, &mut buffer, ) .expect(\"finish  \
      within probe deadline\");";
      Check "assert_eq!(probe.prefer_inline_screen, None);";
      Setup "let colors = probe.default_colors.expect(\"OSC 11 background\");";
      Check "assert_eq!(colors.fg, None);";
      Setup "let fill = crate::style::user_message_bg_rgb(colors.bg);";
      Snapshot "insta::assert_snapshot!(format!(\"{fill:?}\"), @\"(54, 54, 54)\");" ]

(* src/terminal_capabilities/terminal_probe.rs:872 *)
let startup_probe_finds_responses_after_large_typeahead () =
  scenario
    [ Setup "let mut input = vec![b'x'; 2_048];";
      Act "input.extend_from_slice( b\"\\x1B[?1007;2$y\\x1B[20;10R\\x1B]11;rg\
      b:1111/1111/1111\\x07\\x1B[?64;1;2c\\x1B]10;rgb:eeee/eeee/eeee\\x1 \
      B\\\\\\x1B[?7u\", );";
      Setup "let mut tty = tty_with_buffered_input(&input);";
      Setup "let mut buffer = Vec::new();";
      Setup "let probe = read_startup_probe( &mut tty, \
      Duration::from_secs(/*secs*/ 1),  \
      StartupKeyboardEnhancementProbe::Query, /*query_identity*/ false,  \
      /*probe_kitty_graphics*/ false, &mut buffer, ) .expect(\"read  \
      terminal responses after buffered t...";
      Check "assert_eq!( probe, StartupProbe { alternate_scroll_enabled: \
      Some(false), cursor_position: Some(Position { x: 9, y: 19 }),  \
      default_colors: Some(DefaultColors { fg: Some((238, 238, 238)),  \
      bg: (17, 17, 17), }), keyboard_enhancement_supporte...";
      Setup "let mut expected_replay = vec![b'x'; 2_048];";
      Act "expected_replay.extend_from_slice(b\"\\x1B[20;10R\\x1B[?64;1;2c\\x\
      1B[?7u\");";
      Setup "let parsed = parse_startup_input( &buffer, \
      /*probe_kitty_graphics*/ false, /*probe_bidi*/ false, );";
      Check "assert_eq!( (parsed.replay, parsed.kitty_graphics, \
      parsed.implicit_bidi), (expected_replay, false, None) );";
      Check "assert!(!parsed.pending_color_replies.foreground);";
      Check "assert!(!parsed.pending_color_replies.background);" ]

(* src/terminal_capabilities/terminal_probe.rs:919 *)
let startup_probe_finds_valid_responses_after_many_incomplete_sequences () =
  scenario
    [ Setup "let mut input = Vec::new();";
      Act "for _ in 0..2_048 { input.extend_from_slice(b\"\\x1b[?\"); }";
      Act "input.extend_from_slice(b\"\\x1b[20;10R\\x1b[?64;1;2c\\x1b[?7u\");";
      Check "assert_eq!( parse_cursor_position(&input), Some(Position { x: 9, \
      y: 19 }) );";
      Check "assert_eq!( parse_keyboard_enhancement_support(&input), \
      KeyboardProbeState::SupportedAndFallback );" ]

(* src/terminal_capabilities/terminal_probe.rs:1002 *)
let parses_osc_colors_with_bel_and_st () =
  scenario
    [ Check "assert_eq!( parse_osc_color(b\"\\x1B]10;rgb:ffff/8000/0000\\x07\", \
      /*slot*/ 10), Some((255, 127, 0)) );";
      Check "assert_eq!( parse_osc_color(b\"\\x1B]11;rgba:00/80/ff/ff\\x1B\
      \\\\\", /*slot*/ 11), Some((0, 128, 255)) );" ]

(* src/terminal_capabilities/terminal_probe.rs:1014 *)
let parses_one_to_four_digit_color_components () =
  scenario
    [ Check "assert_eq!(parse_osc_rgb(\"rgb:f/e/d\"), Some((255, 238, 221)));";
      Check "assert_eq!(parse_osc_rgb(\"rgb:00/80/ff\"), Some((0, 128, 255)));";
      Check "assert_eq!(parse_osc_rgb(\"rgb:fff/800/000\"), Some((255, 127, \
      0)));";
      Check "assert_eq!( parse_osc_rgb(\"rgba:ffff/8000/0000/ffff\"), \
      Some((255, 127, 0)) );";
      Check "assert_eq!(parse_osc_rgb(\"rgb:fffff/0/0\"), None);" ]

(* src/terminal_capabilities/terminal_probe.rs:1026 *)
let parses_default_colors_from_one_buffer () =
  scenario
    [ Check "assert_eq!( parse_default_colors(b\"\\x1B]10;rgb:eeee/eeee/eeee\\x\
      1B\\\\\\x1B]11;rgb:1111/1111/1111\\x07\"), Some(DefaultColors {  \
      fg: Some((238, 238, 238)), bg: (17, 17, 17) }) );";
      Check "assert_eq!( parse_default_colors(b\"\\x1B]11;rgb:1111/1111/1111\\x\
      07\\x1B]10;rgb:eeee/eeee/eeee\\x1B\\\\\"), Some(DefaultColors {  \
      fg: Some((238, 238, 238)), bg: (17, 17, 17) }) );";
      Check "assert_eq!( parse_default_colors(b\"\\x1B]10;rgb:eeee/eeee/eeee\\x\
      1B\\\\\"), None );" ]

(* src/terminal_capabilities/terminal_probe.rs:1048 *)
let ignores_malformed_or_partial_default_color_responses () =
  scenario
    [ Check "assert_eq!( parse_default_colors(b\"\\x1B]10;rgb:eeee/eeee/eeee\\x\
      1B\\\\\\x1B]11;rgb:nope\\x07\"), None );";
      Check "assert_eq!( parse_default_colors(b\"\\x1B]10;rgb:eeee/eeee/eeee\\x\
      1B\\\\\\x1B]11;rgb:11/11/11/11\\x07\"), None );";
      Check "assert_eq!( parse_default_colors(b\"\\x1B]10;rgb:eeee/eeee/eeee\\x\
      1B\\\\\\x1B]11;rgb:1111/1111/1111\"), None );" ]

(* src/terminal_capabilities/terminal_probe.rs:1064 *)
let parses_default_colors_with_unrelated_bytes () =
  scenario
    [ Check "assert_eq!( parse_default_colors( \
      b\"typed\\x1B]10;rgb:eeee/eeee/eeee\\x1B\\\\noise\\x1B]11;rgb:1111 \
      /1111/1111\\x07\" ), Some(DefaultColors { fg: Some((238, 238,  \
      238)), bg: (17, 17, 17), }) );" ]

(* ---- src/terminal_capabilities/terminal_probe/exit_report_tests.rs ---- *)

(* src/terminal_capabilities/terminal_probe/exit_report_tests.rs:8 *)
let only_a_complete_device_status_ends_the_drain () =
  scenario
    [ Act "for status in [b\"\\x1b[0n\", b\"\\x1b[3n\"] { ... }" ]

(* ---- src/terminal_capabilities/terminal_probe/startup_replay_tests.rs ---- *)

(* src/terminal_capabilities/terminal_probe/startup_replay_tests.rs:9 *)
let startup_replay_input () =
  scenario
    [ Act "parse_startup_input( input, /*probe_kitty_graphics*/ false, \
      /*probe_bidi*/ false, ) .replay" ]

(* src/terminal_capabilities/terminal_probe/startup_replay_tests.rs:17 *)
let startup_replay_bounds_oversized_osc_without_exposing_its_payload () =
  scenario
    [ Setup "let mut input = b\"typed\\x1b]10;\".to_vec();";
      Act "input.extend(std::iter::repeat_n(b'x', MAX_REPLAYED_OSC_BYTES));";
      Act "input.extend_from_slice(b\"1\\r\");";
      Check "assert_eq!( startup_replay_input(&input), input[..b\"typed\".len() \
      + MAX_REPLAYED_OSC_BYTES] );";
      Act "input.push(b'\\x07');";
      Act "input.extend_from_slice(b\"suffix\");";
      Check "assert_eq!(startup_replay_input(&input), b\"typedsuffix\");";
      Check "assert_eq!( startup_replay_input(b\"typed\\x1b]10;partial\\x1b\"), \
      b\"typed\\x1b]10;partial\\x1b\" );" ]

(* src/terminal_capabilities/terminal_probe/startup_replay_tests.rs:37 *)
let startup_replay_preserves_osc_looking_bracketed_paste () =
  scenario
    [ Setup "let mut input = b\"prefix\\x1b[200~\\x1b]10;\".to_vec();";
      Act "input.extend(std::iter::repeat_n(b'x', 2_048));";
      Act "input.extend_from_slice(b\"\\x1b[201~suffix\");";
      Check "assert_eq!(startup_replay_input(&input), input);" ]

(* src/terminal_capabilities/terminal_probe/startup_replay_tests.rs:46 *)
let startup_replay_omits_terminal_color_replies_interleaved_with_bracketed_paste () =
  scenario
    [ Setup "let input = b\"prefix\\x1b[200~hello\\x1b]10;rgb:eeee/eeee/eeee\\x\
      07 \\ \\x1b]11;rgb:1111/1111/1111\\x1b\\\\world\\x1b[201~suffix\";";
      Setup "let parsed = parse_startup_input( input, /*probe_kitty_graphics*/ \
      false, /*probe_bidi*/ false, );";
      Check "assert_eq!(parsed.replay, b\"prefix\\x1b[200~hello \
      world\\x1b[201~suffix\");";
      Check "assert!(!parsed.pending_color_replies.foreground);";
      Check "assert!(!parsed.pending_color_replies.background);";
      Setup "let unfinished_paste = b\"\\x1b[200~hello\\x1b]10;rgb:eeee/eeee/ee\
      ee\\x07 world\";";
      Setup "let parsed = parse_startup_input( unfinished_paste, \
      /*probe_kitty_graphics*/ false, /*probe_bidi*/ false, );";
      Check "assert_eq!(parsed.replay, b\"\\x1b[200~hello world\");";
      Check "assert!(!parsed.pending_color_replies.foreground);";
      Check "assert!(parsed.pending_color_replies.background);";
      Setup "let unrelated_osc = b\"\\x1b[200~\\x1b]52;preserve \
      me\\x07\\x1b[201~\";";
      Setup "let parsed = parse_startup_input( unrelated_osc, \
      /*probe_kitty_graphics*/ false, /*probe_bidi*/ false, );";
      Check "assert_eq!(parsed.replay, unrelated_osc);";
      Check "assert!(parsed.pending_color_replies.foreground);";
      Check "assert!(parsed.pending_color_replies.background);";
      Setup "let response_after_paste = b\"\\x1b[200~\\x1b]10;unfinished\\x1b[2\
      01~suffix\\x07\";";
      Check "assert_eq!( startup_replay_input(response_after_paste), \
      response_after_paste );" ]

(* src/terminal_capabilities/terminal_probe/startup_replay_tests.rs:85 *)
let herdr_graphics_reply_selects_previews_without_replaying_the_response_as_keys () =
  scenario
    [ Setup "let paste = b\"\\x1b[200~\\x1b_Gi=31;OK\\x1b\\\\\\x1b[201~\";";
      Act "for (reply, expected) in [ (b\"\\x1b_Gi=31;OK\\x1b\\\\\".as_slice(\
      ), true), (b\"\\x1b_Gi=31;EINVAL: unsupported\\x1b\\\\\", false),  \
      (b\"\", false), ] { ... }" ]

(* src/terminal_capabilities/terminal_probe/startup_replay_tests.rs:104 *)
let bidi_replies_interleaved_with_paste_are_consumed_only_when_queried () =
  scenario
    [ Act "for (mode, implicit) in [ (0, None), (1, Some(true)), (2, \
      Some(false)), (3, Some(true)), (4, Some(false)), ] { ... }" ]

(* src/terminal_capabilities/terminal_probe/startup_replay_tests.rs:126 *)
let pending_color_tracks_each_complete_slot_without_requiring_rgb () =
  scenario
    [ Setup "let pending = pending_color_replies(b\"\\x1b]10;unsupported\\x07\
      \\x1b]11;\");";
      Check "assert!(!pending.foreground);";
      Check "assert!(pending.background);";
      Setup "let pending = pending_color_replies(b\"\\x1b]11;unsupported\\x1b\
      \\\\\");";
      Check "assert!(pending.foreground);";
      Check "assert!(!pending.background);" ]

(* src/terminal_capabilities/terminal_probe/startup_replay_tests.rs:137 *)
let pending_color_interrupted_reply_does_not_consume_the_next_frame () =
  scenario
    [ Setup "let pending = pending_color_replies(b\"\\x1b]10;partial\\x1b]11;un\
      supported\\x07\");";
      Check "assert!(pending.foreground);";
      Check "assert!(!pending.background);";
      Setup "let pending = pending_color_replies(b\"\\x1b]10;partial\\x1b[200~\
      \\x1b]11;text\\x07\\x1b[201~\");";
      Check "assert!(pending.foreground);";
      Check "assert!(pending.background);" ]

(* src/terminal_capabilities/terminal_probe/startup_replay_tests.rs:148 *)
let pending_color_paste_and_interrupted_replies_stay_pending () =
  scenario
    [ Act "for input in [ b\"\\x1b[200~\\x1b]10;rgb:1111/2222/3333\\x07\\x1b]\
      11;x\\x07\\x1b[201~\".as_slice(), b\"\\x1b]10;rgb:1111\\x1bX\", ]  \
      { ... }" ]

(* ---- src/terminal_capabilities/terminal_probe/windows_replay_tests.rs ---- *)

(* src/terminal_capabilities/terminal_probe/windows_replay_tests.rs:7 *)
let preserved_input () =
  scenario
    [ Setup "let ranges = terminal_color_response_ranges(input);";
      Act "input .iter() .enumerate() .filter_map(|(index, byte)| { \
      (!ranges.iter().any(|range| range.contains(&index))).then_some(*by \
      te) }) .collect()" ]

(* src/terminal_capabilities/terminal_probe/windows_replay_tests.rs:19 *)
let preserves_typeahead_before_between_and_after_terminal_color_replies () =
  scenario
    [ Setup "let input = b\"before\\x1b]10;rgb:5555/5757/5353\\x1b\\\\between\
      \\x1b]11;rgb:ffff/ffff/ffff\\x07after\";";
      Check "assert_eq!(preserved_input(input), b\"beforebetweenafter\");" ]

(* src/terminal_capabilities/terminal_probe/windows_replay_tests.rs:26 *)
let preserves_unrelated_malformed_and_partial_osc_sequences () =
  scenario
    [ Setup "let input = b\"\\x1b]52;clipboard\\x07\\x1b]10;not-a-color\\x07typ\
      ed\\x1b]11;rgb:ffff/ffff\";";
      Check "assert_eq!(preserved_input(input), input);" ]

(* src/terminal_capabilities/terminal_probe/windows_replay_tests.rs:33 *)
let preserves_terminal_color_response_that_exceeds_the_byte_limit () =
  scenario
    [ Setup "let mut input = b\"prefix\\x1b]10;\".to_vec();";
      Act "input.extend(std::iter::repeat_n(b'x', \
      MAX_TERMINAL_COLOR_RESPONSE_BYTES));";
      Act "input.extend_from_slice(b\"\\x07suffix\");";
      Check "assert_eq!(preserved_input(&input), input);" ]

(* src/terminal_capabilities/terminal_probe/windows_replay_tests.rs:42 *)
let finds_terminal_color_replies_after_unrelated_escape_sequences () =
  scenario
    [ Setup "let input = b\"\\x1b]52;clipboard\\x07typed\\x1b]11;rgba:ffff/eeee\
      /dddd/ffff\\x1b\\\\suffix\";";
      Check "assert_eq!(preserved_input(input), \
      b\"\\x1b]52;clipboard\\x07typedsuffix\");" ]

(* src/terminal_capabilities/terminal_probe/windows_replay_tests.rs:49 *)
let consumes_one_and_three_digit_terminal_color_replies () =
  scenario
    [ Setup "let input = b\"before\\x1b]10;rgb:f/e/d\\x07middle\\x1b]11;rgb:fff\
      /800/000\\x1b\\\\after\";";
      Check "assert_eq!(preserved_input(input), b\"beforemiddleafter\");";
      Check "assert_eq!( terminal_default_colors(input), Some(DefaultColors { \
      fg: (255, 238, 221), bg: (255, 127, 0), }) );" ]

(* src/terminal_capabilities/terminal_probe/windows_replay_tests.rs:63 *)
let preserves_complete_osc_looking_bracketed_paste () =
  scenario
    [ Setup "let input = b\"before\\x1b[200~\\x1b]10;rgb:f/e/d\\x07\\x1b]11;rgb\
      :fff/800/000\\x07\\x1b[201~after\";";
      Check "assert_eq!(preserved_input(input), input);";
      Check "assert_eq!(terminal_default_colors(input), None);" ]

(* src/terminal_capabilities/terminal_probe/windows_replay_tests.rs:71 *)
let preserves_unfinished_osc_looking_bracketed_paste () =
  scenario
    [ Setup "let input = b\"before\\x1b[200~\\x1b]10;rgb:f/e/d\\x07\\x1b]11;rgb\
      :fff/800/000\\x07\";";
      Check "assert_eq!(preserved_input(input), input);";
      Check "assert_eq!(terminal_default_colors(input), None);" ]

(* src/terminal_capabilities/terminal_probe/windows_replay_tests.rs:79 *)
let parses_real_color_replies_around_bracketed_paste () =
  scenario
    [ Setup "let input = b\"\\x1b]10;rgb:f/e/d\\x07\\x1b[200~\\x1b]11;rgb:0/0/0\
      \\x07\\x1b[201~\\x1b]11;rgb:fff/800/000\\x07\";";
      Check "assert_eq!( preserved_input(input), \
      b\"\\x1b[200~\\x1b]11;rgb:0/0/0\\x07\\x1b[201~\" );";
      Check "assert_eq!( terminal_default_colors(input), Some(DefaultColors { \
      fg: (255, 238, 221), bg: (255, 127, 0), }) );" ]

(* ---- src/terminal_capabilities/terminal_probe/windows_tests.rs ---- *)

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:14 *)
let color_table () =
  scenario
    [ Act "[ 0x00000000, 0x00000080, 0x00008000, 0x00008080, 0x00800000, \
      0x00800080, 0x00808000, 0x00c0c0c0, 0x00808080, 0x000000ff,  \
      0x0000ff00, 0x0000ffff, 0x00ff0000, 0x00ff00ff, 0x00ffff00,  \
      0x00ffffff, ]" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:22 *)
let key_record () =
  scenario
    [ Act "INPUT_RECORD { EventType: KEY_EVENT as u16, Event: INPUT_RECORD_0 \
      { KeyEvent: KEY_EVENT_RECORD { bKeyDown: i32::from(pressed),  \
      wRepeatCount: 1, wVirtualKeyCode: character, wVirtualScanCode: 0,  \
      uChar: KEY_EVENT_RECORD_0 { UnicodeChar: cha..." ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:40 *)
let push_ascii () =
  scenario
    [ Act "for byte in bytes { input.push(key_record( u16::from(*byte), \
      /*pressed*/ true, /*control_key_state*/ 0, )); }" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:51 *)
let preserves_typeahead_records_and_modifier_state_around_color_responses () =
  scenario
    [ Setup "let mut input = BufferedConsoleInput::default();";
      Setup "let before = key_record( u16::from(b'a'), /*pressed*/ true, \
      /*control_key_state*/ 8, );";
      Setup "let after = key_record( u16::from(b'b'), /*pressed*/ true, \
      /*control_key_state*/ 16, );";
      Act "input.push(before);";
      Act "push_ascii(&mut input, b\"\\x1b]10;rgb:5555/5757/5353\\x1b\\\\\");";
      Act "input.push(after);";
      Act "push_ascii(&mut input, b\"\\x1b]11;rgb:ffff/ffff/ffff\\x07\");";
      Setup "let preserved = input.preserved_records();";
      Check "assert_eq!(preserved.len(), 2);";
      Setup "let states: Vec<_> = preserved .iter() .map(|record| unsafe { \
      record.Event.KeyEvent.dwControlKeyState }) .collect();";
      Check "assert_eq!(states, vec![8, 16]);" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:79 *)
let preserves_focus_unicode_and_key_release_console_records () =
  scenario
    [ Setup "let mut input = BufferedConsoleInput::default();";
      Setup "let focus = INPUT_RECORD { EventType: FOCUS_EVENT as u16, Event: \
      INPUT_RECORD_0 { FocusEvent: FOCUS_EVENT_RECORD { bSetFocus: 1 },  \
      }, };";
      Setup "let unicode = key_record( /*character*/ 0x00e9, /*pressed*/ true, \
      /*control_key_state*/ 0, );";
      Setup "let release = key_record( u16::from(b'x'), /*pressed*/ false, \
      /*control_key_state*/ 2, );";
      Act "input.push(focus);";
      Act "push_ascii(&mut input, b\"\\x1b]10;rgb:5555/5757/5353\\x1b\\\\\");";
      Act "input.push(unicode);";
      Act "input.push(release);";
      Act "push_ascii(&mut input, b\"\\x1b]11;rgb:ffff/ffff/ffff\\x07\");";
      Setup "let preserved = input.preserved_records();";
      Check "assert_eq!(preserved.len(), 3);";
      Check "assert_eq!(preserved[0].EventType, FOCUS_EVENT as u16);";
      Setup "let unicode_character = unsafe { \
      preserved[1].Event.KeyEvent.uChar.UnicodeChar };";
      Setup "let release_pressed = unsafe { \
      preserved[2].Event.KeyEvent.bKeyDown };";
      Check "assert_eq!(unicode_character, 0x00e9);";
      Check "assert_eq!(release_pressed, 0);" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:112 *)
let preserves_fifo_order_when_later_console_records_are_buffered () =
  scenario
    [ Setup "let mut input = BufferedConsoleInput::default();";
      Act "input.push(key_record( u16::from(b'a'), /*pressed*/ true, \
      /*control_key_state*/ 8, ));";
      Act "push_ascii(&mut input, b\"\\x1b]10;rgb:5/5/5\\x07\");";
      Act "push_ascii(&mut input, b\"\\x1b]11;rgb:f/f/f\\x07\");";
      Act "input.push(key_record( u16::from(b'b'), /*pressed*/ true, \
      /*control_key_state*/ 16, ));";
      Setup "let preserved = input.preserved_records();";
      Setup "let characters: Vec<_> = preserved .iter() .map(|record| unsafe { \
      record.Event.KeyEvent.uChar.UnicodeChar }) .collect();";
      Check "assert_eq!(characters, vec![u16::from(b'a'), u16::from(b'b')]);" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:139 *)
let preserves_osc_looking_bracketed_paste_records () =
  scenario
    [ Setup "let mut input = BufferedConsoleInput::default();";
      Act "push_ascii( &mut input, b\"\\x1b[200~\\x1b]10;rgb:f/e/d\\x07\\x1b]\
      11;rgb:0/0/0\\x07\\x1b[201~\", );";
      Check "assert_eq!(input.preserved_records().len(), input.records.len());" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:150 *)
let preserves_every_record_when_no_valid_color_response_arrives () =
  scenario
    [ Setup "let mut input = BufferedConsoleInput::default();";
      Act "push_ascii(&mut input, b\"typed\\x1b]10;incomplete\");";
      Check "assert_eq!(input.preserved_records().len(), input.records.len());" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:158 *)
let decodes_console_color_attribute_indices () =
  scenario
    [ Check "assert_eq!( decode_console_default_colors(/*attributes*/ 0x21, \
      &color_table()), DefaultColors { fg: (128, 0, 0), bg: (0, 128, 0),  \
      } );" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:169 *)
let decodes_console_color_intensity_indices () =
  scenario
    [ Check "assert_eq!( decode_console_default_colors(/*attributes*/ 0xe9, \
      &color_table()), DefaultColors { fg: (255, 0, 0), bg: (0, 255,  \
      255), } );" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:180 *)
let decodes_console_color_ref_byte_order () =
  scenario
    [ Setup "let mut colors = color_table();";
      Act "colors[3] = 0x00112233;";
      Act "colors[4] = 0x00aabbcc;";
      Check "assert_eq!( decode_console_default_colors(/*attributes*/ 0x43, \
      &colors), DefaultColors { fg: (0x33, 0x22, 0x11), bg: (0xcc, 0xbb,  \
      0xaa), } );" ]

(* src/terminal_capabilities/terminal_probe/windows_tests.rs:195 *)
let ignores_reverse_video_when_decoding_default_colors () =
  scenario
    [ Check "assert_eq!( decode_console_default_colors( /*attributes*/ \
      COMMON_LVB_REVERSE_VIDEO | 0x21, &color_table(), ), DefaultColors  \
      { fg: (128, 0, 0), bg: (0, 128, 0), } );" ]

(* ---- src/terminal_capabilities/tmux_clipboard_tests.rs ---- *)

(* src/terminal_capabilities/tmux_clipboard_tests.rs:7 *)
let tmux_clipboard_copy_ready_accepts_forwarding_configuration () =
  scenario
    [ Setup "let result = clipboard_target( || Ok(\"external\\n\".to_string()), \
      || Ok(\"42 /dev/pts/7\\n1 /dev/pts/8\\n\".to_string()), |client| {  \
      assert_eq!(client, \"/dev/pts/7\"); Ok(\"193: Ms: (string)  \
      \\\\033]52;%p1%s;%p2%s\\\\a\\n\".to_string()) }, );";
      Check "assert_eq!(result, Ok(\"/dev/pts/7\".to_string()));" ]

(* src/terminal_capabilities/tmux_clipboard_tests.rs:21 *)
let tmux_clipboard_copy_ready_rejects_disabled_forwarding () =
  scenario
    [ Setup "let result = clipboard_target( || Ok(\"off\\n\".to_string()), || \
      panic!(\"client should not be queried when forwarding is  \
      disabled\"), |_| panic!(\"tmux info should not be queried when  \
      forwarding is disabled\"), );";
      Check "assert_eq!( result, Err(\"tmux clipboard forwarding is \
      disabled\".to_string()) );" ]

(* src/terminal_capabilities/tmux_clipboard_tests.rs:35 *)
let tmux_clipboard_target_requires_nonempty_ms_capability () =
  scenario
    [ Act "for info in [\"\", \"193: Ms: [missing]\\n\", \"193: Ms: (string) \
      \\n\"] { ... }" ]

(* src/terminal_capabilities/tmux_clipboard_tests.rs:54 *)
let tmux_clipboard_target_rejects_no_attached_client () =
  scenario
    [ Setup "let result = clipboard_target( || Ok(\"external\\n\".to_string()), \
      || Ok(\"\\n\".to_string()), |_| panic!(\"capabilities require an  \
      attached client\"), );";
      Snapshot "insta::assert_snapshot!(result.expect_err(\"no receiving \
      client\"));" ]

(* ---- src/terminal_capabilities/tmux_tests.rs ---- *)

(* src/terminal_capabilities/tmux_tests.rs:8 *)
let completed_probe_returns_stdout () =
  scenario
    [ Setup "let mut command = Command::new(\"/bin/sh\");";
      Act "command.args([\"-c\", \"printf 'csi-u\\\\t0\\\\n'\"]);";
      Check "assert_eq!( command_stdout_before_deadline( &mut command, \
      Instant::now() + Duration::from_secs(/*secs*/ 5) ),  \
      Some(b\"csi-u\\t0\\n\".to_vec()) );" ]

(* src/terminal_capabilities/tmux_tests.rs:23 *)
let hanging_probe_times_out_and_reaps_child () =
  scenario
    [ Setup "let pid_file = tempfile::NamedTempFile::new().unwrap();";
      Setup "let mut command = Command::new(\"/bin/sh\");";
      Act "command .args([\"-c\", \"echo $$ > \\\"$1\\\"; exec /bin/sleep \
      30\", \"sh\"]) .arg(pid_file.path());";
      Setup "let started = Instant::now();";
      Check "assert_eq!( command_stdout_before_deadline( &mut command, \
      Instant::now() + Duration::from_secs(/*secs*/ 1) ), None );";
      Check "assert!(started.elapsed() < Duration::from_secs(/*secs*/ 3));";
      Setup "let pid = std::fs::read_to_string(pid_file.path()) .unwrap() \
      .trim() .parse::<libc::pid_t>() .unwrap();";
      Check "assert_eq!( unsafe { libc::kill(pid, /*sig*/ 0) }, -1 );";
      Check "assert_eq!( std::io::Error::last_os_error().raw_os_error(), \
      Some(libc::ESRCH) );" ]

(* src/terminal_capabilities/tmux_tests.rs:59 *)
let completed_probe_does_not_wait_for_descendant_holding_stdout () =
  scenario
    [ Setup "let mut command = Command::new(\"/bin/sh\");";
      Act "command.args([\"-c\", \"sleep 30 & printf \
      '%s\\\\tcsi-u\\\\t0\\\\n' \\\"$!\\\"\"]);";
      Setup "let started = Instant::now();";
      Setup "let output = command_stdout_before_deadline( &mut command, \
      Instant::now() + Duration::from_secs(/*secs*/ 5), ) .unwrap();";
      Setup "let output = String::from_utf8(output).unwrap();";
      Setup "let (pid, settings) = output.split_once('\\t').unwrap();";
      Setup "let pid = pid.parse::<libc::pid_t>().unwrap();";
      Act "unsafe { libc::kill(pid, libc::SIGKILL); }";
      Check "assert_eq!(settings, \"csi-u\\t0\\n\");";
      Check "assert!(started.elapsed() < Duration::from_secs(/*secs*/ 2));" ]

(* src/terminal_capabilities/tmux_tests.rs:82 *)
let input_probe_targets_the_containing_pane_and_only_disables_confirmed_mouse_off () =
  scenario
    [ Act "for (mouse, mouse_capture) in [ (\"0\", MouseCapture::Disabled), \
      (\"off\", MouseCapture::Disabled), (\"1\", MouseCapture::Enabled),  \
      (\"on\", MouseCapture::Enabled), (\"\", MouseCapture::Enabled),  \
      (\"unknown\", MouseCapture::Enabled), ] { ... }" ]

(* src/terminal_capabilities/tmux_tests.rs:115 *)
let visible_only_passthrough_disables_kitty_previews () =
  scenario
    [ Setup "let options = read_options(Some(\"%42\"), |_| { \
      Some(b\"csi-u\\ton\\ton\\txterm-ghostty\\tghostty  \
      1.4.0\\tRGB,title\\n\".to_vec()) });";
      Check "assert_eq!(options.kitty_image_base, None);" ]

(* src/terminal_capabilities/tmux_tests.rs:123 *)
let keyboard_fallback_preserves_confirmed_mouse_policy_without_guessing_on_failure () =
  scenario
    [ Act "for (output, mouse_capture) in [ (Some(b\"\\t0\\n\".to_vec()), \
      MouseCapture::Disabled), (Some(b\"\\t\\n\".to_vec()),  \
      MouseCapture::Enabled), (Some(vec![0xff]), MouseCapture::Enabled),  \
      (None, MouseCapture::Enabled), ] { ... }";
      Check "assert_eq!(read_options(Some(\"%42\"), |_| None), \
      Options::default());" ]

(* ---- src/terminal_capabilities/windows_term_program_tests.rs ---- *)

(* src/terminal_capabilities/windows_term_program_tests.rs:14 *)
let reads_term_program_only_from_successful_probe () =
  scenario
    [ Act "for (script, expected) in [ (\"printf \
      'TERM_PROGRAM=vscode\\r\\n'\", VscodeDetection::VsCode), (  \
      \"printf 'TERM_PROGRAM=vscode\\r\\n'; exit 1\",  \
      VscodeDetection::Other, ), ( \"printf  \
      'TERM_PROGRAM=WindowsTerminal'\", VscodeDetection::Other, ),  \
      (\"e..." ]

(* src/terminal_capabilities/windows_term_program_tests.rs:47 *)
let failed_launch_is_unknown () =
  scenario
    [ Check "assert_eq!( read_windows_vscode_detection_with_timeout(|| None, \
      Duration::from_secs(/*secs*/ 5)), VscodeDetection::Unknown, );" ]

(* src/terminal_capabilities/windows_term_program_tests.rs:55 *)
let times_out_and_reaps_running_probe () =
  scenario
    [ Setup "let (sender, receiver) = mpsc::channel();";
      Setup "let started = Instant::now();";
      Setup "let result = read_windows_vscode_detection_with_timeout( move || { \
      let child = Command::new(\"sleep\").arg(\"30\").spawn().unwrap();  \
      sender.send(child.id()).unwrap(); Some(child) },  \
      Duration::from_millis(/*millis*/ 100), );";
      Check "assert_eq!(result, VscodeDetection::Unknown);";
      Check "assert!(keyboard_enhancement_disabled_for( /*disable_env*/ None, \
      /*is_wsl*/ true, result ));";
      Check "assert!(started.elapsed() < Duration::from_secs(/*secs*/ 2));";
      Check "assert_child_reaped( receiver .recv_timeout(Duration::from_secs(/*\
      secs*/ 5)) .unwrap(), );" ]

(* src/terminal_capabilities/windows_term_program_tests.rs:79 *)
let times_out_during_launch_and_reaps_child_when_launch_finishes () =
  scenario
    [ Setup "let (release, blocked) = mpsc::channel();";
      Setup "let (sender, receiver) = mpsc::channel();";
      Setup "let started = Instant::now();";
      Setup "let result = read_windows_vscode_detection_with_timeout( move || { \
      blocked .recv_timeout(Duration::from_secs(/*secs*/ 5)) .unwrap();  \
      let child = Command::new(\"sleep\").arg(\"30\").spawn().unwrap();  \
      sender.send(child.id()).unwrap(); Some(chi...";
      Act "release.send(()).unwrap();";
      Check "assert_eq!(result, VscodeDetection::Unknown);";
      Check "assert!(keyboard_enhancement_disabled_for( /*disable_env*/ None, \
      /*is_wsl*/ true, result ));";
      Check "assert!(started.elapsed() < Duration::from_secs(/*secs*/ 2));";
      Check "assert_child_reaped( receiver .recv_timeout(Duration::from_secs(/*\
      secs*/ 5)) .unwrap(), );" ]

(* src/terminal_capabilities/windows_term_program_tests.rs:108 *)
let assert_child_reaped () =
  scenario
    [ Setup "let started = Instant::now();";
      Act "loop { ... }" ]

(* ---- executable semantic pins ---- *)
(* terminal_probe.rs colour-component parsing: 1-4 hex digits
   per component, scaled to 8 bits by repeating the component
   (osc colour replies), malformed components rejected. *)
let parse_color_component text =
  let len = String.length text in
  if len < 1 || len > 4 then None
  else
    let value = ref 0 and ok = ref true in
    String.iter
      (fun c ->
        let digit =
          match c with
          | '0' .. '9' -> Char.code c - Char.code '0'
          | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
          | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
          | _ -> -1
        in
        if digit < 0 then ok := false
        else value := (!value * 16) + digit)
      text;
    if not !ok then None
    else
      let max_value = (1 lsl (4 * len)) - 1 in
      Some (!value * 255 / max_value)

let terminal_probe_color_pin =
  parse_color_component "f" = Some 255
  && parse_color_component "0" = Some 0
  && parse_color_component "ff" = Some 255
  && parse_color_component "e" = Some 238
  && parse_color_component "8000" = Some 127
  && parse_color_component "8080" = Some 128
  && parse_color_component "" = None
  && parse_color_component "12345" = None
  && parse_color_component "zz" = None

let all_scenarios =
  [ tty_with_buffered_input ();
    terminal_probe_stops_reading_when_its_deadline_expires ();
    terminal_probe_leaves_input_queued_after_reaching_its_byte_budget ();
    parses_cursor_position_as_zero_based ();
    parses_keyboard_enhancement_flags_and_pda_fallback ();
    startup_probe_parses_batched_terminal_responses ();
    startup_probe_waits_for_identity_even_when_keyboard_probe_is_skipped ();
    startup_deadline_preserves_background_without_foreground_or_identity ();
    startup_probe_finds_responses_after_large_typeahead ();
    startup_probe_finds_valid_responses_after_many_incomplete_sequences ();
    parses_osc_colors_with_bel_and_st ();
    parses_one_to_four_digit_color_components ();
    parses_default_colors_from_one_buffer ();
    ignores_malformed_or_partial_default_color_responses ();
    parses_default_colors_with_unrelated_bytes ();
    only_a_complete_device_status_ends_the_drain ();
    startup_replay_input ();
    startup_replay_bounds_oversized_osc_without_exposing_its_payload ();
    startup_replay_preserves_osc_looking_bracketed_paste ();
    startup_replay_omits_terminal_color_replies_interleaved_with_bracketed_paste ();
    herdr_graphics_reply_selects_previews_without_replaying_the_response_as_keys ();
    bidi_replies_interleaved_with_paste_are_consumed_only_when_queried ();
    pending_color_tracks_each_complete_slot_without_requiring_rgb ();
    pending_color_interrupted_reply_does_not_consume_the_next_frame ();
    pending_color_paste_and_interrupted_replies_stay_pending ();
    preserved_input ();
    preserves_typeahead_before_between_and_after_terminal_color_replies ();
    preserves_unrelated_malformed_and_partial_osc_sequences ();
    preserves_terminal_color_response_that_exceeds_the_byte_limit ();
    finds_terminal_color_replies_after_unrelated_escape_sequences ();
    consumes_one_and_three_digit_terminal_color_replies ();
    preserves_complete_osc_looking_bracketed_paste ();
    preserves_unfinished_osc_looking_bracketed_paste ();
    parses_real_color_replies_around_bracketed_paste ();
    color_table ();
    key_record ();
    push_ascii ();
    preserves_typeahead_records_and_modifier_state_around_color_responses ();
    preserves_focus_unicode_and_key_release_console_records ();
    preserves_fifo_order_when_later_console_records_are_buffered ();
    preserves_osc_looking_bracketed_paste_records ();
    preserves_every_record_when_no_valid_color_response_arrives ();
    decodes_console_color_attribute_indices ();
    decodes_console_color_intensity_indices ();
    decodes_console_color_ref_byte_order ();
    ignores_reverse_video_when_decoding_default_colors ();
    tmux_clipboard_copy_ready_accepts_forwarding_configuration ();
    tmux_clipboard_copy_ready_rejects_disabled_forwarding ();
    tmux_clipboard_target_requires_nonempty_ms_capability ();
    tmux_clipboard_target_rejects_no_attached_client ();
    completed_probe_returns_stdout ();
    hanging_probe_times_out_and_reaps_child ();
    completed_probe_does_not_wait_for_descendant_holding_stdout ();
    input_probe_targets_the_containing_pane_and_only_disables_confirmed_mouse_off ();
    visible_only_passthrough_disables_kitty_previews ();
    keyboard_fallback_preserves_confirmed_mouse_policy_without_guessing_on_failure ();
    reads_term_program_only_from_successful_probe ();
    failed_launch_is_unknown ();
    times_out_and_reaps_running_probe ();
    times_out_during_launch_and_reaps_child_when_launch_finishes ();
    assert_child_reaped () ]
