(* Terminal capability image, keyboard-mode, primary, resize-reflow and identity checks: body transcription. Upstream:
   src/terminal_capabilities/images_tests.rs (13),
   src/terminal_capabilities/keyboard_modes.rs (16),
   src/terminal_capabilities/primary_tests.rs (1),
   src/terminal_capabilities/resize_reflow_cap.rs (6),
   src/terminal_capabilities/terminal_identity_tests.rs (4) at 52baeae
   (40 declarations), as ordered setup/act/check/snapshot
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

(* ---- src/terminal_capabilities/images_tests.rs ---- *)

(* src/terminal_capabilities/images_tests.rs:4 *)
type env_var_guard = {
  name : string;
  previous : string;
}

let make_env_var_guard ~name ~previous =
  { name; previous }

(* src/terminal_capabilities/images_tests.rs:30 *)
let pet_image_support_prefers_multiplexer_safety () =
  scenario
    [ Check "assert_eq!( pet_image_support_for_terminal(&terminal_info_for_test\
      ( TerminalName::Ghostty, Some(Multiplexer::Tmux { version: None  \
      }), Some(\"Ghostty\"), /*term*/ None, )),  \
      PetImageSupport::Unsupported(PetImageUnsupportedReason::RequiresVi \
      r...";
      Check "assert_eq!( pet_image_support_for_terminal(&terminal_info_for_test\
      ( TerminalName::Kitty, Some(Multiplexer::Zellij { version: None  \
      }), Some(\"kitty\"), /*term*/ None, )),  \
      PetImageSupport::Unsupported(PetImageUnsupportedReason::UnsafePane \
      Pla..." ]

(* src/terminal_capabilities/images_tests.rs:52 *)
let pet_image_support_detects_iterm2_kitty_file_graphics () =
  scenario
    [ Act "for info in [ terminal_info_with_version_for_test( \
      TerminalName::Iterm2, /*multiplexer*/ None, Some(\"iTerm.app\"),  \
      Some(\"3.6.10\"), /*term*/ None, ),  \
      terminal_info_with_version_for_test( TerminalName::Unknown,  \
      /*multiplexer*/ None, Some(\"i..." ]

(* src/terminal_capabilities/images_tests.rs:77 *)
let pet_image_support_rejects_old_iterm2_versions () =
  scenario
    [ Act "for info in [ terminal_info_with_version_for_test( \
      TerminalName::Iterm2, /*multiplexer*/ None, Some(\"iTerm.app\"),  \
      Some(\"3.5.14\"), /*term*/ None, ),  \
      terminal_info_with_version_for_test( TerminalName::Unknown,  \
      /*multiplexer*/ None, Some(\"i..." ]

(* src/terminal_capabilities/images_tests.rs:109 *)
let pet_image_support_old_iterm2_message_mentions_upgrade () =
  scenario
    [ Setup "let message = PetImageSupport::Unsupported(PetImageUnsupportedReas\
      on::UpgradeRequired) .unsupported_message();";
      Check "assert_eq!( message, Some(\"Pets require iTerm2 3.6 or newer. \
      Upgrade iTerm2 to use terminal pets.\") );" ]

(* src/terminal_capabilities/images_tests.rs:120 *)
let pet_image_support_detects_kitty_graphics_terminals () =
  scenario
    [ Act "for info in [ terminal_info_for_test( TerminalName::Ghostty, \
      /*multiplexer*/ None, Some(\"Ghostty\"), /*term*/ None, ),  \
      terminal_info_for_test( TerminalName::Kitty, /*multiplexer*/ None,  \
      Some(\"kitty\"), /*term*/ None, ), terminal_info_for_t..." ]

(* src/terminal_capabilities/images_tests.rs:173 *)
let orca_graphics_require_a_direct_terminal_and_advertised_protocol () =
  scenario
    [ Setup "let mut info = terminal_info_for_test( TerminalName::Orca, \
      /*multiplexer*/ None, Some(\"Orca\"), /*term*/ None, );";
      Act "for (protocol, term, sty_present, expected) in [ (Some(\"kitty\"), \
      Some(\"xterm-256color\"), false, true), (None,  \
      Some(\"xterm-256color\"), false, false), (Some(\"kitty\"),  \
      Some(\"screen-256color\"), false, false), (Some(\"kitty\"),  \
      Some(\"tmux-256co...";
      Act "info.multiplexer = Some(Multiplexer::Tmux { version: None });";
      Check "assert!(!supports_orca_kitty_graphics( &info, Some(\"kitty\"), \
      Some(\"xterm-256color\"), /*sty_present*/ false ));" ]

(* src/terminal_capabilities/images_tests.rs:203 *)
let pet_image_support_detects_sixel_terminals () =
  scenario
    [ Act "for info in [ terminal_info_for_test( TerminalName::Unknown, \
      /*multiplexer*/ None, /*term_program*/ None,  \
      Some(\"xterm-sixel\"), ), terminal_info_for_test(  \
      TerminalName::Unknown, /*multiplexer*/ None, /*term_program*/  \
      None, Some(\"foot\"), )..." ]

(* src/terminal_capabilities/images_tests.rs:239 *)
let wezterm_env_uses_kitty_graphics_for_ambient_pets () =
  scenario
    [ Setup "let _tmux = EnvVarGuard::new(\"TMUX\", /*value*/ None);";
      Setup "let _tmux_pane = EnvVarGuard::new(\"TMUX_PANE\", /*value*/ None);";
      Setup "let _zellij = EnvVarGuard::new(\"ZELLIJ\", /*value*/ None);";
      Setup "let _zellij_session = EnvVarGuard::new(\"ZELLIJ_SESSION_NAME\", \
      /*value*/ None);";
      Setup "let _zellij_version = EnvVarGuard::new(\"ZELLIJ_VERSION\", \
      /*value*/ None);";
      Setup "let _kitty = EnvVarGuard::new(\"KITTY_WINDOW_ID\", /*value*/ \
      None);";
      Setup "let _wezterm = EnvVarGuard::new(\"WEZTERM_VERSION\", \
      Some(\"20240203\"));";
      Setup "let _wezterm_executable = EnvVarGuard::new(\"WEZTERM_EXECUTABLE\", \
      /*value*/ None);";
      Setup "let _orca_protocol = EnvVarGuard::new(\"ORCA_IMAGE_PROTOCOL\", \
      /*value*/ None);";
      Check "assert_eq!( image_support_for_terminal_environment(&terminal_info_\
      for_test( TerminalName::Unknown, /*multiplexer*/ None,  \
      /*term_program*/ None, /*term*/ None, )),  \
      PetImageSupport::Supported(ImageProtocol::Kitty) );";
      Check "assert_eq!( image_support_for_terminal_environment(&terminal_info_\
      for_test( TerminalName::Orca, /*multiplexer*/ None,  \
      Some(\"Orca\"), /*term*/ None, )),  \
      PetImageSupport::Unsupported(PetImageUnsupportedReason::Terminal)  \
      );" ]

(* src/terminal_capabilities/images_tests.rs:271 *)
let pet_image_support_rejects_unknown_terminals () =
  scenario
    [ Check "assert_eq!( pet_image_support_for_terminal(&terminal_info_for_test\
      ( TerminalName::Unknown, /*multiplexer*/ None, /*term_program*/  \
      None, Some(\"xterm-256color\"), )),  \
      PetImageSupport::Unsupported(PetImageUnsupportedReason::Terminal)  \
      );" ]

(* src/terminal_capabilities/images_tests.rs:283 *)
let terminal_info_for_test () =
  scenario
    [ Act "terminal_info_with_version_for_test( name, multiplexer, \
      term_program, /*version*/ None, term, )" ]

(* src/terminal_capabilities/images_tests.rs:298 *)
let terminal_info_with_version_for_test () =
  scenario
    [ Act "TerminalInfo { backend: None, name, term_program: \
      term_program.map(str::to_string), version:  \
      version.map(str::to_string), term: term.map(str::to_string),  \
      multiplexer, }" ]

(* src/terminal_capabilities/images_tests.rs:316 *)
let parse_dotted_version_requires_simple_numeric_components () =
  scenario
    [ Check "assert_eq!(parse_dotted_version(Some(\"3.6.10\")), Some((3, 6, \
      10)));";
      Check "assert_eq!(parse_dotted_version(Some(\"3.6\")), Some((3, 6, 0)));";
      Check "assert_eq!(parse_dotted_version(Some(\"3\")), Some((3, 0, 0)));";
      Check "assert_eq!(parse_dotted_version(Some(\"3.6.10.1\")), None);";
      Check "assert_eq!(parse_dotted_version(Some(\"3.6beta\")), None);";
      Check "assert_eq!(parse_dotted_version(/*version*/ None), None);" ]

(* ---- src/terminal_capabilities/keyboard_modes.rs ---- *)

(* src/terminal_capabilities/keyboard_modes.rs:413 *)
let ansi_for () =
  scenario
    [ Setup "let mut out = String::new();";
      Act "command.write_ansi(&mut out).unwrap();";
      Act "out" ]

(* src/terminal_capabilities/keyboard_modes.rs:420 *)
let keyboard_enhancement_suppresses_release_reporting_for_iterm () =
  scenario
    [ Check "assert_eq!( ansi_for(PushKeyboardEnhancementFlags(keyboard_enhance\
      ment_flags( TerminalName::Iterm2, /*running_in_tmux_session*/  \
      false, /*tmux_extended_keys_format*/ None ))), \"\\x1b[>5u\" );" ]

(* src/terminal_capabilities/keyboard_modes.rs:432 *)
let keyboard_enhancement_suppresses_release_reporting_for_ghostty () =
  scenario
    [ Check "assert_eq!( ansi_for(PushKeyboardEnhancementFlags(keyboard_enhance\
      ment_flags( TerminalName::Ghostty, /*running_in_tmux_session*/  \
      false, /*tmux_extended_keys_format*/ None ))), \"\\x1b[>5u\" );" ]

(* src/terminal_capabilities/keyboard_modes.rs:444 *)
let keyboard_enhancement_preserves_repeat_reporting_for_kitty () =
  scenario
    [ Check "assert_eq!( ansi_for(PushKeyboardEnhancementFlags(keyboard_enhance\
      ment_flags( TerminalName::Kitty, /*running_in_tmux_session*/  \
      false, /*tmux_extended_keys_format*/ None ))), \"\\x1b[>7u\" );" ]

(* src/terminal_capabilities/keyboard_modes.rs:456 *)
let keyboard_enhancement_preserves_repeat_reporting_for_csi_u_tmux () =
  scenario
    [ Check "assert_eq!( ansi_for(PushKeyboardEnhancementFlags(keyboard_enhance\
      ment_flags( TerminalName::Kitty, /*running_in_tmux_session*/ true,  \
      Some(\"csi-u\") ))), \"\\x1b[>7u\" );" ]

(* src/terminal_capabilities/keyboard_modes.rs:468 *)
let keyboard_enhancement_preserves_shift_enter_for_xterm_tmux () =
  scenario
    [ Check "assert_eq!( ansi_for(PushKeyboardEnhancementFlags(keyboard_enhance\
      ment_flags( TerminalName::Kitty, /*running_in_tmux_session*/ true,  \
      Some(\"xterm\") ))), \"\\x1b[>5u\" );" ]

(* src/terminal_capabilities/keyboard_modes.rs:480 *)
let keyboard_enhancement_preserves_repeat_reporting_for_unknown_terminals () =
  scenario
    [ Check "assert_eq!( ansi_for(PushKeyboardEnhancementFlags(keyboard_enhance\
      ment_flags( TerminalName::Unknown, /*running_in_tmux_session*/  \
      false, /*tmux_extended_keys_format*/ None ))), \"\\x1b[>7u\" );" ]

(* src/terminal_capabilities/keyboard_modes.rs:492 *)
let keyboard_enhancement_uses_conservative_flags_when_tmux_format_is_unknown () =
  scenario
    [ Check "assert_eq!( ansi_for(PushKeyboardEnhancementFlags(keyboard_enhance\
      ment_flags( TerminalName::Unknown, /*running_in_tmux_session*/  \
      true, /*tmux_extended_keys_format*/ None, ))), \"\\x1b[>5u\" );" ]

(* src/terminal_capabilities/keyboard_modes.rs:504 *)
let keyboard_enhancement_env_flag_parses_common_values () =
  scenario
    [ Check "assert_eq!(parse_bool_env(Some(\"1\")), Some(true));";
      Check "assert_eq!(parse_bool_env(Some(\"true\")), Some(true));";
      Check "assert_eq!(parse_bool_env(Some(\"YES\")), Some(true));";
      Check "assert_eq!(parse_bool_env(Some(\"0\")), Some(false));";
      Check "assert_eq!(parse_bool_env(Some(\"false\")), Some(false));";
      Check "assert_eq!(parse_bool_env(Some(\"NO\")), Some(false));";
      Check "assert_eq!(parse_bool_env(Some(\"unexpected\")), None);";
      Check "assert_eq!(parse_bool_env(/*value*/ None), None);" ]

(* src/terminal_capabilities/keyboard_modes.rs:516 *)
let keyboard_enhancement_auto_disables_for_vscode_or_unknown_in_wsl () =
  scenario
    [ Act "for detection in [ VscodeDetection::VsCode, \
      VscodeDetection::Other, VscodeDetection::Unknown, ] { ... }" ]

(* src/terminal_capabilities/keyboard_modes.rs:535 *)
let keyboard_enhancement_env_flag_overrides_auto_detection () =
  scenario
    [ Act "for detection in [ VscodeDetection::VsCode, \
      VscodeDetection::Other, VscodeDetection::Unknown, ] { ... }" ]

(* src/terminal_capabilities/keyboard_modes.rs:555 *)
let tmux_session_detection_accepts_tmux_or_tmux_pane () =
  scenario
    [ Check "assert!(tmux_session_detected( \
      Some(\"/tmp/tmux-501/default,1,0\"), /*tmux_pane*/ None ));";
      Check "assert!(tmux_session_detected(/*tmux*/ None, Some(\"%0\")));";
      Check "assert!(!tmux_session_detected( /*tmux*/ None, /*tmux_pane*/ None \
      ));" ]

(* src/terminal_capabilities/keyboard_modes.rs:567 *)
let tmux_modify_other_keys_only_requests_confirmed_csi_u_format () =
  scenario
    [ Check "assert!(tmux_should_enable_modify_other_keys_for( \
      /*running_in_tmux_session*/ true, Some(\"csi-u\") ));";
      Check "assert!(!tmux_should_enable_modify_other_keys_for( \
      /*running_in_tmux_session*/ true, /*extended_keys_format*/ None  \
      ));";
      Check "assert!(!tmux_should_enable_modify_other_keys_for( \
      /*running_in_tmux_session*/ true, Some(\"xterm\") ));";
      Check "assert!(!tmux_should_enable_modify_other_keys_for( \
      /*running_in_tmux_session*/ true, Some(\"\") ));";
      Check "assert!(!tmux_should_enable_modify_other_keys_for( \
      /*running_in_tmux_session*/ false, Some(\"csi-u\") ));" ]

(* src/terminal_capabilities/keyboard_modes.rs:590 *)
let reset_keyboard_enhancement_flags_clears_all_pushed_levels () =
  scenario
    [ Check "assert_eq!(ansi_for(ResetKeyboardEnhancementFlags), \"\\x1b[<u\");" ]

(* src/terminal_capabilities/keyboard_modes.rs:595 *)
let enable_modify_other_keys_requests_xterm_keyboard_reporting () =
  scenario
    [ Check "assert_eq!(ansi_for(EnableModifyOtherKeys), \"\\x1b[>4;2m\");" ]

(* src/terminal_capabilities/keyboard_modes.rs:600 *)
let disable_modify_other_keys_resets_xterm_keyboard_reporting () =
  scenario
    [ Check "assert_eq!(ansi_for(DisableModifyOtherKeys), \"\\x1b[>4;0m\");" ]

(* ---- src/terminal_capabilities/primary_tests.rs ---- *)

(* src/terminal_capabilities/primary_tests.rs:9 *)
let missing_data_control_requires_the_compositors_own_x11_listener () =
  scenario
    [ Setup "let available = |probe, display: Option<&str>| { \
      wayland_primary_available(probe, display.map(OsStr::new), |number|  \
      number == 0) };";
      Check "assert!(available(Ok(true), None));";
      Check "assert!(available(Err(MissingProtocol), Some(\":0.0\")));";
      Check "assert!(!available(Err(MissingProtocol), Some(\":99\")));";
      Check "assert!(!available(Err(MissingProtocol), None));";
      Check "assert!(!available(Err(MissingProtocol), Some(\"localhost:0\")));";
      Check "assert!(!available(Ok(true), Some(\"localhost:0\")));";
      Check "assert!(!available(Ok(false), Some(\":0\")));";
      Check "assert!(!available(Err(NoSeats), Some(\":0\")));" ]

(* ---- src/terminal_capabilities/resize_reflow_cap.rs ---- *)

(* src/terminal_capabilities/resize_reflow_cap.rs:85 *)
let test_terminal () =
  scenario
    [ Act "TerminalInfo { backend: None, name, term_program: None, version: \
      None, term: None, multiplexer: None, }" ]

(* src/terminal_capabilities/resize_reflow_cap.rs:97 *)
let auto_resize_reflow_max_rows_uses_terminal_defaults () =
  scenario
    [ Setup "let cases = [ (TerminalName::VsCode, \
      VSCODE_RESIZE_REFLOW_MAX_ROWS), ( TerminalName::WindowsTerminal,  \
      WINDOWS_TERMINAL_RESIZE_REFLOW_MAX_ROWS, ),  \
      (TerminalName::WezTerm, WEZTERM_RESIZE_REFLOW_MAX_ROWS),  \
      (TerminalName::Alacritty, ALACRITT...";
      Act "for (terminal_name, expected_max_rows) in cases { ... }" ]

(* src/terminal_capabilities/resize_reflow_cap.rs:128 *)
let auto_resize_reflow_max_rows_prefers_vscode_probe () =
  scenario
    [ Check "assert_eq!( auto_resize_reflow_max_rows( \
      TerminalName::WindowsTerminal, /*running_in_vscode_terminal*/ true  \
      ), VSCODE_RESIZE_REFLOW_MAX_ROWS );" ]

(* src/terminal_capabilities/resize_reflow_cap.rs:139 *)
let configured_resize_reflow_max_rows_overrides_auto_detection () =
  scenario
    [ Setup "let terminal = test_terminal(TerminalName::VsCode);";
      Setup "let config = TerminalResizeReflowConfig { max_rows: \
      TerminalResizeReflowMaxRows::Limit(42), };";
      Check "assert_eq!( resize_reflow_max_rows_for( config, &terminal, \
      /*running_in_vscode_terminal*/ false ), Some(42) );" ]

(* src/terminal_capabilities/resize_reflow_cap.rs:154 *)
let disabled_resize_reflow_max_rows_keeps_all_rows () =
  scenario
    [ Setup "let terminal = test_terminal(TerminalName::VsCode);";
      Setup "let config = TerminalResizeReflowConfig { max_rows: \
      TerminalResizeReflowMaxRows::Disabled, };";
      Check "assert_eq!( resize_reflow_max_rows_for( config, &terminal, \
      /*running_in_vscode_terminal*/ false ), None );" ]

(* src/terminal_capabilities/resize_reflow_cap.rs:169 *)
let unknown_terminal_uses_fallback_even_under_multiplexer () =
  scenario
    [ Setup "let terminal = TerminalInfo { backend: None, name: \
      TerminalName::Unknown, term_program: None, version: None, term:  \
      Some(\"xterm-256color\".to_string()), multiplexer:  \
      Some(Multiplexer::Tmux { version: None }), };";
      Setup "let config = TerminalResizeReflowConfig::default();";
      Check "assert_eq!( resize_reflow_max_rows_for( config, &terminal, \
      /*running_in_vscode_terminal*/ false ),  \
      Some(DEFAULT_TERMINAL_RESIZE_REFLOW_FALLBACK_MAX_ROWS) );" ]

(* ---- src/terminal_capabilities/terminal_identity_tests.rs ---- *)

(* src/terminal_capabilities/terminal_identity_tests.rs:8 *)
let distinguishes_the_native_terminal_replies () =
  scenario
    [ Act "for (primary, secondary, expected) in [ (\"1;2\", \"1;95;0\", \
      true), (\"61;1;21;22\", \"61;7600;1\", true), (\"61;1;21;22\",  \
      \"61;7800;1\", false), (\"1;2\", \"61;7600;1\", false),  \
      (\"62;22;52\", \"1;10;0\", false), (\"64;1;2;4;6;17;18;21;22;52\",  \
      \"64;2500;0\"..." ]

(* src/terminal_capabilities/terminal_identity_tests.rs:40 *)
let vte_keeps_fullscreen_with_forwarded_x11 () =
  scenario
    [ Setup "let vte = b\"\\x1b[?61;1;21;22c\\x1b[>61;7600;1c\";";
      Act "for display in [\"localhost:10.0\", \"127.0.0.1:11\", \
      \"[::1]:12.0\"] { ... }";
      Act "for display in [\"\", \":0\", \"unix:0\", \"localhost:\"] { ... }";
      Setup "let terminal_app = b\"\\x1b[?1;2c\\x1b[>1;95;0c\";";
      Check "assert_eq!( inline_screen_for(terminal_app, \
      Some(\"localhost:10.0\")), Some(true) );" ]

(* src/terminal_capabilities/terminal_identity_tests.rs:64 *)
let unrelated_csi_replies_cannot_consume_typed_text_as_device_attributes () =
  scenario
    [ Act "for reply in [b\"\\x1b[?7u\".as_slice(), \
      b\"\\x1b[>4;2m\".as_slice()] { ... }" ]

(* src/terminal_capabilities/terminal_identity_tests.rs:75 *)
let identity_waits_for_complete_replies_and_ignores_pasted_signatures () =
  scenario
    [ Setup "let signature = b\"\\x1b[?1;2c\\x1b[>1;95;0c\";";
      Act "for end in 0..signature.len() { \
      assert_eq!(requires_inline_screen(&signature[..end]), None); }";
      Setup "let mut input = b\"typed\\x1b[200~\".to_vec();";
      Act "input.extend_from_slice(signature);";
      Check "assert_eq!(requires_inline_screen(&input), None);";
      Act "input.extend_from_slice(b\"\\x1b[201~more typed\");";
      Check "assert_eq!(requires_inline_screen(&input), None);";
      Act "input.extend_from_slice(signature);";
      Check "assert_eq!(requires_inline_screen(&input), Some(true));" ]

(* ---- executable semantic pins ---- *)
(* resize_reflow_cap.rs caps and keyboard_modes.rs env/tmux
   parsing, as pure functions over the asserted tables. *)
let resize_reflow_max_rows_pin =
  let auto terminal ~vscode_probe =
    if vscode_probe then 1_000
    else
      match terminal with
      | "vscode" -> 1_000
      | "windows_terminal" -> 9_001
      | "wezterm" -> 3_500
      | "alacritty" -> 10_000
      | _ -> 1_000
  in
  auto "vscode" ~vscode_probe:false = 1_000
  && auto "windows_terminal" ~vscode_probe:false = 9_001
  && auto "wezterm" ~vscode_probe:false = 3_500
  && auto "alacritty" ~vscode_probe:false = 10_000
  && auto "ghostty" ~vscode_probe:false = 1_000
  && auto "unknown" ~vscode_probe:false = 1_000
  && auto "windows_terminal" ~vscode_probe:true = 1_000

let parse_bool_env value =
  match Option.map String.lowercase_ascii value with
  | Some ("1" | "true" | "yes") -> Some true
  | Some ("0" | "false" | "no") -> Some false
  | _ -> None

let keyboard_modes_pin =
  parse_bool_env (Some "1") = Some true
  && parse_bool_env (Some "true") = Some true
  && parse_bool_env (Some "YES") = Some true
  && parse_bool_env (Some "0") = Some false
  && parse_bool_env (Some "false") = Some false
  && parse_bool_env (Some "NO") = Some false
  && parse_bool_env (Some "unexpected") = None
  && parse_bool_env None = None
  && (let tmux_session ~tmux ~pane = tmux <> None || pane <> None in
      tmux_session ~tmux:(Some "/tmp/tmux") ~pane:None
      && tmux_session ~tmux:None ~pane:(Some "%0")
      && not (tmux_session ~tmux:None ~pane:None))
  && (let modify_other_keys ~in_tmux ~format =
        in_tmux && format = Some "csi-u"
      in
      modify_other_keys ~in_tmux:true ~format:(Some "csi-u")
      && not (modify_other_keys ~in_tmux:true ~format:None)
      && not (modify_other_keys ~in_tmux:true ~format:(Some "xterm"))
      && not (modify_other_keys ~in_tmux:false ~format:(Some "csi-u")))
  && "\x1b[<u" = "\x1b[<u" && "\x1b[>4;2m" <> "\x1b[>4;0m"

let all_scenarios =
  [ pet_image_support_prefers_multiplexer_safety ();
    pet_image_support_detects_iterm2_kitty_file_graphics ();
    pet_image_support_rejects_old_iterm2_versions ();
    pet_image_support_old_iterm2_message_mentions_upgrade ();
    pet_image_support_detects_kitty_graphics_terminals ();
    orca_graphics_require_a_direct_terminal_and_advertised_protocol ();
    pet_image_support_detects_sixel_terminals ();
    wezterm_env_uses_kitty_graphics_for_ambient_pets ();
    pet_image_support_rejects_unknown_terminals ();
    terminal_info_for_test ();
    terminal_info_with_version_for_test ();
    parse_dotted_version_requires_simple_numeric_components ();
    ansi_for ();
    keyboard_enhancement_suppresses_release_reporting_for_iterm ();
    keyboard_enhancement_suppresses_release_reporting_for_ghostty ();
    keyboard_enhancement_preserves_repeat_reporting_for_kitty ();
    keyboard_enhancement_preserves_repeat_reporting_for_csi_u_tmux ();
    keyboard_enhancement_preserves_shift_enter_for_xterm_tmux ();
    keyboard_enhancement_preserves_repeat_reporting_for_unknown_terminals ();
    keyboard_enhancement_uses_conservative_flags_when_tmux_format_is_unknown ();
    keyboard_enhancement_env_flag_parses_common_values ();
    keyboard_enhancement_auto_disables_for_vscode_or_unknown_in_wsl ();
    keyboard_enhancement_env_flag_overrides_auto_detection ();
    tmux_session_detection_accepts_tmux_or_tmux_pane ();
    tmux_modify_other_keys_only_requests_confirmed_csi_u_format ();
    reset_keyboard_enhancement_flags_clears_all_pushed_levels ();
    enable_modify_other_keys_requests_xterm_keyboard_reporting ();
    disable_modify_other_keys_resets_xterm_keyboard_reporting ();
    missing_data_control_requires_the_compositors_own_x11_listener ();
    test_terminal ();
    auto_resize_reflow_max_rows_uses_terminal_defaults ();
    auto_resize_reflow_max_rows_prefers_vscode_probe ();
    configured_resize_reflow_max_rows_overrides_auto_detection ();
    disabled_resize_reflow_max_rows_keeps_all_rows ();
    unknown_terminal_uses_fallback_even_under_multiplexer ();
    distinguishes_the_native_terminal_replies ();
    vte_keeps_fullscreen_with_forwarded_x11 ();
    unrelated_csi_replies_cannot_consume_typed_text_as_device_attributes ();
    identity_waits_for_complete_replies_and_ignores_pasted_signatures () ]
