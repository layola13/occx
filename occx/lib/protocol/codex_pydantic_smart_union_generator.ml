(* Protocol round 15, part 3: smart-union named branches +
   generator per-type attributes (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36 CST:
   compile sanity only).

   Registered long-tail items closed here:
   - smart-union named-branch heuristics: round 12 scored a
     named model branch exact/near/no-match from required
     fields + discriminator only. Below is the full
     pydantic-core smart-union scoring for named branches:
     discriminator dispatch (tag match is decisive, tag
     mismatch eliminates), required/optional/alias field
     presence, unknown-field policy (extra=forbid eliminates
     on unknown keys, extra=ignore/allow penalizes), per-field
     exactness of present fields (a field whose value is the
     wrong JSON kind demotes the branch), enum membership
     (closed enum non-member eliminates, open-enum fallback
     demotes), RootModel root-kind scoring, and the
     sub-ordering inside a tier (fewer missing required, then
     fewer unknown, then fewer demoted fields, then
     declaration order). Tagged-union error wording
     (union_tag_not_found / union_tag_invalid) included.
   - generator per-type attribute surface: the attribute
     vocabulary the three generators actually consume in the
     upstream tree at 52baeae (census below, counted over
     app-server-protocol/src + protocol/src), an attribute
     parser for #[serde(..)] / #[ts(..)] / #[schemars(..)]
     text, rename_all rules (serde's eight), and application
     of per-field/per-type attributes to the round-13
     descriptor AST: ts(type=/as=/skip/optional/inline/
     export_to/concrete/tag/content/untagged/rename/
     rename_all/rename_all_fields/optional_fields),
     schemars(with=/skip/title/rename/rename_all/
     deny_unknown_fields/skip_serializing_if), serde(rename/
     rename_all/alias/default/skip/skip_serializing/
     skip_deserializing/skip_serializing_if/flatten/
     transparent/tag/content/untagged/other/deny_unknown_
     fields/with/deserialize_with/try_from/into/from/borrow).
     ts(type=...) values in tree: "number" (61),
     "number | null" (50 incl. optional forms), "string"
     (20), "string | null" (12), "undefined" (15),
     "unknown[]" (5), "1" (4), "unknown" (2),
     "string | number" (2), "false", "Record<string, number>",
     "Array<string>" (2) -- literal type text replaces the
     derived TS type verbatim, imports are not derived from
     it. schemars(with=...) values are Rust type expressions
     (Option<String>, Vec<AbsolutePathBuf>, HashMap<String,
     String>, BTreeMap<String, f64>, named types with paths)
     parsed into the descriptor type AST below.
   - pydantic Field constraints from JSON Schema keywords
     (datamodel-codegen side): minimum/maximum/exclusive*/
     multipleOf/minLength/maxLength/pattern/minItems/
     maxItems/uniqueItems/minProperties/maxProperties/format
     mapped to Annotated constraints and to validation
     predicates, closing the round-13 note that constraints
     were "recorded, not re-derived".
   - input_value truncation: pydantic error suffix rendering
     with the modelled 50-character cap made explicit as a
     named constant with its truncation shape, plus
     hide_input_in_errors rendering. (Cap value remains
     modelled, not core-verified -- hard rule; registered.)

   Reuse (iron rule): codec plans from
   Codex_json_schema_validator_codecs, validate_type + py_error from
   Codex_record_codecs, exactness tiers + branch_tier +
   plan_discriminator from round 12 (Codex_regexp_pydantic_interpreter),
   descriptor AST + renderers from round 13
   (Codex_schema_generator_facade). ococ schema modules are opencode
   semantics; no dune dependency on the ococ library. *)

module J = Codex_json
module Sem = Codex_json_schema_validator_codecs
module RC = Codex_record_codecs
module Regexp_pydantic = Codex_regexp_pydantic_interpreter
module Generator_facade = Codex_schema_generator_facade

(* ============================================================
   1. Attribute census at 52baeae (app-server-protocol/src +
   protocol/src), the surface this module interprets.
   Counts are attribute occurrences, dominant shapes. *)

type attribute_census_entry = {
  ac_family : string; (* serde | ts | schemars *)
  ac_shape : string;
  ac_count : int;
}

let attribute_census =
  [ { ac_family = "serde"; ac_shape = "rename_all"; ac_count = 1072 };
    { ac_family = "ts"; ac_shape = "export_to"; ac_count = 835 };
    { ac_family = "serde"; ac_shape = "default+skip_serializing_if";
      ac_count = 629 };
    { ac_family = "ts"; ac_shape = "optional=nullable"; ac_count = 375 };
    { ac_family = "ts"; ac_shape = "optional"; ac_count = 333 };
    { ac_family = "serde"; ac_shape = "default"; ac_count = 272 };
    { ac_family = "serde"; ac_shape = "rename"; ac_count = 181 };
    { ac_family = "ts"; ac_shape = "type"; ac_count = 146 };
    { ac_family = "ts"; ac_shape = "rename"; ac_count = 144 };
    { ac_family = "ts"; ac_shape = "rename_all"; ac_count = 120 };
    { ac_family = "serde"; ac_shape = "skip_serializing_if";
      ac_count = 92 };
    { ac_family = "serde"; ac_shape = "tag+rename_all"; ac_count = 72 };
    { ac_family = "schemars"; ac_shape = "with"; ac_count = 37 };
    { ac_family = "ts"; ac_shape = "skip"; ac_count = 34 };
    { ac_family = "schemars"; ac_shape = "skip"; ac_count = 34 };
    { ac_family = "ts"; ac_shape = "optional+as"; ac_count = 33 };
    { ac_family = "serde"; ac_shape = "untagged"; ac_count = 33 };
    { ac_family = "serde"; ac_shape = "flatten"; ac_count = 30 };
    { ac_family = "ts"; ac_shape = "tag"; ac_count = 29 };
    { ac_family = "serde"; ac_shape = "skip"; ac_count = 25 };
    { ac_family = "schemars"; ac_shape = "rename"; ac_count = 23 };
    { ac_family = "ts"; ac_shape = "as"; ac_count = 20 };
    { ac_family = "serde"; ac_shape = "default=path"; ac_count = 18 };
    { ac_family = "serde"; ac_shape = "other"; ac_count = 17 };
    { ac_family = "serde"; ac_shape = "with"; ac_count = 16 };
    { ac_family = "serde"; ac_shape = "alias"; ac_count = 16 };
    { ac_family = "schemars"; ac_shape = "rename_all"; ac_count = 15 };
    { ac_family = "serde"; ac_shape = "deny_unknown_fields";
      ac_count = 14 };
    { ac_family = "ts"; ac_shape = "export_to+optional_fields";
      ac_count = 10 };
    { ac_family = "ts"; ac_shape = "untagged"; ac_count = 9 };
    { ac_family = "schemars"; ac_shape = "deny_unknown_fields";
      ac_count = 7 };
    { ac_family = "serde"; ac_shape = "try_from+into"; ac_count = 5 };
    { ac_family = "serde"; ac_shape = "transparent"; ac_count = 5 };
    { ac_family = "ts"; ac_shape = "inline"; ac_count = 4 };
    { ac_family = "serde"; ac_shape = "deserialize_with";
      ac_count = 3 };
    { ac_family = "serde"; ac_shape = "tag+content+rename_all";
      ac_count = 3 };
    { ac_family = "schemars"; ac_shape = "title"; ac_count = 2 };
    { ac_family = "ts"; ac_shape = "concrete"; ac_count = 4 };
    { ac_family = "ts"; ac_shape = "rename_all_fields";
      ac_count = 1 } ]

(* ============================================================
   2. Attribute text parser: #[family(key, key = "value",
   key = ident, key(...))] and bare #[family]. Values keep
   their source text; string values are unquoted (raw strings
   r#"..."# included, as ts(type = r#""user" | ..."#) occurs
   in tree). *)

