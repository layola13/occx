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
let pretty_json value =
  let value = Goldens.Json_generation.sort_all_objects value in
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
  | T_string | T_custom _ -> J.Object [ ("type", J.String "string") ]
  | T_bool -> J.Object [ ("type", J.String "boolean") ]
  | T_int kind -> int_schema kind
  | T_float kind -> float_schema kind
  | T_unit -> J.Object [ ("type", J.String "null") ]
  | T_any | T_map_any | T_number | T_param _ -> J.Object []
  | T_option inner -> (
      match schema_of_responses_ty inner with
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
  | T_named key ->
      J.Object
        [
          ( "$ref",
            J.String ("#/definitions/" ^ bare_name key) );
        ]
  | T_app (key, _) ->
      J.Object
        [ ("$ref", J.String ("#/definitions/" ^ bare_name key)) ]

let rec schema_of_params_ty (ty : Params_table.ty) : J.t =
  let open Params_table in
  match ty with
  | T_string | T_custom _ -> J.Object [ ("type", J.String "string") ]
  | T_bool -> J.Object [ ("type", J.String "boolean") ]
  | T_int kind -> int_schema kind
  | T_float kind -> float_schema kind
  | T_unit -> J.Object [ ("type", J.String "null") ]
  | T_any | T_map_any | T_number -> J.Object []
  | T_option inner -> (
      match schema_of_params_ty inner with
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
  | T_named name ->
      J.Object
        [ ("$ref", J.String ("#/definitions/" ^ bare_name name)) ]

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

let struct_schema ?(additional_properties = false) ?description
    ~title fields required =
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
   {enum: [...], type: string} arm (no title) at the position
   of the first unit variant *)
let group_unit_arms arms =
  let unit_wire = function
    | J.Object fields -> (
        match
          ( List.assoc_opt "enum" fields,
            List.assoc_opt "type" fields,
            List.assoc_opt "properties" fields )
        with
        | Some (J.Array [ J.String wire ]), Some (J.String "string"), None
          ->
            Some wire
        | _ -> None)
    | _ -> None
  in
  let wires = List.filter_map unit_wire arms in
  if List.length wires < 2 then arms
  else
    let emitted = ref false in
    List.filter_map
      (fun arm ->
        match unit_wire arm with
        | Some _ ->
            if !emitted then None
            else begin
              emitted := true;
              Some
                (J.Object
                   [
                     ( "enum",
                       J.Array (List.map (fun w -> J.String w) wires) );
                     ("type", J.String "string");
                   ])
            end
        | None -> Some arm)
      arms

let capitalize_first text =
  if text = "" then text
  else
    String.make 1 (Char.uppercase_ascii text.[0])
    ^ String.sub text 1 (String.length text - 1)

(* schemars arm title: Variant + Type; tag property title adds
   the capitalized tag name *)
let arm_title type_name variant = variant ^ type_name

let tag_title type_name variant tag =
  variant ^ type_name ^ capitalize_first tag

let with_type_description name schema =
  annotate ?description:(description_of name) schema

let schema_of_responses_def (def : Responses_table.type_def) : J.t =
  let open Responses_table in
  match def with
  | Struct_def d ->
      let fields =
        List.filter_map
          (fun (f : field) ->
            if f.skip_serializing then None
            else
              Some
                ( f.wire_name,
                  annotate
                    ?description:
                      (description_of (d.name ^ "." ^ f.rust_name))
                    ?default:
                      (match f.requirement with
                       | Default "" -> default_of_responses_ty f.ty
                       | _ -> None)
                    (match f.ty with
                     | T_option inner
                       when f.skip_serializing_if <> None ->
                         schema_of_responses_ty inner
                     | ty -> schema_of_responses_ty ty) ))
          d.fields
      in
      let required =
        List.filter_map
          (fun (f : field) ->
            match f.requirement with
            | Required when not f.skip_serializing ->
                Some f.wire_name
            | _ -> None)
          d.fields
      in
      struct_schema ~additional_properties:d.deny_unknown
        ?description:(description_of d.name) ~title:d.name fields
        required
  | Enum_def d ->
      let unit_variants, other_variants =
        List.partition
          (fun (v : variant) -> v.v_kind = V_unit)
          d.variants
      in
      if other_variants = [] then
        with_type_description d.name
          (J.Object
             [
               ("$schema", J.String schema_uri);
               ( "enum",
                 J.Array
                   (List.map
                      (fun (v : variant) -> J.String v.v_wire)
                      unit_variants) );
               ("title", J.String d.name);
               ("type", J.String "string");
             ])
      else
        let arms =
          List.map
            (fun (v : variant) ->
              match (d.tagging, v.v_kind) with
              | Internal tag, V_struct fields ->
                  let properties =
                    ( tag,
                      J.Object
                        [
                          ("enum", J.Array [ J.String v.v_wire ]);
                          ( "title",
                            J.String
                              (tag_title d.name v.v_rust tag) );
                          ("type", J.String "string");
                        ] )
                    :: List.map
                         (fun (f : field) ->
                           ( f.wire_name,
                             annotate
                               ?description:
                                 (description_of
                                    (d.name ^ "::" ^ v.v_rust ^ "."
                                     ^ f.rust_name))
                               ?default:
                                 (match f.requirement with
                                  | Default "" ->
                                      default_of_responses_ty f.ty
                                  | _ -> None)
                               (schema_of_responses_ty f.ty) ))
                         fields
                  in
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       [
                         ( "additionalProperties",
                           J.Bool false );
                         ("properties", J.Object properties);
                      ( "required",
                        J.Array
                          (J.String tag
                          :: List.filter_map
                               (fun (f : field) ->
                                 match f.requirement with
                                 | Required -> Some (J.String f.wire_name)
                                 | _ -> None)
                               fields) );
                         ( "title",
                           J.String (arm_title d.name v.v_rust) );
                         ("type", J.String "object");
                       ])
              | Internal tag, V_unit ->
                  annotate
                    ?description:
                      (description_of (d.name ^ "::" ^ v.v_rust))
                    (J.Object
                       [
                         ("additionalProperties", J.Bool false);
                         ( "properties",
                           J.Object
                             [
                               ( tag,
                                 J.Object
                                   [
                                     ( "enum",
                                       J.Array
                                         [ J.String v.v_wire ] );
                                     ( "title",
                                       J.String
                                         (tag_title d.name
                                            v.v_rust tag) );
                                     ("type", J.String "string");
                                   ] );
                             ] );
                         ("required", J.Array [ J.String tag ]);
                         ( "title",
                           J.String (arm_title d.name v.v_rust) );
                         ("type", J.String "object");
                       ])
              | _, V_unit ->
                  J.Object
                    [
                      ("enum", J.Array [ J.String v.v_wire ]);
                      ("title", J.String (arm_title d.name v.v_rust));
                      ("type", J.String "string");
                    ]
              | _, V_tuple tys ->
                  J.Object
                    [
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
                                             schema_of_responses_ty
                                             tys) );
                                      ("type", J.String "array");
                                    ] );
                          ] );
                      ("required", J.Array [ J.String v.v_wire ]);
                      ("title", J.String (arm_title d.name v.v_rust));
                      ("type", J.String "object");
                    ]
              | _, V_struct fields ->
                  J.Object
                    [
                      ( "properties",
                        J.Object
                          [
                            ( v.v_wire,
                              J.Object
                                [
                                  ( "properties",
                                    J.Object
                                      (List.map
                                         (fun (f : field) ->
                                           ( f.wire_name,
                                             schema_of_responses_ty
                                               f.ty ))
                                         fields) );
                                  ("type", J.String "object");
                                ] );
                          ] );
                      ("required", J.Array [ J.String v.v_wire ]);
                      ("title", J.String (arm_title d.name v.v_rust));
                      ("type", J.String "object");
                    ])
            d.variants
        in
        with_type_description d.name
          (J.Object
             [
               ("$schema", J.String schema_uri);
               ("oneOf", J.Array (group_unit_arms arms));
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

let schema_of_params_def (def : Params_table.type_def) : J.t =
  let open Params_table in
  match def with
  | Struct_def d ->
      let fields =
        List.map
          (fun (f : field) ->
            ( f.wire_name,
              annotate
                ?description:
                  (description_of (d.name ^ "." ^ f.rust_name))
                ?default:
                  (match f.requirement with
                   | Default "" -> default_of_params_ty f.ty
                   | _ -> None)
                (schema_of_params_ty f.ty) ))
          d.fields
      in
      let required =
        List.filter_map
          (fun (f : field) ->
            match f.requirement with
            | Required -> Some f.wire_name
            | _ -> None)
          d.fields
      in
      struct_schema ~additional_properties:d.deny_unknown
        ?description:(description_of d.name) ~title:d.name fields
        required
  | Enum_def d ->
      let arms =
        List.map
          (fun (v : variant) ->
            match (d.tagging, v.v_kind) with
            | Internal tag, V_struct fields ->
                annotate
                  ?description:
                    (description_of (d.name ^ "::" ^ v.v_rust))
                  (J.Object
                     [
                       ("additionalProperties", J.Bool false);
                       ( "properties",
                         J.Object
                           (( tag,
                              J.Object
                                [
                                  ( "enum",
                                    J.Array [ J.String v.v_wire ] );
                                  ( "title",
                                    J.String
                                      (tag_title d.name v.v_rust
                                         tag) );
                                  ("type", J.String "string");
                                ] )
                           :: List.map
                                (fun (f : field) ->
                                  ( f.wire_name,
                                    annotate
                                      ?description:
                                        (description_of
                                           (d.name ^ "::"
                                            ^ v.v_rust ^ "."
                                            ^ f.rust_name))
                                      ?default:
                                        (match f.requirement with
                                         | Default "" ->
                                             default_of_params_ty
                                               f.ty
                                         | _ -> None)
                                      (schema_of_params_ty f.ty) ))
                                fields) );
                       ( "required",
                         J.Array
                           (J.String tag
                           :: List.filter_map
                                (fun (f : field) ->
                                  match f.requirement with
                                  | Required ->
                                      Some (J.String f.wire_name)
                                  | _ -> None)
                                fields) );
                       ( "title",
                         J.String (arm_title d.name v.v_rust) );
                       ("type", J.String "object");
                     ])
            | Internal tag, V_unit ->
                annotate
                  ?description:
                    (description_of (d.name ^ "::" ^ v.v_rust))
                  (J.Object
                     [
                       ("additionalProperties", J.Bool false);
                       ( "properties",
                         J.Object
                           [
                             ( tag,
                               J.Object
                                 [
                                   ( "enum",
                                     J.Array
                                       [ J.String v.v_wire ] );
                                   ( "title",
                                     J.String
                                       (tag_title d.name v.v_rust
                                          tag) );
                                   ("type", J.String "string");
                                 ] );
                           ] );
                       ("required", J.Array [ J.String tag ]);
                       ( "title",
                         J.String (arm_title d.name v.v_rust) );
                       ("type", J.String "object");
                     ])
            | _, V_unit ->
                J.Object
                  [
                    ("enum", J.Array [ J.String v.v_wire ]);
                    ("title", J.String (arm_title d.name v.v_rust));
                    ("type", J.String "string");
                  ]
            | _, V_tuple tys ->
                J.Object
                  [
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
                    ("title", J.String (arm_title d.name v.v_rust));
                    ("type", J.String "object");
                  ]
            | _, V_struct fields ->
                J.Object
                  [
                    ( "properties",
                      J.Object
                        (List.map
                           (fun (f : field) ->
                             ( f.wire_name,
                               annotate
                                 ?description:
                                   (description_of
                                      (d.name ^ "::" ^ v.v_rust
                                       ^ "." ^ f.rust_name))
                                 (schema_of_params_ty f.ty) ))
                           fields) );
                    ("title", J.String (arm_title d.name v.v_rust));
                    ("type", J.String "object");
                  ])
          d.variants
      in
      with_type_description d.name
        (J.Object
           [
             ("$schema", J.String schema_uri);
             ("oneOf", J.Array (group_unit_arms arms));
             ("title", J.String d.name);
           ])
  | Alias_def d ->
      let base = schema_of_params_ty d.target in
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
              | "String" | "&str" | "PathBuf" | "AbsolutePathBuf"
              | "LegacyAppPathString" | "ThreadId" | "Uuid"
              | "GitSha" | "RedactedString" | "PathUri"
              | "EnvironmentPathUri" | "AgentPath" ->
                  J.Object [ ("type", J.String "string") ]
              | "bool" ->
                  J.Object [ ("type", J.String "boolean") ]
              | "i8" | "i16" | "i32" | "i64" | "i128" | "isize"
              | "u8" | "u16" | "u32" | "u64" | "u128" | "usize" ->
                  int_schema text
              | "f32" | "f64" -> float_schema text
              | "()" -> J.Object [ ("type", J.String "null") ]
              | "Value" | "serde_json::Value" | "JsonValue" ->
                  J.Object []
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
        if f.has_default then None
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
let schema_for_name name =
  let base =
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
                | None -> None)))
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
                match Hashtbl.find_opt responses_by_name ref_name with
                | Some def -> Some (schema_of_responses_def def)
                | None -> (
                    match Hashtbl.find_opt params_by_name ref_name with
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
                        | None -> None))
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
      if !definitions = [] then Some base
      else
        match base with
        | J.Object fields ->
            Some
              (J.Object
                 (("definitions", J.Object !definitions) :: fields))
        | other -> Some other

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
  let obj title properties required =
    J.Object
      [
        ("$schema", J.String schema_uri);
        ("properties", J.Object properties);
        ( "required",
          J.Array (List.map (fun r -> J.String r) required) );
        ("title", J.String title);
        ("type", J.String "object");
      ]
  in
  [
    ("RequestId", request_id_schema);
    ( "JSONRPCRequest",
      obj "JSONRPCRequest"
        [
          ("id", ref "RequestId");
          ("method", J.Object [ ("type", J.String "string") ]);
          ("params", J.Object []);
          ("trace", J.Object []);
        ]
        [ "id"; "method" ] );
    ( "JSONRPCNotification",
      obj "JSONRPCNotification"
        [
          ("method", J.Object [ ("type", J.String "string") ]);
          ("params", J.Object []);
        ]
        [ "method" ] );
    ( "JSONRPCResponse",
      obj "JSONRPCResponse"
        [ ("id", ref "RequestId"); ("result", J.Object []) ]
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
          ("data", J.Object []);
          ("message", J.Object [ ("type", J.String "string") ]);
        ]
        [ "code"; "message" ] );
    ( "JSONRPCError",
      obj "JSONRPCError"
        [
          ("error", ref "JSONRPCErrorError");
          ("id", ref "RequestId");
        ]
        [ "error"; "id" ] );
    ( "JSONRPCMessage",
      J.Object
        [
          ("$schema", J.String schema_uri);
          ( "oneOf",
            J.Array
              [
                ref "JSONRPCRequest";
                ref "JSONRPCNotification";
                ref "JSONRPCResponse";
                ref "JSONRPCError";
              ] );
          ("title", J.String "JSONRPCMessage");
        ] );
  ]

