(* Schema generation driver (T8 appserver, differential fix
   round 2): the executable body behind
   `app-server generate-json-schema --out DIR [--experimental]`
   and `app-server generate-ts --out DIR [--experimental]`,
   which the binary still stubs ("execution not yet
   implemented").  Earlier rounds transcribed the export
   pipeline as plans/folds
   (codex_appserver_schema_generation_goldens); this module
   walks the descriptor tables
   (codex_params_table / codex_responses_table, extracted from
   upstream 52baeae app-server-protocol) and writes the tree.

   Upstream (openai/codex 52baeae):
   - app-server-protocol/src/export.rs generate_json /
     generate_ts_with_options: envelope schemas first
     (RequestId, JSONRPCMessage, JSONRPCRequest,
     JSONRPCNotification, JSONRPCResponse, JSONRPCError,
     JSONRPCErrorError, ClientRequest, ServerRequest,
     ClientNotification, ServerNotification), then v2 payload
     schemas under out/v2/, v1 allowlist under out/v1/
     (InitializeParams, InitializeResponse), bundle
     codex_app_server_protocol.schemas.json and flat-v2
     codex_app_server_protocol.v2.schemas.json; pretty JSON
     with all objects sorted, no trailing newline.
   - TS: one .ts per type with the GENERATED CODE header,
     index.ts re-exporting every module.

   Fidelity note (fix round 5): doc-comment descriptions are
   transcribed in codex_appserver_schema_descriptions_* and
   notification payload fields in
   codex_appserver_schema_notification_payloads; schemars
   format/minimum/default/additionalProperties/title rules are
   applied in this driver.  Remaining byte residuals
   (custom JsonSchema impls, bundle assembly, TS set) are
   registered in COVERAGE.md.

   Integrator wiring (root-owned, bin/main): dispatch
   app-server generate-json-schema / generate-ts to
   [generate_json_schema] / [generate_ts] with the parsed
   --out/--experimental, print nothing on success, exit 0;
   on Error print "Error: {message}" to stderr, exit 1. *)

module J = Codex_json
module Params_table = Codex_params_table
module Responses_table = Codex_responses_table
module Methods = Codex_methods
module Goldens = Codex_appserver_schema_generation_goldens

let schema_uri = "http://json-schema.org/draft-07/schema#"
let bundle_file_name = "codex_app_server_protocol.schemas.json"
let flat_v2_bundle_file_name = "codex_app_server_protocol.v2.schemas.json"

(* ---------- filesystem helpers ---------- *)

let rec ensure_dir path =
  if path = "" || path = "." then ()
  else if Sys.file_exists path then ()
  else begin
    ensure_dir (Filename.dirname path);
    Unix.mkdir path 0o755
  end

let write_file path contents =
  ensure_dir (Filename.dirname path);
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

(* pretty JSON: sorted objects, 2-space indent (serde_json
   to_string_pretty), no trailing newline *)
(* schemars canonical form (fix round 6): required arrays are
   BTreeSets (always sorted) and empty properties objects are
   omitted; normalize at print time so every emitter agrees *)
let rec canonicalize_schema = function
  | J.Object fields ->
      J.Object
        (List.filter_map
           (fun (key, value) ->
             match (key, value) with
             | "properties", J.Object [] -> None
             | "required", J.Array [] -> None
             | "required", J.Array items ->
                 let wires =
                   List.filter_map
                     (function J.String wire -> Some wire | _ -> None)
                     items
                 in
                 if List.length wires = List.length items then
                   Some
                     ( key,
                       J.Array
                         (List.map
                            (fun wire -> J.String wire)
                            (List.sort_uniq String.compare wires)) )
                 else Some (key, canonicalize_schema value)
             | _ -> Some (key, canonicalize_schema value))
           fields)
  | J.Array items -> J.Array (List.map canonicalize_schema items)
  | other -> other

let pretty_json value =
  let value =
    Goldens.Json_generation.sort_all_objects
      (canonicalize_schema value)
  in
  let buf = Buffer.create 1024 in
  let indent n = String.make (n * 2) ' ' in
  let rec emit depth = function
    | J.Object [] -> Buffer.add_string buf "{}"
    | J.Object fields ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (k, v) ->
            Buffer.add_string buf (indent (depth + 1));
            Buffer.add_string buf (J.to_string (J.String k));
            Buffer.add_string buf ": ";
            emit (depth + 1) v;
            if i < List.length fields - 1 then
              Buffer.add_char buf ',';
            Buffer.add_char buf '\n')
          fields;
        Buffer.add_string buf (indent depth ^ "}")
    | J.Array [] -> Buffer.add_string buf "[]"
    | J.Array items ->
        Buffer.add_string buf "[\n";
        List.iteri
          (fun i v ->
            Buffer.add_string buf (indent (depth + 1));
            emit (depth + 1) v;
            if i < List.length items - 1 then Buffer.add_char buf ',';
            Buffer.add_char buf '\n')
          items;
        Buffer.add_string buf (indent depth ^ "]")
    | other -> Buffer.add_string buf (J.to_string other)
  in
  emit 0 value;
  Buffer.contents buf

(* ---------- type-name plumbing ---------- *)

(* "v2::ThreadStartParams" -> ("v2", "ThreadStartParams");
   "ThreadStartParams" -> ("", name) *)
let split_qualified name =
  match String.index_opt name ':' with
  | Some i
    when i + 1 < String.length name && name.[i + 1] = ':' ->
      ( String.sub name 0 i,
        String.sub name (i + 2) (String.length name - i - 2) )
  | _ -> ("", name)

let bare_name name = snd (split_qualified name)

(* responses-table keys are "file::Name"; params-table names are
   bare.  Index both by bare name, responses first (serialize
   side is what schema generation observes). *)
let responses_by_name : (string, Responses_table.type_def) Hashtbl.t =
  let table = Hashtbl.create 1024 in
  List.iter
    (fun def ->
      Hashtbl.replace table (Responses_table.def_name def) def)
    Responses_table.type_defs;
  (* closure descriptors fill gaps only; table entries win *)
  List.iter
    (fun def ->
      let name = Responses_table.def_name def in
      if not (Hashtbl.mem table name) then Hashtbl.add table name def)
    Codex_appserver_schema_closure_types.type_defs;
  (match Hashtbl.find_opt table "FunctionCallOutputPayload" with
  | Some def -> Hashtbl.replace table "FunctionCallOutputBody" def
  | None -> ());
  table

let params_by_name : (string, Params_table.type_def) Hashtbl.t =
  let table = Hashtbl.create 1024 in
  List.iter
    (fun def ->
      Hashtbl.replace table (Params_table.def_name def) def)
    Params_table.registry;
  table

(* ---------- JSON schema from descriptors ---------- *)

module Annotations = Codex_appserver_schema_annotations

let description_of = Annotations.description_of
let annotate = Annotations.annotate
let int_schema = Annotations.int_schema
let float_schema = Annotations.float_schema

