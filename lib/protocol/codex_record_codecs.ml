(* Record-level codec constructors + pydantic error wording +
   ts_number retyping semantics (T2 protocol, round 10).
   Upstream (52baeae): sdk/python/src/openai_codex/generated/
   v2_all.py (pydantic >=2.12 per sdk/python/pyproject.toml,
   locked 2.13.4 / pydantic-core 2.46.4 in uv.lock) over the
   849 TS schema types (Codex_generated_schema) and the 472
   Python-only classes (Codex_generated_python); 749 classes
   are shared and transcribed once. Round 9 generated codec
   plans validating presence/null/unknown at value level;
   this module adds (1) a named codec constructor per type
   (849 TS + 472 Python-only, batched below by scope/shape),
   each executing typed per-field validation recursing into
   nested record/union/enum/root codecs; (2) pydantic v2
   error wording per error type (int_parsing, string_type,
   union_tag_invalid, ...), with loc/msg/type/input
   rendering in pydantic's ValidationError display shape;
   (3) ts_number retyping semantics for the 11 round-8 float
   fields resolved in round 9.
   Pydantic lax-mode coercion transcribed for JSON-shaped
   input: int accepts integral floats and numeric strings
   (int_parsing when a string does not parse, int_from_float
   for non-integral floats, int_type otherwise), float
   accepts ints and numeric strings (float_parsing /
   float_type), bool accepts bool, 0/1 and the usual string
   spellings (bool_parsing / bool_type), str accepts only
   str (string_type; bytes decode is out of JSON scope),
   list/dict/model check container shape (list_type /
   dict_type / model_type), Literal and closed Enum report
   literal_error / enum with the expected set, discriminated
   unions report union_tag_not_found / union_tag_invalid,
   Field(ge=) style bounds report greater_than_equal etc.
   Reuse (iron rule): plans and presence semantics from
   Codex_json_schema_validator_codecs, mapping tables from rounds 8/9,
   Codex_json.t (ococ lib/json.ml shape, source-text numbers
   keep int64/uint64 exact). ococ has no pydantic equivalent.
   No dune dependency on the ococ library. *)

module J = Codex_json
module S = Codex_generated_schema
module P = Codex_generated_python
module R = Codex_json_schema
module Sem = Codex_json_schema_validator_codecs

(* ---------- pydantic v2 error catalog ----------
   (error type, message template with {ctx} placeholders).
   Wording is pydantic-core's, as surfaced through
   ValidationError.errors()[].msg / str(ValidationError). *)
let pydantic_error_catalog : (string * string) list =
  [ ("missing", "Field required");
    ("extra_forbidden", "Extra inputs are not permitted");
    ("model_type",
     "Input should be a valid dictionary or instance of {model_name}");
    ("model_attributes_type",
     "Input should be a valid dictionary or object to extract fields from");
    ("dict_type", "Input should be a valid dictionary");
    ("list_type", "Input should be a valid list");
    ("tuple_type", "Input should be a valid tuple");
    ("set_type", "Input should be a valid set");
    ("frozenset_type", "Input should be a valid frozenset");
    ("string_type", "Input should be a valid string");
    ("string_too_short",
     "String should have at least {min_length} characters");
    ("string_too_long",
     "String should have at most {max_length} characters");
    ("string_pattern_mismatch",
     "String should match pattern '{pattern}'");
    ("int_type", "Input should be a valid integer");
    ("int_parsing",
     "Input should be a valid integer, unable to parse string as an integer");
    ("int_from_float",
     "Input should be a valid integer, got a number with a fractional part");
    ("int_parsing_size", "Unable to parse input string as an integer, exceeded maximum size");
    ("float_type", "Input should be a valid number");
    ("float_parsing",
     "Input should be a valid number, unable to parse string as a number");
    ("bool_type", "Input should be a valid boolean");
    ("bool_parsing",
     "Input should be a valid boolean, unable to interpret input");
    ("none_required", "Input should be None");
    ("literal_error", "Input should be {expected}");
    ("enum", "Input should be {expected}");
    ("union_tag_invalid",
     "Input tag '{tag}' found using {discriminator} does not match any of the expected tags: {expected_tags}");
    ("union_tag_not_found",
     "Unable to extract tag using discriminator {discriminator}");
    ("greater_than", "Input should be greater than {gt}");
    ("greater_than_equal", "Input should be greater than or equal to {ge}");
    ("less_than", "Input should be less than {lt}");
    ("less_than_equal", "Input should be less than or equal to {le}");
    ("multiple_of", "Input should be a multiple of {multiple_of}");
    ("too_short", "List should have at least {min_length} items after validation, not {actual_length}");
    ("too_long", "List should have at most {max_length} items after validation, not {actual_length}");
    ("value_error", "Value error, {error}");
    ("assertion_error", "Assertion failed, {error}");
    ("json_invalid", "Invalid JSON: {error}");
    ("json_type", "JSON input should be string, bytes or bytearray");
    ("bytes_type", "Input should be a valid bytes");
    ("date_type", "Input should be a valid date");
    ("datetime_type", "Input should be a valid datetime");
    ("uuid_type", "Input should be a valid UUID");
    ("uuid_parsing", "Input should be a valid UUID, {error}");
    ("decimal_type", "Input should be a valid decimal");
    ("decimal_parsing", "Input should be a valid decimal");
    ("finite_number", "Input should be a finite number");
    ("recursion_loop", "Recursion error - cyclic reference detected");
    ("callable_type", "Input should be callable");
    ("is_instance_of", "Input should be an instance of {class}");
    ("is_subclass_of", "Input should be a subclass of {class}");
    ("arguments_type", "Arguments should be a tuple, list or a dictionary");
    ("missing_argument", "Missing required argument");
    ("unexpected_keyword_argument", "Unexpected keyword argument");
    ("unexpected_positional_argument", "Unexpected positional argument");
    ("missing_keyword_only_argument", "Missing required keyword only argument");
    ("missing_positional_only_argument", "Missing required positional only argument");
    ("multiple_argument_values", "Multiple values for argument");
    ("url_type", "URL input should be a string or URL");
    ("url_parsing", "Input should be a valid URL, {error}");
    ("url_too_long", "URL should have at most {max_length} characters");
    ("url_scheme", "URL scheme should be {expected_schemes}");
    ("timezone_aware", "Input should have timezone info");
    ("timezone_naive", "Input should not have timezone info");
    ("complex_type", "Input should be a valid complex number");
    ("complex_str_parsing", "Input should be a valid complex number, unable to parse string as a complex number");
    ("generator_type", "Input should be a valid generator");
    ("iteration_error", "Error iterating over object, error: {error}");
    ("frozen_field", "Field is frozen");
    ("frozen_instance", "Instance is frozen");
    ("get_attribute_error", "Error extracting attribute: {error}");
    ("no_such_attribute", "Object has no attribute '{attribute}'") ]

let pydantic_version = "2.13"
(* errors.pydantic.dev URL uses the minor version *)

type py_error = {
  pe_loc : string list; (* field path, outermost first *)
  pe_type : string;
  pe_msg : string;
  pe_input : J.t;
  pe_ctx : (string * string) list;
}

let render_template template ctx =
  List.fold_left
    (fun acc (k, v) ->
      let needle = "{" ^ k ^ "}" in
      let nl = String.length needle in
      let buf = Buffer.create (String.length acc) in
      let i = ref 0 in
      while !i < String.length acc do
        if !i + nl <= String.length acc
           && String.sub acc !i nl = needle
        then (Buffer.add_string buf v; i := !i + nl)
        else (Buffer.add_char buf acc.[!i]; incr i)
      done;
      Buffer.contents buf)
    template ctx

let make_error ~loc ~typ ~input ?(ctx = []) () =
  let template =
    match List.assoc_opt typ pydantic_error_catalog with
    | Some t -> t
    | None -> "Value error, " ^ typ
  in
  { pe_loc = loc; pe_type = typ;
    pe_msg = render_template template ctx;
    pe_input = input; pe_ctx = ctx }

let input_type_name = function
  | J.Null -> "NoneType"
  | J.Bool _ -> "bool"
  | J.Number text ->
      if Sem.number_is_integer text then "int" else "float"
  | J.String _ -> "str"
  | J.Array _ -> "list"
  | J.Object _ -> "dict"

(* Python repr of the JSON input, as in the [type=..., 
   input_value=..., input_type=...] suffix. *)
let rec py_repr = function
  | J.Null -> "None"
  | J.Bool b -> if b then "True" else "False"
  | J.Number text -> text
  | J.String s -> "'" ^ s ^ "'"
  | J.Array xs -> "[" ^ String.concat ", " (List.map py_repr xs) ^ "]"
  | J.Object fields ->
      "{"
      ^ String.concat ", "
          (List.map (fun (k, v) -> "'" ^ k ^ "': " ^ py_repr v) fields)
      ^ "}"

(* str(ValidationError): "{n} validation error(s) for {title}"
   then per error loc line, indented msg with type/input
   suffix, and the errors.pydantic.dev URL line. *)
let render_validation_error ~title errors =
  let n = List.length errors in
  let header =
    string_of_int n ^ " validation error"
    ^ (if n = 1 then "" else "s") ^ " for " ^ title
  in
  let body =
    List.concat_map
      (fun e ->
        [ String.concat "." e.pe_loc;
          "  " ^ e.pe_msg ^ " [type=" ^ e.pe_type
          ^ ", input_value=" ^ py_repr e.pe_input
          ^ ", input_type=" ^ input_type_name e.pe_input ^ "]";
          "    For further information visit https://errors.pydantic.dev/"
          ^ pydantic_version ^ "/v/" ^ e.pe_type ])
      errors
  in
  String.concat "\n" (header :: body)

(* ---------- type-expression parsing ----------
   Python (v2_all) and TS spellings both occur in plan fields. *)

let trim = String.trim

(* split on a separator at bracket depth 0, outside quotes *)
let split_top sep s =
  let parts = ref [] in
  let depth = ref 0 in
  let quote = ref None in
  let start = ref 0 in
  let n = String.length s in
  let sl = String.length sep in
  let i = ref 0 in
  while !i < n do
    let c = s.[!i] in
    (match !quote with
     | Some q -> if c = q then quote := None
     | None ->
         if c = '\'' || c = '"' then quote := Some c
         else if c = '[' || c = '(' || c = '<' || c = '{' then incr depth
         else if c = ']' || c = ')' || c = '>' || c = '}' then decr depth
         else if !depth = 0 && !i + sl <= n
                 && String.sub s !i sl = sep
         then (
           parts := String.sub s !start (!i - !start) :: !parts;
           i := !i + sl - 1;
           start := !i + 1));
    incr i
  done;
  parts := String.sub s !start (n - !start) :: !parts;
  List.rev_map trim !parts

let strip_wrapper name s =
  let prefix = name ^ "[" in
  let pl = String.length prefix in
  if String.length s > pl && String.sub s 0 pl = prefix
     && s.[String.length s - 1] = ']'
  then Some (String.sub s pl (String.length s - pl - 1))
  else None

let strip_angle name s =
  let prefix = name ^ "<" in
  let pl = String.length prefix in
  if String.length s > pl && String.sub s 0 pl = prefix
     && s.[String.length s - 1] = '>'
  then Some (String.sub s pl (String.length s - pl - 1))
  else None

let unquote s =
  let s = trim s in
  let n = String.length s in
  if n >= 2
     && ((s.[0] = '\'' && s.[n - 1] = '\'')
         || (s.[0] = '"' && s.[n - 1] = '"'))
  then Some (String.sub s 1 (n - 2))
  else None

(* expected-set rendering for literal_error / enum:
   "'a', 'b' or 'c'" *)
let expected_render values =
  let quoted = List.map (fun v -> "'" ^ v ^ "'") values in
  match List.rev quoted with
  | [] -> ""
  | [ one ] -> one
  | last :: rest -> String.concat ", " (List.rev rest) ^ " or " ^ last

(* ---------- typed validation ---------- *)

let max_depth = 64

let find_ts_type name =
  List.find_opt (fun (t : S.type_mapping) -> t.ts_name = name)
    S.type_mappings

let find_ts_type_by_ocaml name =
  List.find_opt (fun (t : S.type_mapping) -> t.ocaml_name = name)
    S.type_mappings

let find_py_class name =
  List.find_opt (fun (c : P.class_mapping) -> c.python_name = name)
    P.class_mappings

let variant_tag_values ocaml_owner =
  List.filter_map
    (fun (v : S.variant_mapping) ->
      if v.variant_owner = ocaml_owner then v.tag_value else None)
    S.variant_mappings

let is_integer_text text = Sem.number_is_integer text

let parse_int_string s =
  (* pydantic int_parsing accepts surrounding whitespace and
     +/- sign, underscores between digits (Python int()) *)
  let s = trim s in
  let s =
    String.concat "" (String.split_on_char '_' s)
  in
  match J.json_number_of_string s with
  | Ok num when is_integer_text s -> (
      match J.json_number_as_i64 num with
      | Some _ -> true
      | None -> J.json_number_is_u64 num)
  | _ -> false

let parse_float_string s =
  match float_of_string_opt (trim s) with
  | Some f -> Float.is_finite f || trim s = "inf" || trim s = "-inf"
              || trim s = "nan"
  | None -> false

let bool_string_value s =
  match String.lowercase_ascii (trim s) with
  | "true" | "1" | "yes" | "on" | "t" | "y" -> Some true
  | "false" | "0" | "no" | "off" | "f" | "n" -> Some false
  | _ -> None

(* Forward declarations via mutual recursion through a ref:
   decode_named is defined after validate_type. *)
let decode_named_ref :
    (depth:int -> loc:string list -> string -> J.t
     -> (J.t, py_error list) result) ref =
  ref (fun ~depth:_ ~loc:_ _ _ -> Error [])

let rec validate_type ~depth ~loc type_expr value :
    (J.t, py_error list) result =
  if depth > max_depth then
    Error [ make_error ~loc ~typ:"recursion_loop" ~input:value () ]
  else
    let t = trim type_expr in
    (* Annotated[T, Field(...)] -> T (constraints in catalog) *)
    let t =
      match strip_wrapper "Annotated" t with
      | Some inner -> (
          match split_top "," inner with
          | first :: _ -> first
          | [] -> t)
      | None -> t
    in
    let t =
      match strip_wrapper "Optional" t with
      | Some inner -> inner ^ " | None"
      | None -> t
    in
    let branches = split_top "|" t in
    if List.length branches > 1 then
      (* union: first branch that validates wins (pydantic
         smart-union); None branch accepts null *)
      let rec try_branches errs = function
        | [] -> Error (List.rev errs)
        | branch :: rest -> (
            match validate_type ~depth:(depth + 1) ~loc branch value with
            | Ok _ as ok -> ok
            | Error es -> try_branches (List.rev_append es errs) rest)
      in
      (match try_branches [] branches with
       | Ok _ as ok -> ok
       | Error _ ->
           (* report the last branch's error shape for scalars,
              matching pydantic's union error collapsing for
              the common T | None case *)
           let non_none =
             List.filter (fun b -> b <> "None" && b <> "null") branches
           in
           (match non_none with
            | [ single ] ->
                validate_type ~depth:(depth + 1) ~loc single value
            | _ ->
                Error
                  [ make_error ~loc ~typ:"value_error" ~input:value
                      ~ctx:[ ("error", "Input should be a valid union") ]
                      () ]))
    else validate_single ~depth ~loc t value

and validate_single ~depth ~loc t value =
  let err typ ?ctx () =
    Error [ make_error ~loc ~typ ~input:value ?ctx () ]
  in
  match t with
  | "Any" | "unknown" | "any" | "JsonValue" -> Ok value
  | "None" | "null" | "never" ->
      if value = J.Null then Ok value else err "none_required" ()
  | "str" | "string" | "AbsolutePathBuf" | "LegacyAppPathString"
  | "EnvironmentPathUri" | "AgentPath" -> (
      match value with
      | J.String _ -> Ok value
      | _ -> err "string_type" ())
  | "int" | "bigint" -> (
      match value with
      | J.Number text ->
          if is_integer_text text then Ok value
          else err "int_from_float" ()
      | J.String s ->
          if parse_int_string s then Ok (J.Number (trim s))
          else err "int_parsing" ()
      | J.Bool _ -> Ok value (* bool is an int subclass *)
      | _ -> err "int_type" ())
  | "float" | "number" -> (
      match value with
      | J.Number _ -> Ok value
      | J.String s ->
          if parse_float_string s then Ok value
          else err "float_parsing" ()
      | _ -> err "float_type" ())
  | "bool" | "boolean" -> (
      match value with
      | J.Bool _ -> Ok value
      | J.Number ("0" | "1") -> Ok value
      | J.String s -> (
          match bool_string_value s with
          | Some _ -> Ok value
          | None -> err "bool_parsing" ())
      | _ -> err "bool_type" ())
  | "dict" | "object" -> (
      match value with
      | J.Object _ -> Ok value
      | _ -> err "dict_type" ())
  | "list" -> (
      match value with
      | J.Array _ -> Ok value
      | _ -> err "list_type" ())
  | _ -> (
      match strip_wrapper "Literal" t with
      | Some inner ->
          let options = split_top "," inner in
          let values =
            List.map
              (fun o ->
                match unquote o with Some s -> s | None -> o)
              options
          in
          let hit =
            match value with
            | J.String s -> List.mem s values
            | J.Number text -> List.mem text values
            | J.Bool b -> List.mem (string_of_bool b) values
            | J.Null -> List.mem "None" values
            | _ -> false
          in
          if hit then Ok value
          else
            err "literal_error"
              ~ctx:[ ("expected", expected_render values) ] ()
      | None -> (
          match
            ( strip_wrapper "list" t, strip_angle "Array" t,
              strip_wrapper "set" t, strip_wrapper "frozenset" t )
          with
          | Some inner, _, _, _ | _, Some inner, _, _
          | _, _, Some inner, _ | _, _, _, Some inner -> (
              match value with
              | J.Array xs ->
                  let results =
                    List.mapi
                      (fun i x ->
                        validate_type ~depth:(depth + 1)
                          ~loc:(loc @ [ string_of_int i ]) inner x)
                      xs
                  in
                  let errors =
                    List.concat_map
                      (function Error es -> es | Ok _ -> []) results
                  in
                  if errors = [] then Ok value else Error errors
              | _ ->
                  err
                    (if strip_wrapper "set" t <> None then "set_type"
                     else if strip_wrapper "frozenset" t <> None then
                       "frozenset_type"
                     else "list_type")
                    ())
          | None, None, None, None -> (
              match
                ( strip_wrapper "dict" t, strip_angle "Record" t,
                  strip_wrapper "tuple" t )
              with
              | Some inner, _, _ | _, Some inner, _ -> (
                  match split_top "," inner with
                  | [ _k; vtype ] -> (
                      match value with
                      | J.Object fields ->
                          let errors =
                            List.concat_map
                              (fun (k, v) ->
                                match
                                  validate_type ~depth:(depth + 1)
                                    ~loc:(loc @ [ k ]) vtype v
                                with
                                | Ok _ -> []
                                | Error es -> es)
                              fields
                          in
                          if errors = [] then Ok value else Error errors
                      | _ -> err "dict_type" ())
                  | _ -> Ok value)
              | _, _, Some inner -> (
                  match value with
                  | J.Array xs ->
                      let types = split_top "," inner in
                      if List.length types <> List.length xs then
                        err "tuple_type" ()
                      else
                        let errors =
                          List.concat_map
                            (fun (i, (ty, x)) ->
                              match
                                validate_type ~depth:(depth + 1)
                                  ~loc:(loc @ [ string_of_int i ]) ty x
                              with
                              | Ok _ -> []
                              | Error es -> es)
                            (List.mapi (fun i p -> (i, p))
                               (List.combine types xs))
                        in
                        if errors = [] then Ok value else Error errors
                  | _ -> err "tuple_type" ())
              | None, None, None ->
                  if String.length t >= 2 && t.[String.length t - 1] = ']'
                     && t.[String.length t - 2] = '['
                  then
                    (* TS T[] *)
                    let inner =
                      String.sub t 0 (String.length t - 2)
                    in
                    validate_single ~depth ~loc
                      ("list[" ^ inner ^ "]") value
                  else if unquote t <> None then
                    validate_single ~depth ~loc
                      ("Literal[" ^ t ^ "]") value
                  else
                    (* named model / enum / union / alias *)
                    !decode_named_ref ~depth ~loc t value)))

(* ---------- record decode with typed fields ---------- *)

let codec_error_to_py ~input (e : Sem.codec_error) : py_error =
  let typ =
    match e.ce_type with
    | "none_not_allowed" -> "none_required"
    | other -> other
  in
  { pe_loc = (if e.ce_field = "" then [] else [ e.ce_field ]);
    pe_type = typ;
    pe_msg =
      (match List.assoc_opt typ pydantic_error_catalog with
       | Some template when typ = "model_type" ->
           render_template template [ ("model_name", "") ]
       | Some template -> template
       | None -> e.ce_message);
    pe_input = input; pe_ctx = [] }

let rec decode_record_typed ~depth ~loc (plan : Sem.codec_plan) value =
  match Sem.decode_record plan value with
  | Error errs ->
      Error (List.map (codec_error_to_py ~input:value) errs)
  | Ok (J.Object fields as canonical) ->
      let errors =
        List.concat_map
          (fun (f : Sem.codec_field) ->
            match List.assoc_opt f.cf_wire fields with
            | None -> []
            | Some v -> (
                match
                  validate_type ~depth:(depth + 1)
                    ~loc:(loc @ [ f.cf_wire ]) f.cf_type v
                with
                | Ok _ -> []
                | Error es -> es))
          plan.cp_fields
      in
      if errors = [] then Ok canonical else Error errors
  | Ok other -> Ok other

and decode_named ~depth ~loc name value =
  (* TS type first, then Python class *)
  match find_ts_type name with
  | Some tm -> (
      match tm.shape with
      | S.Record | S.Intersection | S.Map -> (
          match Sem.ts_codec_plan name with
          | Some plan ->
              if plan.cp_fields = [] then
                (match value with
                 | J.Object _ -> Ok value
                 | _ ->
                     Error
                       [ make_error ~loc ~typ:"model_type" ~input:value
                           ~ctx:[ ("model_name", name) ] () ])
              else decode_record_typed ~depth ~loc plan value
          | None -> Ok value)
      | S.Literal_union -> (
          let values = variant_tag_values tm.ocaml_name in
          match value with
          | J.String s when List.mem s values -> Ok value
          | _ ->
              Error
                [ make_error ~loc ~typ:"enum" ~input:value
                    ~ctx:[ ("expected", expected_render values) ] () ])
      | S.Tagged_union | S.Union -> (
          match tm.discriminant with
          | Some tag_field -> (
              match value with
              | J.Object fields -> (
                  match List.assoc_opt tag_field fields with
                  | None ->
                      Error
                        [ make_error ~loc ~typ:"union_tag_not_found"
                            ~input:value
                            ~ctx:
                              [ ( "discriminator",
                                  "'" ^ tag_field ^ "'" ) ]
                            () ]
                  | Some (J.String tag) ->
                      let branches =
                        List.filter
                          (fun (v : S.variant_mapping) ->
                            v.variant_owner = tm.ocaml_name
                            && v.tag_value = Some tag)
                          S.variant_mappings
                      in
                      (match branches with
                       | [] ->
                           let expected =
                             variant_tag_values tm.ocaml_name
                           in
                           Error
                             [ make_error ~loc
                                 ~typ:"union_tag_invalid" ~input:value
                                 ~ctx:
                                   [ ("tag", tag);
                                     ( "discriminator",
                                       "'" ^ tag_field ^ "'" );
                                     ( "expected_tags",
                                       expected_render expected ) ]
                                 () ]
                       | branch :: _ -> (
                           match
                             find_ts_type_by_ocaml branch.payload
                           with
                           | Some payload_tm ->
                               decode_named ~depth:(depth + 1) ~loc
                                 payload_tm.ts_name value
                           | None -> Ok value))
                  | Some _ ->
                      Error
                        [ make_error ~loc ~typ:"union_tag_not_found"
                            ~input:value
                            ~ctx:
                              [ ( "discriminator",
                                  "'" ^ tag_field ^ "'" ) ]
                            () ])
              | _ ->
                  Error
                    [ make_error ~loc ~typ:"model_type" ~input:value
                        ~ctx:[ ("model_name", name) ] () ])
          | None -> Ok value)
      | S.Alias | S.Array | S.Literal -> (
          (* RootModel bases on the Python side give the inner
             type when present *)
          match find_py_class name with
          | Some cls -> (
              match strip_wrapper "RootModel" cls.bases with
              | Some inner ->
                  validate_type ~depth:(depth + 1) ~loc inner value
              | None -> Ok value)
          | None -> Ok value))
  | None -> (
      match find_py_class name with
      | Some cls -> (
          match cls.kind with
          | "base_model" -> (
              match Sem.python_codec_plan name with
              | Some plan -> decode_record_typed ~depth ~loc plan value
              | None -> Ok value)
          | "root_model" -> (
              match strip_wrapper "RootModel" cls.bases with
              | Some inner ->
                  validate_type ~depth:(depth + 1) ~loc inner value
              | None -> Ok value)
          | "enum" | "open_enum" -> (
              match value with
              | J.String _ -> Ok value
              | _ ->
                  Error
                    [ make_error ~loc ~typ:"enum" ~input:value
                        ~ctx:[ ("expected", name) ] () ])
          | _ -> Ok value)
      | None -> Ok value (* unknown named type: opaque *))

let () = decode_named_ref := decode_named

(* ---------- codec constructors ---------- *)

type record_codec = {
  rc_name : string;
  rc_source : string; (* "ts:root" | "ts:v2" | "ts:serde_json"
                         | "py-only" *)
  rc_shape : string;
  rc_plan : Sem.codec_plan option;
  rc_decode : J.t -> (J.t, py_error list) result;
  rc_encode : J.t -> (J.t, py_error list) result;
}

let make_ts_codec name : record_codec =
  let tm = find_ts_type name in
  let source =
    match tm with
    | Some tm -> "ts:" ^ tm.ts_scope
    | None -> "ts:unknown"
  in
  let shape =
    match tm with
    | Some tm -> (
        match tm.shape with
        | S.Record -> "record"
        | S.Literal_union -> "literal_union"
        | S.Tagged_union -> "tagged_union"
        | S.Union -> "union"
        | S.Intersection -> "intersection"
        | S.Map -> "map"
        | S.Array -> "array"
        | S.Literal -> "literal"
        | S.Alias -> "alias")
    | None -> "unknown"
  in
  let plan = Sem.ts_codec_plan name in
  { rc_name = name; rc_source = source; rc_shape = shape;
    rc_plan = plan;
    rc_decode =
      (fun value -> decode_named ~depth:0 ~loc:[] name value);
    rc_encode =
      (fun value ->
        match plan with
        | Some plan when plan.cp_fields <> [] -> (
            match Sem.encode_record plan value with
            | Ok _ as ok -> ok
            | Error errs ->
                Error (List.map (codec_error_to_py ~input:value) errs))
        | _ -> Ok value) }

let make_py_codec name : record_codec =
  let cls = find_py_class name in
  let shape =
    match cls with Some cls -> cls.kind | None -> "unknown"
  in
  let plan = Sem.python_codec_plan name in
  { rc_name = name; rc_source = "py-only"; rc_shape = shape;
    rc_plan = plan;
    rc_decode =
      (fun value -> decode_named ~depth:0 ~loc:[] name value);
    rc_encode =
      (fun value ->
        match plan with
        | Some plan when plan.cp_fields <> [] -> (
            match Sem.encode_record plan value with
            | Ok _ as ok -> ok
            | Error errs ->
                Error (List.map (codec_error_to_py ~input:value) errs))
        | _ -> Ok value) }