(* ClientRequest / ServerRequest / ServerNotification /
   ClientNotification: oneOf over method arms, each arm pinning
   the method literal and referencing the params type *)
let method_union_schema ~title ?description ?properties
    ?(with_id = false) arms =
  let capitalize wire =
    if wire = "" then wire
    else
      String.make 1 (Char.uppercase_ascii wire.[0])
      ^ String.sub wire 1 (String.length wire - 1)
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
                 J.Object
                   [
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
                         if unit_params then []
                         else [ J.String "params" ]) );
                     ( "title",
                       J.String (capitalize wire ^ suffix) );
                     ("type", J.String "object");
                   ])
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
  push "ClientRequest.json"
    (with_union_definitions
       (method_union_schema ~title:"ClientRequest" ~with_id:true
          ~description:"Request from the client to the server."
       (List.filter_map
          (fun (r : Methods.client_request) ->
            if experimental || r.experimental = None then
              Some (r.wire, r.params_type)
            else None)
          Methods.client_requests)));
  push "ServerRequest.json"
    (with_union_definitions
       (method_union_schema ~title:"ServerRequest" ~with_id:true
          ~description:
            "Request initiated from the server and sent to the client."
       (List.map
          (fun (r : Methods.server_request) ->
            (r.wire, r.params_type))
          Methods.server_requests)));
  push "ClientNotification.json"
    (method_union_schema ~title:"ClientNotification"
       (List.map (fun wire -> (wire, "")) Methods.client_notifications));
  push "ServerNotification.json"
    (with_union_definitions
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
          Methods.server_notifications)));
  let definitions = ref [] in
  List.iter
    (fun (namespace, name) ->
      match schema_for_name name with
      | None -> ()
      | Some schema ->
          let dir =
            if namespace = "v1" then
              if List.mem name Goldens.Constants.json_v1_allowlist
              then Some "v1"
              else None
            else if namespace = "v2" then Some "v2"
            else Some ""
          in
          (match dir with
          | Some "" -> push (name ^ ".json") schema
          | Some dir -> push (dir ^ "/" ^ name ^ ".json") schema
          | None -> ());
          definitions := (name, schema) :: !definitions)
    (payload_type_names ~experimental);
  let bundle definitions =
    J.Object
      [
        ("$schema", J.String schema_uri);
        ("definitions", J.Object definitions);
        ("title", J.String "CodexAppServerProtocol");
        ("type", J.String "object");
      ]
  in
  push bundle_file_name (bundle (List.rev !definitions));
  push flat_v2_bundle_file_name
    (bundle
       (List.filter
          (fun (name, _) ->
            not (List.mem name Goldens.Constants.json_v1_allowlist))
          (List.rev !definitions)));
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

