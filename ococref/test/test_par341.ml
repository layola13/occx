(* par341: mini form visual parity vs opencode v2.6.6
   (cli-rs mini footers/form.rs paint/action/placeholder and
   footers/mod.rs rows; read as text only). Sidebar/tabs/diff
   edges rescanned (sidebar.rs wanted/wide, tabs strip/rail/
   marquee, diffs help/file_menu/tree): already match par325/
   par329 and the diff tree/help ports, no change there.

   Gaps fixed in the production mini form footer: the title row
   is "◆ <title> <n/total>" ("*" mono, "Review" on confirm, no
   counter for single/unsupported), the session-form field tabs
   are gone, the question is description-or-label with
   "(required)"/"(select all that apply)", option rows carry
   ordinal/box/picked-"*"/inline-or-wrapped description and the
   custom row its ordinal, external and review use mini's
   wording, the placeholder is mini's, and a hints row closes
   the footer (compact items below 56 cols / 13 terminal rows,
   short errors ride the hint row). *)

open Ocaml_opencode_lib
module L = Mini_live

let check name cond = if not cond then failwith ("par341: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let options =
  { Mini.default_options with directory = "/work"; version = "2.6.6" }

let state_with ?(options = options) ?(title = "Deploy") fields =
  let session = Session.create "ses_par341" in
  let state = L.create ~options session in
  { state with L.form_view = Some (Form_present.create_view ~title ~fields) }

let with_view state update =
  match state.L.form_view with
  | Some view -> { state with L.form_view = Some (update view) }
  | None -> failwith "par341: no form view"

let lines ?(width = 80) ?(height = 24) state =
  L.render_lines ~width ~height state |> List.map String.trim

let render ?width ?height state =
  String.concat "\n" (lines ?width ?height state)

let has_line ?width ?height state line =
  List.mem line (lines ?width ?height state)

let choice_fields =
  [
    Form_present.make_field ~key:"env" ~title:"Env"
      ~description:"Which environment?" ~required:true
      ~default:(Json.String "prod")
      ~options:
        [
          ("prod", "Prod", Some "live traffic");
          ("dev", "Dev", Some "scratch space");
        ]
      "string";
    Form_present.make_field ~key:"note" ~title:"Note" "string";
  ]

(* --- title row, no tabs, question suffix, rows, hints --- *)
let () =
  let state = state_with choice_fields in
  check "title counter" (has_line state "◆ Deploy 1/2");
  check "no field tabs" (not (contains (render state) "Submit"));
  check "question description required"
    (has_line state "Which environment? (required)");
  check "picked row inline description"
    (has_line state "› 1. Prod * live traffic");
  check "second row" (has_line state "2. Dev scratch space");
  check "select hints"
    (has_line state "↑↓ select   enter choose   tab next   esc dismiss");
  (* second field: counter advances, textual placeholder/hints *)
  let state = with_view state (fun view -> { view with tab = 1; text = "" }) in
  check "title counter 2/2" (has_line state "◆ Deploy 2/2");
  check "textual placeholder" (has_line state "┃ Type your answer");
  check "editing hints" (has_line state "enter save   esc dismiss");
  (* cursor lands after the padded textarea marker *)
  check "footer cursor"
    (match L.footer_cursor ~width:80 ~height:24 state with
     | Some (_, col) -> col = 4
     | None -> false)

(* --- single field: no counter, mini placeholder --- *)
let () =
  let state =
    state_with ~title:"Count"
      [
        Form_present.make_field ~key:"n" ~title:"Count" ~minimum:2.
          ~maximum:9. "integer";
      ]
  in
  check "single no counter" (has_line state "◆ Count");
  check "number placeholder" (has_line state "┃ Enter a number");
  let state =
    state_with ~title:"Name"
      [
        Form_present.make_field ~key:"name" ~title:"Name"
          ~placeholder:"your name" "string";
      ]
  in
  check "string placeholder" (has_line state "┃ your name")

(* --- single multiselect still counters and reviews --- *)
let () =
  let state =
    state_with ~title:"Tags"
      [
        Form_present.make_field ~key:"m" ~title:"Tags" ~custom:true
          ~default:(Json.Array [ Json.String "a" ])
          ~options:[ ("a", "A", None); ("b", "B", None) ]
          "multiselect";
      ]
  in
  check "multiselect counter 1/1" (has_line state "◆ Tags 1/1");
  check "multiselect question"
    (has_line state "Tags (select all that apply)");
  check "multiselect box picked" (has_line state "› 1. [x] A");
  check "multiselect box empty" (has_line state "2. [ ] B");
  check "custom row ordinal" (has_line state "3. Type your own answer");
  (* editing the custom answer hides the list, save hints *)
  let state =
    with_view state (fun view -> { view with editing = true; text = "" })
  in
  check "custom editing hides rows" (not (contains (render state) "[x] A"));
  check "custom editing placeholder"
    (has_line state "┃ Enter a number");
  check "custom editing hints" (has_line state "enter save   esc dismiss")

(* --- review tab wording --- *)
let () =
  let fields =
    [
      Form_present.make_field ~key:"env" ~title:"Env"
        ~options:[ ("prod", "Prod", None) ] "string";
      Form_present.make_field ~key:"ext" ~title:"Docs"
        ~url:"https://example.com" "external";
      Form_present.make_field ~key:"note" ~title:"Note" "string";
    ]
  in
  let state =
    with_view (state_with fields) (fun view ->
        {
          view with
          tab = 3;
          answers = [ ("env", Json.String "prod") ];
        })
  in
  check "review title" (has_line state "◆ Deploy Review");
  check "review value label" (has_line state "Env: Prod");
  check "review external required" (has_line state "Docs: required");
  check "review unanswered" (has_line state "Note: (not answered)");
  check "review hints" (has_line state "enter submit   esc dismiss");
  check "no submit row" (not (contains (render state) "› Submit"))

(* --- external body and action hints --- *)
let () =
  let fields =
    [
      Form_present.make_field ~key:"ext" ~title:"Docs"
        ~description:"Read the docs" ~url:"https://example.com" "external";
      Form_present.make_field ~key:"note" ~title:"Note" "string";
    ]
  in
  let state = state_with fields in
  check "external description" (has_line state "Read the docs");
  check "external url" (has_line state "https://example.com");
  check "external open line"
    (has_line state "Press enter to open the URL");
  check "external open hint"
    (has_line state "enter open URL   esc dismiss");
  let state =
    with_view state (fun view -> { view with external_ready = [ "ext" ] })
  in
  check "external ready line"
    (has_line state "Press enter to acknowledge completion");
  check "external acknowledge hint"
    (has_line state "enter acknowledge   esc dismiss");
  let state =
    with_view state (fun view ->
        { view with answers = [ ("ext", Json.Bool true) ] })
  in
  check "external acknowledged" (has_line state "Acknowledged");
  check "external next hint" (has_line state "enter next   esc dismiss")

(* --- unsupported: no counter, esc-only hints --- *)
let () =
  let state =
    state_with [ Form_present.make_field ~key:"a" "color" ]
  in
  check "unsupported title" (has_line state "◆ Deploy");
  check "unsupported reason"
    (has_line state "Field type color is not supported in Mini yet.");
  check "unsupported hints" (has_line state "esc dismiss");
  check "unsupported no enter hint"
    (not (contains (render state) "enter "))

(* --- compact: narrow width and short terminal --- *)
let () =
  let state = state_with choice_fields in
  let frame = render ~width:40 state in
  check "compact title" (has_line ~width:40 state "◆ Deploy 1/2");
  check "compact enter item" (contains frame "enter choose");
  check "compact esc item" (contains frame "esc dismiss");
  check "compact scroll item" (contains frame "pgup/pgdn scroll");
  check "compact no tab-next prefix" (not (contains frame "tab next"));
  check "compact no select glyphs" (not (contains frame "↑↓"));
  (* short terminal, wide: compact with the select prefix *)
  let frame = render ~height:12 state in
  check "short compact select prefix"
    (contains frame "up/down select  tab next  pgup/pgdn scroll");
  (* too short for the scroll item (body height < 10) *)
  let frame = render ~height:10 state in
  check "short no scroll item" (not (contains frame "pgup/pgdn"));
  check "short still enter/esc"
    (contains frame "enter choose" && contains frame "esc dismiss");
  (* long title truncates, counter survives *)
  let state =
    state_with ~title:"A very long deployment title indeed" choice_fields
  in
  check "title truncates keeps counter"
    (List.exists
       (fun line -> contains line "◆ A very long" && contains line "1/2")
       (lines ~width:40 state))

(* --- mono: ascii marker, ordinal and hints --- *)
let () =
  let state =
    state_with ~options:{ options with mono = true } choice_fields
  in
  check "mono title" (has_line state "* Deploy 1/2");
  check "mono marker row" (has_line state "> 1. Prod * live traffic");
  check "mono hints"
    (has_line state "up/down select   enter choose   tab next   esc dismiss")

(* --- error placement: short rides hints, long gets a row --- *)
let () =
  let state =
    with_view (state_with choice_fields) (fun view ->
        { view with error = "Answer required" })
  in
  check "short error on hint row"
    (List.exists
       (fun line ->
         contains line "esc dismiss" && contains line "Answer required")
       (lines state));
  let long = String.make 90 'x' in
  let state =
    with_view (state_with choice_fields) (fun view ->
        { view with error = long })
  in
  check "long error own row" (contains (render state) (String.make 40 'x'));
  (* par373: long error also truncated on the hint row *)
  check "long error also on hint row"
    (List.exists
       (fun line -> contains line "esc dismiss" && contains line "xxxx")
       (lines state))

(* --- description wraps under the label when it cannot fit --- *)
let () =
  let fields =
    [
      Form_present.make_field ~key:"env" ~title:"Env"
        ~options:
          [
            ( "prod",
              "Production",
              Some "the live environment serving real traffic" );
          ]
        "string";
      Form_present.make_field ~key:"note" ~title:"Note" "string";
    ]
  in
  let state = state_with fields in
  check "wrapped description row"
    (has_line ~width:56 state "the live environment serving real traffic");
  check "wrapped head row" (has_line ~width:56 state "› 1. Production")

(* --- metadata message under the title --- *)
let () =
  let state =
    with_view (state_with choice_fields) (fun view ->
        { view with view_message = Some "Pick carefully" })
  in
  check "message line" (has_line state "Pick carefully");
  print_endline "test_par341 ok"
