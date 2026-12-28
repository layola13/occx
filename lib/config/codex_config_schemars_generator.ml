(* Split from codex_config_execution_backend.ml (5790 lines) to satisfy the
   <=2000-line source-file rule; code moved verbatim, semantics
   unchanged.  Upstream sources for the whole exec body are noted
   in the codex_config_execution_backend.ml facade header; this part covers:
   the schemars 0.8.22 generated-schema body (generator engine
   over type descriptors: serde representations, rename rules,
   flatten, defaults, definition registration/dedup/recursion).
   Parts form an include chain in original order, so every name
   stays in scope unqualified exactly as in the single file, and
   the facade re-exports the last part. *)

include Codex_config_platform_proxy_execution

(* ---------- generated schema体 (schemars 0.8.22 generator) ---------- *)

(* A generator engine over type descriptors, mirroring schemars
   derive + SchemaGenerator: named types register once in
   definitions (BTreeMap order in the root), recursive
   references become $ref, struct fields honour rename /
   rename_all / skip / flatten / default / deny_unknown_fields,
   enums honour the four serde representations, Option is
   nullable only when option_add_null_type (config schema sets
   it false: Option<T> = T, absence carries optionality),
   primitives carry format/minimum annotations.  Output is
   Codex_config_schema.json in insertion order; the root
   assembly is draft-07 ($schema/title/definitions). *)
type rename_rule =
  | Rename_none
  | Rename_lowercase
  | Rename_uppercase
  | Rename_pascal_case
  | Rename_camel_case
  | Rename_snake_case
  | Rename_screaming_snake_case
  | Rename_kebab_case
  | Rename_screaming_kebab_case

let split_words name =
  (* snake_case / PascalCase identifier -> word list, lowercase *)
  let words = ref [] in
  let current = Buffer.create 8 in
  let flush () =
    if Buffer.length current > 0 then begin
      words := lower (Buffer.contents current) :: !words;
      Buffer.clear current
    end
  in
  String.iteri
    (fun i c ->
      if c = '_' || c = '-' then flush ()
      else if c >= 'A' && c <= 'Z' && i > 0 && Buffer.length current > 0 then begin
        flush ();
        Buffer.add_char current c
      end
      else Buffer.add_char current c)
    name;
  flush ();
  List.rev !words

let capitalize word =
  if word = "" then word
  else String.make 1 (Char.uppercase_ascii word.[0])
       ^ String.sub word 1 (String.length word - 1)

let apply_rename_rule rule name =
  let words = split_words name in
  match rule with
  | Rename_none -> name
  | Rename_lowercase -> String.concat "" words
  | Rename_uppercase -> String.uppercase_ascii (String.concat "" words)
  | Rename_pascal_case -> String.concat "" (List.map capitalize words)
  | Rename_camel_case -> (
      match words with
      | [] -> ""
      | first :: rest -> first ^ String.concat "" (List.map capitalize rest))
  | Rename_snake_case -> String.concat "_" words
  | Rename_screaming_snake_case ->
      String.uppercase_ascii (String.concat "_" words)
  | Rename_kebab_case -> String.concat "-" words
  | Rename_screaming_kebab_case ->
      String.uppercase_ascii (String.concat "-" words)

type schema_type =
  | St_bool
  | St_string
  | St_char
  | St_i8 | St_i16 | St_i32 | St_i64 | St_isize
  | St_u8 | St_u16 | St_u32 | St_u64 | St_usize
  | St_f32 | St_f64
  | St_unit
  | St_option of schema_type
  | St_vec of schema_type
  | St_map of schema_type (* string keys *)
  | St_named of string
  | St_inline of schema_descriptor
  | St_any

