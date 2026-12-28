(* par509: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only: cli-rs tui plugins/sidebar_{context,
   limit,mcp,todo,footer}.rs + routes/session/{sidebar,form}.rs,
   plugins/diffs/{tree,viewer,view,help,keys,sources}.rs,
   ui/form.rs, mini footers/{form,menu,scroll}.rs +
   {settings,splash,variants,stdin}.rs, acp/elicitation.rs).

   Divergences fixed, all in Form_elicitation vs acp/elicitation.rs:
   - has_options is options-member presence (even null/empty), so a
     string field with options:[] is a select with an other row,
     not a textual field; a credential-worded such choice is asked
     without its typed answer instead of refusing the schema.
   - only a non-empty when array blocks; when:[] / non-array passes.
   - a field missing key/type (or not an object) still takes part
     with kind/key ""; unknown kinds get a schema property of their
     own type; required[] clones the raw key member.
   - title/description/format/maxLength/pattern/minimum/maximum/
     maxItems/default and option const/title/description copy
     verbatim whatever their JSON type; minLength/minItems are the
     as_f64 value through number() (2.5 stays 2.5, required raises
     to 1); representable reads min/maxItems presence, null counts.
   - duplicate property/answer keys: last value, first position.
   - answer(): content must be an object (or null/absent) whose
     every value is a Form.Value, else cancel; a field without a
     string key is skipped; the custom text's emptiness trims JS
     whitespace (NBSP/FEFF count, NEL does not).

   Pinned, already matching: sidebar MCP closed with <=2 rows
   (suffix shows, rows still show, no fold arrow), diff tree
   move/truncate edges, mini verbosity custom-nearest stepping and
   variant resolution with no offered variants. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par509: " ^ name)

let contains text needle =
  let rec go i =
    i + String.length needle <= String.length text
    && (String.sub text i (String.length needle) = needle || go (i + 1))
  in
  go 0

let metadata = Some (Json.Object [ ("kind", Json.String "question") ])

let schema fields =
  Form_elicitation.requested_schema ~form_elicitation:true ~metadata ~fields

let schema_text fields =
  match schema fields with
  | Some value -> Json.to_string value
  | None -> failwith "par509: schema refused"

let field members = Json.Object members
let str name value = (name, Json.String value)

(* --- form: options presence makes a select --- *)

let () =
  let empty_options =
    [
      field
        [
          str "key" "choice";
          str "type" "string";
          ("custom", Json.Bool true);
          ("options", Json.Array []);
        ];
    ]
  in
  let text = schema_text empty_options in
  check "empty options is select" (contains text "\"oneOf\":[]");
  check "empty options other row" (contains text "choice_custom");
  (* options present but null: still a select, no enum entries *)
  let null_options =
    [
      field
        [
          str "key" "choice";
          str "type" "string";
          ("options", Json.Null);
        ];
    ]
  in
  check "null options is select"
    (contains (schema_text null_options) "\"oneOf\":[]");
  (* credential-worded empty-options choice: asked, custom stripped *)
  let secret_choice =
    [
      field
        [
          str "key" "api_key";
          str "type" "string";
          ("custom", Json.Bool true);
          ("options", Json.Array []);
        ];
    ]
  in
  let text = schema_text secret_choice in
  check "secret choice asked" (contains text "\"api_key\"");
  check "secret choice no other" (not (contains text "api_key_custom"))

(* --- form: when gate --- *)

let () =
  let base when_ =
    [
      field
        ([ str "key" "a"; str "type" "string" ]
        @ match when_ with None -> [] | Some value -> [ ("when", value) ]);
    ]
  in
  check "when empty passes" (schema (base (Some (Json.Array []))) <> None);
  check "when non-array passes"
    (schema (base (Some (Json.String "x"))) <> None);
  check "when non-empty blocks"
    (schema (base (Some (Json.Array [ Json.Object [] ]))) = None)

(* --- form: missing key/type, unknown kind, raw required --- *)

let () =
  let text = schema_text [ field [ str "type" "string" ] ] in
  check "missing key property" (contains text "\"\":{\"type\":\"string\"}");
  let text = schema_text [ field [ str "key" "a" ] ] in
  check "missing type property" (contains text "\"a\":{\"type\":\"\"}");
  let text = schema_text [ Json.String "junk" ] in
  check "non-object field" (contains text "\"\":{\"type\":\"\"}");
  let text =
    schema_text
      [
        field
          [
            str "key" "shade";
            str "type" "color";
            str "title" "Shade";
            ("default", Json.String "red");
            ("required", Json.Bool true);
          ];
      ]
  in
  check "unknown kind property"
    (contains text
       "\"shade\":{\"type\":\"color\",\"title\":\"Shade\",\"default\":\"red\"}");
  check "unknown kind required" (contains text "\"required\":[\"shade\"]");
  let text =
    schema_text
      [
        field
          [
            ("key", Json.Number "123");
            str "type" "string";
            ("required", Json.Bool true);
          ];
      ]
  in
  check "raw key in required" (contains text "\"required\":[123]")

