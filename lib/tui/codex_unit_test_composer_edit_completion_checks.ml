(* Unit-test surface, tui support round two B pins
   (cli line supporting tui, 2026-12-27).  Semantic
   1:1 pins for the bottom-pane composer
   edit/completion cluster: 87 mapped, form not
   copied, assertions not weakened; none was
   registered before (net new 86 after the single
   cfg(windows) AltGr blocked arm).  Dual caliber:
   A+B semantic pins 69, D snapshot entries 17
   reported separately, never mixed; snapshot
   entries pinned on state/wording only, golden
   format frozen.  Fail-open first: bound mentions
   and shell parameters never complete, invalid or
   oversized image paths copy nothing and stay exact
   text, stale MCP results never reopen a dismissed
   picker, argument acceptance revalidates the
   draft, parent-owned/restricted modes never accept
   by accident, exposed bang/slash stays literal,
   untrusted hooks of typing (paste burst, history
   preview) never leak into the stored draft. *)

module S = Codex_composer_edit_completion_state
module K = Codex_composer_vim_key_state
module CP = Codex_composer_completion_paste

let clock = ref 0

let tick step =
  clock := !clock + step;
  !clock

let key t ev = K.handle_key t ~now_ms:(tick 10) ev
let press t code = ignore (key t (S.ev code))
let char_key t ch = key t (S.char_ev ch)

let keys t s =
  List.iter
    (fun (_, ch) ->
      if ch = "\n" then press t S.Enter
      else ignore (char_key t ch))
    (S.chars_of s)

let esc t = press t S.Esc
let ctrl_r t = ignore (key t (S.ctrl_char "r"))

let composer () =
  clock := 0;
  S.create ()

let vim_composer text =
  let t = composer () in
  S.set_disable_paste_burst t true;
  S.set_text_content t text;
  S.set_vim_enabled t true;
  S.set_cursor t 0;
  t

let text_is t expected = S.current_text t = expected

let contains haystack needle = S.contains haystack needle

let all_of f xs = List.for_all f xs

(* ---- completion_target_tests (13 A) ---- *)

let token text elements cursor prefix allow_empty =
  CP.current_prefixed_token_range ~text ~elements ~cursor prefix
    allow_empty ()

let completion_pins =
  [
    ( "current_prefixed_token_affinity_does_not_cross_line_break",
      all_of
        (fun (text, prefix, allow_empty) ->
          let cursor =
            let rec find i =
              if String.sub text i 2 = "  " then i + 1
              else find (i + 1)
            in
            find 0
          in
          token text [] cursor prefix allow_empty = None)
        [
          ("@file\n  continue", '@', false);
          ("continue  \n@file", '@', false);
          ("$skill\n  continue", '$', true);
          ("continue  \n$skill", '$', true);
        ] );
    ( "current_prefixed_token_affinity_does_not_cross_separator_before_plain_text",
      all_of
        (fun (text, prefix, allow_empty) ->
          token text [] 6 prefix allow_empty = None)
        [ ("@old  word", '@', false); ("$old  word", '$', true) ] );
    ( "current_prefixed_token_prefers_right_after_adjacent_target",
      token "@bound@old  @new" [ (0, 6) ] 10 '@' false
      = Some ((12, 16), "new") );
    ( "current_prefixed_token_prefers_right_at_token_start",
      token "$old $new" [] 5 '$' true
      = Some ((5, 9), "new") );
    ( "current_prefixed_token_falls_back_from_bound_at_token_on_right",
      token "@left  @bound" [ (7, 13) ] 6 '@' true
      = Some ((0, 5), "left") );
    ( "current_prefixed_token_falls_back_from_bound_dollar_suffix_on_right",
      all_of
        (fun suffix ->
          let text = "$left  $bound" ^ suffix in
          token text [ (7, 13) ] 7 '$' true
          = Some ((0, 5), "left"))
        [ "/path"; ".config" ] );
    ( "current_prefixed_token_targets_later_segment_between_bound_elements",
      token "$bound1$one$bound2$two$bound3"
        [ (0, 7); (11, 18); (22, 29) ]
        20 '$' true
      = Some ((18, 22), "two") );
    ( "current_prefixed_token_bounds_right_candidate_before_bound_element",
      token "continue @other@bound" [ (15, 21) ] 9 '@' false
      = Some ((9, 15), "other") );
    ( "current_prefixed_token_stops_before_overlapping_element",
      let placeholder = "[Pasted Content 1001 chars]" in
      token ("$other" ^ placeholder)
        [ (6, 6 + String.length placeholder) ]
        6 '$' true
      = Some ((0, 6), "other") );
    ( "current_prefixed_token_stops_at_trailing_space_before_line_break",
      token "$figma \nnext" [] 7 '$' true = None );
    ( "current_prefixed_token_keeps_nested_dollar_prefix_in_same_token",
      token "$HOME/$USER" [] 6 '$' true
      = Some ((0, 11), "HOME/$USER") );
    ( "typed_qualified_suffix_preserves_bound_plain_mention",
      let text = "$google-calendar:availability" in
      match token text [ (0, 16) ] (String.length text) '$' true with
      | Some (range, tok) ->
          range = (0, String.length text)
          && tok = String.sub text 1 (String.length text - 1)
          && not
               (CP.prefixed_token_range_is_editable ~text
                  ~elements:[ (0, 16) ] ~prefix:'$' range tok)
      | None -> false );
    ( "dollar_query_classifies_shell_and_skill_syntax",
      (not (CP.dollar_query_is_completable "{CODEX_HOME}/config.toml"))
      && not (CP.dollar_query_is_completable "(pwd)")
      && CP.dollar_query_is_completable "home:search"
      && CP.dollar_query_is_completable "home"
      && not (CP.dollar_query_is_completable "HOME")
      && all_of
           (fun q ->
             (not (CP.dollar_query_is_completable q))
             && CP.dollar_query_kind q
                = CP.Definite_shell_parameter)
           [ "0"; "1"; "12"; "-"; "_" ]
      && all_of
           (fun q ->
             (not (CP.dollar_query_is_completable q))
             && CP.dollar_query_kind q
                = CP.Ambiguous_shell_parameter)
           [ "1_suffix"; "1foo"; "-x" ] );
  ]

(* ---- paste_tests (5 A + 2 B + 5 D) ---- *)

let png_bytes = "\x89PNG\r\n\x1a\n" ^ String.make 32 '\x00'

let temp_dir () =
  let path = Filename.temp_file "occx-paste-" "" in
  Sys.remove path;
  Unix.mkdir path 0o700;
  path

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let buf = Bytes.create len in
  really_input ic buf 0 len;
  close_in ic;
  Bytes.to_string buf