let rec schema_of_responses_ty (ty : Responses_table.ty) : J.t =
  let open Responses_table in
  match ty with
  | T_string -> J.Object [ ("type", J.String "string") ]
  | T_custom name when Annotations.is_custom_ref name ->
      J.Object
        [ ("$ref", J.String ("#/definitions/" ^ name)) ]
  | T_custom _ -> J.Object [ ("type", J.String "string") ]
  | T_bool -> J.Object [ ("type", J.String "boolean") ]
  | T_int kind -> int_schema kind
  | T_float kind -> float_schema kind
  | T_unit -> J.Object [ ("type", J.String "null") ]
  | T_any | T_param _ -> J.Bool true
  | T_map_any ->
      J.Object
        [
          ("additionalProperties", J.Bool true);
          ("type", J.String "object");
        ]
  | T_number ->
      J.Object
        [ ("format", J.String "double"); ("type", J.String "number") ]
  | T_option (T_option inner) -> schema_of_responses_ty (T_option inner)
  | T_option inner -> (
      match schema_of_responses_ty inner with
      | J.Bool true -> J.Bool true
      | J.Object fields -> (
          match List.assoc_opt "type" fields with
          | Some (J.String simple) ->
              J.Object
                (List.map
                   (fun (key, value) ->
                     if key = "type" then
                       ( key,
                         J.Array
                           [ J.String simple; J.String "null" ] )
                     else (key, value))
                   fields)
          | _ ->
              J.Object
                [
                  ( "anyOf",
                    J.Array
                      [
                        J.Object fields;
                        J.Object [ ("type", J.String "null") ];
                      ] );
                ])
      | other ->
          J.Object
            [
              ( "anyOf",
                J.Array
                  [ other; J.Object [ ("type", J.String "null") ] ] );
            ])
  | T_vec inner | T_set inner ->
      J.Object
        [
          ("items", schema_of_responses_ty inner);
          ("type", J.String "array");
        ]
  | T_map (_, value) ->
      J.Object
        [
          ("additionalProperties", schema_of_responses_ty value);
          ("type", J.String "object");
        ]
  | T_tuple items ->
      J.Object
        [
          ( "items",
            J.Array (List.map schema_of_responses_ty items) );
          ("type", J.String "array");
        ]
  | T_array (inner, _) ->
      J.Object
        [
          ("items", schema_of_responses_ty inner);
          ("type", J.String "array");
        ]
  | T_named key when bare_name key = "ExecPolicyAmendment" ->
      (* #[serde(transparent)] wrapper over Vec<String> *)
      J.Object
        [
          ("items", J.Object [ ("type", J.String "string") ]);
          ("type", J.String "array");
        ]
  | T_named key ->
      J.Object
        [
          ( "$ref",
            J.String
              ("#/definitions/"
              ^
              if bare_name key = "FunctionCallOutputPayload" then
                "FunctionCallOutputBody"
              else bare_name key) );
        ]
  | T_app (key, _) ->
      J.Object
        [ ("$ref", J.String ("#/definitions/" ^ bare_name key)) ]

let rec schema_of_params_ty (ty : Params_table.ty) : J.t =
  let open Params_table in
  match ty with
  | T_string -> J.Object [ ("type", J.String "string") ]
  | T_custom name when Annotations.is_custom_ref name ->
      J.Object
        [ ("$ref", J.String ("#/definitions/" ^ name)) ]
  | T_custom _ -> J.Object [ ("type", J.String "string") ]
  | T_bool -> J.Object [ ("type", J.String "boolean") ]
  | T_int kind -> int_schema kind
  | T_float kind -> float_schema kind
  | T_unit -> J.Object [ ("type", J.String "null") ]
  | T_any -> J.Bool true
  | T_map_any ->
      J.Object
        [
          ("additionalProperties", J.Bool true);
          ("type", J.String "object");
        ]
  | T_number ->
      J.Object
        [ ("format", J.String "double"); ("type", J.String "number") ]
  | T_option (T_option inner) -> schema_of_params_ty (T_option inner)
  | T_option inner -> (
      match schema_of_params_ty inner with
      | J.Bool true -> J.Bool true
      | J.Object fields -> (
          match List.assoc_opt "type" fields with
          | Some (J.String simple) ->
              J.Object
                (List.map
                   (fun (key, value) ->
                     if key = "type" then
                       ( key,
                         J.Array
                           [ J.String simple; J.String "null" ] )
                     else (key, value))
                   fields)
          | _ ->
              J.Object
                [
                  ( "anyOf",
                    J.Array
                      [
                        J.Object fields;
                        J.Object [ ("type", J.String "null") ];
                      ] );
                ])
      | other ->
          J.Object
            [
              ( "anyOf",
                J.Array
                  [ other; J.Object [ ("type", J.String "null") ] ] );
            ])
  | T_vec inner | T_set inner ->
      J.Object
        [
          ("items", schema_of_params_ty inner);
          ("type", J.String "array");
        ]
  | T_map (_, value) ->
      J.Object
        [
          ("additionalProperties", schema_of_params_ty value);
          ("type", J.String "object");
        ]
  | T_tuple items ->
      J.Object
        [
          ("items", J.Array (List.map schema_of_params_ty items));
          ("type", J.String "array");
        ]
  | T_array (inner, _) ->
      J.Object
        [
          ("items", schema_of_params_ty inner);
          ("type", J.String "array");
        ]
  | T_named name when bare_name name = "ExecPolicyAmendment" ->
      J.Object
        [
          ("items", J.Object [ ("type", J.String "string") ]);
          ("type", J.String "array");
        ]
  | T_named name ->
      J.Object
        [
          ( "$ref",
            J.String
              ("#/definitions/"
              ^
              (* #[schemars(with = "FunctionCallOutputBody")] *)
              if bare_name name = "FunctionCallOutputPayload" then
                "FunctionCallOutputBody"
              else bare_name name) );
        ]

(* collect $ref target names reachable from a schema *)
let rec collect_refs acc = function
  | J.Object fields ->
      List.fold_left
        (fun acc (k, v) ->
          match (k, v) with
          | "$ref", J.String reference ->
              let prefix = "#/definitions/" in
              if
                String.length reference > String.length prefix
                && String.sub reference 0 (String.length prefix)
                   = prefix
              then
                String.sub reference (String.length prefix)
                  (String.length reference - String.length prefix)
                :: acc
              else acc
          | _ -> collect_refs acc v)
        acc fields
  | J.Array items -> List.fold_left collect_refs acc items
  | _ -> acc

(* serde #[serde(default)] value as schemars emits it, where
   determinable from the type alone; named default functions
   stay unannotated (registered residual) *)
let default_of_responses_ty (ty : Responses_table.ty) =
  let open Responses_table in
  match ty with
  | T_option _ -> Some J.Null
  | T_vec _ | T_set _ -> Some (J.Array [])
  | T_bool -> Some (J.Bool false)
  | T_int _ -> Some (J.Number "0")
  | T_float _ -> Some (J.Number "0.0")
  | T_string | T_custom _ -> Some (J.String "")
  | T_map _ | T_map_any -> Some (J.Object [])
  | _ -> None

let default_of_params_ty (ty : Params_table.ty) =
  let open Params_table in
  match ty with
  | T_option _ -> Some J.Null
  | T_vec _ | T_set _ -> Some (J.Array [])
  | T_bool -> Some (J.Bool false)
  | T_int _ -> Some (J.Number "0")
  | T_float _ -> Some (J.Number "0.0")
  | T_string | T_custom _ -> Some (J.String "")
  | T_map _ | T_map_any -> Some (J.Object [])
  | _ -> None

(* #[serde(default)] on a named enum: schemars serializes the
   enum's Default variant (#[default]) as the default value *)
let enum_default_wire name =
  let bare = bare_name name in
  let from_responses =
    match Hashtbl.find_opt responses_by_name bare with
    | Some (Responses_table.Enum_def d) ->
        List.find_map
          (fun (v : Responses_table.variant) ->
            if v.v_default then Some v.v_wire else None)
          d.variants
    | _ -> None
  in
  match from_responses with
  | Some _ as found -> found
  | None -> (
      match Hashtbl.find_opt params_by_name bare with
      | Some (Params_table.Enum_def d) ->
          List.find_map
            (fun (v : Params_table.variant) ->
              if v.v_default then Some v.v_wire else None)
            d.variants
      | _ -> None)

(* named default functions whose value schemars serializes,
   transcribed from upstream (shared.rs / openai_models.rs) *)
let named_default_value = function
  | "default_enabled" -> Some (J.Bool true)
  | "default_hook_source" -> Some (J.String "unknown")
  | "default_input_modalities" ->
      Some (J.Array [ J.String "text"; J.String "image" ])
  | _ -> None

(* #[schemars(required)] on Option fields (nullable_string_schema
   companions): required in JSON schema despite Option type;
   extracted from app-server-protocol v2/{account,mcp,project,
   thread,thread_data}.rs *)
let schemars_required_fields title =
  match title with
  | "ThreadProjectUpdatedNotification" -> [ "projectId" ]
  | "ThreadSectionMoveParams" | "ThreadSectionChangedNotification" ->
      [ "sectionId" ]
  | "Thread" -> [ "projectId" ]
  | "McpResourceReadTarget" -> [ "linkId" ]
  | "ChatgptAccount" -> [ "email" ]
  | _ -> []

let struct_schema ?(additional_properties = false) ?description
    ~title fields required =
  let required = required @ schemars_required_fields title in
  J.Object
    ([
       ("$schema", J.String schema_uri);
       ("properties", J.Object fields);
       ("title", J.String title);
       ("type", J.String "object");
     ]
    @ (if additional_properties then
         [ ("additionalProperties", J.Bool false) ]
       else [])
    @ (match description with
       | Some text -> [ ("description", J.String text) ]
       | None -> [])
    @
    if required = [] then []
    else
      [
        ( "required",
          J.Array (List.map (fun r -> J.String r) required) );
      ])

(* schemars groups unit variants of a mixed enum into one
   {enum: [...], type: string} arm (no title) emitted first,
   before the struct/tuple arms (MultiAgentMode: Custom is
   declared first upstream, the unit group still leads) *)
let group_unit_arms arms =
  let unit_wire = function
    | J.Object fields -> (
        match
          ( List.assoc_opt "enum" fields,
            List.assoc_opt "type" fields,
            List.assoc_opt "properties" fields,
            List.assoc_opt "description" fields,
            List.assoc_opt "title" fields )
        with
        | ( Some (J.Array [ J.String wire ]),
            Some (J.String "string"),
            None,
            None,
            None ) ->
            Some wire
        | _ -> None)
    | _ -> None
  in
  let wires = List.filter_map unit_wire arms in
  if List.length wires < 2 then arms
  else
    J.Object
      [
        ("enum", J.Array (List.map (fun w -> J.String w) wires));
        ("type", J.String "string");
      ]
    :: List.filter (fun arm -> unit_wire arm = None) arms

let capitalize_first text =
  if text = "" then text
  else
    String.make 1 (Char.uppercase_ascii text.[0])
    ^ String.sub text 1 (String.length text - 1)

(* schemars arm title: Variant + Type; tag property title adds
   the capitalized tag name *)
let arm_title type_name variant =
  (* LoginAccountParams/LoginAccountResponse arms are titled
     ApiKeyv2::LoginAccountParams in the oracle bundle: the
     schemars title keeps the v2 module qualifier for these
     two enums only (fix round 12 schema diff) *)
  if
    type_name = "LoginAccountParams"
    || type_name = "LoginAccountResponse"
  then variant ^ "v2::" ^ type_name
  else variant ^ type_name

(* schemars titles internally-tagged arms only for tag="type";
   other tags (kind/mode) are titled by export.rs
   annotate_schema where derivable *)
let internal_arm_title type_name variant tag =
  if tag = "type" then
    [ ("title", J.String (arm_title type_name variant)) ]
  else []

let tag_title type_name variant tag =
  arm_title type_name variant ^ capitalize_first tag

let with_type_description name schema =
  annotate ?description:(description_of name) schema

(* field schema with schemars annotation rules (fix round 6):
   skip_serializing_if suppresses the default; #[serde(default)]
   on a named enum serializes its #[default] variant *)
(* generic parameter substitution from type_defaults
   (Turn<Item = ThreadItem>.items, ThreadItem<Payload>) *)
let rec subst_responses_ty env (ty : Responses_table.ty) :
    Responses_table.ty =
  let open Responses_table in
  match ty with
  | T_param param -> (
      match List.assoc_opt param env with
      | Some (Some default) -> default
      | _ -> ty)
  | T_option inner -> T_option (subst_responses_ty env inner)
  | T_vec inner -> T_vec (subst_responses_ty env inner)
  | T_set inner -> T_set (subst_responses_ty env inner)
  | T_map (key, value) ->
      T_map (subst_responses_ty env key, subst_responses_ty env value)
  | T_tuple items -> T_tuple (List.map (subst_responses_ty env) items)
  | T_array (inner, n) -> T_array (subst_responses_ty env inner, n)
  | T_app (name, args) ->
      T_app (name, List.map (subst_responses_ty env) args)
  | other -> other

(* #[serde(default)] fields the closure descriptor extraction
   recorded as Optional_implicit/Required (ThreadItemPayload
   arms in item.rs carry plain #[serde(default)], no
   skip_serializing_if): schemars emits the default value and
   does not require them *)
let responses_default_fields =
  [
    "ThreadItemPayload::AgentMessage.phase";
    "ThreadItemPayload::AgentMessage.memory_citation";
    "ThreadItemPayload::AgentMessage.delivery";
    "ThreadItemPayload::AgentMessage.questions";
    "ThreadItemPayload::Reasoning.summary";
    "ThreadItemPayload::Reasoning.content";
    "ThreadItemPayload::CommandExecution.plugin_id";
    "ThreadItemPayload::CommandExecution.script_path";
    "ThreadItemPayload::CommandExecution.source";
  ]

let responses_field_key type_name variant_name rust_name =
  match variant_name with
  | Some variant -> type_name ^ "::" ^ variant ^ "." ^ rust_name
  | None -> type_name ^ "." ^ rust_name

let responses_field_schema ?(env = []) type_name variant_name
    (f : Responses_table.field) =
  let open Responses_table in
  let key = responses_field_key type_name variant_name f.rust_name in
  let default =
    if
      f.skip_serializing_if <> None
      || Codex_appserver_schema_skip_fields.mem key
      || List.mem f.wire_name (schemars_required_fields type_name)
      || (match f.ty with T_option (T_option _) -> true | _ -> false)
    then None
    else
      match f.requirement with
      | Default "" -> (
          match default_of_responses_ty f.ty with
          | Some _ as value -> value
          | None -> (
              match f.ty with
              | T_named name | T_app (name, _) ->
                  Option.map
                    (fun wire -> J.String wire)
                    (enum_default_wire name)
              | _ -> None))
      | Default fn -> named_default_value fn
      | _ when List.mem key responses_default_fields -> (
          match default_of_responses_ty f.ty with
          | Some _ as value -> value
          | None -> (
              match f.ty with
              | T_named name | T_app (name, _) ->
                  Option.map
                    (fun wire -> J.String wire)
                    (enum_default_wire name)
              | _ -> None))
      | _ -> None
  in
  annotate ?description:(description_of key) ?default
    (schema_of_responses_ty (subst_responses_ty env f.ty))

let params_field_schema type_name variant_name
    (f : Params_table.field) =
  let open Params_table in
  let key =
    match variant_name with
    | Some variant -> type_name ^ "::" ^ variant ^ "." ^ f.rust_name
    | None -> type_name ^ "." ^ f.rust_name
  in
  let default =
    if
      Codex_appserver_schema_skip_fields.mem key
      || (match f.ty with T_option (T_option _) -> true | _ -> false)
    then None
    else
      match f.requirement with
      | Default "" -> (
          match default_of_params_ty f.ty with
          | Some _ as value -> value
          | None -> (
              match f.ty with
              | T_named name ->
                  Option.map
                    (fun wire -> J.String wire)
                    (enum_default_wire name)
              | _ -> None))
      | Default fn -> named_default_value fn
      | _ -> None
  in
  let schema = schema_of_params_ty f.ty in
  (* protocol WebSearchAction carries
     #[schemars(rename = "ResponsesApiWebSearchAction")]; the
     bare WebSearchAction definition is the ext/items camelCase
     twin used by ThreadItem *)
  let schema =
    if key = "ResponseItem::WebSearchCall.action" then
      let rec rewrite = function
        | J.Object fields ->
            J.Object
              (List.map
                 (fun (k, v) ->
                   match (k, v) with
                   | "$ref", J.String "#/definitions/WebSearchAction"
                     ->
                       ( k,
                         J.String
                           "#/definitions/ResponsesApiWebSearchAction"
                       )
                   | _ -> (k, rewrite v))
                 fields)
        | J.Array items -> J.Array (List.map rewrite items)
        | other -> other
      in
      rewrite schema
    else schema
  in
  annotate ?description:(description_of key) ?default schema

(* unit-variant arm: described variants stand alone, plain
   variants group into one enum arm (group_unit_arms) *)
let unit_arm type_name variant_rust wire =
  match description_of (type_name ^ "::" ^ variant_rust) with
  | Some text ->
      J.Object
        [
          ("description", J.String text);
          ("enum", J.Array [ J.String wire ]);
          ("type", J.String "string");
        ]
  | None ->
      J.Object
        [
          ("enum", J.Array [ J.String wire ]);
          ("type", J.String "string");
        ]

(* retitle enum arms from payload type to flattened type *)
let retitle_arms ~from_suffix ~to_suffix schema =
  let rec go = function
    | J.Object fields ->
        J.Object
          (List.map
             (fun (k, v) ->
               match (k, v) with
               | "title", J.String title ->
                   (* replace the payload type name wherever it
                      sits in the title: arm titles end with it,
                      tag titles carry it before the tag name
                      (UserMessageThreadItemPayloadType) *)
                   let title =
                     let flen = String.length from_suffix in
                     let tlen = String.length title in
                     let rec find i =
                       if i + flen > tlen then None
                       else if String.sub title i flen = from_suffix
                       then Some i
                       else find (i + 1)
                     in
                     match find 0 with
                     | Some i ->
                         String.sub title 0 i ^ to_suffix
                         ^ String.sub title (i + flen)
                             (tlen - i - flen)
                     | None -> title
                   in
                   (k, J.String title)
               | _ -> (k, go v))
             fields)
    | J.Array items -> J.Array (List.map go items)
    | other -> other
  in
  go schema

(* internally-tagged arm tag property: title only for
   tag="type" (schemars); other tags stay untitled here and
   export.rs annotate_schema may title the arm later *)
let tag_property type_name variant tag wire =
  ( tag,
    J.Object
      ([ ("enum", J.Array [ J.String wire ]) ]
      @ (if tag = "type" then
           [ ("title", J.String (tag_title type_name variant tag)) ]
         else [])
      @ [ ("type", J.String "string") ]) )

(* merge a #[serde(flatten)] field schema into an enum arm:
   untagged payload anyOf/oneOf rides alongside properties,
   struct payload properties/required merge in *)
let merge_flatten_into_arm arm flat =
  match (arm, flat) with
  | J.Object arm_fields, J.Object flat_fields -> (
      let arm_properties =
        match List.assoc_opt "properties" arm_fields with
        | Some (J.Object props) -> props
        | _ -> []
      in
      let arm_required =
        match List.assoc_opt "required" arm_fields with
        | Some (J.Array items) -> items
        | _ -> []
      in
      let flat_additional =
        List.assoc_opt "additionalProperties" flat_fields
      in
      let additional_fields =
        match flat_additional with
        | Some value -> [ ("additionalProperties", value) ]
        | None -> []
      in
      let rest =
        List.filter
          (fun (k, _) ->
            k <> "properties" && k <> "required"
            && (flat_additional = None
               || k <> "additionalProperties"))
          arm_fields
      in
      match
        ( List.assoc_opt "anyOf" flat_fields,
          List.assoc_opt "oneOf" flat_fields,
          List.assoc_opt "properties" flat_fields )
      with
      | Some any_of, _, _ ->
          J.Object
            (rest @ additional_fields
            @ [ ("anyOf", any_of) ]
            @ [ ("properties", J.Object arm_properties) ]
            @ [ ("required", J.Array arm_required) ])
      | None, Some one_of, _ ->
          J.Object
            (rest @ additional_fields
            @ [ ("oneOf", one_of) ]
            @ [ ("properties", J.Object arm_properties) ]
            @ [ ("required", J.Array arm_required) ])
      | None, None, Some (J.Object flat_properties) ->
          let flat_required =
            match List.assoc_opt "required" flat_fields with
            | Some (J.Array items) -> items
            | _ -> []
          in
          J.Object
            (rest @ additional_fields
            @ [
                ( "properties",
                  J.Object (arm_properties @ flat_properties) );
              ]
            @
            if arm_required @ flat_required = [] then []
            else
              [ ("required", J.Array (arm_required @ flat_required)) ])
      | _ -> (
          match flat_additional with
          | Some value ->
              J.Object
                (List.filter
                   (fun (k, _) -> k <> "additionalProperties")
                   arm_fields
                @ [ ("additionalProperties", value) ])
          | None -> arm))
  | _ -> arm

(* internally-tagged tuple variant (serde tag + newtype struct
   payload, e.g. DynamicToolSpec::Function(DynamicToolFunctionSpec),
   LocalShellAction::Exec, ThreadItemPayload::Sleep(SleepItem)):
   schemars inlines the payload struct fields beside the tag
   property instead of an externally-tagged {wire: {$ref}} arm;
   the payload definition then leaves the closure unless another
   surface references it by name *)
let internal_tuple_arm ~type_name ~variant ~tag ~wire ~deny_unknown
    payload =
  let base =
    J.Object
      ((if deny_unknown then
          [ ("additionalProperties", J.Bool false) ]
        else [])
      @ [
          ( "properties",
            J.Object [ tag_property type_name variant tag wire ] );
          ("required", J.Array [ J.String tag ]);
        ]
      @ internal_arm_title type_name variant tag
      @ [ ("type", J.String "object") ])
  in
  merge_flatten_into_arm base payload

(* protocol-crate ImageReference/AudioReference flatten into
   ContentItem / FunctionCallOutputContentItem with snake_case
   wire names (image_url/audio_url/file_id); the descriptor
   tables resolve the bare name to the app-server v2 twin
   (url/fileId, correct for UserInput), so rename on the way
   into the protocol parents, arm titles included *)
let protocol_reference_flatten parent field_rust_name flat =
  if
    not
      (List.mem parent
         [ "ContentItem"; "FunctionCallOutputContentItem" ])
  then flat
  else
    let url_name, url_title =
      if field_rust_name = "audio" then ("audio_url", "AudioUrl")
      else ("image_url", "ImageUrl")
    in
    let rec go = function
      | J.Object fields ->
          J.Object
            (List.map
               (fun (key, value) ->
                 match (key, value) with
                 | "properties", J.Object props ->
                     ( key,
                       J.Object
                         (List.map
                            (fun (name, schema) ->
                              ( (match name with
                                | "url" -> url_name
                                | "fileId" -> "file_id"
                                | other -> other),
                                go schema ))
                            props) )
                 | "required", J.Array items ->
                     ( key,
                       J.Array
                         (List.map
                            (function
                              | J.String "url" -> J.String url_name
                              | J.String "fileId" ->
                                  J.String "file_id"
                              | other -> other)
                            items) )
                 | "title", J.String title ->
                     let title =
                       if
                         String.length title > 3
                         && String.sub title 0 3 = "Url"
                       then
                         url_title
                         ^ String.sub title 3
                             (String.length title - 3)
                       else title
                     in
                     (key, J.String title)
                 | _ -> (key, go value))
               fields)
      | J.Array items -> J.Array (List.map go items)
      | other -> other
    in
    go flat

let rec schema_of_responses_def (def : Responses_table.type_def) : J.t =
  let open Responses_table in
  match def with
  | Struct_def d ->
      let visible =
        List.filter (fun (f : field) -> not f.skip_serializing) d.fields
      in
      let flatten_fields, plain_fields =
        List.partition
          (fun (f : field) -> f.requirement = Flatten)
          visible
      in
      let env = List.combine d.type_params d.type_defaults in
      let fields =
        List.map
          (fun (f : field) ->
            (f.wire_name, responses_field_schema ~env d.name None f))
          plain_fields
      in
      let required =
        List.filter_map
          (fun (f : field) ->
            match f.requirement with
            | Required -> Some f.wire_name
            | _ -> None)
          plain_fields
      in
      let base =
        struct_schema ~additional_properties:d.deny_unknown
          ?description:(description_of d.name) ~title:d.name fields
          required
      in
      (* #[serde(flatten)] of an enum payload: schemars lifts
         the payload oneOf and merges the struct's own fields
         into every arm; flatten of a struct merges properties *)
      List.fold_left
        (fun acc (f : field) ->
          let flat_schema =
            match f.ty with
            | T_param param -> (
                match
                  List.find_map
                    (fun (p, default) ->
                      if p = param then default else None)
                    (List.combine d.type_params d.type_defaults)
                with
                | Some (T_named name) -> (
                    match
                      Hashtbl.find_opt responses_by_name
                        (bare_name name)
                    with
                    | Some payload_def ->
                        retitle_arms
                          ~from_suffix:
                            (Responses_table.def_name payload_def)
                          ~to_suffix:d.name
                          (schema_of_responses_def payload_def)
                    | None -> J.Object [])
                | _ -> J.Object [])
            | T_named name -> (
                match
                  Hashtbl.find_opt responses_by_name (bare_name name)
                with
                | Some payload_def -> schema_of_responses_def payload_def
                | None -> J.Object [])
            | ty -> schema_of_responses_ty ty
          in
          match (acc, flat_schema) with
          | J.Object acc_fields, J.Object flat_fields -> (
              match List.assoc_opt "oneOf" flat_fields with
              | Some (J.Array arms) ->
                  let own_properties =
                    match List.assoc_opt "properties" acc_fields with
                    | Some (J.Object props) -> props
                    | _ -> []
                  in
                  let own_required =
                    match List.assoc_opt "required" acc_fields with
                    | Some (J.Array items) -> items
                    | _ -> []
                  in
                  let merged_arms =
                    List.map
                      (fun arm ->
                        match arm with
                        | J.Object arm_fields ->
                            let arm_properties =
                              match
                                List.assoc_opt "properties" arm_fields
                              with
                              | Some (J.Object props) -> props
                              | _ -> []
                            in
                            let arm_required =
                              match
                                List.assoc_opt "required" arm_fields
                              with
                              | Some (J.Array items) -> items
                              | _ -> []
                            in
                            J.Object
                              (List.filter
                                 (fun (k, _) ->
                                   k <> "properties" && k <> "required")
                                 arm_fields
                              @ [
                                  ( "properties",
                                    J.Object
                                      (arm_properties @ own_properties)
                                  );
                                ]
                              @
                              if arm_required @ own_required = [] then
                                []
                              else
                                [
                                  ( "required",
                                    J.Array
                                      (arm_required @ own_required) );
                                ])
                        | other -> other)
                      arms
                  in
                  J.Object
                    (List.filter
                       (fun (k, _) ->
                         k <> "properties" && k <> "required"
                         && k <> "type")
                       acc_fields
                    @ [ ("oneOf", J.Array merged_arms) ])
              | _ -> (
                  let flat_additional =
                    List.assoc_opt "additionalProperties" flat_fields
                  in
                  let additional_fields =
                    match flat_additional with
                    | Some value ->
                        [ ("additionalProperties", value) ]
                    | None -> []
                  in
                  match List.assoc_opt "properties" flat_fields with
                  | Some (J.Object flat_properties) ->
                      let own_properties =
                        match List.assoc_opt "properties" acc_fields with
                        | Some (J.Object props) -> props
                        | _ -> []
                      in
                      J.Object
                        (List.filter
                           (fun (k, _) ->
                             k <> "properties"
                             && (flat_additional = None
                                || k <> "additionalProperties"))
                           acc_fields
                        @ additional_fields
                        @ [
                            ( "properties",
                              J.Object (flat_properties @ own_properties)
                            );
                          ])
                  | _ -> (
                      match flat_additional with
                      | Some value ->
                          J.Object
                            (List.filter
                               (fun (k, _) ->
                                 k <> "additionalProperties")
                               acc_fields
                            @ [ ("additionalProperties", value) ])
                      | None -> acc)))
          | _ -> acc)
        base flatten_fields
  | Enum_def d ->
      let variants =
        List.filter
          (fun (v : variant) -> not v.v_skip_serializing)
          d.variants
      in
      let unit_variants, other_variants =
        List.partition (fun (v : variant) -> v.v_kind = V_unit) variants
      in
      let any_described =
        List.exists
          (fun (v : variant) ->
            description_of (d.name ^ "::" ^ v.v_rust) <> None)
          unit_variants
      in
      if other_variants = [] && not any_described then
        with_type_description d.name
          (J.Object
             [
               ("$schema", J.String schema_uri);
               ( "enum",
                 J.Array
                   (List.map
                      (fun (v : variant) -> J.String v.v_wire)
                      unit_variants
                   @
                   (* ApprovalsReviewer custom JsonSchema /
                      #[ts(type)] include the legacy alias
                      (fix round 12); ordinary serde aliases
                      stay out of schemars enums *)
                   if d.name = "ApprovalsReviewer" then
                     [ J.String "guardian_subagent" ]
                   else []) );
               ("title", J.String d.name);
               ("type", J.String "string");
             ])
      else
        let arms =
          List.map
            (fun (v : variant) ->
              match (d.tagging, v.v_kind) with
              | Internal tag, V_struct fields ->
                  let visible =
                    List.filter
                      (fun (f : field) -> not f.skip_serializing)
                      fields
                  in
                  let flatten_fields, plain_fields =
                    List.partition
                      (fun (f : field) -> f.requirement = Flatten)
                      visible
                  in
                  let properties =
                    tag_property d.name v.v_rust tag v.v_wire
                    :: List.map
                         (fun (f : field) ->
                           ( f.wire_name,
                             responses_field_schema d.name
                               (Some v.v_rust) f ))
                         plain_fields
                  in
                  let arm =
                    annotate
                      ?description:
                        (description_of (d.name ^ "::" ^ v.v_rust))
                      (J.Object
                         ([ ("properties", J.Object properties) ]
                         @ [
                             ( "required",
                               J.Array
                                 (J.String tag
                                 :: List.filter_map
                                      (fun (f : field) ->
                                        match f.requirement with
                                        | Required
                                          when not
                                                 (List.mem
                                                    (responses_field_key
                                                       d.name
                                                       (Some v.v_rust)
                                                       f.rust_name)
                                                    responses_default_fields)
                                          ->
                                            Some (J.String f.wire_name)
                                        | _ -> None)
                                      plain_fields) );
                           ]
                         @ internal_arm_title d.name v.v_rust tag
                         @ [ ("type", J.String "object") ]))
                  in
                  List.fold_left
                    (fun acc (f : field) ->
                      let flat =
                        match f.ty with
                        | T_named name -> (
                            match
                              Hashtbl.find_opt responses_by_name
                                (bare_name name)
                            with
                            | Some payload_def ->
                                schema_of_responses_def payload_def
                            | None -> J.Object [])
                        | ty -> schema_of_responses_ty ty
                      in
                      merge_flatten_into_arm acc
                        (protocol_reference_flatten d.name
                           f.rust_name flat))
                    arm flatten_fields
              | Internal tag, V_unit ->
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       ([
                          ( "properties",
                            J.Object
                              [
                                tag_property d.name v.v_rust tag
                                  v.v_wire;
                              ] );
                          ("required", J.Array [ J.String tag ]);
                        ]
                       @ internal_arm_title d.name v.v_rust tag
                       @ [ ("type", J.String "object") ]))
              | Internal tag, V_tuple [ ty ] ->
                  let payload =
                    match ty with
                    | T_named name -> (
                        match
                          Hashtbl.find_opt responses_by_name
                            (bare_name name)
                        with
                        | Some payload_def ->
                            schema_of_responses_def payload_def
                        | None -> (
                            match
                              Hashtbl.find_opt params_by_name
                                (bare_name name)
                            with
                            | Some payload_def ->
                                schema_of_params_def payload_def
                            | None -> J.Object []))
                    | ty -> schema_of_responses_ty ty
                  in
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (internal_tuple_arm ~type_name:d.name
                       ~variant:v.v_rust ~tag ~wire:v.v_wire
                       ~deny_unknown:d.deny_unknown payload)
              | Untagged, V_unit -> unit_arm d.name v.v_rust v.v_wire
              | Untagged, V_tuple [ ty ] ->
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (schema_of_responses_ty ty)
              | Untagged, V_tuple tys ->
                  J.Object
                    [
                      ( "items",
                        J.Array (List.map schema_of_responses_ty tys) );
                      ("type", J.String "array");
                    ]
              | Untagged, V_struct fields ->
                  let visible =
                    List.filter
                      (fun (f : field) -> not f.skip_serializing)
                      fields
                  in
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       ([ ("properties",
                           J.Object
                             (List.map
                                (fun (f : field) ->
                                  ( f.wire_name,
                                    responses_field_schema d.name
                                      (Some v.v_rust) f ))
                                visible) ) ]
                       @ (let required =
                            List.filter_map
                              (fun (f : field) ->
                                match f.requirement with
                                | Required -> Some (J.String f.wire_name)
                                | _ -> None)
                              visible
                          in
                          if required = [] then []
                          else [ ("required", J.Array required) ])
                       @ [ ("type", J.String "object") ]))
              | _, V_unit -> unit_arm d.name v.v_rust v.v_wire
              | _, V_tuple tys ->
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       [
                         ("additionalProperties", J.Bool false);
                         ( "properties",
                           J.Object
                             [
                               ( v.v_wire,
                                 match tys with
                                 | [ ty ] -> schema_of_responses_ty ty
                                 | _ ->
                                     J.Object
                                       [
                                         ( "items",
                                           J.Array
                                             (List.map
                                                schema_of_responses_ty tys)
                                         );
                                         ("type", J.String "array");
                                       ] );
                             ] );
                         ("required", J.Array [ J.String v.v_wire ]);
                         ( "title",
                           J.String (arm_title d.name v.v_rust) );
                         ("type", J.String "object");
                       ])
              | _, V_struct fields ->
                  let visible =
                    List.filter
                      (fun (f : field) -> not f.skip_serializing)
                      fields
                  in
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       [
                         ("additionalProperties", J.Bool false);
                         ( "properties",
                           J.Object
                             [
                               ( v.v_wire,
                                 J.Object
                                   ([
                                      ( "properties",
                                        J.Object
                                          (List.map
                                             (fun (f : field) ->
                                               ( f.wire_name,
                                                 responses_field_schema
                                                   d.name (Some v.v_rust) f
                                               ))
                                             visible) );
                                      ("type", J.String "object");
                                    ]
                                   @
                                   let required =
                                     List.filter_map
                                       (fun (f : field) ->
                                         match f.requirement with
                                         | Required ->
                                             Some (J.String f.wire_name)
                                         | _ -> None)
                                       visible
                                   in
                                   if required = [] then []
                                   else [ ("required", J.Array required) ])
                               );
                             ] );
                         ("required", J.Array [ J.String v.v_wire ]);
                         ( "title",
                           J.String (arm_title d.name v.v_rust) );
                         ("type", J.String "object");
                       ]))
            variants
        in
        with_type_description d.name
          (J.Object
             [
               ("$schema", J.String schema_uri);
               ( (if d.tagging = Untagged then "anyOf" else "oneOf"),
                 J.Array (group_unit_arms arms) );
               ("title", J.String d.name);
             ])
  | Alias_def d ->
      let base = schema_of_responses_ty d.target in
      (match base with
      | J.Object fields ->
          with_type_description d.name
            (J.Object
               (("$schema", J.String schema_uri)
               :: ("title", J.String d.name)
               :: fields))
      | other -> other)
  | Tuple_struct_def d ->
      with_type_description d.name
        (J.Object
           [
             ("$schema", J.String schema_uri);
             ( "items",
               J.Array (List.map schema_of_responses_ty d.types) );
             ("title", J.String d.name);
             ("type", J.String "array");
           ])
  | Unit_struct_def d ->
      with_type_description d.name
        (J.Object
           [
             ("$schema", J.String schema_uri);
             ("title", J.String d.name);
             ("type", J.String "null");
           ])