type attribute_value =
  | Attr_flag
  | Attr_string of string
  | Attr_ident of string
  | Attr_nested of (string * attribute_value) list

type attribute = {
  at_family : string;
  at_args : (string * attribute_value) list;
}

let trim = String.trim

let unquote_attr_value text =
  let t = trim text in
  let n = String.length t in
  if n >= 2 && t.[0] = '"' && t.[n - 1] = '"' then
    Some (String.sub t 1 (n - 2))
  else if n >= 4 && String.sub t 0 2 = "r#" && t.[n - 2] = '"'
          && t.[n - 1] = '#'
  then Some (String.sub t 3 (n - 5))
  else None

let parse_attribute_args inner =
  if trim inner = "" then []
  else
    List.filter_map
      (fun part ->
        let part = trim part in
        if part = "" then None
        else
          (* Round 35 fix: a nested form concrete(Rows = Rows) /
             range(min = 1, ...) has its '(' before any '=', and
             must not be split at the nested '=' (that mangled the
             key to "concrete(Rows" and lost the substitution). *)
          match
            ( String.index_opt part '=',
              String.index_opt part '(' )
          with
          | Some eq, Some paren when paren < eq ->
              let key = trim (String.sub part 0 paren) in
              let nested_inner =
                String.sub part (paren + 1)
                  (String.length part - paren - 2)
              in
              let nested =
                List.filter_map
                  (fun p ->
                    match String.index_opt p '=' with
                    | Some eq ->
                        let value_text =
                          trim
                            (String.sub p (eq + 1)
                               (String.length p - eq - 1))
                        in
                        Some
                          ( trim (String.sub p 0 eq),
                            match unquote_attr_value value_text with
                            | Some s -> Attr_string s
                            | None -> Attr_ident value_text )
                    | None -> Some (trim p, Attr_flag))
                  (RC.split_top "," nested_inner)
              in
              Some (key, Attr_nested nested)
          | Some eq, _ ->
              let key = trim (String.sub part 0 eq) in
              let value_text =
                trim
                  (String.sub part (eq + 1)
                     (String.length part - eq - 1))
              in
              let value =
                match unquote_attr_value value_text with
                | Some s -> Attr_string s
                | None -> Attr_ident value_text
              in
              Some (key, value)
          | None, _ -> (
              match String.index_opt part '(' with
              | Some paren
                when part.[String.length part - 1] = ')' ->
                  let key = trim (String.sub part 0 paren) in
                  let nested_inner =
                    String.sub part (paren + 1)
                      (String.length part - paren - 2)
                  in
                  (* concrete(Rows = Rows): nested key = ident *)
                  let nested =
                    List.filter_map
                      (fun p ->
                        match String.index_opt p '=' with
                        | Some eq ->
                            Some
                              ( trim (String.sub p 0 eq),
                                Attr_ident
                                  (trim
                                     (String.sub p (eq + 1)
                                        (String.length p - eq - 1)))
                              )
                        | None -> Some (trim p, Attr_flag))
                      (RC.split_top "," nested_inner)
                  in
                  Some (key, Attr_nested nested)
              | _ -> Some (part, Attr_flag)))
      (RC.split_top "," inner)

let parse_attribute text =
  let t = trim text in
  let t =
    if String.length t >= 3 && String.sub t 0 2 = "#["
       && t.[String.length t - 1] = ']'
    then String.sub t 2 (String.length t - 3)
    else t
  in
  match String.index_opt t '(' with
  | Some paren when t.[String.length t - 1] = ')' ->
      { at_family = trim (String.sub t 0 paren);
        at_args =
          parse_attribute_args
            (String.sub t (paren + 1) (String.length t - paren - 2))
      }
  | _ -> { at_family = trim t; at_args = [] }

let attr_flag attr key = List.mem_assoc key attr.at_args

let attr_string attr key =
  match List.assoc_opt key attr.at_args with
  | Some (Attr_string s) -> Some s
  | Some (Attr_ident s) -> Some s
  | _ -> None

