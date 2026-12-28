(* Completeness round 34 (2026-12-25), protocol line: serde
   attribute layer, the next layer registered at the end of
   round 33 (per-field serde attribute tables).  Census
   (codex_serde_attr_census.ml): 2,869 attribute occurrences in
   the owned crates = 2,846 #[serde(...)] + 11
   #[serde_with::skip_serializing_none] + 11 #[serde_as(...)] +
   1 #[serde_with::serde_as]; 3,958 serde key occurrences over
   24 keys (rename_all 1,214, default 1,127,
   skip_serializing_if 862, rename 286, tag 96,
   deserialize_with 53, flatten 48, alias 46,
   deny_unknown_fields 43, untagged 36, skip 29,
   serialize_with 28, with 19, other 17, transparent 10,
   rename_all_fields 9, skip_deserializing 7, try_from 6,
   into 6, from 5, content 4, skip_serializing 3, borrow 3,
   remote 1); 293 distinct normalized inner forms.  By crate:
   app-server-protocol 1,591, protocol 1,165, history 90,
   rollout 10, state 5, utils/path-uri 3,
   utils/model-facing-id 2, utils/redacted-string 2,
   utils/json-equality 1 (prompts and the other named utils
   subcrates have none).  The 5 rename = $wire entries are
   macro templates in app-server common.rs, expanded per
   instantiation upstream and registered as templates here.

   Absent at round start: no per-attribute registry and no
   single home for the attribute semantics; production codecs
   embodied individual attributes where earlier rounds reached
   them.  This module is that home: an attribute parser, the
   serde rename-rule engine (field and variant forms), the
   representation decision (externally / internally /
   adjacently tagged, untagged, transparent), the per-field
   wire decision (serialize name, deserialize names incl.
   aliases, skip directions, default kind, flatten), duplicate
   -field and unknown-field decisions, the
   skip_serializing_if predicate table, the default-fn value
   table, and the with / serialize_with / deserialize_with
   module semantics (double_option tri-state, unwrap_or_skip,
   OptionalWireItemId, DefaultOnError, empty-path-as-none).

   Production deviations found by auditing the rare keys
   against production codecs and fixed in place:
   - RequestPermissionsEvent (protocol_types): the
     environment_id alias of environmentId was dropped on
     decode (listed as known for extra-field purposes but
     never read); now accepted.
   - ExecApprovalRequestEvent (approvals): environmentId and
     its alias environment_id both present silently preferred
     the canonical name; serde reports duplicate field
     `environmentId`; now an error.
   - RequestPermissionsArgs (event_payloads) had no codec at
     all; added next to the type with rename environment_id,
     alias environmentId, duplicate-field error, reason
     skip-if-none and required permissions.
   Registered but not changed: the 3 serde(skip) EventMsg
   variants (NetworkApprovalResolved, PermissionReplyError,
   PrivateSessionEvent) and the app-server InheritedMetadata
   variant keep occx's in-process wire form; upstream serde
   refuses to serialize a skipped variant, and occx's
   event_msg_to_json has no error channel, so changing that
   is an API decision for the correctness pass, not this
   completeness round.  ococ overlap registered only; nothing
   reused. *)

module J = Codex_json

(* ---- attribute parser ---- *)

(* One key occurrence: key, and its string value when written
   key = "..." (macro templates keep the $wire token). *)
type attr_key = string * string option

let split_top_level inner =
  let parts = ref [] in
  let cur = Buffer.create 32 in
  let depth = ref 0 in
  let in_str = ref false in
  let esc = ref false in
  String.iter
    (fun c ->
      if !in_str then begin
        Buffer.add_char cur c;
        if !esc then esc := false
        else if c = '\\' then esc := true
        else if c = '"' then in_str := false
      end
      else
        match c with
        | '"' ->
            in_str := true;
            Buffer.add_char cur c
        | '(' | '[' ->
            incr depth;
            Buffer.add_char cur c
        | ')' | ']' ->
            decr depth;
            Buffer.add_char cur c
        | ',' when !depth = 0 ->
            parts := Buffer.contents cur :: !parts;
            Buffer.clear cur
        | c -> Buffer.add_char cur c)
    inner;
  let last = String.trim (Buffer.contents cur) in
  if last <> "" then parts := last :: !parts;
  List.rev_map String.trim !parts

