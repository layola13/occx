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
   shape, source-text numbers), Codex_protocol_r12 scan/
   filter helpers and golden verdict shapes,
   Codex_precomputed_payload registry/compare,
   Codex_schema_semantics plans, Codex_zstd_entropy frame
   primitives. ococ has no codex export/python-codegen/
   precomputed semantics (its codemode_schema/schema_
   contracts are opencode schema semantics), so the
   generator bodies are re-transcribed from upstream; no
   dune dependency on the ococ library. *)

module J = Codex_json
module Sem = Codex_schema_semantics
module PP = Codex_precomputed_payload
module R12 = Codex_protocol_r12
module ZE = Codex_zstd_entropy
module LT = Codex_protocol_longtail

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

(* ============================================================
   2. export.rs generator body: constants + TS filtering

   export.rs is cfg(test)-only upstream (lib_tests.rs); the
   runtime path is precomputed_exports.rs. These are the
   pure/tree forms of its functions: file IO becomes
   (path, contents) tree transforms with the same contexts
   recorded where upstream attaches them. *)

let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"
let ignored_definitions = [ "Option<()>" ]
let json_v1_allowlist = [ "InitializeParams"; "InitializeResponse" ]

let experimental_client_method_dependency_types =
  [ "AwsCredentialType"; "BedrockAwsProfile";
    "BedrockEnvironmentCredential"; "EnvironmentShellInfo";
    "EnvironmentStatusKind"; "FeedbackModelRequestShare";
    "GuardianAssessmentOutcome"; "GuardianRootEvidenceMessage";
    "GuardianRootEvidence"; "RemoteControlClient";
    "RemoteControlClientsListOrder"; "ThreadBackgroundTerminal";
    "ThreadGuardianAssessment"; "ThreadSearchOccurrence";
    "ThreadSearchTextRange"; "TurnSettingsUpdateStatus";
    "UserVerificationBiometricType"; "UserVerificationProof";
    "UserVerificationCancellationReason";
    "UserVerificationErrorDetails";
    "UserVerificationFailureReason";
    "UserVerificationInvalidRequestReason";
    "UserVerificationRpcError";
    "UserVerificationUnavailableReason" ]

let special_definitions =
  [ "ClientNotification"; "ClientRequest"; "ServerNotification";
    "ServerRequest" ]

let flat_v2_shared_definitions = [ "ClientRequest"; "ServerNotification" ]

let v1_client_request_methods =
  [ "getConversationSummary"; "gitDiffToRemote"; "getAuthStatus" ]

let excluded_server_notification_methods_for_json =
  [ "rawResponseItem/completed"; "rawResponse/completed" ]

type generate_ts_options = {
  gto_generate_indices : bool;
  gto_ensure_headers : bool;
  gto_run_prettier : bool;
  gto_experimental_api : bool;
}

let generate_ts_options_default =
  { gto_generate_indices = true; gto_ensure_headers = true;
    gto_run_prettier = true; gto_experimental_api = false }

(* ScanState/Depth: tracks brace/bracket/paren/angle depth
   outside strings and comments. Angle depth only decrements
   when positive (a stray '>' in a comparison or arrow does
   not drive it negative); brace/bracket/paren clamp at 0
   via max(0). Line comment ends at newline; block comment
   ends at the first "*/" (previous_char reset so "/*/" does
   not self-close). String escapes consume the next char. *)
type scan_state = {
  mutable sc_brace : int;
  mutable sc_bracket : int;
  mutable sc_paren : int;
  mutable sc_angle : int;
  mutable sc_string : char option;
  mutable sc_escape : bool;
  mutable sc_block_comment : bool;
  mutable sc_line_comment : bool;
  mutable sc_previous : char option;
}

let scan_state_new () =
  { sc_brace = 0; sc_bracket = 0; sc_paren = 0; sc_angle = 0;
    sc_string = None; sc_escape = false; sc_block_comment = false;
    sc_line_comment = false; sc_previous = None }

let scan_in_ignored st =
  st.sc_string <> None || st.sc_block_comment || st.sc_line_comment

let scan_top_level st =
  st.sc_brace = 0 && st.sc_bracket = 0 && st.sc_paren = 0
  && st.sc_angle = 0

let scan_observe st ch =
  if st.sc_line_comment then begin
    if ch = '\n' then st.sc_line_comment <- false;
    st.sc_previous <- Some ch
  end
  else if st.sc_block_comment then begin
    if st.sc_previous = Some '*' && ch = '/' then begin
      st.sc_block_comment <- false;
      st.sc_previous <- None
    end
    else st.sc_previous <- Some ch
  end
  else
    match st.sc_string with
    | Some delim ->
        if st.sc_escape then begin
          st.sc_escape <- false;
          st.sc_previous <- Some ch
        end
        else if ch = '\\' then begin
          st.sc_escape <- true;
          st.sc_previous <- Some ch
        end
        else begin
          if ch = delim then st.sc_string <- None;
          st.sc_previous <- Some ch
        end
    | None ->
        if st.sc_previous = Some '/' && ch = '/' then begin
          st.sc_line_comment <- true;
          st.sc_previous <- Some ch
        end
        else if st.sc_previous = Some '/' && ch = '*' then begin
          st.sc_block_comment <- true;
          st.sc_previous <- Some ch
        end
        else begin
          (match ch with
           | '"' | '\'' -> st.sc_string <- Some ch
           | '{' -> st.sc_brace <- st.sc_brace + 1
           | '}' -> st.sc_brace <- max 0 (st.sc_brace - 1)
           | '[' -> st.sc_bracket <- st.sc_bracket + 1
           | ']' -> st.sc_bracket <- max 0 (st.sc_bracket - 1)
           | '(' -> st.sc_paren <- st.sc_paren + 1
           | ')' -> st.sc_paren <- max 0 (st.sc_paren - 1)
           | '<' -> st.sc_angle <- st.sc_angle + 1
           | '>' when st.sc_angle > 0 -> st.sc_angle <- st.sc_angle - 1
           | _ -> ());
          st.sc_previous <- Some ch
        end

(* split_type_alias: first '=' and LAST ';' in the whole
   file; body between them. None when no '=' or the last
   ';' is not after it. (Imports contain no '='; a default
   value would break this upstream too.) *)
let split_type_alias content =
  match (String.index_opt content '=', String.rindex_opt content ';') with
  | Some eq, Some semi when semi > eq ->
      Some
        ( String.sub content 0 (eq + 1),
          String.sub content (eq + 1) (semi - eq - 1),
          String.sub content semi (String.length content - semi) )
  | _ -> None

let find_top_level_brace_span input =
  let st = scan_state_new () in
  let open_index = ref None in
  let result = ref None in
  let i = ref 0 in
  while !result = None && !i < String.length input do
    let ch = input.[!i] in
    if (not (scan_in_ignored st)) && ch = '{' && scan_top_level st then
      open_index := Some !i;
    scan_observe st ch;
    if
      (not (scan_in_ignored st)) && ch = '}' && scan_top_level st
      && !open_index <> None
    then result := Some (Option.get !open_index, !i);
    incr i
  done;
  !result

(* type_body_brace_span: after the first '=' if present,
   else after "export interface". Note the '=' branch wins
   even for interfaces with default type parameters. *)
let type_body_brace_span content =
  match String.index_opt content '=' with
  | Some eq -> (
      let after = String.sub content (eq + 1)
                    (String.length content - eq - 1) in
      match find_top_level_brace_span after with
      | Some (o, c) -> Some (eq + 1 + o, eq + 1 + c)
      | None -> None)
  | None -> (
      let marker = "export interface" in
      match find_sub_from content marker 0 with
      | None -> None
      | Some idx ->
          let start = idx + String.length marker in
          let after =
            String.sub content start (String.length content - start)
          in
          match find_top_level_brace_span after with
          | Some (o, c) -> Some (start + o, start + c)
          | None -> None)

let split_top_level_multi input delimiters =
  let st = scan_state_new () in
  let start = ref 0 in
  let parts = ref [] in
  for i = 0 to String.length input - 1 do
    let ch = input.[i] in
    if
      (not (scan_in_ignored st)) && scan_top_level st
      && List.mem ch delimiters
    then begin
      let part = trim (String.sub input !start (i - !start)) in
      if part <> "" then parts := part :: !parts;
      start := i + 1
    end;
    scan_observe st ch
  done;
  let tail =
    trim (String.sub input !start (String.length input - !start))
  in
  if tail <> "" then parts := tail :: !parts;
  List.rev !parts

let split_top_level input delimiter = split_top_level_multi input [ delimiter ]

(* parse_string_literal: quote-delimited, backslash escapes
   the next char (kept verbatim in the literal -- upstream
   does not unescape), returns (literal, bytes consumed). *)
let parse_string_literal input =
  if input = "" then None
  else
    let quote = input.[0] in
    if quote <> '"' && quote <> '\'' then None
    else
      let rec go i escape =
        if i >= String.length input then None
        else if escape then go (i + 1) false
        else if input.[i] = '\\' then go (i + 1) true
        else if input.[i] = quote then
          Some (String.sub input 1 (i - 1), i + 1)
        else go (i + 1) false
      in
      go 1 false

