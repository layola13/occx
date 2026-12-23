(* Protocol round 13, part 4/5: generated codecs + precomputed compare (T2 protocol, 2026-12-23;
   transcription only; see codex_schema_generator_facade.ml facade
   header for the full round-13 upstream source note).

   Upstream source for this part: generated schema codec bodies (TS/Python/JSON
   Schema rendering from a schema AST, encode/decode
   codecs over that AST) and precomputed compare
   deepening (internal RolloutLine schema, stable/
   experimental write plans, per-map diff classification)
   (sections 5-6 below). *)

(* File-size split (2026-12-23, user rule: no source file
   over 2000 lines): the original 6,513-line
   codex_schema_generator_facade.ml is split at its section boundaries
   into five codex_schema_generator_*.ml modules, code moved
   verbatim with no semantic change. Later parts [open]
   earlier parts (sequential dependency, as in the original
   single file); codex_schema_generator_facade.ml remains as a facade
   re-exporting all five parts via [include], so existing
   references to Codex_schema_generator_facade are unchanged. *)

open Codex_experimental_api_registry
open Codex_app_server_export_generator
open Codex_python_sdk_artifact_generator

(* ============================================================
   5. Generated schema codec bodies

   One descriptor AST for the three generators upstream
   runs over the same Rust types:
   - schemars 0.8 JsonSchema derive -> JSON Schema docs
     (export.rs write_json_schema_with_return input);
   - ts-rs 11 TS derive -> schema/typescript/*.ts
     (export_all_to, one file per named type, imports for
     referenced named types);
   - datamodel-code-generator (pydantic_v2.BaseModel) over
     the flat bundle -> v2_all.py classes.
   Plus the serde codec body each generated type carries:
   decode/encode over the descriptor with rename/default/
   skip/deny-unknown rules. This is the interpreter form
   of the per-type bodies; round 8-12 transcribed the
   generated outputs and validation semantics. *)

type rust_type =
  | RT_unit
  | RT_bool
  | RT_string
  | RT_char
  | RT_i8
  | RT_i16
  | RT_i32
  | RT_i64
  | RT_u8
  | RT_u16
  | RT_u32
  | RT_u64
  | RT_usize
  | RT_isize
  | RT_f32
  | RT_f64
  | RT_value (* serde_json::Value *)
  | RT_number (* serde_json::Number *)
  | RT_option of rust_type
  | RT_vec of rust_type
  | RT_array of rust_type * int
  | RT_tuple of rust_type list
  | RT_map of rust_type * rust_type (* key, value *)
  | RT_named of string
  | RT_box of rust_type

type field_descriptor = {
  fd_rust_name : string;
  fd_wire_name : string;
  fd_type : rust_type;
  fd_optional_ts : bool; (* #[ts(optional)] *)
  fd_optional_nullable_ts : bool; (* #[ts(optional = nullable)] *)
  fd_has_default : bool; (* serde(default) *)
  fd_skip_serializing_if_none : bool;
  fd_flatten : bool;
  fd_doc : string option;
}

type variant_descriptor = {
  vd_rust_name : string;
  vd_wire_name : string;
  vd_fields : field_descriptor list; (* named *)
  vd_tuple : rust_type list; (* unnamed; [] with no fields = unit *)
  vd_doc : string option;
}

type enum_tagging =
  | Tag_external
  | Tag_internal of string
  | Tag_adjacent of string * string
  | Tag_untagged

type type_descriptor =
  | TD_struct of {
      td_name : string;
      td_fields : field_descriptor list;
      td_deny_unknown : bool;
      td_transparent : rust_type option;
      td_doc : string option;
    }
  | TD_enum of {
      td_name : string;
      td_variants : variant_descriptor list;
      td_tagging : enum_tagging;
      td_doc : string option;
    }
  | TD_alias of { td_name : string; td_target : rust_type }

let descriptor_name = function
  | TD_struct { td_name; _ } -> td_name
  | TD_enum { td_name; _ } -> td_name
  | TD_alias { td_name; _ } -> td_name

let rec named_refs_of_type acc = function
  | RT_named name -> if List.mem name acc then acc else name :: acc
  | RT_option t | RT_vec t | RT_box t | RT_array (t, _) ->
      named_refs_of_type acc t
  | RT_tuple ts -> List.fold_left named_refs_of_type acc ts
  | RT_map (k, v) -> named_refs_of_type (named_refs_of_type acc k) v
  | _ -> acc

let named_refs_of_descriptor descriptor =
  let of_fields fields =
    List.fold_left
      (fun acc f -> named_refs_of_type acc f.fd_type)
      [] fields
  in
  match descriptor with
  | TD_struct { td_fields; td_transparent; _ } ->
      let acc = of_fields td_fields in
      (match td_transparent with
       | Some t -> named_refs_of_type acc t
       | None -> acc)
  | TD_enum { td_variants; _ } ->
      List.fold_left
        (fun acc v ->
          let acc =
            List.fold_left
              (fun acc f -> named_refs_of_type acc f.fd_type)
              acc v.vd_fields
          in
          List.fold_left named_refs_of_type acc v.vd_tuple)
        [] td_variants
  | TD_alias { td_target; _ } -> named_refs_of_type [] td_target

(* ---- schemars JSON Schema rendering ----

   schemars 0.8 shapes (as seen in the 335 embedded docs):
   - struct: {title, type:"object", required:[...] (omitted
     when empty), properties:{...}}; deny_unknown_fields
     adds additionalProperties:false; Option fields are not
     required and their schema is anyOf [inner, {type:null}]
     unless skip_serializing_if/default makes them simply
     optional with the inner schema (schemars marks
     Option<T> required=false and schema anyOf-null;
     with serde(default) the null branch stays -- the
     embedded docs are the evidence, round 9 census).
   - integers: {type:"integer", format:"int64"|"uint32"|...,
     minimum:0 for unsigned}; f32/f64 {type:"number",
     format:"float"|"double"}; bool/string/char as usual
     (char: type string, minLength/maxLength 1 in schemars
     0.8 -- absent from the census, so codex has no char
     fields; recorded here as generator semantics).
   - Vec<T>: {type:"array", items:T}; [T;N]: items + minItems
     = maxItems = N; tuple: items array form; map:
     {type:"object", additionalProperties:V} (string keys;
     other keys stringify); Value: {} (true schema as empty
     object); Number: {type:"number"}; unit: {type:"null"};
     named: {$ref:"#\/definitions\/Name"}.
   - unit-only enum: {title, type:"string", enum:[...]};
     externally tagged: oneOf of {type:"object", required:
     [variant], properties:{variant: payload},
     additionalProperties:false} with unit variants as
     plain strings in a sibling enum branch shape schemars
     emits as {type:"string", enum:[unit...]} merged into
     oneOf; internally tagged: oneOf of object schemas with
     tag const enum [wire]; adjacently tagged: tag+content;
     untagged: oneOf of payload schemas.
   - doc comments become "description" (first line joined
     paragraphs as schemars does: lines joined with \n,
     blank line between paragraphs). *)

let schemars_format = function
  | RT_i8 -> Some ("integer", "int8", None)
  | RT_i16 -> Some ("integer", "int16", None)
  | RT_i32 -> Some ("integer", "int32", None)
  | RT_i64 -> Some ("integer", "int64", None)
  | RT_isize -> Some ("integer", "int64", None)
  | RT_u8 -> Some ("integer", "uint8", Some 0)
  | RT_u16 -> Some ("integer", "uint16", Some 0)
  | RT_u32 -> Some ("integer", "uint32", Some 0)
  | RT_u64 -> Some ("integer", "uint64", Some 0)
  | RT_usize -> Some ("integer", "uint", Some 0)
  | RT_f32 -> Some ("number", "float", None)
  | RT_f64 -> Some ("number", "double", None)
  | _ -> None

let rec schemars_schema_of_type = function
  | RT_unit -> J.Object [ ("type", J.String "null") ]
  | RT_bool -> J.Object [ ("type", J.String "boolean") ]
  | RT_string -> J.Object [ ("type", J.String "string") ]
  | RT_char ->
      J.Object
        [ ("type", J.String "string");
          ("minLength", J.Number "1"); ("maxLength", J.Number "1") ]
  | RT_value -> J.Object []
  | RT_number -> J.Object [ ("type", J.String "number") ]
  | RT_named name ->
      J.Object [ ("$ref", J.String ("#/definitions/" ^ name)) ]
  | RT_box t -> schemars_schema_of_type t
  | RT_option t ->
      J.Object
        [ ( "anyOf",
            J.Array
              [ schemars_schema_of_type t;
                J.Object [ ("type", J.String "null") ] ] ) ]
  | RT_vec t ->
      J.Object
        [ ("type", J.String "array");
          ("items", schemars_schema_of_type t) ]
  | RT_array (t, n) ->
      J.Object
        [ ("type", J.String "array");
          ("items", schemars_schema_of_type t);
          ("minItems", J.Number (string_of_int n));
          ("maxItems", J.Number (string_of_int n)) ]
  | RT_tuple ts ->
      J.Object
        [ ("type", J.String "array");
          ( "items",
            J.Array (List.map schemars_schema_of_type ts) );
          ("minItems", J.Number (string_of_int (List.length ts)));
          ("maxItems", J.Number (string_of_int (List.length ts))) ]
  | RT_map (_, v) ->
      J.Object
        [ ("type", J.String "object");
          ("additionalProperties", schemars_schema_of_type v) ]
  | ( RT_i8 | RT_i16 | RT_i32 | RT_i64 | RT_u8 | RT_u16 | RT_u32
    | RT_u64 | RT_usize | RT_isize | RT_f32 | RT_f64 ) as t -> (
      match schemars_format t with
      | Some (type_, format, minimum) ->
          let fields =
            [ ("type", J.String type_); ("format", J.String format) ]
          in
          let fields =
            match minimum with
            | Some m ->
                fields @ [ ("minimum", J.Number (string_of_int m)) ]
            | None -> fields
          in
          J.Object fields
      | None -> J.Object [])

let schemars_object_schema ~title ~deny_unknown fields =
  let required =
    List.filter_map
      (fun f ->
        match f.fd_type with
        | RT_option _ -> None
        | _ -> if f.fd_has_default then None else Some f.fd_wire_name)
      fields
  in
  let properties =
    List.map
      (fun f ->
        let schema = schemars_schema_of_type f.fd_type in
        let schema =
          match f.fd_doc with
          | Some doc ->
              obj_set "description" (J.String doc) schema
          | None -> schema
        in
        (f.fd_wire_name, schema))
      fields
  in
  let obj =
    J.Object
      ([ ("title", J.String title); ("type", J.String "object") ]
       @ (if required = [] then []
          else
            [ ( "required",
                J.Array (List.map (fun r -> J.String r) required) ) ])
       @ [ ("properties", J.Object properties) ]
       @ if deny_unknown then
           [ ("additionalProperties", J.Bool false) ]
         else [])
  in
  obj

let schemars_schema_of_descriptor descriptor =
  match descriptor with
  | TD_alias { td_name; td_target } ->
      obj_set "title" (J.String td_name)
        (schemars_schema_of_type td_target)
  | TD_struct { td_name; td_fields; td_deny_unknown;
                td_transparent; td_doc } -> (
      match td_transparent with
      | Some t ->
          obj_set "title" (J.String td_name)
            (schemars_schema_of_type t)
      | None ->
          let schema =
            schemars_object_schema ~title:td_name
              ~deny_unknown:td_deny_unknown td_fields
          in
          (match td_doc with
           | Some doc ->
               obj_set "description" (J.String doc) schema
           | None -> schema))
  | TD_enum { td_name; td_variants; td_tagging; td_doc } ->
      let unit_variants =
        List.filter
          (fun v -> v.vd_fields = [] && v.vd_tuple = [])
          td_variants
      in
      let schema =
        if List.length unit_variants = List.length td_variants then
          J.Object
            [ ("title", J.String td_name);
              ("type", J.String "string");
              ( "enum",
                J.Array
                  (List.map
                     (fun v -> J.String v.vd_wire_name)
                     td_variants) ) ]
        else
          let variant_schema v =
            match td_tagging with
            | Tag_untagged ->
                if v.vd_fields <> [] then
                  schemars_object_schema ~title:v.vd_rust_name
                    ~deny_unknown:false v.vd_fields
                  |> obj_remove "title"
                else
                  (match v.vd_tuple with
                   | [ t ] -> schemars_schema_of_type t
                   | ts -> schemars_schema_of_type (RT_tuple ts))
            | Tag_internal tag ->
                let tag_field =
                  { fd_rust_name = tag; fd_wire_name = tag;
                    fd_type = RT_string; fd_optional_ts = false;
                    fd_optional_nullable_ts = false;
                    fd_has_default = false;
                    fd_skip_serializing_if_none = false;
                    fd_flatten = false; fd_doc = None }
                in
                let schema =
                  schemars_object_schema ~title:v.vd_rust_name
                    ~deny_unknown:false (tag_field :: v.vd_fields)
                  |> obj_remove "title"
                in
                (match obj_get "properties" schema with
                 | Some (J.Object props) ->
                     obj_set "properties"
                       (J.Object
                          (List.map
                             (fun (k, s) ->
                               if k = tag then
                                 ( k,
                                   J.Object
                                     [ ("type", J.String "string");
                                       ( "enum",
                                         J.Array
                                           [ J.String
                                               v.vd_wire_name ] ) ]
                                 )
                               else (k, s))
                             props))
                       schema
                 | _ -> schema)
            | Tag_adjacent (tag, content) ->
                let payload =
                  if v.vd_fields <> [] then
                    schemars_object_schema ~title:v.vd_rust_name
                      ~deny_unknown:false v.vd_fields
                    |> obj_remove "title"
                  else
                    match v.vd_tuple with
                    | [] -> J.Object [ ("type", J.String "null") ]
                    | [ t ] -> schemars_schema_of_type t
                    | ts -> schemars_schema_of_type (RT_tuple ts)
                in
                J.Object
                  [ ("type", J.String "object");
                    ( "required",
                      J.Array [ J.String tag; J.String content ] );
                    ( "properties",
                      J.Object
                        [ ( tag,
                            J.Object
                              [ ("type", J.String "string");
                                ( "enum",
                                  J.Array [ J.String v.vd_wire_name ]
                                ) ] );
                          (content, payload) ] ) ]
            | Tag_external ->
                if v.vd_fields = [] && v.vd_tuple = [] then
                  J.Object
                    [ ("type", J.String "string");
                      ("enum", J.Array [ J.String v.vd_wire_name ]) ]
                else
                  let payload =
                    if v.vd_fields <> [] then
                      schemars_object_schema ~title:v.vd_rust_name
                        ~deny_unknown:false v.vd_fields
                      |> obj_remove "title"
                    else
                      match v.vd_tuple with
                      | [ t ] -> schemars_schema_of_type t
                      | ts -> schemars_schema_of_type (RT_tuple ts)
                  in
                  J.Object
                    [ ("type", J.String "object");
                      ("required", J.Array [ J.String v.vd_wire_name ]);
                      ( "properties",
                        J.Object [ (v.vd_wire_name, payload) ] );
                      ("additionalProperties", J.Bool false) ]
          in
          J.Object
            [ ("title", J.String td_name);
              ("oneOf", J.Array (List.map variant_schema td_variants)) ]
      in
      (match td_doc with
       | Some doc -> obj_set "description" (J.String doc) schema
       | None -> schema)

(* schema_for!(T) document: root schema plus definitions
   for every named type reachable (transitively) from it,
   $schema draft-07 first. Definitions are the descriptors
   supplied by the registry; unknown names are left as
   dangling $refs (schemars would have generated them). *)
let schemars_document root registry =
  let rec collect acc names =
    List.fold_left
      (fun acc name ->
        if List.mem name acc then acc
        else
          match
            List.find_opt
              (fun d -> descriptor_name d = name)
              registry
          with
          | Some d ->
              collect (name :: acc) (named_refs_of_descriptor d)
          | None -> name :: acc)
      acc names
  in
  let root_name = descriptor_name root in
  let def_names =
    collect [] (named_refs_of_descriptor root)
    |> List.filter (fun n -> n <> root_name)
  in
  let definitions =
    List.filter_map
      (fun name ->
        match
          List.find_opt (fun d -> descriptor_name d = name) registry
        with
        | Some d -> Some (name, schemars_schema_of_descriptor d)
        | None -> None)
      def_names
  in
  let root_schema = schemars_schema_of_descriptor root in
  let root_schema =
    obj_set "$schema"
      (J.String "http://json-schema.org/draft-07/schema#")
      root_schema
  in
  if definitions = [] then root_schema
  else obj_set "definitions" (J.Object definitions) root_schema

(* ---- ts-rs TypeScript rendering ----

   ts-rs 11 shapes: i64/u64/isize/usize -> bigint (codex
   overrides some to number via #[ts(type="number")], a
   per-field attribute outside this descriptor), smaller
   ints and floats -> number, char/string -> string,
   Vec<T> -> Array<T>, [T;N] -> [T, T, ...], tuple ->
   [A, B], map -> { [key in string]: V } for string keys
   (Record shape in generated files is the index-signature
   form), Option<T> -> T | null, unit -> null, Value ->
   JsonValue. Struct: export type X = { a: T, b?: U };
   fields comma-separated, trailing comma before } in
   prettier output (generator emits ", " joins pre-format).
   Optional: #[ts(optional)] field?: T (Option unwrapped),
   #[ts(optional = nullable)] field?: T | null.
   Enum: unit-only -> "a" | "b"; externally tagged ->
   { "Variant": payload } | "Unit"; internally tagged ->
   { "tag": "wire", ...fields }; adjacently tagged ->
   { "tag": "wire", "content": payload }; untagged ->
   payload union. Doc comments -> /** ... */ above the
   declaration/field. Imports: one `import type { X } from
   "./X";` per referenced named type (v2/ prefix handled
   by export layout), sorted by ts-rs visitation order --
   recorded here sorted, the fixture order after prettier
   is source order of first use. *)