let paste_pins =
  [
    ( "pasting_fifo_path_keeps_it_editable",
      let dir = temp_dir () in
      let path = dir ^ "/tty.usbserial-110" in
      Unix.mkfifo path 0o600;
      let t = composer () in
      let _ = S.handle_paste t path in
      press t S.Backspace;
      text_is t (dir ^ "/tty.usbserial-11")
      && t.S.local_images = [] );
    ( "paste_burst_keeps_newlines_after_short_unicode_and_flushed_lines",
      let t = composer () in
      clock := 0;
      keys t "有几个问题:";
      let ok1 = text_is t "有几个问题:" in
      let ok2 =
        all_of
          (fun line ->
            let r1 = key t (S.ev S.Enter) in
            let r2 = key t (S.ev S.Tab) in
            keys t line;
            let flushed =
              S.flush_paste_burst_if_due t
                (!clock + S.paste_flush_delay_ms)
            in
            clock := !clock + S.paste_flush_delay_ms;
            r1 = S.No_result && r2 = S.No_result && flushed)
          [ "- first"; "- second" ]
      in
      let expected = "有几个问题:\n\t- first\n\t- second" in
      let ok3 = text_is t expected in
      clock := !clock + 1000;
      let result = key t (S.ev S.Enter) in
      ok1 && ok2 && ok3 && result = S.Submitted expected );
    ( "paste_burst_tabs_preserve_multiline_draft",
      all_of
        (fun running ->
          all_of
            (fun first_line ->
              let t = composer () in
              S.set_task_running t running;
              clock := 0;
              let payload =
                first_line ^ "\t\tsecond line\n\tthird line\n"
              in
              let results_ok =
                all_of
                  (fun (_, ch) ->
                    clock := !clock + 1;
                    let result =
                      if ch = "\t" then
                        if S.handle_paste_tab t !clock then
                          S.No_result
                        else S.Submitted "tab-not-captured"
                      else if ch = "\n" then
                        K.handle_submission_with_time t
                          ~should_queue:false !clock
                      else
                        K.handle_input_basic_with_time t
                          ~now_ms:!clock (S.char_ev ch)
                    in
                    result = S.No_result)
                  (S.chars_of payload)
              in
              let _ =
                S.handle_paste_burst_flush t
                  (!clock + S.paste_flush_delay_ms)
              in
              let text_ok = text_is t payload in
              let wording_ok =
                (not running)
                || first_line <> "first line\n"
                || contains (S.current_text t) "\tsecond line"
              in
              let result = key t (S.ev S.Tab) in
              let expected =
                if running then
                  S.Queued (S.trim payload, S.Plain)
                else S.Submitted (S.trim payload)
              in
              results_ok && text_ok && wording_ok
              && result = expected)
            [ "x"; "界"; "first line\n" ])
        [ false; true ] );
    ( "paste_burst_tabs_refresh_idle_timeout",
      all_of
        (fun first_char ->
          let t = composer () in
          clock := 0;
          let _ =
            K.handle_input_basic_with_time t ~now_ms:0
              (S.char_ev first_char)
          in
          let ok = ref (S.handle_paste_tab t 0) in
          for _ = 1 to 3 do
            clock := !clock + (S.paste_flush_delay_ms / 2);
            ok := !ok && S.handle_paste_tab t !clock
          done;
          let flush_at = !clock + S.paste_flush_delay_ms in
          let _ = S.handle_paste_burst_flush t flush_at in
          !ok
          && text_is t (first_char ^ "\t\t\t\t")
          && not (S.handle_paste_tab t flush_at))
        [ "x"; "界" ] );
    ( "paste_burst_tab_does_not_accept_a_completion",
      let t = composer () in
      S.insert_str t "/";
      let popup_ok =
        match t.S.popup with S.Command_popup _ -> true | _ -> false
      in
      S.begin_with_retro_grabbed t "review this" !clock;
      let result = key t (S.ev S.Tab) in
      let pasted = S.flush_before_modified_input t in
      (match pasted with
       | Some p -> ignore (S.handle_paste t p)
       | None -> ());
      popup_ok && result = S.No_result
      && text_is t "/review this\t" );
    ( "paste_burst_expired_before_tab_still_queues",
      let t = composer () in
      S.set_task_running t true;
      clock := 0;
      let _ =
        K.handle_input_basic_with_time t ~now_ms:0 (S.char_ev "x")
      in
      clock := 1000;
      key t (S.ev S.Tab) = S.Queued ("x", S.Plain) );
    ( "paste_burst_modified_queue_binding_still_dispatches",
      let t = composer () in
      S.set_task_running t true;
      t.S.bind_queue <- [ S.ctrl_char "q" ];
      clock := 0;
      let _ =
        K.handle_input_basic_with_time t ~now_ms:0 (S.char_ev "x")
      in
      key t (S.ctrl_char "q") = S.Queued ("x", S.Plain) );
    ( "pasting_filepath_attaches_image",
      let dir = temp_dir () in
      let path = dir ^ "/codex_tui_test_paste_image.png" in
      write_file path png_bytes;
      let t = composer () in
      let redraw = S.handle_paste t path in
      let starts =
        S.starts_with (S.current_text t) "[Image #1] "
      in
      match S.take_recent_submission_images t with
      | [ attachment ] ->
          write_file path "changed";
          let copy_ok = read_file attachment = png_bytes in
          S.clear_pasted_image_scope t;
          redraw && starts && copy_ok
          && not (Sys.file_exists attachment)
          && read_file path = "changed"
      | _ -> false );
    ( "pasting_relative_image_paths_preserves_shell_escaping",
      let dir = temp_dir () in
      let prefix = Filename.basename dir in
      let cwd = Sys.getcwd () in
      Sys.chdir (Filename.dirname dir);
      let names =
        [
          "plain.png";
          "O'Brien.png";
          "O'Brien image.png";
          "O\\'Brien.png";
          "'plain'.png";
          "Photo of O'Brien.png";
          "Photo\\ of\\ O\\'Brien.png";
          "Photo of 12\".png";
          "Photo\\ of\\ 12\\\".png";
        ]
      in
      List.iteri
        (fun i name ->
          write_file (dir ^ "/" ^ name)
            (png_bytes ^ String.make 1 (Char.chr (i + 1))))
        names;
      let cases =
        [
          ("plain.png", "plain.png");
          ("O'Brien.png", "O'Brien.png");
          ("O'Brien image.png", "O'Brien image.png");
          ("\"O'Brien image.png\"", "O'Brien image.png");
          ("'O'\\''Brien image.png'", "O'Brien image.png");
          ("O\\'Brien.png", "O'Brien.png");
          ("'plain'.png", "plain.png");
          ("Photo of O'Brien.png", "Photo of O'Brien.png");
          ("\"Photo of O'Brien.png\"", "Photo of O'Brien.png");
          ("'Photo of O'\\''Brien.png'", "Photo of O'Brien.png");
          ("Photo\\ of\\ O\\'Brien.png", "Photo of O'Brien.png");
          ("Photo of 12\".png", "Photo of 12\".png");
          ("'Photo of 12\".png'", "Photo of 12\".png");
          ("Photo\\ of\\ 12\\\".png", "Photo of 12\".png");
        ]
      in
      let ok =
        all_of
          (fun (pasted, expected) ->
            let t = composer () in
            let _ =
              S.handle_paste t (prefix ^ "/" ^ pasted)
            in
            let wording = S.trim (S.current_text t) = "[Image #1]" in
            match S.take_recent_submission_images t with
            | [ attachment ] ->
                wording
                && read_file attachment
                   = read_file (dir ^ "/" ^ expected)
            | _ -> false)
          cases
      in
      Sys.chdir cwd;
      ok );
    ( "pasting_invalid_image_paths_keeps_the_exact_text",
      let dir = temp_dir () in
      let prefix = Filename.basename dir in
      let cwd = Sys.getcwd () in
      Sys.chdir (Filename.dirname dir);
      write_file (dir ^ "/plain.png") png_bytes;
      write_file (dir ^ "/plain.png plain.png") png_bytes;
      List.iter
        (fun name -> write_file (dir ^ "/" ^ name) "not an image")
        [
          "O'Brien.txt";
          "O'Broken.png";
          "Photo of O'Brien.txt";
          "Photo of O'Broken.png";
        ];
      let pasted_list =
        [
          prefix ^ "/plain.png plain.png";
          prefix ^ "/plain.png " ^ prefix ^ "/plain.png";
          prefix ^ "/plain.png '" ^ prefix ^ "/missing.png";
          prefix ^ "/plain.png " ^ prefix ^ "/plain.png '"
          ^ prefix ^ "/missing.png";
          "'" ^ prefix ^ "/plain.png";
          prefix ^ "/O'Missing.png";
          prefix ^ "/O'Brien.txt";
          prefix ^ "/O'Broken.png";
          prefix ^ "/Photo of O'Missing.png";
          prefix ^ "/Photo of O'Brien.txt";
          prefix ^ "/Photo of O'Broken.png";
        ]
      in
      let ok =
        all_of
          (fun pasted ->
            let t = composer () in
            let _ = S.handle_paste t pasted in
            text_is t pasted
            && S.take_recent_submission_images t = [])
          pasted_list
      in
      Sys.chdir cwd;
      ok );
    ( "oversized_pasted_image_reports_error_without_copying",
      let dir = temp_dir () in
      let path = dir ^ "/oversized.png" in
      write_file path png_bytes;
      let fd = Unix.openfile path [ Unix.O_WRONLY ] 0o600 in
      Unix.ftruncate fd
        (Codex_clipboard_paste_image.max_pasted_image_bytes + 1);
      Unix.close fd;
      let t = composer () in
      S.set_text_content t "draft";
      let before = S.snapshot t in
      clock := 0;
      S.on_plain_char_no_hold t 0;
      S.begin_with_retro_grabbed t path 0;
      let flushed_at = S.paste_flush_delay_ms in
      let flushed = S.handle_paste_burst_flush t flushed_at in
      let errors = S.drain_error_events t in
      flushed && S.snapshot t = before
      && not (S.handle_paste_enter t flushed_at)
      && errors
         = [ "■ Failed to paste image: image exceeds the 1 GiB input limit" ]
      && t.S.local_images = [] );
    ( "burst_paste_fast_small_buffers_and_flushes_on_stop",
      let t = composer () in
      clock := 0;
      let active_ok = ref true in
      for i = 0 to 31 do
        let _ =
          K.handle_input_basic_with_time t ~now_ms:i
            (S.char_ev "a")
        in
        active_ok :=
          !active_ok && S.is_in_paste_burst t && text_is t ""
      done;
      let flush_time = 32 + S.paste_flush_delay_ms + 1 in
      let flushed = S.handle_paste_burst_flush t flush_time in
      !active_ok && flushed
      && text_is t (String.make 32 'a')
      && t.S.pending_pastes = [] );
  ]

