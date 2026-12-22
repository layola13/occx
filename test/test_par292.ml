(* par292: dialogs/palette/pickers/question/permission rescan vs
   v2.6.6. Sources (text only): ui/src/form.rs (toggle_multiselect,
   set_multiselect_custom, rows, validate), tui routes/session/
   form.rs (Rust trim, f64 parse, on_paste strip/CRLF),
   tui dialogs/skill.rs (split_whitespace description, title
   padding in characters).
   Fixes locked here:
   - multiselect toggle/custom-replace remove the first
     occurrence only, keeping duplicated copies;
   - an unset custom answer does not hide an empty-string
     extra row, a set one does;
   - form commit trims Rust whitespace (U+0085 yes, U+FEFF no),
     parses numbers with Rust f64 grammar (no hex/underscores),
     rejects non-finite, and prints JS number text;
   - bracketed paste strips ANSI and folds CRLF/CR;
   - skill descriptions collapse Rust whitespace and titles pad
     by character count, not UTF-16 units. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par292: " ^ name)

let field ?(type_ = "multiselect") ?(required = false) ?(custom = true)
    ?(options = [ ("a", "A", None); ("b", "B", None) ]) key =
  {
    Form_present.key;
    title = Some key;
    description = None;
    type_;
    required;
    custom;
    default = None;
    options;
    has_options = options <> [];
    hidden = false;
    format = None;
    min_length = None;
    max_length = None;
    pattern = None;
    placeholder = None;
    minimum = None;
    maximum = None;
    min_items = None;
    max_items = None;
    when_ = [];
    url = None;
  }

let answer view key = List.assoc_opt key view.Form_present.answers

let () =
  (* toggle removes first occurrence only *)
  let f = field "q" in
  let view = Form_present.create_view ~title:"t" ~fields:[ f ] in
  let view =
    Form_present.set_answer view "q"
      (Json.Array [ Json.String "a"; Json.String "a"; Json.String "b" ])
  in
  let view = Form_present.toggle_multi view f (Json.String "a") in
  check "toggle first only"
    (answer view "q"
     = Some (Json.Array [ Json.String "a"; Json.String "b" ]));
  (* custom replace removes first occurrence of previous only *)
  let view =
    Form_present.set_answer view "q"
      (Json.Array [ Json.String "x"; Json.String "x" ])
  in
  let view = Form_present.set_custom view "q" "x" in
  let view = Form_present.set_multiselect_custom view f "y" in
  check "custom replace first only"
    (answer view "q"
     = Some (Json.Array [ Json.String "x"; Json.String "y" ]));
  (* rows_of: empty-string extra row visible until custom set *)
  let view = Form_present.create_view ~title:"t" ~fields:[ f ] in
  let view =
    Form_present.set_answer view "q"
      (Json.Array [ Json.String "a"; Json.String "" ])
  in
  let titles view =
    List.map (fun (_, label, _) -> label) (Form_present.rows_of view f)
  in
  check "empty extra row shown" (titles view = [ "A"; "B"; "" ]);
  let view = Form_present.set_custom view "q" "" in
  check "empty extra row hidden once custom set"
    (titles view = [ "A"; "B" ]);
  (* rust trim + number grammar *)
  let nf = field ~type_:"number" ~options:[] "n" in
  let commit text =
    let view = Form_present.create_view ~title:"t" ~fields:[ nf ] in
    let view = { view with Form_present.text } in
    Form_present.commit_input view
  in
  let view, ok = commit "\xc2\x85 1.5 \xc2\x85" in
  check "NEL trimmed, number ok"
    (ok && answer view "n" = Some (Json.Number "1.5"));
  let _, ok = commit "\xef\xbb\xbf1.5" in
  check "FEFF not trimmed" (not ok);
  let _, ok = commit "1_000" in
  check "underscore rejected" (not ok);
  let _, ok = commit "0x10" in
  check "hex rejected" (not ok);
  let _, ok = commit "inf" in
  check "inf rejected as non-finite" (not ok);
  let _, ok = commit "NaN" in
  check "nan rejected as non-finite" (not ok);
  let view, ok = commit "1e20" in
  check "large number JS text"
    (ok && answer view "n" = Some (Json.Number "100000000000000000000"));
  let view, ok = commit "0.0000001" in
  check "small number JS text"
    (ok && answer view "n" = Some (Json.Number "1e-7"));
  let view, ok = commit ".5" in
  check "leading dot ok" (ok && answer view "n" = Some (Json.Number "0.5"));
  let _, ok = commit "1e" in
  check "bare exponent rejected" (not ok);
  (* paste normalization *)
  let sf = field ~type_:"string" ~options:[] "s" in
  let view = Form_present.create_view ~title:"t" ~fields:[ sf ] in
  let view, _ =
    Form_present.paste_view view "\x1b[31mred\x1b[0m\r\nnext\rline"
  in
  check "paste strips ansi and folds CRLF"
    (view.Form_present.text = "red\nnext\nline");
  (* skill collapse + padding *)
  check "collapse NEL"
    (Tui_dialogs.collapse_ws "a\xc2\x85\xc2\x85b" = "a b");
  check "collapse keeps FEFF"
    (Tui_dialogs.collapse_ws "a\xef\xbb\xbfb" = "a\xef\xbb\xbfb");
  let skills =
    [
      {
        Tui_dialogs.id = "s1";
        skill_name = "\xf0\x90\x80\x80a";
        description = None;
      };
      { Tui_dialogs.id = "s2"; skill_name = "abc"; description = None };
    ]
  in
  let dialog = Tui_dialogs.skill_dialog (Tui_dialogs.Loaded skills) in
  let titles =
    List.map
      (fun (item : Tui_dialog.item) -> item.title)
      dialog.Tui_dialog.options
  in
  check "skill title padded by chars"
    (titles = [ "\xf0\x90\x80\x80a "; "abc" ]);
  print_endline "par292 ok"
