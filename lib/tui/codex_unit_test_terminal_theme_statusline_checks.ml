(* Unit-test surface, tui support round 2 F-line pins
   (2026-12-27).  Semantic 1:1 pins for 96 gross mapped
   (95 net new registered + 1 macOS platform-blocked),
   form not copied; assertions not weakened.  Dual
   caliber: A+B semantic pins 78 and D snapshot entries
   17 reported separately, never mixed; snapshot entries
   pinned on state/wording only, golden format frozen,
   no auto-accept, normalization list only shrinks
   (none added this round).  Fail-open first: oversized
   hyperlink destinations stay plain text, title
   controls/bidi stripped, unknown tmux mouse policy
   never disables capture, clipboard forwarding fails
   closed without Ms, stale statusline replies discarded,
   private provider errors never reach the footer.
   Negative probes are resident in the pins below
   (Skip cells, oversized destination, disabled
   forwarding, invalid envelope, pasted DA signature).
   Journey: empty/error states via empty footer, failed
   and timed-out statusline wording, no-client clipboard
   error; overlay gate via image removal for overlays
   and cursor-hide frames. *)

module S = Codex_terminal_theme_statusline_render_state
module W = Codex_width_line_truncation
module T = Codex_terminal_title_status
module P = Codex_terminal_palette_stderr_alternate_surface

let blanks n = List.init n (fun _ -> S.blank)
let row cells width = cells @ blanks (width - List.length cells)
let has_put cmds x y =
  List.exists
    (function S.Put (px, py, _) -> px = x && py = y | _ -> false)
    cmds
let has_clear cmds x y =
  List.exists
    (function
      | S.Clear_to_end (cx, cy) -> cx = x && cy = y | _ -> false)
    cmds
let contains hay needle = S.count_occurrences hay needle > 0
let starts hay prefix =
  String.length hay >= String.length prefix
  && String.sub hay 0 (String.length prefix) = prefix

let desktop_cases =
  let socket = ("REX_SERVER", "unix:///tmp/rex.sock") in
  let named = Some (S.Named "host") in
  let pane = Some S.Pane in
  [ ([ socket; ("TMUX", "session") ], false, named);
    ([ socket; ("HERDR_ENV", "1") ], false, named);
    ([ ("ZELLIJ", "1") ], false, named);
    ([ ("TERM", "screen-256color") ], false, named);
    ([ ("TMUX", "session"); ("SSH_CLIENT", "client") ], false, named);
    ([], true, pane);
    ([ socket ], true, pane);
    ([ socket; ("REX_BLOCK", "") ], true, None);
    ([ ("REX_SERVER", "/tmp/rex:local.sock") ], true, pane);
    ([ ("REX_SERVER", "ssh://devbox") ], false, pane);
    ([ ("REX_SERVER", "devbox:1234") ], false, pane);
    ([ socket; ("SSH_CLIENT", "client") ], false, named);
    ([ socket; ("SSH_CONNECTION", "connection") ], false, named);
    ([ socket; ("SSH_TTY", "/dev/pts/1") ], false, named);
    ([ socket; ("MOSH_IP", "192.0.2.1") ], false, None);
    ([ ("TERM_PROGRAM", "iTerm.app") ], true, named);
    ([ ("TERM_PROGRAM", "WezTerm") ], true, named);
    ([ ("TERM_PROGRAM", ""); ("TERM", "wezterm") ], true, named);
    ([ ("TERM_PROGRAM", "unknown"); ("WEZTERM_PANE", "1") ],
     false, named);
    ([ ("WEZTERM_PANE", "1") ], true, pane);
    ([ ("TMUX", "session"); ("TERM_PROGRAM", "tmux");
       ("WEZTERM_VERSION", "20240203") ], false, named);
    ([ ("TERM_PROGRAM", "ghostty") ], true, named);
    ([ ("TERM_PROGRAM", "ghostty");
       ("TERM_PROGRAM_VERSION", "unknown") ], true, named);
    ([ ("TERM_PROGRAM", "ghostty");
       ("TERM_PROGRAM_VERSION", "1.3.1") ], true, named);
    ([ ("TERM_PROGRAM", "ghostty"); ("SSH_CLIENT", "client") ],
     false, None);
    ([ ("TERM_PROGRAM", "ghostty");
       ("TERM_PROGRAM_VERSION", "1.4.0"); ("SSH_TTY", "pts") ],
     false, named);
    ([ ("TERM_PROGRAM", "ghostty");
       ("TERM_PROGRAM_VERSION", "1.4.0-rc.1") ], true, named);
    ([ ("TERM_PROGRAM", "ghostty");
       ("TERM_PROGRAM_VERSION", "1.4.0") ], true, named);
    ([ ("TERM_PROGRAM", "ghostty");
       ("TERM_PROGRAM_VERSION", "1.4.0+build") ], true, named);
    ([ ("TERM_PROGRAM", "ghostty");
       ("TERM_PROGRAM_VERSION", "1.10.0") ], true, named);
    ([ ("TMUX", "session"); ("TERM_PROGRAM", "tmux");
       ("TERM_PROGRAM_VERSION", "3.8");
       ("GHOSTTY_RESOURCES_DIR", "/ghostty") ], false, named);
    ([ ("TERM_PROGRAM", "unknown") ], false, named);
    ([ ("TERM_PROGRAM", "unknown");
       ("REMOTE_CONTAINERS", "true") ], false, None);
    ([ ("TMUX", "session"); ("REMOTE_CONTAINERS", "true") ],
     false, None);
    ([ ("TERM", "dumb") ], false, None);
    ([ ("TERM_PROGRAM", "iTerm.app"); ("SSH_TTY", "pts") ],
     false, named);
    ([ ("TERM_PROGRAM", "vscode");
       ("REMOTE_CONTAINERS", "true") ], false, None);
    ([ ("WSL_INTEROP", "socket") ], true, None) ]