let is_ident_char ch =
  (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z')
  || (ch >= '0' && ch <= '9') || ch = '_'

let strip_leading_block_comments input =
  let rec go rest =
    let rest = trim rest in
    if starts_with "/*" rest then
      match find_sub_from rest "*/" 2 with
      | Some idx ->
          go (String.sub rest (idx + 2) (String.length rest - idx - 2))
      | None -> rest
    else rest
  in
  (* upstream trims only the start; trailing space is kept
     for the property parser, which trims again *)
  go input

(* parse_property_name: string-literal name or identifier,
   optional '?' (only after identifier form), then ':'.
   Anything else is not a property (kept by filters). *)
let parse_property_name input =
  let trimmed = trim input in
  if trimmed = "" then None
  else
    match parse_string_literal trimmed with
    | Some (literal, consumed) ->
        let rest =
          trim (String.sub trimmed consumed
                  (String.length trimmed - consumed))
        in
        if starts_with ":" rest then Some literal else None
    | None ->
        let rec ident_end i =
          if i < String.length trimmed && is_ident_char trimmed.[i]
          then ident_end (i + 1)
          else i
        in
        let e = ident_end 0 in
        if e = 0 then None
        else
          let name = String.sub trimmed 0 e in
          let rest =
            trim (String.sub trimmed e (String.length trimmed - e))
          in
          let rest =
            if starts_with "?" rest then
              trim (String.sub rest 1 (String.length rest - 1))
            else rest
          in
          if starts_with ":" rest then Some name else None

let parse_property input =
  match parse_property_name input with
  | None -> None
  | Some name -> (
      match String.index_opt input ':' with
      | None -> None
      | Some colon ->
          Some
            ( name,
              trim (String.sub input (colon + 1)
                      (String.length input - colon - 1)) ))

(* extract_discriminator_from_arm: first top-level brace
   span of the arm, comma-split fields, property named
   [discriminator] whose value starts with a string literal. *)
let extract_discriminator_from_arm arm discriminator =
  match find_top_level_brace_span arm with
  | None -> None
  | Some (o, c) ->
      let inner = String.sub arm (o + 1) (c - o - 1) in
      List.find_map
        (fun field ->
          match parse_property field with
          | Some (name, value) when name = discriminator -> (
              match parse_string_literal (trim value) with
              | Some (literal, _) -> Some literal
              | None -> None)
          | _ -> None)
        (split_top_level inner ',')

(* parse_imported_type_name: only single-name
   `import type { X } from ...` lines are prunable;
   comma lists and `as` aliases are never pruned. *)
let parse_imported_type_name line =
  let line = trim line in
  if not (starts_with "import type {" line) then None
  else
    let rest =
      String.sub line 13 (String.length line - 13)
    in
    match find_sub_from rest "} from " 0 with
    | None -> None
    | Some idx ->
        let name = trim (String.sub rest 0 idx) in
        if name = "" || contains_sub name "," || contains_sub name " as "
        then None
        else Some name

(* prune_unused_type_imports: substring containment in the
   (filtered) alias body decides usage -- a name appearing
   inside a longer identifier or string still counts. *)
let prune_unused_type_imports content type_alias_body =
  let trailing_newline = ends_with "\n" content in
  let lines =
    List.filter
      (fun line ->
        match parse_imported_type_name line with
        | Some name -> contains_sub type_alias_body name
        | None -> true)
      (split_on_char_keep_empty '\n' content
       |> fun ls ->
       if trailing_newline then
         match List.rev ls with "" :: rest -> List.rev rest | _ -> ls
       else ls)
  in
  String.concat "\n" lines ^ if trailing_newline then "\n" else ""

(* filter_request_ts_contents: drop union arms whose method
   discriminator is experimental (empty method strings in
   the list are ignored first), rejoin with " | ", prune
   imports against the new body. No alias shape = unchanged. *)
let filter_request_ts_contents content experimental_methods =
  match split_type_alias content with
  | None -> content
  | Some (prefix, body, suffix) ->
      let methods =
        List.filter (fun m -> m <> "") experimental_methods
      in
      let arms = split_top_level body '|' in
      let kept =
        List.filter
          (fun arm ->
            match extract_discriminator_from_arm arm "method" with
            | None -> true
            | Some method_ -> not (List.mem method_ methods))
          arms
      in
      let new_body = String.concat " | " kept in
      let content = prefix ^ new_body ^ suffix in
      let scope =
        match split_type_alias content with
        | Some (_, filtered_body, _) -> filtered_body
        | None -> new_body
      in
      prune_unused_type_imports content scope

(* filter_experimental_type_fields_ts_contents: split the
   type body on top-level ',' or ';', drop fields whose
   property name (after leading block comments) is
   experimental, rejoin with ", ", prune imports. Fields
   that do not parse as properties are kept. *)
let filter_experimental_type_fields_ts_contents content field_names =
  match type_body_brace_span content with
  | None -> content
  | Some (o, c) ->
      let inner = String.sub content (o + 1) (c - o - 1) in
      let fields = split_top_level_multi inner [ ','; ';' ] in
      let kept =
        List.filter
          (fun field ->
            match
              parse_property_name (strip_leading_block_comments field)
            with
            | None -> true
            | Some name -> not (List.mem name field_names))
          fields
      in
      let new_inner = String.concat ", " kept in
      let content =
        String.sub content 0 (o + 1) ^ new_inner
        ^ String.sub content c (String.length content - c)
      in
      let scope =
        match split_type_alias content with
        | Some (_, body, _) -> body
        | None -> new_inner
      in
      prune_unused_type_imports content scope

(* experimental_method_types: union of client/server param
   and response type entries plus the dependency table,
   each entry trimmed, empty skipped, name = text after the
   last "::" (stringify! paths like "v2 :: Foo" keep their
   spaces upstream; collect trims the entry only, so the
   extracted name may carry a leading space -- reproduced
   by not trimming the name). *)
let collect_experimental_type_names entries acc =
  List.fold_left
    (fun acc entry ->
      let trimmed = trim entry in
      if trimmed = "" then acc
      else
        let name =
          match find_sub_from trimmed "::" 0 with
          | None -> trimmed
          | Some _ ->
              let rec last i =
                match find_sub_from trimmed "::" (i + 2) with
                | Some j -> last j
                | None -> i
              in
              let i = last 0 in
              String.sub trimmed (i + 2)
                (String.length trimmed - i - 2)
        in
        if name = "" || List.mem name acc then acc else name :: acc)
    acc entries

let experimental_method_types () =
  []
  |> collect_experimental_type_names
       experimental_client_method_param_types
  |> collect_experimental_type_names
       experimental_client_method_response_types
  |> collect_experimental_type_names
       experimental_client_method_dependency_types
  |> collect_experimental_type_names
       experimental_server_method_param_types
  |> collect_experimental_type_names
       experimental_server_method_response_types

(* remove_generated_type_entries: for each type name remove
   <name>.<ext>, v1/<name>.<ext>, v2/<name>.<ext> from the
   tree (file form removes the same paths if they exist,
   context "Failed to remove {path}"). *)
let remove_generated_type_entries tree type_names extension =
  List.filter
    (fun (path, _) ->
      not
        (List.exists
           (fun type_name ->
             path = type_name ^ "." ^ extension
             || path = "v1/" ^ type_name ^ "." ^ extension
             || path = "v2/" ^ type_name ^ "." ^ extension)
           type_names))
    tree

let file_stem path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | Some i -> String.sub base 0 i
  | None -> base

let file_extension path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | Some i ->
      Some (String.sub base (i + 1) (String.length base - i - 1))
  | None -> None

(* filter_experimental_ts_tree: request unions first, then
   per-file experimental fields (McpServerElicitation-
   RequestParams also gets the user-verification filter,
   applied before field filtering on the same content),
   then remove experimental type entries. *)
let filter_experimental_ts_tree tree =
  let tree =
    List.map
      (fun (path, content) ->
        if path = "ClientRequest.ts" then
          ( path,
            filter_request_ts_contents content
              experimental_client_methods )
        else if path = "ServerRequest.ts" then
          ( path,
            filter_request_ts_contents content
              experimental_server_methods )
        else (path, content))
      tree
  in
  let fields_by_type =
    List.fold_left
      (fun acc f ->
        let existing =
          match List.assoc_opt f.ef_type_name acc with
          | Some xs -> xs
          | None -> []
        in
        (f.ef_type_name, f.ef_field_name :: existing)
        :: List.remove_assoc f.ef_type_name acc)
      [] experimental_fields_registry
  in
  let tree =
    List.map
      (fun (path, content) ->
        let content =
          if file_stem path = "McpServerElicitationRequestParams"
          then R12.filter_ts content
          else content
        in
        match List.assoc_opt (file_stem path) fields_by_type with
        | None -> (path, content)
        | Some names ->
            ( path,
              filter_experimental_type_fields_ts_contents content
                names ))
      tree
  in
  remove_generated_type_entries tree (experimental_method_types ()) "ts"

(* trim_trailing_line_whitespace: per line (split_inclusive
   '\n'), strip trailing spaces/tabs only; '\r' is kept. *)
let trim_trailing_line_whitespace content =
  let buf = Buffer.create (String.length content) in
  let rec go i =
    if i < String.length content then
      match String.index_from_opt content i '\n' with
      | Some j ->
          let line = String.sub content i (j - i) in
          Buffer.add_string buf (trim_end_chars [ ' '; '\t' ] line);
          Buffer.add_char buf '\n';
          go (j + 1)
      | None ->
          let line =
            String.sub content i (String.length content - i)
          in
          Buffer.add_string buf (trim_end_chars [ ' '; '\t' ] line)
  in
  go 0;
  Buffer.contents buf

let prepend_header_if_missing content =
  if starts_with generated_ts_header content then content
  else generated_ts_header ^ content

(* index_ts_entries: sorted deduped stems of .ts paths,
   excluding "index" and "EventMsg", one re-export line
   each, plus `export * as v2 from "./v2";` when asked. *)
let index_ts_entries paths has_v2_ts =
  let stems =
    paths
    |> List.filter (fun p -> file_extension p = Some "ts")
    |> List.map file_stem
    |> List.filter (fun stem -> stem <> "index" && stem <> "EventMsg")
    |> dedup_sorted
  in
  let buf = Buffer.create 256 in
  List.iter
    (fun name ->
      Buffer.add_string buf
        (Printf.sprintf "export type { %s } from \"./%s\";\n" name name))
    stems;
  if has_v2_ts then
    Buffer.add_string buf "export * as v2 from \"./v2\";\n";
  Buffer.contents buf

(* generate_index_ts_tree: root index from depth-1 keys,
   has_v2 = any v2/*.ts with stem <> index; v2 index from
   v2/ keys when non-empty. Tree form writes NO header
   (the file form prepends it via generated_index_ts_
   with_header; precomputed write adds headers by option). *)
let generate_index_ts_tree tree =
  let root_entries =
    List.filter_map
      (fun (path, _) ->
        if contains_sub path "/" then None else Some path)
      tree
  in
  let has_v2_ts =
    List.exists
      (fun (path, _) ->
        starts_with "v2/" path
        && (not (contains_sub
                   (String.sub path 3 (String.length path - 3)) "/"))
        && file_extension path = Some "ts"
        && file_stem path <> "index")
      tree
  in
  let tree =
    ("index.ts", index_ts_entries root_entries has_v2_ts)
    :: List.remove_assoc "index.ts" tree
  in
  let v2_entries =
    List.filter_map
      (fun (path, _) ->
        if
          starts_with "v2/" path
          && not
               (contains_sub
                  (String.sub path 3 (String.length path - 3)) "/")
        then Some path
        else None)
      tree
  in
  if v2_entries = [] then tree
  else
    ("v2/index.ts", index_ts_entries v2_entries false)
    :: List.remove_assoc "v2/index.ts" tree


(* ============================================================
   3. export.rs JSON Schema generation body

   GeneratedSchema { namespace, logical_name, value,
   in_v1_dir }; write_json_schema_with_return transforms a
   schemars schema_for!(T) value; build_schema_bundle merges
   them under definitions (+ definitions.v2 namespace map);
   build_flat_v2_schema flattens for Python codegen. *)

type generated_schema = {
  gs_namespace : string option;
  gs_logical_name : string;
  gs_value : J.t;
  gs_in_v1_dir : bool;
}

(* split_namespace: first "::" only; "v2::a::B" -> ("v2",
   "a::B"). *)
let split_namespace name =
  match find_sub_from name "::" 0 with
  | None -> (None, name)
  | Some i ->
      ( Some (String.sub name 0 i),
        String.sub name (i + 2) (String.length name - i - 2) )

let to_pascal_case_export input =
  (* export.rs to_pascal_case: '_'/'-' set capitalize_next
     and are dropped; other chars kept as-is (slashes and
     dots survive -- the Python variant differs). *)
  let buf = Buffer.create (String.length input) in
  let capitalize_next = ref true in
  String.iter
    (fun c ->
      if c = '_' || c = '-' then capitalize_next := true
      else if !capitalize_next then begin
        Buffer.add_string buf
          (String.uppercase_ascii (String.make 1 c));
        capitalize_next := false
      end
      else Buffer.add_char buf c)
    input;
  Buffer.contents buf

let discriminator_keys_export =
  [ "type"; "method"; "mode"; "status"; "role"; "reason" ]

(* string_literal: const string, else FIRST enum entry if
   string (even when enum has several values). *)
let string_literal value =
  match obj_get_string "const" value with
  | Some s -> Some s
  | None -> (
      match obj_get "enum" value with
      | Some (J.Array (J.String s :: _)) -> Some s
      | _ -> None)

let literal_from_property props key =
  match List.assoc_opt key props with
  | Some v -> string_literal v
  | None -> None

(* variant_definition_name (export.rs): method literal
   first (Request/Notification suffix rules), then type
   literal (EventMsg suffix), then single-property shape,
   then single-required shape. *)
let variant_definition_name_export base variant =
  let from_literal literal =
    let pascal = to_pascal_case_export literal in
    match base with
    | "ClientRequest" | "ServerRequest" -> pascal ^ "Request"
    | "ClientNotification" | "ServerNotification" ->
        pascal ^ "Notification"
    | "EventMsg" -> pascal ^ "EventMsg"
    | _ -> pascal ^ base
  in
  match obj_get "properties" variant with
  | Some (J.Object props) -> (
      match literal_from_property props "method" with
      | Some literal -> Some (from_literal literal)
      | None -> (
          match literal_from_property props "type" with
          | Some literal ->
              let pascal = to_pascal_case_export literal in
              Some
                (if base = "EventMsg" then pascal ^ "EventMsg"
                 else pascal ^ base)
          | None ->
              if List.length props = 1 then
                let key, value = List.hd props in
                let pascal =
                  match string_literal value with
                  | Some lit -> to_pascal_case_export lit
                  | None -> to_pascal_case_export key
                in
                Some (pascal ^ base)
              else
                match obj_get "required" variant with
                | Some (J.Array [ J.String key ]) ->
                    Some (to_pascal_case_export key ^ base)
                | _ -> None))
  | _ -> (
      match obj_get "required" variant with
      | Some (J.Array [ J.String key ]) ->
          Some (to_pascal_case_export key ^ base)
      | _ -> None)

let variant_title value = obj_get_string "title" value

(* set_discriminator_titles: for each discriminator key
   whose schema is a string literal and has no title yet,
   title = owner + Pascal(key). Existing titles win. *)
let set_discriminator_titles props owner =
  List.map
    (fun (key, prop_schema) ->
      if
        List.mem key discriminator_keys_export
        && string_literal prop_schema <> None
        && not (obj_has "title" prop_schema)
      then
        ( key,
          obj_set "title"
            (J.String (owner ^ to_pascal_case_export key))
            prop_schema )
      else (key, prop_schema))
    props

let variant_title_collision_key base generated_name variant =
  let parts = ref [ "base=" ^ base; "generated=" ^ generated_name ] in
  (match obj_get "properties" variant with
   | Some (J.Object props) ->
       List.iter
         (fun key ->
           match literal_from_property props key with
           | Some value -> parts := !parts @ [ key ^ "=" ^ value ]
           | None -> ())
         discriminator_keys_export;
       List.iter
         (fun (key, value) ->
           if not (List.mem key discriminator_keys_export) then
             match string_literal value with
             | Some literal ->
                 parts :=
                   !parts @ [ "literal:" ^ key ^ "=" ^ literal ]
             | None -> ())
         props;
       if List.length props = 1 then
         parts := !parts @ [ "only_property=" ^ fst (List.hd props) ]
   | _ -> ());
  (match obj_get "required" variant with
   | Some (J.Array [ J.String key ]) ->
       parts := !parts @ [ "required_only=" ^ key ]
   | _ -> ());
  if List.length !parts = 2 then
    parts := !parts @ [ "variant=" ^ J.to_string variant ];
  String.concat "|" !parts

exception Schema_generation_panic of string

(* annotate_schema / annotate_object / annotate_variant_list:
   - owner title + properties -> discriminator titles;
   - oneOf/anyOf variant lists: untitled variants get a
     generated title from variant_definition_name(base);
     collision with an existing/generated title panics
     "Variant title naming collision detected: {key}
     (generated name: {name})";
   - definitions/$defs recurse with base = definition name;
   - properties/items/additionalProperties recurse with the
     same base; every other key recurses too (so titles
     inside e.g. "not"/"contains" are annotated as well).
   Order: discriminator titles, oneOf, anyOf, definitions,
   $defs, properties, items, additionalProperties, rest. *)
let rec annotate_schema base value =
  match value with
  | J.Object _ -> annotate_object base value
  | J.Array xs -> J.Array (List.map (annotate_schema base) xs)
  | leaf -> leaf

and annotate_object base map =
  let map =
    match (variant_title map, obj_get "properties" map) with
    | Some owner, Some (J.Object props) ->
        obj_set "properties"
          (J.Object (set_discriminator_titles props owner))
          map
    | _ -> map
  in
  let map =
    List.fold_left
      (fun map key ->
        match obj_get key map with
        | Some (J.Array variants) ->
            obj_set key
              (J.Array (annotate_variant_list base variants))
              map
        | _ -> map)
      map [ "oneOf"; "anyOf" ]
  in
  let map =
    List.fold_left
      (fun map key ->
        match obj_get key map with
        | Some (J.Object defs) ->
            obj_set key
              (J.Object
                 (List.map
                    (fun (name, schema) ->
                      (name, annotate_schema (Some name) schema))
                    defs))
              map
        | _ -> map)
      map [ "definitions"; "$defs" ]
  in
  let map =
    match obj_get "properties" map with
    | Some (J.Object props) ->
        obj_set "properties"
          (J.Object
             (List.map
                (fun (k, v) -> (k, annotate_schema base v))
                props))
          map
    | _ -> map
  in
  let map =
    List.fold_left
      (fun map key ->
        match obj_get key map with
        | Some v -> obj_set key (annotate_schema base v) map
        | None -> map)
      map [ "items"; "additionalProperties" ]
  in
  obj_map_values
    (fun key child ->
      if
        List.mem key
          [ "oneOf"; "anyOf"; "definitions"; "$defs"; "properties";
            "items"; "additionalProperties" ]
      then child
      else annotate_schema base child)
    map

and annotate_variant_list base variants =
  let seen =
    ref (List.filter_map variant_title variants)
  in
  List.map
    (fun variant ->
      let variant_name = ref (variant_title variant) in
      let variant =
        if !variant_name = None then
          match base with
          | Some base_name -> (
              match variant_definition_name_export base_name variant with
              | Some name ->
                  if List.mem name !seen then
                    raise
                      (Schema_generation_panic
                         (Printf.sprintf
                            "Variant title naming collision \
                             detected: %s (generated name: %s)"
                            (variant_title_collision_key base_name name
                               variant)
                            name));
                  seen := name :: !seen;
                  variant_name := Some name;
                  obj_set "title" (J.String name) variant
              | None -> variant)
          | None -> variant
        else variant
      in
      let variant =
        match (!variant_name, obj_get "properties" variant) with
        | Some name, Some (J.Object props) ->
            obj_set "properties"
              (J.Object (set_discriminator_titles props name))
              variant
        | _ -> variant
      in
      annotate_schema base variant)
    variants

(* keep_enum_open_ended: oneOf -> anyOf plus a trailing
   {"type":["string","object"]} fallback branch. Only when
   oneOf exists; an existing anyOf is overwritten. *)
let keep_enum_open_ended schema =
  match obj_get "oneOf" schema with
  | Some (J.Array variants) ->
      let fallback =
        J.Object
          [ ("type", J.Array [ J.String "string"; J.String "object" ]) ]
      in
      schema |> obj_remove "oneOf"
      |> obj_set "anyOf" (J.Array (variants @ [ fallback ]))
  | _ -> schema

(* add_server_notification_emitted_at_to_json_schema:
   properties is REPLACED (not merged) with the single
   emittedAtMs property; optional by absence from required.
   Non-object schema errors. *)
let add_server_notification_emitted_at schema =
  match schema with
  | J.Object _ ->
      Ok
        (obj_set "properties"
           (J.Object
              [ ( "emittedAtMs",
                  J.Object
                    [ ( "description",
                        J.String
                          "Unix timestamp (in milliseconds) when \
                           app-server emitted this notification." );
                      ("format", J.String "int64");
                      ("type", J.String "integer") ] ) ])
           schema)
  | _ ->
      Error "expected ServerNotification schema to be an object"

(* detect_numbered_definition_collisions: a definition
   whose name is another definition's name plus trailing
   digits panics (schemars numbered helpers must be
   renamed explicitly). *)
let detect_numbered_definition_collisions schema_name defs_key defs =
  List.iter
    (fun (generated_name, _) ->
      let rec strip i =
        if i > 0 && generated_name.[i - 1] >= '0'
           && generated_name.[i - 1] <= '9'
        then strip (i - 1)
        else i
      in
      let base_name =
        String.sub generated_name 0 (strip (String.length generated_name))
      in
      if base_name <> generated_name && List.mem_assoc base_name defs
      then
        raise
          (Schema_generation_panic
             (Printf.sprintf
                "Numbered definition naming collision detected: \
                 schema=%s|container=%s|generated=%s|base=%s"
                schema_name defs_key generated_name base_name)))
    defs

let enforce_numbered_definition_collision_overrides schema_name schema =
  List.iter
    (fun defs_key ->
      match obj_get defs_key schema with
      | Some (J.Object defs) ->
          detect_numbered_definition_collisions schema_name defs_key defs
      | _ -> ())
    [ "definitions"; "$defs" ]

(* strip_method_variants_from_json_schema: drop oneOf
   variants whose properties.method is a string literal in
   the set, then prune definitions to those reachable from
   outside the definitions map. *)
let is_method_variant_in_set value methods =
  match obj_get "properties" value with
  | Some (J.Object props) -> (
      match List.assoc_opt "method" props with
      | Some method_schema -> (
          match string_literal method_schema with
          | Some m -> List.mem m methods
          | None -> false)
      | None -> false)
  | _ -> false

let collect_local_definition_ref_here defs_key value acc =
  match obj_get_string "$ref" value with
  | Some reference ->
      let prefix = "#/" ^ defs_key ^ "/" in
      if starts_with prefix reference then
        let rest =
          String.sub reference (String.length prefix)
            (String.length reference - String.length prefix)
        in
        let name =
          match String.index_opt rest '/' with
          | Some i -> String.sub rest 0 i
          | None -> rest
        in
        if List.mem name acc then acc else name :: acc
      else acc
  | None -> acc

let rec collect_local_definition_refs defs_key value acc =
  let acc = collect_local_definition_ref_here defs_key value acc in
  match value with
  | J.Object fs ->
      List.fold_left
        (fun acc (_, v) -> collect_local_definition_refs defs_key v acc)
        acc fs
  | J.Array xs ->
      List.fold_left
        (fun acc v -> collect_local_definition_refs defs_key v acc)
        acc xs
  | _ -> acc

let rec collect_refs_excluding_maps defs_key value acc =
  let acc =
    match value with
    | J.Object fs ->
        List.fold_left
          (fun acc (key, child) ->
            if key = defs_key || key = "$defs" || key = "definitions"
            then acc
            else collect_refs_excluding_maps defs_key child acc)
          acc fs
    | J.Array xs ->
        List.fold_left
          (fun acc v -> collect_refs_excluding_maps defs_key v acc)
          acc xs
    | _ -> acc
  in
  collect_local_definition_ref_here defs_key value acc

let reachable_local_definitions schema defs_key =
  match obj_get defs_key schema with
  | Some (J.Object definitions) ->
      let rec expand reachable =
        let grown =
          List.fold_left
            (fun acc name ->
              match List.assoc_opt name definitions with
              | Some def_schema ->
                  collect_local_definition_refs defs_key def_schema acc
              | None -> acc)
            reachable reachable
        in
        if List.length grown = List.length reachable then reachable
        else expand grown
      in
      expand (collect_refs_excluding_maps defs_key schema [])
  | _ -> []

let strip_method_variants_from_json_schema schema methods =
  let schema =
    match obj_get "oneOf" schema with
    | Some (J.Array variants) ->
        obj_set "oneOf"
          (J.Array
             (List.filter
                (fun v -> not (is_method_variant_in_set v methods))
                variants))
          schema
    | _ -> schema
  in
  let reachable = reachable_local_definitions schema "definitions" in
  match obj_get "definitions" schema with
  | Some (J.Object defs) ->
      obj_set "definitions"
        (J.Object
           (List.filter (fun (name, _) -> List.mem name reachable) defs))
        schema
  | _ -> schema

(* write_json_schema_with_return pure transform: given the
   schemars value and the requested name, produce the
   GeneratedSchema plus the optional file write (path +
   pretty text). Special cases by file stem, in order:
   ClientRequest strips v1 methods; ServerNotification
   strips excluded methods then adds emittedAtMs;
   DynamicToolCallResponse oneOf is replaced by the three
   required-key branches; definitions.CodexErrorInfo is
   kept open-ended; numbered collisions panic; annotate
   with base = file stem. v1 names outside the allowlist
   skip all transforms and the file write. IGNORED
   definitions skip the write but still return a schema.
   Namespace "v1"/None -> no namespace; other ns kept. *)
type schema_write = { sw_path : string; sw_text : string }

let transform_generated_schema ~name schema_value =
  let file_stem = trim name in
  let raw_namespace, logical_name = split_namespace file_stem in
  let include_in_json_codegen =
    raw_namespace <> Some "v1"
    || List.mem logical_name json_v1_allowlist
  in
  let value = ref schema_value in
  let error = ref None in
  if include_in_json_codegen then begin
    if file_stem = "ClientRequest" then
      value :=
        strip_method_variants_from_json_schema !value
          v1_client_request_methods
    else if file_stem = "ServerNotification" then begin
      value :=
        strip_method_variants_from_json_schema !value
          excluded_server_notification_methods_for_json;
      match add_server_notification_emitted_at !value with
      | Ok v -> value := v
      | Error e -> error := Some e
    end
    else if file_stem = "DynamicToolCallResponse" then
      value :=
        obj_set "oneOf"
          (J.Array
             (List.map
                (fun key ->
                  J.Object
                    [ ("required", J.Array [ J.String key ]) ])
                [ "contentItems"; "structuredContent";
                  "errorMessage" ]))
          !value;
    (match obj_get "definitions" !value with
     | Some (J.Object defs) -> (
         match List.assoc_opt "CodexErrorInfo" defs with
         | Some error_schema ->
             value :=
               obj_set "definitions"
                 (J.Object
                    (List.map
                       (fun (k, v) ->
                         if k = "CodexErrorInfo" then
                           (k, keep_enum_open_ended error_schema)
                         else (k, v))
                       defs))
                 !value
         | None -> ())
     | _ -> ());
    enforce_numbered_definition_collision_overrides file_stem !value;
    value := annotate_schema (Some file_stem) !value
  end;
  match !error with
  | Some e -> Error e
  | None ->
      let out_path =
        match raw_namespace with
        | Some ns -> ns ^ "/" ^ logical_name ^ ".json"
        | None -> file_stem ^ ".json"
      in
      let write =
        if
          include_in_json_codegen
          && not (List.mem logical_name ignored_definitions)
        then
          Some
            { sw_path = out_path;
              sw_text = write_pretty_json_text !value }
        else None
      in
      let namespace =
        match raw_namespace with
        | Some "v1" | None -> None
        | Some ns -> Some ns
      in
      Ok
        ( { gs_namespace = namespace; gs_logical_name = logical_name;
            gs_value = !value; gs_in_v1_dir = raw_namespace = Some "v1" },
          write )

(* Ref rewriting family. All walk objects/arrays; only the
   "$ref" string value is rewritten, via replace (every
   occurrence) for rewrite_ref_prefix, via prefix rules
   for the namespace forms. *)
let rewrite_ref_value f value =
  map_json
    (fun v ->
      match obj_get_string "$ref" v with
      | Some reference ->
          Some (obj_set "$ref" (J.String (f reference)) v)
      | None -> None)
    value

let rewrite_ref_prefix value prefix replacement =
  rewrite_ref_value
    (fun reference -> replace_all reference prefix replacement)
    value

let rewrite_refs_to_namespace value ns =
  rewrite_ref_value
    (fun reference ->
      let prefix = "#/definitions/" in
      if starts_with prefix reference then
        let suffix =
          String.sub reference (String.length prefix)
            (String.length reference - String.length prefix)
        in
        if starts_with (ns ^ "/") suffix then reference
        else "#/definitions/" ^ ns ^ "/" ^ suffix
      else reference)
    value

let collect_namespaced_types schemas =
  List.fold_left
    (fun acc schema ->
      match schema.gs_namespace with
      | None -> acc
      | Some ns ->
          let add acc name =
            if List.mem_assoc name acc then acc else (name, ns) :: acc
          in
          let acc = add acc schema.gs_logical_name in
          List.fold_left
            (fun acc key ->
              match obj_get key schema.gs_value with
              | Some (J.Object defs) ->
                  List.fold_left
                    (fun acc (name, _) -> add acc name)
                    acc defs
              | _ -> acc)
            acc [ "definitions"; "$defs" ])
    [] schemas

let namespace_for_definition name types =
  match List.assoc_opt name types with
  | Some ns -> Some ns
  | None ->
      let rec strip i =
        if i > 0 && name.[i - 1] >= '0' && name.[i - 1] <= '9'
        then strip (i - 1)
        else i
      in
      let trimmed = String.sub name 0 (strip (String.length name)) in
      if trimmed <> name then List.assoc_opt trimmed types else None

let rewrite_refs_to_known_namespaces value types =
  rewrite_ref_value
    (fun reference ->
      let prefix = "#/definitions/" in
      if not (starts_with prefix reference) then reference
      else
        let suffix =
          String.sub reference (String.length prefix)
            (String.length reference - String.length prefix)
        in
        let name, tail =
          match String.index_opt suffix '/' with
          | Some i ->
              ( String.sub suffix 0 i,
                Some
                  (String.sub suffix i (String.length suffix - i)) )
          | None -> (suffix, None)
        in
        match namespace_for_definition name types with
        | Some ns ->
            "#/definitions/" ^ ns ^ "/" ^ name
            ^ Option.value tail ~default:""
        | None -> reference)
    value

let rewrite_named_ref_to_namespace value ns name =
  let direct = "#/definitions/" ^ name in
  let replacement = "#/definitions/" ^ ns ^ "/" ^ name in
  rewrite_ref_value
    (fun reference ->
      if reference = direct then replacement
      else if starts_with (direct ^ "/") reference then
        replacement
        ^ String.sub reference (String.length direct)
            (String.length reference - String.length direct)
      else reference)
    value

(* insert_definition: identical re-insert is Ok; differing
   schema under the same name errors with both titles. *)
let insert_definition definitions name schema location =
  match List.assoc_opt name definitions with
  | Some existing ->
      if R12.serde_value_equal existing schema then Ok definitions
      else
        let title_of v =
          Option.value (variant_title v) ~default:"<untitled>"
        in
        Error
          (Printf.sprintf
             "schema definition collision in %s: %s (existing \
              title: %s, new title: %s); use #[schemars(rename = \
              \"...\")] to rename one of the conflicting schema \
              definitions"
             location name (title_of existing) (title_of schema))
  | None -> Ok (definitions @ [ (name, schema) ])

let insert_into_namespace definitions namespace name schema =
  let existing =
    match List.assoc_opt namespace definitions with
    | Some (J.Object map) -> map
    | Some _ ->
        raise
          (Schema_generation_panic
             ("expected namespace " ^ namespace ^ " to be an object"))
    | None -> []
  in
  match
    insert_definition existing name schema
      ("namespace `" ^ namespace ^ "`")
  with
  | Error e -> Error e
  | Ok map ->
      Ok
        (if List.mem_assoc namespace definitions then
           List.map
             (fun (k, v) ->
               if k = namespace then (k, J.Object map) else (k, v))
             definitions
         else definitions @ [ (namespace, J.Object map) ])

(* build_schema_bundle: see header comment in upstream.
   Definitions are extracted from each schema, annotated,
   and routed: same-namespace definitions are rewritten and
   inserted into the namespace; definitions owned by a
   DIFFERENT namespace are dropped from the bundle and the
   schema's refs to them are force-rewritten (forced_
   namespace_refs, deduped); v1-dir schemas never route to
   a namespace. SPECIAL_DEFINITIONS extracted copies are
   skipped (the top-level schema wins). Root schema itself
   is inserted last per schema (namespace or root). *)
let build_schema_bundle schemas =
  let namespaced_types = collect_namespaced_types schemas in
  let definitions = ref [] in
  let error = ref None in
  let insert_ns ns name schema =
    match insert_into_namespace !definitions ns name schema with
    | Ok defs -> definitions := defs
    | Error e -> if !error = None then error := Some e
  in
  List.iter
    (fun schema ->
      if
        !error = None
        && not (List.mem schema.gs_logical_name ignored_definitions)
      then begin
        let value =
          match schema.gs_namespace with
          | Some ns -> rewrite_refs_to_namespace schema.gs_value ns
          | None ->
              rewrite_refs_to_known_namespaces schema.gs_value
                namespaced_types
        in
        let value = ref value in
        let forced = ref [] in
        (match obj_get "definitions" !value with
         | Some (J.Object defs) ->
             value := obj_remove "definitions" !value;
             List.iter
               (fun (def_name, def_schema) ->
                 if
                   (not (List.mem def_name ignored_definitions))
                   && not (List.mem def_name special_definitions)
                 then begin
                   let def_schema =
                     annotate_schema (Some def_name) def_schema
                   in
                   let target_namespace =
                     match schema.gs_namespace with
                     | Some ns -> Some ns
                     | None ->
                         if schema.gs_in_v1_dir then None
                         else
                           namespace_for_definition def_name
                             namespaced_types
                   in
                   match target_namespace with
                   | Some ns when schema.gs_namespace = Some ns ->
                       insert_ns ns def_name
                         (rewrite_refs_to_namespace def_schema ns)
                   | Some ns ->
                       if
                         not
                           (List.exists
                              (fun (n, e) -> n = def_name && e = ns)
                              !forced)
                       then forced := !forced @ [ (def_name, ns) ]
                   | None ->
                       definitions :=
                         (match
                            insert_definition !definitions def_name
                              def_schema "definitions"
                          with
                          | Ok defs -> defs
                          | Error _ ->
                              (* upstream: root insert is a plain
                                 Map::insert -- silent replace *)
                              List.map
                                (fun (k, v) ->
                                  if k = def_name then
                                    (k, def_schema)
                                  else (k, v))
                                !definitions
                              |> fun defs ->
                              if List.mem_assoc def_name defs then defs
                              else defs @ [ (def_name, def_schema) ])
                 end)
               defs
         | _ -> ());
        List.iter
          (fun (name, ns) ->
            value := rewrite_named_ref_to_namespace !value ns name)
          !forced;
        match schema.gs_namespace with
        | Some ns -> insert_ns ns schema.gs_logical_name !value
        | None ->
            definitions :=
              if List.mem_assoc schema.gs_logical_name !definitions
              then
                List.map
                  (fun (k, v) ->
                    if k = schema.gs_logical_name then (k, !value)
                    else (k, v))
                  !definitions
              else !definitions @ [ (schema.gs_logical_name, !value) ]
      end)
    schemas;
  match !error with
  | Some e -> Error e
  | None ->
      Ok
        (J.Object
           [ ("$schema",
              J.String "http://json-schema.org/draft-07/schema#");
             ("title", J.String "CodexAppServerProtocol");
             ("type", J.String "object");
             ("definitions", J.Object !definitions) ])

let collect_non_v2_refs value =
  let rec go value acc =
    let acc =
      match obj_get_string "$ref" value with
      | Some reference ->
          let prefix = "#/definitions/" in
          if
            starts_with prefix reference
            && not (starts_with "#/definitions/v2/" reference)
          then
            let name =
              String.sub reference (String.length prefix)
                (String.length reference - String.length prefix)
            in
            if List.mem name acc then acc else name :: acc
          else acc
      | None -> acc
    in
    match value with
    | J.Object fs -> List.fold_left (fun a (_, v) -> go v a) acc fs
    | J.Array xs -> List.fold_left (fun a v -> go v a) acc xs
    | _ -> acc
  in
  go value []

let collect_definition_dependencies definitions names =
  let rec expand seen =
    let grown =
      List.fold_left
        (fun acc name ->
          match List.assoc_opt name definitions with
          | Some schema ->
              List.fold_left
                (fun acc dep ->
                  if List.mem dep acc then acc else dep :: acc)
                acc (collect_non_v2_refs schema)
          | None -> acc)
        seen seen
    in
    if List.length grown = List.length seen then seen else expand grown
  in
  expand names

let first_ref_with_prefix value prefix =
  let rec go = function
    | J.Object fs as v -> (
        match obj_get_string "$ref" v with
        | Some reference when starts_with prefix reference ->
            Some reference
        | _ -> List.find_map (fun (_, child) -> go child) fs)
    | J.Array xs -> List.find_map go xs
    | _ -> None
  in
  go value

let ensure_no_ref_prefix value prefix label =
  match first_ref_with_prefix value prefix with
  | Some reference ->
      Error
        (Printf.sprintf
           "%s schema still references namespaced definitions; \
            found %s"
           label reference)
  | None -> Ok ()

let collect_missing_definitions value definitions =
  let rec go value acc =
    let acc =
      match obj_get_string "$ref" value with
      | Some reference ->
          let prefix = "#/definitions/" in
          if starts_with prefix reference then
            let rest =
              String.sub reference (String.length prefix)
                (String.length reference - String.length prefix)
            in
            let name =
              match String.index_opt rest '/' with
              | Some i -> String.sub rest 0 i
              | None -> rest
            in
            if List.mem_assoc name definitions || List.mem name acc
            then acc
            else name :: acc
          else acc
      | None -> acc
    in
    match value with
    | J.Object fs -> List.fold_left (fun a (_, v) -> go v a) acc fs
    | J.Array xs -> List.fold_left (fun a v -> go v a) acc xs
    | _ -> acc
  in
  go value []

let ensure_referenced_definitions_present schema label =
  match obj_get "definitions" schema with
  | Some (J.Object definitions) -> (
      match collect_missing_definitions schema definitions with
      | [] -> Ok ()
      | missing ->
          Error
            (Printf.sprintf "%s schema missing definitions: %s" label
               (String.concat ", " (List.sort String.compare missing))))
  | _ -> Error ("expected definitions map in " ^ label ^ " schema")

(* build_flat_v2_schema: flatten definitions.v2, pull shared
   root definitions (ClientRequest/ServerNotification) and
   their non-v2 transitive deps, title += "V2", rewrite
   #/definitions/v2/ refs, then verify no namespaced refs
   remain and every referenced definition exists. Shared
   definitions overwrite same-named flat entries (extend). *)
let build_flat_v2_schema bundle =
  match bundle with
  | J.Object _ -> (
      match obj_get "definitions" bundle with
      | Some (J.Object definitions) -> (
          match List.assoc_opt "v2" definitions with
          | Some (J.Object v2_definitions) ->
              let title =
                Option.value (obj_get_string "title" bundle)
                  ~default:"CodexAppServerProtocol"
              in
              let flat = ref v2_definitions in
              let shared = ref [] in
              let non_v2_refs = ref [] in
              List.iter
                (fun name ->
                  match List.assoc_opt name definitions with
                  | Some schema ->
                      non_v2_refs :=
                        List.fold_left
                          (fun acc r ->
                            if List.mem r acc then acc else r :: acc)
                          !non_v2_refs (collect_non_v2_refs schema);
                      shared := !shared @ [ (name, schema) ]
                  | None -> ())
                flat_v2_shared_definitions;
              List.iter
                (fun name ->
                  if name <> "v2" && not (List.mem_assoc name !flat)
                  then
                    match List.assoc_opt name definitions with
                    | Some schema -> flat := !flat @ [ (name, schema) ]
                    | None -> ())
                (collect_definition_dependencies definitions
                   !non_v2_refs);
              List.iter
                (fun (name, schema) ->
                  flat :=
                    if List.mem_assoc name !flat then
                      List.map
                        (fun (k, v) ->
                          if k = name then (k, schema) else (k, v))
                        !flat
                    else !flat @ [ (name, schema) ])
                !shared;
              let flat_bundle =
                bundle
                |> obj_set "title" (J.String (title ^ "V2"))
                |> obj_set "definitions" (J.Object !flat)
                |> fun b ->
                rewrite_ref_prefix b "#/definitions/v2/"
                  "#/definitions/"
              in
              (match
                 ensure_no_ref_prefix flat_bundle "#/definitions/v2/"
                   "flat v2"
               with
               | Error e -> Error e
               | Ok () -> (
                   match
                     ensure_referenced_definitions_present flat_bundle
                       "flat v2"
                   with
                   | Error e -> Error e
                   | Ok () -> Ok flat_bundle))
          | _ -> Error "expected v2 namespace in bundle definitions")
      | _ -> Error "expected bundle definitions map")
  | _ -> Error "expected bundle root to be an object"

(* Experimental filtering of JSON schemas. *)
let definition_matches_type def_name type_name =
  def_name = type_name || ends_with ("::" ^ type_name) def_name

let is_namespace_map value =
  match value with
  | J.Object map ->
      if List.exists (fun (k, _) -> starts_with "$" k) map then false
      else
        let looks_like_schema =
          List.exists
            (fun k -> List.mem_assoc k map)
            [ "type"; "properties"; "anyOf"; "oneOf"; "allOf" ]
        in
        (not looks_like_schema)
        && List.for_all
             (fun (_, v) -> match v with J.Object _ -> true | _ -> false)
             map
  | _ -> false

let rec remove_property_from_schema schema field_name =
  let schema =
    match obj_get "properties" schema with
    | Some (J.Object props) ->
        obj_set "properties"
          (J.Object
             (List.filter (fun (k, _) -> k <> field_name) props))
          schema
    | _ -> schema
  in
  let schema =
    match obj_get "required" schema with
    | Some (J.Array entries) ->
        obj_set "required"
          (J.Array
             (List.filter
                (fun e -> e <> J.String field_name)
                entries))
          schema
    | _ -> schema
  in
  match obj_get "schema" schema with
  | Some inner ->
      obj_set "schema"
        (remove_property_from_schema inner field_name)
        schema
  | None -> schema

let filter_experimental_fields_in_root schema fields =
  match variant_title schema with
  | None -> schema
  | Some title ->
      List.fold_left
        (fun schema f ->
          if title = f.ef_type_name then
            remove_property_from_schema schema f.ef_field_name
          else schema)
        schema fields

let rec filter_experimental_fields_in_definitions_map definitions fields =
  List.map
    (fun (def_name, def_schema) ->
      if is_namespace_map def_schema then
        match def_schema with
        | J.Object map ->
            ( def_name,
              J.Object
                (filter_experimental_fields_in_definitions_map map
                   fields) )
        | other -> (def_name, other)
      else
        ( def_name,
          List.fold_left
            (fun schema f ->
              if definition_matches_type def_name f.ef_type_name then
                remove_property_from_schema schema f.ef_field_name
              else schema)
            def_schema fields ))
    definitions

let is_experimental_method_variant value methods =
  match obj_get "properties" value with
  | Some (J.Object props) -> (
      match List.assoc_opt "method" props with
      | Some method_schema -> (
          match obj_get_string "const" method_schema with
          | Some m -> List.mem m methods
          | None -> (
              match obj_get "enum" method_schema with
              | Some (J.Array [ J.String m ]) -> List.mem m methods
              | _ -> false))
      | None -> false)
  | _ -> false

let rec prune_experimental_methods_inner methods value =
  match value with
  | J.Array items ->
      J.Array
        (items
         |> List.filter
              (fun item ->
                not (is_experimental_method_variant item methods))
         |> List.map (prune_experimental_methods_inner methods))
  | J.Object map ->
      J.Object
        (List.map
           (fun (k, v) -> (k, prune_experimental_methods_inner methods v))
           map)
  | leaf -> leaf

let prune_experimental_methods bundle methods =
  let methods = List.filter (fun m -> m <> "") methods in
  prune_experimental_methods_inner methods bundle

let rec remove_experimental_definitions_map definitions type_names =
  let kept =
    List.filter
      (fun (def_name, _) ->
        not
          (List.exists
             (fun type_name ->
               definition_matches_type def_name type_name)
             type_names))
      definitions
  in
  List.map
    (fun (name, value) ->
      if is_namespace_map value then
        match value with
        | J.Object map ->
            ( name,
              J.Object
                (remove_experimental_definitions_map map type_names) )
        | other -> (name, other)
      else (name, value))
    kept

(* filter_experimental_schema: root fields, definition
   fields, prune client+server experimental method
   variants everywhere, remove experimental type
   definitions, user-verification filter_json. *)
let filter_experimental_schema bundle =
  let bundle =
    filter_experimental_fields_in_root bundle
      experimental_fields_registry
  in
  let bundle =
    match obj_get "definitions" bundle with
    | Some (J.Object definitions) ->
        obj_set "definitions"
          (J.Object
             (filter_experimental_fields_in_definitions_map definitions
                experimental_fields_registry))
          bundle
    | _ -> bundle
  in
  let bundle =
    prune_experimental_methods bundle experimental_client_methods
  in
  let bundle =
    prune_experimental_methods bundle experimental_server_methods
  in
  let bundle =
    match obj_get "definitions" bundle with
    | Some (J.Object definitions) ->
        obj_set "definitions"
          (J.Object
             (remove_experimental_definitions_map definitions
                (experimental_method_types ())))
          bundle
    | _ -> bundle
  in
  R12.filter_json bundle

(* generate_json_with_experimental plan shape: envelope
   emitters in order, then v2 extras, then client/server
   param/response/notification schema emitters (macro
   generated, names stringify! of the type), v1 retain,
   bundle, optional experimental filter, write bundle +
   flat v2 bundle, optional per-file experimental filter.
   Recorded as data; execution needs the type registry. *)
let generate_json_envelope_emitters =
  [ "RequestId"; "JSONRPCMessage"; "JSONRPCRequest";
    "JSONRPCNotification"; "JSONRPCResponse"; "JSONRPCError";
    "JSONRPCErrorError"; "ClientRequest"; "ServerRequest";
    "ClientNotification"; "ServerNotification" ]

let generate_json_v2_extra_emitters =
  [ "v2::UserVerificationRpcError";
    "v2::StartupGatewayOAuthChangedNotification";
    "v2::ModelProviderError" ]

let generate_json_bundle_files =
  [ "codex_app_server_protocol.schemas.json";
    "codex_app_server_protocol.v2.schemas.json" ]

let generate_ts_export_order =
  [ "StartupGatewayOAuthChangedNotification"; "ClientRequest";
    "export_client_responses"; "ThreadItemEntry (experimental only)";
    "ClientNotification"; "UserVerificationRpcError";
    "ModelProviderError"; "ServerRequest";
    "export_server_responses"; "ServerNotification";
    "ServerNotificationEnvelope" ]


(* ============================================================
   4. sdk/python/scripts/update_sdk_artifacts.py body

   Pure transforms over the flat v2 bundle and over the
   generated v2_all.py text. File/process steps are plans
   with upstream wording; the datamodel-code-generator
   invocation is data (flags verbatim). *)

(* _flatten_string_enum_one_of: oneOf of single-string-enum
   branches (only type/enum/description/title keys) becomes
   {type:string, enum:[...]} keeping definition-level
   description/title; branch descriptions are dropped. *)
let py_flatten_string_enum_one_of definition =
  match obj_get "oneOf" definition with
  | Some (J.Array (_ :: _ as branches)) ->
      let values =
        List.fold_left
          (fun acc branch ->
            match acc with
            | None -> None
            | Some values -> (
                match branch with
                | J.Object fs ->
                    let extra =
                      List.exists
                        (fun (k, _) ->
                          not
                            (List.mem k
                               [ "type"; "enum"; "description";
                                 "title" ]))
                        fs
                    in
                    if extra then None
                    else if obj_get_string "type" branch <> Some "string"
                    then None
                    else
                      (match obj_get "enum" branch with
                       | Some (J.Array [ J.String v ]) ->
                           Some (values @ [ v ])
                       | _ -> None)
                | _ -> None))
          (Some []) branches
      in
      (match values with
       | None -> (definition, false)
       | Some values ->
           let out =
             J.Object
               [ ("type", J.String "string");
                 ( "enum",
                   J.Array (List.map (fun v -> J.String v) values) ) ]
           in
           let out =
             match obj_get_string "description" definition with
             | Some d -> obj_set "description" (J.String d) out
             | None -> out
           in
           let out =
             match obj_get_string "title" definition with
             | Some t -> obj_set "title" (J.String t) out
             | None -> out
           in
           (out, true))
  | _ -> (definition, false)

(* _normalize_open_ended_enum (CodexErrorInfo): variants =
   pop oneOf else anyOf (default []); keep variants with an
   "enum" key or whose type is neither "string" nor
   ["string","object"]; append {type:object,
   additionalProperties:{}} unless already present (Value
   equality). Result always lands in anyOf. *)
let py_normalize_open_ended_enum definition =
  let variants, definition =
    match obj_get "oneOf" definition with
    | Some (J.Array vs) -> (vs, obj_remove "oneOf" definition)
    | _ -> (
        match obj_get "anyOf" definition with
        | Some (J.Array vs) -> (vs, definition)
        | _ -> ([], definition))
  in
  let kept =
    List.filter
      (fun variant ->
        obj_has "enum" variant
        ||
        match obj_get "type" variant with
        | Some (J.String "string") -> false
        | Some (J.Array [ J.String "string"; J.String "object" ]) ->
            false
        | _ -> true)
      variants
  in
  let fallback =
    J.Object
      [ ("type", J.String "object");
        ("additionalProperties", J.Object []) ]
  in
  let kept =
    if List.exists (R12.serde_value_equal fallback) kept then kept
    else kept @ [ fallback ]
  in
  obj_set "anyOf" (J.Array kept) definition

let py_discriminator_keys =
  [ "type"; "method"; "mode"; "state"; "status"; "role"; "reason" ]

(* Python _to_pascal_case: split on non-alphanumeric runs,
   upper first char of each part (rest unchanged), join;
   empty result becomes "Value". Differs from export.rs. *)
let py_to_pascal_case value =
  let parts = ref [] in
  let cur = Buffer.create 16 in
  let flush () =
    if Buffer.length cur > 0 then begin
      parts := Buffer.contents cur :: !parts;
      Buffer.clear cur
    end
  in
  String.iter
    (fun c ->
      if is_ident_char c && c <> '_' then Buffer.add_char cur c
      else flush ())
    value;
  flush ();
  let compact =
    String.concat ""
      (List.map
         (fun part ->
           String.uppercase_ascii (String.sub part 0 1)
           ^ String.sub part 1 (String.length part - 1))
         (List.rev !parts))
  in
  if compact = "" then "Value" else compact

(* Python _string_literal: const, else enum of length
   exactly 1 (export.rs takes the first of any length). *)
let py_string_literal value =
  match obj_get_string "const" value with
  | Some s -> Some s
  | None -> (
      match obj_get "enum" value with
      | Some (J.Array [ J.String s ]) -> Some s
      | _ -> None)

let py_enum_literals value =
  match obj_get "enum" value with
  | Some (J.Array (_ :: _ as items)) ->
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | J.String s :: rest -> go (s :: acc) rest
        | _ -> None
      in
      go [] items
  | _ -> None

(* _variant_definition_name (Python): kind-tagged explicit
   title preservation first, then discriminator keys in
   py order with per-base suffixes (ServerRequest ->
   ServerRequest, ClientNotification -> ClientNotification,
   ServerNotification -> ServerNotification, EventMsg ->
   EventMsg, ClientRequest -> Request), single-property,
   single-required, enum-literal shapes. *)
let py_variant_definition_name base variant =
  let suffix literal =
    let pascal = py_to_pascal_case literal in
    match base with
    | "ClientRequest" -> pascal ^ "Request"
    | "ServerRequest" -> pascal ^ "ServerRequest"
    | "ClientNotification" -> pascal ^ "ClientNotification"
    | "ServerNotification" -> pascal ^ "ServerNotification"
    | "EventMsg" -> pascal ^ "EventMsg"
    | _ -> pascal ^ base
  in
  let from_props =
    match obj_get "properties" variant with
    | Some (J.Object props) -> (
        let kind =
          match List.assoc_opt "kind" props with
          | Some v -> py_string_literal v
          | None -> None
        in
        match kind with
        | Some kind
          when variant_title variant
               = Some (py_to_pascal_case kind ^ base) ->
            variant_title variant
        | _ -> (
            match
              List.find_map
                (fun key ->
                  match List.assoc_opt key props with
                  | Some v -> py_string_literal v
                  | None -> None)
                py_discriminator_keys
            with
            | Some literal -> Some (suffix literal)
            | None ->
                if List.length props = 1 then
                  let key, value = List.hd props in
                  let pascal =
                    match py_string_literal value with
                    | Some lit -> py_to_pascal_case lit
                    | None -> py_to_pascal_case key
                  in
                  Some (pascal ^ base)
                else None))
    | _ -> None
  in
  match from_props with
  | Some _ as hit -> hit
  | None -> (
      match obj_get "required" variant with
      | Some (J.Array [ J.String key ]) ->
          Some (py_to_pascal_case key ^ base)
      | _ -> (
          match py_enum_literals variant with
          | Some [ single ] -> Some (py_to_pascal_case single ^ base)
          | Some _ -> Some (base ^ "Value")
          | None -> None))

let py_variant_collision_key base variant generated_name =
  let parts = ref [ "base=" ^ base; "generated=" ^ generated_name ] in
  (match obj_get "properties" variant with
   | Some (J.Object props) ->
       List.iter
         (fun key ->
           match List.assoc_opt key props with
           | Some v -> (
               match py_string_literal v with
               | Some value -> parts := !parts @ [ key ^ "=" ^ value ]
               | None -> ())
           | None -> ())
         py_discriminator_keys;
       if List.length props = 1 then
         parts := !parts @ [ "only_property=" ^ fst (List.hd props) ]
   | _ -> ());
  (match obj_get "required" variant with
   | Some (J.Array [ J.String key ]) ->
       parts := !parts @ [ "required_only=" ^ key ]
   | _ -> ());
  (match py_enum_literals variant with
   | Some literals ->
       parts := !parts @ [ "enum=" ^ String.concat "|" literals ]
   | None -> ());
  String.concat "|" !parts

(* _annotate_variant_list (Python): rewrite a variant title
   when missing, containing '/', or different from the
   generated name; collision raises RuntimeError with the
   collision key. After recursing, a variant that itself
   has oneOf/anyOf or is a string literal loses its title
   (titled inline union becomes a RootModel otherwise). *)
let rec py_annotate_variant_list base variants =
  let seen =
    ref (List.filter_map variant_title variants)
  in
  List.map
    (fun variant ->
      match variant with
      | J.Object _ ->
          let variant_name = variant_title variant in
          let generated_name =
            match base with
            | Some b -> py_variant_definition_name b variant
            | None -> None
          in
          let variant =
            match generated_name with
            | Some generated
              when variant_name = None
                   || (match variant_name with
                       | Some t -> contains_sub t "/"
                       | None -> false)
                   || variant_name <> Some generated ->
                if
                  List.mem generated !seen
                  && variant_name <> Some generated
                then
                  raise
                    (Schema_generation_panic
                       ("Variant title naming collision detected: "
                        ^ py_variant_collision_key
                            (Option.value base ~default:"<root>")
                            variant generated));
                seen := generated :: !seen;
                obj_set "title" (J.String generated) variant
            | _ -> variant
          in
          let variant = py_annotate_schema base variant in
          if
            obj_has "oneOf" variant || obj_has "anyOf" variant
            || py_string_literal variant <> None
          then obj_remove "title" variant
          else variant
      | other -> other)
    variants

(* _annotate_schema (Python): discriminator property titles
   move to x-title (default owner+Pascal(key)); oneOf/anyOf
   variant lists; definitions/$defs recurse with base=name;
   all other keys recurse with same base. *)
and py_annotate_schema base value =
  match value with
  | J.Array xs -> J.Array (List.map (py_annotate_schema base) xs)
  | J.Object _ ->
      let value =
        match (variant_title value, obj_get "properties" value) with
        | Some owner, Some (J.Object props) ->
            let props =
              List.map
                (fun (key, prop) ->
                  if
                    List.mem key py_discriminator_keys
                    && (match prop with
                        | J.Object _ -> true
                        | _ -> false)
                    && py_string_literal prop <> None
                  then
                    let title =
                      match variant_title prop with
                      | Some t -> t
                      | None -> owner ^ py_to_pascal_case key
                    in
                    ( key,
                      prop |> obj_remove "title"
                      |> obj_set "x-title" (J.String title) )
                  else (key, prop))
                props
            in
            obj_set "properties" (J.Object props) value
        | _ -> value
      in
      let value =
        List.fold_left
          (fun value key ->
            match obj_get key value with
            | Some (J.Array variants) ->
                obj_set key
                  (J.Array (py_annotate_variant_list base variants))
                  value
            | _ -> value)
          value [ "oneOf"; "anyOf" ]
      in
      let value =
        List.fold_left
          (fun value key ->
            match obj_get key value with
            | Some (J.Object defs) ->
                obj_set key
                  (J.Object
                     (List.map
                        (fun (name, schema) ->
                          (name, py_annotate_schema (Some name) schema))
                        defs))
                  value
            | _ -> value)
          value [ "definitions"; "$defs" ]
      in
      obj_map_values
        (fun key child ->
          if List.mem key [ "oneOf"; "anyOf"; "definitions"; "$defs" ]
          then child
          else py_annotate_schema base child)
        value
  | leaf -> leaf

(* _make_chatgpt_account_email_nullable: hard errors when
   definitions/Account/chatgpt variant/email are missing;
   email type becomes ["string","null"] (other keys kept). *)
let py_make_chatgpt_account_email_nullable schema =
  match obj_get "definitions" schema with
  | Some (J.Object definitions) -> (
      match List.assoc_opt "Account" definitions with
      | Some account ->
          let variants =
            match obj_get "oneOf" account with
            | Some (J.Array vs) -> vs
            | _ -> []
          in
          let rec go done_ = function
            | [] -> ([], done_)
            | variant :: rest ->
                if done_ then
                  let vs, d = go true rest in
                  (variant :: vs, d)
                else
                  let is_chatgpt =
                    match obj_get "properties" variant with
                    | Some (J.Object props) -> (
                        match List.assoc_opt "type" props with
                        | Some t ->
                            obj_get "enum" t
                            = Some (J.Array [ J.String "chatgpt" ])
                        | None -> false)
                    | _ -> false
                  in
                  if not is_chatgpt then
                    let vs, d = go false rest in
                    (variant :: vs, d)
                  else
                    match obj_get "properties" variant with
                    | Some (J.Object props)
                      when List.mem_assoc "email" props ->
                        let props =
                          List.map
                            (fun (k, v) ->
                              if k = "email" then
                                ( k,
                                  obj_set "type"
                                    (J.Array
                                       [ J.String "string";
                                         J.String "null" ])
                                    v )
                              else (k, v))
                            props
                        in
                        let variant =
                          obj_set "properties" (J.Object props) variant
                        in
                        let vs, d = go true rest in
                        (variant :: vs, d)
                    | _ ->
                        raise
                          (Schema_generation_panic
                             "ChatGPT account schema is missing email")
          in
          let variants, done_ = go false variants in
          if not done_ then
            raise
              (Schema_generation_panic
                 "Schema bundle is missing the ChatGPT account \
                  variant");
          let account = obj_set "oneOf" (J.Array variants) account in
          obj_set "definitions"
            (J.Object
               (List.map
                  (fun (k, v) ->
                    if k = "Account" then (k, account) else (k, v))
                  definitions))
            schema
      | None ->
          raise
            (Schema_generation_panic
               "Schema bundle is missing the Account definition"))
  | _ ->
      raise
        (Schema_generation_panic
           "Schema bundle is missing definitions")

(* _preserve_guardian_approval_path_wrappers: command and
   applyPatch variants get cwd = $ref AbsolutePathBuf;
   applyPatch also files.items. Missing shapes are silently
   skipped (dict.get defaults), except files/items KeyError
   upstream when applyPatch lacks files -- reproduced as
   panic. *)
let py_preserve_guardian_approval_path_wrappers schema =
  match obj_get "definitions" schema with
  | Some (J.Object definitions) -> (
      match List.assoc_opt "GuardianApprovalReviewAction" definitions with
      | Some action ->
          let variants =
            match obj_get "oneOf" action with
            | Some (J.Array vs) -> vs
            | _ -> []
          in
          let abs_ref =
            J.Object
              [ ("$ref", J.String "#/definitions/AbsolutePathBuf") ]
          in
          let variants =
            List.map
              (fun variant ->
                let kind =
                  match obj_get "properties" variant with
                  | Some (J.Object props) -> (
                      match List.assoc_opt "type" props with
                      | Some t -> obj_get "enum" t
                      | None -> None)
                  | _ -> None
                in
                let is_command =
                  kind = Some (J.Array [ J.String "command" ])
                in
                let is_patch =
                  kind = Some (J.Array [ J.String "applyPatch" ])
                in
                if not (is_command || is_patch) then variant
                else
                  match obj_get "properties" variant with
                  | Some (J.Object props) ->
                      let props =
                        if List.mem_assoc "cwd" props then
                          List.map
                            (fun (k, v) ->
                              if k = "cwd" then (k, abs_ref)
                              else (k, v))
                            props
                        else props @ [ ("cwd", abs_ref) ]
                      in
                      let props =
                        if is_patch then
                          match List.assoc_opt "files" props with
                          | Some files ->
                              List.map
                                (fun (k, v) ->
                                  if k = "files" then
                                    (k, obj_set "items" abs_ref files)
                                  else (k, v))
                                props
                          | None ->
                              raise
                                (Schema_generation_panic "KeyError: 'files'")
                        else props
                      in
                      obj_set "properties" (J.Object props) variant
                  | _ -> variant)
              variants
          in
          let action = obj_set "oneOf" (J.Array variants) action in
          obj_set "definitions"
            (J.Object
               (List.map
                  (fun (k, v) ->
                    if k = "GuardianApprovalReviewAction" then
                      (k, action)
                    else (k, v))
                  definitions))
            schema
      | None -> schema)
  | _ -> schema

(* _normalized_schema_bundle_text: email + guardian
   patches, ThreadItem timing properties merged into every
   variant (variant keys win on conflict -- dict.update
   with timing, so TIMING wins: variant["properties"]
   .update(timing)), three required-field relaxations,
   per-definition ReviewDelivery x-enum-field-as-literal,
   CodexErrorInfo open-ended, string-enum flattening, then
   annotate and dump indent=2 sort_keys + "\n".
   json.dumps(indent=2) shape = pretty_json over sorted
   objects except separators: item separator ",\n", key
   separator ": ", empty containers "{}" / "[]", and
   ensure_ascii=True escaping of non-ASCII as \uXXXX --
   the ascii form is py_json_dumps_sorted below. *)
let py_escape_ascii buf s =
  Buffer.add_char buf '"';
  let cps = Sem.utf8_decode s in
  Array.iter
    (fun cp ->
      match cp with
      | 0x22 -> Buffer.add_string buf "\\\""
      | 0x5C -> Buffer.add_string buf "\\\\"
      | 0x0A -> Buffer.add_string buf "\\n"
      | 0x0D -> Buffer.add_string buf "\\r"
      | 0x09 -> Buffer.add_string buf "\\t"
      | 0x08 -> Buffer.add_string buf "\\b"
      | 0x0C -> Buffer.add_string buf "\\f"
      | cp when cp < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
      | cp when cp < 0x7F -> Buffer.add_char buf (Char.chr cp)
      | cp when cp <= 0xFFFF ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" cp)
      | cp ->
          let v = cp - 0x10000 in
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x\\u%04x"
               (0xD800 + (v lsr 10)) (0xDC00 + (v land 0x3FF))))
    cps;
  Buffer.add_char buf '"'

let py_json_dumps_sorted value =
  let buf = Buffer.create 1024 in
  let indent level =
    Buffer.add_string buf (String.make (level * 2) ' ')
  in
  let rec go level = function
    | J.Object [] -> Buffer.add_string buf "{}"
    | J.Array [] -> Buffer.add_string buf "[]"
    | J.Object fs ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (k, v) ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (level + 1);
            py_escape_ascii buf k;
            Buffer.add_string buf ": ";
            go (level + 1) v)
          (List.sort (fun (a, _) (b, _) -> String.compare a b) fs);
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
    | J.String s -> py_escape_ascii buf s
    | leaf -> J.print_into buf leaf
  in
  go 0 value;
  Buffer.contents buf

let py_normalized_schema_bundle schema =
  let schema = py_make_chatgpt_account_email_nullable schema in
  let schema = py_preserve_guardian_approval_path_wrappers schema in
  let schema =
    match obj_get "definitions" schema with
    | Some (J.Object definitions) ->
        let definitions =
          match List.assoc_opt "ThreadItem" definitions with
          | Some thread_item ->
              let timing =
                match obj_get "properties" thread_item with
                | Some (J.Object props) -> props
                | _ -> []
              in
              let thread_item = obj_remove "properties" thread_item in
              let thread_item =
                match obj_get "oneOf" thread_item with
                | Some (J.Array variants) ->
                    obj_set "oneOf"
                      (J.Array
                         (List.map
                            (fun variant ->
                              let props =
                                match obj_get "properties" variant with
                                | Some (J.Object props) -> props
                                | _ -> []
                              in
                              let merged =
                                List.fold_left
                                  (fun acc (k, v) ->
                                    if List.mem_assoc k acc then
                                      List.map
                                        (fun (k2, v2) ->
                                          if k2 = k then (k2, v)
                                          else (k2, v2))
                                        acc
                                    else acc @ [ (k, v) ])
                                  props timing
                              in
                              obj_set "properties" (J.Object merged)
                                variant)
                            variants))
                      thread_item
                | _ -> thread_item
              in
              List.map
                (fun (k, v) ->
                  if k = "ThreadItem" then (k, thread_item) else (k, v))
                definitions
          | None -> definitions
        in
        let definitions =
          List.fold_left
            (fun definitions (model, field) ->
              List.map
                (fun (k, v) ->
                  if k = model then
                    match obj_get "required" v with
                    | Some (J.Array entries) ->
                        ( k,
                          obj_set "required"
                            (J.Array
                               (List.filter
                                  (fun e -> e <> J.String field)
                                  entries))
                            v )
                    | _ -> (k, v)
                  else (k, v))
                definitions)
            definitions
            [ ("Thread", "projectId");
              ("ThreadProjectUpdatedNotification", "projectId");
              ("ThreadSectionMoveParams", "sectionId") ]
        in
        let definitions =
          List.map
            (fun (name, definition) ->
              match definition with
              | J.Object _ ->
                  let definition =
                    if name = "ReviewDelivery" then
                      obj_set "x-enum-field-as-literal" (J.Bool false)
                        definition
                    else definition
                  in
                  let definition =
                    if name = "CodexErrorInfo" then
                      py_normalize_open_ended_enum definition
                    else definition
                  in
                  let definition, _ =
                    py_flatten_string_enum_one_of definition
                  in
                  (name, definition)
              | other -> (name, other))
            definitions
        in
        obj_set "definitions" (J.Object definitions) schema
    | _ -> schema
  in
  py_annotate_schema None schema

let py_normalized_schema_bundle_text schema =
  py_json_dumps_sorted (py_normalized_schema_bundle schema) ^ "\n"

(* datamodel-code-generator invocation (generate_v2_all):
   flags verbatim; format_output=false writes a temp
   pyproject with formatters=[] and runs in the temp dir,
   otherwise --formatters ruff-format in sdk_root. *)
let py_datamodel_codegen_args ~input ~output ~format_output =
  [ "--input"; input; "--input-file-type"; "jsonschema";
    "--output"; output; "--output-model-type";
    "pydantic_v2.BaseModel"; "--target-python-version"; "3.10";
    "--use-standard-collections"; "--use-tuple-for-fixed-items";
    "--enum-field-as-literal"; "one"; "--field-constraints";
    "--field-extra-keys-without-x-prefix"; "x-title";
    "--use-default-kwarg"; "--snake-case-field";
    "--allow-population-by-field-name"; "--use-title-as-name";
    "--use-annotated"; "--use-union-operator";
    "--disable-timestamp" ]
  @ if format_output then [ "--formatters"; "ruff-format" ] else []

let py_generate_v2_all_post_passes =
  [ "_preserve_inline_media_class_names";
    "_add_legacy_image_generation_thread_item_alias";
    "_preserve_open_enum(CodexErrorInfoValue, allow_empty=True)";
    "_preserve_open_enum(DaybreakAvailability)";
    "_preserve_reasoning_effort_enum";
    "_preserve_thread_source_enum"; "_preserve_open_enum(PlanType)";
    "_normalize_generated_timestamps";
    "_add_answer_display_fallback" ]

(* Post-passes over generated text. Each requires a unique
   class header; failure wording verbatim. *)
let count_occurrences s sub =
  let rec go i acc =
    match find_sub_from s sub i with
    | None -> acc
    | Some j -> go (j + String.length sub) (acc + 1)
  in
  go 0 0

let replace_first s from into =
  match find_sub_from s from 0 with
  | None -> s
  | Some i ->
      String.sub s 0 i ^ into
      ^ String.sub s (i + String.length from)
          (String.length s - i - String.length from)

let word_boundary_replace s from into =
  (* re.sub(rf"\b{from}\b", into): identifier-boundary
     replacement, all occurrences *)
  let buf = Buffer.create (String.length s) in
  let rec go i =
    match find_sub_from s from i with
    | None -> Buffer.add_substring buf s i (String.length s - i)
    | Some j ->
        let before_ok =
          j = 0 || not (is_ident_char s.[j - 1])
        in
        let after = j + String.length from in
        let after_ok =
          after >= String.length s || not (is_ident_char s.[after])
        in
        if before_ok && after_ok then begin
          Buffer.add_substring buf s i (j - i);
          Buffer.add_string buf into;
          go after
        end
        else begin
          Buffer.add_substring buf s i (j + 1 - i);
          go (j + 1)
        end
  in
  go 0;
  Buffer.contents buf

let py_preserve_inline_media_class_names source =
  let stable_names =
    [ ("UrlUserInput", "ImageUserInput");
      ("ImageUrlContentItem", "InputImageContentItem");
      ( "ImageUrlFunctionCallOutputContentItem",
        "InputImageFunctionCallOutputContentItem" );
      ("UrlUserInput1", "AudioUserInput");
      ("AudioUrlContentItem", "InputAudioContentItem");
      ( "AudioUrlFunctionCallOutputContentItem",
        "InputAudioFunctionCallOutputContentItem" ) ]
  in
  List.fold_left
    (fun source (generated_name, stable_name) ->
      if count_occurrences source ("class " ^ generated_name ^ "(") <> 1
      then
        raise
          (Schema_generation_panic
             ("Generated SDK is missing a unique " ^ generated_name
              ^ " class"));
      if
        count_occurrences
          (word_boundary_replace source stable_name "\x00")
          "\x00"
        > 0
      then
        raise
          (Schema_generation_panic
             ("Generated SDK already defines " ^ stable_name));
      word_boundary_replace source generated_name stable_name)
    source stable_names

let py_class_span source header =
  match find_sub_from source header 0 with
  | None -> None
  | Some start ->
      let class_end =
        match find_sub_from source "\n\nclass " start with
        | Some i -> i
        | None -> String.length source
      in
      Some (start, class_end)

let py_add_legacy_image_generation_alias source =
  match py_class_span source "class ResultThreadItem(BaseModel):" with
  | None ->
      raise
        (Schema_generation_panic
           "Generated SDK is missing ResultThreadItem")
  | Some (_, class_end) ->
      if
        count_occurrences
          (word_boundary_replace source "ImageGenerationThreadItem"
             "\x00")
          "\x00"
        > 0
      then
        raise
          (Schema_generation_panic
             "Generated SDK already defines ImageGenerationThreadItem");
      String.sub source 0 class_end
      ^ "\n\nImageGenerationThreadItem = ResultThreadItem\n"
      ^ String.sub source class_end (String.length source - class_end)

let py_open_enum_missing name allow_empty =
  let invalid =
    if allow_empty then "not isinstance(value, str)"
    else "not isinstance(value, str) or not value"
  in
  Printf.sprintf
    "\n\n    @classmethod\n    def _missing_(cls, value: object) -> \
     %s | None:\n        if %s:\n            return None\n        \
     member = str.__new__(cls, value)\n        member._name_ = \
     value\n        member._value_ = value\n        return member\n"
    name invalid

let py_preserve_open_enum source name allow_empty =
  let header = "class " ^ name ^ "(Enum):" in
  match py_class_span source header with
  | None ->
      raise
        (Schema_generation_panic ("Generated SDK is missing " ^ name))
  | Some (start, class_end) ->
      let class_source =
        String.sub source start (class_end - start)
      in
      let class_source =
        replace_first class_source header
          ("class " ^ name ^ "(str, Enum):")
      in
      let class_source = trim_end_chars [ ' '; '\t'; '\n'; '\r' ]
                           class_source in
      String.sub source 0 start ^ class_source
      ^ py_open_enum_missing name allow_empty
      ^ String.sub source class_end (String.length source - class_end)

let py_preserve_reasoning_effort_enum source =
  let header = "class ReasoningEffort(RootModel[str]):" in
  match py_class_span source header with
  | None ->
      raise
        (Schema_generation_panic
           "Generated SDK is missing the open ReasoningEffort model")
  | Some (start, class_end) ->
      let class_source = String.sub source start (class_end - start) in
      if not (contains_sub class_source "min_length=1") then
        raise
          (Schema_generation_panic
             "Generated ReasoningEffort did not preserve the \
              non-empty constraint");
      let open_enum =
        "class ReasoningEffort(str, Enum):\n    none = \"none\"\n    \
         minimal = \"minimal\"\n    low = \"low\"\n    medium = \
         \"medium\"\n    high = \"high\"\n    xhigh = \"xhigh\"\n    \
         max = \"max\"\n    ultra = \"ultra\"\n"
        ^ py_open_enum_missing "ReasoningEffort" false
      in
      String.sub source 0 start ^ open_enum
      ^ String.sub source class_end (String.length source - class_end)

let py_preserve_thread_source_enum source =
  let header = "class ThreadSource(RootModel[str]):" in
  match py_class_span source header with
  | None ->
      raise
        (Schema_generation_panic
           "Generated SDK is missing the open ThreadSource model")
  | Some (start, class_end) ->
      let open_enum =
        "class ThreadSource(str, Enum):\n    user = \"user\"\n    \
         subagent = \"subagent\"\n    memory_consolidation = \
         \"memory_consolidation\"\n"
        ^ py_open_enum_missing "ThreadSource" true
      in
      String.sub source 0 start ^ open_enum
      ^ String.sub source class_end (String.length source - class_end)

let py_add_answer_display_fallback source =
  let header = "class AgentMessageModeration(BaseModel):" in
  if count_occurrences source header <> 1 then
    raise
      (Schema_generation_panic
         "Generated SDK is missing a unique AgentMessageModeration \
          class");
  let source =
    replace_first source "from pydantic import "
      "from pydantic import ValidationError, model_validator, "
  in
  let validator =
    "\n    @model_validator(mode=\"before\")\n    @classmethod\n    \
     def _read_display(cls, data: Any) -> Any:\n        if not \
     isinstance(data, dict) or \"moderated\" not in data or \
     data.get(\"display\") is None:\n            return data\n        \
     try:\n            return {**data, \"display\": \
     AgentMessageDisplay.model_validate(data[\"display\"])}\n        \
     except ValidationError:\n            return {**data, \
     \"moderated\": True, \"display\": None}\n"
  in
  replace_first source header (header ^ "\n" ^ validator)

(* _normalize_generated_timestamps: ^#\s+timestamp:\s+.+$
   per line -> "#   timestamp: <normalized>". *)
let py_normalize_generated_timestamps content =
  split_on_char_keep_empty '\n' content
  |> List.map (fun line ->
         let is_timestamp =
           starts_with "#" line
           &&
           let rest = trim (String.sub line 1 (String.length line - 1)) in
           starts_with "timestamp:" rest
           && trim
                (String.sub rest 10 (String.length rest - 10))
              <> ""
         in
         if is_timestamp then "#   timestamp: <normalized>" else line)
  |> String.concat "\n"

(* Notification registry generation. *)
let py_notification_specs server_notifications generated_source =
  let one_of =
    match obj_get "oneOf" server_notifications with
    | Some (J.Array vs) -> vs
    | _ -> []
  in
  let specs =
    List.filter_map
      (fun variant ->
        match obj_get "properties" variant with
        | Some (J.Object props) -> (
            let methods =
              match List.assoc_opt "method" props with
              | Some m -> obj_get "enum" m
              | None -> None
            in
            match methods with
            | Some (J.Array [ J.String method_ ]) -> (
                let ref =
                  match List.assoc_opt "params" props with
                  | Some p -> obj_get_string "$ref" p
                  | None -> None
                in
                match ref with
                | Some r when starts_with "#/definitions/" r ->
                    let class_name =
                      match String.rindex_opt r '/' with
                      | Some i ->
                          String.sub r (i + 1)
                            (String.length r - i - 1)
                      | None -> r
                    in
                    if
                      contains_sub generated_source
                        ("class " ^ class_name ^ "(")
                      || contains_sub generated_source
                           (class_name ^ " =")
                    then Some (method_, class_name)
                    else None
                | _ -> None)
            | _ -> None)
        | _ -> None)
      one_of
  in
  List.sort
    (fun (a, _) (b, _) -> String.compare a b)
    specs

let py_notification_turn_id_specs server_notifications specs =
  let definitions =
    match obj_get "definitions" server_notifications with
    | Some (J.Object defs) -> defs
    | _ -> []
  in
  let direct = ref [] and nested = ref [] in
  List.iter
    (fun (_, class_name) ->
      match List.assoc_opt class_name definitions with
      | Some definition -> (
          match obj_get "properties" definition with
          | Some (J.Object props) ->
              if List.mem_assoc "turnId" props then
                direct := class_name :: !direct
              else
                (match List.assoc_opt "turn" props with
                 | Some turn
                   when obj_get_string "$ref" turn
                        = Some "#/definitions/Turn" ->
                     nested := class_name :: !nested
                 | _ -> ())
          | _ -> ())
      | None -> ())
    specs;
  (dedup_sorted !direct, dedup_sorted !nested)

let py_type_tuple_source class_names =
  match class_names with
  | [] -> "()"
  | [ single ] -> "(" ^ single ^ ",)"
  | _ ->
      "(\n"
      ^ String.concat ""
          (List.map (fun n -> "    " ^ n ^ ",\n") class_names)
      ^ ")"

let py_generate_notification_registry server_notifications
    generated_source =
  let specs =
    py_notification_specs server_notifications generated_source
  in
  let class_names =
    dedup_sorted (List.map snd specs)
  in
  if class_names = [] then
    raise
      (Schema_generation_panic
         "Schema did not contain any supported notification payloads");
  let direct, nested =
    py_notification_turn_id_specs server_notifications specs
  in
  let lines =
    [ "# Auto-generated by scripts/update_sdk_artifacts.py";
      "# DO NOT EDIT MANUALLY."; ""; "from __future__ import annotations";
      ""; "from typing import TypeAlias"; "";
      "from pydantic import BaseModel"; "" ]
    @ List.map (fun n -> "from .v2_all import " ^ n) class_names
    @ [ ""; "KnownNotificationPayload: TypeAlias = (";
        "    " ^ String.concat "\n    | " class_names; ")"; "";
        "NOTIFICATION_MODELS: dict[str, type[KnownNotificationPayload]] \
         = {" ]
    @ List.map
        (fun (method_, class_name) ->
          Printf.sprintf "    \"%s\": %s," method_ class_name)
        specs
    @ [ "}"; "";
        "DIRECT_TURN_ID_NOTIFICATION_TYPES: tuple[type[BaseModel], \
         ...] = " ^ py_type_tuple_source direct;
        "";
        "NESTED_TURN_NOTIFICATION_TYPES: tuple[type[BaseModel], ...] \
         = " ^ py_type_tuple_source nested;
        ""; ""; "def notification_turn_id(payload: BaseModel) -> str \
         | None:";
        "    \"\"\"Return the turn id carried by generated \
         notification payload metadata.\"\"\"";
        "    if isinstance(payload, \
         DIRECT_TURN_ID_NOTIFICATION_TYPES):";
        "        return payload.turn_id if \
         isinstance(payload.turn_id, str) else None";
        "    if isinstance(payload, NESTED_TURN_NOTIFICATION_TYPES):";
        "        return payload.turn.id";
        "    return None"; "" ]
  in
  String.concat "\n" lines

(* Public API field tables (generate_public_api_flat_methods
   inputs): reviewed wire fields per params model, public
   renames, annotation overrides. *)
let py_field_annotation_overrides =
  [ ("config", "JsonObject"); ("output_schema", "JsonObject");
    ("sandbox", "Sandbox"); ("sandbox_policy", "Sandbox") ]

let py_public_field_names =
  [ ("exclude_turns", "include_turns");
    ("sandbox_policy", "sandbox");
    ("service_tier_for_turn", "turn_service_tier");
    ("turn_trigger", "source") ]

let py_public_method_fields =
  [ ( "ThreadStartParams",
      [ "base_instructions"; "config"; "cwd";
        "developer_instructions"; "ephemeral"; "model";
        "model_provider"; "personality"; "sandbox"; "service_name";
        "service_tier"; "session_start_source"; "thread_source" ] );
    ( "ThreadListParams",
      [ "archived"; "cursor"; "cwd"; "limit"; "model_providers";
        "search_term"; "section_id"; "sort_direction"; "sort_key";
        "source_kinds"; "use_state_db_only" ] );
    ( "ThreadResumeParams",
      [ "base_instructions"; "config"; "cwd";
        "developer_instructions"; "exclude_turns"; "model";
        "model_provider"; "personality"; "sandbox"; "service_tier" ]
    );
    ( "ThreadForkParams",
      [ "base_instructions"; "config"; "cwd";
        "developer_instructions"; "ephemeral"; "exclude_turns";
        "model"; "model_provider"; "sandbox"; "service_tier";
        "thread_source" ] );
    ( "TurnStartParams",
      [ "cwd"; "effort"; "model"; "output_schema"; "personality";
        "sandbox_policy"; "service_tier"; "service_tier_for_turn";
        "summary"; "turn_trigger" ] ) ]

(* _camel_to_snake regex semantics: two substitutions --
   ([A-Z]+)([A-Z][a-z]) -> \1_\2, then ([a-z0-9])([A-Z]) ->
   \1_\2, lowercased. (Recorded in round 8; executable
   form here for the generator body.) *)
let py_camel_to_snake name =
  let is_upper c = c >= 'A' && c <= 'Z' in
  let is_lower c = c >= 'a' && c <= 'z' in
  let is_digit c = c >= '0' && c <= '9' in
  let pass1 =
    let buf = Buffer.create (String.length name + 4) in
    let n = String.length name in
    for i = 0 to n - 1 do
      if
        i > 0 && i + 1 < n && is_upper name.[i - 1] && is_upper name.[i]
        && is_lower name.[i + 1]
      then Buffer.add_char buf '_';
      Buffer.add_char buf name.[i]
    done;
    Buffer.contents buf
  in
  let buf = Buffer.create (String.length pass1 + 4) in
  let n = String.length pass1 in
  for i = 0 to n - 1 do
    if
      i > 0
      && (is_lower pass1.[i - 1] || is_digit pass1.[i - 1])
      && is_upper pass1.[i]
    then Buffer.add_char buf '_';
    Buffer.add_char buf (Char.lowercase_ascii pass1.[i])
  done;
  Buffer.contents buf


(* ============================================================
   5. Generated schema codec bodies

   One descriptor AST for the three generators upstream
   runs over the same Rust types:
   - schemars 0.8 JsonSchema derive -> JSON Schema docs
     (export.rs write_json_schema_with_return input);
   - ts-rs 11 TS derive -> schema/typescript/*.ts
     (export_all_to, one file per named type, imports for
     referenced named types);
   - datamodel-code-generator (pydantic_v2.BaseModel) over
     the flat bundle -> v2_all.py classes.
   Plus the serde codec body each generated type carries:
   decode/encode over the descriptor with rename/default/
   skip/deny-unknown rules. This is the interpreter form
   of the per-type bodies; round 8-12 transcribed the
   generated outputs and validation semantics. *)

type rust_type =
  | RT_unit
  | RT_bool
  | RT_string
  | RT_char
  | RT_i8
  | RT_i16
  | RT_i32
  | RT_i64
  | RT_u8
  | RT_u16
  | RT_u32
  | RT_u64
  | RT_usize
  | RT_isize
  | RT_f32
  | RT_f64
  | RT_value (* serde_json::Value *)
  | RT_number (* serde_json::Number *)
  | RT_option of rust_type
  | RT_vec of rust_type
  | RT_array of rust_type * int
  | RT_tuple of rust_type list
  | RT_map of rust_type * rust_type (* key, value *)
  | RT_named of string
  | RT_box of rust_type

type field_descriptor = {
  fd_rust_name : string;
  fd_wire_name : string;
  fd_type : rust_type;
  fd_optional_ts : bool; (* #[ts(optional)] *)
  fd_optional_nullable_ts : bool; (* #[ts(optional = nullable)] *)
  fd_has_default : bool; (* serde(default) *)
  fd_skip_serializing_if_none : bool;
  fd_flatten : bool;
  fd_doc : string option;
}

type variant_descriptor = {
  vd_rust_name : string;
  vd_wire_name : string;
  vd_fields : field_descriptor list; (* named *)
  vd_tuple : rust_type list; (* unnamed; [] with no fields = unit *)
  vd_doc : string option;
}

type enum_tagging =
  | Tag_external
  | Tag_internal of string
  | Tag_adjacent of string * string
  | Tag_untagged

type type_descriptor =
  | TD_struct of {
      td_name : string;
      td_fields : field_descriptor list;
      td_deny_unknown : bool;
      td_transparent : rust_type option;
      td_doc : string option;
    }
  | TD_enum of {
      td_name : string;
      td_variants : variant_descriptor list;
      td_tagging : enum_tagging;
      td_doc : string option;
    }
  | TD_alias of { td_name : string; td_target : rust_type }

let descriptor_name = function
  | TD_struct { td_name; _ } -> td_name
  | TD_enum { td_name; _ } -> td_name
  | TD_alias { td_name; _ } -> td_name

let rec named_refs_of_type acc = function
  | RT_named name -> if List.mem name acc then acc else name :: acc
  | RT_option t | RT_vec t | RT_box t | RT_array (t, _) ->
      named_refs_of_type acc t
  | RT_tuple ts -> List.fold_left named_refs_of_type acc ts
  | RT_map (k, v) -> named_refs_of_type (named_refs_of_type acc k) v
  | _ -> acc

let named_refs_of_descriptor descriptor =
  let of_fields fields =
    List.fold_left
      (fun acc f -> named_refs_of_type acc f.fd_type)
      [] fields
  in
  match descriptor with
  | TD_struct { td_fields; td_transparent; _ } ->
      let acc = of_fields td_fields in
      (match td_transparent with
       | Some t -> named_refs_of_type acc t
       | None -> acc)
  | TD_enum { td_variants; _ } ->
      List.fold_left
        (fun acc v ->
          let acc =
            List.fold_left
              (fun acc f -> named_refs_of_type acc f.fd_type)
              acc v.vd_fields
          in
          List.fold_left named_refs_of_type acc v.vd_tuple)
        [] td_variants
  | TD_alias { td_target; _ } -> named_refs_of_type [] td_target

(* ---- schemars JSON Schema rendering ----

   schemars 0.8 shapes (as seen in the 335 embedded docs):
   - struct: {title, type:"object", required:[...] (omitted
     when empty), properties:{...}}; deny_unknown_fields
     adds additionalProperties:false; Option fields are not
     required and their schema is anyOf [inner, {type:null}]
     unless skip_serializing_if/default makes them simply
     optional with the inner schema (schemars marks
     Option<T> required=false and schema anyOf-null;
     with serde(default) the null branch stays -- the
     embedded docs are the evidence, round 9 census).
   - integers: {type:"integer", format:"int64"|"uint32"|...,
     minimum:0 for unsigned}; f32/f64 {type:"number",
     format:"float"|"double"}; bool/string/char as usual
     (char: type string, minLength/maxLength 1 in schemars
     0.8 -- absent from the census, so codex has no char
     fields; recorded here as generator semantics).
   - Vec<T>: {type:"array", items:T}; [T;N]: items + minItems
     = maxItems = N; tuple: items array form; map:
     {type:"object", additionalProperties:V} (string keys;
     other keys stringify); Value: {} (true schema as empty
     object); Number: {type:"number"}; unit: {type:"null"};
     named: {$ref:"#\/definitions\/Name"}.
   - unit-only enum: {title, type:"string", enum:[...]};
     externally tagged: oneOf of {type:"object", required:
     [variant], properties:{variant: payload},
     additionalProperties:false} with unit variants as
     plain strings in a sibling enum branch shape schemars
     emits as {type:"string", enum:[unit...]} merged into
     oneOf; internally tagged: oneOf of object schemas with
     tag const enum [wire]; adjacently tagged: tag+content;
     untagged: oneOf of payload schemas.
   - doc comments become "description" (first line joined
     paragraphs as schemars does: lines joined with \n,
     blank line between paragraphs). *)

let schemars_format = function
  | RT_i8 -> Some ("integer", "int8", None)
  | RT_i16 -> Some ("integer", "int16", None)
  | RT_i32 -> Some ("integer", "int32", None)
  | RT_i64 -> Some ("integer", "int64", None)
  | RT_isize -> Some ("integer", "int64", None)
  | RT_u8 -> Some ("integer", "uint8", Some 0)
  | RT_u16 -> Some ("integer", "uint16", Some 0)
  | RT_u32 -> Some ("integer", "uint32", Some 0)
  | RT_u64 -> Some ("integer", "uint64", Some 0)
  | RT_usize -> Some ("integer", "uint", Some 0)
  | RT_f32 -> Some ("number", "float", None)
  | RT_f64 -> Some ("number", "double", None)
  | _ -> None

let rec schemars_schema_of_type = function
  | RT_unit -> J.Object [ ("type", J.String "null") ]
  | RT_bool -> J.Object [ ("type", J.String "boolean") ]
  | RT_string -> J.Object [ ("type", J.String "string") ]
  | RT_char ->
      J.Object
        [ ("type", J.String "string");
          ("minLength", J.Number "1"); ("maxLength", J.Number "1") ]
  | RT_value -> J.Object []
  | RT_number -> J.Object [ ("type", J.String "number") ]
  | RT_named name ->
      J.Object [ ("$ref", J.String ("#/definitions/" ^ name)) ]
  | RT_box t -> schemars_schema_of_type t
  | RT_option t ->
      J.Object
        [ ( "anyOf",
            J.Array
              [ schemars_schema_of_type t;
                J.Object [ ("type", J.String "null") ] ] ) ]
  | RT_vec t ->
      J.Object
        [ ("type", J.String "array");
          ("items", schemars_schema_of_type t) ]
  | RT_array (t, n) ->
      J.Object
        [ ("type", J.String "array");
          ("items", schemars_schema_of_type t);
          ("minItems", J.Number (string_of_int n));
          ("maxItems", J.Number (string_of_int n)) ]
  | RT_tuple ts ->
      J.Object
        [ ("type", J.String "array");
          ( "items",
            J.Array (List.map schemars_schema_of_type ts) );
          ("minItems", J.Number (string_of_int (List.length ts)));
          ("maxItems", J.Number (string_of_int (List.length ts))) ]
  | RT_map (_, v) ->
      J.Object
        [ ("type", J.String "object");
          ("additionalProperties", schemars_schema_of_type v) ]
  | ( RT_i8 | RT_i16 | RT_i32 | RT_i64 | RT_u8 | RT_u16 | RT_u32
    | RT_u64 | RT_usize | RT_isize | RT_f32 | RT_f64 ) as t -> (
      match schemars_format t with
      | Some (type_, format, minimum) ->
          let fields =
            [ ("type", J.String type_); ("format", J.String format) ]
          in
          let fields =
            match minimum with
            | Some m ->
                fields @ [ ("minimum", J.Number (string_of_int m)) ]
            | None -> fields
          in
          J.Object fields
      | None -> J.Object [])

let schemars_object_schema ~title ~deny_unknown fields =
  let required =
    List.filter_map
      (fun f ->
        match f.fd_type with
        | RT_option _ -> None
        | _ -> if f.fd_has_default then None else Some f.fd_wire_name)
      fields
  in
  let properties =
    List.map
      (fun f ->
        let schema = schemars_schema_of_type f.fd_type in
        let schema =
          match f.fd_doc with
          | Some doc ->
              obj_set "description" (J.String doc) schema
          | None -> schema
        in
        (f.fd_wire_name, schema))
      fields
  in
  let obj =
    J.Object
      ([ ("title", J.String title); ("type", J.String "object") ]
       @ (if required = [] then []
          else
            [ ( "required",
                J.Array (List.map (fun r -> J.String r) required) ) ])
       @ [ ("properties", J.Object properties) ]
       @ if deny_unknown then
           [ ("additionalProperties", J.Bool false) ]
         else [])
  in
  obj

let schemars_schema_of_descriptor descriptor =
  match descriptor with
  | TD_alias { td_name; td_target } ->
      obj_set "title" (J.String td_name)
        (schemars_schema_of_type td_target)
  | TD_struct { td_name; td_fields; td_deny_unknown;
                td_transparent; td_doc } -> (
      match td_transparent with
      | Some t ->
          obj_set "title" (J.String td_name)
            (schemars_schema_of_type t)
      | None ->
          let schema =
            schemars_object_schema ~title:td_name
              ~deny_unknown:td_deny_unknown td_fields
          in
          (match td_doc with
           | Some doc ->
               obj_set "description" (J.String doc) schema
           | None -> schema))
  | TD_enum { td_name; td_variants; td_tagging; td_doc } ->
      let unit_variants =
        List.filter
          (fun v -> v.vd_fields = [] && v.vd_tuple = [])
          td_variants
      in
      let schema =
        if List.length unit_variants = List.length td_variants then
          J.Object
            [ ("title", J.String td_name);
              ("type", J.String "string");
              ( "enum",
                J.Array
                  (List.map
                     (fun v -> J.String v.vd_wire_name)
                     td_variants) ) ]
        else
          let variant_schema v =
            match td_tagging with
            | Tag_untagged ->
                if v.vd_fields <> [] then
                  schemars_object_schema ~title:v.vd_rust_name
                    ~deny_unknown:false v.vd_fields
                  |> obj_remove "title"
                else
                  (match v.vd_tuple with
                   | [ t ] -> schemars_schema_of_type t
                   | ts -> schemars_schema_of_type (RT_tuple ts))
            | Tag_internal tag ->
                let tag_field =
                  { fd_rust_name = tag; fd_wire_name = tag;
                    fd_type = RT_string; fd_optional_ts = false;
                    fd_optional_nullable_ts = false;
                    fd_has_default = false;
                    fd_skip_serializing_if_none = false;
                    fd_flatten = false; fd_doc = None }
                in
                let schema =
                  schemars_object_schema ~title:v.vd_rust_name
                    ~deny_unknown:false (tag_field :: v.vd_fields)
                  |> obj_remove "title"
                in
                (match obj_get "properties" schema with
                 | Some (J.Object props) ->
                     obj_set "properties"
                       (J.Object
                          (List.map
                             (fun (k, s) ->
                               if k = tag then
                                 ( k,
                                   J.Object
                                     [ ("type", J.String "string");
                                       ( "enum",
                                         J.Array
                                           [ J.String
                                               v.vd_wire_name ] ) ]
                                 )
                               else (k, s))
                             props))
                       schema
                 | _ -> schema)
            | Tag_adjacent (tag, content) ->
                let payload =
                  if v.vd_fields <> [] then
                    schemars_object_schema ~title:v.vd_rust_name
                      ~deny_unknown:false v.vd_fields
                    |> obj_remove "title"
                  else
                    match v.vd_tuple with
                    | [] -> J.Object [ ("type", J.String "null") ]
                    | [ t ] -> schemars_schema_of_type t
                    | ts -> schemars_schema_of_type (RT_tuple ts)
                in
                J.Object
                  [ ("type", J.String "object");
                    ( "required",
                      J.Array [ J.String tag; J.String content ] );
                    ( "properties",
                      J.Object
                        [ ( tag,
                            J.Object
                              [ ("type", J.String "string");
                                ( "enum",
                                  J.Array [ J.String v.vd_wire_name ]
                                ) ] );
                          (content, payload) ] ) ]
            | Tag_external ->
                if v.vd_fields = [] && v.vd_tuple = [] then
                  J.Object
                    [ ("type", J.String "string");
                      ("enum", J.Array [ J.String v.vd_wire_name ]) ]
                else
                  let payload =
                    if v.vd_fields <> [] then
                      schemars_object_schema ~title:v.vd_rust_name
                        ~deny_unknown:false v.vd_fields
                      |> obj_remove "title"
                    else
                      match v.vd_tuple with
                      | [ t ] -> schemars_schema_of_type t
                      | ts -> schemars_schema_of_type (RT_tuple ts)
                  in
                  J.Object
                    [ ("type", J.String "object");
                      ("required", J.Array [ J.String v.vd_wire_name ]);
                      ( "properties",
                        J.Object [ (v.vd_wire_name, payload) ] );
                      ("additionalProperties", J.Bool false) ]
          in
          J.Object
            [ ("title", J.String td_name);
              ("oneOf", J.Array (List.map variant_schema td_variants)) ]
      in
      (match td_doc with
       | Some doc -> obj_set "description" (J.String doc) schema
       | None -> schema)

(* schema_for!(T) document: root schema plus definitions
   for every named type reachable (transitively) from it,
   $schema draft-07 first. Definitions are the descriptors
   supplied by the registry; unknown names are left as
   dangling $refs (schemars would have generated them). *)
let schemars_document root registry =
  let rec collect acc names =
    List.fold_left
      (fun acc name ->
        if List.mem name acc then acc
        else
          match
            List.find_opt
              (fun d -> descriptor_name d = name)
              registry
          with
          | Some d ->
              collect (name :: acc) (named_refs_of_descriptor d)
          | None -> name :: acc)
      acc names
  in
  let root_name = descriptor_name root in
  let def_names =
    collect [] (named_refs_of_descriptor root)
    |> List.filter (fun n -> n <> root_name)
  in
  let definitions =
    List.filter_map
      (fun name ->
        match
          List.find_opt (fun d -> descriptor_name d = name) registry
        with
        | Some d -> Some (name, schemars_schema_of_descriptor d)
        | None -> None)
      def_names
  in
  let root_schema = schemars_schema_of_descriptor root in
  let root_schema =
    obj_set "$schema"
      (J.String "http://json-schema.org/draft-07/schema#")
      root_schema
  in
  if definitions = [] then root_schema
  else obj_set "definitions" (J.Object definitions) root_schema

(* ---- ts-rs TypeScript rendering ----

   ts-rs 11 shapes: i64/u64/isize/usize -> bigint (codex
   overrides some to number via #[ts(type="number")], a
   per-field attribute outside this descriptor), smaller
   ints and floats -> number, char/string -> string,
   Vec<T> -> Array<T>, [T;N] -> [T, T, ...], tuple ->
   [A, B], map -> { [key in string]: V } for string keys
   (Record shape in generated files is the index-signature
   form), Option<T> -> T | null, unit -> null, Value ->
   JsonValue. Struct: export type X = { a: T, b?: U };
   fields comma-separated, trailing comma before } in
   prettier output (generator emits ", " joins pre-format).
   Optional: #[ts(optional)] field?: T (Option unwrapped),
   #[ts(optional = nullable)] field?: T | null.
   Enum: unit-only -> "a" | "b"; externally tagged ->
   { "Variant": payload } | "Unit"; internally tagged ->
   { "tag": "wire", ...fields }; adjacently tagged ->
   { "tag": "wire", "content": payload }; untagged ->
   payload union. Doc comments -> /** ... */ above the
   declaration/field. Imports: one `import type { X } from
   "./X";` per referenced named type (v2/ prefix handled
   by export layout), sorted by ts-rs visitation order --
   recorded here sorted, the fixture order after prettier
   is source order of first use. *)

let rec ts_type_of_rust = function
  | RT_unit -> "null"
  | RT_bool -> "boolean"
  | RT_string | RT_char -> "string"
  | RT_i8 | RT_i16 | RT_i32 | RT_u8 | RT_u16 | RT_u32 | RT_f32
  | RT_f64 ->
      "number"
  | RT_i64 | RT_u64 | RT_isize | RT_usize -> "bigint"
  | RT_value -> "JsonValue"
  | RT_number -> "number"
  | RT_named name -> name
  | RT_box t -> ts_type_of_rust t
  | RT_option t -> ts_type_of_rust t ^ " | null"
  | RT_vec t -> "Array<" ^ ts_type_of_rust t ^ ">"
  | RT_array (t, n) ->
      "[" ^ String.concat ", " (List.init n (fun _ -> ts_type_of_rust t))
      ^ "]"
  | RT_tuple ts ->
      "[" ^ String.concat ", " (List.map ts_type_of_rust ts) ^ "]"
  | RT_map (_, v) -> "{ [key in string]: " ^ ts_type_of_rust v ^ " }"

let ts_field_render f =
  let optional = f.fd_optional_ts || f.fd_optional_nullable_ts in
  let type_text =
    if f.fd_optional_nullable_ts then ts_type_of_rust f.fd_type
    else if f.fd_optional_ts then
      match f.fd_type with
      | RT_option t -> ts_type_of_rust t
      | t -> ts_type_of_rust t
    else ts_type_of_rust f.fd_type
  in
  let doc =
    match f.fd_doc with
    | Some d -> "/** " ^ d ^ " */ "
    | None -> ""
  in
  doc ^ f.fd_wire_name ^ (if optional then "?" else "") ^ ": "
  ^ type_text

let ts_object_render fields =
  "{ " ^ String.concat ", " (List.map ts_field_render fields) ^ " }"

let ts_declaration descriptor =
  let name = descriptor_name descriptor in
  let body =
    match descriptor with
    | TD_alias { td_target; _ } -> ts_type_of_rust td_target
    | TD_struct { td_fields; td_transparent; _ } -> (
        match td_transparent with
        | Some t -> ts_type_of_rust t
        | None -> ts_object_render td_fields)
    | TD_enum { td_variants; td_tagging; _ } ->
        let variant_render v =
          match td_tagging with
          | Tag_untagged ->
              if v.vd_fields <> [] then ts_object_render v.vd_fields
              else
                (match v.vd_tuple with
                 | [] -> "null"
                 | [ t ] -> ts_type_of_rust t
                 | ts -> ts_type_of_rust (RT_tuple ts))
          | Tag_internal tag ->
              let tag_field =
                { fd_rust_name = tag; fd_wire_name = tag;
                  fd_type = RT_string; fd_optional_ts = false;
                  fd_optional_nullable_ts = false;
                  fd_has_default = false;
                  fd_skip_serializing_if_none = false;
                  fd_flatten = false; fd_doc = None }
              in
              let fields = tag_field :: v.vd_fields in
              "{ "
              ^ String.concat ", "
                  (List.map
                     (fun f ->
                       if f.fd_wire_name = tag then
                         "\"" ^ tag ^ "\": \"" ^ v.vd_wire_name ^ "\""
                       else ts_field_render f)
                     fields)
              ^ " }"
          | Tag_adjacent (tag, content) ->
              let payload =
                if v.vd_fields <> [] then ts_object_render v.vd_fields
                else
                  match v.vd_tuple with
                  | [] -> "null"
                  | [ t ] -> ts_type_of_rust t
                  | ts -> ts_type_of_rust (RT_tuple ts)
              in
              Printf.sprintf "{ \"%s\": \"%s\", \"%s\": %s }" tag
                v.vd_wire_name content payload
          | Tag_external ->
              if v.vd_fields = [] && v.vd_tuple = [] then
                "\"" ^ v.vd_wire_name ^ "\""
              else
                let payload =
                  if v.vd_fields <> [] then
                    ts_object_render v.vd_fields
                  else
                    match v.vd_tuple with
                    | [ t ] -> ts_type_of_rust t
                    | ts -> ts_type_of_rust (RT_tuple ts)
                in
                Printf.sprintf "{ \"%s\": %s }" v.vd_wire_name payload
        in
        String.concat " | " (List.map variant_render td_variants)
  in
  "export type " ^ name ^ " = " ^ body ^ ";\n"

let ts_file_render ~import_prefix descriptor =
  let imports =
    named_refs_of_descriptor descriptor
    |> List.filter (fun n -> n <> descriptor_name descriptor)
    |> dedup_sorted
    |> List.map (fun n ->
           Printf.sprintf "import type { %s } from \"%s%s\";\n" n
             import_prefix n)
  in
  String.concat "" imports
  ^ (if imports = [] then "" else "\n")
  ^ ts_declaration descriptor

(* ---- datamodel-codegen Python rendering ----

   pydantic_v2.BaseModel output shape with the codex flags:
   snake-case fields, populate_by_name, Field(alias=...,
   title=...) when wire != snake or title present, defaults
   for optional fields (None) and schema defaults,
   Annotated[...] for constraints (ge= from minimum),
   list[T]/dict[str, T], T | None unions, Literal["x"] for
   single-enum discriminator fields (--enum-field-as-literal
   one), Enum classes for string enums (member name =
   sanitized value), RootModel[T] for alias/union roots,
   model_config = ConfigDict(populate_by_name=True) on
   models with aliased fields, extra="forbid" when
   additionalProperties:false. *)

let py_sanitize_member value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      if is_ident_char c then Buffer.add_char buf c
      else Buffer.add_char buf '_')
    value;
  let s = Buffer.contents buf in
  if s = "" || (s.[0] >= '0' && s.[0] <= '9') then "_" ^ s else s