(* ---- edit_history_tests (33 A + 3 B + 9 D + 1 C) ---- *)

let large_paste = String.make (S.large_paste_char_threshold + 1) 'x'

let edit_history_pins =
  [
    ( "only_a_shell_prefix_cancels_an_implicit_paste",
      all_of
        (fun (text, motion, command) ->
          let t = vim_composer text in
          S.reserve_image_paste t ~implicit:true;
          keys t motion;
          let not_cancelled = not t.S.implicit_paste_cancelled in
          keys t command;
          not_cancelled && t.S.implicit_paste_cancelled)
        [ ("find!", "f!", "0i!"); ("", "", "!") ] );
    ( "undo_and_redo_group_complete_vim_edits",
      all_of
        (fun (original, command, edited) ->
          let t = vim_composer original in
          keys t command;
          if S.popup_active t then esc t;
          esc t;
          let ok =
            text_is t edited
            && List.length t.S.undo_stack = 1
          in
          keys t "u";
          let undone =
            text_is t original && t.S.cursor = 0
          in
          ctrl_r t;
          ok && undone && text_is t edited)
        [
          ("one two", "cwX", "X two");
          ("abc", "iXYZ", "XYZabc");
          ("", "i/review", "/review");
          ("one two", "c/two\nX", "Xtwo");
          ("one two", "d/two\n", "two");
          ("abc-def", "df-", "def");
          ("abc-def", "cf-X", "Xdef");
          ("a1!Bz", "4~", "A1!bz");
          ("a12Z", "~~u", "A12Z");
          ("a1", "~.u", "A1");
          ("123", "3~", "123");
        ] );
    ( "recovered_answers_undo_as_one_vim_edit",
      let one_answer answer =
        let t = vim_composer "abc" in
        keys t "iX";
        esc t;
        let before = S.snapshot t in
        S.append_recovered_drafts t answer;
        keys t "u";
        let ok1 = S.snapshot t = before in
        keys t ".";
        let ok2 = text_is t "XXabc" in
        let modes_ok =
          all_of
            (fun (command, mode, edited) ->
              let t = vim_composer "abc" in
              let before = S.snapshot t in
              keys t command;
              S.append_recovered_drafts t answer;
              let during =
                S.current_text_with_pending t
                = edited ^ "\n\n" ^ answer
                && S.vim_mode_label t = Some mode
              in
              esc t;
              let after = S.snapshot t in
              keys t "u";
              let undone = S.snapshot t = before in
              ctrl_r t;
              let redone = S.snapshot t = after in
              keys t "u";
              keys t ".";
              during && undone && redone && text_is t edited)
            [ ("iX", "Insert", "Xabc"); ("RX", "Replace", "Xbc") ]
        in
        let pending_ok =
          all_of
            (fun command ->
              let t = vim_composer "existing draft" in
              let before = S.snapshot t in
              keys t command;
              S.append_recovered_drafts t answer;
              let during =
                S.current_text_with_pending t
                = "existing draft\n\n" ^ answer
                && t.S.search_query = None
                && t.S.operator = None
              in
              let after = S.snapshot t in
              keys t "u";
              let undone = S.snapshot t = before in
              ctrl_r t;
              during && undone && S.snapshot t = after)
            [ ""; "d"; "/draft"; "?draft"; "d/draft"; "c?draft"; "y/draft" ]
        in
        let stored_ok =
          let t = vim_composer "abc" in
          S.record_history t "archived prompt";
          keys t "x";
          let before = S.snapshot t in
          keys t "d";
          ctrl_r t;
          keys t "archive";
          S.edit_stored_draft t (fun c ->
              S.append_recovered_drafts c answer);
          let preview =
            text_is t "archived prompt"
            && S.history_search_active t
          in
          esc t;
          let revealed =
            S.current_text_with_pending t = "bc\n\n" ^ answer
          in
          let after = S.snapshot t in
          keys t "u";
          let undone = S.snapshot t = before in
          ctrl_r t;
          preview && revealed && undone
          && S.snapshot t = after
        in
        ok1 && ok2 && modes_ok && pending_ok && stored_ok
      in
      one_answer "answer" && one_answer large_paste
      && all_of
           (fun command ->
             let t = vim_composer command in
             let before = S.snapshot t in
             S.append_recovered_drafts t "answer";
             let escaped =
               text_is t ("\\" ^ command ^ "\n\nanswer")
             in
             keys t "u";
             escaped && S.snapshot t = before)
           [ "!echo"; "/diff" ]
      &&
      let t = vim_composer "echo" in
      t.S.bash_mode <- true;
      let before = S.snapshot t in
      S.append_recovered_drafts t "answer";
      let escaped = text_is t "\\!echo\n\nanswer" in
      keys t "u";
      escaped && S.snapshot t = before
      &&
      (* D wording/state: recovered answer cancels search *)
      let t = vim_composer "existing draft" in
      keys t "d/draft";
      S.append_recovered_drafts t "answer";
      text_is t "existing draft\n\nanswer"
      && t.S.search_query = None && t.S.operator = None );
    ( "undo_preserves_repeat_and_pending_operator_bindings",
      let t = vim_composer "alpha beta gamma" in
      keys t "dw.u";
      let ok1 = text_is t "beta gamma" in
      keys t "u.";
      let ok2 = text_is t "beta gamma" in
      let t = vim_composer "one two" in
      t.S.bind_word_forward <- [ S.char_ev "u" ];
      keys t "duu";
      ok1 && ok2 && text_is t "one two" );
    ( "undo_and_redo_preserve_confirmed_vim_search",
      let t = vim_composer "alpha beta alpha" in
      keys t "/alpha\n0xun";
      let ok1 = text_is t "alpha beta alpha" && t.S.cursor = 11 in
      keys t "0";
      let _ = S.handle_paste t "Z" in
      keys t "n";
      let ok2 =
        text_is t "Zalpha beta alpha" && t.S.cursor = 12
      in
      keys t "u";
      ctrl_r t;
      keys t "n";
      ok1 && ok2 && text_is t "Zalpha beta alpha"
      && t.S.cursor = 1 );
    ( "externally_canceled_search_operator_finishes_the_undo_transaction",
      let t = vim_composer "abc" in
      keys t "xd/";
      let cancelled = K.cancel_vim_search t in
      keys t "uxu";
      let ok = text_is t "abc" in
      ctrl_r t;
      cancelled && ok && text_is t "bc" );
    ( "normal_mode_explicit_paste_is_its_own_edit_and_replaces_stale_redo",
      let t = vim_composer "abc" in
      keys t "x";
      let _ = S.handle_paste t "Z" in
      let ok1 = text_is t "Zbc" in
      keys t "u";
      let ok2 = text_is t "bc" in
      keys t "u";
      let ok3 = text_is t "abc" in
      let _ = S.handle_paste t "Z" in
      let ok4 =
        text_is t "Zabc" && t.S.redo_stack = []
      in
      ctrl_r t;
      let ok5 =
        text_is t "Zabc" && not (S.history_search_active t)
      in
      keys t "u";
      let ok6 = text_is t "abc" in
      ctrl_r t;
      ok1 && ok2 && ok3 && ok4 && ok5 && ok6
      && text_is t "Zabc" );
    ( "normal_mode_direct_insert_and_image_attachment_are_undoable",
      let t = vim_composer "abc" in
      keys t "xu";
      S.insert_str t "Z";
      let ok1 = text_is t "Zabc" && t.S.redo_stack = [] in
      keys t "u";
      let ok2 = text_is t "abc" in
      ctrl_r t;
      let ok3 = text_is t "Zabc" in
      keys t "u";
      S.attach_image t "example.png";
      let with_image = S.snapshot t in
      let ok4 =
        t.S.local_images = [ "example.png" ]
        && t.S.redo_stack = []
      in
      keys t "u";
      let ok5 = text_is t "abc" && t.S.local_images = [] in
      ctrl_r t;
      let ok6 = S.snapshot t = with_image in
      keys t "u\nABC";
      let ok7 = text_is t "ABC" in
      esc t;
      keys t "u";
      let ok8 = S.is_empty t in
      keys t "u";
      ok1 && ok2 && ok3 && ok4 && ok5 && ok6 && ok7 && ok8
      && S.is_empty t );
    ( "deleting_a_selected_remote_image_is_one_undoable_vim_edit",
      all_of
        (fun code ->
          let t = vim_composer "abc" in
          let url = "https://example.com/remote.png" in
          S.set_remote_image_urls t [ url ];
          keys t "xu";
          let redo1 = List.length t.S.redo_stack = 1 in
          press t S.Up;
          let no_pending = t.S.pending = None in
          press t code;
          let deleted =
            t.S.remote_images = [] && t.S.redo_stack = []
          in
          keys t "u";
          let restored =
            t.S.remote_images = [ url ] && text_is t "abc"
          in
          ctrl_r t;
          redo1 && no_pending && deleted && restored
          && t.S.remote_images = [] && text_is t "abc")
        [ S.Delete; S.Backspace ] );
    ( "direct_edits_join_the_active_vim_insert_transaction",
      let t = vim_composer "abc" in
      S.enable_vim_in_insert_mode t;
      let _ = S.handle_paste t "ABC" in
      S.attach_image t "example.png";
      keys t "D";
      esc t;
      let edited = S.snapshot t in
      let one = List.length t.S.undo_stack = 1 in
      keys t "u";
      let undone = text_is t "abc" && t.S.local_images = [] in
      ctrl_r t;
      one && undone && S.snapshot t = edited );
    ( "vim_search_query_paste_does_not_invalidate_draft_redo",
      let t = vim_composer "alpha beta alpha" in
      keys t "xu/";
      let _ = S.handle_paste t "beta" in
      let ok =
        text_is t "alpha beta alpha"
        && t.S.search_query = Some ("/", "beta")
        && t.S.pending = None
      in
      esc t;
      ctrl_r t;
      ok && text_is t "lpha beta alpha" );
    ( "vim_redo_keeps_its_binding_when_history_is_empty",
      let t = vim_composer "abc" in
      let before = S.snapshot t in
      ctrl_r t;
      let ok1 =
        S.snapshot t = before
        && not (S.history_search_active t)
      in
      keys t "xu";
      let ok2 = text_is t "abc" in
      ctrl_r t;
      let ok3 =
        text_is t "bc" && not (S.history_search_active t)
      in
      let after = S.snapshot t in
      ctrl_r t;
      let ok4 =
        S.snapshot t = after
        && S.vim_mode_label t = Some "Normal"
        && not (S.history_search_active t)
      in
      let original =
        String.make (S.max_undo_bytes / 2 + 1) 'a'
      in
      let t = vim_composer original in
      keys t "xu";
      let redo_kept =
        all_of
          (fun command ->
            keys t command;
            esc t;
            List.length t.S.redo_stack = 1)
          [ "d"; "i" ]
      in
      ctrl_r t;
      let ok5 =
        text_is t (String.sub original 1 (String.length original - 1))
        && not (S.history_search_active t)
      in
      keys t "uiZ";
      esc t;
      let ok6 = t.S.redo_stack = [] in
      keys t "x";
      let ok7 = List.length t.S.undo_stack = 1 in
      keys t "u";
      ok1 && ok2 && ok3 && ok4 && redo_kept && ok5 && ok6
      && ok7 && text_is t ("Z" ^ original) );
    ( "ctrl_r_searches_history_in_insert_and_non_vim_modes",
      let t = vim_composer "draft" in
      keys t "i";
      ctrl_r t;
      let ok1 = S.history_search_active t in
      esc t;
      let ok2 = S.vim_mode_label t = Some "Insert" in
      S.set_vim_enabled t false;
      ctrl_r t;
      ok1 && ok2 && S.history_search_active t );
    ( "removing_the_shell_prefix_is_its_own_undoable_edit",
      let t = vim_composer "" in
      keys t "!foo";
      esc t;
      keys t "0";
      let before = S.snapshot t in
      press t S.Backspace;
      let removed = text_is t "foo" in
      keys t "u";
      removed && S.snapshot t = before );
    ( "canceled_reverse_history_preview_preserves_vim_undo_and_repeat",
      let t = vim_composer "alpha beta alpha" in
      t.S.bind_vim_redo <- [];
      S.record_history t "archived prompt";
      keys t "/alpha\n0x";
      ctrl_r t;
      keys t "archive";
      let preview = text_is t "archived prompt" in
      esc t;
      let restored = text_is t "lpha beta alpha" in
      keys t "u";
      let undone = text_is t "alpha beta alpha" in
      keys t ".";
      let repeated = text_is t "lpha beta alpha" in
      keys t "n";
      preview && restored && undone && repeated
      && t.S.cursor = 10 );
    ( "canceled_history_preview_preserves_active_vim_commands",
      all_of
        (fun query ->
          all_of
            (fun (command, edited) ->
              let t = vim_composer "alpha beta" in
              S.record_history t "archived prompt";
              keys t command;
              ctrl_r t;
              keys t query;
              esc t;
              (if command = "RX" then begin
                 press t S.Backspace;
                 if not (text_is t "alpha beta") then
                   failwith "replace recovery";
                 keys t "X"
               end);
              keys t "Y";
              esc t;
              let ok = text_is t edited in
              keys t "u.";
              ok && text_is t edited)
            [
              ("iX", "XYalpha beta");
              ("cwX", "XY beta");
              ("RX", "XYpha beta");
            ])
        [ ""; "archive"; "missing" ] );
    ( "accepted_reverse_history_preview_starts_a_fresh_vim_edit_history",
      let t = vim_composer "abc" in
      S.record_history t "archived prompt";
      keys t "xiX";
      ctrl_r t;
      keys t "archive\n";
      let ok =
        text_is t "archived prompt"
        && not (S.history_search_active t)
      in
      esc t;
      keys t "u.";
      ok && text_is t "archived prompt" );
    ( "undo_and_redo_use_configured_bindings_and_support_unbinding",
      let t = vim_composer "abc" in
      K.set_vim_undo_binding t [ S.char_ev "z" ] ~explicit:true;
      K.set_vim_redo_binding t [ S.char_ev "v" ] ~explicit:true;
      keys t "xu";
      let ok1 = text_is t "bc" in
      keys t "z";
      let ok2 = text_is t "abc" in
      keys t "v";
      let ok3 = text_is t "bc" in
      keys t "z";
      K.set_vim_undo_binding t [] ~explicit:true;
      K.set_vim_redo_binding t [] ~explicit:true;
      keys t "xzv";
      let ok4 = text_is t "bc" in
      (* history-search binding wins until vim undo is
         explicitly configured on the same key *)
      let t = vim_composer "abc" in
      keys t "xu";
      K.set_history_search_binding t [ S.char_ev "u" ] ~explicit:true;
      keys t "u";
      let ok5 = S.history_search_active t in
      esc t;
      K.set_vim_undo_binding t [ S.char_ev "u" ] ~explicit:true;
      keys t "u";
      let ok6 = not (S.history_search_active t) in
      let t = vim_composer "abc" in
      keys t "xu";
      K.set_history_search_binding t [ S.ctrl_char "r" ] ~explicit:true;
      K.set_vim_redo_binding t [] ~explicit:true;
      ctrl_r t;
      let ok7 = S.history_search_active t in
      esc t;
      K.set_vim_redo_binding t [ S.ctrl_char "r" ] ~explicit:true;
      ctrl_r t;
      let ok8 =
        (not (S.history_search_active t)) && text_is t "bc"
      in
      ctrl_r t;
      let ok9 = not (S.history_search_active t) in
      let t = vim_composer "abc" in
      t.S.bind_submit <- [ S.char_ev "u" ];
      let submitted = char_key t "u" in
      ok1 && ok2 && ok3 && ok4 && ok5 && ok6 && ok7 && ok8
      && ok9 && submitted = S.Submitted "abc" );
    ( "undo_and_redo_restore_deleted_large_paste_payload",
      let t = vim_composer "alpha " in
      S.set_cursor t 6;
      keys t "i";
      let _ = S.handle_paste t large_paste in
      esc t;
      let before = S.snapshot t in
      keys t "x";
      let deleted =
        text_is t "alpha " && t.S.pending_pastes = []
      in
      keys t "u";
      let restored =
        S.snapshot t = before
        && S.current_text_with_pending t = "alpha " ^ large_paste
      in
      ctrl_r t;
      deleted && restored && text_is t "alpha "
      && t.S.pending_pastes = [] );
    ( "undo_and_redo_restore_deleted_image_attachment",
      let t = vim_composer "alpha " in
      S.set_cursor t 6;
      S.attach_image t "example.png";
      S.set_cursor t 6;
      let before = S.snapshot t in
      keys t "RX";
      ctrl_r t;
      esc t;
      press t S.Backspace;
      let recovered =
        S.snapshot t
        = { before with S.svim_normal = false }
      in
      esc t;
      S.set_cursor t 6;
      keys t "x";
      let deleted =
        text_is t "alpha " && t.S.local_images = []
      in
      keys t "u";
      let restored = S.snapshot t = before in
      ctrl_r t;
      recovered && deleted && restored && text_is t "alpha "
      && t.S.local_images = [] );
    ( "vim_replace_yank_preserves_existing_image_and_recovers_atomically",
      let t = vim_composer "" in
      keys t "i";
      S.attach_image t "killed.png";
      ignore (key t (S.ctrl_char "u"));
      S.attach_image t "existing.png";
      keys t "abcdefghij";
      let before = (S.current_text t, t.S.local_images) in
      esc t;
      keys t "0R";
      ignore (key t (S.ctrl_char "y"));
      press t S.Backspace;
      (S.current_text t, t.S.local_images) = before );
    ( "find_jump_and_search_navigation_never_snapshot_the_draft",
      let t = vim_composer "alpha beta\nalpha gamma" in
      let no_snapshot =
        all_of
          (fun ch ->
            (* begin_vim_edit equivalent: navigation keys *)
            let t2 = vim_composer "alpha beta\nalpha gamma" in
            ignore (char_key t2 ch);
            t2.S.pending = None)
          [ "f"; "F"; "G"; "/"; "?"; "n"; "N" ]
      in
      let commands_ok =
        all_of
          (fun command ->
            let text = "alpha beta\nalpha gamma" in
            let t = vim_composer text in
            let ok =
              all_of
                (fun (_, ch) ->
                  if ch = "\n" then press t S.Enter
                  else ignore (char_key t ch);
                  t.S.pending = None && t.S.undo_stack = [])
                (S.chars_of command)
            in
            ok && text_is t text)
          [ "llwbh0$"; "fb"; "Fa"; "G"; "/beta\nnN"; "?alpha\n" ]
      in
      t.S.bind_vim_redo <- [];
      S.record_history t "alpha archived";
      ctrl_r t;
      keys t "alpha";
      let preview =
        text_is t "alpha archived" && t.S.pending = None
        && t.S.undo_stack = []
      in
      esc t;
      no_snapshot && commands_ok && preview
      && text_is t "alpha beta\nalpha gamma" );
    ( "vim_replace_preserves_slash_completion_and_dispatch",
      let t = vim_composer "" in
      keys t "R/dif";
      press t S.Tab;
      let completed = text_is t "/diff " in
      let result = key t (S.ev S.Enter) in
      completed && result = S.Command "Diff" );
    ( "vim_replace_backspace_restores_characters_in_new_slash_element",
      let t = vim_composer "abcde tail" in
      keys t "R/diff";
      let payloads = K.element_payloads t = [ "/diff" ] in
      let steps =
        all_of
          (fun (expected, cursor) ->
            press t S.Backspace;
            text_is t expected && t.S.cursor = cursor)
          [ ("/dife tail", 4); ("/dide tail", 3) ]
      in
      payloads && steps );
    ( "vim_replace_delete_backward_restores_characters_hidden_by_prompt_prefixes",
      let t = vim_composer "ébc" in
      keys t "R!";
      ignore (key t (S.ctrl_char "h"));
      text_is t "ébc" && t.S.cursor = 0 );
    ( "vim_editing_modes_use_the_same_large_and_image_paste_handling",
      let dir = temp_dir () in
      let path = dir ^ "/image.png" in
      write_file path png_bytes;
      all_of
        (fun pasted ->
          let insert = vim_composer "next" in
          keys insert "i";
          let _ = S.handle_paste insert pasted in
          let replace = vim_composer "next" in
          keys replace "R";
          let _ = S.handle_paste replace pasted in
          let a = S.snapshot insert in
          let b = S.snapshot replace in
          (* staged image copies differ by path; compare
             shape, then clean both copies *)
          let same_shape =
            a.S.stext = b.S.stext
            && List.length a.S.slocal = List.length b.S.slocal
            && a.S.spending = b.S.spending
          in
          List.iter
            (fun p -> try Sys.remove p with _ -> ())
            (a.S.slocal @ b.S.slocal);
          same_shape)
        [ large_paste; path ] );
    ( "vim_replace_paste_bursts_preserve_overwritten_text_and_repeat",
      all_of
        (fun pasted ->
          let t = vim_composer "abcd" in
          keys t "R";
          S.set_disable_paste_burst t false;
          clock := 0;
          List.iter
            (fun (_, ch) ->
              ignore
                (K.handle_input_basic_with_time t ~now_ms:0
                   (S.char_ev ch)))
            (S.chars_of pasted);
          let bursting = S.is_in_paste_burst t in
          let _ =
            S.handle_paste_burst_flush t S.paste_flush_delay_ms
          in
          let flushed = text_is t (pasted ^ "d") in
          esc t;
          keys t "u.";
          bursting && flushed && text_is t (pasted ^ "d"))
        [ "XYZ"; "日\u{3000}語" ] );
    ( "vim_replace_completion_preserves_suffix",
      all_of
        (fun (text, cursor, command, path) ->
          let t = vim_composer text in
          S.set_cursor t cursor;
          keys t command;
          S.insert_selected_file_path t (0, 3) path;
          S.sync_popups t;
          let completed =
            text_is t (path ^ "  next")
            && t.S.cursor = String.length path + 1
          in
          press t S.Backspace;
          completed && text_is t (path ^ " next")
          && t.S.cursor = String.length path)
        [
          ("@ma next", 3, "R", "src/main.rs");
          ("abc next", 0, "R@ma", "ma");
        ] );
    ( "external_editor_import_preserves_replace_backspace_recovery",
      let t = vim_composer "old" in
      keys t "RX";
      S.apply_external_edit t "abc";
      S.set_cursor t 1;
      press t S.Backspace;
      let ok1 = text_is t "bc" in
      ignore (char_key t "X");
      press t S.Backspace;
      ok1 && text_is t "bc"
      && S.vim_mode_label t = Some "Replace" );
    ( "repeated_deletion_leaves_exposed_bang_literal",
      let t = vim_composer "Yes! I agree." in
      keys t "x..";
      let literal = S.snapshot t in
      keys t "u";
      ctrl_r t;
      let ok =
        S.snapshot t = literal
        && text_is t "! I agree." && not t.S.bash_mode
      in
      keys t "x";
      ok && text_is t " I agree." );
    ( "cancelled_history_search_preserves_literal_bang_draft",
      let t = vim_composer "x!echo hello" in
      S.set_vim_enabled t false;
      press t S.Delete;
      let literal = S.snapshot t in
      ctrl_r t;
      esc t;
      let ok = S.snapshot t = literal in
      let result = key t (S.ev S.Enter) in
      ok && result = S.Queued ("!echo hello", S.Literal) );
    ( "editor_actions_insert_shell_prefixes",
      let t = vim_composer "x!echo hi" in
      S.set_vim_enabled t false;
      press t S.Right;
      ignore (key t (S.ctrl_char "k"));
      press t S.Backspace;
      ignore (key t (S.ctrl_char "y"));
      let ok1 = text_is t "!echo hi" && t.S.bash_mode in
      let ok2 =
        all_of
          (fun (commands, expected) ->
            let t = vim_composer "xxecho hi" in
            keys t commands;
            text_is t expected && t.S.bash_mode)
          [ ("r!", "!xecho hi"); ("lr!0.", "!!echo hi") ]
      in
      ok1 && ok2 );
    ( "ordinary_composer_undo_redo_restores_grouped_typing_and_paste",
      let t = composer () in
      clock := 0;
      List.iter
        (fun ch ->
          ignore (char_key t ch);
          let _ =
            S.handle_paste_burst_flush t
              (!clock + S.paste_flush_delay_ms)
          in
          clock := !clock + 20)
        [ "d"; "r" ];
      S.set_disable_paste_burst t true;
      keys t "aft";
      press t S.Backspace;
      press t S.F7;
      let ok1 = text_is t "draft" in
      let _ = S.handle_paste t large_paste in
      press t S.F7;
      press t S.F7;
      let ok2 = text_is t "" in
      ignore (key t { (S.ev S.F7) with S.shift = true });
      ignore (key t { (S.ev S.F7) with S.shift = true });
      S.clear_for_ctrl_c t;
      press t S.F7;
      press t S.F7;
      S.set_vim_enabled t true;
      keys t "u";
      let ok3 = text_is t "" in
      ctrl_r t;
      S.set_vim_enabled t false;
      let t = composer () in
      S.set_disable_paste_burst t true;
      let original = String.make 70 'a' in
      S.set_text_content t original;
      S.set_cursor t 70;
      for _ = 1 to 65 do
        press t S.Backspace
      done;
      keys t "x";
      press t S.F7;
      let ok4 = text_is t "aaaaa" in
      press t S.F7;
      let ok5 = text_is t original in
      ignore (key t { (S.ev S.F7) with S.shift = true });
      ok1 && ok2 && ok3 && ok4 && ok5 && text_is t "aaaaa" );
    ( "detected_paste_is_separate_from_preceding_typing",
      let cases =
        [
          ([ S.Char "X"; S.Char "Y" ], "XY");
          ([ S.Char "X"; S.Enter; S.Char "Y" ], "X\nY");
          ([ S.Char "X"; S.Tab; S.Char "Y" ], "X\tY");
        ]
      in
      let ok1 =
        all_of
          (fun (input, pasted) ->
            let t = composer () in
            clock := 0;
            ignore (char_key t "a");
            let _ =
              S.handle_paste_burst_flush t
                (!clock + S.paste_flush_delay_ms)
            in
            clock := !clock + 20;
            List.iter
              (fun code ->
                clock := !clock + 1;
                ignore
                  (K.handle_input_basic_with_time t
                     ~now_ms:!clock (S.ev code)))
              input;
            press t S.F7;
            let undone = text_is t "a" in
            ignore (key t { (S.ev S.F7) with S.shift = true });
            undone && text_is t ("a" ^ pasted))
          cases
      in
      let t = composer () in
      S.set_text_content t "abcdef";
      S.set_cursor t 1;
      K.set_selection t (Some (1, 3));
      let before = S.snapshot t in
      keys t "日\u{3000}語";
      press t S.F7;
      let undone = S.snapshot t = before in
      ignore (key t { (S.ev S.F7) with S.shift = true });
      ok1 && undone && text_is t "a日\u{3000}語def" );
    ( "deferred_command_preserves_undo_until_consumed",
      all_of
        (fun command ->
          let t = composer () in
          let _ = S.handle_paste t command in
          let result = key t (S.ev S.Enter) in
          let is_command =
            match result with S.Command _ -> true | _ -> false
          in
          press t S.F7;
          is_command && text_is t "")
        [ "/review"; "/fork" ] );
    ( "disabling_ordinary_undo_discards_vim_redo_on_mode_change",
      let t = vim_composer "abc" in
      t.S.undo_enabled <- false;
      keys t "x";
      keys t "u";
      S.set_vim_enabled t false;
      keys t "z";
      let answer = S.current_text t in
      S.set_vim_enabled t true;
      ctrl_r t;
      text_is t answer );
    ( "altgr_delete_word_is_an_undoable_deletion",
      (* C platform-blocked: cfg(windows) arm, skip-counted
         in the census; this pin only records the skip *)
      Sys.os_type <> "Win32" );
    ( "vim_put_keeps_an_exposed_bang_literal_on_submission",
      all_of
        (fun commands ->
          let t = vim_composer "x!echo hello" in
          keys t commands;
          key t (S.ev S.Enter)
          = S.Queued ("!echo hello", S.Literal))
        [ "xddp"; "xddpu."; "xddP"; "xddPu."; "xDP"; "xDPu." ] );
    ( "linewise_put_fills_empty_composer_and_supports_undo_repeat",
      let t = vim_composer "testing" in
      keys t "ddp";
      let ok1 = text_is t "testing" && t.S.cursor = 0 in
      keys t "u";
      let ok2 = text_is t "" in
      keys t ".";
      ok1 && ok2 && text_is t "testing" && t.S.cursor = 0 );
    ( "vim_put_preserves_recalled_literal_slash",
      all_of
        (fun (text, command, literal) ->
          let t = vim_composer "" in
          S.set_text_content t text;
          t.S.literal_slash <- literal;
          S.enter_vim_normal_mode t;
          S.set_cursor t 0;
          keys t command;
          text_is t text
          && S.slash_commands_enabled t = not literal)
        [
          ("/quit", "ddp", true);
          ("/quit", "ddp", false);
          ("/quit", "ddP", true);
          ("/quit", "ddP", false);
          ("/quit", "0DP", true);
          ("/quit\nother", "ggddP", true);
        ] );
    ( "paste_before_keeps_a_literal_slash_when_later_exposed",
      let t = vim_composer "/quit\nalpha\nbeta" in
      t.S.literal_slash <- true;
      keys t "dd";
      S.set_cursor t (String.length "alpha\n");
      keys t "P";
      let ok1 = text_is t "alpha\n/quit\nbeta" in
      S.set_cursor t 0;
      keys t "dd";
      ok1 && text_is t "/quit\nbeta"
      && not (S.slash_commands_enabled t) );
    ( "expired_count_before_undo_preserves_redo_after_movement",
      let t = vim_composer "abc" in
      clock := 0;
      keys t "x2";
      clock := !clock + 10_000;
      keys t "ul";
      let ok = text_is t "abc" in
      ctrl_r t;
      ok && text_is t "bc" );
    ( "shell_prefix_backspace_cancels_bare_count",
      let t = vim_composer "echo hello world" in
      t.S.bash_mode <- true;
      keys t "2";
      press t S.Backspace;
      keys t "dw";
      text_is t "hello world" );
    ( "explicit_paste_cancels_bare_count_and_keeps_undo_separate",
      let t = vim_composer "abc" in
      keys t "2";
      let _ = S.handle_paste t "X" in
      keys t "x";
      let ok1 = text_is t "Xbc" in
      keys t "u";
      let ok2 = text_is t "Xabc" in
      keys t "u";
      ok1 && ok2 && text_is t "abc" );
    ( "zero_bound_to_repeat_still_extends_decimal_counts",
      let t = vim_composer "abcdefghijkl" in
      t.S.bind_line_start <- [ S.char_ev "z" ];
      t.S.bind_repeat <- [ S.char_ev "0" ];
      keys t "10x";
      let ok1 = text_is t "kl" in
      keys t "0";
      ok1 && text_is t "" );
  ]