let parse_attr inner : attr_key list =
  if String.trim inner = "" then []
  else
    List.map
      (fun part ->
        match String.index_opt part '=' with
        | None -> (String.trim part, None)
        | Some i ->
            let key = String.trim (String.sub part 0 i) in
            let raw =
              String.trim
                (String.sub part (i + 1) (String.length part - i - 1))
            in
            let value =
              if
                String.length raw >= 2
                && raw.[0] = '"'
                && raw.[String.length raw - 1] = '"'
              then String.sub raw 1 (String.length raw - 2)
              else raw
            in
            (key, Some value))
      (split_top_level inner)

let has_key keys k = List.exists (fun (key, _) -> key = k) keys

let key_values keys k =
  List.filter_map
    (fun (key, v) -> if key = k then v else None)
    keys

let key_value keys k =
  match key_values keys k with v :: _ -> Some v | [] -> None

(* The 24 serde keys that occur in the owned crates. *)
let known_keys =
  [
    "rename_all"; "default"; "skip_serializing_if"; "rename"; "tag";
    "deserialize_with"; "flatten"; "alias"; "deny_unknown_fields";
    "untagged"; "skip"; "serialize_with"; "with"; "other";
    "transparent"; "rename_all_fields"; "skip_deserializing";
    "try_from"; "into"; "from"; "content"; "skip_serializing";
    "borrow"; "remote";
  ]

(* ---- rename-rule engine (serde RenameRule) ---- *)

type rename_rule =
  | Rule_none
  | Rule_lowercase
  | Rule_uppercase
  | Rule_pascal_case
  | Rule_camel_case
  | Rule_snake_case
  | Rule_screaming_snake_case
  | Rule_kebab_case
  | Rule_screaming_kebab_case

let rename_rule_of_string = function
  | "lowercase" -> Some Rule_lowercase
  | "UPPERCASE" -> Some Rule_uppercase
  | "PascalCase" -> Some Rule_pascal_case
  | "camelCase" -> Some Rule_camel_case
  | "snake_case" -> Some Rule_snake_case
  | "SCREAMING_SNAKE_CASE" -> Some Rule_screaming_snake_case
  | "kebab-case" -> Some Rule_kebab_case
  | "SCREAMING-KEBAB-CASE" -> Some Rule_screaming_kebab_case
  | _ -> None

(* Rules that actually occur in the census. *)
let occurring_rules =
  [
    "camelCase"; "snake_case"; "lowercase"; "kebab-case";
    "SCREAMING_SNAKE_CASE";
  ]

let is_upper c = c >= 'A' && c <= 'Z'
let is_lower c = c >= 'a' && c <= 'z'

(* Variant (PascalCase input) form, serde apply_to_variant. *)
let apply_to_variant rule name =
  match rule with
  | Rule_none | Rule_pascal_case -> name
  | Rule_lowercase -> String.lowercase_ascii name
  | Rule_uppercase -> String.uppercase_ascii name
  | Rule_camel_case ->
      if name = "" then name
      else
        String.make 1 (Char.lowercase_ascii name.[0])
        ^ String.sub name 1 (String.length name - 1)
  | Rule_snake_case | Rule_screaming_snake_case | Rule_kebab_case
  | Rule_screaming_kebab_case ->
      let sep =
        match rule with
        | Rule_kebab_case | Rule_screaming_kebab_case -> '-'
        | _ -> '_'
      in
      let buf = Buffer.create (String.length name + 4) in
      String.iteri
        (fun i c ->
          if is_upper c then begin
            if i > 0 then Buffer.add_char buf sep;
            Buffer.add_char buf (Char.lowercase_ascii c)
          end
          else Buffer.add_char buf c)
        name;
      let snake = Buffer.contents buf in
      (match rule with
       | Rule_screaming_snake_case | Rule_screaming_kebab_case ->
           String.uppercase_ascii snake
       | _ -> snake)