let rec py_type_of_rust = function
  | RT_unit -> "None"
  | RT_bool -> "bool"
  | RT_string | RT_char -> "str"
  | RT_i8 | RT_i16 | RT_i32 | RT_i64 | RT_u8 | RT_u16 | RT_u32
  | RT_u64 | RT_usize | RT_isize ->
      "int"
  | RT_f32 | RT_f64 | RT_number -> "float"
  | RT_value -> "Any"
  | RT_named name -> name
  | RT_box t -> py_type_of_rust t
  | RT_option t -> py_type_of_rust t ^ " | None"
  | RT_vec t -> "list[" ^ py_type_of_rust t ^ "]"
  | RT_array (t, _) -> "list[" ^ py_type_of_rust t ^ "]"
  | RT_tuple ts ->
      "tuple[" ^ String.concat ", " (List.map py_type_of_rust ts) ^ "]"
  | RT_map (_, v) -> "dict[str, " ^ py_type_of_rust v ^ "]"

let py_field_render f =
  let py_name = py_camel_to_snake f.fd_wire_name in
  let type_text = py_type_of_rust f.fd_type in
  let is_option =
    match f.fd_type with RT_option _ -> true | _ -> false
  in
  let alias_args =
    (if py_name <> f.fd_wire_name then
       [ "alias=\"" ^ f.fd_wire_name ^ "\"" ]
     else [])
    @ [ "title=\"" ^ py_to_pascal_case f.fd_wire_name ^ "\"" ]
  in
  if is_option || f.fd_has_default then
    Printf.sprintf "    %s: %s = Field(default=None, %s)" py_name
      type_text (String.concat ", " alias_args)
  else if py_name <> f.fd_wire_name then
    Printf.sprintf "    %s: %s = Field(..., %s)" py_name type_text
      (String.concat ", " alias_args)
  else Printf.sprintf "    %s: %s" py_name type_text

