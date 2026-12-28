(* par429: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs ui/form.rs visible_fields /
   initial_values / validate, routes/session/form.rs fields(),
   mini footers/menu.rs paint description column; sidebar
   context/limit/mcp/todo/footer and diffs tree/help/sources/
   base_branch/file_menu rescanned without a further change.
   Sidebar draggable resize stays the known fixed-42 leftover,
   mini submitting still needs the async reply plumbing).

   Gaps fixed:
   - form unknown fields: visible_fields never shows an unknown
     kind, so it takes no tab, blocks no submit and reaches no
     reply; ococ showed it as an answer tab. Its default also
     seeded an initial answer (initial_values gives external
     and unknown none), which could satisfy a later field's
     when condition upstream leaves false.
   - form validate: external/unknown have no value check past
     the required/empty gate; ococ fell into the multiselect
     arm and reported "Expected selections" for an external
     acknowledgement or an unknown answer.
   - mini menu description column: footers/menu.rs paint sets
     it to the widest described display + 2 whenever any item
     carries a description, so an empty display still reserves
     column 2; ococ collapsed a widest of 0 to column 0 and
     pulled the description one cell left. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par429: " ^ name)

let field ?required ?default ?when_ key type_ =
  Form_present.make_field ~key ?required ?default ?when_ type_

(* --- unknown fields never show (ui/form.rs visible_fields) --- *)

let () =
  let view =
    Form_present.create_view ~title:"T"
      ~fields:
        [
          field "a" "string";
          field ~default:(Json.String "x") "u" "color";
          field "b" "boolean";
        ]
  in
  let keys =
    List.map
      (fun (f : Form_present.field) -> f.key)
      (Form_present.active_fields view)
  in
  check "unknown takes no tab" (keys = [ "a"; "b" ]);
  check "unknown default seeds no answer"
    (Form_present.answer_of view "u" = None);
  check "unknown reaches no reply"
    (not (List.mem_assoc "u" (Form_present.reply_answers view)));
  (* an empty type string is unknown too *)
  let view =
    Form_present.create_view ~title:"T"
      ~fields:[ field ~default:(Json.String "x") "u" "" ]
  in
  check "empty type hidden" (Form_present.active_fields view = []);
  check "empty type no initial answer"
    (Form_present.answer_of view "u" = None);
  (* the unknown default cannot satisfy a later when: seen only
     ever holds showing fields' answers *)
  let view =
    Form_present.create_view ~title:"T"
      ~fields:
        [
          field ~default:(Json.String "x") "u" "color";
          field
            ~when_:
              [
                {
                  Form_present.when_key = "u";
                  when_op = "eq";
                  when_value = Json.String "x";
                };
              ]
            "b" "boolean";
        ]
  in
  check "when on unknown stays hidden"
    (Form_present.active_fields view = []);
  (* known kinds and external still show *)
  let view =
    Form_present.create_view ~title:"T"
      ~fields:
        [
          field "s" "string";
          field "n" "number";
          field "i" "integer";
          field "b" "boolean";
          field "m" "multiselect";
          field "e" "external";
        ]
  in
  check "known kinds all show"
    (List.length (Form_present.active_fields view) = 6)

(* --- validate external/unknown (ui/form.rs validate) --- *)

let () =
  let view fields answers =
    let view = Form_present.create_view ~title:"T" ~fields in
    List.fold_left
      (fun view (key, value) -> Form_present.set_answer view key value)
      view answers
  in
  let external_field = field "e" "external" in
  let v = view [ external_field ] [ ("e", Json.Bool true) ] in
  check "external ack validates"
    (Form_present.validate_field v external_field = None);
  let unknown = field "u" "color" in
  let v = view [ unknown ] [ ("u", Json.String "red") ] in
  check "unknown answer validates"
    (Form_present.validate_field v unknown = None);
  (* the required/empty gate still applies to both *)
  let required_unknown = field ~required:true "u" "color" in
  let v = view [ required_unknown ] [] in
  check "required unknown unanswered"
    (Form_present.validate_field v required_unknown
    = Some "Answer required");
  let v = view [ required_unknown ] [ ("u", Json.String "") ] in
  check "required unknown empty"
    (Form_present.validate_field v required_unknown
    = Some "Answer required");
  let v = view [ required_unknown ] [ ("u", Json.Array []) ] in
  check "required unknown empty array"
    (Form_present.validate_field v required_unknown
    = Some "Answer required");
  (* multiselect keeps its own arm *)
  let multi = field "m" "multiselect" in
  let v = view [ multi ] [ ("m", Json.String "x") ] in
  check "multiselect non-array still errors"
    (Form_present.validate_field v multi = Some "Expected selections")

(* --- mini menu description column (footers/menu.rs paint) --- *)

let () =
  let lines items =
    Mini_service.menu_lines ~width:40 ~mono:false ~grouped:false
      ~empty:"" ~selected:0 ~offset:0 ~rows:3 items
    |> List.map snd
  in
  let item display description =
    Mini_service.menu_item ~display ~value:display ?description ()
  in
  (* pad 2 + column 2: the description starts at cell 4 *)
  let rows = lines [ item "" (Some "desc") ] in
  check "empty display keeps column 2"
    (String.sub (List.hd rows) 0 8 = "    desc");
  (* widest described display wins, +2 *)
  let rows = lines [ item "ab" (Some "one"); item "" (Some "two") ] in
  check "described column aligns"
    (String.sub (List.hd rows) 0 9 = "  ab  one"
    && String.sub (List.nth rows 1) 0 9 = "      two");
  (* no described item: no column reserved, plain display *)
  let rows = lines [ item "ab" None ] in
  check "undescribed row plain" (String.sub (List.hd rows) 0 4 = "  ab")