and schema_field = {
  sf_name : string;
  sf_rename : string option;
  sf_type : schema_type;
  sf_optional : bool; (* Option<T> or #[serde(default)] *)
  sf_default : Schema.json option;
  sf_flatten : bool;
  sf_skip : bool;
  sf_description : string option;
  sf_deprecated : bool;
}

and schema_variant =
  | Sv_unit of string * string option (* name, rename *)
  | Sv_newtype of string * string option * schema_type
  | Sv_tuple of string * string option * schema_type list
  | Sv_struct of string * string option * schema_field list

and enum_representation =
  | Enum_external
  | Enum_internal of string (* tag *)
  | Enum_adjacent of string * string (* tag, content *)
  | Enum_untagged

and schema_descriptor =
  | Sd_struct of {
      sd_name : string;
      sd_fields : schema_field list;
      sd_rename_all : rename_rule;
      sd_deny_unknown : bool;
      sd_description : string option;
      sd_transparent : bool;
    }
  | Sd_enum of {
      sd_name : string;
      sd_variants : schema_variant list;
      sd_rename_all : rename_rule;
      sd_representation : enum_representation;
      sd_description : string option;
    }
  | Sd_alias of { sd_name : string; sd_target : schema_type;
                  sd_description : string option }

let schema_field ?rename ?default ?description ?(optional = false)
    ?(flatten = false) ?(skip = false) ?(deprecated = false) name ty =
  { sf_name = name; sf_rename = rename; sf_type = ty; sf_optional = optional;
    sf_default = default; sf_flatten = flatten; sf_skip = skip;
    sf_description = description; sf_deprecated = deprecated }

type schema_generator = {
  sg_definitions : (string * Schema.json) list ref;
  sg_registered : string list ref;
  sg_descriptors : (string * schema_descriptor) list;
  sg_option_add_null_type : bool;
}

let schema_generator_new ?(option_add_null_type = false) descriptors =
  { sg_definitions = ref []; sg_registered = ref [];
    sg_descriptors = descriptors; sg_option_add_null_type = option_add_null_type }

let json_obj pairs = Schema.Obj pairs
let json_str s = Schema.Str s
let json_arr items = Schema.Arr items

let primitive_schema = function
  | St_bool -> Some (json_obj [ ("type", json_str "boolean") ])
  | St_string | St_char -> Some (json_obj [ ("type", json_str "string") ])
  | St_i8 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "int8");
             ("minimum", Schema.Num "-128"); ("maximum", Schema.Num "127") ])
  | St_i16 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "int16");
             ("minimum", Schema.Num "-32768");
             ("maximum", Schema.Num "32767") ])
  | St_i32 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "int32") ])
  | St_i64 | St_isize ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "int64") ])
  | St_u8 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "uint8");
             ("minimum", Schema.Num "0"); ("maximum", Schema.Num "255") ])
  | St_u16 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "uint16");
             ("minimum", Schema.Num "0"); ("maximum", Schema.Num "65535") ])
  | St_u32 ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "uint32");
             ("minimum", Schema.Num "0") ])
  | St_u64 | St_usize ->
      Some
        (json_obj
           [ ("type", json_str "integer"); ("format", json_str "uint64");
             ("minimum", Schema.Num "0") ])
  | St_f32 ->
      Some
        (json_obj
           [ ("type", json_str "number"); ("format", json_str "float") ])
  | St_f64 ->
      Some
        (json_obj
           [ ("type", json_str "number"); ("format", json_str "double") ])
  | St_unit -> Some (json_obj [ ("type", json_str "null") ])
  | St_any -> Some (json_obj [])
  | _ -> None

let rec generate_type gen ty =
  match primitive_schema ty with
  | Some schema -> schema
  | None -> (
      match ty with
      | St_option inner ->
          let inner_schema = generate_type gen inner in
          if gen.sg_option_add_null_type then
            json_obj
              [ ( "anyOf",
                  json_arr
                    [ inner_schema;
                      json_obj [ ("type", json_str "null") ] ] ) ]
          else inner_schema
      | St_vec inner ->
          json_obj
            [ ("type", json_str "array");
              ("items", generate_type gen inner) ]
      | St_map inner ->
          json_obj
            [ ("type", json_str "object");
              ("additionalProperties", generate_type gen inner) ]
      | St_named name ->
          register_definition gen name;
          json_obj [ ("$ref", json_str ("#/definitions/" ^ name)) ]
      | St_inline descriptor -> generate_descriptor gen descriptor
      | _ -> json_obj [])

and register_definition gen name =
  if not (List.mem name !(gen.sg_registered)) then begin
    gen.sg_registered := name :: !(gen.sg_registered);
    match List.assoc_opt name gen.sg_descriptors with
    | None -> ()
    | Some descriptor ->
        let schema = generate_descriptor gen descriptor in
        gen.sg_definitions := !(gen.sg_definitions) @ [ (name, schema) ]
  end