and schema_of_params_def (def : Params_table.type_def) : J.t =
  let open Params_table in
  match def with
  | Struct_def d ->
      let flatten_fields, plain_fields =
        List.partition
          (fun (f : field) -> f.requirement = Flatten)
          d.fields
      in
      let fields =
        List.map
          (fun (f : field) ->
            (f.wire_name, params_field_schema d.name None f))
          plain_fields
      in
      let required =
        List.filter_map
          (fun (f : field) ->
            match f.requirement with
            | Required -> Some f.wire_name
            | _ -> None)
          plain_fields
      in
      let base =
        struct_schema ~additional_properties:d.deny_unknown
          ?description:(description_of d.name) ~title:d.name fields
          required
      in
      List.fold_left
        (fun acc (f : field) ->
          let flat_schema =
            match f.ty with
            | T_named name -> (
                match Hashtbl.find_opt params_by_name (bare_name name) with
                | Some payload_def -> schema_of_params_def payload_def
                | None -> (
                    match
                      Hashtbl.find_opt responses_by_name (bare_name name)
                    with
                    | Some payload_def ->
                        schema_of_responses_def payload_def
                    | None -> J.Object []))
            | ty -> schema_of_params_ty ty
          in
          match (acc, flat_schema) with
          | J.Object acc_fields, J.Object flat_fields -> (
              match List.assoc_opt "oneOf" flat_fields with
              | Some (J.Array arms) ->
                  let own_properties =
                    match List.assoc_opt "properties" acc_fields with
                    | Some (J.Object props) -> props
                    | _ -> []
                  in
                  let own_required =
                    match List.assoc_opt "required" acc_fields with
                    | Some (J.Array items) -> items
                    | _ -> []
                  in
                  let merged_arms =
                    List.map
                      (fun arm ->
                        match arm with
                        | J.Object arm_fields ->
                            let arm_properties =
                              match
                                List.assoc_opt "properties" arm_fields
                              with
                              | Some (J.Object props) -> props
                              | _ -> []
                            in
                            let arm_required =
                              match
                                List.assoc_opt "required" arm_fields
                              with
                              | Some (J.Array items) -> items
                              | _ -> []
                            in
                            J.Object
                              (List.filter
                                 (fun (k, _) ->
                                   k <> "properties" && k <> "required")
                                 arm_fields
                              @ [
                                  ( "properties",
                                    J.Object
                                      (arm_properties @ own_properties)
                                  );
                                ]
                              @
                              if arm_required @ own_required = [] then
                                []
                              else
                                [
                                  ( "required",
                                    J.Array
                                      (arm_required @ own_required) );
                                ])
                        | other -> other)
                      arms
                  in
                  J.Object
                    (List.filter
                       (fun (k, _) ->
                         k <> "properties" && k <> "required"
                         && k <> "type")
                       acc_fields
                    @ [ ("oneOf", J.Array merged_arms) ])
              | _ -> (
                  let flat_additional =
                    List.assoc_opt "additionalProperties" flat_fields
                  in
                  let additional_fields =
                    match flat_additional with
                    | Some value ->
                        [ ("additionalProperties", value) ]
                    | None -> []
                  in
                  match List.assoc_opt "properties" flat_fields with
                  | Some (J.Object flat_properties) ->
                      let own_properties =
                        match List.assoc_opt "properties" acc_fields with
                        | Some (J.Object props) -> props
                        | _ -> []
                      in
                      let flat_required =
                        match List.assoc_opt "required" flat_fields with
                        | Some (J.Array items) -> items
                        | _ -> []
                      in
                      let own_required =
                        match List.assoc_opt "required" acc_fields with
                        | Some (J.Array items) -> items
                        | _ -> []
                      in
                      J.Object
                        (List.filter
                           (fun (k, _) ->
                             k <> "properties" && k <> "required"
                             && (flat_additional = None
                                || k <> "additionalProperties"))
                           acc_fields
                        @ additional_fields
                        @ [
                            ( "properties",
                              J.Object (flat_properties @ own_properties)
                            );
                          ]
                        @
                        if flat_required @ own_required = [] then []
                        else
                          [
                            ( "required",
                              J.Array (flat_required @ own_required) );
                          ])
                  | _ -> (
                      match flat_additional with
                      | Some value ->
                          J.Object
                            (List.filter
                               (fun (k, _) ->
                                 k <> "additionalProperties")
                               acc_fields
                            @ [ ("additionalProperties", value) ])
                      | None -> acc)))
          | _ -> acc)
        base flatten_fields
  | Enum_def d ->
      let unit_variants, other_variants =
        List.partition (fun (v : variant) -> v.v_kind = V_unit) d.variants
      in
      let any_described =
        List.exists
          (fun (v : variant) ->
            description_of (d.name ^ "::" ^ v.v_rust) <> None)
          unit_variants
      in
      if other_variants = [] && not any_described then
        with_type_description d.name
          (J.Object
             [
               ("$schema", J.String schema_uri);
               ( "enum",
                 J.Array
                   (List.map
                      (fun (v : variant) -> J.String v.v_wire)
                      unit_variants
                   @
                   (* ApprovalsReviewer custom JsonSchema /
                      #[ts(type)] include the legacy alias
                      (fix round 12); ordinary serde aliases
                      stay out of schemars enums *)
                   if d.name = "ApprovalsReviewer" then
                     [ J.String "guardian_subagent" ]
                   else []) );
               ("title", J.String d.name);
               ("type", J.String "string");
             ])
      else
        let arms =
          List.map
            (fun (v : variant) ->
              match (d.tagging, v.v_kind) with
              | Internal tag, V_struct fields ->
                  let flatten_fields, plain_fields =
                    List.partition
                      (fun (f : field) -> f.requirement = Flatten)
                      fields
                  in
                  let arm =
                    annotate
                      ?description:
                        (description_of (d.name ^ "::" ^ v.v_rust))
                      (J.Object
                         ([
                            ( "properties",
                              J.Object
                                (tag_property d.name v.v_rust tag
                                   v.v_wire
                                :: List.map
                                     (fun (f : field) ->
                                       ( f.wire_name,
                                         params_field_schema d.name
                                           (Some v.v_rust) f ))
                                     plain_fields) );
                            ( "required",
                              J.Array
                                (J.String tag
                                :: List.filter_map
                                     (fun (f : field) ->
                                       match f.requirement with
                                       | Required ->
                                           Some (J.String f.wire_name)
                                       | _ -> None)
                                     plain_fields) );
                          ]
                         @ internal_arm_title d.name v.v_rust tag
                         @ [ ("type", J.String "object") ]))
                  in
                  List.fold_left
                    (fun acc (f : field) ->
                      let flat =
                        match f.ty with
                        | T_named name -> (
                            match
                              Hashtbl.find_opt params_by_name
                                (bare_name name)
                            with
                            | Some payload_def ->
                                schema_of_params_def payload_def
                            | None -> (
                                match
                                  Hashtbl.find_opt responses_by_name
                                    (bare_name name)
                                with
                                | Some payload_def ->
                                    schema_of_responses_def payload_def
                                | None -> J.Object []))
                        | ty -> schema_of_params_ty ty
                      in
                      merge_flatten_into_arm acc
                        (protocol_reference_flatten d.name
                           f.rust_name flat))
                    arm flatten_fields
              | Internal tag, V_unit ->
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       ([
                          ( "properties",
                            J.Object
                              [
                                tag_property d.name v.v_rust tag
                                  v.v_wire;
                              ] );
                          ("required", J.Array [ J.String tag ]);
                        ]
                       @ internal_arm_title d.name v.v_rust tag
                       @ [ ("type", J.String "object") ]))
              | Internal tag, V_tuple [ ty ] ->
                  let payload =
                    match ty with
                    | T_named name -> (
                        match
                          Hashtbl.find_opt params_by_name
                            (bare_name name)
                        with
                        | Some payload_def ->
                            schema_of_params_def payload_def
                        | None -> (
                            match
                              Hashtbl.find_opt responses_by_name
                                (bare_name name)
                            with
                            | Some payload_def ->
                                schema_of_responses_def payload_def
                            | None -> J.Object []))
                    | ty -> schema_of_params_ty ty
                  in
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (internal_tuple_arm ~type_name:d.name
                       ~variant:v.v_rust ~tag ~wire:v.v_wire
                       ~deny_unknown:d.deny_unknown payload)
              | Untagged, V_unit -> unit_arm d.name v.v_rust v.v_wire
              | Untagged, V_tuple [ ty ] ->
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (schema_of_params_ty ty)
              | Untagged, V_tuple tys ->
                  J.Object
                    [
                      ( "items",
                        J.Array (List.map schema_of_params_ty tys) );
                      ("type", J.String "array");
                    ]
              | Untagged, V_struct fields ->
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       ([ ("properties",
                           J.Object
                             (List.map
                                (fun (f : field) ->
                                  ( f.wire_name,
                                    params_field_schema d.name
                                      (Some v.v_rust) f ))
                                fields) ) ]
                       @ (let required =
                            List.filter_map
                              (fun (f : field) ->
                                match f.requirement with
                                | Required -> Some (J.String f.wire_name)
                                | _ -> None)
                              fields
                          in
                          if required = [] then []
                          else [ ("required", J.Array required) ])
                       @ [ ("type", J.String "object") ]))
              | _, V_unit -> unit_arm d.name v.v_rust v.v_wire
              | _, V_tuple tys ->
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       [
                         ("additionalProperties", J.Bool false);
                         ( "properties",
                           J.Object
                             [
                               ( v.v_wire,
                                 match tys with
                                 | [ ty ] -> schema_of_params_ty ty
                                 | _ ->
                                     J.Object
                                       [
                                         ( "items",
                                           J.Array
                                             (List.map schema_of_params_ty
                                                tys) );
                                         ("type", J.String "array");
                                       ] );
                             ] );
                         ("required", J.Array [ J.String v.v_wire ]);
                         ( "title",
                           J.String (arm_title d.name v.v_rust) );
                         ("type", J.String "object");
                       ])
              | _, V_struct fields ->
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       [
                         ("additionalProperties", J.Bool false);
                         ( "properties",
                           J.Object
                             [
                               ( v.v_wire,
                                 J.Object
                                   ([
                                      ( "properties",
                                        J.Object
                                          (List.map
                                             (fun (f : field) ->
                                               ( f.wire_name,
                                                 params_field_schema d.name
                                                   (Some v.v_rust) f ))
                                             fields) );
                                      ("type", J.String "object");
                                    ]
                                   @
                                   let required =
                                     List.filter_map
                                       (fun (f : field) ->
                                         match f.requirement with
                                         | Required ->
                                             Some (J.String f.wire_name)
                                         | _ -> None)
                                       fields
                                   in
                                   if required = [] then []
                                   else [ ("required", J.Array required) ])
                               );
                             ] );
                         ("required", J.Array [ J.String v.v_wire ]);
                         ( "title",
                           J.String (arm_title d.name v.v_rust) );
                         ("type", J.String "object");
                       ]))
            d.variants
        in
        with_type_description d.name
          (J.Object
             [
               ("$schema", J.String schema_uri);
               ( (if d.tagging = Untagged then "anyOf" else "oneOf"),
                 J.Array (group_unit_arms arms) );
               ("title", J.String d.name);
             ])
  | Alias_def d ->
      let base = schema_of_params_ty d.target in
      let title =
        match d.target with
        | T_option (T_named inner) -> "Nullable_" ^ bare_name inner
        | _ -> d.name
      in
      (match base with
      | J.Object fields ->
          with_type_description d.name
            (J.Object
               (("$schema", J.String schema_uri)
               :: ("title", J.String title)
               :: fields))
      | other -> other)
  | Tuple_struct_def d ->
      with_type_description d.name
        (J.Object
           [
             ("$schema", J.String schema_uri);
             ( "items",
               J.Array (List.map schema_of_params_ty d.types) );
             ("title", J.String d.name);
             ("type", J.String "array");
           ])

(* Fallback for types absent from the descriptor tables
   (server-notification payloads): the protocol-surface registry
   carries field/variant names, so emit the property surface
   with unconstrained values rather than dropping the file. *)
let camel_case snake =
  let parts = String.split_on_char '_' snake in
  match parts with
  | [] -> snake
  | first :: rest ->
      first
      ^ String.concat ""
          (List.map String.capitalize_ascii rest)

(* server-notification payload descriptors (fix round 5):
   typed fields transcribed from upstream protocol structs,
   replacing the unconstrained surface fallback for the 89
   notification payload types *)
let notification_by_name :
    ( string,
      Codex_appserver_schema_notification_payloads.field list )
    Hashtbl.t =
  let table = Hashtbl.create 128 in
  List.iter
    (fun (name, fields) -> Hashtbl.replace table name fields)
    Codex_appserver_schema_notification_payloads.table;
  table