(* --- form: verbatim copies and number() --- *)

let () =
  let text =
    schema_text
      [
        field
          [
            str "key" "n";
            str "type" "number";
            ("minimum", Json.Number "10000000000000000000");
            ("maximum", Json.String "high");
            ("title", Json.Number "7");
          ];
      ]
  in
  check "minimum verbatim"
    (contains text "\"minimum\":10000000000000000000");
  check "maximum verbatim" (contains text "\"maximum\":\"high\"");
  check "title verbatim" (contains text "\"title\":7");
  let text =
    schema_text
      [
        field
          [
            str "key" "s";
            str "type" "string";
            ("minLength", Json.Number "2.5");
            ("maxLength", Json.String "9");
            ("format", Json.Number "3");
          ];
      ]
  in
  check "minLength float" (contains text "\"minLength\":2.5");
  check "maxLength verbatim" (contains text "\"maxLength\":\"9\"");
  check "format verbatim" (contains text "\"format\":3");
  let text =
    schema_text
      [
        field
          [
            str "key" "s";
            str "type" "string";
            ("required", Json.Bool true);
            ("minLength", Json.Number "-5");
          ];
      ]
  in
  check "required minLength floor" (contains text "\"minLength\":1");
  (* malformed options keep their present members *)
  let text =
    schema_text
      [
        field
          [
            str "key" "c";
            str "type" "string";
            ( "options",
              Json.Array
                [
                  Json.Object [ ("label", Json.String "Only label") ];
                  Json.String "junk";
                  Json.Object
                    [
                      ("value", Json.Number "4");
                      ("description", Json.Bool true);
                    ];
                ] );
          ];
      ]
  in
  check "option label only" (contains text "{\"title\":\"Only label\"}");
  check "option junk empty" (contains text ",{}");
  check "option raw members"
    (contains text "{\"const\":4,\"description\":true}")

(* --- form: representable min/maxItems presence --- *)

let () =
  let multi extra =
    [
      field
        ([
           str "key" "m";
           str "type" "multiselect";
           ("custom", Json.Bool true);
           ( "options",
             Json.Array
               [
                 Json.Object
                   [ str "value" "a"; str "label" "A" ];
               ] );
         ]
        @ extra);
    ]
  in
  check "multi custom representable" (schema (multi []) <> None);
  check "minItems null blocks"
    (schema (multi [ ("minItems", Json.Null) ]) = None);
  check "maxItems null blocks"
    (schema (multi [ ("maxItems", Json.Null) ]) = None)

(* --- form: duplicate keys last-wins first position --- *)

let () =
  let text =
    schema_text
      [
        field [ str "key" "a"; str "type" "string"; str "title" "first" ];
        field [ str "key" "b"; str "type" "boolean" ];
        field [ str "key" "a"; str "type" "number" ];
      ]
  in
  check "duplicate property"
    (contains text
       "\"properties\":{\"a\":{\"type\":\"number\"},\"b\":{\"type\":\"boolean\"}}")

(* --- form: answer content validation --- *)

let answer fields content =
  Form_elicitation.answer ~fields ~action:"accept" ~content

