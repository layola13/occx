(* JSON Schema validation + typed-codec generator + precomputed
   export semantics (T2 protocol, round 9).
   Upstream (52baeae):
   - codex-rs/app-server-protocol/schema/json{,/v1,/v2}/*.json
     (335 documents, embedded in Codex_json_schema): draft-07
     schemars output. The validator below executes exactly the
     keyword set the documents use (type/title/properties/
     description/required/$ref/enum/anyOf/items/default/format/
     oneOf/minimum/additionalProperties/$schema/allOf/
     definitions/minLength/uniqueItems/const/minItems/maxItems)
     plus pattern/maximum/exclusive bounds/maxLength/multipleOf
     for draft-07 completeness (absent upstream, census in
     Codex_json_schema header). Annotations (title, description,
     default, $schema) never affect validity, matching JSON
     Schema and pydantic's treatment of default as a field
     default rather than a constraint. format is annotation-only
     in draft-07 unless a format checker is registered; the
     schemars numeric formats (int64/uint32/uint16/uint/uint8/
     uint64/int32/double) are enforced here as range checks
     because datamodel-codegen turns them into Python int/float
     field types with Field(ge=minimum) constraints (e.g.
     HttpConnectionFailed.http_status_code: int | None =
     Field(alias="httpStatusCode", ge=0)).
   - sdk/python/scripts/update_sdk_artifacts.py generate_v2_all
     (datamodel-codegen flags) + post-passes
     (_preserve_open_enum, _preserve_reasoning_effort_enum,
     _preserve_thread_source_enum, _preserve_plan_type,
     _add_answer_display_fallback) and the generated
     sdk/python/src/openai_codex/generated/v2_all.py pydantic
     behaviour: the codec generator below turns the round-8
     mapping tables (Codex_generated_schema.field_mappings /
     variant_mappings for the 849 TS types,
     Codex_generated_python.class_mappings / field_mappings for
     the 472 Python-only classes) into executable encode/decode
     plans with pydantic semantics: declaration-order fields,
     populate_by_name (wire alias or python field name, alias
     wins when both are present), missing vs null vs default,
     extra=forbid/allow/ignore, RootModel transparency,
     open-enum _missing_ minting, and the one model_validator
     (AgentMessageModeration._read_display display fallback).
   - codex-rs/app-server-protocol/src/precomputed_exports.rs:
     PrecomputedExports {typescript, json_schema,
     internal_json_schema} BTreeMap<String,String>, load via
     zstd::stream::decode_all + serde_json::from_slice with
     verbatim context strings, validated_relative_path,
     write_typescript_exports header/index rules,
     trim_trailing_line_whitespace, GenerateTsOptions defaults.
   Reuse (iron rule): Codex_json.t is the ococ lib/json.ml value
   shape (numbers keep source text, so int64/uint64 codec paths
   stay exact); bulk zstd decompression reuses
   Codex_rollout_filesystem.zstd_decompress (system CLI child, the ococ
   sqlite_store engine pattern; ococ has no zstd code). ococ
   lib/codemode_schema.ml / lib/schema_contracts.ml carry
   opencode schema semantics, not codex app-server JSON Schema
   or pydantic behaviour, so this engine is new; no dune
   dependency on the ococ library. *)

module J = Codex_json
module R = Codex_json_schema
module S = Codex_generated_schema
module P = Codex_generated_python

(* ---------- document access ---------- *)

let parsed_cache : (string, J.t) Hashtbl.t = Hashtbl.create 64

let parse_document (doc : R.doc_entry) : J.t =
  match Hashtbl.find_opt parsed_cache doc.doc_path with
  | Some j -> j
  | None ->
      let j = J.of_string doc.doc_json in
      Hashtbl.replace parsed_cache doc.doc_path j;
      j

let find_document path =
  List.find_opt (fun (d : R.doc_entry) -> d.doc_path = path) R.documents

let find_document_by_title title =
  List.find_opt (fun (d : R.doc_entry) -> d.doc_title = Some title) R.documents

let object_field j key =
  match j with J.Object fields -> List.assoc_opt key fields | _ -> None

(* definitions lookup, including the root aggregate's
   definitions.v2 namespace map (748 v2 definitions nested under
   the literal key "v2", not a schema node). *)
let lookup_definition doc_json name =
  match object_field doc_json "definitions" with
  | None -> None
  | Some defs -> (
      match object_field defs name with
      | Some _ as hit -> hit
      | None -> (
          match object_field defs "v2" with
          | Some v2 -> object_field v2 name
          | None -> None))

(* All $ref values upstream are internal "#/definitions/<Name>".
   Returns the definition name, or None for a foreign ref form. *)
let ref_definition_name ref_value =
  let prefix = "#/definitions/" in
  let plen = String.length prefix in
  if String.length ref_value > plen && String.sub ref_value 0 plen = prefix
  then Some (String.sub ref_value plen (String.length ref_value - plen))
  else None

(* $ref graph queries over the generated edge table. *)
let refs_from doc_path =
  List.filter (fun (e : R.ref_edge) -> e.edge_doc = doc_path) R.ref_edges

let docs_referencing definition_name =
  let target = "#/definitions/" ^ definition_name in
  List.filter (fun (e : R.ref_edge) -> e.edge_target = target) R.ref_edges

(* Transitive definition reachability within one document: names
   reachable from [start] following $ref edges whose targets are
   defined in the same document. Cycle-safe (recursive types such
   as JsonValue / ThreadItem terminate). *)
let reachable_definitions doc start =
  let doc_json = parse_document doc in
  let collect_refs schema =
    let acc = ref [] in
    let rec walk = function
      | J.Object fields ->
          List.iter
            (fun (k, v) ->
              if k = "$ref" then
                match v with J.String s -> acc := s :: !acc | _ -> ()
              else if
                List.mem k
                  [ "properties"; "patternProperties"; "definitions"; "$defs" ]
              then
                match v with
                | J.Object subs -> List.iter (fun (_, s) -> walk s) subs
                | _ -> ()
              else if
                List.mem k
                  [ "items"; "additionalProperties"; "not"; "contains" ]
              then walk v
              else if List.mem k [ "allOf"; "anyOf"; "oneOf" ] then
                match v with J.Array xs -> List.iter walk xs | _ -> ())
            fields
      | _ -> ()
    in
    walk schema;
    !acc
  in
  let seen = Hashtbl.create 32 in
  let rec visit name =
    if not (Hashtbl.mem seen name) then (
      Hashtbl.replace seen name ();
      match lookup_definition doc_json name with
      | None -> ()
      | Some schema ->
          List.iter
            (fun r ->
              match ref_definition_name r with
              | Some n -> visit n
              | None -> ())
            (collect_refs schema))
  in
  visit start;
  Hashtbl.fold (fun k () acc -> k :: acc) seen [] |> List.sort String.compare

(* Description index: (schema path, description) pairs in document
   order, schema positions only. *)
let descriptions_of doc =
  let acc = ref [] in
  let rec walk path = function
    | J.Object fields ->
        (match List.assoc_opt "description" fields with
        | Some (J.String d) -> acc := (path, d) :: !acc
        | _ -> ());
        List.iter
          (fun (k, v) ->
            if
              List.mem k
                [ "properties"; "patternProperties"; "definitions"; "$defs" ]
            then
              match v with
              | J.Object subs ->
                  List.iter
                    (fun (name, s) -> walk (path ^ "/" ^ k ^ "/" ^ name) s)
                    subs
              | _ -> ()
            else if
              List.mem k [ "items"; "additionalProperties"; "not"; "contains" ]
            then walk (path ^ "/" ^ k) v
            else if List.mem k [ "allOf"; "anyOf"; "oneOf" ] then
              match v with
              | J.Array xs ->
                  List.iteri
                    (fun i s ->
                      walk (path ^ "/" ^ k ^ "[" ^ string_of_int i ^ "]") s)
                    xs
              | _ -> ())
          fields
    | _ -> ()
  in
  walk "" (parse_document doc);
  List.rev !acc

(* ---------- pattern engine (ECMA-262 subset) ----------
   JSON Schema pattern is an unanchored ECMA-262 regular
   expression search. No upstream document uses pattern (census
   0), so this is draft-07 completeness: literals, '.', anchors,
   character classes with ranges/negation, \d\D\w\W\s\S and
   escaped literals, greedy/lazy quantifiers * + ? {m} {m,}
   {m,n}, capturing and (?:...) groups, alternation. Matching
   is over Unicode code points decoded from UTF-8. *)

type re_node =
  | Re_empty
  | Re_char of int (* code point *)
  | Re_any
  | Re_class of bool * (int * int) list * re_class_kind list
  | Re_anchor_start
  | Re_anchor_end
  | Re_seq of re_node list
  | Re_alt of re_node list
  | Re_repeat of re_node * int * int option * bool (* min, max, greedy *)

and re_class_kind = Re_digit | Re_word | Re_space

exception Re_error of string

let utf8_decode s =
  let n = String.length s in
  let acc = ref [] in
  let i = ref 0 in
  while !i < n do
    let b = Char.code s.[!i] in
    if b < 0x80 then (
      acc := b :: !acc;
      incr i)
    else if b >= 0xC2 && b <= 0xDF && !i + 1 < n then (
      acc :=
        (((b land 0x1F) lsl 6) lor (Char.code s.[!i + 1] land 0x3F)) :: !acc;
      i := !i + 2)
    else if b >= 0xE0 && b <= 0xEF && !i + 2 < n then (
      acc :=
        (((b land 0x0F) lsl 12)
        lor ((Char.code s.[!i + 1] land 0x3F) lsl 6)
        lor (Char.code s.[!i + 2] land 0x3F))
        :: !acc;
      i := !i + 3)
    else if b >= 0xF0 && b <= 0xF4 && !i + 3 < n then (
      acc :=
        (((b land 0x07) lsl 18)
        lor ((Char.code s.[!i + 1] land 0x3F) lsl 12)
        lor ((Char.code s.[!i + 2] land 0x3F) lsl 6)
        lor (Char.code s.[!i + 3] land 0x3F))
        :: !acc;
      i := !i + 4)
    else (
      acc := b :: !acc;
      incr i)
  done;
  Array.of_list (List.rev !acc)

let re_parse pattern =
  let cps = utf8_decode pattern in
  let n = Array.length cps in
  let pos = ref 0 in
  let peek () = if !pos < n then Some cps.(!pos) else None in
  let next () =
    match peek () with
    | Some c ->
        incr pos;
        c
    | None -> raise (Re_error "unexpected end of pattern")
  in
  let expect c =
    if next () <> c then raise (Re_error "unexpected character in pattern")
  in
  let class_kind_of = function
    | 0x64 (* d *) -> Some (Re_digit, false)
    | 0x44 (* D *) -> Some (Re_digit, true)
    | 0x77 (* w *) -> Some (Re_word, false)
    | 0x57 (* W *) -> Some (Re_word, true)
    | 0x73 (* s *) -> Some (Re_space, false)
    | 0x53 (* S *) -> Some (Re_space, true)
    | _ -> None
  in
  let rec parse_alt () =
    let first = parse_seq () in
    let rec more acc =
      match peek () with
      | Some 0x7C (* | *) ->
          incr pos;
          more (parse_seq () :: acc)
      | _ -> List.rev acc
    in
    match more [ first ] with [ single ] -> single | branches -> Re_alt branches
  and parse_seq () =
    let rec go acc =
      match peek () with
      | None | Some 0x7C | Some 0x29 (* ) *) -> List.rev acc
      | Some _ -> go (parse_repeat () :: acc)
    in
    match go [] with [] -> Re_empty | [ single ] -> single | xs -> Re_seq xs
  and parse_repeat () =
    let atom = parse_atom () in
    let quantified min max =
      let greedy =
        match peek () with
        | Some 0x3F (* ? lazy marker *) ->
            incr pos;
            false
        | _ -> true
      in
      Re_repeat (atom, min, max, greedy)
    in
    match peek () with
    | Some 0x2A (* * *) ->
        incr pos;
        quantified 0 None
    | Some 0x2B (* + *) ->
        incr pos;
        quantified 1 None
    | Some 0x3F (* ? *) ->
        incr pos;
        quantified 0 (Some 1)
    | Some 0x7B (* { *) -> (
        (* {m} {m,} {m,n}; a malformed brace is a literal in ECMA *)
        let save = !pos in
        incr pos;
        let read_int () =
          let start = !pos in
          while
            match peek () with
            | Some c -> c >= 0x30 && c <= 0x39
            | None -> false
          do
            incr pos
          done;
          if !pos = start then None
          else
            Some
              (int_of_string
                 (String.init (!pos - start) (fun i ->
                      Char.chr cps.(start + i))))
        in
        match read_int () with
        | None ->
            pos := save;
            atom
        | Some min -> (
            match peek () with
            | Some 0x7D (* } *) ->
                incr pos;
                quantified min (Some min)
            | Some 0x2C (* , *) -> (
                incr pos;
                match peek () with
                | Some 0x7D ->
                    incr pos;
                    quantified min None
                | _ -> (
                    match read_int () with
                    | Some max when peek () = Some 0x7D ->
                        incr pos;
                        quantified min (Some max)
                    | _ ->
                        pos := save;
                        atom))
            | _ ->
                pos := save;
                atom))
    | _ -> atom
  and parse_atom () =
    match next () with
    | 0x28 (* ( *) ->
        if peek () = Some 0x3F then (
          incr pos;
          match next () with
          | 0x3A (* : *) -> ()
          | _ -> raise (Re_error "unsupported group construct"));
        let inner = parse_alt () in
        expect 0x29;
        inner
    | 0x5B (* [ *) -> parse_class ()
    | 0x2E (* . *) -> Re_any
    | 0x5E (* ^ *) -> Re_anchor_start
    | 0x24 (* $ *) -> Re_anchor_end
    | 0x5C (* \ *) -> (
        match next () with
        | 0x6E -> Re_char 0x0A
        | 0x72 -> Re_char 0x0D
        | 0x74 -> Re_char 0x09
        | 0x66 -> Re_char 0x0C
        | 0x76 -> Re_char 0x0B
        | 0x30 -> Re_char 0
        | c -> (
            match class_kind_of c with
            | Some (kind, negated) -> Re_class (negated, [], [ kind ])
            | None -> Re_char c))
    | c -> Re_char c
  and parse_class () =
    let negated =
      match peek () with
      | Some 0x5E ->
          incr pos;
          true
      | _ -> false
    in
    let ranges = ref [] in
    let kinds = ref [] in
    let first = ref true in
    let read_char () =
      match next () with
      | 0x5C -> (
          match next () with
          | 0x6E -> `Cp 0x0A
          | 0x72 -> `Cp 0x0D
          | 0x74 -> `Cp 0x09
          | 0x66 -> `Cp 0x0C
          | 0x76 -> `Cp 0x0B
          | c -> (
              match class_kind_of c with
              | Some (kind, false) -> `Kind kind
              | Some (_, true) ->
                  raise (Re_error "negated class escape inside class")
              | None -> `Cp c))
      | c -> `Cp c
    in
    let rec go () =
      match peek () with
      | None -> raise (Re_error "unterminated character class")
      | Some 0x5D (* ] *) when not !first -> incr pos
      | Some _ -> (
          first := false;
          match read_char () with
          | `Kind kind ->
              kinds := kind :: !kinds;
              go ()
          | `Cp lo -> (
              match peek () with
              | Some 0x2D (* - *)
                when !pos + 1 < n && cps.(!pos + 1) <> 0x5D ->
                  incr pos;
                  (match read_char () with
                  | `Cp hi -> ranges := (lo, hi) :: !ranges
                  | `Kind _ -> raise (Re_error "class range endpoint"));
                  go ()
              | _ ->
                  ranges := (lo, lo) :: !ranges;
                  go ()))
    in
    go ();
    Re_class (negated, !ranges, !kinds)
  in
  let node = parse_alt () in
  if !pos <> n then raise (Re_error "trailing characters in pattern");
  node

let re_class_matches kind cp =
  match kind with
  | Re_digit -> cp >= 0x30 && cp <= 0x39
  | Re_word ->
      (cp >= 0x30 && cp <= 0x39)
      || (cp >= 0x41 && cp <= 0x5A)
      || (cp >= 0x61 && cp <= 0x7A)
      || cp = 0x5F
  | Re_space ->
      List.mem cp
        [ 0x09; 0x0A; 0x0B; 0x0C; 0x0D; 0x20; 0xA0; 0x1680; 0x2000; 0x2001;
          0x2002; 0x2003; 0x2004; 0x2005; 0x2006; 0x2007; 0x2008; 0x2009;
          0x200A; 0x2028; 0x2029; 0x202F; 0x205F; 0x3000; 0xFEFF ]

(* Unanchored search with a step budget so pathological patterns
   terminate with an error instead of diverging. *)
let pattern_matches pattern subject =
  try
    let node = re_parse pattern in
    let cps = utf8_decode subject in
    let len = Array.length cps in
    let steps = ref 0 in
    let rec matches node i k =
      incr steps;
      if !steps > 1_000_000 then raise (Re_error "pattern step budget");
      match node with
      | Re_empty -> k i
      | Re_char cp -> i < len && cps.(i) = cp && k (i + 1)
      | Re_any ->
          i < len
          && (not (List.mem cps.(i) [ 0x0A; 0x0D; 0x2028; 0x2029 ]))
          && k (i + 1)
      | Re_class (negated, ranges, kinds) ->
          i < len
          && (let cp = cps.(i) in
              let inside =
                List.exists (fun (lo, hi) -> cp >= lo && cp <= hi) ranges
                || List.exists (fun kind -> re_class_matches kind cp) kinds
              in
              inside <> negated)
          && k (i + 1)
      | Re_anchor_start -> i = 0 && k i
      | Re_anchor_end -> i = len && k i
      | Re_seq nodes ->
          let rec go nodes i =
            match nodes with
            | [] -> k i
            | x :: rest -> matches x i (fun i' -> go rest i')
          in
          go nodes i
      | Re_alt branches -> List.exists (fun b -> matches b i k) branches
      | Re_repeat (inner, min, max, greedy) ->
          let rec rep count i =
            let can_more =
              match max with None -> true | Some m -> count < m
            in
            let try_more () =
              can_more
              && matches inner i (fun i' ->
                     (* empty iteration cannot progress: stop *)
                     if i' = i then count + 1 >= min && k i
                     else rep (count + 1) i')
            in
            let try_done () = count >= min && k i in
            if greedy then try_more () || try_done ()
            else try_done () || try_more ()
          in
          rep 0 i
    in
    let rec search start =
      start <= len && (matches node start (fun _ -> true) || search (start + 1))
    in
    Ok (search 0)
  with Re_error msg -> Error msg

(* ---------- JSON Schema validator (draft-07 keyword set) ---------- *)

type validation_error = {
  ve_path : string; (* JSON-pointer-ish instance path, "" = root *)
  ve_keyword : string;
  ve_message : string;
}

let json_type_name = function
  | J.Null -> "null"
  | J.Bool _ -> "boolean"
  | J.Number _ -> "number"
  | J.String _ -> "string"
  | J.Array _ -> "array"
  | J.Object _ -> "object"

let number_is_integer text =
  match J.json_number_of_string text with
  | Error _ -> false
  | Ok num -> J.json_number_is_i64 num || J.json_number_is_u64 num
      || (match J.json_number_as_f64 num with
          | Some f -> f = Float.floor f && Float.is_finite f
          | None -> false)

let type_matches type_name value =
  match (type_name, value) with
  | "null", J.Null -> true
  | "boolean", J.Bool _ -> true
  | "string", J.String _ -> true
  | "array", J.Array _ -> true
  | "object", J.Object _ -> true
  | "number", J.Number _ -> true
  | "integer", J.Number text -> number_is_integer text
  | _ -> false

(* schemars numeric formats as exact range checks on source text.
   uint is Rust usize on 64-bit targets (u64 range); double is
   f64 (any JSON number). Unknown formats are annotation-only. *)
let format_range_ok format text =
  match J.json_number_of_string text with
  | Error _ -> false
  | Ok num -> (
      let in_i64_range lo hi =
        match J.json_number_as_i64 num with
        | Some v -> v >= lo && v <= hi
        | None -> false
      in
      match format with
      | "int64" -> J.json_number_is_i64 num
      | "uint64" | "uint" -> J.json_number_is_u64 num
      | "int32" -> in_i64_range (-2147483648L) 2147483647L
      | "uint32" -> in_i64_range 0L 4294967295L
      | "uint16" -> in_i64_range 0L 65535L
      | "uint8" -> in_i64_range 0L 255L
      | "double" -> J.json_number_is_f64 num
      | _ -> true)

let rec json_equal a b =
  match (a, b) with
  | J.Null, J.Null -> true
  | J.Bool x, J.Bool y -> x = y
  | J.String x, J.String y -> x = y
  | J.Number x, J.Number y -> (
      (* numeric equality by value: 1 = 1.0 (draft-07) *)
      match (J.json_number_of_string x, J.json_number_of_string y) with
      | Ok nx, Ok ny -> (
          match (J.json_number_as_i64 nx, J.json_number_as_i64 ny) with
          | Some ix, Some iy -> ix = iy
          | _ -> (
              match (J.json_number_as_f64 nx, J.json_number_as_f64 ny) with
              | Some fx, Some fy -> fx = fy
              | _ -> x = y))
      | _ -> x = y)
  | J.Array xs, J.Array ys ->
      List.length xs = List.length ys && List.for_all2 json_equal xs ys
  | J.Object xs, J.Object ys ->
      List.length xs = List.length ys
      && List.for_all
           (fun (k, v) ->
             match List.assoc_opt k ys with
             | Some v' -> json_equal v v'
             | None -> false)
           xs
  | _ -> false

let code_point_length s = Array.length (utf8_decode s)

(* Validate [value] against [schema] inside document [doc_json]
   (for $ref resolution). Boolean schemas: true accepts all,
   false rejects all (draft-07; additionalProperties:false is
   the upstream occurrence). *)
let validate doc_json schema value =
  let errors = ref [] in
  let add path keyword message =
    errors := { ve_path = path; ve_keyword = keyword; ve_message = message }
      :: !errors
  in
  let rec go path schema value =
    match schema with
    | J.Bool true -> ()
    | J.Bool false -> add path "false" "value is not allowed"
    | J.Object fields -> go_object path fields value
    | _ -> add path "schema" "schema is not an object or boolean"
  and go_object path fields value =
    let field k = List.assoc_opt k fields in
    (* $ref: draft-07 ignores siblings; schemars emits $ref alone
       or beside title/description annotations only. *)
    (match field "$ref" with
    | Some (J.String r) -> (
        match ref_definition_name r with
        | Some name -> (
            match lookup_definition doc_json name with
            | Some target -> go path target value
            | None -> add path "$ref" ("unresolved reference " ^ r))
        | None -> add path "$ref" ("unsupported reference form " ^ r))
    | _ -> ());
    (match field "const" with
    | Some c ->
        if not (json_equal c value) then
          add path "const" "value does not equal the const value"
    | None -> ());
    (match field "enum" with
    | Some (J.Array options) ->
        if not (List.exists (json_equal value) options) then
          add path "enum" "value is not one of the enum values"
    | _ -> ());
    (match field "type" with
    | Some (J.String t) ->
        if not (type_matches t value) then
          add path "type"
            ("expected " ^ t ^ ", got " ^ json_type_name value)
    | Some (J.Array ts) ->
        let names =
          List.filter_map (function J.String s -> Some s | _ -> None) ts
        in
        if not (List.exists (fun t -> type_matches t value) names) then
          add path "type"
            ("expected one of " ^ String.concat "|" names ^ ", got "
            ^ json_type_name value)
    | _ -> ());
    (match (field "format", value) with
    | Some (J.String f), J.Number text ->
        if not (format_range_ok f text) then
          add path "format" ("number is outside the " ^ f ^ " range")
    | _ -> ());
    (* numeric bounds *)
    (match value with
    | J.Number text -> (
        match J.json_number_of_string text with
        | Ok num -> (
            match J.json_number_as_f64 num with
            | Some x ->
                let bound keyword check =
                  match field keyword with
                  | Some (J.Number btext) -> (
                      match J.json_number_of_string btext with
                      | Ok bnum -> (
                          match J.json_number_as_f64 bnum with
                          | Some b ->
                              if not (check x b) then
                                add path keyword
                                  ("value " ^ text ^ " violates " ^ keyword
                                  ^ " " ^ btext)
                          | None -> ())
                      | Error _ -> ())
                  | _ -> ()
                in
                bound "minimum" ( >= );
                bound "maximum" ( <= );
                bound "exclusiveMinimum" ( > );
                bound "exclusiveMaximum" ( < );
                (match field "multipleOf" with
                | Some (J.Number btext) -> (
                    match J.json_number_of_string btext with
                    | Ok bnum -> (
                        match J.json_number_as_f64 bnum with
                        | Some b when b <> 0.0 ->
                            let q = x /. b in
                            if abs_float (q -. Float.round q) > 1e-9 then
                              add path "multipleOf"
                                ("value " ^ text ^ " is not a multiple of "
                                ^ btext)
                        | _ -> ())
                    | Error _ -> ())
                | _ -> ())
            | None -> ())
        | Error _ -> ())
    | _ -> ());
    (* string constraints *)
    (match value with
    | J.String s ->
        let len = code_point_length s in
        (match field "minLength" with
        | Some (J.Number t) ->
            let m = int_of_string t in
            if len < m then
              add path "minLength"
                ("string length " ^ string_of_int len ^ " < minLength " ^ t)
        | _ -> ());
        (match field "maxLength" with
        | Some (J.Number t) ->
            let m = int_of_string t in
            if len > m then
              add path "maxLength"
                ("string length " ^ string_of_int len ^ " > maxLength " ^ t)
        | _ -> ());
        (match field "pattern" with
        | Some (J.String p) -> (
            match pattern_matches p s with
            | Ok true -> ()
            | Ok false ->
                add path "pattern" ("string does not match pattern " ^ p)
            | Error msg -> add path "pattern" msg)
        | _ -> ())
    | _ -> ());
    (* array constraints *)
    (match value with
    | J.Array xs ->
        (match field "items" with
        | Some item_schema ->
            List.iteri
              (fun i x -> go (path ^ "/" ^ string_of_int i) item_schema x)
              xs
        | None -> ());
        (match field "minItems" with
        | Some (J.Number t) ->
            if List.length xs < int_of_string t then
              add path "minItems" "array has fewer items than minItems"
        | _ -> ());
        (match field "maxItems" with
        | Some (J.Number t) ->
            if List.length xs > int_of_string t then
              add path "maxItems" "array has more items than maxItems"
        | _ -> ());
        (match field "uniqueItems" with
        | Some (J.Bool true) ->
            let rec dup = function
              | [] -> false
              | x :: rest -> List.exists (json_equal x) rest || dup rest
            in
            if dup xs then add path "uniqueItems" "array items are not unique"
        | _ -> ())
    | _ -> ());
    (* object constraints *)
    (match value with
    | J.Object obj ->
        let properties =
          match field "properties" with
          | Some (J.Object props) -> props
          | _ -> []
        in
        (match field "required" with
        | Some (J.Array req) ->
            List.iter
              (function
                | J.String name ->
                    if not (List.mem_assoc name obj) then
                      add path "required" ("missing required property " ^ name)
                | _ -> ())
              req
        | _ -> ());
        List.iter
          (fun (name, prop_schema) ->
            match List.assoc_opt name obj with
            | Some v -> go (path ^ "/" ^ name) prop_schema v
            | None -> ())
          properties;
        (match field "additionalProperties" with
        | Some (J.Bool false) ->
            List.iter
              (fun (name, _) ->
                if not (List.mem_assoc name properties) then
                  add (path ^ "/" ^ name) "additionalProperties"
                    "additional property is not allowed")
              obj
        | Some ((J.Object _) as extra_schema) ->
            List.iter
              (fun (name, v) ->
                if not (List.mem_assoc name properties) then
                  go (path ^ "/" ^ name) extra_schema v)
              obj
        | _ -> ())
    | _ -> ());
    (* combinators *)
    let branch_errors sub =
      let saved = !errors in
      errors := [];
      go path sub value;
      let branch = !errors in
      errors := saved;
      branch
    in
    (match field "allOf" with
    | Some (J.Array subs) -> List.iter (fun sub -> go path sub value) subs
    | _ -> ());
    (match field "anyOf" with
    | Some (J.Array subs) ->
        if not (List.exists (fun sub -> branch_errors sub = []) subs) then
          add path "anyOf" "value matches none of the anyOf schemas"
    | _ -> ());
    (match field "oneOf" with
    | Some (J.Array subs) ->
        let matching =
          List.length
            (List.filter (fun sub -> branch_errors sub = []) subs)
        in
        if matching <> 1 then
          add path "oneOf"
            ("value matches " ^ string_of_int matching
           ^ " of the oneOf schemas, expected exactly 1")
    | _ -> ());
    (match field "not" with
    | Some sub ->
        if branch_errors sub = [] then
          add path "not" "value matches the not schema"
    | _ -> ())
  in
  go "" schema value;
  List.rev !errors

let validate_document doc value =
  validate (parse_document doc) (parse_document doc) value

let validate_definition doc definition_name value =
  let doc_json = parse_document doc in
  match lookup_definition doc_json definition_name with
  | None ->
      Error
        [ { ve_path = ""; ve_keyword = "$ref";
            ve_message = "unknown definition " ^ definition_name } ]
  | Some schema -> (
      match validate doc_json schema value with
      | [] -> Ok value
      | errs -> Error errs)

(* ---------- typed codec generator semantics ----------
   A codec plan is generated per type from the round-8 mapping
   tables. Plans cover all 849 TS schema types (field_mappings
   keyed by TS owner name) and all 1,221 Python classes (472
   Python-only included; class_mappings + py field_mappings).
   The plan executes pydantic v2 BaseModel validation/serializa-
   tion semantics at the JSON value level: decode normalizes an
   input object to canonical wire form (alias keys, declaration
   order, defaults materialized per policy), encode emits wire
   form in declaration order. Nested model validation recurses
   through the JSON Schema validator above when a schema
   document/definition is supplied; the plan layer itself owns
   field presence/null/unknown/populate_by_name semantics. *)

type extra_policy = Extra_forbid | Extra_allow | Extra_ignore

type codec_field = {
  cf_wire : string; (* alias / wire name *)
  cf_python : string option; (* populate_by_name alternate *)
  cf_ocaml : string;
  cf_optional : bool; (* absent allowed (TS ? / python default) *)
  cf_nullable : bool; (* explicit null allowed *)
  cf_default : string option; (* python default source text *)
  cf_type : string;
}

type codec_plan = {
  cp_name : string;
  cp_kind : string; (* base_model | enum | open_enum | root_model | ts_type *)
  cp_extra : extra_policy;
  cp_populate_by_name : bool;
  cp_fields : codec_field list; (* declaration order *)
  cp_methods : string list; (* _missing_ / model_validator hooks *)
}

let extra_policy_of_config config =
  match config with
  | Some text ->
      if String.length text >= 14
         && (let needle = "extra='forbid'" in
             let rec find i =
               i + String.length needle <= String.length text
               && (String.sub text i (String.length needle) = needle
                  || find (i + 1))
             in
             find 0)
      then Extra_forbid
      else if
        let needle = "extra='allow'" in
        let rec find i =
          i + String.length needle <= String.length text
          && (String.sub text i (String.length needle) = needle
             || find (i + 1))
        in
        find 0
      then Extra_allow
      else Extra_ignore
  | None -> Extra_ignore

let populate_by_name_of_config config =
  match config with
  | Some text ->
      let needle = "populate_by_name=True" in
      let rec find i =
        i + String.length needle <= String.length text
        && (String.sub text i (String.length needle) = needle || find (i + 1))
      in
      find 0
  | None -> false

(* Python class plan: fields from py field_mappings (owner =
   python class name), config from class_mappings. A python
   field with a default is optional-on-input; "T | None = None"
   is both optional and nullable (the Python collapse of the TS
   absent-vs-null distinction, recorded in round 8). *)
let python_codec_plan class_name =
  match
    List.find_opt
      (fun (c : P.class_mapping) -> c.python_name = class_name)
      P.class_mappings
  with
  | None -> None
  | Some cls ->
      let fields =
        List.filter_map
          (fun (f : P.py_field_mapping) ->
            if f.owner <> class_name then None
            else
              Some
                { cf_wire = f.wire_field;
                  cf_python =
                    (if f.python_field = f.wire_field then None
                     else Some f.python_field);
                  cf_ocaml = f.ocaml_field;
                  cf_optional = f.default <> None;
                  cf_nullable =
                    (let t = f.python_type in
                     let needle = "| None" in
                     let rec find i =
                       i + String.length needle <= String.length t
                       && (String.sub t i (String.length needle) = needle
                          || find (i + 1))
                     in
                     find 0);
                  cf_default = f.default;
                  cf_type = f.python_type })
          P.field_mappings
      in
      Some
        { cp_name = class_name;
          cp_kind = cls.kind;
          cp_extra = extra_policy_of_config cls.config;
          cp_populate_by_name = populate_by_name_of_config cls.config;
          cp_fields = fields;
          cp_methods = cls.methods }

(* TS type plan: fields from S.field_mappings (owner = TS type
   name). TS has no populate_by_name (wire names only) and no
   extra policy (structural typing); decode uses Extra_ignore
   unless the JSON Schema document says additionalProperties
   false, which the validator enforces separately. *)
let ts_codec_plan ts_name =
  let fields =
    List.filter_map
      (fun (f : S.field_mapping) ->
        if f.owner <> ts_name then None
        else
          Some
            { cf_wire = f.ts_field;
              cf_python = f.python_field;
              cf_ocaml = f.ocaml_field;
              cf_optional = f.optional;
              cf_nullable = f.nullable;
              cf_default = f.python_default;
              cf_type = f.ts_type })
      S.field_mappings
  in
  match
    List.find_opt (fun (t : S.type_mapping) -> t.ts_name = ts_name)
      S.type_mappings
  with
  | None -> None
  | Some _ ->
      Some
        { cp_name = ts_name;
          cp_kind = "ts_type";
          cp_extra = Extra_ignore;
          cp_populate_by_name = false;
          cp_fields = fields;
          cp_methods = [] }

let all_python_codec_plans () =
  List.filter_map
    (fun (c : P.class_mapping) -> python_codec_plan c.python_name)
    P.class_mappings

let all_ts_codec_plans () =
  List.filter_map
    (fun (t : S.type_mapping) -> ts_codec_plan t.ts_name)
    S.type_mappings

type codec_error = {
  ce_field : string;
  ce_type : string; (* pydantic error type: missing | extra_forbidden |
                       none_not_allowed | model_type *)
  ce_message : string;
}

(* Decode an input object under a plan. Semantics, in field
   declaration order (pydantic reports errors in field order,
   extra_forbidden last):
   - key lookup: wire alias first; with populate_by_name the
     python field name is accepted as fallback; when both are
     present the alias value wins and the python-name key is
     consumed (not extra).
   - missing: optional/default field stays absent; required
     field is a "missing" / "Field required" error.
   - null: nullable field keeps null; otherwise
     "none_not_allowed" ("Input should be a valid ...", here the
     generic wording; the typed check belongs to the schema
     validator / nested plan).
   - unknown keys: forbid -> extra_forbidden ("Extra inputs are
     not permitted"); allow -> carried into the output after the
     declared fields, input order; ignore -> dropped.
   Output is canonical wire form: alias keys in declaration
   order. *)
let decode_record plan input =
  match input with
  | J.Object obj ->
      let errors = ref [] in
      let consumed = ref [] in
      let output = ref [] in
      List.iter
        (fun f ->
          let by_alias = List.assoc_opt f.cf_wire obj in
          let by_name =
            if plan.cp_populate_by_name then
              match f.cf_python with
              | Some py -> List.assoc_opt py obj
              | None -> None
            else None
          in
          (match f.cf_python with
          | Some py when plan.cp_populate_by_name ->
              consumed := py :: !consumed
          | _ -> ());
          consumed := f.cf_wire :: !consumed;
          match (by_alias, by_name) with
          | None, None ->
              if not f.cf_optional then
                errors :=
                  { ce_field = f.cf_wire; ce_type = "missing";
                    ce_message = "Field required" }
                  :: !errors
          | Some v, _ | None, Some v -> (
              match v with
              | J.Null when not f.cf_nullable ->
                  errors :=
                    { ce_field = f.cf_wire; ce_type = "none_not_allowed";
                      ce_message = "Input should not be None" }
                    :: !errors
              | _ -> output := (f.cf_wire, v) :: !output))
        plan.cp_fields;
      let unknown =
        List.filter (fun (k, _) -> not (List.mem k !consumed)) obj
      in
      (match plan.cp_extra with
      | Extra_forbid ->
          List.iter
            (fun (k, _) ->
              errors :=
                { ce_field = k; ce_type = "extra_forbidden";
                  ce_message = "Extra inputs are not permitted" }
                :: !errors)
            unknown
      | Extra_allow ->
          output := List.rev unknown @ !output
          (* reversed below with declared fields; unknown keep
             input order after declared fields via final rev of
             the prepended block trick: see encode order note *)
      | Extra_ignore -> ());
      (match List.rev !errors with
      | [] ->
          let declared = List.rev !output in
          (* Extra_allow appended unknown after declared: the
             prepend above puts them first after rev; rotate. *)
          let result =
            match plan.cp_extra with
            | Extra_allow when unknown <> [] ->
                let n_unknown = List.length unknown in
                let rec split n acc = function
                  | xs when n = 0 -> (List.rev acc, xs)
                  | x :: rest -> split (n - 1) (x :: acc) rest
                  | [] -> (List.rev acc, [])
                in
                let unknown_part, declared_part = split n_unknown [] declared in
                declared_part @ unknown_part
            | _ -> declared
          in
          Ok (J.Object result)
      | errs -> Error errs)
  | _ ->
      Error
        [ { ce_field = ""; ce_type = "model_type";
            ce_message = "Input should be a valid dictionary" } ]

(* Encode: emit declared fields present in [values] (wire-keyed)
   in declaration order; absent optional fields are skipped;
   exclude_none drops explicit nulls (model_dump(exclude_none=
   True)); unknown keys follow the plan extra policy. *)
let encode_record ?(exclude_none = false) plan values =
  match values with
  | J.Object obj ->
      let output = ref [] in
      List.iter
        (fun f ->
          match List.assoc_opt f.cf_wire obj with
          | None -> ()
          | Some J.Null when exclude_none -> ()
          | Some v -> output := (f.cf_wire, v) :: !output)
        plan.cp_fields;
      let declared = List.rev !output in
      let unknown =
        List.filter
          (fun (k, _) ->
            not
              (List.exists (fun f -> f.cf_wire = k) plan.cp_fields))
          obj
      in
      (match plan.cp_extra with
      | Extra_allow -> Ok (J.Object (declared @ unknown))
      | Extra_forbid when unknown <> [] ->
          Error
            (List.map
               (fun (k, _) ->
                 { ce_field = k; ce_type = "extra_forbidden";
                   ce_message = "Extra inputs are not permitted" })
               unknown)
      | _ -> Ok (J.Object declared))
  | _ ->
      Error
        [ { ce_field = ""; ce_type = "model_type";
            ce_message = "Input should be a valid dictionary" } ]

(* RootModel[X] is transparent: decode/encode pass the root value
   through unchanged (validation of X is the schema validator's
   job / the wrapped plan's). *)
let decode_root_model value = Ok value
let encode_root_model value = value

(* Open enums: _missing_ minting. _preserve_open_enum rewrites
   class X(Enum) to class X(str, Enum) and appends _missing_:
   non-string values return None (validation error); empty
   string returns None unless allow_empty (CodexErrorInfoValue
   only); any other string mints a pseudo-member whose _name_
   and _value_ are both the wire value. ReasoningEffort /
   ThreadSource / PlanType use their own post-passes with the
   same shape. *)
type open_enum_member =
  | Known_member of string (* declared wire value *)
  | Minted_member of string (* _name_ = _value_ = wire value *)

let open_enums =
  [ ("CodexErrorInfoValue", true); ("DaybreakAvailability", false);
    ("PlanType", false); ("ReasoningEffort", false);
    ("ThreadSource", false) ]

let open_enum_decode ~known_values ~allow_empty value =
  match value with
  | J.String s ->
      if List.mem s known_values then Ok (Known_member s)
      else if s = "" && not allow_empty then
        Error "Input should be a valid enumeration member"
      else Ok (Minted_member s)
  | _ -> Error "Input should be a valid enumeration member"

let open_enum_encode = function
  | Known_member s -> J.String s
  | Minted_member s -> J.String s

(* The one model_validator: AgentMessageModeration._read_display
   (mode="before", injected by _add_answer_display_fallback:
   "Keep items readable and restricted when their display
   instruction is unsupported"). If data is a dict containing
   "moderated" and a non-null "display", display is validated
   against AgentMessageDisplay; on ValidationError the input is
   rewritten to moderated=true, display=None. Otherwise the
   input passes through untouched. *)
let agent_message_moderation_read_display data =
  match data with
  | J.Object obj
    when List.mem_assoc "moderated" obj
         && (match List.assoc_opt "display" obj with
             | Some J.Null | None -> false
             | Some _ -> true) -> (
      let display = List.assoc "display" obj in
      let display_valid =
        match find_document_by_title "AgentMessageModeration" with
        | Some doc -> (
            match validate_definition doc "AgentMessageDisplay" display with
            | Ok _ -> true
            | Error _ -> false)
        | None -> true
      in
      if display_valid then data
      else
        J.Object
          (List.map
             (fun (k, v) ->
               if k = "moderated" then (k, J.Bool true)
               else if k = "display" then (k, J.Null)
               else (k, v))
             obj))
  | _ -> data

(* minimum -> Field(ge=...) numeric constraint (datamodel-codegen
   turns schema minimum into a pydantic ge constraint; 345
   minimum keywords upstream, all on integer/number fields). *)
let ge_constraint_ok minimum value =
  match (minimum, value) with
  | J.Number b, J.Number x -> (
      match (J.json_number_of_string b, J.json_number_of_string x) with
      | Ok bn, Ok xn -> (
          match (J.json_number_as_f64 bn, J.json_number_as_f64 xn) with
          | Some bf, Some xf -> xf >= bf
          | _ -> false)
      | _ -> false)
  | _ -> true

(* ts_number precision codec: exact-integer resolutions decode
   via source text (never float), double via f64, arbitrary
   numbers keep source text (serde_json::Number). *)
type ts_number_value =
  | Ts_int64 of int64
  | Ts_uint64 of string (* source text, may exceed int64 *)
  | Ts_double of float
  | Ts_arbitrary of string

let ts_number_decode (resolution : R.ts_number_resolution) value =
  match value with
  | J.Number text -> (
      match resolution.tsnr_precision with
      | "int64" | "uint32" -> (
          match J.json_number_of_string text with
          | Ok num -> (
              match J.json_number_as_i64 num with
              | Some v -> Ok (Ts_int64 v)
              | None -> Error ("number outside " ^ resolution.tsnr_precision))
          | Error _ -> Error "invalid number")
      | "uint64" -> (
          match J.json_number_of_string text with
          | Ok num when J.json_number_is_u64 num -> Ok (Ts_uint64 text)
          | _ -> Error "number outside uint64")
      | "double" -> (
          match J.json_number_of_string text with
          | Ok num -> (
              match J.json_number_as_f64 num with
              | Some f -> Ok (Ts_double f)
              | None -> Error "invalid number")
          | Error _ -> Error "invalid number")
      | _ -> Ok (Ts_arbitrary text))
  | _ -> Error "expected a number"

let ts_number_encode = function
  | Ts_int64 v -> J.Number (Int64.to_string v)
  | Ts_uint64 text -> J.Number text
  | Ts_double f -> J.float f
  | Ts_arbitrary text -> J.Number text

(* ---------- precomputed exports semantics ----------
   precomputed_exports.rs: two include_bytes! archives (stable /
   experimental), each a zstd frame (descriptor 0x00: no pledged
   content size, no checksum, no dictionary ID -- decode is
   dictionary-free streaming, zstd::stream::decode_all) wrapping
   JSON {"typescript": {path: contents}, "json_schema": {...},
   "internal_json_schema": {...}} with BTreeMap (sorted-path)
   iteration. Error contexts verbatim:
   "decompress precomputed app-server protocol exports",
   "decode precomputed app-server protocol exports". *)

let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"

type generate_ts_options = {
  gto_generate_indices : bool;
  gto_ensure_headers : bool;
  gto_run_prettier : bool;
  gto_experimental_api : bool;
}

let generate_ts_options_default =
  { gto_generate_indices = true;
    gto_ensure_headers = true;
    gto_run_prettier = true;
    gto_experimental_api = false }

type precomputed_exports = {
  pe_typescript : (string * string) list; (* BTreeMap: sorted *)
  pe_json_schema : (string * string) list;
  pe_internal_json_schema : (string * string) list;
}

let string_map_of_json = function
  | J.Object fields ->
      let pairs =
        List.filter_map
          (fun (k, v) -> match v with J.String s -> Some (k, s) | _ -> None)
          fields
      in
      if List.length pairs = List.length fields then
        Ok (List.sort (fun (a, _) (b, _) -> String.compare a b) pairs)
      else Error "decode precomputed app-server protocol exports"
  | _ -> Error "decode precomputed app-server protocol exports"

let decode_precomputed_exports_json text =
  match J.of_string_result text with
  | Error _ -> Error "decode precomputed app-server protocol exports"
  | Ok (J.Object fields) -> (
      let get name =
        match List.assoc_opt name fields with
        | Some v -> string_map_of_json v
        | None -> Error "decode precomputed app-server protocol exports"
      in
      match (get "typescript", get "json_schema", get "internal_json_schema") with
      | Ok ts, Ok js, Ok ijs ->
          Ok
            { pe_typescript = ts;
              pe_json_schema = js;
              pe_internal_json_schema = ijs }
      | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e)
  | Ok _ -> Error "decode precomputed app-server protocol exports"

(* load_exports: decompress (bulk decode via the rollout zstd
   CLI child, dictionary-free as the frame header requires no
   dictionary) then JSON-decode. *)
let load_precompressed_exports compressed =
  match Codex_rollout_filesystem.zstd_decompress compressed with
  | Error _ -> Error "decompress precomputed app-server protocol exports"
  | Ok text -> decode_precomputed_exports_json text

let select_precomputed_entry experimental =
  List.find_opt
    (fun (e : R.precomputed_entry) -> e.pre_experimental = experimental)
    R.precomputed

(* validated_relative_path: empty path or any non-Normal
   component (RootDir, CurDir, ParentDir, Prefix) is rejected
   with "invalid precomputed export path: {path}". *)
let validated_relative_path path =
  if path = "" then Error ("invalid precomputed export path: " ^ path)
  else
    let components = String.split_on_char '/' path in
    if
      List.exists
        (fun c -> c = "" || c = "." || c = "..")
        components
      || (String.length path > 0 && path.[0] = '/')
    then Error ("invalid precomputed export path: " ^ path)
    else Ok path

let is_index_path path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  base = "index.ts"

(* write_typescript_exports plan: (relative_path, contents) in
   BTreeMap order; index.ts skipped unless generate_indices;
   header stripped unless ensure_headers or the file is an
   index (indices always keep archived contents). *)
let typescript_write_plan options exports =
  List.filter_map
    (fun (path, contents) ->
      let index = is_index_path path in
      if index && not options.gto_generate_indices then None
      else
        let contents =
          if options.gto_ensure_headers || index then contents
          else
            let hlen = String.length generated_ts_header in
            if
              String.length contents >= hlen
              && String.sub contents 0 hlen = generated_ts_header
            then String.sub contents hlen (String.length contents - hlen)
            else contents
        in
        Some (path, contents))
    exports.pe_typescript

(* write_exports plan for json_schema / internal_json_schema:
   verbatim contents, BTreeMap order, path validation applied
   at write time (write_export). *)
let json_schema_write_plan exports = exports.pe_json_schema
let internal_json_schema_write_plan exports = exports.pe_internal_json_schema

(* trim_trailing_line_whitespace: per line (split_inclusive
   '\n'), strip trailing spaces/tabs before the newline; the
   final unterminated line is trimmed the same way. Applied to
   every written .ts file after optional prettier. *)
let trim_trailing_line_whitespace content =
  let buf = Buffer.create (String.length content) in
  let n = String.length content in
  let line_start = ref 0 in
  let emit_line upto has_newline =
    let stop = ref upto in
    while
      !stop > !line_start
      && (content.[!stop - 1] = ' ' || content.[!stop - 1] = '\t')
    do
      decr stop
    done;
    Buffer.add_substring buf content !line_start (!stop - !line_start);
    if has_newline then Buffer.add_char buf '\n'
  in
  for i = 0 to n - 1 do
    if content.[i] = '\n' then (
      emit_line i true;
      line_start := i + 1)
  done;
  if !line_start < n then emit_line n false;
  Buffer.contents buf

(* generate_ts / generate_json / generate_internal_json_schema /
   generate_types entry-point selection semantics: experimental
   flag picks the archive; generate_json is stable-only unless
   generate_json_with_experimental; internal schema always
   stable. *)
type export_set = Stable | Experimental

let export_set_for_ts options =
  if options.gto_experimental_api then Experimental else Stable

let export_set_for_json experimental =
  if experimental then Experimental else Stable

let export_set_for_internal_json = Stable
