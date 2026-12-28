(* Completeness round 32 (2026-12-25), protocol line: field-type
   layer, the next layer registered in round 31.  Census: upstream
   codex 52baeae, owned crates protocol / history / rollout / state
   / app-server-protocol / prompts + utils/{absolute-path,string,
   output-truncation,json-equality,path-uri,model-facing-id,
   redacted-string}; non-test .rs (not tests/, *_tests.rs, tests.rs;
   #[cfg(test)] items stripped).  A field is a named struct field or
   enum struct-variant field, as in round 31.  Brace-accurate
   recount: 6,116 fields (5,184 struct, 932 variant; 4,550 pub),
   1,266 unique type texts, 452 distinct head constructors.  This
   is +138 over round 31's 5,978 (app-server-protocol +136, state
   +2; every other crate, the variant count 932 and the pub-field
   reconciliation agree), so round 31's count missed 138 struct
   fields; the recount is the denominator here and the difference
   is registered, not hidden.
   A named type component is a capitalized identifier (or primitive)
   occurring in a field's type text, path segments included
   (sqlx::SqlitePool -> SqlitePool).  947 unique components.  A
   component is absent when neither its exact name nor its
   snake_case form (acronym-aware or underscore-before-every-
   uppercase) occurs as an identifier in occx/lib/protocol code
   (strings and comments do not count) at round start (15033a94),
   excluding primitives and the modelled wrapper vocabulary
   (Option/Vec/Box/Arc/HashMap/String/PathBuf/JsonValue/...).
   Absent: 60 components, 104 component occurrences, 103 affected
   fields (protocol 31, app-server-protocol 25, state 19, rollout
   18, history 9, utils/path-uri 1).  Classification: 38 owned
   types, 5 import aliases, 14 external-crate types, 3 traits.
   Absent is an upper bound in the usual sense: most bodies already
   existed under another name (sanitize_git_url, the redacted-string
   placeholder fn, the WindowIdWire legacy-number arm in the
   compacted codec, string-compare is_ask_from_decider) or as
   opaque JSON in the generic app-server envelope.  Every absent
   component gets an exact-name home below: one submodule per
   component carrying its descriptor, plus typed production bodies
   for the wire-facing and alias types.  The census, shape table
   and affected-field registry are in codex_field_type_census.ml.
   ococ overlap registered only; nothing reused (ococ has no codex
   field-type surface). *)

module J = Codex_json
module Cfg = Codex_config_types
module Proto = Codex_protocol_types

(* ---- type-shape engine over upstream type text ---- *)

type type_shape = {
  shape_head : string;
  shape_option_depth : int;
  shape_generic_depth : int;
  shape_is_ref : bool;
  shape_is_dyn : bool;
  shape_contains_vec : bool;
  shape_contains_map : bool;
  shape_path_qualified : bool;
}

let is_ident_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

let contains_word word s =
  let n = String.length s and m = String.length word in
  let rec go i =
    if i + m > n then false
    else if String.sub s i m = word
            && (i = 0 || not (is_ident_char s.[i - 1]))
            && (i + m = n || not (is_ident_char s.[i + m]))
    then true
    else go (i + 1)
  in
  go 0

let count_sub sub s =
  let n = String.length s and m = String.length sub in
  let rec go i acc =
    if i + m > n then acc
    else if String.sub s i m = sub then go (i + m) (acc + 1)
    else go (i + 1) acc
  in
  go 0 0

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && s.[!i] = ' ' do incr i done;
  while !j >= !i && s.[!j] = ' ' do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

(* Head constructor: last path segment of the leading type, or
   ref / slice-array / tuple / dyn for the non-named forms. *)
let head_of_type text =
  let s = trim text in
  if s = "" then "other"
  else if s.[0] = '&' then "ref"
  else if s.[0] = '[' then "slice/array"
  else if s.[0] = '(' then "tuple"
  else if String.length s >= 4 && String.sub s 0 4 = "dyn " then "dyn"
  else
    let n = String.length s in
    let rec scan i last_start =
      if i >= n then last_start
      else if is_ident_char s.[i] then scan (i + 1) last_start
      else if i + 1 < n && s.[i] = ':' && s.[i + 1] = ':' then
        scan (i + 2) (i + 2)
      else last_start
    in
    let start = scan 0 0 in
    let rec stop i =
      if i >= n || not (is_ident_char s.[i]) then i else stop (i + 1)
    in
    let e = stop start in
    if e = start then "other" else String.sub s start (e - start)

let shape_of_type text : type_shape =
  let s = trim text in
  { shape_head = head_of_type s;
    shape_option_depth = count_sub "Option<" s;
    shape_generic_depth = count_sub "<" s;
    shape_is_ref = String.length s > 0 && s.[0] = '&';
    shape_is_dyn = contains_word "dyn" s;
    shape_contains_vec = contains_word "Vec" s;
    shape_contains_map =
      contains_word "HashMap" s || contains_word "BTreeMap" s;
    shape_path_qualified = count_sub "::" s > 0 }