(* Batch generation semantics: constructors are generated in
   batches keyed by (source, shape) in mapping-table order,
   chunked so no single generated list literal is unbounded;
   each constructor is lazy so module init does not build
   1,321 plans (plans filter the field tables). *)
let batch_chunk_size = 128

let chunk_batches entries =
  let rec go acc current n = function
    | [] -> List.rev (List.rev current :: acc)
    | x :: rest ->
        if n >= batch_chunk_size then
          go (List.rev current :: acc) [ x ] 1 rest
        else go acc (x :: current) (n + 1) rest
  in
  match entries with [] -> [] | _ -> go [] [] 0 entries

(* ---------- ts_number retyping semantics ----------
   Round 8 typed 11 fields ts_number = float; round 9
   resolved their precision against the JSON Schema. The
   retyped OCaml shapes (integrator applies to
   Codex_generated_schema field types; recorded here as the
   migration contract):
   - uint32 (indices[], minLength, maxLength): int64 with
     0..4294967295 range check, exact via source text.
   - int64 (RequestId number branch): int64 exact.
   - uint64 (autoResolutionMs): uint64_text (source text,
     may exceed int64), exact.
   - double (elicitation minimum/maximum/default): float
     unchanged (genuine JSON number).
   - arbitrary_number (JsonValue, extra values):
     Codex_json number source text unchanged.
   Float is lossy above 2^53; conversions below refuse
   silent loss. *)

type uint64_text = string
type arbitrary_number = string

type retyped_ts_number =
  | Retyped_uint32 of int64
  | Retyped_int64 of int64
  | Retyped_uint64 of uint64_text
  | Retyped_double of float
  | Retyped_arbitrary of arbitrary_number

type ts_number_migration = {
  mig_owner : string;
  mig_field : string;
  mig_wire : string;
  mig_old_type : string; (* always "ts_number (float)" *)
  mig_new_type : string;
  mig_precision : string;
  mig_schema_evidence : string;
}

let ts_number_new_type = function
  | "uint32" -> "int64 (* 0..4294967295 *)"
  | "int64" -> "int64"
  | "uint64" -> "uint64_text (* source text *)"
  | "double" -> "float"
  | _ -> "arbitrary_number (* source text *)"

let ts_number_migrations : ts_number_migration list =
  List.map
    (fun (r : R.ts_number_resolution) ->
      { mig_owner = r.tsnr_owner; mig_field = r.tsnr_field;
        mig_wire = r.tsnr_wire; mig_old_type = "ts_number (float)";
        mig_new_type = ts_number_new_type r.tsnr_precision;
        mig_precision = r.tsnr_precision;
        mig_schema_evidence = r.tsnr_schema })
    R.ts_number_resolutions

let retyped_decode (resolution : R.ts_number_resolution) value =
  match Sem.ts_number_decode resolution value with
  | Error e -> Error e
  | Ok (Sem.Ts_int64 v) ->
      if resolution.tsnr_precision = "uint32" then
        if v >= 0L && v <= 4294967295L then Ok (Retyped_uint32 v)
        else Error "number outside uint32"
      else Ok (Retyped_int64 v)
  | Ok (Sem.Ts_uint64 text) -> Ok (Retyped_uint64 text)
  | Ok (Sem.Ts_double f) -> Ok (Retyped_double f)
  | Ok (Sem.Ts_arbitrary text) -> Ok (Retyped_arbitrary text)

let retyped_encode = function
  | Retyped_uint32 v | Retyped_int64 v -> J.Number (Int64.to_string v)
  | Retyped_uint64 text -> J.Number text
  | Retyped_double f -> J.float f
  | Retyped_arbitrary text -> J.Number text

(* Old float field -> retyped: refuses values a float cannot
   have represented exactly for the exact-integer precisions. *)
let retyped_of_float precision f =
  match precision with
  | "double" -> Ok (Retyped_double f)
  | "arbitrary_number" -> Ok (Retyped_arbitrary (J.to_string (J.float f)))
  | "uint32" | "int64" ->
      if f = Float.floor f && Float.is_finite f
         && f >= -9007199254740992.0 && f <= 9007199254740992.0
      then
        let v = Int64.of_float f in
        if precision = "uint32" then
          if v >= 0L && v <= 4294967295L then Ok (Retyped_uint32 v)
          else Error "number outside uint32"
        else Ok (Retyped_int64 v)
      else Error "float is not an exact integer within 2^53"
  | "uint64" ->
      if f = Float.floor f && f >= 0.0
         && f <= 9007199254740992.0
      then Ok (Retyped_uint64 (Int64.to_string (Int64.of_float f)))
      else Error "float is not an exact uint64 within 2^53"
  | _ -> Error ("unknown precision " ^ precision)

let float_of_retyped = function
  | Retyped_double f -> Ok f
  | Retyped_uint32 v -> Ok (Int64.to_float v)
  | Retyped_int64 v ->
      let f = Int64.to_float v in
      if Int64.of_float f = v then Ok f
      else Error "int64 is not exactly representable as float"
  | Retyped_uint64 text -> (
      match float_of_string_opt text with
      | Some f -> Ok f
      | None -> Error "invalid uint64 text")
  | Retyped_arbitrary text -> (
      match float_of_string_opt text with
      | Some f -> Ok f
      | None -> Error "invalid number text")

(* ---------- generated codec constructors (batched) ----------
   849 TS types by scope (root 95, v2 753, serde_json 1),
   then 472 Python-only classes by kind. Each constructor
   is lazy; batches chunk at batch_chunk_size. *)

let batch_ts_root_0 : (string * record_codec Lazy.t) list = [
  ("AbsolutePathBuf", lazy (make_ts_codec "AbsolutePathBuf")); (* Alias absolute_path_buf *)
  ("AgentMessageInputContent", lazy (make_ts_codec "AgentMessageInputContent")); (* Tagged_union agent_message_input_content *)
  ("AgentPath", lazy (make_ts_codec "AgentPath")); (* Alias agent_path *)
  ("ApplyPatchApprovalParams", lazy (make_ts_codec "ApplyPatchApprovalParams")); (* Record apply_patch_approval_params *)
  ("ApplyPatchApprovalResponse", lazy (make_ts_codec "ApplyPatchApprovalResponse")); (* Record apply_patch_approval_response *)
  ("AuthMode", lazy (make_ts_codec "AuthMode")); (* Literal_union auth_mode *)
  ("AutoCompactTokenLimitScope", lazy (make_ts_codec "AutoCompactTokenLimitScope")); (* Literal_union auto_compact_token_limit_scope *)
  ("ClientInfo", lazy (make_ts_codec "ClientInfo")); (* Record client_info *)
  ("ClientNotification", lazy (make_ts_codec "ClientNotification")); (* Record client_notification *)
  ("ClientRequest", lazy (make_ts_codec "ClientRequest")); (* Tagged_union client_request *)
  ("CodexResponseHandoffMode", lazy (make_ts_codec "CodexResponseHandoffMode")); (* Literal_union codex_response_handoff_mode *)
  ("CollaborationMode", lazy (make_ts_codec "CollaborationMode")); (* Record collaboration_mode *)
  ("ConfigurationReasoning", lazy (make_ts_codec "ConfigurationReasoning")); (* Record configuration_reasoning *)
  ("ContentItem", lazy (make_ts_codec "ContentItem")); (* Tagged_union content_item *)
  ("ConversationGitInfo", lazy (make_ts_codec "ConversationGitInfo")); (* Record conversation_git_info *)
  ("ConversationSummary", lazy (make_ts_codec "ConversationSummary")); (* Record conversation_summary *)
  ("ConversationTextRole", lazy (make_ts_codec "ConversationTextRole")); (* Literal_union conversation_text_role *)
  ("EnvironmentPathUri", lazy (make_ts_codec "EnvironmentPathUri")); (* Alias environment_path_uri *)
  ("ExecCommandApprovalParams", lazy (make_ts_codec "ExecCommandApprovalParams")); (* Record exec_command_approval_params *)
  ("ExecCommandApprovalResponse", lazy (make_ts_codec "ExecCommandApprovalResponse")); (* Record exec_command_approval_response *)
  ("ExecPolicyAmendment", lazy (make_ts_codec "ExecPolicyAmendment")); (* Array v1_exec_policy_amendment *)
  ("FileChange", lazy (make_ts_codec "FileChange")); (* Tagged_union file_change *)
  ("ForcedLoginMethod", lazy (make_ts_codec "ForcedLoginMethod")); (* Literal_union forced_login_method *)
  ("FunctionCallOutputBody", lazy (make_ts_codec "FunctionCallOutputBody")); (* Union function_call_output_body *)
  ("FunctionCallOutputContentItem", lazy (make_ts_codec "FunctionCallOutputContentItem")); (* Tagged_union function_call_output_content_item *)
  ("FuzzyFileSearchMatchType", lazy (make_ts_codec "FuzzyFileSearchMatchType")); (* Literal_union fuzzy_file_search_match_type *)
  ("FuzzyFileSearchParams", lazy (make_ts_codec "FuzzyFileSearchParams")); (* Record fuzzy_file_search_params *)
  ("FuzzyFileSearchResponse", lazy (make_ts_codec "FuzzyFileSearchResponse")); (* Record fuzzy_file_search_response *)
  ("FuzzyFileSearchResult", lazy (make_ts_codec "FuzzyFileSearchResult")); (* Record fuzzy_file_search_result *)
  ("FuzzyFileSearchSessionCompletedNotification", lazy (make_ts_codec "FuzzyFileSearchSessionCompletedNotification")); (* Record fuzzy_file_search_session_completed_notification *)
  ("FuzzyFileSearchSessionUpdatedNotification", lazy (make_ts_codec "FuzzyFileSearchSessionUpdatedNotification")); (* Record fuzzy_file_search_session_updated_notification *)
  ("GetAuthStatusParams", lazy (make_ts_codec "GetAuthStatusParams")); (* Record get_auth_status_params *)
  ("GetAuthStatusResponse", lazy (make_ts_codec "GetAuthStatusResponse")); (* Record get_auth_status_response *)
  ("GetConversationSummaryParams", lazy (make_ts_codec "GetConversationSummaryParams")); (* Union get_conversation_summary_params *)
  ("GetConversationSummaryResponse", lazy (make_ts_codec "GetConversationSummaryResponse")); (* Record get_conversation_summary_response *)
  ("GitDiffToRemoteParams", lazy (make_ts_codec "GitDiffToRemoteParams")); (* Record git_diff_to_remote_params *)
  ("GitDiffToRemoteResponse", lazy (make_ts_codec "GitDiffToRemoteResponse")); (* Record git_diff_to_remote_response *)
  ("GitSha", lazy (make_ts_codec "GitSha")); (* Alias git_sha *)
  ("ImageDetail", lazy (make_ts_codec "ImageDetail")); (* Literal_union image_detail *)
  ("ImageGenerationFailure", lazy (make_ts_codec "ImageGenerationFailure")); (* Record image_generation_failure *)
  ("ImageGenerationInputImage", lazy (make_ts_codec "ImageGenerationInputImage")); (* Record image_generation_input_image *)
  ("ImageGenerationItem", lazy (make_ts_codec "ImageGenerationItem")); (* Intersection image_generation_item *)
  ("InitializeCapabilities", lazy (make_ts_codec "InitializeCapabilities")); (* Record initialize_capabilities *)
  ("InitializeParams", lazy (make_ts_codec "InitializeParams")); (* Record initialize_params *)
  ("InitializeResponse", lazy (make_ts_codec "InitializeResponse")); (* Record initialize_response *)
  ("InputModality", lazy (make_ts_codec "InputModality")); (* Literal_union input_modality *)
  ("InternalChatMessageMetadataPassthrough", lazy (make_ts_codec "InternalChatMessageMetadataPassthrough")); (* Record internal_chat_message_metadata_passthrough *)
  ("InternalSessionSource", lazy (make_ts_codec "InternalSessionSource")); (* Literal_union internal_session_source *)
  ("LegacyAppPathString", lazy (make_ts_codec "LegacyAppPathString")); (* Alias legacy_app_path_string *)
  ("LocalShellAction", lazy (make_ts_codec "LocalShellAction")); (* Intersection local_shell_action *)
  ("LocalShellExecAction", lazy (make_ts_codec "LocalShellExecAction")); (* Record local_shell_exec_action *)
  ("LocalShellStatus", lazy (make_ts_codec "LocalShellStatus")); (* Literal_union local_shell_status *)
  ("McpServerInfo", lazy (make_ts_codec "McpServerInfo")); (* Record mcp_server_info *)
  ("MessagePhase", lazy (make_ts_codec "MessagePhase")); (* Literal_union message_phase *)
  ("ModeKind", lazy (make_ts_codec "ModeKind")); (* Literal_union mode_kind *)
  ("MultiAgentMode", lazy (make_ts_codec "MultiAgentMode")); (* Union multi_agent_mode *)
  ("NetworkPolicyAmendment", lazy (make_ts_codec "NetworkPolicyAmendment")); (* Record v1_network_policy_amendment *)
  ("NetworkPolicyRuleAction", lazy (make_ts_codec "NetworkPolicyRuleAction")); (* Literal_union v1_network_policy_rule_action *)
  ("ParsedCommand", lazy (make_ts_codec "ParsedCommand")); (* Tagged_union parsed_command *)
  ("PathUri", lazy (make_ts_codec "PathUri")); (* Alias path_uri *)
  ("Personality", lazy (make_ts_codec "Personality")); (* Literal_union personality *)
  ("PlanType", lazy (make_ts_codec "PlanType")); (* Literal_union plan_type *)
  ("RealtimeConversationVersion", lazy (make_ts_codec "RealtimeConversationVersion")); (* Literal_union realtime_conversation_version *)
  ("RealtimeOutputModality", lazy (make_ts_codec "RealtimeOutputModality")); (* Literal_union realtime_output_modality *)
  ("RealtimeVoice", lazy (make_ts_codec "RealtimeVoice")); (* Literal_union realtime_voice *)
  ("RealtimeVoicesList", lazy (make_ts_codec "RealtimeVoicesList")); (* Record realtime_voices_list *)
  ("ReasoningEffort", lazy (make_ts_codec "ReasoningEffort")); (* Alias reasoning_effort *)
  ("ReasoningItemContent", lazy (make_ts_codec "ReasoningItemContent")); (* Tagged_union reasoning_item_content *)
  ("ReasoningItemReasoningSummary", lazy (make_ts_codec "ReasoningItemReasoningSummary")); (* Record reasoning_item_reasoning_summary *)
  ("ReasoningSummary", lazy (make_ts_codec "ReasoningSummary")); (* Literal_union reasoning_summary *)
  ("RequestId", lazy (make_ts_codec "RequestId")); (* Union request_id *)
  ("Resource", lazy (make_ts_codec "Resource")); (* Record resource *)
  ("ResourceContent", lazy (make_ts_codec "ResourceContent")); (* Union resource_content *)
  ("ResourceTemplate", lazy (make_ts_codec "ResourceTemplate")); (* Record resource_template *)
  ("ResponseItem", lazy (make_ts_codec "ResponseItem")); (* Tagged_union response_item *)
  ("ResponseItemId", lazy (make_ts_codec "ResponseItemId")); (* Alias response_item_id *)
  ("ReviewDecision", lazy (make_ts_codec "ReviewDecision")); (* Union review_decision *)
  ("ServerNotification", lazy (make_ts_codec "ServerNotification")); (* Tagged_union server_notification *)
  ("ServerNotificationEnvelope", lazy (make_ts_codec "ServerNotificationEnvelope")); (* Intersection server_notification_envelope *)
  ("ServerRequest", lazy (make_ts_codec "ServerRequest")); (* Tagged_union server_request *)
  ("SessionSource", lazy (make_ts_codec "SessionSource")); (* Union v1_session_source *)
  ("Settings", lazy (make_ts_codec "Settings")); (* Record settings *)
  ("SleepItem", lazy (make_ts_codec "SleepItem")); (* Record sleep_item *)
  ("SubAgentSource", lazy (make_ts_codec "SubAgentSource")); (* Union sub_agent_source *)
  ("ThreadId", lazy (make_ts_codec "ThreadId")); (* Alias thread_id *)
  ("ThreadMemoryMode", lazy (make_ts_codec "ThreadMemoryMode")); (* Literal_union thread_memory_mode *)
  ("Tool", lazy (make_ts_codec "Tool")); (* Record tool *)
  ("ToolExposureSurface", lazy (make_ts_codec "ToolExposureSurface")); (* Literal_union tool_exposure_surface *)
  ("Verbosity", lazy (make_ts_codec "Verbosity")); (* Literal_union verbosity *)
  ("WebSearchAction", lazy (make_ts_codec "WebSearchAction")); (* Tagged_union v1_web_search_action *)
  ("WebSearchContextSize", lazy (make_ts_codec "WebSearchContextSize")); (* Literal_union web_search_context_size *)
  ("WebSearchItem", lazy (make_ts_codec "WebSearchItem")); (* Record web_search_item *)
  ("WebSearchLocation", lazy (make_ts_codec "WebSearchLocation")); (* Record web_search_location *)
  ("WebSearchMode", lazy (make_ts_codec "WebSearchMode")); (* Literal_union web_search_mode *)
  ("WebSearchToolConfig", lazy (make_ts_codec "WebSearchToolConfig")); (* Record web_search_tool_config *)
]

let batch_ts_v2_0 : (string * record_codec Lazy.t) list = [
  ("Account", lazy (make_ts_codec "Account")); (* Tagged_union account *)
  ("AccountLoginCompletedNotification", lazy (make_ts_codec "AccountLoginCompletedNotification")); (* Record account_login_completed_notification *)
  ("AccountRateLimitsUpdatedNotification", lazy (make_ts_codec "AccountRateLimitsUpdatedNotification")); (* Record account_rate_limits_updated_notification *)
  ("AccountRoutingOverride", lazy (make_ts_codec "AccountRoutingOverride")); (* Literal_union account_routing_override *)
  ("AccountSecuritySetupAction", lazy (make_ts_codec "AccountSecuritySetupAction")); (* Record account_security_setup_action *)
  ("AccountSecuritySetupNotice", lazy (make_ts_codec "AccountSecuritySetupNotice")); (* Record account_security_setup_notice *)
  ("AccountSession", lazy (make_ts_codec "AccountSession")); (* Record account_session *)
  ("AccountSessionWorkspace", lazy (make_ts_codec "AccountSessionWorkspace")); (* Record account_session_workspace *)
  ("AccountSessionWorkspaceKind", lazy (make_ts_codec "AccountSessionWorkspaceKind")); (* Literal_union account_session_workspace_kind *)
  ("AccountTokenUsageDailyBucket", lazy (make_ts_codec "AccountTokenUsageDailyBucket")); (* Record account_token_usage_daily_bucket *)
  ("AccountTokenUsageSummary", lazy (make_ts_codec "AccountTokenUsageSummary")); (* Record account_token_usage_summary *)
  ("AccountUpdateReason", lazy (make_ts_codec "AccountUpdateReason")); (* Literal_union account_update_reason *)
  ("AccountUpdatedNotification", lazy (make_ts_codec "AccountUpdatedNotification")); (* Record account_updated_notification *)
  ("AccountVoiceOption", lazy (make_ts_codec "AccountVoiceOption")); (* Record account_voice_option *)
  ("AccountVoiceSettingsReadParams", lazy (make_ts_codec "AccountVoiceSettingsReadParams")); (* Record account_voice_settings_read_params *)
  ("ActivePermissionProfile", lazy (make_ts_codec "ActivePermissionProfile")); (* Record active_permission_profile *)
  ("AddCreditsNudgeCreditType", lazy (make_ts_codec "AddCreditsNudgeCreditType")); (* Literal_union add_credits_nudge_credit_type *)
  ("AddCreditsNudgeEmailStatus", lazy (make_ts_codec "AddCreditsNudgeEmailStatus")); (* Literal_union add_credits_nudge_email_status *)
  ("AdditionalContextEntry", lazy (make_ts_codec "AdditionalContextEntry")); (* Record additional_context_entry *)
  ("AdditionalContextKind", lazy (make_ts_codec "AdditionalContextKind")); (* Literal_union additional_context_kind *)
  ("AdditionalFileSystemPermissions", lazy (make_ts_codec "AdditionalFileSystemPermissions")); (* Record additional_file_system_permissions *)
  ("AdditionalNetworkPermissions", lazy (make_ts_codec "AdditionalNetworkPermissions")); (* Record additional_network_permissions *)
  ("AdditionalPermissionProfile", lazy (make_ts_codec "AdditionalPermissionProfile")); (* Record additional_permission_profile *)
  ("AgentMessageDelivery", lazy (make_ts_codec "AgentMessageDelivery")); (* Literal agent_message_delivery *)
  ("AgentMessageDeltaNotification", lazy (make_ts_codec "AgentMessageDeltaNotification")); (* Record agent_message_delta_notification *)
  ("AgentMessageDisplay", lazy (make_ts_codec "AgentMessageDisplay")); (* Tagged_union agent_message_display *)
  ("AgentMessageModeration", lazy (make_ts_codec "AgentMessageModeration")); (* Record agent_message_moderation *)
  ("AllowDenyRequirement", lazy (make_ts_codec "AllowDenyRequirement")); (* Literal_union allow_deny_requirement *)
  ("AnalyticsConfig", lazy (make_ts_codec "AnalyticsConfig")); (* Intersection analytics_config *)
  ("AnswerAnnotation", lazy (make_ts_codec "AnswerAnnotation")); (* Record answer_annotation *)
  ("AnswerReplacement", lazy (make_ts_codec "AnswerReplacement")); (* Record answer_replacement *)
  ("AppBranding", lazy (make_ts_codec "AppBranding")); (* Record app_branding *)
  ("AppInfo", lazy (make_ts_codec "AppInfo")); (* Record app_info *)
  ("AppLinksConfig", lazy (make_ts_codec "AppLinksConfig")); (* Map app_links_config *)
  ("AppListUpdatedNotification", lazy (make_ts_codec "AppListUpdatedNotification")); (* Record app_list_updated_notification *)
  ("AppMetadata", lazy (make_ts_codec "AppMetadata")); (* Record app_metadata *)
  ("AppReview", lazy (make_ts_codec "AppReview")); (* Record app_review *)
  ("AppScreenshot", lazy (make_ts_codec "AppScreenshot")); (* Record app_screenshot *)
  ("AppSummary", lazy (make_ts_codec "AppSummary")); (* Record app_summary *)
  ("AppTemplateSummary", lazy (make_ts_codec "AppTemplateSummary")); (* Record app_template_summary *)
  ("AppTemplateUnavailableReason", lazy (make_ts_codec "AppTemplateUnavailableReason")); (* Literal_union app_template_unavailable_reason *)
  ("AppToolApproval", lazy (make_ts_codec "AppToolApproval")); (* Literal_union app_tool_approval *)
  ("AppToolSummary", lazy (make_ts_codec "AppToolSummary")); (* Record app_tool_summary *)
  ("AppToolsConfig", lazy (make_ts_codec "AppToolsConfig")); (* Map app_tools_config *)
  ("ApplicationNetworkRequirements", lazy (make_ts_codec "ApplicationNetworkRequirements")); (* Record application_network_requirements *)
  ("ApplicationRequirements", lazy (make_ts_codec "ApplicationRequirements")); (* Record application_requirements *)
  ("ApplicationStorageRequirements", lazy (make_ts_codec "ApplicationStorageRequirements")); (* Record application_storage_requirements *)
  ("ApprovalsReviewer", lazy (make_ts_codec "ApprovalsReviewer")); (* Literal_union approvals_reviewer *)
  ("AppsConfig", lazy (make_ts_codec "AppsConfig")); (* Intersection apps_config *)
  ("AppsDefaultConfig", lazy (make_ts_codec "AppsDefaultConfig")); (* Record apps_default_config *)
  ("AppsInstalledParams", lazy (make_ts_codec "AppsInstalledParams")); (* Record apps_installed_params *)
  ("AppsInstalledResponse", lazy (make_ts_codec "AppsInstalledResponse")); (* Record apps_installed_response *)
  ("AppsListParams", lazy (make_ts_codec "AppsListParams")); (* Record apps_list_params *)
  ("AppsListResponse", lazy (make_ts_codec "AppsListResponse")); (* Record apps_list_response *)
  ("AppsReadParams", lazy (make_ts_codec "AppsReadParams")); (* Record apps_read_params *)
  ("AppsReadResponse", lazy (make_ts_codec "AppsReadResponse")); (* Record apps_read_response *)
  ("AskForApproval", lazy (make_ts_codec "AskForApproval")); (* Union ask_for_approval *)
  ("AsyncUserInputQuestion", lazy (make_ts_codec "AsyncUserInputQuestion")); (* Record async_user_input_question *)
  ("AttestationGenerateParams", lazy (make_ts_codec "AttestationGenerateParams")); (* Map attestation_generate_params *)
  ("AttestationGenerateResponse", lazy (make_ts_codec "AttestationGenerateResponse")); (* Record attestation_generate_response *)
  ("AuthRecoveryNotification", lazy (make_ts_codec "AuthRecoveryNotification")); (* Record auth_recovery_notification *)
  ("AutoReviewDecisionSource", lazy (make_ts_codec "AutoReviewDecisionSource")); (* Literal auto_review_decision_source *)
  ("AutoReviewRequirements", lazy (make_ts_codec "AutoReviewRequirements")); (* Record auto_review_requirements *)
  ("AutomationDeleteStatus", lazy (make_ts_codec "AutomationDeleteStatus")); (* Literal_union automation_delete_status *)
  ("AutomationKind", lazy (make_ts_codec "AutomationKind")); (* Literal_union automation_kind *)
  ("AutomationSnapshot", lazy (make_ts_codec "AutomationSnapshot")); (* Record automation_snapshot *)
  ("BedrockProviderId", lazy (make_ts_codec "BedrockProviderId")); (* Literal_union bedrock_provider_id *)
  ("BedrockSettingsParams", lazy (make_ts_codec "BedrockSettingsParams")); (* Record bedrock_settings_params *)
  ("BlockReason", lazy (make_ts_codec "BlockReason")); (* Tagged_union block_reason *)
  ("BrowserHistory", lazy (make_ts_codec "BrowserHistory")); (* Record browser_history *)
  ("BrowserTab", lazy (make_ts_codec "BrowserTab")); (* Record browser_tab *)
  ("BrowserUseAccessApprovalLifetime", lazy (make_ts_codec "BrowserUseAccessApprovalLifetime")); (* Literal_union browser_use_access_approval_lifetime *)
  ("BrowserUseConfig", lazy (make_ts_codec "BrowserUseConfig")); (* Record browser_use_config *)
  ("BrowserUseExtensionRequirements", lazy (make_ts_codec "BrowserUseExtensionRequirements")); (* Record browser_use_extension_requirements *)
  ("BrowserUseOriginPolicy", lazy (make_ts_codec "BrowserUseOriginPolicy")); (* Record browser_use_origin_policy *)
  ("BrowserUseOriginPolicyConfig", lazy (make_ts_codec "BrowserUseOriginPolicyConfig")); (* Record browser_use_origin_policy_config *)
  ("BrowserUseRequirements", lazy (make_ts_codec "BrowserUseRequirements")); (* Record browser_use_requirements *)
  ("BrowserUseSurface", lazy (make_ts_codec "BrowserUseSurface")); (* Record browser_use_surface *)
  ("ByteRange", lazy (make_ts_codec "ByteRange")); (* Record byte_range *)
  ("CancelLoginAccountParams", lazy (make_ts_codec "CancelLoginAccountParams")); (* Record cancel_login_account_params *)
  ("CancelLoginAccountResponse", lazy (make_ts_codec "CancelLoginAccountResponse")); (* Record cancel_login_account_response *)
  ("CancelLoginAccountStatus", lazy (make_ts_codec "CancelLoginAccountStatus")); (* Literal_union cancel_login_account_status *)
  ("CapabilityRootLocation", lazy (make_ts_codec "CapabilityRootLocation")); (* Record capability_root_location *)
  ("ChatgptAuthTokensRefreshParams", lazy (make_ts_codec "ChatgptAuthTokensRefreshParams")); (* Record chatgpt_auth_tokens_refresh_params *)
  ("ChatgptAuthTokensRefreshReason", lazy (make_ts_codec "ChatgptAuthTokensRefreshReason")); (* Literal chatgpt_auth_tokens_refresh_reason *)
  ("ChatgptAuthTokensRefreshResponse", lazy (make_ts_codec "ChatgptAuthTokensRefreshResponse")); (* Record chatgpt_auth_tokens_refresh_response *)
  ("CliAuthCredentialsStoreMode", lazy (make_ts_codec "CliAuthCredentialsStoreMode")); (* Literal_union cli_auth_credentials_store_mode *)
  ("CodexErrorInfo", lazy (make_ts_codec "CodexErrorInfo")); (* Union codex_error_info *)
  ("CollabAgentState", lazy (make_ts_codec "CollabAgentState")); (* Record collab_agent_state *)
  ("CollabAgentStatus", lazy (make_ts_codec "CollabAgentStatus")); (* Literal_union collab_agent_status *)
  ("CollabAgentTool", lazy (make_ts_codec "CollabAgentTool")); (* Literal_union collab_agent_tool *)
  ("CollabAgentToolCallStatus", lazy (make_ts_codec "CollabAgentToolCallStatus")); (* Literal_union collab_agent_tool_call_status *)
  ("CollaborationModeMask", lazy (make_ts_codec "CollaborationModeMask")); (* Record collaboration_mode_mask *)
  ("CommandAction", lazy (make_ts_codec "CommandAction")); (* Tagged_union command_action *)
  ("CommandExecOutputDeltaNotification", lazy (make_ts_codec "CommandExecOutputDeltaNotification")); (* Record command_exec_output_delta_notification *)
  ("CommandExecOutputStream", lazy (make_ts_codec "CommandExecOutputStream")); (* Literal_union command_exec_output_stream *)
  ("CommandExecParams", lazy (make_ts_codec "CommandExecParams")); (* Record command_exec_params *)
  ("CommandExecResizeParams", lazy (make_ts_codec "CommandExecResizeParams")); (* Record command_exec_resize_params *)
  ("CommandExecResizeResponse", lazy (make_ts_codec "CommandExecResizeResponse")); (* Map command_exec_resize_response *)
  ("CommandExecResponse", lazy (make_ts_codec "CommandExecResponse")); (* Record command_exec_response *)
  ("CommandExecTerminalSize", lazy (make_ts_codec "CommandExecTerminalSize")); (* Record command_exec_terminal_size *)
  ("CommandExecTerminateParams", lazy (make_ts_codec "CommandExecTerminateParams")); (* Record command_exec_terminate_params *)
  ("CommandExecTerminateResponse", lazy (make_ts_codec "CommandExecTerminateResponse")); (* Map command_exec_terminate_response *)
  ("CommandExecWriteParams", lazy (make_ts_codec "CommandExecWriteParams")); (* Record command_exec_write_params *)
  ("CommandExecWriteResponse", lazy (make_ts_codec "CommandExecWriteResponse")); (* Map command_exec_write_response *)
  ("CommandExecutionApprovalDecision", lazy (make_ts_codec "CommandExecutionApprovalDecision")); (* Union command_execution_approval_decision *)
  ("CommandExecutionApprovalKind", lazy (make_ts_codec "CommandExecutionApprovalKind")); (* Literal_union command_execution_approval_kind *)
  ("CommandExecutionOutputDeltaNotification", lazy (make_ts_codec "CommandExecutionOutputDeltaNotification")); (* Record command_execution_output_delta_notification *)
  ("CommandExecutionRequestApprovalParams", lazy (make_ts_codec "CommandExecutionRequestApprovalParams")); (* Record command_execution_request_approval_params *)
  ("CommandExecutionRequestApprovalResponse", lazy (make_ts_codec "CommandExecutionRequestApprovalResponse")); (* Record command_execution_request_approval_response *)
  ("CommandExecutionSource", lazy (make_ts_codec "CommandExecutionSource")); (* Literal_union command_execution_source *)
  ("CommandExecutionStatus", lazy (make_ts_codec "CommandExecutionStatus")); (* Literal_union command_execution_status *)
  ("CommandMigration", lazy (make_ts_codec "CommandMigration")); (* Record command_migration *)
  ("ComputerUseApp", lazy (make_ts_codec "ComputerUseApp")); (* Tagged_union computer_use_app *)
  ("ComputerUseConfig", lazy (make_ts_codec "ComputerUseConfig")); (* Record computer_use_config *)
  ("ComputerUseMacosConfig", lazy (make_ts_codec "ComputerUseMacosConfig")); (* Record computer_use_macos_config *)
  ("ComputerUseMacosRequirements", lazy (make_ts_codec "ComputerUseMacosRequirements")); (* Record computer_use_macos_requirements *)
  ("ComputerUseRequirements", lazy (make_ts_codec "ComputerUseRequirements")); (* Record computer_use_requirements *)
  ("ComputerUseWindowsConfig", lazy (make_ts_codec "ComputerUseWindowsConfig")); (* Record computer_use_windows_config *)
  ("ComputerUseWindowsExeConfig", lazy (make_ts_codec "ComputerUseWindowsExeConfig")); (* Record computer_use_windows_exe_config *)
  ("ComputerUseWindowsExeRequirement", lazy (make_ts_codec "ComputerUseWindowsExeRequirement")); (* Record computer_use_windows_exe_requirement *)
  ("ComputerUseWindowsRequirements", lazy (make_ts_codec "ComputerUseWindowsRequirements")); (* Record computer_use_windows_requirements *)
  ("Config", lazy (make_ts_codec "Config")); (* Intersection config *)
  ("ConfigBatchWriteParams", lazy (make_ts_codec "ConfigBatchWriteParams")); (* Record config_batch_write_params *)
  ("ConfigEdit", lazy (make_ts_codec "ConfigEdit")); (* Record config_edit *)
  ("ConfigLayer", lazy (make_ts_codec "ConfigLayer")); (* Record config_layer *)
  ("ConfigLayerMetadata", lazy (make_ts_codec "ConfigLayerMetadata")); (* Record config_layer_metadata *)
  ("ConfigLayerSource", lazy (make_ts_codec "ConfigLayerSource")); (* Tagged_union config_layer_source *)
]

