(* Typed params deserialization semantics for the 200 client
   methods (+ 10 server requests): the serde-derive behaviour
   behind message_processor.rs::deserialize_client_request
   (reject_obsolete_request_fields, then ClientRequest::try_from,
   error mapped to invalid_request "Invalid request: {err}"),
   dispatch_initialized_client_request's experimentalApi gate,
   and ServerRequest::response_from_result.
   Upstream baseline openai/codex 52baeae, modules:
   - app-server-protocol/src/protocol/common.rs
     (client_request_definitions! / server_request_definitions!:
     internally-tagged envelope {id, method, params}, params
     presence, inspect_params, experimental_reason_expr)
   - app-server-protocol/src/protocol/{v1.rs,v2/*.rs} +
     protocol/serde_helpers.rs (double_option,
     empty_path_as_none) + v2/permissions.rs SandboxPolicy
     hand-written Deserialize + v2/model_provider.rs
     deserialize_patch_name
   - app-server-protocol/src/{experimental_api,rpc}.rs +
     codex-experimental-api-macros (presence semantics)
   - codex-protocol dynamic_tools::deserialize_dynamic_tool_specs
     (legacy/canonical normalization), thread_id::ThreadId,
     openai_models::ReasoningEffort, protocol::ThreadSource;
     codex-utils-absolute-path AbsolutePathBuf Deserialize;
     codex-utils-path-uri LegacyAppPathString (transparent);
     codex-utils-redacted-string RedactedString (transparent).
   Descriptors live in codex_params_table.ml (400 type definitions
   in the params closure, 200 client + 10 server method specs).
   decode returns the normalized params JSON: wire names, aliases
   resolved, defaults filled (double-option fields keep the
   missing-vs-null distinction by staying absent when missing),
   unknown fields dropped unless deny_unknown_fields, flatten
   fields merged.  Errors are serde_json::from_value error
   strings (no line/column suffix on the from_value path).
   Client response types in the table are name-only (params
   closure); server response types are in the registry because
   response_from_result deserializes them.
   Reuse note (iron rule): Codex_json / Codex_rpc /
   Codex_methods / Codex_appserver_dispatch_semantics reused in-directory (ococ
   lib/json.ml + lib/mcp.ml framing ancestry, see COVERAGE.md);
   ococ has no serde-derive equivalent, so the decoder is new
   write over the extracted descriptors. *)

module J = Codex_json
module R = Codex_rpc
module T = Codex_params_table
module NB = Codex_appserver_unit_number_buffering_value_semantics

(* ================= serde error wording ================= *)
(* serde::de::Error messages as produced through
   serde_json::from_value (message_processor.rs wraps them as
   invalid_request "Invalid request: {err}", code -32600; there
   is no -32602 on the deserialize path). *)

let unexpected = function
  | J.Null -> "unit value"
  | J.Bool b -> Printf.sprintf "boolean `%b`" b
  | J.Number text ->
      (* arbitrary_precision buffering (unit round 18):
         a non-canonical number is a private map in a
         typed position, a canonical float keeps its
         canonical wording *)
      NB.unexpected_number text
  | J.String s -> Printf.sprintf "string \"%s\"" s
  | J.Array _ -> "sequence"
  | J.Object _ -> "map"

let invalid_type json expected =
  Printf.sprintf "invalid type: %s, expected %s" (unexpected json) expected

let expected_list names =
  match names with
  | [] -> "no variants"
  | [ one ] -> Printf.sprintf "`%s`" one
  | [ a; b ] -> Printf.sprintf "`%s` or `%s`" a b
  | many ->
      "one of "
      ^ String.concat ", " (List.map (fun n -> "`" ^ n ^ "`") many)

let unknown_variant variant names =
  Printf.sprintf "unknown variant `%s`, expected %s" variant
    (expected_list names)

let unknown_field field names =
  Printf.sprintf "unknown field `%s`, expected %s" field
    (expected_list names)

let missing_field name = Printf.sprintf "missing field `%s`" name
let duplicate_field name = Printf.sprintf "duplicate field `%s`" name

(* ================= integers / floats ================= *)

(* Decimal-string range check so u64/i128 magnitudes survive the
   JSON number text (Codex_json keeps source text). *)
let int_in_range ty text =
  let neg, digits =
    if String.length text > 0 && text.[0] = '-' then
      (true, String.sub text 1 (String.length text - 1))
    else (false, text)
  in
  let digits =
    let rec strip i =
      if i + 1 < String.length digits && digits.[i] = '0' then strip (i + 1)
      else String.sub digits i (String.length digits - i)
    in
    strip 0
  in
  let is_zero = digits = "0" in
  let nonzero, base =
    if String.length ty > 8 && String.sub ty 0 8 = "nonzero " then
      (true, String.sub ty 8 (String.length ty - 8))
    else (false, ty)
  in
  if nonzero && is_zero then false
  else
    let bits =
      match base with
      | "i8" | "u8" -> 8
      | "i16" | "u16" -> 16
      | "i32" | "u32" -> 32
      | "i64" | "u64" | "isize" | "usize" -> 64
      | "i128" | "u128" -> 128
      | _ -> 64
    in
    let signed = base.[0] = 'i' in
    if neg && not signed && not is_zero then false
    else
      (* magnitude bound as decimal string: 2^(bits-1) for signed
         negative, 2^(bits-1)-1 signed positive, 2^bits-1 unsigned *)
      let bound =
        match (signed, neg, bits) with
        | true, true, 8 -> "128"
        | true, false, 8 -> "127"
        | true, true, 16 -> "32768"
        | true, false, 16 -> "32767"
        | true, true, 32 -> "2147483648"
        | true, false, 32 -> "2147483647"
        | true, true, 64 -> "9223372036854775808"
        | true, false, 64 -> "9223372036854775807"
        | true, true, _ -> "170141183460469231731687303715884105728"
        | true, false, _ -> "170141183460469231731687303715884105727"
        | false, _, 8 -> "255"
        | false, _, 16 -> "65535"
        | false, _, 32 -> "4294967295"
        | false, _, 64 -> "18446744073709551615"
        | false, _, _ -> "340282366920938463463374607431768211455"
      in
      String.length digits < String.length bound
      || (String.length digits = String.length bound && digits <= bound)

let is_integer_text text =
  not
    (String.contains text '.' || String.contains text 'e'
   || String.contains text 'E')

(* ================= custom Deserialize types ================= *)

let is_hex c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

(* uuid::Uuid::parse_str acceptance: hyphenated, simple, braced
   and urn:uuid: forms.  Error strings are the uuid crate's
   categories (exact position text approximated). *)
let uuid_error s =
  let body =
    let strip_prefix p s =
      if String.length s >= String.length p
         && String.sub s 0 (String.length p) = p
      then Some (String.sub s (String.length p) (String.length s - String.length p))
      else None
    in
    match strip_prefix "urn:uuid:" s with
    | Some rest -> rest
    | None ->
        if String.length s >= 2 && s.[0] = '{' && s.[String.length s - 1] = '}'
        then String.sub s 1 (String.length s - 2)
        else s
  in
  let hex_only = String.for_all is_hex body in
  if String.length body = 32 && hex_only then None
  else if
    String.length body = 36
    && body.[8] = '-' && body.[13] = '-' && body.[18] = '-' && body.[23] = '-'
    && String.for_all (fun c -> is_hex c || c = '-') body
  then None
  else if String.length body <> 32 && String.length body <> 36 then
    Some
      (Printf.sprintf "invalid length: expected length 32 for simple format, \
                       found %d"
         (String.length body))
  else
    Some
      "invalid character: expected an optional prefix of `urn:uuid:` \
       followed by [0-9a-fA-F-]"

(* AbsolutePathBuf::from_absolute_path: ~ expansion, then
   absolutize against the process cwd (relative paths are
   accepted on the deserialize path when no guard base is set),
   lexical . / .. normalization. *)
let absolutize path =
  let expanded =
    if path = "~" then Option.value (Sys.getenv_opt "HOME") ~default:path
    else if String.length path >= 2 && String.sub path 0 2 = "~/"
    then
      match Sys.getenv_opt "HOME" with
      | Some home -> home ^ String.sub path 1 (String.length path - 1)
      | None -> path
    else path
  in
  let absolute =
    if String.length expanded > 0 && expanded.[0] = '/' then expanded
    else Sys.getcwd () ^ "/" ^ expanded
  in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> ( match acc with [] -> [] | _ :: rest -> rest)
        | part -> part :: acc)
      [] (String.split_on_char '/' absolute)
  in
  "/" ^ String.concat "/" (List.rev parts)

let custom_expected = function
  | "PathBuf" | "AbsolutePathBuf" -> "path"
  | "Uuid" -> "a hyphenated UUID"
  | "char" -> "a character"
  | _ -> "a string"

let decode_custom name json =
  match name with
  | "RequestId" -> (
      (* rpc.rs #[serde(untagged)] String | Integer(i64) *)
      match json with
      | J.String _ -> Ok json
      | J.Number text when is_integer_text text && int_in_range "i64" text ->
          Ok json
      | _ ->
          Error "data did not match any variant of untagged enum RequestId")
  | _ -> (
      match json with
      | J.String s -> (
          match name with
          | "ThreadId" | "Uuid" -> (
              match uuid_error s with
              | None -> Ok json
              | Some err -> Error err)
          | "ReasoningEffort" ->
              if s = "" then Error "reasoning_effort must not be empty"
              else Ok json
          | "AbsolutePathBuf" -> Ok (J.String (absolutize s))
          | "char" ->
              (* one unicode scalar; byte length 1..4 with a
                 single leading byte *)
              let scalars =
                String.fold_left
                  (fun n c ->
                    if Char.code c land 0xC0 <> 0x80 then n + 1 else n)
                  0 s
              in
              if scalars = 1 then Ok json
              else
                Error
                  (Printf.sprintf "invalid value: string \"%s\", expected a \
                                   character"
                     s)
          | _ -> Ok json)
      | _ -> Error (invalid_type json (custom_expected name)))

(* ================= defaults ================= *)

let rec default_value (ty : T.ty) : J.t =
  match ty with
  | T.T_string -> J.String ""
  | T.T_bool -> J.Bool false
  | T.T_int _ -> J.Number "0"
  | T.T_float _ -> J.Number "0.0"
  | T.T_unit | T.T_option _ -> J.Null
  | T.T_any -> J.Null
  | T.T_map_any | T.T_map _ -> J.Object []
  | T.T_number -> J.Number "0"
  | T.T_vec _ | T.T_set _ -> J.Array []
  | T.T_tuple tys -> J.Array (List.map default_value tys)
  | T.T_array (inner, n) -> J.Array (List.init n (fun _ -> default_value inner))
  | T.T_custom _ -> J.String ""
  | T.T_named name -> (
      match T.find_type name with
      | Some (T.Alias_def d) -> default_value d.target
      | Some (T.Tuple_struct_def d) -> (
          match d.types with [ one ] -> default_value one | _ -> J.Array [])
      | Some (T.Struct_def d) ->
          J.Object
            (List.filter_map
               (fun (f : T.field) ->
                 match f.requirement with
                 | T.Flatten -> (
                     match default_value f.ty with
                     | J.Object fields -> Some fields
                     | _ -> None)
                 | T.Skipped -> None
                 | _ -> Some [ (f.wire_name, field_default f) ])
               d.fields
            |> List.concat)
      | Some (T.Enum_def d) -> (
          match List.find_opt (fun (v : T.variant) -> v.v_default) d.variants with
          | Some v -> (
              match (d.tagging, v.v_kind) with
              | T.Internal tag, _ -> J.Object [ (tag, J.String v.v_wire) ]
              | _, T.V_unit -> J.String v.v_wire
              | _, T.V_struct fields ->
                  J.Object
                    [
                      ( v.v_wire,
                        J.Object
                          (List.map
                             (fun (f : T.field) ->
                               (f.wire_name, field_default f))
                             fields) );
                    ]
              | _, T.V_tuple tys ->
                  J.Object
                    [
                      ( v.v_wire,
                        match tys with
                        | [ one ] -> default_value one
                        | _ -> J.Array (List.map default_value tys) );
                    ])
          | None -> J.Null)
      | None -> J.Null)

and field_default (f : T.field) : J.t =
  match f.requirement with
  | T.Default "default_enabled" -> J.Bool true
  | T.Default "default_hook_source" -> J.String "unknown"
  | T.Default "default_input_modalities" ->
      J.Array [ J.String "text"; J.String "image" ]
  | _ -> default_value f.ty

(* ================= decoder ================= *)

let rec expected_of (ty : T.ty) : string =
  match ty with
  | T.T_string -> "a string"
  | T.T_bool -> "a boolean"
  | T.T_int name -> name
  | T.T_float name -> name
  | T.T_unit -> "unit"
  | T.T_any -> "any valid JSON value"
  | T.T_map_any | T.T_map _ -> "a map"
  | T.T_number -> "a number"
  | T.T_option inner -> expected_of inner
  | T.T_vec _ | T.T_set _ -> "a sequence"
  | T.T_tuple tys ->
      Printf.sprintf "a tuple of size %d" (List.length tys)
  | T.T_array (_, n) -> Printf.sprintf "an array of length %d" n
  | T.T_custom name -> custom_expected name
  | T.T_named name -> (
      match T.find_type name with
      | Some (T.Struct_def _) -> "struct " ^ name
      | Some (T.Enum_def _) -> "enum " ^ name
      | Some (T.Alias_def d) -> expected_of d.target
      | Some (T.Tuple_struct_def d) ->
          if d.transparent then
            match d.types with [ one ] -> expected_of one | _ -> name
          else "tuple struct " ^ name
      | None -> name)

let rec decode (ty : T.ty) (json : J.t) : (J.t, string) result =
  match ty with
  | T.T_any -> Ok json
  | T.T_string -> (
      match json with
      | J.String _ -> Ok json
      | _ -> Error (invalid_type json "a string"))
  | T.T_bool -> (
      match json with
      | J.Bool _ -> Ok json
      | _ -> Error (invalid_type json "a boolean"))
  | T.T_int name -> (
      match json with
      | J.Number text when is_integer_text text ->
          if int_in_range name text then
            Ok (J.Number (if text = "-0" then "0" else text))
          else
            Error
              (Printf.sprintf "invalid value: integer `%s`, expected %s" text
                 name)
      | _ -> Error (invalid_type json name))
  | T.T_float name -> (
      match json with
      | J.Number _ -> Ok json
      | _ -> Error (invalid_type json name))
  | T.T_unit -> (
      (* serde () from a JSON value: null and the empty map both
         decode (Option<()> params sent as {} reach the handler
         upstream); a non-empty map is the invalid-type error. *)
      match json with
      | J.Null -> Ok J.Null
      | J.Object [] -> Ok J.Null
      | _ -> Error (invalid_type json "unit"))
  | T.T_number -> (
      match json with
      | J.Number _ -> Ok json
      | _ -> Error (invalid_type json "a number"))
  | T.T_map_any -> (
      match json with
      | J.Object _ -> Ok json
      | _ -> Error (invalid_type json "a map"))
  | T.T_option inner -> (
      match json with J.Null -> Ok J.Null | _ -> decode inner json)
  | T.T_vec inner | T.T_set inner -> (
      match json with
      | J.Array items ->
          let rec go acc = function
            | [] ->
                let items = List.rev acc in
                let items =
                  match ty with
                  | T.T_set _ ->
                      (* HashSet/BTreeSet: duplicates collapse *)
                      List.fold_right
                        (fun item acc ->
                          if List.mem item acc then acc else item :: acc)
                        items []
                  | _ -> items
                in
                Ok (J.Array items)
            | item :: rest -> (
                match decode inner item with
                | Ok value -> go (value :: acc) rest
                | Error _ as err -> err)
          in
          go [] items
      | _ -> Error (invalid_type json "a sequence"))
  | T.T_map (key_ty, value_ty) -> (
      match json with
      | J.Object fields ->
          let rec go acc = function
            | [] -> Ok (J.Object (List.rev acc))
            | (key, value) :: rest -> (
                (* serde_json map keys deserialize from the key
                   string (enum keys match variant wire names) *)
                match decode key_ty (J.String key) with
                | Error _ as err -> err
                | Ok _ -> (
                    match decode value_ty value with
                    | Ok value -> go ((key, value) :: acc) rest
                    | Error _ as err -> err))
          in
          go [] fields
      | _ -> Error (invalid_type json "a map"))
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
                  match decode t item with
                  | Ok value -> go (value :: acc) (ts, items)
                  | Error _ as err -> err)
              | _ -> assert false
            in
            go [] (tys, items)
      | _ -> Error (invalid_type json (expected_of ty)))
  | T.T_array (inner, n) -> (
      match json with
      | J.Array items ->
          if List.length items <> n then
            Error
              (Printf.sprintf "invalid length %d, expected an array of \
                               length %d"
                 (List.length items) n)
          else decode (T.T_vec inner) json
      | _ -> Error (invalid_type json (expected_of ty)))
  | T.T_custom name -> decode_custom name json
  | T.T_named name -> decode_named name json

and decode_named name json =
  match T.find_type name with
  | None ->
      (* name-only client response type: not in the params
         registry, nothing to validate against *)
      Ok json
  | Some (T.Alias_def d) -> decode d.target json
  | Some (T.Tuple_struct_def d) -> (
      if d.transparent then
        match d.types with [ one ] -> decode one json | _ -> Ok json
      else
        match (d.types, json) with
        | [ one ], _ -> decode one json
        | tys, J.Array _ -> decode (T.T_tuple tys) json
        | _ -> Error (invalid_type json ("tuple struct " ^ name)))
  | Some (T.Struct_def d) -> (
      match json with
      | J.Object fields ->
          decode_fields ~deny_unknown:d.deny_unknown d.fields fields
      | J.Array items
        when not
               (List.exists
                  (fun (f : T.field) -> f.requirement = T.Flatten)
                  d.fields) ->
          (* serde derive seq form: every field is an element;
             too few is invalid length, not invalid type. *)
          let n = List.length d.fields in
          if List.length items < n then
            Error
              (Printf.sprintf
                 "invalid length %d, expected struct %s with %d elements"
                 (List.length items) name n)
          else
            let rec zip acc fields items =
              match (fields, items) with
              | [], _ -> Ok (J.Object (List.rev acc))
              | (f : T.field) :: frest, value :: irest -> (
                  match decode_field_value f value with
                  | Ok normalized ->
                      zip ((f.wire_name, normalized) :: acc) frest irest
                  | Error _ as err -> err)
              | _ -> assert false
            in
            zip [] d.fields items
      | _ -> Error (invalid_type json ("struct " ^ name)))
  | Some (T.Enum_def _ as def) -> decode_enum def json

(* Field-list decode shared by structs and struct variants.
   Input-order error precedence: duplicate / deny-unknown /
   invalid value at the position encountered; missing-field and
   flatten errors afterwards in declaration order. *)
and decode_fields ~deny_unknown (fields : T.field list)
    (input : (string * J.t) list) : (J.t, string) result =
  let regular =
    List.filter
      (fun (f : T.field) -> f.requirement <> T.Flatten)
      fields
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
              Error (duplicate_field f.wire_name)
            else begin
              seen := f.wire_name :: !seen;
              if f.requirement = T.Skipped then scan rest
              else
                match decode_field_value f value with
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
            else if deny_unknown then
              Error
                (unknown_field key
                   (List.concat_map
                      (fun (f : T.field) -> f.wire_name :: f.aliases)
                      regular))
            else scan rest)
  in
  match scan input with
  | Error _ as err -> err
  | Ok () ->
      (* assemble in declaration order *)
      let rec assemble acc = function
        | [] -> Ok (J.Object (List.concat (List.rev acc)))
        | (f : T.field) :: rest -> (
            match f.requirement with
            | T.Skipped -> assemble acc rest
            | T.Flatten -> (
                match
                  decode f.ty (J.Object (List.rev !flattened_input))
                with
                | Ok (J.Object fields) -> assemble (fields :: acc) rest
                | Ok other -> assemble ([ (f.wire_name, other) ] :: acc) rest
                | Error _ as err -> err)
            | _ -> (
                match List.assoc_opt f.wire_name !values with
                | Some value -> assemble ([ (f.wire_name, value) ] :: acc) rest
                | None -> (
                    match f.requirement with
                    | T.Required -> Error (missing_field f.wire_name)
                    | T.Optional_implicit ->
                        assemble ([ (f.wire_name, J.Null) ] :: acc) rest
                    | T.Default _ ->
                        if is_double_option f then
                          (* missing stays absent: None vs
                             Some(None) distinction *)
                          assemble acc rest
                        else
                          assemble
                            ([ (f.wire_name, field_default f) ] :: acc)
                            rest
                    | T.Flatten | T.Skipped -> assert false)))
      in
      assemble [] fields

and is_double_option (f : T.field) =
  match f.deserialize_with with
  | Some dw ->
      let suffix = "deserialize_double_option" in
      String.length dw >= String.length suffix
      && String.sub dw (String.length dw - String.length suffix)
           (String.length suffix)
         = suffix
  | None -> false

and decode_field_value (f : T.field) (value : J.t) : (J.t, string) result =
  match f.deserialize_with with
  | Some _ when is_double_option f -> (
      (* serde_with double_option: null = Some(None), value =
         Some(Some(value)); normalized keeps the JSON as-is *)
      match (f.ty, value) with
      | _, J.Null -> Ok J.Null
      | T.T_option (T.T_option inner), _ -> decode inner value
      | _ -> decode f.ty value)
  | Some "crate::protocol::serde_helpers::deserialize_empty_path_as_none" -> (
      match value with
      | J.Null -> Ok J.Null
      | J.String "" -> Ok J.Null
      | _ -> decode f.ty value)
  | Some "deserialize_patch_name" -> (
      (* String::deserialize.map(Some): null is an error *)
      match value with
      | J.String _ -> Ok value
      | _ -> Error (invalid_type value "a string"))
  | Some "codex_protocol::dynamic_tools::deserialize_dynamic_tool_specs" ->
      decode_dynamic_tool_specs value
  | _ -> decode f.ty value

(* dynamic_tools::normalize_dynamic_tool_specs: legacy flat
   specs (namespace / exposeToContext / missing type) group by
   namespace; mixing legacy and canonical is an error. *)
and decode_dynamic_tool_specs value =
  match value with
  | J.Null -> Ok J.Null
  | J.Array items ->
      let has_legacy_fields = function
        | J.Object fields ->
            List.mem_assoc "namespace" fields
            || List.mem_assoc "exposeToContext" fields
            || not (List.mem_assoc "type" fields)
        | _ -> true
      in
      let has_legacy =
        List.exists
          (fun item ->
            has_legacy_fields item
            ||
            match J.find "tools" item with
            | Some (J.Array tools) -> List.exists has_legacy_fields tools
            | _ -> false)
          items
      in
      let has_canonical =
        List.exists
          (fun item ->
            match item with
            | J.Object fields -> List.mem_assoc "type" fields
            | _ -> false)
          items
      in
      if has_legacy && has_canonical then
        Error
          "dynamic tools must use either canonical or legacy format \
           consistently"
      else if not has_legacy then
        decode (T.T_vec (T.T_named "DynamicToolSpec")) value
      else
        let legacy_fields : T.field list =
          let fld rust wire ty requirement =
            {
              T.rust_name = rust;
              wire_name = wire;
              aliases = [];
              ty;
              requirement;
              deserialize_with = None;
              experimental = None;
            }
          in
          [
            fld "namespace" "namespace" (T.T_option T.T_string)
              T.Optional_implicit;
            fld "name" "name" T.T_string T.Required;
            fld "description" "description" T.T_string T.Required;
            fld "input_schema" "inputSchema" T.T_any T.Required;
            fld "output_schema" "outputSchema" (T.T_option T.T_any)
              T.Optional_implicit;
            fld "defer_loading" "deferLoading" (T.T_option T.T_bool)
              T.Optional_implicit;
            fld "expose_to_context" "exposeToContext" (T.T_option T.T_bool)
              T.Optional_implicit;
          ]
        in
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | J.Object _ as item :: rest -> (
              match decode_fields ~deny_unknown:false legacy_fields
                      (match item with J.Object f -> f | _ -> [])
              with
              | Ok normalized -> go (normalized :: acc) rest
              | Error _ as err -> err)
          | other :: _ ->
              Error (invalid_type other "struct LegacyDynamicToolSpec")
        in
        (match go [] items with
        | Error _ as err -> err
        | Ok specs ->
            (* group_dynamic_tools_by_namespace: first-appearance
               order, namespace description "" *)
            let grouped = ref [] in
            List.iter
              (fun spec ->
                let function_spec =
                  let defer =
                    match J.find "deferLoading" spec with
                    | Some (J.Bool b) -> b
                    | _ -> (
                        match J.find "exposeToContext" spec with
                        | Some (J.Bool visible) -> not visible
                        | _ -> false)
                  in
                  J.Object
                    ([
                       ("name", Option.value (J.find "name" spec) ~default:J.Null);
                       ( "description",
                         Option.value (J.find "description" spec)
                           ~default:J.Null );
                       ( "inputSchema",
                         Option.value (J.find "inputSchema" spec)
                           ~default:J.Null );
                     ]
                    @ (match J.find "outputSchema" spec with
                      | Some (J.Null) | None -> []
                      | Some schema -> [ ("outputSchema", schema) ])
                    @
                    if defer then [ ("deferLoading", J.Bool true) ] else [])
                in
                match J.find "namespace" spec with
                | Some (J.String namespace) -> (
                    let tool =
                      J.Object
                        [
                          ("type", J.String "function");
                        ]
                      |> fun _ ->
                      (* DynamicToolNamespaceTool is internally
                         tagged with flattened function fields *)
                      match function_spec with
                      | J.Object fields ->
                          J.Object (("type", J.String "function") :: fields)
                      | other -> other
                    in
                    match
                      List.find_opt
                        (fun entry ->
                          J.string_field "name" entry = Some namespace
                          && J.string_field "type" entry = Some "namespace")
                        !grouped
                    with
                    | Some _ ->
                        grouped :=
                          List.map
                            (fun entry ->
                              if
                                J.string_field "name" entry = Some namespace
                                && J.string_field "type" entry
                                   = Some "namespace"
                              then
                                match entry with
                                | J.Object fields ->
                                    J.Object
                                      (List.map
                                         (fun (k, v) ->
                                           if k = "tools" then
                                             match v with
                                             | J.Array tools ->
                                                 (k, J.Array (tools @ [ tool ]))
                                             | _ -> (k, v)
                                           else (k, v))
                                         fields)
                                | other -> other
                              else entry)
                            !grouped
                    | None ->
                        grouped :=
                          !grouped
                          @ [
                              J.Object
                                [
                                  ("type", J.String "namespace");
                                  ("name", J.String namespace);
                                  ("description", J.String "");
                                  ("tools", J.Array [ tool ]);
                                ];
                            ])
                | _ ->
                    grouped :=
                      !grouped
                      @ [
                          (match function_spec with
                          | J.Object fields ->
                              J.Object (("type", J.String "function") :: fields)
                          | other -> other);
                        ])
              specs;
            Ok (J.Array !grouped))
  | _ -> Error (invalid_type value "a sequence")

and decode_enum (d : T.type_def) (json : J.t) : (J.t, string) result =
  match d with
  | T.Enum_def e -> (
      let variant_names =
        List.concat_map
          (fun (v : T.variant) -> v.v_wire :: v.v_aliases)
          e.variants
      in
      let find_variant wire =
        List.find_opt
          (fun (v : T.variant) -> v.v_wire = wire || List.mem wire v.v_aliases)
          e.variants
      in
      let other_variant =
        List.find_opt (fun (v : T.variant) -> v.v_other) e.variants
      in
      let decode_variant_fields (v : T.variant) fields =
        match v.v_kind with
        | T.V_struct field_defs ->
            decode_fields ~deny_unknown:e.deny_unknown field_defs fields
        | T.V_unit -> Ok (J.Object [])
        | T.V_tuple _ ->
            Error
              (Printf.sprintf
                 "invalid type: map, expected tuple variant %s::%s" e.name
                 v.v_rust)
      in
      (* SandboxPolicy hand-written Deserialize post-checks
         (v2/permissions.rs), wording verbatim *)
      let sandbox_post_check normalized =
        if e.name <> "SandboxPolicy" then Ok normalized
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
      (* MultiAgentMode hand-written wire (config_types.rs):
         MultiAgentModeWire::None deserializes to Custom(""),
         so the string "none" is a valid alias, not an unknown
         variant. *)
      if e.name = "MultiAgentMode" && json = J.String "none" then
        Ok (J.Object [ ("custom", J.String "") ])
      else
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
                  | T.V_tuple [ one ] -> decode one json
                  | T.V_tuple tys -> decode (T.T_tuple tys) json
                  | T.V_struct field_defs -> (
                      match json with
                      | J.Object fields ->
                          decode_fields ~deny_unknown:e.deny_unknown
                            field_defs fields
                      | _ -> Error "struct variant")
                in
                match attempt with
                | Ok _ as ok -> ok
                | Error _ ->
                    if v.v_other then Ok json else try_variants rest)
          in
          try_variants e.variants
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
                  | Some v -> Ok (J.String v.v_wire)
                  | None -> Error (unknown_variant wire variant_names)))
          | J.Object [ (wire, value) ] -> (
              match find_variant wire with
              | None -> Error (unknown_variant wire variant_names)
              | Some v -> (
                  match v.v_kind with
                  | T.V_unit ->
                      Error
                        (Printf.sprintf
                           "invalid type: map, expected unit variant %s::%s"
                           e.name v.v_rust)
                  | T.V_tuple [ one ] -> (
                      match decode one value with
                      | Ok normalized ->
                          Ok (J.Object [ (v.v_wire, normalized) ])
                      | Error _ as err -> err)
                  | T.V_tuple tys -> (
                      match decode (T.T_tuple tys) value with
                      | Ok normalized ->
                          Ok (J.Object [ (v.v_wire, normalized) ])
                      | Error _ as err -> err)
                  | T.V_struct _ -> (
                      match value with
                      | J.Object fields -> (
                          match decode_variant_fields v fields with
                          | Ok normalized ->
                              Ok (J.Object [ (v.v_wire, normalized) ])
                          | Error _ as err -> err)
                      | _ ->
                          Error
                            (invalid_type value
                               (Printf.sprintf "struct variant %s::%s" e.name
                                  v.v_rust)))))
          | J.Object _ -> Error "expected map with a single key"
          | _ -> Error (invalid_type json ("enum " ^ e.name)))
      | T.Internal tag -> (
          match json with
          | J.Object fields -> (
              let tag_values =
                List.filter_map
                  (fun (k, v) -> if k = tag then Some v else None)
                  fields
              in
              match tag_values with
              | [] -> Error (missing_field tag)
              | _ :: _ :: _ -> Error (duplicate_field tag)
              | [ J.String wire ] -> (
                  match find_variant wire with
                  | None -> Error (unknown_variant wire variant_names)
                  | Some v -> (
                      let rest =
                        List.filter (fun (k, _) -> k <> tag) fields
                      in
                      match v.v_kind with
                      | T.V_unit ->
                          if e.deny_unknown && rest <> [] then
                            Error
                              (unknown_field (fst (List.hd rest))
                                 [ tag ])
                          else
                            sandbox_post_check
                              (J.Object [ (tag, J.String v.v_wire) ])
                      | T.V_struct _ -> (
                          match decode_variant_fields v rest with
                          | Ok (J.Object normalized) ->
                              sandbox_post_check
                                (J.Object
                                   ((tag, J.String v.v_wire) :: normalized))
                          | Ok other -> Ok other
                          | Error _ as err -> err)
                      | T.V_tuple [ one ] -> (
                          (* internally-tagged tuple variant wrapping
                             a struct (DynamicToolSpec::Function):
                             the remaining fields are the struct *)
                          match decode one (J.Object rest) with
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
              | [ other ] ->
                  Error (invalid_type other "variant identifier"))
          | _ -> Error (invalid_type json ("enum " ^ e.name)))
      | T.Adjacent (tag, content) -> (
          match json with
          | J.Object fields -> (
              match List.assoc_opt tag fields with
              | None -> Error (missing_field tag)
              | Some (J.String wire) -> (
                  match find_variant wire with
                  | None -> Error (unknown_variant wire variant_names)
                  | Some v -> (
                      let unknown =
                        List.filter
                          (fun (k, _) -> k <> tag && k <> content)
                          fields
                      in
                      if e.deny_unknown && unknown <> [] then
                        Error
                          (unknown_field (fst (List.hd unknown))
                             [ tag; content ])
                      else
                        match (v.v_kind, List.assoc_opt content fields) with
                        | T.V_unit, _ ->
                            Ok (J.Object [ (tag, J.String v.v_wire) ])
                        | T.V_tuple [ one ], Some value -> (
                            match decode one value with
                            | Ok normalized ->
                                Ok
                                  (J.Object
                                     [
                                       (tag, J.String v.v_wire);
                                       (content, normalized);
                                     ])
                            | Error _ as err -> err)
                        | T.V_tuple tys, Some value -> (
                            match decode (T.T_tuple tys) value with
                            | Ok normalized ->
                                Ok
                                  (J.Object
                                     [
                                       (tag, J.String v.v_wire);
                                       (content, normalized);
                                     ])
                            | Error _ as err -> err)
                        | T.V_struct _, Some (J.Object inner) -> (
                            match decode_variant_fields v inner with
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
                              (invalid_type other
                                 (Printf.sprintf "struct variant %s::%s"
                                    e.name v.v_rust))
                        | _, None -> Error (missing_field content)))
              | Some other -> Error (invalid_type other "variant identifier"))
          | _ -> Error (invalid_type json ("enum " ^ e.name))))
  | _ -> assert false

(* ================= method envelope ================= *)

(* common.rs ClientRequest: internally tagged on "method"; an
   unknown wire name is an unknown-variant error listing every
   method (message_processor wraps as "Invalid request: ..."). *)
let unknown_method_error method_ =
  R.invalid_request
    ("Invalid request: "
    ^ unknown_variant method_
        (List.map (fun (s : T.method_spec) -> s.wire) T.client_method_specs))

(* Deserialize one client request's params.  Presence semantics:
   Params_required missing -> missing field `params`;
   optional (Option<_> params or #[serde(default)] meta) missing
   -> None (normalized null).  Returns the spec, the normalized
   params and the buffered params value the handler sees;
   the error string is the serde error (caller wraps).
   Buffering (unit round 18): the unknown-method tag is read
   first, then the whole params tree is Content-buffered --
   an i128/u128-range integer anywhere fails before typed
   decode, and non-canonical numbers materialize as the
   private-number object before guards or side effects. *)
let decode_client_params wire (params : J.t option) :
    (T.method_spec * J.t * J.t option, string) result =
  match T.find_client_spec wire with
  | None ->
      Error
        (unknown_variant wire
           (List.map (fun (s : T.method_spec) -> s.wire)
              T.client_method_specs))
  | Some spec -> (
      match params with
      | None -> (
          match spec.presence with
          | T.Params_required -> Error (missing_field "params")
          | T.Params_optional_implicit | T.Params_optional_default ->
              Ok (spec, J.Null, None))
      | Some json -> (
          match NB.buffering_error json with
          | Some err -> Error err
          | None ->
              let buffered = NB.buffer_value json in
              if json = J.Null && spec.presence = T.Params_required then
                Error (missing_field "params")
              else
                match decode spec.params buffered with
                | Ok normalized -> Ok (spec, normalized, Some buffered)
                | Error _ as err -> err))

(* ServerRequest params (outbound shape check) and
   response_from_result (inbound client result decode). *)
let decode_server_params wire (params : J.t) :
    (T.method_spec * J.t, string) result =
  match T.find_server_spec wire with
  | None ->
      Error
        (unknown_variant wire
           (List.map (fun (s : T.method_spec) -> s.wire)
              T.server_method_specs))
  | Some spec -> (
      match decode spec.params params with
      | Ok normalized -> Ok (spec, normalized)
      | Error _ as err -> err)

let decode_server_response wire (result : J.t) :
    (T.method_spec * J.t, string) result =
  match T.find_server_spec wire with
  | None ->
      Error
        (unknown_variant wire
           (List.map (fun (s : T.method_spec) -> s.wire)
              T.server_method_specs))
  | Some spec -> (
      match spec.response with
      | None -> Ok (spec, result)
      | Some ty -> (
          match decode ty result with
          | Ok normalized -> Ok (spec, normalized)
          | Error _ as err -> err))

(* Unknown-field policy of a method's params type, for coverage
   reporting: deny_unknown_fields / flatten-collect / ignore. *)
let unknown_field_policy (spec : T.method_spec) =
  let rec of_ty = function
    | T.T_named name -> (
        match T.find_type name with
        | Some (T.Struct_def d) ->
            if
              List.exists
                (fun (f : T.field) -> f.requirement = T.Flatten)
                d.fields
            then "flatten-collect"
            else if d.deny_unknown then "deny_unknown_fields"
            else "ignore"
        | Some (T.Enum_def d) ->
            if d.deny_unknown then "deny_unknown_fields" else "ignore"
        | Some (T.Alias_def d) -> of_ty d.target
        | _ -> "ignore")
    | T.T_option inner -> of_ty inner
    | _ -> "ignore"
  in
  of_ty spec.params

(* ================= experimentalApi gate wiring ================= *)
(* experimental_reason_expr (common.rs): a method-level
   #[experimental(reason)] always wins and params are NOT
   inspected; otherwise only inspect_params: true methods get
   field-level gating from the params type's ExperimentalApi
   derive (field declaration order, first reason wins; presence
   by type shape: Option is_some -- explicit null does not
   trigger -- bool value, Vec/Map non-empty, anything else
   always; #[experimental(nested)] recurses).  The walk below
   runs over the normalized (typed) params, which is what the
   derive sees after deserialize.  Codex_appserver_dispatch_semantics carries the
   same table as raw-JSON presence checks; this is the typed
   wiring used by dispatch. *)

let rec experimental_reason_of_value (ty : T.ty) (json : J.t) : string option =
  match ty with
  | T.T_option inner -> (
      match json with
      | J.Null -> None
      | _ -> experimental_reason_of_value inner json)
  | T.T_vec inner | T.T_set inner -> (
      match json with
      | J.Array items ->
          List.find_map (experimental_reason_of_value inner) items
      | _ -> None)
  | T.T_map (_, value_ty) -> (
      match json with
      | J.Object fields ->
          List.find_map
            (fun (_, value) -> experimental_reason_of_value value_ty value)
            fields
      | _ -> None)
  | T.T_named name -> (
      match T.find_type name with
      | Some (T.Alias_def d) -> experimental_reason_of_value d.target json
      | Some (T.Struct_def d) ->
          experimental_reason_of_fields d.fields json
      | Some (T.Enum_def _ as def) -> experimental_reason_of_enum def json
      | Some (T.Tuple_struct_def d) -> (
          match d.types with
          | [ one ] -> experimental_reason_of_value one json
          | _ -> None)
      | None -> None)
  | _ -> None

and experimental_reason_of_fields (fields : T.field list) (json : J.t) :
    string option =
  let rec go = function
    | [] -> None
    | (f : T.field) :: rest -> (
        let value = J.find f.wire_name json in
        let hit =
          match f.experimental with
          | Some "nested" -> (
              match value with
              | None -> None
              | Some value -> experimental_reason_of_value f.ty value)
          | Some reason ->
              let present =
                match (f.ty, value) with
                | T.T_option _, Some J.Null | _, None -> false
                | T.T_option _, Some _ -> true
                | T.T_bool, Some (J.Bool b) -> b
                | (T.T_vec _ | T.T_set _), Some (J.Array (_ :: _)) -> true
                | T.T_map _, Some (J.Object (_ :: _)) -> true
                | (T.T_vec _ | T.T_set _ | T.T_map _), Some _ -> false
                | _, Some _ -> true
              in
              if present then Some reason else None
          | None ->
              (* flatten fields carry the nested type's fields
                 inline in the normalized object *)
              if f.requirement = T.Flatten then
                experimental_reason_of_value f.ty json
              else None
        in
        match hit with Some _ as hit -> hit | None -> go rest)
  in
  go fields

and experimental_reason_of_enum (e : T.type_def) (json : J.t) : string option =
  match e with
  | T.Enum_def enum ->
      let selected =
        match enum.tagging with
        | T.External -> (
            match json with
            | J.String wire -> Some (wire, J.Object [])
            | J.Object [ (wire, value) ] -> Some (wire, value)
            | _ -> None)
        | T.Internal tag -> (
            match J.string_field tag json with
            | Some wire -> Some (wire, json)
            | None -> None)
        | T.Adjacent (tag, content) -> (
            match J.string_field tag json with
            | Some wire ->
                Some
                  ( wire,
                    Option.value (J.find content json) ~default:(J.Object [])
                  )
            | None -> None)
        | T.Untagged -> None
      in
      (match selected with
      | None -> None
      | Some (wire, value) -> (
          match
            List.find_opt
              (fun (v : T.variant) ->
                v.v_wire = wire || List.mem wire v.v_aliases)
              enum.variants
          with
          | None -> None
          | Some v -> (
              match v.v_experimental with
              | Some "nested" -> (
                  match v.v_kind with
                  | T.V_struct fields ->
                      experimental_reason_of_fields fields value
                  | T.V_tuple [ one ] ->
                      experimental_reason_of_value one value
                  | _ -> None)
              | Some reason -> Some reason
              | None -> (
                  match v.v_kind with
                  | T.V_struct fields ->
                      experimental_reason_of_fields fields value
                  | _ -> None))))
  | _ -> None

let experimental_reason (spec : T.method_spec) (normalized : J.t) :
    string option =
  match spec.experimental with
  | Some reason -> Some reason
  | None ->
      if spec.inspect_params then
        experimental_reason_of_value spec.params normalized
      else None

(* dispatch_initialized_client_request gate: runs after
   deserialize and the Not-initialized check, before turn
   admission / serialization queueing. *)
let experimental_gate ~experimental_api_enabled (spec : T.method_spec)
    (normalized : J.t) : (unit, R.error) result =
  match experimental_reason spec normalized with
  | Some reason when not experimental_api_enabled ->
      Error (R.invalid_request (R.experimental_required_message reason))
  | _ -> Ok ()

(* Coverage counters for COVERAGE.md / selftest assertions. *)
let coverage_counts =
  let fields =
    List.concat_map
      (fun d ->
        match d with
        | T.Struct_def s -> s.fields
        | T.Enum_def e ->
            List.concat_map
              (fun (v : T.variant) ->
                match v.v_kind with T.V_struct f -> f | _ -> [])
              e.variants
        | _ -> [])
      T.registry
  in
  let count_req req =
    List.length (List.filter (fun (f : T.field) -> f.requirement = req) fields)
  in
  [
    ("client_methods", List.length T.client_method_specs);
    ("server_methods", List.length T.server_method_specs);
    ("registry_types", List.length T.registry);
    ("fields", List.length fields);
    ("required_fields", count_req T.Required);
    ("optional_implicit_fields", count_req T.Optional_implicit);
    ("flatten_fields", count_req T.Flatten);
    ( "default_fields",
      List.length
        (List.filter
           (fun (f : T.field) ->
             match f.requirement with T.Default _ -> true | _ -> false)
           fields) );
    ( "inspect_params_methods",
      List.length
        (List.filter
           (fun (s : T.method_spec) -> s.inspect_params)
           T.client_method_specs) );
    ( "experimental_methods",
      List.length
        (List.filter
           (fun (s : T.method_spec) -> s.experimental <> None)
           T.client_method_specs) );
    ( "deny_unknown_types",
      List.length
        (List.filter
           (fun d ->
             match d with
             | T.Struct_def s -> s.deny_unknown
             | T.Enum_def e -> e.deny_unknown
             | _ -> false)
           T.registry) );
  ]
