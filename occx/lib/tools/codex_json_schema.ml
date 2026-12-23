(* External tool input-schema parsing/sanitizing.
   Upstream: codex-rs/tools/src/json_schema.rs (parse_tool_input_schema,
   parse_external_tool_input_schema, sanitize_json_schema,
   has_encrypted_arguments), json_schema/compaction.rs
   (DEFAULT_COMPACT_TOOL_SCHEMA_BYTES = 5_000, depth 3),
   json_schema/traversal.rs.
   ococ reuse: lib/tool_schema_projection.ml projects opencode
   schemas for its own wire shape; the codex sanitize rules
   (composition handling, definition pruning, compaction passes)
   differ, so this transcribes the codex surface. STUB: full
   compaction pass ordering and unreachable-definition pruning
   are approximated (description stripping + deep-object collapse
   only); see COVERAGE.md. *)

module Json = Codex_json
module Spec = Codex_tool_spec

let default_compact_tool_schema_bytes = 5_000
let max_compact_tool_schema_depth = 3

let primitive_of_string = function
  | "string" -> Some Spec.TString
  | "number" -> Some Spec.TNumber
  | "boolean" -> Some Spec.TBoolean
  | "integer" -> Some Spec.TInteger
  | "object" -> Some Spec.TObject
  | "array" -> Some Spec.TArray
  | "null" -> Some Spec.TNull
  | _ -> None

let rec schema_of_json (value : Json.t) : Spec.json_schema =
  match value with
  | Json.Object fields ->
      let member name = List.assoc_opt name fields in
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
            (match prims with
             | [] -> None
             | [ p ] -> Some (Spec.Single p)
             | ps -> Some (Spec.Multiple ps))
        | _ -> None
      in
      let properties =
        match member "properties" with
        | Some (Json.Object props) ->
            Some
              (Spec.sort_properties
                 (List.map (fun (k, v) -> (k, schema_of_json v)) props))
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
        properties;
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
      }
  | _ -> Spec.empty_schema

(* has_encrypted_arguments: any nested schema node (properties,
   items, composition) carrying "encrypted": true. *)
let rec has_encrypted_arguments (value : Json.t) =
  match value with
  | Json.Object fields ->
      (match List.assoc_opt "encrypted" fields with
       | Some (Json.Bool true) -> true
       | _ -> List.exists (fun (_, v) -> has_encrypted_arguments v) fields)
  | Json.Array items -> List.exists has_encrypted_arguments items
  | _ -> false

(* Compaction (compaction.rs): when the serialized schema exceeds
   the byte budget, strip descriptions first, then collapse
   objects deeper than MAX_COMPACT_TOOL_SCHEMA_DEPTH. *)
let rec strip_descriptions (value : Json.t) : Json.t =
  match value with
  | Json.Object fields ->
      Json.Object
        (List.filter_map
           (fun (k, v) ->
             if k = "description" then None
             else Some (k, strip_descriptions v))
           fields)
  | Json.Array items -> Json.Array (List.map strip_descriptions items)
  | other -> other

let rec collapse_deep depth (value : Json.t) : Json.t =
  match value with
  | Json.Object fields ->
      if depth > max_compact_tool_schema_depth then
        Json.Object [ ("type", Json.String "object") ]
      else
        Json.Object
          (List.map (fun (k, v) -> (k, collapse_deep (depth + 1) v)) fields)
  | Json.Array items -> Json.Array (List.map (collapse_deep depth) items)
  | other -> other

let compact_large_tool_schema ?(max_bytes = default_compact_tool_schema_bytes)
    value =
  if String.length (Json.to_string value) <= max_bytes then value
  else
    let stripped = strip_descriptions value in
    if String.length (Json.to_string stripped) <= max_bytes then stripped
    else collapse_deep 0 stripped

let parse_tool_input_schema value = schema_of_json value

let parse_external_tool_input_schema ?max_bytes value =
  let value =
    match max_bytes with
    | Some max_bytes -> compact_large_tool_schema ~max_bytes value
    | None -> compact_large_tool_schema value
  in
  schema_of_json value

let parse_tool_input_schema_without_compaction value = schema_of_json value

(* parse_catalog_tool_parameters: parameters arrive as a JSON
   string in catalog tool messages. *)
let parse_catalog_tool_parameters parameters =
  match Json.of_string parameters with
  | Ok value -> Ok (schema_of_json value)
  | Error _ -> Error "invalid catalog tool parameters"