let batch_ts_v2_1 : (string * record_codec Lazy.t) list = [
  ("ConfigReadParams", lazy (make_ts_codec "ConfigReadParams")); (* Record config_read_params *)
  ("ConfigReadResponse", lazy (make_ts_codec "ConfigReadResponse")); (* Record config_read_response *)
  ("ConfigRequirements", lazy (make_ts_codec "ConfigRequirements")); (* Record config_requirements *)
  ("ConfigRequirementsReadResponse", lazy (make_ts_codec "ConfigRequirementsReadResponse")); (* Record config_requirements_read_response *)
  ("ConfigValueWriteParams", lazy (make_ts_codec "ConfigValueWriteParams")); (* Record config_value_write_params *)
  ("ConfigWarningNotification", lazy (make_ts_codec "ConfigWarningNotification")); (* Record config_warning_notification *)
  ("ConfigWriteResponse", lazy (make_ts_codec "ConfigWriteResponse")); (* Record config_write_response *)
  ("ConfiguredHookFailurePolicy", lazy (make_ts_codec "ConfiguredHookFailurePolicy")); (* Literal_union configured_hook_failure_policy *)
  ("ConfiguredHookHandler", lazy (make_ts_codec "ConfiguredHookHandler")); (* Tagged_union configured_hook_handler *)
  ("ConfiguredHookMatcherGroup", lazy (make_ts_codec "ConfiguredHookMatcherGroup")); (* Record configured_hook_matcher_group *)
  ("ConnectorMetadata", lazy (make_ts_codec "ConnectorMetadata")); (* Record connector_metadata *)
  ("ConsumeAccountRateLimitResetCreditOutcome", lazy (make_ts_codec "ConsumeAccountRateLimitResetCreditOutcome")); (* Literal_union consume_account_rate_limit_reset_credit_outcome *)
  ("ConsumeAccountRateLimitResetCreditParams", lazy (make_ts_codec "ConsumeAccountRateLimitResetCreditParams")); (* Record consume_account_rate_limit_reset_credit_params *)
  ("ConsumeAccountRateLimitResetCreditResponse", lazy (make_ts_codec "ConsumeAccountRateLimitResetCreditResponse")); (* Record consume_account_rate_limit_reset_credit_response *)
  ("ContextCompactedNotification", lazy (make_ts_codec "ContextCompactedNotification")); (* Record context_compacted_notification *)
  ("CreditsSnapshot", lazy (make_ts_codec "CreditsSnapshot")); (* Record credits_snapshot *)
  ("CustomGatewaySettingsParams", lazy (make_ts_codec "CustomGatewaySettingsParams")); (* Record custom_gateway_settings_params *)
  ("CyberAccessProgram", lazy (make_ts_codec "CyberAccessProgram")); (* Literal_union cyber_access_program *)
  ("DaybreakAvailability", lazy (make_ts_codec "DaybreakAvailability")); (* Literal_union daybreak_availability *)
  ("DeprecationNoticeNotification", lazy (make_ts_codec "DeprecationNoticeNotification")); (* Record deprecation_notice_notification *)
  ("DesktopOnboardingEntrypoint", lazy (make_ts_codec "DesktopOnboardingEntrypoint")); (* Literal desktop_onboarding_entrypoint *)
  ("DismissOrganizationMessageParams", lazy (make_ts_codec "DismissOrganizationMessageParams")); (* Record dismiss_organization_message_params *)
  ("DismissOrganizationMessageResponse", lazy (make_ts_codec "DismissOrganizationMessageResponse")); (* Map dismiss_organization_message_response *)
  ("DynamicToolCallOutputContentItem", lazy (make_ts_codec "DynamicToolCallOutputContentItem")); (* Tagged_union dynamic_tool_call_output_content_item *)
  ("DynamicToolCallParams", lazy (make_ts_codec "DynamicToolCallParams")); (* Record dynamic_tool_call_params *)
  ("DynamicToolCallResponse", lazy (make_ts_codec "DynamicToolCallResponse")); (* Record dynamic_tool_call_response *)
  ("DynamicToolCallResult", lazy (make_ts_codec "DynamicToolCallResult")); (* Union dynamic_tool_call_result *)
  ("DynamicToolCallStatus", lazy (make_ts_codec "DynamicToolCallStatus")); (* Literal_union dynamic_tool_call_status *)
  ("DynamicToolFunctionSpec", lazy (make_ts_codec "DynamicToolFunctionSpec")); (* Record dynamic_tool_function_spec *)
  ("DynamicToolNamespaceSpec", lazy (make_ts_codec "DynamicToolNamespaceSpec")); (* Record dynamic_tool_namespace_spec *)
  ("DynamicToolNamespaceTool", lazy (make_ts_codec "DynamicToolNamespaceTool")); (* Intersection dynamic_tool_namespace_tool *)
  ("DynamicToolResultFormat", lazy (make_ts_codec "DynamicToolResultFormat")); (* Literal dynamic_tool_result_format *)
  ("DynamicToolSpec", lazy (make_ts_codec "DynamicToolSpec")); (* Tagged_union dynamic_tool_spec *)
  ("EnvironmentConnectionNotification", lazy (make_ts_codec "EnvironmentConnectionNotification")); (* Record environment_connection_notification *)
  ("EnvironmentSkillsParams", lazy (make_ts_codec "EnvironmentSkillsParams")); (* Record environment_skills_params *)
  ("ErrorNotification", lazy (make_ts_codec "ErrorNotification")); (* Record error_notification *)
  ("ExecPolicyAmendment", lazy (make_ts_codec "ExecPolicyAmendment")); (* Array exec_policy_amendment *)
  ("ExperimentalFeature", lazy (make_ts_codec "ExperimentalFeature")); (* Record experimental_feature *)
  ("ExperimentalFeatureEnablementSetParams", lazy (make_ts_codec "ExperimentalFeatureEnablementSetParams")); (* Record experimental_feature_enablement_set_params *)
  ("ExperimentalFeatureEnablementSetResponse", lazy (make_ts_codec "ExperimentalFeatureEnablementSetResponse")); (* Record experimental_feature_enablement_set_response *)
  ("ExperimentalFeatureListParams", lazy (make_ts_codec "ExperimentalFeatureListParams")); (* Record experimental_feature_list_params *)
  ("ExperimentalFeatureListResponse", lazy (make_ts_codec "ExperimentalFeatureListResponse")); (* Record experimental_feature_list_response *)
  ("ExperimentalFeatureStage", lazy (make_ts_codec "ExperimentalFeatureStage")); (* Literal_union experimental_feature_stage *)
  ("ExperimentalFeatureState", lazy (make_ts_codec "ExperimentalFeatureState")); (* Union experimental_feature_state *)
  ("ExternalAgentConfigDetectParams", lazy (make_ts_codec "ExternalAgentConfigDetectParams")); (* Record external_agent_config_detect_params *)
  ("ExternalAgentConfigDetectResponse", lazy (make_ts_codec "ExternalAgentConfigDetectResponse")); (* Record external_agent_config_detect_response *)
  ("ExternalAgentConfigImportCompletedNotification", lazy (make_ts_codec "ExternalAgentConfigImportCompletedNotification")); (* Record external_agent_config_import_completed_notification *)
  ("ExternalAgentConfigImportHistoriesReadResponse", lazy (make_ts_codec "ExternalAgentConfigImportHistoriesReadResponse")); (* Record external_agent_config_import_histories_read_response *)
  ("ExternalAgentConfigImportHistory", lazy (make_ts_codec "ExternalAgentConfigImportHistory")); (* Record external_agent_config_import_history *)
  ("ExternalAgentConfigImportHistoryRecordParams", lazy (make_ts_codec "ExternalAgentConfigImportHistoryRecordParams")); (* Record external_agent_config_import_history_record_params *)
  ("ExternalAgentConfigImportHistoryRecordResponse", lazy (make_ts_codec "ExternalAgentConfigImportHistoryRecordResponse")); (* Record external_agent_config_import_history_record_response *)
  ("ExternalAgentConfigImportHistoryRecordSuccessParams", lazy (make_ts_codec "ExternalAgentConfigImportHistoryRecordSuccessParams")); (* Record external_agent_config_import_history_record_success_params *)
  ("ExternalAgentConfigImportHistoryRecordTypeResultParams", lazy (make_ts_codec "ExternalAgentConfigImportHistoryRecordTypeResultParams")); (* Record external_agent_config_import_history_record_type_result_params *)
  ("ExternalAgentConfigImportItemTypeFailure", lazy (make_ts_codec "ExternalAgentConfigImportItemTypeFailure")); (* Record external_agent_config_import_item_type_failure *)
  ("ExternalAgentConfigImportItemTypeSuccess", lazy (make_ts_codec "ExternalAgentConfigImportItemTypeSuccess")); (* Record external_agent_config_import_item_type_success *)
  ("ExternalAgentConfigImportParams", lazy (make_ts_codec "ExternalAgentConfigImportParams")); (* Record external_agent_config_import_params *)
  ("ExternalAgentConfigImportProgressNotification", lazy (make_ts_codec "ExternalAgentConfigImportProgressNotification")); (* Record external_agent_config_import_progress_notification *)
  ("ExternalAgentConfigImportResponse", lazy (make_ts_codec "ExternalAgentConfigImportResponse")); (* Record external_agent_config_import_response *)
  ("ExternalAgentConfigImportTypeResult", lazy (make_ts_codec "ExternalAgentConfigImportTypeResult")); (* Record external_agent_config_import_type_result *)
  ("ExternalAgentConfigMigrationItem", lazy (make_ts_codec "ExternalAgentConfigMigrationItem")); (* Record external_agent_config_migration_item *)
  ("ExternalAgentConfigMigrationItemType", lazy (make_ts_codec "ExternalAgentConfigMigrationItemType")); (* Literal_union external_agent_config_migration_item_type *)
  ("ExternalAgentDetectedConnectorCandidate", lazy (make_ts_codec "ExternalAgentDetectedConnectorCandidate")); (* Record external_agent_detected_connector_candidate *)
  ("ExternalAgentDetectedConnectorSource", lazy (make_ts_codec "ExternalAgentDetectedConnectorSource")); (* Literal_union external_agent_detected_connector_source *)
  ("ExternalAgentImportedConnectorCandidate", lazy (make_ts_codec "ExternalAgentImportedConnectorCandidate")); (* Record external_agent_imported_connector_candidate *)
  ("ExternalAgentImportedConnectorSource", lazy (make_ts_codec "ExternalAgentImportedConnectorSource")); (* Literal external_agent_imported_connector_source *)
  ("FeedbackRequirements", lazy (make_ts_codec "FeedbackRequirements")); (* Record feedback_requirements *)
  ("FeedbackSaveParams", lazy (make_ts_codec "FeedbackSaveParams")); (* Record feedback_save_params *)
  ("FeedbackSaveResponse", lazy (make_ts_codec "FeedbackSaveResponse")); (* Record feedback_save_response *)
  ("FeedbackUploadParams", lazy (make_ts_codec "FeedbackUploadParams")); (* Record feedback_upload_params *)
  ("FeedbackUploadResponse", lazy (make_ts_codec "FeedbackUploadResponse")); (* Record feedback_upload_response *)
  ("FileChangeApprovalDecision", lazy (make_ts_codec "FileChangeApprovalDecision")); (* Literal_union file_change_approval_decision *)
  ("FileChangeOutputDeltaNotification", lazy (make_ts_codec "FileChangeOutputDeltaNotification")); (* Record file_change_output_delta_notification *)
  ("FileChangePatchUpdatedNotification", lazy (make_ts_codec "FileChangePatchUpdatedNotification")); (* Record file_change_patch_updated_notification *)
  ("FileChangeRequestApprovalParams", lazy (make_ts_codec "FileChangeRequestApprovalParams")); (* Record file_change_request_approval_params *)
  ("FileChangeRequestApprovalResponse", lazy (make_ts_codec "FileChangeRequestApprovalResponse")); (* Record file_change_request_approval_response *)
  ("FileSystemAccessMode", lazy (make_ts_codec "FileSystemAccessMode")); (* Literal_union file_system_access_mode *)
  ("FileSystemPath", lazy (make_ts_codec "FileSystemPath")); (* Tagged_union file_system_path *)
  ("FileSystemSandboxEntry", lazy (make_ts_codec "FileSystemSandboxEntry")); (* Record file_system_sandbox_entry *)
  ("FileSystemSpecialPath", lazy (make_ts_codec "FileSystemSpecialPath")); (* Tagged_union file_system_special_path *)
  ("FileUpdateChange", lazy (make_ts_codec "FileUpdateChange")); (* Record file_update_change *)
  ("ForcedChatgptWorkspaceIds", lazy (make_ts_codec "ForcedChatgptWorkspaceIds")); (* Union forced_chatgpt_workspace_ids *)
  ("FsChangedNotification", lazy (make_ts_codec "FsChangedNotification")); (* Record fs_changed_notification *)
  ("FsCopyParams", lazy (make_ts_codec "FsCopyParams")); (* Record fs_copy_params *)
  ("FsCopyResponse", lazy (make_ts_codec "FsCopyResponse")); (* Map fs_copy_response *)
  ("FsCreateDirectoryParams", lazy (make_ts_codec "FsCreateDirectoryParams")); (* Record fs_create_directory_params *)
  ("FsCreateDirectoryResponse", lazy (make_ts_codec "FsCreateDirectoryResponse")); (* Map fs_create_directory_response *)
  ("FsGetMetadataParams", lazy (make_ts_codec "FsGetMetadataParams")); (* Record fs_get_metadata_params *)
  ("FsGetMetadataResponse", lazy (make_ts_codec "FsGetMetadataResponse")); (* Record fs_get_metadata_response *)
  ("FsReadDirectoryEntry", lazy (make_ts_codec "FsReadDirectoryEntry")); (* Record fs_read_directory_entry *)
  ("FsReadDirectoryParams", lazy (make_ts_codec "FsReadDirectoryParams")); (* Record fs_read_directory_params *)
  ("FsReadDirectoryResponse", lazy (make_ts_codec "FsReadDirectoryResponse")); (* Record fs_read_directory_response *)
  ("FsReadFileParams", lazy (make_ts_codec "FsReadFileParams")); (* Record fs_read_file_params *)
  ("FsReadFileResponse", lazy (make_ts_codec "FsReadFileResponse")); (* Record fs_read_file_response *)
  ("FsRemoveParams", lazy (make_ts_codec "FsRemoveParams")); (* Record fs_remove_params *)
  ("FsRemoveResponse", lazy (make_ts_codec "FsRemoveResponse")); (* Map fs_remove_response *)
  ("FsUnwatchParams", lazy (make_ts_codec "FsUnwatchParams")); (* Record fs_unwatch_params *)
  ("FsUnwatchResponse", lazy (make_ts_codec "FsUnwatchResponse")); (* Map fs_unwatch_response *)
  ("FsWatchParams", lazy (make_ts_codec "FsWatchParams")); (* Record fs_watch_params *)
  ("FsWatchResponse", lazy (make_ts_codec "FsWatchResponse")); (* Record fs_watch_response *)
  ("FsWriteFileParams", lazy (make_ts_codec "FsWriteFileParams")); (* Record fs_write_file_params *)
  ("FsWriteFileResponse", lazy (make_ts_codec "FsWriteFileResponse")); (* Map fs_write_file_response *)
  ("FunctionCallOutputKind", lazy (make_ts_codec "FunctionCallOutputKind")); (* Literal_union function_call_output_kind *)
  ("GatewayAuth", lazy (make_ts_codec "GatewayAuth")); (* Tagged_union gateway_auth *)
  ("GatewayOAuthCancelResponse", lazy (make_ts_codec "GatewayOAuthCancelResponse")); (* Map gateway_o_auth_cancel_response *)
  ("GatewayOAuthChangedNotification", lazy (make_ts_codec "GatewayOAuthChangedNotification")); (* Record gateway_o_auth_changed_notification *)
  ("GatewayOAuthLoginParams", lazy (make_ts_codec "GatewayOAuthLoginParams")); (* Record gateway_o_auth_login_params *)
  ("GatewayOAuthLoginResponse", lazy (make_ts_codec "GatewayOAuthLoginResponse")); (* Record gateway_o_auth_login_response *)
  ("GatewayOAuthPrompt", lazy (make_ts_codec "GatewayOAuthPrompt")); (* Record gateway_o_auth_prompt *)
  ("GatewayOAuthReadParams", lazy (make_ts_codec "GatewayOAuthReadParams")); (* Record gateway_o_auth_read_params *)
  ("GatewayOAuthReadResponse", lazy (make_ts_codec "GatewayOAuthReadResponse")); (* Record gateway_o_auth_read_response *)
  ("GatewayOAuthStatus", lazy (make_ts_codec "GatewayOAuthStatus")); (* Literal_union gateway_o_auth_status *)
  ("GatewayOAuthTarget", lazy (make_ts_codec "GatewayOAuthTarget")); (* Record gateway_o_auth_target *)
  ("GatewayOrganizationMessageState", lazy (make_ts_codec "GatewayOrganizationMessageState")); (* Record gateway_organization_message_state *)
  ("GcpProviderId", lazy (make_ts_codec "GcpProviderId")); (* Literal gcp_provider_id *)
  ("GcpSettingsParams", lazy (make_ts_codec "GcpSettingsParams")); (* Record gcp_settings_params *)
  ("GetAccountParams", lazy (make_ts_codec "GetAccountParams")); (* Record get_account_params *)
  ("GetAccountRateLimitsParams", lazy (make_ts_codec "GetAccountRateLimitsParams")); (* Record get_account_rate_limits_params *)
  ("GetAccountRateLimitsResponse", lazy (make_ts_codec "GetAccountRateLimitsResponse")); (* Record get_account_rate_limits_response *)
  ("GetAccountResponse", lazy (make_ts_codec "GetAccountResponse")); (* Record get_account_response *)
  ("GetAccountSecuritySetupResponse", lazy (make_ts_codec "GetAccountSecuritySetupResponse")); (* Record get_account_security_setup_response *)
  ("GetAccountTokenUsageParams", lazy (make_ts_codec "GetAccountTokenUsageParams")); (* Record get_account_token_usage_params *)
  ("GetAccountTokenUsageResponse", lazy (make_ts_codec "GetAccountTokenUsageResponse")); (* Record get_account_token_usage_response *)
  ("GetWorkspaceMessagesResponse", lazy (make_ts_codec "GetWorkspaceMessagesResponse")); (* Record get_workspace_messages_response *)
  ("GitInfo", lazy (make_ts_codec "GitInfo")); (* Record git_info *)
  ("GrantedPermissionProfile", lazy (make_ts_codec "GrantedPermissionProfile")); (* Record granted_permission_profile *)
  ("GuardianApprovalReview", lazy (make_ts_codec "GuardianApprovalReview")); (* Record guardian_approval_review *)
  ("GuardianApprovalReviewAction", lazy (make_ts_codec "GuardianApprovalReviewAction")); (* Tagged_union guardian_approval_review_action *)
  ("GuardianApprovalReviewStatus", lazy (make_ts_codec "GuardianApprovalReviewStatus")); (* Literal_union guardian_approval_review_status *)
]

