(* Completeness round 36 (2026-12-25), protocol line: manual
   impl bodies layer, the last layer registered at the end of
   round 35.  Census (codex_manual_impl_census.ml): 840 manual
   impl blocks in the owned crates = 375 inherent + 465 trait,
   1,913 depth-1 methods, 59 associated types, 11 associated
   consts, 503 distinct self types, 259 distinct trait texts
   over 42 trait heads, 71 generic impls, 4 with where clauses,
   3 macro templates, no unsafe or negative impls.  By crate:
   protocol 357, app-server-protocol 213, state 80, rollout 64,
   history 53, prompts 22, utils/path-uri 21,
   utils/model-facing-id 12, utils/redacted-string 9,
   utils/string 4, utils/absolute-path 2,
   utils/output-truncation 2, utils/json-equality 1.
   Macro expansions are not in the 840: the 3 templates
   (v2_enum_from_core inherent+From, client_response_payload_
   from_impl From, and the ExperimentalApi impl inside
   client_request_definitions) expand per instantiation --
   v2_enum_from_core alone has 21 instantiations (42 impls).

   Absent at round start: no per-impl registry and no single
   home for the rare trait families.  The common families
   (From 203, TryFrom 36, Display 34, Debug 26, Deserialize 25,
   Default 23, Serialize 17, JsonSchema 9) were already bodied
   as codecs/constructors/display functions in earlier rounds.
   The absent cluster is the other 92 trait impls over 33 trait
   heads (FromStr 10, Deref 7, Error 6, HasLegacyEvent 6,
   ExperimentalApi 5, PartialEq 4, Read 4,
   ContextualUserFragment 4, AsRef/DerefMut/Eq/PartialOrd/Drop/
   RolloutConfigView/Write 3 each, Hash/Ord/Borrow/Visit/
   SessionModelIdStore/SqliteWriteQueryExt 2 each, and Mul,
   Visitor, MapAccess, Iterator, RolloutFileVisitor, Seek,
   DbTelemetry, Clone, Layer, LogWriter, SqlitePoolWriteExt,
   TypeVisitor, Formatter 1 each).  This module is their home:
   an impl-header parser/classifier with the trait obligation
   table, then the semantic body of each of the 92 over
   modelled inputs, delegating to the production body where
   one already exists under another name.

   Production deviation found by the audit and fixed in place
   (codex_protocol_auxiliary_types.ml): tool_name_qualified
   inserted a dot between namespace and name; upstream
   Display for ToolName concatenates directly (the namespace
   carries its own separator) and renders the bare name for
   the default or absent namespace.  Registered but not
   changed: HashMap's ExperimentalApi blanket impl returns
   the first reason in hash iteration order upstream, which
   is unspecified; the model here takes the caller's order.
   ococ overlap registered only; nothing reused. *)

module Aux = Codex_protocol_auxiliary_types
module Config = Codex_config_types
module Proto = Codex_protocol_types
module Path_uri = Codex_path_uri

(* ---------- impl header parser / classifier ---------- *)

type impl_kind = Inherent | Trait

type impl_family =
  | Fam_inherent
  | Fam_conversion (* From / TryFrom *)
  | Fam_parse (* FromStr *)
  | Fam_format (* Display / Debug *)
  | Fam_default
  | Fam_serde (* Serialize / Deserialize / Visitor / MapAccess /
                 Formatter *)
  | Fam_schema (* JsonSchema *)
  | Fam_ordering (* PartialEq / Eq / PartialOrd / Ord / Hash *)
  | Fam_access (* Deref / DerefMut / AsRef / Borrow *)
  | Fam_io (* Read / Write / Seek / Iterator *)
  | Fam_drop
  | Fam_error
  | Fam_domain (* crate-defined traits *)

type impl_header = {
  ih_generics : string; (* "<...>" or "" *)
  ih_trait : string option; (* full trait text *)
  ih_trait_head : string; (* last path segment, generics off *)
  ih_self : string;
  ih_where : string;
  ih_kind : impl_kind;
  ih_family : impl_family;
  ih_macro_template : bool;
  ih_blanket : bool; (* self is a generic container/reference *)
}

let starts_with ~prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let contains_sub s sub =
  let ls = String.length s and lb = String.length sub in
  let rec go i =
    i + lb <= ls && (String.sub s i lb = sub || go (i + 1))
  in
  lb = 0 || go 0

let trim = String.trim

(* Split a leading "<...>" generics list.  A '>' preceded by
   '-' is the arrow in Fn() -> bool, not a closer. *)
let split_generics h =
  if not (starts_with ~prefix:"<" h) then ("", h)
  else
    let n = String.length h in
    let rec go i depth =
      if i >= n then ("", h)
      else
        match h.[i] with
        | '<' -> go (i + 1) (depth + 1)
        | '>' when i > 0 && h.[i - 1] <> '-' ->
            if depth = 1 then
              ( String.sub h 0 (i + 1),
                trim (String.sub h (i + 1) (n - i - 1)) )
            else go (i + 1) (depth - 1)
        | _ -> go (i + 1) depth
    in
    go 0 0

let split_where h =
  let needle = " where " in
  let lh = String.length h and ln = String.length needle in
  let rec go i =
    if i + ln > lh then (h, "")
    else if String.sub h i ln = needle then
      ( trim (String.sub h 0 i),
        trim (String.sub h (i + ln) (lh - i - ln)) )
    else go (i + 1)
  in
  go 0

