(* par551: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (source read as text only, never compiled or run:
   cli-rs dialogs/{palette,model,free_models,variant,agent,
   session_list,theme_list,open,stash,skill,mcp,rename}.rs,
   dialogs/integration/{mod,form}.rs, ui/{palette,select,fuzzy,
   form}.rs, cli commands/auth.rs active/answer_form/
   unknown_answer, tui component/{command-palette,dialog-model,
   dialog-agent,dialog-session-list,dialog-integration,
   dialog-open}.tsx, context/local.tsx slots).

   Gap fixed: the connect form's `when` conditions on an array
   answer (cli commands/auth.rs active, lines 1434-1463). The
   wanted value reads as text: a string as itself, a number in
   JS spelling, a bool as "true"/"false", and an unknown value
   from a newer server (null, an object, an array) as its
   compact JSON text -- "{}" and "null" match, never the JS
   String() spelling "[object Object]". The replica compared
   items as JSON values, so no spelling matched an unknown
   condition, and a non-string item could match a scalar
   condition it never equals as text. A scalar unknown answer
   (null/object) likewise never matches in either form -- only
   string/number/bool pairs do -- and serde reads a nested -0
   as f64 -0.0. The TUI form keeps its
   own reading (dialogs/integration/form.rs when_string: an
   unknown value wants ""), pinned below as the contrast. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par551: " ^ name)

let field ?(op = "eq") expected =
  Auth_login.form_field ~key:"next"
    ~when_:[ ("tags", op, expected) ]
    "string"

let active ?op expected items =
  Auth_login.field_active (field ?op expected)
    [ ("tags", Json.Array items) ]

let strings items = List.map (fun item -> Json.String item) items

(* --- auth.rs active: unknown condition values read as JSON --- *)

let () =
  check "object condition matches its JSON text"
    (active (Json.Object []) (strings [ "{}" ]));
  check "object condition does not match JS String spelling"
    (not (active (Json.Object []) (strings [ "[object Object]" ])));
  check "null condition matches null text"
    (active Json.Null (strings [ "null" ]));
  check "array condition matches its JSON text"
    (active
       (Json.Array [ Json.Number "1"; Json.String "a" ])
       (strings [ "[1,\"a\"]" ]));
  check "nested object condition matches compact JSON"
    (active
       (Json.Object [ ("a", Json.Array [ Json.Bool true; Json.Null ]) ])
       (strings [ "{\"a\":[true,null]}" ]));
  check "unknown condition numbers read as serde floats"
    (active
       (Json.Array [ Json.Number "1e2"; Json.Number "1.0" ])
       (strings [ "[100.0,1.0]" ]));
  check "unknown condition big float exponent has no plus"
    (active (Json.Array [ Json.Number "1e21" ]) (strings [ "[1e21]" ]));
  check "unknown condition integers keep their spelling"
    (active
       (Json.Array [ Json.Number "18446744073709551615" ])
       (strings [ "[18446744073709551615]" ]));
  check "unknown condition -0 reads as serde f64 -0.0"
    (active (Json.Array [ Json.Number "-0" ]) (strings [ "[-0.0]" ])
    && active (Json.Array [ Json.Number "-0.0" ]) (strings [ "[-0.0]" ])
    && not (active (Json.Array [ Json.Number "-0" ]) (strings [ "[-0]" ])));
  check "unknown condition strings escape as serde JSON"
    (active
       (Json.Object [ ("a\"b", Json.String "c\nd") ])
       (strings [ "{\"a\\\"b\":\"c\\nd\"}" ]));
  check "object condition neq inverts the JSON match"
    (active ~op:"neq" (Json.Object []) (strings [ "a" ])
    && not (active ~op:"neq" (Json.Object []) (strings [ "{}" ])))

(* --- auth.rs active: scalar conditions, string items only --- *)

let () =
  check "number condition reads JS spelling"
    (active (Json.Number "1e2") (strings [ "100" ])
    && active (Json.Number "1.0") (strings [ "1" ])
    && active (Json.Number "1e21") (strings [ "1e+21" ]));
  check "bool condition reads true/false"
    (active (Json.Bool true) (strings [ "true" ])
    && not (active (Json.Bool true) (strings [ "True" ])));
  check "string condition matches itself"
    (active (Json.String "eu") (strings [ "us"; "eu" ]));
  check "non-string item never matches a scalar condition"
    (not (active (Json.Number "1") [ Json.Number "1" ])
    && not (active (Json.Bool true) [ Json.Bool true ])
    && not (active (Json.Object []) [ Json.Object [] ]));
  check "scalar answer compares strictly by type"
    (not
       (Auth_login.field_active (field Json.Null)
          [ ("tags", Json.String "null") ])
    && Auth_login.field_active
         (field (Json.Number "1"))
         [ ("tags", Json.Number "1.0") ]);
  check "scalar unknown answer never matches, neq inverts"
    (not (Auth_login.field_active (field Json.Null) [ ("tags", Json.Null) ])
    && not
         (Auth_login.field_active (field (Json.Object []))
            [ ("tags", Json.Object []) ])
    && Auth_login.field_active
         (field ~op:"neq" Json.Null)
         [ ("tags", Json.Null) ]);
  check "missing answer is inactive for both ops"
    (not (Auth_login.field_active (field (Json.Object [])) [])
    && not
         (Auth_login.field_active
            (field ~op:"neq" (Json.Object []))
            []))

(* --- answer_form: the condition gates the supplied answer --- *)

let () =
  let fields =
    [
      Auth_login.form_field ~key:"tags" ~custom:true "multiselect";
      field (Json.Object []);
    ]
  in
  (match
     Auth_login.answer_form (Some fields)
       [ "tags=[\"{}\"]"; "next=x" ]
   with
   | Ok (Some values) ->
       check "JSON-text match activates the next field"
         (List.assoc_opt "next" values = Some (Json.String "x"))
   | _ -> failwith "par551: answer_form active");
  check "JS spelling leaves the next field inactive"
    (Auth_login.answer_form (Some fields)
       [ "tags=[\"[object Object]\"]"; "next=x" ]
     = Error "Form field is not active: next")

(* --- integration/form.rs when_string: unknown wants "" --- *)

let () =
  let tui_field = field (Json.Object []) in
  check "TUI form unknown condition matches the empty string"
    (Connect.form_field_active tui_field
       [ ("tags", Json.Array (strings [ "" ])) ]
    && not
         (Connect.form_field_active tui_field
            [ ("tags", Json.Array (strings [ "{}" ])) ]));
  check "TUI form scalar unknown answer never matches"
    (not (Connect.form_field_active (field Json.Null) [ ("tags", Json.Null) ])
    && Connect.form_field_active
         (field ~op:"neq" Json.Null)
         [ ("tags", Json.Null) ])