let rec ts_of_responses_ty (ty : Responses_table.ty) : string =
  let open Responses_table in
  match ty with
  | T_string | T_custom _ -> "string"
  | T_bool -> "boolean"
  | T_int _ | T_float _ | T_number -> "number"
  | T_unit -> "null"
  | T_any | T_map_any | T_param _ -> "unknown"
  | T_option inner -> ts_of_responses_ty inner ^ " | null"
  | T_vec inner | T_set inner ->
      "Array<" ^ ts_of_responses_ty inner ^ ">"
  | T_map (_, value) ->
      "{ [key in string]?: " ^ ts_of_responses_ty value ^ " }"
  | T_tuple items ->
      "[" ^ String.concat ", " (List.map ts_of_responses_ty items)
      ^ "]"
  | T_array (inner, _) -> "Array<" ^ ts_of_responses_ty inner ^ ">"
  | T_named key -> bare_name key
  | T_app (key, _) -> bare_name key

let rec ts_of_params_ty (ty : Params_table.ty) : string =
  let open Params_table in
  match ty with
  | T_string | T_custom _ -> "string"
  | T_bool -> "boolean"
  | T_int _ | T_float _ | T_number -> "number"
  | T_unit -> "null"
  | T_any | T_map_any -> "unknown"
  | T_option inner -> ts_of_params_ty inner ^ " | null"
  | T_vec inner | T_set inner ->
      "Array<" ^ ts_of_params_ty inner ^ ">"
  | T_map (_, value) ->
      "{ [key in string]?: " ^ ts_of_params_ty value ^ " }"
  | T_tuple items ->
      "[" ^ String.concat ", " (List.map ts_of_params_ty items) ^ "]"
  | T_array (inner, _) -> "Array<" ^ ts_of_params_ty inner ^ ">"
  | T_named name -> bare_name name