let rec ts_type_of_rust = function
  | RT_unit -> "null"
  | RT_bool -> "boolean"
  | RT_string | RT_char -> "string"
  | RT_i8 | RT_i16 | RT_i32 | RT_u8 | RT_u16 | RT_u32 | RT_f32
  | RT_f64 ->
      "number"
  | RT_i64 | RT_u64 | RT_isize | RT_usize -> "bigint"
  | RT_value -> "JsonValue"
  | RT_number -> "number"
  | RT_named name -> name
  | RT_box t -> ts_type_of_rust t
  | RT_option t -> ts_type_of_rust t ^ " | null"
  | RT_vec t -> "Array<" ^ ts_type_of_rust t ^ ">"
  | RT_array (t, n) ->
      "[" ^ String.concat ", " (List.init n (fun _ -> ts_type_of_rust t))
      ^ "]"
  | RT_tuple ts ->
      "[" ^ String.concat ", " (List.map ts_type_of_rust ts) ^ "]"
  | RT_map (_, v) -> "{ [key in string]: " ^ ts_type_of_rust v ^ " }"

let ts_field_render f =
  let optional = f.fd_optional_ts || f.fd_optional_nullable_ts in
  let type_text =
    if f.fd_optional_nullable_ts then ts_type_of_rust f.fd_type
    else if f.fd_optional_ts then
      match f.fd_type with
      | RT_option t -> ts_type_of_rust t
      | t -> ts_type_of_rust t
    else ts_type_of_rust f.fd_type
  in
  let doc =
    match f.fd_doc with
    | Some d -> "/** " ^ d ^ " */ "
    | None -> ""
  in
  doc ^ f.fd_wire_name ^ (if optional then "?" else "") ^ ": "
  ^ type_text