(* The trait/self split is the first " for " at angle depth 0,
   so From<Option<bool>> and for<'a> bounds do not split. *)
let split_for h =
  let lh = String.length h in
  let rec go i depth =
    if i + 5 > lh then None
    else
      match h.[i] with
      | '<' -> go (i + 1) (depth + 1)
      | '>' when i > 0 && h.[i - 1] <> '-' -> go (i + 1) (depth - 1)
      | ' ' when depth = 0 && String.sub h i 5 = " for " ->
          Some
            ( trim (String.sub h 0 i),
              trim (String.sub h (i + 5) (lh - i - 5)) )
      | _ -> go (i + 1) depth
  in
  go 0 0

let trait_head_of trait_text =
  let base =
    match String.index_opt trait_text '<' with
    | Some i -> trim (String.sub trait_text 0 i)
    | None -> trim trait_text
  in
  match String.rindex_opt base ':' with
  | Some i -> String.sub base (i + 1) (String.length base - i - 1)
  | None -> base

let family_of_head = function
  | "" -> Fam_inherent
  | "From" | "TryFrom" -> Fam_conversion
  | "FromStr" -> Fam_parse
  | "Display" | "Debug" -> Fam_format
  | "Default" -> Fam_default
  | "Serialize" | "Deserialize" | "Visitor" | "MapAccess"
  | "Formatter" ->
      Fam_serde
  | "JsonSchema" -> Fam_schema
  | "PartialEq" | "Eq" | "PartialOrd" | "Ord" | "Hash" ->
      Fam_ordering
  | "Deref" | "DerefMut" | "AsRef" | "Borrow" -> Fam_access
  | "Read" | "Write" | "Seek" | "Iterator" -> Fam_io
  | "Drop" -> Fam_drop
  | "Error" -> Fam_error
  | _ -> Fam_domain

let is_blanket_self self =
  List.exists
    (fun prefix -> starts_with ~prefix self)
    [ "&"; "Arc<"; "Option<"; "Vec<"; "HashMap<"; "BTreeMap<";
      "Query<"; "QueryAs<" ]
  || (String.length self = 1
      && self.[0] >= 'A' && self.[0] <= 'Z')

let parse_impl_header header =
  let generics, rest = split_generics (trim header) in
  let rest, where_clause = split_where rest in
  let trait_text, self =
    match split_for rest with
    | Some (t, s) -> (Some t, s)
    | None -> (None, rest)
  in
  let head =
    match trait_text with
    | Some t -> trait_head_of t
    | None -> ""
  in
  { ih_generics = generics;
    ih_trait = trait_text;
    ih_trait_head = head;
    ih_self = self;
    ih_where = where_clause;
    ih_kind = (if trait_text = None then Inherent else Trait);
    ih_family = family_of_head head;
    ih_macro_template = contains_sub header "$";
    ih_blanket = trait_text <> None && is_blanket_self self }

(* Required methods per trait head (the obligation an impl
   must discharge; associated types are counted in the census,
   59 across the layer).  Eq and Error may be empty: Eq is a
   marker over PartialEq, Error's source() has a default. *)
let required_methods = function
  | "From" -> [ "from" ]
  | "TryFrom" -> [ "try_from" ]
  | "FromStr" -> [ "from_str" ]
  | "Display" | "Debug" -> [ "fmt" ]
  | "Default" -> [ "default" ]
  | "Serialize" -> [ "serialize" ]
  | "Deserialize" -> [ "deserialize" ]
  | "Visitor" -> [ "expecting" ]
  | "MapAccess" -> [ "next_key_seed"; "next_value_seed" ]
  | "Formatter" -> [ "write_string_fragment" ]
  | "JsonSchema" -> [ "schema_name" ]
  | "PartialEq" -> [ "eq" ]
  | "Eq" -> []
  | "PartialOrd" -> [ "partial_cmp" ]
  | "Ord" -> [ "cmp" ]
  | "Hash" -> [ "hash" ]
  | "Deref" -> [ "deref" ]
  | "DerefMut" -> [ "deref_mut" ]
  | "AsRef" -> [ "as_ref" ]
  | "Borrow" -> [ "borrow" ]
  | "Read" -> [ "read" ]
  | "Write" -> [ "write"; "flush" ]
  | "Seek" -> [ "seek" ]
  | "Iterator" -> [ "next" ]
  | "Drop" -> [ "drop" ]
  | "Error" -> []
  | "Mul" -> [ "mul" ]
  | "Clone" -> [ "clone" ]
  | "HasLegacyEvent" -> [ "as_legacy_events" ]
  | "ExperimentalApi" -> [ "experimental_reason" ]
  | "ContextualUserFragment" ->
      [ "role"; "content_kind"; "markers"; "type_markers"; "body" ]
  | "RolloutConfigView" ->
      [ "codex_home"; "sqlite_config"; "cwd"; "model_provider_id";
        "generate_memories" ]
  | "RolloutFileVisitor" -> [ "visit" ]
  | "TypeVisitor" -> [ "visit" ]
  | "DbTelemetry" -> [ "counter"; "histogram"; "record_duration" ]
  | "Layer" -> [ "on_new_span"; "on_record"; "on_event" ]
  | "LogWriter" -> [ "flush" ]
  | "Visit" ->
      [ "record_i64"; "record_u64"; "record_bool"; "record_f64";
        "record_str"; "record_error"; "record_debug" ]
  | "SessionModelIdStore" ->
      [ "lookup"; "get_or_assign"; "snapshot"; "initialize" ]
  | "SqlitePoolWriteExt" -> [ "begin_immediate" ]
  | "SqliteWriteQueryExt" -> [ "decode_returning_row" ]
  | _ -> []

let obligations_met head methods =
  List.for_all (fun m -> List.mem m methods) (required_methods head)

(* The common families were bodied in earlier rounds; the
   absent cluster is every other trait impl. *)
let common_trait_heads =
  [ "From"; "TryFrom"; "Display"; "Debug"; "Deserialize";
    "Default"; "Serialize"; "JsonSchema" ]

let is_rare_trait_head head =
  head <> "" && not (List.mem head common_trait_heads)

(* ---------- FromStr impls (10) ---------- *)

(* AgentPath: FromStr is TryFrom<&str>, which is from_string;
   validation and wording live in the production body. *)
let agent_path_from_str s =
  match Aux.validate_absolute_agent_path s with
  | Ok () -> Ok s
  | Error e -> Error e

(* ProfileV2Name: non-empty, ASCII alphanumeric / '_' / '-'
   bytes only; the error carries the offending value. *)
let profile_v2_name_from_str = Config.profile_v2_name_of_string

(* ReasoningEffort: nine known spellings, empty is an error,
   anything else is Custom (open string). *)
let reasoning_effort_from_str = Config.reasoning_effort_of_string

(* ThreadHistoryMode: legacy | paginated, else
   "unknown thread history mode `v`". *)
let thread_history_mode_from_str = Proto.thread_history_mode_of_string

(* SandboxPolicy / NetworkSandboxPolicy: FromStr is plain
   serde_json::from_str; FileSystemSandboxPolicy parses the
   raw form then try_into, mapping the conversion error with
   serde_json::Error::custom.  Modelled as the decision over
   the already-parsed JSON value. *)
type json_from_str_decision =
  | Json_direct (* serde_json::from_str::<Self> *)
  | Json_raw_then_try_into (* RawFileSystemSandboxPolicy path *)

let sandbox_policy_from_str_decision = Json_direct
let network_sandbox_policy_from_str_decision = Json_direct
let file_system_sandbox_policy_from_str_decision =
  Json_raw_then_try_into

(* RateLimitReachedType: five snake_case spellings, else
   "unknown rate limit reached type: v" (no backticks). *)
type rate_limit_reached_type =
  | Rate_limit_reached
  | Workspace_owner_credits_depleted
  | Workspace_member_credits_depleted
  | Workspace_owner_usage_limit_reached
  | Workspace_member_usage_limit_reached

let rate_limit_reached_type_from_str = function
  | "rate_limit_reached" -> Ok Rate_limit_reached
  | "workspace_owner_credits_depleted" ->
      Ok Workspace_owner_credits_depleted
  | "workspace_member_credits_depleted" ->
      Ok Workspace_member_credits_depleted
  | "workspace_owner_usage_limit_reached" ->
      Ok Workspace_owner_usage_limit_reached
  | "workspace_member_usage_limit_reached" ->
      Ok Workspace_member_usage_limit_reached
  | other ->
      Error
        (Printf.sprintf "unknown rate limit reached type: %s" other)

(* ThreadSource: four known spellings, anything else is
   Feature(v) -- FromStr never fails. *)
let thread_source_from_str = Proto.thread_source_of_string

(* ModelEnvironmentId: "env" + u64 digits, and the input must
   equal the canonical padded display ignoring ASCII case, so
   ENV007 parses but env7 and env+7 do not. *)
let model_environment_id_from_str =
  Path_uri.model_environment_id_of_string

(* ---------- Deref / DerefMut / AsRef / Borrow (15) ---------- *)

(* Target table: the projection each access impl performs.
   DerefMut on CatalogModel is Arc::make_mut (clone-on-write
   when shared); on ResponseItemEnvelope and RedactedString
   it is a plain &mut to the inner field. *)
type access_target =
  | Target_str (* AgentPath, ProfileV2Name, ResponseItemId,
                  SanitizedGitUrl: Deref/AsRef to str *)
  | Target_model_info (* CatalogModel -> ModelInfo *)
  | Target_response_item (* ResponseItemEnvelope -> ResponseItem,
                            Deref/DerefMut/Borrow *)
  | Target_thread_item_payload (* ThreadItem Borrow *)
  | Target_string (* RedactedString -> String, Deref/DerefMut *)

let access_target_of_self = function
  | "AgentPath" | "ProfileV2Name" | "ResponseItemId"
  | "SanitizedGitUrl" ->
      Some Target_str
  | "CatalogModel" -> Some Target_model_info
  | "ResponseItemEnvelope" -> Some Target_response_item
  | "ThreadItem" -> Some Target_thread_item_payload
  | "RedactedString" -> Some Target_string
  | _ -> None

(* CatalogModel DerefMut: make_mut clones iff the Arc is
   shared; the decision over the strong count. *)
type deref_mut_decision = Mut_in_place | Mut_clone_on_write

let catalog_model_deref_mut_decision ~strong_count =
  if strong_count > 1 then Mut_clone_on_write else Mut_in_place

(* ---------- PartialEq / Eq / PartialOrd / Ord / Hash (13) ---- *)

(* ProfileWorkspaceRoot eq: PathUri display strings equal
   (not the PathUri PartialEq windows-identity rule). *)
let profile_workspace_root_eq a b = a = b

(* ResponseItemId: eq/hash/ord all go through as_str, so an
   id restored with allocation provenance equals, hashes and
   orders as its wire string.  Modelled on the wire strings. *)
let response_item_id_eq a b = a = b
let response_item_id_hash_key a = a
let response_item_id_cmp a b = String.compare a b
let response_item_id_partial_cmp a b = Some (String.compare a b)

(* ToolName Ord: compare (namespace, Some name) for namespaced
   names against (name, None) for plain ones -- so a plain
   "b" sorts after namespaced ("a", "z") but before
   namespaced ("c", "a"), and plain "a" sorts before
   namespaced ("a", anything) because None < Some _. *)
type tool_name_key = { tn_namespace : string option; tn_name : string }

let tool_name_cmp a b =
  let key t =
    match t.tn_namespace with
    | Some ns -> (ns, Some t.tn_name)
    | None -> (t.tn_name, None)
  in
  compare (key a) (key b)

let tool_name_partial_cmp a b = Some (tool_name_cmp a b)

(* SqliteConfig eq: sqlite_home, enforce_delete_on_nfs and
   the local logs dir path only; locks/probes/validation
   history are operational state.  Production body in
   Codex_protocol_error_state_decisions. *)
let sqlite_config_eq = Codex_protocol_error_state_decisions.sqlite_config_equal

(* PathUri eq/hash: identical URLs equal; otherwise both must
   have a windows identity path, hosts equal, and the decoded
   paths ASCII-case-insensitively equal.  Hash follows the
   same identity (host, length, lowercased bytes) and falls
   back to URL hashing for POSIX paths.  Production bodies
   in Codex_path_uri. *)
let path_uri_eq = Path_uri.path_uri_equal
let path_uri_hash_key = Path_uri.path_uri_hash_key

(* ConfigLayerSource PartialOrd: by precedence only, payload
   ignored; User with a profile (21) outranks User (20). *)
type config_layer_source =
  | Layer_packaged_defaults
  | Layer_mdm
  | Layer_system
  | Layer_enterprise_managed
  | Layer_user of string option (* profile *)
  | Layer_project
  | Layer_session_flags
  | Layer_legacy_managed_from_file
  | Layer_legacy_managed_from_mdm

let config_layer_precedence = function
  | Layer_packaged_defaults -> -10
  | Layer_mdm -> 0
  | Layer_system -> 10
  | Layer_enterprise_managed -> 15
  | Layer_user profile -> if profile <> None then 21 else 20
  | Layer_project -> 25
  | Layer_session_flags -> 30
  | Layer_legacy_managed_from_file -> 40
  | Layer_legacy_managed_from_mdm -> 50

let config_layer_partial_cmp a b =
  Some (compare (config_layer_precedence a) (config_layer_precedence b))

(* ---------- Error impls (6) ---------- *)

(* source() decision: empty Error impls (ProfileV2NameParseError,
   UnexpectedResponseError, ModelProviderError) return None;
   CodexErr delegates to details.source(); MetadataReadError
   and RuntimeDbInitError return Some(inner). *)
type error_source_decision =
  | Source_none
  | Source_details (* CodexErr -> details *)
  | Source_inner (* wrapped io / init error *)

let error_source_decision_of_self = function
  | "ProfileV2NameParseError" | "UnexpectedResponseError"
  | "ModelProviderError" ->
      Some Source_none
  | "CodexErr" -> Some Source_details
  | "MetadataReadError" | "RuntimeDbInitError" -> Some Source_inner
  | _ -> None

(* ---------- Mul (1) ---------- *)

(* TruncationPolicy * f64: ceil of the scaled value, cast to
   usize (negative/NaN saturate to 0).  Production body in
   Codex_output_truncation_utils. *)
let truncation_policy_mul =
  Codex_output_truncation_utils.truncation_policy_mul

(* ---------- HasLegacyEvent impls (6) ---------- *)

(* Dispatch table: which TurnItem kinds produce a legacy
   begin/end event, and which delta events produce none.
   ItemStarted ignores show_raw_agent_reasoning; ItemCompleted
   forwards it only to the fallthrough item conversion. *)
type legacy_dispatch =
  | Legacy_begin of string (* legacy event tag *)
  | Legacy_end of string
  | Legacy_none
  | Legacy_fallthrough (* item.as_legacy_events(show_raw) *)

let item_started_legacy_dispatch = function
  | "WebSearch" -> Legacy_begin "web_search_begin"
  | "ImageView" -> Legacy_none
  | "ImageGeneration" -> Legacy_begin "image_generation_begin"
  | "FileChange" -> Legacy_begin "patch_apply_begin"
  | "McpToolCall" -> Legacy_begin "mcp_tool_call_begin"
  | "CommandExecution" -> Legacy_begin "exec_command_begin"
  | "DynamicToolCall" -> Legacy_begin "dynamic_tool_call_request"
  | "CollabAgentToolCall" -> Legacy_begin "collab_agent_spawn_begin"
  | _ -> Legacy_none

let item_completed_legacy_dispatch = function
  | "McpToolCall" -> Legacy_end "mcp_tool_call_end"
  | "FileChange" -> Legacy_end "patch_apply_end"
  | "CommandExecution" -> Legacy_end "exec_command_end"
  | "DynamicToolCall" -> Legacy_end "dynamic_tool_call_response"
  | "CollabAgentToolCall" -> Legacy_end "collab_agent_spawn_end"
  | "SubAgentActivity" -> Legacy_end "sub_agent_activity"
  | "EnteredReviewMode" -> Legacy_end "entered_review_mode"
  | "ExitedReviewMode" -> Legacy_end "exited_review_mode"
  | _ -> Legacy_fallthrough

(* The three delta events and every non-item EventMsg produce
   no legacy events; EventMsg forwards only its five item /
   delta variants. *)
let event_msg_legacy_forwards = function
  | "ItemStarted" | "ItemCompleted" | "AgentMessageContentDelta"
  | "ReasoningContentDelta" | "ReasoningRawContentDelta" ->
      true
  | _ -> false

let delta_legacy_dispatch _event = Legacy_none

(* ---------- ExperimentalApi impls (5) ---------- *)

(* Blanket impls: Option forwards to its contents, Vec /
   HashMap / BTreeMap return the first reason found (hash
   order unspecified upstream; caller order here).  The
   ClientRequest impl is the macro-template dispatch over
   variants, modelled as first-reason over variant reasons. *)
let experimental_reason_option = function
  | None -> None
  | Some reason -> reason

let experimental_reason_first reasons =
  List.find_map (fun r -> r) reasons

(* ---------- ContextualUserFragment impls (4) ---------- *)

type fragment_descriptor = {
  frag_role : string;
  frag_content_kind : string;
  frag_markers : string * string;
}

let guardian_policy_fragment =
  { frag_role = "developer";
    frag_content_kind = "guardian.policy_instructions";
    frag_markers = ("", "") }

let guardian_classifier_fragment =
  { frag_role = "developer";
    frag_content_kind = "guardian.classifier_instructions";
    frag_markers = ("", "") }

let multi_agent_role_fragment ~configured_matches =
  { frag_role = "developer";
    frag_content_kind = "multi_agent.role_instructions";
    frag_markers =
      (if configured_matches then ("", "")
       else ("<multi_agent_role>", "</multi_agent_role>")) }

let permissions_fragment =
  { frag_role = "developer";
    frag_content_kind = "permissions.instructions";
    frag_markers = ("<permissions instructions>", "</permissions instructions>") }

(* Guardian policy body: trim_end the template, split on the
   tenant placeholder, substitute the trimmed extra policy
   inside each part only (placeholder-like text inside either
   policy stays literal), join with the trimmed tenant
   policy, then append the output contract. *)
let replace_all ~pattern ~with_ s =
  if pattern = "" then s
  else
    let lp = String.length pattern and ls = String.length s in
    let buf = Buffer.create ls in
    let rec go i =
      if i + lp <= ls && String.sub s i lp = pattern then begin
        Buffer.add_string buf with_;
        go (i + lp)
      end
      else if i < ls then begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

let split_on_sub ~sep s =
  let lsep = String.length sep and ls = String.length s in
  if lsep = 0 then [ s ]
  else
    let rec go start i acc =
      if i + lsep <= ls && String.sub s i lsep = sep then
        go (i + lsep) (i + lsep)
          (String.sub s start (i - start) :: acc)
      else if i < ls then go start (i + 1) acc
      else List.rev (String.sub s start (ls - start) :: acc)
    in
    go 0 0 []

let trim_end s =
  let rec go i =
    if i > 0
       && (s.[i - 1] = ' ' || s.[i - 1] = '\t' || s.[i - 1] = '\n'
           || s.[i - 1] = '\r')
    then go (i - 1)
    else i
  in
  String.sub s 0 (go (String.length s))

let guardian_policy_body ~template ~tenant_placeholder
    ~extra_placeholder ~tenant_policy ~extra_policy
    ~output_contract ~json_transcript ~json_instructions =
  let prompt =
    split_on_sub ~sep:tenant_placeholder (trim_end template)
    |> List.map
         (replace_all ~pattern:extra_placeholder
            ~with_:(trim extra_policy))
    |> String.concat (trim tenant_policy)
  in
  let instructions = prompt ^ "\n\n" ^ output_contract ^ "\n" in
  if json_transcript then instructions ^ "\n\n" ^ json_instructions
  else instructions

(* Guardian classifier body: substitute the policy into the
   placeholder when present, else append it under a Security
   Policy heading; append the output contract unless the
   trimmed text already ends with it.  (max_tokens truncation
   is applied by the caller through truncate_text.) *)
let guardian_classifier_body ~instructions ~tenant_placeholder
    ~policy ~output_contract ~json_transcript ~json_instructions =
  let instructions =
    if contains_sub instructions tenant_placeholder then
      replace_all ~pattern:tenant_placeholder ~with_:policy
        instructions
    else instructions ^ "\n\n# Security Policy\n" ^ policy
  in
  let trimmed = trim_end instructions in
  let ends_with_contract =
    let lc = String.length output_contract in
    String.length trimmed >= lc
    && String.sub trimmed (String.length trimmed - lc) lc
       = output_contract
  in
  let instructions =
    if ends_with_contract then instructions
    else instructions ^ "\n\n" ^ output_contract
  in
  if json_transcript then instructions ^ "\n\n" ^ json_instructions
  else instructions

(* ---------- RolloutConfigView impls (3) ---------- *)

(* RolloutConfig forwards each accessor to its field; the &T
   and Arc<T> blanket impls forward to the inner value. *)
type rollout_config_view = {
  rcv_codex_home : string;
  rcv_sqlite_home : string;
  rcv_cwd : string;
  rcv_model_provider_id : string;
  rcv_generate_memories : bool;
}

let rollout_config_view_forward view = view
let rollout_config_view_ref_forward view = view
let rollout_config_view_arc_forward view = view

(* ---------- Visitor / MapAccess impls (2) ---------- *)

(* RolloutEventVisitor: expecting writes "a rollout event
   payload"; visit_map captures rejected_audio_file_ids from
   the "error" field only, and only surfaces them for
   TurnComplete events (default empty otherwise).  The
   MapAccess wrapper resets error_field on every key and
   size_hint forwards. *)
let rollout_event_visitor_expecting = "a rollout event payload"

let rollout_event_rejected_audio ~is_turn_complete ~captured =
  if is_turn_complete then Option.value captured ~default:[]
  else []

type rollout_event_map_state = { rem_error_field : bool }

let rollout_event_map_next_key key =
  { rem_error_field = key = "error" }

(* ---------- Read / Write / Seek / Iterator impls (9) ---------- *)

(* LimitedRead: at the budget limit with a non-empty buffer,
   probe one byte; excess is FileTooLarge with this wording,
   but every in-budget byte is returned first. *)
type limited_read_decision =
  | Limited_read_inner
  | Limited_read_too_large of string

let limited_read_decision ~limit ~buf_len ~probe_read =
  if limit = 0 && buf_len > 0 && probe_read <> 0 then
    Limited_read_too_large "decoded rollout exceeds the size limit"
  else Limited_read_inner

(* CancellableReader: check before and after the inner read,
   cap each read at 64KiB; Seek checks before only. *)
let cancellable_read_limit buf_len = min buf_len (64 * 1024)

type cancellable_decision =
  | Cancellable_proceed
  | Cancellable_cancelled

let cancellable_decision ~cancelled =
  if cancelled then Cancellable_cancelled else Cancellable_proceed

(* DiagnosticDecoder: decoded_bytes saturates; the first
   failure captures details and reports at most once per
   60s; later failures are not re-captured. *)
let diagnostic_decoder_report ~last_report_age_secs =
  match last_report_age_secs with
  | None -> true
  | Some age -> age >= 60

(* Source: capture up to the header capacity from the head of
   each read. *)
let source_header_capture ~header_len ~header_capacity ~bytes_read =
  min bytes_read (header_capacity - header_len)

(* CountingWriter / JsonByteCounter: saturating byte count,
   always report the full length written, flush is Ok. *)
let counting_writer_add ~bytes ~written =
  let total = bytes + written in
  if total < bytes then max_int else total

(* BoundedBuffer: a write that would exceed max_bytes is
   WriteZero "JSON byte limit exceeded", nothing appended. *)
type bounded_buffer_decision =
  | Bounded_append of int
  | Bounded_write_zero of string

let bounded_buffer_write ~current_len ~max_bytes ~write_len =
  if write_len > max 0 (max_bytes - current_len) then
    Bounded_write_zero "JSON byte limit exceeded"
  else Bounded_append write_len

(* MeasuredLines Iterator: a closed stop channel yields None
   both before and after pulling the next line (the pulled
   line is dropped); metrics duration saturates, reached_eof
   tracks line.is_none, read_any_line only on Ok. *)
type measured_lines_decision =
  | Measured_none_stopped
  | Measured_yield of bool (* is_ok *)
  | Measured_eof

let measured_lines_decision ~stopped_before ~stopped_after ~line =
  if stopped_before || stopped_after then Measured_none_stopped
  else
    match line with
    | None -> Measured_eof
    | Some is_ok -> Measured_yield is_ok

(* ---------- Drop impls (3) ---------- *)

(* ReadMetrics drop: no metrics client, no emission; failure
   wins over eof, eof over partial. *)
type read_metrics_outcome = Rm_failed | Rm_eof | Rm_partial

let read_metrics_drop_outcome ~has_failure ~reached_eof =
  if has_failure then Rm_failed
  else if reached_eof then Rm_eof
  else Rm_partial

let read_metrics_drop_tags ~format ~outcome ~stage ~error_kind
    ~reason ~read_progress =
  match outcome with
  | Rm_failed ->
      [ ("format", format); ("outcome", "failed");
        ("stage", stage); ("error_kind", error_kind);
        ("reason", reason); ("read_progress", read_progress) ]
  | Rm_eof ->
      [ ("format", format); ("outcome", "eof"); ("stage", "none");
        ("error_kind", "none"); ("reason", "none");
        ("read_progress", "none") ]
  | Rm_partial ->
      [ ("format", format); ("outcome", "partial");
        ("stage", "none"); ("error_kind", "none");
        ("reason", "none"); ("read_progress", "none") ]

(* RolloutMaintenanceGuard drop: unlock, ignoring errors.
   WriterLockGuard drop: coordinate, try-lock (WouldBlock
   leaves the file for the next writer), close then remove,
   NotFound tolerated. *)
type writer_lock_drop_decision =
  | Writer_lock_leave_file
  | Writer_lock_remove_file
  | Writer_lock_warn_and_return

let writer_lock_drop_decision ~coordination_open ~try_lock =
  if not coordination_open then Writer_lock_warn_and_return
  else
    match try_lock with
    | `Would_block -> Writer_lock_leave_file
    | `Error -> Writer_lock_warn_and_return
    | `Locked -> Writer_lock_remove_file

let writer_lock_remove_tolerated ~error_kind =
  error_kind = "NotFound"

(* ---------- DbTelemetry / visitors / tracing impls ---------- *)

(* OtelDbTelemetry: every call gains the originator tag; the
   two log-write byte histograms use explicit boundaries. *)
let db_telemetry_histogram_uses_boundaries name =
  name = "codex.sqlite.logs.write.bytes"
  || name = "codex.sqlite.logs.write.max_entry_bytes"

(* FilesByCreatedAtVisitor::visit control flow, in order:
   scan cap with a full page breaks with more available;
   anchor-skipped entries continue; a full page breaks with
   more available; otherwise build (which may filter the
   item out) and continue. *)
type rollout_file_visit_decision =
  | Visit_break_more
  | Visit_continue_skip
  | Visit_continue_build

let rollout_file_visit_decision ~scanned ~max_scan_files ~items_len
    ~page_size ~anchor_should_skip =
  if scanned >= max_scan_files && items_len >= page_size then
    Visit_break_more
  else if anchor_should_skip then Visit_continue_skip
  else if items_len = page_size then Visit_break_more
  else Visit_continue_build

(* TypeScriptFixtureCollector: the first collection error is
   sticky; later visits are no-ops. *)
let type_visitor_visit ~has_error = not has_error

(* LogDbLayer Clone shares sender, failure flag, reporter and
   process uuid (all Arc/clone-shared upstream). *)
let log_db_layer_clone_shares =
  [ "sender"; "has_write_failure"; "failure_reporter";
    "process_uuid" ]

(* LogDbLayer on_event filter table, in order.  Returns the
   drop reason or None to record the event. *)
let log_db_event_drop_reason ~target ~level ~message =
  let first_segment =
    match String.index_opt target ':' with
    | Some i -> String.sub target 0 i
    | None -> target
  in
  if List.mem first_segment [ "sqlx"; "sqlx_core"; "sqlx_sqlite" ] then Some "sqlx_target"
  else if level = "TRACE"
          && List.mem first_segment [ "tokio"; "runtime" ]
  then Some "runtime_trace"
  else if
    List.mem target
      [ "log"; "opentelemetry-otlp"; "opentelemetry-http" ]
  then Some "bridged_or_otlp"
  else if
    target = "opentelemetry_sdk"
    && (level = "TRACE" || level = "DEBUG")
  then Some "sdk_meta_event"
  else if
    target = "h2::proto::ping_pong"
    && (match message with
        | Some m ->
            starts_with ~prefix:"recv PING ack that we never sent: " m
        | None -> false)
  then Some "h2_ping_ack"
  else None

(* SpanFieldVisitor / MessageVisitor record_* all funnel to
   record_field with the Display form (Debug for record_debug).
   Rust f64 Display: 1.0 renders "1", 1.5 renders "1.5". *)
let visit_record_i64 v = Int64.to_string v
let visit_record_bool v = if v then "true" else "false"

let visit_record_f64 v =
  if v = Float.trunc v && Float.abs v < 1e15 then
    Printf.sprintf "%.0f" v
  else Printf.sprintf "%g" v

(* ---------- SessionModelIdStore impls (2) ---------- *)

(* Both stores share the lookup/get_or_assign/snapshot/
   initialize contract; the state store rechecks under
   BEGIN IMMEDIATE and only the ordinal-0 row carries
   initial_state, the memory store holds the maps under a
   poison-tolerant lock and initialize replaces wholesale. *)
type model_id_store_kind = Store_state_sqlite | Store_memory

let model_id_store_initial_state_on_ordinal_zero = function
  | Store_state_sqlite -> true
  | Store_memory -> false

(* ---------- Sqlite write ext impls (3) ---------- *)

(* begin_immediate retries only on busy; Query rows decode
   as themselves, QueryAs rows through FromRow. *)
let sqlite_begin_immediate_retries ~is_busy = is_busy

type sqlite_write_decode = Decode_row_identity | Decode_from_row

let sqlite_write_decode_of_self = function
  | "Query<'q, Sqlite, SqliteArguments>" -> Some Decode_row_identity
  | "QueryAs<'q, Sqlite, O, SqliteArguments>" -> Some Decode_from_row
  | _ -> None

(* ---------- Formatter impl (1) ---------- *)

(* AsciiJsonFormatter::write_string_fragment: ASCII passes
   through, every non-ASCII char is escaped as \uXXXX per
   UTF-16 code unit (surrogate pairs for astral chars),
   lowercase hex. *)
let ascii_json_escape_fragment s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then begin
      let c = s.[i] in
      if Char.code c < 0x80 then begin
        Buffer.add_char buf c;
        go (i + 1)
      end
      else begin
        let len, cp =
          if Char.code c >= 0xF0 then
            ( 4,
              ((Char.code c land 0x07) lsl 18)
              lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
              lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
              lor (Char.code s.[i + 3] land 0x3F) )
          else if Char.code c >= 0xE0 then
            ( 3,
              ((Char.code c land 0x0F) lsl 12)
              lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
              lor (Char.code s.[i + 2] land 0x3F) )
          else
            ( 2,
              ((Char.code c land 0x1F) lsl 6)
              lor (Char.code s.[i + 1] land 0x3F) )
        in
        if cp < 0x10000 then
          Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
        else begin
          let v = cp - 0x10000 in
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x\\u%04x"
               (0xD800 + (v lsr 10))
               (0xDC00 + (v land 0x3FF)))
        end;
        go (i + len)
      end
    end
  in
  go 0;
  Buffer.contents buf

(* ---------- checks ---------- *)

let checks =
  [ ( "header inherent",
      let h = parse_impl_header "PlanType" in
      h.ih_kind = Inherent && h.ih_self = "PlanType"
      && h.ih_family = Fam_inherent );
    ( "header trait with generics and arrow bound",
      let h =
        parse_impl_header
          "<R: Read, F: Fn() -> bool> Read for CancellableReader<R, F>"
      in
      h.ih_trait_head = "Read"
      && h.ih_self = "CancellableReader<R, F>"
      && h.ih_family = Fam_io );
    ( "header path trait and where clause",
      let h =
        parse_impl_header
          "<S> Layer<S> for LogDbLayer where S: Subscriber"
      in
      h.ih_trait_head = "Layer" && h.ih_self = "LogDbLayer"
      && h.ih_where = "S: Subscriber" && h.ih_family = Fam_domain );
    ( "header macro template and blanket",
      let h = parse_impl_header "From<$Src> for $Name" in
      h.ih_macro_template && h.ih_family = Fam_conversion
      && (parse_impl_header
            "<T: ExperimentalApi> ExperimentalApi for Option<T>")
           .ih_blanket );
    ( "obligations empty eq and error",
      obligations_met "Eq" [] && obligations_met "Error" []
      && not (obligations_met "Deref" [])
      && obligations_met "Write" [ "write"; "flush" ] );
    ( "fromstr agent path and profile name",
      agent_path_from_str "/root" = Ok "/root"
      && (match agent_path_from_str "root" with
          | Error _ -> true
          | Ok _ -> false)
      && profile_v2_name_from_str "work-1" = Ok "work-1"
      && (match profile_v2_name_from_str "a b" with
          | Error _ -> true
          | Ok _ -> false) );
    ( "fromstr reasoning effort and history mode",
      reasoning_effort_from_str "" =
        Error "reasoning_effort must not be empty"
      && thread_history_mode_from_str "paginated"
         = Ok Proto.History_paginated
      && thread_history_mode_from_str "x"
         = Error "unknown thread history mode `x`" );
    ( "fromstr rate limit and thread source",
      rate_limit_reached_type_from_str "rate_limit_reached"
      = Ok Rate_limit_reached
      && rate_limit_reached_type_from_str "x"
         = Error "unknown rate limit reached type: x"
      && thread_source_from_str "automation"
         = Proto.Thread_feature "automation" );
    ( "fromstr model environment id padding",
      (match model_environment_id_from_str "ENV007" with
       | Ok _ -> true
       | Error _ -> false)
      && (match model_environment_id_from_str "env7" with
          | Error _ -> true
          | Ok _ -> false) );
    ( "access targets and catalog make_mut",
      access_target_of_self "CatalogModel" = Some Target_model_info
      && access_target_of_self "ThreadItem"
         = Some Target_thread_item_payload
      && catalog_model_deref_mut_decision ~strong_count:1
         = Mut_in_place
      && catalog_model_deref_mut_decision ~strong_count:2
         = Mut_clone_on_write );
    ( "tool name ord tuple semantics",
      tool_name_cmp
        { tn_namespace = None; tn_name = "b" }
        { tn_namespace = Some "a"; tn_name = "z" }
      > 0
      && tool_name_cmp
           { tn_namespace = None; tn_name = "a" }
           { tn_namespace = Some "a"; tn_name = "a" }
         < 0 );
    ( "tool name display concatenation",
      Aux.tool_name_qualified
        { Aux.namespace = "mcp__x__"; name = "run" }
      = "mcp__x__run"
      && Aux.tool_name_qualified
           { Aux.namespace = "functions"; name = "run" }
         = "run"
      && Aux.tool_name_qualified { Aux.namespace = ""; name = "run" }
         = "run" );
    ( "config layer precedence",
      config_layer_precedence Layer_packaged_defaults = -10
      && config_layer_precedence (Layer_user (Some "p")) = 21
      && config_layer_partial_cmp Layer_project Layer_system
         = Some 1 );
    ( "error source decisions",
      error_source_decision_of_self "CodexErr" = Some Source_details
      && error_source_decision_of_self "ModelProviderError"
         = Some Source_none
      && error_source_decision_of_self "RuntimeDbInitError"
         = Some Source_inner );
    ( "legacy dispatch",
      item_started_legacy_dispatch "ImageView" = Legacy_none
      && item_completed_legacy_dispatch "AgentMessage"
         = Legacy_fallthrough
      && event_msg_legacy_forwards "ItemStarted"
      && not (event_msg_legacy_forwards "TurnStarted") );
    ( "experimental blanket first reason",
      experimental_reason_option None = None
      && experimental_reason_first [ None; Some "r"; Some "s" ]
         = Some "r" );
    ( "guardian policy body substitution",
      guardian_policy_body ~template:"A {{tenant}} B {{extra}} "
        ~tenant_placeholder:"{{tenant}}"
        ~extra_placeholder:"{{extra}}" ~tenant_policy:" T "
        ~extra_policy:" E " ~output_contract:"C"
        ~json_transcript:false ~json_instructions:"J"
      = "A T B E\n\nC\n" );
    ( "guardian classifier body appends",
      guardian_classifier_body ~instructions:"base"
        ~tenant_placeholder:"{{tenant}}" ~policy:"P"
        ~output_contract:"C" ~json_transcript:false
        ~json_instructions:"J"
      = "base\n\n# Security Policy\nP\n\nC" );
    ( "io decisions",
      limited_read_decision ~limit:0 ~buf_len:8 ~probe_read:1
      = Limited_read_too_large
          "decoded rollout exceeds the size limit"
      && limited_read_decision ~limit:0 ~buf_len:0 ~probe_read:1
         = Limited_read_inner
      && cancellable_read_limit 100000 = 65536
      && bounded_buffer_write ~current_len:9 ~max_bytes:10
           ~write_len:2
         = Bounded_write_zero "JSON byte limit exceeded" );
    ( "measured lines and drop outcome",
      measured_lines_decision ~stopped_before:false
        ~stopped_after:true ~line:(Some true)
      = Measured_none_stopped
      && read_metrics_drop_outcome ~has_failure:true
           ~reached_eof:true
         = Rm_failed
      && writer_lock_drop_decision ~coordination_open:true
           ~try_lock:`Would_block
         = Writer_lock_leave_file );
    ( "visit flow and log filter",
      rollout_file_visit_decision ~scanned:10 ~max_scan_files:10
        ~items_len:5 ~page_size:5 ~anchor_should_skip:true
      = Visit_break_more
      && log_db_event_drop_reason ~target:"sqlx::query"
           ~level:"DEBUG" ~message:None
         = Some "sqlx_target"
      && log_db_event_drop_reason ~target:"codex_core"
           ~level:"INFO" ~message:(Some "hi")
         = None );
    ( "ascii json formatter escapes",
      ascii_json_escape_fragment "a\xc3\xa9b" = "a\\u00e9b"
      && ascii_json_escape_fragment "\xf0\x9f\x98\x80"
         = "\\ud83d\\ude00" );
    ( "visit record formatting",
      visit_record_f64 1.0 = "1" && visit_record_f64 1.5 = "1.5"
      && visit_record_bool true = "true" );
    ( "rare head classification",
      is_rare_trait_head "Deref" && not (is_rare_trait_head "From")
      && not (is_rare_trait_head "") ) ]

let check_count = List.length checks