and generate_descriptor gen descriptor =
  match descriptor with
  | Sd_alias { sd_target; sd_description; _ } ->
      let schema = generate_type gen sd_target in
      (match (schema, sd_description) with
       | Schema.Obj pairs, Some description ->
           (* $ref + description wraps in allOf (schemars 0.8) *)
           if List.mem_assoc "$ref" pairs then
             json_obj
               [ ("description", json_str description);
                 ("allOf", json_arr [ schema ]) ]
           else
             json_obj (("description", json_str description) :: pairs)
       | _ -> schema)
  | Sd_struct
      { sd_fields; sd_rename_all; sd_deny_unknown; sd_description;
        sd_transparent; _ } ->
      if sd_transparent then
        match sd_fields with
        | [ field ] -> generate_type gen field.sf_type
        | _ -> json_obj []
      else
        let properties = ref [] in
        let required = ref [] in
        let flatten_schemas = ref [] in
        List.iter
          (fun field ->
            if not field.sf_skip then
              if field.sf_flatten then
                flatten_schemas :=
                  generate_type gen field.sf_type :: !flatten_schemas
              else begin
                let name =
                  match field.sf_rename with
                  | Some rename -> rename
                  | None -> apply_rename_rule sd_rename_all field.sf_name
                in
                let schema = generate_type gen field.sf_type in
                let schema =
                  match (schema, field.sf_description) with
                  | Schema.Obj pairs, Some description ->
                      if List.mem_assoc "$ref" pairs then
                        json_obj
                          [ ("description", json_str description);
                            ("allOf", json_arr [ schema ]) ]
                      else
                        json_obj
                          (("description", json_str description) :: pairs)
                  | _ -> schema
                in
                let schema =
                  match (schema, field.sf_default) with
                  | Schema.Obj pairs, Some default ->
                      Schema.Obj (pairs @ [ ("default", default) ])
                  | _ -> schema
                in
                let schema =
                  match schema with
                  | Schema.Obj pairs when field.sf_deprecated ->
                      Schema.Obj (pairs @ [ ("deprecated", Schema.Bool true) ])
                  | _ -> schema
                in
                properties := !properties @ [ (name, schema) ];
                if not field.sf_optional then
                  required := !required @ [ name ]
              end)
          sd_fields;
        let base_pairs =
          (match sd_description with
           | Some description -> [ ("description", json_str description) ]
           | None -> [])
          @ [ ("type", json_str "object");
              ("properties", json_obj !properties) ]
          @ (if !required = [] then []
             else
               [ ( "required",
                   json_arr (List.map json_str !required) ) ])
          @ (if sd_deny_unknown then
               [ ("additionalProperties", Schema.Bool false) ]
             else [])
        in
        (match !flatten_schemas with
         | [] -> json_obj base_pairs
         | flats ->
             json_obj
               [ ( "allOf",
                   json_arr (json_obj base_pairs :: List.rev flats) ) ])
  | Sd_enum
      { sd_variants; sd_rename_all; sd_representation; sd_description; _ } ->
      let variant_name name rename =
        match rename with
        | Some rename -> rename
        | None -> apply_rename_rule sd_rename_all name
      in
      let unit_variants =
        List.filter_map
          (function
            | Sv_unit (name, rename) -> Some (variant_name name rename)
            | _ -> None)
          sd_variants
      in
      let all_unit = List.length unit_variants = List.length sd_variants in
      if all_unit && sd_representation = Enum_external then
        (* unit-only enums are a string enum (schemars 0.8) *)
        json_obj
          ((match sd_description with
            | Some description -> [ ("description", json_str description) ]
            | None -> [])
           @ [ ("type", json_str "string");
               ("enum", json_arr (List.map json_str unit_variants)) ])
      else
        let variant_schema variant =
          match (variant, sd_representation) with
          | Sv_unit (name, rename), Enum_external ->
              json_obj
                [ ("type", json_str "string");
                  ( "enum",
                    json_arr [ json_str (variant_name name rename) ] ) ]
          | Sv_unit (name, rename), Enum_internal tag ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ ( tag,
                          json_obj
                            [ ("type", json_str "string");
                              ( "enum",
                                json_arr
                                  [ json_str (variant_name name rename) ] )
                            ] ) ] );
                  ("required", json_arr [ json_str tag ]) ]
          | Sv_unit (name, rename), Enum_adjacent (tag, _) ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ ( tag,
                          json_obj
                            [ ("type", json_str "string");
                              ( "enum",
                                json_arr
                                  [ json_str (variant_name name rename) ] )
                            ] ) ] );
                  ("required", json_arr [ json_str tag ]) ]
          | Sv_unit _, Enum_untagged ->
              json_obj [ ("type", json_str "null") ]
          | Sv_newtype (name, rename, inner), Enum_external ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ (variant_name name rename, generate_type gen inner) ]
                  );
                  ( "required",
                    json_arr [ json_str (variant_name name rename) ] );
                  ("additionalProperties", Schema.Bool false) ]
          | Sv_newtype (_, _, inner), Enum_untagged ->
              generate_type gen inner
          | Sv_newtype (name, rename, inner), Enum_adjacent (tag, content) ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ ( tag,
                          json_obj
                            [ ("type", json_str "string");
                              ( "enum",
                                json_arr
                                  [ json_str (variant_name name rename) ] )
                            ] );
                        (content, generate_type gen inner) ] );
                  ( "required",
                    json_arr [ json_str tag; json_str content ] ) ]
          | Sv_newtype (_, _, inner), Enum_internal _ ->
              generate_type gen inner
          | Sv_tuple (name, rename, items), Enum_external ->
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj
                      [ ( variant_name name rename,
                          json_obj
                            [ ("type", json_str "array");
                              ( "items",
                                json_arr (List.map (generate_type gen) items)
                              );
                              ( "minItems",
                                Schema.Num
                                  (string_of_int (List.length items)) );
                              ( "maxItems",
                                Schema.Num
                                  (string_of_int (List.length items)) ) ]
                        ) ] );
                  ( "required",
                    json_arr [ json_str (variant_name name rename) ] );
                  ("additionalProperties", Schema.Bool false) ]
          | Sv_tuple (_, _, items), _ ->
              json_obj
                [ ("type", json_str "array");
                  ("items", json_arr (List.map (generate_type gen) items)) ]
          | Sv_struct (name, rename, fields), Enum_external ->
              let inner =
                generate_descriptor gen
                  (Sd_struct
                     { sd_name = name; sd_fields = fields;
                       sd_rename_all = Rename_none; sd_deny_unknown = false;
                       sd_description = None; sd_transparent = false })
              in
              json_obj
                [ ("type", json_str "object");
                  ( "properties",
                    json_obj [ (variant_name name rename, inner) ] );
                  ( "required",
                    json_arr [ json_str (variant_name name rename) ] );
                  ("additionalProperties", Schema.Bool false) ]
          | Sv_struct (name, rename, fields), Enum_internal tag ->
              let inner =
                generate_descriptor gen
                  (Sd_struct
                     { sd_name = name; sd_fields = fields;
                       sd_rename_all = Rename_none; sd_deny_unknown = false;
                       sd_description = None; sd_transparent = false })
              in
              (match inner with
               | Schema.Obj pairs ->
                   let properties =
                     match List.assoc_opt "properties" pairs with
                     | Some (Schema.Obj props) -> props
                     | _ -> []
                   in
                   let required =
                     match List.assoc_opt "required" pairs with
                     | Some (Schema.Arr items) -> items
                     | _ -> []
                   in
                   json_obj
                     [ ("type", json_str "object");
                       ( "properties",
                         json_obj
                           ( ( tag,
                               json_obj
                                 [ ("type", json_str "string");
                                   ( "enum",
                                     json_arr
                                       [ json_str
                                           (variant_name name rename) ] ) ]
                             )
                             :: properties ) );
                       ( "required",
                         json_arr (json_str tag :: required) ) ]
               | _ -> inner)
          | Sv_struct (_, _, fields), _ ->
              generate_descriptor gen
                (Sd_struct
                   { sd_name = ""; sd_fields = fields;
                     sd_rename_all = Rename_none; sd_deny_unknown = false;
                     sd_description = None; sd_transparent = false })
        in
        json_obj
          ((match sd_description with
            | Some description -> [ ("description", json_str description) ]
            | None -> [])
           @ [ ( "oneOf",
                 json_arr (List.map variant_schema sd_variants) ) ])

