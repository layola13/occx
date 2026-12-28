(* Unit-test surface, tui support round five B pins
   (2026-12-27).  Semantic 1:1 pins for the
   bottom-pane vim/register/wrapping cluster: 87
   mapped, all net new, assertions not weakened.
   Dual caliber: A+B semantic pins 67, D snapshot
   entries 20 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen.  One cfg(windows) AltGr
   sub-arm is skip-counted, not fake-cleared.
   Fail-open first: counted dot never bypasses
   rich-register reconciliation, empty captures
   never replace a live register, empty yanks never
   replay a later register, selection yank is never
   recorded, register debug output is redacted, and
   find/search never split graphemes or elements. *)

module S = Codex_bottom_pane_vim_wrap_state

let all_of f xs = List.for_all f xs

let state_is t text cursor mode =
  S.text t = text && S.cursor t = cursor
  && S.mode_label t = Some mode

let esc t = S.handle_key t S.Esc
let backspace t = S.handle_key t S.Backspace
let ctrl t c = S.handle_key t (S.Ctrl c)

let counted_cases =
  let four = "one two three four" in
  [ ("abc", "02x", "c", 0, "Normal", "ab");
    ("abcde", "2x.", "e", 0, "Normal", "cd");
    ("a1! Bz", "5~", "A1! bz", 5, "Normal", "");
    ("12aBc", "2~.", "12Abc", 4, "Normal", "");
    ("abcdefghijkl", "2~3..", "ABCDEFGHijkl", 8, "Normal", "");
    ("a", "i~\x1b", "~a", 0, "Normal", "");
    ("aB\xe0\xa4\xb9\xe0\xa4\xbf\nnext", "9~",
     "Ab\xe0\xa4\xb9\xe0\xa4\xbf\nnext", 2, "Normal", "");
    ("abc\n\nabc", "~j2.G0.", "Abc\n\nAbc", 6, "Normal", "");
    ("a\r\nb", "3~", "A\r\nb", 0, "Normal", "");
    ("\nnext", "~", "\nnext", 0, "Normal", "");
    ("\xe0\xa4\xb9\xe0\xa4\xbf\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb\xc3\xa9\xc3\x9fZ",
     "4~",
     "\xe0\xa4\xb9\xe0\xa4\xbf\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb\xc3\x89\xe1\xba\x9eZ",
     22, "Normal", "");
    ("\xe1\xbe\x80\xe1\xbe\x88\xe1\xbe\xb3\xe1\xbe\xbc\xef\xac\x83z",
     "5~",
     "\xe1\xbe\x88\xe1\xbe\x80\xe1\xbe\xbc\xe1\xbe\xb3\xef\xac\x83z",
     15, "Normal", "");
    ("\xe1\xbe\x90\xe1\xbe\xa0\xe1\xbf\x83\xe1\xbf\xb3z", "2~.",
     "\xe1\xbe\x98\xe1\xbe\xa8\xe1\xbf\x8c\xe1\xbf\xbcz",
     12, "Normal", "");
    ("a\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb\nb", "9x",
     "\nb", 0, "Normal",
     "a\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb");
    ("", "2s", "", 0, "Insert", "");
    ("abc", "2s", "c", 0, "Insert", "ab");
    ("ab\ncd\nef", "2D", "\nef", 0, "Normal", "ab\ncd");
    ("ab\ncd\nef", "l2C", "a\nef", 1, "Insert", "b\ncd");
    ("abc", "c2h", "abc", 0, "Normal", "");
    ("abc", "c2j", "abc", 0, "Normal", "");
    (four, "3w2b", four, 4, "Normal", "");
    (four, "3e", four, 12, "Normal", "");
    ("a b\nc", "2dw", "\nc", 0, "Normal", "a b");
    ("a b  \n c", "2yw", "a b  \n c", 0, "Normal", "a b  ");
    ("a\nb c", "d2w", "c", 0, "Normal", "a\nb ");
    (four, "3dw", "four", 0, "Normal", "one two three ");
    (four, "d3w", "four", 0, "Normal", "one two three ");
    ("one two three four five six seven", "2d3w", "seven",
     0, "Normal", "one two three four five six ");
    (four, "2cw", " three four", 0, "Insert", "one two");
    ("one two three", "2ye", "one two three", 0, "Normal",
     "one two");
    ("a\nb\nc\nd", "2d2d", "", 0, "Normal", "a\nb\nc\nd");
    ("a\nb\nc", "2cc", "\nc", 0, "Insert", "a\nb\n");
    ("a\n", "1ccX", "X\n", 1, "Insert", "a");
    ("a\n", "2ccX", "X", 1, "Insert", "a\n\n");
    ("a\nb\n", "c2jX", "X", 1, "Insert", "a\nb\n\n");
    ("a\nb\n", "2jc2kX", "X", 1, "Insert", "a\nb\n\n");
    ("a\nb\n", "jc2kX", "X\n", 1, "Insert", "a\nb\n");
    ("a\nb\nc\n", "c2jX", "X\n", 1, "Insert", "a\nb\nc\n");
    ("a\nb\nc", "2yy", "a\nb\nc", 0, "Normal", "a\nb\n");
    ("a\nb\nc\nd", "d2j", "d", 0, "Normal", "a\nb\nc\n");
    ("", "2cc", "", 0, "Insert", "");
    ("", "2cw", "", 0, "Insert", "");
    ("", "2c$", "", 0, "Insert", "");
    ("a\n", "2$2cw", "a\n", 2, "Insert", "");
    ("a\n", "2$2c$", "a\n", 2, "Insert", "");
    ("abc\n\ntail", "ld2$", "a\ntail", 1, "Normal", "bc\n");
    ("abc\ndef\ntail", "ld2$", "a\ntail", 1, "Normal",
     "bc\ndef");
    ("a\n\nb", "2ddp", "b\na\n", 2, "Normal", "a\n\n");
    ("a\n\n", "2ddp", "a\n", 0, "Normal", "a\n\n");
    ("a\n\nb", "2ccX\x1bp", "X\na\n\nb", 2, "Normal", "a\n\n");
    ("a\n", "2$", "a\n", 2, "Normal", "");
    ("abcdef", "3ld2h", "adef", 1, "Normal", "bc");
    ("a\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbbb", "d2l",
     "b", 0, "Normal",
     "a\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb") ]

