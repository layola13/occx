(* par543: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   cli-rs dialogs/{palette,model,free_models,variant}.rs,
   dialogs/integration/{mod,form}.rs, ui/{palette,select,
   fuzzy,form}.rs, cli commands/auth.rs, local model_pref.rs;
   cli handlers/auth/form.ts where it agrees).

   Gaps fixed:
   - connect form answers (auth.rs supplied_answer/form_value,
     form.ts decodeAnswer over Form.Value): a supplied
     --answer for a non-string field must decode as a form
     value -- string, bool, number or array of strings. An
     object, null, or an array holding non-strings was kept
     as the parsed JSON and then validated (or, for a custom
     multiselect, accepted); it now reads as no JSON value,
     "Expected a JSON value for form field: <key>".
   - select row height (ui/select.rs option_rows): description
     spans replace the description, so their line breaks count
     toward the row height instead of the plain description's
     (an empty span list counts none). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par543: " ^ name)

let expect_error name message result =
  check name (result = Error message)

(* --- auth.rs supplied_answer: form-value shapes only --- *)

let () =
  let fields =
    [
      Auth_login.form_field ~key:"count" "integer";
      Auth_login.form_field ~key:"flag" "boolean";
      Auth_login.form_field ~key:"tags" ~custom:true "multiselect";
      Auth_login.form_field ~key:"name" "string";
    ]
  in
  let answer supplied = Auth_login.answer_form (Some fields) supplied in
  expect_error "supplied object is not a form value"
    "Expected a JSON value for form field: count"
    (answer [ "count={}" ]);
  expect_error "supplied null is not a form value"
    "Expected a JSON value for form field: flag"
    (answer [ "count=1"; "flag=null" ]);
  expect_error "supplied array of numbers is not a form value"
    "Expected a JSON value for form field: tags"
    (answer [ "count=1"; "flag=true"; "tags=[1,2]" ]);
  expect_error "supplied mixed array is not a form value"
    "Expected a JSON value for form field: tags"
    (answer [ "count=1"; "flag=true"; "tags=[\"a\",1]" ]);
  expect_error "supplied nested array is not a form value"
    "Expected a JSON value for form field: tags"
    (answer [ "count=1"; "flag=true"; "tags=[[\"a\"]]" ]);
  (* a JSON string is a form value even for a number field; it
     then fails validation, not decoding *)
  expect_error "supplied json string decodes then validates"
    "count: Expected a number"
    (answer [ "count=\"3\"" ]);
  (* the shapes that do decode keep their values *)
  (match
     answer
       [ "count=3"; "flag=true"; "tags=[\"a\",\"b\"]"; "name=[1]" ]
   with
   | Ok (Some values) ->
       check "supplied form values keep"
         (List.assoc_opt "count" values = Some (Json.Number "3")
         && List.assoc_opt "flag" values = Some (Json.Bool true)
         && List.assoc_opt "tags" values
            = Some (Json.Array [ Json.String "a"; Json.String "b" ])
         (* a string field takes the raw text, never JSON *)
         && List.assoc_opt "name" values = Some (Json.String "[1]"))
   | _ -> failwith "par543: supplied form values")

(* --- ui/select.rs option_rows: description spans count --- *)

let () =
  let dialog =
    Tui_dialog.create ~color_enabled:false ~kind:Tui_dialog.Commands
      ~title:"Pick" ~title_placeholder:"Search" ~search_in_title:true []
  in
  let height item = Tui_dialog.option_row_height dialog item in
  check "span breaks count toward row height"
    (height
       (Tui_dialog.make_item
          ~description_spans:[ ("a\nb", None); ("c\nd", None) ]
          ~value:"a" ~title:"Title" ())
     = 3);
  check "empty spans replace the description"
    (height
       (Tui_dialog.make_item ~description:"x\ny" ~description_spans:[]
          ~value:"a" ~title:"Title" ())
     = 1);
  check "spans replace a taller description"
    (height
       (Tui_dialog.make_item ~description:"x\ny\nz"
          ~description_spans:[ ("one", None) ] ~value:"a" ~title:"Title"
          ())
     = 1);
  check "footer still wins over spans"
    (height
       (Tui_dialog.make_item
          ~description_spans:[ ("a\nb", None) ]
          ~footer:"f1\nf2\nf3" ~value:"a" ~title:"Title" ())
     = 3)

(* --- auth.rs resolve_method: id exact, label folded, key --- *)

let () =
  let oauth =
    Auth_login.OAuth_method { id = "key"; label = "Browser"; form = None }
  in
  let key = Auth_login.Key_method { label = None; form = None } in
  (* "key" names both the oauth id and the key method *)
  expect_error "resolve method key ambiguous with oauth id"
    "Authentication method \"key\" is ambiguous"
    (Auth_login.resolve_method [ oauth; key ] "key");
  (* "KEY" folds only for the key method; the oauth id is exact *)
  check "resolve method KEY reaches only the key method"
    (Auth_login.resolve_method [ oauth; key ] "KEY" = Ok key);
  check "resolve method label folds case"
    (Auth_login.resolve_method [ oauth ] "browser" = Ok oauth);
  expect_error "resolve method unknown lists ids"
    "Authentication method not found: nope. Available: key, key"
    (Auth_login.resolve_method [ oauth; key ] "nope")

(* --- model_pref.rs cycle_variant: unknown current, dupes --- *)

let () =
  check "cycle variant unknown current lands on default"
    (Mini_service.cycle_variant (Some "missing") [ "low"; "high" ] = None);
  check "cycle variant default current takes the first"
    (Mini_service.cycle_variant (Some "default") [ "default"; "low" ]
     = Some "low");
  check "cycle variant duplicate steps to the duplicate"
    (Mini_service.cycle_variant (Some "high") [ "high"; "high"; "low" ]
     = Some "high");
  check "cycle variant last lands on default"
    (Mini_service.cycle_variant (Some "low") [ "high"; "low" ] = None);
  check "cycle variant no named variants"
    (Mini_service.cycle_variant None [ "default" ] = None
    && Mini_service.cycle_variant (Some "low") [] = None)
