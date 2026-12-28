(* par317: home/sidebar/session-tabs/footer/terminal-diff/
   review/question-permission-form rescan vs opencode v2.6.6
   (routes/session/form.tsx, util/form.ts, schema form.ts;
   read as text only).

   Gaps fixed:
   - form metadata.message reaches the FormPrompt (and mini
     footer form) under the title; it was dropped by the
     presenter seam, and an empty message shows nothing.
   - textual textarea initialValue is input() || displayValue:
     commitInput stores custom "", so returning to a committed
     textual field shows its answer again instead of blank,
     and a cleared answer no longer resurrects the default.
   - an empty placeholder is falsy and falls through to the
     format placeholder.
   - a present-but-empty options array is still an options
     field (not textual, single submits directly, custom row,
     validation rejects unlisted answers).
   - external empty title/description render no row.
   - review/textual number answers render as JS String(value),
     not raw JSON text (1e2 -> "100"). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par317: " ^ name)

let contains needle lines =
  List.exists
    (fun line ->
      let n = String.length needle and m = String.length line in
      let rec go i =
        i + n <= m && (String.sub line i n = needle || go (i + 1))
      in
      go 0)
    lines

let step view key = fst (Form_present.step_view view key)

let chars view text =
  List.fold_left
    (fun view c ->
      step view (Form_present.Char_key (String.make 1 c)))
    view
    (List.init (String.length text) (String.get text))

(* --- textual answer survives tab away/back; cleared default
       does not resurrect --- *)
let () =
  let name =
    Form_present.make_field ~key:"name" ~title:"Name"
      ~default:(Json.String "preset") "string"
  in
  let other =
    Form_present.make_field ~key:"other" ~title:"Other" "string"
  in
  let view =
    Form_present.create_view ~title:"T" ~fields:[ name; other ]
  in
  check "default shows initially" (view.text = "preset");
  let view = chars { view with text = "" } "alice" in
  let view = step view Form_present.Tab_key in
  check "tab advances" (view.tab = 1);
  let view = step view Form_present.Shift_tab_key in
  check "committed answer shows on return" (view.text = "alice");
  (* clear it: empty commit on an optional field, tab away/back *)
  let view = step { view with text = "" } Form_present.Tab_key in
  let view = step view Form_present.Shift_tab_key in
  check "cleared answer stays empty" (view.text = "")

(* --- empty placeholder stays empty (par433: routes/session/
       form.rs placeholder() takes the field's own placeholder
       as-is, unlike the TS falsy fall-through) --- *)
let () =
  let email =
    Form_present.make_field ~key:"e" ~format:"email" ~placeholder:""
      "string"
  in
  check "empty placeholder kept over format"
    (Form_present.placeholder email = "");
  let plain =
    Form_present.make_field ~key:"p" ~placeholder:"" "string"
  in
  check "empty placeholder kept over default"
    (Form_present.placeholder plain = "");
  let given =
    Form_present.make_field ~key:"g" ~placeholder:"e.g. hi" "string"
  in
  check "placeholder kept" (Form_present.placeholder given = "e.g. hi")

(* --- present-but-empty options --- *)
let () =
  let field =
    Form_present.make_field ~key:"choice" ~title:"Choice" ~custom:true
      ~has_options:true ~options:[] "string"
  in
  check "empty options not textual" (not (Form_present.textual field));
  check "empty options has custom row" (Form_present.has_custom field);
  let view = Form_present.create_view ~title:"T" ~fields:[ field ] in
  check "empty options single submits" (Form_present.single view);
  let candidate =
    {
      view with
      Form_present.answers = [ ("choice", Json.String "nope") ];
    }
  in
  (* custom allows unlisted; without custom it rejects *)
  check "custom empty options accepts"
    (Form_present.validate_field candidate field = None);
  let strict = { field with custom = false } in
  check "strict empty options rejects"
    (Form_present.validate_field candidate strict
     = Some "Select an available option");
  let plain =
    Form_present.make_field ~key:"plain" ~title:"Plain" "string"
  in
  check "absent options textual" (Form_present.textual plain);
  check "absent options not single"
    (not
       (Form_present.single
          (Form_present.create_view ~title:"T" ~fields:[ plain ])))

(* --- number answers render as JS String(value) --- *)
let () =
  let field =
    Form_present.make_field ~key:"n" ~title:"N"
      ~default:(Json.Number "1e2") "number"
  in
  let other =
    Form_present.make_field ~key:"o" ~title:"O" "string"
  in
  let view =
    Form_present.create_view ~title:"T" ~fields:[ field; other ]
  in
  check "textual number js text" (view.text = "100");
  check "review number js text"
    (Form_present.display_value view field = "100")

(* --- metadata.message under the title; external empty
       title/description rows --- *)
let () =
  let session = Session.create_new ~title:"Root" () in
  Session.add_user session "hi";
  let tui = Tui.create ~color_enabled:false session in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let field =
    Form_present.make_field ~key:"q" ~title:"Q"
      ~options:[ ("a", "A", None) ] "string"
  in
  let view =
    {
      (Form_present.create_view ~title:"Ask" ~fields:[ field ]) with
      Form_present.view_message = Some "Read this first";
    }
  in
  let lines =
    Tui_app.form_lines ~color:false ~height:36 ~width:100 state view
  in
  check "message shown" (contains "Read this first" lines);
  let view =
    {
      (Form_present.create_view ~title:"Ask" ~fields:[ field ]) with
      Form_present.view_message = Some "";
    }
  in
  let lines_empty =
    Tui_app.form_lines ~color:false ~height:36 ~width:100 state view
  in
  (* par437: form.rs view() adds the row for Some("") too *)
  check "empty message keeps its row"
    (List.length lines_empty = List.length lines);
  let ext_field title description =
    Form_present.make_field ~key:"ext" ?title ?description
      ~url:"https://example.com" "external"
  in
  let view =
    Form_present.create_view ~title:"Ask"
      ~fields:[ ext_field (Some "") (Some "") ]
  in
  let lines =
    Tui_app.form_lines ~color:false ~height:36 ~width:100 state view
  in
  check "ext_field url shown" (contains "https://example.com" lines);
  let view =
    Form_present.create_view ~title:"Ask"
      ~fields:[ ext_field (Some "Title") (Some "Desc") ]
  in
  let lines_full =
    Tui_app.form_lines ~color:false ~height:36 ~width:100 state view
  in
  (* par437: form.rs view() renders Some("") title/description
     rows (with their gap rows) just like present text *)
  check "external empty title/desc keep their rows"
    (List.length lines_full = List.length lines)

let () = print_endline "test_par317 ok"