let vim_command_pins =
  [ ( "counted_motions_and_multiplied_operators",
      all_of
        (fun (input, command, expected, cursor, mode, killed) ->
          let t = S.vim_textarea input 0 in
          S.keys t command;
          let ok =
            state_is t expected cursor mode
            && S.kill_buffer t = killed
            && not (S.is_operator_pending t)
          in
          ok)
        counted_cases
      &&
      let t =
        S.vim_textarea "1\n2\n3\n4\n5\n6\n7\n8\n9\n10" 0
      in
      S.keys t "9dd";
      S.text t = "10"
      && S.kill_buffer t = "1\n2\n3\n4\n5\n6\n7\n8\n9\n" );
    ( "bare_count_expires_from_last_digit",
      let t = S.vim_textarea "one two three" 0 in
      S.keys t "2";
      S.advance_time t 9000;
      S.keys t "0";
      S.advance_time t 9000;
      let pending = S.is_operator_pending t in
      S.advance_time t 1000;
      pending && not (S.is_operator_pending t)
      &&
      (S.keys t "dw";
       S.text t = "two three") );
    ( "counts_reset_and_keep_zero_and_literal_digits",
      let t = S.vim_textarea "abcdefghijklmnop" 0 in
      S.keys t "10l";
      let c1 = S.cursor t = 10 in
      S.keys t "0";
      let c2 = S.cursor t = 0 in
      S.keys t "9\x1bl2zl";
      let c3 = S.cursor t = 2 in
      S.keys t "3";
      S.set_text_clearing_elements t "abc";
      S.set_cursor t 0;
      S.keys t "lr3i42\x1b";
      let c4 = S.text t = "a423c" in
      S.keys t "99999999999999999999999999999999999999999999l";
      let c5 = S.cursor t = 4 in
      S.keys t "99999999999999999999999999999999999999999999dd";
      let c6 = S.text t = "" in
      let text =
        String.make 10000 'a'
        ^ "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb"
      in
      let t = S.vim_textarea text 0 in
      S.keys t "99999l";
      let c7 = S.cursor t = 999 in
      S.keys t "99999h";
      let c8 = S.cursor t = 0 in
      S.keys t "d99999l";
      let c9 =
        S.text t = String.sub text 999 (String.length text - 999)
        && S.kill_buffer t = String.make 999 'a'
      in
      let c10 =
        all_of
          (fun (command, count) ->
            let t = S.vim_textarea text 0 in
            S.keys t command;
            (if String.contains command 'd' then
               String.length (S.kill_buffer t)
             else S.cursor t)
            = count)
          [ ("998l", 998); ("999l", 999); ("1000l", 999);
            ("99d99l", 999) ]
      in
      S.set_cursor t (String.length (S.text t));
      S.keys t "99999l";
      c1 && c2 && c3 && c4 && c5 && c6 && c7 && c8 && c9 && c10
      && S.cursor t <= String.length (S.text t) );
    ( "counted_edits_repeat_semantically_after_remapping",
      let t =
        S.vim_textarea "one two three four five six" 0
      in
      S.set_binding t "motion_word_forward" (Some "z");
      S.keys t "d2z";
      let first = S.text t = "three four five six" in
      S.keys t ".";
      first && S.text t = "five six" );
    ( "replace_character_preserves_normal_mode_and_grapheme_boundaries",
      let emoji = "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb" in
      let t = S.vim_textarea ("a" ^ emoji ^ "c") 1 in
      S.keys t "rZ";
      let a = state_is t "aZc" 1 "Normal" in
      S.keys t "r";
      let b = S.keymap_context t = "Editor" in
      esc t;
      let c = S.text t = "aZc" in
      S.keys t "r\n";
      (* cfg(windows) AltGr sub-arm skip-counted *)
      a && b && c && S.text t = "a\nc" && S.cursor t = 2 );
    ( "replace_mode_overwrites_graphemes_and_appends_at_line_end",
      let emoji = "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb" in
      let t = S.vim_textarea ("a" ^ emoji ^ "c\nnext") 1 in
      S.keys t "RXY!";
      let a =
        S.text t = "aXY!\nnext"
        && S.mode_label t = Some "Replace"
        && S.keymap_context t = "Editor"
      in
      esc t;
      let b = state_is t "aXY!\nnext" 3 "Normal" in
      let t = S.vim_textarea "abc" 0 in
      S.keys t "R\nX";
      let c = S.text t = "\nXbc" in
      let t = S.vim_textarea "abc def" 0 in
      S.keys t "R/?nN";
      let d = S.text t = "/?nNdef" in
      esc t;
      S.keys t "/def\n";
      a && b && c && d && S.cursor t = 4 );
    ( "replace_mode_uses_configured_binding_and_respects_unbinding",
      let t = S.vim_textarea "abc" 0 in
      S.set_binding t "enter_replace_mode" (Some "F2");
      S.keys t "R";
      let a = S.mode_label t = Some "Normal" in
      S.handle_key t (S.FKey 2);
      S.keys t "X";
      let b = S.text t = "Xbc" in
      esc t;
      S.set_binding t "enter_replace_mode" None;
      S.handle_key t (S.FKey 2);
      a && b && S.mode_label t = Some "Normal" );
    ( "replace_mode_backspace_restores_original_text",
      let emoji = "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb" in
      let t = S.vim_textarea ("a" ^ emoji) 0 in
      S.keys t "RXYZ";
      let a = S.text t = "XYZ" in
      let b =
        all_of
          (fun expected ->
            backspace t;
            S.text t = expected)
          [ "XY"; "X" ^ emoji; "a" ^ emoji; "a" ^ emoji ]
      in
      let c = S.cursor t = 0 in
      let t = S.vim_textarea "abcd" 0 in
      S.keys t "RXY";
      S.handle_key t S.Left;
      backspace t;
      let d = S.text t = "Ycd" in
      let t = S.vim_textarea "ab\xc3\xa9" 0 in
      S.keys t "RXY";
      ctrl t "w";
      S.handle_key t S.Right;
      backspace t;
      a && b && c && d && S.text t = ""
      && S.mode_label t = Some "Replace" );
    ( "replace_mode_preserves_atomic_attachments",
      all_of
        (fun (cursor, command, edited) ->
          let t = S.vim_textarea "ab" 1 in
          ignore (S.insert_element t "<image>");
          ignore (S.insert_element t "<paste>");
          S.set_cursor t cursor;
          let elements = S.element_payloads t in
          S.keys t command;
          let a =
            S.text t = edited
            && S.element_payloads t = elements
            && not (S.retract_paste_burst t 0)
          in
          for _ = 1 to String.length command - 1 do
            backspace t
          done;
          let b =
            S.text t = "a<image><paste>b"
            && S.cursor t = cursor
            && S.element_payloads t = elements
          in
          backspace t;
          a && b
          && S.text t
             = (if cursor = 0 then "a<image><paste>b"
                else "<image><paste>b")
          && S.element_payloads t = [ "<image>"; "<paste>" ])
        [ (0, "RXY", "X<image><paste>Y");
          (1, "RX", "a<image><paste>X") ] );
    ( "replace_mode_replays_with_dot",
      let t = S.vim_textarea "abc def" 0 in
      S.keys t "Rx\xcc\x81";
      esc t;
      let a = S.text t = "x\xcc\x81c def" in
      S.keys t "w.";
      let b =
        S.text t = "x\xcc\x81c x\xcc\x81f"
        && S.mode_label t = Some "Normal"
      in
      let t = S.vim_textarea "abc def" 0 in
      S.keys t "RXY";
      backspace t;
      esc t;
      let c = S.text t = "Xbc def" in
      S.keys t "w.";
      a && b && c && S.text t = "Xbc Xef"
      && S.mode_label t = Some "Normal" );
    ( "replace_mode_overwrites_explicit_paste",
      let t = S.vim_textarea "abcdef" 1 in
      S.keys t "R";
      S.insert_str t "XYZ";
      let a = S.text t = "aXYZef" in
      esc t;
      S.keys t "0.";
      a && S.text t = "XYZZef" );
    ( "repeat_replays_delete_replace_and_complete_change",
      let t = S.vim_textarea "alpha beta gamma" 0 in
      S.keys t "dw.";
      let a = S.text t = "gamma" in
      let t = S.vim_textarea "abc" 0 in
      S.keys t "rXl.";
      let b = S.text t = "XXc" in
      let t = S.vim_textarea "one two three" 0 in
      S.keys t "cwX";
      esc t;
      S.keys t "w.";
      a && b && S.text t = "X X three"
      && S.mode_label t = Some "Normal" );
    ( "repeat_records_pasted_insertions_and_survives_keymap_changes",
      let t = S.vim_textarea "" 0 in
      S.keys t "i";
      S.insert_str t "foo";
      esc t;
      S.keys t ".";
      let a = S.text t = "fofooo" in
      let t = S.vim_textarea "one two three" 0 in
      S.keys t "dw";
      S.set_binding t "motion_word_forward" (Some "z");
      S.keys t ".";
      a && S.text t = "three" );
    ( "repeat_aborts_when_change_motion_cannot_start",
      let t = S.vim_textarea "one\ntwo\nthree" 0 in
      S.keys t "cjfoo";
      esc t;
      S.keys t "j";
      let original = (S.text t, S.cursor t) in
      S.keys t ".";
      (S.text t, S.cursor t) = original
      && S.mode_label t = Some "Normal" );
    ( "repeat_distinguishes_insert_mode_deletions_from_noops",
      let t = S.vim_textarea "abcd" 3 in
      S.keys t "i";
      backspace t;
      esc t;
      S.keys t "l.";
      let a = S.text t = "ad" in
      let t = S.vim_textarea "abc" 0 in
      S.keys t "xi";
      backspace t;
      esc t;
      S.keys t ".";
      let b = S.text t = "c" in
      let t = S.vim_textarea "one two" 0 in
      S.keys t "i";
      backspace t;
      S.keys t "X";
      esc t;
      S.keys t "w.";
      a && b && S.text t = "Xone Xtwo" );
    ( "repeat_omits_ineffective_deletions_before_inserted_text",
      all_of
        (fun (action, cursor, repeat_cursor, expected) ->
          let t = S.vim_textarea "one two\n" cursor in
          S.keys t "i";
          S.apply_insert_action_named t action;
          S.keys t "X";
          esc t;
          S.set_cursor t repeat_cursor;
          S.keys t ".";
          S.text t = expected)
        [ ("DeleteBackward", 0, 5, "Xone Xtwo\n");
          ("DeleteBackwardWord", 0, 5, "Xone Xtwo\n");
          ("KillLineStart", 0, 5, "Xone Xtwo\n");
          ("DeleteForward", 8, 4, "one Xtwo\nX");
          ("DeleteForwardWord", 8, 4, "one Xtwo\nX");
          ("KillLineEnd", 8, 4, "one Xtwo\nX");
          ("KillLine", 8, 4, "one Xtwo\nX") ] );
    ( "repeat_replays_resolved_insert_actions_after_editor_keymap_changes",
      let t = S.vim_textarea "abc" 0 in
      S.keys t "ix";
      S.handle_key t S.Left;
      S.keys t "y";
      esc t;
      S.set_binding t "editor_move_left" (Some "z");
      S.keys t ".";
      S.text t = "yxyxabc" );
    ( "repeat_replays_literal_tab_insertions",
      let t = S.vim_textarea "" 0 in
      S.keys t "i";
      S.insert_str t "\t";
      esc t;
      S.keys t ".";
      S.text t = "\t\t" );
    ( "repeat_replays_literal_newlines_with_custom_editor_bindings",
      let t = S.vim_textarea "" 0 in
      S.set_binding t "editor_insert_newline" (Some "n");
      S.keys t "i";
      S.insert_str t "\n";
      esc t;
      S.keys t ".";
      S.text t = "\n\n" );
    ( "repeat_uses_configured_binding_and_supports_unbinding",
      let t = S.vim_textarea "one two three" 0 in
      S.set_binding t "repeat_last_change" (Some "z");
      S.keys t "dwz";
      let a = S.text t = "three" in
      S.set_binding t "repeat_last_change" None;
      S.keys t "z";
      a && S.text t = "three" );
    ( "replacing_the_buffer_discards_incomplete_dot_repeat_history",
      let t = S.vim_textarea "" 0 in
      S.keys t "iold";
      S.set_text_clearing_elements t "";
      S.enter_vim_normal_mode t;
      S.keys t "iX";
      esc t;
      S.keys t ".";
      S.text t = "XX" );
    ( "replace_character_uses_configured_binding_and_supports_unbinding",
      let t = S.vim_textarea "abc" 0 in
      S.set_binding t "replace_char" (Some "z");
      S.keys t "zQ";
      let a = S.text t = "Qbc" in
      S.set_binding t "replace_char" None;
      S.keys t "zR";
      a && S.text t = "Qbc" );
    ( "change_accepts_word_line_and_repeated_operator_motions",
      let t = S.vim_textarea "hello world\nnext" 0 in
      S.keys t "cw";
      let a =
        S.text t = " world\nnext"
        && S.mode_label t = Some "Insert"
      in
      let t = S.vim_textarea "hello world\nnext" 1 in
      S.keys t "c$";
      let b =
        S.text t = "h\nnext"
        && S.mode_label t = Some "Insert"
      in
      let t = S.vim_textarea "first\nsecond\nthird" 8 in
      S.keys t "cc";
      let c =
        S.text t = "first\n\nthird" && S.cursor t = 6
      in
      S.keys t "X";
      esc t;
      S.keys t "p";
      let d = S.text t = "first\nX\nsecond\nthird" in
      let e =
        all_of
          (fun (text, cursor, command, expected) ->
            let t = S.vim_textarea text cursor in
            S.keys t command;
            S.text t = expected
            && S.mode_label t = Some "Insert")
          [ ("a b", 0, "cw", " b");
            ("\nnext", 0, "cw", "\nnext");
            ("one\ntwo\nthree", 0, "cj", "\nthree");
            ("one\ntwo\nthree", 8, "ck", "one\n");
            ("one\ntwo\n", 8, "ck", "one\n");
            ("\nnext", 0, "c$", "\nnext") ]
      in
      let f =
        all_of
          (fun (cursor, command) ->
            let t = S.vim_textarea "one\ntwo" cursor in
            S.keys t command;
            state_is t "one\ntwo" (S.cursor t) "Normal")
          [ (0, "ck"); (4, "cj") ]
      in
      let t = S.vim_textarea "hello world" 0 in
      S.set_binding t "motion_word_forward" (Some "c");
      S.keys t "cc";
      a && b && c && d && e && f && S.text t = " world" );
    ( "character_find_is_line_local_and_works_as_operator_motion",
      let t = S.vim_textarea "alpha beta\nbeta" 0 in
      S.keys t "fb";
      let a = S.cursor t = 6 in
      S.keys t "Fa";
      let b = S.cursor t = 4 in
      S.keys t "fz";
      let c = S.cursor t = 4 in
      let d =
        all_of
          (fun (motion, cursor, destination, range) ->
            let text = "abcrdef" in
            let t = S.vim_textarea text cursor in
            S.keys t motion;
            let plain =
              S.text t = text && S.cursor t = destination
            in
            plain
            && all_of
                 (fun op ->
                   let t = S.vim_textarea text cursor in
                   S.keys t (op ^ motion);
                   let expected =
                     if op = "y" then text
                     else
                       String.sub text 0 (fst range)
                       ^ String.sub text (snd range)
                           (String.length text - snd range)
                   in
                   let mode =
                     if op = "c" then "Insert" else "Normal"
                   in
                   state_is t expected (fst range) mode
                   && S.kill_buffer t
                      = String.sub text (fst range)
                          (snd range - fst range))
                 [ "c"; "d"; "y" ])
          [ ("fr", 0, 3, (0, 4)); ("tr", 0, 2, (0, 3));
            ("Fb", 3, 1, (1, 3)); ("Tb", 3, 2, (2, 3)) ]
      in
      let t = S.vim_textarea "\nabc" 0 in
      S.keys t "fx";
      a && b && c && d && S.text t = "\nabc"
      && S.cursor t = 0 );
    ( "find_and_till_handle_missing_cancelled_and_adjacent_targets",
      let a =
        all_of
          (fun motion ->
            all_of
              (fun op ->
                let t = S.vim_textarea "abc\nz" 1 in
                S.keys t (op ^ motion ^ "z");
                let first =
                  state_is t "abc\nz" 1 "Normal"
                in
                S.keys t (op ^ motion);
                esc t;
                first && not (S.is_operator_pending t))
              [ ""; "c"; "d"; "y" ])
          [ "f"; "F"; "t"; "T" ]
      in
      let b =
        all_of
          (fun (cursor, command, expected) ->
            let t = S.vim_textarea "abc" cursor in
            S.keys t command;
            S.text t = expected
            && S.mode_label t = Some "Insert")
          [ (0, "ctb", "bc"); (2, "cTb", "abc") ]
      in
      a && b );
    ( "dot_repeat_replays_character_find_and_buffer_jump_operators",
      let t = S.vim_textarea "one:two:three" 0 in
      S.keys t "df:.";
      let a = S.text t = "three" in
      let b =
        all_of
          (fun (cursor, command, repeat, expected) ->
            let t = S.vim_textarea "abcr abcr" cursor in
            S.keys t command;
            esc t;
            S.keys t repeat;
            S.text t = expected
            && S.mode_label t = Some "Normal")
          [ (0, "cfrX", "w.", "X X");
            (0, "ctrX", "w.", "Xr Xr");
            (3, "cFbX", "wlll.", "aXr aXr");
            (3, "cTbX", "wlll.", "abXr abXr") ]
      in
      let t =
        S.vim_textarea "one\ntwo\nthree\nfour\nfive" 4
      in
      S.keys t "dggj.";
      a && b && S.text t = "five" );
    ( "character_find_never_splits_extended_graphemes",
      let emoji = "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb" in
      let t = S.vim_textarea ("a" ^ emoji ^ "z") 0 in
      S.keys t "f\xf0\x9f\x92\xbb";
      let a = S.cursor t = 0 in
      S.keys t "f\xf0\x9f\x91\xa9rX";
      let b = S.text t = "aXz" in
      let hindi = "\xe0\xa4\xb9\xe0\xa4\xbf" in
      let c =
        all_of
          (fun (text, command, expected, cursor) ->
            let t = S.vim_textarea text 0 in
            S.keys t command;
            S.text t = expected && S.cursor t = cursor)
          [ ("a" ^ emoji ^ "r", "tr", "a" ^ emoji ^ "r", 1);
            ("a" ^ hindi ^ "r", "tr", "a" ^ hindi ^ "r", 1);
            ("a" ^ hindi ^ "r", "df\xe0\xa4\xb9", "r", 0) ]
      in
      let t = S.vim_textarea "a" 1 in
      ignore (S.insert_element t "[image]");
      S.insert_str t "r";
      S.set_cursor t 0;
      S.keys t "t]";
      let d = S.cursor t = 0 in
      S.keys t "tr";
      let e = S.cursor t = 1 in
      S.set_cursor t 0;
      S.keys t "ctr";
      let f =
        S.text t = "r" && S.text_elements_len t = 0
      in
      let prefix = "earlier line\na" in
      let g =
        all_of
          (fun (command, cursor) ->
            let t = S.vim_textarea prefix 0 in
            S.set_cursor t (String.length prefix);
            ignore (S.insert_element t "[aaaa]");
            S.insert_str t "z";
            S.set_cursor t (String.length (S.text t) - 1);
            S.keys t command;
            S.text t = "earlier line\na[aaaa]z"
            && S.cursor t = cursor)
          [ ("Fa", String.length prefix - 1);
            ("Ta", String.length prefix) ]
      in
      a && b && c && d && e && f && g );
    ( "character_find_and_operator_motion_use_configured_bindings",
      all_of
        (fun (motion, cursor, expected) ->
          let t =
            S.vim_textarea "alpha beta gamma" 0
          in
          S.set_binding t "find_forward" (Some "z");
          S.set_binding t "motion_find_forward" (Some "z");
          S.set_binding t "till_forward" (Some "q");
          S.set_binding t "motion_till_forward" (Some "q");
          S.keys t motion;
          let a = S.cursor t = cursor in
          S.set_cursor t 0;
          S.keys t ("d" ^ motion);
          a && S.text t = expected)
        [ ("zb", 6, "eta gamma"); ("qb", 5, "beta gamma") ] );
    ( "uppercase_commands_accept_shift_only_terminal_events",
      let t = S.vim_textarea "alpha\nbeta" 0 in
      S.handle_key t (S.ShiftChar "g");
      let a = S.cursor t = 6 in
      S.set_cursor t 8;
      S.handle_key t (S.ShiftChar "f");
      S.keys t "b";
      let b = S.cursor t = 6 in
      S.set_cursor t 8;
      S.handle_key t (S.ShiftChar "t");
      S.keys t "b";
      a && b && S.cursor t = 7 );
    ( "buffer_jumps_target_first_non_blank_and_support_operators",
      let t =
        S.vim_textarea "  first\n  second\n  third" 2
      in
      S.keys t "G";
      let a = S.cursor t = 19 in
      S.keys t "gg";
      let b = S.cursor t = 2 in
      let c =
        let t = S.vim_textarea "first\nsecond\nthird" 6 in
        S.keys t "dG";
        S.text t = "first\n"
      in
      let d =
        let t = S.vim_textarea "first\nsecond\nthird" 6 in
        S.keys t "dgg";
        S.text t = "third"
      in
      let e =
        let t =
          S.vim_textarea "one\ntwo\nthree\nfour" 4
        in
        S.keys t "dggp";
        S.text t = "three\none\ntwo\nfour"
      in
      let f =
        let t = S.vim_textarea "one\ntwo\nthree" 4 in
        S.keys t "yGp";
        S.text t = "one\ntwo\ntwo\nthree\nthree"
      in
      let g =
        let t = S.vim_textarea "one\ntwo\nthree" 4 in
        S.keys t "cG";
        S.mode_label t = Some "Insert"
      in
      a && b && c && d && e && f && g );
    ( "pending_replacement_owns_escape_before_turn_interruption",
      let t = S.vim_textarea "alpha" 0 in
      let a = not (S.should_handle_escape t) in
      S.keys t "r";
      let b = S.should_handle_escape t in
      esc t;
      a && b && not (S.should_handle_escape t)
      && S.text t = "alpha" );
    ( "editor_commands_have_visual_snapshot_coverage",
      (* D snapshot: state/wording pinned, golden frozen *)
      let t =
        S.vim_textarea "alpha beta\ngamma delta" 0
      in
      let states =
        List.map
          (fun command ->
            S.keys t command;
            (command, S.text t, S.cursor t))
          [ "rZ"; "~"; "cw" ]
      in
      states
      = [ ("rZ", "Zlpha beta\ngamma delta", 0);
          ("~", "zlpha beta\ngamma delta", 1);
          ("cw", "z beta\ngamma delta", 1) ] );
    ( "dot_repeat_has_visual_snapshot_coverage",
      let t =
        S.vim_textarea "alpha beta\ngamma delta" 0
      in
      let states =
        List.map
          (fun command ->
            S.keys t command;
            (command, S.text t, S.cursor t))
          [ "dw"; "." ]
      in
      states
      = [ ("dw", "beta\ngamma delta", 0);
          (".", "gamma delta", 0) ] );
    ( "find_and_navigation_have_visual_snapshot_coverage",
      let t =
        S.vim_textarea "alpha beta\ngamma delta" 0
      in
      let states =
        List.map
          (fun command ->
            S.keys t command;
            (command, S.cursor t))
          [ "tb"; "fb"; "Ta"; "Fa"; "G"; "gg" ]
      in
      states
      = [ ("tb", 5); ("fb", 6); ("Ta", 5); ("Fa", 4);
          ("G", 11); ("gg", 0) ] );
    ( "search_motions_compose_with_operators_and_repeat",
      let a =
        all_of
          (fun (commands, text, cursor, mode) ->
            let t = S.vim_textarea "a b c b d b" 0 in
            S.keys t commands;
            state_is t text cursor mode)
          [ ("/b\n", "a b c b d b", 2, "Normal");
            ("/b\nn", "a b c b d b", 6, "Normal");
            ("/b\nnN", "a b c b d b", 2, "Normal");
            ("/b\nnnn", "a b c b d b", 2, "Normal");
            ("?b\n", "a b c b d b", 10, "Normal");
            ("?b\nn", "a b c b d b", 6, "Normal");
            ("?b\nN", "a b c b d b", 2, "Normal");
            ("d/b\n", "b c b d b", 0, "Normal");
            ("c/b\n", "b c b d b", 0, "Insert");
            ("y/b\np", "aa  b c b d b", 3, "Normal");
            ("/b\ndn", "a b d b", 2, "Normal");
            ("?b\ndN", "a b", 2, "Normal");
            ("?b\nd?b\n", "a b c b", 6, "Normal");
            ("?b\ny?b\n", "a b c b d b", 6, "Normal");
            ("d/missing\n", "a b c b d b", 0, "Normal");
            ("/b\nc?missing\x1bn", "a b c b d b", 6, "Normal");
            ("c/b\nX\x1bl.", "XXb d b", 1, "Normal") ]
      in
      let b =
        all_of
          (fun (cursor, commands, expected) ->
            let t = S.vim_textarea "abc\nxyz" cursor in
            S.keys t commands;
            S.text t = expected)
          [ (1, "d/xyz\n", "a\nxyz");
            (0, "d/xyz\n", "xyz");
            (0, "c/xyz\nQ\x1b", "Q\nxyz");
            (1, "c/xyz\nQ\x1b", "aQ\nxyz");
            (0, "y/xyz\np", "abc\nabc\nxyz") ]
      in
      a && b );
    ( "search_and_toggle_case_preserve_elements_and_graphemes",
      let t =
        S.vim_textarea "\xc3\xa9 e\xcc\x81\n" 0
      in
      ignore (S.insert_element t "[photo.png]");
      S.keys t "/photo\n";
      let a = S.cursor t = 11 in
      S.keys t "/\xcc\x81\n";
      let b = S.cursor t = 11 in
      S.keys t "/e\xcc\x81\n";
      let c = S.cursor t = 15 in
      let elements = S.element_payloads t in
      S.keys t "04";
      S.handle_key t (S.ShiftChar "~");
      a && b && c
      && S.text t = "[photo.png]\xc3\x89 E\xcc\x81\n"
      && S.element_payloads t = elements );
    ( "yank_capture_debug_redacts_register_contents",
      let t =
        S.vim_textarea "private-register-marker" 0
      in
      S.keys t "y$";
      not
        (let d = S.debug_register t in
         let needle = "private-register-marker" in
         let rec go i =
           i + String.length needle <= String.length d
           && (String.sub d i (String.length needle) = needle
               || go (i + 1))
         in
         go 0) );
    ( "linewise_delete_put_restores_a_single_line",
      all_of
        (fun text ->
          let t = S.vim_textarea text 0 in
          S.keys t "ddp";
          S.text t = text && S.cursor t = 0)
        [ "testing"; "testing   ";
          "\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbb caf\xc3\xa9" ] );
    ( "linewise_put_only_fills_completely_empty_drafts",
      all_of
        (fun (destination, cursor, expected, expected_cursor) ->
          let t = S.vim_textarea "saved\nother" 0 in
          S.keys t "yy";
          S.set_text_clearing_elements t destination;
          S.set_cursor t cursor;
          S.keys t "p";
          S.text t = expected
          && S.cursor t = expected_cursor)
        [ ("", 0, "saved", 0);
          (" ", 0, " \nsaved", 2);
          ("\n", 0, "\nsaved\n", 1);
          ("left\n\nright", 5, "left\n\nsaved\nright", 6) ] );
    ( "paste_before_respects_register_kind_and_cursor_boundaries",
      let a =
        all_of
          (fun (source, yank, destination, cursor, expected,
                expected_cursor) ->
            let t = S.vim_textarea source 0 in
            S.keys t yank;
            S.set_text_clearing_elements t destination;
            S.set_cursor t cursor;
            S.keys t "P";
            S.text t = expected
            && S.cursor t = expected_cursor)
          [ ("xy", "y$", "abc", 1, "axybc", 2);
            ("e\xcc\x81", "y$", "abc", 0, "e\xcc\x81abc", 0);
            ("xy\nzz!", "2yy", "abc", 1, "xy\nzz!\nabc", 0);
            ("  thing", "yy", "abc", 1, "  thing\nabc", 2);
            ("\t\xc3\xa9clair", "yy", "abc", 1,
             "\t\xc3\xa9clair\nabc", 1);
            ("  thing", "yy", "", 0, "  thing", 2);
            ("   ", "yy", "abc", 1, "   \nabc", 2);
            ("\nother", "yy", "abc", 1, "\nabc", 0);
            ("saved\nother", "yy", "", 0, "saved", 0);
            ("saved\nother", "yy", " ", 0, "saved\n ", 0);
            ("saved\nother", "yy", "\n", 0, "saved\n\n", 0);
            ("saved", "yy", "first\nlast", 7,
             "first\nsaved\nlast", 6);
            ("saved\nother", "yy", "left\n\nright", 5,
             "left\nsaved\n\nright", 5) ]
      in
      let t = S.vim_textarea "xy\nzz!" 0 in
      S.keys t "y/!\n";
      S.set_text_clearing_elements t "abc";
      S.set_cursor t 1;
      S.keys t "P";
      a && S.text t = "axy\nzzbc" && S.cursor t = 1 );
    ( "linewise_paste_before_places_following_delete_on_first_non_blank",
      let t = S.vim_textarea "  thing" 0 in
      S.keys t "yyPx";
      let a =
        S.text t = "  hing\n  thing" && S.cursor t = 2
      in
      let t = S.vim_textarea "  " 2 in
      ignore (S.insert_element t "<image>");
      S.set_cursor t 0;
      S.keys t "yyPx";
      a && S.text t = "  \n  <image>"
      && S.element_payloads t = [ "<image>" ] );
    ( "linewise_paste_before_renders_cursor_after_indentation",
      (* D snapshot: cursor/rows pinned, golden frozen *)
      let t = S.vim_textarea "  thing" 0 in
      S.keys t "yy";
      S.set_text_clearing_elements t "abc";
      S.keys t "P";
      S.cursor_pos_of (S.text t) (S.cursor t) 8 S.Narrow
      = (2, 0)
      && S.wrapped_rows (S.text t) 8 S.Narrow
         = [ "  thing"; "abc" ] );
    ( "backward_delete_and_substitute_line_reuse_counted_semantic_edits",
      all_of
        (fun (text, cursor, command, expected, expected_cursor) ->
          let t = S.vim_textarea text cursor in
          S.keys t command;
          S.text t = expected
          && S.cursor t = expected_cursor)
        [ ("abc\ndef", 4, "X", "abc\ndef", 4);
          ("abc\ndef", 4, "dh", "abc\ndef", 4);
          ("abc\ndef", 5, "9X", "abc\nef", 4);
          ("a\xf0\x9f\x91\xa9\xe2\x80\x8d\xf0\x9f\x92\xbbb",
           12, "X", "ab", 1);
          ("abc\ndef", 1, "Snew\x1b", "new\ndef", 2);
          ("abc\ndef\nghi", 1, "2Snew\x1b", "new\nghi", 2);
          ("abc\ndef", 1, "Xj0.", "bc\ndef", 3);
          ("abc\ndef", 1, "Snew\x1bj.", "new\nnew", 6) ] );
    ( "paste_before_and_uppercase_aliases_support_remapping_and_unbinding",
      let t = S.vim_textarea "abc" 1 in
      S.set_binding t "paste_before" (Some "z");
      S.set_binding t "delete_char_backward" (Some "q");
      S.set_binding t "substitute_line" (Some "v");
      S.keys t "qz";
      let a = S.text t = "abc" && S.cursor t = 0 in
      S.keys t "vnew\x1b";
      let b = S.text t = "new" in
      S.set_binding t "paste_before" None;
      S.set_binding t "delete_char_backward" None;
      S.set_binding t "substitute_line" None;
      S.keys t "zqvPXS";
      a && b && S.text t = "new" && S.cursor t = 2 );
    ( "linewise_register_preserves_selected_final_empty_lines",
      all_of
        (fun (source, cursor, command, register) ->
          let content =
            String.sub register 0 (String.length register - 1)
          in
          all_of
            (fun (destination, paste, expected) ->
              let t = S.vim_textarea source cursor in
              S.keys t command;
              let a = S.kill_buffer t = register in
              S.set_text_clearing_elements t destination;
              S.set_cursor t 0;
              S.keys t paste;
              a && S.text t = expected)
            [ ("", "p", content); ("", "P", content);
              ("z", "p", "z\n" ^ content);
              ("z", "P", register ^ "z");
              ("z\nlast", "p", "z\n" ^ register ^ "last") ])
        [ ("a\n", 0, "yy", "a\n");
          ("a\n", 0, "yyGdd", "a\n");
          ("a\n", 0, "yyGyj", "a\n");
          ("a\n", 0, "dd2cc\x1b", "a\n");
          ("a\n", 0, "2yy", "a\n\n");
          ("a\n", 0, "2dd", "a\n\n");
          ("a\n", 0, "2cc\x1b", "a\n\n");
          ("a\n", 0, "yj", "a\n\n");
          ("a\n", 0, "dj", "a\n\n");
          ("a\n", 0, "cj\x1b", "a\n\n");
          ("a\n", 2, "yk", "a\n\n");
          ("a\n", 2, "ygg", "a\n\n");
          ("a\n", 0, "yG", "a\n\n");
          ("a\n", 2, "yy", "\n");
          ("", 0, "yy", "\n");
          ("a\n\n", 0, "2yy", "a\n\n");
          ("a\n\n", 0, "3yy", "a\n\n\n") ] );
    ( "linewise_final_empty_capture_keeps_rich_ranges_and_clears_empty_register",
      let t = S.vim_textarea "" 0 in
      ignore (S.insert_element t "<image>");
      S.insert_str t "\n";
      S.set_cursor t 0;
      S.keys t "2yy";
      let a = S.kill_buffer t = "<image>\n\n" in
      S.set_text_clearing_elements t "z";
      S.keys t "p";
      let b =
        S.text t = "z\n<image>\n"
        && S.element_payloads t = [ "<image>" ]
      in
      S.set_cursor t (String.length (S.text t));
      S.keys t "yy";
      a && b && S.kill_buffer t = "\n"
      && S.register_elements_empty t );
    ( "linewise_paste_renders_selected_final_empty_line",
      (* D snapshot: rows pinned, golden frozen *)
      let t = S.vim_textarea "a\n" 0 in
      S.keys t "2yyP";
      S.wrapped_rows (S.text t) 3 S.Narrow
      = [ "a"; ""; "a"; "" ] ) ]

