(* Schema annotations (T8 appserver, differential fix round
   5): schemars description/default/format/minimum rules for
   the schema generation driver.  Descriptions are doc
   comments transcribed 1:1 from upstream openai/codex
   52baeae in codex_appserver_schema_descriptions_*; keys
   Type / Type.field / Type::Variant / Type::Variant.field. *)

module J = Codex_json

(* doc-comment descriptions (schemars description source),
   transcribed 1:1 from upstream; keys Type / Type.field /
   Type::Variant / Type::Variant.field *)
let descriptions : (string, string) Hashtbl.t =
  let table = Hashtbl.create 4096 in
  List.iter
    (fun entries ->
      List.iter
        (fun (key, text) ->
          if not (Hashtbl.mem table key) then
            Hashtbl.add table key text)
        entries)
    [
      Codex_appserver_schema_descriptions_a_to_f.table;
      Codex_appserver_schema_descriptions_f_to_r.table;
      Codex_appserver_schema_descriptions_r_to_t.table;
      Codex_appserver_schema_descriptions_t_to_z.table;
    ];
  table

let description_of key = Hashtbl.find_opt descriptions key

(* schemars merge: description/default ride alongside the
   schema, except a bare $ref wraps into allOf (draft-07
   siblings of $ref are ignored) *)
let annotate ?description ?default schema =
  let extras =
    (match description with
     | Some text -> [ ("description", J.String text) ]
     | None -> [])
    @ (match default with
       | Some value -> [ ("default", value) ]
       | None -> [])
  in
  if extras = [] then schema
  else
    match schema with
    | J.Object [ ("$ref", _) ] ->
        J.Object (("allOf", J.Array [ schema ]) :: extras)
    | J.Object fields -> J.Object (extras @ fields)
    | other -> other

let int_format = function
  | "i8" -> "int8"
  | "u8" -> "uint8"
  | "i16" -> "int16"
  | "u16" -> "uint16"
  | "i32" -> "int32"
  | "u32" -> "uint32"
  | "u64" -> "uint64"
  | "usize" -> "uint"
  | "isize" -> "int"
  | _ -> "int64"

(* schemars range for unsigned / NonZero integer types *)
let int_minimum kind =
  let lower = String.lowercase_ascii kind in
  let contains needle =
    let rec go i =
      i + String.length needle <= String.length lower
      && (String.sub lower i (String.length needle) = needle
          || go (i + 1))
    in
    go 0
  in
  if contains "nonzero" then Some "1.0"
  else if
    List.mem kind
      [ "u8"; "u16"; "u32"; "u64"; "u128"; "usize" ]
  then Some "0.0"
  else None

let int_schema kind =
  J.Object
    ([ ("format", J.String (int_format kind)) ]
    @ (match int_minimum kind with
       | Some minimum -> [ ("minimum", J.Number minimum) ]
       | None -> [])
    @ [ ("type", J.String "integer") ])

let float_schema kind =
  J.Object
    [
      ( "format",
        J.String (if kind = "f32" then "float" else "double") );
      ("type", J.String "number");
    ]

