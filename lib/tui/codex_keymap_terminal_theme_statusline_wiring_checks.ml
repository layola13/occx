(* Representative-transition checks for the closing
   round F live wiring: each pin drives the same wiring
   entry the live TUI loop calls (leader chord dispatch,
   keymap capture gate, terminal enter enhancement
   decision, theme picker subtitle/preview, statusline
   default items), not the pinned state module alone.
   Pin/live double count for this line: these pins are
   the live-wired transitions; the remaining registered
   debt is listed in the wiring module header. *)

module W = Codex_keymap_terminal_theme_statusline_wiring

let key code modifiers : Codex_key.event =
  { Codex_key.code; modifiers }

let plain code = key code Codex_key.no_mods
let ctrl code = key code Codex_key.ctrl

let all_pins =
  [ ( "leader ctrl-x enters pending via chord decision",
      W.leader_decision ~pending:false
        (ctrl (Codex_key.Char 'x'))
      = W.Leader_pending );
    ( "leader p completes the presets chord",
      W.leader_decision ~pending:true
        (plain (Codex_key.Char 'p'))
      = W.Leader_completed );
    ( "leader unknown completion passes through",
      W.leader_decision ~pending:true
        (plain (Codex_key.Char 'x'))
      = W.Leader_pass_through );
    ( "plain p without leader passes through",
      W.leader_decision ~pending:false
        (plain (Codex_key.Char 'p'))
      = W.Leader_pass_through );
    ( "capture plain esc cancels without emitting",
      W.capture_decision ~context:"chat" ~action:"submit"
        ~label:"Submit" ~current:"enter"
        (plain Codex_key.Esc)
      = W.Capture_cancelled );
    ( "capture ordinary key accepted",
      W.capture_decision ~context:"chat" ~action:"submit"
        ~label:"Submit" ~current:"enter"
        (ctrl (Codex_key.Char 'j'))
      = W.Capture_accepted );
    ( "capture formatting character rejected fail-closed",
      match
        W.capture_decision ~context:"chat" ~action:"submit"
          ~label:"Submit" ~current:"enter"
          (plain (Codex_key.Text "\xe2\x80\x8b"))
      with
      | W.Capture_rejected _ -> true
      | _ -> false );
    ( "capture unsupported f25 rejected fail-closed",
      match
        W.capture_decision ~context:"chat" ~action:"submit"
          ~label:"Submit" ~current:"enter"
          (plain (Codex_key.F 25))
      with
      | W.Capture_rejected _ -> true
      | _ -> false );
    ( "capture unmappable key rejected fail-closed",
      match
        W.capture_decision ~context:"chat" ~action:"submit"
          ~label:"Submit" ~current:"enter"
          (plain Codex_key.Caps_lock)
      with
      | W.Capture_rejected _ -> true
      | _ -> false );
    ( "terminal plain env keeps flags 7 push",
      W.keyboard_enhancement_push
        [ ("TERM", "xterm-256color") ]
      = Some "\x1b[>7u" );
    ( "terminal iterm suppresses event types flags 5",
      W.keyboard_enhancement_push
        [ ("TERM_PROGRAM", "iTerm.app") ]
      = Some "\x1b[>5u" );
    ( "terminal ghostty suppresses event types flags 5",
      W.keyboard_enhancement_push
        [ ("TERM", "xterm-ghostty") ]
      = Some "\x1b[>5u" );
    ( "terminal tmux unknown format suppresses flags 5",
      W.keyboard_enhancement_push
        [ ("TERM", "xterm-256color"); ("TMUX", "/tmp/t,1,0") ]
      = Some "\x1b[>5u" );
    ( "terminal disable env var suppresses push",
      W.keyboard_enhancement_push
        [ ("CODEX_TUI_DISABLE_KEYBOARD_ENHANCEMENT", "1") ]
      = None );
    ( "terminal disable env var zero keeps push",
      W.keyboard_enhancement_push
        [ ("CODEX_TUI_DISABLE_KEYBOARD_ENHANCEMENT", "0") ]
      = Some "\x1b[>7u" );
    ( "terminal reset is pinned pop sequence",
      W.keyboard_enhancement_reset = "\x1b[<u" );
    ( "theme subtitle tilde path at wide width",
      W.theme_picker_subtitle ~home:(Some "/home/user")
        ~codex_home:(Some "/home/user/.codex") ~width:200
      = "Custom .tmTheme files can be added to the \
         ~/.codex/themes directory." );
    ( "theme subtitle falls back without tilde path",
      W.theme_picker_subtitle ~home:None ~codex_home:None
        ~width:80
      = "Move up/down to live preview themes" );
    ( "theme preview lines preserve oracle bytes",
      W.theme_preview_lines ()
      = [ "  12  fn greet(name: &str) -> String {";
          "  13 -    format!(\"Hello, {}!\", name)";
          "  13 +    format!(\"Hello, {name}!\")";
          "  14  }" ] );
    ( "theme picker lines carry wired subtitle preview",
      let lines =
        Codex_picker_surfaces.theme_lines ~width:200
          ~home:"/home/user"
          ~codex_home:"/home/user/.codex"
          ~filter:"" ~selected:0 ~current:"nord" ()
      in
      List.mem
        "  Custom .tmTheme files can be added to the \
         ~/.codex/themes directory."
        lines
      && List.mem "  12  fn greet(name: &str) -> String {"
           lines );
    ( "statusline default items render live line",
      W.statusline_line ~model_label:"gpt default"
        ~cwd_display:"~/proj" ~thread_name:(Some "fix bug")
      = "gpt default \xc2\xb7 ~/proj \xc2\xb7 fix bug" );
    ( "statusline empty segments omitted",
      W.statusline_line ~model_label:"" ~cwd_display:"~/proj"
        ~thread_name:None
      = "~/proj"
      && W.statusline_segments ~model_label:""
           ~cwd_display:"~/proj" ~thread_name:None
         = [ ("current-dir", "~/proj") ] );
    ( "statusline render screen line wired",
      let app = Codex_app.create ~width:80 ~height:24 in
      Codex_render.status_screen_line
        ~model_label:"gpt default" ~cwd_display:"~/proj" app
      = "  gpt default \xc2\xb7 ~/proj" ) ]