let batch_ts_v2_2 : (string * record_codec Lazy.t) list = [
  ("GuardianCommandSource", lazy (make_ts_codec "GuardianCommandSource")); (* Literal_union guardian_command_source *)
  ("GuardianRiskLevel", lazy (make_ts_codec "GuardianRiskLevel")); (* Literal_union guardian_risk_level *)
  ("GuardianUserAuthorization", lazy (make_ts_codec "GuardianUserAuthorization")); (* Literal_union guardian_user_authorization *)
  ("GuardianWarningNotification", lazy (make_ts_codec "GuardianWarningNotification")); (* Record guardian_warning_notification *)
  ("HelplineSubject", lazy (make_ts_codec "HelplineSubject")); (* Literal_union helpline_subject *)
  ("HookCompletedNotification", lazy (make_ts_codec "HookCompletedNotification")); (* Record hook_completed_notification *)
  ("HookErrorInfo", lazy (make_ts_codec "HookErrorInfo")); (* Record hook_error_info *)
  ("HookEventName", lazy (make_ts_codec "HookEventName")); (* Literal_union hook_event_name *)
  ("HookExecutionMode", lazy (make_ts_codec "HookExecutionMode")); (* Literal_union hook_execution_mode *)
  ("HookHandlerType", lazy (make_ts_codec "HookHandlerType")); (* Literal_union hook_handler_type *)
  ("HookMetadata", lazy (make_ts_codec "HookMetadata")); (* Intersection hook_metadata *)
  ("HookMigration", lazy (make_ts_codec "HookMigration")); (* Record hook_migration *)
  ("HookOutputEntry", lazy (make_ts_codec "HookOutputEntry")); (* Record hook_output_entry *)
  ("HookOutputEntryKind", lazy (make_ts_codec "HookOutputEntryKind")); (* Literal_union hook_output_entry_kind *)
  ("HookPromptFragment", lazy (make_ts_codec "HookPromptFragment")); (* Record hook_prompt_fragment *)
  ("HookRunStatus", lazy (make_ts_codec "HookRunStatus")); (* Literal_union hook_run_status *)
  ("HookRunSummary", lazy (make_ts_codec "HookRunSummary")); (* Record hook_run_summary *)
  ("HookScope", lazy (make_ts_codec "HookScope")); (* Literal_union hook_scope *)
  ("HookSource", lazy (make_ts_codec "HookSource")); (* Literal_union hook_source *)
  ("HookStartedNotification", lazy (make_ts_codec "HookStartedNotification")); (* Record hook_started_notification *)
  ("HookTrustStatus", lazy (make_ts_codec "HookTrustStatus")); (* Literal_union hook_trust_status *)
  ("HooksListEntry", lazy (make_ts_codec "HooksListEntry")); (* Record hooks_list_entry *)
  ("HooksListParams", lazy (make_ts_codec "HooksListParams")); (* Record hooks_list_params *)
  ("HooksListResponse", lazy (make_ts_codec "HooksListResponse")); (* Record hooks_list_response *)
  ("InAppBrowserRequirements", lazy (make_ts_codec "InAppBrowserRequirements")); (* Record in_app_browser_requirements *)
  ("InstalledApp", lazy (make_ts_codec "InstalledApp")); (* Record installed_app *)
  ("ItemCompletedNotification", lazy (make_ts_codec "ItemCompletedNotification")); (* Record item_completed_notification *)
  ("ItemGuardianApprovalReviewCompletedNotification", lazy (make_ts_codec "ItemGuardianApprovalReviewCompletedNotification")); (* Record item_guardian_approval_review_completed_notification *)
  ("ItemGuardianApprovalReviewStartedNotification", lazy (make_ts_codec "ItemGuardianApprovalReviewStartedNotification")); (* Record item_guardian_approval_review_started_notification *)
  ("ItemStartedNotification", lazy (make_ts_codec "ItemStartedNotification")); (* Record item_started_notification *)
  ("ListMcpServerStatusParams", lazy (make_ts_codec "ListMcpServerStatusParams")); (* Record list_mcp_server_status_params *)
  ("ListMcpServerStatusResponse", lazy (make_ts_codec "ListMcpServerStatusResponse")); (* Record list_mcp_server_status_response *)
  ("LoginAccountParams", lazy (make_ts_codec "LoginAccountParams")); (* Tagged_union login_account_params *)
  ("LoginAccountResponse", lazy (make_ts_codec "LoginAccountResponse")); (* Tagged_union login_account_response *)
  ("LoginAppBrand", lazy (make_ts_codec "LoginAppBrand")); (* Literal_union login_app_brand *)
  ("LogoutAccountResponse", lazy (make_ts_codec "LogoutAccountResponse")); (* Map logout_account_response *)
  ("ManagedHooksRequirements", lazy (make_ts_codec "ManagedHooksRequirements")); (* Record managed_hooks_requirements *)
  ("MarketplaceAddParams", lazy (make_ts_codec "MarketplaceAddParams")); (* Record marketplace_add_params *)
  ("MarketplaceAddResponse", lazy (make_ts_codec "MarketplaceAddResponse")); (* Record marketplace_add_response *)
  ("MarketplaceInterface", lazy (make_ts_codec "MarketplaceInterface")); (* Record marketplace_interface *)
  ("MarketplaceLoadErrorInfo", lazy (make_ts_codec "MarketplaceLoadErrorInfo")); (* Record marketplace_load_error_info *)
  ("MarketplaceRemoveParams", lazy (make_ts_codec "MarketplaceRemoveParams")); (* Record marketplace_remove_params *)
  ("MarketplaceRemoveResponse", lazy (make_ts_codec "MarketplaceRemoveResponse")); (* Record marketplace_remove_response *)
  ("MarketplaceUpgradeErrorInfo", lazy (make_ts_codec "MarketplaceUpgradeErrorInfo")); (* Record marketplace_upgrade_error_info *)
  ("MarketplaceUpgradeParams", lazy (make_ts_codec "MarketplaceUpgradeParams")); (* Record marketplace_upgrade_params *)
  ("MarketplaceUpgradeResponse", lazy (make_ts_codec "MarketplaceUpgradeResponse")); (* Record marketplace_upgrade_response *)
  ("McpAppDisplayMode", lazy (make_ts_codec "McpAppDisplayMode")); (* Literal_union mcp_app_display_mode *)
  ("McpAppUi", lazy (make_ts_codec "McpAppUi")); (* Record mcp_app_ui *)
  ("McpAuthStatus", lazy (make_ts_codec "McpAuthStatus")); (* Literal_union mcp_auth_status *)
  ("McpElicitationArrayType", lazy (make_ts_codec "McpElicitationArrayType")); (* Literal mcp_elicitation_array_type *)
  ("McpElicitationBooleanSchema", lazy (make_ts_codec "McpElicitationBooleanSchema")); (* Record mcp_elicitation_boolean_schema *)
  ("McpElicitationBooleanType", lazy (make_ts_codec "McpElicitationBooleanType")); (* Literal mcp_elicitation_boolean_type *)
  ("McpElicitationConstOption", lazy (make_ts_codec "McpElicitationConstOption")); (* Record mcp_elicitation_const_option *)
  ("McpElicitationEnumSchema", lazy (make_ts_codec "McpElicitationEnumSchema")); (* Union mcp_elicitation_enum_schema *)
  ("McpElicitationLegacyTitledEnumSchema", lazy (make_ts_codec "McpElicitationLegacyTitledEnumSchema")); (* Record mcp_elicitation_legacy_titled_enum_schema *)
  ("McpElicitationMultiSelectEnumSchema", lazy (make_ts_codec "McpElicitationMultiSelectEnumSchema")); (* Union mcp_elicitation_multi_select_enum_schema *)
  ("McpElicitationNumberSchema", lazy (make_ts_codec "McpElicitationNumberSchema")); (* Record mcp_elicitation_number_schema *)
  ("McpElicitationNumberType", lazy (make_ts_codec "McpElicitationNumberType")); (* Literal_union mcp_elicitation_number_type *)
  ("McpElicitationObjectType", lazy (make_ts_codec "McpElicitationObjectType")); (* Literal mcp_elicitation_object_type *)
  ("McpElicitationPrimitiveSchema", lazy (make_ts_codec "McpElicitationPrimitiveSchema")); (* Union mcp_elicitation_primitive_schema *)
  ("McpElicitationSchema", lazy (make_ts_codec "McpElicitationSchema")); (* Record mcp_elicitation_schema *)
  ("McpElicitationSingleSelectEnumSchema", lazy (make_ts_codec "McpElicitationSingleSelectEnumSchema")); (* Union mcp_elicitation_single_select_enum_schema *)
  ("McpElicitationStringFormat", lazy (make_ts_codec "McpElicitationStringFormat")); (* Literal_union mcp_elicitation_string_format *)
  ("McpElicitationStringSchema", lazy (make_ts_codec "McpElicitationStringSchema")); (* Record mcp_elicitation_string_schema *)
  ("McpElicitationStringType", lazy (make_ts_codec "McpElicitationStringType")); (* Literal mcp_elicitation_string_type *)
  ("McpElicitationTitledEnumItems", lazy (make_ts_codec "McpElicitationTitledEnumItems")); (* Record mcp_elicitation_titled_enum_items *)
  ("McpElicitationTitledMultiSelectEnumSchema", lazy (make_ts_codec "McpElicitationTitledMultiSelectEnumSchema")); (* Record mcp_elicitation_titled_multi_select_enum_schema *)
  ("McpElicitationTitledSingleSelectEnumSchema", lazy (make_ts_codec "McpElicitationTitledSingleSelectEnumSchema")); (* Record mcp_elicitation_titled_single_select_enum_schema *)
  ("McpElicitationUntitledEnumItems", lazy (make_ts_codec "McpElicitationUntitledEnumItems")); (* Record mcp_elicitation_untitled_enum_items *)
  ("McpElicitationUntitledMultiSelectEnumSchema", lazy (make_ts_codec "McpElicitationUntitledMultiSelectEnumSchema")); (* Record mcp_elicitation_untitled_multi_select_enum_schema *)
  ("McpElicitationUntitledSingleSelectEnumSchema", lazy (make_ts_codec "McpElicitationUntitledSingleSelectEnumSchema")); (* Record mcp_elicitation_untitled_single_select_enum_schema *)
  ("McpResourceReadParams", lazy (make_ts_codec "McpResourceReadParams")); (* Record mcp_resource_read_params *)
  ("McpResourceReadResponse", lazy (make_ts_codec "McpResourceReadResponse")); (* Record mcp_resource_read_response *)
  ("McpResourceReadTarget", lazy (make_ts_codec "McpResourceReadTarget")); (* Record mcp_resource_read_target *)
  ("McpServerConnectionStatus", lazy (make_ts_codec "McpServerConnectionStatus")); (* Literal_union mcp_server_connection_status *)
  ("McpServerElicitationAction", lazy (make_ts_codec "McpServerElicitationAction")); (* Literal_union mcp_server_elicitation_action *)
  ("McpServerElicitationRequestParams", lazy (make_ts_codec "McpServerElicitationRequestParams")); (* Intersection mcp_server_elicitation_request_params *)
  ("McpServerElicitationRequestResponse", lazy (make_ts_codec "McpServerElicitationRequestResponse")); (* Record mcp_server_elicitation_request_response *)
  ("McpServerEventNotification", lazy (make_ts_codec "McpServerEventNotification")); (* Record mcp_server_event_notification *)
  ("McpServerEventStreamNotification", lazy (make_ts_codec "McpServerEventStreamNotification")); (* Record mcp_server_event_stream_notification *)
  ("McpServerMigration", lazy (make_ts_codec "McpServerMigration")); (* Record mcp_server_migration *)
  ("McpServerOauthClientRegistration", lazy (make_ts_codec "McpServerOauthClientRegistration")); (* Literal_union mcp_server_oauth_client_registration *)
  ("McpServerOauthLoginCompletedNotification", lazy (make_ts_codec "McpServerOauthLoginCompletedNotification")); (* Record mcp_server_oauth_login_completed_notification *)
  ("McpServerOauthLoginParams", lazy (make_ts_codec "McpServerOauthLoginParams")); (* Record mcp_server_oauth_login_params *)
  ("McpServerOauthLoginResponse", lazy (make_ts_codec "McpServerOauthLoginResponse")); (* Record mcp_server_oauth_login_response *)
  ("McpServerRefreshResponse", lazy (make_ts_codec "McpServerRefreshResponse")); (* Map mcp_server_refresh_response *)
  ("McpServerStartupFailureReason", lazy (make_ts_codec "McpServerStartupFailureReason")); (* Literal mcp_server_startup_failure_reason *)
  ("McpServerStartupState", lazy (make_ts_codec "McpServerStartupState")); (* Literal_union mcp_server_startup_state *)
  ("McpServerStatus", lazy (make_ts_codec "McpServerStatus")); (* Record mcp_server_status *)
  ("McpServerStatusDetail", lazy (make_ts_codec "McpServerStatusDetail")); (* Literal_union mcp_server_status_detail *)
  ("McpServerStatusUpdatedNotification", lazy (make_ts_codec "McpServerStatusUpdatedNotification")); (* Record mcp_server_status_updated_notification *)
  ("McpServerToolCallParams", lazy (make_ts_codec "McpServerToolCallParams")); (* Record mcp_server_tool_call_params *)
  ("McpServerToolCallResponse", lazy (make_ts_codec "McpServerToolCallResponse")); (* Record mcp_server_tool_call_response *)
  ("McpToolCallAppContext", lazy (make_ts_codec "McpToolCallAppContext")); (* Record mcp_tool_call_app_context *)
  ("McpToolCallError", lazy (make_ts_codec "McpToolCallError")); (* Record mcp_tool_call_error *)
  ("McpToolCallProgressNotification", lazy (make_ts_codec "McpToolCallProgressNotification")); (* Record mcp_tool_call_progress_notification *)
  ("McpToolCallResult", lazy (make_ts_codec "McpToolCallResult")); (* Record mcp_tool_call_result *)
  ("McpToolCallStatus", lazy (make_ts_codec "McpToolCallStatus")); (* Literal_union mcp_tool_call_status *)
  ("MemoryCitation", lazy (make_ts_codec "MemoryCitation")); (* Record memory_citation *)
  ("MemoryCitationEntry", lazy (make_ts_codec "MemoryCitationEntry")); (* Record memory_citation_entry *)
  ("MergeStrategy", lazy (make_ts_codec "MergeStrategy")); (* Literal_union merge_strategy *)
  ("MessageFileEnvironment", lazy (make_ts_codec "MessageFileEnvironment")); (* Record message_file_environment *)
  ("MigrationDetails", lazy (make_ts_codec "MigrationDetails")); (* Record migration_details *)
  ("MisalignmentErrorDetails", lazy (make_ts_codec "MisalignmentErrorDetails")); (* Record misalignment_error_details *)
  ("MisalignmentSteer", lazy (make_ts_codec "MisalignmentSteer")); (* Record misalignment_steer *)
  ("Model", lazy (make_ts_codec "Model")); (* Record model *)
  ("ModelAccessPrograms", lazy (make_ts_codec "ModelAccessPrograms")); (* Record model_access_programs *)
  ("ModelAvailabilityNux", lazy (make_ts_codec "ModelAvailabilityNux")); (* Record model_availability_nux *)
  ("ModelListParams", lazy (make_ts_codec "ModelListParams")); (* Record model_list_params *)
  ("ModelListResponse", lazy (make_ts_codec "ModelListResponse")); (* Record model_list_response *)
  ("ModelProviderCapabilitiesReadParams", lazy (make_ts_codec "ModelProviderCapabilitiesReadParams")); (* Map model_provider_capabilities_read_params *)
  ("ModelProviderCapabilitiesReadResponse", lazy (make_ts_codec "ModelProviderCapabilitiesReadResponse")); (* Record model_provider_capabilities_read_response *)
  ("ModelProviderConfigWriteParams", lazy (make_ts_codec "ModelProviderConfigWriteParams")); (* Record model_provider_config_write_params *)
  ("ModelProviderConfigWriteResponse", lazy (make_ts_codec "ModelProviderConfigWriteResponse")); (* Record model_provider_config_write_response *)
  ("ModelProviderDefaultSetParams", lazy (make_ts_codec "ModelProviderDefaultSetParams")); (* Record model_provider_default_set_params *)
  ("ModelProviderError", lazy (make_ts_codec "ModelProviderError")); (* Tagged_union model_provider_error *)
  ("ModelProviderListParams", lazy (make_ts_codec "ModelProviderListParams")); (* Map model_provider_list_params *)
  ("ModelProviderListResponse", lazy (make_ts_codec "ModelProviderListResponse")); (* Record model_provider_list_response *)
  ("ModelProviderSummary", lazy (make_ts_codec "ModelProviderSummary")); (* Record model_provider_summary *)
  ("ModelRerouteReason", lazy (make_ts_codec "ModelRerouteReason")); (* Literal model_reroute_reason *)
  ("ModelReroutedNotification", lazy (make_ts_codec "ModelReroutedNotification")); (* Record model_rerouted_notification *)
  ("ModelSafetyBufferingUpdatedNotification", lazy (make_ts_codec "ModelSafetyBufferingUpdatedNotification")); (* Record model_safety_buffering_updated_notification *)
  ("ModelServiceTier", lazy (make_ts_codec "ModelServiceTier")); (* Record model_service_tier *)
  ("ModelUpgradeInfo", lazy (make_ts_codec "ModelUpgradeInfo")); (* Record model_upgrade_info *)
  ("ModelVerification", lazy (make_ts_codec "ModelVerification")); (* Literal model_verification *)
  ("ModelVerificationNotification", lazy (make_ts_codec "ModelVerificationNotification")); (* Record model_verification_notification *)
  ("ModelsRequirements", lazy (make_ts_codec "ModelsRequirements")); (* Record models_requirements *)
  ("MultiAgentVersion", lazy (make_ts_codec "MultiAgentVersion")); (* Literal_union multi_agent_version *)
]

let batch_ts_v2_3 : (string * record_codec Lazy.t) list = [
  ("NetworkAccess", lazy (make_ts_codec "NetworkAccess")); (* Literal_union network_access *)
  ("NetworkApprovalContext", lazy (make_ts_codec "NetworkApprovalContext")); (* Record network_approval_context *)
  ("NetworkApprovalProtocol", lazy (make_ts_codec "NetworkApprovalProtocol")); (* Literal_union network_approval_protocol *)
  ("NetworkDomainPermission", lazy (make_ts_codec "NetworkDomainPermission")); (* Literal_union network_domain_permission *)
  ("NetworkPolicyAmendment", lazy (make_ts_codec "NetworkPolicyAmendment")); (* Record network_policy_amendment *)
  ("NetworkPolicyRuleAction", lazy (make_ts_codec "NetworkPolicyRuleAction")); (* Literal_union network_policy_rule_action *)
  ("NetworkRequirements", lazy (make_ts_codec "NetworkRequirements")); (* Record network_requirements *)
  ("NetworkUnixSocketPermission", lazy (make_ts_codec "NetworkUnixSocketPermission")); (* Literal_union network_unix_socket_permission *)
  ("NewThreadModelDefaults", lazy (make_ts_codec "NewThreadModelDefaults")); (* Record new_thread_model_defaults *)
  ("NonSteerableTurnKind", lazy (make_ts_codec "NonSteerableTurnKind")); (* Literal_union non_steerable_turn_kind *)
  ("OtelExporter", lazy (make_ts_codec "OtelExporter")); (* Union otel_exporter *)
  ("OtelHttpProtocol", lazy (make_ts_codec "OtelHttpProtocol")); (* Literal_union otel_http_protocol *)
  ("OtelRequirements", lazy (make_ts_codec "OtelRequirements")); (* Record otel_requirements *)
  ("OtelTlsConfig", lazy (make_ts_codec "OtelTlsConfig")); (* Record otel_tls_config *)
  ("OtelToolResultLogConfig", lazy (make_ts_codec "OtelToolResultLogConfig")); (* Record otel_tool_result_log_config *)
  ("OverriddenMetadata", lazy (make_ts_codec "OverriddenMetadata")); (* Record overridden_metadata *)
  ("PatchApplyStatus", lazy (make_ts_codec "PatchApplyStatus")); (* Literal_union patch_apply_status *)
  ("PatchChangeKind", lazy (make_ts_codec "PatchChangeKind")); (* Tagged_union patch_change_kind *)
  ("PermissionGrantScope", lazy (make_ts_codec "PermissionGrantScope")); (* Literal_union permission_grant_scope *)
  ("PermissionProfileListParams", lazy (make_ts_codec "PermissionProfileListParams")); (* Record permission_profile_list_params *)
  ("PermissionProfileListResponse", lazy (make_ts_codec "PermissionProfileListResponse")); (* Record permission_profile_list_response *)
  ("PermissionProfileSummary", lazy (make_ts_codec "PermissionProfileSummary")); (* Record permission_profile_summary *)
  ("PermissionsRequestApprovalParams", lazy (make_ts_codec "PermissionsRequestApprovalParams")); (* Record permissions_request_approval_params *)
  ("PermissionsRequestApprovalResponse", lazy (make_ts_codec "PermissionsRequestApprovalResponse")); (* Record permissions_request_approval_response *)
  ("PlanDeltaNotification", lazy (make_ts_codec "PlanDeltaNotification")); (* Record plan_delta_notification *)
  ("PluginAuthPolicy", lazy (make_ts_codec "PluginAuthPolicy")); (* Literal_union plugin_auth_policy *)
  ("PluginAvailability", lazy (make_ts_codec "PluginAvailability")); (* Literal_union plugin_availability *)
  ("PluginDetail", lazy (make_ts_codec "PluginDetail")); (* Record plugin_detail *)
  ("PluginDisabledReason", lazy (make_ts_codec "PluginDisabledReason")); (* Literal_union plugin_disabled_reason *)
  ("PluginHookSummary", lazy (make_ts_codec "PluginHookSummary")); (* Record plugin_hook_summary *)
  ("PluginInstallParams", lazy (make_ts_codec "PluginInstallParams")); (* Record plugin_install_params *)
  ("PluginInstallPolicy", lazy (make_ts_codec "PluginInstallPolicy")); (* Literal_union plugin_install_policy *)
  ("PluginInstallPolicySource", lazy (make_ts_codec "PluginInstallPolicySource")); (* Literal_union plugin_install_policy_source *)
  ("PluginInstallResponse", lazy (make_ts_codec "PluginInstallResponse")); (* Record plugin_install_response *)
  ("PluginInstalledParams", lazy (make_ts_codec "PluginInstalledParams")); (* Record plugin_installed_params *)
  ("PluginInstalledResponse", lazy (make_ts_codec "PluginInstalledResponse")); (* Record plugin_installed_response *)
  ("PluginInterface", lazy (make_ts_codec "PluginInterface")); (* Record plugin_interface *)
  ("PluginListMarketplaceKind", lazy (make_ts_codec "PluginListMarketplaceKind")); (* Literal_union plugin_list_marketplace_kind *)
  ("PluginListParams", lazy (make_ts_codec "PluginListParams")); (* Record plugin_list_params *)
  ("PluginListResponse", lazy (make_ts_codec "PluginListResponse")); (* Record plugin_list_response *)
  ("PluginMarketplaceEntry", lazy (make_ts_codec "PluginMarketplaceEntry")); (* Record plugin_marketplace_entry *)
  ("PluginReadParams", lazy (make_ts_codec "PluginReadParams")); (* Record plugin_read_params *)
  ("PluginReadResponse", lazy (make_ts_codec "PluginReadResponse")); (* Record plugin_read_response *)
  ("PluginReconcileChangedPlugin", lazy (make_ts_codec "PluginReconcileChangedPlugin")); (* Record plugin_reconcile_changed_plugin *)
  ("PluginReconcileParams", lazy (make_ts_codec "PluginReconcileParams")); (* Record plugin_reconcile_params *)
  ("PluginReconcileResponse", lazy (make_ts_codec "PluginReconcileResponse")); (* Record plugin_reconcile_response *)
  ("PluginSearchResult", lazy (make_ts_codec "PluginSearchResult")); (* Record plugin_search_result *)
  ("PluginSearchScope", lazy (make_ts_codec "PluginSearchScope")); (* Literal_union plugin_search_scope *)
  ("PluginShareCheckoutParams", lazy (make_ts_codec "PluginShareCheckoutParams")); (* Record plugin_share_checkout_params *)
  ("PluginShareCheckoutResponse", lazy (make_ts_codec "PluginShareCheckoutResponse")); (* Record plugin_share_checkout_response *)
  ("PluginShareContext", lazy (make_ts_codec "PluginShareContext")); (* Record plugin_share_context *)
  ("PluginShareDeleteParams", lazy (make_ts_codec "PluginShareDeleteParams")); (* Record plugin_share_delete_params *)
  ("PluginShareDeleteResponse", lazy (make_ts_codec "PluginShareDeleteResponse")); (* Map plugin_share_delete_response *)
  ("PluginShareDiscoverability", lazy (make_ts_codec "PluginShareDiscoverability")); (* Literal_union plugin_share_discoverability *)
  ("PluginShareListItem", lazy (make_ts_codec "PluginShareListItem")); (* Record plugin_share_list_item *)
  ("PluginShareListParams", lazy (make_ts_codec "PluginShareListParams")); (* Map plugin_share_list_params *)
  ("PluginShareListResponse", lazy (make_ts_codec "PluginShareListResponse")); (* Record plugin_share_list_response *)
  ("PluginSharePrincipal", lazy (make_ts_codec "PluginSharePrincipal")); (* Record plugin_share_principal *)
  ("PluginSharePrincipalRole", lazy (make_ts_codec "PluginSharePrincipalRole")); (* Literal_union plugin_share_principal_role *)
  ("PluginSharePrincipalType", lazy (make_ts_codec "PluginSharePrincipalType")); (* Literal_union plugin_share_principal_type *)
  ("PluginShareSaveParams", lazy (make_ts_codec "PluginShareSaveParams")); (* Record plugin_share_save_params *)
  ("PluginShareSaveResponse", lazy (make_ts_codec "PluginShareSaveResponse")); (* Record plugin_share_save_response *)
  ("PluginShareTarget", lazy (make_ts_codec "PluginShareTarget")); (* Record plugin_share_target *)
  ("PluginShareTargetRole", lazy (make_ts_codec "PluginShareTargetRole")); (* Literal_union plugin_share_target_role *)
  ("PluginShareUpdateDiscoverability", lazy (make_ts_codec "PluginShareUpdateDiscoverability")); (* Literal_union plugin_share_update_discoverability *)
  ("PluginShareUpdateTargetsParams", lazy (make_ts_codec "PluginShareUpdateTargetsParams")); (* Record plugin_share_update_targets_params *)
  ("PluginShareUpdateTargetsResponse", lazy (make_ts_codec "PluginShareUpdateTargetsResponse")); (* Record plugin_share_update_targets_response *)
  ("PluginSkillReadParams", lazy (make_ts_codec "PluginSkillReadParams")); (* Record plugin_skill_read_params *)
  ("PluginSkillReadResponse", lazy (make_ts_codec "PluginSkillReadResponse")); (* Record plugin_skill_read_response *)
  ("PluginSource", lazy (make_ts_codec "PluginSource")); (* Tagged_union plugin_source *)
  ("PluginSummary", lazy (make_ts_codec "PluginSummary")); (* Record plugin_summary *)
  ("PluginUninstallParams", lazy (make_ts_codec "PluginUninstallParams")); (* Record plugin_uninstall_params *)
  ("PluginUninstallResponse", lazy (make_ts_codec "PluginUninstallResponse")); (* Map plugin_uninstall_response *)
  ("PluginsMigration", lazy (make_ts_codec "PluginsMigration")); (* Record plugins_migration *)
  ("ProcessExitedNotification", lazy (make_ts_codec "ProcessExitedNotification")); (* Record process_exited_notification *)
  ("ProcessOutputDeltaNotification", lazy (make_ts_codec "ProcessOutputDeltaNotification")); (* Record process_output_delta_notification *)
  ("ProcessOutputStream", lazy (make_ts_codec "ProcessOutputStream")); (* Literal_union process_output_stream *)
  ("ProcessTerminalSize", lazy (make_ts_codec "ProcessTerminalSize")); (* Record process_terminal_size *)
  ("Project", lazy (make_ts_codec "Project")); (* Record project *)
  ("ProjectChangeType", lazy (make_ts_codec "ProjectChangeType")); (* Literal_union project_change_type *)
  ("ProjectChangedNotification", lazy (make_ts_codec "ProjectChangedNotification")); (* Record project_changed_notification *)
  ("ProjectRoot", lazy (make_ts_codec "ProjectRoot")); (* Record project_root *)
  ("ProjectSortKey", lazy (make_ts_codec "ProjectSortKey")); (* Literal_union project_sort_key *)
  ("PromptWellbeingResult", lazy (make_ts_codec "PromptWellbeingResult")); (* Record prompt_wellbeing_result *)
  ("ProviderSettings", lazy (make_ts_codec "ProviderSettings")); (* Tagged_union provider_settings *)
  ("ProviderSettingsPatch", lazy (make_ts_codec "ProviderSettingsPatch")); (* Tagged_union provider_settings_patch *)
  ("QueuedSubmission", lazy (make_ts_codec "QueuedSubmission")); (* Record queued_submission *)
  ("RateLimitReachedType", lazy (make_ts_codec "RateLimitReachedType")); (* Literal_union rate_limit_reached_type *)
  ("RateLimitResetCredit", lazy (make_ts_codec "RateLimitResetCredit")); (* Record rate_limit_reset_credit *)
  ("RateLimitResetCreditStatus", lazy (make_ts_codec "RateLimitResetCreditStatus")); (* Literal_union rate_limit_reset_credit_status *)
  ("RateLimitResetCreditsSummary", lazy (make_ts_codec "RateLimitResetCreditsSummary")); (* Record rate_limit_reset_credits_summary *)
  ("RateLimitResetType", lazy (make_ts_codec "RateLimitResetType")); (* Literal_union rate_limit_reset_type *)
  ("RateLimitSnapshot", lazy (make_ts_codec "RateLimitSnapshot")); (* Record rate_limit_snapshot *)
  ("RateLimitWindow", lazy (make_ts_codec "RateLimitWindow")); (* Record rate_limit_window *)
  ("RawResponseCompletedNotification", lazy (make_ts_codec "RawResponseCompletedNotification")); (* Record raw_response_completed_notification *)
  ("RawResponseItemCompletedNotification", lazy (make_ts_codec "RawResponseItemCompletedNotification")); (* Record raw_response_item_completed_notification *)
  ("ReasoningEffortOption", lazy (make_ts_codec "ReasoningEffortOption")); (* Record reasoning_effort_option *)
  ("ReasoningSummaryPartAddedNotification", lazy (make_ts_codec "ReasoningSummaryPartAddedNotification")); (* Record reasoning_summary_part_added_notification *)
  ("ReasoningSummaryTextDeltaNotification", lazy (make_ts_codec "ReasoningSummaryTextDeltaNotification")); (* Record reasoning_summary_text_delta_notification *)
  ("ReasoningTextDeltaNotification", lazy (make_ts_codec "ReasoningTextDeltaNotification")); (* Record reasoning_text_delta_notification *)
  ("RemoteControlConnectionStatus", lazy (make_ts_codec "RemoteControlConnectionStatus")); (* Literal_union remote_control_connection_status *)
  ("RemoteControlDisableParams", lazy (make_ts_codec "RemoteControlDisableParams")); (* Record remote_control_disable_params *)
  ("RemoteControlEnableParams", lazy (make_ts_codec "RemoteControlEnableParams")); (* Record remote_control_enable_params *)
  ("RemoteControlStatusChangedNotification", lazy (make_ts_codec "RemoteControlStatusChangedNotification")); (* Record remote_control_status_changed_notification *)
  ("RequestHeader", lazy (make_ts_codec "RequestHeader")); (* Record request_header *)
  ("RequestPermissionProfile", lazy (make_ts_codec "RequestPermissionProfile")); (* Record request_permission_profile *)
  ("ResidencyRequirement", lazy (make_ts_codec "ResidencyRequirement")); (* Literal residency_requirement *)
  ("ResponseUsageMetadata", lazy (make_ts_codec "ResponseUsageMetadata")); (* Record response_usage_metadata *)
  ("ReviewDelivery", lazy (make_ts_codec "ReviewDelivery")); (* Literal review_delivery *)
  ("ReviewStartParams", lazy (make_ts_codec "ReviewStartParams")); (* Record review_start_params *)
  ("ReviewStartResponse", lazy (make_ts_codec "ReviewStartResponse")); (* Record review_start_response *)
  ("ReviewTarget", lazy (make_ts_codec "ReviewTarget")); (* Tagged_union review_target *)
  ("SandboxMode", lazy (make_ts_codec "SandboxMode")); (* Literal_union sandbox_mode *)
  ("SandboxPolicy", lazy (make_ts_codec "SandboxPolicy")); (* Tagged_union sandbox_policy *)
  ("SandboxWorkspaceWrite", lazy (make_ts_codec "SandboxWorkspaceWrite")); (* Record sandbox_workspace_write *)
  ("ScheduledTaskSchedule", lazy (make_ts_codec "ScheduledTaskSchedule")); (* Tagged_union scheduled_task_schedule *)
  ("ScheduledTaskSummary", lazy (make_ts_codec "ScheduledTaskSummary")); (* Record scheduled_task_summary *)
  ("ScheduledTaskWeekday", lazy (make_ts_codec "ScheduledTaskWeekday")); (* Literal_union scheduled_task_weekday *)
  ("SelectedCapabilityRoot", lazy (make_ts_codec "SelectedCapabilityRoot")); (* Record selected_capability_root *)
  ("SendAddCreditsNudgeEmailParams", lazy (make_ts_codec "SendAddCreditsNudgeEmailParams")); (* Record send_add_credits_nudge_email_params *)
  ("SendAddCreditsNudgeEmailResponse", lazy (make_ts_codec "SendAddCreditsNudgeEmailResponse")); (* Record send_add_credits_nudge_email_response *)
  ("ServerDiagnosticsGauge", lazy (make_ts_codec "ServerDiagnosticsGauge")); (* Record server_diagnostics_gauge *)
  ("ServerDiagnosticsProcess", lazy (make_ts_codec "ServerDiagnosticsProcess")); (* Record server_diagnostics_process *)
  ("ServerRequestResolvedNotification", lazy (make_ts_codec "ServerRequestResolvedNotification")); (* Record server_request_resolved_notification *)
  ("SessionMigration", lazy (make_ts_codec "SessionMigration")); (* Record session_migration *)
  ("SessionSource", lazy (make_ts_codec "SessionSource")); (* Union session_source *)
  ("SiteAutomation", lazy (make_ts_codec "SiteAutomation")); (* Record site_automation *)
  ("SiteMcpConnection", lazy (make_ts_codec "SiteMcpConnection")); (* Map site_mcp_connection *)
]