let py_class_render descriptor =
  let name = descriptor_name descriptor in
  match descriptor with
  | TD_alias { td_target; _ } ->
      Printf.sprintf "class %s(RootModel[%s]):\n    root: %s\n" name
        (py_type_of_rust td_target) (py_type_of_rust td_target)
  | TD_struct { td_fields; td_deny_unknown; td_transparent; _ } -> (
      match td_transparent with
      | Some t ->
          Printf.sprintf "class %s(RootModel[%s]):\n    root: %s\n"
            name (py_type_of_rust t) (py_type_of_rust t)
      | None ->
          let has_alias =
            List.exists
              (fun f -> py_camel_to_snake f.fd_wire_name <> f.fd_wire_name)
              td_fields
          in
          let config =
            if has_alias || td_deny_unknown then
              "    model_config = ConfigDict("
              ^ String.concat ", "
                  ((if has_alias then [ "populate_by_name=True" ]
                    else [])
                   @ if td_deny_unknown then [ "extra=\"forbid\"" ]
                     else [])
              ^ ")\n"
            else ""
          in
          "class " ^ name ^ "(BaseModel):\n" ^ config
          ^ String.concat "\n" (List.map py_field_render td_fields)
          ^ "\n")
  | TD_enum { td_variants; td_tagging; _ } ->
      let all_unit =
        List.for_all
          (fun v -> v.vd_fields = [] && v.vd_tuple = [])
          td_variants
      in
      if all_unit then
        "class " ^ name ^ "(Enum):\n"
        ^ String.concat "\n"
            (List.map
               (fun v ->
                 Printf.sprintf "    %s = \"%s\""
                   (py_sanitize_member v.vd_wire_name) v.vd_wire_name)
               td_variants)
        ^ "\n"
      else
        (* union of variant models: RootModel over the branch
           class names the annotate pass assigned *)
        let branch_names =
          List.map
            (fun v ->
              match
                py_variant_definition_name name
                  (J.Object
                     [ ( "properties",
                         J.Object
                           [ ( (match td_tagging with
                                | Tag_internal tag -> tag
                                | Tag_adjacent (tag, _) -> tag
                                | _ -> "type"),
                               J.Object
                                 [ ( "enum",
                                     J.Array
                                       [ J.String v.vd_wire_name ] )
                                 ] ) ] ) ])
              with
              | Some n -> n
              | None -> py_to_pascal_case v.vd_wire_name ^ name)
            td_variants
        in
        Printf.sprintf "class %s(RootModel[%s]):\n    root: %s\n" name
          (String.concat " | " branch_names)
          (String.concat " | " branch_names)