let () =
  let fields = [ field [ str "key" "a"; str "type" "string" ] ] in
  check "content string cancels"
    (answer fields (Some (Json.String "x")) = None);
  check "content array cancels"
    (answer fields (Some (Json.Array [])) = None);
  check "content null answers" (answer fields (Some Json.Null) = Some []);
  check "content absent answers" (answer fields None = Some []);
  check "object value cancels"
    (answer fields
       (Some (Json.Object [ ("a", Json.Object []) ]))
    = None);
  check "null value cancels"
    (answer fields (Some (Json.Object [ ("a", Json.Null) ])) = None);
  check "nested array cancels"
    (answer fields
       (Some
          (Json.Object [ ("a", Json.Array [ Json.Number "1" ]) ]))
    = None);
  check "string array answers"
    (answer fields
       (Some
          (Json.Object [ ("a", Json.Array [ Json.String "x" ]) ]))
    = Some [ ("a", Json.Array [ Json.String "x" ]) ]);
  (* a field without a string key is skipped, typed or not *)
  check "keyless field skipped"
    (answer
       [ field [ str "type" "string" ]; field [ str "key" "b" ] ]
       (Some
          (Json.Object
             [ ("", Json.String "x"); ("b", Json.String "y") ]))
    = Some [ ("b", Json.String "y") ]);
  (* duplicate field keys: last value at first position *)
  check "duplicate answer key"
    (answer
       [
         field [ str "key" "a"; str "type" "string" ];
         field [ str "key" "b"; str "type" "string" ];
         field [ str "key" "a"; str "type" "number" ];
       ]
       (Some
          (Json.Object
             [ ("a", Json.String "x"); ("b", Json.String "y") ]))
    = Some [ ("a", Json.String "x"); ("b", Json.String "y") ])

(* --- form: custom emptiness trims JS whitespace --- *)

let () =
  let fields =
    [
      field
        [
          str "key" "choice";
          str "type" "string";
          ("custom", Json.Bool true);
          ( "options",
            Json.Array
              [ Json.Object [ str "value" "a"; str "label" "A" ] ] );
        ];
    ]
  in
  let with_custom custom =
    answer fields
      (Some
         (Json.Object
            [
              ("choice", Json.String "a");
              ("choice_custom", Json.String custom);
            ]))
  in
  check "NBSP custom ignored"
    (with_custom "\u{00a0}" = Some [ ("choice", Json.String "a") ]);
  check "FEFF custom ignored"
    (with_custom "\u{feff}" = Some [ ("choice", Json.String "a") ]);
  check "NEL custom kept"
    (with_custom "\u{0085}" = Some [ ("choice", Json.String "\u{0085}") ])

(* --- pinned: sidebar MCP closed with <=2 rows --- *)

let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~mcp_open:false
      ~mcp:
        [
          { Tui_sidebar.name = "alpha"; status = Tui_sidebar.Connected };
          { Tui_sidebar.name = "beta"; status = Tui_sidebar.Failed };
        ]
      ~color_enabled:false ()
  in
  let text =
    String.concat "\n"
      (Tui_sidebar.content_rows ~width:Tui_sidebar.sidebar_width sidebar)
  in
  check "mcp suffix closed" (contains text "MCP (1 active, 1 error)");
  check "mcp no fold arrow" (not (contains text "▶ MCP"));
  check "mcp rows still show" (contains text "alpha" && contains text "beta")

(* --- pinned: diff tree move/truncate --- *)

let () =
  check "move missing current first"
    (Tui_feature.move_patch_file_index [ 3; 5; 9 ] (Some 7) 1 = Some 3);
  check "move clamps end"
    (Tui_feature.move_patch_file_index [ 3; 5; 9 ] (Some 9) 5 = Some 9);
  check "move empty" (Tui_feature.move_patch_file_index [] None 1 = None);
  check "truncate chain"
    (Tui_feature.truncate_directory_chain "alpha/beta/gamma/delta" 14
    = "…/gamma/delta");
  check "truncate chain fits"
    (Tui_feature.truncate_directory_chain "a/b/c/d" 20 = "a/b/c/d")

(* --- pinned: mini verbosity/variant --- *)

let () =
  let options = Mini.default_options in
  let everything = Mini_service.apply_verbosity options Mini_service.Everything in
  check "everything forward none"
    (Mini_service.verbosity_change everything 1 = None);
  let quiet = Mini_service.apply_verbosity options Mini_service.Quiet in
  check "quiet backward none"
    (Mini_service.verbosity_change quiet (-1) = None);
  (* custom nearest Everything (one knob off) stepping forward
     still lands on Everything, not None *)
  let custom = { everything with Mini.footer_show = false } in
  check "custom nearest forward"
    (Mini_service.verbosity_change custom 1 = Some Mini_service.Everything);
  let custom = { quiet with Mini.footer_show = true } in
  check "custom nearest backward"
    (Mini_service.verbosity_change custom (-1) = Some Mini_service.Quiet);
  check "variant no offered accepts saved"
    (Mini_service.resolve_variant ~input:None ~session:None
       ~saved:(Some "high") ~variants:[]
    = Some "high");
  check "variant flag wins unlisted"
    (Mini_service.resolve_variant ~input:(Some "low")
       ~session:(Some "high") ~saved:None ~variants:[ "high" ]
    = Some "low")

let () = print_endline "test_par509 ok"
