(* par547: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   cli-rs dialogs/{palette,model,free_models,variant,agent}.rs,
   dialogs/integration/{mod,form}.rs, ui/{palette,select,fuzzy,
   form}.rs, cli commands/auth.rs answer_form/unknown_answer/
   supplied_answer/form_value, local model_pref.rs).

   Gap fixed: the connect form's unknown field types. auth.rs
   unknown_answer preserves a newer server's unknown field, but
   only as a selection list: a supplied, hidden-default or
   prompted value that is not an array reads
   "<key>: Expected selections", a non-empty array needs the
   field's custom flag ("Select only available options"), a
   hidden default that is not a form value (object, null, array
   holding non-strings) contributes nothing, and an empty answer
   on a required unknown field is "Answer required". The replica
   accepted any form value for an unknown type and kept a raw
   hidden default verbatim. The prompted text of an unknown
   field is read as a supplied JSON answer, empty meaning no
   answer, as in the original. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par547: " ^ name)

let expect_error name message result = check name (result = Error message)

let unknown ?required ?hidden ?custom ?default key =
  Auth_login.form_field ?required ?hidden ?custom ?default ~key "weird"

let answer fields supplied = Auth_login.answer_form (Some fields) supplied

(* --- auth.rs unknown_answer: supplied values --- *)

let () =
  expect_error "unknown supplied string is no selection"
    "tags: Expected selections"
    (answer [ unknown "tags" ] [ "tags=\"a\"" ]);
  expect_error "unknown supplied number is no selection"
    "tags: Expected selections" (answer [ unknown "tags" ] [ "tags=3" ]);
  expect_error "unknown supplied bool is no selection"
    "tags: Expected selections" (answer [ unknown "tags" ] [ "tags=true" ]);
  expect_error "unknown supplied empty string optional still selections"
    "tags: Expected selections" (answer [ unknown "tags" ] [ "tags=\"\"" ]);
  expect_error "unknown supplied selections need custom"
    "tags: Select only available options"
    (answer [ unknown "tags" ] [ "tags=[\"a\"]" ]);
  (match answer [ unknown ~custom:true "tags" ] [ "tags=[\"a\",\"b\"]" ] with
   | Ok (Some values) ->
       check "unknown custom selections keep"
         (List.assoc_opt "tags" values
          = Some (Json.Array [ Json.String "a"; Json.String "b" ]))
   | _ -> failwith "par547: unknown custom selections");
  (match answer [ unknown "tags" ] [ "tags=[]" ] with
   | Ok (Some values) ->
       check "unknown empty selections keep without custom"
         (List.assoc_opt "tags" values = Some (Json.Array []))
   | _ -> failwith "par547: unknown empty selections");
  expect_error "unknown required empty selections"
    "tags: Answer required"
    (answer [ unknown ~required:true "tags" ] [ "tags=[]" ]);
  expect_error "unknown required empty string answers required first"
    "tags: Answer required"
    (answer [ unknown ~required:true "tags" ] [ "tags=\"\"" ]);
  expect_error "unknown supplied object is no form value"
    "Expected a JSON value for form field: tags"
    (answer [ unknown "tags" ] [ "tags={}" ])

(* --- auth.rs unknown_answer: hidden defaults --- *)

let () =
  (match
     answer
       [ unknown ~hidden:true ~default:(Json.Object []) "tags" ]
       []
   with
   | Ok (Some values) ->
       check "unknown hidden object default contributes nothing"
         (values = [])
   | _ -> failwith "par547: unknown hidden object default");
  expect_error "unknown hidden object default required"
    "tags: Answer required"
    (answer
       [ unknown ~hidden:true ~required:true ~default:Json.Null "tags" ]
       []);
  expect_error "unknown hidden string default is no selection"
    "tags: Expected selections"
    (answer
       [ unknown ~hidden:true ~default:(Json.String "a") "tags" ]
       []);
  expect_error "unknown hidden selections need custom"
    "tags: Select only available options"
    (answer
       [
         unknown ~hidden:true
           ~default:(Json.Array [ Json.String "a" ])
           "tags";
       ]
       []);
  (match
     answer
       [
         unknown ~hidden:true ~custom:true
           ~default:(Json.Array [ Json.String "a" ])
           "tags";
       ]
       []
   with
   | Ok (Some values) ->
       check "unknown hidden custom selections keep"
         (List.assoc_opt "tags" values
          = Some (Json.Array [ Json.String "a" ]))
   | _ -> failwith "par547: unknown hidden custom selections");
  (match
     answer
       [
         unknown ~hidden:true
           ~default:(Json.Array [ Json.Number "1" ])
           "tags";
       ]
       []
   with
   | Ok (Some values) ->
       check "unknown hidden non-string array default drops"
         (values = [])
   | _ -> failwith "par547: unknown hidden non-string array default")

(* --- auth.rs unknown_answer: prompted text is a supplied answer --- *)

let () =
  let prompt text _field = Ok (Some (Json.String text)) in
  (match
     Auth_login.answer_form ~prompt_field:(prompt "[\"a\"]")
       (Some [ unknown ~custom:true "tags" ])
       []
   with
   | Ok (Some values) ->
       check "unknown prompted selections parse"
         (List.assoc_opt "tags" values
          = Some (Json.Array [ Json.String "a" ]))
   | _ -> failwith "par547: unknown prompted selections");
  expect_error "unknown prompted bare word is no form value"
    "Expected a JSON value for form field: tags"
    (Auth_login.answer_form ~prompt_field:(prompt "abc")
       (Some [ unknown "tags" ]) []);
  (match
     Auth_login.answer_form ~prompt_field:(prompt "")
       (Some [ unknown "tags" ]) []
   with
   | Ok (Some values) ->
       check "unknown prompted empty is no answer" (values = [])
   | _ -> failwith "par547: unknown prompted empty");
  expect_error "unknown prompted empty required" "tags: Answer required"
    (Auth_login.answer_form ~prompt_field:(prompt "")
       (Some [ unknown ~required:true "tags" ]) [])

(* --- auth.rs answer_form: duplicate answers, field order --- *)

let () =
  let fields =
    [
      Auth_login.form_field ~key:"region" "string";
      Auth_login.form_field ~key:"count" "integer";
    ]
  in
  match answer fields [ "count=1"; "region=eu"; "count=2" ] with
  | Ok (Some values) ->
      check "duplicate answer last wins, answers in field order"
        (values
         = [ ("region", Json.String "eu"); ("count", Json.Number "2") ])
  | _ -> failwith "par547: duplicate answer"