let ts_object_render fields =
  "{ " ^ String.concat ", " (List.map ts_field_render fields) ^ " }"

let ts_declaration descriptor =
  let name = descriptor_name descriptor in
  let body =
    match descriptor with
    | TD_alias { td_target; _ } -> ts_type_of_rust td_target
    | TD_struct { td_fields; td_transparent; _ } -> (
        match td_transparent with
        | Some t -> ts_type_of_rust t
        | None -> ts_object_render td_fields)
    | TD_enum { td_variants; td_tagging; _ } ->
        let variant_render v =
          match td_tagging with
          | Tag_untagged ->
              if v.vd_fields <> [] then ts_object_render v.vd_fields
              else
                (match v.vd_tuple with
                 | [] -> "null"
                 | [ t ] -> ts_type_of_rust t
                 | ts -> ts_type_of_rust (RT_tuple ts))
          | Tag_internal tag ->
              let tag_field =
                { fd_rust_name = tag; fd_wire_name = tag;
                  fd_type = RT_string; fd_optional_ts = false;
                  fd_optional_nullable_ts = false;
                  fd_has_default = false;
                  fd_skip_serializing_if_none = false;
                  fd_flatten = false; fd_doc = None }
              in
              let fields = tag_field :: v.vd_fields in
              "{ "
              ^ String.concat ", "
                  (List.map
                     (fun f ->
                       if f.fd_wire_name = tag then
                         "\"" ^ tag ^ "\": \"" ^ v.vd_wire_name ^ "\""
                       else ts_field_render f)
                     fields)
              ^ " }"
          | Tag_adjacent (tag, content) ->
              let payload =
                if v.vd_fields <> [] then ts_object_render v.vd_fields
                else
                  match v.vd_tuple with
                  | [] -> "null"
                  | [ t ] -> ts_type_of_rust t
                  | ts -> ts_type_of_rust (RT_tuple ts)
              in
              Printf.sprintf "{ \"%s\": \"%s\", \"%s\": %s }" tag
                v.vd_wire_name content payload
          | Tag_external ->
              if v.vd_fields = [] && v.vd_tuple = [] then
                "\"" ^ v.vd_wire_name ^ "\""
              else
                let payload =
                  if v.vd_fields <> [] then
                    ts_object_render v.vd_fields
                  else
                    match v.vd_tuple with
                    | [ t ] -> ts_type_of_rust t
                    | ts -> ts_type_of_rust (RT_tuple ts)
                in
                Printf.sprintf "{ \"%s\": %s }" v.vd_wire_name payload
        in
        String.concat " | " (List.map variant_render td_variants)
  in
  "export type " ^ name ^ " = " ^ body ^ ";\n"

