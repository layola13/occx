(* Protocol round 13 (T2 protocol, 2026-12-23; transcription
   only, hard rule until 2026-12-24 07:36 CST: no network, no
   login/dialogue testing, no debugging, no compare/golden
   execution; minimal compile sanity only).

   This round clears the registered long tail by transcribing
   the generator BODIES and precision layers earlier rounds
   registered as plans/tables:
   - app-server-protocol/src/export.rs (cfg(test) generation
     body, 3,142 lines upstream): experimental TS/JSON
     filtering, schema bundle + flat-v2 bundle construction,
     ref rewriting, variant-title annotation, index.ts
     generation, header/trim rules, and its 7 unit tests as
     verdict functions (crate goldens).
   - experimental_api.rs + codex-experimental-api-macros:
     ExperimentalApi derive semantics and the inventory
     registry (86 experimental client methods, 94 struct
     fields, 5 enum variants at 52baeae).
   - sdk/python/scripts/update_sdk_artifacts.py generation
     body: bundle normalization (flatten/open-ended enum,
     annotate, email/guardian/ThreadItem patches), datamodel-
     codegen invocation shape, post-passes (open enums,
     inline-media renames, legacy alias, display fallback,
     timestamp normalization), notification registry
     generation, public-API field tables.
   - Generated schema codec bodies: TS declaration rendering,
     Python class rendering and JSON Schema (schemars shape)
     rendering from a schema AST, plus encode/decode codecs
     executing over that AST (the per-type bodies the
     generators emit, as one interpreter).
   - Precomputed compare deepening: internal RolloutLine
     schema construction (the one internal_json_schema
     entry), stable/experimental write plans over decoded
     maps, per-map diff classification with upstream
     contexts. Transcribed, NOT executed against archives.
   - Precision corners: serde_json strict parser with
     upstream error wording/positions, pretty formatter,
     sort_all_objects, Number classification; Ryu shortest
     float rendering (f64/f32, JSON shape) and ECMA-262
     Number::toString / parseFloat / parseInt contrast;
     ECMA string UTF-16 indexing; zstd frame/window/
     dictionary/block precision tables.

   Reuse (iron rule): Codex_json.t (ococ lib/json.ml value
   shape, source-text numbers), Codex_regexp_pydantic_interpreter scan/
   filter helpers and golden verdict shapes,
   Codex_precomputed_payload registry/compare,
   Codex_json_schema_validator_codecs plans, Codex_zstd_entropy frame
   primitives. ococ has no codex export/python-codegen/
   precomputed semantics (its codemode_schema/schema_
   contracts are opencode schema semantics), so the
   generator bodies are re-transcribed from upstream; no
   dune dependency on the ococ library. *)


(* File-size split (2026-12-23, user rule: no source file
   over 2000 lines): the original 6,513-line
   codex_schema_generator_facade.ml is split at its section boundaries
   into five codex_schema_generator_*.ml modules, code moved
   verbatim with no semantic change. Later parts [open]
   earlier parts (sequential dependency, as in the original
   single file); codex_schema_generator_facade.ml remains as a facade
   re-exporting all five parts via [include], so existing
   references to Codex_schema_generator_facade are unchanged. *)

module J = Codex_json
module Sem = Codex_json_schema_validator_codecs
module PP = Codex_precomputed_payload
module Regexp_pydantic = Codex_regexp_pydantic_interpreter
module ZE = Codex_zstd_entropy
module LT = Codex_precomputed_export_pydantic_plans

(* ============================================================
   0. String / JSON object helpers (serde_json::Map shape)

   serde_json::Map without preserve_order is a BTreeMap:
   iteration is byte-lexicographic and duplicate insertion
   replaces. Codex_json keeps association lists (source
   order, for rollout fidelity); the generator layer sorts
   explicitly where upstream relies on Map order
   (sort_all_objects before pretty printing), and object
   equality here is key-set based like Value equality. *)

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with suffix s =
  let n = String.length suffix in
  String.length s >= n
  && String.sub s (String.length s - n) n = suffix

let find_sub_from s sub start =
  let n = String.length s and m = String.length sub in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sub then Some i
    else go (i + 1)
  in
  if m = 0 then Some start else go (max 0 start)

let contains_sub s sub = find_sub_from s sub 0 <> None

let replace_all s from into =
  if from = "" then s
  else
    let buf = Buffer.create (String.length s) in
    let rec go i =
      match find_sub_from s from i with
      | None -> Buffer.add_substring buf s i (String.length s - i)
      | Some j ->
          Buffer.add_substring buf s i (j - i);
          Buffer.add_string buf into;
          go (j + String.length from)
    in
    go 0;
    Buffer.contents buf

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n'
                   || s.[!i] = '\r') do
    incr i
  done;
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n'
                     || s.[!j] = '\r') do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let trim_end_chars chars s =
  let n = ref (String.length s) in
  while !n > 0 && List.mem s.[!n - 1] chars do
    decr n
  done;
  String.sub s 0 !n

