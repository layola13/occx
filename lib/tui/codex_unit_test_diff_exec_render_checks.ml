(* Unit-test surface, tui support round 2 line D pins
   (2026-12-27).  Semantic 1:1 pins for diff_render 45
   + exec_cell live_output 8 + exec_cell render 14 +
   exec_cell transcript 1 + get_git_diff 12 = 80
   mapped, form not copied; assertions not weakened.
   Dual caliber: A+B semantic pins 60 and D snapshot
   entries 20 reported separately, never mixed;
   snapshot entries pinned on state/wording only,
   golden format frozen.  Fail-open first: /diff
   helpers never execute, missing blobs never fetch,
   profiled discovery errors preserved, unknown
   extensions unhighlighted, ansi16 background-free,
   truncated ANSI never hides the retained tail. *)

module S = Codex_diff_exec_render_state
module E = Codex_exec_cell_render
module G = Codex_git_diff_command

let contains = S.contains

let repeat s n =
  let buf = Buffer.create (String.length s * n) in
  for _ = 1 to n do
    Buffer.add_string buf s
  done;
  Buffer.contents buf

(* Canonical styled graphemes: (text, sorted SGR codes). *)
let styled_graphemes s =
  let n = String.length s in
  let style = ref E.sgr_default in
  let acc = ref [] in
  let rec go i =
    if i >= n then ()
    else if s.[i] = '\x1b' && i + 1 < n && s.[i + 1] = '[' then
      let rec fin j =
        if j >= n then n
        else if s.[j] >= '@' && s.[j] <= '~' then j
        else fin (j + 1)
      in
      let j = fin (i + 2) in
      if j < n && s.[j] = 'm' then (
        let params_str = String.sub s (i + 2) (j - i - 2) in
        let params =
          if params_str = "" then []
          else
            List.map
              (fun p -> if p = "" then 0 else int_of_string p)
              (String.split_on_char ';' params_str)
        in
        style := E.sgr_apply !style params);
      go (min n (j + 1))
    else if s.[i] = '\x1b' then go (i + 1)
    else
      let cp, adv = E.decode_utf8_at s i in
      let text = String.sub s i adv in
      if E.codepoint_width cp = 0 then (
        match !acc with
        | (prev, codes) :: rest ->
            acc := (prev ^ text, codes) :: rest
        | [] -> acc := [ (text, E.sgr_codes !style) ]);
      if E.codepoint_width cp > 0 then
        acc := (text, E.sgr_codes !style) :: !acc;
      go (i + adv)
  in
  go 0;
  List.rev !acc

let plain s = E.strip_ansi s

let patch_of old_lines new_lines =
  let body =
    List.map (fun l -> " " ^ l) old_lines
  in
  ignore body;
  Printf.sprintf "--- a/f\n+++ b/f\n@@ -1,%d +1,%d @@\n%s\n"
    (List.length old_lines) (List.length new_lines)
    (String.concat "\n"
       (List.map (fun l -> "-" ^ l) old_lines
       @ List.map (fun l -> "+" ^ l) new_lines))

let update_patch context removed added context_after =
  Printf.sprintf "--- a/f\n+++ b/f\n@@ -1,%d +1,%d @@\n%s\n"
    (List.length context + List.length removed
   + List.length context_after)
    (List.length context + List.length added
   + List.length context_after)
    (String.concat "\n"
       (List.map (fun l -> " " ^ l) context
       @ List.map (fun l -> "-" ^ l) removed
       @ List.map (fun l -> "+" ^ l) added
       @ List.map (fun l -> " " ^ l) context_after))

let gallery_changes =
  [ S.Update_file
      ( "src/lib.rs", None,
        update_patch [ "fn greet(name: &str) {" ]
          [ "    println!(\"hello\");"; "    println!(\"bye\");" ]
          [ "    println!(\"hello {name}\");";
            "    println!(\"emoji: 🚀✨ and CJK: 你好世界\");" ]
          [ "}" ] );
    S.Update_file
      ( "scripts/calc.txt", Some "scripts/calc.py",
        update_patch [ "def add(a, b):" ]
          [ "\treturn a + b" ] [ "\treturn a + b + 42" ]
          [ ""; "print(add(1, 2))" ] );
    S.Add_file
      ("assets/banner.txt", "HEADER\tVALUE\nrocket\t🚀\ncity\t東京\n");
    S.Add_file
      ( "examples/new_sample.rs",
        "pub fn greet(name: &str) {\n    println!(\"Hello, {name}!\");\n}\n" );
    S.Delete_file ("tmp/obsolete.log", "old line 1\nold line 2\nold line 3\n");
    S.Delete_file
      ( "legacy/old_script.py",
        "def legacy(x):\n    return x + 1\nprint(legacy(3))\n" ) ]

let gallery_ok width =
  let rows =
    S.render_changes gallery_changes ~cwd:"/" ~wrap_cols:width ()
  in
  let texts = List.map (fun r -> r.S.row_text) rows in
  let joined = String.concat "\n" texts in
  contains joined "• Edited 6 files"
  && contains joined "src/lib.rs"
  && contains joined "scripts/calc.txt → scripts/calc.py"
  && contains joined "assets/banner.txt"
  && contains joined "legacy/old_script.py"
  && List.for_all (fun t -> not (contains t "\t")) texts
  && List.for_all (fun t -> S.display_width t <= width) texts

let git_records ~fsmonitor_config ~overrides arg_lists =
  List.map
    (S.git_command ~cwd:"/workspace" ~root_args:[]
       ~permission_profile:(Some ":workspace") ~fsmonitor_config
       ~overrides)
    arg_lists