(* Field (snake_case input) form, serde apply_to_field.  A
   leading r# raw prefix is stripped by serde before renaming. *)
let apply_to_field rule name =
  let name =
    if String.length name >= 2 && String.sub name 0 2 = "r#" then
      String.sub name 2 (String.length name - 2)
    else name
  in
  match rule with
  | Rule_none | Rule_lowercase | Rule_snake_case -> name
  | Rule_uppercase | Rule_screaming_snake_case ->
      String.uppercase_ascii name
  | Rule_kebab_case -> String.map (fun c -> if c = '_' then '-' else c) name
  | Rule_screaming_kebab_case ->
      String.uppercase_ascii
        (String.map (fun c -> if c = '_' then '-' else c) name)
  | Rule_pascal_case | Rule_camel_case ->
      let segments = String.split_on_char '_' name in
      let capitalize s =
        if s = "" then s
        else
          String.make 1 (Char.uppercase_ascii s.[0])
          ^ String.sub s 1 (String.length s - 1)
      in
      (match (rule, segments) with
       | Rule_pascal_case, _ ->
           String.concat "" (List.map capitalize segments)
       | _, [] -> ""
       | _, first :: rest ->
           first ^ String.concat "" (List.map capitalize rest))

(* ---- representation decision (container attributes) ---- *)

type representation =
  | Externally_tagged
  | Internally_tagged of string (* tag key *)
  | Adjacently_tagged of string * string (* tag, content *)
  | Untagged
  | Transparent

let representation_of_attrs keys =
  if has_key keys "transparent" then Transparent
  else if has_key keys "untagged" then Untagged
  else
    match (key_value keys "tag", key_value keys "content") with
    | Some tag, Some content -> Adjacently_tagged (tag, content)
    | Some tag, None -> Internally_tagged tag
    | _ -> Externally_tagged

let deny_unknown_fields keys = has_key keys "deny_unknown_fields"

(* Tag values that occur: type 73, kind 8, method 6, mode 5,
   match 1, state 1, handlerType 1, role 1. *)
let occurring_tags =
  [ "type"; "kind"; "method"; "mode"; "match"; "state"; "handlerType"; "role" ]

(* ---- per-field wire decision ---- *)

type default_kind =
  | Required
  | Default_bare (* #[serde(default)]: Default::default *)
  | Default_fn of string (* #[serde(default = "fn")] *)

type field_decision = {
  fd_serialize_name : string option;
      (* None: skip / skip_serializing *)
  fd_deserialize_names : string list;
      (* canonical first, then aliases; []: skip /
         skip_deserializing *)
  fd_default : default_kind;
  fd_skip_serializing_if : string option;
  fd_flatten : bool;
}

(* [container_rule] is the container rename_all (Rule_none when
   absent); an explicit field rename wins over it for both
   directions, aliases are deserialize-only additions. *)
let field_decision ~container_rule ~rust_name keys =
  let canonical =
    match key_value keys "rename" with
    | Some renamed -> renamed
    | None -> apply_to_field container_rule rust_name
  in
  let skip = has_key keys "skip" in
  {
    fd_serialize_name =
      (if skip || has_key keys "skip_serializing" then None
       else Some canonical);
    fd_deserialize_names =
      (if skip || has_key keys "skip_deserializing" then []
       else canonical :: key_values keys "alias");
    fd_default =
      (match List.find_opt (fun (k, _) -> k = "default") keys with
       | None -> Required
       | Some (_, None) -> Default_bare
       | Some (_, Some fn) -> Default_fn fn);
    fd_skip_serializing_if = key_value keys "skip_serializing_if";
    fd_flatten = has_key keys "flatten";
  }

(* Variant wire name: explicit rename wins, else the container
   rename_all applied to the variant; a serde(other) variant
   additionally catches every unknown name on decode and
   serializes under its own wire name. *)
let variant_wire_name ~container_rule ~rust_name keys =
  match key_value keys "rename" with
  | Some renamed -> renamed
  | None -> apply_to_variant container_rule rust_name

let variant_is_other keys = has_key keys "other"
let variant_is_skipped keys = has_key keys "skip"

(* Decode decision for an externally/internally tagged variant
   name against (wire name, is_other) pairs. *)
let decode_variant_name variants name =
  match List.find_opt (fun (wire, _) -> wire = name) variants with
  | Some (wire, _) -> Some wire
  | None -> (
      match List.find_opt (fun (_, is_other) -> is_other) variants with
      | Some (wire, _) -> Some wire
      | None -> None)

(* Duplicate-field decision: serde errors when the canonical
   name and an alias (or the same name twice) both appear,
   regardless of values.  The error names the canonical field. *)
let duplicate_field_error decision present_keys =
  let hits =
    List.filter
      (fun k -> List.mem k decision.fd_deserialize_names)
      present_keys
  in
  if List.length hits > 1 then
    match decision.fd_deserialize_names with
    | canonical :: _ -> Some ("duplicate field `" ^ canonical ^ "`")
    | [] -> None
  else None

(* Unknown-field decision: ignored by default, captured by a
   flatten field, an error under deny_unknown_fields. *)
type unknown_field_outcome =
  | Unknown_ignored
  | Unknown_captured_by_flatten
  | Unknown_rejected of string

let unknown_field_outcome ~container_keys ~has_flatten key =
  if deny_unknown_fields container_keys then
    Unknown_rejected ("unknown field `" ^ key ^ "`")
  else if has_flatten then Unknown_captured_by_flatten
  else Unknown_ignored

(* ---- skip_serializing_if predicate table ---- *)

(* Abstract field value, enough to decide every occurring
   predicate.  Occurrences: Option::is_none 735,
   std::ops::Not::not 95, Vec::is_empty 21, Map::is_empty 2,
   BTreeSet::is_empty 2, and one each of
   should_serialize_reasoning_content, is_true,
   ToolResultMetadata::is_none, BTreeMap::is_empty,
   crate::UserInputOrigin::is_user, VecDeque::is_empty,
   str::is_empty. *)
type pred_value =
  | Pred_none
  | Pred_some
  | Pred_bool of bool
  | Pred_len of int
  | Pred_reasoning of bool (* Some content, has ReasoningText *)
  | Pred_origin_is_user of bool

let skip_serializing_if_predicates =
  [
    ("Option::is_none", 735);
    ("std::ops::Not::not", 95);
    ("Vec::is_empty", 21);
    ("Map::is_empty", 2);
    ("BTreeSet::is_empty", 2);
    ("should_serialize_reasoning_content", 1);
    ("is_true", 1);
    ("ToolResultMetadata::is_none", 1);
    ("BTreeMap::is_empty", 1);
    ("crate::UserInputOrigin::is_user", 1);
    ("VecDeque::is_empty", 1);
    ("str::is_empty", 1);
  ]

(* [None] for a predicate name that does not occur upstream.
   Note the two inverted spellings: is_true skips when the
   value IS true (supports_reasoning_summary_parameter,
   default true), and should_serialize_reasoning_content is
   named for the opposite of what skip_serializing_if does
   with it -- it returns true (skip) exactly when the content
   holds a ReasoningText entry, and for None. *)
let eval_skip_predicate name value =
  match (name, value) with
  | "Option::is_none", Pred_none -> Some true
  | "Option::is_none", Pred_some -> Some false
  | "ToolResultMetadata::is_none", Pred_none -> Some true
  | "ToolResultMetadata::is_none", Pred_some -> Some false
  | "std::ops::Not::not", Pred_bool b -> Some (not b)
  | "is_true", Pred_bool b -> Some b
  | ( ( "Vec::is_empty" | "Map::is_empty" | "BTreeSet::is_empty"
      | "BTreeMap::is_empty" | "VecDeque::is_empty" | "str::is_empty" ),
      Pred_len n ) ->
      Some (n = 0)
  | "should_serialize_reasoning_content", Pred_none -> Some true
  | "should_serialize_reasoning_content", Pred_reasoning has_text ->
      Some has_text
  | "crate::UserInputOrigin::is_user", Pred_origin_is_user b -> Some b
  | _ ->
      if List.mem_assoc name skip_serializing_if_predicates then None
      else None

(* ---- default-fn value table ---- *)

(* Every #[serde(default = "fn")] target in the census, with
   the value it produces (rendered).  Occurrences:
   default_enabled 8, default_input_modalities 3, default_true
   2, and one each of the rest. *)
let default_fn_values =
  [
    ("default_enabled", "true");
    ("default_input_modalities", "[text, image]");
    ("default_true", "true");
    ("default_provider_auth_timeout_ms", "5000");
    ("default_provider_auth_refresh_interval_ms", "300000");
    ("default_provider_auth_cwd", "\".\" (absolute-path of dot)");
    ("default_effective_context_window_percent", "95");
    ("default_item_completed_at_ms", "0");
    ("missing_message_history", "true");
    ("default_hook_source", "unknown");
  ]

(* ---- with / serialize_with / deserialize_with modules ---- *)

type with_module_kind =
  | With_double_option
      (* Option<Option<T>> tri-state: missing = None (via
         default), null = Some None, value = Some (Some v);
         serialize is the inverse and skip_serializing_if
         Option::is_none drops the missing arm *)
  | With_unwrap_or_skip
      (* Option<T>: null/missing decode to None *)
  | With_optional_wire_item_id
      (* Option<ResponseItemId> as Option<String> on the wire *)
  | With_default_on_error
      (* malformed input degrades to the default instead of
         failing the whole decode *)
  | With_empty_path_as_none
      (* Option<PathBuf>: empty path decodes to None *)
  | With_named_codec of string (* bespoke fn, bodied at its type *)

let with_module_kind name =
  let contains sub =
    let n = String.length name and m = String.length sub in
    let rec go i =
      i + m <= n && (String.sub name i m = sub || go (i + 1))
    in
    go 0
  in
  if contains "double_option" then With_double_option
  else if contains "unwrap_or_skip" then With_unwrap_or_skip
  else if name = "OptionalWireItemId" then With_optional_wire_item_id
  else if contains "DefaultOnError" then With_default_on_error
  else if contains "deserialize_empty_path_as_none" then
    With_empty_path_as_none
  else With_named_codec name

(* double_option over JSON: decode a present field value;
   a missing field is handled by #[serde(default)] upstream
   and yields the outer None. *)
let double_option_decode = function
  | J.Null -> Some None
  | v -> Some (Some v)

let double_option_encode = function
  | None -> None (* field omitted under skip_serializing_if *)
  | Some None -> Some J.Null
  | Some (Some v) -> Some v

(* unwrap_or_skip decode of a present field value. *)
let unwrap_or_skip_decode = function J.Null -> None | v -> Some v

(* DefaultOnError: keep the decoded value, else the default. *)
let default_on_error ~default = function
  | Ok v -> v
  | Error _ -> default

(* ---- serde_with container/field families ---- *)

(* #[serde_with::skip_serializing_none] (11): every Option
   field of the container is omitted when None, as if each
   carried skip_serializing_if = "Option::is_none".
   #[serde_as(deserialize_as = "serde_with::DefaultOnError")]
   (5) and #[serde_as(as = "serde_with::base64::Base64")] (1)
   are the field forms; bare #[serde_as] (5) and
   #[serde_with::serde_as] (1) are container markers. *)
let skip_serializing_none_omits = function
  | Pred_none -> true
  | _ -> false

(* ---- checks ---- *)

let checks =
  let rule s = Option.get (rename_rule_of_string s) in
  [
    ( "attr parser splits keys and values",
      parse_attr
        "default, rename = \"environmentId\", alias = \"environment_id\", \
         skip_serializing_if = \"Option::is_none\""
      = [
          ("default", None);
          ("rename", Some "environmentId");
          ("alias", Some "environment_id");
          ("skip_serializing_if", Some "Option::is_none");
        ]
      && parse_attr "other" = [ ("other", None) ]
      && parse_attr "" = []
      && parse_attr "rename = $wire" = [ ("rename", Some "$wire") ]
      && parse_attr "rename = \"$schema\"" = [ ("rename", Some "$schema") ] );
    ( "field rename rules",
      apply_to_field (rule "camelCase") "environment_id" = "environmentId"
      && apply_to_field (rule "camelCase") "id" = "id"
      && apply_to_field (rule "camelCase") "r#async" = "async"
      && apply_to_field (rule "snake_case") "environment_id"
         = "environment_id"
      && apply_to_field (rule "lowercase") "environment_id"
         = "environment_id"
      && apply_to_field (rule "kebab-case") "on_failure" = "on-failure"
      && apply_to_field (rule "SCREAMING_SNAKE_CASE") "not_configured"
         = "NOT_CONFIGURED" );
    ( "variant rename rules",
      apply_to_variant (rule "camelCase") "WorkspaceRoutingReady"
      = "workspaceRoutingReady"
      && apply_to_variant (rule "snake_case") "ProjectRoots"
         = "project_roots"
      && apply_to_variant (rule "lowercase") "Chatgpt" = "chatgpt"
      && apply_to_variant (rule "kebab-case") "OnFailure" = "on-failure"
      && apply_to_variant (rule "SCREAMING_SNAKE_CASE")
           "NotConfiguredForWorkspace"
         = "NOT_CONFIGURED_FOR_WORKSPACE"
      && apply_to_variant (rule "SCREAMING_SNAKE_CASE") "Mo" = "MO" );
    ( "representation decision",
      representation_of_attrs (parse_attr "transparent") = Transparent
      && representation_of_attrs (parse_attr "untagged") = Untagged
      && representation_of_attrs
           (parse_attr "tag = \"type\", rename_all = \"camelCase\"")
         = Internally_tagged "type"
      && representation_of_attrs
           (parse_attr "tag = \"method\", content = \"params\"")
         = Adjacently_tagged ("method", "params")
      && representation_of_attrs (parse_attr "rename_all = \"snake_case\"")
         = Externally_tagged );
    ( "field decision rename alias default skip-if",
      let d =
        field_decision ~container_rule:Rule_none ~rust_name:"environment_id"
          (parse_attr
             "default, rename = \"environmentId\", alias = \
              \"environment_id\", skip_serializing_if = \"Option::is_none\"")
      in
      d.fd_serialize_name = Some "environmentId"
      && d.fd_deserialize_names = [ "environmentId"; "environment_id" ]
      && d.fd_default = Default_bare
      && d.fd_skip_serializing_if = Some "Option::is_none"
      && not d.fd_flatten );
    ( "field decision skip directions",
      let both =
        field_decision ~container_rule:Rule_none ~rust_name:"reply_id"
          (parse_attr "skip")
      in
      let ser_only =
        field_decision ~container_rule:Rule_none
          ~rust_name:"content_token_count"
          (parse_attr "default, skip_serializing")
      in
      let de_only =
        field_decision ~container_rule:Rule_none ~rust_name:"cell_id"
          (parse_attr
             "default, skip_deserializing, skip_serializing_if = \
              \"Option::is_none\"")
      in
      both.fd_serialize_name = None
      && both.fd_deserialize_names = []
      && ser_only.fd_serialize_name = None
      && ser_only.fd_deserialize_names = [ "content_token_count" ]
      && de_only.fd_serialize_name = Some "cell_id"
      && de_only.fd_deserialize_names = [] );
    ( "field decision container rule and flatten",
      let d =
        field_decision ~container_rule:(rule "camelCase")
          ~rust_name:"file_id" (parse_attr "alias = \"file_id\"")
      in
      let flat =
        field_decision ~container_rule:Rule_none ~rust_name:"extra"
          (parse_attr "default, flatten")
      in
      d.fd_serialize_name = Some "fileId"
      && d.fd_deserialize_names = [ "fileId"; "file_id" ]
      && flat.fd_flatten
      && flat.fd_default = Default_bare );
    ( "duplicate field decision",
      let d =
        field_decision ~container_rule:Rule_none ~rust_name:"environment_id"
          (parse_attr "rename = \"environmentId\", alias = \"environment_id\"")
      in
      duplicate_field_error d [ "environmentId"; "environment_id" ]
      = Some "duplicate field `environmentId`"
      && duplicate_field_error d [ "environment_id" ] = None
      && duplicate_field_error d [ "environmentId"; "environmentId" ]
         = Some "duplicate field `environmentId`" );
    ( "unknown field decision",
      unknown_field_outcome
        ~container_keys:(parse_attr "deny_unknown_fields")
        ~has_flatten:false "bogus"
      = Unknown_rejected "unknown field `bogus`"
      && unknown_field_outcome ~container_keys:[] ~has_flatten:true "bogus"
         = Unknown_captured_by_flatten
      && unknown_field_outcome ~container_keys:[] ~has_flatten:false "bogus"
         = Unknown_ignored );
    ( "other variant decode and encode name",
      let variants =
        [ ("available", false); ("enrollment_required", false);
          ("default", true) ]
      in
      decode_variant_name variants "available" = Some "available"
      && decode_variant_name variants "future_mode" = Some "default"
      && decode_variant_name [ ("a", false) ] "b" = None
      && variant_wire_name ~container_rule:(rule "snake_case")
           ~rust_name:"InvalidateScore" (parse_attr "other")
         = "invalidate_score"
      && variant_is_other (parse_attr "other")
      && variant_is_skipped (parse_attr "skip") );
    ( "skip_serializing_if predicates",
      eval_skip_predicate "Option::is_none" Pred_none = Some true
      && eval_skip_predicate "Option::is_none" Pred_some = Some false
      && eval_skip_predicate "std::ops::Not::not" (Pred_bool false)
         = Some true
      && eval_skip_predicate "std::ops::Not::not" (Pred_bool true)
         = Some false
      && eval_skip_predicate "is_true" (Pred_bool true) = Some true
      && eval_skip_predicate "is_true" (Pred_bool false) = Some false
      && eval_skip_predicate "Vec::is_empty" (Pred_len 0) = Some true
      && eval_skip_predicate "str::is_empty" (Pred_len 3) = Some false
      && eval_skip_predicate "should_serialize_reasoning_content" Pred_none
         = Some true
      && eval_skip_predicate "should_serialize_reasoning_content"
           (Pred_reasoning true)
         = Some true
      && eval_skip_predicate "should_serialize_reasoning_content"
           (Pred_reasoning false)
         = Some false
      && eval_skip_predicate "crate::UserInputOrigin::is_user"
           (Pred_origin_is_user true)
         = Some true );
    ( "predicate table totals",
      List.fold_left (fun acc (_, n) -> acc + n) 0
        skip_serializing_if_predicates
      = 862 );
    ( "default fn table",
      List.assoc "default_enabled" default_fn_values = "true"
      && List.assoc "missing_message_history" default_fn_values = "true"
      && List.assoc "default_effective_context_window_percent"
           default_fn_values
         = "95"
      && List.assoc "default_hook_source" default_fn_values = "unknown"
      && List.length default_fn_values = 10 );
    ( "with module classification",
      with_module_kind
        "crate::protocol::serde_helpers::deserialize_double_option"
      = With_double_option
      && with_module_kind "serde_with::rust::unwrap_or_skip"
         = With_unwrap_or_skip
      && with_module_kind "unwrap_or_skip::deserialize"
         = With_unwrap_or_skip
      && with_module_kind "OptionalWireItemId"
         = With_optional_wire_item_id
      && with_module_kind
           "serde_with::As::<serde_with::DefaultOnError>::deserialize"
         = With_default_on_error
      && with_module_kind
           "crate::protocol::serde_helpers::deserialize_empty_path_as_none"
         = With_empty_path_as_none );
    ( "double_option tri-state",
      double_option_decode J.Null = Some None
      && double_option_decode (J.String "x") = Some (Some (J.String "x"))
      && double_option_encode None = None
      && double_option_encode (Some None) = Some J.Null
      && double_option_encode (Some (Some (J.Bool true)))
         = Some (J.Bool true) );
    ( "unwrap_or_skip and default_on_error",
      unwrap_or_skip_decode J.Null = None
      && unwrap_or_skip_decode (J.String "t") = Some (J.String "t")
      && default_on_error ~default:None (Error "malformed") = None
      && default_on_error ~default:None (Ok (Some 1)) = Some 1 );
    ( "skip_serializing_none omits only none",
      skip_serializing_none_omits Pred_none
      && not (skip_serializing_none_omits Pred_some)
      && not (skip_serializing_none_omits (Pred_bool false)) );
    ( "production alias and duplicate fixes",
      let event =
        Codex_protocol_types.request_permissions_event_of_json
          (J.obj
             [ ("environment_id", J.some (J.String "env-1")) ])
      in
      event.Codex_protocol_types.environment_id = Some "env-1"
      && Codex_approvals.exec_approval_request_of_json
           (J.obj
              [
                ("environmentId", J.some (J.String "a"));
                ("environment_id", J.some (J.String "b"));
              ])
         = Error "duplicate field `environmentId`"
      && (match
            Codex_event_payloads.request_permissions_args_of_json
              (J.obj
                 [
                   ("environmentId", J.some (J.String "env-2"));
                   ("permissions", J.some (J.obj []));
                 ])
          with
          | Ok args ->
              args.Codex_event_payloads.rpa_environment_id = Some "env-2"
              && J.find "environment_id"
                   (Codex_event_payloads.request_permissions_args_to_json
                      args)
                 = Some (J.String "env-2")
          | Error _ -> false)
      && Codex_event_payloads.request_permissions_args_of_json
           (J.obj
              [
                ("environment_id", J.some (J.String "a"));
                ("environmentId", J.some (J.String "b"));
                ("permissions", J.some (J.obj []));
              ])
         = Error "duplicate field `environment_id`" );
    ( "occurring rules and tags parse",
      List.for_all
        (fun s -> rename_rule_of_string s <> None)
        occurring_rules
      && List.length occurring_tags = 8
      && List.length known_keys = 24 );
  ]

let check_count = List.length checks