let ts_file_render ~import_prefix descriptor =
  let imports =
    named_refs_of_descriptor descriptor
    |> List.filter (fun n -> n <> descriptor_name descriptor)
    |> dedup_sorted
    |> List.map (fun n ->
           Printf.sprintf "import type { %s } from \"%s%s\";\n" n
             import_prefix n)
  in
  String.concat "" imports
  ^ (if imports = [] then "" else "\n")
  ^ ts_declaration descriptor

(* ---- datamodel-codegen Python rendering ----

   pydantic_v2.BaseModel output shape with the codex flags:
   snake-case fields, populate_by_name, Field(alias=...,
   title=...) when wire != snake or title present, defaults
   for optional fields (None) and schema defaults,
   Annotated[...] for constraints (ge= from minimum),
   list[T]/dict[str, T], T | None unions, Literal["x"] for
   single-enum discriminator fields (--enum-field-as-literal
   one), Enum classes for string enums (member name =
   sanitized value), RootModel[T] for alias/union roots,
   model_config = ConfigDict(populate_by_name=True) on
   models with aliased fields, extra="forbid" when
   additionalProperties:false. *)

let py_sanitize_member value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      if is_ident_char c then Buffer.add_char buf c
      else Buffer.add_char buf '_')
    value;
  let s = Buffer.contents buf in
  if s = "" || (s.[0] >= '0' && s.[0] <= '9') then "_" ^ s else s

let rec py_type_of_rust = function
  | RT_unit -> "None"
  | RT_bool -> "bool"
  | RT_string | RT_char -> "str"
  | RT_i8 | RT_i16 | RT_i32 | RT_i64 | RT_u8 | RT_u16 | RT_u32
  | RT_u64 | RT_usize | RT_isize ->
      "int"
  | RT_f32 | RT_f64 | RT_number -> "float"
  | RT_value -> "Any"
  | RT_named name -> name
  | RT_box t -> py_type_of_rust t
  | RT_option t -> py_type_of_rust t ^ " | None"
  | RT_vec t -> "list[" ^ py_type_of_rust t ^ "]"
  | RT_array (t, _) -> "list[" ^ py_type_of_rust t ^ "]"
  | RT_tuple ts ->
      "tuple[" ^ String.concat ", " (List.map py_type_of_rust ts) ^ "]"
  | RT_map (_, v) -> "dict[str, " ^ py_type_of_rust v ^ "]"

