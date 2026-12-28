(* External tool input-schema parsing/sanitizing.
   Upstream: codex-rs/tools/src/json_schema.rs
   (has_encrypted_arguments, preserves_encryption,
   parse_catalog_tool_parameters, parse_tool_input_schema,
   parse_external_tool_input_schema,
   parse_tool_input_schema_without_compaction,
   prepare_tool_input_schema, validate_tool_input_schema,
   sanitize_json_schema, prune_unreachable_definitions,
   parse_local_definition_ref, normalized_schema_types),
   json_schema/compaction.rs (DEFAULT_COMPACT_TOOL_SCHEMA_BYTES
   = 5_000, MAX_COMPACT_TOOL_SCHEMA_DEPTH = 3, four passes in
   order: strip descriptions, drop definitions, collapse deep
   objects, prune compositions), json_schema/traversal.rs
   (for_each_schema_child with DefinitionTraversal Include/Skip),
   json_schema/types.rs CodeModeSchemaHint.
   ococ reuse: lib/tool_schema_projection.ml projects opencode
   schemas for its own wire shape; the codex sanitize rules
   differ, so this transcribes the codex logic on Json.t and
   only converts to Spec.json_schema at the boundary (the typed
   record drops unknown keys exactly as serde's JsonSchema
   derive does). *)

module Json = Codex_json
module Spec = Codex_tool_spec

let default_compact_tool_schema_bytes = 5_000
let max_compact_tool_schema_depth = 3
let definition_table_keys = [ "$defs"; "definitions" ]
let schema_child_keys = [ "items"; "anyOf"; "oneOf"; "allOf" ]
let composition_schema_keys = [ "anyOf"; "oneOf"; "allOf" ]

(* ---- object helpers (serde_json::Map, insertion order) ---- *)

let obj_get fields key = List.assoc_opt key fields
let obj_mem fields key = List.mem_assoc key fields

let obj_set fields key value =
  if obj_mem fields key then
    List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) fields
  else fields @ [ (key, value) ]

let obj_remove fields key = List.filter (fun (k, _) -> k <> key) fields

(* ---- traversal.rs ---- *)

type definition_traversal = Include | Skip

(* Schema-valued children of one object node, in upstream visit
   order: properties values, SCHEMA_CHILD_KEYS, non-bool
   additionalProperties, then definition tables when Include.
   Returned as (path segment, child) so callers can rebuild. *)
let schema_children fields traversal =
  let children = ref [] in
  let push seg v = children := (seg, v) :: !children in
  (match obj_get fields "properties" with
   | Some (Json.Object props) ->
       List.iter (fun (name, v) -> push (`Property name) v) props
   | _ -> ());
  List.iter
    (fun key ->
      match obj_get fields key with Some v -> push (`Key key) v | None -> ())
    schema_child_keys;
  (match obj_get fields "additionalProperties" with
   | Some (Json.Bool _) | None -> ()
   | Some v -> push (`Key "additionalProperties") v);
  if traversal = Include then
    List.iter
      (fun key ->
        match obj_get fields key with
        | Some (Json.Object defs) ->
            List.iter (fun (name, v) -> push (`Definition (key, name)) v) defs
        | _ -> ())
      definition_table_keys;
  List.rev !children

(* Map a function over schema children only, rebuilding the
   object; non-schema members (enum, default, ...) untouched. *)
