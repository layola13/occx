(* Completeness round 35 (2026-12-25), protocol line: generator
   attribute layer, the next layer registered at the end of
   round 34 (ts / schemars / strum attribute tables).  Census
   (codex_generator_attr_census.ml): 2,493 attribute occurrences
   in the owned crates = 2,295 #[ts(...)] + 140
   #[schemars(...)] + 51 #[strum(...)] + 7
   #[strum_discriminants(...)]; 2,772 key occurrences (ts 2,560
   over 14 keys, schemars 154 over 10, strum 51 over 2,
   strum_discriminants 7 over 5); 281 distinct normalized inner
   forms.  By crate: app-server-protocol 1,872, protocol 610,
   utils/path-uri 7, history 3, state 1 (prompts, rollout and
   the other named utils subcrates have none).  Reconciliation
   with the round-34 lexical counts: ts 2,296 lexical = 2,295
   real + 1 doc-comment mention in common.rs; schemars 141 =
   140 + 1 string literal in export.rs; strum 51 real, the 7
   strum_discriminants counted as their own family here.  The
   4 $wire entries are macro templates in app-server
   common.rs.  (Validating the extractor against the round-34
   serde registry also showed that registry includes 7
   doc-comment mentions of #[serde(default)] among its 2,869;
   registered here, not changed this round.)

   Absent at round start: no per-attribute registry and no
   single home for these semantics; the round-15 generator
   module embodied the common shapes.  This module is that
   home: an attribute parser (nested concrete(...)/range(...)
   forms and raw-string values included), the ts field/type
   decisions (optional vs optional = nullable vs
   optional_fields rendering, type/as overrides, skip/flatten/
   inline, export_to layout, tag/untagged, concrete
   substitutions), the schemars field/type decisions (with,
   schema_with functions and their fragments, required despite
   Option, range bounds, skip, rename/title/deny_unknown),
   and the strum variant-name decision plus the
   strum_discriminants forwarding decision.

   Production deviations found by auditing the rare keys
   against the generator module and fixed in place
   (codex_pydantic_smart_union_generator.ml):
   - the attribute parser split concrete(Rows = Rows) and
     range(min = 1, ...) at the nested '=', mangling the key
     and losing every concrete substitution; nested forms are
     now parsed as nested.
   - ts(flatten) (SiteReceipt.publication) was ignored by
     field_fate; it now records ff_ts_flatten, distinct from
     serde(flatten).
   - schemars(required) and schemars(schema_with = ...) were
     ignored; field_fate now records ff_schema_required /
     ff_schema_with_fn / ff_schema_range, and
     schema_field_with_attrs emits the schema_with fragments
     (nullable_string_schema, and dynamic_tool_error_success_
     schema's boolean const false, which the plain bool
     fragment dropped).
   Registered but not changed: the one schemars(range(...))
   (MCP hook additional_context_limit, Option<usize>) has no
   minimum/maximum effect in the upstream golden schema
   (minimum stays 0.0 from usize, no maximum), so the bounds
   are recorded in the decision, not merged into the
   fragment.  ococ overlap registered only; nothing reused. *)

module J = Codex_json
module Serde = Codex_serde_attr_surface
module Gen = Codex_pydantic_smart_union_generator

(* ---- attribute parser ---- *)

(* One key occurrence: key, and its value when written
   key = "..." / key = ident / key = $wire (string values
   unquoted, raw strings included) or key(...) for the nested
   forms concrete(...), range(...), name(...), derive(...),
   strum(...), serde(...), whose value keeps the parenthesised
   text. *)
type attr_key = string * string option