let py_field_render f =
  let py_name = py_camel_to_snake f.fd_wire_name in
  let type_text = py_type_of_rust f.fd_type in
  let is_option =
    match f.fd_type with RT_option _ -> true | _ -> false
  in
  let alias_args =
    (if py_name <> f.fd_wire_name then
       [ "alias=\"" ^ f.fd_wire_name ^ "\"" ]
     else [])
    @ [ "title=\"" ^ py_to_pascal_case f.fd_wire_name ^ "\"" ]
  in
  if is_option || f.fd_has_default then
    Printf.sprintf "    %s: %s = Field(default=None, %s)" py_name
      type_text (String.concat ", " alias_args)
  else if py_name <> f.fd_wire_name then
    Printf.sprintf "    %s: %s = Field(..., %s)" py_name type_text
      (String.concat ", " alias_args)
  else Printf.sprintf "    %s: %s" py_name type_text

let py_class_render descriptor =
  let name = descriptor_name descriptor in
  match descriptor with
  | TD_alias { td_target; _ } ->
      Printf.sprintf "class %s(RootModel[%s]):\n    root: %s\n" name
        (py_type_of_rust td_target) (py_type_of_rust td_target)
  | TD_struct { td_fields; td_deny_unknown; td_transparent; _ } -> (
      match td_transparent with
      | Some t ->
          Printf.sprintf "class %s(RootModel[%s]):\n    root: %s\n"
            name (py_type_of_rust t) (py_type_of_rust t)
      | None ->
          let has_alias =
            List.exists
              (fun f -> py_camel_to_snake f.fd_wire_name <> f.fd_wire_name)
              td_fields
          in
          let config =
            if has_alias || td_deny_unknown then
              "    model_config = ConfigDict("
              ^ String.concat ", "
                  ((if has_alias then [ "populate_by_name=True" ]
                    else [])
                   @ if td_deny_unknown then [ "extra=\"forbid\"" ]
                     else [])
              ^ ")\n"
            else ""
          in
          "class " ^ name ^ "(BaseModel):\n" ^ config
          ^ String.concat "\n" (List.map py_field_render td_fields)
          ^ "\n")
  | TD_enum { td_variants; td_tagging; _ } ->
      let all_unit =
        List.for_all
          (fun v -> v.vd_fields = [] && v.vd_tuple = [])
          td_variants
      in
      if all_unit then
        "class " ^ name ^ "(Enum):\n"
        ^ String.concat "\n"
            (List.map
               (fun v ->
                 Printf.sprintf "    %s = \"%s\""
                   (py_sanitize_member v.vd_wire_name) v.vd_wire_name)
               td_variants)
        ^ "\n"
      else
        (* union of variant models: RootModel over the branch
           class names the annotate pass assigned *)
        let branch_names =
          List.map
            (fun v ->
              match
                py_variant_definition_name name
                  (J.Object
                     [ ( "properties",
                         J.Object
                           [ ( (match td_tagging with
                                | Tag_internal tag -> tag
                                | Tag_adjacent (tag, _) -> tag
                                | _ -> "type"),
                               J.Object
                                 [ ( "enum",
                                     J.Array
                                       [ J.String v.vd_wire_name ] )
                                 ] ) ] ) ])
              with
              | Some n -> n
              | None -> py_to_pascal_case v.vd_wire_name ^ name)
            td_variants
        in
        Printf.sprintf "class %s(RootModel[%s]):\n    root: %s\n" name
          (String.concat " | " branch_names)
          (String.concat " | " branch_names)

(* ---- serde codec body over descriptors ----

   Decode: struct fields by wire name (alias = rust name
   accepted only with populate_by_name on the Python side;
   serde accepts rename only), missing Option/default
   fields fill None/default, unknown fields error under
   deny_unknown ("unknown field `x`, expected ..."),
   duplicate field error, missing required error wording
   from serde derive. Encode: declaration order,
   skip_serializing_if none drops the key, flatten merges.
   Enum tagging shapes as in the renderers. Scalar checks
   are range-exact on source text for integers. *)

let serde_missing_field name = "missing field `" ^ name ^ "`"

let serde_unknown_field name expected =
  "unknown field `" ^ name ^ "`, expected "
  ^ (match expected with
     | [ single ] -> "`" ^ single ^ "`"
     | _ ->
         "one of "
         ^ String.concat ", "
             (List.map (fun e -> "`" ^ e ^ "`") expected))

let serde_duplicate_field name = "duplicate field `" ^ name ^ "`"

let int_in_range type_ text =
  (* exact range check on integer source text *)
  let bounds =
    match type_ with
    | RT_i8 -> Some ("-128", "127")
    | RT_i16 -> Some ("-32768", "32767")
    | RT_i32 -> Some ("-2147483648", "2147483647")
    | RT_i64 | RT_isize ->
        Some ("-9223372036854775808", "9223372036854775807")
    | RT_u8 -> Some ("0", "255")
    | RT_u16 -> Some ("0", "65535")
    | RT_u32 -> Some ("0", "4294967295")
    | RT_u64 | RT_usize -> Some ("0", "18446744073709551615")
    | _ -> None
  in
  match bounds with
  | None -> true
  | Some (lo, hi) -> (
      match
        ( Regexp_pydantic.parse_exact_number text, Regexp_pydantic.parse_exact_number lo,
          Regexp_pydantic.parse_exact_number hi )
      with
      | Some v, Some lo_v, Some hi_v ->
          Regexp_pydantic.exact_number_compare v lo_v >= 0
          && Regexp_pydantic.exact_number_compare v hi_v <= 0
          && Regexp_pydantic.exact_number_is_integer v
      | _ -> false)