let rec schema_of_rust_type text =
  let text = String.trim text in
  let strip_prefix prefix =
    if
      String.length text > String.length prefix
      && String.sub text 0 (String.length prefix) = prefix
      && text.[String.length text - 1] = '>'
    then
      Some
        (String.sub text (String.length prefix)
           (String.length text - String.length prefix - 1))
    else None
  in
  match strip_prefix "Option<" with
  | Some inner -> (
      match schema_of_rust_type inner with
      | J.Object fields -> (
          match List.assoc_opt "type" fields with
          | Some (J.String simple) ->
              J.Object
                (List.map
                   (fun (key, value) ->
                     if key = "type" then
                       ( key,
                         J.Array
                           [ J.String simple; J.String "null" ] )
                     else (key, value))
                   fields)
          | _ ->
              J.Object
                [
                  ( "anyOf",
                    J.Array
                      [
                        J.Object fields;
                        J.Object [ ("type", J.String "null") ];
                      ] );
                ])
      | other -> other)
  | None -> (
      match strip_prefix "Vec<" with
      | Some inner ->
          J.Object
            [
              ("items", schema_of_rust_type inner);
              ("type", J.String "array");
            ]
      | None -> (
          match strip_prefix "Box<" with
          | Some inner -> schema_of_rust_type inner
          | None -> (
              match text with
              | "String" | "&str" | "PathBuf" | "Uuid" | "GitSha"
              | "RedactedString" | "PathUri"
              | "EnvironmentPathUri" ->
                  J.Object [ ("type", J.String "string") ]
              | name when Annotations.is_custom_ref name ->
                  J.Object
                    [
                      ( "$ref",
                        J.String ("#/definitions/" ^ name) );
                    ]
              | "bool" ->
                  J.Object [ ("type", J.String "boolean") ]
              | "i8" | "i16" | "i32" | "i64" | "i128" | "isize"
              | "u8" | "u16" | "u32" | "u64" | "u128" | "usize" ->
                  int_schema text
              | "f32" | "f64" -> float_schema text
              | "()" -> J.Object [ ("type", J.String "null") ]
              | "Value" | "serde_json::Value" | "JsonValue" ->
                  J.Bool true
              | _ ->
                  let bare =
                    match String.rindex_opt text ':' with
                    | Some i ->
                        String.sub text (i + 1)
                          (String.length text - i - 1)
                    | None -> text
                  in
                  let bare =
                    match String.index_opt bare '<' with
                    | Some i -> String.sub bare 0 i
                    | None -> bare
                  in
                  J.Object
                    [
                      ( "$ref",
                        J.String ("#/definitions/" ^ bare) );
                    ])))

let schema_of_notification name fields =
  let open Codex_appserver_schema_notification_payloads in
  let visible =
    List.filter (fun (f : field) -> not f.skip_serializing) fields
  in
  let properties =
    List.map
      (fun (f : field) ->
        let wire =
          if f.rename <> "" then f.rename
          else if f.rename_all = "camelCase" then
            camel_case f.rust_name
          else f.rust_name
        in
        ( wire,
          annotate
            ?description:
              (description_of (name ^ "." ^ f.rust_name))
            (schema_of_rust_type f.rust_type) ))
      visible
  in
  let required =
    List.filter_map
      (fun (f : field) ->
        (* schemars: Option fields are never required, with or
           without an explicit serde default *)
        if
          f.has_default
          || (String.length f.rust_type > 7
              && String.sub f.rust_type 0 7 = "Option<")
        then None
        else
          Some
            (if f.rename <> "" then f.rename
             else if f.rename_all = "camelCase" then
               camel_case f.rust_name
             else f.rust_name))
      visible
  in
  struct_schema ?description:(description_of name) ~title:name
    properties required

let schema_of_surface_entry (entry : Codex_protocol_surface.entry) =
  match entry.kind with
  | Codex_protocol_surface.Struct ->
      struct_schema ?description:(description_of entry.name)
        ~title:entry.name
        (List.map
           (fun field ->
             ( camel_case field,
               annotate
                 ?description:
                   (description_of (entry.name ^ "." ^ field))
                 (J.Object []) ))
           entry.fields)
        []
  | Codex_protocol_surface.Enum ->
      J.Object
        [
          ("$schema", J.String schema_uri);
          ( "oneOf",
            J.Array
              (List.map
                 (fun variant ->
                   J.Object
                     [
                       ("title", J.String variant);
                       ("type", J.String "object");
                     ])
                 entry.fields) );
          ("title", J.String entry.name);
        ]

let surface_by_name : (string, Codex_protocol_surface.entry) Hashtbl.t =
  let table = Hashtbl.create 1024 in
  List.iter
    (fun (entry : Codex_protocol_surface.entry) ->
      if not (Hashtbl.mem table entry.name) then
        Hashtbl.add table entry.name entry)
    Codex_protocol_surface.entries;
  table

(* schema for a named type, with reachable definitions inlined
   under "definitions" (schemars shape) *)
(* export.rs annotate_schema (fix round 6): untitled oneOf/
   anyOf variants get a derived title (method/type literal,
   single property, or single required key + base name), and
   discriminator properties (type/method/mode/status/role/
   reason with a string literal) get {owner}{Pascal(key)}
   titles when missing *)
let pascal_case text =
  let buf = Buffer.create (String.length text) in
  let capitalize_next = ref true in
  String.iter
    (fun c ->
      if c = '_' || c = '-' then capitalize_next := true
      else begin
        Buffer.add_char buf
          (if !capitalize_next then Char.uppercase_ascii c else c);
        capitalize_next := false
      end)
    text;
  Buffer.contents buf

let string_literal = function
  | J.Object fields -> (
      match List.assoc_opt "const" fields with
      | Some (J.String value) -> Some value
      | _ -> (
          match List.assoc_opt "enum" fields with
          | Some (J.Array (J.String value :: _)) -> Some value
          | _ -> None))
  | _ -> None

let variant_definition_name base variant =
  match variant with
  | J.Object fields -> (
      let properties =
        match List.assoc_opt "properties" fields with
        | Some (J.Object props) -> Some props
        | _ -> None
      in
      let literal key =
        match properties with
        | Some props -> (
            match List.assoc_opt key props with
            | Some schema -> string_literal schema
            | None -> None)
        | None -> None
      in
      match literal "method" with
      | Some method_literal ->
          let pascal = pascal_case method_literal in
          Some
            (match base with
             | "ClientRequest" | "ServerRequest" -> pascal ^ "Request"
             | "ClientNotification" | "ServerNotification" ->
                 pascal ^ "Notification"
             | _ -> pascal ^ base)
      | None -> (
          match literal "type" with
          | Some type_literal ->
              let pascal = pascal_case type_literal in
              Some
                (if base = "EventMsg" then pascal ^ "EventMsg"
                 else pascal ^ base)
          | None -> (
              match properties with
              | Some [ (key, schema) ] ->
                  let pascal =
                    match string_literal schema with
                    | Some value -> pascal_case value
                    | None -> pascal_case key
                  in
                  Some (pascal ^ base)
              | _ -> (
                  match List.assoc_opt "required" fields with
                  | Some (J.Array [ J.String key ]) ->
                      Some (pascal_case key ^ base)
                  | _ -> None))))
  | _ -> None

let discriminator_keys =
  [ "type"; "method"; "mode"; "status"; "role"; "reason" ]

let set_discriminator_titles owner properties =
  List.map
    (fun (key, schema) ->
      if
        List.mem key discriminator_keys
        && string_literal schema <> None
      then
        match schema with
        | J.Object fields
          when not (List.mem_assoc "title" fields) ->
            ( key,
              J.Object
                (fields
                @ [
                    ( "title",
                      J.String (owner ^ pascal_case key) );
                  ]) )
        | _ -> (key, schema)
      else (key, schema))
    properties

let rec annotate_schema base schema =
  match schema with
  | J.Object fields ->
      let owner =
        match List.assoc_opt "title" fields with
        | Some (J.String title) -> Some title
        | _ -> None
      in
      let fields =
        List.map
          (fun (key, value) ->
            match (key, value) with
            | "properties", J.Object props -> (
                match owner with
                | Some owner ->
                    (key, J.Object (set_discriminator_titles owner props))
                | None -> (key, value))
            | _ -> (key, value))
          fields
      in
      J.Object
        (List.map
           (fun (key, value) ->
             match (key, value) with
             | ("oneOf" | "anyOf"), J.Array variants ->
                 (key, J.Array (annotate_variant_list base variants))
             | "definitions", J.Object defs ->
                 ( key,
                   J.Object
                     (List.map
                        (fun (name, def_schema) ->
                          (name, annotate_schema (Some name) def_schema))
                        defs) )
             | "properties", J.Object props ->
                 ( key,
                   J.Object
                     (List.map
                        (fun (name, prop_schema) ->
                          (name, annotate_schema base prop_schema))
                        props) )
             | _ -> (key, annotate_schema base value))
           fields)
  | J.Array items -> J.Array (List.map (annotate_schema base) items)
  | other -> other

and annotate_variant_list base variants =
  List.map
    (fun variant ->
      let variant =
        match variant with
        | J.Object fields
          when not (List.mem_assoc "title" fields) -> (
            match base with
            | Some base_name -> (
                match variant_definition_name base_name variant with
                | Some title ->
                    J.Object (fields @ [ ("title", J.String title) ])
                | None -> variant)
            | None -> variant)
        | _ -> variant
      in
      let variant =
        match variant with
        | J.Object fields -> (
            match List.assoc_opt "title" fields with
            | Some (J.String owner) ->
                J.Object
                  (List.map
                     (fun (key, value) ->
                       match (key, value) with
                       | "properties", J.Object props ->
                           ( key,
                             J.Object
                               (set_discriminator_titles owner props) )
                       | _ -> (key, value))
                     fields)
            | _ -> variant)
        | _ -> variant
      in
      annotate_schema base variant)
    variants

let rec schema_for_name name =
  (* WebSearchAction twins: the descriptor table holds the
     protocol snake_case enum; schemars renames it
     ResponsesApiWebSearchAction, while the bare name is the
     ext/items camelCase enum ThreadItem references *)
  let web_search_twin =
    match name with
    | "WebSearchAction" | "ResponsesApiWebSearchAction" -> (
        match Hashtbl.find_opt params_by_name "WebSearchAction" with
        | Some def ->
            let schema = schema_of_params_def def in
            if name = "ResponsesApiWebSearchAction" then
              Some
                (retitle_arms ~from_suffix:"WebSearchAction"
                   ~to_suffix:"ResponsesApiWebSearchAction" schema)
            else
              let rec camel_wires = function
                | J.Object fields ->
                    J.Object
                      (List.map
                         (fun (k, v) ->
                           match (k, v) with
                           | "enum", J.Array [ J.String "open_page" ]
                             ->
                               (k, J.Array [ J.String "openPage" ])
                           | ( "enum",
                               J.Array [ J.String "find_in_page" ] ) ->
                               (k, J.Array [ J.String "findInPage" ])
                           | _ -> (k, camel_wires v))
                         fields)
                | J.Array items ->
                    J.Array (List.map camel_wires items)
                | other -> other
              in
              Some (camel_wires schema)
        | None -> None)
    | _ -> None
  in
  let base =
    match web_search_twin with
    | Some _ as twin -> twin
    | None -> (
        match Annotations.custom_definition name with
    | Some _ as custom -> custom
    | None -> (
        match Hashtbl.find_opt responses_by_name name with
    | Some def -> Some (schema_of_responses_def def)
    | None -> (
        match Hashtbl.find_opt params_by_name name with
        | Some def -> Some (schema_of_params_def def)
        | None -> (
            match Hashtbl.find_opt notification_by_name name with
            | Some fields -> Some (schema_of_notification name fields)
            | None -> (
                match Hashtbl.find_opt surface_by_name name with
                | Some entry -> Some (schema_of_surface_entry entry)
                | None -> None)))))
  in
  match base with
  | None -> None
  | Some base ->
      let definitions = ref [] in
      let seen = Hashtbl.create 64 in
      let rec visit schema =
        List.iter
          (fun ref_name ->
            if ref_name <> name && not (Hashtbl.mem seen ref_name)
            then begin
              Hashtbl.add seen ref_name ();
              let def_schema =
                if
                  ref_name = "WebSearchAction"
                  || ref_name = "ResponsesApiWebSearchAction"
                then schema_for_name ref_name
                else
                  match Annotations.custom_definition ref_name with
                | Some _ as custom -> custom
                | None -> (
                    match Hashtbl.find_opt responses_by_name ref_name with
                    | Some def -> Some (schema_of_responses_def def)
                    | None -> (
                        match
                          Hashtbl.find_opt params_by_name ref_name
                        with
                        | Some def -> Some (schema_of_params_def def)
                        | None -> (
                            match
                              Hashtbl.find_opt notification_by_name
                                ref_name
                            with
                            | Some fields ->
                                Some
                                  (schema_of_notification ref_name
                                     fields)
                            | None -> (
                                match
                                  Hashtbl.find_opt surface_by_name
                                    ref_name
                                with
                                | Some entry ->
                                    Some
                                      (schema_of_surface_entry entry)
                                | None -> None))))
              in
              match def_schema with
              | Some def_schema ->
                  (* definitions carry no $schema of their own *)
                  let stripped =
                    match def_schema with
                    | J.Object fields ->
                        J.Object
                          (List.filter
                           (fun (k, _) ->
                             k <> "$schema" && k <> "title")
                           fields)
                    | other -> other
                  in
                  definitions := (ref_name, stripped) :: !definitions;
                  visit def_schema
              | None -> ()
            end)
          (collect_refs [] schema)
      in
      visit base;
      let assembled =
        if !definitions = [] then base
        else
          match base with
          | J.Object fields ->
              J.Object (("definitions", J.Object !definitions) :: fields)
          | other -> other
      in
      Some (annotate_schema (Some name) assembled)

(* ---------- envelope schemas (export.rs emitters) ---------- *)

let request_id_schema =
  J.Object
    [
      ("$schema", J.String schema_uri);
      ( "anyOf",
        J.Array
          [
            J.Object [ ("type", J.String "string") ];
            J.Object
              [
                ("format", J.String "int64");
                ("type", J.String "integer");
              ];
          ] );
      ("title", J.String "RequestId");
    ]

let envelope_schemas () =
  let ref name =
    J.Object [ ("$ref", J.String ("#/definitions/" ^ name)) ]
  in
  let obj ?description title properties required =
    J.Object
      ([ ("$schema", J.String schema_uri) ]
      @ (match description with
         | Some text -> [ ("description", J.String text) ]
         | None -> [])
      @ [
          ("properties", J.Object properties);
          ( "required",
            J.Array (List.map (fun r -> J.String r) required) );
          ("title", J.String title);
          ("type", J.String "object");
        ])
  in
  [
    ("RequestId", request_id_schema);
    ( "W3cTraceContext",
      obj "W3cTraceContext"
        [
          ( "traceparent",
            J.Object
              [
                ( "type",
                  J.Array [ J.String "string"; J.String "null" ] );
              ] );
          ( "tracestate",
            J.Object
              [
                ( "type",
                  J.Array [ J.String "string"; J.String "null" ] );
              ] );
        ]
        [] );
    ( "JSONRPCRequest",
      obj ~description:"A request that expects a response."
        "JSONRPCRequest"
        [
          ("id", ref "RequestId");
          ("method", J.Object [ ("type", J.String "string") ]);
          ("params", J.Bool true);
          ( "trace",
            J.Object
              [
                ( "anyOf",
                  J.Array
                    [
                      ref "W3cTraceContext";
                      J.Object [ ("type", J.String "null") ];
                    ] );
                ( "description",
                  J.String
                    "Optional W3C Trace Context for distributed \
                     tracing." );
              ] );
        ]
        [ "id"; "method" ] );
    ( "JSONRPCNotification",
      obj
        ~description:"A notification which does not expect a response."
        "JSONRPCNotification"
        [
          ("method", J.Object [ ("type", J.String "string") ]);
          ("params", J.Bool true);
        ]
        [ "method" ] );
    ( "JSONRPCResponse",
      obj
        ~description:"A successful (non-error) response to a request."
        "JSONRPCResponse"
        [ ("id", ref "RequestId"); ("result", J.Bool true) ]
        [ "id"; "result" ] );
    ( "JSONRPCErrorError",
      obj "JSONRPCErrorError"
        [
          ( "code",
            J.Object
              [
                ("format", J.String "int64");
                ("type", J.String "integer");
              ] );
          ("data", J.Bool true);
          ("message", J.Object [ ("type", J.String "string") ]);
        ]
        [ "code"; "message" ] );
    ( "JSONRPCError",
      obj
        ~description:
          "A response to a request that indicates an error occurred."
        "JSONRPCError"
        [
          ("error", ref "JSONRPCErrorError");
          ("id", ref "RequestId");
        ]
        [ "error"; "id" ] );
    ( "JSONRPCMessage",
      J.Object
        ([
           ("$schema", J.String schema_uri);
           ( "anyOf",
             J.Array
               [
                 ref "JSONRPCRequest";
                 ref "JSONRPCNotification";
                 ref "JSONRPCResponse";
                 ref "JSONRPCError";
               ] );
           ("title", J.String "JSONRPCMessage");
         ]
        @
        match description_of "JSONRPCMessage" with
        | Some text -> [ ("description", J.String text) ]
        | None -> []) );
  ]

(* ClientRequest / ServerRequest / ServerNotification /
   ClientNotification: oneOf over method arms, each arm pinning
   the method literal and referencing the params type *)