let split_on_char_keep_empty c s =
  let rec go i acc =
    match String.index_from_opt s i c with
    | None -> List.rev (String.sub s i (String.length s - i) :: acc)
    | Some j -> go (j + 1) (String.sub s i (j - i) :: acc)
  in
  go 0 []

let dedup_sorted xs =
  match List.sort String.compare xs with
  | [] -> []
  | x :: rest ->
      let rec go prev acc = function
        | [] -> List.rev acc
        | y :: ys ->
            if y = prev then go prev acc ys
            else go y (y :: acc) ys
      in
      go x [ x ] rest

let obj_fields = function J.Object fs -> fs | _ -> []
let obj_get key v = J.find key v

let obj_get_string key v =
  match obj_get key v with Some (J.String s) -> Some s | _ -> None

let obj_has key v = obj_get key v <> None

(* Map::insert: replace in place (position kept under
   preserve_order; irrelevant after sort_all_objects),
   otherwise append. Returns the new object value. *)
let obj_set key value = function
  | J.Object fs ->
      if List.mem_assoc key fs then
        J.Object
          (List.map
             (fun (k, v) -> if k = key then (k, value) else (k, v))
             fs)
      else J.Object (fs @ [ (key, value) ])
  | other -> other

let obj_remove key = function
  | J.Object fs ->
      J.Object (List.filter (fun (k, _) -> k <> key) fs)
  | other -> other

let obj_map_values f = function
  | J.Object fs -> J.Object (List.map (fun (k, v) -> (k, f k v)) fs)
  | other -> other

let rec map_json f v =
  match f v with
  | Some v' -> v'
  | None -> (
      match v with
      | J.Array xs -> J.Array (List.map (map_json f) xs)
      | J.Object fs ->
          J.Object (List.map (fun (k, x) -> (k, map_json f x)) fs)
      | leaf -> leaf)

(* Value::sort_all_objects: recursively sort every object's
   keys (byte order); arrays keep their order. *)
let rec sort_all_objects = function
  | J.Object fs ->
      J.Object
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, sort_all_objects v)) fs))
  | J.Array xs -> J.Array (List.map sort_all_objects xs)
  | leaf -> leaf

(* serde_json::to_string_pretty: 2-space indent, ": " after
   keys, empty object/array stay "{}" / "[]", no trailing
   newline. Numbers print as their source text (Number
   storage), strings with the compact escape table. *)
let pretty_json value =
  let buf = Buffer.create 1024 in
  let indent level = Buffer.add_string buf (String.make (level * 2) ' ') in
  let rec go level = function
    | J.Object [] -> Buffer.add_string buf "{}"
    | J.Array [] -> Buffer.add_string buf "[]"
    | J.Object fs ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (k, v) ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (level + 1);
            J.escape_into buf k;
            Buffer.add_string buf ": ";
            go (level + 1) v)
          fs;
        Buffer.add_char buf '\n';
        indent level;
        Buffer.add_char buf '}'
    | J.Array xs ->
        Buffer.add_string buf "[\n";
        List.iteri
          (fun i v ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (level + 1);
            go (level + 1) v)
          xs;
        Buffer.add_char buf '\n';
        indent level;
        Buffer.add_char buf ']'
    | leaf -> J.print_into buf leaf
  in
  go 0 value;
  Buffer.contents buf

(* write_pretty_json body: clone, sort_all_objects, pretty
   serialize; the file write itself is the caller's (error
   contexts verbatim in the plan records below). *)
let write_pretty_json_text value = pretty_json (sort_all_objects value)

