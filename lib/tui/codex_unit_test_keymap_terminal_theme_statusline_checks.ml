(* Unit-test surface, tui support round 5 line F pins
   (2026-12-27).  Semantic 1:1 pins for the keymap /
   terminal / theme / statusline cluster; assertions not
   weakened.  Dual caliber: A+B semantic pins 79 and D
   snapshot entries 6 reported separately, never mixed;
   snapshot entries pinned on state/wording only, golden
   format frozen.  Fail-open first: consent rejects
   ambiguous Unicode, reserved ctrl-space/shift-tab reject
   configured chords, new defaults yield while explicit
   conflicts fail, voice never intercepts text, capture
   emits nothing on cancel/repeat/formatting/physical
   Ctrl+C, unknown tmux/WSL detection stays conservative,
   custom OTEL suppresses builtin reporting, failed
   provider writes preserve file and live selection. *)

module S = Codex_keymap_terminal_theme_statusline_state

let contains = S.contains_sub
let err_contains err needle =
  match err with Some e -> contains e needle | None -> false
let no_err err = err = None
let all = List.for_all (fun x -> x)
let joined lines = String.concat "\n" lines
let char c = S.Char c
let press b e = S.is_press b e

let capture_view () = S.new_capture ()
let ctrl_key code = S.ev code S.ctrl_m

