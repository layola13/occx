(* par242: terminal panel / PTY / shell pane TUI parity vs
   opencode v2.6.6 (cli-rs terminal/mod.rs + pane.rs +
   tests/all/terminal.rs, api pty.rs). *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("par242: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let make_state ?(width = 100) ?(height = 30) () =
  let session = Session.create_new ~title:"Fix the parser" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height tui

let lines_text state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state
  |> String.concat "\n"

let () =
  (* --- command semantics (terminal/mod.rs) --- *)
  let state = make_state () in
  let _, action = Tui_app.dispatch_command state "session.terminal" in
  check "session.terminal creates directly"
    (action = Tui_app.Command "session.terminal");
  let _, action = Tui_app.dispatch_command state "terminal.toggle" in
  check "toggle shows last-or-creates via wiring"
    (action = Tui_app.Command "terminal.toggle");
  let state, _ = Tui_app.dispatch_command state "terminal.select" in
  check "select opens the picker panel"
    (Option.map fst state.Tui_app.panel = Some Tui_app.Terminal);
  let state =
    Tui_app.open_terminal_pane (make_state ()) ~title:"Terminal"
      ~cols:100 ~rows:29
  in
  let state, _ = Tui_app.dispatch_command state "terminal.toggle" in
  check "toggle hides shown pane" (not state.Tui_app.terminal_active);
  let state =
    Tui_app.open_terminal_pane (make_state ()) ~title:"Terminal"
      ~cols:100 ~rows:29
  in
  let state, _ = Tui_app.dispatch_command state "terminal.close" in
  check "close hides pane" (not state.Tui_app.terminal_active);

  (* --- VT: wrap pending (full-width line + CRLF, no blank) --- *)
  let vt = Tui_feature.vt_create ~cols:5 ~rows:3 in
  Tui_feature.vt_feed vt "abcde\r\nfg";
  check "wrap pending no blank line"
    (Tui_feature.vt_lines vt = [ "abcde"; "fg"; "" ]);
  let vt = Tui_feature.vt_create ~cols:5 ~rows:3 in
  Tui_feature.vt_feed vt "abcdefghij";
  check "wrap pending still wraps next printable"
    (Tui_feature.vt_lines vt = [ "abcde"; "fghij"; "" ]);
  (* autowrap off overwrites the last cell *)
  let vt = Tui_feature.vt_create ~cols:3 ~rows:2 in
  Tui_feature.vt_feed vt "\027[?7labcd";
  check "autowrap off" (List.hd (Tui_feature.vt_lines vt) = "abd");

  (* --- VT: alternate screen restores main + cursor --- *)
  let vt = Tui_feature.vt_create ~cols:10 ~rows:3 in
  Tui_feature.vt_feed vt "main\r\nline2";
  Tui_feature.vt_feed vt "\027[?1049h\027[HALT";
  check "alt screen shown" (List.hd (Tui_feature.vt_lines vt) = "ALT");
  Tui_feature.vt_feed vt "\027[?1049l";
  check "alt exit restores main"
    (Tui_feature.vt_lines vt = [ "main"; "line2"; "" ]);
  check "alt exit restores cursor"
    (Tui_feature.vt_cursor vt = (5, 1));

  (* --- VT: scroll region + reverse index + insert mode --- *)
  let vt = Tui_feature.vt_create ~cols:10 ~rows:4 in
  Tui_feature.vt_feed vt "a\r\nb\r\nc\r\nd";
  Tui_feature.vt_feed vt "\027[2;3r\027[3;1H\r\nX";
  check "region scroll keeps outside rows"
    (Tui_feature.vt_lines vt = [ "a"; "c"; "X"; "d" ]);
  Tui_feature.vt_feed vt "\027[2;1H\027MY";
  check "reverse index scrolls region down"
    (Tui_feature.vt_lines vt = [ "a"; "Y"; "c"; "d" ]);
  let vt = Tui_feature.vt_create ~cols:10 ~rows:2 in
  Tui_feature.vt_feed vt "abcd\027[1;2H\027[4hX\027[4l";
  check "insert mode shifts" (List.hd (Tui_feature.vt_lines vt) = "aXbcd");

  (* --- VT: ED2 keeps scrollback, ED3 drops it --- *)
  let vt = Tui_feature.vt_create ~cols:10 ~rows:2 in
  Tui_feature.vt_feed vt "one\r\ntwo\r\nthree";
  Tui_feature.vt_feed vt "\027[2J\027[H";
  Tui_feature.vt_scroll_view vt 10;
  check "ED2 keeps scrollback"
    (contains (String.concat "\n" (Tui_feature.vt_lines vt)) "one");
  Tui_feature.vt_feed vt "\027[3J";
  Tui_feature.vt_scroll_view vt 10;
  check "ED3 drops scrollback"
    (not (contains (String.concat "\n" (Tui_feature.vt_lines vt)) "one"));

  (* --- VT: wheel scrollback view, output anchors, key bottoms --- *)
  let state =
    Tui_app.open_terminal_pane (make_state ~height:10 ()) ~title:"Terminal"
      ~cols:100 ~rows:9
  in
  let output =
    List.init 20 (fun i -> Printf.sprintf "line %d" i)
    |> String.concat "\r\n"
  in
  let state = Tui_app.feed_terminal state output in
  check "live bottom shows last" (contains (lines_text state) "line 19");
  let state, action =
    Tui_app.step_term_event state
      (`Mouse (`Press (`Scroll `Up), (50, 5), []))
  in
  check "wheel up is not terminal input" (action = Tui_app.Continue);
  let text = lines_text state in
  check "wheel scrolls history by 3"
    (contains text "line 16" && not (contains text "line 19"));
  let state = Tui_app.feed_terminal state "\r\nline 20\r\nline 21" in
  let text = lines_text state in
  check "output keeps scrolled view anchored"
    (contains text "line 16" && not (contains text "line 21"));
  let state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'x', []))
  in
  check "key goes to pty" (action = Tui_app.Terminal_input "x");
  check "key returns to live bottom"
    (contains (lines_text state) "line 21");

  (* --- VT: queries answered, private modes not SGR --- *)
  let vt = Tui_feature.vt_create ~cols:20 ~rows:4 in
  Tui_feature.vt_feed vt "\027[31mred\027[?25l\027[>4;2mX";
  check "private/intermediate CSI does not corrupt SGR"
    (contains
       (String.concat "\n" (Tui_feature.vt_styled_lines vt))
       "\027[0;31m");
  check "cursor hidden by ?25l" (not (Tui_feature.vt_cursor_visible vt));
  Tui_feature.vt_feed vt "\027[6n\027[c\027[18t";
  let replies = Tui_feature.vt_drain_responses vt in
  check "DSR reply" (contains replies "\027[1;5R");
  check "DA reply" (contains replies "\027[?62;22c");
  check "XTWINOPS reply" (contains replies "\027[8;4;20t");

  (* --- VT: title set and clear --- *)
  let vt = Tui_feature.vt_create ~cols:20 ~rows:2 in
  Tui_feature.vt_feed vt "\027]0;vim\007";
  check "OSC title" (Tui_feature.vt_title vt = Some "vim");
  Tui_feature.vt_feed vt "\027]0;\007";
  check "OSC title clear" (Tui_feature.vt_title vt = None);

  (* --- keys: application cursor + modifiers --- *)
  let vt = Tui_feature.vt_create ~cols:20 ~rows:2 in
  Tui_feature.vt_feed vt "\027[?1h";
  check "app cursor arrows SS3"
    (Tui_feature.vt_key_to_bytes vt (`Key (`Arrow `Up, [])) = "\027OA");
  check "ctrl arrow modifier"
    (Tui_feature.key_to_bytes (`Key (`Arrow `Up, [ `Ctrl ]))
     = "\027[1;5A");
  check "shift delete modifier"
    (Tui_feature.key_to_bytes (`Key (`Delete, [ `Shift ]))
     = "\027[3;2~");
  check "meta backspace"
    (Tui_feature.key_to_bytes (`Key (`Backspace, [ `Meta ]))
     = "\027\127");

  (* --- paste lands in the pane, bracketed when enabled --- *)
  let state =
    Tui_app.open_terminal_pane (make_state ()) ~title:"Terminal"
      ~cols:100 ~rows:29
  in
  let state = Tui_app.feed_terminal state "\027[?2004h" in
  let state, _ = Tui_app.step_term_event state (`Paste `Start) in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'l', []))
  in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 's', []))
  in
  let _, action = Tui_app.step_term_event state (`Paste `End) in
  check "bracketed paste to pty"
    (action = Tui_app.Terminal_input "\027[200~ls\027[201~");

  (* --- mouse reporting to a child that enabled it --- *)
  let state =
    Tui_app.open_terminal_pane (make_state ()) ~title:"Terminal"
      ~cols:100 ~rows:29
  in
  let state = Tui_app.feed_terminal state "\027[?1000h\027[?1006h" in
  let _, action =
    Tui_app.step_term_event state (`Mouse (`Press `Left, (60, 5), []))
  in
  check "SGR mouse press"
    (action = Tui_app.Terminal_input "\027[<0;10;5M");
  let _, action =
    Tui_app.step_term_event state
      (`Mouse (`Press (`Scroll `Down), (60, 5), []))
  in
  check "SGR mouse wheel"
    (action = Tui_app.Terminal_input "\027[<65;10;5M");

  (* --- cursor parks in the pane, hidden when child hides it --- *)
  let state =
    Tui_app.open_terminal_pane (make_state ()) ~title:"Terminal"
      ~cols:100 ~rows:29
  in
  let state = Tui_app.feed_terminal state "ab\r\ncd" in
  check "pane cursor cell" (Tui_app.cursor_of_state state = Some (53, 2));
  let state = Tui_app.feed_terminal state "\027[?25l" in
  check "pane cursor hidden" (Tui_app.cursor_of_state state = None);

  (* --- SGR colon colours survive palette recolor --- *)
  let vt = Tui_feature.vt_create ~cols:20 ~rows:2 in
  Tui_feature.vt_apply_theme_palette vt Tui_theme.default;
  Tui_feature.vt_feed vt "\027[38:2::10:20:30mX\027[38;5;1mY";
  let palette, fg, bg =
    match Tui_feature.vt_palette vt with
    | Some palette -> palette
    | None -> failwith "palette"
  in
  let styled =
    String.concat "\n"
      (Tui_feature.vt_styled_lines_palette palette fg bg vt)
  in
  check "colon truecolor" (contains styled "38;2;10;20;30");
  check "semicolon palette colour recolored"
    (not (contains styled "38;5;1"));

  print_endline "test_par242 ok"