(* Capitalized / primitive components of a type text, in order,
   duplicates removed. *)
let components_of_type text =
  let n = String.length text in
  let prim =
    [ "bool"; "char"; "str"; "u8"; "u16"; "u32"; "u64"; "u128";
      "usize"; "i8"; "i16"; "i32"; "i64"; "i128"; "isize"; "f32";
      "f64" ]
  in
  let rec go i acc =
    if i >= n then List.rev acc
    else if is_ident_char text.[i] && not (text.[i] >= '0' && text.[i] <= '9')
    then
      let rec stop j =
        if j >= n || not (is_ident_char text.[j]) then j else stop (j + 1)
      in
      let e = stop i in
      let tok = String.sub text i (e - i) in
      let keep =
        (tok.[0] >= 'A' && tok.[0] <= 'Z') || List.mem tok prim
      in
      go e (if keep && not (List.mem tok acc) then tok :: acc else acc)
    else go (i + 1) acc
  in
  go 0 []

(* ---- production bodies for absent wire / alias types ---- *)

(* ReasoningEffortConfig = openai_models::ReasoningEffort,
   ReasoningSummaryConfig = config_types::ReasoningSummary: import
   aliases in items.rs / protocol.rs, not distinct types. *)
type reasoning_effort_config = Cfg.reasoning_effort

let reasoning_effort_config_default : reasoning_effort_config =
  Cfg.Effort_medium

let reasoning_effort_config_to_string =
  Cfg.reasoning_effort_to_string

let reasoning_effort_config_of_string =
  Cfg.reasoning_effort_of_string

type reasoning_summary_config = Cfg.reasoning_summary

let reasoning_summary_config_to_string =
  Cfg.reasoning_summary_to_string

let reasoning_summary_config_of_string =
  Cfg.reasoning_summary_of_string

(* SanitizedGitUrl (sanitized_git_url.rs): serde try_from String,
   into String; the sanitize body is Proto.sanitize_git_url. *)
type sanitized_git_url = string

let sanitized_git_url_of_string (s : string) :
    (sanitized_git_url, string) result =
  Proto.sanitize_git_url s

let sanitized_git_url_as_str (u : sanitized_git_url) = u
let sanitized_git_url_to_json u = J.String u

let sanitized_git_url_of_json = function
  | J.String s -> sanitized_git_url_of_string s
  | _ -> Error "invalid type: expected SanitizedGitUrl"

(* Optional form: deserialize_optional_sanitized_git_url degrades
   malformed legacy origins to None, never fails the load. *)
let sanitized_git_url_opt_of_json = function
  | J.Null -> None
  | J.String s -> (
      match sanitized_git_url_of_string s with
      | Ok u -> Some u
      | Error _ -> None)
  | _ -> None

(* SerdeRedactedString (utils/redacted-string): Deserialize is
   transparent, Serialize always emits the placeholder. *)
type serde_redacted_string = string

let serde_redacted_string_placeholder = "[redacted]"
let serde_redacted_string_of_string (s : string) : serde_redacted_string = s
let serde_redacted_string_to_json _ = J.String serde_redacted_string_placeholder

let serde_redacted_string_of_json = function
  | J.String s -> Ok (serde_redacted_string_of_string s)
  | _ -> Error "invalid type: expected SerdeRedactedString"

(* RegisteredEnvironmentId (utils/model-facing-id/environment.rs):
   transparent string newtype. *)
type registered_environment_id = string

let registered_environment_id_new (s : string) : registered_environment_id = s
let registered_environment_id_as_str (id : registered_environment_id) = id
let registered_environment_id_to_json id = J.String id

let registered_environment_id_of_json = function
  | J.String s -> Ok (registered_environment_id_new s)
  | _ -> Error "invalid type: expected RegisteredEnvironmentId"

(* NetworkDecisionSource (codex_network_policy_types, external):
   snake_case wire names. *)
type network_decision_source =
  | Source_baseline_policy
  | Source_mode_guard
  | Source_proxy_state
  | Source_decider

let network_decision_source_to_string = function
  | Source_baseline_policy -> "baseline_policy"
  | Source_mode_guard -> "mode_guard"
  | Source_proxy_state -> "proxy_state"
  | Source_decider -> "decider"

let network_decision_source_of_string = function
  | "baseline_policy" -> Ok Source_baseline_policy
  | "mode_guard" -> Ok Source_mode_guard
  | "proxy_state" -> Ok Source_proxy_state
  | "decider" -> Ok Source_decider
  | s -> Error ("unknown network decision source: " ^ s)

(* JSONRPCErrorError (app-server-protocol rpc.rs): data is
   default + skip_serializing_if none; field order code, data,
   message upstream. *)
type jsonrpc_error_error = {
  jee_code : int64;
  jee_data : J.t option;
  jee_message : string;
}

let jsonrpc_error_error_to_json e =
  J.obj
    ([ ("code", J.some (J.int64 e.jee_code)) ]
     @ (match e.jee_data with
        | Some d -> [ ("data", J.some d) ]
        | None -> [])
     @ [ ("message", J.some (J.String e.jee_message)) ])