(* ---- slash_argument_tests (6 A + 8 B + 3 D) ---- *)

let set_named_draft t text cursor =
  S.set_text_clearing_elements t text;
  S.set_cursor t cursor;
  S.sync_popups t

let argument_popup_active t =
  match t.S.popup with S.Argument_popup _ -> true | _ -> false

let slash_argument_pins =
  [
    ( "slash_argument_completion_and_dismissal",
      let t = composer () in
      S.set_disable_paste_burst t true;
      set_named_draft t "/raw" 4;
      press t S.Tab;
      let ok1 =
        text_is t "/raw " && argument_popup_active t
        && S.popup_lines t = [ "› on"; "  off" ]
      in
      press t S.Down;
      press t S.Tab;
      let ok2 = text_is t "/raw off" && not (S.popup_active t) in
      set_named_draft t "/raw o" 6;
      press t S.Esc;
      S.sync_popups t;
      let ok3 = not (S.popup_active t) in
      ignore (char_key t "n");
      ok1 && ok2 && ok3 && argument_popup_active t );
    ( "removing_the_recalled_slash_enables_the_exposed_command",
      let t = composer () in
      S.set_text_content t "//raw off";
      t.S.literal_slash <- true;
      S.set_cursor t 0;
      press t S.Delete;
      press t S.End;
      key t (S.ev S.Enter)
      = S.Command_with_args ("Raw", "off") );
    ( "slash_argument_completion_preserves_tail_and_enter_submits_literal",
      let t = composer () in
      set_named_draft t "/mcp loX server\nmore" 7;
      press t S.Tab;
      let ok1 = text_is t "/mcp login server\nmore" in
      set_named_draft t "/raw o" 6;
      S.sync_popups t;
      ok1
      && key t (S.ev S.Enter)
         = S.Command_with_args ("Raw", "o") );
    ( "slash_mcp_login_opens_before_names_arrive",
      let t = composer () in
      S.set_disable_paste_burst t true;
      let drafts_ok =
        all_of
          (fun draft ->
            set_named_draft t draft (String.length draft);
            S.popup_active t)
          [ "/mc"; "/mcp"; "/mcp "; "/mcp l"; "/mcp login" ]
      in
      let no_fetch = S.drain_fetch_events t = [] in
      S.set_task_running t true;
      ignore (char_key t " ");
      match S.drain_fetch_events t with
      | [ (request_id, None) ] ->
          let tab_result = key t (S.ev S.Tab) in
          let loading =
            S.popup_lines t = [ "Loading MCP servers…" ]
          in
          keys t "sam";
          let no_refetch = S.drain_fetch_events t = [] in
          S.on_mcp_server_names t request_id
            (Some [ "other"; "sample-db"; "sample-files" ]);
          S.sync_popups t;
          press t S.Down;
          let selected =
            S.popup_lines t = [ "  sample-db"; "› sample-files" ]
          in
          let tab2 = key t (S.ev S.Tab) in
          let completed =
            text_is t "/mcp login sample-files"
            && not (S.popup_active t)
          in
          let draft = "/mcp login samX\nimportant" in
          set_named_draft t draft
            (String.length "/mcp login samX\n");
          (match S.drain_fetch_events t with
           | [ (request_id, None) ] ->
               S.on_mcp_server_names t request_id
                 (Some [ "sample-files" ]);
               S.sync_popups t;
               let tab3 = key t (S.ev S.Tab) in
               let unchanged = text_is t draft in
               set_named_draft t draft
                 (String.length "/mcp login sam");
               let tab4 = key t (S.ev S.Tab) in
               drafts_ok && no_fetch
               && tab_result = S.No_result && loading
               && no_refetch && selected && tab2 = S.No_result
               && completed && tab3 = S.No_result && unchanged
               && tab4 = S.No_result
               && text_is t "/mcp login sample-files\nimportant"
           | _ -> false)
      | _ -> false );
    ( "slash_mcp_login_empty_and_stale_results_do_not_dismiss_or_reopen_picker",
      let cases_ok =
        all_of
          (fun names ->
            let t = composer () in
            S.set_task_running t true;
            let draft = "\n/mcp login sam" in
            set_named_draft t draft (String.length draft);
            match S.drain_fetch_events t with
            | [ (request_id, None) ] ->
                S.on_mcp_server_names t request_id names;
                S.sync_popups t;
                let tab_result = key t (S.ev S.Tab) in
                let stays =
                  tab_result = S.No_result
                  && S.popup_active t && text_is t draft
                in
                press t S.Esc;
                S.on_mcp_server_names t request_id
                  (Some [ "sample-files" ]);
                S.sync_popups t;
                let closed = not (S.popup_active t) in
                let queued = key t (S.ev S.Tab) in
                stays && closed
                && (match queued with
                    | S.Queued _ -> true
                    | _ -> false)
            | _ -> false)
          [ None; Some []; Some [ "other" ] ]
      in
      let t = composer () in
      let draft = "/mcp verbose " in
      set_named_draft t draft (String.length draft);
      cases_ok
      && key t (S.ev S.Tab)
         = S.Command_with_args ("Mcp", "verbose") );
    ( "slash_mcp_login_scope_change_rejects_old_names_and_preserves_settings",
      let t = composer () in
      let empty = "/mcp LOGIN  --environment=env-b" in
      set_named_draft t empty (String.length "/mcp LOGIN ");
      let fetch_env_b () =
        match S.drain_fetch_events t with
        | [ (id, Some "env-b") ] -> Some id
        | _ -> None
      in
      match fetch_env_b () with
      | None -> false
      | Some old ->
          S.invalidate_mcp_server_names t;
          let draft = "/mcp LOGIN 'Team --ops' --environment=env-b" in
          set_named_draft t draft (String.length "/mcp LOGIN 'Team");
          S.on_mcp_server_names t old (Some [ "Team stale" ]);
          S.sync_popups t;
          press t S.Tab;
          let stale_rejected = text_is t draft in
          (match fetch_env_b () with
           | None -> false
           | Some request_id ->
               S.on_mcp_server_names t request_id
                 (Some [ "Team notes" ]);
               S.sync_popups t;
               press t S.Tab;
               let completed =
                 text_is t
                   "/mcp LOGIN 'Team notes' --environment=env-b"
               in
               let draft = "/mcp login --environment env-b -- -" in
               set_named_draft t draft (String.length draft);
               (match fetch_env_b () with
                | None -> false
                | Some request_id ->
                    S.on_mcp_server_names t request_id
                      (Some [ "-sample" ]);
                    S.sync_popups t;
                    press t S.Tab;
                    let dash = text_is t (draft ^ "sample") in
                    let draft =
                      "/mcp login Team\nnotes --environment=env-b"
                    in
                    set_named_draft t draft
                      (String.length "/mcp login Team\nn");
                    (match fetch_env_b () with
                     | None -> false
                     | Some request_id ->
                         S.on_mcp_server_names t request_id
                           (Some [ "Team notes" ]);
                         S.sync_popups t;
                         let tab_result = key t (S.ev S.Tab) in
                         let multiline_unchanged =
                           tab_result = S.No_result
                           && text_is t draft
                         in
                         let draft = "/mcp login srv --enX=dev" in
                         set_named_draft t draft
                           (String.index draft 'X');
                         press t S.Tab;
                         stale_rejected && completed && dash
                         && multiline_unchanged
                         && text_is t
                              "/mcp login srv --environment=dev"))) );
    ( "slash_argument_popup_gives_modified_down_to_submit_binding",
      let t = composer () in
      let submit =
        { (S.ev S.Down) with S.ctrl = true; S.alt = true }
      in
      t.S.bind_submit <- [ submit ];
      set_named_draft t "/raw off" 8;
      argument_popup_active t
      && key t submit
         = S.Command_with_args ("Raw", "off") );
    ( "slash_argument_respects_catalog_and_unavailable_thread",
      let t = composer () in
      set_named_draft t "/usage " 7;
      let ok1 = not (S.popup_active t) in
      S.set_side_conversation_active t true;
      set_named_draft t "/mcp " 5;
      let ok2 = not (S.popup_active t) in
      S.set_side_conversation_active t false;
      set_named_draft t "/raw" 4;
      let _ = K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Tab) in
      let ok3 = argument_popup_active t in
      S.sync_popups t;
      let _ = K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Tab) in
      ok1 && ok2 && ok3 && text_is t "/raw on" );
    ( "named_settings_complete_names_and_both_value_forms",
      let t = composer () in
      all_of
        (fun (draft, expected) ->
          set_named_draft t draft (String.length draft);
          press t S.Tab;
          text_is t expected)
        [
          ( "/permissions p --reviewer=a",
            "/permissions p --reviewer=auto_review" );
          ( "/permissions p --reviewer a",
            "/permissions p --reviewer auto_review" );
          ("/statusline model --no-c", "/statusline model --no-colors");
          ("/model\u{a0}--sp", "/model\u{a0}--speed");
          ("/model\n--speed=s", "/model\n--speed=standard");
          ("/model --speed\n  s", "/model --speed\n  standard");
          ("/model\n\u{a0}--sp", "/model\n\u{a0}--speed");
          ("/mcp login 'a b' --e", "/mcp login 'a b' --environment");
        ] );
    ( "named_setting_completion_preserves_tail_and_respects_shell_context",
      let t = composer () in
      let draft = "/mcp login --enX=\"foo bar\" srv" in
      set_named_draft t draft (String.length "/mcp login --en");
      press t S.Tab;
      let ok1 =
        text_is t "/mcp login --environment=\"foo bar\" srv"
      in
      t.S.model_speeds <-
        [ (Some "other", [ "Fast lane" ]) ];
      set_named_draft t
        "/model --speed=f\u{a0}x --reasoning high other"
        (String.length "/model --speed=f");
      press t S.Tab;
      let ok2 =
        Codex_slash_prompt_args.shlex_split (S.current_text t)
        = Some
            [
              "/model";
              "--speed=Fast lane";
              "--reasoning";
              "high";
              "other";
            ]
      in
      let cursor = String.length "/model --spe" in
      set_named_draft t "/model --spe --reasoning=high" cursor;
      let shell_context_ok =
        all_of
          (fun (draft, cursor) ->
            set_named_draft t draft cursor;
            not (S.popup_active t))
          [
            ("/model --spe --speed=flex", cursor);
            ("/model --speed  flex", String.length "/model --speed ");
            ("/model --speed= flex", String.length "/model --speed=");
            ( "/model --speed # comment\nflex",
              String.length "/model --speed " );
            ("/title --cl -- model", String.length "/title --cl");
            ("/model --spe\n--speed=flex", cursor);
            ("/statusline --no-c=true", String.length "/statusline --no-c");
          ]
      in
      let draft = "/model --spe --rea" in
      set_named_draft t draft cursor;
      press t S.Esc;
      set_named_draft t draft (String.length draft);
      let reopened = argument_popup_active t in
      let guards_ok =
        all_of
          (fun draft ->
            set_named_draft t draft (String.length draft);
            not (S.popup_active t))
          [
            "/raw\no";
            "/model --speed=flex\n--spe";
            "/model -- --spe";
            "/model 'quoted --spe";
            "/model escaped\\ --spe";
            "/model --speed=flex --speed=s";
            "/model --speed=flex --speed s";
            "/statusline --colors --no-c";
            "/mcp verbose --env";
            "/mcp login sample-files --environment env-b";
            "/mcp 'login' server --env";
            "/model __codex_completion_probe__ # --spe";
          ]
      in
      set_named_draft t "/statusline -- model"
        (String.length "/statusline --");
      ok1 && ok2 && shell_context_ok && reopened && guards_ok
      && key t (S.ev S.Tab)
         = S.Command_with_args ("Statusline", "-- model") );
    ( "named_setting_popup_snapshot",
      let t = composer () in
      let draft = "/model --" in
      set_named_draft t draft (String.length draft);
      S.popup_lines t = [ "› --reasoning"; "  --speed" ] );
    ( "slash_argument_acceptance_revalidates_the_draft",
      let t = composer () in
      S.set_disable_paste_burst t true;
      set_named_draft t "/raw " 5;
      S.set_text_clearing_elements t "/ide ";
      S.set_cursor t 5;
      (* accept against the stale popup: revalidation
         must refuse *)
      let _ = S.accept_argument t in
      let ok1 = text_is t "/ide " in
      set_named_draft t "/raw " 5;
      let enter =
        K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Enter)
      in
      let _ = K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Tab) in
      ok1 && enter = S.Command "Raw" && text_is t ""
      && not (S.popup_active t) );
    ( "slash_argument_revalidates_restricted_mode_before_acceptance_and_redraw",
      let t = composer () in
      set_named_draft t "/mcp " 5;
      let ok1 = argument_popup_active t in
      let _ = K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Tab) in
      let ok2 = text_is t "/mcp " in
      S.sync_popups t;
      let ok3 = not (S.popup_active t) in
      let _ = K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Tab) in
      ok1 && ok2 && ok3 && text_is t "/mcp " );
    ( "slash_argument_respects_parent_owned_policy_before_acceptance",
      let t = composer () in
      set_named_draft t "/raw " 5;
      let ok1 = argument_popup_active t in
      S.set_parent_owned_thread t;
      S.sync_popups t;
      let ok2 = not (S.popup_active t) in
      let result = key t (S.ev S.Tab) in
      ok1 && ok2 && result = S.Command "Raw" && text_is t "" );
    ( "slash_argument_restricted_completion_retains_single_line_recovery_semantics",
      let t = composer () in
      set_named_draft t "/raw o\nmore" 6;
      let _ = K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Tab) in
      S.sync_popups t;
      (not (S.popup_active t)) && text_is t "/raw o\nmore" );
    ( "parent_owned_unavailable_thread_retains_argument_recovery",
      let t = composer () in
      S.set_parent_owned_thread t;
      set_named_draft t "/raw " 5;
      let ok1 = not (S.popup_active t) in
      let _ = K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Null) in
      S.sync_popups t;
      let ok2 = argument_popup_active t in
      let _ = K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Tab) in
      let ok3 = text_is t "/raw on" in
      ok1 && ok2 && ok3
      && K.handle_restricted_key t ~now_ms:(tick 10) (S.ev S.Enter)
         = S.Command_with_args ("Raw", "on") );
    ( "slash_tab_completion_moves_cursor_to_end",
      let t = composer () in
      clock := 0;
      (* humanlike: flush between chars *)
      List.iter
        (fun ch ->
          ignore (char_key t ch);
          let _ =
            S.handle_paste_burst_flush t
              (!clock + S.paste_flush_delay_ms)
          in
          clock := !clock + 50)
        [ "/"; "c" ];
      press t S.Tab;
      text_is t "/compact "
      && t.S.cursor = String.length (S.current_text t) );
  ]

let all_pins =
  completion_pins @ edit_history_pins @ paste_pins
  @ slash_argument_pins