let rec codec_decode_type registry type_ value =
  match (type_, value) with
  | RT_unit, J.Null -> Ok J.Null
  | RT_bool, J.Bool _ -> Ok value
  | RT_string, J.String _ -> Ok value
  | RT_char, J.String s ->
      if Array.length (Sem.utf8_decode s) = 1 then Ok value
      else Error "expected a character"
  | RT_value, _ -> Ok value
  | RT_number, J.Number _ -> Ok value
  | RT_box t, _ -> codec_decode_type registry t value
  | RT_option _, J.Null -> Ok J.Null
  | RT_option t, _ -> codec_decode_type registry t value
  | RT_vec t, J.Array xs ->
      let rec go acc = function
        | [] -> Ok (J.Array (List.rev acc))
        | x :: rest -> (
            match codec_decode_type registry t x with
            | Ok v -> go (v :: acc) rest
            | Error e -> Error e)
      in
      go [] xs
  | RT_array (t, n), J.Array xs ->
      if List.length xs <> n then
        Error
          (Printf.sprintf "invalid length %d, expected an array of \
                           length %d"
             (List.length xs) n)
      else codec_decode_type registry (RT_vec t) value
  | RT_tuple ts, J.Array xs ->
      if List.length xs <> List.length ts then
        Error
          (Printf.sprintf "invalid length %d, expected a tuple of \
                           length %d"
             (List.length xs) (List.length ts))
      else
        let rec go acc = function
          | [], [] -> Ok (J.Array (List.rev acc))
          | t :: ts', x :: xs' -> (
              match codec_decode_type registry t x with
              | Ok v -> go (v :: acc) (ts', xs')
              | Error e -> Error e)
          | _ -> Error "tuple length mismatch"
        in
        go [] (ts, xs)
  | RT_map (_, v_type), J.Object fs ->
      let rec go acc = function
        | [] -> Ok (J.Object (List.rev acc))
        | (k, v) :: rest -> (
            match codec_decode_type registry v_type v with
            | Ok decoded -> go ((k, decoded) :: acc) rest
            | Error e -> Error e)
      in
      go [] fs
  | RT_named name, _ -> (
      match
        List.find_opt (fun d -> descriptor_name d = name) registry
      with
      | Some descriptor -> codec_decode_descriptor registry descriptor value
      | None -> Ok value (* opaque named type: pass through *))
  | ( ( RT_i8 | RT_i16 | RT_i32 | RT_i64 | RT_u8 | RT_u16 | RT_u32
      | RT_u64 | RT_usize | RT_isize ) as t ),
    J.Number text ->
      if int_in_range t text then Ok value
      else Error ("number out of range: " ^ text)
  | (RT_f32 | RT_f64), J.Number _ -> Ok value
  | _, _ ->
      Error
        ("invalid type: "
         ^ (match value with
            | J.Null -> "null"
            | J.Bool b -> "boolean `" ^ string_of_bool b ^ "`"
            | J.Number n -> "number `" ^ n ^ "`"
            | J.String s -> "string \"" ^ s ^ "\""
            | J.Array _ -> "sequence"
            | J.Object _ -> "map"))

and codec_decode_fields registry fields deny_unknown value =
  match value with
  | J.Object fs ->
      let seen = ref [] in
      let duplicate = ref None in
      List.iter
        (fun (k, _) ->
          if List.mem k !seen && !duplicate = None then
            duplicate := Some k;
          seen := k :: !seen)
        fs;
      (match !duplicate with
       | Some k
         when List.exists (fun f -> f.fd_wire_name = k) fields ->
           Error (serde_duplicate_field k)
       | _ ->
           let unknown =
             if deny_unknown then
               List.find_opt
                 (fun (k, _) ->
                   not
                     (List.exists
                        (fun f -> f.fd_wire_name = k || f.fd_flatten)
                        fields))
                 fs
             else None
           in
           (match unknown with
            | Some (k, _) ->
                Error
                  (serde_unknown_field k
                     (List.map (fun f -> f.fd_wire_name) fields))
            | None ->
                let rec go acc = function
                  | [] -> Ok (J.Object (List.rev acc))
                  | f :: rest -> (
                      match List.assoc_opt f.fd_wire_name fs with
                      | Some v -> (
                          match
                            codec_decode_type registry f.fd_type v
                          with
                          | Ok decoded ->
                              go ((f.fd_wire_name, decoded) :: acc) rest
                          | Error e -> Error e)
                      | None -> (
                          match f.fd_type with
                          | RT_option _ ->
                              go ((f.fd_wire_name, J.Null) :: acc) rest
                          | _ ->
                              if f.fd_has_default then
                                go ((f.fd_wire_name, J.Null) :: acc)
                                  rest
                              else
                                Error
                                  (serde_missing_field f.fd_wire_name)))
                in
                go [] fields))
  | _ -> Error "invalid type: expected struct"