let batch_ts_v2_4 : (string * record_codec Lazy.t) list = [
  ("SitePublication", lazy (make_ts_codec "SitePublication")); (* Record site_publication *)
  ("SiteReceipt", lazy (make_ts_codec "SiteReceipt")); (* Record site_receipt *)
  ("SiteScheduleSuggestion", lazy (make_ts_codec "SiteScheduleSuggestion")); (* Record site_schedule_suggestion *)
  ("SkillDependencies", lazy (make_ts_codec "SkillDependencies")); (* Record skill_dependencies *)
  ("SkillErrorInfo", lazy (make_ts_codec "SkillErrorInfo")); (* Record skill_error_info *)
  ("SkillInterface", lazy (make_ts_codec "SkillInterface")); (* Record skill_interface *)
  ("SkillMetadata", lazy (make_ts_codec "SkillMetadata")); (* Record skill_metadata *)
  ("SkillMigration", lazy (make_ts_codec "SkillMigration")); (* Record skill_migration *)
  ("SkillScope", lazy (make_ts_codec "SkillScope")); (* Literal_union skill_scope *)
  ("SkillSummary", lazy (make_ts_codec "SkillSummary")); (* Record skill_summary *)
  ("SkillToolDependency", lazy (make_ts_codec "SkillToolDependency")); (* Record skill_tool_dependency *)
  ("SkillsChangedNotification", lazy (make_ts_codec "SkillsChangedNotification")); (* Map skills_changed_notification *)
  ("SkillsConfigWriteParams", lazy (make_ts_codec "SkillsConfigWriteParams")); (* Record skills_config_write_params *)
  ("SkillsConfigWriteResponse", lazy (make_ts_codec "SkillsConfigWriteResponse")); (* Record skills_config_write_response *)
  ("SkillsExtraRootsSetParams", lazy (make_ts_codec "SkillsExtraRootsSetParams")); (* Record skills_extra_roots_set_params *)
  ("SkillsExtraRootsSetResponse", lazy (make_ts_codec "SkillsExtraRootsSetResponse")); (* Map skills_extra_roots_set_response *)
  ("SkillsListEntry", lazy (make_ts_codec "SkillsListEntry")); (* Record skills_list_entry *)
  ("SkillsListParams", lazy (make_ts_codec "SkillsListParams")); (* Record skills_list_params *)
  ("SkillsListResponse", lazy (make_ts_codec "SkillsListResponse")); (* Record skills_list_response *)
  ("SortDirection", lazy (make_ts_codec "SortDirection")); (* Literal_union sort_direction *)
  ("SpendControlLimitSnapshot", lazy (make_ts_codec "SpendControlLimitSnapshot")); (* Record spend_control_limit_snapshot *)
  ("SpendControlUnit", lazy (make_ts_codec "SpendControlUnit")); (* Literal_union spend_control_unit *)
  ("StartupGatewayOAuthChangedNotification", lazy (make_ts_codec "StartupGatewayOAuthChangedNotification")); (* Record startup_gateway_o_auth_changed_notification *)
  ("StrictReviewRequiredNotification", lazy (make_ts_codec "StrictReviewRequiredNotification")); (* Record strict_review_required_notification *)
  ("SubAgentActivityKind", lazy (make_ts_codec "SubAgentActivityKind")); (* Literal_union sub_agent_activity_kind *)
  ("SubagentMigration", lazy (make_ts_codec "SubagentMigration")); (* Record subagent_migration *)
  ("TerminalInteractionNotification", lazy (make_ts_codec "TerminalInteractionNotification")); (* Record terminal_interaction_notification *)
  ("TextElement", lazy (make_ts_codec "TextElement")); (* Record text_element *)
  ("TextPosition", lazy (make_ts_codec "TextPosition")); (* Record text_position *)
  ("TextRange", lazy (make_ts_codec "TextRange")); (* Record text_range *)
  ("Thread", lazy (make_ts_codec "Thread")); (* Record thread *)
  ("ThreadActiveFlag", lazy (make_ts_codec "ThreadActiveFlag")); (* Literal_union thread_active_flag *)
  ("ThreadApproveGuardianDeniedActionParams", lazy (make_ts_codec "ThreadApproveGuardianDeniedActionParams")); (* Record thread_approve_guardian_denied_action_params *)
  ("ThreadApproveGuardianDeniedActionResponse", lazy (make_ts_codec "ThreadApproveGuardianDeniedActionResponse")); (* Map thread_approve_guardian_denied_action_response *)
  ("ThreadArchiveParams", lazy (make_ts_codec "ThreadArchiveParams")); (* Record thread_archive_params *)
  ("ThreadArchiveResponse", lazy (make_ts_codec "ThreadArchiveResponse")); (* Map thread_archive_response *)
  ("ThreadArchivedNotification", lazy (make_ts_codec "ThreadArchivedNotification")); (* Record thread_archived_notification *)
  ("ThreadAttachment", lazy (make_ts_codec "ThreadAttachment")); (* Record thread_attachment *)
  ("ThreadAttachmentAddOutcome", lazy (make_ts_codec "ThreadAttachmentAddOutcome")); (* Literal_union thread_attachment_add_outcome *)
  ("ThreadAttachmentAddParams", lazy (make_ts_codec "ThreadAttachmentAddParams")); (* Record thread_attachment_add_params *)
  ("ThreadAttachmentAddResponse", lazy (make_ts_codec "ThreadAttachmentAddResponse")); (* Record thread_attachment_add_response *)
  ("ThreadAttachmentListParams", lazy (make_ts_codec "ThreadAttachmentListParams")); (* Record thread_attachment_list_params *)
  ("ThreadAttachmentListResponse", lazy (make_ts_codec "ThreadAttachmentListResponse")); (* Record thread_attachment_list_response *)
  ("ThreadAttachmentOperation", lazy (make_ts_codec "ThreadAttachmentOperation")); (* Literal_union thread_attachment_operation *)
  ("ThreadAttachmentOwner", lazy (make_ts_codec "ThreadAttachmentOwner")); (* Record thread_attachment_owner *)
  ("ThreadAttachmentOwnerListParams", lazy (make_ts_codec "ThreadAttachmentOwnerListParams")); (* Record thread_attachment_owner_list_params *)
  ("ThreadAttachmentOwnerListResponse", lazy (make_ts_codec "ThreadAttachmentOwnerListResponse")); (* Record thread_attachment_owner_list_response *)
  ("ThreadAttachmentRemoveParams", lazy (make_ts_codec "ThreadAttachmentRemoveParams")); (* Record thread_attachment_remove_params *)
  ("ThreadAttachmentRemoveResponse", lazy (make_ts_codec "ThreadAttachmentRemoveResponse")); (* Map thread_attachment_remove_response *)
  ("ThreadAttachmentUpdatedNotification", lazy (make_ts_codec "ThreadAttachmentUpdatedNotification")); (* Record thread_attachment_updated_notification *)
  ("ThreadClosedNotification", lazy (make_ts_codec "ThreadClosedNotification")); (* Record thread_closed_notification *)
  ("ThreadCompactStartParams", lazy (make_ts_codec "ThreadCompactStartParams")); (* Record thread_compact_start_params *)
  ("ThreadCompactStartResponse", lazy (make_ts_codec "ThreadCompactStartResponse")); (* Map thread_compact_start_response *)
  ("ThreadDeleteParams", lazy (make_ts_codec "ThreadDeleteParams")); (* Record thread_delete_params *)
  ("ThreadDeleteResponse", lazy (make_ts_codec "ThreadDeleteResponse")); (* Map thread_delete_response *)
  ("ThreadDeletedNotification", lazy (make_ts_codec "ThreadDeletedNotification")); (* Record thread_deleted_notification *)
  ("ThreadEnvironment", lazy (make_ts_codec "ThreadEnvironment")); (* Record thread_environment *)
  ("ThreadExtra", lazy (make_ts_codec "ThreadExtra")); (* Map thread_extra *)
  ("ThreadForkParams", lazy (make_ts_codec "ThreadForkParams")); (* Record thread_fork_params *)
  ("ThreadForkResponse", lazy (make_ts_codec "ThreadForkResponse")); (* Record thread_fork_response *)
  ("ThreadGoal", lazy (make_ts_codec "ThreadGoal")); (* Record thread_goal *)
  ("ThreadGoalClearParams", lazy (make_ts_codec "ThreadGoalClearParams")); (* Record thread_goal_clear_params *)
  ("ThreadGoalClearResponse", lazy (make_ts_codec "ThreadGoalClearResponse")); (* Record thread_goal_clear_response *)
  ("ThreadGoalClearedNotification", lazy (make_ts_codec "ThreadGoalClearedNotification")); (* Record thread_goal_cleared_notification *)
  ("ThreadGoalGetParams", lazy (make_ts_codec "ThreadGoalGetParams")); (* Record thread_goal_get_params *)
  ("ThreadGoalGetResponse", lazy (make_ts_codec "ThreadGoalGetResponse")); (* Record thread_goal_get_response *)
  ("ThreadGoalMutationOrigin", lazy (make_ts_codec "ThreadGoalMutationOrigin")); (* Literal_union thread_goal_mutation_origin *)
  ("ThreadGoalSetParams", lazy (make_ts_codec "ThreadGoalSetParams")); (* Record thread_goal_set_params *)
  ("ThreadGoalSetResponse", lazy (make_ts_codec "ThreadGoalSetResponse")); (* Record thread_goal_set_response *)
  ("ThreadGoalStatus", lazy (make_ts_codec "ThreadGoalStatus")); (* Literal_union thread_goal_status *)
  ("ThreadGoalUpdatedNotification", lazy (make_ts_codec "ThreadGoalUpdatedNotification")); (* Record thread_goal_updated_notification *)
  ("ThreadHistoryMode", lazy (make_ts_codec "ThreadHistoryMode")); (* Literal_union thread_history_mode *)
  ("ThreadImageRef", lazy (make_ts_codec "ThreadImageRef")); (* Record thread_image_ref *)
  ("ThreadInjectItemsParams", lazy (make_ts_codec "ThreadInjectItemsParams")); (* Record thread_inject_items_params *)
  ("ThreadInjectItemsResponse", lazy (make_ts_codec "ThreadInjectItemsResponse")); (* Map thread_inject_items_response *)
  ("ThreadItem", lazy (make_ts_codec "ThreadItem")); (* Intersection thread_item *)
  ("ThreadItemEntry", lazy (make_ts_codec "ThreadItemEntry")); (* Record thread_item_entry *)
  ("ThreadItemOutputDeferral", lazy (make_ts_codec "ThreadItemOutputDeferral")); (* Map thread_item_output_deferral *)
  ("ThreadItemsListAnchor", lazy (make_ts_codec "ThreadItemsListAnchor")); (* Record thread_items_list_anchor *)
  ("ThreadItemsListCursor", lazy (make_ts_codec "ThreadItemsListCursor")); (* Union thread_items_list_cursor *)
  ("ThreadItemsListParams", lazy (make_ts_codec "ThreadItemsListParams")); (* Record thread_items_list_params *)
  ("ThreadItemsListResponse", lazy (make_ts_codec "ThreadItemsListResponse")); (* Record thread_items_list_response *)
  ("ThreadListParams", lazy (make_ts_codec "ThreadListParams")); (* Record thread_list_params *)
  ("ThreadListResponse", lazy (make_ts_codec "ThreadListResponse")); (* Record thread_list_response *)
  ("ThreadLoadedListParams", lazy (make_ts_codec "ThreadLoadedListParams")); (* Record thread_loaded_list_params *)
  ("ThreadLoadedListResponse", lazy (make_ts_codec "ThreadLoadedListResponse")); (* Record thread_loaded_list_response *)
  ("ThreadMetadataEntry", lazy (make_ts_codec "ThreadMetadataEntry")); (* Record thread_metadata_entry *)
  ("ThreadMetadataGitInfoUpdateParams", lazy (make_ts_codec "ThreadMetadataGitInfoUpdateParams")); (* Record thread_metadata_git_info_update_params *)
  ("ThreadMetadataUpdateParams", lazy (make_ts_codec "ThreadMetadataUpdateParams")); (* Record thread_metadata_update_params *)
  ("ThreadMetadataUpdateResponse", lazy (make_ts_codec "ThreadMetadataUpdateResponse")); (* Record thread_metadata_update_response *)
  ("ThreadNameUpdatedNotification", lazy (make_ts_codec "ThreadNameUpdatedNotification")); (* Record thread_name_updated_notification *)
  ("ThreadPredictionResult", lazy (make_ts_codec "ThreadPredictionResult")); (* Tagged_union thread_prediction_result *)
  ("ThreadPredictionUpdatedNotification", lazy (make_ts_codec "ThreadPredictionUpdatedNotification")); (* Record thread_prediction_updated_notification *)
  ("ThreadProjectUpdatedNotification", lazy (make_ts_codec "ThreadProjectUpdatedNotification")); (* Record thread_project_updated_notification *)
  ("ThreadQueueChangedNotification", lazy (make_ts_codec "ThreadQueueChangedNotification")); (* Record thread_queue_changed_notification *)
  ("ThreadReadParams", lazy (make_ts_codec "ThreadReadParams")); (* Record thread_read_params *)
  ("ThreadReadResponse", lazy (make_ts_codec "ThreadReadResponse")); (* Record thread_read_response *)
  ("ThreadReadState", lazy (make_ts_codec "ThreadReadState")); (* Record thread_read_state *)
  ("ThreadReadStateChangedNotification", lazy (make_ts_codec "ThreadReadStateChangedNotification")); (* Record thread_read_state_changed_notification *)
  ("ThreadReadStateOperation", lazy (make_ts_codec "ThreadReadStateOperation")); (* Tagged_union thread_read_state_operation *)
  ("ThreadRealtimeAudioChunk", lazy (make_ts_codec "ThreadRealtimeAudioChunk")); (* Record thread_realtime_audio_chunk *)
  ("ThreadRealtimeBemItemPresentation", lazy (make_ts_codec "ThreadRealtimeBemItemPresentation")); (* Tagged_union thread_realtime_bem_item_presentation *)
  ("ThreadRealtimeClosedNotification", lazy (make_ts_codec "ThreadRealtimeClosedNotification")); (* Record thread_realtime_closed_notification *)
  ("ThreadRealtimeCoverage", lazy (make_ts_codec "ThreadRealtimeCoverage")); (* Literal_union thread_realtime_coverage *)
  ("ThreadRealtimeEntry", lazy (make_ts_codec "ThreadRealtimeEntry")); (* Record thread_realtime_entry *)
  ("ThreadRealtimeErrorNotification", lazy (make_ts_codec "ThreadRealtimeErrorNotification")); (* Record thread_realtime_error_notification *)
  ("ThreadRealtimeFrameChannels", lazy (make_ts_codec "ThreadRealtimeFrameChannels")); (* Record thread_realtime_frame_channels *)
  ("ThreadRealtimeHandoffMode", lazy (make_ts_codec "ThreadRealtimeHandoffMode")); (* Literal_union thread_realtime_handoff_mode *)
  ("ThreadRealtimeInitialItem", lazy (make_ts_codec "ThreadRealtimeInitialItem")); (* Record thread_realtime_initial_item *)
  ("ThreadRealtimeItem", lazy (make_ts_codec "ThreadRealtimeItem")); (* Intersection thread_realtime_item *)
  ("ThreadRealtimeItemAddedNotification", lazy (make_ts_codec "ThreadRealtimeItemAddedNotification")); (* Record thread_realtime_item_added_notification *)
  ("ThreadRealtimeItemCompletedNotification", lazy (make_ts_codec "ThreadRealtimeItemCompletedNotification")); (* Record thread_realtime_item_completed_notification *)
  ("ThreadRealtimeItemStartedNotification", lazy (make_ts_codec "ThreadRealtimeItemStartedNotification")); (* Record thread_realtime_item_started_notification *)
  ("ThreadRealtimeItemTranscriptDeltaNotification", lazy (make_ts_codec "ThreadRealtimeItemTranscriptDeltaNotification")); (* Record thread_realtime_item_transcript_delta_notification *)
  ("ThreadRealtimeOrder", lazy (make_ts_codec "ThreadRealtimeOrder")); (* Literal_union thread_realtime_order *)
  ("ThreadRealtimeOutputAudioDeltaNotification", lazy (make_ts_codec "ThreadRealtimeOutputAudioDeltaNotification")); (* Record thread_realtime_output_audio_delta_notification *)
  ("ThreadRealtimeSdpNotification", lazy (make_ts_codec "ThreadRealtimeSdpNotification")); (* Record thread_realtime_sdp_notification *)
  ("ThreadRealtimeSessionInputReason", lazy (make_ts_codec "ThreadRealtimeSessionInputReason")); (* Literal_union thread_realtime_session_input_reason *)
  ("ThreadRealtimeSessionOutcome", lazy (make_ts_codec "ThreadRealtimeSessionOutcome")); (* Literal_union thread_realtime_session_outcome *)
  ("ThreadRealtimeStartTransport", lazy (make_ts_codec "ThreadRealtimeStartTransport")); (* Tagged_union thread_realtime_start_transport *)
  ("ThreadRealtimeStartedNotification", lazy (make_ts_codec "ThreadRealtimeStartedNotification")); (* Record thread_realtime_started_notification *)
  ("ThreadRealtimeTranscriptDeltaNotification", lazy (make_ts_codec "ThreadRealtimeTranscriptDeltaNotification")); (* Record thread_realtime_transcript_delta_notification *)
  ("ThreadRealtimeTranscriptDoneNotification", lazy (make_ts_codec "ThreadRealtimeTranscriptDoneNotification")); (* Record thread_realtime_transcript_done_notification *)
  ("ThreadRealtimeTranscriptRole", lazy (make_ts_codec "ThreadRealtimeTranscriptRole")); (* Literal_union thread_realtime_transcript_role *)
  ("ThreadRealtimeVoiceTranscript", lazy (make_ts_codec "ThreadRealtimeVoiceTranscript")); (* Record thread_realtime_voice_transcript *)
  ("ThreadResumeInitialTurnsPageParams", lazy (make_ts_codec "ThreadResumeInitialTurnsPageParams")); (* Record thread_resume_initial_turns_page_params *)
  ("ThreadResumeParams", lazy (make_ts_codec "ThreadResumeParams")); (* Record thread_resume_params *)
  ("ThreadResumeResponse", lazy (make_ts_codec "ThreadResumeResponse")); (* Record thread_resume_response *)
]

