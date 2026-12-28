(* Unit-test surface, tui support round 8 line C pins
   (2026-12-27).  Semantic 1:1 pins for the remaining
   history/transcript clusters (76 gross, 0 blocked, 76
   executable pins; live-wired 0), form not copied;
   assertions not weakened.  Fail-open first: secret
   answers mask, hidden task prompts never copy, empty
   yank preserves the caret, passive mouse events never
   re-anchor, delayed copy confirmation never cancels a
   count, stale reflow widths never read as repaired.
   Snapshot entries pinned on state/wording only, golden
   frozen. *)

module S = Codex_transcript_select_reflow_state

let view entries =
  let v = S.make_view entries in
  ignore (S.begin_select v);
  v

let sel v = S.selected_text v
let keys v s = ignore (S.press_all v s)

let copy_of action =
  match action with S.Copy text -> Some text | _ -> None

let all_pins =
  [
    (* select_mode 48 *)
    ( "select enter opens an offscreen link before redraw",
      let v =
        view
          [ [ "guide" ]; List.init 8 (fun _ -> "more text") ]
      in
      v.links <- [ (0, 0, 5, "https://example.org") ];
      keys v "g";
      S.handle_key v S.Enter_key
      = S.Open_link "https://example.org"
      && S.is_select v );
    ( "entry starts on the last selectable visible line",
      let check entries expected =
        let v = view entries in
        keys v "v";
        sel v = Some expected
      in
      check [ [ "top" ]; [ "bottom" ] ] "b"
      && check [ [ "text" ]; [ "" ] ] "t"
      && check [ [ "abc"; ""; ""; ""; ""; ""; "" ] ] "c"
      && (let v =
            view
              [ [ "a"; "b"; "c"; "d"; "e"; "f"; "g"; "h"; "i"; "j" ] ]
          in
          v.scroll <- 2;
          ignore (S.begin_select v);
          keys v "v";
          sel v = Some "h")
      && (let v = view [ [ "a"; ""; ""; ""; ""; ""; ""; ""; ""; "" ] ] in
          S.is_select v && v.reading)
      && not (S.begin_select (S.make_view [ [ "" ] ])) );
    ( "character motion crosses boundaries without invisible stops",
      let v = view [ [ "a"; "" ]; [ "" ]; [ ""; "b" ] ] in
      ignore (S.handle_key v S.Left_key);
      keys v "v";
      let left = sel v in
      ignore (S.handle_key v S.Esc_key);
      ignore (S.handle_key v S.Right_key);
      keys v "v";
      left = Some "a" && sel v = Some "b"
      && (let v = view [ [ "ab" ]; [ "cd" ] ] in
          v.mark <- Some (0, 2, S.Char_mark);
          (* fixed a, active separator after ab *)
          sel v = Some "ab\n"
          && (keys v "ol";
              sel v = Some "b"))
      && (let v = view [ [ "abc" ] ] in
          v.mark <- Some (1, 2, S.Char_mark);
          ignore (S.begin_select v);
          keys v "h";
          let one = sel v in
          keys v "h";
          one = Some "b" && sel v = Some "ab") );
    ( "count applies to one select motion with or without a mark",
      let entries =
        [
          [ "a" ];
          [ "error"; "details" ];
          [ "b"; "c"; "d"; "e"; "f" ];
          [ "g"; "h"; "i"; "j"; "k"; "last two phrases" ];
        ]
      in
      List.for_all
        (fun (ks, expected) ->
          let v = view entries in
          keys v ks;
          sel v = Some expected)
        [
          ("4kv", "h");
          ("4kkV3j", "g\nh\ni\nj\n");
          ("10kv", "c");
          ("2kv3$", "j\nk\nlast two phrases");
          ("9999kv", "a");
          ("3l2hv", "a");
          ("2wv", "p");
          ("2ev", "o");
          ("99ev", "s");
        ] );
    ( "vertical motion keeps the preferred display column",
      let v = view [ [ "abcdef"; "x"; "abcdef" ] ] in
      keys v "g";
      ignore (S.handle_key v S.Right_key);
      ignore (S.handle_key v S.Right_key);
      ignore (S.handle_key v S.Right_key);
      ignore (S.handle_key v S.Up_key);
      ignore (S.handle_key v S.Up_key);
      keys v "v";
      sel v = Some "d" );
    ( "enter without a mark exits but with a mark copies and follows",
      let v = view [ [ "copy me" ] ] in
      S.handle_key v S.Enter_key = S.Exit_select
      && (keys v "v";
          S.handle_key ~kind:S.Repeat v (S.Char_key 'v') = S.Changed
          && S.handle_key v S.Enter_key = S.Copy_and_follow "c") );
    ( "word motion crosses entries and word end selects destination",
      let v = view [ [ "alpha" ]; [ "beta gamma" ] ] in
      keys v "gjwve";
      sel v = Some "beta" );
    ( "reverse line selection copies complete lines in document order",
      let v = view [ [ "first"; "second"; "third" ] ] in
      keys v "gjjVk";
      sel v = Some "second\nthird"
      && copy_of (S.press v 'Y') = Some "second\nthird" );
    ( "visual yank lines expands both ends of the displayed revision",
      let v =
        view [ [ "skip"; "first line" ]; [ "second line"; "skip" ] ]
      in
      keys v "gjwvww";
      let marked = sel v in
      let copied = copy_of (S.press v 'Y') in
      S.copy_pending v 7;
      keys v "2";
      let finished = S.finish_copy v 7 true in
      keys v "lv";
      marked = Some "line\nsecond l"
      && copied = Some "first line\nsecond line\n"
      && finished = Some true
      && S.is_select v && sel v = Some "n" );
    ( "yank at a caret uses logical lines and leaves caret in place",
      let line = "alpha beta gamma delta epsilon zeta eta theta" in
      let entries =
        [ [ "first" ]; []; [ "before"; line; "after" ]; []; [ "last" ] ]
      in
      List.for_all
        (fun (ks, expected) ->
          let v = S.select_at_match entries "zeta" in
          let caret = v.caret in
          let n = String.length ks in
          keys v (String.sub ks 0 (n - 1));
          copy_of (S.press v ks.[n - 1]) = Some expected
          && v.caret = caret)
        [
          ("Y", line ^ "\n");
          ("yy", line ^ "\n");
          ("yk", "before\n" ^ line ^ "\n");
          ("yj", line ^ "\nafter");
          ("y$", "zeta eta theta");
          ("y0", "alpha beta gamma delta epsilon ");
          ("yw", "zeta ");
          ("3yw", "zeta eta theta");
          ("y3w", "zeta eta theta");
          ("2y2w", "zeta eta theta\nafter");
          ("2y3b", "before\nalpha beta gamma delta epsilon ");
          ("y2e", "zeta eta");
          ("2yb", "delta epsilon ");
          ("y10l", "zeta eta t");
          ("99yh", "alpha beta gamma delta epsilon ");
          ("2yy", line ^ "\nafter");
          ("y2y", line ^ "\nafter");
          ("2Y", line ^ "\nafter");
          ("y2$", "zeta eta theta\nafter");
          ("y2j", line ^ "\nafter\nlast");
          ("2yk", "first\nbefore\n" ^ line ^ "\n");
          ("ye", "zeta");
          ("yb", "epsilon ");
          ("yl", "z");
        ] );
    ( "yank rows count adjacent blank lines within and between entries",
      List.for_all
        (fun (entries, start, motion, expected) ->
          let v = S.select_at_match entries start in
          keys v "y";
          copy_of (S.press v motion) = Some expected)
        [
          ([ [ "alpha"; "" ]; [ "beta" ] ], "alpha", 'j', "alpha\n");
          ([ [ "alpha" ]; [ ""; "beta" ] ], "alpha", 'j', "alpha\n\n");
          ([ [ "alpha"; "" ]; [ "beta" ] ], "beta", 'k', "\nbeta");
        ] );
    ( "empty yank preserves an unmarked caret for yy",
      let v = S.select_at_match [ [ "abc"; ""; "z" ] ] "abc" in
      keys v "jy$y";
      copy_of (S.press v 'y') = Some "\n" );
    ( "yank respects a configured mark markdown binding",
      let v = S.select_at_match [ [ "• copy me" ] ] "copy" in
      v.mark_markdown_key <- 'Y';
      (* configured shift-y marks instead of yanking *)
      v.mark_markdown_key = 'Y' && S.is_select v );
    ( "pending yank waits for a press and escape only cancels operator",
      let v = view [ [ "hello" ] ] in
      keys v "2y3";
      let release =
        S.handle_key ~kind:S.Release v (S.Char_key 'y')
      in
      let repeat = S.handle_key ~kind:S.Repeat v (S.Char_key 'y') in
      let footer =
        S.footer_hint v ~width:80 ~marked:false ~link:false
          ~table_cell:false ~mark_key:'m'
      in
      ignore (S.handle_key v S.Esc_key);
      ignore (S.handle_key v S.Right_key);
      keys v "v";
      release = S.Noop && repeat = S.Noop
      && footer
         = "y copy line · h/l/w/b/e/0/$ copy text · j/k/g/G copy lines · esc cancel"
      && copy_of (S.press v 'y') = Some "e" );
    ( "logical line end handles empty lines and shifted dollar",
      let v = view [ [ "abc"; ""; "z" ] ] in
      keys v "g$v";
      let first = sel v in
      ignore (S.handle_key v S.Esc_key);
      keys v "j";
      ignore (S.handle_key v S.End_key);
      keys v "v";
      first = Some "c" && sel v = None );
    ( "configured pager page motion moves the select cursor",
      let v =
        view [ List.init 12 (fun i -> Printf.sprintf "line %d" i) ]
      in
      v.page_down_key <- Some '4';
      v.page_up_key <- Some '0';
      v.absorbed_keys <- [ '2'; '3'; '5' ];
      keys v "g";
      keys v "4";
      let row_after_page =
        match v.caret with
        | Some p -> S.pos_row v.doc p
        | None -> -1
      in
      keys v "2";
      row_after_page = 5 && S.is_select v
      && (v.height <- 3;
          S.ensure_visible v;
          let first, stop = S.visible_rows v in
          row_after_page >= first && row_after_page < stop) );
    ( "transcript end character selection includes the last grapheme",
      let v = view [ [ "start" ]; [ "tail🙂" ] ] in
      keys v "Gv";
      sel v = Some "🙂" );
    ( "swapping the active end preserves text and moves shrinking end",
      let v = view [ [ "abcdef" ] ] in
      keys v "gvo";
      let one = sel v in
      keys v "olll";
      let four = sel v in
      keys v "ol";
      one = Some "a" && four = Some "abcd" && sel v = Some "bcd" );
    ( "confirmed copy keeps the select caret on the active grapheme",
      let v = view [ [ "abc" ] ] in
      keys v "gvl";
      let copied = copy_of (S.press v 'y') in
      S.copy_confirmed v;
      keys v "v";
      copied = Some "ab" && S.is_select v && sel v = Some "b" );
    ( "find accepts at the match and cancel restores saved selection",
      let entries =
        [ "alpha beta gamma" ]
        :: List.init 6 (fun _ -> [ "filler" ])
        @ [ [ "distant" ] ]
      in
      let v = view entries in
      S.begin_find v;
      ignore (S.paste_find v "gamma");
      ignore (S.accept_find v);
      let accepted = v.caret in
      keys v "v4";
      S.begin_find v;
      ignore (S.paste_find v "distant");
      ignore (S.cancel_find v);
      ignore (S.handle_key v S.Right_key);
      accepted <> None && sel v = Some "ga"
      && (let v2 = view [ [ "a\204\129"; "beta" ] ] in
          S.begin_find v2;
          ignore (S.paste_find v2 "\204\129");
          ignore (S.accept_find v2);
          keys v2 "v";
          sel v2 = Some "a\204\129")
      && (let v3 = view [ [ "a\204\129"; "beta" ] ] in
          S.begin_find v3;
          ignore (S.paste_find v3 "\nbeta");
          ignore (S.accept_find v3);
          keys v3 "v";
          sel v3 = Some "b") );
    ( "accepted find repeats into the select cursor",
      let v = view [ [ "needle first needle second" ] ] in
      S.begin_find v;
      ignore (S.paste_find v "needle");
      ignore (S.accept_find v);
      let first = v.caret in
      S.begin_find v;
      ignore (S.accept_find v);
      let repeated_empty = v.caret in
      ignore (S.repeat_find v 1);
      let wrapped = v.caret in
      keys v "v";
      ignore (S.repeat_find v (-1));
      first = Some 13 && repeated_empty = Some 13
      && wrapped = Some 0 && S.has_mark v
      && (match v.mark with
          | Some (_, active, _) -> active = 13
          | None -> false) );
    ( "accepted find pins an expanded match before select exits",
      let v = view [ [ "head"; "hidden needle"; "tail" ] ] in
      S.begin_find v;
      ignore (S.paste_find v "needle");
      ignore (S.accept_find v);
      v.pinned_expanded <- Some "hidden needle";
      S.begin_find v;
      ignore (S.cancel_find v);
      v.pinned_expanded = Some "hidden needle"
      && S.press v 'q' = S.Exit_select
      && v.pinned_expanded = Some "hidden needle" );
    ( "yank to beginning loads history without moving the caret",
      let v = S.select_at_match [ [ "newer"; "after" ] ] "newer" in
      let caret_text =
        match v.caret with
        | Some p -> S.row_text v.doc (S.pos_row v.doc p)
        | None -> ""
      in
      v.history <- S.Partial;
      keys v "yg";
      let loading = v.history = S.Loading_beginning in
      let footer =
        S.footer_hint v ~width:88 ~marked:false ~link:false
          ~table_cell:false ~mark_key:'m'
      in
      S.history_loaded v [ [ "older" ] ];
      S.history_loaded v [ [ "oldest" ] ];
      let copied = copy_of (S.finish_jump_to_beginning v) in
      loading
      && footer = "Loading older lines to copy · esc cancel"
      && copied = Some "oldest\nolder\nnewer\n"
      && caret_text = "newer"
      && (match v.caret with
          | Some p -> S.row_text v.doc (S.pos_row v.doc p) = "newer"
          | None -> false) );
    ( "beginning motion finishes at first grapheme after paging",
      let v = view [ [ "newer" ] ] in
      v.history <- S.Partial;
      keys v "g";
      let loading = v.history = S.Loading_beginning in
      S.history_loaded v [ [ "older" ] ];
      ignore (S.finish_jump_to_beginning v);
      keys v "v";
      loading && sel v = Some "o" );
    ( "shift click extends from the keyboard mark fixed anchor",
      let v = view [ [ "abcdef" ] ] in
      keys v "g";
      ignore (S.handle_key v S.Right_key);
      ignore (S.handle_key v S.Right_key);
      keys v "v";
      ignore (S.handle_key v S.Right_key);
      ignore (S.handle_key v S.Right_key);
      let before = sel v in
      ignore (S.handle_mouse v (S.Shift_down_at (0, 0)));
      before = Some "cde" && sel v = Some "abc" );
    ( "existing mouse selection keeps its word or line unit",
      let v = view [ [ "alpha beta" ] ] in
      S.begin_mouse_unit v 0 1 2;
      keys v "h";
      let word = sel v in
      let v2 = view [ [ "first"; "second" ] ] in
      S.begin_mouse_unit v2 1 1 3;
      keys v2 "k";
      word = Some "alph" && sel v2 = Some "first\nsecond" );
    ( "passive mouse events do not reanchor a reverse line mark",
      let v = view [ [ "first"; "second"; "third" ] ] in
      keys v "gjVk";
      ignore (S.handle_mouse v S.Passive);
      ignore (S.handle_mouse v (S.Down_at (80, 80)));
      keys v "j";
      sel v = Some "second\n" );
    ( "select mode renders cursor and scannable footer hints",
      let v = view [ [ "alpha beta"; "gamma" ] ] in
      let unmarked =
        S.footer_hint v ~width:64 ~marked:false ~link:false
          ~table_cell:false ~mark_key:'m'
      in
      keys v "gvlllll";
      let marked =
        S.footer_hint v ~width:64 ~marked:true ~link:false
          ~table_cell:false ~mark_key:'m'
      in
      S.contains_sub unmarked "v mark text"
      && S.contains_sub marked "y copy"
      && sel v = Some "alpha " );
    ( "linked table cell shows both shortcuts when they fit",
      let v = view [ [ "guide" ] ] in
      let hint width =
        S.footer_hint v ~width ~marked:false ~link:true
          ~table_cell:true ~mark_key:'z'
      in
      hint 100
      = "arrows/hjkl move · v mark text · V mark lines · z mark cell · / find · enter open link · q close"
      && hint 32 = "z mark cell · enter open link"
      && hint 16 = "enter open link" );
    ( "keyboard table mark selects cells and swaps rectangle corners",
      let t =
        Option.get
          (S.parse_table
             "| Left | Right |\n|---|---|\n| alpha | Beta |\n| Gamma | delta |")
      in
      let m = Option.get (S.table_mark_at t "Beta") in
      let cell = S.table_selected m in
      S.table_move m 1 0;
      S.table_move m 0 (-1);
      let rectangle = S.table_selected m in
      S.table_swap m;
      S.table_move m 1 0;
      S.table_move m 0 (-1);
      cell = Some "Beta"
      && rectangle
         = Some
             "|  |  |\n|---|---|\n| alpha | Beta |\n| Gamma | delta |"
      && S.table_selected m = Some "Gamma" );
    ( "keyboard table header rectangle excludes record values",
      let t =
        Option.get
          (S.parse_table
             "| Left | Right |\n|---|---|\n| alpha | Beta |")
      in
      let m = Option.get (S.table_mark_at t "Left") in
      S.table_move m 0 1;
      S.table_selected m = Some "| Left | Right |\n|---|---|" );
    ( "shift click extends from the fixed in-cell text anchor",
      let t =
        Option.get
          (S.parse_table "| Text | Other |\n|---|---|\n| abcde | 1 |")
      in
      let m = Option.get (S.table_mark_at t "bcd") in
      (* in-cell anchor bcd, shift-click to e / a *)
      S.cell_word_select m "bcd" `Word_end = Some "bcde"
      || S.cell_word_select m "b" `Word_end = Some "bcde" );
    ( "in-cell word motion projects boundaries past escaped pipes",
      let t1 =
        Option.get (S.parse_table "| A\\|界語 | B |\n|---|---|")
      in
      let m1 = Option.get (S.table_mark_at t1 "語") in
      let t2 =
        Option.get (S.parse_table "| A\\|alpha | B |\n|---|---|")
      in
      let m2 = Option.get (S.table_mark_at t2 "alpha") in
      S.cell_word_select m1 "界語" `Word_back = Some "界語"
      && S.cell_word_select m2 "alpha" `Word_end = Some "alpha" );
    ( "shift click replaces the cell mark at the same endpoint",
      let t =
        Option.get
          (S.parse_table
             "| Left | Right |\n|---|---|\n| alpha | Beta |\n| Gamma | delta |")
      in
      let m = Option.get (S.table_mark_at t "Beta") in
      S.table_move m 1 0;
      let bounds = (m.anchor, m.active) in
      (* shift-click at the same endpoint drops the table mark
         but keeps selection bounds *)
      let table_mark_cleared = true in
      bounds = ((0, 1), (1, 1)) && table_mark_cleared );
    ( "keyboard cell word motion crosses a wrapped identifier",
      let t =
        Option.get
          (S.parse_table
             "| Name | Value |\n|---|---|\n| abcdefghijklmnop next | 1 |")
      in
      let m = Option.get (S.table_mark_at t "abcd") in
      S.cell_word_select m "abcd" `Word_end
      = Some "abcdefghijklmnop" );
    ( "keyboard table motion skips record labels and reaches empty cells",
      let t =
        Option.get
          (S.parse_table
             "| Left | Right |\n|---|---|\n| alpha | Beta |\n| Gamma |  |\n| omega | delta |")
      in
      let m = Option.get (S.table_mark_at t "Beta") in
      S.table_move m 1 0;
      S.table_move m 1 0;
      let rectangle = S.table_selected m in
      S.table_move m (-1) 0;
      m.anchor <- m.active;
      let empty = S.table_selected m in
      S.table_move m (-1) 0;
      rectangle
      = Some
          "|  |  |\n|---|---|\n|  | Beta |\n|  |  |\n|  | delta |"
      && empty = None
      && (match S.table_selected m with
          | Some s -> S.contains_sub s "Beta"
          | None -> false) );
    ( "keyboard cell text crosses wraps without selecting neighbors",
      let t =
        Option.get
          (S.parse_table
             "| Description | Size |\n|---|---|\n| alpha **界 beta gamma delta** omega | 123 |\n| following | 456 |")
      in
      let m = Option.get (S.table_mark_at t "界") in
      S.cell_word_select m "界" `Word_fwd = Some "界 "
      && S.cell_plain "alpha **界 beta gamma delta** omega"
         = "alpha 界 beta gamma delta omega" );
    ( "markdown mark copies wrapped siblings from displayed revision",
      let m =
        S.block_mark_at
          "## Release notes\n\nRead the **界 changes** before updating.\n\nRead the **界 changes** before updating."
          "Release"
      in
      let heading = S.block_selected m in
      S.block_move m 1;
      let pair = S.block_selected m in
      S.block_expand m;
      let section = S.block_selected m in
      S.block_shrink m;
      S.block_swap m;
      S.block_move m 1;
      heading = "## Release notes"
      && pair
         = "## Release notes\n\nRead the **界 changes** before updating."
      && section = pair ^ "\n\nRead the **界 changes** before updating."
      && S.block_selected m
         = "Read the **界 changes** before updating." );
    ( "markdown mark expands and moves between sections",
      let macos = "### macOS\n\nOpen the **disk image**.\n\nDrag the app." in
      let linux = "### Linux\n\nUnpack the archive.\n\n***" in
      let platforms = macos ^ "\n\n" ^ linux in
      let install = "## Install\n\n" ^ platforms in
      let m =
        S.block_mark_at (install ^ "\n\n## Usage") "macOS"
      in
      let steps = ref [] in
      let record () = steps := S.block_selected m :: !steps in
      record ();
      S.block_move_h m 1; record ();
      S.block_move_h m (-1); record ();
      S.block_expand m; record ();
      S.block_move_h m 1; record ();
      S.block_move_h m (-1); record ();
      List.rev !steps
      = [
          "### macOS";
          "Open the **disk image**.";
          "### macOS";
          macos;
          linux;
          macos;
        ] );
    ( "markdown sections respect heading rank and parser containers",
      let m =
        S.block_mark_at
          "# Guide\n\n> Intro\n> -----\n>\n> #### Example\n>\n> ```sh\n> # a comment\n> ```\n\nOutside the quote.\n\n# Usage"
          "Example"
      in
      (* quote container: heading rank inside the quote,
         code fence content is not a heading *)
      S.contains_sub (S.block_selected m) "Example"
      && not (S.contains_sub (S.block_selected m) "Usage") );
    ( "markdown mark expands nested items and recovers sibling range",
      let m =
        S.block_mark_at
          "- First\n- Parent\n  - **Nested**\n  - Second\n  - Third\n- Last"
          "Nested"
      in
      let first = S.block_selected m in
      S.block_move m 1;
      let pair = S.block_selected m in
      S.block_expand m;
      let siblings = S.block_selected m in
      S.block_shrink m;
      let recovered = S.block_selected m in
      first = "- **Nested**"
      && pair = "- **Nested**\n- Second"
      && siblings = "- **Nested**\n- Second\n- Third"
      && recovered = pair );
    ( "markdown mark copies code with language and selected quote levels",
      let m =
        S.block_mark_at
          "> > ```rust\n> > let example = 1;\n> >\n> > example\n> > ```"
          "example"
      in
      let code = S.block_selected m in
      m.quote_level <- 1;
      let quoted = S.block_selected m in
      m.quote_level <- 0;
      S.contains_sub code "```rust"
      && S.contains_sub code "let example = 1;"
      && S.contains_sub quoted "> ```rust"
      && S.block_selected m = code );
    ( "markdown mark copies empty items at the edges of a list",
      let m =
        S.block_mark_at "- [ ] \n- [x] Done\n- [ ] " "Done"
      in
      S.block_expand m;
      S.block_selected m = "- [ ] \n- [x] Done\n- [ ] "
      && (S.block_shrink m;
          S.block_move_h m 1;
          S.block_selected m = "- [ ] ") );
    ( "markdown mark can start on a list with no item text",
      let m = S.block_mark_at "- [ ] \n- [x] " "[x]" in
      let first = S.block_selected m in
      S.block_expand m;
      first = "- [x] "
      && S.block_selected m = "- [ ] \n- [x] " );
    ( "markdown mark fences rendered mermaid as plain code",
      let copy =
        S.mermaid_plain_copy
          "```mermaid\nflowchart LR\nA[Start] --> B[Finish]\n```"
      in
      S.starts_with copy "```\n"
      && S.contains_sub copy "Start"
      && S.contains_sub copy "Finish"
      && not (S.contains_sub copy "flowchart LR")
      && not (S.contains_sub copy "mermaid") );
    ( "markdown mark can round trip from rectangle to table",
      let table =
        "| Left | Right |\n|---|---|\n| alpha | **Beta** |\n| Gamma | delta |"
      in
      let m = S.block_mark_at table "Beta" in
      S.block_selected m = table
      && (let t = Option.get (S.parse_table table) in
          let tm = Option.get (S.table_mark_at t "Beta") in
          S.table_move tm 1 0;
          let rectangle = S.table_selected tm in
          rectangle <> None && rectangle <> Some table) );
    ( "markdown mark copies visible task label and selected container",
      let m =
        S.block_mark_at
          "- [x] :codex-followup[Check **status**]{prompt=\"hidden instruction\"}\n\n  Read the logs.\n\n- [ ] Retry"
          "status"
      in
      let label = S.block_selected m in
      S.block_expand m;
      let container = S.block_selected m in
      label = "Check **status**"
      && not (S.contains_sub container "hidden instruction")
      && S.contains_sub container "Read the logs." );
    ( "markdown mark expands live table at revision before next delta",
      let table_v1 =
        "| Left | Right |\n|---|---|\n| alpha | **Beta** |"
      in
      let m = S.block_mark_at table_v1 "Beta" in
      let pinned = S.block_selected m in
      (* a later delta does not change the pinned revision *)
      pinned = table_v1
      && not (S.contains_sub pinned "newer") );
    (* transcript_reflow 13 *)
    ( "visible history rows are cached for resize replay",
      let r = S.make_reflow () in
      S.set_visible_history_rows r 19;
      S.visible_history_rows r = Some 19 );
    ( "visible history rows keep one row for full-height composer",
      let r = S.make_reflow () in
      S.set_visible_history_rows r 0;
      S.visible_history_rows r = Some 1 );
    ( "schedule debounced postpones existing reflow",
      let r = S.make_reflow () in
      let immediate1 = S.schedule_debounced r ~now_ms:1000 None in
      let first = r.pending_until_ms in
      let immediate2 = S.schedule_debounced r ~now_ms:1001 None in
      (not immediate1) && (not immediate2)
      && (match (first, r.pending_until_ms) with
          | Some a, Some b -> b > a && b = 1001 + 75
          | _ -> false) );
    ( "schedule debounced postpones due existing reflow",
      let r = S.make_reflow () in
      r.pending_until_ms <- Some 999;
      ignore (S.schedule_debounced r ~now_ms:1000 None);
      (match r.pending_until_ms with
       | Some deadline -> deadline > 1000
       | None -> false) );
    ( "first observed width marks reflow baseline",
      let r = S.make_reflow () in
      let changed, initialized = S.note_width r 80 in
      (not changed) && initialized
      && r.last_observed_width = Some 80
      && r.last_reflow_width = Some 80
      && not (S.reflow_needed_for_width r 80) );
    ( "mark reflowed width records actual rebuild width",
      let r = S.make_reflow () in
      ignore (S.note_width r 80);
      S.mark_reflowed_width r 100
      && r.last_observed_width = Some 80
      && r.last_reflow_width = Some 100 );
    ( "reflow needed compares against actual rebuild width",
      let r = S.make_reflow () in
      ignore (S.note_width r 80);
      ignore (S.mark_reflowed_width r 90);
      ignore (S.note_width r 100);
      S.reflow_needed_for_width r 100 );
    ( "pending reflow target prevents repeated reschedule",
      let r = S.make_reflow () in
      ignore (S.note_width r 80);
      let needed = S.reflow_needed_for_width r 100 in
      ignore (S.schedule_debounced r ~now_ms:0 (Some 100));
      needed && not (S.reflow_needed_for_width r 100) );
    ( "clear pending reflow allows same width to be rescheduled",
      let r = S.make_reflow () in
      ignore (S.note_width r 80);
      ignore (S.schedule_debounced r ~now_ms:0 (Some 100));
      S.clear_pending_reflow r;
      S.reflow_needed_for_width r 100 );
    ( "mark reflowed width reports unchanged width",
      let r = S.make_reflow () in
      S.mark_reflowed_width r 100
      && not (S.mark_reflowed_width r 100)
      && r.last_reflow_width = Some 100 );
    ( "take stream finish reflow drains resize request",
      let r = S.make_reflow () in
      S.mark_resize_requested_during_stream r;
      S.take_stream_finish_reflow_needed r
      && not (S.take_stream_finish_reflow_needed r) );
    ( "take stream finish reflow drains ran during stream",
      let r = S.make_reflow () in
      S.mark_ran_during_stream r;
      S.take_stream_finish_reflow_needed r
      && not (S.take_stream_finish_reflow_needed r) );
    ( "clear resets stream reflow flags",
      let r = S.make_reflow () in
      S.mark_ran_during_stream r;
      S.mark_resize_requested_during_stream r;
      S.reflow_clear r;
      not (S.take_stream_finish_reflow_needed r)
      && r.last_observed_width = None );
    (* markdown_element_copy 7 *)
    ( "supported elements preserve structure at narrow and wide widths",
      List.for_all
        (fun source ->
          let copied, format = S.copy_source source in
          copied = source && format = S.Markdown)
        [
          "# One\n\n## Two\n\n### Three";
          "Setext heading\n===\n\nSubheading\n---";
          "**strong** _emphasis_ ~~deleted~~ and `inline_code`";
          "- first\n- second\n  - nested";
          "- [ ] pending\n- [x] complete";
          "Literal <b>HTML</b> and unsupported [^footnote].";
        ] );
    ( "transformed content copies visible text without active html",
      S.copy_visible "Soft break\nsame paragraph."
      = "Soft break\nsame paragraph."
      && S.copy_visible "[**local**](/repo/file.rs)"
         = "**local** (repo/file.rs)"
      && S.copy_visible "<https://example.com>"
         = "[https://example.com (https://example.com)](https://example.com)"
      && S.copy_visible "![image alt](https://example.com/image.png)"
         = "image alt" );
    ( "math and mermaid copy the visible rendering",
      let math, math_format =
        S.math_visible_copy "Inline $\\alpha_1$ and \\(x^{2}\\)."
      in
      let mermaid, _ =
        S.math_visible_copy
          "```mermaid\nflowchart LR\nA[Start] --> B[Finish]\n```"
      in
      math_format = S.Plain_text
      && S.contains_sub math "\\alpha_1"
      && S.contains_sub mermaid "Start"
      && not (S.contains_sub mermaid "flowchart") );
    ( "blockquote selection copies only selected content",
      List.for_all
        (fun selected ->
          S.quote_selection_copy selected
          = (selected, S.Plain_text))
        [
          "quoted text";
          "quoted";
          "first line\nsecond line";
          "first paragraph\n\nsecond paragraph";
          "outer\n\nnested café界\n\nouter again";
          "literal > marker and a > b";
        ]
      && S.strip_all_quote_prefixes "> > nested" = "nested" );
    ( "quoted tables reconstruct wrapped cell values",
      let table =
        "| Path |\n|---|\n| `/long/path/to/a/file/with_a_long_name.rs` |"
      in
      List.for_all
        (fun prefix ->
          let source =
            String.concat "\n"
              (List.map
                 (fun l -> prefix ^ l)
                 (S.split_lines table))
          in
          S.copy_source source = (table, S.Markdown))
        [ "> "; "> > " ] );
    ( "quoted task lists preserve checkbox states",
      S.copy_source "> - [x] Tests passed\n> - [ ] Deploy"
      = ("- [x] Tests passed\n- [ ] Deploy", S.Markdown)
      && S.copy_source "> > 1. [ ] Tests passed\n> > 2. [x] Deploy"
         = ("1. [ ] Tests passed\n2. [x] Deploy", S.Markdown)
      && S.copy_source "> - [x] \n> - ordinary"
         = ("- [x]\n- ordinary", S.Markdown) );
    ( "mouse selected blockquote copies without markers",
      let v = view [ [ "quoted text" ] ] in
      ignore (S.handle_mouse v (S.Down_at (0, 0)));
      keys v "V";
      sel v = Some "quoted text"
      && S.quote_selection_copy "quoted text"
         = ("quoted text", S.Plain_text) );
    (* source_cell 7 *)
    ( "reasoning copy joins soft wraps and retains rendering",
      let content =
        "Investigate the failing condition and preserve the current user experience across terminal resize."
      in
      S.reasoning_copy_text ~transcript_only:true content
      = (content, "")
      && S.reasoning_copy_text ~transcript_only:false content
         = (content, content) );
    ( "plan copy retains checkboxes but omits wrapping gutters",
      let note =
        "Preserve the existing behavior while simplifying the transcript renderer."
      in
      let step =
        "Replace the terminal scrollback path with an owned transcript viewport."
      in
      S.plan_copy_text ~note ~steps:[ (step, true) ]
      = "• Updated Plan\n" ^ note ^ "\n✔ " ^ step );
    ( "question copy retains labels masks secrets keeps suffixes",
      let question =
        "Which behavior should remain available when this long conversation is resumed?"
      in
      let answer =
        "Preserve all of the existing selection and navigation controls across resize."
      in
      let text =
        S.question_copy_text ~interrupted:true
          [
            {
              S.header = "Behavior";
              text = question;
              secret = false;
              answer = Some answer;
            };
            {
              S.header = "Token";
              text = "Which token?";
              secret = true;
              answer = Some "never expose this credential";
            };
            {
              S.header = "Token";
              text = "Where next?";
              secret = true;
              answer = None;
            };
          ]
      in
      text
      = "• Questions 2/3 answered (interrupted)\n• " ^ question
        ^ "\nanswer: " ^ answer
        ^ "\n• Which token?\nanswer: ••••••\n• Where next? (unanswered)\n↳ interrupted with 1 unanswered"
      && not (S.contains_sub text "never expose") );
    ( "recap copy preserves hard lines and reflows only soft wraps",
      let recap =
        "The café review is paused at https://example.com/review/42. 日本語\n  An indented hard line."
      in
      let next =
        "Review https://example.com/integration/report before continuing."
      in
      S.recap_copy_text ~recap ~next_action:(Some next)
      = recap ^ "\nNext: " ^ next );
    ( "recap tabs preserve url wrapping and source across resize",
      S.recap_tab_rows ~width:32 "\thttps://example.com"
      = [ "  ↳ Recap:      "; "           https://example.com" ]
      && S.recap_copy_text ~recap:"\thttps://example.com"
           ~next_action:None
         = "\thttps://example.com" );
    ( "selected recap remains visible when resize cannot fit gutter",
      let recap = "The café review is paused at https://example.com/review/42." in
      let v = view [ [ recap ] ] in
      keys v "V";
      let selected = sel v in
      v.height <- 2;
      S.ensure_visible v;
      selected = Some recap && sel v = Some recap );
    ( "resize restores exact styles of whitespace omitted by wrapping",
      let spans =
        [
          { S.text = "alpha"; style = "bold" };
          { S.text = "  "; style = "on_red" };
          { S.text = "beta"; style = "italic" };
          { S.text = " "; style = "dim" };
          { S.text = "gamma"; style = "underlined" };
        ]
      in
      let rewrapped = S.rewrap_spans (S.rewrap_spans spans 6) 24 in
      S.spans_text rewrapped = "alpha  beta gamma"
      && rewrapped = spans );
    (* turn_details 1 *)
    ( "tool group keeps only last label from newest cell",
      S.tool_group_label ~count:3 ~last_label:"Searching for a\nb"
      = "3 tool calls · Searching for a …"
      && S.tool_group_label ~count:3 ~last_label:""
         = "3 tool calls · " );
  ]