and codec_decode_descriptor registry descriptor value =
  match descriptor with
  | TD_alias { td_target; _ } ->
      codec_decode_type registry td_target value
  | TD_struct { td_fields; td_deny_unknown; td_transparent; _ } -> (
      match td_transparent with
      | Some t -> codec_decode_type registry t value
      | None ->
          codec_decode_fields registry td_fields td_deny_unknown value)
  | TD_enum { td_name; td_variants; td_tagging; _ } -> (
      let all_unit =
        List.for_all
          (fun v -> v.vd_fields = [] && v.vd_tuple = [])
          td_variants
      in
      if all_unit then
        match value with
        | J.String s
          when List.exists (fun v -> v.vd_wire_name = s) td_variants ->
            Ok value
        | J.String s ->
            Error
              (Printf.sprintf
                 "unknown variant `%s`, expected %s" s
                 (String.concat " or "
                    (List.map
                       (fun v -> "`" ^ v.vd_wire_name ^ "`")
                       td_variants)))
        | _ -> Error ("invalid type: expected enum " ^ td_name)
      else
        match td_tagging with
        | Tag_external -> (
            match value with
            | J.String s
              when List.exists
                     (fun v ->
                       v.vd_wire_name = s && v.vd_fields = []
                       && v.vd_tuple = [])
                     td_variants ->
                Ok value
            | J.Object [ (key, payload) ] -> (
                match
                  List.find_opt
                    (fun v -> v.vd_wire_name = key)
                    td_variants
                with
                | Some v ->
                    if v.vd_fields <> [] then
                      codec_decode_fields registry v.vd_fields false
                        payload
                      |> Result.map (fun decoded ->
                             J.Object [ (key, decoded) ])
                    else
                      (match v.vd_tuple with
                       | [ t ] ->
                           codec_decode_type registry t payload
                           |> Result.map (fun decoded ->
                                  J.Object [ (key, decoded) ])
                       | ts ->
                           codec_decode_type registry (RT_tuple ts)
                             payload
                           |> Result.map (fun decoded ->
                                  J.Object [ (key, decoded) ]))
                | None ->
                    Error
                      (Printf.sprintf "unknown variant `%s`" key))
            | J.Object _ ->
                Error "expected externally tagged enum with one key"
            | _ -> Error ("invalid type: expected enum " ^ td_name))
        | Tag_internal tag -> (
            match obj_get_string tag value with
            | Some wire -> (
                match
                  List.find_opt
                    (fun v -> v.vd_wire_name = wire)
                    td_variants
                with
                | Some v ->
                    codec_decode_fields registry v.vd_fields false value
                    |> Result.map (fun decoded ->
                           obj_set tag (J.String wire) decoded)
                | None ->
                    Error
                      (Printf.sprintf "unknown variant `%s`" wire))
            | None -> Error ("missing field `" ^ tag ^ "`"))
        | Tag_adjacent (tag, content) -> (
            match obj_get_string tag value with
            | Some wire -> (
                match
                  List.find_opt
                    (fun v -> v.vd_wire_name = wire)
                    td_variants
                with
                | Some v -> (
                    match obj_get content value with
                    | Some payload ->
                        if v.vd_fields <> [] then
                          codec_decode_fields registry v.vd_fields
                            false payload
                        else
                          (match v.vd_tuple with
                           | [ t ] ->
                               codec_decode_type registry t payload
                           | ts ->
                               codec_decode_type registry (RT_tuple ts)
                                 payload)
                    | None -> Error (serde_missing_field content))
                | None ->
                    Error
                      (Printf.sprintf "unknown variant `%s`" wire))
            | None -> Error ("missing field `" ^ tag ^ "`"))
        | Tag_untagged ->
            let rec try_variants = function
              | [] ->
                  Error
                    "data did not match any variant of untagged enum"
              | v :: rest ->
                  let attempt =
                    if v.vd_fields <> [] then
                      codec_decode_fields registry v.vd_fields false
                        value
                    else
                      match v.vd_tuple with
                      | [ t ] -> codec_decode_type registry t value
                      | ts ->
                          codec_decode_type registry (RT_tuple ts) value
                  in
                  (match attempt with
                   | Ok decoded -> Ok decoded
                   | Error _ -> try_variants rest)
            in
            try_variants td_variants)

(* Encode: declaration order; skip_serializing_if none
   drops Option nulls; flatten fields merge their object
   entries in place. *)
let codec_encode_fields fields value =
  match value with
  | J.Object fs ->
      let out = ref [] in
      List.iter
        (fun f ->
          match List.assoc_opt f.fd_wire_name fs with
          | Some J.Null when f.fd_skip_serializing_if_none -> ()
          | Some v ->
              if f.fd_flatten then
                (match v with
                 | J.Object inner -> out := !out @ inner
                 | _ -> out := !out @ [ (f.fd_wire_name, v) ])
              else out := !out @ [ (f.fd_wire_name, v) ]
          | None -> ())
        fields;
      J.Object !out
  | other -> other


(* ============================================================
   6. Precomputed compare deepening

   Runtime body is precomputed_exports.rs (non-test):
   load_exports (zstd decode_all + serde_json from_slice),
   write_typescript_exports / write_exports / write_export
   with validated_relative_path, generate_types/ts/json/
   internal entry points. The test-side generation body is
   section 2-3; schema_fixtures writes the archives from
   generated trees (round 10-12 plans). Here: the write
   plans as data over decoded maps, the internal
   RolloutLine schema construction, and per-map diff
   classification. NOT executed against the archives. *)

type export_set = Export_stable | Export_experimental

let export_set_of_options options =
  if options.gto_experimental_api then Export_experimental
  else Export_stable

let precomputed_archive_path = function
  | Export_stable ->
      "schema/precomputed/app-server-exports-stable.json.zst"
  | Export_experimental ->
      "schema/precomputed/app-server-exports-experimental.json.zst"

(* validated_relative_path: empty path or any non-Normal
   component (RootDir, CurDir, ParentDir, Prefix) bails
   "invalid precomputed export path: {path}". Note "a//b"
   and trailing slash normalize to Normal components in
   Rust Path, so they pass; "a/./b" fails (CurDir). *)
let validated_relative_path path =
  let components = split_on_char_keep_empty '/' path in
  let bad =
    path = ""
    || starts_with "/" path
    || List.exists
         (fun c -> c = "." || c = "..")
         components
  in
  if bad then
    Error ("invalid precomputed export path: " ^ path)
  else Ok path

type export_write = {
  ew_relative_path : string;
  ew_contents : string;
  ew_create_parent_context : string;
  ew_write_context : string;
}

let plan_write_export out_dir relative_path contents =
  match validated_relative_path relative_path with
  | Error e -> Error e
  | Ok relative_path ->
      let output_path = out_dir ^ "/" ^ relative_path in
      let parent =
        match String.rindex_opt output_path '/' with
        | Some i -> String.sub output_path 0 i
        | None -> ""
      in
      Ok
        { ew_relative_path = relative_path; ew_contents = contents;
          ew_create_parent_context =
            "Failed to create " ^ parent;
          ew_write_context = "Failed to write " ^ output_path }

(* write_typescript_exports: index.ts entries skipped when
   generate_indices=false; header stripped only when
   ensure_headers=false AND the file is not an index
   (index files always keep archived contents verbatim).
   Returns written paths in BTreeMap (sorted) order. *)
let plan_write_typescript_exports out_dir exports options =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) exports
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (relative_path, archived) :: rest ->
        let base =
          match String.rindex_opt relative_path '/' with
          | Some i ->
              String.sub relative_path (i + 1)
                (String.length relative_path - i - 1)
          | None -> relative_path
        in
        let is_index = base = "index.ts" in
        if is_index && not options.gto_generate_indices then
          go acc rest
        else
          let contents =
            if options.gto_ensure_headers || is_index then archived
            else if starts_with generated_ts_header archived then
              String.sub archived
                (String.length generated_ts_header)
                (String.length archived
                 - String.length generated_ts_header)
            else archived
          in
          (match plan_write_export out_dir relative_path contents with
           | Ok write -> go (write :: acc) rest
           | Error e -> Error e)
  in
  go [] sorted