let batch_ts_v2_5 : (string * record_codec Lazy.t) list = [
  ("ThreadRevertParams", lazy (make_ts_codec "ThreadRevertParams")); (* Record thread_revert_params *)
  ("ThreadRevertResponse", lazy (make_ts_codec "ThreadRevertResponse")); (* Record thread_revert_response *)
  ("ThreadRevertedNotification", lazy (make_ts_codec "ThreadRevertedNotification")); (* Record thread_reverted_notification *)
  ("ThreadSampleTextDeltaNotification", lazy (make_ts_codec "ThreadSampleTextDeltaNotification")); (* Record thread_sample_text_delta_notification *)
  ("ThreadSearchPartialNotification", lazy (make_ts_codec "ThreadSearchPartialNotification")); (* Record thread_search_partial_notification *)
  ("ThreadSearchResult", lazy (make_ts_codec "ThreadSearchResult")); (* Record thread_search_result *)
  ("ThreadSearchSortKey", lazy (make_ts_codec "ThreadSearchSortKey")); (* Literal_union thread_search_sort_key *)
  ("ThreadSection", lazy (make_ts_codec "ThreadSection")); (* Record thread_section *)
  ("ThreadSectionAppearance", lazy (make_ts_codec "ThreadSectionAppearance")); (* Record thread_section_appearance *)
  ("ThreadSectionChangedNotification", lazy (make_ts_codec "ThreadSectionChangedNotification")); (* Record thread_section_changed_notification *)
  ("ThreadSectionCreateParams", lazy (make_ts_codec "ThreadSectionCreateParams")); (* Record thread_section_create_params *)
  ("ThreadSectionCreateResponse", lazy (make_ts_codec "ThreadSectionCreateResponse")); (* Record thread_section_create_response *)
  ("ThreadSectionDeleteParams", lazy (make_ts_codec "ThreadSectionDeleteParams")); (* Record thread_section_delete_params *)
  ("ThreadSectionDeleteResponse", lazy (make_ts_codec "ThreadSectionDeleteResponse")); (* Map thread_section_delete_response *)
  ("ThreadSectionListParams", lazy (make_ts_codec "ThreadSectionListParams")); (* Record thread_section_list_params *)
  ("ThreadSectionListResponse", lazy (make_ts_codec "ThreadSectionListResponse")); (* Record thread_section_list_response *)
  ("ThreadSectionMoveParams", lazy (make_ts_codec "ThreadSectionMoveParams")); (* Record thread_section_move_params *)
  ("ThreadSectionMoveResponse", lazy (make_ts_codec "ThreadSectionMoveResponse")); (* Map thread_section_move_response *)
  ("ThreadSectionUpdateParams", lazy (make_ts_codec "ThreadSectionUpdateParams")); (* Record thread_section_update_params *)
  ("ThreadSectionUpdateResponse", lazy (make_ts_codec "ThreadSectionUpdateResponse")); (* Record thread_section_update_response *)
  ("ThreadSetNameParams", lazy (make_ts_codec "ThreadSetNameParams")); (* Record thread_set_name_params *)
  ("ThreadSetNameResponse", lazy (make_ts_codec "ThreadSetNameResponse")); (* Map thread_set_name_response *)
  ("ThreadSettings", lazy (make_ts_codec "ThreadSettings")); (* Record thread_settings *)
  ("ThreadSettingsUpdatedNotification", lazy (make_ts_codec "ThreadSettingsUpdatedNotification")); (* Record thread_settings_updated_notification *)
  ("ThreadShellCommandParams", lazy (make_ts_codec "ThreadShellCommandParams")); (* Record thread_shell_command_params *)
  ("ThreadShellCommandResponse", lazy (make_ts_codec "ThreadShellCommandResponse")); (* Map thread_shell_command_response *)
  ("ThreadSortKey", lazy (make_ts_codec "ThreadSortKey")); (* Literal_union thread_sort_key *)
  ("ThreadSource", lazy (make_ts_codec "ThreadSource")); (* Alias thread_source *)
  ("ThreadSourceKind", lazy (make_ts_codec "ThreadSourceKind")); (* Literal_union thread_source_kind *)
  ("ThreadStartParams", lazy (make_ts_codec "ThreadStartParams")); (* Record thread_start_params *)
  ("ThreadStartResponse", lazy (make_ts_codec "ThreadStartResponse")); (* Record thread_start_response *)
  ("ThreadStartSource", lazy (make_ts_codec "ThreadStartSource")); (* Literal_union thread_start_source *)
  ("ThreadStartedNotification", lazy (make_ts_codec "ThreadStartedNotification")); (* Record thread_started_notification *)
  ("ThreadStatus", lazy (make_ts_codec "ThreadStatus")); (* Tagged_union thread_status *)
  ("ThreadStatusChangedNotification", lazy (make_ts_codec "ThreadStatusChangedNotification")); (* Record thread_status_changed_notification *)
  ("ThreadTimelineEntry", lazy (make_ts_codec "ThreadTimelineEntry")); (* Tagged_union thread_timeline_entry *)
  ("ThreadTokenUsage", lazy (make_ts_codec "ThreadTokenUsage")); (* Record thread_token_usage *)
  ("ThreadTokenUsageUpdatedNotification", lazy (make_ts_codec "ThreadTokenUsageUpdatedNotification")); (* Record thread_token_usage_updated_notification *)
  ("ThreadTurnAgentActivity", lazy (make_ts_codec "ThreadTurnAgentActivity")); (* Tagged_union thread_turn_agent_activity *)
  ("ThreadTurnMetadataAgent", lazy (make_ts_codec "ThreadTurnMetadataAgent")); (* Record thread_turn_metadata_agent *)
  ("ThreadTurnMetadataAttachment", lazy (make_ts_codec "ThreadTurnMetadataAttachment")); (* Record thread_turn_metadata_attachment *)
  ("ThreadTurnMetadataExternalResource", lazy (make_ts_codec "ThreadTurnMetadataExternalResource")); (* Record thread_turn_metadata_external_resource *)
  ("ThreadTurnMetadataFileEdit", lazy (make_ts_codec "ThreadTurnMetadataFileEdit")); (* Record thread_turn_metadata_file_edit *)
  ("ThreadTurnMetadataGeneratedImage", lazy (make_ts_codec "ThreadTurnMetadataGeneratedImage")); (* Record thread_turn_metadata_generated_image *)
  ("ThreadTurnMetadataMcpToolCall", lazy (make_ts_codec "ThreadTurnMetadataMcpToolCall")); (* Record thread_turn_metadata_mcp_tool_call *)
  ("ThreadTurnMetadataPage", lazy (make_ts_codec "ThreadTurnMetadataPage")); (* Record thread_turn_metadata_page *)
  ("ThreadTurnMetadataRecord", lazy (make_ts_codec "ThreadTurnMetadataRecord")); (* Tagged_union thread_turn_metadata_record *)
  ("ThreadTurnMetadataResourceActivity", lazy (make_ts_codec "ThreadTurnMetadataResourceActivity")); (* Literal_union thread_turn_metadata_resource_activity *)
  ("ThreadTurnMetadataSteer", lazy (make_ts_codec "ThreadTurnMetadataSteer")); (* Record thread_turn_metadata_steer *)
  ("ThreadTurnMetadataWebSearch", lazy (make_ts_codec "ThreadTurnMetadataWebSearch")); (* Record thread_turn_metadata_web_search *)
  ("ThreadTurnProviderCredit", lazy (make_ts_codec "ThreadTurnProviderCredit")); (* Record thread_turn_provider_credit *)
  ("ThreadTurnProviderIcon", lazy (make_ts_codec "ThreadTurnProviderIcon")); (* Record thread_turn_provider_icon *)
  ("ThreadTurnSearchLink", lazy (make_ts_codec "ThreadTurnSearchLink")); (* Record thread_turn_search_link *)
  ("ThreadTurnToolCard", lazy (make_ts_codec "ThreadTurnToolCard")); (* Tagged_union thread_turn_tool_card *)
  ("ThreadTurnsListParams", lazy (make_ts_codec "ThreadTurnsListParams")); (* Record thread_turns_list_params *)
  ("ThreadTurnsListResponse", lazy (make_ts_codec "ThreadTurnsListResponse")); (* Record thread_turns_list_response *)
  ("ThreadTurnsListTurn", lazy (make_ts_codec "ThreadTurnsListTurn")); (* Record thread_turns_list_turn *)
  ("ThreadUnarchiveParams", lazy (make_ts_codec "ThreadUnarchiveParams")); (* Record thread_unarchive_params *)
  ("ThreadUnarchiveResponse", lazy (make_ts_codec "ThreadUnarchiveResponse")); (* Record thread_unarchive_response *)
  ("ThreadUnarchivedNotification", lazy (make_ts_codec "ThreadUnarchivedNotification")); (* Record thread_unarchived_notification *)
  ("ThreadUnreadPosition", lazy (make_ts_codec "ThreadUnreadPosition")); (* Tagged_union thread_unread_position *)
  ("ThreadUnsubscribeParams", lazy (make_ts_codec "ThreadUnsubscribeParams")); (* Record thread_unsubscribe_params *)
  ("ThreadUnsubscribeResponse", lazy (make_ts_codec "ThreadUnsubscribeResponse")); (* Record thread_unsubscribe_response *)
  ("ThreadUnsubscribeStatus", lazy (make_ts_codec "ThreadUnsubscribeStatus")); (* Literal_union thread_unsubscribe_status *)
  ("ThreadUsage", lazy (make_ts_codec "ThreadUsage")); (* Record thread_usage *)
  ("ThreadUsageBreakdownGroup", lazy (make_ts_codec "ThreadUsageBreakdownGroup")); (* Record thread_usage_breakdown_group *)
  ("TokenUsageBreakdown", lazy (make_ts_codec "TokenUsageBreakdown")); (* Record token_usage_breakdown *)
  ("ToolRequestUserInputAnswer", lazy (make_ts_codec "ToolRequestUserInputAnswer")); (* Record tool_request_user_input_answer *)
  ("ToolRequestUserInputOption", lazy (make_ts_codec "ToolRequestUserInputOption")); (* Record tool_request_user_input_option *)
  ("ToolRequestUserInputParams", lazy (make_ts_codec "ToolRequestUserInputParams")); (* Record tool_request_user_input_params *)
  ("ToolRequestUserInputQuestion", lazy (make_ts_codec "ToolRequestUserInputQuestion")); (* Record tool_request_user_input_question *)
  ("ToolRequestUserInputResponse", lazy (make_ts_codec "ToolRequestUserInputResponse")); (* Record tool_request_user_input_response *)
  ("ToolSurface", lazy (make_ts_codec "ToolSurface")); (* Tagged_union tool_surface *)
  ("ToolsV2", lazy (make_ts_codec "ToolsV2")); (* Record tools_v2 *)
  ("TrustedContacts", lazy (make_ts_codec "TrustedContacts")); (* Literal_union trusted_contacts *)
  ("Turn", lazy (make_ts_codec "Turn")); (* Record turn *)
  ("TurnCompletedNotification", lazy (make_ts_codec "TurnCompletedNotification")); (* Record turn_completed_notification *)
  ("TurnDiffUpdatedNotification", lazy (make_ts_codec "TurnDiffUpdatedNotification")); (* Record turn_diff_updated_notification *)
  ("TurnEnvironmentParams", lazy (make_ts_codec "TurnEnvironmentParams")); (* Record turn_environment_params *)
  ("TurnError", lazy (make_ts_codec "TurnError")); (* Record turn_error *)
  ("TurnInterruptParams", lazy (make_ts_codec "TurnInterruptParams")); (* Record turn_interrupt_params *)
  ("TurnInterruptResponse", lazy (make_ts_codec "TurnInterruptResponse")); (* Map turn_interrupt_response *)
  ("TurnItemsView", lazy (make_ts_codec "TurnItemsView")); (* Literal_union turn_items_view *)
  ("TurnModerationMetadataNotification", lazy (make_ts_codec "TurnModerationMetadataNotification")); (* Record turn_moderation_metadata_notification *)
  ("TurnPlanStep", lazy (make_ts_codec "TurnPlanStep")); (* Record turn_plan_step *)
  ("TurnPlanStepStatus", lazy (make_ts_codec "TurnPlanStepStatus")); (* Literal_union turn_plan_step_status *)
  ("TurnPlanUpdatedNotification", lazy (make_ts_codec "TurnPlanUpdatedNotification")); (* Record turn_plan_updated_notification *)
  ("TurnStartParams", lazy (make_ts_codec "TurnStartParams")); (* Record turn_start_params *)
  ("TurnStartResponse", lazy (make_ts_codec "TurnStartResponse")); (* Record turn_start_response *)
  ("TurnStartedNotification", lazy (make_ts_codec "TurnStartedNotification")); (* Record turn_started_notification *)
  ("TurnStatus", lazy (make_ts_codec "TurnStatus")); (* Literal_union turn_status *)
  ("TurnSteerParams", lazy (make_ts_codec "TurnSteerParams")); (* Record turn_steer_params *)
  ("TurnSteerResponse", lazy (make_ts_codec "TurnSteerResponse")); (* Record turn_steer_response *)
  ("TurnToolOutput", lazy (make_ts_codec "TurnToolOutput")); (* Record turn_tool_output *)
  ("TurnsPage", lazy (make_ts_codec "TurnsPage")); (* Record turns_page *)
  ("UserInput", lazy (make_ts_codec "UserInput")); (* Tagged_union user_input *)
  ("WarningNotification", lazy (make_ts_codec "WarningNotification")); (* Record warning_notification *)
  ("WebMcpCall", lazy (make_ts_codec "WebMcpCall")); (* Record web_mcp_call *)
  ("WebMcpCallKind", lazy (make_ts_codec "WebMcpCallKind")); (* Literal_union web_mcp_call_kind *)
  ("WebSearchAction", lazy (make_ts_codec "WebSearchAction")); (* Tagged_union web_search_action *)
  ("WindowsSandboxImplementation", lazy (make_ts_codec "WindowsSandboxImplementation")); (* Literal_union windows_sandbox_implementation *)
  ("WindowsSandboxReadiness", lazy (make_ts_codec "WindowsSandboxReadiness")); (* Literal_union windows_sandbox_readiness *)
  ("WindowsSandboxReadinessResponse", lazy (make_ts_codec "WindowsSandboxReadinessResponse")); (* Record windows_sandbox_readiness_response *)
  ("WindowsSandboxSetupCompletedNotification", lazy (make_ts_codec "WindowsSandboxSetupCompletedNotification")); (* Record windows_sandbox_setup_completed_notification *)
  ("WindowsSandboxSetupMode", lazy (make_ts_codec "WindowsSandboxSetupMode")); (* Literal_union windows_sandbox_setup_mode *)
  ("WindowsSandboxSetupStartParams", lazy (make_ts_codec "WindowsSandboxSetupStartParams")); (* Record windows_sandbox_setup_start_params *)
  ("WindowsSandboxSetupStartResponse", lazy (make_ts_codec "WindowsSandboxSetupStartResponse")); (* Record windows_sandbox_setup_start_response *)
  ("WindowsWorldWritableWarningNotification", lazy (make_ts_codec "WindowsWorldWritableWarningNotification")); (* Record windows_world_writable_warning_notification *)
  ("WorkspaceAnnouncement", lazy (make_ts_codec "WorkspaceAnnouncement")); (* Record workspace_announcement *)
  ("WorkspaceMessage", lazy (make_ts_codec "WorkspaceMessage")); (* Record workspace_message *)
  ("WorkspaceMessageType", lazy (make_ts_codec "WorkspaceMessageType")); (* Literal_union workspace_message_type *)
  ("WorkspaceRouting", lazy (make_ts_codec "WorkspaceRouting")); (* Record workspace_routing *)
  ("WriteStatus", lazy (make_ts_codec "WriteStatus")); (* Literal_union write_status *)
]

let batch_ts_serde_json_0 : (string * record_codec Lazy.t) list = [
  ("JsonValue", lazy (make_ts_codec "JsonValue")); (* Union json_value *)
]

let batch_py_base_model_0 : (string * record_codec Lazy.t) list = [
  ("AccountGatewayOAuthCancelRequest", lazy (make_py_codec "AccountGatewayOAuthCancelRequest")); (* account_gateway_o_auth_cancel_request *)
  ("AccountGatewayOAuthChangedServerNotification", lazy (make_py_codec "AccountGatewayOAuthChangedServerNotification")); (* account_gateway_o_auth_changed_server_notification *)
  ("AccountGatewayOAuthLoginRequest", lazy (make_py_codec "AccountGatewayOAuthLoginRequest")); (* account_gateway_o_auth_login_request *)
  ("AccountGatewayOAuthReadRequest", lazy (make_py_codec "AccountGatewayOAuthReadRequest")); (* account_gateway_o_auth_read_request *)
  ("AccountLoginCancelRequest", lazy (make_py_codec "AccountLoginCancelRequest")); (* account_login_cancel_request *)
  ("AccountLoginCompletedServerNotification", lazy (make_py_codec "AccountLoginCompletedServerNotification")); (* account_login_completed_server_notification *)
  ("AccountLoginStartRequest", lazy (make_py_codec "AccountLoginStartRequest")); (* account_login_start_request *)
  ("AccountLogoutRequest", lazy (make_py_codec "AccountLogoutRequest")); (* account_logout_request *)
  ("AccountOrganizationMessagesDismissRequest", lazy (make_py_codec "AccountOrganizationMessagesDismissRequest")); (* account_organization_messages_dismiss_request *)
  ("AccountRateLimitResetCreditConsumeRequest", lazy (make_py_codec "AccountRateLimitResetCreditConsumeRequest")); (* account_rate_limit_reset_credit_consume_request *)
  ("AccountRateLimitsReadRequest", lazy (make_py_codec "AccountRateLimitsReadRequest")); (* account_rate_limits_read_request *)
  ("AccountRateLimitsUpdatedServerNotification", lazy (make_py_codec "AccountRateLimitsUpdatedServerNotification")); (* account_rate_limits_updated_server_notification *)
  ("AccountReadRequest", lazy (make_py_codec "AccountReadRequest")); (* account_read_request *)
  ("AccountSecuritySetupReadRequest", lazy (make_py_codec "AccountSecuritySetupReadRequest")); (* account_security_setup_read_request *)
  ("AccountSendAddCreditsNudgeEmailRequest", lazy (make_py_codec "AccountSendAddCreditsNudgeEmailRequest")); (* account_send_add_credits_nudge_email_request *)
  ("AccountUpdatedServerNotification", lazy (make_py_codec "AccountUpdatedServerNotification")); (* account_updated_server_notification *)
  ("AccountUsageReadRequest", lazy (make_py_codec "AccountUsageReadRequest")); (* account_usage_read_request *)
  ("AccountWorkspaceMessagesReadRequest", lazy (make_py_codec "AccountWorkspaceMessagesReadRequest")); (* account_workspace_messages_read_request *)
  ("ActiveThreadStatus", lazy (make_py_codec "ActiveThreadStatus")); (* active_thread_status *)
  ("ActiveTurnNotSteerable", lazy (make_py_codec "ActiveTurnNotSteerable")); (* active_turn_not_steerable *)
  ("ActiveTurnNotSteerableCodexErrorInfo", lazy (make_py_codec "ActiveTurnNotSteerableCodexErrorInfo")); (* active_turn_not_steerable_codex_error_info *)
  ("AddPatchChangeKind", lazy (make_py_codec "AddPatchChangeKind")); (* add_patch_change_kind *)
  ("AdditionalToolsResponseItem", lazy (make_py_codec "AdditionalToolsResponseItem")); (* additional_tools_response_item *)
  ("AgentConfiguredHookHandler", lazy (make_py_codec "AgentConfiguredHookHandler")); (* agent_configured_hook_handler *)
  ("AgentHookMetadata", lazy (make_py_codec "AgentHookMetadata")); (* agent_hook_metadata *)
  ("AgentMessageResponseItem", lazy (make_py_codec "AgentMessageResponseItem")); (* agent_message_response_item *)
  ("AgentMessageThreadItem", lazy (make_py_codec "AgentMessageThreadItem")); (* agent_message_thread_item *)
  ("AgentThreadTurnMetadataRecord", lazy (make_py_codec "AgentThreadTurnMetadataRecord")); (* agent_thread_turn_metadata_record *)
  ("AmazonBedrockAccessKeysLoginAccountParams", lazy (make_py_codec "AmazonBedrockAccessKeysLoginAccountParams")); (* amazon_bedrock_access_keys_login_account_params *)
  ("AmazonBedrockAccount", lazy (make_py_codec "AmazonBedrockAccount")); (* amazon_bedrock_account *)
  ("AmazonBedrockLoginAccountParams", lazy (make_py_codec "AmazonBedrockLoginAccountParams")); (* amazon_bedrock_login_account_params *)
  ("AmazonBedrockLoginAccountResponse", lazy (make_py_codec "AmazonBedrockLoginAccountResponse")); (* amazon_bedrock_login_account_response *)
  ("AnswerAnnotation1", lazy (make_py_codec "AnswerAnnotation1")); (* answer_annotation1 *)
  ("ApiKeyAccount", lazy (make_py_codec "ApiKeyAccount")); (* api_key_account *)
  ("ApiKeyLoginAccountParams", lazy (make_py_codec "ApiKeyLoginAccountParams")); (* api_key_login_account_params *)
  ("ApiKeyLoginAccountResponse", lazy (make_py_codec "ApiKeyLoginAccountResponse")); (* api_key_login_account_response *)
  ("AppConfig", lazy (make_py_codec "AppConfig")); (* app_config *)
  ("AppInstalledRequest", lazy (make_py_codec "AppInstalledRequest")); (* app_installed_request *)
  ("AppLinkConfig", lazy (make_py_codec "AppLinkConfig")); (* app_link_config *)
  ("AppListRequest", lazy (make_py_codec "AppListRequest")); (* app_list_request *)
  ("AppListUpdatedServerNotification", lazy (make_py_codec "AppListUpdatedServerNotification")); (* app_list_updated_server_notification *)
  ("AppReadRequest", lazy (make_py_codec "AppReadRequest")); (* app_read_request *)
  ("AppToolConfig", lazy (make_py_codec "AppToolConfig")); (* app_tool_config *)
  ("ApplyPatchGuardianApprovalReviewAction", lazy (make_py_codec "ApplyPatchGuardianApprovalReviewAction")); (* apply_patch_guardian_approval_review_action *)
  ("AttachmentThreadTurnMetadataRecord", lazy (make_py_codec "AttachmentThreadTurnMetadataRecord")); (* attachment_thread_turn_metadata_record *)
  ("AudioUserInput", lazy (make_py_codec "AudioUserInput")); (* audio_user_input *)
  ("AutoApprovalReviewStrictReviewRequiredServerNotification", lazy (make_py_codec "AutoApprovalReviewStrictReviewRequiredServerNotification")); (* auto_approval_review_strict_review_required_server_notification *)
  ("AutomationDeleteThreadTurnToolCard", lazy (make_py_codec "AutomationDeleteThreadTurnToolCard")); (* automation_delete_thread_turn_tool_card *)
  ("AutomationViewThreadTurnToolCard", lazy (make_py_codec "AutomationViewThreadTurnToolCard")); (* automation_view_thread_turn_tool_card *)
  ("BaseBranchReviewTarget", lazy (make_py_codec "BaseBranchReviewTarget")); (* base_branch_review_target *)
  ("BedrockProviderSettings", lazy (make_py_codec "BedrockProviderSettings")); (* bedrock_provider_settings *)
  ("BedrockProviderSettingsPatch", lazy (make_py_codec "BedrockProviderSettingsPatch")); (* bedrock_provider_settings_patch *)
  ("BemItemPromotedThreadRealtimeItem", lazy (make_py_codec "BemItemPromotedThreadRealtimeItem")); (* bem_item_promoted_thread_realtime_item *)
  ("BlockAgentMessageDisplay", lazy (make_py_codec "BlockAgentMessageDisplay")); (* block_agent_message_display *)
  ("BlockReason1", lazy (make_py_codec "BlockReason1")); (* block_reason1 *)
  ("BrowserToolThreadTurnToolCard", lazy (make_py_codec "BrowserToolThreadTurnToolCard")); (* browser_tool_thread_turn_tool_card *)
  ("BrowserUseToolSurface", lazy (make_py_codec "BrowserUseToolSurface")); (* browser_use_tool_surface *)
  ("ChatgptAccount", lazy (make_py_codec "ChatgptAccount")); (* chatgpt_account *)
  ("ChatgptAuthTokensLoginAccountParams", lazy (make_py_codec "ChatgptAuthTokensLoginAccountParams")); (* chatgpt_auth_tokens_login_account_params *)
  ("ChatgptAuthTokensLoginAccountResponse", lazy (make_py_codec "ChatgptAuthTokensLoginAccountResponse")); (* chatgpt_auth_tokens_login_account_response *)
  ("ChatgptDeviceCodeLoginAccountParams", lazy (make_py_codec "ChatgptDeviceCodeLoginAccountParams")); (* chatgpt_device_code_login_account_params *)
  ("ChatgptDeviceCodeLoginAccountResponse", lazy (make_py_codec "ChatgptDeviceCodeLoginAccountResponse")); (* chatgpt_device_code_login_account_response *)
  ("ChatgptLoginAccountParams", lazy (make_py_codec "ChatgptLoginAccountParams")); (* chatgpt_login_account_params *)
  ("ChatgptLoginAccountResponse", lazy (make_py_codec "ChatgptLoginAccountResponse")); (* chatgpt_login_account_response *)
  ("CodexAppServerProtocolV2", lazy (make_py_codec "CodexAppServerProtocolV2")); (* codex_app_server_protocol_v2 *)
  ("CollabAgentToolCallThreadItem", lazy (make_py_codec "CollabAgentToolCallThreadItem")); (* collab_agent_tool_call_thread_item *)
  ("CollaborationThreadTurnAgentActivity", lazy (make_py_codec "CollaborationThreadTurnAgentActivity")); (* collaboration_thread_turn_agent_activity *)
  ("CommandConfiguredHookHandler", lazy (make_py_codec "CommandConfiguredHookHandler")); (* command_configured_hook_handler *)
  ("CommandExecOutputDeltaServerNotification", lazy (make_py_codec "CommandExecOutputDeltaServerNotification")); (* command_exec_output_delta_server_notification *)
  ("CommandExecRequest", lazy (make_py_codec "CommandExecRequest")); (* command_exec_request *)
  ("CommandExecResizeRequest", lazy (make_py_codec "CommandExecResizeRequest")); (* command_exec_resize_request *)
  ("CommandExecTerminateRequest", lazy (make_py_codec "CommandExecTerminateRequest")); (* command_exec_terminate_request *)
  ("CommandExecWriteRequest", lazy (make_py_codec "CommandExecWriteRequest")); (* command_exec_write_request *)
  ("CommandExecutionThreadItem", lazy (make_py_codec "CommandExecutionThreadItem")); (* command_execution_thread_item *)
  ("CommandGuardianApprovalReviewAction", lazy (make_py_codec "CommandGuardianApprovalReviewAction")); (* command_guardian_approval_review_action *)
  ("CommandThreadTurnMetadataRecord", lazy (make_py_codec "CommandThreadTurnMetadataRecord")); (* command_thread_turn_metadata_record *)
  ("CommentaryThreadTurnMetadataRecord", lazy (make_py_codec "CommentaryThreadTurnMetadataRecord")); (* commentary_thread_turn_metadata_record *)
  ("CommitReviewTarget", lazy (make_py_codec "CommitReviewTarget")); (* commit_review_target *)
  ("CompactionResponseItem", lazy (make_py_codec "CompactionResponseItem")); (* compaction_response_item *)
  ("CompactionTriggerResponseItem", lazy (make_py_codec "CompactionTriggerResponseItem")); (* compaction_trigger_response_item *)
  ("CompletedThreadPredictionResult", lazy (make_py_codec "CompletedThreadPredictionResult")); (* completed_thread_prediction_result *)
  ("ComputerUseApp1", lazy (make_py_codec "ComputerUseApp1")); (* computer_use_app1 *)
  ("ComputerUseApp2", lazy (make_py_codec "ComputerUseApp2")); (* computer_use_app2 *)
  ("ComputerUseToolSurface", lazy (make_py_codec "ComputerUseToolSurface")); (* computer_use_tool_surface *)
  ("ConfigBatchWriteRequest", lazy (make_py_codec "ConfigBatchWriteRequest")); (* config_batch_write_request *)
  ("ConfigMcpServerReloadRequest", lazy (make_py_codec "ConfigMcpServerReloadRequest")); (* config_mcp_server_reload_request *)
  ("ConfigReadRequest", lazy (make_py_codec "ConfigReadRequest")); (* config_read_request *)
  ("ConfigRequirementsReadRequest", lazy (make_py_codec "ConfigRequirementsReadRequest")); (* config_requirements_read_request *)
  ("ConfigServerGatewayOAuthTarget", lazy (make_py_codec "ConfigServerGatewayOAuthTarget")); (* config_server_gateway_o_auth_target *)
  ("ConfigValueWriteRequest", lazy (make_py_codec "ConfigValueWriteRequest")); (* config_value_write_request *)
  ("ConfigWarningServerNotification", lazy (make_py_codec "ConfigWarningServerNotification")); (* config_warning_server_notification *)
  ("ConfigurationUpdateResponseItem", lazy (make_py_codec "ConfigurationUpdateResponseItem")); (* configuration_update_response_item *)
  ("ContextCompactionResponseItem", lazy (make_py_codec "ContextCompactionResponseItem")); (* context_compaction_response_item *)
  ("ContextCompactionThreadItem", lazy (make_py_codec "ContextCompactionThreadItem")); (* context_compaction_thread_item *)
  ("CreatedTaskThreadTurnToolCard", lazy (make_py_codec "CreatedTaskThreadTurnToolCard")); (* created_task_thread_turn_tool_card *)
  ("CustomGatewayProviderSettings", lazy (make_py_codec "CustomGatewayProviderSettings")); (* custom_gateway_provider_settings *)
  ("CustomGatewayProviderSettingsPatch", lazy (make_py_codec "CustomGatewayProviderSettingsPatch")); (* custom_gateway_provider_settings_patch *)
  ("CustomMultiAgentMode", lazy (make_py_codec "CustomMultiAgentMode")); (* custom_multi_agent_mode *)
  ("CustomReviewTarget", lazy (make_py_codec "CustomReviewTarget")); (* custom_review_target *)
  ("CustomSessionSource", lazy (make_py_codec "CustomSessionSource")); (* custom_session_source *)
  ("CustomToolCallOutputResponseItem", lazy (make_py_codec "CustomToolCallOutputResponseItem")); (* custom_tool_call_output_response_item *)
  ("CustomToolCallResponseItem", lazy (make_py_codec "CustomToolCallResponseItem")); (* custom_tool_call_response_item *)
  ("DailyScheduledTaskSchedule", lazy (make_py_codec "DailyScheduledTaskSchedule")); (* daily_scheduled_task_schedule *)
  ("DangerFullAccessSandboxPolicy", lazy (make_py_codec "DangerFullAccessSandboxPolicy")); (* danger_full_access_sandbox_policy *)
  ("DeletePatchChangeKind", lazy (make_py_codec "DeletePatchChangeKind")); (* delete_patch_change_kind *)
  ("DeprecationNoticeServerNotification", lazy (make_py_codec "DeprecationNoticeServerNotification")); (* deprecation_notice_server_notification *)
  ("DriveThreadTurnToolCard", lazy (make_py_codec "DriveThreadTurnToolCard")); (* drive_thread_turn_tool_card *)
  ("DynamicToolCallThreadItem", lazy (make_py_codec "DynamicToolCallThreadItem")); (* dynamic_tool_call_thread_item *)
  ("EncryptedContentAgentMessageInputContent", lazy (make_py_codec "EncryptedContentAgentMessageInputContent")); (* encrypted_content_agent_message_input_content *)
  ("EncryptedContentFunctionCallOutputContentItem", lazy (make_py_codec "EncryptedContentFunctionCallOutputContentItem")); (* encrypted_content_function_call_output_content_item *)
  ("EnteredReviewModeThreadItem", lazy (make_py_codec "EnteredReviewModeThreadItem")); (* entered_review_mode_thread_item *)
  ("EnterpriseManagedConfigLayerSource", lazy (make_py_codec "EnterpriseManagedConfigLayerSource")); (* enterprise_managed_config_layer_source *)
  ("EnvironmentCapabilityRootLocation", lazy (make_py_codec "EnvironmentCapabilityRootLocation")); (* environment_capability_root_location *)
  ("EnvironmentReviewThreadTurnToolCard", lazy (make_py_codec "EnvironmentReviewThreadTurnToolCard")); (* environment_review_thread_turn_tool_card *)
  ("EnvironmentSetupThreadTurnToolCard", lazy (make_py_codec "EnvironmentSetupThreadTurnToolCard")); (* environment_setup_thread_turn_tool_card *)
  ("EnvironmentVariableGatewayAuth", lazy (make_py_codec "EnvironmentVariableGatewayAuth")); (* environment_variable_gateway_auth *)
  ("ErrorServerNotification", lazy (make_py_codec "ErrorServerNotification")); (* error_server_notification *)
  ("ExecLocalShellAction", lazy (make_py_codec "ExecLocalShellAction")); (* exec_local_shell_action *)
  ("ExecveGuardianApprovalReviewAction", lazy (make_py_codec "ExecveGuardianApprovalReviewAction")); (* execve_guardian_approval_review_action *)
  ("ExistingCallThreadRealtimeStartTransport", lazy (make_py_codec "ExistingCallThreadRealtimeStartTransport")); (* existing_call_thread_realtime_start_transport *)
  ("ExitedReviewModeThreadItem", lazy (make_py_codec "ExitedReviewModeThreadItem")); (* exited_review_mode_thread_item *)
  ("ExperimentalFeatureEnablementSetRequest", lazy (make_py_codec "ExperimentalFeatureEnablementSetRequest")); (* experimental_feature_enablement_set_request *)
  ("ExperimentalFeatureListRequest", lazy (make_py_codec "ExperimentalFeatureListRequest")); (* experimental_feature_list_request *)
  ("ExternalAgentConfigDetectRequest", lazy (make_py_codec "ExternalAgentConfigDetectRequest")); (* external_agent_config_detect_request *)
  ("ExternalAgentConfigImportCompletedServerNotification", lazy (make_py_codec "ExternalAgentConfigImportCompletedServerNotification")); (* external_agent_config_import_completed_server_notification *)
  ("ExternalAgentConfigImportProgressServerNotification", lazy (make_py_codec "ExternalAgentConfigImportProgressServerNotification")); (* external_agent_config_import_progress_server_notification *)
  ("ExternalAgentConfigImportReadHistoriesRequest", lazy (make_py_codec "ExternalAgentConfigImportReadHistoriesRequest")); (* external_agent_config_import_read_histories_request *)
  ("ExternalAgentConfigImportRecordHistoryRequest", lazy (make_py_codec "ExternalAgentConfigImportRecordHistoryRequest")); (* external_agent_config_import_record_history_request *)
]