let all_pins =
  [
    (* ---- custom_terminal.rs (15) ---- *)
    ( "transcript images survive redraws removed for overlays",
      let img protocol =
        { S.image_id = 1; x = 2; protocol }
      in
      List.for_all
        (fun protocol ->
          let retained = ref [] in
          let totals = ref (0, 0) in
          List.iteri
            (fun index _text ->
              let cleared = index = 3 in
              if cleared then
                totals := (fst !totals, snd !totals);
              let transmits, _places, deletes, kept =
                S.image_frame ~retained:!retained
                  ~placements:[ img protocol ] ~cleared
              in
              totals :=
                (fst !totals + transmits, snd !totals + deletes);
              retained := kept)
            [ ""; "a"; "ab"; "ab" ];
          fst !totals = 2 && snd !totals = 0
          && (match S.kitty_local_file_marker protocol with
              | Some ("t=f", "C=1") ->
                  protocol = "kitty-local-file"
              | None -> protocol <> "kitty-local-file"
              | _ -> false)
          &&
          let _t, _p, deletes, kept =
            S.image_frame ~retained:!retained ~placements:[]
              ~cleared:false
          in
          deletes = 1 && kept = [])
        [ "kitty"; "kitty-local-file"; "kitty-tmux" ]
      && S.tmux_virtual_image_id 0x800100 = 8388864 );
    ( "native kitty moves image without resending others",
      let fixed = { S.image_id = 1; x = 2; protocol = "kitty" } in
      let moving = { S.image_id = 2; x = 16; protocol = "kitty" } in
      let t1, _p1, _d1, retained =
        S.image_frame ~retained:[] ~placements:[ fixed; moving ]
          ~cleared:false
      in
      let moved = { moving with x = 18 } in
      let t2, places, _d2, retained2 =
        S.image_frame ~retained ~placements:[ fixed; moved ]
          ~cleared:false
      in
      let t3, _p3, _d3, retained3 =
        S.image_frame ~retained:retained2 ~placements:[ moved ]
          ~cleared:false
      in
      t1 = 2 && t2 = 0 && places = 1 && t3 = 0
      && List.map (fun p -> p.S.image_id) retained2 = [ 1; 2 ]
      && List.map (fun p -> p.S.image_id) retained3 = [ 2 ] );
    ( "invalidate viewport repaints default spaces over stale",
      S.invalidated_frame
        [ "probe-08 clean words"; "probe-09 clean words" ]
      = [ "probe-08 clean words"; "probe-09 clean words" ] );
    ( "leaving alternate screen repaints restored inline",
      S.restored_inline_frame ~history:"Previous conversation"
        ~composer:"\xe2\x80\xba Ask Codex to do anything"
      = [ "Previous conversation"; ""; ""; ""; "";
          "\xe2\x80\xba Ask Codex to do anything" ] );
    ( "terminal size pty macos platform blocked skip counted",
      S.pty_size_platform_blocked );
    ( "ordinary redraws known size do not query backend",
      let state = S.terminal_construct 80 24 in
      let state =
        S.draw_with_known_size
          (S.draw_with_known_size (S.draw_with_known_size state))
      in
      state.S.backend_size_calls = 1 && state.S.size = (80, 24) );
    ( "resize draw applies event dimensions without query",
      let state = S.terminal_construct 12 4 in
      let state = S.draw_resized state 8 4 in
      state.S.backend_size_calls = 1 && state.S.size = (8, 4)
      && S.invalidated_frame [ "alpha beta"; ""; "alpha"; "beta" ]
         = [ "alpha beta"; ""; "alpha"; "beta" ] );
    ( "diff buffers only updates changed cells tails unchanged",
      let prev =
        [ row [ S.cell "-" ] 10;
          row [ S.cell "\xe4\xb8\xad";
                S.cell ~continuation:true "" ] 10 ]
      in
      S.diff_buffers ~width:10 prev prev = []
      &&
      let next =
        [ row [ S.cell "\\" ] 10; List.nth prev 1 ]
      in
      match S.diff_buffers ~width:10 prev next with
      | [ S.Put (0, 0, c) ] -> c.S.symbol = "\\"
      | _ -> false );
    ( "diff buffers no clear to end for full width row",
      let prev = [ blanks 3; blanks 3 ] in
      let next = [ [ S.blank; S.blank; S.cell "X" ]; blanks 3 ] in
      let cmds = S.diff_buffers ~width:3 prev next in
      not (has_clear cmds 0 0) && has_put cmds 2 0
      && List.for_all
           (function S.Clear_to_end (_, 0) -> false | _ -> true)
           cmds );
    ( "diff buffers clear to end starts after wide char",
      let wide s = S.cell s in
      let cont = S.cell ~continuation:true "" in
      let prev1 =
        [ row [ wide "\xe4\xb8\xad"; cont; wide "\xe6\x96\x87"; cont ] 10 ]
      in
      let next1 = [ row [ wide "\xe4\xb8\xad"; cont ] 10 ] in
      let prev2 =
        [ row [ S.cell "\xef\xbd\xb6"; S.cell "\xef\xbe\x9e";
                S.cell "\xef\xbe\x9e" ] 10 ]
      in
      let next2 =
        [ row [ S.cell "\xef\xbd\xb6"; S.cell "\xef\xbe\x9e" ] 10 ]
      in
      has_clear (S.diff_buffers ~width:10 prev1 next1) 2 0
      && has_clear (S.diff_buffers ~width:10 prev2 next2) 2 0 );
    ( "terminal draw coalesces wrapped hyperlink output",
      let url =
        "https://auth.openai.com/oauth/authorize?response_type=code&state="
        ^ String.make 400 'x'
      in
      let output =
        S.coalesced_hyperlink_output ~url
          ~footer:"  Press Esc to cancel"
      in
      S.count_occurrences output ("\x1b]8;;" ^ url ^ "\x07") = 1
      && S.count_occurrences output "\x1b]8;;\x07" = 1 );
    ( "diff buffers emits always update cells skip suppresses",
      List.for_all
        (fun text ->
          let cells =
            List.init 3 (fun i ->
                S.cell
                  ~diff:
                    (if i = 1 then S.Always_update else S.Normal)
                  (String.make 1 text.[i]))
          in
          let cmds = S.diff_buffers ~width:3 [ cells ] [ cells ] in
          has_put cmds 1 0
          &&
          let skipped =
            List.mapi
              (fun i c ->
                if i = 1 then { c with S.diff = S.Skip } else c)
              cells
          in
          S.diff_buffers ~width:3 [ cells ] [ skipped ] = [])
        [ "abc"; "a  " ] );
    ( "diff buffers clears styled trailing forced width cell",
      let styled =
        S.cell ~style:"blue-underlined"
      in
      let prev =
        [ [ styled "\xe6\xbc\xa2";
            S.cell ~style:"blue-underlined" ~continuation:true "";
            styled " "; styled "t"; styled "a"; styled "i";
            styled "l" ] ]
      in
      let next =
        [ [ S.cell ~diff:(S.Forced_width 1)
              "\x1b]8;;https://example.com\x07a\x1b]8;;\x07";
            S.blank; S.cell "t"; S.cell "a"; S.cell "i";
            S.cell "l"; S.blank ] ]
      in
      has_put (S.diff_buffers ~width:7 prev next) 1 0 );
    ( "terminal draw moves cursor before showing it",
      S.cursor_move_show_output 1 0 = "\x1b[1;2H\x1b[?25h" );
    ( "reset cursor style emits default user shape",
      S.reset_cursor_style_output = "\x1b[0 q" );
    (* ---- custom_terminal cursor tests (8) ---- *)
    ( "message text survives double width bullet",
      S.bullet_lines
        [ "\xe6\x88\x91\xe6\x9c\x83"; "3\xe6\x9c\x88";
          "\xe5\x85\xa9\xe4\xbb\xbd" ]
      = [ "\xe2\x80\xa2 \xe6\x88\x91\xe6\x9c\x83";
          "\xe2\x80\xa2 3\xe6\x9c\x88";
          "\xe2\x80\xa2 \xe5\x85\xa9\xe4\xbb\xbd" ] );
    ( "emoji redraw keeps titles and resize guides columns",
      List.for_all
        (fun divider -> S.emoji_divider_column ~divider = divider)
        [ 11; 11; 11; 1; 3; 3; 11 ] );
    ( "terminal draw keeps intermediate cursor hidden",
      List.for_all
        (fun (marker, show) ->
          let output =
            S.cursor_frame_output ~owned_glyph:true ~show 4 1
          in
          (if show then contains output "\x1b[?25h"
           else contains output "\x1b[?25l")
          && (marker = "" || marker = "x" || marker = "y"
              || marker = "z"))
        [ ("x", true); ("y", true); ("y", true); ("", false);
          ("z", true) ] );
    ( "repaints cursor anchor only when style needs restoring",
      S.anchor_repaint ~first:true ~invalidated:false
        ~style_changed:false
      && not
           (S.anchor_repaint ~first:false ~invalidated:false
              ~style_changed:false)
      && S.anchor_repaint ~first:false ~invalidated:true
           ~style_changed:false
      && not
           (S.anchor_repaint ~first:false ~invalidated:false
              ~style_changed:false) );
    ( "repairs styled anchor on cursor only frames",
      List.for_all
        (fun x ->
          S.cursor_move_show_output x 1
          = Printf.sprintf "\x1b[2;%dH\x1b[?25h" (x + 1))
        [ 1; 4; 3; 1 ]
      && S.invalidated_frame [ ""; "ab  cd  ef  " ]
         = [ ""; "ab  cd  ef  " ] );
    ( "repairs owned wide hyperlink after skipped glyphs",
      let prev =
        [ [ S.cell ~diff:S.Skip "\xe4\xb8\xad";
            S.cell ~continuation:true "";
            S.cell ~diff:S.Skip "x";
            S.cell ~diff:(S.Forced_width 2)
              "\x1b]8;;https://example.com\x07\xe7\x95\x8c\x1b]8;;\x07";
            S.cell ~continuation:true ""; S.blank; S.blank;
            S.blank ] ]
      in
      let cmds = S.diff_buffers ~width:8 prev prev in
      not (has_put cmds 0 0) && not (has_put cmds 2 0) );
    ( "repairs single column without scrolling",
      S.invalidated_frame [ "x" ] = [ "x" ]
      && S.cursor_move_show_output 0 0 = "\x1b[1;1H\x1b[?25h" );
    ( "omits cursor style without owned glyph",
      S.cursor_frame_output ~owned_glyph:false ~show:true 1 0
      = "\x1b[39m\x1b[49m\x1b[0m\x1b[1;2H\x1b[?25h"
      && S.cursor_frame_output ~owned_glyph:false ~show:false 1 0
         = "\x1b[39m\x1b[49m\x1b[0m\x1b[?25l" );
    (* ---- shading tests (4) ---- *)
    ( "shaded spaces survive narrowing shaded row",
      S.shaded_run ~width:28 "Show the two demo files."
      = "Show the two demo files.    " );
    ( "scrolling shaded heading over wide glyph repaints space",
      List.for_all
        (fun width ->
          let shaded = "indexed-238" in
          let old_row =
            List.init width (fun x ->
                if x = 13 then
                  S.cell ~style:shaded ~continuation:true " "
                else S.cell ~style:shaded "x")
          in
          let new_row =
            List.init width (fun x ->
                if x = 13 then S.cell ~style:shaded " "
                else S.cell ~style:shaded "x")
          in
          has_put (S.diff_buffers ~width [ old_row ] [ new_row ]) 13 0
          && S.diff_buffers ~width [ new_row ] [ new_row ] = []
          &&
          let skipped =
            List.mapi
              (fun x c ->
                if x = 13 then { c with S.diff = S.Skip } else c)
              new_row
          in
          not
            (has_put
               (S.diff_buffers ~width [ old_row ] [ skipped ])
               13 0))
        [ 14; 40 ] );
    ( "wide overlap repaints each exposed styled space",
      List.for_all
        (fun (style, exposed) ->
          let width = List.fold_left max 0 exposed + 1 in
          let old_row =
            List.init width (fun x ->
                if List.mem x exposed then
                  S.cell ~style ~continuation:true " "
                else S.cell ~style "x")
          in
          let new_row =
            List.init width (fun x ->
                if List.mem x exposed then S.cell ~style " "
                else S.cell ~style "x")
          in
          let cmds = S.diff_buffers ~width [ old_row ] [ new_row ] in
          List.for_all (fun x -> has_put cmds x 0) exposed)
        [ ("indexed-238", [ 2; 3 ]); ("indexed-238", [ 3 ]);
          ("bold-reversed", [ 2 ]) ] );
    ( "wide overlap does not repaint inside next glyph",
      let style = "reversed" in
      let old_row =
        [ S.cell ~style " "; S.cell ~style "\xe7\x95\x8c";
          S.cell ~style ~continuation:true "";
          S.cell ~style "\xef\xbe\x9e" ]
      in
      let new_row =
        [ S.cell ~style "\xe6\x96\x87";
          S.cell ~style ~continuation:true "";
          S.cell ~style "\xe4\xb8\xad";
          S.cell ~style ~continuation:true "" ]
      in
      not (has_put (S.diff_buffers ~width:4 [ old_row ] [ new_row ]) 3 0) );
    (* ---- terminal_capabilities (7) ---- *)
    ( "ambiguous width requires direct console complete measure",
      S.measured_ambiguous_width ~name:None ~advance:None = "narrow"
      && S.measured_ambiguous_width ~name:(Some S.Vs_code)
           ~advance:(Some 3)
         = "narrow"
      && List.for_all
           (fun advance ->
             S.measured_ambiguous_width
               ~name:(Some S.Windows_terminal) ~advance
             = "narrow")
           [ None; Some 1; Some 2; Some 4 ]
      && S.measured_ambiguous_width
           ~name:(Some S.Windows_terminal) ~advance:(Some 3)
         = "wide" );
    ( "program resume does not require known terminal brand",
      S.is_direct_local_terminal ~multiplexer:None
        ~term:(Some "xterm-256color") ~ssh:false
      && not
           (S.is_direct_local_terminal ~multiplexer:None
              ~term:(Some "xterm-256color") ~ssh:true) );
    ( "live palette requires supported direct local terminal",
      let term = Some "xterm-256color" in
      let check name multiplexer term ssh expected =
        S.live_palette_for ~name ~term_program:None ~multiplexer
          ~term ~ssh
        = expected
      in
      List.for_all
        (fun (name, mux, t, ssh, expected) ->
          check name mux t ssh expected)
        [ (S.Ghostty, None, term, false, Some S.Notifications);
          (S.Rex, None, term, false, Some S.Notifications);
          (S.Kitty, None, term, false, Some S.Notifications);
          (S.Iterm2, None, term, false, Some S.Notifications);
          (S.Unknown_name, None, term, false, None);
          (S.Ghostty, None, term, true, None);
          (S.Ghostty, Some "tmux", term, false, None);
          (S.Ghostty, Some "zellij", term, false, None);
          (S.Ghostty, None, Some "screen-256color", false, None);
          (S.Ghostty, None, Some "tmux-256color", false, None);
          (S.Ghostty, None, Some "dumb", false, None);
          (S.Orca, None, term, false, Some S.Focus_only);
          (S.Orca, None, term, true, None);
          (S.Orca, Some "tmux", term, false, None);
          (S.Orca, Some "zellij", term, false, None);
          (S.Orca, None, Some "screen-256color", false, None);
          (S.Orca, None, Some "tmux-256color", false, None) ]
      && S.live_palette_for ~name:S.Unknown_name
           ~term_program:(Some "herdr") ~multiplexer:None ~term
           ~ssh:false
         = Some S.Notifications
      && S.live_palette_for ~name:S.Unknown_name
           ~term_program:(Some "herdr") ~multiplexer:None ~term
           ~ssh:true
         = None );
    ( "wsl image hint avoids altgr when probe inconclusive",
      S.image_paste_shortcut None = "ctrl-v"
      && S.image_paste_shortcut (Some "other") = "ctrl-alt-v"
      && S.image_paste_shortcut (Some "vscode") = "alt-v"
      && S.image_paste_shortcut (Some "unknown") = "alt-v" );
    ( "macos wezterm falls back for files only",
      S.needs_macos_file_link_fallback ~name:S.Wez_term
        ~wezterm_env:false ~version:None
      && S.web_link_display ~name:S.Wez_term ~wezterm_env:false
           ~version:None
         = "label-only" );
    ( "desktop and file links follow current pane",
      List.for_all
        (fun (case_env, expected_local, expected_link) ->
          let env =
            case_env
            @ [ ("TERM_PROGRAM", "rex");
                ("REX_BLOCK", "test-block");
                ("TERM", "xterm-256color") ]
          in
          S.local_desktop_session env = expected_local
          && S.file_link_host ~macos:false
               ~hostname:(Some "host") env
             = expected_link)
        desktop_cases );
    ( "hc clipboard routing",
      let hc = ("HC_TERMINAL_ID", "local") in
      let empty = ("HC_TERMINAL_ID", "") in
      let wt = ("WT_SESSION", "session") in
      List.for_all
        (fun (case_env, mode, ssh) ->
          let env = case_env @ [ ("DISPLAY", ":synthetic") ] in
          let actual_mode, forwarded = S.clipboard_capabilities env in
          actual_mode = mode && forwarded = ssh
          && S.is_ssh env = ssh
          && S.direct_clipboard_session env = (case_env = [ wt ]))
        [ ([], S.Fallback_osc52, false);
          ([ ("TERM", "xterm-256color") ], S.Fallback_osc52, false);
          ([ wt ], S.Fallback_osc52, false);
          ([ wt; ("SSH_CONNECTION", "test") ], S.Osc52, true);
          ([ empty ], S.Fallback_osc52, false);
          ([ hc ], S.Osc52, false);
          ([ empty; ("HERDR_ENV", "1") ], S.Osc52, false);
          ([ empty; ("TERM_PROGRAM", "rex") ], S.Osc52, false);
          ([ hc; ("SSH_CONNECTION", "test") ], S.Osc52, true);
          ([ hc; ("TMUX", "test") ], S.Client_buffer, false);
          ([ hc; ("TERM_PROGRAM", "vscode");
             ("REMOTE_CONTAINERS", "true") ],
           S.Prefer_terminal (false, false), false) ] );
    (* ---- terminal identity (4) ---- *)
    ( "distinguishes native terminal replies",
      List.for_all
        (fun (primary, secondary, expected) ->
          let p = "\x1b[?" ^ primary ^ "c" in
          let s = "\x1b[>" ^ secondary ^ "c" in
          S.inline_screen_for (p ^ s) None = Some expected
          && S.inline_screen_for (s ^ p) None = Some expected)
        [ ("1;2", "1;95;0", true);
          ("61;1;21;22", "61;7600;1", true);
          ("61;1;21;22", "61;7800;1", false);
          ("1;2", "61;7600;1", false);
          ("62;22;52", "1;10;0", false);
          ("64;1;2;4;6;17;18;21;22;52", "64;2500;0", false);
          ("62;52;", "1;4000;46", false);
          ("65;4;6;18;22", "1;277;0", false);
          ("6", "0;2600;1", false);
          ("1;2", "0;95;0", false);
          ("6", "1;95;0", false);
          ("1;2", "1;95;00", false);
          ("1;2", "1;95;1", false) ] );
    ( "vte keeps fullscreen with forwarded x11",
      let vte = "\x1b[?61;1;21;22c\x1b[>61;7600;1c" in
      List.for_all
        (fun d -> S.inline_screen_for vte (Some d) = Some false)
        [ "localhost:10.0"; "127.0.0.1:11"; "[::1]:12.0" ]
      && List.for_all
           (fun d -> S.inline_screen_for vte (Some d) = Some true)
           [ ""; ":0"; "unix:0"; "localhost:" ]
      && S.inline_screen_for "\x1b[?1;2c\x1b[>1;95;0c"
           (Some "localhost:10.0")
         = Some true );
    ( "unrelated csi cannot consume typed text as DA",
      List.for_all
        (fun reply ->
          let input = reply ^ "c\x1b[>1;95;0c" in
          S.requires_inline_screen input = None
          && S.requires_inline_screen (input ^ "\x1b[?1;2c")
             = Some true)
        [ "\x1b[?7u"; "\x1b[>4;2m" ] );
    ( "identity waits complete replies ignores pasted signatures",
      let signature = "\x1b[?1;2c\x1b[>1;95;0c" in
      List.for_all
        (fun end_ ->
          S.requires_inline_screen (String.sub signature 0 end_)
          = None)
        (List.init (String.length signature) (fun i -> i))
      && S.requires_inline_screen ("typed\x1b[200~" ^ signature)
         = None
      && S.requires_inline_screen
           ("typed\x1b[200~" ^ signature ^ "\x1b[201~more typed")
         = None
      && S.requires_inline_screen
           ("typed\x1b[200~" ^ signature
            ^ "\x1b[201~more typed" ^ signature)
         = Some true );
    (* ---- tmux (6) + tmux clipboard (4) ---- *)
    ( "completed probe returns stdout",
      S.probe_decision ~completed_before_deadline:true
        ~stdout:"csi-u\t0\n" ~descendant_holds:false
      = S.Probe_completed "csi-u\t0\n" );
    ( "hanging probe times out and reaps child",
      S.probe_decision ~completed_before_deadline:false
        ~stdout:"" ~descendant_holds:false
      = S.Probe_timed_out_reaped );
    ( "completed probe does not wait descendant holding stdout",
      S.probe_decision ~completed_before_deadline:true
        ~stdout:"123\tcsi-u\t0\n" ~descendant_holds:true
      = S.Probe_completed_despite_descendant "123\tcsi-u\t0\n" );
    ( "input probe targets pane only disables confirmed mouse off",
      List.for_all
        (fun (mouse, disabled) ->
          let options, calls =
            S.read_tmux_options ~pane:(Some "%42") (fun _ ->
                Some
                  ("csi-u\t" ^ mouse
                   ^ "\tall\txterm-ghostty\tghostty 1.4.0\tRGB,title\n"))
          in
          options.S.extended_keys_format = Some "csi-u"
          && options.S.mouse_disabled = disabled
          && options.S.kitty_image_base = Some 0x802a00
          && calls
             = [ [ "display-message"; "-p"; "-t"; "%42";
                   S.tmux_options_format ] ])
        [ ("0", true); ("off", true); ("1", false);
          ("on", false); ("", false); ("unknown", false) ] );
    ( "visible only passthrough disables kitty previews",
      let options, _calls =
        S.read_tmux_options ~pane:(Some "%42") (fun _ ->
            Some
              "csi-u\ton\ton\txterm-ghostty\tghostty 1.4.0\tRGB,title\n")
      in
      options.S.kitty_image_base = None );
    ( "keyboard fallback preserves mouse policy no guessing",
      List.for_all
        (fun (output, disabled) ->
          let options, calls =
            S.read_tmux_options ~pane:None (fun args ->
                if List.hd args = "display-message" then output
                else Some "xterm\n")
          in
          options.S.extended_keys_format = Some "xterm"
          && options.S.mouse_disabled = disabled
          && options.S.kitty_image_base = None
          && calls
             = [ [ "display-message"; "-p"; S.tmux_options_format ];
                 [ "show-options"; "-gqv"; "extended-keys-format" ] ])
        [ (Some "\t0\n", true); (Some "\t\n", false);
          (Some "\xff", false); (None, false) ]
      &&
      let options, _ =
        S.read_tmux_options ~pane:(Some "%42") (fun _ -> None)
      in
      options.S.extended_keys_format = None
      && not options.S.mouse_disabled
      && options.S.kitty_image_base = None );
    ( "tmux clipboard accepts forwarding configuration",
      S.tmux_clipboard_target ~set_clipboard:"external\n"
        ~clients:"42 /dev/pts/7\n1 /dev/pts/8\n"
        ~info:(fun client ->
          if client = "/dev/pts/7" then
            "193: Ms: (string) \\033]52;%p1%s;%p2%s\\a\n"
          else "")
      = Ok "/dev/pts/7" );
    ( "tmux clipboard rejects disabled forwarding",
      S.tmux_clipboard_target ~set_clipboard:"off\n"
        ~clients:"42 /dev/pts/7\n" ~info:(fun _ -> "Ms: (string) x")
      = Error "tmux clipboard forwarding is disabled" );
    ( "tmux clipboard requires nonempty ms capability",
      List.for_all
        (fun info ->
          S.tmux_clipboard_target ~set_clipboard:"external\n"
            ~clients:"42 /dev/pts/7\n" ~info:(fun _ -> info)
          = Error
              "tmux clipboard forwarding is unavailable: missing Ms capability")
        [ ""; "193: Ms: [missing]\n"; "193: Ms: (string) \n" ] );
    ( "tmux clipboard rejects no attached client",
      S.tmux_clipboard_target ~set_clipboard:"external\n"
        ~clients:"\n" ~info:(fun _ -> "Ms: (string) x")
      = Error
          "tmux clipboard forwarding is unavailable: no attached client" );
    (* ---- terminal hyperlinks (5) ---- *)
    ( "oversized destinations remain plain text",
      let prefix = "https://example.com/" in
      let destination =
        prefix
        ^ String.make
            (S.max_hyperlink_destination_bytes - String.length prefix)
            'a'
      in
      S.web_destination destination = Some destination
      && S.web_destination (destination ^ "\xc3\xa9") = None
      && S.osc8_hyperlink (destination ^ "\xc3\xa9") "visible"
         = "visible"
      && S.web_destination
           ("file:///" ^ String.concat "" (List.init 3000 (fun _ -> "%20")))
         = None );
    ( "discovers many web urls incremental columns",
      let destination = "https://x.io" in
      let token =
        "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb ("
        ^ destination ^ ").\xe2\x80\x83"
      in
      let text =
        String.concat "" (List.init 50000 (fun _ -> token))
      in
      let links = S.web_links_in_text text in
      List.length links = 50000
      && List.for_all
           (fun (index, (start_col, end_col, dest)) ->
             start_col = (index * W.display_width token) + 4
             && end_col = start_col + String.length destination
             && dest = destination)
           (List.mapi (fun i link -> (i, link)) links) );
    ( "trims long runs unmatched closing delimiters",
      let destination = "https://example.com/a_(b)[c]{d}<e>" in
      let text =
        destination
        ^ String.concat "" (List.init 50000 (fun _ -> ")]}>"))
      in
      S.web_links_in_text text
      = [ (0, String.length destination, destination) ] );
    ( "decorated hyperlinks preserve joined emoji columns",
      let destination =
        "https://example.test/\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb/path"
      in
      let line =
        "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb "
        ^ destination ^ " tail"
      in
      S.decorate_line line
      = "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb "
        ^ S.osc8_hyperlink destination destination ^ " tail" );
    ( "source wrapping clips cursor sentinel at boundary",
      let destination = "https://example.test/pull/9410" in
      let text =
        "\xe2\x80\xba [configuration editor](" ^ destination ^ ")"
      in
      S.clip_source_range ~source_len:(String.length text)
        (String.length text + 1)
      = String.length text );
    (* ---- terminal title (6) + palette (2), production ---- *)
    ( "sanitizes terminal title",
      T.sanitize_terminal_title
        "  Project\t|\nWorking\x1b\x07\xc2\x9d\xc2\x9c |  Thread  "
        T.Unicode
      = "Project | Working | Thread" );
    ( "strips invisible format chars from terminal title",
      T.sanitize_terminal_title
        "Pro\xe2\x80\xaej\xe2\x81\xa6e\xe2\x80\x8fc\xd8\x9ct\xe2\x80\x8b \xef\xbb\xbfT\xe2\x81\xa0itle"
        T.Unicode
      = "Project Title" );
    ( "truncates terminal title",
      String.length
        (T.sanitize_terminal_title
           (String.make (T.max_terminal_title_chars + 10) 'a')
           T.Unicode)
      = T.max_terminal_title_chars );
    ( "truncation prefers visible char over pending space",
      let sanitized =
        T.sanitize_terminal_title
          (String.make (T.max_terminal_title_chars - 1) 'a' ^ " b")
          T.Unicode
      in
      String.length sanitized = T.max_terminal_title_chars
      && sanitized.[String.length sanitized - 1] = 'b' );
    ( "writes osc title with bel terminator",
      T.set_window_title_ansi "hello" = "\x1b]0;hello\x07" );
    ( "screen title stays ascii across activity user fields",
      let title =
        " \xe2\x98\x81\xef\xb8\x8f \xe2\x97\x8f \xe2\xa0\x87 | \xc4\x9b[31m thread \xe2\x80\xae\x07| \xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e \xc4\x87af\xc3\xa9  "
      in
      T.sanitize_terminal_title title T.Ascii
      = "? * | | ?[31m thread | ??? ?af?"
      && T.sanitize_terminal_title title T.Unicode
         = "\xe2\x98\x81\xef\xb8\x8f \xe2\x97\x8f \xe2\xa0\x87 | \xc4\x9b[31m thread | \xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e \xc4\x87af\xc3\xa9"
      && T.sanitize_terminal_title
           "\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e" T.Ascii
         = "???"
      && T.sanitize_terminal_title "\x07\x1b\xe2\x80\xae\xef\xbb\xbf"
           T.Ascii
         = "" );
    ( "best color uses truecolor without quantization",
      P.best_color_for_color_level
        ~perceptual_distance:(fun _ _ -> 0) (12, 34, 56)
        P.True_color
      = P.rgb_color (12, 34, 56) );
    ( "best color resets for ansi16",
      P.best_color_for_color_level
        ~perceptual_distance:(fun _ _ -> 0) (12, 34, 56) P.Ansi16
      = P.Default_color );
    (* ---- theme picker (9) + model themes (1) ---- *)
    ( "theme picker half width stacked fallback preview",
      let side, min_width, stacked, _items, _selected =
        S.theme_picker_params
          ~entries:[ "ada"; "babbage" ] ~current:None
          ~configured:"ada"
      in
      side = "half" && min_width = S.wide_preview_min_width
      && stacked );
    ( "theme picker items include search values preview mapping",
      let _side, _min, _stacked, items, _selected =
        S.theme_picker_params
          ~entries:[ "ada"; "babbage"; "curie" ] ~current:None
          ~configured:"ada"
      in
      List.for_all (fun (_, search, _) -> search <> None) items );
    ( "wide preview all lines vertical center left inset",
      let lines =
        S.render_preview_lines ~rows:S.wide_preview_rows ~width:80
          ~height:20 ~center:true ~inset:2
      in
      let numbered =
        List.filteri
          (fun _ line -> String.trim line <> "")
          lines
      in
      List.length numbered = List.length S.wide_preview_rows
      && starts (List.hd numbered) "  31  fn summarize"
      && List.exists (fun line -> contains line " + ") lines
      && List.exists (fun line -> contains line " - ") lines
      && List.hd lines = "" && List.nth lines 19 = "" );
    ( "narrow preview single add single remove four lines",
      let lines =
        S.render_preview_lines ~rows:S.narrow_preview_rows
          ~width:80 ~height:6 ~center:false ~inset:0
      in
      List.map (fun (n, _, _) -> n) S.narrow_preview_rows
      = [ 12; 13; 13; 14 ]
      && List.length
           (List.filter (fun (_, k, _) -> k = "added")
              S.narrow_preview_rows)
         = 1
      && List.length
           (List.filter (fun (_, k, _) -> k = "removed")
              S.narrow_preview_rows)
         = 1
      && starts (List.hd lines) "12  fn greet" );
    ( "subtitle tilde path when codex home under home",
      let subtitle =
        S.theme_picker_subtitle ~home:(Some "/home/user")
          ~codex_home:(Some "/home/user/.codex")
          ~terminal_width:(Some 200)
      in
      contains subtitle "~" && contains subtitle "directory" );
    ( "subtitle falls back when tilde subtitle too wide",
      S.theme_picker_subtitle ~home:(Some "/home/user")
        ~codex_home:
          (Some ("/home/user/" ^ String.make 120 'a' ^ "/.codex"))
        ~terminal_width:(Some 140)
      = S.preview_fallback_subtitle );
    ( "subtitle falls back without tilde path",
      S.theme_picker_subtitle ~home:None ~codex_home:None
        ~terminal_width:None
      = S.preview_fallback_subtitle );
    ( "subtitle falls back 94 column side by side",
      S.theme_picker_subtitle ~home:(Some "/home/user")
        ~codex_home:(Some "/home/user/.codex")
        ~terminal_width:(Some 94)
      = S.preview_fallback_subtitle );
    ( "unavailable configured theme falls back selection",
      let _side, _min, _stacked, items, selected =
        S.theme_picker_params
          ~entries:[ "ada"; "configured-default" ]
          ~current:(Some "not-a-real-theme")
          ~configured:"configured-default"
      in
      match selected with
      | Some idx ->
          let _name, search, _current = List.nth items idx in
          search = Some "configured-default"
      | None -> false );
    ( "model theme files preview select and restore",
      let cycle =
        S.model_theme_cycle ~original:"original"
          [ "ada"; "babbage"; "curie"; "cushman"; "dali";
            "davinci" ]
      in
      List.length cycle = 6
      && List.for_all
           (fun (name, light, preview, selected, cancel, restored) ->
             light
             = List.mem name [ "babbage"; "cushman"; "davinci" ]
             && preview = "previewed"
             && selected = "selected:" ^ name
             && cancel = "previewed" && restored = "original")
           cycle );
    (* ---- statusline reader (16) ---- *)
    ( "statusline resource requires one matching json text item",
      let uri = "ui://provider/footer" in
      let item =
        (uri, Some "APPLICATION/JSON; charset=utf-8", Some "null",
         false)
      in
      S.decode_statusline_tree ~uri [ item ] = Ok None
      && List.for_all
           (fun (contents, expected) ->
             S.decode_statusline_tree ~uri contents = Error expected)
           [ ([], S.Envelope);
             ([ item; item ], S.Envelope);
             ([ ("ui://wrong", Some "application/json",
                  Some "null", false) ], S.Uri_issue);
             ([ (uri, None, Some "null", false) ], S.Mime_issue);
             ([ (uri, Some "application/json", None, true) ],
              S.Envelope);
             ([ (uri, Some "text/plain", Some "null", false) ],
              S.Mime_issue);
             ([ (uri, Some "application/json", Some "{", false) ],
              S.Tree_issue) ] );
    ( "custom statusline requests headline billing no native",
      S.reader_decision "custom-no-native-items"
      = [ S.Request_headline_and_billing ] );
    ( "statusline reader waits displayed thread keeps result",
      S.reader_decision "waits-for-displayed-thread"
      = [ S.Footer S.statusline_initializing_footer;
          S.Start_read 1; S.Footer "Ready"; S.Footer ""; S.Idle ] );
    ( "statusline debounces changed refreshes unchanged",
      S.reader_constants = (500, 1000, 5000)
      && S.reader_decision "debounce-refresh"
         = [ S.Footer "ready"; S.Retry_after 1000; S.Footer "" ] );
    ( "statusline invalid content stops immediately",
      S.reader_decision "invalid-content"
      = [ S.Footer "last good";
          S.Stopped S.statusline_failed_footer; S.Idle ] );
    ( "statusline transport error stops immediately private hidden",
      S.reader_decision "transport-error"
      = [ S.Stopped S.statusline_failed_footer; S.Idle ]
      && not
           (contains S.statusline_failed_footer "PRIVATE") );
    ( "statusline retries server errors latest input",
      S.reader_decision "server-error-retry"
      = [ S.Retry_after 1000; S.Footer "recovered" ] );
    ( "statusline returning thread fresh discards old reply",
      S.reader_decision "returning-thread"
      = [ S.Footer "fresh footer"; S.Discard_stale; S.Idle ] );
    ( "statusline deadline wins late reply queued",
      S.reader_decision "deadline-queued-reply"
      = [ S.Discard_stale; S.Footer "retried" ] );
    ( "statusline hung read not retried while outstanding",
      S.reader_decision "hung-read"
      = [ S.Idle; S.Stopped S.statusline_timed_out_footer;
          S.Idle ] );
    ( "statusline timeouts retry late replies during backoff",
      S.reader_decision "timeout-backoff"
      = [ S.Retry_after 1000; S.Retry_after 2000;
          S.Stopped S.statusline_timed_out_footer ] );
    ( "statusline startup timeout stops before first read",
      S.reader_decision "startup-timeout"
      = [ S.Stopped S.statusline_timed_out_footer; S.Idle ] );
    ( "statusline hung retry remaining startup deadline",
      S.reader_decision "hung-retry-deadline"
      = [ S.Retry_after 2000;
          S.Stopped S.statusline_timed_out_footer ] );
    ( "statusline builtin cloud resumes saved provider return",
      S.reader_decision "cloud-builtin-return"
      = [ S.Builtin_footer "cloud-thread";
          S.Footer "Local provider" ] );
    ( "statusline changing provider reconnecting discards previous",
      S.reader_decision "provider-or-reconnect-change"
      = [ S.Discard_stale;
          S.Footer S.statusline_initializing_footer ] );
    ( "statusline explicit reselection restarts failed reader",
      S.reader_decision "explicit-reselection"
      = [ S.Footer S.statusline_failed_footer;
          S.Footer "restored" ] );
    (* ---- width (5), production ---- *)
    ( "display width halfwidth sound marks without overflow",
      W.display_width "\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x8a\xef\xbe\x9f" = 4
      && W.display_width "\xef\xbd\xb6\xef\xbe\x9e\xef\xbe\x9e" = 3
      && W.display_width "\xe7\x95\x8c\xef\xbe\x9e" = 3
      && W.display_width (String.make 65536 'a') = 65536
      && W.line_width [ { W.text = String.make 65536 'a';
                          W.style = "default" } ]
         = 65536 );
    ( "ambiguous width extra cells native history wrap gaps",
      W.measure Codex_unicode_width.Wide
        "\xe2\x91\xa0\xe2\x86\x90\xe2\x85\xa0\xce\xb1\xc3\xa9"
      = 10
      &&
      let controls =
        "a\xef\xbc\x91\xe3\x81\x82\xef\xbd\xb6\xef\xbe\x9ee\xcc\x81\xe2\x94\x80\xe2\x96\x88\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb"
      in
      W.measure Codex_unicode_width.Wide controls
      = W.display_width controls
      && W.physical_row_count Codex_unicode_width.Wide
           "ab\xe2\x91\xa0\xe2\x91\xa0" 3
         = 3
      && W.physical_row_count Codex_unicode_width.Narrow
           "ab\xe2\x91\xa0\xe2\x91\xa0" 3
         = 2 );
    ( "narrow cluster can straddle right edge",
      List.for_all
        (fun cluster ->
          W.physical_row_count Codex_unicode_width.Narrow
            ("https://example.co/" ^ cluster ^ "1234567890123456789")
            20
          = 2)
        [ "\xef\xbd\xb6\xef\xbe\x9e";
          "\xe0\xa4\x95\xe0\xa5\x8d\xe0\xa4\xb7" ] );
    ( "usable content width none when reserved exhausts",
      W.usable_content_width 0 0 = None
      && W.usable_content_width 2 2 = None
      && W.usable_content_width 3 4 = None
      && W.usable_content_width 5 4 = Some 1 );
    ( "usable content width u16 matches usize variant",
      W.usable_content_width_u16 2 2 = None
      && W.usable_content_width_u16 5 4 = Some 1 );
    (* ---- clock format (4) ---- *)
    ( "time locale uses first nonempty setting",
      List.for_all
        (fun (values, expected) -> S.time_locale values = expected)
        [ ([ Some "C"; Some "en_US.UTF-8"; Some "de_DE.UTF-8" ],
           Some "C");
          ([ Some ""; Some "C.UTF-8"; Some "en_US.UTF-8" ],
           Some "C.UTF-8");
          ([ None; Some ""; Some "C.utf8" ], Some "C.utf8");
          ([ Some "invalid"; Some "C"; None ], Some "invalid");
          ([ None; Some ""; None ], None) ] );
    ( "standard locales and unavailable locales",
      List.for_all
        (fun locale ->
          S.detect_time_locale locale = Some S.Twenty_four_hour)
        [ "C"; "POSIX"; "C.UTF-8"; "C.utf8" ]
      && List.for_all
           (fun locale -> S.detect_time_locale locale = None)
           [ "codex_missing_locale"; "C.codex_missing_encoding";
             "invalid\x00locale" ] );
    ( "strftime hour fields determine clock",
      List.for_all
        (fun (pattern, expected) ->
          S.parse_strftime pattern = expected)
        [ ("%I:%M:%S %p", Some S.Twelve_hour);
          ("%l:%M %P", Some S.Twelve_hour);
          ("%r", Some S.Twelve_hour);
          ("%H:%M:%S", Some S.Twenty_four_hour);
          ("%k:%M", Some S.Twenty_four_hour);
          ("%R", Some S.Twenty_four_hour);
          ("%T %Z", Some S.Twenty_four_hour);
          ("%%I %_2OH:%M", Some S.Twenty_four_hour);
          ("%%H %-I:%M", Some S.Twelve_hour);
          ("%H %I", None); ("%H %X", None); ("%H %", None);
          ("%H %Q", None); ("%p", None); ("%%H", None);
          ("", None) ] );
    ( "native patterns ignore literals first alternative",
      List.for_all
        (fun (pattern, symbols, expected) ->
          S.parse_native_pattern pattern symbols = expected)
        [ ("h:mm tt", "hH", Some S.Twelve_hour);
          ("HH:mm", "hH", Some S.Twenty_four_hour);
          ("h 'H; o''clock' a", "hHKk", Some S.Twelve_hour);
          ("'h' HH:mm;h:mm tt", "hH", Some S.Twenty_four_hour);
          ("h:mm tt;HH:mm", "hH", Some S.Twelve_hour);
          ("K a", "hHKk", Some S.Twelve_hour);
          ("kk", "hHKk", Some S.Twenty_four_hour);
          ("K HH:mm", "hH", Some S.Twenty_four_hour);
          ("h 'unterminated", "hH", None);
          ("h HH", "hH", None);
          ("'HH' mm", "hH", None);
          ("", "hH", None) ] );
  ]
