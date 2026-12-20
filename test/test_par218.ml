(* par218: syntect exact colours. Original syntax.ts scope
   rules: diff.plus/minus/delta = diff text on diff background,
   comment.todo/note info + comment.warning warning +
   comment.error error (tag word only, bold italic),
   string.regexp keyword, attribute feedback.warning,
   keyword.directive keyword italic, symbol string. *)
open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("test_par218: " ^ name)

let contains h n =
  let lh = String.length h and ln = String.length n in
  let rec go i = i + ln <= lh && (String.sub h i ln = n || go (i + 1)) in
  ln = 0 || go 0

let mdc t =
  String.concat "\n" (Tui_message.markdown_lines ~color:true ~width:80 t)

let fg_seq ?(italic = false) ?(bold = false) ?bg (c : Tui_theme.color) =
  "\027["
  ^ (if bold then "1;" else "")
  ^ (if italic then "3;" else "")
  ^ Printf.sprintf "38;2;%d;%d;%d" c.r c.g c.b
  ^ (match bg with
     | Some (b : Tui_theme.color) ->
         Printf.sprintf ";48;2;%d;%d;%d" b.r b.g b.b
     | None -> "")
  ^ "m"

let () =
  let theme = Tui_theme.default in
  let syn = theme.Tui_theme.syntax in
  let d = theme.Tui_theme.diff in
  (* diff fence exact colours *)
  let diff =
    mdc "```diff\n@@ -1 +1 @@\n ctx line\n-old line\n+new line\n```"
  in
  check "diff plus text+bg"
    (contains diff
       (fg_seq ~bg:d.background_added d.text_added ^ "+new line"));
  check "diff minus text+bg"
    (contains diff
       (fg_seq ~bg:d.background_removed d.text_removed ^ "-old line"));
  check "diff delta context text+bg"
    (contains diff
       (fg_seq ~bg:d.background_context d.text_context ^ " ctx line"));
  (* comment tags: only the tag word, TODO/NOTE info *)
  let py = mdc "```python\n# TODO fix this\n# FIXME broken\n# HACK workaround\n```" in
  check "comment todo info tag only"
    (contains py
       (fg_seq ~italic:true ~bold:true
          theme.Tui_theme.text_feedback_info.base
       ^ "TODO")
    && contains py (fg_seq ~italic:true syn.comment ^ " fix this"));
  check "comment fixme error tag"
    (contains py
       (fg_seq ~italic:true ~bold:true
          theme.Tui_theme.text_feedback_error.base
       ^ "FIXME"));
  check "comment hack warning tag"
    (contains py
       (fg_seq ~italic:true ~bold:true
          theme.Tui_theme.text_feedback_warning.base
       ^ "HACK"));
  check "plain comment unchanged"
    (contains (mdc "```python\n# ordinary note\n```")
       (fg_seq ~italic:true syn.comment ^ "# ordinary note"));
  (* JS regex literal vs division *)
  let js = mdc "```ts\nconst re = /ab+c/gi;\nconst q = a / b / c;\nreturn /x$/.test(s);\n```" in
  check "regexp keyword color"
    (contains js (fg_seq syn.keyword ^ "/ab+c/gi"));
  check "regexp after return"
    (contains js (fg_seq syn.keyword ^ "/x$/"));
  check "division not regexp"
    (not (contains js (fg_seq syn.keyword ^ "/ b /")));
  (* Rust attribute *)
  let rs = mdc "```rust\n#[derive(Debug, Clone)]\nstruct S;\n```" in
  check "rust attribute warning"
    (contains rs
       (fg_seq theme.Tui_theme.text_feedback_warning.base
       ^ "#[derive(Debug, Clone)]"));
  (* C preprocessor directive *)
  let c = mdc "```c\n#include <stdio.h>\n#define MAX 10\nint main(void) { return 0; }\n```" in
  check "include directive keyword italic"
    (contains c (fg_seq ~italic:true syn.keyword ^ "#include"));
  check "define directive keyword italic"
    (contains c (fg_seq ~italic:true syn.keyword ^ "#define"));
  (* Ruby symbol vs hash key / scope *)
  let rb = mdc "```ruby\nx = :ready\nsend(:go)\n```" in
  check "ruby symbol string color"
    (contains rb (fg_seq syn.string_ ^ ":ready"));
  check "ruby symbol arg string color"
    (contains rb (fg_seq syn.string_ ^ ":go"));
  print_endline "test_par218 ok"