let batch_py_base_model_1 : (string * record_codec Lazy.t) list = [
  ("ExternalAgentConfigImportRequest", lazy (make_py_codec "ExternalAgentConfigImportRequest")); (* external_agent_config_import_request *)
  ("ExternalSandboxSandboxPolicy", lazy (make_py_codec "ExternalSandboxSandboxPolicy")); (* external_sandbox_sandbox_policy *)
  ("ExternallyConfiguredGatewayAuth", lazy (make_py_codec "ExternallyConfiguredGatewayAuth")); (* externally_configured_gateway_auth *)
  ("FailedThreadPredictionResult", lazy (make_py_codec "FailedThreadPredictionResult")); (* failed_thread_prediction_result *)
  ("FeedbackSaveRequest", lazy (make_py_codec "FeedbackSaveRequest")); (* feedback_save_request *)
  ("FeedbackUploadRequest", lazy (make_py_codec "FeedbackUploadRequest")); (* feedback_upload_request *)
  ("FileChangeThreadItem", lazy (make_py_codec "FileChangeThreadItem")); (* file_change_thread_item *)
  ("FileEditsThreadTurnMetadataRecord", lazy (make_py_codec "FileEditsThreadTurnMetadataRecord")); (* file_edits_thread_turn_metadata_record *)
  ("FileIdContentItem", lazy (make_py_codec "FileIdContentItem")); (* file_id_content_item *)
  ("FileIdContentItem1", lazy (make_py_codec "FileIdContentItem1")); (* file_id_content_item1 *)
  ("FileIdFunctionCallOutputContentItem", lazy (make_py_codec "FileIdFunctionCallOutputContentItem")); (* file_id_function_call_output_content_item *)
  ("FileIdFunctionCallOutputContentItem1", lazy (make_py_codec "FileIdFunctionCallOutputContentItem1")); (* file_id_function_call_output_content_item1 *)
  ("FileIdThreadItem", lazy (make_py_codec "FileIdThreadItem")); (* file_id_thread_item *)
  ("FileIdUserInput", lazy (make_py_codec "FileIdUserInput")); (* file_id_user_input *)
  ("FileIdUserInput1", lazy (make_py_codec "FileIdUserInput1")); (* file_id_user_input1 *)
  ("FileSystemSpecialPath1", lazy (make_py_codec "FileSystemSpecialPath1")); (* file_system_special_path1 *)
  ("FindInPageResponsesApiWebSearchAction", lazy (make_py_codec "FindInPageResponsesApiWebSearchAction")); (* find_in_page_responses_api_web_search_action *)
  ("FindInPageWebSearchAction", lazy (make_py_codec "FindInPageWebSearchAction")); (* find_in_page_web_search_action *)
  ("FrameThreadRealtimeItem", lazy (make_py_codec "FrameThreadRealtimeItem")); (* frame_thread_realtime_item *)
  ("FsChangedServerNotification", lazy (make_py_codec "FsChangedServerNotification")); (* fs_changed_server_notification *)
  ("FsCopyRequest", lazy (make_py_codec "FsCopyRequest")); (* fs_copy_request *)
  ("FsCreateDirectoryRequest", lazy (make_py_codec "FsCreateDirectoryRequest")); (* fs_create_directory_request *)
  ("FsGetMetadataRequest", lazy (make_py_codec "FsGetMetadataRequest")); (* fs_get_metadata_request *)
  ("FsReadDirectoryRequest", lazy (make_py_codec "FsReadDirectoryRequest")); (* fs_read_directory_request *)
  ("FsReadFileRequest", lazy (make_py_codec "FsReadFileRequest")); (* fs_read_file_request *)
  ("FsRemoveRequest", lazy (make_py_codec "FsRemoveRequest")); (* fs_remove_request *)
  ("FsUnwatchRequest", lazy (make_py_codec "FsUnwatchRequest")); (* fs_unwatch_request *)
  ("FsWatchRequest", lazy (make_py_codec "FsWatchRequest")); (* fs_watch_request *)
  ("FsWriteFileRequest", lazy (make_py_codec "FsWriteFileRequest")); (* fs_write_file_request *)
  ("FunctionCallOutputResponseItem", lazy (make_py_codec "FunctionCallOutputResponseItem")); (* function_call_output_response_item *)
  ("FunctionCallOutputThreadItem", lazy (make_py_codec "FunctionCallOutputThreadItem")); (* function_call_output_thread_item *)
  ("FunctionCallResponseItem", lazy (make_py_codec "FunctionCallResponseItem")); (* function_call_response_item *)
  ("FunctionDynamicToolNamespaceTool", lazy (make_py_codec "FunctionDynamicToolNamespaceTool")); (* function_dynamic_tool_namespace_tool *)
  ("FunctionDynamicToolSpec", lazy (make_py_codec "FunctionDynamicToolSpec")); (* function_dynamic_tool_spec *)
  ("FuzzyFileSearchRequest", lazy (make_py_codec "FuzzyFileSearchRequest")); (* fuzzy_file_search_request *)
  ("FuzzyFileSearchSessionCompletedServerNotification", lazy (make_py_codec "FuzzyFileSearchSessionCompletedServerNotification")); (* fuzzy_file_search_session_completed_server_notification *)
  ("FuzzyFileSearchSessionUpdatedServerNotification", lazy (make_py_codec "FuzzyFileSearchSessionUpdatedServerNotification")); (* fuzzy_file_search_session_updated_server_notification *)
  ("GcpAccount", lazy (make_py_codec "GcpAccount")); (* gcp_account *)
  ("GcpProviderSettings", lazy (make_py_codec "GcpProviderSettings")); (* gcp_provider_settings *)
  ("GcpProviderSettingsPatch", lazy (make_py_codec "GcpProviderSettingsPatch")); (* gcp_provider_settings_patch *)
  ("GeneratedImageThreadTurnMetadataRecord", lazy (make_py_codec "GeneratedImageThreadTurnMetadataRecord")); (* generated_image_thread_turn_metadata_record *)
  ("GitPluginSource", lazy (make_py_codec "GitPluginSource")); (* git_plugin_source *)
  ("GlobPatternFileSystemPath", lazy (make_py_codec "GlobPatternFileSystemPath")); (* glob_pattern_file_system_path *)
  ("Granular", lazy (make_py_codec "Granular")); (* granular *)
  ("GranularAskForApproval", lazy (make_py_codec "GranularAskForApproval")); (* granular_ask_for_approval *)
  ("GuardianWarningServerNotification", lazy (make_py_codec "GuardianWarningServerNotification")); (* guardian_warning_server_notification *)
  ("HideAgentMessageDisplay", lazy (make_py_codec "HideAgentMessageDisplay")); (* hide_agent_message_display *)
  ("HookCompletedServerNotification", lazy (make_py_codec "HookCompletedServerNotification")); (* hook_completed_server_notification *)
  ("HookMetadata1", lazy (make_py_codec "HookMetadata1")); (* hook_metadata1 *)
  ("HookMetadata2", lazy (make_py_codec "HookMetadata2")); (* hook_metadata2 *)
  ("HookPromptThreadItem", lazy (make_py_codec "HookPromptThreadItem")); (* hook_prompt_thread_item *)
  ("HookStartedServerNotification", lazy (make_py_codec "HookStartedServerNotification")); (* hook_started_server_notification *)
  ("HooksListRequest", lazy (make_py_codec "HooksListRequest")); (* hooks_list_request *)
  ("HourlyScheduledTaskSchedule", lazy (make_py_codec "HourlyScheduledTaskSchedule")); (* hourly_scheduled_task_schedule *)
  ("HttpConnectionFailed", lazy (make_py_codec "HttpConnectionFailed")); (* http_connection_failed *)
  ("HttpConnectionFailedCodexErrorInfo", lazy (make_py_codec "HttpConnectionFailedCodexErrorInfo")); (* http_connection_failed_codex_error_info *)
  ("IdleThreadStatus", lazy (make_py_codec "IdleThreadStatus")); (* idle_thread_status *)
  ("ImageGenerationCallResponseItem", lazy (make_py_codec "ImageGenerationCallResponseItem")); (* image_generation_call_response_item *)
  ("ImageUserInput", lazy (make_py_codec "ImageUserInput")); (* image_user_input *)
  ("ImageViewThreadItem", lazy (make_py_codec "ImageViewThreadItem")); (* image_view_thread_item *)
  ("InitializeRequest", lazy (make_py_codec "InitializeRequest")); (* initialize_request *)
  ("InlineMarkdownThreadRealtimeBemItemPresentation", lazy (make_py_codec "InlineMarkdownThreadRealtimeBemItemPresentation")); (* inline_markdown_thread_realtime_bem_item_presentation *)
  ("InlineVisualizationThreadRealtimeBemItemPresentation", lazy (make_py_codec "InlineVisualizationThreadRealtimeBemItemPresentation")); (* inline_visualization_thread_realtime_bem_item_presentation *)
  ("InputAudioContentItem", lazy (make_py_codec "InputAudioContentItem")); (* input_audio_content_item *)
  ("InputAudioDynamicToolCallOutputContentItem", lazy (make_py_codec "InputAudioDynamicToolCallOutputContentItem")); (* input_audio_dynamic_tool_call_output_content_item *)
  ("InputAudioFunctionCallOutputContentItem", lazy (make_py_codec "InputAudioFunctionCallOutputContentItem")); (* input_audio_function_call_output_content_item *)
  ("InputImageContentItem", lazy (make_py_codec "InputImageContentItem")); (* input_image_content_item *)
  ("InputImageDynamicToolCallOutputContentItem", lazy (make_py_codec "InputImageDynamicToolCallOutputContentItem")); (* input_image_dynamic_tool_call_output_content_item *)
  ("InputImageFunctionCallOutputContentItem", lazy (make_py_codec "InputImageFunctionCallOutputContentItem")); (* input_image_function_call_output_content_item *)
  ("InputTextAgentMessageInputContent", lazy (make_py_codec "InputTextAgentMessageInputContent")); (* input_text_agent_message_input_content *)
  ("InputTextContentItem", lazy (make_py_codec "InputTextContentItem")); (* input_text_content_item *)
  ("InputTextDynamicToolCallOutputContentItem", lazy (make_py_codec "InputTextDynamicToolCallOutputContentItem")); (* input_text_dynamic_tool_call_output_content_item *)
  ("InputTextFunctionCallOutputContentItem", lazy (make_py_codec "InputTextFunctionCallOutputContentItem")); (* input_text_function_call_output_content_item *)
  ("ItemAgentMessageDeltaServerNotification", lazy (make_py_codec "ItemAgentMessageDeltaServerNotification")); (* item_agent_message_delta_server_notification *)
  ("ItemAutoApprovalReviewCompletedServerNotification", lazy (make_py_codec "ItemAutoApprovalReviewCompletedServerNotification")); (* item_auto_approval_review_completed_server_notification *)
  ("ItemAutoApprovalReviewStartedServerNotification", lazy (make_py_codec "ItemAutoApprovalReviewStartedServerNotification")); (* item_auto_approval_review_started_server_notification *)
  ("ItemCommandExecutionOutputDeltaServerNotification", lazy (make_py_codec "ItemCommandExecutionOutputDeltaServerNotification")); (* item_command_execution_output_delta_server_notification *)
  ("ItemCommandExecutionTerminalInteractionServerNotification", lazy (make_py_codec "ItemCommandExecutionTerminalInteractionServerNotification")); (* item_command_execution_terminal_interaction_server_notification *)
  ("ItemCompletedServerNotification", lazy (make_py_codec "ItemCompletedServerNotification")); (* item_completed_server_notification *)
  ("ItemFileChangeOutputDeltaServerNotification", lazy (make_py_codec "ItemFileChangeOutputDeltaServerNotification")); (* item_file_change_output_delta_server_notification *)
  ("ItemFileChangePatchUpdatedServerNotification", lazy (make_py_codec "ItemFileChangePatchUpdatedServerNotification")); (* item_file_change_patch_updated_server_notification *)
  ("ItemMcpToolCallProgressServerNotification", lazy (make_py_codec "ItemMcpToolCallProgressServerNotification")); (* item_mcp_tool_call_progress_server_notification *)
  ("ItemPlanDeltaServerNotification", lazy (make_py_codec "ItemPlanDeltaServerNotification")); (* item_plan_delta_server_notification *)
  ("ItemReasoningSummaryPartAddedServerNotification", lazy (make_py_codec "ItemReasoningSummaryPartAddedServerNotification")); (* item_reasoning_summary_part_added_server_notification *)
  ("ItemReasoningSummaryTextDeltaServerNotification", lazy (make_py_codec "ItemReasoningSummaryTextDeltaServerNotification")); (* item_reasoning_summary_text_delta_server_notification *)
  ("ItemReasoningTextDeltaServerNotification", lazy (make_py_codec "ItemReasoningTextDeltaServerNotification")); (* item_reasoning_text_delta_server_notification *)
  ("ItemStartedServerNotification", lazy (make_py_codec "ItemStartedServerNotification")); (* item_started_server_notification *)
  ("ItemThreadItemsListAnchor", lazy (make_py_codec "ItemThreadItemsListAnchor")); (* item_thread_items_list_anchor *)
  ("ItemThreadTimelineEntry", lazy (make_py_codec "ItemThreadTimelineEntry")); (* item_thread_timeline_entry *)
  ("KindBlockReason", lazy (make_py_codec "KindBlockReason")); (* kind_block_reason *)
  ("KindFileSystemSpecialPath", lazy (make_py_codec "KindFileSystemSpecialPath")); (* kind_file_system_special_path *)
  ("LegacyManagedConfigTomlFromFileConfigLayerSource", lazy (make_py_codec "LegacyManagedConfigTomlFromFileConfigLayerSource")); (* legacy_managed_config_toml_from_file_config_layer_source *)
  ("LegacyManagedConfigTomlFromMdmConfigLayerSource", lazy (make_py_codec "LegacyManagedConfigTomlFromMdmConfigLayerSource")); (* legacy_managed_config_toml_from_mdm_config_layer_source *)
  ("LifecycleThreadTurnAgentActivity", lazy (make_py_codec "LifecycleThreadTurnAgentActivity")); (* lifecycle_thread_turn_agent_activity *)
  ("ListFilesCommandAction", lazy (make_py_codec "ListFilesCommandAction")); (* list_files_command_action *)
  ("LocalAudioUserInput", lazy (make_py_codec "LocalAudioUserInput")); (* local_audio_user_input *)
  ("LocalImageUserInput", lazy (make_py_codec "LocalImageUserInput")); (* local_image_user_input *)
  ("LocalPluginSource", lazy (make_py_codec "LocalPluginSource")); (* local_plugin_source *)
  ("LocalShellCallResponseItem", lazy (make_py_codec "LocalShellCallResponseItem")); (* local_shell_call_response_item *)
  ("MarketplaceAddRequest", lazy (make_py_codec "MarketplaceAddRequest")); (* marketplace_add_request *)
  ("MarketplaceRemoveRequest", lazy (make_py_codec "MarketplaceRemoveRequest")); (* marketplace_remove_request *)
  ("MarketplaceUpgradeRequest", lazy (make_py_codec "MarketplaceUpgradeRequest")); (* marketplace_upgrade_request *)
  ("McpServerEventStreamNotificationServerNotification", lazy (make_py_codec "McpServerEventStreamNotificationServerNotification")); (* mcp_server_event_stream_notification_server_notification *)
  ("McpServerOauthLoginCompletedServerNotification", lazy (make_py_codec "McpServerOauthLoginCompletedServerNotification")); (* mcp_server_oauth_login_completed_server_notification *)
  ("McpServerOauthLoginRequest", lazy (make_py_codec "McpServerOauthLoginRequest")); (* mcp_server_oauth_login_request *)
  ("McpServerResourceReadRequest", lazy (make_py_codec "McpServerResourceReadRequest")); (* mcp_server_resource_read_request *)
  ("McpServerStartupStatusUpdatedServerNotification", lazy (make_py_codec "McpServerStartupStatusUpdatedServerNotification")); (* mcp_server_startup_status_updated_server_notification *)
  ("McpServerStatusListRequest", lazy (make_py_codec "McpServerStatusListRequest")); (* mcp_server_status_list_request *)
  ("McpServerToolCallRequest", lazy (make_py_codec "McpServerToolCallRequest")); (* mcp_server_tool_call_request *)
  ("McpToolCallGuardianApprovalReviewAction", lazy (make_py_codec "McpToolCallGuardianApprovalReviewAction")); (* mcp_tool_call_guardian_approval_review_action *)
  ("McpToolCallThreadItem", lazy (make_py_codec "McpToolCallThreadItem")); (* mcp_tool_call_thread_item *)
  ("McpToolCallThreadTurnMetadataRecord", lazy (make_py_codec "McpToolCallThreadTurnMetadataRecord")); (* mcp_tool_call_thread_turn_metadata_record *)
  ("McpToolConfiguredHookHandler", lazy (make_py_codec "McpToolConfiguredHookHandler")); (* mcp_tool_configured_hook_handler *)
  ("MdmConfigLayerSource", lazy (make_py_codec "MdmConfigLayerSource")); (* mdm_config_layer_source *)
  ("MentionUserInput", lazy (make_py_codec "MentionUserInput")); (* mention_user_input *)
  ("MessageResponseItem", lazy (make_py_codec "MessageResponseItem")); (* message_response_item *)
  ("MinimalFileSystemSpecialPath", lazy (make_py_codec "MinimalFileSystemSpecialPath")); (* minimal_file_system_special_path *)
  ("ModelListRequest", lazy (make_py_codec "ModelListRequest")); (* model_list_request *)
  ("ModelProviderAuthRecoveryCompletedServerNotification", lazy (make_py_codec "ModelProviderAuthRecoveryCompletedServerNotification")); (* model_provider_auth_recovery_completed_server_notification *)
  ("ModelProviderAuthRecoveryStartedServerNotification", lazy (make_py_codec "ModelProviderAuthRecoveryStartedServerNotification")); (* model_provider_auth_recovery_started_server_notification *)
  ("ModelProviderCapabilitiesReadRequest", lazy (make_py_codec "ModelProviderCapabilitiesReadRequest")); (* model_provider_capabilities_read_request *)
  ("ModelProviderConfigWriteRequest", lazy (make_py_codec "ModelProviderConfigWriteRequest")); (* model_provider_config_write_request *)
  ("ModelProviderDefaultSetRequest", lazy (make_py_codec "ModelProviderDefaultSetRequest")); (* model_provider_default_set_request *)
  ("ModelProviderListRequest", lazy (make_py_codec "ModelProviderListRequest")); (* model_provider_list_request *)
  ("ModelProviderMismatchModelProviderError", lazy (make_py_codec "ModelProviderMismatchModelProviderError")); (* model_provider_mismatch_model_provider_error *)
  ("ModelProviderNotConfiguredModelProviderError", lazy (make_py_codec "ModelProviderNotConfiguredModelProviderError")); (* model_provider_not_configured_model_provider_error *)
  ("ModelProviderPolicyConflictModelProviderError", lazy (make_py_codec "ModelProviderPolicyConflictModelProviderError")); (* model_provider_policy_conflict_model_provider_error *)
  ("ModelReroutedServerNotification", lazy (make_py_codec "ModelReroutedServerNotification")); (* model_rerouted_server_notification *)
]