(* Root assembly: draft-07 settings (config schema.rs):
   $schema, title = root type name, definitions sorted by name
   (BTreeMap), root properties inline. *)
let generate_root_schema ~title ~descriptors root =
  let gen = schema_generator_new descriptors in
  let root_schema = generate_descriptor gen root in
  let definitions =
    List.sort (fun (a, _) (b, _) -> String.compare a b) !(gen.sg_definitions)
  in
  let root_pairs =
    match root_schema with Schema.Obj pairs -> pairs | _ -> []
  in
  json_obj
    ([ ("$schema", json_str "http://json-schema.org/draft-07/schema#");
       ("title", json_str title) ]
     @ root_pairs
     @ [ ("definitions", json_obj definitions) ])

(* features_schema shape (config/src/schema.rs): object with a
   property per feature key, FeatureToml<T> = boolean | table
   anyOf, skipped keys absent. *)
let feature_toml_schema gen config_type =
  json_obj
    [ ( "anyOf",
        json_arr
          [ json_obj [ ("type", json_str "boolean") ];
            generate_type gen config_type ] ) ]

let features_schema_generated ~features ~skipped =
  let gen = schema_generator_new [] in
  let properties =
    List.filter_map
      (fun (key, config_type) ->
        if List.mem key skipped then None
        else Some (key, feature_toml_schema gen config_type))
      features
  in
  json_obj
    [ ("type", json_str "object"); ("properties", json_obj properties) ]