let ts_for_name name =
  match Hashtbl.find_opt responses_by_name name with
  | Some def -> (
      let open Responses_table in
      match def with
      | Struct_def d ->
          let fields =
            List.filter_map
              (fun (f : field) ->
                if f.skip_serializing then None
                else
                  Some
                    (Printf.sprintf "  %s%s: %s;" f.wire_name
                       (if f.skip_serializing_if <> None then "?"
                        else "")
                       (ts_of_responses_ty f.ty)))
              d.fields
          in
          Some
            (Printf.sprintf "export type %s = {\n%s\n};\n" d.name
               (String.concat "\n" fields))
      | Enum_def d ->
          let arms =
            List.map
              (fun (v : variant) ->
                match v.v_kind with
                | V_unit -> Printf.sprintf "\"%s\"" v.v_wire
                | V_tuple [ ty ] ->
                    Printf.sprintf "{ \"%s\": %s }" v.v_wire
                      (ts_of_responses_ty ty)
                | V_tuple tys ->
                    Printf.sprintf "{ \"%s\": [%s] }" v.v_wire
                      (String.concat ", "
                         (List.map ts_of_responses_ty tys))
                | V_struct fields ->
                    Printf.sprintf "{ %s }"
                      (String.concat "; "
                         (List.map
                            (fun (f : field) ->
                              Printf.sprintf "%s: %s" f.wire_name
                                (ts_of_responses_ty f.ty))
                            fields)))
              d.variants
          in
          Some
            (Printf.sprintf "export type %s = %s;\n" d.name
               (String.concat " | " arms))
      | Alias_def d ->
          Some
            (Printf.sprintf "export type %s = %s;\n" d.name
               (ts_of_responses_ty d.target))
      | Tuple_struct_def d ->
          Some
            (Printf.sprintf "export type %s = [%s];\n" d.name
               (String.concat ", "
                  (List.map ts_of_responses_ty d.types)))
      | Unit_struct_def d ->
          Some (Printf.sprintf "export type %s = null;\n" d.name))
  | None -> (
      match Hashtbl.find_opt params_by_name name with
      | Some def -> (
          let open Params_table in
          match def with
          | Struct_def d ->
              let fields =
                List.map
                  (fun (f : field) ->
                    Printf.sprintf "  %s: %s;" f.wire_name
                      (ts_of_params_ty f.ty))
                  d.fields
              in
              Some
                (Printf.sprintf "export type %s = {\n%s\n};\n"
                   d.name (String.concat "\n" fields))
          | Enum_def d ->
              let arms =
                List.map
                  (fun (v : variant) ->
                    match v.v_kind with
                    | V_unit -> Printf.sprintf "\"%s\"" v.v_wire
                    | V_tuple [ ty ] ->
                        Printf.sprintf "{ \"%s\": %s }" v.v_wire
                          (ts_of_params_ty ty)
                    | V_tuple tys ->
                        Printf.sprintf "{ \"%s\": [%s] }" v.v_wire
                          (String.concat ", "
                             (List.map ts_of_params_ty tys))
                    | V_struct fields ->
                        Printf.sprintf "{ %s }"
                          (String.concat "; "
                             (List.map
                                (fun (f : field) ->
                                  Printf.sprintf "%s: %s"
                                    f.wire_name
                                    (ts_of_params_ty f.ty))
                                fields)))
                  d.variants
              in
              Some
                (Printf.sprintf "export type %s = %s;\n" d.name
                   (String.concat " | " arms))
          | Alias_def d ->
              Some
                (Printf.sprintf "export type %s = %s;\n" d.name
                   (ts_of_params_ty d.target))
          | Tuple_struct_def d ->
              Some
                (Printf.sprintf "export type %s = [%s];\n" d.name
                   (String.concat ", "
                      (List.map ts_of_params_ty d.types))))
      | None -> (
          match Hashtbl.find_opt surface_by_name name with
          | Some entry -> (
              match entry.kind with
              | Codex_protocol_surface.Struct ->
                  Some
                    (Printf.sprintf "export type %s = {\n%s\n};\n"
                       entry.name
                       (String.concat "\n"
                          (List.map
                             (fun field ->
                               Printf.sprintf "  %s: unknown;"
                                 (camel_case field))
                             entry.fields)))
              | Codex_protocol_surface.Enum ->
                  Some
                    (Printf.sprintf "export type %s = %s;\n"
                       entry.name
                       (String.concat " | "
                          (List.map
                             (fun variant ->
                               Printf.sprintf "{ \"%s\": unknown }"
                                 variant)
                             entry.fields))))
          | None -> None))