let count_char s c =
  let n = ref 0 in
  String.iter (fun ch -> if ch = c then incr n) s;
  !n

let vim_register_pins =
  [ ( "yank_and_repeated_paste_create_fresh_rich_objects",
      let t = S.rich_composer () in
      let original = S.current_text_with_pending t in
      S.keys t "y$p.";
      let ids = S.element_ids t in
      S.text_elements_len t = 9
      && S.local_image_paths t
         = [ "/original/photo.png"; "/original/photo.png";
             "/original/photo.png" ]
      && List.length (S.pending_pastes t) = 3
      && List.length (S.mention_bindings t) = 3
      && List.for_all
           (fun (_, path) -> path = "/original/skill/SKILL.md")
           (S.mention_bindings t)
      && count_char (S.current_text_with_pending t) 'z'
         = count_char original 'z' * 3
      && List.length (List.sort_uniq compare ids) = 9 );
    ( "deleted_rich_register_survives_clear_and_linewise_paste",
      let t = S.rich_composer () in
      let original = S.current_text_with_pending t in
      S.keys t "dd";
      let a =
        S.local_image_paths t = []
        && S.pending_pastes t = []
      in
      S.set_text_content t "new";
      S.keys t "p";
      a
      && S.current_text_with_pending t = "new\n" ^ original
      && S.local_image_paths t = [ "/original/photo.png" ]
      && (match S.mention_bindings t with
          | (_, path) :: _ -> path = "/original/skill/SKILL.md"
          | [] -> false) );
    ( "composer_handoff_preserves_only_the_live_rich_register",
      let previous = S.rich_composer () in
      S.keys previous "y$A";
      ctrl previous "y";
      esc previous;
      S.keys previous "yy";
      let a = S.payloads_len previous = 2 in
      let original = S.current_text_with_pending previous in
      let t = S.composer () in
      S.set_text_content t "new";
      S.restore_kill_snapshot t
        (S.take_kill_snapshot previous);
      let b = S.payloads_len t = 1 in
      esc t;
      S.keys t "u.";
      let c = S.current_text t = "new" in
      S.keys t "p";
      a && b && c
      && S.current_text_with_pending t = "new\n" ^ original
      && S.text_elements_len t = 6
      && S.local_image_paths t
         = [ "/original/photo.png"; "/original/photo.png" ]
      && List.length (S.pending_pastes t) = 2
      && List.length (S.mention_bindings t) = 2
      && List.for_all
           (fun (_, path) -> path = "/original/skill/SKILL.md")
           (S.mention_bindings t) );
    ( "insert_yank_and_dot_preserve_rich_payloads",
      all_of
        (fun mode ->
          let t = S.rich_composer () in
          S.keys t "d$";
          S.keys t mode;
          ctrl t "y";
          S.keys t " foo";
          ctrl t "w";
          ctrl t "y";
          esc t;
          let edited = S.current_text_with_pending t in
          S.keys t "u";
          ctrl t "r";
          let a = S.current_text_with_pending t = edited in
          S.keys t "0.";
          let foo_count =
            let s = S.current_text_with_pending t in
            let rec go i n =
              if i + 3 > String.length s then n
              else if String.sub s i 3 = "foo" then
                go (i + 3) (n + 1)
              else go (i + 1) n
            in
            go 0 0
          in
          a
          && S.local_image_paths t
             = [ "/original/photo.png"; "/original/photo.png" ]
          && List.length (S.pending_pastes t) = 2
          && List.length (S.mention_bindings t) = 2
          && List.for_all
               (fun (_, path) ->
                 path = "/original/skill/SKILL.md")
               (S.mention_bindings t)
          && foo_count = (if mode = "i" then 2 else 1))
        [ "i"; "R" ] );
    ( "insert_yank_repeat_keeps_original_text_after_word_deletion",
      let t = S.composer () in
      S.set_text_content t "foo bar";
      esc t;
      S.keys t "0y$";
      S.set_text_content t "_";
      S.keys t "0i";
      ctrl t "y";
      ctrl t "w";
      esc t;
      let a = S.current_text t = "foo _" in
      S.keys t "0.";
      let b = S.current_text t = "foo foo _" in
      S.keys t "p";
      a && b
      && (let s = S.current_text t in
          let rec go i =
            i + 3 <= String.length s
            && (String.sub s i 3 = "bar" || go (i + 1))
          in
          go 0) );
    ( "plain_delete_replaces_rich_register",
      let t = S.rich_composer () in
      S.keys t "y$";
      S.set_text_content t "abc";
      S.keys t "0xp";
      S.current_text t = "bac"
      && S.text_elements_len t = 0
      && S.local_image_paths t = []
      && S.mention_bindings t = [] );
    ( "rich_paste_renders_unique_image_and_paste_labels",
      (* D snapshot: labels pinned, golden frozen *)
      let previous = S.rich_composer () in
      S.keys previous "y$";
      let t = S.rich_composer () in
      S.restore_kill_snapshot t
        (S.take_kill_snapshot previous);
      esc t;
      S.keys t "0p";
      let labels = S.element_payloads t in
      List.length labels = 6
      && List.length (List.filter (fun l -> l = "$skill") labels)
         = 2
      && List.length (List.sort_uniq compare labels) = 5
      && List.mem "[Image #2]" labels
      && List.mem "[Pasted Content 1001 chars] #2" labels );
    ( "replace_yank_inserts_rich_objects_without_stale_character_recovery",
      all_of
        (fun existing_element ->
          let t = S.rich_composer () in
          S.keys t "y$";
          S.set_text_content t "abcdefghij";
          if existing_element then begin
            S.set_cursor t 0;
            S.attach_image t "/original/other.png"
          end;
          esc t;
          S.keys t "0R";
          ctrl t "y";
          let a =
            (match S.mention_bindings t with
             | (_, path) :: _ ->
                 path = "/original/skill/SKILL.md"
             | [] -> false)
            && List.length (S.local_image_paths t)
               = 1 + (if existing_element then 1 else 0)
          in
          backspace t;
          let s = S.current_text t in
          a && S.pending_pastes t = []
          && String.length s >= 10
          && String.sub s (String.length s - 10) 10
             = "abcdefghij"
          && List.length (S.mention_bindings t) = 1)
        [ false; true ] );
    ( "equal_length_plain_replace_yank_records_dot",
      let t = S.composer () in
      S.set_text_content t "xyz";
      esc t;
      S.keys t "0y$";
      S.set_text_content t "abcdefghi";
      S.keys t "0R";
      ctrl t "y";
      esc t;
      S.keys t "l.";
      S.current_text t = "xyzxyzghi" );
    ( "empty_insert_and_replace_yanks_do_not_replay_a_later_register",
      all_of
        (fun mode ->
          let t = S.composer () in
          esc t;
          S.keys t mode;
          ctrl t "y";
          S.keys t "x";
          esc t;
          S.keys t "0yl.";
          S.current_text t = (if mode = "i" then "xx" else "x"))
        [ "i"; "R" ] );
    ( "linewise_rich_paste_preserves_the_cursor_on_the_leading_element",
      (* D snapshot: marked text pinned, golden frozen *)
      let states =
        List.map
          (fun image ->
            let t = S.composer () in
            if image then
              S.attach_image t "/original/photo.png"
            else
              S.handle_paste t
                (String.make (S.large_paste_threshold + 1) 'z');
            esc t;
            S.keys t "0yyp";
            let s = S.current_text t in
            String.sub s 0 (S.cursor t) ^ "|"
            ^ String.sub s (S.cursor t)
                (String.length s - S.cursor t))
          [ false; true ]
      in
      states
      = [ "[Pasted Content 1001 chars]\n|[Pasted Content 1001 chars] #2";
          "[Image #1]\n|[Image #2]" ] );
    ( "yank_replaces_selection_without_recording_pointer_edits",
      all_of
        (fun rich ->
          all_of
            (fun mode ->
              let t = S.rich_composer () in
              if not rich then S.set_text_content t "xyz";
              S.keys t "0y$";
              let copied = S.current_text_with_pending t in
              S.set_text_content t "abcdef";
              if mode = "nonvim" then
                S.set_vim_enabled t false
              else S.keys t mode;
              S.set_selection t 1 3;
              let range_ok = S.selection_range t = Some (1, 3) in
              ctrl t "y";
              let a =
                range_ok
                && S.current_text_with_pending t
                   = "a" ^ copied ^ "def"
                && List.length (S.mention_bindings t)
                   = (if rich then 1 else 0)
                && List.length (S.local_image_paths t)
                   = (if rich then 1 else 0)
              in
              if mode <> "nonvim" then begin
                esc t;
                a && S.vim_repeat_actions_none t
              end
              else a)
            [ "nonvim"; "i"; "R" ])
        [ false; true ] );
    ( "normal_dot_clears_pointer_selection_before_each_replay",
      let t = S.rich_composer () in
      S.set_text_content t "abcdef";
      S.keys t "0iX";
      esc t;
      S.set_selection t 1 3;
      S.keys t ".";
      let a = S.current_text t = "XabXcdef" in
      S.keys t ".";
      a && S.current_text t = "XabXXcdef" );
    ( "plain_replace_yank_preserves_previous_backspace_recovery",
      let t = S.rich_composer () in
      S.set_text_content t "xyz";
      S.keys t "0y$";
      S.set_text_content t "abcdefghi";
      S.keys t "0RQ";
      ctrl t "y";
      let a = S.current_text t = "Qxyzefghi" in
      for _ = 1 to 4 do backspace t done;
      a && S.current_text t = "abcdefghi" );
    ( "linewise_rich_put_fills_empty_composer_and_supports_undo_repeat",
      (* D snapshot arm: state pinned, golden frozen *)
      let t = S.rich_composer () in
      let original = S.current_text_with_pending t in
      let images = S.local_image_paths t in
      let mentions = S.mention_bindings t in
      S.keys t "ddddp";
      let a =
        S.current_text_with_pending t = original
        && S.local_image_paths t = images
        && S.mention_bindings t = mentions
        && S.text_elements_len t = 3
        && S.cursor t = 0
      in
      S.keys t "u";
      let b = S.current_text t = "" in
      S.keys t ".";
      a && b
      && S.current_text_with_pending t = original
      && S.local_image_paths t = images
      && S.mention_bindings t = mentions );
    ( "counted_rich_delete_is_one_undo_and_repeat_transaction",
      let t = S.rich_composer () in
      S.keys t "A";
      S.handle_paste t "\nsecond\nthird";
      esc t;
      S.set_cursor t 0;
      let original = S.current_text_with_pending t in
      let images = S.local_image_paths t in
      let mentions = S.mention_bindings t in
      S.keys t "2dd";
      let a =
        S.current_text t = "third"
        && S.local_image_paths t = []
      in
      S.keys t "u";
      let b =
        S.current_text_with_pending t = original
        && S.local_image_paths t = images
        && S.mention_bindings t = mentions
      in
      S.keys t ".";
      a && b && S.current_text t = "third" );
    ( "count_prefix_does_not_bypass_rich_repeat_reconciliation",
      let t = S.rich_composer () in
      S.keys t "c$";
      ctrl t "y";
      esc t;
      S.keys t "0";
      let original = S.current_text_with_pending t in
      let mentions = S.mention_bindings t in
      let a = mentions <> [] in
      S.keys t "2.";
      let b =
        S.cursor t = 0
        && S.current_text_with_pending t = original
        && S.mention_bindings t = mentions
      in
      S.keys t "2";
      S.advance_time t 10000;
      S.keys t ".";
      let c =
        S.current_text_with_pending t = original
        && S.mention_bindings t = mentions
        && S.cursor t > 0
      in
      S.keys t "0.";
      a && b && c
      && S.current_text_with_pending t = original
      && S.mention_bindings t = mentions );
    ( "empty_counted_change_enters_insert_and_records_replacement",
      let t = S.composer () in
      esc t;
      S.keys t "2c$X";
      esc t;
      let a = S.current_text t = "X" in
      S.keys t "u";
      let b = S.current_text t = "" in
      S.keys t ".";
      let c = S.current_text t = "X" in
      S.keys t "u2cw";
      (* D snapshot arm: state pinned, golden frozen *)
      a && b && c && S.current_text t = ""
      && S.mode_label t = Some "Insert" );
    ( "counted_change_preserves_rich_lines_and_trailing_blank_line",
      let t = S.rich_composer () in
      let rich = S.current_text_with_pending t in
      let images = S.local_image_paths t in
      let mentions = S.mention_bindings t in
      let pastes = S.pending_pastes t in
      S.keys t "A";
      S.handle_paste t "\n\nb";
      esc t;
      S.set_cursor t 0;
      S.keys t "2ccX";
      esc t;
      let a = S.current_text t = "X\nb" in
      S.keys t "u";
      let b =
        S.current_text_with_pending t = rich ^ "\n\nb"
      in
      S.keys t ".p";
      a && b
      && S.current_text_with_pending t
         = "X\n" ^ rich ^ "\n\nb"
      && S.local_image_paths t = images
      && S.mention_bindings t = mentions
      && S.pending_pastes t = pastes );
    ( "paste_before_preserves_rich_register_payloads_through_undo_and_repeat",
      let a =
        all_of
          (fun yank ->
            let t = S.rich_composer () in
            let original = S.current_text_with_pending t in
            S.keys t yank;
            S.set_text_content t "destination";
            S.keys t "0P";
            let expected =
              if yank = "yy" then original ^ "\ndestination"
              else original ^ "destination"
            in
            let first =
              S.current_text_with_pending t = expected
              && S.local_image_paths t
                 = [ "/original/photo.png" ]
              && (match S.mention_bindings t with
                  | (_, path) :: _ ->
                      path = "/original/skill/SKILL.md"
                  | [] -> false)
              && List.length (S.pending_pastes t) = 1
            in
            let images = S.local_image_paths t in
            let mentions = S.mention_bindings t in
            let pending = S.pending_pastes t in
            S.keys t "u";
            let second =
              S.current_text t = "destination"
              && S.local_image_paths t = []
            in
            S.keys t ".";
            first && second
            && S.current_text_with_pending t = expected
            && S.text_elements_len t = 3
            && S.local_image_paths t = images
            && S.mention_bindings t = mentions
            && S.pending_pastes t = pending)
          [ "y$"; "yy" ]
      in
      (* D snapshot arm: state pinned, golden frozen *)
      let t = S.rich_composer () in
      S.keys t "yy";
      S.set_text_content t "destination";
      S.keys t "P";
      a && S.text_elements_len t = 3 );
    ( "uppercase_delete_and_substitute_preserve_rich_undo_and_repeat",
      all_of
        (fun command ->
          let t = S.rich_composer () in
          let original = S.current_text_with_pending t in
          let images = S.local_image_paths t in
          let mentions = S.mention_bindings t in
          S.keys t command;
          esc t;
          let edited = S.current_text_with_pending t in
          let edited_images = S.local_image_paths t in
          let edited_mentions = S.mention_bindings t in
          let edited_pending = S.pending_pastes t in
          S.keys t "u";
          let a =
            S.current_text_with_pending t = original
            && S.local_image_paths t = images
            && S.mention_bindings t = mentions
          in
          S.keys t ".";
          a
          && S.current_text_with_pending t = edited
          && S.local_image_paths t = edited_images
          && S.mention_bindings t = edited_mentions
          && S.pending_pastes t = edited_pending)
        [ "$X"; "Snew" ] );
    ( "internal_snapshot_restores_exact_mention_identity",
      (* D snapshot: identity pinned, golden frozen *)
      let t = S.composer () in
      List.iter
        (fun path ->
          let id = S.insert_element t "@plugin" in
          match path with
          | Some p -> S.set_element_mention_path t id p
          | None -> ())
        [ None; Some "plugin://first"; Some "plugin://second" ];
      esc t;
      S.keys t "0lyl";
      let original = S.snapshot_draft t in
      S.keys t "p";
      let pasted = S.snapshot_draft t in
      let a =
        pasted.S.dbindings
        = [ List.nth original.S.dbindings 0;
            List.nth original.S.dbindings 0;
            List.nth original.S.dbindings 1 ]
      in
      S.keys t "u";
      ctrl t "r";
      let b = S.snapshot_draft t = pasted in
      S.keys t "ui";
      S.handle_key t S.Delete;
      S.handle_key t S.Home;
      ctrl t "y";
      esc t;
      S.keys t "u";
      a && b && S.snapshot_draft t = original ) ]