let split_top_level inner =
  let parts = ref [] in
  let cur = Buffer.create 32 in
  let depth = ref 0 in
  let n = String.length inner in
  let i = ref 0 in
  while !i < n do
    let c = inner.[!i] in
    if c = 'r' && !i + 2 < n && inner.[!i + 1] = '#'
       && inner.[!i + 2] = '"'
    then begin
      (* raw string form: copy through its closing delimiter *)
      let j = ref (!i + 3) in
      while
        !j + 1 < n
        && not (inner.[!j] = '"' && inner.[!j + 1] = '#')
      do
        incr j
      done;
      let stop = min n (!j + 2) in
      Buffer.add_substring cur inner !i (stop - !i);
      i := stop
    end
    else if c = '"' then begin
      Buffer.add_char cur c;
      incr i;
      let esc = ref false in
      while !i < n && (inner.[!i] <> '"' || !esc) do
        if !esc then esc := false
        else if inner.[!i] = '\\' then esc := true;
        Buffer.add_char cur inner.[!i];
        incr i
      done;
      if !i < n then begin
        Buffer.add_char cur inner.[!i];
        incr i
      end
    end
    else begin
      (match c with
       | '(' | '[' -> incr depth
       | ')' | ']' -> decr depth
       | ',' when !depth = 0 ->
           parts := Buffer.contents cur :: !parts;
           Buffer.clear cur
       | _ -> Buffer.add_char cur c);
      if c <> ',' || !depth <> 0 then
        if c = '(' || c = '[' || c = ')' || c = ']' then
          Buffer.add_char cur c;
      incr i
    end
  done;
  let last = String.trim (Buffer.contents cur) in
  if last <> "" then parts := last :: !parts;
  List.rev_map String.trim !parts

let unquote raw =
  let t = String.trim raw in
  let n = String.length t in
  if n >= 5 && String.sub t 0 3 = "r#\"" && t.[n - 2] = '"'
     && t.[n - 1] = '#'
  then String.sub t 3 (n - 5)
  else if n >= 2 && t.[0] = '"' && t.[n - 1] = '"' then begin
    let body = String.sub t 1 (n - 2) in
    let buf = Buffer.create (String.length body) in
    let i = ref 0 in
    while !i < String.length body do
      if body.[!i] = '\\' && !i + 1 < String.length body then begin
        Buffer.add_char buf body.[!i + 1];
        i := !i + 2
      end
      else begin
        Buffer.add_char buf body.[!i];
        incr i
      end
    done;
    Buffer.contents buf
  end
  else t

let parse_attr inner : attr_key list =
  if String.trim inner = "" then []
  else
    List.map
      (fun part ->
        let eq = String.index_opt part '=' in
        let paren = String.index_opt part '(' in
        match (eq, paren) with
        | _, Some p
          when (match eq with None -> true | Some e -> p < e)
               && part.[String.length part - 1] = ')' ->
            ( String.trim (String.sub part 0 p),
              Some
                (String.sub part p (String.length part - p)) )
        | Some e, _ ->
            ( String.trim (String.sub part 0 e),
              Some
                (unquote
                   (String.sub part (e + 1)
                      (String.length part - e - 1))) )
        | None, _ -> (String.trim part, None))
      (split_top_level inner)

let has_key keys k = List.exists (fun (key, _) -> key = k) keys

(* Some (Some v): present with a value; Some None: present as
   a flag; None: absent. *)
let key_value keys k =
  match List.find_opt (fun (key, _) -> key = k) keys with
  | Some (_, v) -> Some v
  | None -> None

let known_ts_keys =
  [ "export_to"; "optional"; "rename_all"; "type"; "rename";
    "as"; "tag"; "skip"; "untagged"; "optional_fields";
    "concrete"; "rename_all_fields"; "inline"; "flatten" ]

let known_schemars_keys =
  [ "with"; "skip"; "rename"; "rename_all";
    "skip_serializing_if"; "schema_with"; "deny_unknown_fields";
    "required"; "title"; "range" ]

let known_strum_keys = [ "serialize_all"; "serialize" ]

let known_discriminant_keys =
  [ "name"; "derive"; "strum"; "serde"; "doc" ]

(* ---- ts decisions ---- *)