(* ts-rs export set: every type in the params+responses
   descriptor closure gets its own file (export.rs walks the
   whole protocol surface, not just method payloads), v2 types
   under v2/, everything else at the root; each file carries
   the ts-rs banner and import lines for referenced types. *)
let ts_namespace_of_file file =
  let rec contains i =
    if i + 4 > String.length file then false
    else if String.sub file i 4 = "/v2/" then true
    else contains (i + 1)
  in
  if contains 0 then "v2" else ""

let ts_all_type_names ~experimental =
  let names = ref [] in
  let seen = Hashtbl.create 1024 in
  let add namespace name experimental_annotation =
    if
      (experimental || experimental_annotation = None)
      && not (Hashtbl.mem seen name)
    then begin
      Hashtbl.add seen name ();
      names := !names @ [ (namespace, name) ]
    end
  in
  List.iter
    (fun def ->
      let file, experimental_annotation =
        match def with
        | Responses_table.Struct_def d -> (d.file, d.experimental)
        | Responses_table.Enum_def d -> (d.file, d.experimental)
        | Responses_table.Alias_def d -> (d.file, d.experimental)
        | Responses_table.Tuple_struct_def d ->
            (d.file, d.experimental)
        | Responses_table.Unit_struct_def d ->
            (d.file, d.experimental)
      in
      add (ts_namespace_of_file file)
        (Responses_table.def_name def) experimental_annotation)
    Responses_table.type_defs;
  List.iter
    (fun def ->
      let file = Params_table.def_file def in
      let experimental_annotation = None in
      add (ts_namespace_of_file file) (Params_table.def_name def)
        experimental_annotation)
    Params_table.registry;
  (* method payloads without a descriptor (notification payloads
     ride the protocol surface) and the envelope types *)
  List.iter
    (fun (namespace, name) ->
      add (if namespace = "v2" then "v2" else "") name None)
    (payload_type_names ~experimental);
  List.iter
    (fun name -> add "" name None)
    [
      "ClientRequest";
      "ServerRequest";
      "ClientNotification";
      "ServerNotification";
      "ServerNotificationEnvelope";
      "RequestId";
    ];
  !names