let plan_write_exports out_dir exports =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) exports
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (path, contents) :: rest -> (
        match plan_write_export out_dir path contents with
        | Ok write -> go (write :: acc) rest
        | Error e -> Error e)
  in
  go [] sorted

(* generate_ts runtime flow: load set by experimental_api,
   write typescript, optional prettier (only when a binary
   is given and files were written; contexts "Failed to
   invoke Prettier at {path}" / "Prettier failed with
   status {status}"), then trim trailing whitespace in the
   written files (read/write errors propagate bare). *)
type generate_ts_plan = {
  gp_export_set : export_set;
  gp_writes : export_write list;
  gp_prettier_args : string list option;
  gp_trim_paths : string list;
}

let plan_generate_ts ~out_dir ~prettier ~options exports =
  match plan_write_typescript_exports out_dir exports options with
  | Error e -> Error e
  | Ok writes ->
      let prettier_args =
        if options.gto_run_prettier && prettier <> None && writes <> []
        then
          Some
            ([ Option.get prettier; "--write"; "--log-level"; "warn" ]
             @ List.map
                 (fun w -> out_dir ^ "/" ^ w.ew_relative_path)
                 writes)
        else None
      in
      Ok
        { gp_export_set = export_set_of_options options;
          gp_writes = writes; gp_prettier_args = prettier_args;
          gp_trim_paths =
            List.map (fun w -> out_dir ^ "/" ^ w.ew_relative_path)
              writes }

(* Internal RolloutLine schema construction: the single
   internal_json_schema entry. Schemars over
   RolloutLine { timestamp: String, ordinal: Option<u64>
   (default + skip_serializing_if none), #[serde(flatten)]
   item: RolloutItem } -- flatten of an internally tagged
   enum (tag "type", content "payload" in the rollout
   envelope shape) yields title/required/properties plus
   oneOf branches each pinning type/payload; ordinal is
   anyOf [uint64, null] and not required. Definitions
   carry the 13 variant payload types by name. The exact
   payload schemas belong to their owning types; this
   construction is the envelope body write_json_schema
   annotates and pretty-prints (sort_all_objects). *)
let rollout_line_schema () =
  let variant_branch variant =
    J.Object
      [ ("type", J.String "object");
        ("required", J.Array [ J.String "type"; J.String "payload" ]);
        ( "properties",
          J.Object
            [ ( "type",
                J.Object
                  [ ("type", J.String "string");
                    ( "enum",
                      J.Array
                        [ J.String
                            (py_camel_to_snake variant) ] ) ] );
              ( "payload",
                J.Object
                  [ ("$ref", J.String ("#/definitions/" ^ variant)) ]
              ) ] ) ]
  in
  let schema =
    J.Object
      [ ("$schema",
         J.String "http://json-schema.org/draft-07/schema#");
        ("title", J.String "RolloutLine");
        ("type", J.String "object");
        ("required", J.Array [ J.String "timestamp" ]);
        ( "properties",
          J.Object
            [ ("timestamp", J.Object [ ("type", J.String "string") ]);
              ( "ordinal",
                J.Object
                  [ ( "anyOf",
                      J.Array
                        [ J.Object
                            [ ("type", J.String "integer");
                              ("format", J.String "uint64");
                              ("minimum", J.Number "0") ];
                          J.Object [ ("type", J.String "null") ] ] )
                  ] ) ] );
        ( "oneOf",
          J.Array
            (List.map variant_branch LT.rollout_item_variants) ) ]
  in
  annotate_schema (Some "RolloutLine") schema

let internal_json_schema_text () =
  write_pretty_json_text (rollout_line_schema ())

(* Per-map diff classification over decoded archive vs
   collected tree, with the upstream assertion contexts:
   typescript/json maps compare exact after CRLF->LF
   (collect_export_files_recursive); fixture trees compare
   after read_file_bytes normalization. Classification
   distinguishes header-only drift, index drift, and
   content drift so a failure triages like the assert_eq!
   BTreeMap diff upstream prints. *)
type map_diff_kind =
  | Diff_identical
  | Diff_only_in_archive
  | Diff_only_in_tree
  | Diff_header_only
  | Diff_index_only
  | Diff_content of int (* first differing byte *)

type map_diff = { md_path : string; md_kind : map_diff_kind }

let classify_map_diffs archive tree =
  let paths =
    dedup_sorted (List.map fst archive @ List.map fst tree)
  in
  List.map
    (fun path ->
      let kind =
        match (List.assoc_opt path archive, List.assoc_opt path tree) with
        | Some _, None -> Diff_only_in_archive
        | None, Some _ -> Diff_only_in_tree
        | Some a, Some b ->
            let a = PP.normalize_export a in
            let b = PP.normalize_export b in
            if a = b then Diff_identical
            else if
              prepend_header_if_missing a
              = prepend_header_if_missing b
              && (starts_with generated_ts_header a
                  <> starts_with generated_ts_header b)
            then Diff_header_only
            else if file_stem path = "index" then Diff_index_only
            else Diff_content (PP.first_diff_byte a b)
        | None, None -> Diff_identical
      in
      { md_path = path; md_kind = kind })
    paths

let map_diffs_pass diffs =
  List.for_all (fun d -> d.md_kind = Diff_identical) diffs

(* Stable vs experimental expectations: stable typescript/
   json key sets equal the on-disk trees; experimental is a
   superset (experimental methods/fields retained, internal
   map empty). Superset check is key-set inclusion plus
   per-shared-key classification (contents differ where
   experimental filtering removed surface). *)
let experimental_superset_verdict ~stable_keys ~experimental_keys =
  let missing =
    List.filter
      (fun k -> not (List.mem k experimental_keys))
      stable_keys
  in
  if missing = [] then Ok ()
  else
    Error
      ("experimental archive missing stable entries: "
       ^ String.concat ", " missing)