let jsonrpc_error_error_of_json j =
  match (J.opt_int64 j "code", J.opt_string j "message") with
  | Some code, Some message ->
      Ok
        { jee_code = code;
          jee_data =
            (match J.find "data" j with
             | Some J.Null | None -> None
             | Some d -> Some d);
          jee_message = message }
  | _ -> Error "invalid JSONRPCErrorError: code/message required"

(* RolloutEventMetadata (history lib.rs): host-only, never
   serialized; Default is both-empty. *)
type rollout_event_metadata = {
  rem_persist_full_mcp_arguments : bool;
  rem_rejected_audio_file_ids : string list;
}

let rollout_event_metadata_default =
  { rem_persist_full_mcp_arguments = false;
    rem_rejected_audio_file_ids = [] }

(* WindowIdWire (history rollout_payload.rs): untagged, a
   ContextWindowId or the legacy numeric window number.  The
   compacted codec already migrates the numeric arm into
   window_number; this is the typed form of that wire. *)
type window_id_wire =
  | Window_id of Codex_event_payloads.context_window_id
  | Window_legacy_number of int64

let window_id_wire_to_json = function
  | Window_id id -> Codex_event_payloads.context_window_id_to_json id
  | Window_legacy_number n -> J.int64 n

let window_id_wire_of_json j =
  match Codex_event_payloads.context_window_id_of_json j with
  | Some id -> Ok (Window_id id)
  | None -> (
      match J.as_int64 j with
      | Some n when n >= 0L -> Ok (Window_legacy_number n)
      | _ -> Error "invalid type: expected WindowIdWire")

(* EnvironmentStatusKind / EnvironmentShellInfo
   (app-server-protocol v2/environment.rs, camelCase). *)
type environment_status_kind =
  | Env_ready
  | Env_pending
  | Env_disconnected
  | Env_unknown

let environment_status_kind_to_string = function
  | Env_ready -> "ready"
  | Env_pending -> "pending"
  | Env_disconnected -> "disconnected"
  | Env_unknown -> "unknown"

let environment_status_kind_of_string = function
  | "ready" -> Ok Env_ready
  | "pending" -> Ok Env_pending
  | "disconnected" -> Ok Env_disconnected
  | "unknown" -> Ok Env_unknown
  | s -> Error ("unknown environment status kind: " ^ s)

type environment_shell_info = { esi_name : string; esi_path : string }

let environment_shell_info_to_json s =
  J.obj
    [ ("name", J.some (J.String s.esi_name));
      ("path", J.some (J.String s.esi_path)) ]

let environment_shell_info_of_json j =
  match (J.opt_string j "name", J.opt_string j "path") with
  | Some name, Some path -> Ok { esi_name = name; esi_path = path }
  | _ -> Error "invalid EnvironmentShellInfo: name/path required"

(* BedrockAwsProfile / BedrockEnvironmentCredential
   (app-server-protocol v2/bedrock.rs, camelCase; credential type
   is the explicit rename "type"). *)
type bedrock_aws_profile = {
  bap_name : string;
  bap_region : string option;
}

let bedrock_aws_profile_to_json p =
  J.obj
    [ ("name", J.some (J.String p.bap_name));
      ( "region",
        J.some
          (match p.bap_region with
           | Some r -> J.String r
           | None -> J.Null) ) ]

let bedrock_aws_profile_of_json j =
  match J.opt_string j "name" with
  | Some name ->
      Ok { bap_name = name; bap_region = J.opt_string j "region" }
  | None -> Error "invalid BedrockAwsProfile: name required"

type bedrock_environment_credential = {
  bec_credential_type : Codex_variant_name_surface.aws_credential_type;
  bec_region : string option;
}

let bedrock_environment_credential_to_json c =
  J.obj
    [ ( "type",
        J.some
          (J.String
             (Codex_variant_name_surface.aws_credential_type_to_wire
                c.bec_credential_type)) );
      ( "region",
        J.some
          (match c.bec_region with
           | Some r -> J.String r
           | None -> J.Null) ) ]

let bedrock_environment_credential_of_json j =
  match J.opt_string j "type" with
  | Some t -> (
      match Codex_variant_name_surface.aws_credential_type_of_wire t with
      | Ok ct ->
          Ok
            { bec_credential_type = ct;
              bec_region = J.opt_string j "region" }
      | Error e -> Error e)
  | None -> Error "invalid BedrockEnvironmentCredential: type required"

(* UserVerification*Reason (v2/user_verification.rs, camelCase). *)
type user_verification_cancellation_reason =
  | Uv_user_cancelled
  | Uv_interrupted

let user_verification_cancellation_reason_to_string = function
  | Uv_user_cancelled -> "userCancelled"
  | Uv_interrupted -> "interrupted"

let user_verification_cancellation_reason_of_string = function
  | "userCancelled" -> Ok Uv_user_cancelled
  | "interrupted" -> Ok Uv_interrupted
  | s -> Error ("unknown cancellation reason: " ^ s)