let method_union_schema ~title ?description ?properties
    ?(with_id = false) arms =
  let capitalize wire =
    (* thread/inject_items -> Thread/injectItems *)
    let camel_segment segment =
      match String.split_on_char '_' segment with
      | [] -> segment
      | first :: rest ->
          first
          ^ String.concat ""
              (List.map String.capitalize_ascii rest)
    in
    match String.split_on_char '/' wire with
    | [] -> wire
    | first :: rest ->
        String.concat "/"
          (String.capitalize_ascii first
           :: List.map camel_segment rest)
  in
  let suffix =
    if with_id then "Request" else "Notification"
  in
  J.Object
    ([
       ("$schema", J.String schema_uri);
     ]
    @ (match description with
       | Some text -> [ ("description", J.String text) ]
       | None -> [])
    @ [
        ( "oneOf",
          J.Array
            (List.map
               (fun (wire, params_type) ->
                 let unit_params =
                   params_type = "" || params_type = "()"
                   || params_type = "Option<()>"
                 in
                 (* Nullable<X>Params type aliases are Option<X>:
                    schemars inlines them as anyOf [X, null] and
                    the params property is not required
                    (#[serde(default, skip_serializing_if)]) *)
                 let nullable_inner =
                   let bare = bare_name params_type in
                   let prefix = "Nullable" in
                   if
                     String.length bare > String.length prefix
                     && String.sub bare 0 (String.length prefix)
                        = prefix
                   then
                     let inner =
                       String.sub bare (String.length prefix)
                         (String.length bare - String.length prefix)
                     in
                     if
                       Hashtbl.mem responses_by_name inner
                       || Hashtbl.mem params_by_name inner
                     then Some inner
                     else None
                   else None
                 in
                 J.Object
                   ((match
                       Codex_appserver_schema_method_descriptions
                       .description_of wire
                     with
                    | Some text ->
                        [ ("description", J.String text) ]
                    | None -> [])
                   @ [
                     ( "properties",
                       J.Object
                         ((if with_id then
                             [
                               ( "id",
                                 J.Object
                                   [
                                     ( "$ref",
                                       J.String
                                         "#/definitions/RequestId" );
                                   ] );
                             ]
                           else [])
                         @ [
                             ( "method",
                               J.Object
                                 [
                                   ( "enum",
                                     J.Array [ J.String wire ] );
                                   ( "title",
                                     J.String
                                       (capitalize wire ^ suffix
                                      ^ "Method") );
                                   ("type", J.String "string");
                                 ] );
                           ]
                         @
                         if params_type = "" then []
                         else if unit_params then
                           [
                             ( "params",
                               J.Object
                                 [ ("type", J.String "null") ] );
                           ]
                         else if nullable_inner <> None then
                           [
                             ( "params",
                               J.Object
                                 [
                                   ( "anyOf",
                                     J.Array
                                       [
                                         J.Object
                                           [
                                             ( "$ref",
                                               J.String
                                                 ("#/definitions/"
                                                 ^ Option.get
                                                     nullable_inner)
                                             );
                                           ];
                                         J.Object
                                           [
                                             ( "type",
                                               J.String "null" );
                                           ];
                                       ] );
                                 ] );
                           ]
                         else
                           [
                             ( "params",
                               J.Object
                                 [
                                   ( "$ref",
                                     J.String
                                       ("#/definitions/"
                                       ^ bare_name params_type) );
                                 ] );
                           ]) );
                     ( "required",
                       J.Array
                         ((if with_id then [ J.String "id" ]
                           else [])
                         @ [ J.String "method" ]
                         @
                         if unit_params || nullable_inner <> None
                         then []
                         else [ J.String "params" ]) );
                     ( "title",
                       J.String (capitalize wire ^ suffix) );
                     ("type", J.String "object");
                   ]))
               arms) );
        ("title", J.String title);
      ]
    @
    match properties with
    | Some props -> [ ("properties", props) ]
    | None -> [])

(* ---------- generation ---------- *)

type generated_file = { relative_path : string; contents : string }

let payload_type_names ~experimental =
  let names = ref [] in
  let add qualified =
    let namespace, name = split_qualified qualified in
    if name <> "" && name <> "()" then
      names := (namespace, name) :: !names
  in
  List.iter
    (fun (r : Methods.client_request) ->
      if experimental || r.experimental = None then begin
        add r.params_type;
        add r.response_type
      end)
    Methods.client_requests;
  List.iter
    (fun (r : Methods.server_request) ->
      (* server-request payloads live at the top level, not
         under v2/ (export.rs envelope family) *)
      let add_top qualified =
        let _, name = split_qualified qualified in
        if name <> "" && name <> "()" then
          names := ("", name) :: !names
      in
      add_top r.params_type;
      add_top r.response_type)
    Methods.server_requests;
  List.iter
    (fun (n : Methods.server_notification) ->
      if experimental || n.experimental = None then
        add n.payload_type)
    Methods.server_notifications;
  (* dedupe, keep first occurrence order *)
  let seen = Hashtbl.create 512 in
  List.filter
    (fun (_, name) ->
      if Hashtbl.mem seen name then false
      else begin
        Hashtbl.add seen name ();
        true
      end)
    (List.rev !names)

(* export.rs EXPERIMENTAL_CLIENT_METHOD_DEPENDENCY_TYPES +
   experimental_method_types: when experimental_api is off,
   generation still exports the closure of ALL methods
   (ClientRequest::export_all_to / bundle built before
   filtering) and then removes only the experimental method
   payload type files/definitions plus these dependency
   types; nested types of experimental methods (e.g.
   QueuedSubmission, Project) remain (fix round 13). *)
let experimental_dependency_types =
  [
    "AwsCredentialType"; "BedrockAwsProfile";
    "BedrockEnvironmentCredential"; "EnvironmentShellInfo";
    "EnvironmentStatusKind"; "FeedbackModelRequestShare";
    "GuardianAssessmentOutcome"; "GuardianRootEvidenceMessage";
    "GuardianRootEvidence"; "RemoteControlClient";
    "RemoteControlClientsListOrder"; "ThreadBackgroundTerminal";
    "ThreadGuardianAssessment"; "ThreadSearchOccurrence";
    "ThreadSearchTextRange"; "TurnSettingsUpdateStatus";
    "UserVerificationBiometricType"; "UserVerificationProof";
    "UserVerificationCancellationReason";
    "UserVerificationErrorDetails";
    "UserVerificationFailureReason";
    "UserVerificationInvalidRequestReason";
    "UserVerificationRpcError";
    "UserVerificationUnavailableReason";
  ]

let experimental_method_type_names =
  let bare qualified = snd (split_qualified qualified) in
  List.concat_map
    (fun (r : Methods.client_request) ->
      if r.experimental = None then []
      else [ bare r.params_type; bare r.response_type ])
    Methods.client_requests
  @ List.concat_map
      (fun (r : Methods.server_request) ->
        if r.experimental = None then []
        else [ bare r.params_type; bare r.response_type ])
      Methods.server_requests
  @ experimental_dependency_types

let json_schema_files ~experimental : generated_file list =
  let files = ref [] in
  let push relative_path schema =
    files :=
      { relative_path; contents = pretty_json schema } :: !files
  in
  (* envelope files inline their referenced envelope definitions
     (RequestId / JSONRPCErrorError / the JSONRPC* family),
     stripped of $schema/title like table definitions *)
  let envelopes = envelope_schemas () in
  let with_envelope_definitions name schema =
    let rec closure seen = function
      | [] -> seen
      | ref_name :: rest ->
          if ref_name = name || List.mem ref_name seen then
            closure seen rest
          else
            let nested =
              match List.assoc_opt ref_name envelopes with
              | Some nested_schema -> collect_refs [] nested_schema
              | None -> []
            in
            closure (ref_name :: seen) (nested @ rest)
    in
    let definitions =
      closure [] (collect_refs [] schema)
      |> List.sort_uniq String.compare
      |> List.filter_map (fun ref_name ->
             match List.assoc_opt ref_name envelopes with
             | Some (J.Object fields) ->
                 Some
                   ( ref_name,
                     J.Object
                       (List.filter
                          (fun (k, _) ->
                            k <> "$schema" && k <> "title")
                          fields) )
             | _ -> None)
    in
    match (definitions, schema) with
    | [], _ -> schema
    | _, J.Object fields ->
        J.Object (("definitions", J.Object definitions) :: fields)
    | _, other -> other
  in
  List.iter
    (fun (name, schema) ->
      (* W3cTraceContext is a nested definition only, no file *)
      if name <> "W3cTraceContext" then
        push (name ^ ".json") (with_envelope_definitions name schema))
    envelopes;
  (* union files inline every referenced payload definition
     (schemars root schema), flattened with each payload's own
     reachable definitions *)
  let with_union_definitions schema =
    let definitions = ref [] in
    let seen = Hashtbl.create 256 in
    let add_definition name entry =
      if not (Hashtbl.mem seen name) then begin
        Hashtbl.add seen name ();
        definitions := (name, entry) :: !definitions
      end
    in
    List.iter
      (fun ref_name ->
        match schema_for_name ref_name with
        | Some (J.Object fields) ->
            List.iter
              (fun (key, value) ->
                if key = "definitions" then
                  match value with
                  | J.Object nested ->
                      List.iter
                        (fun (nested_name, nested_schema) ->
                          add_definition nested_name nested_schema)
                        nested
                  | _ -> ())
              fields;
            add_definition ref_name
              (J.Object
                 (List.filter
                    (fun (k, _) ->
                      k <> "$schema" && k <> "title"
                      && k <> "definitions")
                    fields))
        | _ -> ())
      (collect_refs [] schema);
    match (!definitions, schema) with
    | [], _ -> schema
    | definitions, J.Object fields ->
        J.Object (("definitions", J.Object definitions) :: fields)
    | _, other -> other
  in
  (* bundle assembly (export.rs build_schema_bundle +
     build_flat_v2_schema, fix round 6): root definitions hold
     envelope/legacy schemas, v2 payloads and their nested
     definitions nest under definitions.v2 with refs rewritten
     to #/definitions/v2/...; the flat bundle lifts v2 to the
     root plus ClientRequest/ServerNotification and their
     non-v2 transitive deps, title CodexAppServerProtocolV2 *)
  let schemas = ref [] in
  let add_schema namespace logical_name in_v1_dir value =
    schemas := (namespace, logical_name, in_v1_dir, value) :: !schemas
  in
  List.iter
    (fun (name, schema) ->
      if name <> "W3cTraceContext" then
        add_schema None name false
          (with_envelope_definitions name schema))
    envelopes;
  let client_request_schema =
    with_union_definitions
      (method_union_schema ~title:"ClientRequest" ~with_id:true
         ~description:"Request from the client to the server."
         (List.filter_map
            (fun (r : Methods.client_request) ->
              if experimental || r.experimental = None then
                Some (r.wire, r.params_type)
              else None)
            Methods.client_requests))
  in
  let server_request_schema =
    with_union_definitions
      (method_union_schema ~title:"ServerRequest" ~with_id:true
         ~description:
           "Request initiated from the server and sent to the client."
         (List.map
            (fun (r : Methods.server_request) ->
              (r.wire, r.params_type))
            Methods.server_requests))
  in
  let client_notification_schema =
    method_union_schema ~title:"ClientNotification"
      (List.map (fun wire -> (wire, "")) Methods.client_notifications)
  in
  let server_notification_schema =
    with_union_definitions
      (method_union_schema ~title:"ServerNotification"
         ~description:"Notification sent from the server to the client."
         ~properties:
           (J.Object
              [
                ( "emittedAtMs",
                  J.Object
                    [
                      ( "description",
                        J.String
                          "Unix timestamp (in milliseconds) when \
                           app-server emitted this notification." );
                      ("format", J.String "int64");
                      ("type", J.String "integer");
                    ] );
              ])
         (List.filter_map
            (fun (n : Methods.server_notification) ->
              if experimental || n.experimental = None then
                Some (n.wire, n.payload_type)
              else None)
            Methods.server_notifications))
  in
  push "ClientRequest.json" client_request_schema;
  push "ServerRequest.json" server_request_schema;
  push "ClientNotification.json" client_notification_schema;
  push "ServerNotification.json" server_notification_schema;
  add_schema None "ClientRequest" false client_request_schema;
  add_schema None "ServerRequest" false server_request_schema;
  add_schema None "ClientNotification" false client_notification_schema;
  add_schema None "ServerNotification" false server_notification_schema;
  let file_payloads = payload_type_names ~experimental in
  List.iter
    (fun (namespace, name) ->
      match schema_for_name name with
      | None -> ()
      | Some schema ->
          let dir =
            if namespace = "v1" then
              if List.mem name Goldens.Constants.json_v1_allowlist then
                Some "v1"
              else None
            else if namespace = "v2" then Some "v2"
            else Some ""
          in
          let write_file = List.mem (namespace, name) file_payloads in
          (* server response schemas are named by variant
             (export_server_response_schemas): DynamicToolCall's
             result type DynamicToolCallResult lands in
             DynamicToolCallResponse.json, with the export.rs
             exactly-one-result-key oneOf overlay; the schema
             title and bundle definition keep the type name *)
          let file_name, schema =
            if name = "DynamicToolCallResult" then
              ( "DynamicToolCallResponse",
                match schema with
                | J.Object fields ->
                    J.Object
                      (fields
                      @ [
                          ( "oneOf",
                            J.Array
                              [
                                J.Object
                                  [
                                    ( "required",
                                      J.Array
                                        [ J.String "contentItems" ]
                                    );
                                  ];
                                J.Object
                                  [
                                    ( "required",
                                      J.Array
                                        [
                                          J.String
                                            "structuredContent";
                                        ] );
                                  ];
                                J.Object
                                  [
                                    ( "required",
                                      J.Array
                                        [
                                          J.String "errorMessage";
                                        ] );
                                  ];
                              ] );
                        ])
                | other -> other )
            else (name, schema)
          in
          (match dir with
          | Some "" ->
              if write_file then push (file_name ^ ".json") schema;
              add_schema None name false schema
          | Some "v1" ->
              if write_file then push ("v1/" ^ name ^ ".json") schema;
              add_schema None name true schema
          | Some dir ->
              if write_file then
                push (dir ^ "/" ^ name ^ ".json") schema;
              add_schema (Some dir) name false schema
          | None -> ()))
    (payload_type_names ~experimental:true);
  let schemas = List.rev !schemas in
  (* namespaced type registry for root ref rewriting *)
  let namespaced_types = Hashtbl.create 1024 in
  List.iter
    (fun (namespace, logical_name, _, value) ->
      match namespace with
      | Some ns ->
          if not (Hashtbl.mem namespaced_types logical_name) then
            Hashtbl.add namespaced_types logical_name ns;
          (match value with
          | J.Object fields -> (
              match List.assoc_opt "definitions" fields with
              | Some (J.Object defs) ->
                  List.iter
                    (fun (def_name, _) ->
                      if not (Hashtbl.mem namespaced_types def_name)
                      then Hashtbl.add namespaced_types def_name ns)
                    defs
              | _ -> ())
          | _ -> ())
      | None -> ())
    schemas;
  let namespace_for_definition name =
    match Hashtbl.find_opt namespaced_types name with
    | Some _ as found -> found
    | None ->
        let trimmed =
          let rec go i =
            if i > 0 && name.[i - 1] >= '0' && name.[i - 1] <= '9'
            then go (i - 1)
            else String.sub name 0 i
          in
          go (String.length name)
        in
        if trimmed <> name then Hashtbl.find_opt namespaced_types trimmed
        else None
  in
  let rec rewrite_refs f = function
    | J.Object fields ->
        J.Object
          (List.map
             (fun (key, value) ->
               match (key, value) with
               | "$ref", J.String reference ->
                   (key, J.String (f reference))
               | _ -> (key, rewrite_refs f value))
             fields)
    | J.Array items -> J.Array (List.map (rewrite_refs f) items)
    | other -> other
  in
  let rewrite_to_namespace ns =
    rewrite_refs (fun reference ->
        let prefix = "#/definitions/" in
        if
          String.length reference > String.length prefix
          && String.sub reference 0 (String.length prefix) = prefix
        then
          let suffix =
            String.sub reference (String.length prefix)
              (String.length reference - String.length prefix)
          in
          if
            String.length suffix > String.length ns + 1
            && String.sub suffix 0 (String.length ns + 1) = ns ^ "/"
          then reference
          else prefix ^ ns ^ "/" ^ suffix
        else reference)
  in
  let rewrite_to_known_namespaces =
    rewrite_refs (fun reference ->
        let prefix = "#/definitions/" in
        if
          String.length reference > String.length prefix
          && String.sub reference 0 (String.length prefix) = prefix
        then
          let suffix =
            String.sub reference (String.length prefix)
              (String.length reference - String.length prefix)
          in
          let name, tail =
            match String.index_opt suffix '/' with
            | Some i ->
                ( String.sub suffix 0 i,
                  Some
                    (String.sub suffix i
                       (String.length suffix - i)) )
            | None -> (suffix, None)
          in
          match namespace_for_definition name with
          | Some ns ->
              prefix ^ ns ^ "/" ^ name
              ^ (match tail with Some tail -> tail | None -> "")
          | None -> reference
        else reference)
  in
  let root_definitions = ref [] in
  let v2_definitions = ref [] in
  (* a standalone-exported schema keeps its $schema in the
     bundle; a nested-definition copy of the same name has it
     stripped, so prefer the $schema-bearing version whichever
     order they arrive in *)
  let has_schema = function
    | J.Object fields -> List.mem_assoc "$schema" fields
    | _ -> false
  in
  let insert_preferring_standalone definitions name schema =
    match List.assoc_opt name !definitions with
    | None -> definitions := (name, schema) :: !definitions
    | Some existing ->
        if has_schema schema && not (has_schema existing) then
          definitions :=
            List.map
              (fun (n, s) -> if n = name then (n, schema) else (n, s))
              !definitions
  in
  let insert_root name schema =
    insert_preferring_standalone root_definitions name schema
  in
  let insert_v2 name schema =
    insert_preferring_standalone v2_definitions name schema
  in
  List.iter
    (fun (namespace, logical_name, in_v1_dir, value) ->
      if logical_name <> "Option<()>" then begin
        let value =
          match namespace with
          | Some ns -> rewrite_to_namespace ns value
          | None -> rewrite_to_known_namespaces value
        in
        let value, nested_definitions =
          match value with
          | J.Object fields ->
              ( J.Object
                  (List.filter (fun (k, _) -> k <> "definitions") fields),
                match List.assoc_opt "definitions" fields with
                | Some (J.Object defs) -> defs
                | _ -> [] )
          | other -> (other, [])
        in
        let forced = ref [] in
        List.iter
          (fun (def_name, def_schema) ->
            if
              def_name <> "Option<()>"
              && not
                   (List.mem def_name
                      [
                        "ClientNotification";
                        "ClientRequest";
                        "ServerNotification";
                        "ServerRequest";
                      ])
            then begin
              let target_namespace =
                match namespace with
                | Some ns -> Some ns
                | None ->
                    if in_v1_dir then None
                    else namespace_for_definition def_name
              in
              match target_namespace with
              | Some ns when namespace = Some ns ->
                  insert_v2 def_name (rewrite_to_namespace ns def_schema)
              | Some ns ->
                  if not (List.mem (def_name, ns) !forced) then
                    forced := (def_name, ns) :: !forced
              | None -> insert_root def_name def_schema
            end)
          nested_definitions;
        let value =
          List.fold_left
            (fun acc (def_name, ns) ->
              rewrite_refs
                (fun reference ->
                  if reference = "#/definitions/" ^ def_name then
                    "#/definitions/" ^ ns ^ "/" ^ def_name
                  else reference)
                acc)
            value !forced
        in
        match namespace with
        | Some _ -> insert_v2 logical_name value
        | None -> insert_root logical_name value
      end)
    schemas;
  if not experimental then begin
    let remove definitions =
      List.filter
        (fun (name, _) ->
          not (List.mem name experimental_method_type_names))
        definitions
    in
    root_definitions := remove !root_definitions;
    v2_definitions := remove !v2_definitions
  end;
  let bundle_definitions =
    !root_definitions @ [ ("v2", J.Object !v2_definitions) ]
  in
  let bundle =
    J.Object
      [
        ("$schema", J.String schema_uri);
        ("definitions", J.Object bundle_definitions);
        ("title", J.String "CodexAppServerProtocol");
        ("type", J.String "object");
      ]
  in
  push bundle_file_name bundle;
  (* flat v2: v2 definitions at root + shared unions + deps *)
  let flat_definitions = ref !v2_definitions in
  let insert_flat name schema =
    insert_preferring_standalone flat_definitions name schema
  in
  let non_v2_refs schema =
    List.filter_map
      (fun ref_name ->
        if
          String.length ref_name > 3
          && String.sub ref_name 0 3 = "v2/"
        then None
        else Some ref_name)
      (collect_refs [] schema)
  in
  let shared =
    List.filter_map
      (fun name ->
        match List.assoc_opt name !root_definitions with
        | Some schema -> Some (name, schema)
        | None -> None)
      [ "ClientRequest"; "ServerNotification" ]
  in
  let queue =
    ref (List.concat_map (fun (_, schema) -> non_v2_refs schema) shared)
  in
  let seen = Hashtbl.create 128 in
  while !queue <> [] do
    let name = List.hd !queue in
    queue := List.tl !queue;
    if name <> "v2" && not (Hashtbl.mem seen name) then begin
      Hashtbl.add seen name ();
      match List.assoc_opt name !root_definitions with
      | Some schema ->
          insert_flat name schema;
          queue := non_v2_refs schema @ !queue
      | None -> ()
    end
  done;
  List.iter (fun (name, schema) -> insert_flat name schema) shared;
  let flat_bundle =
    rewrite_refs
      (fun reference ->
        let prefix = "#/definitions/v2/" in
        if
          String.length reference > String.length prefix
          && String.sub reference 0 (String.length prefix) = prefix
        then
          "#/definitions/"
          ^ String.sub reference (String.length prefix)
              (String.length reference - String.length prefix)
        else reference)
      (J.Object
         [
           ("$schema", J.String schema_uri);
           ("definitions", J.Object !flat_definitions);
           ("title", J.String "CodexAppServerProtocolV2");
           ("type", J.String "object");
         ])
  in
  push flat_v2_bundle_file_name flat_bundle;
  List.rev !files

let generate_json_schema ~out_dir ~experimental :
    (int, string) result =
  try
    ensure_dir out_dir;
    let files = json_schema_files ~experimental in
    List.iter
      (fun file ->
        write_file
          (Filename.concat out_dir file.relative_path)
          file.contents)
      files;
    Ok (List.length files)
  with
  | Unix.Unix_error (err, fn, arg) ->
      Error
        (Printf.sprintf "Failed to write JSON schema: %s (%s %s)"
           (Unix.error_message err) fn arg)
  | Sys_error message -> Error message

(* ---------- TypeScript generation ---------- *)

(* ts-rs shapes (fix round 6): compact single-line object
   types, doc comments as /** */ blocks, Option/default-skip
   fields optional, custom JsonSchema types as named imports,
   export set = closure reachable from method payloads and
   envelope roots (export.rs export_all_to), stable mode
   filters experimental methods/fields *)

let ts_custom_names =
  [
    "AbsolutePathBuf";
    "AgentPath";
    "LegacyAppPathString";
    "PathUri";
    "ReasoningEffort";
    "ThreadId";
    "GitSha";
    "ExecPolicyAmendment";
    "ThreadSource";
    "DesktopOnboardingEntrypoint";
    "CodexErrorInfo";
  ]

(* ts-rs: i64/u64/i128/u128 export as bigint unless the field
   carries #[ts(type = "number")] (timestamps, token counts);
   exception keys extracted from app-server-protocol +
   protocol + ext/items at 52baeae *)
let ts_number_int_fields =
  [
    "ApplyPatchApprovalRequestEvent.started_at_ms";
    "BrowserTab.id";
    "CommandExecParams.output_bytes_cap";
    "CommandExecParams.timeout_ms";
    "CommandExecutionRequestApprovalParams.started_at_ms";
    "ElicitationAbandonedEvent.id";
    "ElicitationRequestEvent.id";
    "EnvironmentAddParams.connect_timeout_ms";
    "ExecApprovalRequestEvent.started_at_ms";
    "FileChangeRequestApprovalParams.started_at_ms";
    "FsGetMetadataResponse.created_at_ms";
    "FsGetMetadataResponse.modified_at_ms";
    "FsGetMetadataResponse.size_bytes";
    "GuardianAssessmentEvent.completed_at_ms";
    "GuardianAssessmentEvent.started_at_ms";
    "HookRunSummary.completed_at";
    "HookRunSummary.duration_ms";
    "HookRunSummary.started_at";
    "ImageGenerationFailure.resets_at";
    "ItemCompletedNotification.completed_at_ms";
    "ItemCompletedNotification.content_token_count";
    "ItemGuardianApprovalReviewCompletedNotification.completed_at_ms";
    "ItemGuardianApprovalReviewCompletedNotification.started_at_ms";
    "ItemGuardianApprovalReviewStartedNotification.started_at_ms";
    "ItemStartedNotification.started_at_ms";
    "McpServerStatusUpdatedNotification.duration_ms";
    "McpStartupUpdateEvent.duration_ms";
    "ModelUpgradeInfo.retirement_at";
    "PermissionsRequestApprovalParams.started_at_ms";
    "PersistentCostBudget.cost_per_decode_token";
    "PersistentCostBudget.cost_per_prefill_token";
    "PersistentCostBudget.cost_per_second";
    "PersistentCostBudget.initial_budget";
    "PluginSummary.installed_at";
    "ProcessSpawnParams.output_bytes_cap";
    "ProcessSpawnParams.timeout_ms";
    "Project.created_at";
    "Project.recency_at";
    "Project.updated_at";
    "RateLimitResetCredit.expires_at";
    "RateLimitResetCredit.granted_at";
    "RateLimitWindow.resets_at";
    "RateLimitWindow.window_duration_mins";
    "RateLimitWindow.window_minutes";
    "RealtimeItem.observed_at_ms";
    "RealtimeItemContent.final_frame_sequence";
    "ReasoningSummaryPartAddedNotification.summary_index";
    "ReasoningSummaryTextDeltaNotification.summary_index";
    "ReasoningTextDeltaNotification.content_index";
    "RequestPermissionsEvent.started_at_ms";
    "Resource.size";
    "ServerDiagnosticsGauge.value";
    "ServerDiagnosticsProcess.physical_footprint_bytes";
    "ServerDiagnosticsProcess.resident_memory_bytes";
    "ServerNotificationEnvelope.emitted_at_ms";
    "SleepItem.duration_ms";
    "SpendControlLimitSnapshot.resets_at";
    "StrictReviewRequiredNotification.started_at_ms";
    "Thread.created_at";
    "Thread.recency_at";
    "Thread.section_entered_at";
    "Thread.updated_at";
    "ThreadAttachment.created_at";
    "ThreadGoal.created_at";
    "ThreadGoal.time_used_seconds";
    "ThreadGoal.token_budget";
    "ThreadGoal.tokens_used";
    "ThreadGoal.updated_at";
    "ThreadGoalSetParams.token_budget";
    "ThreadItem.completed_at_ms";
    "ThreadItem.started_at_ms";
    "ThreadItemEntry.completed_at_ms";
    "ThreadItemEntry.started_at_ms";
    "ThreadItemPayload.duration_ms";
    "ThreadMetadataEntry.first_seen_ordinal";
    "ThreadRealtimeEntry.position";
    "ThreadRealtimeItem.observed_at_ms";
    "ThreadRealtimeListParams.after_position";
    "ThreadRealtimeListParams.from_observed_at_ms";
    "ThreadRealtimeListParams.required_through_position";
    "ThreadRealtimeListParams.snapshot_end";
    "ThreadRealtimeListParams.to_observed_at_ms";
    "ThreadRealtimeListResponse.projected_through_item_index";
    "ThreadRealtimeListResponse.snapshot_end";
    "ThreadShellCommandParams.timeout_ms";
    "ThreadTimelineEntry.completed_at";
    "ThreadTimelineEntry.duration_ms";
    "ThreadTimelineEntry.position";
    "ThreadTimelineEntry.started_at";
    "ThreadTokenUsage.model_context_window";
    "TokenUsage.cache_write_input_tokens";
    "TokenUsage.cached_input_tokens";
    "TokenUsage.input_tokens";
    "TokenUsage.output_tokens";
    "TokenUsage.reasoning_output_tokens";
    "TokenUsage.total_tokens";
    "TokenUsageBreakdown.cache_write_input_tokens";
    "TokenUsageBreakdown.cached_input_tokens";
    "TokenUsageBreakdown.input_tokens";
    "TokenUsageBreakdown.output_tokens";
    "TokenUsageBreakdown.reasoning_output_tokens";
    "TokenUsageBreakdown.total_tokens";
    "TokenUsageInfo.model_context_window";
    "ToolRequestUserInputParams.auto_resolution_ms";
    "Turn.completed_at";
    "Turn.duration_ms";
    "Turn.started_at";
    "TurnAbortedEvent.completed_at";
    "TurnAbortedEvent.duration_ms";
    "TurnAbortedEvent.started_at";
    "TurnCompleteEvent.completed_at";
    "TurnCompleteEvent.duration_ms";
    "TurnCompleteEvent.started_at";
    "TurnCompleteEvent.time_to_first_token_ms";
    "TurnStartedEvent.started_at";
    "UserVerificationRpcError.code";
    "WorkspaceMessage.archived_at";
    "WorkspaceMessage.created_at";
  ]

let ts_int_ty ?(key = "") kind =
  match kind with
  | "i64" | "u64" | "i128" | "u128" ->
      if
        List.mem key ts_number_int_fields
        || List.exists
             (fun entry ->
               match String.index_opt entry '.' with
               | Some dot ->
                   let type_name = String.sub entry 0 dot in
                   let field =
                     String.sub entry dot (String.length entry - dot)
                   in
                   String.length key
                   > String.length type_name + 2 + String.length field
                   && String.sub key 0 (String.length type_name + 2)
                      = type_name ^ "::"
                   && String.sub key
                        (String.length key - String.length field)
                        (String.length field)
                      = field
               | None -> false)
             ts_number_int_fields
      then "number"
      else "bigint"
  | _ -> "number"

let rec ts_of_responses_ty ?(key = "") (ty : Responses_table.ty) :
    string =
  let open Responses_table in
  match ty with
  | T_string -> "string"
  | T_custom name ->
      if List.mem name ts_custom_names then name else "string"
  | T_bool -> "boolean"
  | T_int kind -> ts_int_ty ~key kind
  | T_float _ | T_number -> "number"
  | T_unit -> "null"
  | T_any -> "JsonValue"
  | T_map_any -> "{ [key in string]?: JsonValue }"
  | T_param _ -> "unknown"
  | T_option (T_option inner) -> ts_of_responses_ty ~key inner ^ " | null"
  | T_option inner -> ts_of_responses_ty ~key inner ^ " | null"
  | T_vec inner | T_set inner ->
      "Array<" ^ ts_of_responses_ty ~key inner ^ ">"
  | T_map (_, value) ->
      "{ [key in string]?: " ^ ts_of_responses_ty ~key value ^ " }"
  | T_tuple items ->
      "["
      ^ String.concat ", " (List.map (ts_of_responses_ty ~key) items)
      ^ "]"
  | T_array (inner, _) ->
      "Array<" ^ ts_of_responses_ty ~key inner ^ ">"
  | T_named key -> bare_name key
  | T_app (key, _) -> bare_name key

let rec ts_of_params_ty ?(key = "") (ty : Params_table.ty) : string =
  let open Params_table in
  match ty with
  | T_string -> "string"
  | T_custom name ->
      if List.mem name ts_custom_names then name else "string"
  | T_bool -> "boolean"
  | T_int kind -> ts_int_ty ~key kind
  | T_float _ | T_number -> "number"
  | T_unit -> "null"
  | T_any -> "JsonValue"
  | T_map_any -> "{ [key in string]?: JsonValue }"
  | T_option (T_option inner) -> ts_of_params_ty ~key inner ^ " | null"
  | T_option inner -> ts_of_params_ty ~key inner ^ " | null"
  | T_vec inner | T_set inner ->
      "Array<" ^ ts_of_params_ty ~key inner ^ ">"
  | T_map (_, value) ->
      "{ [key in string]?: " ^ ts_of_params_ty ~key value ^ " }"
  | T_tuple items ->
      "["
      ^ String.concat ", " (List.map (ts_of_params_ty ~key) items)
      ^ "]"
  | T_array (inner, _) -> "Array<" ^ ts_of_params_ty ~key inner ^ ">"
  | T_named name -> bare_name name

let ts_doc_comment text =
  "/**\n"
  ^ String.concat "\n"
      (List.map
         (fun line -> if line = "" then " *" else " * " ^ line)
         (String.split_on_char '\n' text))
  ^ "\n */\n"

let ts_type_doc name =
  match Annotations.description_raw name with
  | Some text -> ts_doc_comment text
  | None -> ""

(* ts-rs field-doc placement in the precomputed exports: most
   types break the line before a field doc; a small set of
   v2 types keep it inline after the comma (oracle alpha.9
   generate-ts census: exactly these 17 types carry ", /**",
   every other type breaks the line) *)
let ts_inline_doc_types =
  [
    "CommandExecParams";
    "CommandExecutionRequestApprovalParams";
    "Config";
    "ConfigRequirements";
    "Thread";
    "ThreadForkParams";
    "ThreadForkResponse";
    "ThreadListParams";
    "ThreadListResponse";
    "ThreadMetadataUpdateParams";
    "ThreadResumeParams";
    "ThreadResumeResponse";
    "ThreadSettings";
    "ThreadStartParams";
    "ThreadStartResponse";
    "TurnStartParams";
    "TurnSteerParams";
  ]

let ts_field_doc ~inline key =
  match Annotations.description_raw key with
  | Some text ->
      (if inline then "" else "\n") ^ ts_doc_comment text
  | None -> ""

(* struct body: { a: T, b?: U | null } with doc comments
   breaking lines the way ts-rs emits them *)
let ts_join_fields fields =
  let rec go = function
    | [] -> ""
    | [ field ] -> field
    | field :: (next :: _ as rest) ->
        field
        ^ (if String.length next > 0 && next.[0] = '\n' then ","
           else ", ")
        ^ go rest
  in
  go fields

let ts_struct_body fields =
  match fields with
  | [] -> "Record<string, never>"
  | first :: _ ->
      (* ts-rs: "{ a: T, b: U, }"; a leading doc comment
         breaks the line right after the brace *)
      (if String.length first > 0 && first.[0] = '\n' then "{"
       else if
         String.length first >= 3 && String.sub first 0 3 = "/**"
       then "{"
       else "{ ")
      ^ ts_join_fields fields ^ ", }"

let ts_responses_field type_name variant_name
    (f : Responses_table.field) =
  let open Responses_table in
  let key =
    match variant_name with
    | Some variant -> type_name ^ "::" ^ variant ^ "." ^ f.rust_name
    | None -> type_name ^ "." ^ f.rust_name
  in
  let ts_optional =
    Codex_appserver_schema_ts_optional_fields.mem key
  in
  (* #[serde(default, skip_serializing_if = ...)] fields are
     optional in ts-rs even without #[ts(optional)] *)
  let optional =
    ts_optional
    || (f.skip_serializing_if <> None
       && match f.requirement with Default _ -> true | _ -> false)
  in
  let ty =
    (* plain #[ts(optional)] on Option<T>: `field?: T`;
       #[ts(optional = nullable)]: `field?: T | null` *)
    if
      ts_optional
      && not
           (Codex_appserver_schema_ts_optional_fields.mem_nullable
              key)
    then
      match f.ty with T_option inner -> inner | ty -> ty
    else f.ty
  in
  Printf.sprintf "%s%s%s: %s"
    (ts_field_doc
       ~inline:(List.mem type_name ts_inline_doc_types)
       key)
    f.wire_name
    (if optional then "?" else "")
    (match key with
    | "ContentItem::OutputText.annotations"
    | "ContentItem::OutputText.logprobs" ->
        (* #[ts(type = "unknown[]")] *)
        "unknown[]"
    | _ -> ts_of_responses_ty ~key ty)

let ts_params_field type_name variant_name (f : Params_table.field) =
  let open Params_table in
  let key =
    match variant_name with
    | Some variant -> type_name ^ "::" ^ variant ^ "." ^ f.rust_name
    | None -> type_name ^ "." ^ f.rust_name
  in
  let ts_optional =
    Codex_appserver_schema_ts_optional_fields.mem key
  in
  let optional =
    ts_optional
    || (Codex_appserver_schema_skip_fields.mem key
       && match f.requirement with Default _ -> true | _ -> false)
  in
  let ty =
    if
      ts_optional
      && not
           (Codex_appserver_schema_ts_optional_fields.mem_nullable
              key)
    then
      match f.ty with T_option inner -> inner | ty -> ty
    else f.ty
  in
  Printf.sprintf "%s%s%s: %s"
    (ts_field_doc
       ~inline:(List.mem type_name ts_inline_doc_types)
       key)
    f.wire_name
    (if optional then "?" else "")
    (match key with
    | "ContentItem::OutputText.annotations"
    | "ContentItem::OutputText.logprobs" -> "unknown[]"
    | _ -> ts_of_params_ty ~key ty)

(* ts-rs #[serde(flatten)] shapes: a flattened enum or map
   intersects the own body with the inlined arms / index
   signature (body first); a flattened struct merges its
   fields into the body (struct context only; enum arms keep
   the named intersection, DynamicToolSpec) *)
let ts_json_value_expanded =
  "number | string | boolean | Array<JsonValue> | { [key in \
   string]?: JsonValue } | null"

let ts_is_enum_name name =
  match Hashtbl.find_opt responses_by_name name with
  | Some (Responses_table.Enum_def _) -> true
  | Some _ -> false
  | None -> (
      match Hashtbl.find_opt params_by_name name with
      | Some (Params_table.Enum_def _) -> true
      | _ -> false)

let ts_protocol_reference_rename parent field_rust_name body =
  if
    not
      (List.mem parent
         [ "ContentItem"; "FunctionCallOutputContentItem" ])
  then body
  else
    let url_name =
      if field_rust_name = "audio" then "audio_url" else "image_url"
    in
    let replace_all text from_name to_name =
      let buf = Buffer.create (String.length text) in
      let rec go i =
        if i >= String.length text then Buffer.contents buf
        else if
          i + String.length from_name <= String.length text
          && String.sub text i (String.length from_name) = from_name
        then begin
          Buffer.add_string buf to_name;
          go (i + String.length from_name)
        end
        else begin
          Buffer.add_char buf text.[i];
          go (i + 1)
        end
      in
      go 0
    in
    replace_all
      (replace_all body "{ url: string, }"
         ("{ " ^ url_name ^ ": string, }"))
      "{ fileId: string, }" "{ file_id: string, }"

let rec ts_body_of_name name =
  match ts_for_name name with
  | None -> None
  | Some text ->
      let prefix = "export type " ^ name ^ " = " in
      let rec find i =
        if i + String.length prefix > String.length text then None
        else if String.sub text i (String.length prefix) = prefix
        then Some (i + String.length prefix)
        else find (i + 1)
      in
      (match find 0 with
      | Some start ->
          let body =
            String.sub text start (String.length text - start)
          in
          let body =
            if
              String.length body >= 2
              && String.sub body (String.length body - 2) 2 = ";\n"
            then String.sub body 0 (String.length body - 2)
            else body
          in
          Some body
      | None -> None)

(* intersection part for a flatten field, or None when the
   field merges fields instead (struct context) *)
and ts_flatten_intersect_responses ~struct_context parent
    (f : Responses_table.field) =
  let open Responses_table in
  match f.ty with
  | T_map_any ->
      Some
        ("({ [key in string]?: " ^ ts_json_value_expanded ^ " })")
  | T_map (_, value) ->
      let value_ts =
        match value with
        | T_any -> ts_json_value_expanded
        | T_named key -> (
            match ts_body_of_name (bare_name key) with
            | Some body -> body
            | None -> ts_of_responses_ty value)
        | _ -> ts_of_responses_ty value
      in
      Some ("({ [key in string]?: " ^ value_ts ^ " })")
  | T_named key | T_app (key, _) ->
      let name = bare_name key in
      if ts_is_enum_name name then
        match ts_body_of_name name with
        | Some body ->
            Some
              ("("
              ^ ts_protocol_reference_rename parent f.rust_name body
              ^ ")")
        | None -> Some name
      else if struct_context then None
      else Some name
  | ty -> Some (ts_of_responses_ty ty)

and ts_flatten_intersect_params ~struct_context parent
    (f : Params_table.field) =
  let open Params_table in
  match f.ty with
  | T_map_any ->
      Some
        ("({ [key in string]?: " ^ ts_json_value_expanded ^ " })")
  | T_map (_, value) ->
      let value_ts =
        match value with
        | T_any -> ts_json_value_expanded
        | T_named key -> (
            match ts_body_of_name (bare_name key) with
            | Some body -> body
            | None -> ts_of_params_ty value)
        | _ -> ts_of_params_ty value
      in
      Some ("({ [key in string]?: " ^ value_ts ^ " })")
  | T_named key ->
      let name = bare_name key in
      if ts_is_enum_name name then
        match ts_body_of_name name with
        | Some body ->
            Some
              ("("
              ^ ts_protocol_reference_rename parent f.rust_name body
              ^ ")")
        | None -> Some name
      else if struct_context then None
      else Some name
  | ty -> Some (ts_of_params_ty ty)

(* merged fields for a flattened struct in struct context *)
and ts_flatten_merge_fields_responses (f : Responses_table.field) =
  let open Responses_table in
  match f.ty with
  | T_named key | T_app (key, _) -> (
      let name = bare_name key in
      match Hashtbl.find_opt responses_by_name name with
      | Some (Struct_def d) ->
          List.map
            (fun (inner : field) ->
              ts_responses_field d.name None inner)
            (List.filter
               (fun (inner : field) ->
                 not inner.skip_serializing
                 && inner.requirement <> Flatten)
               d.fields)
      | _ -> (
          match Hashtbl.find_opt params_by_name name with
          | Some (Params_table.Struct_def d) ->
              List.map
                (fun (inner : Params_table.field) ->
                  ts_params_field d.name None inner)
                (List.filter
                   (fun (inner : Params_table.field) ->
                     inner.requirement <> Params_table.Flatten)
                   d.fields)
          | _ -> []))
  | _ -> []

and ts_flatten_merge_fields_params (f : Params_table.field) =
  let open Params_table in
  match f.ty with
  | T_named key -> (
      let name = bare_name key in
      match Hashtbl.find_opt params_by_name name with
      | Some (Struct_def d) ->
          List.map
            (fun (inner : field) -> ts_params_field d.name None inner)
            (List.filter
               (fun (inner : field) -> inner.requirement <> Flatten)
               d.fields)
      | _ -> (
          match Hashtbl.find_opt responses_by_name name with
          | Some (Responses_table.Struct_def d) ->
              List.map
                (fun (inner : Responses_table.field) ->
                  ts_responses_field d.name None inner)
                (List.filter
                   (fun (inner : Responses_table.field) ->
                     not inner.skip_serializing
                     && inner.requirement <> Responses_table.Flatten)
                   d.fields)
          | _ -> []))
  | _ -> []

and ts_for_name name =
  match Hashtbl.find_opt responses_by_name name with
  | Some def -> (
      let open Responses_table in
      match def with
      | Struct_def d ->
          let flatten_fields, plain_fields =
            List.partition
              (fun (f : field) -> f.requirement = Flatten)
              (List.filter
                 (fun (f : field) -> not f.skip_serializing)
                 d.fields)
          in
          let env = List.combine d.type_params d.type_defaults in
          let fields =
            List.map
              (fun (f : field) ->
                ts_responses_field d.name None
                  { f with ty = subst_responses_ty env f.ty })
              plain_fields
          in
          let body =
            match flatten_fields with
            | [] -> ts_struct_body fields
            | flats ->
                let merged =
                  List.concat_map
                    (fun (f : field) ->
                      ts_flatten_merge_fields_responses
                        { f with ty = subst_responses_ty env f.ty })
                    flats
                in
                let intersects =
                  List.filter_map
                    (fun (f : field) ->
                      ts_flatten_intersect_responses
                        ~struct_context:true d.name
                        { f with ty = subst_responses_ty env f.ty })
                    flats
                in
                let own = ts_struct_body (fields @ merged) in
                if intersects = [] then own
                else if fields = [] && merged = [] then
                  (* flatten-only struct: no intersection parens *)
                  String.concat " & "
                    (List.map
                       (fun part ->
                         if
                           String.length part >= 2
                           && part.[0] = '('
                           && part.[String.length part - 1] = ')'
                         then
                           String.sub part 1 (String.length part - 2)
                         else part)
                       intersects)
                else own ^ " & " ^ String.concat " & " intersects
          in
          Some
            (ts_type_doc d.name
            ^ Printf.sprintf "export type %s = %s;\n" d.name body)
      | Enum_def d ->
          let arms =
            List.filter_map
              (fun (v : variant) ->
                if v.v_skip_serializing then None
                else
                  Some
                    (match (d.tagging, v.v_kind) with
                     | Internal tag, V_unit ->
                         Printf.sprintf "{ \"%s\": \"%s\" }" tag v.v_wire
                     | Internal tag, V_struct fields ->
                         let visible =
                           List.filter
                             (fun (f : field) ->
                               not f.skip_serializing
                               && f.requirement <> Flatten)
                             fields
                         in
                         let flat_tys =
                           List.filter_map
                             (fun (f : field) ->
                               if f.requirement = Flatten then
                                 ts_flatten_intersect_responses
                                   ~struct_context:false d.name f
                               else None)
                             fields
                         in
                         let body =
                           Printf.sprintf "{ \"%s\": \"%s\"%s }" tag
                             v.v_wire
                             (match visible with
                              | [] -> ""
                              | _ ->
                                  ", "
                                  ^ ts_join_fields
                                      (List.map
                                         (fun (f : field) ->
                                           ts_responses_field d.name
                                             (Some v.v_rust) f)
                                         visible)
                                  ^ ",")
                         in
                         if flat_tys = [] then body
                         else
                           body ^ " & " ^ String.concat " & " flat_tys
                     | Internal tag, V_tuple [ ty ] ->
                         Printf.sprintf "{ \"%s\": \"%s\" } & %s" tag
                           v.v_wire (ts_of_responses_ty ty)
                     | Untagged, V_unit ->
                         Printf.sprintf "\"%s\"" v.v_wire
                     | Untagged, V_tuple [ ty ] -> ts_of_responses_ty ty
                     | Untagged, V_tuple tys ->
                         "["
                         ^ String.concat ", "
                             (List.map ts_of_responses_ty tys)
                         ^ "]"
                     | Untagged, V_struct fields ->
                         ts_struct_body
                           (List.map
                              (fun (f : field) ->
                                ts_responses_field d.name
                                  (Some v.v_rust) f)
                              (List.filter
                                 (fun (f : field) ->
                                   not f.skip_serializing)
                                 fields))
                     | _, V_unit -> Printf.sprintf "\"%s\"" v.v_wire
                     | _, V_tuple [ ty ] ->
                         Printf.sprintf "{ \"%s\": %s }" v.v_wire
                           (ts_of_responses_ty ty)
                     | _, V_tuple tys ->
                         Printf.sprintf "{ \"%s\": [%s] }" v.v_wire
                           (String.concat ", "
                              (List.map ts_of_responses_ty tys))
                     | _, V_struct fields ->
                         Printf.sprintf "{ \"%s\": %s }" v.v_wire
                           (ts_struct_body
                              (List.map
                                 (fun (f : field) ->
                                   ts_responses_field d.name
                                     (Some v.v_rust) f)
                                 (List.filter
                                    (fun (f : field) ->
                                      not f.skip_serializing)
                                    fields)))))
              d.variants
          in
          let arms =
            if d.name = "ApprovalsReviewer" then
              arms @ [ "\"guardian_subagent\"" ]
            else arms
          in
          Some
            (ts_type_doc d.name
            ^ Printf.sprintf "export type %s = %s;\n" d.name
                (String.concat " | " arms))
      | Alias_def d ->
          Some
            (ts_type_doc d.name
            ^ Printf.sprintf "export type %s = %s;\n" d.name
                (ts_of_responses_ty d.target))
      | Tuple_struct_def d ->
          let body =
            match d.types with
            | [ ty ] when d.transparent -> ts_of_responses_ty ty
            | tys ->
                "["
                ^ String.concat ", " (List.map ts_of_responses_ty tys)
                ^ "]"
          in
          Some
            (ts_type_doc d.name
            ^ Printf.sprintf "export type %s = %s;\n" d.name body)
      | Unit_struct_def d ->
          Some
            (ts_type_doc d.name
            ^ Printf.sprintf "export type %s = null;\n" d.name))
  | None -> (
      match Hashtbl.find_opt params_by_name name with
      | Some def -> (
          let open Params_table in
          match def with
          | Struct_def d ->
              let flatten_fields, plain_fields =
                List.partition
                  (fun (f : field) -> f.requirement = Flatten)
                  d.fields
              in
              let fields =
                List.map
                  (fun (f : field) -> ts_params_field d.name None f)
                  plain_fields
              in
              let body =
                match flatten_fields with
                | [] -> ts_struct_body fields
                | flats ->
                    let merged =
                      List.concat_map ts_flatten_merge_fields_params
                        flats
                    in
                    let intersects =
                      List.filter_map
                        (ts_flatten_intersect_params
                           ~struct_context:true d.name)
                        flats
                    in
                    let own = ts_struct_body (fields @ merged) in
                    if intersects = [] then own
                    else if fields = [] && merged = [] then
                      String.concat " & "
                        (List.map
                           (fun part ->
                             if
                               String.length part >= 2
                               && part.[0] = '('
                               && part.[String.length part - 1] = ')'
                             then
                               String.sub part 1
                                 (String.length part - 2)
                             else part)
                           intersects)
                    else own ^ " & " ^ String.concat " & " intersects
              in
              Some
                (ts_type_doc d.name
                ^ Printf.sprintf "export type %s = %s;\n" d.name body)
          | Enum_def d ->
              let arms =
                List.map
                  (fun (v : variant) ->
                    match (d.tagging, v.v_kind) with
                    | Internal tag, V_unit ->
                        Printf.sprintf "{ \"%s\": \"%s\" }" tag v.v_wire
                    | Internal tag, V_struct fields ->
                        let plain_fields =
                          List.filter
                            (fun (f : field) ->
                              f.requirement <> Flatten)
                            fields
                        in
                        let flat_tys =
                          List.filter_map
                            (fun (f : field) ->
                              if f.requirement = Flatten then
                                ts_flatten_intersect_params
                                  ~struct_context:false d.name f
                              else None)
                            fields
                        in
                        let body =
                          Printf.sprintf "{ \"%s\": \"%s\"%s }" tag
                            v.v_wire
                            (match plain_fields with
                             | [] -> ""
                             | _ ->
                                 ", "
                                 ^ ts_join_fields
                                     (List.map
                                        (fun (f : field) ->
                                          ts_params_field d.name
                                            (Some v.v_rust) f)
                                        plain_fields)
                                 ^ ",")
                        in
                        if flat_tys = [] then body
                        else body ^ " & " ^ String.concat " & " flat_tys
                    | Internal tag, V_tuple [ ty ] ->
                        Printf.sprintf "{ \"%s\": \"%s\" } & %s" tag
                          v.v_wire (ts_of_params_ty ty)
                    | Untagged, V_unit ->
                        Printf.sprintf "\"%s\"" v.v_wire
                    | Untagged, V_tuple [ ty ] -> ts_of_params_ty ty
                    | Untagged, V_tuple tys ->
                        "["
                        ^ String.concat ", "
                            (List.map ts_of_params_ty tys)
                        ^ "]"
                    | Untagged, V_struct fields ->
                        ts_struct_body
                          (List.map
                             (fun (f : field) ->
                               ts_params_field d.name (Some v.v_rust) f)
                             fields)
                    | _, V_unit -> Printf.sprintf "\"%s\"" v.v_wire
                    | _, V_tuple [ ty ] ->
                        Printf.sprintf "{ \"%s\": %s }" v.v_wire
                          (ts_of_params_ty ty)
                    | _, V_tuple tys ->
                        Printf.sprintf "{ \"%s\": [%s] }" v.v_wire
                          (String.concat ", "
                             (List.map ts_of_params_ty tys))
                    | _, V_struct fields ->
                        Printf.sprintf "{ \"%s\": %s }" v.v_wire
                          (ts_struct_body
                             (List.map
                                (fun (f : field) ->
                                  ts_params_field d.name
                                    (Some v.v_rust) f)
                                fields)))
                  d.variants
              in
              let arms =
                if d.name = "ApprovalsReviewer" then
                  arms @ [ "\"guardian_subagent\"" ]
                else arms
              in
              Some
                (ts_type_doc d.name
                ^ Printf.sprintf "export type %s = %s;\n" d.name
                    (String.concat " | " arms))
          | Alias_def d ->
              Some
                (ts_type_doc d.name
                ^ Printf.sprintf "export type %s = %s;\n" d.name
                    (ts_of_params_ty d.target))
          | Tuple_struct_def d ->
              let body =
                match d.types with
                | [ ty ] -> ts_of_params_ty ty
                | tys ->
                    "["
                    ^ String.concat ", "
                        (List.map ts_of_params_ty tys)
                    ^ "]"
              in
              Some
                (ts_type_doc d.name
                ^ Printf.sprintf "export type %s = %s;\n" d.name body))
      | None -> (
          match name with
          | "AbsolutePathBuf" | "AgentPath" | "LegacyAppPathString"
          | "PathUri" | "ReasoningEffort" | "ThreadId" | "GitSha"
          | "ThreadSource" ->
              Some
                (ts_type_doc name
                ^ Printf.sprintf "export type %s = string;\n" name)
          | "ExecPolicyAmendment" ->
              Some
                (ts_type_doc name
                ^ "export type ExecPolicyAmendment = \
                   Array<string>;\n")
          | "DesktopOnboardingEntrypoint" ->
              Some
                "export type DesktopOnboardingEntrypoint = \
                 \"life_sciences\";\n"
          | "JsonValue" ->
              Some
                "export type JsonValue = number | string | boolean \
                 | Array<JsonValue> | { [key in string]?: \
                 JsonValue } | null;\n"
          | _ -> (
              match Hashtbl.find_opt notification_by_name name with
              | Some fields ->
                  let open Codex_appserver_schema_notification_payloads in
                  let body_fields =
                    List.filter_map
                      (fun (f : field) ->
                        if f.skip_serializing then None
                        else
                          let wire =
                            if f.rename <> "" then f.rename
                            else if f.rename_all = "camelCase" then
                              camel_case f.rust_name
                            else f.rust_name
                          in
                          let optional =
                            Codex_appserver_schema_ts_optional_fields
                            .mem (name ^ "." ^ f.rust_name)
                          in
                          Some
                            (Printf.sprintf "%s%s%s: %s"
                               (ts_field_doc ~inline:false
                                  (name ^ "." ^ f.rust_name))
                               wire
                               (if optional then "?" else "")
                               (let rec ts_of_rust text =
                                  let text = String.trim text in
                                  let strip prefix =
                                    if
                                      String.length text
                                      > String.length prefix
                                      && String.sub text 0
                                           (String.length prefix)
                                         = prefix
                                      && text.[String.length text - 1]
                                         = '>'
                                    then
                                      Some
                                        (String.sub text
                                           (String.length prefix)
                                           (String.length text
                                            - String.length prefix - 1))
                                    else None
                                  in
                                  match strip "Option<" with
                                  | Some inner ->
                                      if
                                        optional
                                        && not
                                             (Codex_appserver_schema_ts_optional_fields
                                              .mem_nullable
                                                (name ^ "." ^ f.rust_name))
                                      then ts_of_rust inner
                                      else ts_of_rust inner ^ " | null"
                                  | None -> (
                                      match strip "Vec<" with
                                      | Some inner ->
                                          "Array<" ^ ts_of_rust inner
                                          ^ ">"
                                      | None -> (
                                          match strip "Box<" with
                                          | Some inner -> ts_of_rust inner
                                          | None -> (
                                              match text with
                                              | "String" | "&str"
                                              | "PathBuf" | "Uuid" ->
                                                  "string"
                                              | "bool" -> "boolean"
                                              | "i8" | "i16" | "i32"
                                              | "i64" | "i128" | "isize"
                                              | "u8" | "u16" | "u32"
                                              | "u64" | "u128" | "usize"
                                              | "f32" | "f64" ->
                                                  "number"
                                              | "Value" | "JsonValue" ->
                                                  "JsonValue"
                                              | _ ->
                                                  let bare =
                                                    match
                                                      String.rindex_opt
                                                        text ':'
                                                    with
                                                    | Some i ->
                                                        String.sub text
                                                          (i + 1)
                                                          (String.length
                                                             text - i - 1)
                                                    | None -> text
                                                  in
                                                  bare)))
                                in
                                ts_of_rust f.rust_type)))
                      fields
                  in
                  Some
                    (ts_type_doc name
                    ^ Printf.sprintf "export type %s = %s;\n" name
                        (ts_struct_body body_fields))
              | None -> None)))

let ts_namespace_of_file file =
  let rec contains i =
    if i + 4 > String.length file then false
    else if String.sub file i 4 = "/v2/" then true
    else contains (i + 1)
  in
  if contains 0 then "v2" else ""

(* referenced type names inside a descriptor *)
let ts_referenced_names name =
  let acc = ref [] in
  let add n =
    let bare = bare_name n in
    if bare <> "" && not (List.mem bare !acc) then acc := bare :: !acc
  in
  let rec from_responses_ty (ty : Responses_table.ty) =
    let open Responses_table in
    match ty with
    | T_named key | T_app (key, _) -> add key
    | T_custom custom ->
        if List.mem custom ts_custom_names then add custom
    | T_any -> add "JsonValue"
    | T_option inner | T_vec inner | T_set inner
    | T_array (inner, _) ->
        from_responses_ty inner
    | T_map (key, value) ->
        from_responses_ty key;
        from_responses_ty value
    | T_tuple items -> List.iter from_responses_ty items
    | _ -> ()
  in
  let rec from_params_ty (ty : Params_table.ty) =
    let open Params_table in
    match ty with
    | T_named key -> add key
    | T_custom custom ->
        if List.mem custom ts_custom_names then add custom
    | T_any -> add "JsonValue"
    | T_option inner | T_vec inner | T_set inner
    | T_array (inner, _) ->
        from_params_ty inner
    | T_map (key, value) ->
        from_params_ty key;
        from_params_ty value
    | T_tuple items -> List.iter from_params_ty items
    | _ -> ()
  in
  (match Hashtbl.find_opt responses_by_name name with
   | Some def -> (
       let open Responses_table in
       match def with
       | Struct_def d ->
           List.iter
             (fun (f : field) -> from_responses_ty f.ty)
             d.fields;
           List.iter
             (function
               | Some ty -> from_responses_ty ty | None -> ())
             d.type_defaults
       | Enum_def d ->
           List.iter
             (fun (v : variant) ->
               match v.v_kind with
               | V_unit -> ()
               | V_tuple tys -> List.iter from_responses_ty tys
               | V_struct fields ->
                   List.iter
                     (fun (f : field) -> from_responses_ty f.ty)
                     fields)
             d.variants
       | Alias_def d -> from_responses_ty d.target
       | Tuple_struct_def d -> List.iter from_responses_ty d.types
       | Unit_struct_def _ -> ())
   | None -> (
       match Hashtbl.find_opt params_by_name name with
       | Some def -> (
           let open Params_table in
           match def with
           | Struct_def d ->
               List.iter (fun (f : field) -> from_params_ty f.ty) d.fields
           | Enum_def d ->
               List.iter
                 (fun (v : variant) ->
                   match v.v_kind with
                   | V_unit -> ()
                   | V_tuple tys -> List.iter from_params_ty tys
                   | V_struct fields ->
                       List.iter
                         (fun (f : field) -> from_params_ty f.ty)
                         fields)
                 d.variants
           | Alias_def d -> from_params_ty d.target
           | Tuple_struct_def d -> List.iter from_params_ty d.types)
       | None -> (
           match Hashtbl.find_opt notification_by_name name with
           | Some fields ->
               let open Codex_appserver_schema_notification_payloads in
               List.iter
                 (fun (f : field) ->
                   (* capitalized identifiers in the rust type *)
                   let text = f.rust_type in
                   let n = String.length text in
                   let rec scan i =
                     if i < n then begin
                       let c = text.[i] in
                       if c >= 'A' && c <= 'Z' then begin
                         let j = ref i in
                         while
                           !j < n
                           &&
                           let c = text.[!j] in
                           (c >= 'A' && c <= 'Z')
                           || (c >= 'a' && c <= 'z')
                           || (c >= '0' && c <= '9')
                           || c = '_'
                         do
                           incr j
                         done;
                         let ident = String.sub text i (!j - i) in
                         if
                           not
                             (List.mem ident
                                [ "Option"; "Vec"; "Box"; "String" ])
                         then add ident;
                         scan !j
                       end
                       else scan (i + 1)
                     end
                   in
                   scan 0)
                 fields
           | None -> ())));
  !acc

let ts_namespace_of_name ~payload_namespace name =
  match name with
  | "AbsolutePathBuf" | "AgentPath" | "LegacyAppPathString"
  | "PathUri" | "ReasoningEffort" | "ThreadId" | "GitSha"
  | "ExecPolicyAmendment" | "RequestId" ->
      ""
  | "ThreadSource" | "DesktopOnboardingEntrypoint" | "CodexErrorInfo"
  | "HookEventName" | "HookHandlerType" | "HookExecutionMode"
  | "HookScope" | "HookSource" | "HookTrustStatus" | "HookRunStatus"
  | "HookOutputEntryKind" | "CommandExecutionSource"
  | "McpAuthStatus" | "McpServerStartupFailureReason"
  | "McpServerConnectionStatus" | "ModelRerouteReason"
  | "ModelVerification" | "NetworkApprovalProtocol"
  | "FileSystemAccessMode" | "NetworkPolicyRuleAction"
  | "PermissionGrantScope" | "ThreadGoalStatus" ->
      "v2"
  | _ when Codex_appserver_schema_ts_namespaces.is_v2 name -> "v2"
  | "JsonValue" -> "serde_json"
  | _ -> (
      match Hashtbl.find_opt responses_by_name name with
      | Some def ->
          let file =
            match def with
            | Responses_table.Struct_def d -> d.file
            | Responses_table.Enum_def d -> d.file
            | Responses_table.Alias_def d -> d.file
            | Responses_table.Tuple_struct_def d -> d.file
            | Responses_table.Unit_struct_def d -> d.file
          in
          ts_namespace_of_file file
      | None -> (
          match Hashtbl.find_opt params_by_name name with
          | Some def ->
              ts_namespace_of_file (Params_table.def_file def)
          | None -> payload_namespace))

(* export set: closure from payload + envelope roots *)
let ts_all_type_names ~experimental =
  let roots =
    payload_type_names ~experimental:true
    |> List.map (fun (namespace, name) ->
           ((if namespace = "v2" then "v2" else ""), name))
  in
  let envelope_roots =
    [
      "ClientRequest";
      "ServerRequest";
      "ClientNotification";
      "ServerNotification";
      "ServerNotificationEnvelope";
      "RequestId";
    ]
  in
  let seen = Hashtbl.create 1024 in
  let result = ref [] in
  let queue = ref roots in
  List.iter (fun name -> queue := ("", name) :: !queue) envelope_roots;
  (* envelope arm payloads are roots too *)
  List.iter
    (fun (r : Methods.client_request) ->
      queue :=
        ( (if String.length r.params_type > 4
             && String.sub r.params_type 0 4 = "v2::"
           then "v2"
           else ""),
          bare_name r.params_type )
        :: !queue)
    Methods.client_requests;
  List.iter
    (fun (r : Methods.server_request) ->
      queue := ("", bare_name r.params_type) :: !queue)
    Methods.server_requests;
  List.iter
    (fun (n : Methods.server_notification) ->
      queue :=
        ( (if String.length n.payload_type > 4
             && String.sub n.payload_type 0 4 = "v2::"
           then "v2"
           else ""),
          bare_name n.payload_type )
        :: !queue)
    Methods.server_notifications;
  while !queue <> [] do
    let payload_namespace, name = List.hd !queue in
    queue := List.tl !queue;
    if name <> "" && name <> "()" && not (Hashtbl.mem seen name) then begin
      Hashtbl.add seen name ();
      let namespace =
        ts_namespace_of_name ~payload_namespace name
      in
      result := (namespace, name) :: !result;
      List.iter
        (fun ref_name -> queue := (namespace, ref_name) :: !queue)
        (ts_referenced_names name)
    end
  done;
  let result = List.rev !result in
  if experimental then result
  else
    List.filter
      (fun (_, name) ->
        not (List.mem name experimental_method_type_names))
      result

let ts_imports ~namespace ~self_name ~known body =
  (* doc comments mention type names that are not references;
     ts-rs imports only real type references *)
  let body =
    let buf = Buffer.create (String.length body) in
    let n = String.length body in
    let rec go i =
      if i < n then
        if
          i + 2 < n && body.[i] = '/' && body.[i + 1] = '*'
          && body.[i + 2] = '*'
        then
          let rec skip j =
            if j + 1 < n && body.[j] = '*' && body.[j + 1] = '/'
            then go (j + 2)
            else if j < n then skip (j + 1)
          in
          skip (i + 3)
        else begin
          Buffer.add_char buf body.[i];
          go (i + 1)
        end
    in
    go 0;
    Buffer.contents buf
  in
  let identifiers = Hashtbl.create 64 in
  let n = String.length body in
  let rec scan i =
    if i < n then begin
      let c = body.[i] in
      if (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || c = '_' then
        let j = ref i in
        while
          !j < n
          &&
          let c = body.[!j] in
          (c >= 'A' && c <= 'Z')
          || (c >= 'a' && c <= 'z')
          || (c >= '0' && c <= '9')
          || c = '_'
        do
          incr j
        done;
        Hashtbl.replace identifiers (String.sub body i (!j - i)) ();
        scan !j
      else scan (i + 1)
    end
  in
  scan 0;
  Hashtbl.fold
    (fun name () acc ->
      if name = self_name then acc
      else
        match Hashtbl.find_opt known name with
        | None -> acc
        | Some target_namespace ->
            (* dual-namespace types (protocol root + app-server
               v2 twins) resolve in the referencing namespace *)
            let target_namespace =
              (* WebSearchItem (root) references the v2 twin:
                 ext/items WebSearchAction keeps the v2 TS path
                 because the root name is the Responses action *)
              if self_name = "WebSearchItem" && name = "WebSearchAction"
              then "v2"
              else if
                List.mem name
                  [
                    "SessionSource";
                    "ExecPolicyAmendment";
                    "NetworkPolicyAmendment";
                    "NetworkPolicyRuleAction";
                    "WebSearchAction";
                  ]
              then namespace
              else target_namespace
            in
            let path =
              match (namespace, target_namespace) with
              | "", "" -> "./" ^ name
              | "", "v2" -> "./v2/" ^ name
              | "", "serde_json" -> "./serde_json/" ^ name
              | "v2", "" -> "../" ^ name
              | "v2", "serde_json" -> "../serde_json/" ^ name
              | _ -> "./" ^ name
            in
            ( path,
              Printf.sprintf "import type { %s } from \"%s\";\n" name
                path )
            :: acc)
    identifiers []
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  |> List.map snd
  |> String.concat ""

let generate_ts ~out_dir ~experimental : (int, string) result =
  try
    ensure_dir out_dir;
    let header =
      Goldens.Constants.generated_ts_header
      ^ "// This file was generated by [ts-rs]\
         (https://github.com/Aleph-Alpha/ts-rs). Do not edit this \
         file manually.\n"
    in
    let all_names = ts_all_type_names ~experimental in
    let known = Hashtbl.create 1024 in
    List.iter
      (fun (namespace, name) -> Hashtbl.replace known name namespace)
      all_names;
    let written = ref [] in
    let envelope_body name =
      let arms requests =
        String.concat " | "
          (List.map
             (fun (wire, params_type) ->
               let _, params_name = split_qualified params_type in
               let params_ts =
                 if params_name = "" || params_name = "()" then
                   "undefined"
                 else params_name
               in
               Printf.sprintf
                 "{ \"method\": \"%s\", id: RequestId, params: %s, }"
                 wire params_ts)
             requests)
      in
      match name with
      | "RequestId" -> Some "export type RequestId = string | number;\n"
      | "ClientNotification" ->
          Some
            "export type ClientNotification = { \"method\": \
             \"initialized\" };\n"
      | "ClientRequest" ->
          Some
            (Printf.sprintf "export type ClientRequest =%s;\n"
               (arms
                  (List.filter_map
                     (fun (r : Methods.client_request) ->
                       if experimental || r.experimental = None then
                         Some (r.wire, r.params_type)
                       else None)
                     Methods.client_requests)))
      | "ServerRequest" ->
          Some
            (Printf.sprintf
               "/**\n\
                * Request initiated from the server and sent to \
                the client.\n\
                */\n\
                export type ServerRequest =%s;\n"
               (arms
                  (List.map
                     (fun (r : Methods.server_request) ->
                       (r.wire, r.params_type))
                     Methods.server_requests)))
      | "ServerNotification" | "ServerNotificationEnvelope" ->
          let union =
            String.concat " | "
              (List.filter_map
                 (fun (n : Methods.server_notification) ->
                   if experimental || n.experimental = None then
                     let _, payload = split_qualified n.payload_type in
                     Some
                       (Printf.sprintf
                          "{ \"method\": \"%s\", \"params\": %s }"
                          n.wire payload)
                   else None)
                 Methods.server_notifications)
          in
          if name = "ServerNotification" then
            Some
              (Printf.sprintf "export type ServerNotification = %s;\n"
                 union)
          else
            Some
              (Printf.sprintf
                 "export type ServerNotificationEnvelope = {\n\
                  /**\n * Unix timestamp (in milliseconds) when \
                  app-server emitted this notification.\n *\n * \
                  Optional so clients can decode notifications \
                  from older app-server\n * versions. Current \
                  app-server versions always populate it.\n */\n\
                  emittedAtMs?: number, } & (%s);\n"
                 union)
      | _ -> None
    in
    List.iter
      (fun (namespace, name) ->
        match
          match envelope_body name with
          | Some _ as body -> body
          | None -> ts_for_name name
        with
        | None -> ()
        | Some body ->
            let relative =
              if namespace = "" then name ^ ".ts"
              else namespace ^ "/" ^ name ^ ".ts"
            in
            let imports =
              ts_imports ~namespace ~self_name:name ~known body
            in
            let contents =
              header ^ imports
              ^ (if imports = "" then "\n" else "\n")
              ^ body
            in
            write_file (Filename.concat out_dir relative) contents;
            written := (namespace, name) :: !written)
      all_names;
    (* Dual-namespace twins: protocol (root) and app-server
       (v2) types sharing a name with different shapes
       (SessionSource lowercase/mcp/internal vs camelCase/
       appServer/subAgent; WebSearchAction snake/optional vs
       camel/required; ExecPolicyAmendment transparent
       Array<string> in both, doc only at root;
       NetworkPolicy* identical in both).  The name-keyed
       closure above emits only one; write both twins
       verbatim from their source definitions. *)
    let dual_exports =
      [
        ( "",
          "SessionSource",
          "import type { InternalSessionSource } from \
           \"./InternalSessionSource\";\n\
           import type { SubAgentSource } from \
           \"./SubAgentSource\";\n",
          "export type SessionSource = \"cli\" | \"vscode\" | \
           \"exec\" | \"mcp\" | { \"custom\": string } | \
           { \"internal\": InternalSessionSource } | \
           { \"subagent\": SubAgentSource } | \"unknown\";\n" );
        ( "v2",
          "SessionSource",
          "import type { SubAgentSource } from \
           \"../SubAgentSource\";\n",
          "export type SessionSource = \"cli\" | \"vscode\" | \
           \"exec\" | \"appServer\" | { \"custom\": string } | \
           { \"subAgent\": SubAgentSource } | \"unknown\";\n" );
        ( "",
          "ExecPolicyAmendment",
          "",
          "/**\n\
           \ * Proposed execpolicy change to allow commands \
           starting with this prefix.\n\
           \ *\n\
           \ * The `command` tokens form the prefix that would \
           be added as an execpolicy\n\
           \ * `prefix_rule(..., decision=\"allow\")`, letting \
           the agent bypass approval for\n\
           \ * commands that start with this token sequence.\n\
           \ */\n\
           export type ExecPolicyAmendment = Array<string>;\n" );
        ( "v2",
          "ExecPolicyAmendment",
          "",
          "export type ExecPolicyAmendment = Array<string>;\n" );
        ( "",
          "NetworkPolicyAmendment",
          "import type { NetworkPolicyRuleAction } from \
           \"./NetworkPolicyRuleAction\";\n",
          "export type NetworkPolicyAmendment = { host: string, \
           action: NetworkPolicyRuleAction, };\n" );
        ( "",
          "NetworkPolicyRuleAction",
          "",
          "export type NetworkPolicyRuleAction = \"allow\" | \
           \"deny\";\n" );
        ( "",
          "WebSearchAction",
          "",
          "export type WebSearchAction = { \"type\": \"search\", \
           query?: string, queries?: Array<string>, } | \
           { \"type\": \"open_page\", url?: string, } | \
           { \"type\": \"find_in_page\", url?: string, \
           pattern?: string, } | { \"type\": \"other\" };\n" );
        ( "v2",
          "WebSearchAction",
          "",
          "export type WebSearchAction = { \"type\": \"search\", \
           query: string | null, queries: Array<string> | null, } \
           | { \"type\": \"openPage\", url: string | null, } | \
           { \"type\": \"findInPage\", url: string | null, \
           pattern: string | null, } | { \"type\": \"other\" };\n"
        );
      ]
    in
    List.iter
      (fun (namespace, name, imports, body) ->
        let relative =
          if namespace = "" then name ^ ".ts"
          else namespace ^ "/" ^ name ^ ".ts"
        in
        write_file (Filename.concat out_dir relative)
          (header ^ imports ^ "\n" ^ body);
        if not (List.mem (namespace, name) !written) then
          written := (namespace, name) :: !written)
      dual_exports;
    let index_for namespace =
      Goldens.Constants.generated_ts_header
      ^ String.concat ""
          (!written
          |> List.filter (fun (ns, _) -> ns = namespace)
          |> List.map snd
          |> List.sort String.compare
          |> List.map (fun name ->
                 Printf.sprintf "export type { %s } from \"./%s\";\n"
                   name name))
    in
    write_file (Filename.concat out_dir "index.ts")
      (index_for "" ^ "export * as v2 from \"./v2\";\n");
    write_file
      (Filename.concat out_dir "v2/index.ts")
      (index_for "v2");
    Ok (List.length !written + 2)
  with
  | Unix.Unix_error (err, fn, arg) ->
      Error
        (Printf.sprintf "Failed to write TypeScript schema: %s (%s %s)"
           (Unix.error_message err) fn arg)
  | Sys_error message -> Error message
