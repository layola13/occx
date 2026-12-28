(* Client/server response serde semantics for the 200 client
   methods (+ 10 server requests): the response-side counterpart
   of codex_params.ml (round 6 params).  Descriptors live in
   codex_responses_table.ml (563 type definitions in the response
   closure).  Upstream baseline openai/codex 52baeae, modules:
   - app-server-protocol/src/protocol/common.rs
     (client_request_definitions!: ClientResponse internally
     tagged {method, id, response}; ClientResponsePayload
     untagged, into_jsonrpc_parts / into_client_response,
     manual_payload_conversion methods, FsReadFileBytes /
     InterruptConversation extra variants;
     server_request_definitions!: ServerRequest::
     response_from_result, ServerResponse internally tagged,
     ServerResponse::method via re-serialization)
   - app-server-protocol/src/protocol/{v1.rs,v2/*.rs} +
     codex-protocol + ext/items (response type closure, serde
     derive Serialize/Deserialize shapes)
   - app-server-protocol/src/rpc.rs (JSONRPCResponse /
     JSONRPCError / JSONRPCErrorError shapes)
   - app-server/src/error_code.rs (error code table, via
     Codex_rpc) + message_processor.rs / in_process.rs /
     transport response paths (serialize-failure replacement)
   - protocol/src/codex_error_info.rs (CodexErrorInfo remote
     wire enum + unknown-tag probe), v2/item.rs
     DynamicToolCallResult hand-written Deserialize,
     v2/thread_data.rs ThreadCompatibility decoder,
     v2/permissions.rs SandboxPolicy legacy decode,
     v2/fs.rs serialize_file_data (base64), ext/items
     deserialize_saved_image_path.
   Two directions over the same descriptors:
   - decode: serde_json::from_value::<Response> as a client
     (request_typed / decode_typed_response) or
     response_from_result on the server.  Normalized output:
     wire names, aliases resolved, defaults filled (double-
     option missing stays absent), unknown fields dropped
     unless deny_unknown_fields, flatten merged.  Errors are
     serde_json::from_value error strings (no line/column).
   - encode: serde_json::to_value(response) as the server
     (ClientResponsePayload::to_jsonrpc_parts).  Input is the
     wire-shaped value a handler built; output is declaration
     order with skip_serializing fields omitted,
     skip_serializing_if predicates applied (Option::is_none,
     std::ops::Not::not, Vec::is_empty, Map::is_empty -- the
     only predicates in the closure), flatten merged,
     serialize_with applied.  Missing required fields are an
     error here (a handler bug upstream is a compile error;
     this is the runtime analogue), missing optional/default
     fields fill then face skip_serializing_if, unknown input
     fields are dropped (they cannot exist upstream).
   Reuse note (iron rule): Codex_json / Codex_rpc /
   Codex_methods / Codex_params (serde error wording,
   int-range, custom string types, base64 ancestry via
   lib/websocket.ml in Codex_transport) reused in-directory;
   ococ has no serde-derive equivalent, so the codec is new
   write over the extracted descriptors, mirroring
   codex_params.ml's decoder structure. *)

module J = Codex_json
module R = Codex_rpc
module T = Codex_responses_table
module P = Codex_params

type direction = Decode | Encode

(* ================= defaults ================= *)

let subst_ty params defaults args (ty : T.ty) : T.ty =
  let env =
    List.mapi
      (fun i name ->
        let arg =
          match List.nth_opt args i with
          | Some arg -> arg
          | None -> (
              match List.nth_opt defaults i with
              | Some (Some default) -> default
              | _ -> T.T_any)
        in
        (name, arg))
      params
  in
  let rec go = function
    | T.T_param name -> (
        match List.assoc_opt name env with Some ty -> ty | None -> T.T_any)
    | T.T_option inner -> T.T_option (go inner)
    | T.T_vec inner -> T.T_vec (go inner)
    | T.T_set inner -> T.T_set (go inner)
    | T.T_map (k, v) -> T.T_map (go k, go v)
    | T.T_tuple tys -> T.T_tuple (List.map go tys)
    | T.T_array (inner, n) -> T.T_array (go inner, n)
    | T.T_app (key, args) -> T.T_app (key, List.map go args)
    | other -> other
  in
  go ty

let rec default_value (ty : T.ty) : J.t =
  match ty with
  | T.T_string -> J.String ""
  | T.T_bool -> J.Bool false
  | T.T_int _ -> J.Number "0"
  | T.T_float _ -> J.Number "0.0"
  | T.T_unit | T.T_option _ | T.T_any -> J.Null
  | T.T_map_any | T.T_map _ -> J.Object []
  | T.T_number -> J.Number "0"
  | T.T_vec _ | T.T_set _ -> J.Array []
  | T.T_tuple tys -> J.Array (List.map default_value tys)
  | T.T_array (inner, n) -> J.Array (List.init n (fun _ -> default_value inner))
  | T.T_custom _ -> J.String ""
  | T.T_param _ -> J.Null
  | T.T_named key -> default_of_named key []
  | T.T_app (key, args) -> default_of_named key args

and default_of_named key args =
  match T.find_type key with
  | None -> J.Null
  | Some (T.Alias_def d) ->
      default_value (subst_ty d.type_params d.type_defaults args d.target)
  | Some (T.Tuple_struct_def d) -> (
      match d.types with [ one ] -> default_value one | _ -> J.Array [])
  | Some (T.Unit_struct_def _) -> J.Null
  | Some (T.Struct_def d) ->
      J.Object
        (List.concat_map
           (fun (f : T.field) ->
             match f.requirement with
             | T.Flatten -> (
                 match default_value f.ty with
                 | J.Object fields -> fields
                 | _ -> [])
             | T.Skipped -> []
             | _ -> [ (f.wire_name, field_default f) ])
           d.fields)
  | Some (T.Enum_def d) -> (
      match List.find_opt (fun (v : T.variant) -> v.v_default) d.variants with
      | None -> J.Null
      | Some v -> (
          match (d.tagging, v.v_kind) with
          | T.Internal tag, T.V_unit -> J.Object [ (tag, J.String v.v_wire) ]
          | T.Internal tag, T.V_struct fields ->
              J.Object
                ((tag, J.String v.v_wire)
                :: List.map
                     (fun (f : T.field) -> (f.wire_name, field_default f))
                     fields)
          | _, T.V_unit -> J.String v.v_wire
          | _, T.V_struct fields ->
              J.Object
                [
                  ( v.v_wire,
                    J.Object
                      (List.map
                         (fun (f : T.field) -> (f.wire_name, field_default f))
                         fields) );
                ]
          | _, T.V_tuple tys ->
              J.Object
                [
                  ( v.v_wire,
                    match tys with
                    | [ one ] -> default_value one
                    | _ -> J.Array (List.map default_value tys) );
                ]))

and field_default (f : T.field) : J.t =
  match f.requirement with
  | T.Default "default_enabled" -> J.Bool true
  | T.Default "default_input_modalities" ->
      J.Array [ J.String "text"; J.String "image" ]
  | _ -> default_value f.ty

(* Generic substitution: type_params <- args, falling back to the
   declared type_defaults (Turn<Item = ThreadItem> etc.), then to
   T_any for an unbound parameter (cannot occur in the closure). *)


let def_params = function
  | T.Struct_def d -> (d.type_params, d.type_defaults)
  | T.Enum_def d -> (d.type_params, d.type_defaults)
  | T.Alias_def d -> (d.type_params, d.type_defaults)
  | T.Tuple_struct_def d -> (d.type_params, d.type_defaults)
  | T.Unit_struct_def d -> (d.type_params, d.type_defaults)

(* ================= custom types ================= *)

(* protocol/src/codex_error_info.rs CodexErrorInfoWire:
   #[serde(rename_all = "snake_case")] external tagging with
   #[serde(other)] Other.  Deserialize probes a single-key
   object's tag first: an unknown tag (not "other") discards
   the payload and yields Other; known tags validate strictly.
   Serialize is the exhaustive wire shape. *)
let codex_error_info_unit_variants =
  [
    "context_window_exceeded";
    "session_budget_exceeded";
    "usage_limit_exceeded";
    "api_key_spend_limit_exceeded";
    "project_spend_limit_exceeded";
    "organization_spend_limit_exceeded";
    "gateway_spend_limit_exceeded";
    "rate_limit_exceeded";
    "flex_unavailable";
    "server_overloaded";
    "model_not_found";
    "policy_capacity_unavailable";
    "inference_hook_denied";
    "cyber_policy";
    "bio_policy";
    "misalignment_policy_violation";
    "too_many_denials";
    "internal_server_error";
    "unauthorized";
    "bad_request";
    "invalid_prompt";
    "sandbox_error";
    "thread_rollback_failed";
    "other";
  ]

let codex_error_info_struct_variants =
  [
    ("http_connection_failed", "http_status_code");
    ("response_stream_connection_failed", "http_status_code");
    ("response_stream_disconnected", "http_status_code");
    ("response_too_many_failed_attempts", "http_status_code");
    ("active_turn_not_steerable", "turn_kind");
  ]

let convert_codex_error_info direction json =
  match json with
  | J.String wire ->
      if List.mem wire codex_error_info_unit_variants then Ok json
      else if direction = Decode then Ok (J.String "other")
      else
        Error
          (P.unknown_variant wire
             (codex_error_info_unit_variants
             @ List.map fst codex_error_info_struct_variants))
  | J.Object [ (wire, payload) ] -> (
      match List.assoc_opt wire codex_error_info_struct_variants with
      | Some field -> (
          match payload with
          | J.Object fields -> (
              match List.assoc_opt field fields with
              | Some (J.Null | J.Number _ | J.String _) ->
                  Ok (J.Object [ (wire, J.Object [ (field, List.assoc field fields) ]) ])
              | Some other ->
                  Error (P.invalid_type other "an optional value")
              | None ->
                  (* Option field: missing deserializes to None;
                     turn_kind is required *)
                  if field = "turn_kind" then Error (P.missing_field field)
                  else
                    Ok
                      (J.Object
                         [ (wire, J.Object [ (field, J.Null) ]) ]))
          | _ -> Error (P.invalid_type payload "struct variant"))
      | None ->
          if direction = Decode && wire <> "other" then
            (* unknown-tag probe: payload discarded *)
            Ok (J.String "other")
          else
            Error
              (P.unknown_variant wire
                 (codex_error_info_unit_variants
                 @ List.map fst codex_error_info_struct_variants)))
  | J.Object _ -> Error "expected map with a single key"
  | _ -> Error (P.invalid_type json "enum CodexErrorInfo")

(* v2/item.rs DynamicToolCallResult hand-written Deserialize:
   Reply { success, contentItems?, structuredContent?,
   errorMessage? } with unwrap_or_skip on the three result
   fields (present-but-invalid counts as absent; present null
   counts as absent too -- Option + unwrap_or_skip), unknown
   client-extension fields ignored, exactly one result field
   required, errorMessage requires success: false.  Serialize
   is the derived shape of the same fields (success always
   present; the one result field present). *)
let convert_dynamic_tool_call_result direction json =
  match json with
  | J.Object fields -> (
      let get key = List.assoc_opt key fields in
      let present key =
        match get key with Some J.Null | None -> None | Some v -> Some v
      in
      match get "success" with
      | None -> Error (P.missing_field "success")
      | Some (J.Bool success) -> (
          let content = present "contentItems" in
          let structured = present "structuredContent" in
          let error_message = present "errorMessage" in
          let count =
            List.length
              (List.filter Option.is_some [ content; structured; error_message ])
          in
          if count <> 1 then
            Error
              "expected exactly one of contentItems, structuredContent or \
               errorMessage"
          else if Option.is_some error_message && success then
            Error "a dynamic tool error requires success: false"
          else
            let _ = direction in
            Ok
              (J.Object
                 (List.filter_map
                    (fun (k, v) -> Option.map (fun v -> (k, v)) v)
                    [
                      ("contentItems", content);
                      ("structuredContent", structured);
                      ("errorMessage", error_message);
                    ]
                 @ [ ("success", J.Bool success) ])))
      | Some other -> Error (P.invalid_type other "a boolean"))
  | _ -> Error (P.invalid_type json "struct DynamicToolCallResult")

let convert_custom direction name json =
  match name with
  | "CodexErrorInfo" -> convert_codex_error_info direction json
  | "DynamicToolCallResult" -> convert_dynamic_tool_call_result direction json
  | "AgentPath" -> (
      (* protocol/src/agent_path.rs: transparent string *)
      match json with
      | J.String _ -> Ok json
      | _ -> Error (P.invalid_type json "a string"))
  | _ -> P.decode_custom name json

(* ================= codec ================= *)

let expected_of (ty : T.ty) : string =
  match ty with
  | T.T_string -> "a string"
  | T.T_bool -> "a boolean"
  | T.T_int name -> name
  | T.T_float name -> name
  | T.T_unit -> "unit"
  | T.T_any -> "any valid JSON value"
  | T.T_map_any | T.T_map _ -> "a map"
  | T.T_number -> "a number"
  | T.T_option inner -> (
      match inner with T.T_string -> "a string" | _ -> "an option")
  | T.T_vec _ | T.T_set _ -> "a sequence"
  | T.T_tuple tys -> Printf.sprintf "a tuple of size %d" (List.length tys)
  | T.T_array (_, n) -> Printf.sprintf "an array of length %d" n
  | T.T_custom name -> P.custom_expected name
  | T.T_param _ -> "any valid JSON value"
  | T.T_named key | T.T_app (key, _) -> (
      match T.find_type key with
      | Some def -> (
          match def with
          | T.Struct_def d -> "struct " ^ d.name
          | T.Enum_def d -> "enum " ^ d.name
          | T.Alias_def _ -> "any valid JSON value"
          | T.Tuple_struct_def d -> "tuple struct " ^ d.name
          | T.Unit_struct_def d -> "unit struct " ^ d.name)
      | None -> key)

let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode bytes =
  let buf = Buffer.create ((List.length bytes + 2) / 3 * 4) in
  let rec go = function
    | [] -> ()
    | [ a ] ->
        Buffer.add_char buf base64_alphabet.[a lsr 2];
        Buffer.add_char buf base64_alphabet.[(a land 3) lsl 4];
        Buffer.add_string buf "=="
    | [ a; b ] ->
        Buffer.add_char buf base64_alphabet.[a lsr 2];
        Buffer.add_char buf base64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
        Buffer.add_char buf base64_alphabet.[(b land 15) lsl 2];
        Buffer.add_char buf '='
    | a :: b :: c :: rest ->
        Buffer.add_char buf base64_alphabet.[a lsr 2];
        Buffer.add_char buf base64_alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
        Buffer.add_char buf
          base64_alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
        Buffer.add_char buf base64_alphabet.[c land 63];
        go rest
  in
  go bytes;
  Buffer.contents buf

let rec convert direction (ty : T.ty) (json : J.t) : (J.t, string) result =
  match ty with
  | T.T_any -> Ok json
  | T.T_string -> (
      match json with
      | J.String _ -> Ok json
      | _ -> Error (P.invalid_type json "a string"))
  | T.T_bool -> (
      match json with
      | J.Bool _ -> Ok json
      | _ -> Error (P.invalid_type json "a boolean"))
  | T.T_int name -> (
      match json with
      | J.Number text when P.is_integer_text text ->
          if P.int_in_range name text then
            Ok (J.Number (if text = "-0" then "0" else text))
          else
            Error
              (Printf.sprintf "invalid value: integer `%s`, expected %s" text
                 name)
      | _ -> Error (P.invalid_type json name))
  | T.T_float name -> (
      match json with
      | J.Number _ -> Ok json
      | _ -> Error (P.invalid_type json name))
  | T.T_unit -> (
      match json with
      | J.Null -> Ok json
      | _ -> Error (P.invalid_type json "unit"))
  | T.T_number -> (
      match json with
      | J.Number _ -> Ok json
      | _ -> Error (P.invalid_type json "a number"))
  | T.T_map_any -> (
      match json with
      | J.Object _ -> Ok json
      | _ -> Error (P.invalid_type json "a map"))
  | T.T_option inner -> (
      match json with J.Null -> Ok J.Null | _ -> convert direction inner json)
  | T.T_vec inner | T.T_set inner -> (
      match json with
      | J.Array items ->
          let rec go acc = function
            | [] ->
                let items = List.rev acc in
                let items =
                  match ty with
                  | T.T_set _ ->
                      List.fold_right
                        (fun item acc ->
                          if List.mem item acc then acc else item :: acc)
                        items []
                  | _ -> items
                in
                Ok (J.Array items)
            | item :: rest -> (
                match convert direction inner item with
                | Ok value -> go (value :: acc) rest
                | Error _ as err -> err)
          in
          go [] items
      | _ -> Error (P.invalid_type json "a sequence"))
  | T.T_map (key_ty, value_ty) -> (
      match json with
      | J.Object fields ->
          let rec go acc = function
            | [] -> Ok (J.Object (List.rev acc))
            | (key, value) :: rest -> (
                match convert direction key_ty (J.String key) with
                | Error _ as err -> err
                | Ok _ -> (
                    match convert direction value_ty value with
                    | Ok value -> go ((key, value) :: acc) rest
                    | Error _ as err -> err))
          in
          go [] fields
      | _ -> Error (P.invalid_type json "a map"))
  | T.T_tuple tys -> (
      match json with
      | J.Array items ->
          if List.length items <> List.length tys then
            Error
              (Printf.sprintf "invalid length %d, expected a tuple of size %d"
                 (List.length items) (List.length tys))
          else
            let rec go acc = function
              | [], [] -> Ok (J.Array (List.rev acc))
              | t :: ts, item :: items -> (
                  match convert direction t item with
                  | Ok value -> go (value :: acc) (ts, items)
                  | Error _ as err -> err)
              | _ -> assert false
            in
            go [] (tys, items)
      | _ -> Error (P.invalid_type json (expected_of ty)))
  | T.T_array (inner, n) -> (
      match json with
      | J.Array items ->
          if List.length items <> n then
            Error
              (Printf.sprintf "invalid length %d, expected an array of length %d"
                 (List.length items) n)
          else convert direction (T.T_vec inner) json
      | _ -> Error (P.invalid_type json (expected_of ty)))
  | T.T_custom name -> convert_custom direction name json
  | T.T_param _ -> Ok json
  | T.T_named key -> convert_named direction key [] json
  | T.T_app (key, args) -> convert_named direction key args json

and convert_named direction key args json =
  match T.find_type key with
  | None -> Ok json (* cannot occur in the closure *)
  | Some (T.Alias_def d) ->
      let params, defaults = def_params (T.Alias_def d) in
      convert direction (subst_ty params defaults args d.target) json
  | Some (T.Unit_struct_def _) -> (
      (* serde unit struct: null on the wire *)
      match json with
      | J.Null -> Ok J.Null
      | _ -> Error (P.invalid_type json "unit struct"))
  | Some (T.Tuple_struct_def d) -> (
      let params, defaults = def_params (T.Tuple_struct_def d) in
      let tys = List.map (subst_ty params defaults args) d.types in
      match tys with
      | [ one ] -> convert direction one json
      | _ -> convert direction (T.T_tuple tys) json)
  | Some (T.Struct_def d) -> (
      let params, defaults = def_params (T.Struct_def d) in
      let fields =
        List.map
          (fun (f : T.field) -> { f with ty = subst_ty params defaults args f.ty })
          d.fields
      in
      match json with
      | J.Object input ->
          convert_fields direction ~deny_unknown:d.deny_unknown fields input
      | _ -> Error (P.invalid_type json ("struct " ^ d.name)))
  | Some (T.Enum_def d) ->
      let params, defaults = def_params (T.Enum_def d) in
      let variants =
        List.map
          (fun (v : T.variant) ->
            {
              v with
              v_kind =
                (match v.v_kind with
                | T.V_unit -> T.V_unit
                | T.V_tuple tys ->
                    T.V_tuple (List.map (subst_ty params defaults args) tys)
                | T.V_struct fields ->
                    T.V_struct
                      (List.map
                         (fun (f : T.field) ->
                           { f with ty = subst_ty params defaults args f.ty })
                         fields));
            })
          d.variants
      in
      convert_enum direction (T.Enum_def d) variants json

and is_double_option (f : T.field) =
  match f.deserialize_with with
  | Some dw ->
      let suffix = "deserialize_double_option" in
      String.length dw >= String.length suffix
      && String.sub dw (String.length dw - String.length suffix)
           (String.length suffix)
         = suffix
  | None -> false

and convert_field_value direction (f : T.field) (value : J.t) :
    (J.t, string) result =
  match direction with
  | Encode -> (
      match f.serialize_with with
      | Some "serialize_file_data" -> (
          (* v2/fs.rs: Vec<u8> as base64 string (STANDARD) *)
          match value with
          | J.String _ -> Ok value
          | J.Array items ->
              let rec bytes acc = function
                | [] -> Ok (J.String (base64_encode (List.rev acc)))
                | J.Number text :: rest -> (
                    match int_of_string_opt text with
                    | Some n when n >= 0 && n <= 255 -> bytes (n :: acc) rest
                    | _ -> Error (P.invalid_type value "a sequence of bytes"))
                | other :: _ -> Error (P.invalid_type other "u8")
              in
              bytes [] items
          | _ -> Error (P.invalid_type value "a sequence of bytes"))
      | _ -> convert direction f.ty value)
  | Decode -> (
      match f.deserialize_with with
      | Some _ when is_double_option f -> (
          match (f.ty, value) with
          | _, J.Null -> Ok J.Null
          | T.T_option (T.T_option inner), _ -> convert direction inner value
          | _ -> convert direction f.ty value)
      | Some dw
        when String.length dw >= 14
             && String.sub dw (String.length dw - 14) 14 = "unwrap_or_skip"
             || dw = "serde_with::As::<serde_with::DefaultOnError>::deserialize"
        -> (
          (* serde_with unwrap_or_skip / DefaultOnError: an
             invalid value deserializes as None / default *)
          match convert direction f.ty value with
          | Ok _ as ok -> ok
          | Error _ -> Ok (default_value f.ty))
      | Some dw
        when String.length dw >= 28
             && String.sub dw (String.length dw - 28) 28
                = "deserialize_saved_image_path" -> (
          match value with
          | J.Null -> Ok J.Null
          | J.String path ->
              if
                String.contains path '\000'
                || (path = "" || path.[0] <> '/')
                   && not
                        (String.length path >= 3
                        && path.[1] = ':'
                        && (path.[2] = '/' || path.[2] = '\\'))
              then Error "expected an absolute saved image path"
              else Ok value
          | _ -> Error (P.invalid_type value "a string"))
      | _ -> convert direction f.ty value)

and skip_serializing_if_applies (f : T.field) (value : J.t) : bool =
  match f.skip_serializing_if with
  | Some "Option::is_none" -> value = J.Null
  | Some "std::ops::Not::not" -> value = J.Bool false
  | Some "Vec::is_empty" -> value = J.Array []
  | Some "Map::is_empty" -> value = J.Object []
  | Some _ -> false
  | None -> false

and convert_fields direction ~deny_unknown (fields : T.field list)
    (input : (string * J.t) list) : (J.t, string) result =
  let regular =
    List.filter (fun (f : T.field) -> f.requirement <> T.Flatten) fields
  in
  let has_flatten =
    List.exists (fun (f : T.field) -> f.requirement = T.Flatten) fields
  in
  let find_field key =
    List.find_opt
      (fun (f : T.field) -> f.wire_name = key || List.mem key f.aliases)
      regular
  in
  let seen = ref [] in
  let values = ref [] in
  let flattened_input = ref [] in
  let rec scan = function
    | [] -> Ok ()
    | (key, value) :: rest -> (
        match find_field key with
        | Some f ->
            if List.mem f.wire_name !seen then
              Error (P.duplicate_field f.wire_name)
            else begin
              seen := f.wire_name :: !seen;
              if f.requirement = T.Skipped then scan rest
              else
                match convert_field_value direction f value with
                | Ok normalized ->
                    values := (f.wire_name, normalized) :: !values;
                    scan rest
                | Error _ as err -> err
            end
        | None ->
            if has_flatten then begin
              flattened_input := (key, value) :: !flattened_input;
              scan rest
            end
            else if deny_unknown && direction = Decode then
              Error
                (P.unknown_field key
                   (List.concat_map
                      (fun (f : T.field) -> f.wire_name :: f.aliases)
                      regular))
            else scan rest)
  in
  match scan input with
  | Error _ as err -> err
  | Ok () ->
      let rec assemble acc = function
        | [] -> Ok (J.Object (List.concat (List.rev acc)))
        | (f : T.field) :: rest -> (
            if f.skip_serializing && direction = Encode then
              assemble acc rest
            else
              match f.requirement with
              | T.Skipped -> assemble acc rest
              | T.Flatten -> (
                  match
                    convert direction f.ty
                      (J.Object (List.rev !flattened_input))
                  with
                  | Ok (J.Object fields) -> assemble (fields :: acc) rest
                  | Ok other -> assemble ([ (f.wire_name, other) ] :: acc) rest
                  | Error _ as err -> err)
              | _ -> (
                  match List.assoc_opt f.wire_name !values with
                  | Some value ->
                      if
                        direction = Encode
                        && skip_serializing_if_applies f value
                      then assemble acc rest
                      else assemble ([ (f.wire_name, value) ] :: acc) rest
                  | None -> (
                      match f.requirement with
                      | T.Required -> Error (P.missing_field f.wire_name)
                      | T.Optional_implicit ->
                          if
                            direction = Encode
                            && skip_serializing_if_applies f J.Null
                          then assemble acc rest
                          else
                            assemble ([ (f.wire_name, J.Null) ] :: acc) rest
                      | T.Default _ ->
                          if is_double_option f && direction = Decode then
                            assemble acc rest
                          else
                            let value = field_default f in
                            if
                              direction = Encode
                              && skip_serializing_if_applies f value
                            then assemble acc rest
                            else
                              assemble ([ (f.wire_name, value) ] :: acc) rest
                      | T.Flatten | T.Skipped -> assert false)))
      in
      assemble [] fields

and convert_enum direction (e : T.type_def) (variants : T.variant list)
    (json : J.t) : (J.t, string) result =
  match e with
  | T.Enum_def e -> (
      let variant_names =
        List.concat_map
          (fun (v : T.variant) -> v.v_wire :: v.v_aliases)
          variants
      in
      let find_variant wire =
        List.find_opt
          (fun (v : T.variant) -> v.v_wire = wire || List.mem wire v.v_aliases)
          variants
      in
      let other_variant =
        List.find_opt (fun (v : T.variant) -> v.v_other) variants
      in
      let convert_variant_fields (v : T.variant) fields =
        match v.v_kind with
        | T.V_struct field_defs ->
            convert_fields direction ~deny_unknown:e.deny_unknown field_defs
              fields
        | T.V_unit -> Ok (J.Object [])
        | T.V_tuple _ ->
            Error
              (Printf.sprintf
                 "invalid type: map, expected tuple variant %s::%s" e.name
                 v.v_rust)
      in
      (* SandboxPolicy hand-written Deserialize post-checks
         (v2/permissions.rs), wording verbatim; encode uses the
         derived Serialize shape, which has no legacy fields *)
      let sandbox_post_check normalized =
        if e.name <> "SandboxPolicy" || direction = Encode then Ok normalized
        else
          match J.string_field "type" normalized with
          | Some "readOnly"
            when J.string_field "access" normalized = Some "restricted" ->
              Error
                "readOnly.access is no longer supported; use \
                 permissionProfile for restricted reads"
          | Some "workspaceWrite"
            when J.string_field "readOnlyAccess" normalized
                 = Some "restricted" ->
              Error
                "workspaceWrite.readOnlyAccess is no longer supported; \
                 use permissionProfile for restricted reads"
          | _ -> Ok normalized
      in
      match e.tagging with
      | T.Untagged ->
          let rec try_variants = function
            | [] ->
                Error
                  (Printf.sprintf
                     "data did not match any variant of untagged enum %s"
                     e.name)
            | (v : T.variant) :: rest -> (
                let attempt =
                  match v.v_kind with
                  | T.V_unit -> (
                      match json with
                      | J.Null -> Ok json
                      | _ -> Error "unit variant")
                  | T.V_tuple [ one ] -> convert direction one json
                  | T.V_tuple tys -> convert direction (T.T_tuple tys) json
                  | T.V_struct field_defs -> (
                      match json with
                      | J.Object fields ->
                          convert_fields direction
                            ~deny_unknown:e.deny_unknown field_defs fields
                      | _ -> Error "struct variant")
                in
                match attempt with
                | Ok _ as ok -> ok
                | Error _ ->
                    if v.v_other then Ok json else try_variants rest)
          in
          try_variants variants
      | T.External -> (
          match json with
          | J.String wire -> (
              match find_variant wire with
              | Some v -> (
                  match v.v_kind with
                  | T.V_unit -> Ok (J.String v.v_wire)
                  | T.V_struct _ ->
                      Error
                        (Printf.sprintf
                           "invalid type: string \"%s\", expected struct \
                            variant %s::%s"
                           wire e.name v.v_rust)
                  | T.V_tuple _ ->
                      Error
                        (Printf.sprintf
                           "invalid type: string \"%s\", expected newtype \
                            variant %s::%s"
                           wire e.name v.v_rust))
              | None -> (
                  match other_variant with
                  | Some v when direction = Decode -> Ok (J.String v.v_wire)
                  | _ -> Error (P.unknown_variant wire variant_names)))
          | J.Object [ (wire, value) ] -> (
              match find_variant wire with
              | None -> (
                  match other_variant with
                  | Some v when direction = Decode -> Ok (J.String v.v_wire)
                  | _ -> Error (P.unknown_variant wire variant_names))
              | Some v -> (
                  match v.v_kind with
                  | T.V_unit ->
                      Error
                        (Printf.sprintf
                           "invalid type: map, expected unit variant %s::%s"
                           e.name v.v_rust)
                  | T.V_tuple [ one ] -> (
                      match convert direction one value with
                      | Ok normalized ->
                          Ok (J.Object [ (v.v_wire, normalized) ])
                      | Error _ as err -> err)
                  | T.V_tuple tys -> (
                      match convert direction (T.T_tuple tys) value with
                      | Ok normalized ->
                          Ok (J.Object [ (v.v_wire, normalized) ])
                      | Error _ as err -> err)
                  | T.V_struct _ -> (
                      match value with
                      | J.Object fields -> (
                          match convert_variant_fields v fields with
                          | Ok normalized ->
                              Ok (J.Object [ (v.v_wire, normalized) ])
                          | Error _ as err -> err)
                      | _ ->
                          Error
                            (P.invalid_type value
                               (Printf.sprintf "struct variant %s::%s" e.name
                                  v.v_rust)))))
          | J.Object _ -> Error "expected map with a single key"
          | _ -> Error (P.invalid_type json ("enum " ^ e.name)))
      | T.Internal tag -> (
          match json with
          | J.Object fields -> (
              let tag_values =
                List.filter_map
                  (fun (k, v) -> if k = tag then Some v else None)
                  fields
              in
              match tag_values with
              | [] -> Error (P.missing_field tag)
              | _ :: _ :: _ -> Error (P.duplicate_field tag)
              | [ J.String wire ] -> (
                  match find_variant wire with
                  | None -> Error (P.unknown_variant wire variant_names)
                  | Some v -> (
                      (* legacy SandboxPolicy fields ride along for
                         the post-check, then drop *)
                      let legacy =
                        if e.name = "SandboxPolicy" && direction = Decode then
                          List.filter
                            (fun (k, _) ->
                              k = "access" || k = "readOnlyAccess")
                            fields
                        else []
                      in
                      let rest =
                        List.filter (fun (k, _) -> k <> tag) fields
                      in
                      match v.v_kind with
                      | T.V_unit ->
                          if e.deny_unknown && rest <> [] then
                            Error (P.unknown_field (fst (List.hd rest)) [ tag ])
                          else
                            sandbox_post_check
                              (J.Object
                                 ((tag, J.String v.v_wire) :: legacy))
                            |> Result.map (fun _ ->
                                   J.Object [ (tag, J.String v.v_wire) ])
                      | T.V_struct _ -> (
                          match convert_variant_fields v rest with
                          | Ok (J.Object normalized) -> (
                              match
                                sandbox_post_check
                                  (J.Object
                                     ((tag, J.String v.v_wire)
                                     :: (normalized @ legacy)))
                              with
                              | Ok _ ->
                                  Ok
                                    (J.Object
                                       ((tag, J.String v.v_wire) :: normalized))
                              | Error _ as err -> err)
                          | Ok other -> Ok other
                          | Error _ as err -> err)
                      | T.V_tuple [ one ] -> (
                          (* internally-tagged tuple variant wrapping
                             a struct (DynamicToolSpec::Function):
                             the remaining fields are the struct *)
                          match convert Decode one (J.Object rest) with
                          | Ok (J.Object normalized) ->
                              Ok
                                (J.Object
                                   ((tag, J.String v.v_wire)
                                   :: normalized))
                          | Ok other -> Ok other
                          | Error _ as err -> err)
                      | T.V_tuple _ ->
                          Error
                            (Printf.sprintf
                               "invalid type: map, expected struct variant \
                                %s::%s"
                               e.name v.v_rust)))
              | [ other ] -> Error (P.invalid_type other "variant identifier"))
          | _ -> Error (P.invalid_type json ("enum " ^ e.name)))
      | T.Adjacent (tag, content) -> (
          match json with
          | J.Object fields -> (
              match List.assoc_opt tag fields with
              | None -> Error (P.missing_field tag)
              | Some (J.String wire) -> (
                  match find_variant wire with
                  | None -> Error (P.unknown_variant wire variant_names)
                  | Some v -> (
                      let unknown =
                        List.filter
                          (fun (k, _) -> k <> tag && k <> content)
                          fields
                      in
                      if e.deny_unknown && unknown <> [] then
                        Error
                          (P.unknown_field (fst (List.hd unknown))
                             [ tag; content ])
                      else
                        match (v.v_kind, List.assoc_opt content fields) with
                        | T.V_unit, _ ->
                            Ok (J.Object [ (tag, J.String v.v_wire) ])
                        | T.V_tuple [ one ], Some value -> (
                            match convert direction one value with
                            | Ok normalized ->
                                Ok
                                  (J.Object
                                     [
                                       (tag, J.String v.v_wire);
                                       (content, normalized);
                                     ])
                            | Error _ as err -> err)
                        | T.V_tuple tys, Some value -> (
                            match convert direction (T.T_tuple tys) value with
                            | Ok normalized ->
                                Ok
                                  (J.Object
                                     [
                                       (tag, J.String v.v_wire);
                                       (content, normalized);
                                     ])
                            | Error _ as err -> err)
                        | T.V_struct _, Some (J.Object inner) -> (
                            match convert_variant_fields v inner with
                            | Ok normalized ->
                                Ok
                                  (J.Object
                                     [
                                       (tag, J.String v.v_wire);
                                       (content, normalized);
                                     ])
                            | Error _ as err -> err)
                        | T.V_struct _, Some other ->
                            Error
                              (P.invalid_type other
                                 (Printf.sprintf "struct variant %s::%s"
                                    e.name v.v_rust))
                        | _, None -> Error (P.missing_field content)))
              | Some other -> Error (P.invalid_type other "variant identifier"))
          | _ -> Error (P.invalid_type json ("enum " ^ e.name))))
  | _ -> assert false

let decode ty json = convert Decode ty json
let encode ty json = convert Encode ty json

(* ================= method-level response ================= *)

(* decode_client_response: serde_json::from_value::<Response>
   for the method's response type (client request_typed path).
   Unknown wire method: the ClientResponse internally-tagged
   enum unknown-variant error over all 200 wires. *)
let unknown_client_method_error method_ =
  P.unknown_variant method_
    (List.filter_map (fun (m : T.method_response) -> m.wire) T.client_responses)

let decode_client_response wire result =
  match T.find_client wire with
  | None -> Error (unknown_client_method_error wire)
  | Some spec -> decode spec.response result

let encode_client_response wire response =
  match T.find_client wire with
  | None -> Error (unknown_client_method_error wire)
  | Some spec -> encode spec.response response

(* ClientResponse::into_jsonrpc_parts: serialize the payload
   (untagged ClientResponsePayload) to the result value.
   A serialize failure upstream surfaces to the client as
   internal_error "failed to serialize response: {err}"
   (in_process.rs / message_processor.rs response path),
   replacing the success response; it never reaches the wire
   as a partial result. *)
let client_response_to_jsonrpc_parts ~request_id wire response :
    (R.request_id * J.t, R.error) result =
  match encode_client_response wire response with
  | Ok result -> Ok (request_id, result)
  | Error err ->
      Error
        (R.internal_error
           (Printf.sprintf "failed to serialize response: %s" err))

(* ClientResponsePayload::into_client_response: FsReadFileBytes
   converts to the FsReadFile response (dataBase64 from raw
   bytes); InterruptConversation yields None.  The 7
   manual_payload methods have no automatic From impl, so a
   payload for them only exists via the hand-written
   conversion in the processor. *)
let payload_into_client_response variant =
  match variant with
  | "FsReadFileBytes" -> Some "fs/readFile"
  | "InterruptConversation" -> None
  | _ -> (
      match
        List.find_opt
          (fun (m : T.method_response) -> m.variant = variant)
          T.client_responses
      with
      | Some spec -> spec.wire
      | None -> None)

(* ================= server request response ================= *)

(* ServerRequest::response_from_result: deserialize the
   client's result value as the server method's response type;
   failure is a serde_json::Error the caller maps (bespoke
   approval/elicitation handling falls back per
   codex_appserver_dispatch_semantics; the raw error is preserved here). *)
let decode_server_response wire result =
  match T.find_server wire with
  | None ->
      Error
        (P.unknown_variant wire
           (List.filter_map
              (fun (m : T.method_response) -> m.wire)
              T.server_responses))
  | Some spec -> decode spec.response result

let encode_server_response wire response =
  match T.find_server wire with
  | None ->
      Error
        (P.unknown_variant wire
           (List.filter_map
              (fun (m : T.method_response) -> m.wire)
              T.server_responses))
  | Some spec -> encode spec.response response

(* ServerResponse::method: serialize the internally-tagged
   enum and read back "method", "<unknown>" on any failure. *)
let server_response_method wire =
  match T.find_server wire with
  | Some _ -> wire
  | None -> "<unknown>"

(* Client-side reply to a server request: resolve sends
   JSONRPCResponse {id, result} with the result encoded as the
   response type; reject sends JSONRPCError {error, id}
   (field order per rpc.rs).  An encode failure is a local
   error, nothing is sent. *)
let server_reply_to_json ~request_id wire response : (J.t, string) result =
  match encode_server_response wire response with
  | Error _ as err -> err
  | Ok result ->
      Ok
        (J.Object
           [ ("id", R.request_id_to_json request_id); ("result", result) ])

let server_reject_to_json ~request_id (error : R.error) : J.t =
  J.Object
    [ ("error", R.error_to_json error); ("id", R.request_id_to_json request_id) ]

(* ================= error response classification ================= *)

(* The complete set of codes the server emits (error_code.rs +
   transport overload + server_request_error.rs -1 for
   client-rejected server requests).  There is no -32700
   (parse error) and no -32000 server-error on the app-server
   wire itself: undecodable lines are dropped, and -32000
   appears only client-side (in-process chatgptAuthTokens
   refresh rejection, cloud backend; see codex_client_sdk).
   -32602 invalid_params is emitted by handlers, never by the
   deserialize path (that is -32600 "Invalid request: ..."). *)
type error_class =
  | Invalid_request (* -32600 *)
  | Method_not_found (* -32601 *)
  | Invalid_params (* -32602 *)
  | Internal_error (* -32603 *)
  | Overloaded (* -32001, retryable *)
  | Server_request_rejected (* -1, client reject of a server request *)
  | Other_code of int

let classify_error (error : R.error) : error_class =
  match error.code with
  | -32600 -> Invalid_request
  | -32601 -> Method_not_found
  | -32602 -> Invalid_params
  | -32603 -> Internal_error
  | -32001 -> Overloaded
  | -1 -> Server_request_rejected
  | code -> Other_code code

let error_class_name = function
  | Invalid_request -> "invalid_request"
  | Method_not_found -> "method_not_found"
  | Invalid_params -> "invalid_params"
  | Internal_error -> "internal_error"
  | Overloaded -> "overloaded"
  | Server_request_rejected -> "server_request_rejected"
  | Other_code _ -> "other"

(* Retryable on the wire: only the overload code (transport
   incoming-queue overload and the feedback/mcp-event-stream
   permit overloads share -32001 "Server overloaded; retry
   later." / method-specific wording).  server_draining is
   -32600 with data {"reason":"serverShuttingDown"} and is
   retry-after-reconnect, distinguished by data, not code. *)
let is_retryable_error (error : R.error) : bool =
  error.code = R.overloaded_error_code

let is_server_draining_error (error : R.error) : bool =
  error.code = R.invalid_request_error_code
  &&
  match error.data with
  | Some data -> J.string_field "reason" data = Some "serverShuttingDown"
  | None -> false

(* JSONRPCError decode (rpc.rs): {error:{code,data?,message},
   id}; data absent and data:null both decode to None
   (Option<Value>), and re-encode omits data when None. *)
let error_of_json json : (R.request_id * R.error, string) result =
  match json with
  | J.Object _ -> (
      match (J.find "id" json, J.find "error" json) with
      | Some id_json, Some (J.Object _ as e) -> (
          match R.request_id_of_json id_json with
          | None -> Error (P.invalid_type id_json "request id")
          | Some id -> (
              match (J.find "code" e, J.string_field "message" e) with
              | Some (J.Number code), Some message -> (
                  match int_of_string_opt code with
                  | Some code ->
                      Ok
                        ( id,
                          {
                            R.code;
                            message;
                            data =
                              (match J.find "data" e with
                              | Some J.Null | None -> None
                              | Some data -> Some data);
                          } )
                  | None -> Error (P.invalid_type (J.Number code) "i64"))
              | Some (J.Number _), None -> Error (P.missing_field "message")
              | Some other, _ -> Error (P.invalid_type other "i64")
              | None, _ -> Error (P.missing_field "code")))
      | None, _ -> Error (P.missing_field "id")
      | _, None -> Error (P.missing_field "error")
      | _, Some other -> Error (P.invalid_type other "struct JSONRPCErrorError"))
  | _ -> Error (P.invalid_type json "struct JSONRPCError")

let error_message_to_json ~request_id (error : R.error) : J.t =
  server_reject_to_json ~request_id error

(* Response envelope decode: a value with id+result is a
   success response, id+error an error response; both present
   decodes as Response first (untagged JSONRPCMessage variant
   order Request, Notification, Response, Error -- see
   Codex_rpc.message_of_json). *)
type response_envelope =
  | Success of R.request_id * J.t
  | Failure of R.request_id * R.error

let response_envelope_of_json json : (response_envelope, string) result =
  match R.message_of_json json with
  | Some (R.Response { id; result }) -> Ok (Success (id, result))
  | Some (R.Error_message { id; error }) -> Ok (Failure (id, error))
  | Some _ -> Error "data did not match any variant of untagged enum JSONRPCMessage"
  | None -> Error "data did not match any variant of untagged enum JSONRPCMessage"

let coverage_counts = T.coverage_counts