type user_verification_failure_reason =
  | Uv_authentication_failed
  | Uv_timeout
  | Uv_provider_error
  | Uv_service_error

let user_verification_failure_reason_to_string = function
  | Uv_authentication_failed -> "authenticationFailed"
  | Uv_timeout -> "timeout"
  | Uv_provider_error -> "providerError"
  | Uv_service_error -> "serviceError"

let user_verification_failure_reason_of_string = function
  | "authenticationFailed" -> Ok Uv_authentication_failed
  | "timeout" -> Ok Uv_timeout
  | "providerError" -> Ok Uv_provider_error
  | "serviceError" -> Ok Uv_service_error
  | s -> Error ("unknown failure reason: " ^ s)

type user_verification_invalid_request_reason = Uv_invalid_params

let user_verification_invalid_request_reason_to_string = function
  | Uv_invalid_params -> "invalidParams"

let user_verification_invalid_request_reason_of_string = function
  | "invalidParams" -> Ok Uv_invalid_params
  | s -> Error ("unknown invalid request reason: " ^ s)

(* External modelled forms: the occx bodies these field types map
   to.  StatusCode is the numeric HTTP status; OffsetDateTime is
   carried as unix seconds + nanoseconds (time crate); OnceCell /
   AtomicI64 are mutable cells; IgnoredAny decodes and discards
   any JSON value; SqlitePool / SqliteConnection are opaque
   handles identified by database path. *)
type status_code = int
type offset_date_time = { odt_unix_seconds : int64; odt_nanosecond : int }
type 'a once_cell = 'a option ref
type atomic_i64 = int64 ref
type ignored_any = unit
type sqlite_pool = { sp_path : string }
type sqlite_connection = { sc_path : string }

let status_code_is_success (c : status_code) = c >= 200 && c < 300
let status_code_is_client_error (c : status_code) = c >= 400 && c < 500
let status_code_is_server_error (c : status_code) = c >= 500 && c < 600