type ts_optional_kind =
  | Ts_required
  | Ts_optional (* #[ts(optional)] / optional_fields *)
  | Ts_optional_nullable (* #[ts(optional = nullable)] *)

let ts_optional_kind_of_keys keys =
  match key_value keys "optional" with
  | Some (Some "nullable") -> Ts_optional_nullable
  | Some _ -> Ts_optional
  | None ->
      if has_key keys "optional" then Ts_optional
      else Ts_required

type ts_field_decision = {
  tfd_name : string;
  tfd_optional : ts_optional_kind;
  tfd_skip : bool;
  tfd_flatten : bool;
  tfd_inline : bool;
  tfd_type_override : string option;
  tfd_as_type : string option;
}

(* container_rule is the type-level ts/serde rename_all rule;
   optional_fields is the type-level #[ts(optional_fields)]. *)
let ts_field_decision ~container_rule ~optional_fields ~rust_name
    keys =
  let name =
    match key_value keys "rename" with
    | Some (Some r) -> r
    | _ -> (
        match container_rule with
        | Some rule -> Serde.apply_to_field rule rust_name
        | None -> rust_name)
  in
  let optional =
    match ts_optional_kind_of_keys keys with
    | Ts_required when optional_fields -> Ts_optional
    | kind -> kind
  in
  { tfd_name = name;
    tfd_optional = optional;
    tfd_skip = has_key keys "skip";
    tfd_flatten = has_key keys "flatten";
    tfd_inline = has_key keys "inline";
    tfd_type_override =
      (match key_value keys "type" with
       | Some (Some t) -> Some t
       | _ -> None);
    tfd_as_type =
      (match key_value keys "as" with
       | Some (Some t) -> Some t
       | _ -> None) }

(* Render one TS field.  inner_type is the TS text of the
   innermost type; option_depth counts the Option layers.
   ts-rs: a plain Option renders "T | null" (double Option
   "T | null | null", as in ThreadStartParams.serviceTier);
   #[ts(optional)] / optional_fields drops one null layer and
   adds '?'; #[ts(optional = nullable)] keeps every null layer
   and adds '?'.  A type override replaces the type text
   verbatim.  Flattened and skipped fields render as None
   here: flatten inlines the nested type's fields into the
   parent object (SiteReceipt), skip omits the field. *)
let ts_field_render decision ~inner_type ~option_depth =
  if decision.tfd_skip || decision.tfd_flatten then None
  else
    let nulls =
      match decision.tfd_optional with
      | Ts_required | Ts_optional_nullable -> option_depth
      | Ts_optional -> max 0 (option_depth - 1)
    in
    let type_text =
      match decision.tfd_type_override with
      | Some text -> text
      | None ->
          inner_type
          ^ String.concat ""
              (List.init nulls (fun _ -> " | null"))
    in
    let q =
      match decision.tfd_optional with
      | Ts_required -> ""
      | Ts_optional | Ts_optional_nullable -> "?"
    in
    Some (decision.tfd_name ^ q ^ ": " ^ type_text)

type ts_type_decision = {
  ttd_export_to : string option;
  ttd_rename : string option;
  ttd_rename_all : string option;
  ttd_rename_all_fields : string option;
  ttd_tag : string option;
  ttd_untagged : bool;
  ttd_optional_fields : bool;
  ttd_concrete : (string * string) list;
}

let parse_concrete value =
  (* "(Rows = Rows)" -> [("Rows", "Rows")] *)
  let inner =
    let t = String.trim value in
    if String.length t >= 2 && t.[0] = '('
       && t.[String.length t - 1] = ')'
    then String.sub t 1 (String.length t - 2)
    else t
  in
  List.filter_map
    (fun part ->
      match String.index_opt part '=' with
      | Some e ->
          Some
            ( String.trim (String.sub part 0 e),
              String.trim
                (String.sub part (e + 1)
                   (String.length part - e - 1)) )
      | None -> None)
    (split_top_level inner)

let ts_type_decision keys =
  let str k =
    match key_value keys k with Some (Some v) -> Some v | _ -> None
  in
  { ttd_export_to = str "export_to";
    ttd_rename = str "rename";
    ttd_rename_all = str "rename_all";
    ttd_rename_all_fields = str "rename_all_fields";
    ttd_tag = str "tag";
    ttd_untagged = has_key keys "untagged";
    ttd_optional_fields = has_key keys "optional_fields";
    ttd_concrete =
      (match key_value keys "concrete" with
       | Some (Some v) -> parse_concrete v
       | _ -> []) }

(* ts-rs file layout: export_to is a directory prefix under
   schema/typescript/ ("v2/", "protocol/"); a type without
   export_to is a dependency and gets no file of its own from
   this attribute alone. *)
let ts_export_path decision type_name =
  match decision.ttd_export_to with
  | Some dir -> Some (dir ^ type_name ^ ".ts")
  | None -> None

let occurring_export_dirs = [ "v2/"; "protocol/" ]
let occurring_ts_tags = [ "type"; "kind"; "mode"; "handlerType"; "state" ]

(* ---- schemars decisions ---- *)

type schema_with_kind =
  | Schema_with_nullable_string
  | Schema_with_dynamic_tool_error_success
  | Schema_with_other of string

let schema_with_kind_of_name = function
  | "crate::protocol::serde_helpers::nullable_string_schema" ->
      Schema_with_nullable_string
  | "dynamic_tool_error_success_schema" ->
      Schema_with_dynamic_tool_error_success
  | other -> Schema_with_other other

(* The fragment each occurring schema_with function returns,
   at schemars level (the export post-processing rewrites
   anyOf [string, null] to type ["string", "null"] in the
   golden files). *)
let schema_with_fragment = function
  | Schema_with_nullable_string ->
      Some
        (J.Object
           [ ( "anyOf",
               J.Array
                 [ J.Object [ ("type", J.String "string") ];
                   J.Object [ ("type", J.String "null") ] ] ) ])
  | Schema_with_dynamic_tool_error_success ->
      Some
        (J.Object
           [ ("type", J.String "boolean");
             ("const", J.Bool false) ])
  | Schema_with_other _ -> None

(* Named constants occurring in schemars(range(...)) bounds. *)
let range_const_values = [ ("MAX_MCP_HOOK_CONTEXT_TOKENS", "10000") ]

let resolve_range_bound raw =
  match List.assoc_opt raw range_const_values with
  | Some v -> v
  | None -> raw

type schemars_field_decision = {
  sfd_skip : bool;
  sfd_rename : string option;
  sfd_with_type : string option;
  sfd_schema_with : schema_with_kind option;
  sfd_required : bool;
  sfd_range : (string option * string option) option;
  sfd_skip_serializing_if : string option;
}

let parse_range value =
  (* "(min = 1, max = \"MAX_MCP_HOOK_CONTEXT_TOKENS\")" *)
  List.map
    (fun (k, v) -> (k, Option.map resolve_range_bound v))
    (parse_attr
       (let t = String.trim value in
        if String.length t >= 2 && t.[0] = '('
           && t.[String.length t - 1] = ')'
        then String.sub t 1 (String.length t - 2)
        else t))

let schemars_field_decision keys =
  let str k =
    match key_value keys k with Some (Some v) -> Some v | _ -> None
  in
  { sfd_skip = has_key keys "skip";
    sfd_rename = str "rename";
    sfd_with_type = str "with";
    sfd_schema_with =
      Option.map schema_with_kind_of_name (str "schema_with");
    sfd_required = has_key keys "required";
    sfd_range =
      (match key_value keys "range" with
       | Some (Some v) ->
           let bounds = parse_range v in
           let bound k =
             match List.assoc_opt k bounds with
             | Some v -> v
             | None -> None
           in
           Some (bound "min", bound "max")
       | _ -> None);
    sfd_skip_serializing_if = str "skip_serializing_if" }

(* Whether the field lands in the schema object's required
   list: schemars(required) forces it despite Option
   (Account.email is required and nullable in the golden);
   otherwise Option fields and defaulted fields are not
   required. *)
let schema_field_required decision ~is_option ~has_default =
  if decision.sfd_skip then false
  else if decision.sfd_required then true
  else not is_option && not has_default

type schemars_type_decision = {
  std_rename : string option;
  std_rename_all : string option;
  std_deny_unknown_fields : bool;
  std_title : string option;
}

let schemars_type_decision keys =
  let str k =
    match key_value keys k with Some (Some v) -> Some v | _ -> None
  in
  { std_rename = str "rename";
    std_rename_all = str "rename_all";
    std_deny_unknown_fields = has_key keys "deny_unknown_fields";
    std_title = str "title" }

(* ---- strum decisions ---- *)

(* Display / IntoStaticStr / AsRefStr / EnumString name of a
   variant: an explicit serialize wins, then the container
   serialize_all rule, then the verbatim variant name
   (AuthMode has no serialize_all, so ApiKey displays as
   "ApiKey" while ChatgptAuthTokens carries an explicit
   serialize). *)
let strum_variant_name ~container_rule ~rust_name keys =
  match key_value keys "serialize" with
  | Some (Some s) -> s
  | _ -> (
      match container_rule with
      | Some rule -> (
          match Serde.rename_rule_of_string rule with
          | Some r -> Serde.apply_to_variant r rust_name
          | None -> rust_name)
      | None -> rust_name)

type discriminants_decision = {
  dd_name : string option;
  dd_derives : string list;
  dd_doc : string option;
  dd_forwarded_strum : attr_key list;
  dd_forwarded_serde : attr_key list;
}

(* The strum_discriminants attributes of one enum (CodexErr
   is the only carrier): name/derive/doc describe the
   generated discriminant enum, strum(...)/serde(...)
   forward attribute text onto it or its variants. *)
let discriminants_decision_of_inners inners =
  let all = List.concat_map parse_attr inners in
  let strip_parens text =
    let t = String.trim text in
    if String.length t >= 2 && t.[0] = '('
       && t.[String.length t - 1] = ')'
    then String.sub t 1 (String.length t - 2)
    else t
  in
  let forwarded family =
    List.concat_map
      (fun (k, v) ->
        if k = family then
          match v with
          | Some text -> parse_attr (strip_parens text)
          | None -> []
        else [])
      all
  in
  { dd_name =
      (match key_value all "name" with
       | Some (Some v) -> Some (strip_parens v)
       | _ -> None);
    dd_derives =
      (match key_value all "derive" with
       | Some (Some v) ->
           List.map String.trim
             (split_top_level (strip_parens v))
       | _ -> []);
    dd_doc =
      (match key_value all "doc" with
       | Some (Some v) -> Some v
       | _ -> None);
    dd_forwarded_strum = forwarded "strum";
    dd_forwarded_serde = forwarded "serde" }

(* ---- checks ---- *)

let checks =
  [ ( "parser nested and raw forms",
      parse_attr "concrete(Rows = Rows)"
      = [ ("concrete", Some "(Rows = Rows)") ]
      && parse_attr "range(min = 1, max = \"MAX_X\")"
         = [ ("range", Some "(min = 1, max = \"MAX_X\")") ]
      && parse_attr "rename = $wire"
         = [ ("rename", Some "$wire") ]
      && parse_attr
           "type = r#\"\"user\" | \"auto_review\"\"#"
         = [ ("type", Some "\"user\" | \"auto_review\"") ]
      && parse_attr "optional = nullable, rename = \"_meta\""
         = [ ("optional", Some "nullable");
             ("rename", Some "_meta") ]
      && parse_attr "skip" = [ ("skip", None) ] );
    ( "ts optional kinds",
      ts_optional_kind_of_keys (parse_attr "optional")
      = Ts_optional
      && ts_optional_kind_of_keys
           (parse_attr "optional = nullable")
         = Ts_optional_nullable
      && ts_optional_kind_of_keys (parse_attr "skip")
         = Ts_required );
    ( "ts field render optional forms",
      let render inner depth =
        ts_field_render
          (ts_field_decision ~container_rule:None
             ~optional_fields:false ~rust_name:"model"
             (parse_attr inner))
          ~inner_type:"string" ~option_depth:depth
      in
      render "optional = nullable" 1
      = Some "model?: string | null"
      && render "optional" 1 = Some "model?: string"
      && render "" 1 = Some "model: string | null"
      && render "optional = nullable" 2
         = Some "model?: string | null | null"
      && render "optional" 2 = Some "model?: string | null"
      && render "skip" 1 = None
      && render "flatten" 0 = None );
    ( "ts optional_fields and type override",
      let d =
        ts_field_decision ~container_rule:None
          ~optional_fields:true ~rust_name:"deployment"
          (parse_attr "")
      in
      ts_field_render d ~inner_type:"SitePublication"
        ~option_depth:1
      = Some "deployment?: SitePublication"
      && ts_field_render
           (ts_field_decision ~container_rule:None
              ~optional_fields:false ~rust_name:"success"
              (parse_attr "type = \"false\""))
           ~inner_type:"boolean" ~option_depth:0
         = Some "success: false" );
    ( "ts field name rename and container rule",
      (ts_field_decision
         ~container_rule:(Serde.rename_rule_of_string "camelCase")
         ~optional_fields:false ~rust_name:"turn_id"
         (parse_attr "rename = \"turnId\""))
        .tfd_name
      = "turnId"
      && (ts_field_decision
            ~container_rule:
              (Serde.rename_rule_of_string "camelCase")
            ~optional_fields:false ~rust_name:"turn_id"
            (parse_attr "optional"))
           .tfd_name
         = "turnId" );
    ( "ts type decision and export path",
      let d =
        ts_type_decision
          (parse_attr
             "tag = \"type\", rename_all = \"camelCase\", \
              export_to = \"v2/\"")
      in
      d.ttd_tag = Some "type"
      && d.ttd_rename_all = Some "camelCase"
      && ts_export_path d "ThreadItem"
         = Some "v2/ThreadItem.ts"
      && ts_export_path (ts_type_decision (parse_attr "untagged"))
           "X"
         = None
      && (ts_type_decision
            (parse_attr "export_to = \"v2/\", optional_fields"))
           .ttd_optional_fields
      && (ts_type_decision (parse_attr "concrete(Item = ThreadItem)"))
           .ttd_concrete
         = [ ("Item", "ThreadItem") ] );
    ( "schemars required and schema_with",
      let d =
        schemars_field_decision
          (parse_attr
             "required, schema_with = \
              \"crate::protocol::serde_helpers::nullable_string_schema\"")
      in
      d.sfd_required
      && d.sfd_schema_with = Some Schema_with_nullable_string
      && schema_field_required d ~is_option:true
           ~has_default:false
      && not
           (schema_field_required
              (schemars_field_decision (parse_attr "skip"))
              ~is_option:false ~has_default:false)
      && not
           (schema_field_required
              (schemars_field_decision (parse_attr ""))
              ~is_option:true ~has_default:false) );
    ( "schemars schema_with fragments",
      schema_with_fragment Schema_with_dynamic_tool_error_success
      = Some
          (J.Object
             [ ("type", J.String "boolean");
               ("const", J.Bool false) ])
      && schema_with_kind_of_name
           "dynamic_tool_error_success_schema"
         = Schema_with_dynamic_tool_error_success );
    ( "schemars range bounds resolved",
      (schemars_field_decision
         (parse_attr
            "range(min = 1, max = \"MAX_MCP_HOOK_CONTEXT_TOKENS\")"))
        .sfd_range
      = Some (Some "1", Some "10000") );
    ( "schemars type decision",
      let d =
        schemars_type_decision
          (parse_attr "title = \"BrowserUseToolSurface\"")
      in
      d.std_title = Some "BrowserUseToolSurface"
      && (schemars_type_decision
            (parse_attr "deny_unknown_fields"))
           .std_deny_unknown_fields
      && (schemars_field_decision
            (parse_attr "with = \"Option<String>\""))
           .sfd_with_type
         = Some "Option<String>" );
    ( "strum variant names",
      strum_variant_name ~container_rule:None
        ~rust_name:"ChatgptAuthTokens"
        (parse_attr "serialize = \"chatgptAuthTokens\"")
      = "chatgptAuthTokens"
      && strum_variant_name ~container_rule:None
           ~rust_name:"ApiKey" []
         = "ApiKey"
      && strum_variant_name
           ~container_rule:(Some "snake_case")
           ~rust_name:"Sandbox" []
         = "sandbox"
      && strum_variant_name
           ~container_rule:(Some "camelCase")
           ~rust_name:"AccountLoginCompleted"
           (parse_attr "serialize = \"account/login/completed\"")
         = "account/login/completed" );
    ( "strum_discriminants decision",
      let d =
        discriminants_decision_of_inners
          [ "name(CodexErrKind)";
            "derive(serde::Serialize, strum_macros::IntoStaticStr)";
            "strum(serialize_all = \"snake_case\")";
            "serde(rename_all = \"snake_case\")";
            "doc = \"The payload-free semantic category used for \
             analytics.\"" ]
      in
      d.dd_name = Some "CodexErrKind"
      && d.dd_derives
         = [ "serde::Serialize"; "strum_macros::IntoStaticStr" ]
      && d.dd_forwarded_strum
         = [ ("serialize_all", Some "snake_case") ]
      && d.dd_forwarded_serde
         = [ ("rename_all", Some "snake_case") ] );
    ( "production concrete and range parsing",
      let attrs =
        Gen.parse_attribute "ts(concrete(Rows = Rows))"
      in
      (Gen.type_attributes_of [ attrs ]).Gen.ta_concrete
      = [ ("Rows", "Rows") ]
      && (Gen.field_fate_of_attributes
            { Gen.empty_field_attributes with
              Gen.fa_schemars =
                Some
                  (Gen.parse_attribute
                     "schemars(range(min = 1, max = \
                      \"MAX_MCP_HOOK_CONTEXT_TOKENS\"))") })
           .Gen.ff_schema_range
         = Some (Some "1", Some "MAX_MCP_HOOK_CONTEXT_TOKENS") );
    ( "production ts flatten and schemars required",
      let fate =
        Gen.field_fate_of_attributes
          { Gen.empty_field_attributes with
            Gen.fa_ts =
              Some (Gen.parse_attribute "ts(flatten)");
            Gen.fa_schemars =
              Some
                (Gen.parse_attribute
                   "schemars(required, schema_with = \
                    \"crate::protocol::serde_helpers::nullable_string_schema\")") }
      in
      fate.Gen.ff_ts_flatten
      && not fate.Gen.ff_flatten
      && fate.Gen.ff_schema_required
      && fate.Gen.ff_schema_with_fn
         = Some
             "crate::protocol::serde_helpers::nullable_string_schema" );
    ( "production schema_with const fragment",
      let field : Gen.Generator_facade.field_descriptor =
        { Gen.Generator_facade.fd_rust_name = "success";
          fd_wire_name = "success";
          fd_type = Gen.Generator_facade.RT_bool;
          fd_optional_ts = false;
          fd_optional_nullable_ts = false;
          fd_has_default = false;
          fd_skip_serializing_if_none = false;
          fd_flatten = false;
          fd_doc = None }
      in
      Gen.schema_field_with_attrs
        { Gen.empty_field_attributes with
          Gen.fa_schemars =
            Some
              (Gen.parse_attribute
                 "schemars(schema_with = \
                  \"dynamic_tool_error_success_schema\")") }
        field
      = Some
          ( "success",
            J.Object
              [ ("type", J.String "boolean");
                ("const", J.Bool false) ] ) );
    ( "known key tables",
      List.length known_ts_keys = 14
      && List.length known_schemars_keys = 10
      && List.length known_strum_keys = 2
      && List.length known_discriminant_keys = 5
      && occurring_export_dirs = [ "v2/"; "protocol/" ]
      && List.length occurring_ts_tags = 5 );
  ]

let check_count = List.length checks