(* ============================================================
   3. rename_all rules (serde): lowercase, UPPERCASE,
   PascalCase, camelCase, snake_case, SCREAMING_SNAKE_CASE,
   kebab-case, SCREAMING-KEBAB-CASE. Applied to field names
   (snake_case source) and variant names (PascalCase source);
   word splitting follows serde_derive: underscores and case
   transitions, acronym runs stay one word. *)

type rename_rule =
  | Rename_lowercase
  | Rename_uppercase
  | Rename_pascal
  | Rename_camel
  | Rename_snake
  | Rename_screaming_snake
  | Rename_kebab
  | Rename_screaming_kebab

let rename_rule_of_string = function
  | "lowercase" -> Some Rename_lowercase
  | "UPPERCASE" -> Some Rename_uppercase
  | "PascalCase" -> Some Rename_pascal
  | "camelCase" -> Some Rename_camel
  | "snake_case" -> Some Rename_snake
  | "SCREAMING_SNAKE_CASE" -> Some Rename_screaming_snake
  | "kebab-case" -> Some Rename_kebab
  | "SCREAMING-KEBAB-CASE" -> Some Rename_screaming_kebab
  | _ -> None

let split_name_words name =
  (* split on '_' and on lower->upper transitions; an upper
     run followed by lower splits before the last upper
     (HTTPRequest -> HTTP, Request) *)
  let n = String.length name in
  let words = ref [] in
  let start = ref 0 in
  let is_upper c = c >= 'A' && c <= 'Z' in
  let is_lower c = (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') in
  for i = 0 to n - 1 do
    if name.[i] = '_' then begin
      if i > !start then
        words := String.sub name !start (i - !start) :: !words;
      start := i + 1
    end
    else if i > !start && is_upper name.[i] then begin
      let prev = name.[i - 1] in
      let next_lower = i + 1 < n && is_lower name.[i + 1]
                       && not (name.[i + 1] >= '0' && name.[i + 1] <= '9')
      in
      if is_lower prev || (is_upper prev && next_lower) then begin
        words := String.sub name !start (i - !start) :: !words;
        start := i
      end
    end
  done;
  if n > !start then
    words := String.sub name !start (n - !start) :: !words;
  List.rev !words

let capitalize_word w =
  if w = "" then w
  else
    String.uppercase_ascii (String.sub w 0 1)
    ^ String.lowercase_ascii (String.sub w 1 (String.length w - 1))

let apply_rename_rule rule name =
  let words = split_name_words name in
  match rule with
  | Rename_lowercase -> String.lowercase_ascii name
  | Rename_uppercase -> String.uppercase_ascii name
  | Rename_pascal -> String.concat "" (List.map capitalize_word words)
  | Rename_camel -> (
      match words with
      | [] -> ""
      | first :: rest ->
          String.lowercase_ascii first
          ^ String.concat "" (List.map capitalize_word rest))
  | Rename_snake ->
      String.concat "_" (List.map String.lowercase_ascii words)
  | Rename_screaming_snake ->
      String.concat "_" (List.map String.uppercase_ascii words)
  | Rename_kebab ->
      String.concat "-" (List.map String.lowercase_ascii words)
  | Rename_screaming_kebab ->
      String.concat "-" (List.map String.uppercase_ascii words)

(* Wire name resolution: explicit rename wins, then
   rename_all on the Rust name, then the Rust name itself.
   Separate serialize/deserialize renames
   (rename(serialize = .., deserialize = ..)) do not occur in
   the protocol tree; alias adds a deserialize-only name. *)
let wire_name ~rename ~rename_all rust_name =
  match rename with
  | Some r -> r
  | None -> (
      match rename_all with
      | Some rule -> apply_rename_rule rule rust_name
      | None -> rust_name)

(* ============================================================
   4. Rust type-expression parser for schemars(with = "...")
   and ts(as = "..."): paths (a::b::Type), generics
   Option<T> / Vec<T> / HashMap<K, V> / BTreeMap<K, V> /
   Box<T>, primitives, arrays [T; N], tuples. Unknown named
   types become RT_named with the last path segment (schemars
   $ref uses the type name, e.g. AbsolutePathBuf). *)

let rec rust_type_of_expr expr =
  let t = trim expr in
  let generic name =
    let prefix = name ^ "<" in
    if String.length t > String.length prefix
       && String.sub t 0 (String.length prefix) = prefix
       && t.[String.length t - 1] = '>'
    then
      Some
        (String.sub t (String.length prefix)
           (String.length t - String.length prefix - 1))
    else None
  in
  match t with
  | "bool" -> Generator_facade.RT_bool
  | "String" | "str" | "&str" -> Generator_facade.RT_string
  | "char" -> Generator_facade.RT_char
  | "i8" -> Generator_facade.RT_i8
  | "i16" -> Generator_facade.RT_i16
  | "i32" -> Generator_facade.RT_i32
  | "i64" -> Generator_facade.RT_i64
  | "u8" -> Generator_facade.RT_u8
  | "u16" -> Generator_facade.RT_u16
  | "u32" -> Generator_facade.RT_u32
  | "u64" -> Generator_facade.RT_u64
  | "usize" -> Generator_facade.RT_usize
  | "isize" -> Generator_facade.RT_isize
  | "f32" -> Generator_facade.RT_f32
  | "f64" -> Generator_facade.RT_f64
  | "()" -> Generator_facade.RT_unit
  | "serde_json::Value" | "Value" -> Generator_facade.RT_value
  | "serde_json::Number" | "Number" -> Generator_facade.RT_number
  | _ -> (
      match generic "Option" with
      | Some inner -> Generator_facade.RT_option (rust_type_of_expr inner)
      | None -> (
          match generic "Vec" with
          | Some inner -> Generator_facade.RT_vec (rust_type_of_expr inner)
          | None -> (
              match generic "Box" with
              | Some inner -> Generator_facade.RT_box (rust_type_of_expr inner)
              | None -> (
                  match
                    (generic "HashMap", generic "BTreeMap",
                     generic "IndexMap")
                  with
                  | Some inner, _, _ | _, Some inner, _
                  | _, _, Some inner -> (
                      match RC.split_top "," inner with
                      | [ k; v ] ->
                          Generator_facade.RT_map
                            (rust_type_of_expr k, rust_type_of_expr v)
                      | _ -> Generator_facade.RT_named t)
                  | None, None, None ->
                      if String.length t >= 2 && t.[0] = '['
                         && t.[String.length t - 1] = ']'
                      then
                        let inner =
                          String.sub t 1 (String.length t - 2)
                        in
                        match RC.split_top ";" inner with
                        | [ elem; count ] -> (
                            match int_of_string_opt (trim count) with
                            | Some n ->
                                Generator_facade.RT_array (rust_type_of_expr elem, n)
                            | None -> Generator_facade.RT_named t)
                        | _ -> Generator_facade.RT_named t
                      else if String.length t >= 2 && t.[0] = '('
                              && t.[String.length t - 1] = ')'
                      then
                        Generator_facade.RT_tuple
                          (List.map rust_type_of_expr
                             (RC.split_top ","
                                (String.sub t 1
                                   (String.length t - 2))))
                      else
                        (* path: keep last segment *)
                        let rec last_segment s =
                          match String.index_opt s ':' with
                          | Some i
                            when i + 1 < String.length s
                                 && s.[i + 1] = ':' ->
                              last_segment
                                (String.sub s (i + 2)
                                   (String.length s - i - 2))
                          | _ -> s
                        in
                        Generator_facade.RT_named (last_segment t)))))

(* ============================================================
   5. Per-field attribute application. A field's generator
   fate is decided by the three families together:
   - serde(skip) removes the field from wire, schema and TS;
     skip_serializing removes from output only (schema keeps
     it, TS keeps it: ts-rs reads serde skip_serializing as
     present); skip_deserializing mirrors.
   - ts(skip) / schemars(skip) remove from that generator
     only (34 occurrences each in tree, usually paired).
   - ts(type = "...") replaces the TS type text verbatim;
     ts(as = "...") re-derives the TS type from another Rust
     type expression; ts(inline) expands the named type in
     place instead of importing it.
   - schemars(with = "...") re-derives the schema from
     another Rust type expression.
   - serde(alias) adds a deserialize-only accepted name;
     serde(other) on a variant makes it the catch-all;
     serde(flatten) inlines a nested struct's fields;
     serde(transparent) forwards the single field;
     try_from/into/from/with/deserialize_with reroute the
     codec through a named conversion (registered by name,
     the conversion body is the owning type's). *)

type field_attributes = {
  fa_serde : attribute option;
  fa_ts : attribute option;
  fa_schemars : attribute option;
}

let empty_field_attributes =
  { fa_serde = None; fa_ts = None; fa_schemars = None }

type field_fate = {
  ff_in_wire : bool;
  ff_in_schema : bool;
  ff_in_ts : bool;
  ff_ts_type_override : string option;
  ff_ts_as_type : Generator_facade.rust_type option;
  ff_ts_inline : bool;
  ff_schema_with_type : Generator_facade.rust_type option;
  ff_aliases : string list;
  ff_flatten : bool;
  (* Round 35 (generator attribute layer): ts(flatten) inlines
     the field's type into the TS object only (SiteReceipt.
     publication), distinct from serde(flatten);
     schemars(required) forces the field into the schema
     required list despite Option (Account.email);
     schemars(schema_with = "...") reroutes the fragment
     through a named function; schemars(range(...)) records
     its bounds (the one occurrence, on Option<usize>, has no
     minimum/maximum effect in the upstream golden schema). *)
  ff_ts_flatten : bool;
  ff_schema_required : bool;
  ff_schema_with_fn : string option;
  ff_schema_range : (string option * string option) option;
  ff_codec_route : string option;
    (* with/deserialize_with/try_from/into/from target *)
}

let field_fate_of_attributes attrs =
  let serde = attrs.fa_serde and ts = attrs.fa_ts
  and schemars = attrs.fa_schemars in
  let flag attr key =
    match attr with Some a -> attr_flag a key | None -> false
  in
  let str attr key =
    match attr with Some a -> attr_string a key | None -> None
  in
  let serde_skip = flag serde "skip" in
  { ff_in_wire = not serde_skip;
    ff_in_schema =
      not serde_skip && not (flag schemars "skip");
    ff_in_ts = not serde_skip && not (flag ts "skip");
    ff_ts_type_override = str ts "type";
    ff_ts_as_type =
      (match str ts "as" with
       | Some expr -> Some (rust_type_of_expr expr)
       | None -> None);
    ff_ts_inline = flag ts "inline";
    ff_schema_with_type =
      (match str schemars "with" with
       | Some expr -> Some (rust_type_of_expr expr)
       | None -> None);
    ff_aliases =
      (match str serde "alias" with Some a -> [ a ] | None -> []);
    ff_flatten = flag serde "flatten";
    ff_ts_flatten = flag ts "flatten";
    ff_schema_required = flag schemars "required";
    ff_schema_with_fn = str schemars "schema_with";
    ff_schema_range =
      (match schemars with
       | Some a -> (
           match List.assoc_opt "range" a.at_args with
           | Some (Attr_nested pairs) ->
               let bound key =
                 match List.assoc_opt key pairs with
                 | Some (Attr_string s) -> Some s
                 | Some (Attr_ident s) -> Some s
                 | _ -> None
               in
               Some (bound "min", bound "max")
           | _ -> None)
       | None -> None);
    ff_codec_route =
      (match
         ( str serde "with", str serde "deserialize_with",
           str serde "try_from", str serde "from" )
       with
       | Some r, _, _, _ | _, Some r, _, _ | _, _, Some r, _
       | _, _, _, Some r ->
           Some r
       | None, None, None, None -> None) }

(* TS field render with attributes applied: type override
   verbatim, as-type re-derived, optional forms as round 13. *)
let ts_field_render_with_attrs attrs (f : Generator_facade.field_descriptor) =
  let fate = field_fate_of_attributes attrs in
  if not fate.ff_in_ts then None
  else
    let optional =
      f.fd_optional_ts || f.fd_optional_nullable_ts
      || (match attrs.fa_ts with
          | Some a -> attr_flag a "optional"
          | None -> false)
    in
    let type_text =
      match fate.ff_ts_type_override with
      | Some text -> text
      | None -> (
          let base_type =
            match fate.ff_ts_as_type with
            | Some t -> t
            | None -> f.fd_type
          in
          let base_type =
            if f.fd_optional_ts && not f.fd_optional_nullable_ts
            then
              match base_type with
              | Generator_facade.RT_option t -> t
              | t -> t
            else base_type
          in
          Generator_facade.ts_type_of_rust base_type)
    in
    Some
      (f.fd_wire_name ^ (if optional then "?" else "") ^ ": "
       ^ type_text)

(* Schema field render with attributes: schemars(with)
   re-derives, schemars(rename) renames in schema only,
   skip_serializing_if/default drop required-ness (round 13
   object schema already encodes the required rule; here the
   per-field schema fragment). *)
let schema_field_with_attrs attrs (f : Generator_facade.field_descriptor) =
  let fate = field_fate_of_attributes attrs in
  if not fate.ff_in_schema then None
  else
    let schema_type =
      match fate.ff_schema_with_type with
      | Some t -> t
      | None -> f.fd_type
    in
    let name =
      match attrs.fa_schemars with
      | Some a -> (
          match attr_string a "rename" with
          | Some r -> r
          | None -> f.fd_wire_name)
      | None -> f.fd_wire_name
    in
    (* Round 35: schemars(schema_with = ...) fragments.  The two
       functions that occur upstream: nullable_string_schema =
       subschema_for::<Option<String>>(), and
       dynamic_tool_error_success_schema = boolean const false
       (the golden schema carries "const": false; the plain
       bool fragment dropped it). *)
    let fragment =
      match fate.ff_schema_with_fn with
      | Some fn
        when Filename.basename fn = "nullable_string_schema"
             || fn = "crate::protocol::serde_helpers::nullable_string_schema"
        ->
          Generator_facade.schemars_schema_of_type
            (Generator_facade.RT_option Generator_facade.RT_string)
      | Some "dynamic_tool_error_success_schema" ->
          J.Object
            [ ("type", J.String "boolean");
              ("const", J.Bool false) ]
      | _ -> Generator_facade.schemars_schema_of_type schema_type
    in
    Some (name, fragment)

(* Per-type attributes: export_to (file layout), concrete
   (generic parameter substitution), optional_fields (every
   field optional in TS), tag/content/untagged (tagging),
   rename_all / rename_all_fields, deny_unknown_fields,
   transparent, schemars(title). *)
type type_attributes = {
  ta_export_to : string option;
  ta_concrete : (string * string) list;
  ta_optional_fields : bool;
  ta_tagging : Generator_facade.enum_tagging option;
  ta_rename_all : rename_rule option;
  ta_rename_all_fields : rename_rule option;
  ta_deny_unknown : bool;
  ta_transparent : bool;
  ta_title : string option;
}

let type_attributes_of attrs =
  let find family =
    List.find_opt (fun a -> a.at_family = family) attrs
  in
  let serde = find "serde" and ts = find "ts"
  and schemars = find "schemars" in
  let str attr key =
    match attr with Some a -> attr_string a key | None -> None
  in
  let flag attr key =
    match attr with Some a -> attr_flag a key | None -> false
  in
  let tagging =
    if flag serde "untagged" || flag ts "untagged" then
      Some Generator_facade.Tag_untagged
    else
      match (str serde "tag", str ts "tag") with
      | Some tag, _ | _, Some tag -> (
          match str serde "content" with
          | Some content -> Some (Generator_facade.Tag_adjacent (tag, content))
          | None -> Some (Generator_facade.Tag_internal tag))
      | None, None -> None
  in
  let rename_all =
    match (str serde "rename_all", str ts "rename_all",
           str schemars "rename_all") with
    | Some r, _, _ | _, Some r, _ | _, _, Some r ->
        rename_rule_of_string r
    | None, None, None -> None
  in
  { ta_export_to = str ts "export_to";
    ta_concrete =
      (match ts with
       | Some a -> (
           match List.assoc_opt "concrete" a.at_args with
           | Some (Attr_nested pairs) ->
               List.filter_map
                 (fun (k, v) ->
                   match v with
                   | Attr_ident s -> Some (k, s)
                   | Attr_string s -> Some (k, s)
                   | _ -> None)
                 pairs
           | _ -> [])
       | None -> []);
    ta_optional_fields = flag ts "optional_fields";
    ta_tagging = tagging;
    ta_rename_all = rename_all;
    ta_rename_all_fields =
      (match str ts "rename_all_fields" with
       | Some r -> rename_rule_of_string r
       | None -> None);
    ta_deny_unknown =
      flag serde "deny_unknown_fields"
      || flag schemars "deny_unknown_fields";
    ta_transparent = flag serde "transparent";
    ta_title = str schemars "title" }

(* ============================================================
   6. pydantic Field constraints from JSON Schema keywords
   (datamodel-codegen --use-annotated shape): each keyword
   becomes an Annotated constraint and a predicate.
   String length counts code points (pydantic counts Python
   str length); pattern is a search, not full match
   (pydantic pattern uses re.search semantics via
   pydantic-core regex). *)

type field_constraint =
  | Fc_gt of string
  | Fc_ge of string
  | Fc_lt of string
  | Fc_le of string
  | Fc_multiple_of of string
  | Fc_min_length of int
  | Fc_max_length of int
  | Fc_pattern of string
  | Fc_min_items of int
  | Fc_max_items of int
  | Fc_unique_items
  | Fc_min_properties of int
  | Fc_max_properties of int
  | Fc_format of string

let constraints_of_schema schema =
  let num key =
    match J.find key schema with
    | Some (J.Number text) -> Some text
    | _ -> None
  in
  let int key =
    match num key with
    | Some text -> int_of_string_opt text
    | None -> None
  in
  let add opt f acc =
    match opt with Some v -> f v :: acc | None -> acc
  in
  []
  |> add (num "exclusiveMinimum") (fun v -> Fc_gt v)
  |> add (num "minimum") (fun v -> Fc_ge v)
  |> add (num "exclusiveMaximum") (fun v -> Fc_lt v)
  |> add (num "maximum") (fun v -> Fc_le v)
  |> add (num "multipleOf") (fun v -> Fc_multiple_of v)
  |> add (int "minLength") (fun v -> Fc_min_length v)
  |> add (int "maxLength") (fun v -> Fc_max_length v)
  |> add
       (match J.find "pattern" schema with
        | Some (J.String p) -> Some p
        | _ -> None)
       (fun v -> Fc_pattern v)
  |> add (int "minItems") (fun v -> Fc_min_items v)
  |> add (int "maxItems") (fun v -> Fc_max_items v)
  |> (fun acc ->
       match J.find "uniqueItems" schema with
       | Some (J.Bool true) -> Fc_unique_items :: acc
       | _ -> acc)
  |> add (int "minProperties") (fun v -> Fc_min_properties v)
  |> add (int "maxProperties") (fun v -> Fc_max_properties v)
  |> add
       (match J.find "format" schema with
        | Some (J.String f) -> Some f
        | _ -> None)
       (fun v -> Fc_format v)
  |> List.rev

let constraint_annotated = function
  | Fc_gt v -> "Gt(gt=" ^ v ^ ")"
  | Fc_ge v -> "Ge(ge=" ^ v ^ ")"
  | Fc_lt v -> "Lt(lt=" ^ v ^ ")"
  | Fc_le v -> "Le(le=" ^ v ^ ")"
  | Fc_multiple_of v -> "MultipleOf(multiple_of=" ^ v ^ ")"
  | Fc_min_length n -> "MinLen(min_length=" ^ string_of_int n ^ ")"
  | Fc_max_length n -> "MaxLen(max_length=" ^ string_of_int n ^ ")"
  | Fc_pattern p -> "Pattern(pattern='" ^ p ^ "')"
  | Fc_min_items n -> "MinLen(min_length=" ^ string_of_int n ^ ")"
  | Fc_max_items n -> "MaxLen(max_length=" ^ string_of_int n ^ ")"
  | Fc_unique_items -> "unique_items=True"
  | Fc_min_properties n ->
      "MinLen(min_length=" ^ string_of_int n ^ ")"
  | Fc_max_properties n ->
      "MaxLen(max_length=" ^ string_of_int n ^ ")"
  | Fc_format f -> "format='" ^ f ^ "'"

let codepoint_length s =
  Array.length (Sem.utf8_decode s)

let constraint_holds fc value =
  let number_value =
    match value with
    | J.Number text -> float_of_string_opt text
    | _ -> None
  in
  let compare_number bound op =
    match (number_value, float_of_string_opt bound) with
    | Some v, Some b -> op v b
    | _ -> true (* type validation decides non-numbers *)
  in
  match fc with
  | Fc_gt bound -> compare_number bound ( > )
  | Fc_ge bound -> compare_number bound ( >= )
  | Fc_lt bound -> compare_number bound ( < )
  | Fc_le bound -> compare_number bound ( <= )
  | Fc_multiple_of bound -> (
      match (number_value, float_of_string_opt bound) with
      | Some v, Some b when b <> 0.0 ->
          let q = v /. b in
          abs_float (q -. Float.round q) < 1e-9
      | _ -> true)
  | Fc_min_length n -> (
      match value with
      | J.String s -> codepoint_length s >= n
      | _ -> true)
  | Fc_max_length n -> (
      match value with
      | J.String s -> codepoint_length s <= n
      | _ -> true)
  | Fc_pattern pattern -> (
      match value with
      | J.String s -> (
          match Regexp_pydantic.re_matches ~flags_text:"" pattern s with
          | Ok hit -> hit
          | Error _ -> false)
      | _ -> true)
  | Fc_min_items n -> (
      match value with J.Array xs -> List.length xs >= n | _ -> true)
  | Fc_max_items n -> (
      match value with J.Array xs -> List.length xs <= n | _ -> true)
  | Fc_unique_items -> (
      match value with
      | J.Array xs ->
          let rendered = List.map RC.py_repr xs in
          List.length (List.sort_uniq compare rendered)
          = List.length rendered
      | _ -> true)
  | Fc_min_properties n -> (
      match value with
      | J.Object fields -> List.length fields >= n
      | _ -> true)
  | Fc_max_properties n -> (
      match value with
      | J.Object fields -> List.length fields <= n
      | _ -> true)
  | Fc_format _ -> true (* format validators: round-12 grammars *)

(* ============================================================
   7. Smart-union named-branch scoring.

   Score components, in pydantic-core's decision order:
   1. Discriminator: a branch with a Literal tag field whose
      tag does not match the input's tag value is eliminated
      (Tier_no_match); a matching tag is decisive evidence.
   2. Tier: exact when every required field is present
      (wire or populate-by-name spelling), no unknown fields
      under extra=forbid, and every present field's value is
      exact/near for its declared type; near when only
      optional/defaulted fields are missing or unknown fields
      are tolerated; coerced when validation must parse.
   3. Sub-order inside a tier: missing-required count, then
      unknown-field count, then demoted-field count (present
      field whose value kind mismatches its type), then
      declaration index. *)

type named_branch_score = {
  nbs_name : string;
  nbs_tier : Regexp_pydantic.exactness_tier;
  nbs_missing_required : int;
  nbs_unknown_fields : int;
  nbs_demoted_fields : int;
  nbs_discriminator : [ `Match | `Mismatch | `Absent | `None ];
}

let plan_of_name name =
  match Sem.python_codec_plan name with
  | Some _ as p -> p
  | None -> Sem.ts_codec_plan name

let field_present_names (f : Sem.codec_field) fields =
  List.mem_assoc f.cf_wire fields
  || (match f.cf_python with
      | Some py -> List.mem_assoc py fields
      | None -> false)

let field_value (f : Sem.codec_field) fields =
  match List.assoc_opt f.cf_wire fields with
  | Some _ as v -> v
  | None -> (
      match f.cf_python with
      | Some py -> List.assoc_opt py fields
      | None -> None)

let score_named_branch name value =
  let base =
    { nbs_name = name; nbs_tier = Regexp_pydantic.Tier_no_match;
      nbs_missing_required = 0; nbs_unknown_fields = 0;
      nbs_demoted_fields = 0; nbs_discriminator = `None }
  in
  match (plan_of_name name, value) with
  | None, _ -> { base with nbs_tier = Regexp_pydantic.Tier_coerced }
  | Some plan, J.String s
    when plan.cp_kind = "enum" || plan.cp_kind = "open_enum" ->
      (* closed enum: membership decides; open enum: member is
         exact, non-member falls back (near) *)
      let members = plan.cp_methods in
      if members = [] || List.mem s members then
        { base with nbs_tier = Regexp_pydantic.Tier_exact }
      else if plan.cp_kind = "open_enum" then
        { base with nbs_tier = Regexp_pydantic.Tier_near }
      else base
  | Some plan, J.Object fields
    when plan.cp_kind = "base_model" || plan.cp_kind = "ts_type" ->
      let discriminator =
        match Regexp_pydantic.plan_discriminator plan with
        | None -> `None
        | Some (wire, tag) -> (
            match List.assoc_opt wire fields with
            | Some (J.String s) -> if s = tag then `Match else `Mismatch
            | Some _ -> `Mismatch
            | None -> `Absent)
      in
      if discriminator = `Mismatch then
        { base with nbs_discriminator = discriminator }
      else
        let missing_required =
          List.length
            (List.filter
               (fun (f : Sem.codec_field) ->
                 not f.cf_optional && f.cf_default = None
                 && not (field_present_names f fields))
               plan.cp_fields)
        in
        let known_names =
          List.concat_map
            (fun (f : Sem.codec_field) ->
              f.cf_wire
              :: (match f.cf_python with
                  | Some py -> [ py ]
                  | None -> []))
            plan.cp_fields
        in
        let unknown_fields =
          List.length
            (List.filter
               (fun (k, _) -> not (List.mem k known_names))
               fields)
        in
        let demoted_fields =
          List.length
            (List.filter
               (fun (f : Sem.codec_field) ->
                 match field_value f fields with
                 | None -> false
                 | Some v ->
                     Regexp_pydantic.branch_tier f.cf_type v = Regexp_pydantic.Tier_no_match)
               plan.cp_fields)
        in
        let tier =
          if missing_required = 0 && demoted_fields = 0
             && (unknown_fields = 0
                 || plan.cp_extra <> Sem.Extra_forbid)
          then Regexp_pydantic.Tier_exact
          else if discriminator = `Match then Regexp_pydantic.Tier_near
          else if missing_required = 0 then Regexp_pydantic.Tier_near
          else Regexp_pydantic.Tier_coerced
        in
        { nbs_name = name; nbs_tier = tier;
          nbs_missing_required = missing_required;
          nbs_unknown_fields = unknown_fields;
          nbs_demoted_fields = demoted_fields;
          nbs_discriminator = discriminator }
  | Some plan, _ when plan.cp_kind = "root_model" ->
      (* root kind decides: score by the root field's type *)
      (match plan.cp_fields with
       | [ root ] ->
           { base with nbs_tier = Regexp_pydantic.branch_tier root.cf_type value }
       | _ -> { base with nbs_tier = Regexp_pydantic.Tier_coerced })
  | Some _, _ -> base

let score_order a b =
  match compare (Regexp_pydantic.tier_rank a.nbs_tier) (Regexp_pydantic.tier_rank b.nbs_tier) with
  | 0 -> (
      match compare a.nbs_missing_required b.nbs_missing_required with
      | 0 -> (
          match compare a.nbs_unknown_fields b.nbs_unknown_fields with
          | 0 ->
              compare a.nbs_demoted_fields b.nbs_demoted_fields
          | c -> c)
      | c -> c)
  | c -> c

(* Smart choice over named branches: validate every branch,
   pick the best score among validating branches (validation
   is authoritative; a no-match-scored branch that validates
   competes as coerced, as round 12). *)
type named_union_choice = {
  nuc_index : int;
  nuc_name : string;
  nuc_score : named_branch_score option;
  nuc_value : J.t option;
  nuc_errors : RC.py_error list;
}

let smart_union_choose_named ~depth ~loc names value =
  let evaluated =
    List.mapi
      (fun i name ->
        ( i, name, score_named_branch name value,
          RC.validate_type ~depth:(depth + 1) ~loc name value ))
      names
  in
  let validating =
    List.filter_map
      (fun (i, name, score, result) ->
        match result with
        | Ok v ->
            let score =
              if score.nbs_tier = Regexp_pydantic.Tier_no_match then
                { score with nbs_tier = Regexp_pydantic.Tier_coerced }
              else score
            in
            Some (i, name, score, v)
        | Error _ -> None)
      evaluated
  in
  match
    List.sort
      (fun (i1, _, s1, _) (i2, _, s2, _) ->
        match score_order s1 s2 with 0 -> compare i1 i2 | c -> c)
      validating
  with
  | (i, name, score, v) :: _ ->
      { nuc_index = i; nuc_name = name; nuc_score = Some score;
        nuc_value = Some v; nuc_errors = [] }
  | [] ->
      { nuc_index = -1; nuc_name = ""; nuc_score = None;
        nuc_value = None;
        nuc_errors =
          List.concat_map
            (fun (i, _, _, result) ->
              match result with
              | Error es ->
                  List.map
                    (fun (e : RC.py_error) ->
                      { e with
                        RC.pe_loc =
                          loc @ [ string_of_int i ] @ e.RC.pe_loc })
                    es
              | Ok _ -> [])
            evaluated }

(* Discriminated-union dispatch table: branches sharing one
   discriminator field, tag -> branch. Building fails (None)
   when branches disagree on the discriminator field or a
   branch has no Literal tag -- pydantic then falls back to
   smart union. *)
let discriminator_dispatch names =
  let entries =
    List.map
      (fun name ->
        match plan_of_name name with
        | Some plan -> (
            match Regexp_pydantic.plan_discriminator plan with
            | Some (wire, tag) -> Some (wire, tag, name)
            | None -> None)
        | None -> None)
      names
  in
  if List.exists (fun e -> e = None) entries then None
  else
    let entries = List.filter_map (fun e -> e) entries in
    match entries with
    | [] -> None
    | (wire, _, _) :: _ ->
        if List.for_all (fun (w, _, _) -> w = wire) entries then
          Some
            ( wire,
              List.map (fun (_, tag, name) -> (tag, name)) entries )
        else None

(* Tagged-union error wording (pydantic-core catalog):
   union_tag_not_found / union_tag_invalid. *)
let union_tag_not_found_msg discriminator =
  "Unable to extract tag using discriminator '" ^ discriminator ^ "'"

let union_tag_invalid_msg ~discriminator ~tag ~expected =
  "Input tag '" ^ tag ^ "' found using '" ^ discriminator
  ^ "' does not match any of the expected tags: "
  ^ String.concat ", "
      (List.map (fun t -> "'" ^ t ^ "'") expected)

let discriminated_union_choose ~depth ~loc names value =
  match discriminator_dispatch names with
  | None -> smart_union_choose_named ~depth ~loc names value
  | Some (wire, table) -> (
      let tag_value =
        match value with
        | J.Object fields -> List.assoc_opt wire fields
        | _ -> None
      in
      match tag_value with
      | Some (J.String tag) -> (
          match List.assoc_opt tag table with
          | Some name -> (
              match
                RC.validate_type ~depth:(depth + 1) ~loc name value
              with
              | Ok v ->
                  { nuc_index =
                      (let rec find i = function
                         | [] -> -1
                         | n :: _ when n = name -> i
                         | _ :: rest -> find (i + 1) rest
                       in
                       find 0 names);
                    nuc_name = name;
                    nuc_score = Some (score_named_branch name value);
                    nuc_value = Some v; nuc_errors = [] }
              | Error es ->
                  { nuc_index = -1; nuc_name = name;
                    nuc_score = Some (score_named_branch name value);
                    nuc_value = None; nuc_errors = es })
          | None ->
              { nuc_index = -1; nuc_name = ""; nuc_score = None;
                nuc_value = None;
                nuc_errors =
                  [ { RC.pe_loc = loc; pe_type = "union_tag_invalid";
                      pe_msg =
                        union_tag_invalid_msg ~discriminator:wire ~tag
                          ~expected:(List.map fst table);
                      pe_input = value;
                      pe_ctx =
                        [ ("discriminator", "'" ^ wire ^ "'");
                          ("tag", tag);
                          ( "expected_tags",
                            String.concat ", "
                              (List.map
                                 (fun t -> "'" ^ t ^ "'")
                                 (List.map fst table)) ) ] } ] })
      | _ ->
          { nuc_index = -1; nuc_name = ""; nuc_score = None;
            nuc_value = None;
            nuc_errors =
              [ { RC.pe_loc = loc; pe_type = "union_tag_not_found";
                  pe_msg = union_tag_not_found_msg wire;
                  pe_input = value;
                  pe_ctx = [ ("discriminator", "'" ^ wire ^ "'") ] }
              ] })

(* ============================================================
   8. input_value truncation + hide_input_in_errors.

   pydantic renders the error suffix
   [type=..., input_value=..., input_type=...]; the input
   repr is truncated so a huge payload cannot flood the
   message. The cap below is the modelled value carried
   since round 12 (50 characters of repr, ellipsis inside
   the closing quote for strings); it is named here so the
   integrator can re-verify it against pydantic-core in one
   place once execution is allowed. hide_input_in_errors
   (model_config) drops input_value/input_type entirely. *)

let input_value_truncation_cap = 50

let truncate_input_repr repr =
  if String.length repr <= input_value_truncation_cap then repr
  else
    String.sub repr 0 (input_value_truncation_cap - 3) ^ "..."

let render_error_suffix ~hide_input (e : RC.py_error) =
  if hide_input then "[type=" ^ e.pe_type ^ "]"
  else
    "[type=" ^ e.pe_type ^ ", input_value="
    ^ truncate_input_repr (RC.py_repr e.pe_input)
    ^ ", input_type=" ^ RC.input_type_name e.pe_input ^ "]"

let render_validation_error_full ~title ~hide_input errors =
  let n = List.length errors in
  let header =
    string_of_int n ^ " validation error"
    ^ (if n = 1 then "" else "s") ^ " for " ^ title
  in
  let body =
    List.concat_map
      (fun e ->
        [ String.concat "." e.RC.pe_loc;
          "  " ^ e.pe_msg ^ " " ^ render_error_suffix ~hide_input e;
          "    For further information visit \
           https://errors.pydantic.dev/" ^ RC.pydantic_version
          ^ "/v/" ^ e.pe_type ])
      errors
  in
  String.concat "\n" (header :: body)