(* ---- serde codec body over descriptors ----

   Decode: struct fields by wire name (alias = rust name
   accepted only with populate_by_name on the Python side;
   serde accepts rename only), missing Option/default
   fields fill None/default, unknown fields error under
   deny_unknown ("unknown field `x`, expected ..."),
   duplicate field error, missing required error wording
   from serde derive. Encode: declaration order,
   skip_serializing_if none drops the key, flatten merges.
   Enum tagging shapes as in the renderers. Scalar checks
   are range-exact on source text for integers. *)

let serde_missing_field name = "missing field `" ^ name ^ "`"

let serde_unknown_field name expected =
  "unknown field `" ^ name ^ "`, expected "
  ^ (match expected with
     | [ single ] -> "`" ^ single ^ "`"
     | _ ->
         "one of "
         ^ String.concat ", "
             (List.map (fun e -> "`" ^ e ^ "`") expected))

let serde_duplicate_field name = "duplicate field `" ^ name ^ "`"

let int_in_range type_ text =
  (* exact range check on integer source text *)
  let bounds =
    match type_ with
    | RT_i8 -> Some ("-128", "127")
    | RT_i16 -> Some ("-32768", "32767")
    | RT_i32 -> Some ("-2147483648", "2147483647")
    | RT_i64 | RT_isize ->
        Some ("-9223372036854775808", "9223372036854775807")
    | RT_u8 -> Some ("0", "255")
    | RT_u16 -> Some ("0", "65535")
    | RT_u32 -> Some ("0", "4294967295")
    | RT_u64 | RT_usize -> Some ("0", "18446744073709551615")
    | _ -> None
  in
  match bounds with
  | None -> true
  | Some (lo, hi) -> (
      match
        ( R12.parse_exact_number text, R12.parse_exact_number lo,
          R12.parse_exact_number hi )
      with
      | Some v, Some lo_v, Some hi_v ->
          R12.exact_number_compare v lo_v >= 0
          && R12.exact_number_compare v hi_v <= 0
          && R12.exact_number_is_integer v
      | _ -> false)