let ts_imports ~namespace ~self_name ~known body =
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
            let path =
              match (namespace, target_namespace) with
              | "", "" -> "./" ^ name
              | "", "v2" -> "./v2/" ^ name
              | "v2", "" -> "../" ^ name
              | _ -> "./" ^ name
            in
            Printf.sprintf "import type { %s } from \"%s\";\n" name path
            :: acc)
    identifiers []
  |> List.sort String.compare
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
            (Printf.sprintf "export type ClientRequest = %s;\n"
               (arms
                  (List.filter_map
                     (fun (r : Methods.client_request) ->
                       if experimental || r.experimental = None then
                         Some (r.wire, r.params_type)
                       else None)
                     Methods.client_requests)))
      | "ServerRequest" ->
          Some
            (Printf.sprintf "export type ServerRequest = %s;\n"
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
                 "export type ServerNotificationEnvelope = { \
                  emittedAtMs?: number } & (%s);\n"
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
    let index =
      Goldens.Constants.generated_ts_header
      ^ String.concat ""
          (List.map
             (fun (namespace, name) ->
               let path =
                 if namespace = "" then "./" ^ name
                 else "./" ^ namespace ^ "/" ^ name
               in
               Printf.sprintf "export type { %s } from \"%s\";\n"
                 name path)
             (List.rev !written))
    in
    write_file (Filename.concat out_dir "index.ts") index;
    Ok (List.length !written + 1)
  with
  | Unix.Unix_error (err, fn, arg) ->
      Error
        (Printf.sprintf "Failed to write TypeScript schema: %s (%s %s)"
           (Unix.error_message err) fn arg)
  | Sys_error message -> Error message