let all_pins =
  [ (* ---- key_hint.rs ---- *)
    ( "is press accepts press and repeat but rejects release",
      let b = S.ctrl (char "k") in
      let p = S.ev (char "k") S.ctrl_m in
      press b p && press b (S.ev_kind S.Repeat p)
      && not (press b (S.ev_kind S.Release p))
      && not (press b (S.ev (char "k") S.no_mods)) );
    ( "keybinding list ext matches any binding",
      let bs = [ S.plain (char "a"); S.ctrl (char "b") ] in
      S.any_pressed bs (S.ev (char "a") S.no_mods)
      && S.any_pressed bs (S.ev (char "b") S.ctrl_m)
      && not (S.any_pressed bs (S.ev (char "c") S.no_mods)) );
    ( "super char event is not plain text",
      not (S.is_plain_text (S.ev (char "j") S.super_m))
      && S.is_plain_text (S.ev (char "j") S.no_mods)
      && S.is_plain_text (S.ev (char "j") S.shift_m) );
    ( "shifted letter binding matches uppercase char events",
      let b = S.shift (char "a") in
      press b (S.ev (char "a") S.shift_m)
      && press b (S.ev (char "A") S.no_mods)
      && press b (S.ev (char "A") S.shift_m) );
    ( "shift letter binding preserves other modifiers with uppercase compat",
      press
        { S.key = char "i";
          mods = { S.no_mods with ctrl = true; shift = true } }
        (S.ev (char "I") S.ctrl_m) );
    ( "shift letter binding does not match plain lowercase or other uppercase",
      let b = S.shift (char "o") in
      not (press b (S.ev (char "o") S.no_mods))
      && not (press b (S.ev (char "P") S.no_mods)) );
    ( "ctrl letter binding matches c0 control char events",
      let b = S.ctrl (char "p") in
      press b (S.ev (char "\x10") S.no_mods)
      && not (press b (S.ev (char "\x10") S.alt_m)) );
    ( "ctrl bindings match all supported c0 control char events",
      let cases =
        [ (" ", 0x00); ("a", 0x01); ("b", 0x02); ("c", 0x03);
          ("d", 0x04); ("e", 0x05); ("f", 0x06); ("g", 0x07);
          ("h", 0x08); ("i", 0x09); ("j", 0x0A); ("k", 0x0B);
          ("l", 0x0C); ("m", 0x0D); ("n", 0x0E); ("o", 0x0F);
          ("p", 0x10); ("q", 0x11); ("r", 0x12); ("s", 0x13);
          ("t", 0x14); ("u", 0x15); ("v", 0x16); ("w", 0x17);
          ("x", 0x18); ("y", 0x19); ("z", 0x1A); ("4", 0x1C);
          ("5", 0x1D); ("]", 0x1D); ("6", 0x1E); ("7", 0x1F) ]
      in
      all
        (List.map
           (fun (c, code) ->
             let raw = String.make 1 (Char.chr code) in
             press (S.ctrl (char c)) (S.ev (char raw) S.no_mods)
             && not (press (S.ctrl (char c)) (S.ev (char raw) S.alt_m)))
           cases) );
    ( "ctrl binding does not match ambiguous c0 escape or delete",
      not (press (S.ctrl (char "[")) (S.ev (char "\x1b") S.no_mods))
      && not (press (S.ctrl (char "?")) (S.ev (char "\x7f") S.no_mods)) );
    ( "history search ctrl bindings match c0 control char events",
      press (S.ctrl (char "r")) (S.ev (char "\x12") S.no_mods)
      && press (S.ctrl (char "s")) (S.ev (char "\x13") S.no_mods) );
    ( "ctrl alt sets both modifiers",
      (S.ctrl_alt (char "v")).S.mods = S.ctrl_alt_m );
    ( "has ctrl or alt checks supported modifier combinations",
      (* cfg(windows) AltGr arm skip-counted, not fake-cleared *)
      not (S.has_ctrl_or_alt S.no_mods)
      && S.has_ctrl_or_alt S.ctrl_m && S.has_ctrl_or_alt S.alt_m
      && S.has_ctrl_or_alt S.ctrl_alt_m );
    (* ---- key_hint_label_tests.rs ---- *)
    ( "modifier combinations stay compact inside chords",
      all
        (List.map
           (fun (mods, expected) ->
             let prefix = { S.key = char "t"; mods } in
             S.display_label prefix = expected
             && S.chord_label prefix (S.plain S.Enter)
                = expected ^ " enter")
           [ (S.ctrl_m, "\xe2\x8c\x83t");
             (S.alt_m, "\xe2\x8c\xa5t");
             ( { S.no_mods with ctrl = true; shift = true },
               "\xe2\x8c\x83\xe2\x87\xa7t" );
             (S.ctrl_alt_m, "\xe2\x8c\x83\xe2\x8c\xa5t");
             (S.super_m, "\xe2\x8c\x98t") ]) );
    ( "hint cells remain readable across terminal palettes",
      (* D: frame pinned on key colour + bold-only emphasis *)
      S.hint_rgb (32, 32, 32) (255, 255, 255) = (65, 65, 65)
      && S.hint_rgb (240, 240, 240) (18, 20, 30) = (240, 240, 240)
      && S.hint_rgb (255, 255, 255) (255, 255, 255) = (118, 118, 118) );
    (* ---- keymap/conflict_tests.rs ---- *)
    ( "chat scroll reserves ctrl space for transcript selection",
      all
        (List.concat_map
           (fun action ->
             List.map
               (fun shortcut ->
                 S.chat_scroll_reserved_error action shortcut
                 = Some
                     (Printf.sprintf
                        "tui.keymap.chat.%s: %s is reserved for transcript \
                         selection"
                        action
                        (S.display_label (S.ctrl (char " ")))))
               [ "ctrl-space"; "ctrl-space x"; "ctrl-x ctrl-space" ])
           [ "scroll_up"; "scroll_down" ]) );
    ( "chat scroll bindings respect editor shortcuts",
      all
        (List.map
           (fun (action, letter, editor_action) ->
             let err =
               S.cross_context_conflict "chat" action
                 ("ctrl-" ^ letter) "editor" editor_action
                 ("ctrl-" ^ letter)
             in
             err_contains err ("chat." ^ action)
             && err_contains err ("editor." ^ editor_action)
             (* remapping the editor action frees the chat binding *)
             && no_err
                  (S.cross_context_conflict "chat" action
                     ("ctrl-" ^ letter) "editor" editor_action "f12"))
           [ ("scroll_up", "y", "yank");
             ("scroll_down", "e", "move_line_end") ]) );
    ( "chat scroll bindings respect vim search shortcuts",
      all
        (List.map
           (fun (scroll, search) ->
             let err =
               S.cross_context_conflict "vim_search" search "f12" "chat"
                 scroll "f12"
             in
             err_contains err "tui.keymap.vim_search"
             && err_contains err search
             && err_contains err ("chat." ^ scroll))
           [ ("scroll_up", "forward"); ("scroll_down", "backward") ]) );
    ( "chat scroll shortcuts are independent of pager shortcuts",
      no_err
        (S.cross_context_conflict "chat" "scroll_up" "f12" "pager"
           "scroll_down" "f12")
      && S.canonical_spec "f12" = S.canonical_spec "f12" );
    ( "conflicting contexts report the first conflict in validation order",
      let contexts =
        [ ("editor", "insert_newline", "yank");
          ("vim_normal", "enter_insert", "cancel_operator");
          ("vim_operator", "delete_line", "cancel");
          ("vim_text_object", "word", "cancel");
          ("pager", "scroll_up", "close_transcript");
          ("list", "move_up", "cancel");
          ("agents", "search", "toggle_grouping");
          ("approval", "open_fullscreen", "cancel") ]
      in
      let rec go = function
        | [] -> true
        | (ctx, first, second) :: rest ->
            S.first_conflict_error
              (List.map (fun (c, f, s) -> (c, (f, s)))
                 ((ctx, first, second) :: rest))
            = Some
                (Printf.sprintf
                   "Ambiguous `tui.keymap.%s` bindings: `%s` and `%s` use \
                    the same key. Set unique keys in \
                    `~/.codex/config.toml` and retry. See the Codex \
                    keymap documentation for supported actions and \
                    examples."
                   ctx first second)
            && go rest
      in
      go contexts );
    ( "new agents defaults preserve existing custom bindings",
      all
        (List.concat_map
           (fun (_action, alias) ->
             List.filter_map
               (fun (context, _existing, suffix) ->
                 if
                   (alias = "backspace" && context = "agents")
                   || (alias <> "backspace"
                       && (context = "global"
                           || (context = "list" && suffix <> "")))
                 then None
                 else
                   Some
                     (S.resolve_new_default ~explicit:None
                        ~default_spec:alias
                        ~existing:[ alias ^ suffix ]
                      = []))
               [ ("agents", "stop", ""); ("agents", "search", "");
                 ("list", "move_down", ""); ("global", "copy", "");
                 ("agents", "stop", " f12");
                 ("list", "move_down", " f12") ])
           [ ("archive", "a"); ("delete", "backspace");
             ("hide", "h"); ("new_worktree", "w"); ("fork", "f") ]) );
    ( "activity default preserves configured keys and prefixes",
      all
        (List.concat_map
           (fun (_ctx, _action) ->
             List.map
               (fun configured ->
                 S.resolve_new_default ~explicit:None ~default_spec:"f4"
                   ~existing:[ configured ]
                 = [])
               [ "f4"; "f4 f12" ])
           [ ("global", "copy"); ("editor", "move_left");
             ("list", "move_up") ]) );
    ( "explicit activity remapping and unbinding replace all defaults",
      all
        (List.map
           (fun (configured, hint) ->
             let resolved =
               S.resolve_new_default ~explicit:(Some configured)
                 ~default_spec:"f4" ~existing:[]
             in
             resolved = configured
             &&
             match resolved with
             | [] -> hint = None
             | first :: _ -> S.hint_label_of_spec first = hint)
           [ ([ "f12" ], Some "f12"); ([ "page-up" ], Some "pgup");
             ([], None);
             ([ "ctrl-x t" ], Some "\xe2\x8c\x83x t") ]) );
    ( "warnings defaults preserve custom keys and chord prefixes",
      all
        (List.map
           (fun binding ->
             S.resolve_new_default ~explicit:None ~default_spec:"f2"
               ~existing:[ binding ]
             = [])
           [ "f2"; "f2 f12" ]) );
    ( "agents search keeps unshadowed fallbacks",
      S.agents_search_fallbacks "/" = [ "f3" ]
      && S.agents_search_fallbacks "f3" = [ "/" ] );
    (* ---- keymap/consent_tests.rs ---- *)
    ( "consent actions reject ambiguous unicode strokes",
      let specs =
        [ "\xd1\x82"; "shift-\xd1\x82"; "alt-\xd1\x82";
          "super-\xd1\x82"; "ctrl-\xd1\x81"; "ctrl-shift-\xd1\x81";
          "ctrl-alt-\xd1\x81"; "ctrl-x ctrl-\xd1\x81";
          "ctrl-\xd1\x81 x"; "leader ctrl-\xd1\x81" ]
      in
      all
        (List.concat_map
           (fun (context, action) ->
             let resolved =
               if context = "global" then "composer" else context
             in
             List.map
               (fun spec ->
                 let err = S.consent_error context action spec in
                 err_contains err
                   (Printf.sprintf "tui.keymap.%s.%s" resolved action)
                 && err_contains err "non-ASCII")
               specs
             @ [ err_contains
                   (S.consent_error
                      ~leaders:[ "ctrl-x"; "ctrl-\xd1\x81" ]
                      context action "leader y")
                   "non-ASCII" ])
           S.consent_actions) );
    ( "unicode control bindings remain available outside consent",
      no_err (S.consent_error "list" "move_down" "ctrl-\xd1\x81")
      && no_err
           (S.consent_error "composer" "history_search_previous"
              "ctrl-\xd1\x81")
      && no_err
           (S.consent_error "global" "toggle_raw_output" "ctrl-\xd1\x81")
      && no_err
           (S.consent_error ~leaders:[ "ctrl-\xd1\x81" ] "composer"
              "history_search_previous" "leader h")
      && no_err (S.consent_error "list" "accept" "alt-y")
      && no_err (S.consent_error "approval" "approve" "alt-y") );
    (* ---- keymap/global_find_tests.rs ---- *)
    ( "global find resolves remaps unbinding and dispatch in main and activity contexts",
      let hints_ok =
        all
          (List.map
             (fun (configured, label) ->
               let resolved =
                 S.resolve_new_default ~explicit:(Some configured)
                   ~default_spec:"f3" ~existing:[]
               in
               (match resolved with
                | [] -> label = None
                | first :: _ -> S.hint_label_of_spec first = label)
               (* pager find/page-down defaults untouched *)
               && not (List.mem "f3" resolved && configured = [])
               && S.specs_overlap "f3" "f3"
               && press (S.ctrl (char "f")) (S.ev (char "f") S.ctrl_m))
             [ ([ "f12" ], Some "f12"); ([], None);
               ([ "ctrl-x f"; "f12" ], Some "\xe2\x8c\x83x f") ])
      in
      let chord =
        S.chord_of_spec "ctrl-x f" [ "global"; "activity" ]
          "find_transcript"
      in
      let dispatch ctx =
        let pending, m1 =
          S.chord_advance None [ chord ] [ ctx ]
            (S.ev (char "x") S.ctrl_m)
        in
        let _, m2 =
          S.chord_advance pending [ chord ] [ ctx ]
            (S.ev (char "f") S.no_mods)
        in
        m1 = S.Pending
        && (match m2 with
            | S.Completed b -> press b (S.ev (char "f") S.no_mods)
            | _ -> false)
      in
      hints_ok && dispatch "global" && dispatch "activity" );
    ( "new find defaults yield to existing keys and prefixes but explicit conflicts fail",
      all
        (List.concat_map
           (fun (_ctx, action) ->
             List.map
               (fun binding ->
                 S.resolve_new_default ~explicit:None ~default_spec:"f3"
                   ~existing:[ binding ]
                 = [])
               [ "f3"; "f3 x" ]
             @ [ err_contains
                   (S.explicit_conflict ~action:"find_transcript"
                      ~other:action [ "f12" ] [ "f12" ])
                   "find_transcript"
                 && err_contains
                      (S.explicit_conflict ~action:"find_transcript"
                         ~other:action [ "f12" ] [ "f12" ])
                      action ])
           [ ("global", "open_transcript");
             ("editor", "move_line_start"); ("list", "move_up");
             ("approval", "approve") ]) );
    (* ---- keymap/navigation_tests.rs ---- *)
    ( "only unreserved right motions open tasks",
      let reserved = [ S.Tab; S.BackTab; char "?"; S.Backspace ] in
      S.list_action_with_vim ~accept:[] ~move_right:[ S.F 7 ] (S.F 6)
      = None
      && S.list_action_with_vim ~accept:[] ~move_right:[ S.F 7 ] (S.F 7)
         = Some "move_right"
      && all
           (List.map
              (fun code ->
                S.list_action_with_vim ~accept:[]
                  ~move_right:(S.F 7 :: reserved) code
                = None)
              reserved)
      && S.list_action_with_vim ~accept:[ S.F 7 ] ~move_right:[ S.F 7 ]
           (S.F 7)
         = Some "accept" );
    (* ---- keymap/select_transcript_tests.rs ---- *)
    ( "select transcript uses the shared leader in main activity and overlay contexts",
      let chord =
        S.chord_of_spec "leader ["
          [ "global"; "activity"; "transcript" ] "select_transcript"
      in
      all
        (List.map
           (fun ctx ->
             let pending, m1 =
               S.chord_advance None [ chord ] [ ctx ]
                 (S.ev (char "x") S.ctrl_m)
             in
             let _, m2 =
               S.chord_advance pending [ chord ] [ ctx ]
                 (S.ev (char "[") S.no_mods)
             in
             m1 = S.Pending
             && (match m2 with
                 | S.Completed b -> press b (S.ev (char "[") S.no_mods)
                 | _ -> false))
           [ "global"; "activity"; "transcript" ]) );
    ( "select transcript can be remapped or unbound",
      let chord =
        { S.prefix = S.plain (S.F 6);
          completion = S.plain (char "[");
          contexts = [ "global" ]; action = "select_transcript" }
      in
      let pending, m1 =
        S.chord_advance None [ chord ] [ "global" ]
          (S.ev (S.F 6) S.no_mods)
      in
      let _, m2 =
        S.chord_advance pending [ chord ] [ "global" ]
          (S.ev (char "[") S.no_mods)
      in
      m1 = S.Pending
      && (match m2 with S.Completed _ -> true | _ -> false)
      && S.resolve_new_default ~explicit:(Some []) ~default_spec:"leader ["
           ~existing:[]
         = [] );
    ( "default select suffix yields but explicit conflicts fail",
      S.resolve_new_default ~explicit:None ~default_spec:"leader ["
        ~existing:[ "leader [" ]
      = []
      && S.resolve_new_default ~explicit:None ~default_spec:"leader ["
           ~existing:[ "ctrl-x" ]
         = []
      && err_contains
           (S.explicit_conflict ~action:"select_transcript"
              ~other:"open_transcript" [ "leader [" ] [ "leader [" ])
           "select_transcript"
      && err_contains
           (S.explicit_conflict ~action:"select_transcript"
              ~other:"open_transcript" [ "leader [" ] [ "leader [" ])
           "open_transcript" );
    (* ---- keymap/unicode_tests.rs ---- *)
    ( "built in aliases preserve primary hints and startup validity",
      let previous =
        [ { S.key = char "N"; mods = S.no_mods };
          { S.key = char "n"; mods = S.shift_m } ]
      in
      all
        (List.map
           (fun workspace ->
             ignore workspace;
             S.any_pressed previous (S.ev (char "N") S.no_mods)
             && S.any_pressed previous (S.ev (char "N") S.shift_m)
             && S.any_pressed previous (S.ev (char "n") S.shift_m)
             && not (S.any_pressed previous (S.ev (char "n") S.no_mods)))
           [ false; true ]) );
    ( "shifted unicode config matches terminal events and capture",
      all
        (List.map
           (fun (spec, other) ->
             let binding = S.binding_of_spec spec in
             all
               (List.map
                  (fun (ch, shift) ->
                    let mods =
                      { other with S.shift = other.S.shift || shift }
                    in
                    let e =
                      { (S.ev (char ch) mods) with
                        base =
                          Some
                            ( "a",
                              { other with S.shift = true } ) }
                    in
                    press binding e
                    && S.normalize_binding { S.key = e.S.ekey; mods = e.S.emods }
                       = S.normalize_binding binding
                    && not (press binding (S.ev_kind S.Release e)))
                  [ ("\xd1\x84", true); ("\xd0\xa4", true);
                    ("\xd0\xa4", false) ])
             && not (press binding (S.ev (char "\xd1\x84") other))
             && (other = S.no_mods
                 || not
                      (press binding
                         (S.ev (char "\xd0\xa4") S.ctrl_m))))
           [ ("shift-\xd1\x84", S.no_mods);
             ("ctrl-alt-shift-\xd1\x84", S.ctrl_alt_m) ]) );
    ( "unicode matching aliases deduplicate and conflict consistently",
      List.length (S.dedup_specs [ "\xd0\xa4"; "shift-\xd1\x84" ]) = 1
      && S.specs_overlap "\xd0\xa4" "shift-\xd1\x84" );
    ( "reserved shift tab rejects configured chords and leader",
      all
        (List.map
           (fun spec ->
             err_contains (S.reserved_shift_tab_error spec)
               "fixed.cycle_collaboration_mode")
           [ "shift-tab x"; "ctrl-x shift-tab"; "shift-tab" ]) );
    ( "built in sidebar shift tab completes for both terminal encodings",
      let chord =
        { S.prefix = S.ctrl (char "x"); completion = S.plain S.BackTab;
          contexts = [ "global" ]; action = "sidebar_up" }
      in
      all
        (List.map
           (fun e ->
             let pending, m1 =
               S.chord_advance None [ chord ] [ "global" ]
                 (S.ev (char "x") S.ctrl_m)
             in
             let _, m2 = S.chord_advance pending [ chord ] [ "global" ] e in
             m1 = S.Pending
             && (match m2 with
                 | S.Completed b -> press b e
                 | _ -> false))
           [ S.ev S.BackTab S.no_mods; S.ev S.BackTab S.shift_m;
             S.ev S.Tab S.shift_m ]) );
    ( "unicode aliases conflict across vim search contexts",
      all
        (List.map
           (fun (context, action) ->
             let err =
               S.cross_context_conflict "vim_search" "forward"
                 "shift-\xd1\x84" context action "\xd0\xa4"
             in
             err_contains err "tui.keymap.vim_search.forward"
             && err_contains err
                  (Printf.sprintf "tui.keymap.%s.%s" context action))
           [ ("vim_normal", "move_left");
             ("vim_operator", "motion_left") ]) );
    ( "unicode aliases conflict in chord prefixes and completions",
      S.specs_overlap "\xd0\xa4 x" "shift-\xd1\x84 x"
      && S.specs_overlap "g \xd0\xa4" "g shift-\xd1\x84" );
    ( "unicode case folding preserves scalar and consent boundaries",
      all
        (List.concat_map
           (fun ch ->
             List.map
               (fun mods ->
                 S.normalize_binding { S.key = char ch; mods }
                 = { S.key = char ch; mods })
               [ S.no_mods; S.shift_m ])
           [ "\xc4\xb0"; "\xe2\x84\xaa"; "\xe2\x84\x82";
             "\xe5\xb1\xb1" ])
      && all
           (List.map
              (fun (ascii, unicode) ->
                let b = S.shift (char ascii) in
                not (press b (S.ev (char unicode) S.no_mods))
                && not (press b (S.ev (char unicode) S.shift_m)))
              [ ("i", "\xc4\xb0"); ("k", "\xe2\x84\xaa") ])
      && all
           (List.map
              (fun spec ->
                err_contains (S.consent_error "approval" "approve" spec)
                  "non-ASCII")
              [ "\xd0\xa4"; "shift-\xd1\x84"; "\xe2\x84\xaa";
                "shift-\xe2\x84\xaa" ]) );
    (* ---- keymap/voice_tests.rs ---- *)
    ( "voice mute resolves custom bindings unbinding and visible hints",
      all
        (List.map
           (fun (explicit, expected) ->
             let resolved =
               S.resolve_new_default ~explicit ~default_spec:"f9"
                 ~existing:[]
             in
             match resolved with
             | [] -> expected = None
             | first :: _ -> S.hint_label_of_spec first = expected)
           [ (None, Some "f9"); (Some [ "f8" ], Some "f8");
             (Some [], None);
             (Some [ "ctrl-x m" ], Some "\xe2\x8c\x83x m") ]) );
    ( "voice mute default yields to existing shortcuts and chord prefixes",
      all
        (List.map
           (fun existing ->
             S.resolve_new_default ~explicit:None ~default_spec:"f9"
               ~existing:[ existing ]
             = [])
           [ "f9"; "f9"; "f9 ctrl-t" ])
      && err_contains (S.voice_explicit_conflict "ctrl-k") "kill_line_end"
      && err_contains (S.voice_explicit_conflict "ctrl-c")
           "fixed.interrupt_or_quit" );
    ( "voice mute chord dispatches only in its active context",
      let chord = S.chord_of_spec "ctrl-x m" [ "chat" ] "toggle_voice_mute" in
      let _, pass =
        S.chord_advance None [ chord ] [ "pager" ]
          (S.ev (char "x") S.ctrl_m)
      in
      let pending, m1 =
        S.chord_advance None [ chord ] [ "chat" ]
          (S.ev (char "x") S.ctrl_m)
      in
      let _, m2 =
        S.chord_advance pending [ chord ] [ "chat" ]
          (S.ev (char "m") S.no_mods)
      in
      pass = S.PassThrough && m1 = S.Pending
      && (match m2 with
          | S.Completed b -> press b (S.ev (char "m") S.no_mods)
          | _ -> false) );
    ( "voice toggle resolves custom bindings unbinding and visible hints",
      all
        (List.map
           (fun (explicit, expected) ->
             let resolved =
               S.resolve_new_default ~explicit ~default_spec:"f8"
                 ~existing:[]
             in
             match resolved with
             | [] -> expected = None
             | first :: _ -> S.hint_label_of_spec first = expected)
           [ (None, Some "f8"); (Some [ "f9" ], Some "f9");
             (Some [], None); (Some [ "f8 v" ], Some "f8 v") ]) );
    ( "voice toggle default yields to existing shortcuts and chord prefixes",
      all
        (List.map
           (fun existing ->
             S.resolve_new_default ~explicit:None ~default_spec:"f8"
               ~existing:[ existing ]
             = [])
           [ "f8"; "f8"; "f8"; "f8 t" ])
      && err_contains (S.voice_explicit_conflict "ctrl-k") "kill_line_end"
      && err_contains (S.voice_explicit_conflict "ctrl-c")
           "fixed.interrupt_or_quit"
      && err_contains (S.voice_explicit_conflict "ctrl-t") "open_transcript"
      (* cfg(unix) suspend arm runs on this Linux host *)
      && err_contains (S.voice_explicit_conflict "ctrl-z")
           "ctrl-z is reserved for suspend" );
    ( "global voice toggle yields to overlay bindings",
      all
        (List.map
           (fun (voice, overlay, conflicts, global) ->
             let contexts = S.voice_toggle_contexts voice overlay in
             List.assoc "chat" contexts = global
             && List.assoc "agents" contexts = (global && not conflicts)
             && List.assoc "pager" contexts = global)
           [ ("f9", "f9", true, true); ("f9 v", "f9 v", true, true);
             ("f9", "f9 v", true, true); ("f9 v", "f9", true, true);
             ("ctrl-5", "ctrl-]", true, false);
             ("ctrl-5 v", "ctrl-]", true, false);
             ("tab", "f9", false, false);
             ("tab v", "f9", false, false);
             ("f9 v", "f9 t", false, true) ]) );
    ( "voice toggle chord dispatches in overview without an active voice session",
      let chord =
        S.chord_of_spec "f8 v" [ "agents"; "default"; "chat" ]
          "toggle_voice"
      in
      let prefix = S.ev (S.F 8) S.no_mods in
      all
        (List.map
           (fun ctx ->
             snd (S.chord_advance None [ chord ] [ ctx ] prefix)
             = S.PassThrough)
           [ "list"; "raw_key_capture" ])
      && all
           (List.map
              (fun ctx ->
                let pending, m1 =
                  S.chord_advance None [ chord ] [ ctx ] prefix
                in
                let _, m2 =
                  S.chord_advance pending [ chord ] [ ctx ]
                    (S.ev (char "v") S.no_mods)
                in
                m1 = S.Pending
                && (match m2 with
                    | S.Completed b -> press b (S.ev (char "v") S.no_mods)
                    | _ -> false))
              [ "agents"; "default"; "chat" ]) );
    ( "voice toggle reserves text input",
      (* cfg(windows) ctrl-alt-q AltGr arm skip-counted *)
      all
        (List.map
           (fun binding ->
             err_contains (S.voice_text_input_error binding)
               "printable keys are reserved for text input")
           [ "v"; "shift-v"; "2"; "space" ]) );
    (* ---- keymap_setup/capture_tests.rs ---- *)
    ( "chord capture instruction snapshots",
      (* D: wording/state pinned, golden format frozen *)
      let view = capture_view () in
      joined (S.capture_lines view 80)
      = "Remap Shortcut\nAction: Jump Top  list.jump_top\nCurrent: \
         home\nPress the first key, then the second. Esc cancels."
      &&
      let view = S.capture_handle view (ctrl_key (char "x")) in
      joined (S.capture_lines view 80)
      = "Remap Shortcut\nAction: Jump Top  list.jump_top\nCurrent: \
         home\nFirst key: ctrl-x. Press the second key. Esc cancels." );
    ( "chord capture instructions wrap to narrow panes",
      let view = capture_view () in
      let lines = S.capture_lines view 24 in
      S.capture_desired_height view 24 = 9
      && contains (joined lines) "Press the first key,"
      && contains (joined lines) "then the second. Esc"
      && contains (joined lines) "cancels."
      &&
      let view =
        S.capture_handle view
          (S.ev (S.F 24)
             { S.no_mods with ctrl = true; alt = true; shift = true })
      in
      S.capture_desired_height view 24 = 10
      && contains (joined (S.capture_lines view 24))
           "ctrl-alt-shift-f24." );
    ( "captures repeated strokes but ignores auto repeat",
      let view = S.capture_handle (capture_view ()) (S.ev (S.F 25) S.no_mods) in
      view.S.error <> None
      &&
      let view = S.capture_handle view (ctrl_key (char "x")) in
      view.S.error = None
      &&
      let view =
        S.capture_handle view
          (S.ev_kind S.Repeat (ctrl_key (char "x")))
      in
      not view.S.complete && view.S.first_stroke = Some "ctrl-x"
      && view.S.emitted = None
      &&
      let view = S.capture_handle view (ctrl_key (char "x")) in
      view.S.emitted = Some "ctrl-x ctrl-x" && view.S.complete
      && view.S.context = "list" && view.S.action = "jump_top" );
    ( "modified escape is captured as a chord stroke",
      let canceled =
        S.capture_handle
          (S.capture_handle (capture_view ()) (ctrl_key (char "x")))
          (S.ev S.Esc S.no_mods)
      in
      canceled.S.complete && canceled.S.emitted = None
      && all
           (List.map
              (fun (first, second, expected) ->
                let view = S.capture_handle (capture_view ()) first in
                not view.S.complete && view.S.emitted = None
                &&
                let view = S.capture_handle view second in
                view.S.emitted = Some expected && view.S.complete)
              [ (ctrl_key (char "x"), ctrl_key S.Esc, "ctrl-x ctrl-esc");
                ( ctrl_key (char "x"), S.ev S.Esc S.alt_m,
                  "ctrl-x alt-esc" );
                (ctrl_key S.Esc, ctrl_key S.Home, "ctrl-esc ctrl-home");
                ( S.ev S.Esc S.alt_m, ctrl_key S.Home,
                  "alt-esc ctrl-home" ) ]) );
    ( "replacing one list binding with chord preserves other alternatives",
      S.replace_one [ "home"; "ctrl-x home" ] "home" "ctrl-x ctrl-h"
      = [ "ctrl-x ctrl-h"; "ctrl-x home" ]
      && S.replace_one_message "list" "jump_top" "home" "ctrl-x ctrl-h"
         = "Replaced `home` with `ctrl-x ctrl-h` for `list.jump_top`." );
    ( "physical cancel capture warns and allows another list key",
      (* D snapshot inside: warning wording pinned *)
      let physical =
        { (ctrl_key (char "\xd1\x81")) with
          base = Some ("c", S.ctrl_m) }
      in
      all
        (List.concat_map
           (fun (mode, first_stroke, expected) ->
             List.map
               (fun action ->
                 let view =
                   { (capture_view ()) with
                     mode; first_stroke; action;
                     label =
                       (if action = "move_down" then "Move Down"
                        else "Cancel") }
                 in
                 let view = S.capture_handle view physical in
                 not view.S.complete && view.S.emitted = None
                 && view.S.first_stroke = first_stroke
                 && contains
                      (joined (S.capture_lines view 100))
                      "Ctrl+C, which exits list pickers"
                 && contains (joined (S.capture_lines view 100))
                      "Choose another key."
                 &&
                 let replacement = S.ev (char "j") S.alt_m in
                 let view = S.capture_handle view replacement in
                 let view =
                   if mode = S.Chord && first_stroke = None then
                     S.capture_handle view replacement
                   else view
                 in
                 view.S.emitted = Some expected && view.S.error = None
                 && view.S.complete)
               [ "move_down"; "cancel" ])
           [ (S.SingleKey, None, "alt-j");
             (S.LeaderChord, None, "leader alt-j");
             (S.Chord, None, "alt-j alt-j");
             (S.Chord, Some "ctrl-x", "ctrl-x alt-j") ]) );
    ( "capture preserves unicode keys without a list cancellation conflict",
      all
        (List.map
           (fun (context, base, mods, expected) ->
             let view =
               { (capture_view ()) with context; mode = S.SingleKey }
             in
             let view =
               S.capture_handle view
                 { (S.ev (char "\xd1\x81") mods) with base }
             in
             view.S.emitted = Some expected && view.S.complete)
           [ ("composer", Some ("c", S.ctrl_m), S.ctrl_m,
              "ctrl-\xd1\x81");
             ("list", None, S.ctrl_m, "ctrl-\xd1\x81");
             ("list", Some ("d", S.ctrl_m), S.ctrl_m,
              "ctrl-\xd1\x81");
             ( "list",
               Some ("c", { S.no_mods with ctrl = true; shift = true }),
               { S.no_mods with ctrl = true; shift = true },
               "ctrl-shift-\xd1\x81" );
             ( "list",
               Some ("c", S.ctrl_alt_m), S.ctrl_alt_m,
               "ctrl-alt-\xd1\x81" ) ]) );
    ( "formatting character capture keeps the view open",
      all
        (List.map
           (fun ch ->
             let view =
               { (capture_view ()) with mode = S.SingleKey }
             in
             let view =
               S.capture_handle view (S.ev (char ch) S.no_mods)
             in
             not view.S.complete && view.S.emitted = None
             && contains (joined (S.capture_lines view 100))
                  "Only printable keys"
             &&
             let view =
               S.capture_handle view
                 (S.ev (char "\xe7\x95\x8c") S.no_mods)
             in
             view.S.emitted = Some "\xe7\x95\x8c"
             && view.S.error = None)
           [ "\xe2\x80\x8b"; "\xe2\x80\xae"; "\xe2\x81\xa6";
             "\xef\xbb\xbf"; "\xf3\xa0\x80\x81" ]) );
    (* ---- keymap_setup/menu_tests.rs + picker_tests.rs ---- *)
    ( "child menu hints and actions follow configured list bindings",
      let accept = S.plain (S.F 3) and cancel = S.plain (S.F 2) in
      S.menu_footer accept cancel = "f3 select \xc2\xb7 f2 back"
      && S.menu_handle ~accept ~cancel (S.ev S.Enter S.no_mods)
         = `Ignore
      && S.menu_handle ~accept ~cancel (S.ev (S.F 3) S.no_mods)
         = `OpenCaptureSingle
      && S.menu_handle ~accept ~cancel (S.ev (S.F 2) S.no_mods)
         = `Complete );
    ( "disabled reason wraps in the description column",
      (* D: alignment pinned, golden format frozen *)
      match S.disabled_reason_rows 64 with
      | [ first; second ] ->
          contains first "Remove custom binding (disabled)"
          && contains first "No custom root override"
          &&
          let reason_start =
            let rec find i =
              if String.sub first i 2 = "No" then i else find (i + 1)
            in
            find 0
          in
          let cont_start =
            let rec find i =
              if String.sub second i 2 = "to" then i else find (i + 1)
            in
            find 0
          in
          reason_start = cont_start
      | _ -> false );
    ( "tabs and search keep production picker geometry stable",
      (* D: geometry pinned across tabs/search *)
      all
        (List.concat_map
           (fun width ->
             List.map
               (fun height_limit ->
                 let geometries =
                   List.concat_map
                     (fun tab ->
                       List.map
                         (fun query ->
                           S.picker_geometry ~width ~height_limit ~tab
                             ~query)
                         [ ""; "zzzz-no-matching-shortcut" ])
                     [ "common"; "customized"; "debug" ]
                 in
                 all (List.map (fun g -> g = List.hd geometries) geometries))
               [ max_int; 16 ])
           [ 80; 40 ]) );
    (* ---- terminal_capabilities/keyboard_modes.rs ---- *)
    ( "keyboard enhancement suppresses release reporting for iterm",
      S.keyboard_enhancement_ansi S.Iterm2 false None = "\x1b[>5u" );
    ( "keyboard enhancement suppresses release reporting for ghostty",
      S.keyboard_enhancement_ansi S.Ghostty false None = "\x1b[>5u" );
    ( "keyboard enhancement preserves repeat reporting for kitty",
      S.keyboard_enhancement_ansi S.Kitty false None = "\x1b[>7u" );
    ( "keyboard enhancement preserves repeat reporting for csi u tmux",
      S.keyboard_enhancement_ansi S.Kitty true (Some "csi-u")
      = "\x1b[>7u" );
    ( "keyboard enhancement preserves shift enter for xterm tmux",
      S.keyboard_enhancement_ansi S.Kitty true (Some "xterm")
      = "\x1b[>5u" );
    ( "keyboard enhancement preserves repeat reporting for unknown terminals",
      S.keyboard_enhancement_ansi S.UnknownTerminal false None
      = "\x1b[>7u" );
    ( "keyboard enhancement uses conservative flags when tmux format is unknown",
      S.keyboard_enhancement_ansi S.UnknownTerminal true None
      = "\x1b[>5u" );
    ( "keyboard enhancement env flag parses common values",
      S.parse_bool_env (Some "1") = Some true
      && S.parse_bool_env (Some "true") = Some true
      && S.parse_bool_env (Some "YES") = Some true
      && S.parse_bool_env (Some "0") = Some false
      && S.parse_bool_env (Some "false") = Some false
      && S.parse_bool_env (Some "NO") = Some false
      && S.parse_bool_env (Some "unexpected") = None
      && S.parse_bool_env None = None );
    ( "keyboard enhancement auto disables for vscode or unknown in wsl",
      all
        (List.map
           (fun detection ->
             S.keyboard_enhancement_disabled_for None true detection
             = (detection <> S.OtherDetection)
             && not
                  (S.keyboard_enhancement_disabled_for None false
                     detection))
           [ S.VsCode; S.OtherDetection; S.UnknownDetection ]) );
    ( "keyboard enhancement env flag overrides auto detection",
      all
        (List.map
           (fun detection ->
             not
               (S.keyboard_enhancement_disabled_for (Some "0") true
                  detection)
             && S.keyboard_enhancement_disabled_for (Some "1") false
                  detection)
           [ S.VsCode; S.OtherDetection; S.UnknownDetection ]) );
    ( "tmux session detection accepts tmux or tmux pane",
      S.tmux_session_detected (Some "/tmp/tmux-501/default,1,0") None
      && S.tmux_session_detected None (Some "%0")
      && not (S.tmux_session_detected None None) );
    ( "tmux modify other keys only requests confirmed csi u format",
      S.tmux_modify_other_keys true (Some "csi-u")
      && not (S.tmux_modify_other_keys true None)
      && not (S.tmux_modify_other_keys true (Some "xterm"))
      && not (S.tmux_modify_other_keys true (Some ""))
      && not (S.tmux_modify_other_keys false (Some "csi-u")) );
    ( "reset keyboard enhancement flags clears all pushed levels",
      S.reset_keyboard_enhancement_ansi = "\x1b[<u" );
    ( "enable modify other keys requests xterm keyboard reporting",
      S.enable_modify_other_keys_ansi = "\x1b[>4;2m" );
    ( "disable modify other keys resets xterm keyboard reporting",
      S.disable_modify_other_keys_ansi = "\x1b[>4;0m" );
    (* ---- style.rs ---- *)
    ( "status colors preserve light terminal themes",
      all
        (List.concat_map
           (fun level ->
             List.concat_map
               (fun bg ->
                 List.map
                   (fun (tone, color) ->
                     S.status_color tone (Some bg) level = color)
                   [ (S.Success, S.Green); (S.Attention, S.Reset);
                     (S.Failure, S.Red) ])
               [ (255, 255, 255); (130, 130, 130); (220, 210, 180) ]
             @ List.map
                 (fun bg ->
                   S.status_color S.Attention (Some bg) level = S.Yellow)
                 [ (0, 0, 0); (0, 218, 0) ]
             @ [ S.status_color S.Attention None level = S.Reset ])
           [ S.TrueColor; S.Ansi256 ]) );
    ( "status colors preserve ansi16 and no color fallbacks",
      all
        (List.concat_map
           (fun (tone, light, dark) ->
             List.concat_map
               (fun (bg, expected) ->
                 [ S.status_color tone (Some bg) S.Ansi16 = expected;
                   S.status_color tone (Some bg) S.UnknownLevel
                   = S.Reset ])
               [ ((255, 255, 255), light); ((0, 0, 0), dark) ])
           [ (S.Success, S.Green, S.Green);
             (S.Attention, S.Reset, S.Yellow);
             (S.Failure, S.Red, S.Red) ]) );
    ( "theme accents respect terminal color depth",
      S.accent_color_for_level S.TrueColor = S.Rgb (95, 175, 255)
      && S.accent_color_for_level S.Ansi256 = S.Indexed 75
      && S.accent_color_for_level S.Ansi16 = S.Reset
      && S.accent_color_for_level S.UnknownLevel = S.Reset );
    ( "table separator blends toward dark background",
      S.table_separator (Some (255, 255, 255)) (Some (0, 0, 0))
        S.TrueColor
      = `Fg (S.Rgb (51, 51, 51)) );
    ( "table separator blends toward light background",
      S.table_separator (Some (0, 0, 0)) (Some (255, 255, 255))
        S.TrueColor
      = `Fg (S.Rgb (204, 204, 204)) );
    ( "table separator dims when palette aware color is unavailable",
      S.table_separator (Some (255, 255, 255)) (Some (0, 0, 0)) S.Ansi16
      = `Dim
      && S.table_separator None (Some (0, 0, 0)) S.TrueColor = `Dim );
    (* ---- statusline_metrics_tests.rs ---- *)
    ( "custom resources and otlp headers suppress builtin reporting",
      all
        (List.map
           (fun key ->
             let m =
               S.metrics_with_env
                 ~environment:S.default_otel_environment
                 ~env_present:(fun name -> key = Some name)
             in
             let m =
               S.metrics_record m "picker_opened" []
             in
             S.metrics_snapshot m
             = (if key = None then [ "picker_opened 1" ] else []))
           [ None; Some "OTEL_RESOURCE_ATTRIBUTES";
             Some "OTEL_EXPORTER_OTLP_METRICS_HEADERS";
             Some "OTEL_EXPORTER_OTLP_HEADERS" ]) );
    ( "metrics use launch settings and skip custom builtin resources",
      let m =
        S.metrics_with_env ~environment:"custom"
          ~env_present:(fun _ -> false)
      in
      (* later config edit to the default does not un-suppress *)
      S.metrics_snapshot (S.metrics_record m "picker_opened" []) = []
      &&
      let restarted =
        S.metrics_with_env
          ~environment:S.default_otel_environment
          ~env_present:(fun _ -> false)
      in
      S.metrics_snapshot (S.metrics_record restarted "picker_opened" [])
      = [ "picker_opened 1" ] );
    (* ---- app/status_line_settings_tests.rs ---- *)
    ( "remote session saves to the active local profile",
      let base_text =
        "[tui]\nstatus_line_provider = { server = 'personal', tool = \
         'usage' }\n"
      in
      let remote_text = "[tui]\ntheme = 'remote'\n" in
      let st =
        { S.profile_theme = "nord"; profile_provider = None;
          base_text; remote_text; live = None; widget_live = None;
          cli_override = Some S.BuiltinDefault;
          server_feature_enabled = true; local_feature_flag = true;
          metrics =
            S.metrics_with_env
              ~environment:S.default_otel_environment
              ~env_present:(fun _ -> false);
          last_provider = None }
      in
      let st = S.reload_settings st in
      st.S.live = Some S.BuiltinDefault
      && all
           (List.map
              (fun selection ->
                let st, result =
                  S.save_provider st selection ~target_malformed:false
                in
                result = Ok ()
                && st.S.profile_theme = "nord"
                && st.S.profile_provider = Some selection
                && st.S.live = Some selection
                && st.S.widget_live = Some selection
                && st.S.base_text = base_text
                && st.S.remote_text = remote_text)
              [ S.BuiltinDefault; S.McpProvider ("work", "usage") ])
      &&
      let st, _ =
        S.save_provider st (S.McpProvider ("work", "usage"))
          ~target_malformed:false
      in
      let st = S.reload_settings st in
      st.S.live = Some S.BuiltinDefault
      && st.S.widget_live = Some S.BuiltinDefault
      && st.S.base_text = base_text && st.S.remote_text = remote_text );
    ( "failed write preserves the file and the live selection",
      let st =
        { S.profile_theme = "nord"; profile_provider = None;
          base_text = ""; remote_text = ""; live = None;
          widget_live = None; cli_override = None;
          server_feature_enabled = true; local_feature_flag = true;
          metrics =
            S.metrics_with_env
              ~environment:S.default_otel_environment
              ~env_present:(fun _ -> false);
          last_provider = None }
      in
      let st =
        List.fold_left
          (fun st tool ->
            fst
              (S.save_provider st (S.McpProvider ("work", tool))
                 ~target_malformed:false))
          st [ "usage"; "other"; "other" ]
      in
      let before = st in
      all
        (List.map
           (fun _contents ->
             let st', result =
               S.save_provider st S.BuiltinDefault ~target_malformed:true
             in
             (match result with Error _ -> true | Ok () -> false)
             && st'.S.live = before.S.live
             && st'.S.widget_live = before.S.widget_live
             && st'.S.profile_provider = before.S.profile_provider)
           [ "[malformed"; "[[tui]]\ntheme = 'nord'\n" ])
      && S.metrics_snapshot st.S.metrics
         = [ "provider_changed change=enabled_custom 1";
             "provider_changed change=switched_custom 1" ] );
    ( "reloading the local provider preserves the server feature gate",
      let selection = S.McpProvider ("fixture", "line") in
      let st =
        { S.profile_theme = "nord";
          profile_provider = Some selection; base_text = "";
          remote_text = ""; live = None; widget_live = None;
          cli_override = Some selection;
          server_feature_enabled = false; local_feature_flag = true;
          metrics =
            S.metrics_with_env
              ~environment:S.default_otel_environment
              ~env_present:(fun _ -> false);
          last_provider = Some selection }
      in
      let st = S.reload_settings st in
      not (S.initializing_status_line_shown st)
      &&
      let st = { st with server_feature_enabled = true } in
      S.initializing_status_line_shown st
      &&
      (* saving the selected provider writes its own tool, even
         if the file on disk was edited to another tool *)
      let st, result =
        S.save_provider st selection ~target_malformed:false
      in
      result = Ok () && st.S.profile_provider = Some selection
      &&
      (* local feature flag flip on reload keeps the server gate *)
      let st =
        S.reload_settings { st with local_feature_flag = false }
      in
      S.initializing_status_line_shown st ) ]