let rec codec_decode_type registry type_ value =
  match (type_, value) with
  | RT_unit, J.Null -> Ok J.Null
  | RT_bool, J.Bool _ -> Ok value
  | RT_string, J.String _ -> Ok value
  | RT_char, J.String s ->
      if Array.length (Sem.utf8_decode s) = 1 then Ok value
      else Error "expected a character"
  | RT_value, _ -> Ok value
  | RT_number, J.Number _ -> Ok value
  | RT_box t, _ -> codec_decode_type registry t value
  | RT_option _, J.Null -> Ok J.Null
  | RT_option t, _ -> codec_decode_type registry t value
  | RT_vec t, J.Array xs ->
      let rec go acc = function
        | [] -> Ok (J.Array (List.rev acc))
        | x :: rest -> (
            match codec_decode_type registry t x with
            | Ok v -> go (v :: acc) rest
            | Error e -> Error e)
      in
      go [] xs
  | RT_array (t, n), J.Array xs ->
      if List.length xs <> n then
        Error
          (Printf.sprintf "invalid length %d, expected an array of \
                           length %d"
             (List.length xs) n)
      else codec_decode_type registry (RT_vec t) value
  | RT_tuple ts, J.Array xs ->
      if List.length xs <> List.length ts then
        Error
          (Printf.sprintf "invalid length %d, expected a tuple of \
                           length %d"
             (List.length xs) (List.length ts))
      else
        let rec go acc = function
          | [], [] -> Ok (J.Array (List.rev acc))
          | t :: ts', x :: xs' -> (
              match codec_decode_type registry t x with
              | Ok v -> go (v :: acc) (ts', xs')
              | Error e -> Error e)
          | _ -> Error "tuple length mismatch"
        in
        go [] (ts, xs)
  | RT_map (_, v_type), J.Object fs ->
      let rec go acc = function
        | [] -> Ok (J.Object (List.rev acc))
        | (k, v) :: rest -> (
            match codec_decode_type registry v_type v with
            | Ok decoded -> go ((k, decoded) :: acc) rest
            | Error e -> Error e)
      in
      go [] fs
  | RT_named name, _ -> (
      match
        List.find_opt (fun d -> descriptor_name d = name) registry
      with
      | Some descriptor -> codec_decode_descriptor registry descriptor value
      | None -> Ok value (* opaque named type: pass through *))
  | ( ( RT_i8 | RT_i16 | RT_i32 | RT_i64 | RT_u8 | RT_u16 | RT_u32
      | RT_u64 | RT_usize | RT_isize ) as t ),
    J.Number text ->
      if int_in_range t text then Ok value
      else Error ("number out of range: " ^ text)
  | (RT_f32 | RT_f64), J.Number _ -> Ok value
  | _, _ ->
      Error
        ("invalid type: "
         ^ (match value with
            | J.Null -> "null"
            | J.Bool b -> "boolean `" ^ string_of_bool b ^ "`"
            | J.Number n -> "number `" ^ n ^ "`"
            | J.String s -> "string \"" ^ s ^ "\""
            | J.Array _ -> "sequence"
            | J.Object _ -> "map"))

and codec_decode_fields registry fields deny_unknown value =
  match value with
  | J.Object fs ->
      let seen = ref [] in
      let duplicate = ref None in
      List.iter
        (fun (k, _) ->
          if List.mem k !seen && !duplicate = None then
            duplicate := Some k;
          seen := k :: !seen)
        fs;
      (match !duplicate with
       | Some k
         when List.exists (fun f -> f.fd_wire_name = k) fields ->
           Error (serde_duplicate_field k)
       | _ ->
           let unknown =
             if deny_unknown then
               List.find_opt
                 (fun (k, _) ->
                   not
                     (List.exists
                        (fun f -> f.fd_wire_name = k || f.fd_flatten)
                        fields))
                 fs
             else None
           in
           (match unknown with
            | Some (k, _) ->
                Error
                  (serde_unknown_field k
                     (List.map (fun f -> f.fd_wire_name) fields))
            | None ->
                let rec go acc = function
                  | [] -> Ok (J.Object (List.rev acc))
                  | f :: rest -> (
                      match List.assoc_opt f.fd_wire_name fs with
                      | Some v -> (
                          match
                            codec_decode_type registry f.fd_type v
                          with
                          | Ok decoded ->
                              go ((f.fd_wire_name, decoded) :: acc) rest
                          | Error e -> Error e)
                      | None -> (
                          match f.fd_type with
                          | RT_option _ ->
                              go ((f.fd_wire_name, J.Null) :: acc) rest
                          | _ ->
                              if f.fd_has_default then
                                go ((f.fd_wire_name, J.Null) :: acc)
                                  rest
                              else
                                Error
                                  (serde_missing_field f.fd_wire_name)))
                in
                go [] fields))
  | _ -> Error "invalid type: expected struct"

and codec_decode_descriptor registry descriptor value =
  match descriptor with
  | TD_alias { td_target; _ } ->
      codec_decode_type registry td_target value
  | TD_struct { td_fields; td_deny_unknown; td_transparent; _ } -> (
      match td_transparent with
      | Some t -> codec_decode_type registry t value
      | None ->
          codec_decode_fields registry td_fields td_deny_unknown value)
  | TD_enum { td_name; td_variants; td_tagging; _ } -> (
      let all_unit =
        List.for_all
          (fun v -> v.vd_fields = [] && v.vd_tuple = [])
          td_variants
      in
      if all_unit then
        match value with
        | J.String s
          when List.exists (fun v -> v.vd_wire_name = s) td_variants ->
            Ok value
        | J.String s ->
            Error
              (Printf.sprintf
                 "unknown variant `%s`, expected %s" s
                 (String.concat " or "
                    (List.map
                       (fun v -> "`" ^ v.vd_wire_name ^ "`")
                       td_variants)))
        | _ -> Error ("invalid type: expected enum " ^ td_name)
      else
        match td_tagging with
        | Tag_external -> (
            match value with
            | J.String s
              when List.exists
                     (fun v ->
                       v.vd_wire_name = s && v.vd_fields = []
                       && v.vd_tuple = [])
                     td_variants ->
                Ok value
            | J.Object [ (key, payload) ] -> (
                match
                  List.find_opt
                    (fun v -> v.vd_wire_name = key)
                    td_variants
                with
                | Some v ->
                    if v.vd_fields <> [] then
                      codec_decode_fields registry v.vd_fields false
                        payload
                      |> Result.map (fun decoded ->
                             J.Object [ (key, decoded) ])
                    else
                      (match v.vd_tuple with
                       | [ t ] ->
                           codec_decode_type registry t payload
                           |> Result.map (fun decoded ->
                                  J.Object [ (key, decoded) ])
                       | ts ->
                           codec_decode_type registry (RT_tuple ts)
                             payload
                           |> Result.map (fun decoded ->
                                  J.Object [ (key, decoded) ]))
                | None ->
                    Error
                      (Printf.sprintf "unknown variant `%s`" key))
            | J.Object _ ->
                Error "expected externally tagged enum with one key"
            | _ -> Error ("invalid type: expected enum " ^ td_name))
        | Tag_internal tag -> (
            match obj_get_string tag value with
            | Some wire -> (
                match
                  List.find_opt
                    (fun v -> v.vd_wire_name = wire)
                    td_variants
                with
                | Some v ->
                    codec_decode_fields registry v.vd_fields false value
                    |> Result.map (fun decoded ->
                           obj_set tag (J.String wire) decoded)
                | None ->
                    Error
                      (Printf.sprintf "unknown variant `%s`" wire))
            | None -> Error ("missing field `" ^ tag ^ "`"))
        | Tag_adjacent (tag, content) -> (
            match obj_get_string tag value with
            | Some wire -> (
                match
                  List.find_opt
                    (fun v -> v.vd_wire_name = wire)
                    td_variants
                with
                | Some v -> (
                    match obj_get content value with
                    | Some payload ->
                        if v.vd_fields <> [] then
                          codec_decode_fields registry v.vd_fields
                            false payload
                        else
                          (match v.vd_tuple with
                           | [ t ] ->
                               codec_decode_type registry t payload
                           | ts ->
                               codec_decode_type registry (RT_tuple ts)
                                 payload)
                    | None -> Error (serde_missing_field content))
                | None ->
                    Error
                      (Printf.sprintf "unknown variant `%s`" wire))
            | None -> Error ("missing field `" ^ tag ^ "`"))
        | Tag_untagged ->
            let rec try_variants = function
              | [] ->
                  Error
                    "data did not match any variant of untagged enum"
              | v :: rest ->
                  let attempt =
                    if v.vd_fields <> [] then
                      codec_decode_fields registry v.vd_fields false
                        value
                    else
                      match v.vd_tuple with
                      | [ t ] -> codec_decode_type registry t value
                      | ts ->
                          codec_decode_type registry (RT_tuple ts) value
                  in
                  (match attempt with
                   | Ok decoded -> Ok decoded
                   | Error _ -> try_variants rest)
            in
            try_variants td_variants)

(* Encode: declaration order; skip_serializing_if none
   drops Option nulls; flatten fields merge their object
   entries in place. *)
let codec_encode_fields fields value =
  match value with
  | J.Object fs ->
      let out = ref [] in
      List.iter
        (fun f ->
          match List.assoc_opt f.fd_wire_name fs with
          | Some J.Null when f.fd_skip_serializing_if_none -> ()
          | Some v ->
              if f.fd_flatten then
                (match v with
                 | J.Object inner -> out := !out @ inner
                 | _ -> out := !out @ [ (f.fd_wire_name, v) ])
              else out := !out @ [ (f.fd_wire_name, v) ]
          | None -> ())
        fields;
      J.Object !out
  | other -> other


(* ============================================================
   6. Precomputed compare deepening

   Runtime body is precomputed_exports.rs (non-test):
   load_exports (zstd decode_all + serde_json from_slice),
   write_typescript_exports / write_exports / write_export
   with validated_relative_path, generate_types/ts/json/
   internal entry points. The test-side generation body is
   section 2-3; schema_fixtures writes the archives from
   generated trees (round 10-12 plans). Here: the write
   plans as data over decoded maps, the internal
   RolloutLine schema construction, and per-map diff
   classification. NOT executed against the archives. *)

type export_set = Export_stable | Export_experimental

let export_set_of_options options =
  if options.gto_experimental_api then Export_experimental
  else Export_stable

let precomputed_archive_path = function
  | Export_stable ->
      "schema/precomputed/app-server-exports-stable.json.zst"
  | Export_experimental ->
      "schema/precomputed/app-server-exports-experimental.json.zst"

(* validated_relative_path: empty path or any non-Normal
   component (RootDir, CurDir, ParentDir, Prefix) bails
   "invalid precomputed export path: {path}". Note "a//b"
   and trailing slash normalize to Normal components in
   Rust Path, so they pass; "a/./b" fails (CurDir). *)
let validated_relative_path path =
  let components = split_on_char_keep_empty '/' path in
  let bad =
    path = ""
    || starts_with "/" path
    || List.exists
         (fun c -> c = "." || c = "..")
         components
  in
  if bad then
    Error ("invalid precomputed export path: " ^ path)
  else Ok path

type export_write = {
  ew_relative_path : string;
  ew_contents : string;
  ew_create_parent_context : string;
  ew_write_context : string;
}

let plan_write_export out_dir relative_path contents =
  match validated_relative_path relative_path with
  | Error e -> Error e
  | Ok relative_path ->
      let output_path = out_dir ^ "/" ^ relative_path in
      let parent =
        match String.rindex_opt output_path '/' with
        | Some i -> String.sub output_path 0 i
        | None -> ""
      in
      Ok
        { ew_relative_path = relative_path; ew_contents = contents;
          ew_create_parent_context =
            "Failed to create " ^ parent;
          ew_write_context = "Failed to write " ^ output_path }

(* write_typescript_exports: index.ts entries skipped when
   generate_indices=false; header stripped only when
   ensure_headers=false AND the file is not an index
   (index files always keep archived contents verbatim).
   Returns written paths in BTreeMap (sorted) order. *)
let plan_write_typescript_exports out_dir exports options =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) exports
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (relative_path, archived) :: rest ->
        let base =
          match String.rindex_opt relative_path '/' with
          | Some i ->
              String.sub relative_path (i + 1)
                (String.length relative_path - i - 1)
          | None -> relative_path
        in
        let is_index = base = "index.ts" in
        if is_index && not options.gto_generate_indices then
          go acc rest
        else
          let contents =
            if options.gto_ensure_headers || is_index then archived
            else if starts_with generated_ts_header archived then
              String.sub archived
                (String.length generated_ts_header)
                (String.length archived
                 - String.length generated_ts_header)
            else archived
          in
          (match plan_write_export out_dir relative_path contents with
           | Ok write -> go (write :: acc) rest
           | Error e -> Error e)
  in
  go [] sorted

let plan_write_exports out_dir exports =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) exports
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (path, contents) :: rest -> (
        match plan_write_export out_dir path contents with
        | Ok write -> go (write :: acc) rest
        | Error e -> Error e)
  in
  go [] sorted