let once_cell_new () : 'a once_cell = ref None
let once_cell_get (c : 'a once_cell) = !c

(* tokio OnceCell::set fails if already initialized. *)
let once_cell_set (c : 'a once_cell) v =
  match !c with
  | Some _ -> Error v
  | None ->
      c := Some v;
      Ok ()

let atomic_i64_new v : atomic_i64 = ref v
let atomic_i64_load (a : atomic_i64) = !a

let atomic_i64_fetch_add (a : atomic_i64) delta =
  let old = !a in
  a := Int64.add old delta;
  old

let ignored_any_of_json (_ : J.t) : ignored_any = ()

(* ---- absent component descriptors ---- *)

type component_kind = Owned | Alias | External | Trait

type component_descriptor = {
  cd_name : string;
  cd_snake : string;
  cd_kind : component_kind;
  cd_origin : string;
  cd_occurrences : int;
}

let descriptor_of name snake kind origin occurrences : component_descriptor =
  { cd_name = name; cd_snake = snake; cd_kind = kind;
    cd_origin = origin; cd_occurrences = occurrences }
module ReasoningEffortConfig = struct
  let reasoning_effort_config =
    descriptor_of "ReasoningEffortConfig" "reasoning_effort_config" Alias "protocol/src/items.rs: use openai_models::ReasoningEffort as ReasoningEffortConfig" 12
end

module SqlitePool = struct
  let sqlite_pool =
    descriptor_of "SqlitePool" "sqlite_pool" External "sqlx::SqlitePool" 8
end

module ReasoningSummaryConfig = struct
  let reasoning_summary_config =
    descriptor_of "ReasoningSummaryConfig" "reasoning_summary_config" Alias "protocol/src/protocol.rs: use config_types::ReasoningSummary as ReasoningSummaryConfig" 5
end

module SanitizedGitUrl = struct
  let sanitized_git_url =
    descriptor_of "SanitizedGitUrl" "sanitized_git_url" Owned "protocol/src/sanitized_git_url.rs" 5
end

module ItemPayload = struct
  let item_payload =
    descriptor_of "ItemPayload" "item_payload" Owned "history/src/rollout_payload.rs" 4
end

module OffsetDateTime = struct
  let offset_date_time =
    descriptor_of "OffsetDateTime" "offset_date_time" External "time::OffsetDateTime" 4
end

module OnceCell = struct
  let once_cell =
    descriptor_of "OnceCell" "once_cell" External "tokio::sync::OnceCell / std::sync::OnceCell" 4
end

module StatusCode = struct
  let status_code =
    descriptor_of "StatusCode" "status_code" External "http::StatusCode" 4
end

module AtomicI64 = struct
  let atomic_i64 =
    descriptor_of "AtomicI64" "atomic_i64" External "std::sync::atomic::AtomicI64" 2
end

module HttpError = struct
  let http_error =
    descriptor_of "HttpError" "http_error" External "codex_http_client::HttpError" 2
end

module IgnoredAny = struct
  let ignored_any =
    descriptor_of "IgnoredAny" "ignored_any" External "serde::de::IgnoredAny" 2
end

module MetricsClient = struct
  let metrics_client =
    descriptor_of "MetricsClient" "metrics_client" External "codex_otel::MetricsClient" 2
end

module SerdeRedactedString = struct
  let serde_redacted_string =
    descriptor_of "SerdeRedactedString" "serde_redacted_string" Owned "utils/redacted-string/src/lib.rs" 2
end

module WriterLockCoordinator = struct
  let writer_lock_coordinator =
    descriptor_of "WriterLockCoordinator" "writer_lock_coordinator" Owned "rollout/src/writer_lock.rs" 2
end

module AccountSessionsResponse = struct
  let account_sessions_response =
    descriptor_of "AccountSessionsResponse" "account_sessions_response" Owned "app-server-protocol/src/protocol/v2/account.rs" 1
end

module BedrockAwsProfile = struct
  let bedrock_aws_profile =
    descriptor_of "BedrockAwsProfile" "bedrock_aws_profile" Owned "app-server-protocol/src/protocol/v2/bedrock.rs" 1
end

module BedrockEnvironmentCredential = struct
  let bedrock_environment_credential =
    descriptor_of "BedrockEnvironmentCredential" "bedrock_environment_credential" Owned "app-server-protocol/src/protocol/v2/bedrock.rs" 1
end

module BufReader = struct
  let buf_reader =
    descriptor_of "BufReader" "buf_reader" External "std::io::BufReader" 1
end

module CompiledDenyGlobs = struct
  let compiled_deny_globs =
    descriptor_of "CompiledDenyGlobs" "compiled_deny_globs" Owned "protocol/src/permissions.rs" 1
end

module CyberFallbackProgressSink = struct
  let cyber_fallback_progress_sink =
    descriptor_of "CyberFallbackProgressSink" "cyber_fallback_progress_sink" Trait "protocol/src/turn_input.rs" 1
end

module DynamicToolsUpdatedPayload = struct
  let dynamic_tools_updated_payload =
    descriptor_of "DynamicToolsUpdatedPayload" "dynamic_tools_updated_payload" Owned "history/src/rollout_payload.rs" 1
end

module EnvironmentCapabilityRoots = struct
  let environment_capability_roots =
    descriptor_of "EnvironmentCapabilityRoots" "environment_capability_roots" Owned "protocol/src/capabilities.rs" 1
end

module EnvironmentShellInfo = struct
  let environment_shell_info =
    descriptor_of "EnvironmentShellInfo" "environment_shell_info" Owned "app-server-protocol/src/protocol/v2/environment.rs" 1
end

module EnvironmentStatusKind = struct
  let environment_status_kind =
    descriptor_of "EnvironmentStatusKind" "environment_status_kind" Owned "app-server-protocol/src/protocol/v2/environment.rs" 1
end

module FailureDetails = struct
  let failure_details =
    descriptor_of "FailureDetails" "failure_details" Owned "rollout/src/compression/read_diagnostics.rs" 1
end

module FeedbackModelRequestShare = struct
  let feedback_model_request_share =
    descriptor_of "FeedbackModelRequestShare" "feedback_model_request_share" Owned "app-server-protocol/src/protocol/v2/feedback.rs" 1
end

module GuardianRootEvidence = struct
  let guardian_root_evidence =
    descriptor_of "GuardianRootEvidence" "guardian_root_evidence" Owned "app-server-protocol/src/protocol/v2/thread.rs" 1
end

module GuardianRootEvidenceMessage = struct
  let guardian_root_evidence_message =
    descriptor_of "GuardianRootEvidenceMessage" "guardian_root_evidence_message" Owned "app-server-protocol/src/protocol/v2/thread.rs" 1
end

module HookHandlerMetadata = struct
  let hook_handler_metadata =
    descriptor_of "HookHandlerMetadata" "hook_handler_metadata" Owned "app-server-protocol/src/protocol/v2/plugin.rs" 1
end

module InterAgentCommunicationMetadataPayload = struct
  let inter_agent_communication_metadata_payload =
    descriptor_of "InterAgentCommunicationMetadataPayload" "inter_agent_communication_metadata_payload" Owned "history/src/rollout_payload.rs" 1
end

module JSONRPCErrorError = struct
  let jsonrpc_error_error =
    descriptor_of "JSONRPCErrorError" "jsonrpc_error_error" Owned "app-server-protocol/src/rpc.rs" 1
end

module JsonlWriter = struct
  let jsonl_writer =
    descriptor_of "JsonlWriter" "jsonl_writer" Owned "rollout/src/recorder.rs" 1
end

module LogWriteFailureReporter = struct
  let log_write_failure_reporter =
    descriptor_of "LogWriteFailureReporter" "log_write_failure_reporter" Trait "state/src/log_db.rs" 1
end

module McpResourceContent = struct
  let mcp_resource_content =
    descriptor_of "McpResourceContent" "mcp_resource_content" Alias "app-server-protocol/src/protocol/v2/mcp.rs: pub use codex_protocol::mcp::ResourceContent as McpResourceContent" 1
end

module McpResourceTemplate = struct
  let mcp_resource_template =
    descriptor_of "McpResourceTemplate" "mcp_resource_template" Alias "app-server-protocol/src/protocol/v2/mcp.rs: use codex_protocol::mcp::ResourceTemplate as McpResourceTemplate" 1
end

module McpServerElicitationRequest = struct
  let mcp_server_elicitation_request =
    descriptor_of "McpServerElicitationRequest" "mcp_server_elicitation_request" Owned "app-server-protocol/src/protocol/v2/mcp.rs" 1
end

module McpTool = struct
  let mcp_tool =
    descriptor_of "McpTool" "mcp_tool" Alias "app-server-protocol/src/protocol/v2/mcp.rs: use codex_protocol::mcp::Tool as McpTool" 1
end

module NetworkDecisionSource = struct
  let network_decision_source =
    descriptor_of "NetworkDecisionSource" "network_decision_source" External "codex_network_policy_types::NetworkDecisionSource" 1
end

module OwnedHandle = struct
  let owned_handle =
    descriptor_of "OwnedHandle" "owned_handle" External "std::os::windows::io::OwnedHandle" 1
end

module RawMcpServerIdentity = struct
  let raw_mcp_server_identity =
    descriptor_of "RawMcpServerIdentity" "raw_mcp_server_identity" Owned "protocol/src/mcp_policy.rs" 1
end

module RealtimeFrameChannels = struct
  let realtime_frame_channels =
    descriptor_of "RealtimeFrameChannels" "realtime_frame_channels" Owned "protocol/src/realtime.rs" 1
end

module Regex = struct
  let regex =
    descriptor_of "Regex" "regex" External "regex::Regex" 1
end

module RegisteredEnvironmentId = struct
  let registered_environment_id =
    descriptor_of "RegisteredEnvironmentId" "registered_environment_id" Owned "utils/model-facing-id/src/environment.rs" 1
end

module RemoteControlClient = struct
  let remote_control_client =
    descriptor_of "RemoteControlClient" "remote_control_client" Owned "app-server-protocol/src/protocol/v2/remote_control.rs" 1
end

module RolloutEventMetadata = struct
  let rollout_event_metadata =
    descriptor_of "RolloutEventMetadata" "rollout_event_metadata" Owned "history/src/lib.rs" 1
end

module RolloutImageDb = struct
  let rollout_image_db =
    descriptor_of "RolloutImageDb" "rollout_image_db" Owned "state/src/sqlite/rollout_images.rs" 1
end

module SessionModelIdStore = struct
  let session_model_id_store =
    descriptor_of "SessionModelIdStore" "session_model_id_store" Trait "state/src/runtime/model_ids.rs" 1
end

module SqliteConnection = struct
  let sqlite_connection =
    descriptor_of "SqliteConnection" "sqlite_connection" External "sqlx::SqliteConnection" 1
end

module ThreadBackgroundTerminal = struct
  let thread_background_terminal =
    descriptor_of "ThreadBackgroundTerminal" "thread_background_terminal" Owned "app-server-protocol/src/protocol/v2/thread.rs" 1
end

module ThreadContextIds = struct
  let thread_context_ids =
    descriptor_of "ThreadContextIds" "thread_context_ids" External "codex_thread_context_ids::ThreadContextIds" 1
end

module ThreadGuardianAssessment = struct
  let thread_guardian_assessment =
    descriptor_of "ThreadGuardianAssessment" "thread_guardian_assessment" Owned "app-server-protocol/src/protocol/v2/thread.rs" 1
end

module ThreadItemPayload = struct
  let thread_item_payload =
    descriptor_of "ThreadItemPayload" "thread_item_payload" Owned "app-server-protocol/src/protocol/v2/item.rs" 1
end

module ThreadSearchOccurrence = struct
  let thread_search_occurrence =
    descriptor_of "ThreadSearchOccurrence" "thread_search_occurrence" Owned "app-server-protocol/src/protocol/v2/thread.rs" 1
end

module ThreadSearchTextRange = struct
  let thread_search_text_range =
    descriptor_of "ThreadSearchTextRange" "thread_search_text_range" Owned "app-server-protocol/src/protocol/v2/thread.rs" 1
end

module TurnInput = struct
  let turn_input =
    descriptor_of "TurnInput" "turn_input" Owned "protocol/src/turn_input.rs" 1
end

module UserVerificationCancellationReason = struct
  let user_verification_cancellation_reason =
    descriptor_of "UserVerificationCancellationReason" "user_verification_cancellation_reason" Owned "app-server-protocol/src/protocol/v2/user_verification.rs" 1
end

module UserVerificationFailureReason = struct
  let user_verification_failure_reason =
    descriptor_of "UserVerificationFailureReason" "user_verification_failure_reason" Owned "app-server-protocol/src/protocol/v2/user_verification.rs" 1
end

module UserVerificationInvalidRequestReason = struct
  let user_verification_invalid_request_reason =
    descriptor_of "UserVerificationInvalidRequestReason" "user_verification_invalid_request_reason" Owned "app-server-protocol/src/protocol/v2/user_verification.rs" 1
end

module WindowIdWire = struct
  let window_id_wire =
    descriptor_of "WindowIdWire" "window_id_wire" Owned "history/src/rollout_payload.rs" 1
end

module WriterLockGuard = struct
  let writer_lock_guard =
    descriptor_of "WriterLockGuard" "writer_lock_guard" Owned "rollout/src/writer_lock.rs" 1
end

let all_descriptors =
  [
    ReasoningEffortConfig.reasoning_effort_config;
    SqlitePool.sqlite_pool;
    ReasoningSummaryConfig.reasoning_summary_config;
    SanitizedGitUrl.sanitized_git_url;
    ItemPayload.item_payload;
    OffsetDateTime.offset_date_time;
    OnceCell.once_cell;
    StatusCode.status_code;
    AtomicI64.atomic_i64;
    HttpError.http_error;
    IgnoredAny.ignored_any;
    MetricsClient.metrics_client;
    SerdeRedactedString.serde_redacted_string;
    WriterLockCoordinator.writer_lock_coordinator;
    AccountSessionsResponse.account_sessions_response;
    BedrockAwsProfile.bedrock_aws_profile;
    BedrockEnvironmentCredential.bedrock_environment_credential;
    BufReader.buf_reader;
    CompiledDenyGlobs.compiled_deny_globs;
    CyberFallbackProgressSink.cyber_fallback_progress_sink;
    DynamicToolsUpdatedPayload.dynamic_tools_updated_payload;
    EnvironmentCapabilityRoots.environment_capability_roots;
    EnvironmentShellInfo.environment_shell_info;
    EnvironmentStatusKind.environment_status_kind;
    FailureDetails.failure_details;
    FeedbackModelRequestShare.feedback_model_request_share;
    GuardianRootEvidence.guardian_root_evidence;
    GuardianRootEvidenceMessage.guardian_root_evidence_message;
    HookHandlerMetadata.hook_handler_metadata;
    InterAgentCommunicationMetadataPayload.inter_agent_communication_metadata_payload;
    JSONRPCErrorError.jsonrpc_error_error;
    JsonlWriter.jsonl_writer;
    LogWriteFailureReporter.log_write_failure_reporter;
    McpResourceContent.mcp_resource_content;
    McpResourceTemplate.mcp_resource_template;
    McpServerElicitationRequest.mcp_server_elicitation_request;
    McpTool.mcp_tool;
    NetworkDecisionSource.network_decision_source;
    OwnedHandle.owned_handle;
    RawMcpServerIdentity.raw_mcp_server_identity;
    RealtimeFrameChannels.realtime_frame_channels;
    Regex.regex;
    RegisteredEnvironmentId.registered_environment_id;
    RemoteControlClient.remote_control_client;
    RolloutEventMetadata.rollout_event_metadata;
    RolloutImageDb.rollout_image_db;
    SessionModelIdStore.session_model_id_store;
    SqliteConnection.sqlite_connection;
    ThreadBackgroundTerminal.thread_background_terminal;
    ThreadContextIds.thread_context_ids;
    ThreadGuardianAssessment.thread_guardian_assessment;
    ThreadItemPayload.thread_item_payload;
    ThreadSearchOccurrence.thread_search_occurrence;
    ThreadSearchTextRange.thread_search_text_range;
    TurnInput.turn_input;
    UserVerificationCancellationReason.user_verification_cancellation_reason;
    UserVerificationFailureReason.user_verification_failure_reason;
    UserVerificationInvalidRequestReason.user_verification_invalid_request_reason;
    WindowIdWire.window_id_wire;
    WriterLockGuard.writer_lock_guard;
  ]

let checks =
  [
    ( "descriptor count and occurrence total",
      List.length all_descriptors = 60
      && List.fold_left (fun a d -> a + d.cd_occurrences) 0 all_descriptors
         = 104
      && List.length
           (List.sort_uniq String.compare
              (List.map (fun d -> d.cd_name) all_descriptors))
         = 60 );
    ( "descriptor classification counts",
      let count kind =
        List.length (List.filter (fun d -> d.cd_kind = kind) all_descriptors)
      in
      count Owned = 38 && count Alias = 5 && count External = 14
      && count Trait = 3 );
    ( "type shape engine heads",
      head_of_type "Option<Vec<String>>" = "Option"
      && head_of_type "sqlx::SqlitePool" = "SqlitePool"
      && head_of_type "tokio::sync::OnceCell<MemoryStore>" = "OnceCell"
      && head_of_type "&'a str" = "ref"
      && head_of_type "Arc<dyn LogWriteFailureReporter>" = "Arc"
      && head_of_type "[u8; 32]" = "slice/array"
      && head_of_type "(Regex, Regex)" = "tuple" );
    ( "type shape engine depths and flags",
      let s = shape_of_type "Option<Option<ReasoningEffortConfig>>" in
      s.shape_option_depth = 2 && s.shape_generic_depth = 2
      && not s.shape_is_ref
      && (shape_of_type "HashMap<String, SerdeRedactedString>")
           .shape_contains_map
      && (shape_of_type "Vec<ThreadSearchOccurrence>").shape_contains_vec
      && (shape_of_type "Arc<dyn CyberFallbackProgressSink>").shape_is_dyn
      && (shape_of_type "crate::WriterLockGuard").shape_path_qualified );
    ( "type components extraction",
      components_of_type "Option<HashMap<String, SerdeRedactedString>>"
      = [ "Option"; "HashMap"; "String"; "SerdeRedactedString" ]
      && components_of_type "std::os::windows::io::OwnedHandle"
         = [ "OwnedHandle" ]
      && components_of_type "&'a [u8]" = [ "u8" ] );
    ( "reasoning alias bodies",
      reasoning_effort_config_to_string reasoning_effort_config_default
      = "medium"
      && reasoning_effort_config_of_string "xhigh"
         = Ok Cfg.Effort_xhigh
      && reasoning_summary_config_of_string "detailed"
         = Ok Cfg.Summary_detailed
      && (match reasoning_summary_config_of_string "bogus" with
          | Error _ -> true
          | Ok _ -> false) );
    ( "sanitized git url body",
      sanitized_git_url_of_string "https://user:secret@github.com/o/r.git"
      = Ok "https://github.com/o/r.git"
      && sanitized_git_url_of_string "git@github.com:o/r.git"
         = Ok "git@github.com:o/r.git"
      && sanitized_git_url_opt_of_json (J.String "not a url") = None
      && sanitized_git_url_opt_of_json J.Null = None );
    ( "serde redacted string placeholder",
      serde_redacted_string_to_json
        (serde_redacted_string_of_string "hunter2")
      = J.String "[redacted]"
      && serde_redacted_string_of_json (J.String "hunter2")
         = Ok "hunter2" );
    ( "jsonrpc error error codec",
      let e =
        { jee_code = -32602L; jee_data = None; jee_message = "bad" }
      in
      jsonrpc_error_error_of_json (jsonrpc_error_error_to_json e) = Ok e
      && J.find "data" (jsonrpc_error_error_to_json e) = None
      && (match
            jsonrpc_error_error_of_json
              (J.obj
                 [ ("code", J.some (J.int64 1L));
                   ("data", J.some (J.String "x"));
                   ("message", J.some (J.String "m")) ])
          with
          | Ok e2 -> e2.jee_data = Some (J.String "x")
          | Error _ -> false) );
    ( "window id wire untagged arms",
      window_id_wire_of_json (J.int64 3L) = Ok (Window_legacy_number 3L)
      && window_id_wire_to_json (Window_legacy_number 3L) = J.int64 3L
      && (match window_id_wire_of_json (J.String "window007") with
          | Ok (Window_id _) -> true
          | _ -> false)
      && (match window_id_wire_of_json (J.Bool true) with
          | Error _ -> true
          | Ok _ -> false) );
    ( "environment and bedrock wire codecs",
      environment_status_kind_of_string "disconnected"
      = Ok Env_disconnected
      && environment_shell_info_of_json
           (environment_shell_info_to_json
              { esi_name = "zsh"; esi_path = "/bin/zsh" })
         = Ok { esi_name = "zsh"; esi_path = "/bin/zsh" }
      && bedrock_aws_profile_of_json
           (bedrock_aws_profile_to_json
              { bap_name = "dev"; bap_region = None })
         = Ok { bap_name = "dev"; bap_region = None }
      && (match
            bedrock_environment_credential_of_json
              (J.obj
                 [ ("type", J.some (J.String "accessKeys"));
                   ("region", J.some (J.String "us-east-1")) ])
          with
          | Ok c ->
              c.bec_region = Some "us-east-1"
              && J.opt_string
                   (bedrock_environment_credential_to_json c)
                   "type"
                 = Some "accessKeys"
          | Error _ -> false) );
    ( "user verification reason codecs",
      user_verification_cancellation_reason_of_string "userCancelled"
      = Ok Uv_user_cancelled
      && user_verification_failure_reason_to_string Uv_provider_error
         = "providerError"
      && user_verification_invalid_request_reason_of_string "invalidParams"
         = Ok Uv_invalid_params );
    ( "external modelled cells",
      let cell = once_cell_new () in
      once_cell_get cell = None
      && once_cell_set cell 7 = Ok ()
      && once_cell_set cell 8 = Error 8
      && once_cell_get cell = Some 7
      && atomic_i64_fetch_add (atomic_i64_new 40L) 2L = 40L
      && status_code_is_success 204
      && status_code_is_client_error 404
      && status_code_is_server_error 503
      && ignored_any_of_json (J.obj []) = () );
    ( "rollout event metadata default",
      rollout_event_metadata_default.rem_persist_full_mcp_arguments = false
      && rollout_event_metadata_default.rem_rejected_audio_file_ids = [] );
  ]

let check_count = List.length checks