let map_schema_children fields traversal f =
  let fields = ref fields in
  let update_table table name =
    match obj_get !fields table with
    | Some (Json.Object entries) ->
        let entries =
          List.map
            (fun (k, v) -> if k = name then (k, f v) else (k, v))
            entries
        in
        fields := obj_set !fields table (Json.Object entries)
    | _ -> ()
  in
  List.iter
    (fun (seg, v) ->
      match seg with
      | `Property name -> update_table "properties" name
      | `Definition (table, name) -> update_table table name
      | `Key key -> fields := obj_set !fields key (f v))
    (schema_children !fields traversal);
  !fields

(* ---- has_encrypted_arguments / preserves_encryption ---- *)

(* Responses only follows properties and items when selecting
   values to encrypt. *)
let rec has_encrypted_arguments (value : Json.t) =
  match value with
  | Json.Object fields ->
      obj_get fields "encrypted" = Some (Json.Bool true)
      || (match obj_get fields "items" with
          | Some items -> has_encrypted_arguments items
          | None -> false)
      || (match obj_get fields "properties" with
          | Some (Json.Object props) ->
              List.exists (fun (_, v) -> has_encrypted_arguments v) props
          | _ -> false)
  | _ -> false

let rec preserves_encryption original normalized =
  match original with
  | Json.Object fields ->
      if obj_get fields "encrypted" = Some (Json.Bool true) then
        Json.member "encrypted" normalized = Some (Json.Bool true)
      else
        List.for_all
          (fun (key, value) ->
            match (key, value) with
            | "properties", Json.Object props ->
                List.for_all
                  (fun (name, child) ->
                    let child_norm =
                      match Json.member "properties" normalized with
                      | Some props_norm -> (
                          match Json.member name props_norm with
                          | Some v -> v
                          | None -> Json.Null)
                      | None -> Json.Null
                    in
                    preserves_encryption child child_norm)
                  props
            | "items", Json.Object _ ->
                let items_norm =
                  match Json.member "items" normalized with
                  | Some v -> v
                  | None -> Json.Null
                in
                preserves_encryption value items_norm
            | _ -> true)
          fields
  | _ -> true

(* ---- local definition refs / pruning ---- *)

type definition_pointer = { table : string; name : string }

(* Percent-decode a URI fragment (urlencoding::decode); None on
   malformed %XX or invalid UTF-8 is approximated by None on
   malformed escapes only. *)
let percent_decode s =
  let buf = Buffer.create (String.length s) in
  let hex c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> -1
  in
  let rec go i =
    if i >= String.length s then Some (Buffer.contents buf)
    else if s.[i] = '%' then
      if i + 2 < String.length s then
        let hi = hex s.[i + 1] and lo = hex s.[i + 2] in
        if hi < 0 || lo < 0 then None
        else begin
          Buffer.add_char buf (Char.chr ((hi lsl 4) lor lo));
          go (i + 3)
        end
      else None
    else begin
      Buffer.add_char buf s.[i];
      go (i + 1)
    end
  in
  match go 0 with
  | None -> None
  | Some decoded ->
      (* urlencoding::decode errors on invalid UTF-8. *)
      let n = String.length decoded in
      let rec valid i =
        if i >= n then true
        else
          let b = Char.code decoded.[i] in
          let cont j =
            j < n && Char.code decoded.[j] land 0xC0 = 0x80
          in
          if b < 0x80 then valid (i + 1)
          else if b >= 0xC2 && b <= 0xDF then cont (i + 1) && valid (i + 2)
          else if b >= 0xE0 && b <= 0xEF then
            cont (i + 1) && cont (i + 2)
            && (b <> 0xE0 || Char.code decoded.[i + 1] >= 0xA0)
            && (b <> 0xED || Char.code decoded.[i + 1] <= 0x9F)
            && valid (i + 3)
          else if b >= 0xF0 && b <= 0xF4 then
            cont (i + 1) && cont (i + 2) && cont (i + 3)
            && (b <> 0xF0 || Char.code decoded.[i + 1] >= 0x90)
            && (b <> 0xF4 || Char.code decoded.[i + 1] <= 0x8F)
            && valid (i + 4)
          else false
      in
      if valid 0 then Some decoded else None

(* JSON Pointer token unescape: ~1 -> /, ~0 -> ~ (jsonptr).
   jsonptr::Pointer::parse rejects a ~ not followed by 0/1
   (including a trailing ~); None signals that. *)
let pointer_token_decode token =
  let buf = Buffer.create (String.length token) in
  let rec go i =
    if i >= String.length token then Some (Buffer.contents buf)
    else if token.[i] = '~' then
      if i + 1 >= String.length token then None
      else
        match token.[i + 1] with
        | '1' ->
            Buffer.add_char buf '/';
            go (i + 2)
        | '0' ->
            Buffer.add_char buf '~';
            go (i + 2)
        | _ -> None
    else begin
      Buffer.add_char buf token.[i];
      go (i + 1)
    end
  in
  go 0

(* parse_local_definition_ref: "#/$defs/Name[/...]" keeps the
   parent definition reachable for nested local refs. *)
let parse_local_definition_ref schema_ref =
  if String.length schema_ref = 0 || schema_ref.[0] <> '#' then None
  else
    let fragment = String.sub schema_ref 1 (String.length schema_ref - 1) in
    match percent_decode fragment with
    | None -> None
    | Some pointer -> (
        (* jsonptr::Pointer::parse: "" is root, else must start / *)
        if pointer = "" || pointer.[0] <> '/' then None
        else
          let tokens =
            String.split_on_char '/' pointer |> List.tl
            |> List.map pointer_token_decode
          in
          match tokens with
          | Some table :: Some name :: _
            when List.mem table definition_table_keys
                 && List.for_all (fun t -> t <> None) tokens ->
              Some { table; name }
          | _ -> None)

let collect_ref_from_map fields refs =
  match obj_get fields "$ref" with
  | Some (Json.String schema_ref) -> (
      match parse_local_definition_ref schema_ref with
      | Some pointer -> refs := pointer :: !refs
      | None -> ())
  | _ -> ()

let rec collect_refs_outside_definitions value refs =
  match value with
  | Json.Array values ->
      List.iter (fun v -> collect_refs_outside_definitions v refs) values
  | Json.Object fields ->
      collect_ref_from_map fields refs;
      List.iter
        (fun (_, child) -> collect_refs_outside_definitions child refs)
        (schema_children fields Skip)
  | _ -> ()

let rec collect_refs value refs =
  match value with
  | Json.Array values -> List.iter (fun v -> collect_refs v refs) values
  | Json.Object fields ->
      collect_ref_from_map fields refs;
      List.iter (fun (_, v) -> collect_refs v refs) fields
  | _ -> ()

let definition_for_pointer value pointer =
  match Json.member pointer.table value with
  | Some table -> Json.member pointer.name table
  | None -> None

let collect_reachable_definitions value =
  let reachable = ref [] in
  let pending = ref [] in
  collect_refs_outside_definitions value pending;
  let rec loop () =
    match !pending with
    | [] -> ()
    | pointer :: rest ->
        pending := rest;
        if not (List.mem pointer !reachable) then begin
          reachable := pointer :: !reachable;
          match definition_for_pointer value pointer with
          | Some definition -> collect_refs definition pending
          | None -> ()
        end;
        loop ()
  in
  loop ();
  !reachable

let prune_unreachable_definitions value =
  let reachable = collect_reachable_definitions value in
  match value with
  | Json.Object fields ->
      let fields =
        List.fold_left
          (fun fields table ->
            match obj_get fields table with
            | Some (Json.Object definitions) ->
                let kept =
                  List.filter
                    (fun (name, _) -> List.mem { table; name } reachable)
                    definitions
                in
                if kept = [] then obj_remove fields table
                else obj_set fields table (Json.Object kept)
            | _ -> fields)
          fields definition_table_keys
      in
      Json.Object fields
  | other -> other

(* ---- sanitize_json_schema ---- *)

(* CodeModeSchemaHint (types.rs): provider constraints kept
   alongside the normalized schema, addressed by JSON pointer
   path segments (string keys and array indices). *)
type code_mode_schema_hint = {
  path : [ `Key of string | `Index of int ] list;
  inferred_type : bool;
  minimum : Json.t option;
  maximum : Json.t option;
}

(* jsonptr PointerBuf Display: escape ~ as ~0 first, then /
   as ~1 (RFC 6901 order; reversing it corrupts both). *)
let pointer_token_encode token =
  let buf = Buffer.create (String.length token) in
  String.iter
    (function
      | '~' -> Buffer.add_string buf "~0"
      | '/' -> Buffer.add_string buf "~1"
      | c -> Buffer.add_char buf c)
    token;
  Buffer.contents buf

let hint_pointer hint =
  String.concat ""
    (List.map
       (function
         | `Index i -> "/" ^ string_of_int i
         | `Key k -> "/" ^ pointer_token_encode k)
       hint.path)

let primitive_of_string = function
  | "string" -> Some Spec.TString
  | "number" -> Some Spec.TNumber
  | "boolean" -> Some Spec.TBoolean
  | "integer" -> Some Spec.TInteger
  | "object" -> Some Spec.TObject
  | "array" -> Some Spec.TArray
  | "null" -> Some Spec.TNull
  | _ -> None

let primitive_name = function
  | Spec.TString -> "string"
  | Spec.TNumber -> "number"
  | Spec.TBoolean -> "boolean"
  | Spec.TInteger -> "integer"
  | Spec.TObject -> "object"
  | Spec.TArray -> "array"
  | Spec.TNull -> "null"

let normalized_schema_types fields =
  match obj_get fields "type" with
  | Some (Json.String t) -> (
      match primitive_of_string t with Some p -> [ p ] | None -> [])
  | Some (Json.Array ts) ->
      List.filter_map
        (function Json.String t -> primitive_of_string t | _ -> None)
        ts
  | _ -> []

let write_schema_types fields = function
  | [] -> obj_remove fields "type"
  | [ ty ] -> obj_set fields "type" (Json.String (primitive_name ty))
  | tys ->
      obj_set fields "type"
        (Json.Array (List.map (fun ty -> Json.String (primitive_name ty)) tys))

let ensure_default_children fields schema_types =
  let fields =
    if List.mem Spec.TObject schema_types && not (obj_mem fields "properties")
    then obj_set fields "properties" (Json.Object [])
    else fields
  in
  if List.mem Spec.TArray schema_types && not (obj_mem fields "items") then
    obj_set fields "items" (Json.Object [ ("type", Json.String "string") ])
  else fields

let has_composition_keyword fields =
  List.exists (obj_mem fields) composition_schema_keys

let is_number = Json.is_number

(* Returns (sanitized value, hints with paths relative to it). *)
let rec sanitize_json_schema value =
  match value with
  | Json.Bool _ ->
      (* JSON Schema boolean form coerces to accept-all string. *)
      (Json.Object [ ("type", Json.String "string") ], [])
  | Json.Array values ->
      let hints = ref [] in
      let values =
        List.mapi
          (fun index v ->
            let v, sub = sanitize_json_schema v in
            List.iter
              (fun hint ->
                hints := { hint with path = `Index index :: hint.path } :: !hints)
              sub;
            v)
          values
      in
      (Json.Array values, List.rev !hints)
  | Json.Object fields ->
      let hints = ref [] in
      let fields = ref fields in
      (* properties + definition tables first *)
      List.iter
        (fun key ->
          match obj_get !fields key with
          | Some (Json.Object table) ->
              let table =
                List.map
                  (fun (name, v) ->
                    let v, sub = sanitize_json_schema v in
                    List.iter
                      (fun hint ->
                        hints :=
                          {
                            hint with
                            path = `Key key :: `Key name :: hint.path;
                          }
                          :: !hints)
                      sub;
                    (name, v))
                  table
              in
              fields := obj_set !fields key (Json.Object table)
          | Some _ ->
              if key <> "properties" then fields := obj_remove !fields key
          | None -> ())
        ("properties" :: definition_table_keys);
      (* schema child keys + prefixItems + additionalProperties *)
      List.iter
        (fun key ->
          match obj_get !fields key with
          | Some (Json.Bool _) when key = "additionalProperties" -> ()
          | Some v ->
              let v, sub = sanitize_json_schema v in
              List.iter
                (fun hint ->
                  hints := { hint with path = `Key key :: hint.path } :: !hints)
                sub;
              fields := obj_set !fields key v
          | None -> ())
        (schema_child_keys @ [ "prefixItems"; "additionalProperties" ]);
      (* const collapses into single-value enum *)
      (match obj_get !fields "const" with
       | Some const_value ->
           fields := obj_remove !fields "const";
           fields := obj_set !fields "enum" (Json.Array [ const_value ])
       | None -> ());
      let schema_types = normalized_schema_types !fields in
      let inferred_type = schema_types = [] in
      if
        inferred_type
        && (obj_mem !fields "$ref" || has_composition_keyword !fields)
      then (Json.Object !fields, List.rev !hints)
      else
        let schema_types =
          if not inferred_type then schema_types
          else if
            obj_mem !fields "properties" || obj_mem !fields "required"
            || obj_mem !fields "additionalProperties"
          then [ Spec.TObject ]
          else if obj_mem !fields "items" || obj_mem !fields "prefixItems"
          then [ Spec.TArray ]
          else if obj_mem !fields "enum" || obj_mem !fields "format" then
            [ Spec.TString ]
          else if
            List.exists (obj_mem !fields)
              [
                "minimum";
                "maximum";
                "exclusiveMinimum";
                "exclusiveMaximum";
                "multipleOf";
              ]
          then [ Spec.TNumber ]
          else []
        in
        if inferred_type && schema_types = [] then begin
          (* No recognized hints: coerce to {}, keeping only an
             encryption marker. *)
          let kept =
            List.filter
              (fun (k, v) -> k = "encrypted" && v = Json.Bool true)
              !fields
          in
          (Json.Object kept, List.rev !hints)
        end
        else begin
          let minimum =
            match obj_get !fields "minimum" with
            | Some v when is_number v -> Some v
            | _ -> None
          in
          let maximum =
            match obj_get !fields "maximum" with
            | Some v when is_number v -> Some v
            | _ -> None
          in
          if inferred_type || minimum <> None || maximum <> None then
            hints :=
              { path = []; inferred_type; minimum; maximum } :: !hints;
          let fields = write_schema_types !fields schema_types in
          let fields = ensure_default_children fields schema_types in
          (Json.Object fields, List.rev !hints)
        end
  | other -> (other, [])

let prepare_tool_input_schema input_schema =
  let schema, hints = sanitize_json_schema input_schema in
  (prune_unreachable_definitions schema, hints)

(* ---- compaction.rs ---- *)

let rec strip_schema_descriptions value =
  match value with
  | Json.Array values -> Json.Array (List.map strip_schema_descriptions values)
  | Json.Object fields ->
      let fields = obj_remove fields "description" in
      Json.Object
        (map_schema_children fields Include strip_schema_descriptions)
  | other -> other

let rec rewrite_definition_refs_to_empty_schemas value =
  match value with
  | Json.Array values ->
      Json.Array (List.map rewrite_definition_refs_to_empty_schemas values)
  | Json.Object fields -> (
      match obj_get fields "$ref" with
      | Some (Json.String schema_ref)
        when parse_local_definition_ref schema_ref <> None ->
          Json.Object []
      | _ ->
          Json.Object
            (map_schema_children fields Skip
               rewrite_definition_refs_to_empty_schemas))
  | other -> other

let drop_schema_definitions value =
  let value = rewrite_definition_refs_to_empty_schemas value in
  match value with
  | Json.Object fields ->
      Json.Object
        (List.fold_left obj_remove fields definition_table_keys)
  | other -> other

let is_complex_schema_object fields =
  List.exists (obj_mem fields) schema_child_keys
  || obj_mem fields "properties"
  || obj_mem fields "additionalProperties"
  || obj_mem fields "$ref"

let rec collapse_deep_schema_objects depth value =
  match value with
  | Json.Array values ->
      Json.Array (List.map (collapse_deep_schema_objects depth) values)
  | Json.Object fields ->
      if depth >= max_compact_tool_schema_depth && is_complex_schema_object fields
      then Json.Object []
      else
        Json.Object
          (map_schema_children fields Skip
             (collapse_deep_schema_objects (depth + 1)))
  | other -> other

let rec prune_schema_compositions value =
  match value with
  | Json.Array values -> Json.Array (List.map prune_schema_compositions values)
  | Json.Object fields ->
      if has_composition_keyword fields then Json.Object []
      else
        Json.Object
          (map_schema_children fields Skip prune_schema_compositions)
  | other -> other

(* Pass order is compatibility behavior. *)
let large_schema_compaction_passes =
  [
    strip_schema_descriptions;
    drop_schema_definitions;
    collapse_deep_schema_objects 0;
    prune_schema_compositions;
  ]

(* serialized_json_bytes of the typed schema: byte length of
   the normalized (serde JsonSchema) serialization. *)
let rec schema_of_json (value : Json.t) : Spec.json_schema =
  match value with
  | Json.Object fields ->
      let member name = obj_get fields name in
      let schema_type =
        match member "type" with
        | Some (Json.String t) -> (
            match primitive_of_string t with
            | Some p -> Some (Spec.Single p)
            | None -> None)
        | Some (Json.Array ts) ->
            let prims =
              List.filter_map
                (function
                  | Json.String t -> primitive_of_string t | _ -> None)
                ts
            in
            (* untagged Multiple preserves arity: ["string"]
               and [] stay arrays on the wire. *)
            Some (Spec.Multiple prims)
        | _ -> None
      in
      let table name =
        match member name with
        | Some (Json.Object props) ->
            Some
              (Spec.sort_properties
                 (List.map (fun (k, v) -> (k, schema_of_json v)) props))
        | _ -> None
      in
      let variants name =
        match member name with
        | Some (Json.Array vs) -> Some (List.map schema_of_json vs)
        | _ -> None
      in
      {
        Spec.schema_ref =
          (match member "$ref" with
           | Some (Json.String r) -> Some r
           | _ -> None);
        schema_type;
        description =
          (match member "description" with
           | Some (Json.String d) -> Some d
           | _ -> None);
        encrypted =
          (match member "encrypted" with
           | Some (Json.Bool b) -> Some b
           | _ -> None);
        enum_values =
          (match member "enum" with
           | Some (Json.Array vs) -> Some vs
           | _ -> None);
        items =
          (match member "items" with
           | Some v -> Some (schema_of_json v)
           | None -> None);
        min_items =
          (match member "minItems" with
           | Some v -> Json.to_int_opt v
           | None -> None);
        properties = table "properties";
        required =
          (match member "required" with
           | Some (Json.Array rs) ->
               Some
                 (List.filter_map
                    (function Json.String s -> Some s | _ -> None)
                    rs)
           | _ -> None);
        additional_properties =
          (match member "additionalProperties" with
           | Some (Json.Bool b) -> Some (Spec.Additional_bool b)
           | Some ((Json.Object _) as v) ->
               Some (Spec.Additional_schema (schema_of_json v))
           | _ -> None);
        any_of = variants "anyOf";
        one_of = variants "oneOf";
        all_of = variants "allOf";
        defs = table "$defs";
        definitions = table "definitions";
        code_mode_hints = [];
        mcp_input_schema_max_bytes = None;
      }
  | _ -> Spec.empty_schema

let serialized_schema_bytes value =
  String.length (Json.to_string (Spec.schema_to_json (schema_of_json value)))

(* compact_large_tool_schema: apply passes while over budget,
   re-measuring the normalized schema before each pass. *)
let compact_large_tool_schema_value ?(max_bytes = default_compact_tool_schema_bytes)
    value =
  let rec go value = function
    | [] -> value
    | pass :: rest ->
        if serialized_schema_bytes value > max_bytes then go (pass value) rest
        else value
  in
  go value large_schema_compaction_passes

let compact_large_tool_schema ?max_bytes value =
  compact_large_tool_schema_value ?max_bytes value

(* ---- validation + entry points ---- *)

let singleton_null_schema_error =
  "tool input schema must not be a singleton null type"

let validate_tool_input_schema original schema max_bytes =
  if schema.Spec.schema_type = Some (Spec.Single Spec.TNull) then
    Error singleton_null_schema_error
  else if has_encrypted_arguments original then
    let normalized = Spec.schema_to_json schema in
    if not (preserves_encryption original normalized) then
      Error "tool schema discarded encryption markers"
    else
      match max_bytes with
      | Some max_bytes
        when String.length (Json.to_string normalized) > max_bytes ->
          Error
            (Printf.sprintf
               "encrypted tool parameters exceed the %d-byte schema budget"
               max_bytes)
      | _ -> Ok schema
  else Ok schema

(* serde JsonSchema derive acceptance (types.rs): the value
   must be an object; known fields must have their declared
   shapes (Option fields accept null); unknown keys are
   ignored; a duplicated known field is an error.  This is
   the check behind parse_catalog_tool_parameters'
   "unsupported structures" arm and the deserialize step in
   every parse_* entry point. *)
let rec schema_deserialize_ok value =
  match value with
  | Json.Object fields ->
      let known =
        [
          "$ref"; "type"; "description"; "encrypted"; "enum"; "items";
          "minItems"; "properties"; "required"; "additionalProperties";
          "anyOf"; "oneOf"; "allOf"; "$defs"; "definitions";
        ]
      in
      let no_duplicate_known =
        List.for_all
          (fun key ->
            List.length (List.filter (fun (k, _) -> k = key) fields) <= 1)
          known
      in
      let opt_ok key pred =
        match obj_get fields key with
        | None | Some Json.Null -> true
        | Some v -> pred v
      in
      let is_string = function Json.String _ -> true | _ -> false in
      let is_bool = function Json.Bool _ -> true | _ -> false in
      let is_array = function Json.Array _ -> true | _ -> false in
      let schema_map = function
        | Json.Object entries ->
            List.for_all (fun (_, v) -> schema_deserialize_ok v) entries
        | _ -> false
      in
      let schema_array = function
        | Json.Array vs -> List.for_all schema_deserialize_ok vs
        | _ -> false
      in
      no_duplicate_known
      && opt_ok "$ref" is_string
      && opt_ok "type" (function
           | Json.String t -> primitive_of_string t <> None
           | Json.Array ts ->
               List.for_all
                 (function
                   | Json.String t -> primitive_of_string t <> None
                   | _ -> false)
                 ts
           | _ -> false)
      && opt_ok "description" is_string
      && opt_ok "encrypted" is_bool
      && opt_ok "enum" is_array
      && opt_ok "items" schema_deserialize_ok
      && opt_ok "minItems" (function
           | Json.Int i -> i >= 0
           | Json.Raw_number text ->
               (match int_of_string_opt text with
                | Some i -> i >= 0
                | None -> false)
           | _ -> false)
      && opt_ok "properties" schema_map
      && opt_ok "required" (function
           | Json.Array rs -> List.for_all is_string rs
           | _ -> false)
      && opt_ok "additionalProperties" (function
           | Json.Bool _ -> true
           | v -> schema_deserialize_ok v)
      && opt_ok "anyOf" schema_array
      && opt_ok "oneOf" schema_array
      && opt_ok "allOf" schema_array
      && opt_ok "$defs" schema_map
      && opt_ok "definitions" schema_map
  | _ -> false

let unsupported_schema_error =
  "schema uses unsupported JSON Schema structures"

let parse_tool_input_schema_result input_schema =
  let value, _hints = prepare_tool_input_schema input_schema in
  let value =
    compact_large_tool_schema_value
      ~max_bytes:default_compact_tool_schema_bytes value
  in
  if not (schema_deserialize_ok value) then Error unsupported_schema_error
  else
    validate_tool_input_schema input_schema (schema_of_json value)
      (Some default_compact_tool_schema_bytes)

(* Existing callers take the schema directly; on a validation
   error upstream returns Err to the handler, which surfaces it
   as a tool error. The result variant above is the faithful
   surface; this wrapper keeps the prior signature. *)
let parse_tool_input_schema input_schema =
  match parse_tool_input_schema_result input_schema with
  | Ok schema -> schema
  | Error _ -> schema_of_json input_schema

let parse_external_tool_input_schema_result ?max_bytes input_schema =
  let budget =
    match max_bytes with
    | Some b -> b
    | None -> default_compact_tool_schema_bytes
  in
  let value, hints = prepare_tool_input_schema input_schema in
  let value = compact_large_tool_schema_value ~max_bytes:budget value in
  (* Compaction/pruning can discard a subtree, never move one:
     keep hints whose path still resolves to a non-empty object. *)
  let rec resolve value = function
    | [] -> Some value
    | `Key key :: rest -> (
        match Json.member key value with
        | Some v -> resolve v rest
        | None -> None)
    | `Index i :: rest -> (
        match value with
        | Json.Array items -> (
            match List.nth_opt items i with
            | Some v -> resolve v rest
            | None -> None)
        | _ -> None)
  in
  let hints =
    List.filter
      (fun hint ->
        match resolve value hint.path with
        | Some (Json.Object (_ :: _)) -> true
        | _ -> false)
      hints
  in
  if not (schema_deserialize_ok value) then Error unsupported_schema_error
  else
    let schema =
      {
        (schema_of_json value) with
        Spec.code_mode_hints =
          List.map
            (fun hint ->
              {
                Spec.hint_path = hint_pointer hint;
                hint_inferred_type = hint.inferred_type;
                hint_minimum = hint.minimum;
                hint_maximum = hint.maximum;
              })
            hints;
      }
    in
    match validate_tool_input_schema input_schema schema (Some budget) with
    | Ok schema -> Ok (schema, hints)
    | Error e -> Error e

let parse_external_tool_input_schema ?max_bytes input_schema =
  match parse_external_tool_input_schema_result ?max_bytes input_schema with
  | Ok (schema, _hints) -> schema
  | Error _ -> schema_of_json input_schema

let parse_tool_input_schema_without_compaction_result input_schema =
  let value, _hints = prepare_tool_input_schema input_schema in
  if not (schema_deserialize_ok value) then Error unsupported_schema_error
  else validate_tool_input_schema input_schema (schema_of_json value) None

let parse_tool_input_schema_without_compaction input_schema =
  match parse_tool_input_schema_without_compaction_result input_schema with
  | Ok schema -> schema
  | Error _ -> schema_of_json input_schema

(* parse_catalog_tool_parameters: no normalization/compaction;
   consumers own fallback. *)
let parse_catalog_tool_parameters parameters =
  match Json.of_string parameters with
  | Error _ -> Error "schema is not valid JSON"
  | Ok value ->
      if Json.member "type" value <> Some (Json.String "object") then
        Error "schema must declare an object type"
      else if not (schema_deserialize_ok value) then
        Error "schema uses unsupported JSON Schema structures"
      else Ok (schema_of_json value)