(* generate_ts runtime flow: load set by experimental_api,
   write typescript, optional prettier (only when a binary
   is given and files were written; contexts "Failed to
   invoke Prettier at {path}" / "Prettier failed with
   status {status}"), then trim trailing whitespace in the
   written files (read/write errors propagate bare). *)
type generate_ts_plan = {
  gp_export_set : export_set;
  gp_writes : export_write list;
  gp_prettier_args : string list option;
  gp_trim_paths : string list;
}

let plan_generate_ts ~out_dir ~prettier ~options exports =
  match plan_write_typescript_exports out_dir exports options with
  | Error e -> Error e
  | Ok writes ->
      let prettier_args =
        if options.gto_run_prettier && prettier <> None && writes <> []
        then
          Some
            ([ Option.get prettier; "--write"; "--log-level"; "warn" ]
             @ List.map
                 (fun w -> out_dir ^ "/" ^ w.ew_relative_path)
                 writes)
        else None
      in
      Ok
        { gp_export_set = export_set_of_options options;
          gp_writes = writes; gp_prettier_args = prettier_args;
          gp_trim_paths =
            List.map (fun w -> out_dir ^ "/" ^ w.ew_relative_path)
              writes }

(* Internal RolloutLine schema construction: the single
   internal_json_schema entry. Schemars over
   RolloutLine { timestamp: String, ordinal: Option<u64>
   (default + skip_serializing_if none), #[serde(flatten)]
   item: RolloutItem } -- flatten of an internally tagged
   enum (tag "type", content "payload" in the rollout
   envelope shape) yields title/required/properties plus
   oneOf branches each pinning type/payload; ordinal is
   anyOf [uint64, null] and not required. Definitions
   carry the 13 variant payload types by name. The exact
   payload schemas belong to their owning types; this
   construction is the envelope body write_json_schema
   annotates and pretty-prints (sort_all_objects). *)
let rollout_line_schema () =
  let variant_branch variant =
    J.Object
      [ ("type", J.String "object");
        ("required", J.Array [ J.String "type"; J.String "payload" ]);
        ( "properties",
          J.Object
            [ ( "type",
                J.Object
                  [ ("type", J.String "string");
                    ( "enum",
                      J.Array
                        [ J.String
                            (py_camel_to_snake variant) ] ) ] );
              ( "payload",
                J.Object
                  [ ("$ref", J.String ("#/definitions/" ^ variant)) ]
              ) ] ) ]
  in
  let schema =
    J.Object
      [ ("$schema",
         J.String "http://json-schema.org/draft-07/schema#");
        ("title", J.String "RolloutLine");
        ("type", J.String "object");
        ("required", J.Array [ J.String "timestamp" ]);
        ( "properties",
          J.Object
            [ ("timestamp", J.Object [ ("type", J.String "string") ]);
              ( "ordinal",
                J.Object
                  [ ( "anyOf",
                      J.Array
                        [ J.Object
                            [ ("type", J.String "integer");
                              ("format", J.String "uint64");
                              ("minimum", J.Number "0") ];
                          J.Object [ ("type", J.String "null") ] ] )
                  ] ) ] );
        ( "oneOf",
          J.Array
            (List.map variant_branch LT.rollout_item_variants) ) ]
  in
  annotate_schema (Some "RolloutLine") schema

let internal_json_schema_text () =
  write_pretty_json_text (rollout_line_schema ())

(* Per-map diff classification over decoded archive vs
   collected tree, with the upstream assertion contexts:
   typescript/json maps compare exact after CRLF->LF
   (collect_export_files_recursive); fixture trees compare
   after read_file_bytes normalization. Classification
   distinguishes header-only drift, index drift, and
   content drift so a failure triages like the assert_eq!
   BTreeMap diff upstream prints. *)
type map_diff_kind =
  | Diff_identical
  | Diff_only_in_archive
  | Diff_only_in_tree
  | Diff_header_only
  | Diff_index_only
  | Diff_content of int (* first differing byte *)

type map_diff = { md_path : string; md_kind : map_diff_kind }

let classify_map_diffs archive tree =
  let paths =
    dedup_sorted (List.map fst archive @ List.map fst tree)
  in
  List.map
    (fun path ->
      let kind =
        match (List.assoc_opt path archive, List.assoc_opt path tree) with
        | Some _, None -> Diff_only_in_archive
        | None, Some _ -> Diff_only_in_tree
        | Some a, Some b ->
            let a = PP.normalize_export a in
            let b = PP.normalize_export b in
            if a = b then Diff_identical
            else if
              prepend_header_if_missing a
              = prepend_header_if_missing b
              && (starts_with generated_ts_header a
                  <> starts_with generated_ts_header b)
            then Diff_header_only
            else if file_stem path = "index" then Diff_index_only
            else Diff_content (PP.first_diff_byte a b)
        | None, None -> Diff_identical
      in
      { md_path = path; md_kind = kind })
    paths

let map_diffs_pass diffs =
  List.for_all (fun d -> d.md_kind = Diff_identical) diffs

(* Stable vs experimental expectations: stable typescript/
   json key sets equal the on-disk trees; experimental is a
   superset (experimental methods/fields retained, internal
   map empty). Superset check is key-set inclusion plus
   per-shared-key classification (contents differ where
   experimental filtering removed surface). *)
let experimental_superset_verdict ~stable_keys ~experimental_keys =
  let missing =
    List.filter
      (fun k -> not (List.mem k experimental_keys))
      stable_keys
  in
  if missing = [] then Ok ()
  else
    Error
      ("experimental archive missing stable entries: "
       ^ String.concat ", " missing)

(* ============================================================
   7. Crate goldens: export.rs tests + experimental_api tests

   Verdict functions over trees/contents; NOT executed.
   Round 12 registered precomputed/schema-fixtures/
   user-verification goldens; these are the remaining
   app-server-protocol crate tests. *)

type golden_verdict = (unit, string) result

let golden_assert cond message =
  if cond then Ok () else Error message

let golden_assert_eq_string actual expected label =
  if actual = expected then Ok ()
  else
    Error
      (Printf.sprintf "%s: left %S right %S" label actual expected)

(* generated_ts_optional_nullable_fields_only_in_params:
   the full scanner. Legacy envelopes are removed from
   ClientRequest.ts before scanning; "| undefined" anywhere
   else is an offender; "?: T | null" outside *Params (and
   the allowlisted stems / legacy field sites) is an
   offender with path:line: snippet. *)
let legacy_client_request_envelopes =
  [ "{ \"method\": \"account/usage/read\", id: RequestId, \
     params?: GetAccountTokenUsageParams | undefined, }";
    "{ \"method\": \"account/rateLimits/read\", id: RequestId, \
     params?: GetAccountRateLimitsParams | undefined, }";
    "{ \"method\": \"account/gatewayOAuth/read\", id: RequestId, \
     params?: GatewayOAuthReadParams | null | undefined, }";
    "{ \"method\": \"account/gatewayOAuth/login\", id: RequestId, \
     params?: GatewayOAuthLoginParams | null | undefined, }" ]

let optional_nullable_allow_stems =
  [ "InitializeCapabilities"; "AdditionalContextEntry";
    "CollabAgentRef"; "CollabAgentStatusEntry";
    "CollabAgentSpawnEndEvent"; "CollabAgentInteractionEndEvent";
    "CollabCloseEndEvent"; "CollabResumeBeginEvent";
    "CollabResumeEndEvent" ]

let legacy_optional_nullable_sites =
  [ ("v2/FsGetMetadataResponse.ts", "sizeBytes?");
    ("v2/SiteReceipt.ts", "schedule_suggestion?");
    ("v2/SiteReceipt.ts", "has_mcp?");
    ("v2/SitePublication.ts", "has_mcp?");
    ("v2/GetAccountTokenUsageResponse.ts", "threadUsage?");
    ("v2/ThreadUsage.ts", "nativeUsageUsdMicros?");
    ("v2/ThreadItem.ts", "startedAtMs?");
    ("v2/ThreadItem.ts", "completedAtMs?");
    ("v2/ThreadItem.ts", "pathUri?");
    ("ImageGenerationItem.ts", "savedPathUri?");
    ("v2/ThreadTurnMetadataGeneratedImage.ts", "savedPathUri?");
    ("ImageGenerationInputImage.ts", "pathUri?");
    ("v2/ThreadResumeResponse.ts", "itemsRevision?");
    ("v2/ThreadTurnsListResponse.ts", "itemsRevision?");
    ("v2/McpServerOauthLoginCompletedNotification.ts", "loginId?");
    ("v2/McpServerStatusUpdatedNotification.ts", "durationMs?");
    ("v2/FileUpdateChange.ts", "pathUri?");
    ("v2/PatchChangeKind.ts", "movePathUri?");
    ("v2/McpServerStatus.ts", "environmentId?");
    ("v2/McpServerStatus.ts", "httpUrl?");
    ("v2/ProcessExitedNotification.ts", "outputDrainTimedOut?");
    ("v2/MisalignmentErrorDetails.ts", "reviewTarget?");
    ("v2/ItemCompletedNotification.ts", "contentTokenCount?") ]

let scan_optional_nullable_offenders path contents =
  let stem = file_stem path in
  let allow =
    ends_with "Params" stem
    || List.mem stem optional_nullable_allow_stems
  in
  let offenders = ref [] in
  let search_start = ref 0 in
  let rec loop () =
    match find_sub_from contents "| null" !search_start with
    | None -> ()
    | Some abs_idx ->
        let line_start =
          match String.rindex_from_opt contents (abs_idx - 1) '\n' with
          | Some i -> i + 1
          | None -> 0
        in
        let segment_start = ref line_start in
        List.iter
          (fun sep ->
            let rec last_in_line i =
              match String.index_from_opt contents i sep with
              | Some j when j < abs_idx -> last_in_line (j + 1)
              | _ -> i
            in
            (* rfind within [line_start, abs_idx) *)
            let rec rfind j =
              if j < line_start then None
              else if contents.[j] = sep then Some j
              else rfind (j - 1)
            in
            ignore last_in_line;
            match rfind (abs_idx - 1) with
            | Some rel -> segment_start := max !segment_start (rel + 1)
            | None -> ())
          [ ','; '{'; '}' ];
        (* forward scan for the property colon *)
        let level_brace = ref 0 in
        let level_brack = ref 0 in
        let level_paren = ref 0 in
        let in_single = ref false in
        let in_double = ref false in
        let escape = ref false in
        let prop_colon = ref None in
        let i = ref !segment_start in
        while !prop_colon = None && !i < abs_idx do
          let ch = contents.[!i] in
          if !escape then escape := false
          else if ch = '\\' && (!in_single || !in_double) then
            escape := true
          else if ch = '\'' && not !in_double then
            in_single := not !in_single
          else if ch = '"' && not !in_single then
            in_double := not !in_double
          else if not (!in_single || !in_double) then
            (match ch with
             | '{' -> incr level_brace
             | '}' -> decr level_brace
             | '[' -> incr level_brack
             | ']' -> decr level_brack
             | '(' -> incr level_paren
             | ')' -> decr level_paren
             | ':'
               when !level_brace = 0 && !level_brack = 0
                    && !level_paren = 0 ->
                 prop_colon := Some !i
             | _ -> ());
          incr i
        done;
        (match !prop_colon with
         | None -> ()
         | Some colon_idx ->
             let field_prefix =
               trim
                 (String.sub contents !segment_start
                    (colon_idx - !segment_start))
             in
             let field_prefix =
               match find_sub_from field_prefix "*/" 0 with
               | Some idx ->
                   let rec last j =
                     match find_sub_from field_prefix "*/" (j + 2) with
                     | Some k -> last k
                     | None -> j
                   in
                   let idx = last idx in
                   trim
                     (String.sub field_prefix (idx + 2)
                        (String.length field_prefix - idx - 2))
               | None -> field_prefix
             in
             let skip_prefixes =
               [ "const "; "let "; "var "; "export const ";
                 "export let "; "export var " ]
             in
             if
               field_prefix <> ""
               && not
                    (List.exists
                       (fun p -> starts_with p field_prefix)
                       skip_prefixes)
               && not (contains_sub field_prefix "(")
             then begin
               let legacy =
                 List.mem (path, trim field_prefix)
                   legacy_optional_nullable_sites
                 || ((path = "v2/ThreadItem.ts"
                      || path = "v2/TurnToolOutput.ts")
                     && trim field_prefix = "kind?"
                     && starts_with "FunctionCallOutputKind | null"
                          (trim
                             (String.sub contents (colon_idx + 1)
                                (String.length contents - colon_idx
                                 - 1))))
               in
               let last_non_ws =
                 let rec go j =
                   if j < 0 then None
                   else if
                     field_prefix.[j] = ' ' || field_prefix.[j] = '\t'
                   then go (j - 1)
                   else Some field_prefix.[j]
                 in
                 go (String.length field_prefix - 1)
               in
               if last_non_ws = Some '?' && not allow && not legacy
               then begin
                 let line_number =
                   1
                   + count_occurrences
                       (String.sub contents 0 abs_idx) "\n"
                 in
                 let line_end =
                   match String.index_from_opt contents line_start '\n' with
                   | Some i -> i
                   | None -> String.length contents
                 in
                 let snippet =
                   trim
                     (String.sub contents line_start
                        (line_end - line_start))
                 in
                 offenders :=
                   Printf.sprintf "%s:%d: %s" path line_number snippet
                   :: !offenders
               end
             end);
        search_start := abs_idx + 5;
        loop ()
  in
  loop ();
  List.rev !offenders

let golden_optional_nullable_verdict tree =
  let get path =
    match List.assoc_opt path tree with
    | Some contents -> Ok contents
    | None -> Error ("missing " ^ path ^ " fixture")
  in
  let ( let* ) = Result.bind in
  let* client_request = get "ClientRequest.ts" in
  let checks =
    [ ( not (contains_sub client_request "mock/experimentalMethod"),
        "ClientRequest.ts contains mock/experimentalMethod" );
      ( not (contains_sub client_request "MockExperimentalMethodParams"),
        "ClientRequest.ts contains MockExperimentalMethodParams" ) ]
    @ List.map
        (fun envelope ->
          ( contains_sub client_request envelope,
            "ClientRequest.ts missing legacy envelope " ^ envelope ))
        legacy_client_request_envelopes
  in
  let* () =
    List.fold_left
      (fun acc (cond, msg) ->
        Result.bind acc (fun () -> golden_assert cond msg))
      (Ok ()) checks
  in
  let* account_usage = get "v2/GetAccountTokenUsageResponse.ts" in
  let* () =
    golden_assert
      (contains_sub account_usage "threadUsage?: ThreadUsage | null")
      "threadUsage optional-nullable missing"
  in
  let* mcp_login = get "v2/McpServerOauthLoginCompletedNotification.ts" in
  let* () =
    golden_assert (contains_sub mcp_login "loginId?: string | null")
      "loginId optional-nullable missing"
  in
  let* mcp_status = get "v2/McpServerStatusUpdatedNotification.ts" in
  let* () =
    golden_assert (contains_sub mcp_status "durationMs?: number | null")
      "durationMs optional-nullable missing"
  in
  let* index = get "index.ts" in
  let* () =
    golden_assert
      (not (contains_sub index "export type { EventMsg }"))
      "index.ts exports EventMsg"
  in
  let* thread_start = get "v2/ThreadStartParams.ts" in
  let* () =
    golden_assert
      (not (contains_sub thread_start "mockExperimentalField"))
      "ThreadStartParams contains mockExperimentalField"
  in
  let* () =
    List.fold_left
      (fun acc path ->
        Result.bind acc (fun () ->
            golden_assert (not (List.mem_assoc path tree))
              (path ^ " present in stable tree")))
      (Ok ())
      [ "v2/MockExperimentalMethodParams.ts";
        "v2/MockExperimentalMethodResponse.ts";
        "v2/RemoteControlClient.ts";
        "v2/RemoteControlClientsListOrder.ts" ]
  in
  let undefined_offenders = ref [] in
  let optional_offenders = ref [] in
  List.iter
    (fun (path, contents) ->
      if file_extension path = Some "ts" then begin
        let checked =
          if path = "ClientRequest.ts" then
            List.fold_left
              (fun c envelope -> replace_all c envelope "")
              contents legacy_client_request_envelopes
          else contents
        in
        if contains_sub checked "| undefined" then
          undefined_offenders := path :: !undefined_offenders;
        optional_offenders :=
          !optional_offenders
          @ scan_optional_nullable_offenders path checked
      end)
    tree;
  let* () =
    golden_assert (!undefined_offenders = [])
      (Printf.sprintf
         "Generated TypeScript still includes unions with \
          `undefined` in [%s]"
         (String.concat ", " (List.rev !undefined_offenders)))
  in
  golden_assert (!optional_offenders = [])
    (Printf.sprintf
       "Generated TypeScript has optional nullable fields outside \
        *Params types (disallowed '?: T | null'):\n[%s]"
       (String.concat ", " (dedup_sorted !optional_offenders)))

(* generate_ts_with_experimental_api_retains_experimental_
   entries: export_to_string surfaces keep the mock method,
   mock field, and experimental approval fields. *)
let golden_experimental_retained_verdict ~client_request_ts
    ~thread_start_ts ~command_approval_ts =
  let checks =
    [ contains_sub client_request_ts "mock/experimentalMethod";
      contains_sub client_request_ts "MockExperimentalMethodParams";
      contains_sub thread_start_ts "mockExperimentalField";
      contains_sub command_approval_ts "additionalPermissions" ]
  in
  golden_assert (List.for_all (fun c -> c) checks)
    "experimental entries not retained"

(* build_schema_bundle_rewrites_root_helper_refs_to_
   namespaced_defs / build_flat_v2_schema_keeps_shared_root_
   schemas_and_dependencies: verdicts over the constructed
   bundles (construction is section 3). *)
let golden_bundle_refs_verdict bundle =
  match first_ref_with_prefix bundle "#/definitions/ThreadId" with
  | Some _ ->
      Error "root helper ref not rewritten to namespaced definition"
  | None -> Ok ()

let golden_flat_v2_verdict flat_bundle =
  match obj_get "definitions" flat_bundle with
  | Some (J.Object definitions) ->
      let required_present =
        List.for_all
          (fun name -> List.mem_assoc name definitions)
          [ "ThreadStartParams"; "ThreadStartResponse";
            "ThreadStartedNotification"; "SharedHelper";
            "SharedLeaf"; "InitializeParams"; "ClientRequest";
            "ServerNotification" ]
      in
      if not required_present then
        Error "flat v2 bundle missing expected definitions"
      else if List.mem_assoc "v2" definitions then
        Error "flat v2 bundle still has v2 namespace"
      else if first_ref_with_prefix flat_bundle "#/definitions/v2/" <> None
      then Error "flat v2 bundle still references v2 namespace"
      else Ok ()
  | _ -> Error "flat v2 schema should include definitions"

(* experimental_type_fields_ts_filter_* (3 tests): interface
   shape, intersection-suffix import retention, generated
   command params shape. *)
let golden_ts_field_filter_verdict ~content ~field_names
    ~must_contain ~must_not_contain =
  let filtered =
    filter_experimental_type_fields_ts_contents content field_names
  in
  if
    List.for_all (contains_sub filtered) must_contain
    && List.for_all
         (fun s -> not (contains_sub filtered s))
         must_not_contain
  then Ok ()
  else Error ("filtered TS mismatch: " ^ filtered)

(* generate_json_filters_experimental_fields_and_methods /
   generate_json_includes_remote_control_methods_with_
   experimental_api: verdicts over generated file maps. *)
let golden_generate_json_stable_verdict files =
  let get path = List.assoc_opt path files in
  let contains path needle =
    match get path with
    | Some contents -> contains_sub contents needle
    | None -> false
  in
  let checks =
    [ not (contains "v2/ThreadStartParams.json" "mockExperimentalField");
      not (contains "ClientRequest.json" "mock/experimentalMethod");
      get "EventMsg.json" = None;
      not
        (contains "codex_app_server_protocol.schemas.json"
           "mockExperimentalField");
      not
        (contains "codex_app_server_protocol.schemas.json"
           "additionalPermissions");
      not
        (contains "codex_app_server_protocol.schemas.json"
           "MockExperimentalMethodParams");
      not
        (contains "codex_app_server_protocol.v2.schemas.json"
           "RemoteControlClient");
      not
        (contains "codex_app_server_protocol.v2.schemas.json"
           "#/definitions/v2/") ]
  in
  golden_assert (List.for_all (fun c -> c) checks)
    "stable JSON generation leaked experimental surface"

let golden_generate_json_experimental_verdict files =
  let contains path needle =
    match List.assoc_opt path files with
    | Some contents -> contains_sub contents needle
    | None -> false
  in
  let methods =
    [ "remoteControl/pairing/start"; "remoteControl/pairing/status";
      "remoteControl/client/list"; "remoteControl/client/revoke" ]
  in
  golden_assert
    (List.for_all (contains "ClientRequest.json") methods)
    "experimental JSON generation missing remoteControl methods"

let export_crate_goldens =
  [ "generated_ts_optional_nullable_fields_only_in_params";
    "generate_ts_with_experimental_api_retains_experimental_entries";
    "build_schema_bundle_rewrites_root_helper_refs_to_namespaced_defs";
    "build_flat_v2_schema_keeps_shared_root_schemas_and_dependencies";
    "experimental_type_fields_ts_filter_handles_interface_shape";
    "experimental_type_fields_ts_filter_keeps_imports_used_in_intersection_suffix";
    "experimental_type_fields_ts_filter_handles_generated_command_params_shape";
    "generate_json_filters_experimental_fields_and_methods";
    "generate_json_includes_remote_control_methods_with_experimental_api" ]

(* experimental_api derive tests (5): variant shapes,
   nested field, nested collections, nested maps, optional
   collection presence. Verdicts over the check fold. *)
let golden_experimental_derive_verdicts =
  [ ( "derive_supports_all_enum_variant_shapes",
      experimental_reason_of_checks
        [ Check_field ("enum/unit", true) ]
      = Some "enum/unit" );
    ( "derive_supports_nested_experimental_fields",
      experimental_reason_of_checks
        [ Check_nested (Some "enum/named") ]
      = Some "enum/named"
      && experimental_reason_of_checks [ Check_nested None ] = None );
    ( "derive_supports_nested_collections",
      experimental_reason_vec [ None; Some "enum/tuple" ]
      = Some "enum/tuple" );
    ( "derive_supports_nested_maps",
      experimental_reason_vec [ Some "enum/named" ]
      = Some "enum/named" );
    ( "derive_marks_optional_experimental_fields_when_some",
      experimental_presence Presence_collection
        (Some (J.Array []))
      = false
      && experimental_presence Presence_option
           (Some (J.Array []))
         = true ) ]


(* ============================================================
   8. Precision corners: serde / Ryu / ECMA / zstd

   serde_json 1.0.157 (workspace pin), ryu via serde_json
   float serialization, ECMA-262 number/string semantics
   (the TS side of the generated schema), zstd frame
   precision (RFC 8878 + libzstd encoder choices codex
   relies on through the zstd 0.13 crate). *)

(* ---- serde_json strict parser ----

   Value grammar with upstream error wording and
   line/column positions (Position::from_source: line =
   newlines before index + 1, column = index - line start,
   with the error index pointing just past the offending
   byte for peek errors and at EOF for EOF errors).
   Duplicate object keys: last wins (Map insert).
   Numbers classify into i64/u64/f64 storage: integer
   spelling within i64 (negative) or u64 (non-negative);
   overflow integers and any fraction/exponent spelling
   become f64; non-finite f64 result is "number out of
   range". -0 is i64 0. Recursion limit 128 nested
   arrays/objects ("recursion limit exceeded"). *)

type serde_error = {
  se_message : string;
  se_line : int;
  se_column : int;
}

let serde_error_display e =
  Printf.sprintf "%s at line %d column %d" e.se_message e.se_line
    e.se_column

type serde_number_class = SN_i64 | SN_u64 | SN_f64

let serde_number_class_of_text text =
  if contains_sub text "." || contains_sub text "e"
     || contains_sub text "E"
  then SN_f64
  else if starts_with "-" text then
    if int_in_range RT_i64 text then SN_i64 else SN_f64
  else if int_in_range RT_u64 text then SN_u64
  else SN_f64

let serde_parse_strict source =
  let n = String.length source in
  let pos = ref 0 in
  let error_at message index =
    let line = ref 1 in
    let line_start = ref 0 in
    for i = 0 to min index n - 1 do
      if source.[i] = '\n' then begin
        incr line;
        line_start := i + 1
      end
    done;
    let column =
      if index >= n then index - !line_start
      else index - !line_start + 1
    in
    Error { se_message = message; se_line = !line; se_column = column }
  in
  let peek () = if !pos < n then Some source.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (source.[!pos] = ' ' || source.[!pos] = '\t'
          || source.[!pos] = '\n' || source.[!pos] = '\r')
    do
      incr pos
    done
  in
  let rec parse_value depth =
    skip_ws ();
    match peek () with
    | None -> error_at "EOF while parsing a value" !pos
    | Some '{' ->
        if depth >= 128 then
          error_at "recursion limit exceeded" !pos
        else parse_object (depth + 1)
    | Some '[' ->
        if depth >= 128 then
          error_at "recursion limit exceeded" !pos
        else parse_array (depth + 1)
    | Some '"' -> (
        match parse_string () with
        | Ok s -> Ok (J.String s)
        | Error e -> Error e)
    | Some 't' -> parse_ident "true" (J.Bool true)
    | Some 'f' -> parse_ident "false" (J.Bool false)
    | Some 'n' -> parse_ident "null" J.Null
    | Some ('-' | '0' .. '9') -> parse_number ()
    | Some _ -> error_at "expected value" !pos
  and parse_ident word value =
    let len = String.length word in
    if !pos + len > n || String.sub source !pos len <> word then
      error_at "expected ident" (min n (!pos + len))
    else begin
      pos := !pos + len;
      Ok value
    end
  and parse_number () =
    let start = !pos in
    if peek () = Some '-' then incr pos;
    let digits_from () =
      let count = ref 0 in
      while
        !pos < n && source.[!pos] >= '0' && source.[!pos] <= '9'
      do
        incr pos;
        incr count
      done;
      !count
    in
    let int_ok =
      match peek () with
      | Some '0' ->
          incr pos;
          (* leading zero must stand alone *)
          (match peek () with
           | Some ('0' .. '9') -> false
           | _ -> true)
      | Some ('1' .. '9') -> digits_from () > 0
      | _ -> false
    in
    if not int_ok then error_at "invalid number" !pos
    else
      let frac_ok =
        if peek () = Some '.' then begin
          incr pos;
          digits_from () > 0
        end
        else true
      in
      if not frac_ok then error_at "invalid number" !pos
      else
        let exp_ok =
          match peek () with
          | Some ('e' | 'E') ->
              incr pos;
              (match peek () with
               | Some ('+' | '-') -> incr pos
               | _ -> ());
              digits_from () > 0
          | _ -> true
        in
        if not exp_ok then error_at "invalid number" !pos
        else
          let text = String.sub source start (!pos - start) in
          let text = if text = "-0" then "0" else text in
          (match serde_number_class_of_text text with
           | SN_f64 ->
               let f = float_of_string text in
               if Float.is_infinite f then
                 error_at "number out of range" !pos
               else Ok (J.Number text)
           | SN_i64 | SN_u64 -> Ok (J.Number text))
  and parse_string () =
    (* at opening quote *)
    incr pos;
    let buf = Buffer.create 32 in
    let hex4 () =
      if !pos + 4 > n then
        Error ("EOF while parsing a string", !pos)
      else
        let v = ref 0 in
        let ok = ref true in
        for i = 0 to 3 do
          let c = source.[!pos + i] in
          let d =
            match c with
            | '0' .. '9' -> Char.code c - Char.code '0'
            | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
            | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
            | _ ->
                ok := false;
                0
          in
          v := (!v lsl 4) lor d
        done;
        if !ok then begin
          pos := !pos + 4;
          Ok !v
        end
        else Error ("invalid escape", !pos)
    in
    let encode cp =
      (* UTF-8 encode into buf *)
      if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
      else if cp < 0x800 then begin
        Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else if cp < 0x10000 then begin
        Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
      else begin
        Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
        Buffer.add_char buf
          (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
      end
    in
    let rec loop () =
      match peek () with
      | None -> error_at "EOF while parsing a string" !pos
      | Some '"' ->
          incr pos;
          Ok (Buffer.contents buf)
      | Some '\\' -> (
          incr pos;
          match peek () with
          | None -> error_at "EOF while parsing a string" !pos
          | Some esc ->
              incr pos;
              (match esc with
               | '"' -> Buffer.add_char buf '"'; loop ()
               | '\\' -> Buffer.add_char buf '\\'; loop ()
               | '/' -> Buffer.add_char buf '/'; loop ()
               | 'b' -> Buffer.add_char buf '\b'; loop ()
               | 'f' -> Buffer.add_char buf '\012'; loop ()
               | 'n' -> Buffer.add_char buf '\n'; loop ()
               | 'r' -> Buffer.add_char buf '\r'; loop ()
               | 't' -> Buffer.add_char buf '\t'; loop ()
               | 'u' -> (
                   match hex4 () with
                   | Error (msg, at) -> error_at msg at
                   | Ok cp ->
                       if cp >= 0xD800 && cp <= 0xDBFF then
                         (* leading surrogate: \uDC00-\uDFFF must
                            follow *)
                         if
                           !pos + 1 < n && source.[!pos] = '\\'
                           && source.[!pos + 1] = 'u'
                         then begin
                           pos := !pos + 2;
                           match hex4 () with
                           | Error (msg, at) -> error_at msg at
                           | Ok lo ->
                               if lo >= 0xDC00 && lo <= 0xDFFF then begin
                                 encode
                                   (0x10000
                                    + ((cp - 0xD800) lsl 10)
                                    + (lo - 0xDC00));
                                 loop ()
                               end
                               else
                                 error_at
                                   "lone leading surrogate in hex \
                                    escape"
                                   !pos
                         end
                         else
                           error_at
                             "lone leading surrogate in hex escape"
                             !pos
                       else if cp >= 0xDC00 && cp <= 0xDFFF then
                         error_at "invalid unicode code point" !pos
                       else begin
                         encode cp;
                         loop ()
                       end)
               | _ -> error_at "invalid escape" (!pos - 1)))
      | Some c when Char.code c < 0x20 ->
          error_at
            "control character (\\u0000-\\u001F) found while parsing \
             a string"
            !pos
      | Some c ->
          Buffer.add_char buf c;
          incr pos;
          loop ()
    in
    loop ()
  and parse_array depth =
    incr pos;
    skip_ws ();
    match peek () with
    | Some ']' ->
        incr pos;
        Ok (J.Array [])
    | None -> error_at "EOF while parsing a list" !pos
    | _ ->
        let rec items acc =
          match parse_value depth with
          | Error e -> Error e
          | Ok value -> (
              skip_ws ();
              match peek () with
              | Some ',' -> (
                  incr pos;
                  skip_ws ();
                  match peek () with
                  | Some ']' -> error_at "trailing comma" !pos
                  | None -> error_at "EOF while parsing a list" !pos
                  | _ -> items (value :: acc))
              | Some ']' ->
                  incr pos;
                  Ok (J.Array (List.rev (value :: acc)))
              | None -> error_at "EOF while parsing a list" !pos
              | Some _ -> error_at "expected `,` or `]`" !pos)
        in
        items []
  and parse_object depth =
    incr pos;
    skip_ws ();
    match peek () with
    | Some '}' ->
        incr pos;
        Ok (J.Object [])
    | None -> error_at "EOF while parsing an object" !pos
    | _ ->
        let rec fields acc =
          skip_ws ();
          (match peek () with
           | Some '"' -> (
               match parse_string () with
               | Error e -> Error e
               | Ok key -> (
                   skip_ws ();
                   match peek () with
                   | Some ':' -> (
                       incr pos;
                       match parse_value depth with
                       | Error e -> Error e
                       | Ok value -> (
                           skip_ws ();
                           match peek () with
                           | Some ',' -> (
                               incr pos;
                               skip_ws ();
                               match peek () with
                               | Some '}' ->
                                   error_at "trailing comma" !pos
                               | None ->
                                   error_at
                                     "EOF while parsing an object"
                                     !pos
                               | _ -> fields ((key, value) :: acc))
                           | Some '}' ->
                               incr pos;
                               (* duplicate keys: last wins,
                                  BTreeMap position *)
                               let all =
                                 List.rev ((key, value) :: acc)
                               in
                               let dedup =
                                 List.fold_left
                                   (fun acc (k, v) ->
                                     (k, v) :: List.remove_assoc k acc)
                                   [] all
                                 |> List.rev
                               in
                               Ok (J.Object dedup)
                           | None ->
                               error_at "EOF while parsing an object"
                                 !pos
                           | Some _ ->
                               error_at "expected `,` or `}`" !pos))
                   | None ->
                       error_at "EOF while parsing an object" !pos
                   | Some _ -> error_at "expected `:`" !pos))
           | None -> error_at "EOF while parsing an object" !pos
           | Some _ -> error_at "key must be a string" !pos)
        in
        fields []
  in
  match parse_value 0 with
  | Error e -> Error e
  | Ok value -> (
      skip_ws ();
      match peek () with
      | None -> Ok value
      | Some _ -> error_at "trailing characters" !pos)

(* serde_json serializer escape table: only quote, backslash
   and control
   chars escape; \b \f \n \r \t short forms, other controls
   \u00XX lowercase hex; DEL and non-ASCII pass through. *)
let serde_escape_string s =
  let buf = Buffer.create (String.length s + 2) in
  J.escape_into buf s;
  Buffer.contents buf

(* Number accessors: as_i64 only for i64 storage (and u64
   within i64), as_u64 only non-negative integer storage,
   as_f64 always (lossy). is_i64/is_u64/is_f64 report
   storage class, not mathematical value: 1.0 is_f64. *)
let serde_number_is_i64 text =
  serde_number_class_of_text text = SN_i64
  || (serde_number_class_of_text text = SN_u64
      && int_in_range RT_i64 text)

let serde_number_is_u64 text =
  serde_number_class_of_text text = SN_u64

let serde_number_is_f64 text =
  serde_number_class_of_text text = SN_f64

(* ---- Ryu shortest float ----

   Shortest decimal that round-trips (unique digits, ties
   to even last digit -- the %.*e search below finds the
   precision; digit generation by printf rounding matches
   Ryu's correctly-rounded shortest output). Rendering
   (ryu pretty / serde_json): plain decimal when the
   scientific exponent e (value = d.ddd x 10^e) satisfies
   -4 <= e < 16, with ".0" appended to integral plain
   forms; otherwise scientific "d[.ddd]e<e>" with no plus
   sign and no leading zeros in the exponent. NaN/inf are
   not JSON numbers: serde_json writes null. *)

let shortest_digits_f64 f =
  (* returns (digits without dot, scientific exponent) *)
  let rec search prec =
    let rendered = Printf.sprintf "%.*e" prec f in
    if float_of_string rendered = f || prec >= 16 then rendered
    else search (prec + 1)
  in
  let rendered = search 0 in
  (* rendered: [-]d[.ddd]e[+-]XX *)
  let epos = String.index rendered 'e' in
  let mantissa = String.sub rendered 0 epos in
  let exponent =
    int_of_string
      (String.sub rendered (epos + 1)
         (String.length rendered - epos - 1))
  in
  let digits =
    mantissa
    |> String.to_seq
    |> Seq.filter (fun c -> c >= '0' && c <= '9')
    |> String.of_seq
  in
  let rec strip_trailing s =
    if String.length s > 1 && s.[String.length s - 1] = '0' then
      strip_trailing (String.sub s 0 (String.length s - 1))
    else s
  in
  (strip_trailing digits, exponent)

let ryu_render_digits ~negative digits exponent =
  let k = String.length digits in
  let sign = if negative then "-" else "" in
  if exponent >= -4 && exponent < 16 then
    if exponent >= k - 1 then
      (* integral: digits then zeros then .0 *)
      sign ^ digits
      ^ String.make (exponent - (k - 1)) '0'
      ^ ".0"
    else if exponent >= 0 then
      sign
      ^ String.sub digits 0 (exponent + 1)
      ^ "."
      ^ String.sub digits (exponent + 1) (k - exponent - 1)
    else
      sign ^ "0." ^ String.make (-exponent - 1) '0' ^ digits
  else
    sign
    ^ String.sub digits 0 1
    ^ (if k > 1 then "." ^ String.sub digits 1 (k - 1) else "")
    ^ "e" ^ string_of_int exponent

let ryu_format_f64 f =
  if Float.is_nan f then "NaN"
  else if f = infinity then "inf"
  else if f = neg_infinity then "-inf"
  else if f = 0.0 then if copysign 1.0 f < 0.0 then "-0.0" else "0.0"
  else
    let digits, exponent = shortest_digits_f64 (abs_float f) in
    ryu_render_digits ~negative:(f < 0.0) digits exponent

let serde_json_float f =
  if Float.is_nan f || Float.is_infinite f then "null"
  else ryu_format_f64 f

(* f32 rounding (round-to-nearest-even, 24-bit mantissa)
   simulated on f64, then shortest digits that round-trip
   through f32. *)
let round_to_f32 f =
  if f = 0.0 || Float.is_nan f || Float.is_infinite f then f
  else
    let sign = if f < 0.0 then -1.0 else 1.0 in
    let a = abs_float f in
    let mantissa, exponent = Float.frexp a in
    (* a = mantissa * 2^exponent, mantissa in [0.5, 1);
       f32 mantissa precision 24 bits including implicit *)
    if exponent > 128 then sign *. infinity
    else if exponent < -149 then 0.0
    else
      let scaled = mantissa *. 16777216.0 (* 2^24 *) in
      let floor = Float.floor scaled in
      let frac = scaled -. floor in
      let rounded =
        if frac > 0.5 then floor +. 1.0
        else if frac < 0.5 then floor
        else if mod_float floor 2.0 = 0.0 then floor
        else floor +. 1.0
      in
      sign *. Float.ldexp (rounded /. 16777216.0) exponent

let ryu_format_f32 f =
  let f = round_to_f32 f in
  if Float.is_nan f then "NaN"
  else if f = infinity then "inf"
  else if f = neg_infinity then "-inf"
  else if f = 0.0 then if copysign 1.0 f < 0.0 then "-0.0" else "0.0"
  else
    let rec search prec =
      let rendered = Printf.sprintf "%.*e" prec (abs_float f) in
      if round_to_f32 (float_of_string rendered) = abs_float f
         || prec >= 8
      then rendered
      else search (prec + 1)
    in
    let rendered = search 0 in
    let epos = String.index rendered 'e' in
    let mantissa = String.sub rendered 0 epos in
    let exponent =
      int_of_string
        (String.sub rendered (epos + 1)
           (String.length rendered - epos - 1))
    in
    let digits =
      mantissa
      |> String.to_seq
      |> Seq.filter (fun c -> c >= '0' && c <= '9')
      |> String.of_seq
    in
    let rec strip s =
      if String.length s > 1 && s.[String.length s - 1] = '0' then
        strip (String.sub s 0 (String.length s - 1))
      else s
    in
    ryu_render_digits ~negative:(f < 0.0) (strip digits) exponent

(* ---- ECMA-262 number/string precision ----

   Number::toString (radix 10): shortest digits s (k of
   them) and n with value = s x 10^(n-k):
   - k <= n <= 21: digits + (n-k) zeros
   - 0 < n <= 21: decimal point inside digits
   - -6 < n <= 0: 0.000ddd form
   - otherwise scientific with explicit exponent sign
     (1e+21, 1e-7), mantissa d or d.ddd.
   NaN -> "NaN", infinities -> "Infinity"/"-Infinity",
   both zeros -> "0". Contrast Ryu above: thresholds
   21/-6 vs 16/-4, exponent sign always, no trailing .0. *)
let ecma_number_to_string f =
  if Float.is_nan f then "NaN"
  else if f = infinity then "Infinity"
  else if f = neg_infinity then "-Infinity"
  else if f = 0.0 then "0"
  else
    let digits, exponent = shortest_digits_f64 (abs_float f) in
    let k = String.length digits in
    let n = exponent + 1 in
    let sign = if f < 0.0 then "-" else "" in
    if k <= n && n <= 21 then
      sign ^ digits ^ String.make (n - k) '0'
    else if 0 < n && n <= 21 then
      sign ^ String.sub digits 0 n ^ "."
      ^ String.sub digits n (k - n)
    else if -6 < n && n <= 0 then
      sign ^ "0." ^ String.make (-n) '0' ^ digits
    else
      let mantissa =
        if k = 1 then digits
        else String.sub digits 0 1 ^ "." ^ String.sub digits 1 (k - 1)
      in
      let e = n - 1 in
      sign ^ mantissa ^ "e" ^ (if e >= 0 then "+" else "")
      ^ string_of_int e

(* parseFloat: longest valid StrDecimalLiteral prefix after
   leading StrWhiteSpace; "Infinity" recognized; no valid
   prefix -> NaN. parseInt: radix inference (0x prefix ->
   16 when radix absent/0/16), sign, digit run in radix
   2..36, no digits -> NaN. *)
let ecma_trim_left s =
  let i = ref 0 in
  while
    !i < String.length s
    && List.mem s.[!i] [ ' '; '\t'; '\n'; '\r'; '\011'; '\012' ]
  do
    incr i
  done;
  String.sub s !i (String.length s - !i)

let ecma_parse_float s =
  let s = ecma_trim_left s in
  let sign, rest =
    if starts_with "-" s then
      (-1.0, String.sub s 1 (String.length s - 1))
    else if starts_with "+" s then
      (1.0, String.sub s 1 (String.length s - 1))
    else (1.0, s)
  in
  if starts_with "Infinity" rest then sign *. infinity
  else
    let n = String.length rest in
    let i = ref 0 in
    let digits = ref 0 in
    while !i < n && rest.[!i] >= '0' && rest.[!i] <= '9' do
      incr i;
      incr digits
    done;
    if !i < n && rest.[!i] = '.' then begin
      incr i;
      while !i < n && rest.[!i] >= '0' && rest.[!i] <= '9' do
        incr i;
        incr digits
      done
    end;
    if !digits = 0 then Float.nan
    else begin
      (if !i < n && (rest.[!i] = 'e' || rest.[!i] = 'E') then
         let j = ref (!i + 1) in
         if !j < n && (rest.[!j] = '+' || rest.[!j] = '-') then incr j;
         let exp_digits = ref 0 in
         while !j < n && rest.[!j] >= '0' && rest.[!j] <= '9' do
           incr j;
           incr exp_digits
         done;
         if !exp_digits > 0 then i := !j);
      sign *. float_of_string (String.sub rest 0 !i)
    end

let ecma_parse_int s radix =
  let s = ecma_trim_left s in
  let sign, rest =
    if starts_with "-" s then
      (-1.0, String.sub s 1 (String.length s - 1))
    else if starts_with "+" s then
      (1.0, String.sub s 1 (String.length s - 1))
    else (1.0, s)
  in
  let radix, rest =
    if radix = 0 then
      if starts_with "0x" rest || starts_with "0X" rest then
        (16, String.sub rest 2 (String.length rest - 2))
      else (10, rest)
    else if radix = 16
            && (starts_with "0x" rest || starts_with "0X" rest)
    then (16, String.sub rest 2 (String.length rest - 2))
    else (radix, rest)
  in
  if radix < 2 || radix > 36 then Float.nan
  else
    let digit_value c =
      match c with
      | '0' .. '9' -> Char.code c - Char.code '0'
      | 'a' .. 'z' -> Char.code c - Char.code 'a' + 10
      | 'A' .. 'Z' -> Char.code c - Char.code 'A' + 10
      | _ -> -1
    in
    let value = ref 0.0 in
    let count = ref 0 in
    let i = ref 0 in
    while
      !i < String.length rest
      && digit_value rest.[!i] >= 0
      && digit_value rest.[!i] < radix
    do
      value :=
        (!value *. float_of_int radix)
        +. float_of_int (digit_value rest.[!i]);
      incr i;
      incr count
    done;
    if !count = 0 then Float.nan else sign *. !value

(* UTF-16 string indexing: length and codeUnitAt count
   UTF-16 code units (astral code points = surrogate pair,
   2 units); out-of-range codeUnitAt is undefined (None). *)
let ecma_utf16_units s =
  let cps = Sem.utf8_decode s in
  let units = ref [] in
  Array.iter
    (fun cp ->
      if cp < 0x10000 then units := cp :: !units
      else
        let v = cp - 0x10000 in
        units := (0xDC00 + (v land 0x3FF)) :: !units;
        units := (0xD800 + (v lsr 10)) :: !units)
    cps;
  Array.of_list (List.rev !units)

let ecma_string_length s = Array.length (ecma_utf16_units s)

let ecma_code_unit_at s index =
  let units = ecma_utf16_units s in
  if index < 0 || index >= Array.length units then None
  else Some units.(index)

(* String.prototype.replace $ substitutions in the
   replacement string: $$ -> $, $& -> matched, $` ->
   prefix, $' -> suffix, $n/$nn capture (nn preferred when
   it names an existing group, else n, else literal),
   $<name> named capture (literal when no named groups). *)
let ecma_replace_substitutions ~replacement ~matched ~prefix ~suffix
    ~captures ~named =
  let buf = Buffer.create (String.length replacement) in
  let n = String.length replacement in
  let i = ref 0 in
  while !i < n do
    if replacement.[!i] = '$' && !i + 1 < n then begin
      let next = replacement.[!i + 1] in
      match next with
      | '$' ->
          Buffer.add_char buf '$';
          i := !i + 2
      | '&' ->
          Buffer.add_string buf matched;
          i := !i + 2
      | '`' ->
          Buffer.add_string buf prefix;
          i := !i + 2
      | '\'' ->
          Buffer.add_string buf suffix;
          i := !i + 2
      | '<' when named <> [] -> (
          match String.index_from_opt replacement (!i + 2) '>' with
          | Some close ->
              let name =
                String.sub replacement (!i + 2) (close - !i - 2)
              in
              (match List.assoc_opt name named with
               | Some value -> Buffer.add_string buf value
               | None -> ());
              i := close + 1
          | None ->
              Buffer.add_char buf '$';
              incr i)
      | '0' .. '9' ->
          let two_digit =
            if
              !i + 2 < n
              && replacement.[!i + 2] >= '0'
              && replacement.[!i + 2] <= '9'
            then
              Some
                ((Char.code next - Char.code '0') * 10
                 + (Char.code replacement.[!i + 2] - Char.code '0'))
            else None
          in
          let one_digit = Char.code next - Char.code '0' in
          (match two_digit with
           | Some nn when nn >= 1 && nn <= List.length captures ->
               Buffer.add_string buf (List.nth captures (nn - 1));
               i := !i + 3
           | _ ->
               if one_digit >= 1 && one_digit <= List.length captures
               then begin
                 Buffer.add_string buf
                   (List.nth captures (one_digit - 1));
                 i := !i + 2
               end
               else begin
                 Buffer.add_char buf '$';
                 incr i
               end)
      | _ ->
          Buffer.add_char buf '$';
          incr i
    end
    else begin
      Buffer.add_char buf replacement.[!i];
      incr i
    end
  done;
  Buffer.contents buf

(* RegExp lastIndex semantics: global/sticky exec starts at
   lastIndex (UTF-16 units), advances to match end, resets
   to 0 on failure; empty match advances by one code point
   in matchAll/@@match iteration (AdvanceStringIndex,
   unicode-aware). Non-global non-sticky ignores lastIndex. *)
let ecma_advance_string_index s index unicode =
  if not unicode then index + 1
  else
    let units = ecma_utf16_units s in
    if
      index + 1 < Array.length units
      && units.(index) >= 0xD800 && units.(index) <= 0xDBFF
      && units.(index + 1) >= 0xDC00 && units.(index + 1) <= 0xDFFF
    then index + 2
    else index + 1

(* ---- zstd frame precision ---- *)

let zstd_window_log_min = 10
let zstd_window_log_max = 31 (* 64-bit libzstd *)
let zstd_block_max_size = 128 * 1024
let zstd_fse_max_accuracy_log_ll_ml = 9
let zstd_fse_max_accuracy_log_of = 8
let zstd_huffman_max_table_log = 11

(* Window descriptor: exponent = byte >> 3, mantissa =
   byte & 7; windowLog = 10 + exponent; windowBase =
   1 << windowLog; windowAdd = (windowBase / 8) * mantissa;
   windowSize = windowBase + windowAdd. *)
let zstd_window_size_of_descriptor byte =
  let exponent = byte lsr 3 in
  let mantissa = byte land 7 in
  let window_log = 10 + exponent in
  let window_base = 1 lsl window_log in
  window_base + (window_base / 8) * mantissa

let zstd_window_descriptor_of_log window_log =
  (* smallest descriptor whose window >= 1<<window_log for
     the exact-log case (mantissa 0) *)
  (window_log - 10) lsl 3

(* Frame header descriptor bits: FCS flag 7-6, single
   segment 5, unused 4, reserved 3 (must be 0), content
   checksum 2, dictionary ID flag 1-0. FCS field size:
   flag 0 -> 0 bytes (1 when single-segment), 1 -> 2,
   2 -> 4, 3 -> 8. Stored FCS value: 2-byte form is
   value-256. *)
let zstd_fcs_field_size fcs_flag single_segment =
  match fcs_flag with
  | 0 -> if single_segment then 1 else 0
  | 1 -> 2
  | 2 -> 4
  | _ -> 8

let zstd_dictionary_id_field_size flag =
  match flag with 0 -> 0 | 1 -> 1 | 2 -> 2 | _ -> 4

let zstd_frame_header_encode ~content_size ~checksum
    ~dictionary_id =
  (* libzstd encoder choice: single-segment when content
     size known and window >= content; here the pledged
     form codex produces via the crate: window descriptor
     present, FCS flag by size class, no dictionary unless
     dictionary_id <> 0. *)
  let fcs_flag, fcs_bytes =
    match content_size with
    | None -> (0, "")
    | Some size when size < 256 ->
        (0, String.make 1 (Char.chr size))
    | Some size when size < 65792 ->
        let v = size - 256 in
        ( 1,
          String.init 2 (fun i -> Char.chr ((v lsr (8 * i)) land 0xFF))
        )
    | Some size when size <= 0xFFFFFFFF ->
        ( 2,
          String.init 4 (fun i ->
              Char.chr ((size lsr (8 * i)) land 0xFF)) )
    | Some size ->
        ( 3,
          String.init 8 (fun i ->
              Char.chr ((size lsr (8 * i)) land 0xFF)) )
  in
  let single_segment = content_size <> None && fcs_flag = 0 in
  let dict_flag, dict_bytes =
    if dictionary_id = 0 then (0, "")
    else if dictionary_id < 256 then
      (1, String.make 1 (Char.chr dictionary_id))
    else if dictionary_id < 65536 then
      ( 2,
        String.init 2 (fun i ->
            Char.chr ((dictionary_id lsr (8 * i)) land 0xFF)) )
    else
      ( 3,
        String.init 4 (fun i ->
            Char.chr ((dictionary_id lsr (8 * i)) land 0xFF)) )
  in
  let descriptor =
    (fcs_flag lsl 6)
    lor (if single_segment then 1 lsl 5 else 0)
    lor (if checksum then 1 lsl 2 else 0)
    lor dict_flag
  in
  let magic = "\x28\xb5\x2f\xfd" in
  magic
  ^ String.make 1 (Char.chr descriptor)
  ^ (if single_segment then "" else "\x00" (* window descriptor *))
  ^ dict_bytes ^ fcs_bytes

(* Block header: 3-byte little-endian value =
   last_block | (block_type << 1) | (block_size << 3).
   Types: 0 raw, 1 RLE (1 byte payload, regenerated size
   = block_size), 2 compressed, 3 reserved (error).
   Block maximum size = min(window size, 128 KiB). *)
type zstd_block_type =
  | Zstd_block_raw
  | Zstd_block_rle
  | Zstd_block_compressed
  | Zstd_block_reserved

let zstd_block_header_encode ~last ~block_type ~block_size =
  let type_bits =
    match block_type with
    | Zstd_block_raw -> 0
    | Zstd_block_rle -> 1
    | Zstd_block_compressed -> 2
    | Zstd_block_reserved -> 3
  in
  let value =
    (if last then 1 else 0) lor (type_bits lsl 1) lor (block_size lsl 3)
  in
  String.init 3 (fun i -> Char.chr ((value lsr (8 * i)) land 0xFF))

let zstd_block_header_decode data offset =
  if offset + 3 > String.length data then None
  else
    let value =
      Char.code data.[offset]
      lor (Char.code data.[offset + 1] lsl 8)
      lor (Char.code data.[offset + 2] lsl 16)
    in
    let block_type =
      match (value lsr 1) land 3 with
      | 0 -> Zstd_block_raw
      | 1 -> Zstd_block_rle
      | 2 -> Zstd_block_compressed
      | _ -> Zstd_block_reserved
    in
    Some (value land 1 = 1, block_type, value lsr 3)

(* Skippable frames: magic 0x184D2A50..0x184D2A5F (LE),
   4-byte LE payload size, payload. *)
let zstd_skippable_frame_encode magic_low payload =
  let magic = 0x184D2A50 + (magic_low land 0xF) in
  String.init 4 (fun i -> Char.chr ((magic lsr (8 * i)) land 0xFF))
  ^ String.init 4 (fun i ->
        Char.chr ((String.length payload lsr (8 * i)) land 0xFF))
  ^ payload

let zstd_is_skippable_magic magic =
  magic >= 0x184D2A50 && magic <= 0x184D2A5F

(* Dictionary format: magic 0xEC30A437, dictionary ID
   (LE32, nonzero for trained dictionaries), entropy
   tables (Huffman, offset FSE, match-length FSE,
   literal-length FSE), repeat offsets (3 x LE32, each
   <= content length), content. Raw-content dictionaries
   have no magic and ID 0. Frame dictionary-ID field must
   match the dictionary ID when present. *)
let zstd_dictionary_magic = 0xEC30A437

let zstd_frame_checksum content = ZE.frame_checksum content

(* Repeat offsets initial values and offset-code bounds:
   offset code 0..31, value = (1<<code) + extra(code bits),
   stored value 1..3 are repeat codes, literal offset =
   value - 3, bounded by window size + dictionary. *)
let zstd_repeat_offsets_init = (1, 4, 8)
let zstd_offset_code_max = 31
let zstd_literal_length_code_max = 35
let zstd_match_length_code_max = 52