let all_pins =
  [
    (* ---- diff_render.rs (45) ---- *)
    ( "syntax colors follow the actual diff background",
      let backgrounds =
        ( Some (Codex_style.Rgb (220, 250, 230)),
          Some (Codex_style.Rgb (55, 25, 35)) )
      in
      let span_style =
        { S.fg = Some (Codex_style.Rgb (235, 210, 170));
          bg = None; dim = true }
      in
      let insert =
        S.adapt_syntax_style span_style
          ~bg:(S.line_bg S.Insert backgrounds)
          ~default_fg:(30, 30, 30)
      in
      let delete =
        S.adapt_syntax_style span_style
          ~bg:(S.line_bg S.Delete backgrounds)
          ~default_fg:(30, 30, 30)
      in
      let plain_insert =
        S.adapt_syntax_style S.style_default
          ~bg:(S.line_bg S.Insert backgrounds)
          ~default_fg:(30, 30, 30)
      in
      let plain_delete =
        S.adapt_syntax_style S.style_default
          ~bg:(S.line_bg S.Delete backgrounds)
          ~default_fg:(30, 30, 30)
      in
      let reset_insert =
        S.adapt_syntax_style
          { S.style_default with fg = Some Codex_style.Reset }
          ~bg:(S.line_bg S.Insert backgrounds)
          ~default_fg:(30, 30, 30)
      in
      let reset_delete =
        S.adapt_syntax_style
          { S.style_default with fg = Some Codex_style.Reset }
          ~bg:(S.line_bg S.Delete backgrounds)
          ~default_fg:(30, 30, 30)
      in
      (not insert.dim) && (not delete.dim)
      && insert.fg <> delete.fg
      && plain_insert.fg <> plain_delete.fg
      && reset_insert.fg <> reset_delete.fg );
    ( "ansi16 add style uses foreground only",
      let style =
        S.style_add S.Dark Codex_style.Ansi16
          (S.fallback_backgrounds S.Dark Codex_style.Ansi16)
      in
      style.fg = Some Codex_style.Green && style.bg = None );
    ( "ansi16 del style uses foreground only",
      let style =
        S.style_del S.Dark Codex_style.Ansi16
          (S.fallback_backgrounds S.Dark Codex_style.Ansi16)
      in
      style.fg = Some Codex_style.Red && style.bg = None );
    ( "ansi16 sign styles use foreground only",
      let backgrounds =
        S.fallback_backgrounds S.Dark Codex_style.Ansi16
      in
      let add =
        S.style_sign_add S.Dark Codex_style.Ansi16 backgrounds
      in
      let del =
        S.style_sign_del S.Dark Codex_style.Ansi16 backgrounds
      in
      add.fg = Some Codex_style.Green && add.bg = None
      && del.fg = Some Codex_style.Red && del.bg = None );
    ( "display path prefers cwd without git repo",
      S.display_path_for "/workspace/codex/tui/example.png"
        "/workspace/codex"
      = "tui/example.png"
      && S.display_path_for "/elsewhere/example.png"
           "/workspace/codex"
         = "/elsewhere/example.png" );
    ( "ui snapshot wrap behavior insert",
      let rows =
        S.render_diff_line_rows ~indent:4 ~line_number:1 ~kind:S.Insert
          ~text:
            "this is a very long line that should wrap across \
             multiple terminal columns and continue"
          ~width:80 ~line_number_width:1 ~theme:S.Dark
          ~level:Codex_style.True_color
          ~backgrounds:
            (S.fallback_backgrounds S.Dark Codex_style.True_color)
          ~highlighted:false
      in
      List.length rows >= 2
      && contains (List.hd rows).row_text "1 +this is a very long line"
      && List.for_all
           (fun r -> S.display_width r.S.row_text <= 80)
           rows );
    ( "ui snapshot apply update block",
      let texts =
        S.render_changes_text
          [ S.Update_file
              ( "example.txt", None,
                update_patch [ "line one" ] [ "line two" ]
                  [ "line two changed" ] [ "line three" ] ) ]
          ~cwd:"/" ~wrap_cols:80
      in
      List.hd texts = "• Edited example.txt (+1 -1)"
      && List.mem "    2 -line two" texts
      && List.mem "    2 +line two changed" texts );
    ( "ui snapshot apply update with rename block",
      let texts =
        S.render_changes_text
          [ S.Update_file
              ( "old_name.rs", Some "new_name.rs",
                update_patch [ "A" ] [ "B" ] [ "B changed" ]
                  [ "C" ] ) ]
          ~cwd:"/" ~wrap_cols:80
      in
      contains (List.hd texts) "old_name.rs → new_name.rs"
      && List.mem "    2 +B changed" texts );
    ( "ui snapshot apply multiple files block",
      let texts =
        S.render_changes_text
          [ S.Update_file
              ( "a.txt", None,
                update_patch [] [ "one" ] [ "one changed" ] [] );
            S.Add_file ("b.txt", "new\n") ]
          ~cwd:"/" ~wrap_cols:80
      in
      List.hd texts = "• Edited 2 files (+2 -1)"
      && List.mem "  └ a.txt (+1 -1)" texts
      && List.mem "  └ b.txt (+1 -0)" texts
      && List.mem "    1 +new" texts );
    ( "ui snapshot apply add block",
      let change = S.Add_file ("new_file.txt", "alpha\nbeta\n") in
      let texts =
        S.render_changes_text [ change ] ~cwd:"/" ~wrap_cols:80
      in
      let narrow =
        S.render_changes_text [ change ] ~cwd:"/" ~wrap_cols:3
      in
      List.hd texts = "• Added new_file.txt (+2 -0)"
      && List.mem "    1 +alpha" texts
      && List.nth narrow 1 = "1 +a"
      && List.nth narrow 2 = "   l" );
    ( "ui snapshot apply delete block",
      let texts =
        S.render_changes_text
          [ S.Delete_file
              ("tmp_delete_example.txt", "first\nsecond\nthird\n") ]
          ~cwd:"/" ~wrap_cols:80
      in
      List.hd texts = "• Deleted tmp_delete_example.txt (+0 -3)"
      && List.mem "    1 -first" texts
      && List.mem "    3 -third" texts );
    ( "ui snapshot apply update block wraps long lines",
      let texts =
        S.render_changes_text
          [ S.Update_file
              ( "long_example.txt", None,
                update_patch [ "line 1" ] [ "short" ]
                  [ "short \
                     this_is_a_very_long_modified_line_that_should_wrap_across_multiple_terminal_columns_and_continue_even_further_beyond_eighty_columns_to_force_multiple_wraps" ]
                  [ "line 3" ] ) ]
          ~cwd:"/" ~wrap_cols:72
      in
      List.length texts > 5
      && List.for_all (fun t -> S.display_width t <= 72) texts
      && contains (String.concat "" texts) "force_multiple_wraps" );
    ( "ui snapshot apply update block wraps long lines text",
      let texts =
        S.render_changes_text
          [ S.Update_file
              ( "wrap_demo.txt", None,
                "--- a/f\n+++ b/f\n@@ -1,4 +1,4 @@\n 1\n-2\n\
                 +added long line which wraps \
                 and_if_there_is_a_long_token_it_will_be_broken\n\
                 -4\n+4 context line which also wraps across\n" ) ]
          ~cwd:"/" ~wrap_cols:28
      in
      List.hd texts = "• Edited wrap_demo.txt (+2 -2)"
      && List.for_all
           (fun t -> S.display_width t <= 28)
           (List.tl texts)
      && contains
           (String.concat "" (List.map String.trim texts))
           "and_if_there_is_a_long_token_it_will_be_broken" );
    ( "ui snapshot apply update block line numbers three digits text",
      let context =
        List.init 3 (fun i -> Printf.sprintf "line %d" (97 + i))
      in
      let patch =
        Printf.sprintf
          "--- a/f\n+++ b/f\n@@ -97,7 +97,7 @@\n%s\n-line 100\n\
           +line 100 changed\n line 101\n line 102\n line 103\n"
          (String.concat "\n" (List.map (fun l -> " " ^ l) context))
      in
      let texts =
        S.render_changes_text
          [ S.Update_file ("hundreds.txt", None, patch) ]
          ~cwd:"/" ~wrap_cols:80
      in
      List.mem "     97  line 97" texts
      && List.mem "    100 -line 100" texts
      && List.mem "    100 +line 100 changed" texts
      && List.mem "    103  line 103" texts );
    ( "ui snapshot apply update block relativizes path",
      let texts =
        S.render_changes_text
          [ S.Update_file
              ( "/work/abs_old.rs", Some "/work/abs_new.rs",
                update_patch [] [ "X" ] [ "X changed" ] [ "Y" ] ) ]
          ~cwd:"/work" ~wrap_cols:80
      in
      contains (List.hd texts) "abs_old.rs → abs_new.rs"
      && not (contains (List.hd texts) "/work/") );
    ( "ui snapshot syntax highlighted insert wraps",
      let long_rust =
        "fn very_long_function_name(arg_one: String, arg_two: \
         String, arg_three: String, arg_four: String) -> \
         Result<String, Box<dyn std::error::Error>> { Ok(arg_one) }"
      in
      let rows =
        S.render_diff_line_rows ~indent:4 ~line_number:1 ~kind:S.Insert
          ~text:long_rust ~width:80 ~line_number_width:1
          ~theme:S.Dark ~level:Codex_style.True_color
          ~backgrounds:
            (S.fallback_backgrounds S.Dark Codex_style.True_color)
          ~highlighted:true
      in
      List.length rows > 1
      && List.for_all (fun r -> r.S.row_highlighted) rows
      && contains
           (String.concat "" (List.map (fun r -> r.S.row_text) rows))
           "Ok(arg_one)" );
    ("ui snapshot diff gallery 80x24", gallery_ok 80);
    ("ui snapshot diff gallery 94x35", gallery_ok 94);
    ("ui snapshot diff gallery 120x40", gallery_ok 120);
    ( "ui snapshot ansi16 insert delete no background",
      let backgrounds =
        S.fallback_backgrounds S.Dark Codex_style.Ansi16
      in
      let rows =
        S.render_diff_line_rows ~indent:4 ~line_number:1 ~kind:S.Insert
          ~text:"added in ansi16 mode" ~width:80
          ~line_number_width:1 ~theme:S.Dark
          ~level:Codex_style.Ansi16 ~backgrounds
          ~highlighted:false
        @ S.render_diff_line_rows ~indent:4 ~line_number:2 ~kind:S.Delete
            ~text:"deleted in ansi16 mode" ~width:80
            ~line_number_width:1 ~theme:S.Dark
            ~level:Codex_style.Ansi16 ~backgrounds
            ~highlighted:false
      in
      List.map (fun r -> r.S.row_text) rows
      = [ "    1 +added in ansi16 mode";
          "    2 -deleted in ansi16 mode" ]
      && List.for_all (fun r -> r.S.row_bg = None) rows );
    ( "truecolor dark theme uses configured backgrounds",
      let backgrounds =
        S.fallback_backgrounds S.Dark Codex_style.True_color
      in
      S.line_bg S.Insert backgrounds
      = Some (Codex_style.Rgb Codex_diff.dark_tc_add_line_bg)
      && S.line_bg S.Delete backgrounds
         = Some (Codex_style.Rgb Codex_diff.dark_tc_del_line_bg)
      && (S.gutter_style S.Insert S.Dark Codex_style.True_color).dim
      && (S.gutter_style S.Delete S.Dark Codex_style.True_color).dim );
    ( "ansi256 dark theme uses distinct add and delete backgrounds",
      let backgrounds =
        S.fallback_backgrounds S.Dark Codex_style.Ansi256
      in
      S.line_bg S.Insert backgrounds
      = Some (Codex_style.Indexed Codex_diff.dark_256_add_line_bg_idx)
      && S.line_bg S.Delete backgrounds
         = Some
              (Codex_style.Indexed Codex_diff.dark_256_del_line_bg_idx)
      && S.line_bg S.Insert backgrounds
         <> S.line_bg S.Delete backgrounds );
    ( "theme scope backgrounds override truecolor fallback when available",
      let backgrounds =
        S.resolve_backgrounds S.Dark Codex_style.True_color
          ( Some (S.Scope_rgb (1, 2, 3)),
            Some (S.Scope_rgb (4, 5, 6)) )
      in
      S.line_bg S.Insert backgrounds
      = Some (Codex_style.Rgb (1, 2, 3))
      && S.line_bg S.Delete backgrounds
         = Some (Codex_style.Rgb (4, 5, 6)) );
    ( "explicit default scope disables only its diff fill",
      List.for_all
        (fun theme ->
          List.for_all
            (fun level ->
              let backgrounds =
                S.resolve_backgrounds theme level
                  (Some S.Scope_terminal_default, None)
              in
              S.line_bg S.Insert backgrounds = None
              && S.line_bg S.Delete backgrounds
                 = S.line_bg S.Delete
                     (S.fallback_backgrounds theme level))
            [ Codex_style.True_color; Codex_style.Ansi256;
              Codex_style.Ansi16 ])
        [ S.Light; S.Dark ] );
    ( "theme scope backgrounds quantize to ansi256",
      let backgrounds =
        S.resolve_backgrounds S.Dark Codex_style.Ansi256
          (Some (S.Scope_rgb (0, 95, 0)), None)
      in
      S.line_bg S.Insert backgrounds
      = Some (Codex_style.Indexed 22)
      && S.line_bg S.Delete backgrounds
         = Some
              (Codex_style.Indexed Codex_diff.dark_256_del_line_bg_idx) );
    ( "ui snapshot theme scope background resolution",
      let backgrounds =
        S.resolve_backgrounds S.Dark Codex_style.True_color
          (Some (S.Scope_rgb (12, 34, 56)), None)
      in
      S.line_bg S.Insert backgrounds
      = Some (Codex_style.Rgb (12, 34, 56))
      && S.line_bg S.Delete backgrounds
         = Some (Codex_style.Rgb Codex_diff.dark_tc_del_line_bg) );
    ( "ansi16 disables line and gutter backgrounds",
      let themed =
        S.resolve_backgrounds S.Light Codex_style.Ansi16
          ( Some (S.Scope_rgb (8, 9, 10)),
            Some (S.Scope_rgb (11, 12, 13)) )
      in
      S.line_bg S.Insert
        (S.fallback_backgrounds S.Dark Codex_style.Ansi16)
      = None
      && S.line_bg S.Delete
           (S.fallback_backgrounds S.Light Codex_style.Ansi16)
         = None
      && (S.gutter_style S.Insert S.Light Codex_style.Ansi16).fg
         = Some Codex_style.Black
      && (S.gutter_style S.Delete S.Light Codex_style.Ansi16).fg
         = Some Codex_style.Black
      && S.line_bg S.Insert themed = None
      && S.line_bg S.Delete themed = None );
    ( "light truecolor theme uses readable gutter and line backgrounds",
      let backgrounds =
        S.fallback_backgrounds S.Light Codex_style.True_color
      in
      let insert_gutter =
        S.gutter_style S.Insert S.Light Codex_style.True_color
      in
      let delete_gutter =
        S.gutter_style S.Delete S.Light Codex_style.True_color
      in
      S.line_bg S.Insert backgrounds
      = Some (Codex_style.Rgb Codex_diff.light_tc_add_line_bg)
      && S.line_bg S.Delete backgrounds
         = Some (Codex_style.Rgb Codex_diff.light_tc_del_line_bg)
      && insert_gutter.fg
         = Some (Codex_style.Rgb Codex_diff.light_tc_gutter_fg)
      && insert_gutter.bg
         = Some (Codex_style.Rgb Codex_diff.light_tc_add_num_bg)
      && delete_gutter.bg
         = Some (Codex_style.Rgb Codex_diff.light_tc_del_num_bg) );
    ( "light theme wrapped lines keep number gutter contrast",
      let backgrounds =
        S.fallback_backgrounds S.Light Codex_style.True_color
      in
      let rows =
        S.render_diff_line_rows ~indent:4 ~line_number:12 ~kind:S.Insert
          ~text:"abcdefghij" ~width:8 ~line_number_width:2
          ~theme:S.Light ~level:Codex_style.True_color
          ~backgrounds ~highlighted:false
      in
      List.length rows > 1
      && List.for_all
           (fun r ->
             r.S.row_gutter.fg
             = Some (Codex_style.Rgb Codex_diff.light_tc_gutter_fg)
             && r.row_gutter.bg
                = Some
                    (Codex_style.Rgb Codex_diff.light_tc_add_num_bg)
             && r.row_bg
                = Some
                    (Codex_style.Rgb Codex_diff.light_tc_add_line_bg))
           rows );
    ( "add diff uses path extension for highlighting",
      S.highlight_decision ~path:"highlight_add.rs"
        ~move_path:None ~line_count:1
      && (let rows =
            S.render_changes
              [ S.Add_file
                  ( "highlight_add.rs",
                    "pub fn sum(a: i32, b: i32) -> i32 { a + b }\n" ) ]
              ~cwd:"/" ~wrap_cols:80 ()
          in
          List.exists (fun r -> r.S.row_highlighted) rows) );
    ( "cpp module extensions use cpp highlighting",
      List.for_all
        (fun ext ->
          S.highlight_decision
            ~path:("math." ^ ext) ~move_path:None ~line_count:2)
        [ "cpp"; "cu"; "cuh"; "cppm"; "CPPM"; "cxxm"; "CxXm";
          "ixx"; "IXX" ] );
    ( "unknown extension falls back without syntax highlighting",
      (not
         (S.highlight_decision ~path:"math.unknown-extension"
            ~move_path:None ~line_count:2))
      && (let rows =
            S.render_changes
              [ S.Add_file
                  ( "math.unknown-extension",
                    "export module math;\nexport int value = 42;\n" ) ]
              ~cwd:"/" ~wrap_cols:80 ()
          in
          List.for_all (fun r -> not r.S.row_highlighted) rows) );
    ( "delete diff uses path extension for highlighting",
      S.highlight_decision ~path:"highlight_delete.py"
        ~move_path:None ~line_count:2 );
    ( "detect lang for common paths",
      S.detect_lang_for_path "foo.rs" <> None
      && S.detect_lang_for_path "bar.py" <> None
      && S.detect_lang_for_path "app.tsx" <> None
      && S.detect_lang_for_path "Makefile" = None
      && S.detect_lang_for_path "randomfile" = None );
    ( "wrap styled spans single line",
      List.length
        (S.wrap_styled_spans
           [ { S.span_text = "short"; span_style = S.style_default } ]
           80)
      = 1 );
    ( "wrap styled spans splits long content",
      List.length
        (S.wrap_styled_spans
           [ { S.span_text = String.make 100 'a';
               span_style = S.style_default } ]
           40)
      >= 3 );
    ( "wrap styled spans flushes at span boundary",
      let style_a =
        { S.style_default with fg = Some Codex_style.Red }
      in
      let style_b =
        { S.style_default with fg = Some Codex_style.Blue }
      in
      let result =
        S.wrap_styled_spans
          [ { S.span_text = "aaaa"; span_style = style_a };
            { S.span_text = "bb"; span_style = style_b } ]
          4
      in
      List.length result = 2
      && S.spans_text (List.hd result) = "aaaa"
      && S.spans_text (List.nth result 1) = "bb" );
    ( "wrap styled spans preserves styles",
      let style =
        { S.style_default with fg = Some Codex_style.Green }
      in
      let result =
        S.wrap_styled_spans
          [ { S.span_text = String.make 50 'x'; span_style = style } ]
          20
      in
      List.for_all
        (List.for_all (fun s -> s.S.span_style = style))
        result );
    ( "wrap styled spans tabs have visible width",
      let style =
        { S.style_default with fg = Some Codex_style.Green }
      in
      let result =
        S.wrap_styled_spans
          [ { S.span_text = "\tabcde"; span_style = style } ] 8
      in
      List.map S.spans_text result = [ "    abcd"; "e" ] );
    ( "wrap styled spans wraps before first overflowing char",
      let result =
        S.wrap_styled_spans
          [ { S.span_text = "abcd\t界"; span_style = S.style_default } ]
          5
      in
      List.map S.spans_text result = [ "abcd"; "    "; "界" ]
      && List.for_all
           (fun row -> S.display_width (S.spans_text row) <= 5)
           result );
    ( "fallback wrapping uses display width for tabs and wide chars",
      let rows =
        S.render_diff_line_rows ~indent:0 ~line_number:1
          ~kind:S.Insert ~text:"abcd\t界🙂" ~width:8
          ~line_number_width:1
          ~theme:S.Dark ~level:Codex_style.True_color
          ~backgrounds:
            (S.fallback_backgrounds S.Dark Codex_style.True_color)
          ~highlighted:false
      in
      List.length rows >= 2
      && List.for_all
           (fun r -> S.display_width r.S.row_text <= 8)
           rows
      && List.for_all
           (fun r -> not (contains r.S.row_text "\t"))
           rows );
    ( "large update diff skips highlighting",
      (not
         (S.highlight_decision ~path:"huge.rs" ~move_path:None
            ~line_count:10_001))
      && S.highlight_decision ~path:"huge.rs" ~move_path:None
           ~line_count:10_000 );
    ( "compact changes keep relative paths and exact references",
      S.compact_change_label ~path:"before/a.md" ~path_uri:None
        ~cwd:"/work"
      = "before/a.md"
      && List.for_all
           (fun wire ->
             S.compact_change_label ~path:"before/a.md"
               ~path_uri:(Some wire) ~cwd:"/work"
             = wire)
           [ "env://build/work/a.md"; "env://local/work/%FF" ] );
    ( "rename diff uses destination extension for highlighting",
      S.highlight_decision ~path:"foo.xyzzy"
        ~move_path:(Some "foo.rs") ~line_count:1
      && not
           (S.highlight_decision ~path:"foo.rs"
              ~move_path:(Some "foo.xyzzy") ~line_count:1) );
    ( "update diff preserves multiline highlight state within hunk",
      let states =
        S.hunk_string_states
          [ "    let s = \"hello"; "world\";" ]
      in
      List.map snd states = [ true; true ]
      && (let change =
            S.Update_file
              ( "demo.rs", None,
                update_patch [ "fn demo() {" ]
                  [ "    let s = \"hello\";" ]
                  [ "    let s = \"hello"; "world\";" ]
                  [ "}" ] )
          in
          let lines =
            S.render_changes [ change ] ~cwd:"/" ~wrap_cols:120 ()
          in
          let preview =
            S.render_changes [ change ] ~cwd:"/" ~wrap_cols:120
              ~preview_lines:3 ()
          in
          List.map (fun r -> r.S.row_text) preview
          = List.map
              (fun r -> r.S.row_text)
              [ List.nth lines 0; List.nth lines 2;
                List.nth lines 3; List.nth lines 4 ]) );
    (* ---- exec_cell/live_output_tests.rs (8) ---- *)
    ( "keeps all short lines and chunk boundaries within the live byte budget",
      let output = ref E.live_output_new in
      for line = 1 to 500 do
        output :=
          E.live_output_push !output (Printf.sprintf "line %d\n" line)
      done;
      List.iter
        (fun chunk -> output := E.live_output_push !output chunk)
        [ "hell"; "o\r"; "\n\nwor"; "ld" ];
      let expected =
        List.init 500 (fun i -> Printf.sprintf "line %d" (i + 1))
        @ [ "hello"; ""; "world" ]
      in
      E.live_output_total_lines !output = List.length expected
      && E.live_output_retained_lines !output
         = List.length expected
      && E.live_output_transcript_lines !output = expected );
    ( "switches to bounded storage after the byte budget and preserves split crlf",
      let line = String.make E.live_command_output_max_bytes 'x' in
      let output = E.live_output_push E.live_output_new line in
      let full_ok =
        List.hd (E.live_output_transcript_lines output) = line
      in
      let output = E.live_output_push output "y" in
      let bounded = List.hd (E.live_output_transcript_lines output) in
      full_ok && contains bounded "bytes omitted"
      && String.sub bounded (String.length bounded - 2) 2 = "xy"
      && List.for_all
           (fun crs ->
             let body =
               String.make
                 (E.live_command_output_max_bytes
                 - String.length crs)
                 'x'
             in
             let contiguous =
               E.live_output_push E.live_output_new
                 (body ^ crs ^ "\n")
             in
             let split =
               E.live_output_push E.live_output_new body
             in
             let split = E.live_output_push split crs in
             let partial_ok =
               let first =
                 List.hd (E.live_output_transcript_lines split)
               in
               first.[String.length first - 1] = 'x'
             in
             let split = E.live_output_push split "\n" in
             partial_ok
             && E.live_output_total_lines split = 1
             && E.live_output_retained_lines split = 1
             && E.live_output_lines split
                = E.live_output_lines contiguous)
           [ "\r"; "\r\r" ] );
    ( "truncated ansi sequence does not hide the retained tail",
      let prefix =
        String.make
          (E.live_command_output_line_head_bytes - 2)
          'x'
      in
      let osc =
        prefix ^ "\x1b]0;" ^ repeat "hidden" 4000
        ^ "\x07visible-tail"
      in
      let output = E.live_output_push E.live_output_new osc in
      let rendered = plain (List.hd (E.live_output_lines output)) in
      contains rendered "bytes omitted"
      && String.sub rendered (String.length rendered - 12) 12
         = "visible-tail"
      && List.hd (E.live_output_transcript_lines output) = osc );
    ( "bounds long no newline output and preserves utf8 head and tail",
      let chunk = repeat "🦀" 1024 in
      let output = ref E.live_output_new in
      for _ = 1 to 600 do
        output := E.live_output_push !output chunk
      done;
      let line = List.hd (E.live_output_lines !output) in
      let retained_bytes =
        E.live_command_output_line_head_bytes
        + E.live_command_output_line_tail_bytes
        - (E.live_command_output_line_head_bytes mod 4)
        - (E.live_command_output_line_tail_bytes mod 4)
      in
      E.live_output_total_lines !output = 1
      && E.live_output_retained_lines !output = 1
      && contains line "🦀🦀🦀"
      && contains line
           (Printf.sprintf "... %d bytes omitted ..."
              (600 * String.length chunk - retained_bytes))
      && String.length line < E.live_command_output_max_bytes );
    ( "retained output stays within the live byte budget",
      let body = repeat "output " 4000 in
      let output = ref E.live_output_new in
      for line = 1 to 180 do
        output :=
          E.live_output_push !output
            (Printf.sprintf "head-%d %s tail-%d\n" line body line)
      done;
      output :=
        E.live_output_push !output
          ("partial-head " ^ body ^ " partial-tail");
      let lines = E.live_output_lines !output in
      E.live_output_total_lines !output = 181
      && E.live_output_retained_lines !output = 101
      && contains (List.hd lines) "head-1 "
      && contains (List.nth lines 50) "head-131 "
      && contains (List.nth lines 100) " partial-tail"
      && List.nth (E.live_output_transcript_lines !output) 50
         = "… +80 lines"
      && List.fold_left
           (fun acc l -> acc + String.length l)
           0 lines
         <= E.live_command_output_max_bytes );
    ( "progress redraws agree across chunks and the live byte limit",
      List.for_all
        (fun prefix ->
          let output = ref E.live_output_new in
          output := E.live_output_push !output prefix;
          output := E.live_output_push !output "\n";
          List.for_all
            (fun (chunk, expected) ->
              output := E.live_output_push !output chunk;
              let row =
                List.nth (E.live_output_lines !output)
                  (List.length (E.live_output_lines !output) - 1)
              in
              styled_graphemes row = styled_graphemes expected)
            [ ("abcdef\r", "abcdef");
              ("XY", "XYcdef");
              ("\x1b[", "XYcdef");
              ("K", "XY");
              ("\r界\xcc\x81ok\r!", "! ok");
              ("\r\x1b[0K100%", "100%");
              ("\rDownloading 100%\r\x1b[2KDone", "Done");
              ("\rXY\x1b[2K!", "  !");
              ("\r\x1b[K\r\x1b[K\r\x1b[K", "");
              ("\x1b[31m10%\r", "\x1b[31m10%");
              ("100%\x1b[0m", "\x1b[31m100%\x1b[0m");
              ("\r\x1b[31mabcdef\rXY\rZ", "\x1b[31mZYcdef");
              ("\r\x1b[32m!", "\x1b[32m!\x1b[31mYcdef");
              ( "\r\x1b[1;44;31m.\x1b[39m\rFinished",
                "\x1b[1;44mFinished" ) ])
        [ ""; String.make E.live_command_output_max_bytes 'x' ] );
    ( "overwritten colors do not consume the preview budget",
      let raw = repeat "\x1b[31m.\x1b[39m\r" 1100 ^ "Done!" in
      let live = E.live_output_push E.live_output_new raw in
      let pending =
        E.pending_push_str E.pending_empty raw
      in
      let completed = E.command_output_new 0 raw in
      E.plain_output_text (E.pending_render pending) = "Done!"
      && List.for_all
           (fun row ->
             plain row = "Done!"
             && List.for_all
                  (fun (_, codes) -> codes = [])
                  (styled_graphemes row))
           [ List.hd (E.live_output_lines live);
             E.command_output_line raw ]
      && completed.exit_code = 0 );
    ( "long redraw overwrites columns before abbreviating the row",
      let output = E.live_output_new in
      let output =
        E.live_output_push output
          (String.make E.live_command_output_max_bytes 'x')
      in
      let output = E.live_output_push output "\n" in
      let output =
        E.live_output_push output (String.make 15_000 'x')
      in
      let output =
        E.live_output_push output
          ("\r" ^ String.make 12_000 'y' ^ "\rabc\rXY\r\n")
      in
      let expected = E.live_output_new in
      let expected = E.live_output_push expected "XYc" in
      let expected =
        E.live_output_push expected (String.make 11_997 'y')
      in
      let expected =
        E.live_output_push expected (String.make 3_000 'x')
      in
      let last lines = List.nth lines (List.length lines - 1) in
      last (E.live_output_lines output)
      = last (E.live_output_lines expected) );
    (* ---- exec_cell/render.rs (14) ---- *)
    ( "user shell output is limited by screen lines",
      let long_url_like =
        "https://example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/"
        ^ repeat "very-long-segment-" 120
      in
      let output =
        E.command_output_new 0
          (long_url_like ^ "\n" ^ long_url_like ^ "\n")
      in
      let rows =
        S.user_shell_display_rows ~command_text:"echo long"
          ~output ~width:20
      in
      let output_rows = List.length rows - 1 in
      output_rows <= E.user_shell_tool_call_max_lines
      && List.exists (fun r -> contains r "… +") rows
      && contains (String.concat " " rows) "⌃t to view transcript" );
    ( "truncate lines middle keeps omitted count in line units",
      let lines =
        [ "  └ short";
          "    this-is-a-very-long-token-that-wraps-many-rows";
          "    " ^ E.output_ellipsis_text 4;
          "    tail" ]
      in
      let truncated =
        E.truncate_lines_middle_rows lines ~max_rows:2 ~width:80
          ~omitted_hint:(Some 4) ~ellipsis_prefix:"    "
      in
      List.exists
        (fun l -> contains l "… +6 lines (⌃t to view transcript)")
        truncated );
    ( "output lines ellipsis includes transcript hint",
      let output =
        E.command_output_new 0
          (String.concat "\n"
             (List.init 7 (fun i -> string_of_int (i + 1))))
      in
      let rendered =
        E.output_lines (Some output)
          { E.line_limit = 2; only_err = false;
            include_angle_pipe = false; include_prefix = false }
      in
      rendered.out_lines
      = [ "1"; "2"; "… +3 lines (⌃t to view transcript)"; "6";
          "7" ] );
    ( "output lines handles newline dense output without materializing every line",
      let output =
        E.command_output_new 0 (String.make 100_000 '\n')
      in
      let rendered =
        E.output_lines (Some output)
          { E.line_limit = 5; only_err = false;
            include_angle_pipe = false; include_prefix = false }
      in
      List.length rendered.out_lines = 11
      && rendered.omitted = Some 99_990 );
    ( "streamed output renders head tail previews",
      let cell =
        E.exec_cell_new
          { E.call_id = "call-id";
            command = [ "bash"; "-lc"; "echo output" ];
            parsed = []; output = None; source = E.Source_agent;
            duration_ms = None; interaction_input = None }
          false
      in
      let cell = ref cell in
      let appended = ref true in
      for line = 1 to 160 do
        let next, ok =
          E.exec_append_output !cell "call-id"
            (Printf.sprintf "line %d\n" line)
        in
        cell := next;
        appended := !appended && ok
      done;
      let output =
        Option.get (List.hd !cell.group.calls).output
      in
      let agent =
        E.output_lines (Some output)
          { E.line_limit = E.tool_call_max_lines;
            only_err = false; include_angle_pipe = false;
            include_prefix = false }
      in
      let user_shell =
        E.output_lines (Some output)
          { E.line_limit = E.user_shell_tool_call_max_lines;
            only_err = false; include_angle_pipe = false;
            include_prefix = false }
      in
      !appended
      && List.length agent.out_lines = 11
      && agent.omitted = Some 150
      && List.hd agent.out_lines = "line 1"
      && List.nth agent.out_lines 10 = "line 160"
      && List.length user_shell.out_lines = 101
      && user_shell.omitted = Some 60
      && List.hd user_shell.out_lines = "line 1"
      && List.nth user_shell.out_lines 100 = "line 160" );
    ( "truncated live output preview and transcript snapshot",
      let hidden = repeat "\x1b[2m" 300_000 in
      let raw =
        "\x1b[31mhead error that wraps onto the next row\x1b[0m"
        ^ hidden ^ "\x1b[32mtail output that also wraps\x1b[0m"
      in
      let live = E.live_output_push E.live_output_new raw in
      let preview = List.hd (E.live_output_lines live) in
      let transcript =
        List.hd (E.live_output_transcript_lines live)
      in
      contains (plain preview) "bytes omitted"
      && contains (plain preview) "head error"
      && contains (plain preview) "tail output that also wraps"
      && contains (plain transcript) "bytes omitted"
      && contains (plain transcript) "head error"
      && contains (plain transcript)
           "tail output that also wraps" );
    ( "powershell skill read snapshot",
      let command =
        [ "powershell.exe"; "-Command";
          "Get-Content C:\\skills\\demo\\SKILL.md" ]
      in
      match S.powershell_read_name command with
      | Some name ->
          S.exploring_display_rows ~read_name:name
          = [ "• Exploring"; "  └ Read SKILL.md" ]
      | None -> false );
    ( "command truncation ellipsis does not include transcript hint",
      E.limit_lines_from_start [ "first"; "second"; "third" ] 2
      = [ "first"; "second"; "… +1 line" ] );
    ( "truncate lines middle does not truncate blank prefixed output lines",
      let lines =
        "  └ start" :: List.init 26 (fun _ -> "    ")
        @ [ "    end" ]
      in
      E.truncate_lines_middle_rows lines ~max_rows:28 ~width:80
        ~omitted_hint:None ~ellipsis_prefix:""
      = lines );
    ( "command display does not split long url token",
      let url =
        "http://example.com/long-url-with-dashes-wider-than-terminal-window/blah-blah-blah-text/more-gibberish-text"
      in
      let rows =
        S.command_display_rows ~verb:"Running"
          ~command_text:("echo " ^ url) ~width:36
      in
      List.length (List.filter (fun r -> contains r url) rows)
      = 1 );
    ( "active command without animations is stable",
      let rows () =
        S.command_display_rows ~verb:"Running"
          ~command_text:"echo done" ~width:80
      in
      rows () = rows () && rows () = [ "• Running echo done" ] );
    ( "exploring display does not split long url like search query",
      let url_like =
        "example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/with/a/very/long/path"
      in
      let rows =
        S.command_display_rows ~verb:"Searching for"
          ~command_text:url_like ~width:36
      in
      List.length
        (List.filter (fun r -> contains r url_like) rows)
      = 1 );
    ( "output display does not split long url like token without scheme",
      let url =
        "example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/session_id=abc123def456ghi789jkl012mno345pqr678"
      in
      let rows = S.wrap_preserving_tokens url 32 in
      List.length (List.filter (fun r -> contains r url) rows)
      = 1 );
    ( "transcript view renders wrapped url like rows without clipping",
      let url =
        "https://example.test/api/v1/projects/alpha-team/releases/2026-02-17/builds/1234567890/artifacts/reports/performance/summary/detail/with/a/very/long/path/that/keeps/going/for/testing/purposes"
      in
      let rows = S.transcript_wrap_rows url 36 in
      List.length rows > 1
      && String.concat "" rows = url
      && List.for_all (fun r -> S.display_width r <= 36) rows );
    (* ---- exec_cell/transcript_tests.rs (1) ---- *)
    ( "raw grouped history retains terminal input and omits reasoning",
      let group =
        [ S.Read_detail ("first.txt", "first output");
          S.Reasoning_detail "Inspecting the next file";
          S.Terminal_input_detail "continue\n";
          S.Read_detail ("second.txt", "second output") ]
      in
      let raw = S.group_raw_lines group in
      let rich = S.group_transcript_lines group in
      let earlier =
        [ S.Read_detail ("earlier.txt", "earlier output");
          S.Reasoning_detail "Inspect the first file";
          S.Terminal_input_detail "next\n" ]
      in
      let prepended_raw, prepended_rich =
        S.group_prepend earlier group
      in
      List.exists (fun l -> contains l "continue") raw
      && not
           (List.exists
              (fun l -> contains l "Inspecting the next file")
              raw)
      && List.exists
           (fun l -> contains l "Inspecting the next file")
           rich
      && prepended_raw
         = S.group_raw_lines earlier @ [ "" ] @ raw
      && prepended_rich
         = S.group_transcript_lines earlier @ [ "" ] @ rich );
    (* ---- get_git_diff.rs (12) ---- *)
    ( "diff profile after live reattachment",
      G.resolve_profile (Some "session-only")
        ~has_profile:(fun id -> Ok (id = "session-only" || id = "disk"))
      = Ok (Some "session-only")
      && G.resolve_profile (Some "unknown")
           ~has_profile:(fun _ -> Ok false)
         = Ok None
      && G.resolve_profile (Some ":read-only")
           ~has_profile:(fun _ -> Error "must not be checked")
         = Ok (Some ":read-only")
      && G.resolve_profile (Some "disk")
           ~has_profile:(fun _ -> Error "runner down")
         = Error "runner down"
      && S.assemble_git_diff ~staged:(Ok "") ~unstaged:""
           ~untracked:[]
         = "" );
    ( "get git diff returns not git for non git cwd",
      let probe : G.probe_output =
        { exit_code = 128; stdout = "";
          stderr =
            "fatal: not a git repository (or any of the parent \
             directories): .git\n" }
      in
      let record =
        S.git_command ~cwd:"/workspace" ~root_args:[]
          ~permission_profile:(Some ":workspace")
          ~fsmonitor_config:S.fsmonitor_disabled_config
          ~overrides:[] G.worktree_probe
      in
      G.worktree_root_args
        ~permission_profile:(Some ":workspace") probe
      = Ok None
      && record.argv
         = [ "git"; "-c"; S.safe_bare_config; "-c";
             "core.fsmonitor=false"; "-c";
             "core.hooksPath=/dev/null"; "rev-parse";
             "--is-inside-work-tree"; "--show-cdup";
             "--absolute-git-dir" ]
      && S.command_metadata_ok [ record ] ~cwd:"/workspace" );
    ( "get git diff preserves profiled worktree discovery errors",
      let probe : G.probe_output =
        { exit_code = 128; stdout = "";
          stderr =
            "fatal: gitfile does not point to a valid repository: \
             /linked/.git\n" }
      in
      G.worktree_root_args
        ~permission_profile:(Some ":workspace") probe
      = Error
          "git rev-parse failed under the session permission \
           profile (exit 128).\n\
           fatal: gitfile does not point to a valid repository: \
           /linked/.git" );
    ( "get git diff disables helpers for tracked and untracked diffs",
      let decision =
        S.fsmonitor_decision
          ~configured:(Some "/tmp/fsmonitor-helper")
          ~is_builtin_daemon:false
      in
      let overrides =
        match
          G.filter_config_overrides
            { G.exit_code = 0;
              stdout = "filter.evil.clean\x00filter.evil.process\x00";
              stderr = "" }
        with
        | Ok overrides -> overrides
        | Error _ -> []
      in
      let records =
        git_records
          ~fsmonitor_config:(S.fsmonitor_config_of decision)
          ~overrides
          [ G.diff_args; G.diff_args @ [ "--cached" ];
            G.diff_args
            @ [ "--no-index"; "--"; "/dev/null"; "new.txt" ] ]
      in
      let diff =
        S.assemble_git_diff
          ~staged:(Error "staged failed") ~unstaged:"tracked\n"
          ~untracked:
            [ { S.untracked_line = "new.txt";
                untracked_decoded = Some "new.txt";
                untracked_exit = 1;
                untracked_stdout = "untracked\n";
                untracked_stderr = "" } ]
      in
      decision = S.Fsmonitor_disabled
      && overrides
         = [ ("filter.evil.clean", "");
             ("filter.evil.process", "");
             ("filter.evil.required", "false") ]
      && List.for_all
           (fun r ->
             r.S.permission_profile = Some ":workspace"
             && List.assoc_opt "GIT_CONFIG_COUNT" r.env = Some "3"
             && contains (String.concat " " r.argv)
                  "core.fsmonitor=false")
           records
      && S.command_metadata_ok records ~cwd:"/workspace"
      && diff
         = "Warning: incomplete diff. Staged changes are \
            unavailable.\ntracked\nuntracked\n" );
    ( "get git diff preserves builtin fsmonitor for diff workflow",
      let decision =
        S.fsmonitor_decision ~configured:(Some "true")
          ~is_builtin_daemon:true
      in
      let diff =
        S.assemble_git_diff ~staged:(Ok "staged\n")
          ~unstaged:"tracked\n"
          ~untracked:
            [ { S.untracked_line = "gone.txt";
                untracked_decoded = Some "gone.txt";
                untracked_exit = 1; untracked_stdout = "";
                untracked_stderr = "no such file" };
              { S.untracked_line = "bad-%C3%A9";
                untracked_decoded = None; untracked_exit = 0;
                untracked_stdout = ""; untracked_stderr = "" };
              { S.untracked_line = "nested/";
                untracked_decoded = Some "nested/";
                untracked_exit = 0; untracked_stdout = "hidden";
                untracked_stderr = "" };
              { S.untracked_line = "new.txt";
                untracked_decoded = Some "new.txt";
                untracked_exit = 1;
                untracked_stdout = "untracked\n";
                untracked_stderr = "" } ]
      in
      S.fsmonitor_config_of decision = "core.fsmonitor=true"
      && contains diff "Could not compare \"gone.txt\""
      && contains diff "Unsupported untracked path bad-%C3%A9"
      && not (contains diff "hidden")
      && contains (plain diff) "Staged\nstaged\n"
      && contains diff "untracked\n" );
    ( "get git diff accepts diff exit code one",
      match
        G.capture_diff_result []
          { G.exit_code = 1; stdout = "tracked\n"; stderr = "" }
      with
      | Ok output -> output.stdout = "tracked\n"
      | Error _ -> false );
    ( "get git diff rejects unexpected git diff status",
      match
        G.capture_diff_result []
          { G.exit_code = 2; stdout = ""; stderr = "" }
      with
      | Error message ->
          message
          = "git [\"diff\", \"--no-textconv\", \"--no-ext-diff\", \
             \"--submodule=short\", \"--ignore-submodules=dirty\", \
             \"--color\"] failed with status 2"
      | Ok _ -> false );
    ( "staged changes remain visible when reversed in the working tree",
      let staged_only =
        plain
          (S.assemble_git_diff
             ~staged:(Ok "+new file\n-before\n+after\n")
             ~unstaged:"" ~untracked:[])
      in
      let mixed =
        plain
          (S.assemble_git_diff
             ~staged:(Ok "+new file\n-before\n+after\n")
             ~unstaged:"-after\n+before\n" ~untracked:[])
      in
      contains staged_only "Staged\n"
      && contains staged_only "+new file"
      && contains staged_only "-before\n+after"
      && contains mixed "\nUnstaged and untracked\n"
      && contains mixed "-after\n+before" );
    ( "subdirectory diff matches worktree root",
      let probe : G.probe_output =
        { exit_code = 0;
          stdout = "true\n../\n/repo/.git\n"; stderr = "" }
      in
      G.worktree_root_args ~permission_profile:None probe
      = Ok
          (Some
             [ "-C"; "../"; "--git-dir=/repo/.git";
               "--work-tree=." ])
      && S.display_path_for "/repo/outside-猫.txt" "/repo"
         = "outside-猫.txt"
      && (let assemble () =
            S.assemble_git_diff ~staged:(Ok "")
              ~unstaged:
                "diff --git a/outside-猫.txt b/outside-猫.txt\n+猫\n"
              ~untracked:[]
          in
          assemble () = assemble ()
          && contains (assemble ()) "outside-猫.txt") );
    ( "get git diff does not fetch missing blobs",
      let records =
        git_records
          ~fsmonitor_config:S.fsmonitor_disabled_config
          ~overrides:[] [ G.diff_args; G.untracked_list ]
      in
      List.for_all
        (fun r ->
          List.assoc_opt "GIT_NO_LAZY_FETCH" r.S.env = Some "1"
          && List.assoc_opt "GIT_ALLOW_PROTOCOL" r.env = Some "")
        records
      && S.helpers_never_execute records );
    ( "get git diff does not execute configured filters fsmonitor or hooks",
      let overrides =
        match
          G.filter_config_overrides
            { G.exit_code = 0;
              stdout =
                "filter.x=y.clean\x00filter.x=y.process\x00";
              stderr = "" }
        with
        | Ok overrides -> overrides
        | Error _ -> []
      in
      let records =
        git_records
          ~fsmonitor_config:S.fsmonitor_disabled_config
          ~overrides [ G.diff_args ]
      in
      overrides
      = [ ("filter.x=y.clean", ""); ("filter.x=y.process", "");
          ("filter.x=y.required", "false") ]
      && List.for_all
           (fun r ->
             contains (String.concat " " r.S.argv)
               "core.hooksPath=/dev/null"
             && contains (String.concat " " r.argv)
                  "core.fsmonitor=false"
             && List.assoc_opt "GIT_CONFIG_VALUE_0" r.env
                = Some ""
             && List.assoc_opt "GIT_CONFIG_VALUE_2" r.env
                = Some "false")
           records
      && S.helpers_never_execute records );
    ( "get git diff does not execute helpers while checking dirty submodules",
      List.mem "--ignore-submodules=dirty" G.diff_args
      && List.mem "--submodule=short" G.diff_args
      && List.mem "--no-textconv" G.diff_args
      && List.mem "--no-ext-diff" G.diff_args
      && S.assemble_git_diff ~staged:(Ok "") ~unstaged:""
           ~untracked:[]
         = "" );
  ]