let max_user_input_chars = 1 lsl 20

let wrapping_pins =
  [ ( "vertical_navigation_preserves_destination_tab_columns",
      (* D render: cursor positions pinned *)
      let t = S.wrap_create "a\tb\nxyz" 8 S.Narrow in
      S.wrap_set_cursor t 5;
      ignore (S.wrap_desired_height t);
      S.wrap_move_up t;
      let a =
        S.wrap_cursor_pos t = (1, 0) && t.S.wcursor = 1
      in
      S.wrap_move_down t;
      a && t.S.wcursor = 5 && S.wrap_cursor_pos t = (1, 1) );
    ( "mandatory_breaks_keep_distinct_cursor_positions",
      all_of
        (fun separator ->
          let text = "abad" ^ separator ^ "next" in
          let rows = S.wrapped_rows text 4 S.Narrow in
          let t = S.wrap_create text 4 S.Narrow in
          S.wrap_set_cursor t 4;
          let before = S.wrap_cursor_pos t in
          S.wrap_move_right t;
          let after = (t.S.wcursor, S.wrap_cursor_pos t) in
          S.wrap_move_left t;
          rows = [ "abad"; separator ^ "nex"; "t" ]
          && before = (0, 1)
          && after = (4 + String.length separator, (1, 1))
          && t.S.wcursor = 4
          && S.wrap_cursor_pos t = before
          && t.S.wtext = text)
        [ "\x0b"; "\x0c"; "\xc2\x85"; "\xe2\x80\xa8";
          "\xe2\x80\xa9"; "\r" ] );
    ( "visible_prefix_bounds_long_hanging_runs_without_splitting_graphemes",
      let width = 80 in
      let count = max_user_input_chars - 2 in
      all_of
        (fun separator ->
          let text =
            "a"
            ^ String.concat ""
                (List.init count (fun _ -> separator))
            ^ "x"
          in
          let prefix_ok =
            S.visible_prefix text width
            = "a"
              ^ String.concat ""
                  (List.init width (fun _ -> separator))
          in
          let t = S.wrap_create text width S.Narrow in
          S.wrap_set_cursor t
            (String.length text - 1 - String.length separator);
          prefix_ok
          && S.wrap_cursor_pos t = (0, 1)
          && t.S.wtext = text)
        [ " "; "\t"; "\xe2\x80\x83"; "\xe3\x80\x80" ]
      && S.visible_prefix "a  \xcc\x81 hidden" 2
         = "a  \xcc\x81" );
    ( "preserves_textwrap_word_boundaries",
      all_of
        (fun (text, width, expected) ->
          S.wrapped_rows text width S.Narrow = expected)
        [ ("a foo-barbaz", 10, [ "a foo-"; "barbaz" ]);
          ("a foo-barbazqux", 10, [ "a foo-"; "barbazqux" ]);
          ("a caf\xc3\xa9-barbaz", 10,
           [ "a caf\xc3\xa9-"; "barbaz" ]);
          ("a foo/barbaz", 10, [ "a foo/"; "barbaz" ]);
          ("a foo\xe2\x80\x94barbaz", 10,
           [ "a foo\xe2\x80\x94"; "barbaz" ]);
          ("a abc\xc2\xa0de", 7, [ "a "; "abc\xc2\xa0de" ]);
          ("a abc\xe2\x80\x87de", 7,
           [ "a "; "abc\xe2\x80\x87de" ]);
          ("a abc\xe2\x80\xafde", 7,
           [ "a "; "abc\xe2\x80\xafde" ]);
          ("a \xc2\xa0abc", 5, [ "a "; "\xc2\xa0abc" ]) ] );
    ( "breakable_unicode_spaces_hang_before_following_words",
      all_of
        (fun (text, expected) ->
          S.wrapped_rows text 4 S.Narrow = expected)
        [ ("abad abcde", [ "abad "; "abcd"; "e" ]);
          ("abad\xe2\x80\x83abcde",
           [ "abad\xe2\x80\x83"; "abcd"; "e" ]);
          ("abad\xe2\x80\x83\xe2\x80\x83abcde",
           [ "abad\xe2\x80\x83\xe2\x80\x83"; "abcd"; "e" ]);
          ("abad\xe3\x80\x80abcde",
           [ "abad\xe3\x80\x80"; "abcd"; "e" ]);
          ("abad\xe3\x80\x80 \xe2\x80\x83abcde",
           [ "abad\xe3\x80\x80 \xe2\x80\x83"; "abcd"; "e" ]) ] );
    ( "hanging_spaces_preserve_source_editing_and_visual_navigation",
      let text = "abad  next" in
      let t = S.wrap_create text 4 S.Narrow in
      let a =
        S.wrap_desired_height t = 3 && t.S.wtext = text
      in
      let b =
        all_of
          (fun cursor ->
            S.wrap_set_cursor t cursor;
            S.wrap_cursor_pos t = (0, 1))
          [ 4; 5; 6 ]
      in
      S.wrap_move_left t;
      let c = t.S.wcursor = 5 in
      S.wrap_move_up t;
      let d = t.S.wcursor = 0 in
      S.wrap_move_down t;
      let e = t.S.wcursor = 6 in
      S.wrap_delete_backward t;
      let f =
        t.S.wtext = "abad next"
        && S.wrap_cursor_pos t = (0, 1)
      in
      S.wrap_delete_backward t;
      a && b && c && d && e && f
      && t.S.wtext = "abadnext"
      && S.wrap_cursor_pos t = (0, 1) );
    ( "hanging_tabs_keep_cursor_scrolling_and_navigation_aligned",
      let text = "abc\t a" in
      let t = S.wrap_create text 4 S.Narrow in
      let cursors =
        List.init (String.length text + 1) (fun pos ->
            S.wrap_set_cursor t pos;
            S.wrap_cursor_pos t)
      in
      let a =
        cursors
        = [ (0, 0); (1, 0); (2, 0); (3, 0); (0, 1);
            (0, 1); (1, 1) ]
      in
      S.wrap_set_cursor t 4;
      let scroll, scrolled = S.wrap_scrolled_cursor_pos t 1 in
      let b = scroll = 1 && scrolled = (0, 0) in
      S.wrap_move_up t;
      let c =
        t.S.wcursor = 0 && S.wrap_cursor_pos t = (0, 0)
      in
      S.wrap_move_down t;
      a && b && c && t.S.wcursor = 5
      && S.wrap_cursor_pos t = (0, 1)
      && t.S.wtext = text );
    ( "vertical_navigation_clamps_saved_column_after_resize",
      let text = "abcdefghij\nabcd  xyz" in
      let t = S.wrap_create text 10 S.Narrow in
      ignore (S.wrap_desired_height t);
      S.wrap_move_up t;
      let a =
        t.S.wcursor = 10 && S.wrap_cursor_pos t = (0, 1)
      in
      S.wrap_set_width t 4;
      let b = S.wrap_cursor_pos t = (2, 2) in
      S.wrap_move_down t;
      let c =
        t.S.wcursor = 14 && S.wrap_cursor_pos t = (3, 3)
      in
      S.wrap_move_down t;
      let d =
        t.S.wcursor = 20 && S.wrap_cursor_pos t = (3, 4)
      in
      S.wrap_move_up t;
      let e =
        t.S.wcursor = 14 && S.wrap_cursor_pos t = (3, 3)
      in
      S.wrap_move_up t;
      let f =
        t.S.wcursor = 10 && S.wrap_cursor_pos t = (2, 2)
      in
      S.wrap_set_width t 10;
      ignore (S.wrap_desired_height t);
      S.wrap_move_down t;
      a && b && c && d && e && f
      && t.S.wcursor = 20 && S.wrap_cursor_pos t = (9, 2)
      && t.S.wtext = text );
    ( "typing_after_eol_spaces_reflows_without_changing_text",
      let t = S.wrap_create "" 4 S.Narrow in
      let a =
        all_of
          (fun (input, expected_cursor) ->
            if input = "" then S.wrap_delete_backward t
            else S.wrap_insert t input;
            S.wrap_cursor_pos t = expected_cursor)
          [ ("abad", (0, 1)); ("   ", (3, 1));
            ("x", (1, 1)); ("", (3, 1)) ]
      in
      a && t.S.wtext = "abad   " );
    ( "explicit_indentation_and_trailing_spaces_do_not_hang",
      all_of
        (fun (text, expected) ->
          S.wrapped_rows text 4 S.Narrow = expected)
        [ ("abad\n a", [ "abad"; ""; " a" ]);
          ("abad \n a", [ "abad"; " "; " a" ]);
          ("    a", [ "    "; "a" ]);
          ("abad  ", [ "abad"; "  " ]);
          ("abad\xe2\x80\x83", [ "abad"; "\xe2\x80\x83" ]);
          ("abad\xe3\x80\x80\n a",
           [ "abad"; "\xe3\x80\x80"; " a" ]) ] );
    ( "nonbreaking_spaces_never_hang",
      all_of
        (fun space ->
          let text = "abcd" ^ space ^ " x" in
          S.wrapped_rows text 4 S.Narrow
          = [ "abcd"; space ^ " x" ])
        [ "\xc2\xa0"; "\xe2\x80\x87"; "\xe2\x80\xaf" ] );
    ( "prose_wraps_like_the_queued_input_preview",
      (* preview rows are the composer rows with
         trailing spaces trimmed and empty rows dropped *)
      all_of
        (fun text ->
          all_of
            (fun width ->
              let rows =
                S.wrapped_rows text width S.Narrow
                |> List.map (fun row ->
                       let rec trim s =
                         if s <> ""
                            && s.[String.length s - 1] = ' '
                         then
                           trim
                             (String.sub s 0
                                (String.length s - 1))
                         else s
                       in
                       trim row)
                |> List.filter (fun row -> row <> "")
              in
              List.for_all
                (fun row ->
                  S.text_width S.Narrow row <= width)
                rows
              && (let strip_spaces str =
                    let buf = Buffer.create (String.length str) in
                    String.iter
                      (fun c ->
                        if c <> ' ' then Buffer.add_char buf c)
                      str;
                    Buffer.contents buf
                  in
                  strip_spaces (String.concat "" rows)
                  = strip_spaces text))
            (List.init 14 (fun i -> i + 3)))
        [ "new access tokens"; "aaaa   next";
          "a foo-barbaz"; "some ordinary prose" ] );
    ( "wraps_maximum_length_unbroken_word_in_one_pass",
      let text = String.make max_user_input_chars 'x' in
      let ranges = S.wrapped_ranges text 80 S.Narrow in
      List.length ranges
      = (max_user_input_chars + 79) / 80
      && List.hd ranges = (0, 81)
      && snd (List.nth ranges (List.length ranges - 1))
         = max_user_input_chars + 1 );
    ( "ascii_wrapped_rows_fit_and_preserve_cursor_positions",
      let ok = ref true in
      for len = 0 to 7 do
        let total =
          let rec pow n = if n = 0 then 1 else 4 * pow (n - 1) in
          pow len
        in
        for encoded0 = 0 to total - 1 do
          let encoded = ref encoded0 in
          let buf = Buffer.create len in
          for _ = 1 to len do
            Buffer.add_char buf
              [| ' '; 'a'; 'b'; '-' |].(!encoded mod 4);
            encoded := !encoded / 4
          done;
          let text = Buffer.contents buf in
          for width = 1 to 5 do
            let ranges = S.wrapped_ranges text width S.Narrow in
            let end_pos = ref 0 in
            List.iter
              (fun (start, stop) ->
                if start <> !end_pos then ok := false;
                end_pos := stop - 1;
                let row =
                  String.sub text start (!end_pos - start)
                in
                let rec trim s =
                  if s <> "" && s.[String.length s - 1] = ' '
                  then
                    trim (String.sub s 0 (String.length s - 1))
                  else s
                in
                if S.text_width S.Narrow (trim row) > width
                then ok := false)
              ranges;
            if !end_pos <> String.length text then ok := false;
            let previous = ref None in
            for cursor = 0 to String.length text do
              let position =
                S.cursor_pos_of text cursor width S.Narrow
              in
              (match !previous with
               | Some (px, py) ->
                   let x, y = position in
                   if
                     not
                       (y > py || (y = py && x > px)
                        || (position = (px, py)
                            && cursor > 0
                            && text.[cursor - 1] = ' '))
                   then ok := false
               | None -> ());
              previous := Some position
            done
          done
        done
      done;
      !ok );
    ( "ambiguous_width_tracks_each_frame_and_the_edited_draft",
      (* D snapshot: cell widths/cursor pinned *)
      all_of
        (fun (mode, step) ->
          let t = S.wrap_create "" 9 mode in
          let a =
            all_of
              (fun (index, digit) ->
                S.wrap_insert t digit;
                S.wrap_cursor_pos t
                = ((index + 1) * step, 0)
                && S.grapheme_width mode digit = step)
              [ (0, "\xe2\x91\xa0"); (1, "\xe2\x91\xa1");
                (2, "\xe2\x91\xa2") ]
          in
          S.wrap_move_left t;
          S.wrap_insert t "X";
          let b =
            t.S.wtext
            = "\xe2\x91\xa0\xe2\x91\xa1X\xe2\x91\xa2"
            && S.wrap_cursor_pos t = (2 * step + 1, 0)
          in
          S.wrap_delete_backward t;
          a && b
          && t.S.wtext
             = "\xe2\x91\xa0\xe2\x91\xa1\xe2\x91\xa2"
          && S.wrap_cursor_pos t = (2 * step, 0))
        [ (S.Narrow, 1); (S.Wide, 2) ] );
    ( "masked_rows_follow_measured_cursor_and_wrap_within_the_viewport",
      (* D snapshot: masked rows/cursor pinned *)
      all_of
        (fun mode ->
          all_of
            (fun (text, width) ->
              let rows = S.masked_rows text width mode in
              let cursor =
                S.cursor_pos_of text (String.length text)
                  width mode
              in
              List.for_all
                (fun row -> String.length row <= width)
                rows
              && fst cursor <= width
              && List.length rows
                 = S.desired_height_of text width mode)
            [ ("\xe2\x91\xa0\xe2\x91\xa1\xe2\x91\xa2", 7);
              ("\xe2\x91\xa0\xe2\x91\xa1\xe2\x91\xa2A\xe7\x95\x8c",
               6);
              ("\xe2\x91\xa0\xe2\x91\xa1\xe2\x91\xa2A\xe7\x95\x8c",
               1) ])
        [ S.Narrow; S.Wide ] );
    ( "hanging_wide_space_does_not_hide_the_next_widget",
      let text = "\xe2\x91\xa0\xe3\x80\x80x" in
      let cells = S.first_row_cells text 3 S.Wide in
      cells = [ ("\xe2\x91\xa0", 2); (" ", 1) ]
      && S.wrapped_rows text 3 S.Wide
         = [ "\xe2\x91\xa0\xe3\x80\x80"; "x" ] );
    ( "measured_draft_uses_original_word_breaks",
      (* D snapshot: rows pinned, golden frozen *)
      let rendered =
        List.map
          (fun text ->
            S.wrapped_rows text 8 S.Wide
            |> List.map (fun row ->
                   let rec trim s =
                     if s <> ""
                        && s.[String.length s - 1] = ' '
                     then
                       trim
                         (String.sub s 0 (String.length s - 1))
                     else s
                   in
                   trim row)
            |> String.concat "\n")
          [ "abc caf\xc3\xa9"; "caf\xc3\xa9-bar" ]
      in
      rendered = [ "abc\ncaf\xc3\xa9"; "caf\xc3\xa9-\nbar" ]
      && all_of
           (fun text ->
             S.wrapped_rows text 8 S.Narrow = [ text; "" ])
           [ "abc caf\xc3\xa9"; "caf\xc3\xa9-bar" ] ) ]

let all_pins = vim_command_pins @ vim_register_pins @ wrapping_pins