let batch_py_base_model_2 : (string * record_codec Lazy.t) list = [
  ("ModelSafetyBufferingUpdatedServerNotification", lazy (make_py_codec "ModelSafetyBufferingUpdatedServerNotification")); (* model_safety_buffering_updated_server_notification *)
  ("ModelVerificationServerNotification", lazy (make_py_codec "ModelVerificationServerNotification")); (* model_verification_server_notification *)
  ("NamespaceDynamicToolSpec", lazy (make_py_codec "NamespaceDynamicToolSpec")); (* namespace_dynamic_tool_spec *)
  ("NetworkAccessGuardianApprovalReviewAction", lazy (make_py_codec "NetworkAccessGuardianApprovalReviewAction")); (* network_access_guardian_approval_review_action *)
  ("NoneGatewayAuth", lazy (make_py_codec "NoneGatewayAuth")); (* none_gateway_auth *)
  ("NotLoadedThreadStatus", lazy (make_py_codec "NotLoadedThreadStatus")); (* not_loaded_thread_status *)
  ("NpmPluginSource", lazy (make_py_codec "NpmPluginSource")); (* npm_plugin_source *)
  ("OpenPageResponsesApiWebSearchAction", lazy (make_py_codec "OpenPageResponsesApiWebSearchAction")); (* open_page_responses_api_web_search_action *)
  ("OpenPageWebSearchAction", lazy (make_py_codec "OpenPageWebSearchAction")); (* open_page_web_search_action *)
  ("OpenaiProviderSettings", lazy (make_py_codec "OpenaiProviderSettings")); (* openai_provider_settings *)
  ("OtherResponseItem", lazy (make_py_codec "OtherResponseItem")); (* other_response_item *)
  ("OtherResponsesApiWebSearchAction", lazy (make_py_codec "OtherResponsesApiWebSearchAction")); (* other_responses_api_web_search_action *)
  ("OtherSubAgentSource", lazy (make_py_codec "OtherSubAgentSource")); (* other_sub_agent_source *)
  ("OtherWebSearchAction", lazy (make_py_codec "OtherWebSearchAction")); (* other_web_search_action *)
  ("OtlpGrpc", lazy (make_py_codec "OtlpGrpc")); (* otlp_grpc *)
  ("OtlpGrpcOtelExporter", lazy (make_py_codec "OtlpGrpcOtelExporter")); (* otlp_grpc_otel_exporter *)
  ("OtlpHttp", lazy (make_py_codec "OtlpHttp")); (* otlp_http *)
  ("OtlpHttpOtelExporter", lazy (make_py_codec "OtlpHttpOtelExporter")); (* otlp_http_otel_exporter *)
  ("OutputTextContentItem", lazy (make_py_codec "OutputTextContentItem")); (* output_text_content_item *)
  ("PackagedDefaultsConfigLayerSource", lazy (make_py_codec "PackagedDefaultsConfigLayerSource")); (* packaged_defaults_config_layer_source *)
  ("PageThreadTurnToolCard", lazy (make_py_codec "PageThreadTurnToolCard")); (* page_thread_turn_tool_card *)
  ("ParticipantThreadTurnAgentActivity", lazy (make_py_codec "ParticipantThreadTurnAgentActivity")); (* participant_thread_turn_agent_activity *)
  ("PathFileSystemPath", lazy (make_py_codec "PathFileSystemPath")); (* path_file_system_path *)
  ("PermissionProfileListRequest", lazy (make_py_codec "PermissionProfileListRequest")); (* permission_profile_list_request *)
  ("PlanThreadItem", lazy (make_py_codec "PlanThreadItem")); (* plan_thread_item *)
  ("PluginInstallRequest", lazy (make_py_codec "PluginInstallRequest")); (* plugin_install_request *)
  ("PluginInstalledRequest", lazy (make_py_codec "PluginInstalledRequest")); (* plugin_installed_request *)
  ("PluginListRequest", lazy (make_py_codec "PluginListRequest")); (* plugin_list_request *)
  ("PluginReadRequest", lazy (make_py_codec "PluginReadRequest")); (* plugin_read_request *)
  ("PluginReconcileRequest", lazy (make_py_codec "PluginReconcileRequest")); (* plugin_reconcile_request *)
  ("PluginShareCheckoutRequest", lazy (make_py_codec "PluginShareCheckoutRequest")); (* plugin_share_checkout_request *)
  ("PluginShareDeleteRequest", lazy (make_py_codec "PluginShareDeleteRequest")); (* plugin_share_delete_request *)
  ("PluginShareListRequest", lazy (make_py_codec "PluginShareListRequest")); (* plugin_share_list_request *)
  ("PluginShareSaveRequest", lazy (make_py_codec "PluginShareSaveRequest")); (* plugin_share_save_request *)
  ("PluginShareUpdateTargetsRequest", lazy (make_py_codec "PluginShareUpdateTargetsRequest")); (* plugin_share_update_targets_request *)
  ("PluginSkillReadRequest", lazy (make_py_codec "PluginSkillReadRequest")); (* plugin_skill_read_request *)
  ("PluginUninstallRequest", lazy (make_py_codec "PluginUninstallRequest")); (* plugin_uninstall_request *)
  ("ProcessExitedServerNotification", lazy (make_py_codec "ProcessExitedServerNotification")); (* process_exited_server_notification *)
  ("ProcessOutputDeltaServerNotification", lazy (make_py_codec "ProcessOutputDeltaServerNotification")); (* process_output_delta_server_notification *)
  ("ProjectChangedServerNotification", lazy (make_py_codec "ProjectChangedServerNotification")); (* project_changed_server_notification *)
  ("ProjectConfigLayerSource", lazy (make_py_codec "ProjectConfigLayerSource")); (* project_config_layer_source *)
  ("PromptConfiguredHookHandler", lazy (make_py_codec "PromptConfiguredHookHandler")); (* prompt_configured_hook_handler *)
  ("PromptHookMetadata", lazy (make_py_codec "PromptHookMetadata")); (* prompt_hook_metadata *)
  ("ReadCommandAction", lazy (make_py_codec "ReadCommandAction")); (* read_command_action *)
  ("ReadOnlySandboxPolicy", lazy (make_py_codec "ReadOnlySandboxPolicy")); (* read_only_sandbox_policy *)
  ("ReadThreadReadStateOperation", lazy (make_py_codec "ReadThreadReadStateOperation")); (* read_thread_read_state_operation *)
  ("RealtimeSessionClosedThreadRealtimeItem", lazy (make_py_codec "RealtimeSessionClosedThreadRealtimeItem")); (* realtime_session_closed_thread_realtime_item *)
  ("RealtimeSessionStartedThreadRealtimeItem", lazy (make_py_codec "RealtimeSessionStartedThreadRealtimeItem")); (* realtime_session_started_thread_realtime_item *)
  ("RealtimeThreadTimelineEntry", lazy (make_py_codec "RealtimeThreadTimelineEntry")); (* realtime_thread_timeline_entry *)
  ("ReasoningResponseItem", lazy (make_py_codec "ReasoningResponseItem")); (* reasoning_response_item *)
  ("ReasoningTextReasoningItemContent", lazy (make_py_codec "ReasoningTextReasoningItemContent")); (* reasoning_text_reasoning_item_content *)
  ("ReasoningThreadItem", lazy (make_py_codec "ReasoningThreadItem")); (* reasoning_thread_item *)
  ("ReasoningThreadTurnMetadataRecord", lazy (make_py_codec "ReasoningThreadTurnMetadataRecord")); (* reasoning_thread_turn_metadata_record *)
  ("RemoteControlStatusChangedServerNotification", lazy (make_py_codec "RemoteControlStatusChangedServerNotification")); (* remote_control_status_changed_server_notification *)
  ("RemotePluginSource", lazy (make_py_codec "RemotePluginSource")); (* remote_plugin_source *)
  ("RequestPermissionsGuardianApprovalReviewAction", lazy (make_py_codec "RequestPermissionsGuardianApprovalReviewAction")); (* request_permissions_guardian_approval_review_action *)
  ("ResourceContent1", lazy (make_py_codec "ResourceContent1")); (* resource_content1 *)
  ("ResourceContent2", lazy (make_py_codec "ResourceContent2")); (* resource_content2 *)
  ("ResponseStreamConnectionFailed", lazy (make_py_codec "ResponseStreamConnectionFailed")); (* response_stream_connection_failed *)
  ("ResponseStreamConnectionFailedCodexErrorInfo", lazy (make_py_codec "ResponseStreamConnectionFailedCodexErrorInfo")); (* response_stream_connection_failed_codex_error_info *)
  ("ResponseStreamDisconnected", lazy (make_py_codec "ResponseStreamDisconnected")); (* response_stream_disconnected *)
  ("ResponseStreamDisconnectedCodexErrorInfo", lazy (make_py_codec "ResponseStreamDisconnectedCodexErrorInfo")); (* response_stream_disconnected_codex_error_info *)
  ("ResponseTooManyFailedAttempts", lazy (make_py_codec "ResponseTooManyFailedAttempts")); (* response_too_many_failed_attempts *)
  ("ResponseTooManyFailedAttemptsCodexErrorInfo", lazy (make_py_codec "ResponseTooManyFailedAttemptsCodexErrorInfo")); (* response_too_many_failed_attempts_codex_error_info *)
  ("ResultThreadItem", lazy (make_py_codec "ResultThreadItem")); (* result_thread_item *)
  ("ReviewStartRequest", lazy (make_py_codec "ReviewStartRequest")); (* review_start_request *)
  ("RootFileSystemSpecialPath", lazy (make_py_codec "RootFileSystemSpecialPath")); (* root_file_system_special_path *)
  ("SearchCommandAction", lazy (make_py_codec "SearchCommandAction")); (* search_command_action *)
  ("SearchResponsesApiWebSearchAction", lazy (make_py_codec "SearchResponsesApiWebSearchAction")); (* search_responses_api_web_search_action *)
  ("SearchWebSearchAction", lazy (make_py_codec "SearchWebSearchAction")); (* search_web_search_action *)
  ("ServerRequestResolvedServerNotification", lazy (make_py_codec "ServerRequestResolvedServerNotification")); (* server_request_resolved_server_notification *)
  ("SessionFlagsConfigLayerSource", lazy (make_py_codec "SessionFlagsConfigLayerSource")); (* session_flags_config_layer_source *)
  ("SessionInputSavedThreadRealtimeItem", lazy (make_py_codec "SessionInputSavedThreadRealtimeItem")); (* session_input_saved_thread_realtime_item *)
  ("ShowAgentMessageDisplay", lazy (make_py_codec "ShowAgentMessageDisplay")); (* show_agent_message_display *)
  ("SiteScheduleThreadTurnToolCard", lazy (make_py_codec "SiteScheduleThreadTurnToolCard")); (* site_schedule_thread_turn_tool_card *)
  ("SiteThreadTurnToolCard", lazy (make_py_codec "SiteThreadTurnToolCard")); (* site_thread_turn_tool_card *)
  ("SkillUserInput", lazy (make_py_codec "SkillUserInput")); (* skill_user_input *)
  ("SkillsChangedServerNotification", lazy (make_py_codec "SkillsChangedServerNotification")); (* skills_changed_server_notification *)
  ("SkillsConfigWriteRequest", lazy (make_py_codec "SkillsConfigWriteRequest")); (* skills_config_write_request *)
  ("SkillsExtraRootsSetRequest", lazy (make_py_codec "SkillsExtraRootsSetRequest")); (* skills_extra_roots_set_request *)
  ("SkillsListRequest", lazy (make_py_codec "SkillsListRequest")); (* skills_list_request *)
  ("SlashTmpFileSystemSpecialPath", lazy (make_py_codec "SlashTmpFileSystemSpecialPath")); (* slash_tmp_file_system_special_path *)
  ("SleepThreadItem", lazy (make_py_codec "SleepThreadItem")); (* sleep_thread_item *)
  ("SpecialFileSystemPath", lazy (make_py_codec "SpecialFileSystemPath")); (* special_file_system_path *)
  ("SteerInlineImageThreadTurnMetadataRecord", lazy (make_py_codec "SteerInlineImageThreadTurnMetadataRecord")); (* steer_inline_image_thread_turn_metadata_record *)
  ("SteerThreadTurnMetadataRecord", lazy (make_py_codec "SteerThreadTurnMetadataRecord")); (* steer_thread_turn_metadata_record *)
  ("SubAgentActivityThreadItem", lazy (make_py_codec "SubAgentActivityThreadItem")); (* sub_agent_activity_thread_item *)
  ("SubAgentSessionSource", lazy (make_py_codec "SubAgentSessionSource")); (* sub_agent_session_source *)
  ("SummaryTextReasoningItemReasoningSummary", lazy (make_py_codec "SummaryTextReasoningItemReasoningSummary")); (* summary_text_reasoning_item_reasoning_summary *)
  ("SystemConfigLayerSource", lazy (make_py_codec "SystemConfigLayerSource")); (* system_config_layer_source *)
  ("SystemErrorThreadStatus", lazy (make_py_codec "SystemErrorThreadStatus")); (* system_error_thread_status *)
  ("TextReasoningItemContent", lazy (make_py_codec "TextReasoningItemContent")); (* text_reasoning_item_content *)
  ("TextUserInput", lazy (make_py_codec "TextUserInput")); (* text_user_input *)
  ("ThreadApproveGuardianDeniedActionRequest", lazy (make_py_codec "ThreadApproveGuardianDeniedActionRequest")); (* thread_approve_guardian_denied_action_request *)
  ("ThreadArchiveRequest", lazy (make_py_codec "ThreadArchiveRequest")); (* thread_archive_request *)
  ("ThreadArchivedServerNotification", lazy (make_py_codec "ThreadArchivedServerNotification")); (* thread_archived_server_notification *)
  ("ThreadAttachmentAddRequest", lazy (make_py_codec "ThreadAttachmentAddRequest")); (* thread_attachment_add_request *)
  ("ThreadAttachmentListRequest", lazy (make_py_codec "ThreadAttachmentListRequest")); (* thread_attachment_list_request *)
  ("ThreadAttachmentOwnerListRequest", lazy (make_py_codec "ThreadAttachmentOwnerListRequest")); (* thread_attachment_owner_list_request *)
  ("ThreadAttachmentRemoveRequest", lazy (make_py_codec "ThreadAttachmentRemoveRequest")); (* thread_attachment_remove_request *)
  ("ThreadAttachmentUpdatedServerNotification", lazy (make_py_codec "ThreadAttachmentUpdatedServerNotification")); (* thread_attachment_updated_server_notification *)
  ("ThreadClosedServerNotification", lazy (make_py_codec "ThreadClosedServerNotification")); (* thread_closed_server_notification *)
  ("ThreadCompactStartRequest", lazy (make_py_codec "ThreadCompactStartRequest")); (* thread_compact_start_request *)
  ("ThreadCompactedServerNotification", lazy (make_py_codec "ThreadCompactedServerNotification")); (* thread_compacted_server_notification *)
  ("ThreadDeleteRequest", lazy (make_py_codec "ThreadDeleteRequest")); (* thread_delete_request *)
  ("ThreadDeletedServerNotification", lazy (make_py_codec "ThreadDeletedServerNotification")); (* thread_deleted_server_notification *)
  ("ThreadEnvironmentConnectedServerNotification", lazy (make_py_codec "ThreadEnvironmentConnectedServerNotification")); (* thread_environment_connected_server_notification *)
  ("ThreadEnvironmentDisconnectedServerNotification", lazy (make_py_codec "ThreadEnvironmentDisconnectedServerNotification")); (* thread_environment_disconnected_server_notification *)
  ("ThreadForkRequest", lazy (make_py_codec "ThreadForkRequest")); (* thread_fork_request *)
  ("ThreadGoalClearRequest", lazy (make_py_codec "ThreadGoalClearRequest")); (* thread_goal_clear_request *)
  ("ThreadGoalClearedServerNotification", lazy (make_py_codec "ThreadGoalClearedServerNotification")); (* thread_goal_cleared_server_notification *)
  ("ThreadGoalGetRequest", lazy (make_py_codec "ThreadGoalGetRequest")); (* thread_goal_get_request *)
  ("ThreadGoalSetRequest", lazy (make_py_codec "ThreadGoalSetRequest")); (* thread_goal_set_request *)
  ("ThreadGoalUpdatedServerNotification", lazy (make_py_codec "ThreadGoalUpdatedServerNotification")); (* thread_goal_updated_server_notification *)
  ("ThreadInjectItemsRequest", lazy (make_py_codec "ThreadInjectItemsRequest")); (* thread_inject_items_request *)
  ("ThreadItemsListRequest", lazy (make_py_codec "ThreadItemsListRequest")); (* thread_items_list_request *)
  ("ThreadListRequest", lazy (make_py_codec "ThreadListRequest")); (* thread_list_request *)
  ("ThreadLoadedListRequest", lazy (make_py_codec "ThreadLoadedListRequest")); (* thread_loaded_list_request *)
  ("ThreadMetadataUpdateRequest", lazy (make_py_codec "ThreadMetadataUpdateRequest")); (* thread_metadata_update_request *)
  ("ThreadNameSetRequest", lazy (make_py_codec "ThreadNameSetRequest")); (* thread_name_set_request *)
  ("ThreadNameUpdatedServerNotification", lazy (make_py_codec "ThreadNameUpdatedServerNotification")); (* thread_name_updated_server_notification *)
  ("ThreadPredictionUpdatedServerNotification", lazy (make_py_codec "ThreadPredictionUpdatedServerNotification")); (* thread_prediction_updated_server_notification *)
  ("ThreadProjectUpdatedServerNotification", lazy (make_py_codec "ThreadProjectUpdatedServerNotification")); (* thread_project_updated_server_notification *)
  ("ThreadQueueChangedServerNotification", lazy (make_py_codec "ThreadQueueChangedServerNotification")); (* thread_queue_changed_server_notification *)
  ("ThreadReadRequest", lazy (make_py_codec "ThreadReadRequest")); (* thread_read_request *)
  ("ThreadReadStateChangedServerNotification", lazy (make_py_codec "ThreadReadStateChangedServerNotification")); (* thread_read_state_changed_server_notification *)
  ("ThreadRealtimeClosedServerNotification", lazy (make_py_codec "ThreadRealtimeClosedServerNotification")); (* thread_realtime_closed_server_notification *)
  ("ThreadRealtimeErrorServerNotification", lazy (make_py_codec "ThreadRealtimeErrorServerNotification")); (* thread_realtime_error_server_notification *)
]

let batch_py_base_model_3 : (string * record_codec Lazy.t) list = [
  ("ThreadRealtimeItemAddedServerNotification", lazy (make_py_codec "ThreadRealtimeItemAddedServerNotification")); (* thread_realtime_item_added_server_notification *)
  ("ThreadRealtimeItemCompletedServerNotification", lazy (make_py_codec "ThreadRealtimeItemCompletedServerNotification")); (* thread_realtime_item_completed_server_notification *)
  ("ThreadRealtimeItemStartedServerNotification", lazy (make_py_codec "ThreadRealtimeItemStartedServerNotification")); (* thread_realtime_item_started_server_notification *)
  ("ThreadRealtimeItemTranscriptDeltaServerNotification", lazy (make_py_codec "ThreadRealtimeItemTranscriptDeltaServerNotification")); (* thread_realtime_item_transcript_delta_server_notification *)
  ("ThreadRealtimeOutputAudioDeltaServerNotification", lazy (make_py_codec "ThreadRealtimeOutputAudioDeltaServerNotification")); (* thread_realtime_output_audio_delta_server_notification *)
  ("ThreadRealtimeSdpServerNotification", lazy (make_py_codec "ThreadRealtimeSdpServerNotification")); (* thread_realtime_sdp_server_notification *)
  ("ThreadRealtimeStartedServerNotification", lazy (make_py_codec "ThreadRealtimeStartedServerNotification")); (* thread_realtime_started_server_notification *)
  ("ThreadRealtimeTranscriptDeltaServerNotification", lazy (make_py_codec "ThreadRealtimeTranscriptDeltaServerNotification")); (* thread_realtime_transcript_delta_server_notification *)
  ("ThreadRealtimeTranscriptDoneServerNotification", lazy (make_py_codec "ThreadRealtimeTranscriptDoneServerNotification")); (* thread_realtime_transcript_done_server_notification *)
  ("ThreadResumeRequest", lazy (make_py_codec "ThreadResumeRequest")); (* thread_resume_request *)
  ("ThreadRevertRequest", lazy (make_py_codec "ThreadRevertRequest")); (* thread_revert_request *)
  ("ThreadRevertedServerNotification", lazy (make_py_codec "ThreadRevertedServerNotification")); (* thread_reverted_server_notification *)
  ("ThreadSampleTextDeltaServerNotification", lazy (make_py_codec "ThreadSampleTextDeltaServerNotification")); (* thread_sample_text_delta_server_notification *)
  ("ThreadSearchPartialServerNotification", lazy (make_py_codec "ThreadSearchPartialServerNotification")); (* thread_search_partial_server_notification *)
  ("ThreadSectionChangedServerNotification", lazy (make_py_codec "ThreadSectionChangedServerNotification")); (* thread_section_changed_server_notification *)
  ("ThreadSectionCreateRequest", lazy (make_py_codec "ThreadSectionCreateRequest")); (* thread_section_create_request *)
  ("ThreadSectionDeleteRequest", lazy (make_py_codec "ThreadSectionDeleteRequest")); (* thread_section_delete_request *)
  ("ThreadSectionListRequest", lazy (make_py_codec "ThreadSectionListRequest")); (* thread_section_list_request *)
  ("ThreadSectionMoveRequest", lazy (make_py_codec "ThreadSectionMoveRequest")); (* thread_section_move_request *)
  ("ThreadSectionUpdateRequest", lazy (make_py_codec "ThreadSectionUpdateRequest")); (* thread_section_update_request *)
  ("ThreadSettingsUpdatedServerNotification", lazy (make_py_codec "ThreadSettingsUpdatedServerNotification")); (* thread_settings_updated_server_notification *)
  ("ThreadShellCommandRequest", lazy (make_py_codec "ThreadShellCommandRequest")); (* thread_shell_command_request *)
  ("ThreadSpawn", lazy (make_py_codec "ThreadSpawn")); (* thread_spawn *)
  ("ThreadSpawnSubAgentSource", lazy (make_py_codec "ThreadSpawnSubAgentSource")); (* thread_spawn_sub_agent_source *)
  ("ThreadStartRequest", lazy (make_py_codec "ThreadStartRequest")); (* thread_start_request *)
  ("ThreadStartThreadUnreadPosition", lazy (make_py_codec "ThreadStartThreadUnreadPosition")); (* thread_start_thread_unread_position *)
  ("ThreadStartedServerNotification", lazy (make_py_codec "ThreadStartedServerNotification")); (* thread_started_server_notification *)
  ("ThreadStatusChangedServerNotification", lazy (make_py_codec "ThreadStatusChangedServerNotification")); (* thread_status_changed_server_notification *)
  ("ThreadTokenUsageUpdatedServerNotification", lazy (make_py_codec "ThreadTokenUsageUpdatedServerNotification")); (* thread_token_usage_updated_server_notification *)
  ("ThreadTurnsListRequest", lazy (make_py_codec "ThreadTurnsListRequest")); (* thread_turns_list_request *)
  ("ThreadUnarchiveRequest", lazy (make_py_codec "ThreadUnarchiveRequest")); (* thread_unarchive_request *)
  ("ThreadUnarchivedServerNotification", lazy (make_py_codec "ThreadUnarchivedServerNotification")); (* thread_unarchived_server_notification *)
  ("ThreadUnsubscribeRequest", lazy (make_py_codec "ThreadUnsubscribeRequest")); (* thread_unsubscribe_request *)
  ("TmpdirFileSystemSpecialPath", lazy (make_py_codec "TmpdirFileSystemSpecialPath")); (* tmpdir_file_system_special_path *)
  ("ToolCardThreadTurnMetadataRecord", lazy (make_py_codec "ToolCardThreadTurnMetadataRecord")); (* tool_card_thread_turn_metadata_record *)
  ("ToolSearchCallResponseItem", lazy (make_py_codec "ToolSearchCallResponseItem")); (* tool_search_call_response_item *)
  ("ToolSearchOutputResponseItem", lazy (make_py_codec "ToolSearchOutputResponseItem")); (* tool_search_output_response_item *)
  ("TranscriptSegmentThreadRealtimeItem", lazy (make_py_codec "TranscriptSegmentThreadRealtimeItem")); (* transcript_segment_thread_realtime_item *)
  ("TurnCompletedServerNotification", lazy (make_py_codec "TurnCompletedServerNotification")); (* turn_completed_server_notification *)
  ("TurnCompletedThreadTimelineEntry", lazy (make_py_codec "TurnCompletedThreadTimelineEntry")); (* turn_completed_thread_timeline_entry *)
  ("TurnDiffUpdatedServerNotification", lazy (make_py_codec "TurnDiffUpdatedServerNotification")); (* turn_diff_updated_server_notification *)
  ("TurnInputAcceptedThreadRealtimeItem", lazy (make_py_codec "TurnInputAcceptedThreadRealtimeItem")); (* turn_input_accepted_thread_realtime_item *)
  ("TurnInterruptRequest", lazy (make_py_codec "TurnInterruptRequest")); (* turn_interrupt_request *)
  ("TurnModerationMetadataServerNotification", lazy (make_py_codec "TurnModerationMetadataServerNotification")); (* turn_moderation_metadata_server_notification *)
  ("TurnPlanUpdatedServerNotification", lazy (make_py_codec "TurnPlanUpdatedServerNotification")); (* turn_plan_updated_server_notification *)
  ("TurnStartRequest", lazy (make_py_codec "TurnStartRequest")); (* turn_start_request *)
  ("TurnStartedServerNotification", lazy (make_py_codec "TurnStartedServerNotification")); (* turn_started_server_notification *)
  ("TurnStartedThreadTimelineEntry", lazy (make_py_codec "TurnStartedThreadTimelineEntry")); (* turn_started_thread_timeline_entry *)
  ("TurnSteerRequest", lazy (make_py_codec "TurnSteerRequest")); (* turn_steer_request *)
  ("TurnThreadUnreadPosition", lazy (make_py_codec "TurnThreadUnreadPosition")); (* turn_thread_unread_position *)
  ("UncommittedChangesReviewTarget", lazy (make_py_codec "UncommittedChangesReviewTarget")); (* uncommitted_changes_review_target *)
  ("UnknownCommandAction", lazy (make_py_codec "UnknownCommandAction")); (* unknown_command_action *)
  ("UnreadThreadReadStateOperation", lazy (make_py_codec "UnreadThreadReadStateOperation")); (* unread_thread_read_state_operation *)
  ("UpdatePatchChangeKind", lazy (make_py_codec "UpdatePatchChangeKind")); (* update_patch_change_kind *)
  ("UsageLimitExceededImageGenerationFailure", lazy (make_py_codec "UsageLimitExceededImageGenerationFailure")); (* usage_limit_exceeded_image_generation_failure *)
  ("UserConfigLayerSource", lazy (make_py_codec "UserConfigLayerSource")); (* user_config_layer_source *)
  ("UserMessageThreadItem", lazy (make_py_codec "UserMessageThreadItem")); (* user_message_thread_item *)
  ("WarningServerNotification", lazy (make_py_codec "WarningServerNotification")); (* warning_server_notification *)
  ("WebSearchCallResponseItem", lazy (make_py_codec "WebSearchCallResponseItem")); (* web_search_call_response_item *)
  ("WebSearchThreadItem", lazy (make_py_codec "WebSearchThreadItem")); (* web_search_thread_item *)
  ("WebSearchThreadTurnMetadataRecord", lazy (make_py_codec "WebSearchThreadTurnMetadataRecord")); (* web_search_thread_turn_metadata_record *)
  ("WebrtcThreadRealtimeStartTransport", lazy (make_py_codec "WebrtcThreadRealtimeStartTransport")); (* webrtc_thread_realtime_start_transport *)
  ("WebsocketThreadRealtimeStartTransport", lazy (make_py_codec "WebsocketThreadRealtimeStartTransport")); (* websocket_thread_realtime_start_transport *)
  ("WeekdaysScheduledTaskSchedule", lazy (make_py_codec "WeekdaysScheduledTaskSchedule")); (* weekdays_scheduled_task_schedule *)
  ("WeeklyScheduledTaskSchedule", lazy (make_py_codec "WeeklyScheduledTaskSchedule")); (* weekly_scheduled_task_schedule *)
  ("WellbeingPromptHelplineAnswerReplacement", lazy (make_py_codec "WellbeingPromptHelplineAnswerReplacement")); (* wellbeing_prompt_helpline_answer_replacement *)
  ("WholeItemThreadRealtimeBemItemPresentation", lazy (make_py_codec "WholeItemThreadRealtimeBemItemPresentation")); (* whole_item_thread_realtime_bem_item_presentation *)
  ("WindowsSandboxReadinessRequest", lazy (make_py_codec "WindowsSandboxReadinessRequest")); (* windows_sandbox_readiness_request *)
  ("WindowsSandboxSetupCompletedServerNotification", lazy (make_py_codec "WindowsSandboxSetupCompletedServerNotification")); (* windows_sandbox_setup_completed_server_notification *)
  ("WindowsSandboxSetupStartRequest", lazy (make_py_codec "WindowsSandboxSetupStartRequest")); (* windows_sandbox_setup_start_request *)
  ("WindowsWorldWritableWarningServerNotification", lazy (make_py_codec "WindowsWorldWritableWarningServerNotification")); (* windows_world_writable_warning_server_notification *)
  ("WorkspaceWriteSandboxPolicy", lazy (make_py_codec "WorkspaceWriteSandboxPolicy")); (* workspace_write_sandbox_policy *)
  ("WriteStdinGuardianApprovalReviewAction", lazy (make_py_codec "WriteStdinGuardianApprovalReviewAction")); (* write_stdin_guardian_approval_review_action *)
]

let batch_py_root_model_0 : (string * record_codec Lazy.t) list = [
  ("ExperimentalFeatureState1", lazy (make_py_codec "ExperimentalFeatureState1")); (* experimental_feature_state1 *)
  ("Indice", lazy (make_py_codec "Indice")); (* indice *)
  ("NullableGatewayOAuthLoginParams", lazy (make_py_codec "NullableGatewayOAuthLoginParams")); (* nullable_gateway_o_auth_login_params *)
  ("NullableGatewayOAuthReadParams", lazy (make_py_codec "NullableGatewayOAuthReadParams")); (* nullable_gateway_o_auth_read_params *)
  ("NullableGetAccountRateLimitsParams", lazy (make_py_codec "NullableGetAccountRateLimitsParams")); (* nullable_get_account_rate_limits_params *)
  ("NullableGetAccountTokenUsageParams", lazy (make_py_codec "NullableGetAccountTokenUsageParams")); (* nullable_get_account_token_usage_params *)
  ("ResponsesApiWebSearchAction", lazy (make_py_codec "ResponsesApiWebSearchAction")); (* responses_api_web_search_action *)
  ("ThreadListCwdFilter", lazy (make_py_codec "ThreadListCwdFilter")); (* thread_list_cwd_filter *)
]

let batch_py_enum_0 : (string * record_codec Lazy.t) list = [
  ("AskForApprovalValue", lazy (make_py_codec "AskForApprovalValue")); (* ask_for_approval_value *)
  ("MultiAgentModeValue", lazy (make_py_codec "MultiAgentModeValue")); (* multi_agent_mode_value *)
  ("OtelExporterValue", lazy (make_py_codec "OtelExporterValue")); (* otel_exporter_value *)
  ("ReasoningSummaryValue", lazy (make_py_codec "ReasoningSummaryValue")); (* reasoning_summary_value *)
  ("SessionSourceValue", lazy (make_py_codec "SessionSourceValue")); (* session_source_value *)
  ("SubAgentSourceValue", lazy (make_py_codec "SubAgentSourceValue")); (* sub_agent_source_value *)
]

let batch_py_open_enum_0 : (string * record_codec Lazy.t) list = [
  ("CodexErrorInfoValue", lazy (make_py_codec "CodexErrorInfoValue")); (* codex_error_info_value *)
]

let record_codec_batches : (string * (string * record_codec Lazy.t) list) list = [
  ("batch_ts_root_0", batch_ts_root_0);
  ("batch_ts_v2_0", batch_ts_v2_0);
  ("batch_ts_v2_1", batch_ts_v2_1);
  ("batch_ts_v2_2", batch_ts_v2_2);
  ("batch_ts_v2_3", batch_ts_v2_3);
  ("batch_ts_v2_4", batch_ts_v2_4);
  ("batch_ts_v2_5", batch_ts_v2_5);
  ("batch_ts_serde_json_0", batch_ts_serde_json_0);
  ("batch_py_base_model_0", batch_py_base_model_0);
  ("batch_py_base_model_1", batch_py_base_model_1);
  ("batch_py_base_model_2", batch_py_base_model_2);
  ("batch_py_base_model_3", batch_py_base_model_3);
  ("batch_py_root_model_0", batch_py_root_model_0);
  ("batch_py_enum_0", batch_py_enum_0);
  ("batch_py_open_enum_0", batch_py_open_enum_0);
]

let all_record_codecs : (string * record_codec Lazy.t) list =
  List.concat_map snd record_codec_batches

let ts_codec_count = 849
let py_only_codec_count = 472
let find_record_codec name = List.assoc_opt name all_record_codecs