(* ============================================================
   1. experimental_api.rs + derive macro semantics

   ExperimentalApi::experimental_reason returns the FIRST
   reason in declaration order. Derive rules
   (codex-experimental-api-macros):
   - struct named field #[experimental("reason")]: presence
     check by type shape -- Option<_> is_some, Vec/HashMap/
     BTreeMap non-empty, bool itself, anything else always
     present (true); registers an ExperimentalField with
     field_name = snake_to_camel(field ident) (serde rename
     is NOT consulted).
   - struct field #[experimental(nested)]: recurse into the
     field's experimental_reason; no registry entry.
   - tuple struct field #[experimental("reason")]: same
     presence rule by index; field_name = index string.
   - enum variant #[experimental("reason")]: that variant
     always reports the reason; other variants report None
     (nested payloads are NOT inspected by the enum derive).
   - unions: compile error "ExperimentalApi does not
     support unions".
   - blanket impls: Option<T>, Vec<T>, HashMap<K,V>,
     BTreeMap<K,V> delegate (first Some wins; map order is
     iteration order, unspecified for HashMap).
   experimental_required_message: "{reason} requires
   experimentalApi capability". *)

type experimental_field = {
  ef_type_name : string;
  ef_field_name : string;
  ef_reason : string;
}

let experimental_required_message reason =
  reason ^ " requires experimentalApi capability"

let snake_to_camel s =
  let buf = Buffer.create (String.length s) in
  let upper = ref false in
  String.iter
    (fun ch ->
      if ch = '_' then upper := true
      else if !upper then begin
        Buffer.add_char buf (Char.uppercase_ascii ch);
        upper := false
      end
      else Buffer.add_char buf ch)
    s;
  Buffer.contents buf

type presence_kind =
  | Presence_option
  | Presence_collection
  | Presence_bool
  | Presence_always

let presence_kind_of_type_name type_name =
  let last_segment =
    match String.rindex_opt type_name ':' with
    | Some i -> String.sub type_name (i + 1)
                  (String.length type_name - i - 1)
    | None -> type_name
  in
  let head =
    match String.index_opt last_segment '<' with
    | Some i -> String.sub last_segment 0 i
    | None -> trim last_segment
  in
  match head with
  | "Option" -> Presence_option
  | "Vec" | "HashMap" | "BTreeMap" -> Presence_collection
  | "bool" -> Presence_bool
  | _ -> Presence_always

(* Presence of a field value as JSON: Option None is absent
   or null, collection empty, bool false; always = present
   regardless (even null -- the derive checks the Rust
   value, not its serialization). *)
let experimental_presence kind value =
  match kind with
  | Presence_option -> (
      match value with None | Some J.Null -> false | Some _ -> true)
  | Presence_collection -> (
      match value with
      | Some (J.Array (_ :: _)) -> true
      | Some (J.Object (_ :: _)) -> true
      | _ -> false)
  | Presence_bool -> value = Some (J.Bool true)
  | Presence_always -> true

(* First-reason fold over (reason, present) checks in
   declaration order, with nested reasons interleaved at
   their field position. *)
type experimental_check =
  | Check_field of string * bool
  | Check_nested of string option

let experimental_reason_of_checks checks =
  List.find_map
    (function
      | Check_field (reason, true) -> Some reason
      | Check_field (_, false) -> None
      | Check_nested reason -> reason)
    checks

let experimental_reason_option = function
  | None -> None
  | Some reason -> reason

let experimental_reason_vec reasons = List.find_map (fun r -> r) reasons

(* 86 experimental client methods, in macro declaration order;
   EXPERIMENTAL_CLIENT_METHODS carries the wire name for each
   (empty string for stable entries upstream), the param/response
   type lists carry stringify! of the type path (stable_schema
   wins for the response when present). *)
let experimental_client_methods =
  [ "server/diagnostics" ;
    "userVerification/status" ;
    "userVerification/enroll" ;
    "userVerification/delete" ;
    "userVerification/verify" ;
    "userVerification/cancel" ;
    "thread/sample" ;
    "thread/sample/cancel" ;
    "thread/increment_elicitation" ;
    "thread/decrement_elicitation" ;
    "thread/prediction/request" ;
    "thread/queue/add" ;
    "thread/queue/list" ;
    "thread/queue/update" ;
    "thread/queue/delete" ;
    "thread/queue/reorder" ;
    "thread/queue/start" ;
    "thread/environment/attach" ;
    "thread/settings/update" ;
    "thread/memoryMode/set" ;
    "thread/memory/read" ;
    "memory/status" ;
    "memory/reset" ;
    "rollout/compress" ;
    "thread/backgroundTerminals/clean" ;
    "thread/backgroundTerminals/list" ;
    "thread/backgroundTerminals/terminate" ;
    "project/list" ;
    "project/read" ;
    "project/create" ;
    "project/import" ;
    "project/update" ;
    "project/move" ;
    "project/delete" ;
    "thread/search" ;
    "thread/search/stream" ;
    "thread/search/cancel" ;
    "thread/search/stream/cancel" ;
    "thread/searchOccurrences" ;
    "thread/readState/update" ;
    "thread/metadata/list" ;
    "thread/items/read" ;
    "thread/images/read" ;
    "thread/guardianReview" ;
    "thread/prepareApprovedPlan" ;
    "plugin/search" ;
    "fs/createUniqueDirectory" ;
    "turn/settings/update" ;
    "thread/realtime/start" ;
    "thread/realtime/appendAudio" ;
    "thread/realtime/appendText" ;
    "thread/realtime/appendSpeech" ;
    "thread/realtime/stop" ;
    "thread/timeline/list" ;
    "thread/realtime/list" ;
    "thread/realtime/listVoices" ;
    "remoteControl/enable" ;
    "remoteControl/disable" ;
    "remoteControl/status/read" ;
    "remoteControl/pairing/start" ;
    "remoteControl/pairing/status" ;
    "remoteControl/client/list" ;
    "remoteControl/client/revoke" ;
    "collaborationMode/list" ;
    "mock/experimentalMethod" ;
    "environment/add" ;
    "environment/info" ;
    "environment/status" ;
    "mcpServer/event/stream/start" ;
    "mcpServer/event/stream/stop" ;
    "account/bedrock/discover" ;
    "account/bedrock/setup" ;
    "account/gcp/setup" ;
    "account/bedrock/checkGovCloudRequirements" ;
    "accountSession/add" ;
    "accountSession/list" ;
    "accountSession/switch" ;
    "account/voiceSettings/read" ;
    "account/voiceSettings/write" ;
    "process/spawn" ;
    "process/writeStdin" ;
    "process/kill" ;
    "process/resizePty" ;
    "fuzzyFileSearch/sessionStart" ;
    "fuzzyFileSearch/sessionUpdate" ;
    "fuzzyFileSearch/sessionStop" ]
let experimental_client_method_param_types =
  [ "v2::ServerDiagnosticsParams" ;
    "v2::UserVerificationStatusParams" ;
    "v2::UserVerificationEnrollParams" ;
    "v2::UserVerificationDeleteParams" ;
    "v2::UserVerificationVerifyParams" ;
    "v2::UserVerificationCancelParams" ;
    "v2::ThreadSampleParams" ;
    "v2::ThreadSampleCancelParams" ;
    "v2::ThreadIncrementElicitationParams" ;
    "v2::ThreadDecrementElicitationParams" ;
    "v2::ThreadPredictionRequestParams" ;
    "v2::ThreadQueueAddParams" ;
    "v2::ThreadQueueListParams" ;
    "v2::ThreadQueueUpdateParams" ;
    "v2::ThreadQueueDeleteParams" ;
    "v2::ThreadQueueReorderParams" ;
    "v2::ThreadQueueStartParams" ;
    "v2::ThreadEnvironmentAttachParams" ;
    "v2::ThreadSettingsUpdateParams" ;
    "v2::ThreadMemoryModeSetParams" ;
    "v2::ThreadMemoryReadParams" ;
    "v2::MemoryStatusParams" ;
    "Option<()>" ;
    "Option<()>" ;
    "v2::ThreadBackgroundTerminalsCleanParams" ;
    "v2::ThreadBackgroundTerminalsListParams" ;
    "v2::ThreadBackgroundTerminalsTerminateParams" ;
    "v2::ProjectListParams" ;
    "v2::ProjectReadParams" ;
    "v2::ProjectCreateParams" ;
    "v2::ProjectImportParams" ;
    "v2::ProjectUpdateParams" ;
    "v2::ProjectMoveParams" ;
    "v2::ProjectDeleteParams" ;
    "v2::ThreadSearchParams" ;
    "v2::ThreadSearchParams" ;
    "v2::ThreadSearchCancelParams" ;
    "v2::ThreadSearchCancelParams" ;
    "v2::ThreadSearchOccurrencesParams" ;
    "v2::ThreadReadStateUpdateParams" ;
    "v2::ThreadMetadataListParams" ;
    "v2::ThreadItemsReadParams" ;
    "v2::ThreadImageReadParams" ;
    "v2::ThreadGuardianReviewParams" ;
    "v2::ThreadPrepareApprovedPlanParams" ;
    "v2::PluginSearchParams" ;
    "v2::FsCreateUniqueDirectoryParams" ;
    "v2::TurnSettingsUpdateParams" ;
    "v2::ThreadRealtimeStartParams" ;
    "v2::ThreadRealtimeAppendAudioParams" ;
    "v2::ThreadRealtimeAppendTextParams" ;
    "v2::ThreadRealtimeAppendSpeechParams" ;
    "v2::ThreadRealtimeStopParams" ;
    "v2::ThreadTimelineListParams" ;
    "v2::ThreadRealtimeListParams" ;
    "v2::ThreadRealtimeListVoicesParams" ;
    "v2::NullableRemoteControlEnableParams" ;
    "v2::NullableRemoteControlDisableParams" ;
    "Option<()>" ;
    "v2::RemoteControlPairingStartParams" ;
    "v2::RemoteControlPairingStatusParams" ;
    "v2::RemoteControlClientsListParams" ;
    "v2::RemoteControlClientsRevokeParams" ;
    "v2::CollaborationModeListParams" ;
    "v2::MockExperimentalMethodParams" ;
    "v2::EnvironmentAddParams" ;
    "v2::EnvironmentInfoParams" ;
    "v2::EnvironmentStatusParams" ;
    "v2::McpServerEventStreamStartParams" ;
    "v2::McpServerEventStreamStopParams" ;
    "v2::BedrockDiscoverParams" ;
    "v2::BedrockSetupParams" ;
    "v2::GcpSetupParams" ;
    "v2::BedrockCheckGovCloudRequirementsParams" ;
    "v2::AccountSessionsAddParams" ;
    "v2::AccountSessionsListParams" ;
    "v2::AccountSessionsSwitchParams" ;
    "v2::NullableAccountVoiceSettingsReadParams" ;
    "v2::AccountVoiceSettingsWriteParams" ;
    "v2::ProcessSpawnParams" ;
    "v2::ProcessWriteStdinParams" ;
    "v2::ProcessKillParams" ;
    "v2::ProcessResizePtyParams" ;
    "FuzzyFileSearchSessionStartParams" ;
    "FuzzyFileSearchSessionUpdateParams" ;
    "FuzzyFileSearchSessionStopParams" ]
let experimental_client_method_response_types =
  [ "v2::ServerDiagnosticsResponse" ;
    "v2::UserVerificationStatusResponse" ;
    "v2::UserVerificationEnrollResponse" ;
    "v2::UserVerificationDeleteResponse" ;
    "v2::UserVerificationVerifyResponse" ;
    "v2::UserVerificationCancelResponse" ;
    "v2::ThreadSampleResponse" ;
    "v2::ThreadSampleCancelResponse" ;
    "v2::ThreadIncrementElicitationResponse" ;
    "v2::ThreadDecrementElicitationResponse" ;
    "v2::ThreadPredictionRequestResponse" ;
    "v2::ThreadQueueAddResponse" ;
    "v2::ThreadQueueListResponse" ;
    "v2::ThreadQueueUpdateResponse" ;
    "v2::ThreadQueueDeleteResponse" ;
    "v2::ThreadQueueReorderResponse" ;
    "v2::ThreadQueueStartResponse" ;
    "v2::ThreadEnvironmentAttachResponse" ;
    "v2::ThreadSettingsUpdateResponse" ;
    "v2::ThreadMemoryModeSetResponse" ;
    "v2::ThreadMemoryReadResponse" ;
    "v2::MemoryStatusResponse" ;
    "v2::MemoryResetResponse" ;
    "v2::RolloutCompressResponse" ;
    "v2::ThreadBackgroundTerminalsCleanResponse" ;
    "v2::ThreadBackgroundTerminalsListResponse" ;
    "v2::ThreadBackgroundTerminalsTerminateResponse" ;
    "v2::ProjectListResponse" ;
    "v2::ProjectReadResponse" ;
    "v2::ProjectCreateResponse" ;
    "v2::ProjectImportResponse" ;
    "v2::ProjectUpdateResponse" ;
    "v2::ProjectMoveResponse" ;
    "v2::ProjectDeleteResponse" ;
    "v2::ThreadSearchResponse" ;
    "v2::ThreadSearchResponse" ;
    "v2::ThreadSearchCancelResponse" ;
    "v2::ThreadSearchCancelResponse" ;
    "v2::ThreadSearchOccurrencesResponse" ;
    "v2::ThreadReadStateUpdateResponse" ;
    "v2::ThreadMetadataListResponse" ;
    "v2::ThreadItemsReadResponse" ;
    "v2::ThreadImageReadResponse" ;
    "v2::ThreadGuardianReviewResponse" ;
    "v2::ThreadPrepareApprovedPlanResponse" ;
    "v2::PluginSearchResponse" ;
    "v2::FsCreateUniqueDirectoryResponse" ;
    "v2::TurnSettingsUpdateResponse" ;
    "v2::ThreadRealtimeStartResponse" ;
    "v2::ThreadRealtimeAppendAudioResponse" ;
    "v2::ThreadRealtimeAppendTextResponse" ;
    "v2::ThreadRealtimeAppendSpeechResponse" ;
    "v2::ThreadRealtimeStopResponse" ;
    "v2::ThreadTimelineListResponse" ;
    "v2::ThreadRealtimeListResponse" ;
    "v2::ThreadRealtimeListVoicesResponse" ;
    "v2::RemoteControlEnableResponse" ;
    "v2::RemoteControlDisableResponse" ;
    "v2::RemoteControlStatusReadResponse" ;
    "v2::RemoteControlPairingStartResponse" ;
    "v2::RemoteControlPairingStatusResponse" ;
    "v2::RemoteControlClientsListResponse" ;
    "v2::RemoteControlClientsRevokeResponse" ;
    "v2::CollaborationModeListResponse" ;
    "v2::MockExperimentalMethodResponse" ;
    "v2::EnvironmentAddResponse" ;
    "v2::EnvironmentInfoResponse" ;
    "v2::EnvironmentStatusResponse" ;
    "v2::McpServerEventStreamStartResponse" ;
    "v2::McpServerEventStreamStopResponse" ;
    "v2::BedrockDiscoverResponse" ;
    "v2::BedrockSetupResponse" ;
    "v2::GcpSetupResponse" ;
    "v2::BedrockCheckGovCloudRequirementsResponse" ;
    "v2::AccountSessionsAddResponse" ;
    "v2::AccountSessionsResponse" ;
    "v2::AccountSessionsSwitchResponse" ;
    "v2::AccountVoiceSettingsReadResponse" ;
    "v2::AccountVoiceSettingsWriteResponse" ;
    "v2::ProcessSpawnResponse" ;
    "v2::ProcessWriteStdinResponse" ;
    "v2::ProcessKillResponse" ;
    "v2::ProcessResizePtyResponse" ;
    "FuzzyFileSearchSessionStartResponse" ;
    "FuzzyFileSearchSessionUpdateResponse" ;
    "FuzzyFileSearchSessionStopResponse" ]
let experimental_server_methods : string list = []
let experimental_server_method_param_types : string list = []
let experimental_server_method_response_types : string list = []
(* inventory registry: 94 ExperimentalField entries from
   struct fields (enum variants and method/notification gates do
   not register fields; field_name is snake_to_camel of the Rust
   field ident, ignoring serde rename -- macro semantics). *)
let experimental_fields_registry : experimental_field list =
  [ { ef_type_name = "GetAccountResponse"; ef_field_name = "workspaceRouting"; ef_reason = "account/read.workspaceRouting" } ;
    { ef_type_name = "CommandExecParams"; ef_field_name = "permissionProfile"; ef_reason = "command/exec.permissionProfile" } ;
    { ef_type_name = "Config"; ef_field_name = "approvalsReviewer"; ef_reason = "config/read.approvalsReviewer" } ;
    { ef_type_name = "Config"; ef_field_name = "apps"; ef_reason = "config/read.apps" } ;
    { ef_type_name = "ConfigRequirements"; ef_field_name = "allowedApprovalsReviewers"; ef_reason = "configRequirements/read.allowedApprovalsReviewers" } ;
    { ef_type_name = "ConfigRequirements"; ef_field_name = "hooks"; ef_reason = "configRequirements/read.hooks" } ;
    { ef_type_name = "ConfigRequirements"; ef_field_name = "network"; ef_reason = "configRequirements/read.network" } ;
    { ef_type_name = "ConfigRequirements"; ef_field_name = "application"; ef_reason = "configRequirements/read.application" } ;
    { ef_type_name = "FeedbackUploadParams"; ef_field_name = "modelRequestShare"; ef_reason = "feedback/upload.modelRequestShare" } ;
    { ef_type_name = "CommandExecutionRequestApprovalParams"; ef_field_name = "additionalPermissions"; ef_reason = "item/commandExecution/requestApproval.additionalPermissions" } ;
    { ef_type_name = "CommandExecutionRequestApprovalParams"; ef_field_name = "availableDecisions"; ef_reason = "item/commandExecution/requestApproval.availableDecisions" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "useSearchMcp"; ef_reason = "thread/start.useSearchMcp" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "allowProviderModelFallback"; ef_reason = "thread/start.allowProviderModelFallback" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "disableImplicitProjectTrust"; ef_reason = "thread/start.disableImplicitProjectTrust" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "runtimeWorkspaceRoots"; ef_reason = "thread/start.runtimeWorkspaceRoots" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "permissions"; ef_reason = "thread/start.permissions" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "multiAgentMode"; ef_reason = "thread/start.multiAgentMode" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "historyMode"; ef_reason = "thread/start.historyMode" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "projectId"; ef_reason = "thread/start.projectId" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "daybreakEnabled"; ef_reason = "thread/start.daybreakEnabled" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "daybreakProgramPropagationEnrolled"; ef_reason = "thread/start.daybreakProgramPropagationEnrolled" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "environments"; ef_reason = "thread/start.environments" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "isolatedDynamicTools"; ef_reason = "thread/start.isolatedDynamicTools" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "dynamicTools"; ef_reason = "thread/start.dynamicTools" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "selectedCapabilityRoots"; ef_reason = "thread/start.selectedCapabilityRoots" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "mockExperimentalField"; ef_reason = "thread/start.mockExperimentalField" } ;
    { ef_type_name = "ThreadStartParams"; ef_field_name = "experimentalRawEvents"; ef_reason = "thread/start.experimentalRawEvents" } ;
    { ef_type_name = "ThreadStartResponse"; ef_field_name = "isolatedDynamicTools"; ef_reason = "thread/start.isolatedDynamicTools" } ;
    { ef_type_name = "ThreadStartResponse"; ef_field_name = "runtimeWorkspaceRoots"; ef_reason = "thread/start.runtimeWorkspaceRoots" } ;
    { ef_type_name = "ThreadStartResponse"; ef_field_name = "activePermissionProfile"; ef_reason = "thread/start.activePermissionProfile" } ;
    { ef_type_name = "ThreadStartResponse"; ef_field_name = "multiAgentMode"; ef_reason = "thread/start.multiAgentMode" } ;
    { ef_type_name = "ThreadSettingsUpdateParams"; ef_field_name = "environments"; ef_reason = "thread/settings/update.environments" } ;
    { ef_type_name = "ThreadSettingsUpdateParams"; ef_field_name = "permissions"; ef_reason = "thread/settings/update.permissions" } ;
    { ef_type_name = "ThreadSettingsUpdateParams"; ef_field_name = "collaborationMode"; ef_reason = "thread/settings/update.collaborationMode" } ;
    { ef_type_name = "ThreadSettingsUpdateParams"; ef_field_name = "multiAgentMode"; ef_reason = "thread/settings/update.multiAgentMode" } ;
    { ef_type_name = "ThreadSettings"; ef_field_name = "environments"; ef_reason = "thread/settings.environments" } ;
    { ef_type_name = "ThreadSettings"; ef_field_name = "multiAgentMode"; ef_reason = "thread/settings.multiAgentMode" } ;
    { ef_type_name = "ThreadResumeParams"; ef_field_name = "useSearchMcp"; ef_reason = "thread/resume.useSearchMcp" } ;
    { ef_type_name = "ThreadResumeParams"; ef_field_name = "history"; ef_reason = "thread/resume.history" } ;
    { ef_type_name = "ThreadResumeParams"; ef_field_name = "path"; ef_reason = "thread/resume.path" } ;
    { ef_type_name = "ThreadResumeParams"; ef_field_name = "runtimeWorkspaceRoots"; ef_reason = "thread/resume.runtimeWorkspaceRoots" } ;
    { ef_type_name = "ThreadResumeParams"; ef_field_name = "permissions"; ef_reason = "thread/resume.permissions" } ;
    { ef_type_name = "ThreadResumeParams"; ef_field_name = "initialTurnsPage"; ef_reason = "thread/resume.initialTurnsPage" } ;
    { ef_type_name = "ThreadResumeResponse"; ef_field_name = "runtimeWorkspaceRoots"; ef_reason = "thread/resume.runtimeWorkspaceRoots" } ;
    { ef_type_name = "ThreadResumeResponse"; ef_field_name = "activePermissionProfile"; ef_reason = "thread/resume.activePermissionProfile" } ;
    { ef_type_name = "ThreadResumeResponse"; ef_field_name = "multiAgentMode"; ef_reason = "thread/resume.multiAgentMode" } ;
    { ef_type_name = "ThreadResumeResponse"; ef_field_name = "initialTurnsPage"; ef_reason = "thread/resume.initialTurnsPage" } ;
    { ef_type_name = "ThreadForkParams"; ef_field_name = "useSearchMcp"; ef_reason = "thread/fork.useSearchMcp" } ;
    { ef_type_name = "ThreadForkParams"; ef_field_name = "experimentalPredictionMode"; ef_reason = "thread/fork.experimentalPredictionMode" } ;
    { ef_type_name = "ThreadForkParams"; ef_field_name = "experimentalDisablePredictionMcp"; ef_reason = "thread/fork.experimentalDisablePredictionMcp" } ;
    { ef_type_name = "ThreadForkParams"; ef_field_name = "beforeTurnId"; ef_reason = "thread/fork.beforeTurnId" } ;
    { ef_type_name = "ThreadForkParams"; ef_field_name = "path"; ef_reason = "thread/fork.path" } ;
    { ef_type_name = "ThreadForkParams"; ef_field_name = "runtimeWorkspaceRoots"; ef_reason = "thread/fork.runtimeWorkspaceRoots" } ;
    { ef_type_name = "ThreadForkParams"; ef_field_name = "permissions"; ef_reason = "thread/fork.permissions" } ;
    { ef_type_name = "ThreadForkParams"; ef_field_name = "attachToSource"; ef_reason = "thread/fork.attachToSource" } ;
    { ef_type_name = "ThreadForkParams"; ef_field_name = "deferGoalContinuation"; ef_reason = "thread/fork.deferGoalContinuation" } ;
    { ef_type_name = "ThreadForkResponse"; ef_field_name = "runtimeWorkspaceRoots"; ef_reason = "thread/fork.runtimeWorkspaceRoots" } ;
    { ef_type_name = "ThreadForkResponse"; ef_field_name = "activePermissionProfile"; ef_reason = "thread/fork.activePermissionProfile" } ;
    { ef_type_name = "ThreadForkResponse"; ef_field_name = "multiAgentMode"; ef_reason = "thread/fork.multiAgentMode" } ;
    { ef_type_name = "ThreadDeleteParams"; ef_field_name = "savedSideChatIds"; ef_reason = "thread/delete.savedSideChatIds" } ;
    { ef_type_name = "ThreadMetadataUpdateParams"; ef_field_name = "projectId"; ef_reason = "thread/metadata/update.projectId" } ;
    { ef_type_name = "ThreadMetadataUpdateParams"; ef_field_name = "daybreakEnabled"; ef_reason = "thread/metadata/update.daybreakEnabled" } ;
    { ef_type_name = "ThreadListParams"; ef_field_name = "includeAttachedThreads"; ef_reason = "thread/list.includeAttachedThreads" } ;
    { ef_type_name = "ThreadListParams"; ef_field_name = "projectId"; ef_reason = "thread/list.projectId" } ;
    { ef_type_name = "ThreadListParams"; ef_field_name = "parentThreadId"; ef_reason = "thread/list.parentThreadId" } ;
    { ef_type_name = "ThreadListParams"; ef_field_name = "ancestorThreadId"; ef_reason = "thread/list.ancestorThreadId" } ;
    { ef_type_name = "ThreadListParams"; ef_field_name = "attachedToThreadId"; ef_reason = "thread/list.attachedToThreadId" } ;
    { ef_type_name = "ThreadListResponse"; ef_field_name = "readStates"; ef_reason = "thread/list.readStates" } ;
    { ef_type_name = "ThreadReadResponse"; ef_field_name = "readState"; ef_reason = "thread/read.readState" } ;
    { ef_type_name = "ThreadTurnsListParams"; ef_field_name = "deferImages"; ef_reason = "thread/turns/list.deferImages" } ;
    { ef_type_name = "ThreadTurnsListTurn"; ef_field_name = "metadata"; ef_reason = "thread/turns/list.metadata" } ;
    { ef_type_name = "ThreadItemsListParams"; ef_field_name = "deferImages"; ef_reason = "thread/items/list.deferImages" } ;
    { ef_type_name = "ThreadItemOutputDeferral"; ef_field_name = "commandExecution"; ef_reason = "thread/items/list.deferOutput.commandExecution" } ;
    { ef_type_name = "ThreadItemOutputDeferral"; ef_field_name = "mcpToolCall"; ef_reason = "thread/items/list.deferOutput.mcpToolCall" } ;
    { ef_type_name = "ThreadItemEntry"; ef_field_name = "outputDeferred"; ef_reason = "thread/items/list.outputDeferred" } ;
    { ef_type_name = "Thread"; ef_field_name = "environments"; ef_reason = "thread.environments" } ;
    { ef_type_name = "Thread"; ef_field_name = "extra"; ef_reason = "thread.extra" } ;
    { ef_type_name = "Thread"; ef_field_name = "attachedToThreadId"; ef_reason = "thread.attachedToThreadId" } ;
    { ef_type_name = "Thread"; ef_field_name = "canAcceptDirectInput"; ef_reason = "thread.canAcceptDirectInput" } ;
    { ef_type_name = "Thread"; ef_field_name = "daybreakEnabled"; ef_reason = "thread.daybreakEnabled" } ;
    { ef_type_name = "Thread"; ef_field_name = "daybreakProgramPropagationEnrolled"; ef_reason = "thread.daybreakProgramPropagationEnrolled" } ;
    { ef_type_name = "TurnSettingsUpdateParams"; ef_field_name = "environments"; ef_reason = "turn/settings/update.environments" } ;
    { ef_type_name = "TurnStartParams"; ef_field_name = "responsesapiClientMetadata"; ef_reason = "turn/start.responsesapiClientMetadata" } ;
    { ef_type_name = "TurnStartParams"; ef_field_name = "responsesapiClientMetadataPatch"; ef_reason = "turn/start.responsesapiClientMetadataPatch" } ;
    { ef_type_name = "TurnStartParams"; ef_field_name = "additionalContext"; ef_reason = "turn/start.additionalContext" } ;
    { ef_type_name = "TurnStartParams"; ef_field_name = "environments"; ef_reason = "turn/start.environments" } ;
    { ef_type_name = "TurnStartParams"; ef_field_name = "runtimeWorkspaceRoots"; ef_reason = "turn/start.runtimeWorkspaceRoots" } ;
    { ef_type_name = "TurnStartParams"; ef_field_name = "permissions"; ef_reason = "turn/start.permissions" } ;
    { ef_type_name = "TurnStartParams"; ef_field_name = "collaborationMode"; ef_reason = "turn/start.collaborationMode" } ;
    { ef_type_name = "TurnStartParams"; ef_field_name = "multiAgentMode"; ef_reason = "turn/start.multiAgentMode" } ;
    { ef_type_name = "TurnStartParams"; ef_field_name = "cyberAccessProgram"; ef_reason = "turn/start.cyberAccessProgram" } ;
    { ef_type_name = "TurnSteerParams"; ef_field_name = "responsesapiClientMetadata"; ef_reason = "turn/steer.responsesapiClientMetadata" } ;
    { ef_type_name = "TurnSteerParams"; ef_field_name = "responsesapiClientMetadataPatch"; ef_reason = "turn/steer.responsesapiClientMetadataPatch" } ;
    { ef_type_name = "TurnSteerParams"; ef_field_name = "additionalContext"; ef_reason = "turn/steer.additionalContext" } ]
let experimental_enum_variants =
  [ ("LoginAccountParams", "ChatgptAuthTokens", "account/login/start.chatgptAuthTokens") ;
    ("LoginAccountParams", "AmazonBedrock", "account/login/start.amazonBedrock") ;
    ("LoginAccountParams", "AmazonBedrockAccessKeys", "account/login/start.amazonBedrockAccessKeys") ;
    ("McpServerElicitationRequest", "UserVerification", "mcpServer/elicitation/request.userVerification") ;
    ("AskForApproval", "Granular", "askForApproval.granular") ]

