(* Typed nested EventMsg payloads (T2 protocol, round 3).
   Upstream: codex-rs/protocol/src/protocol.rs (CodexErrorInfo,
   Realtime*, ThreadSettingsSnapshot, ThreadGoal, McpInvocation,
   ExecCommandSource/Status, ExecOutputStream, PatchApplyStatus,
   ReviewTarget/ReviewOutputEvent, Hook* enums + HookRunSummary,
   AgentStatus, CollabAgentRef/CollabAgentStatusEntry,
   SubAgentActivityKind, GuardianResponseAttribution, EngineTiming),
   approvals.rs (Guardian* enums/action, ElicitationRequest/Action),
   mcp.rs (RequestId, CallToolResult, plain_output_text),
   memory_citation.rs, plan_tool.rs, realtime.rs,
   request_permissions.rs, request_user_input.rs, dynamic_tools.rs
   (DynamicToolCallOutputContentItem/Result), response_usage.rs,
   review_format.rs, items.rs (McpAppUi), and
   codex-rs/ext/items/src/{lib,image_generation,sleep,web_search}.rs
   (ExtensionItem), utils/path-uri (RegisteredPath/EnvironmentPathUri).
   Reuse (iron rule): JSON value shape from ococ lib/json.ml via
   Codex_json; base64 codec pattern carried from codex_state_db.ml
   (images.rs STANDARD engine); typed sub-codecs reused from
   Codex_models / Codex_config_types / Codex_approvals wherever the
   upstream type already lives there. Everything else is new because
   it carries codex semantics with no ococ equivalent. No dune
   dependency on the ococ main library.
   Genuinely-opaque upstream fields stay J.t and are marked
   [upstream Value]: TurnModerationMetadata.metadata, McpInvocation
   arguments, CallToolResult content/structured_content/meta,
   WebSearch results, DynamicToolCall arguments, Elicitation _meta /
   requested_schema, ResponseUsageMetadata.metadata, image_metadata. *)

module J = Codex_json
module Cfg = Codex_config_types
module Models = Codex_models
module Approvals = Codex_approvals
module Ids = Codex_ids

(* ---------- small codec helpers (total, fallback style of this lib) -- *)

let str_or j key = Option.value (J.opt_string j key) ~default:""
let opt_str_field key v = (key, J.opt (fun s -> J.String s) v)
let opt_i64_field key v = (key, J.opt J.int64 v)
let str_list_field key xs =
  (key, J.some (J.Array (List.map (fun s -> J.String s) xs)))

let opt_map f j key =
  match J.find key j with
  | None | Some J.Null -> None
  | Some v -> ( match f v with Ok x -> Some x | Error _ -> None)

let list_map f j key =
  List.filter_map
    (fun x -> match f x with Ok v -> Some v | Error _ -> None)
    (J.array_or j key)

(* Round 52 strict codec helpers: serde-form errors instead
   of fallback defaults for constraint-shaped payloads. *)
let ( let* ) = Result.bind

let map_result f xs =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | x :: rest -> (
        match f x with Ok y -> go (y :: acc) rest | Error e -> Error e)
  in
  go [] xs

let req_field_r ctx j key =
  match J.find key j with
  | Some v -> Ok v
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)

let req_string_r ctx j key =
  let* v = req_field_r ctx j key in
  match v with
  | J.String s -> Ok s
  | _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let req_int64_r ctx j key =
  let* v = req_field_r ctx j key in
  match J.as_int64 v with
  | Some i -> Ok i
  | None -> Error (Printf.sprintf "%s.%s: expected i64" ctx key)

let req_enum_r ctx j key of_string =
  let* s = req_string_r ctx j key in
  match of_string s with
  | Some v -> Ok v
  | None ->
      Error (Printf.sprintf "%s.%s: unknown variant `%s`" ctx key s)

(* Option field with serde(default): absent or null is None,
   any other non-string is an error. *)
let default_opt_string_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.String s) -> Ok (Some s)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

(* Option field without serde(default): required but nullable. *)
let req_opt_string_r ctx j key =
  let* v = req_field_r ctx j key in
  match v with
  | J.Null -> Ok None
  | J.String s -> Ok (Some s)
  | _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

(* Option field missing-as-None (serde Option semantics,
   round 57 correction of the required-but-nullable
   overshoot): absent or null is None, wrong type errors. *)
let default_opt_int64_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match J.as_int64 v with
      | Some i -> Ok (Some i)
      | None -> Error (Printf.sprintf "%s.%s: expected i64" ctx key))

let no_duplicate_fields_early_r ctx j keys =
  match j with
  | J.Object fields ->
      let rec go = function
        | [] -> Ok ()
        | key :: rest ->
            if List.length (List.filter (fun (k, _) -> k = key) fields) > 1
            then Error (Printf.sprintf "%s: duplicate field `%s`" ctx key)
            else go rest
      in
      go keys
  | _ -> Error (Printf.sprintf "%s: expected object" ctx)

(* Round 58 strict helpers for realtime payloads: string
   lists and bounded unsigned integers (u32 / u16 / u64
   upstream) are serde-form errors, never zeroed. *)
let req_string_list_r ctx j key =
  let* v = req_field_r ctx j key in
  match v with
  | J.Array xs ->
      map_result
        (function
          | J.String s -> Ok s
          | _ ->
              Error (Printf.sprintf "%s.%s: expected string array" ctx key))
        xs
  | _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let bounded_int64_r ctx key label hi v =
  match J.as_int64 v with
  | Some i when i >= 0L && i <= hi -> Ok i
  | _ -> Error (Printf.sprintf "%s.%s: expected %s" ctx key label)

let req_bounded_int64_r ctx j key label hi =
  let* v = req_field_r ctx j key in
  bounded_int64_r ctx key label hi v

let default_opt_bounded_int64_r ctx j key label hi =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match bounded_int64_r ctx key label hi v with
      | Ok i -> Ok (Some i)
      | Error e -> Error e)

let req_opt_int64_r ctx j key =
  let* v = req_field_r ctx j key in
  match v with
  | J.Null -> Ok None
  | _ -> (
      match J.as_int64 v with
      | Some i -> Ok (Some i)
      | None -> Error (Printf.sprintf "%s.%s: expected i64" ctx key))

let extra_fields j known =
  match j with
  | J.Object fields -> List.filter (fun (k, _) -> not (List.mem k known)) fields
  | _ -> []

let extra_json extra = List.map (fun (k, v) -> (k, J.some v)) extra

(* ---------- Duration (std::time::Duration serde: {secs, nanos}) ----- *)

type duration = { secs : int64; nanos : int64 }

let duration_zero = { secs = 0L; nanos = 0L }

let duration_of_ms ms =
  { secs = Int64.div ms 1000L; nanos = Int64.mul (Int64.rem ms 1000L) 1_000_000L }

let duration_to_ms d =
  Int64.add (Int64.mul d.secs 1000L) (Int64.div d.nanos 1_000_000L)

let duration_to_json d =
  J.obj [ ("secs", J.some (J.int64 d.secs)); ("nanos", J.some (J.int64 d.nanos)) ]

(* Duration::new normalization (unit-test round 13): nanos
   at or above one second carry into secs, so a decoded
   duration re-serializes exactly as upstream would. *)
let duration_normalized secs nanos =
  if nanos >= 1_000_000_000L then
    {
      secs = Int64.add secs (Int64.div nanos 1_000_000_000L);
      nanos = Int64.rem nanos 1_000_000_000L;
    }
  else { secs; nanos }

let duration_of_json j =
  Ok
    (duration_normalized
       (J.int64_or j "secs" 0L)
       (J.int64_or j "nanos" 0L))

(* ---------- base64 (serde_with::base64::Base64, STANDARD, padded) --- *)

let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode data =
  let n = String.length data in
  let buf = Buffer.create (((n + 2) / 3) * 4) in
  let rec go i =
    if i < n then begin
      let b0 = Char.code data.[i] in
      let b1 = if i + 1 < n then Char.code data.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code data.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[b0 lsr 2];
      Buffer.add_char buf base64_alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then base64_alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
         else '=');
      Buffer.add_char buf (if i + 2 < n then base64_alphabet.[b2 land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let base64_decode s =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let n = String.length s in
  if n mod 4 <> 0 then Error "invalid base64 length"
  else begin
    let buf = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Ok (Buffer.contents buf)
      else
        let pad = if s.[i + 3] = '=' then if s.[i + 2] = '=' then 2 else 1 else 0 in
        let v k = if s.[i + k] = '=' then 0 else value s.[i + k] in
        let a, b, c, d = (v 0, v 1, v 2, v 3) in
        if a < 0 || b < 0 || c < 0 || d < 0 then Error "invalid base64 character"
        else begin
          Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
          if pad < 2 then Buffer.add_char buf (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
          if pad < 1 then Buffer.add_char buf (Char.chr (((c land 3) lsl 6) lor d));
          go (i + 4)
        end
    in
    go 0
  end

(* ---------- path-uri types (utils/path-uri) -------------------------- *)

(* PathUri: canonical typed form in Codex_path_uri (round 4:
   utils/path-uri full parse/validation/join/convention semantics).
   LegacyAppPathString still serializes as a plain string
   (api_path_string.rs rendering subset in Codex_path_uri). *)
module Path_uri = Codex_path_uri

type path_uri = Path_uri.path_uri
type legacy_app_path_string = string

(* RegisteredPath { environment_id, path: PathUri }: canonical in
   Codex_path_uri, aliased via Codex_approvals *)
type registered_path = Approvals.registered_path = {
  rp_environment_id : string;
  rp_path : path_uri;
}

let registered_path_to_json = Approvals.registered_path_to_json
let registered_path_of_json = Approvals.registered_path_of_json

(* EnvironmentPathUri: env://<registered-id>/<path>, typed record
   (round 4; was wire string). Parse/validation/resolve in
   Codex_path_uri. *)
type environment_path_uri = Path_uri.environment_path_uri

let environment_path_uri_supports_owner =
  Path_uri.environment_path_uri_supports_owner

let environment_path_uri_supports_remote_owner =
  Path_uri.environment_path_uri_supports_remote_owner

let path_uri_to_string = Path_uri.path_uri_to_string
let path_uri_parse = Path_uri.path_uri_parse

(* total codec in this library's fallback style; strict parse is
   Path_uri.path_uri_parse *)
let path_uri_of_json_string s =
  match Path_uri.path_uri_parse s with
  | Ok u -> u
  | Error _ -> Path_uri.from_abs_path "/"

let environment_path_uri_to_string = Path_uri.environment_path_uri_to_string
let environment_path_uri_of_string = Path_uri.environment_path_uri_of_string

(* ---------- RequestId (mcp.rs, untagged string|integer) -------------- *)

type request_id = Request_id_string of string | Request_id_integer of int64

let request_id_to_json = function
  | Request_id_string s -> J.String s
  | Request_id_integer i -> J.int64 i

let request_id_of_json = function
  | J.String s -> Ok (Request_id_string s)
  | J.Number _ as j -> (
      match J.as_int64 j with
      | Some i -> Ok (Request_id_integer i)
      | None -> Error "request_id: expected string or integer")
  | _ -> Error "request_id: expected string or integer"

let request_id_display = function
  | Request_id_string s -> s
  | Request_id_integer i -> Int64.to_string i

(* ---------- CodexErrorInfo (protocol.rs, snake_case) ----------------- *)

type non_steerable_turn_kind = Non_steerable_review | Non_steerable_compact

let non_steerable_turn_kind_to_string = function
  | Non_steerable_review -> "review"
  | Non_steerable_compact -> "compact"

let non_steerable_turn_kind_of_string = function
  | "review" -> Some Non_steerable_review
  | "compact" -> Some Non_steerable_compact
  | _ -> None

type codex_error_info =
  | Err_context_window_exceeded
  | Err_session_budget_exceeded
  | Err_usage_limit_exceeded
  | Err_api_key_spend_limit_exceeded
  | Err_project_spend_limit_exceeded
  | Err_organization_spend_limit_exceeded
  | Err_gateway_spend_limit_exceeded
  | Err_rate_limit_exceeded
  | Err_flex_unavailable
  | Err_server_overloaded
  | Err_model_not_found
  | Err_policy_capacity_unavailable
  | Err_inference_hook_denied
  | Err_cyber_policy
  | Err_bio_policy
  | Err_misalignment_policy_violation
  | Err_too_many_denials
  | Err_http_connection_failed of { http_status_code : int64 option }
  | Err_response_stream_connection_failed of { http_status_code : int64 option }
  | Err_internal_server_error
  | Err_unauthorized
  | Err_bad_request
  | Err_invalid_prompt
  | Err_sandbox_error
  | Err_response_stream_disconnected of { http_status_code : int64 option }
  | Err_response_too_many_failed_attempts of { http_status_code : int64 option }
  | Err_active_turn_not_steerable of { turn_kind : non_steerable_turn_kind }
  | Err_thread_rollback_failed (* legacy rollouts *)
  | Err_other

let codex_error_info_tag = function
  | Err_context_window_exceeded -> "context_window_exceeded"
  | Err_session_budget_exceeded -> "session_budget_exceeded"
  | Err_usage_limit_exceeded -> "usage_limit_exceeded"
  | Err_api_key_spend_limit_exceeded -> "api_key_spend_limit_exceeded"
  | Err_project_spend_limit_exceeded -> "project_spend_limit_exceeded"
  | Err_organization_spend_limit_exceeded -> "organization_spend_limit_exceeded"
  | Err_gateway_spend_limit_exceeded -> "gateway_spend_limit_exceeded"
  | Err_rate_limit_exceeded -> "rate_limit_exceeded"
  | Err_flex_unavailable -> "flex_unavailable"
  | Err_server_overloaded -> "server_overloaded"
  | Err_model_not_found -> "model_not_found"
  | Err_policy_capacity_unavailable -> "policy_capacity_unavailable"
  | Err_inference_hook_denied -> "inference_hook_denied"
  | Err_cyber_policy -> "cyber_policy"
  | Err_bio_policy -> "bio_policy"
  | Err_misalignment_policy_violation -> "misalignment_policy_violation"
  | Err_too_many_denials -> "too_many_denials"
  | Err_http_connection_failed _ -> "http_connection_failed"
  | Err_response_stream_connection_failed _ -> "response_stream_connection_failed"
  | Err_internal_server_error -> "internal_server_error"
  | Err_unauthorized -> "unauthorized"
  | Err_bad_request -> "bad_request"
  | Err_invalid_prompt -> "invalid_prompt"
  | Err_sandbox_error -> "sandbox_error"
  | Err_response_stream_disconnected _ -> "response_stream_disconnected"
  | Err_response_too_many_failed_attempts _ -> "response_too_many_failed_attempts"
  | Err_active_turn_not_steerable _ -> "active_turn_not_steerable"
  | Err_thread_rollback_failed -> "thread_rollback_failed"
  | Err_other -> "other"

(* Externally tagged serde: unit variants are bare strings, struct
   variants are {"tag": {...}}. *)
let codex_error_info_to_json e =
  let status tag code =
    J.obj
      [
        ( tag,
          J.some
            (J.obj
               [
                 ( "http_status_code",
                   J.some
                     (match code with None -> J.Null | Some i -> J.int64 i) );
               ]) );
      ]
  in
  match e with
  | Err_http_connection_failed { http_status_code } ->
      status "http_connection_failed" http_status_code
  | Err_response_stream_connection_failed { http_status_code } ->
      status "response_stream_connection_failed" http_status_code
  | Err_response_stream_disconnected { http_status_code } ->
      status "response_stream_disconnected" http_status_code
  | Err_response_too_many_failed_attempts { http_status_code } ->
      status "response_too_many_failed_attempts" http_status_code
  | Err_active_turn_not_steerable { turn_kind } ->
      J.obj
        [
          ( "active_turn_not_steerable",
            J.some
              (J.obj
                 [
                   ( "turn_kind",
                     J.some (J.String (non_steerable_turn_kind_to_string turn_kind)) );
                 ]) );
        ]
  | _ -> J.String (codex_error_info_tag e)

let codex_error_info_of_json = function
  | J.String s -> (
      match s with
      | "context_window_exceeded" -> Ok Err_context_window_exceeded
      | "session_budget_exceeded" -> Ok Err_session_budget_exceeded
      | "usage_limit_exceeded" -> Ok Err_usage_limit_exceeded
      | "api_key_spend_limit_exceeded" -> Ok Err_api_key_spend_limit_exceeded
      | "project_spend_limit_exceeded" -> Ok Err_project_spend_limit_exceeded
      | "organization_spend_limit_exceeded" -> Ok Err_organization_spend_limit_exceeded
      | "gateway_spend_limit_exceeded" -> Ok Err_gateway_spend_limit_exceeded
      | "rate_limit_exceeded" -> Ok Err_rate_limit_exceeded
      | "flex_unavailable" -> Ok Err_flex_unavailable
      | "server_overloaded" -> Ok Err_server_overloaded
      | "model_not_found" -> Ok Err_model_not_found
      | "policy_capacity_unavailable" -> Ok Err_policy_capacity_unavailable
      | "inference_hook_denied" -> Ok Err_inference_hook_denied
      | "cyber_policy" -> Ok Err_cyber_policy
      | "bio_policy" -> Ok Err_bio_policy
      | "misalignment_policy_violation" -> Ok Err_misalignment_policy_violation
      | "too_many_denials" -> Ok Err_too_many_denials
      | "internal_server_error" -> Ok Err_internal_server_error
      | "unauthorized" -> Ok Err_unauthorized
      | "bad_request" -> Ok Err_bad_request
      | "invalid_prompt" -> Ok Err_invalid_prompt
      | "sandbox_error" -> Ok Err_sandbox_error
      | "thread_rollback_failed" -> Ok Err_thread_rollback_failed
      | "other" -> Ok Err_other
      (* codex_error_info.rs: serde(other) - an unknown future tag
         decodes as Other so enclosing records stay readable. A known
         struct-variant tag spelled as a bare string is NOT unknown:
         the wire enum rejects it (invalid type: unit variant). *)
      | "http_connection_failed" | "response_stream_connection_failed"
      | "response_stream_disconnected" | "response_too_many_failed_attempts"
      | "active_turn_not_steerable" ->
          Error "codex_error_info: struct variant requires an object payload"
      | _unknown_future_tag -> Ok Err_other)
  | J.Object [ (tag, body) ] -> (
      (* Known payloads stay strict (unit-test round 10): the
         payload is a derive struct, so a non-object payload
         and a duplicated known field error instead of
         resolving first-wins or as an absent Option;
         http_status_code must be null or a u16 when present
         (missing Option field = None); unknown fields inside
         the payload are ignored (no deny_unknown). *)
      let duplicate_known name =
        match body with
        | J.Object fields ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1
        | _ -> false
      in
      let payload_is_object =
        match body with J.Object _ -> true | _ -> false
      in
      let code_result =
        if not payload_is_object then
          Error "codex_error_info: struct variant payload must be an object"
        else if duplicate_known "http_status_code" then
          Error "codex_error_info: duplicate field `http_status_code`"
        else
          match J.find "http_status_code" body with
          | None | Some J.Null -> Ok None
          | Some v -> (
              match J.as_int64 v with
              | Some i when i >= 0L && i <= 65535L -> Ok (Some i)
              | _ ->
                  Error
                    "codex_error_info: http_status_code must be a u16 or null")
      in
      let with_code make =
        match code_result with Ok code -> Ok (make code) | Error e -> Error e
      in
      match tag with
      | "http_connection_failed" ->
          with_code (fun code -> Err_http_connection_failed { http_status_code = code })
      | "response_stream_connection_failed" ->
          with_code (fun code ->
              Err_response_stream_connection_failed { http_status_code = code })
      | "response_stream_disconnected" ->
          with_code (fun code ->
              Err_response_stream_disconnected { http_status_code = code })
      | "response_too_many_failed_attempts" ->
          with_code (fun code ->
              Err_response_too_many_failed_attempts { http_status_code = code })
      | "active_turn_not_steerable" -> (
          if not payload_is_object then
            Error "codex_error_info: struct variant payload must be an object"
          else if duplicate_known "turn_kind" then
            Error "codex_error_info: duplicate field `turn_kind`"
          else
            match
              Option.bind (J.opt_string body "turn_kind")
                non_steerable_turn_kind_of_string
            with
            | Some turn_kind -> Ok (Err_active_turn_not_steerable { turn_kind })
            | None -> Error "codex_error_info: bad turn_kind")
      (* {"other": payload} is rejected upstream (the probe excludes
         "other" and the unit variant rejects a payload); a unit
         variant with a payload is likewise invalid. Only a truly
         unknown single-key tag drops its payload into Other. *)
      | "other" | "context_window_exceeded" | "session_budget_exceeded"
      | "usage_limit_exceeded" | "api_key_spend_limit_exceeded"
      | "project_spend_limit_exceeded" | "organization_spend_limit_exceeded"
      | "gateway_spend_limit_exceeded" | "rate_limit_exceeded"
      | "flex_unavailable" | "server_overloaded" | "model_not_found"
      | "policy_capacity_unavailable" | "inference_hook_denied" | "cyber_policy"
      | "bio_policy" | "misalignment_policy_violation" | "too_many_denials"
      | "internal_server_error" | "unauthorized" | "bad_request"
      | "invalid_prompt" | "sandbox_error" | "thread_rollback_failed" ->
          Error "codex_error_info: unit variant must not carry a payload"
      | _unknown_future_tag -> Ok Err_other)
  | _ -> Error "codex_error_info: expected string or single-key object"

let codex_error_info_is_usage_limit = function
  | Err_usage_limit_exceeded | Err_api_key_spend_limit_exceeded
  | Err_project_spend_limit_exceeded | Err_organization_spend_limit_exceeded
  | Err_gateway_spend_limit_exceeded ->
      true
  | _ -> false

let codex_error_info_affects_turn_status = function
  | Err_thread_rollback_failed | Err_active_turn_not_steerable _ -> false
  | _ -> true

(* MisalignmentErrorDetails / MisalignmentSteer (protocol.rs;
   ErrorEvent.misalignment is serde(skip): live only, never rollout) *)
type misalignment_steer = { steer_message : string }

type misalignment_error_details = {
  med_error_type : string option;
  med_detailed_explanation : string option;
  med_steer : misalignment_steer option;
  med_review_target : string option;
}

let misalignment_error_details_to_json d =
  J.obj
    [
      opt_str_field "error_type" d.med_error_type;
      opt_str_field "detailed_explanation" d.med_detailed_explanation;
      ( "steer",
        J.opt
          (fun s -> J.obj [ ("message", J.some (J.String s.steer_message)) ])
          d.med_steer );
      opt_str_field "review_target" d.med_review_target;
    ]

let misalignment_error_details_of_json j =
  Ok
    {
      med_error_type = J.opt_string j "error_type";
      med_detailed_explanation = J.opt_string j "detailed_explanation";
      med_steer =
        (match J.find "steer" j with
         | Some (J.Object _ as s) -> Some { steer_message = str_or s "message" }
         | _ -> None);
      med_review_target = J.opt_string j "review_target";
    }

(* ---------- MemoryCitation (memory_citation.rs, camelCase) ----------- *)

type memory_citation_entry = {
  mce_path : string;
  mce_line_start : int64;
  mce_line_end : int64;
  mce_note : string;
}

type memory_citation = {
  mc_entries : memory_citation_entry list;
  mc_rollout_ids : string list;
}

let memory_citation_to_json c =
  J.obj
    [
      ( "entries",
        J.some
          (J.Array
             (List.map
                (fun e ->
                  J.obj
                    [
                      ("path", J.some (J.String e.mce_path));
                      ("lineStart", J.some (J.int64 e.mce_line_start));
                      ("lineEnd", J.some (J.int64 e.mce_line_end));
                      ("note", J.some (J.String e.mce_note));
                    ])
                c.mc_entries)) );
      str_list_field "rolloutIds" c.mc_rollout_ids;
    ]

(* Strict serde form (round 73): entries / rolloutIds are
   required, entry path / note required Strings and
   lineStart / lineEnd u32, duplicate known fields error;
   unknown fields ignored (no deny_unknown_fields). *)
let memory_citation_of_json j =
  let ctx = "MemoryCitation" in
  let* () = no_duplicate_fields_early_r ctx j [ "entries"; "rolloutIds" ] in
  let* entries = req_field_r ctx j "entries" in
  let* mc_entries =
    match entries with
    | J.Array xs ->
        map_result
          (fun e ->
            let ectx = "MemoryCitationEntry" in
            let* () =
              no_duplicate_fields_early_r ectx e
                [ "path"; "lineStart"; "lineEnd"; "note" ]
            in
            let* mce_path = req_string_r ectx e "path" in
            let* mce_line_start =
              req_bounded_int64_r ectx e "lineStart" "u32" 4294967295L
            in
            let* mce_line_end =
              req_bounded_int64_r ectx e "lineEnd" "u32" 4294967295L
            in
            let* mce_note = req_string_r ectx e "note" in
            Ok { mce_path; mce_line_start; mce_line_end; mce_note })
          xs
    | _ -> Error (ctx ^ ".entries: expected array")
  in
  let* mc_rollout_ids = req_string_list_r ctx j "rolloutIds" in
  Ok { mc_entries; mc_rollout_ids }

(* ---------- Realtime (protocol.rs + realtime.rs) --------------------- *)

type realtime_conversation_version = Realtime_v1 | Realtime_v2 | Realtime_v3

let realtime_conversation_version_to_string = function
  | Realtime_v1 -> "v1"
  | Realtime_v2 -> "v2"
  | Realtime_v3 -> "v3"

let realtime_conversation_version_of_string = function
  | "v1" -> Some Realtime_v1
  | "v2" -> Some Realtime_v2
  | "v3" -> Some Realtime_v3
  | _ -> None

let realtime_conversation_version_default = Realtime_v2

type codex_response_handoff_mode =
  | Handoff_thinking
  | Handoff_commentary
  | Handoff_bem_tags

let codex_response_handoff_mode_to_string = function
  | Handoff_thinking -> "thinking"
  | Handoff_commentary -> "commentary"
  | Handoff_bem_tags -> "bemTags"

type realtime_voice =
  | Voice_alloy | Voice_arbor | Voice_ash | Voice_aube | Voice_ballad
  | Voice_breeze | Voice_bubbie | Voice_cedar | Voice_coral | Voice_cove
  | Voice_echo | Voice_ember | Voice_haetsal | Voice_hanul | Voice_himari
  | Voice_juniper | Voice_leher | Voice_maple | Voice_marin | Voice_miko
  | Voice_neer | Voice_porto | Voice_rindo | Voice_rio | Voice_rivage
  | Voice_sage | Voice_selva | Voice_shimmer | Voice_sol | Voice_sonna
  | Voice_spruce | Voice_tinta | Voice_vale | Voice_verse | Voice_viola

let realtime_voice_to_string = function
  | Voice_alloy -> "alloy" | Voice_arbor -> "arbor" | Voice_ash -> "ash"
  | Voice_aube -> "aube" | Voice_ballad -> "ballad" | Voice_breeze -> "breeze"
  | Voice_bubbie -> "bubbie" | Voice_cedar -> "cedar" | Voice_coral -> "coral"
  | Voice_cove -> "cove" | Voice_echo -> "echo" | Voice_ember -> "ember"
  | Voice_haetsal -> "haetsal" | Voice_hanul -> "hanul" | Voice_himari -> "himari"
  | Voice_juniper -> "juniper" | Voice_leher -> "leher" | Voice_maple -> "maple"
  | Voice_marin -> "marin" | Voice_miko -> "miko" | Voice_neer -> "neer"
  | Voice_porto -> "porto" | Voice_rindo -> "rindo" | Voice_rio -> "rio"
  | Voice_rivage -> "rivage" | Voice_sage -> "sage" | Voice_selva -> "selva"
  | Voice_shimmer -> "shimmer" | Voice_sol -> "sol" | Voice_sonna -> "sonna"
  | Voice_spruce -> "spruce" | Voice_tinta -> "tinta" | Voice_vale -> "vale"
  | Voice_verse -> "verse" | Voice_viola -> "viola"

let realtime_voice_of_string = function
  | "alloy" -> Some Voice_alloy | "arbor" -> Some Voice_arbor
  | "ash" -> Some Voice_ash | "aube" -> Some Voice_aube
  | "ballad" -> Some Voice_ballad | "breeze" -> Some Voice_breeze
  | "bubbie" -> Some Voice_bubbie | "cedar" -> Some Voice_cedar
  | "coral" -> Some Voice_coral | "cove" -> Some Voice_cove
  | "echo" -> Some Voice_echo | "ember" -> Some Voice_ember
  | "haetsal" -> Some Voice_haetsal | "hanul" -> Some Voice_hanul
  | "himari" -> Some Voice_himari | "juniper" -> Some Voice_juniper
  | "leher" -> Some Voice_leher | "maple" -> Some Voice_maple
  | "marin" -> Some Voice_marin | "miko" -> Some Voice_miko
  | "neer" -> Some Voice_neer | "porto" -> Some Voice_porto
  | "rindo" -> Some Voice_rindo | "rio" -> Some Voice_rio
  | "rivage" -> Some Voice_rivage | "sage" -> Some Voice_sage
  | "selva" -> Some Voice_selva | "shimmer" -> Some Voice_shimmer
  | "sol" -> Some Voice_sol | "sonna" -> Some Voice_sonna
  | "spruce" -> Some Voice_spruce | "tinta" -> Some Voice_tinta
  | "vale" -> Some Voice_vale | "verse" -> Some Voice_verse
  | "viola" -> Some Voice_viola
  | _ -> None

type realtime_voices_list = {
  voices_v1 : realtime_voice list;
  voices_v2 : realtime_voice list;
  voices_v3 : realtime_voice list;
  voices_default_v1 : realtime_voice;
  voices_default_v2 : realtime_voice;
}

let realtime_voices_list_builtin =
  {
    voices_v1 =
      [ Voice_juniper; Voice_maple; Voice_spruce; Voice_ember; Voice_vale;
        Voice_breeze; Voice_arbor; Voice_sol; Voice_cove ];
    voices_v2 =
      [ Voice_alloy; Voice_ash; Voice_ballad; Voice_coral; Voice_echo;
        Voice_sage; Voice_shimmer; Voice_verse; Voice_marin; Voice_cedar ];
    voices_v3 =
      [ Voice_juniper; Voice_maple; Voice_spruce; Voice_ember; Voice_vale;
        Voice_breeze; Voice_arbor; Voice_sol; Voice_cove; Voice_marin;
        Voice_aube; Voice_bubbie; Voice_haetsal; Voice_hanul; Voice_himari;
        Voice_leher; Voice_miko; Voice_neer; Voice_porto; Voice_rindo;
        Voice_rio; Voice_rivage; Voice_selva; Voice_sonna; Voice_tinta;
        Voice_viola ];
    voices_default_v1 = Voice_cove;
    voices_default_v2 = Voice_marin;
  }

let realtime_voices_list_to_json v =
  let voices xs =
    J.Array (List.map (fun x -> J.String (realtime_voice_to_string x)) xs)
  in
  J.obj
    [
      ("v1", J.some (voices v.voices_v1));
      ("v2", J.some (voices v.voices_v2));
      ("v3", J.some (voices v.voices_v3));
      ("defaultV1", J.some (J.String (realtime_voice_to_string v.voices_default_v1)));
      ("defaultV2", J.some (J.String (realtime_voice_to_string v.voices_default_v2)));
    ]

(* Round 58 strict serde form: v1 / v2 / defaultV1 /
   defaultV2 are required (unknown voice spellings are
   errors, never dropped or defaulted); only v3 carries
   serde(default). Duplicate known fields are errors. *)
let realtime_voices_list_of_json j =
  let ctx = "RealtimeVoicesList" in
  let voice_list key =
    let* xs = req_string_list_r ctx j key in
    map_result
      (fun s ->
        match realtime_voice_of_string s with
        | Some v -> Ok v
        | None ->
            Error (Printf.sprintf "%s.%s: unknown variant `%s`" ctx key s))
      xs
  in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "v1"; "v2"; "v3"; "defaultV1"; "defaultV2" ]
  in
  let* voices_v1 = voice_list "v1" in
  let* voices_v2 = voice_list "v2" in
  let* voices_v3 =
    match J.find "v3" j with None -> Ok [] | Some _ -> voice_list "v3"
  in
  let* voices_default_v1 =
    req_enum_r ctx j "defaultV1" realtime_voice_of_string
  in
  let* voices_default_v2 =
    req_enum_r ctx j "defaultV2" realtime_voice_of_string
  in
  Ok
    { voices_v1; voices_v2; voices_v3; voices_default_v1; voices_default_v2 }

(* realtime.rs item content (rollout-persisted realtime thread item) *)
type realtime_transcript_role = Transcript_user | Transcript_assistant

let realtime_transcript_role_to_string = function
  | Transcript_user -> "user"
  | Transcript_assistant -> "assistant"

let realtime_transcript_role_of_string = function
  | "user" -> Some Transcript_user
  | "assistant" -> Some Transcript_assistant
  | _ -> None

type realtime_handoff_mode = Realtime_handoff_start | Realtime_handoff_steer

let realtime_handoff_mode_to_string = function
  | Realtime_handoff_start -> "start"
  | Realtime_handoff_steer -> "steer"

let realtime_handoff_mode_of_string = function
  | "start" -> Some Realtime_handoff_start
  | "steer" -> Some Realtime_handoff_steer
  | _ -> None

type session_input_reason = Session_input_chunk | Session_input_session_end

let session_input_reason_to_string = function
  | Session_input_chunk -> "chunk"
  | Session_input_session_end -> "session_end"

let session_input_reason_of_string = function
  | "chunk" -> Some Session_input_chunk
  | "session_end" -> Some Session_input_session_end
  | _ -> None

type realtime_session_outcome = Realtime_ended | Realtime_failed

let realtime_session_outcome_to_string = function
  | Realtime_ended -> "ended"
  | Realtime_failed -> "failed"

let realtime_session_outcome_of_string = function
  | "ended" -> Some Realtime_ended
  | "failed" -> Some Realtime_failed
  | _ -> None

type bem_item_presentation =
  | Bem_whole_item
  | Bem_inline_markdown
  | Bem_inline_visualization of { index : int64 }

let bem_item_presentation_to_json = function
  | Bem_whole_item -> J.obj [ ("type", J.some (J.String "whole_item")) ]
  | Bem_inline_markdown -> J.obj [ ("type", J.some (J.String "inline_markdown")) ]
  | Bem_inline_visualization { index } ->
      J.obj
        [
          ("type", J.some (J.String "inline_visualization"));
          ("index", J.some (J.int64 index));
        ]

let bem_item_presentation_of_json j =
  let ctx = "BemItemPresentation" in
  let* () = no_duplicate_fields_early_r ctx j [ "type"; "index" ] in
  match J.opt_string j "type" with
  | Some "whole_item" -> Ok Bem_whole_item
  | Some "inline_markdown" -> Ok Bem_inline_markdown
  | Some "inline_visualization" ->
      let* index = req_bounded_int64_r ctx j "index" "u32" 4294967295L in
      Ok (Bem_inline_visualization { index })
  | Some other -> Error (Printf.sprintf "unknown bem presentation: %s" other)
  | None -> Error "bem_item_presentation: missing type"

type realtime_voice_transcript = {
  rvt_role : realtime_transcript_role;
  rvt_text : string;
}

type realtime_item_content =
  | Realtime_session_started
  | Realtime_frame of { voice_transcript : realtime_voice_transcript }
  | Realtime_transcript_segment of {
      role : realtime_transcript_role;
      text : string;
    }
  | Realtime_bem_item_promoted of {
      turn_id : string;
      item_id : string;
      presentation : bem_item_presentation;
    }
  | Realtime_session_closed of {
      outcome : realtime_session_outcome;
      final_frame_sequence : int64 option;
    }
  | Realtime_turn_input_accepted of {
      handoff_id : string;
      turn_id : string;
      mode : realtime_handoff_mode;
      source_event_ids : string list;
      input_item_id : string;
      input : string;
    }
  | Realtime_session_input_saved of {
      reason : session_input_reason;
      source_event_ids : string list;
      input_item_id : string;
      input : string;
    }

type realtime_item = {
  ri_id : string;
  ri_realtime_session_id : string;
  ri_observed_at_ms : int64 option;
  ri_content : realtime_item_content;
}

let realtime_item_content_fields = function
  | Realtime_session_started -> [ ("type", J.some (J.String "realtime_session_started")) ]
  | Realtime_frame { voice_transcript } ->
      [
        ("type", J.some (J.String "frame"));
        ( "channels",
          J.some
            (J.obj
               [
                 ( "voice_transcript",
                   J.some
                     (J.obj
                        [
                          ( "role",
                            J.some
                              (J.String
                                 (realtime_transcript_role_to_string
                                    voice_transcript.rvt_role)) );
                          ("text", J.some (J.String voice_transcript.rvt_text));
                        ]) );
               ]) );
      ]
  | Realtime_transcript_segment { role; text } ->
      [
        ("type", J.some (J.String "transcript_segment"));
        ("role", J.some (J.String (realtime_transcript_role_to_string role)));
        ("text", J.some (J.String text));
      ]
  | Realtime_bem_item_promoted { turn_id; item_id; presentation } ->
      [
        ("type", J.some (J.String "bem_item_promoted"));
        ("turn_id", J.some (J.String turn_id));
        ("item_id", J.some (J.String item_id));
        ("presentation", J.some (bem_item_presentation_to_json presentation));
      ]
  | Realtime_session_closed { outcome; final_frame_sequence } ->
      [
        ("type", J.some (J.String "realtime_session_closed"));
        ("outcome", J.some (J.String (realtime_session_outcome_to_string outcome)));
        opt_i64_field "final_frame_sequence" final_frame_sequence;
      ]
  | Realtime_turn_input_accepted
      { handoff_id; turn_id; mode; source_event_ids; input_item_id; input } ->
      [
        ("type", J.some (J.String "turn_input_accepted"));
        ("handoff_id", J.some (J.String handoff_id));
        ("turn_id", J.some (J.String turn_id));
        ("mode", J.some (J.String (realtime_handoff_mode_to_string mode)));
        str_list_field "source_event_ids" source_event_ids;
        ("input_item_id", J.some (J.String input_item_id));
        ("input", J.some (J.String input));
      ]
  | Realtime_session_input_saved { reason; source_event_ids; input_item_id; input } ->
      [
        ("type", J.some (J.String "session_input_saved"));
        ("reason", J.some (J.String (session_input_reason_to_string reason)));
        str_list_field "source_event_ids" source_event_ids;
        ("input_item_id", J.some (J.String input_item_id));
        ("input", J.some (J.String input));
      ]

let realtime_item_to_json item =
  J.obj
    ([
       ("id", J.some (J.String item.ri_id));
       ("realtime_session_id", J.some (J.String item.ri_realtime_session_id));
       opt_i64_field "observed_at_ms" item.ri_observed_at_ms;
     ]
    @ realtime_item_content_fields item.ri_content)

(* Round 58 strict serde form: identity fields are
   required (never fabricated empty), content-arm fields
   and enum spellings are strict, final_frame_sequence is
   u64, observed_at_ms keeps its serde(default) only when
   absent, duplicate known fields are errors. *)
let realtime_item_of_json j =
  let ctx = "RealtimeItem" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "id"; "realtime_session_id"; "observed_at_ms"; "type"; "channels";
        "role"; "text"; "turn_id"; "item_id"; "presentation"; "outcome";
        "final_frame_sequence"; "handoff_id"; "mode"; "source_event_ids";
        "input_item_id"; "input"; "reason" ]
  in
  let* ri_id = req_string_r ctx j "id" in
  let* ri_realtime_session_id = req_string_r ctx j "realtime_session_id" in
  let* ri_observed_at_ms = default_opt_int64_r ctx j "observed_at_ms" in
  let* ri_content =
    match J.opt_string j "type" with
    | Some "realtime_session_started" -> Ok Realtime_session_started
    | Some "frame" -> (
        (* RealtimeFrameChannels.voice_transcript is required:
           an empty channels object is a decode error upstream,
           not a defaulted empty transcript. *)
        let* channels = req_field_r ctx j "channels" in
        let* () =
          no_duplicate_fields_early_r "RealtimeFrameChannels" channels
            [ "voice_transcript" ]
        in
        let* vt = req_field_r "RealtimeFrameChannels" channels "voice_transcript" in
        let* () =
          no_duplicate_fields_early_r "RealtimeVoiceTranscript" vt
            [ "role"; "text" ]
        in
        let* rvt_role =
          req_enum_r "RealtimeVoiceTranscript" vt "role"
            realtime_transcript_role_of_string
        in
        let* rvt_text = req_string_r "RealtimeVoiceTranscript" vt "text" in
        Ok (Realtime_frame { voice_transcript = { rvt_role; rvt_text } }))
    | Some "transcript_segment" ->
        let* role =
          req_enum_r ctx j "role" realtime_transcript_role_of_string
        in
        let* text = req_string_r ctx j "text" in
        Ok (Realtime_transcript_segment { role; text })
    | Some "bem_item_promoted" ->
        let* turn_id = req_string_r ctx j "turn_id" in
        let* item_id = req_string_r ctx j "item_id" in
        let* presentation_json = req_field_r ctx j "presentation" in
        let* presentation = bem_item_presentation_of_json presentation_json in
        Ok (Realtime_bem_item_promoted { turn_id; item_id; presentation })
    | Some "realtime_session_closed" ->
        let* outcome =
          req_enum_r ctx j "outcome" realtime_session_outcome_of_string
        in
        let* final_frame_sequence =
          default_opt_bounded_int64_r ctx j "final_frame_sequence" "u64"
            Int64.max_int
        in
        Ok (Realtime_session_closed { outcome; final_frame_sequence })
    | Some "turn_input_accepted" ->
        let* handoff_id = req_string_r ctx j "handoff_id" in
        let* turn_id = req_string_r ctx j "turn_id" in
        let* mode = req_enum_r ctx j "mode" realtime_handoff_mode_of_string in
        let* source_event_ids = req_string_list_r ctx j "source_event_ids" in
        let* input_item_id = req_string_r ctx j "input_item_id" in
        let* input = req_string_r ctx j "input" in
        Ok
          (Realtime_turn_input_accepted
             { handoff_id; turn_id; mode; source_event_ids; input_item_id;
               input })
    | Some "session_input_saved" ->
        let* reason =
          req_enum_r ctx j "reason" session_input_reason_of_string
        in
        let* source_event_ids = req_string_list_r ctx j "source_event_ids" in
        let* input_item_id = req_string_r ctx j "input_item_id" in
        let* input = req_string_r ctx j "input" in
        Ok
          (Realtime_session_input_saved
             { reason; source_event_ids; input_item_id; input })
    | Some other -> Error (Printf.sprintf "unknown realtime item content: %s" other)
    | None -> Error "realtime_item: missing type"
  in
  Ok { ri_id; ri_realtime_session_id; ri_observed_at_ms; ri_content }

(* RealtimeEvent (protocol.rs; externally tagged, PascalCase variants) *)
type realtime_audio_frame = {
  raf_data : string;
  raf_sample_rate : int64;
  raf_num_channels : int64;
  raf_samples_per_channel : int64 option;
  raf_item_id : string option;
}

type realtime_transcript_entry = { rte_role : string; rte_text : string }

type realtime_event =
  | Rt_session_updated of {
      realtime_session_id : string;
      instructions : string option;
    }
  | Rt_input_audio_speech_started of { item_id : string option }
  | Rt_input_transcript_delta of { delta : string }
  | Rt_input_transcript_done of { text : string }
  | Rt_output_transcript_delta of { delta : string }
  | Rt_output_transcript_done of { text : string }
  | Rt_audio_out of realtime_audio_frame
  | Rt_response_created of { response_id : string option }
  | Rt_response_cancelled of { response_id : string option }
  | Rt_response_done of { response_id : string option }
  | Rt_conversation_item_added of J.t (* upstream Value *)
  | Rt_conversation_item_done of { item_id : string }
  | Rt_history_item_started of realtime_item
  | Rt_history_transcript_delta of { item_id : string; delta : string }
  | Rt_history_item_completed of realtime_item
  | Rt_handoff_requested of {
      handoff_id : string;
      item_id : string;
      input_transcript : string;
      active_transcript : realtime_transcript_entry list;
    }
  | Rt_noop_requested of { call_id : string; item_id : string }
  | Rt_error of string

let realtime_audio_frame_to_json f =
  J.obj
    [
      ("data", J.some (J.String f.raf_data));
      ("sample_rate", J.some (J.int64 f.raf_sample_rate));
      ("num_channels", J.some (J.int64 f.raf_num_channels));
      opt_i64_field "samples_per_channel" f.raf_samples_per_channel;
      opt_str_field "item_id" f.raf_item_id;
    ]

(* Round 58 strict serde form: data is required,
   sample_rate is u32, num_channels is u16,
   samples_per_channel is Option<u32>, duplicate known
   fields are errors. *)
let realtime_audio_frame_of_json j =
  let ctx = "RealtimeAudioFrame" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "data"; "sample_rate"; "num_channels"; "samples_per_channel";
        "item_id" ]
  in
  let* raf_data = req_string_r ctx j "data" in
  let* raf_sample_rate =
    req_bounded_int64_r ctx j "sample_rate" "u32" 4294967295L
  in
  let* raf_num_channels =
    req_bounded_int64_r ctx j "num_channels" "u16" 65535L
  in
  let* raf_samples_per_channel =
    default_opt_bounded_int64_r ctx j "samples_per_channel" "u32"
      4294967295L
  in
  let* raf_item_id = default_opt_string_r ctx j "item_id" in
  Ok
    { raf_data; raf_sample_rate; raf_num_channels; raf_samples_per_channel;
      raf_item_id }

let realtime_event_to_json = function
  | Rt_session_updated { realtime_session_id; instructions } ->
      J.obj
        [
          ( "SessionUpdated",
            J.some
              (J.obj
                 [
                   ("realtime_session_id", J.some (J.String realtime_session_id));
                   ( "instructions",
                     J.some
                       (match instructions with
                        | None -> J.Null
                        | Some s -> J.String s) );
                 ]) );
        ]
  | Rt_input_audio_speech_started { item_id } ->
      J.obj
        [
          ( "InputAudioSpeechStarted",
            J.some
              (J.obj
                 [
                   ( "item_id",
                     J.some (match item_id with None -> J.Null | Some s -> J.String s) );
                 ]) );
        ]
  | Rt_input_transcript_delta { delta } ->
      J.obj
        [ ("InputTranscriptDelta", J.some (J.obj [ ("delta", J.some (J.String delta)) ])) ]
  | Rt_input_transcript_done { text } ->
      J.obj
        [ ("InputTranscriptDone", J.some (J.obj [ ("text", J.some (J.String text)) ])) ]
  | Rt_output_transcript_delta { delta } ->
      J.obj
        [ ("OutputTranscriptDelta", J.some (J.obj [ ("delta", J.some (J.String delta)) ])) ]
  | Rt_output_transcript_done { text } ->
      J.obj
        [ ("OutputTranscriptDone", J.some (J.obj [ ("text", J.some (J.String text)) ])) ]
  | Rt_audio_out frame ->
      J.obj [ ("AudioOut", J.some (realtime_audio_frame_to_json frame)) ]
  | Rt_response_created { response_id } ->
      J.obj
        [
          ( "ResponseCreated",
            J.some
              (J.obj
                 [
                   ( "response_id",
                     J.some
                       (match response_id with None -> J.Null | Some s -> J.String s) );
                 ]) );
        ]
  | Rt_response_cancelled { response_id } ->
      J.obj
        [
          ( "ResponseCancelled",
            J.some
              (J.obj
                 [
                   ( "response_id",
                     J.some
                       (match response_id with None -> J.Null | Some s -> J.String s) );
                 ]) );
        ]
  | Rt_response_done { response_id } ->
      J.obj
        [
          ( "ResponseDone",
            J.some
              (J.obj
                 [
                   ( "response_id",
                     J.some
                       (match response_id with None -> J.Null | Some s -> J.String s) );
                 ]) );
        ]
  | Rt_conversation_item_added value ->
      J.obj [ ("ConversationItemAdded", J.some value) ]
  | Rt_conversation_item_done { item_id } ->
      J.obj
        [
          ( "ConversationItemDone",
            J.some (J.obj [ ("item_id", J.some (J.String item_id)) ]) );
        ]
  | Rt_history_item_started item ->
      J.obj [ ("HistoryItemStarted", J.some (realtime_item_to_json item)) ]
  | Rt_history_transcript_delta { item_id; delta } ->
      J.obj
        [
          ( "HistoryTranscriptDelta",
            J.some
              (J.obj
                 [
                   ("item_id", J.some (J.String item_id));
                   ("delta", J.some (J.String delta));
                 ]) );
        ]
  | Rt_history_item_completed item ->
      J.obj [ ("HistoryItemCompleted", J.some (realtime_item_to_json item)) ]
  | Rt_handoff_requested { handoff_id; item_id; input_transcript; active_transcript } ->
      J.obj
        [
          ( "HandoffRequested",
            J.some
              (J.obj
                 [
                   ("handoff_id", J.some (J.String handoff_id));
                   ("item_id", J.some (J.String item_id));
                   ("input_transcript", J.some (J.String input_transcript));
                   ( "active_transcript",
                     J.some
                       (J.Array
                          (List.map
                             (fun e ->
                               J.obj
                                 [
                                   ("role", J.some (J.String e.rte_role));
                                   ("text", J.some (J.String e.rte_text));
                                 ])
                             active_transcript)) );
                 ]) );
        ]
  | Rt_noop_requested { call_id; item_id } ->
      J.obj
        [
          ( "NoopRequested",
            J.some
              (J.obj
                 [
                   ("call_id", J.some (J.String call_id));
                   ("item_id", J.some (J.String item_id));
                 ]) );
        ]
  | Rt_error message -> J.obj [ ("Error", J.some (J.String message)) ]

(* Round 58 strict serde form: every variant body is
   validated end to end (required identity / text fields
   are never fabricated empty, Option fields are
   missing-as-None with wrong types as errors, duplicate
   known fields are errors); ConversationItemAdded stays
   an opaque upstream Value. *)
let realtime_event_of_json = function
  | J.Object [ (tag, body) ] -> (
      let dup ctx keys = no_duplicate_fields_early_r ctx body keys in
      match tag with
      | "SessionUpdated" ->
          let ctx = "RealtimeEvent.SessionUpdated" in
          let* () = dup ctx [ "realtime_session_id"; "instructions" ] in
          let* realtime_session_id =
            req_string_r ctx body "realtime_session_id"
          in
          let* instructions = default_opt_string_r ctx body "instructions" in
          Ok (Rt_session_updated { realtime_session_id; instructions })
      | "InputAudioSpeechStarted" ->
          let ctx = "RealtimeInputAudioSpeechStarted" in
          let* () = dup ctx [ "item_id" ] in
          let* item_id = default_opt_string_r ctx body "item_id" in
          Ok (Rt_input_audio_speech_started { item_id })
      | "InputTranscriptDelta" ->
          let ctx = "RealtimeTranscriptDelta" in
          let* () = dup ctx [ "delta" ] in
          let* delta = req_string_r ctx body "delta" in
          Ok (Rt_input_transcript_delta { delta })
      | "InputTranscriptDone" ->
          let ctx = "RealtimeTranscriptDone" in
          let* () = dup ctx [ "text" ] in
          let* text = req_string_r ctx body "text" in
          Ok (Rt_input_transcript_done { text })
      | "OutputTranscriptDelta" ->
          let ctx = "RealtimeTranscriptDelta" in
          let* () = dup ctx [ "delta" ] in
          let* delta = req_string_r ctx body "delta" in
          Ok (Rt_output_transcript_delta { delta })
      | "OutputTranscriptDone" ->
          let ctx = "RealtimeTranscriptDone" in
          let* () = dup ctx [ "text" ] in
          let* text = req_string_r ctx body "text" in
          Ok (Rt_output_transcript_done { text })
      | "AudioOut" -> (
          match realtime_audio_frame_of_json body with
          | Ok frame -> Ok (Rt_audio_out frame)
          | Error e -> Error e)
      | "ResponseCreated" ->
          let ctx = "RealtimeResponseCreated" in
          let* () = dup ctx [ "response_id" ] in
          let* response_id = default_opt_string_r ctx body "response_id" in
          Ok (Rt_response_created { response_id })
      | "ResponseCancelled" ->
          let ctx = "RealtimeResponseCancelled" in
          let* () = dup ctx [ "response_id" ] in
          let* response_id = default_opt_string_r ctx body "response_id" in
          Ok (Rt_response_cancelled { response_id })
      | "ResponseDone" ->
          let ctx = "RealtimeResponseDone" in
          let* () = dup ctx [ "response_id" ] in
          let* response_id = default_opt_string_r ctx body "response_id" in
          Ok (Rt_response_done { response_id })
      | "ConversationItemAdded" -> Ok (Rt_conversation_item_added body)
      | "ConversationItemDone" ->
          let ctx = "RealtimeEvent.ConversationItemDone" in
          let* () = dup ctx [ "item_id" ] in
          let* item_id = req_string_r ctx body "item_id" in
          Ok (Rt_conversation_item_done { item_id })
      | "HistoryItemStarted" -> (
          match realtime_item_of_json body with
          | Ok item -> Ok (Rt_history_item_started item)
          | Error e -> Error e)
      | "HistoryTranscriptDelta" ->
          let ctx = "RealtimeEvent.HistoryTranscriptDelta" in
          let* () = dup ctx [ "item_id"; "delta" ] in
          let* item_id = req_string_r ctx body "item_id" in
          let* delta = req_string_r ctx body "delta" in
          Ok (Rt_history_transcript_delta { item_id; delta })
      | "HistoryItemCompleted" -> (
          match realtime_item_of_json body with
          | Ok item -> Ok (Rt_history_item_completed item)
          | Error e -> Error e)
      | "HandoffRequested" ->
          let ctx = "RealtimeHandoffRequested" in
          let* () =
            dup ctx
              [ "handoff_id"; "item_id"; "input_transcript";
                "active_transcript" ]
          in
          let* handoff_id = req_string_r ctx body "handoff_id" in
          let* item_id = req_string_r ctx body "item_id" in
          let* input_transcript = req_string_r ctx body "input_transcript" in
          let* entries = req_field_r ctx body "active_transcript" in
          let* active_transcript =
            match entries with
            | J.Array xs ->
                map_result
                  (fun e ->
                    let ectx = "RealtimeTranscriptEntry" in
                    let* () =
                      no_duplicate_fields_early_r ectx e [ "role"; "text" ]
                    in
                    let* rte_role = req_string_r ectx e "role" in
                    let* rte_text = req_string_r ectx e "text" in
                    Ok { rte_role; rte_text })
                  xs
            | _ ->
                Error
                  (Printf.sprintf "%s.active_transcript: expected array" ctx)
          in
          Ok
            (Rt_handoff_requested
               { handoff_id; item_id; input_transcript; active_transcript })
      | "NoopRequested" ->
          let ctx = "RealtimeNoopRequested" in
          let* () = dup ctx [ "call_id"; "item_id" ] in
          let* call_id = req_string_r ctx body "call_id" in
          let* item_id = req_string_r ctx body "item_id" in
          Ok (Rt_noop_requested { call_id; item_id })
      | "Error" -> (
          match body with
          | J.String message -> Ok (Rt_error message)
          | _ -> Error "realtime_event Error: expected string")
      | other -> Error (Printf.sprintf "unknown realtime event variant: %s" other))
  | _ -> Error "realtime_event: expected single-key object"

(* ---------- Model reroute / verification ------------------------------ *)

type model_reroute_reason = Reroute_high_risk_cyber_activity

let model_reroute_reason_to_string = function
  | Reroute_high_risk_cyber_activity -> "high_risk_cyber_activity"

let model_reroute_reason_of_string = function
  | "high_risk_cyber_activity" -> Some Reroute_high_risk_cyber_activity
  | _ -> None

type model_verification = Verification_trusted_access_for_cyber

let model_verification_to_string = function
  | Verification_trusted_access_for_cyber -> "trusted_access_for_cyber"

let model_verification_of_string = function
  | "trusted_access_for_cyber" -> Some Verification_trusted_access_for_cyber
  | _ -> None

(* ---------- ThreadSettingsSnapshot (protocol.rs) ---------------------- *)

type spawn_service_tier_override = { inherited_service_tier : string option }

type guardian_retention_policy = {
  assistant_record_bytes : int64 option;
  user_record_bytes : int64 option;
}

type thread_settings_snapshot = {
  tss_spawn_environment_ids : string list option;
  tss_spawn_service_tier_override : spawn_service_tier_override option;
  tss_model : string;
  tss_model_provider_id : string;
  tss_service_tier : string option;
  tss_approval_policy : Cfg.ask_for_approval;
  tss_approvals_reviewer : Cfg.approvals_reviewer;
  tss_requested_approvals_reviewer : Cfg.approvals_reviewer option;
  tss_permission_profile : Models.permission_profile;
  tss_active_permission_profile : Models.active_permission_profile option;
  tss_cwd : string;
  tss_runtime_workspace_roots : string list option;
  tss_reasoning_effort : Cfg.reasoning_effort option;
  tss_reasoning_summary : Cfg.reasoning_summary option;
  tss_personality : Cfg.personality option;
  tss_collaboration_mode : Cfg.collaboration_mode;
  tss_disabled_plugin_ids : string list;
  tss_guardian_retention : guardian_retention_policy option;
  tss_extra : (string * J.t) list;
}

let thread_settings_snapshot_known_fields =
  [
    "spawn_environment_ids"; "spawn_service_tier_override"; "model";
    "model_provider_id"; "service_tier"; "approval_policy";
    "approvals_reviewer"; "requested_approvals_reviewer"; "permission_profile";
    "active_permission_profile"; "cwd"; "runtime_workspace_roots";
    "reasoning_effort"; "reasoning_summary"; "personality";
    "collaboration_mode"; "disabled_plugin_ids"; "guardian_retention";
  ]

let thread_settings_snapshot_to_json s =
  J.obj
    ([
       ( "spawn_environment_ids",
         J.opt (fun xs -> J.Array (List.map (fun x -> J.String x) xs))
           s.tss_spawn_environment_ids );
       ( "spawn_service_tier_override",
         J.opt
           (fun o ->
             J.obj [ opt_str_field "inherited_service_tier" o.inherited_service_tier ])
           s.tss_spawn_service_tier_override );
       ("model", J.some (J.String s.tss_model));
       ("model_provider_id", J.some (J.String s.tss_model_provider_id));
       opt_str_field "service_tier" s.tss_service_tier;
       ("approval_policy", J.some (Cfg.ask_for_approval_to_json s.tss_approval_policy));
       ( "approvals_reviewer",
         J.some (Cfg.approvals_reviewer_to_json s.tss_approvals_reviewer) );
       ( "requested_approvals_reviewer",
         J.opt Cfg.approvals_reviewer_to_json s.tss_requested_approvals_reviewer );
       ( "permission_profile",
         J.some (Models.permission_profile_to_json s.tss_permission_profile) );
       ( "active_permission_profile",
         J.opt Models.active_permission_profile_to_json
           s.tss_active_permission_profile );
       ("cwd", J.some (J.String s.tss_cwd));
       ( "runtime_workspace_roots",
         J.opt (fun xs -> J.Array (List.map (fun x -> J.String x) xs))
           s.tss_runtime_workspace_roots );
       ("reasoning_effort", J.opt Cfg.reasoning_effort_to_json s.tss_reasoning_effort);
       ( "reasoning_summary",
         J.opt
           (fun r -> J.String (Cfg.reasoning_summary_to_string r))
           s.tss_reasoning_summary );
       ( "personality",
         J.opt (fun p -> J.String (Cfg.personality_to_string p)) s.tss_personality );
       ("collaboration_mode", J.some (Cfg.collaboration_mode_to_json s.tss_collaboration_mode));
       str_list_field "disabled_plugin_ids" s.tss_disabled_plugin_ids;
       ( "guardian_retention",
         J.opt
           (fun g ->
             J.obj
               [
                 opt_i64_field "assistant_record_bytes" g.assistant_record_bytes;
                 opt_i64_field "user_record_bytes" g.user_record_bytes;
               ])
           s.tss_guardian_retention );
     ]
    @ extra_json s.tss_extra)

(* Strict serde form (round 59 negative probes): required
   model / model_provider_id / approval_policy /
   approvals_reviewer / permission_profile / cwd /
   collaboration_mode must parse, never default; Option
   fields are missing-as-None but a present wrong-typed
   value (or near-miss enum) errors instead of clearing;
   disabled_plugin_ids is the one serde(default) list. *)
let thread_settings_snapshot_of_json j =
  let ctx = "ThreadSettingsSnapshot" in
  let opt_string_list key =
    match J.find key j with
    | None | Some J.Null -> Ok None
    | Some (J.Array xs) ->
        let rec go acc = function
          | [] -> Ok (Some (List.rev acc))
          | J.String x :: rest -> go (x :: acc) rest
          | _ :: _ ->
              Error (Printf.sprintf "%s.%s: expected string array" ctx key)
        in
        go [] xs
    | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)
  in
  let opt_typed key decode =
    match J.find key j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match decode v with Ok x -> Ok (Some x) | Error e -> Error e)
  in
  let opt_enum key of_string =
    match J.find key j with
    | None | Some J.Null -> Ok None
    | Some (J.String v) -> (
        match of_string v with
        | Ok x -> Ok (Some x)
        | Error e -> Error e)
    | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)
  in
  let* () =
    no_duplicate_fields_early_r ctx j thread_settings_snapshot_known_fields
  in
  let* spawn_environment_ids = opt_string_list "spawn_environment_ids" in
  let* spawn_service_tier_override =
    match J.find "spawn_service_tier_override" j with
    | None | Some J.Null -> Ok None
    | Some (J.Object _ as o) ->
        let* () =
          no_duplicate_fields_early_r "SpawnServiceTierOverride" o
            [ "inherited_service_tier" ]
        in
        let* inherited =
          default_opt_string_r "SpawnServiceTierOverride" o
            "inherited_service_tier"
        in
        Ok (Some { inherited_service_tier = inherited })
    | Some _ ->
        Error (ctx ^ ".spawn_service_tier_override: expected object")
  in
  let* model = req_string_r ctx j "model" in
  let* model_provider_id = req_string_r ctx j "model_provider_id" in
  let* service_tier = default_opt_string_r ctx j "service_tier" in
  let* approval_policy =
    let* v = req_field_r ctx j "approval_policy" in
    Cfg.ask_for_approval_of_json v
  in
  let* approvals_reviewer =
    let* v = req_string_r ctx j "approvals_reviewer" in
    Cfg.approvals_reviewer_of_string v
  in
  let* requested_approvals_reviewer =
    opt_enum "requested_approvals_reviewer"
      Cfg.approvals_reviewer_of_string
  in
  let* permission_profile =
    let* v = req_field_r ctx j "permission_profile" in
    Models.permission_profile_of_json v
  in
  let* active_permission_profile =
    opt_typed "active_permission_profile"
      Models.active_permission_profile_of_json
  in
  let* cwd = req_string_r ctx j "cwd" in
  let* runtime_workspace_roots = opt_string_list "runtime_workspace_roots" in
  let* reasoning_effort =
    opt_typed "reasoning_effort" Cfg.reasoning_effort_of_json
  in
  let* reasoning_summary =
    opt_enum "reasoning_summary" Cfg.reasoning_summary_of_string
  in
  let* personality = opt_enum "personality" Cfg.personality_of_string in
  let* collaboration_mode =
    let* v = req_field_r ctx j "collaboration_mode" in
    Cfg.collaboration_mode_of_json v
  in
  let* disabled_plugin_ids =
    match J.find "disabled_plugin_ids" j with
    | None -> Ok []
    | Some _ -> req_string_list_r ctx j "disabled_plugin_ids"
  in
  let* guardian_retention =
    match J.find "guardian_retention" j with
    | None | Some J.Null -> Ok None
    | Some (J.Object _ as g) ->
        let* () =
          no_duplicate_fields_early_r "GuardianRetentionPolicy" g
            [ "assistant_record_bytes"; "user_record_bytes" ]
        in
        let* assistant =
          default_opt_bounded_int64_r "GuardianRetentionPolicy" g
            "assistant_record_bytes" "usize" Int64.max_int
        in
        let* user =
          default_opt_bounded_int64_r "GuardianRetentionPolicy" g
            "user_record_bytes" "usize" Int64.max_int
        in
        Ok
          (Some
             { assistant_record_bytes = assistant;
               user_record_bytes = user })
    | Some _ -> Error (ctx ^ ".guardian_retention: expected object")
  in
  Ok
    {
      tss_spawn_environment_ids = spawn_environment_ids;
      tss_spawn_service_tier_override = spawn_service_tier_override;
      tss_model = model;
      tss_model_provider_id = model_provider_id;
      tss_service_tier = service_tier;
      tss_approval_policy = approval_policy;
      tss_approvals_reviewer = approvals_reviewer;
      tss_requested_approvals_reviewer = requested_approvals_reviewer;
      tss_permission_profile = permission_profile;
      tss_active_permission_profile = active_permission_profile;
      tss_cwd = cwd;
      tss_runtime_workspace_roots = runtime_workspace_roots;
      tss_reasoning_effort = reasoning_effort;
      tss_reasoning_summary = reasoning_summary;
      tss_personality = personality;
      tss_collaboration_mode = collaboration_mode;
      tss_disabled_plugin_ids = disabled_plugin_ids;
      tss_guardian_retention = guardian_retention;
      tss_extra = extra_fields j thread_settings_snapshot_known_fields;
    }

type session_network_proxy_runtime = { http_addr : string; socks_addr : string }

let session_network_proxy_runtime_to_json r =
  J.obj
    [
      ("http_addr", J.some (J.String r.http_addr));
      ("socks_addr", J.some (J.String r.socks_addr));
    ]

(* Strict serde form (round 60 negative probes): both bind
   addresses are required Strings upstream, never fabricated
   empty; duplicate known fields are errors. *)
let session_network_proxy_runtime_of_json j =
  let ctx = "SessionNetworkProxyRuntime" in
  let* () =
    no_duplicate_fields_early_r ctx j [ "http_addr"; "socks_addr" ]
  in
  let* http_addr = req_string_r ctx j "http_addr" in
  let* socks_addr = req_string_r ctx j "socks_addr" in
  Ok { http_addr; socks_addr }

(* ---------- ThreadGoal (protocol.rs, camelCase) ----------------------- *)

type thread_goal_status =
  | Goal_active
  | Goal_paused
  | Goal_blocked
  | Goal_usage_limited
  | Goal_budget_limited
  | Goal_complete

let thread_goal_status_to_string = function
  | Goal_active -> "active"
  | Goal_paused -> "paused"
  | Goal_blocked -> "blocked"
  | Goal_usage_limited -> "usageLimited"
  | Goal_budget_limited -> "budgetLimited"
  | Goal_complete -> "complete"

let thread_goal_status_of_string = function
  | "active" -> Some Goal_active
  | "paused" -> Some Goal_paused
  | "blocked" -> Some Goal_blocked
  | "usageLimited" -> Some Goal_usage_limited
  | "budgetLimited" -> Some Goal_budget_limited
  | "complete" -> Some Goal_complete
  | _ -> None

let max_thread_goal_objective_chars = 4000

(* upstream counts Unicode scalar values (chars().count()) *)
let utf8_char_count s =
  let n = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr n)
    s;
  !n

let validate_thread_goal_objective value =
  if value = "" then Error "goal objective must not be empty"
  else if utf8_char_count value > max_thread_goal_objective_chars then
    Error
      (Printf.sprintf "goal objective must be at most %d characters"
         max_thread_goal_objective_chars)
  else Ok ()

type thread_goal = {
  goal_thread_id : string;
  goal_objective : string;
  goal_status : thread_goal_status;
  goal_token_budget : int64 option;
  goal_tokens_used : int64;
  goal_time_used_seconds : int64;
  goal_created_at : int64;
  goal_updated_at : int64;
}

let thread_goal_to_json g =
  J.obj
    [
      ("threadId", J.some (J.String g.goal_thread_id));
      ("objective", J.some (J.String g.goal_objective));
      ("status", J.some (J.String (thread_goal_status_to_string g.goal_status)));
      opt_i64_field "tokenBudget" g.goal_token_budget;
      ("tokensUsed", J.some (J.int64 g.goal_tokens_used));
      ("timeUsedSeconds", J.some (J.int64 g.goal_time_used_seconds));
      ("createdAt", J.some (J.int64 g.goal_created_at));
      ("updatedAt", J.some (J.int64 g.goal_updated_at));
    ]

(* Strict serde form (round 59): camelCase wire, status is
   a closed enum, tokenBudget the one defaulted Option. *)
let thread_goal_of_json j =
  let ctx = "ThreadGoal" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "threadId"; "objective"; "status"; "tokenBudget"; "tokensUsed";
        "timeUsedSeconds"; "createdAt"; "updatedAt" ]
  in
  let* goal_thread_id = req_string_r ctx j "threadId" in
  let* goal_objective = req_string_r ctx j "objective" in
  let* goal_status = req_enum_r ctx j "status" thread_goal_status_of_string in
  let* goal_token_budget = default_opt_int64_r ctx j "tokenBudget" in
  let* goal_tokens_used = req_int64_r ctx j "tokensUsed" in
  let* goal_time_used_seconds = req_int64_r ctx j "timeUsedSeconds" in
  let* goal_created_at = req_int64_r ctx j "createdAt" in
  let* goal_updated_at = req_int64_r ctx j "updatedAt" in
  Ok
    {
      goal_thread_id;
      goal_objective;
      goal_status;
      goal_token_budget;
      goal_tokens_used;
      goal_time_used_seconds;
      goal_created_at;
      goal_updated_at;
    }

(* ---------- MCP (protocol.rs McpInvocation, items.rs McpAppUi,
   mcp.rs CallToolResult / McpStartup) ------------------------------- *)

type mcp_invocation = {
  mi_server : string;
  mi_environment_id : string option;
  mi_tool : string;
  mi_arguments : J.t option; (* upstream Option<Value> *)
}

let mcp_invocation_to_json i =
  J.obj
    [
      ("server", J.some (J.String i.mi_server));
      opt_str_field "environment_id" i.mi_environment_id;
      ("tool", J.some (J.String i.mi_tool));
      ( "arguments",
        J.some (match i.mi_arguments with None -> J.Null | Some v -> v) );
    ]

(* Strict serde form (unit-test round 14): server/tool are
   required Strings, never fabricated empty; environment_id
   is defaulted Option; arguments Option<Value> is
   missing-as-None under serde Option semantics. *)
let mcp_invocation_of_json j =
  let ctx = "McpInvocation" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "server"; "environment_id"; "tool"; "arguments" ]
  in
  let* mi_server = req_string_r ctx j "server" in
  let* mi_environment_id = default_opt_string_r ctx j "environment_id" in
  let* mi_tool = req_string_r ctx j "tool" in
  Ok
    {
      mi_server;
      mi_environment_id;
      mi_tool;
      mi_arguments =
        (match J.find "arguments" j with
         | None | Some J.Null -> None
         | Some v -> Some v);
    }

type mcp_app_display_mode = Mcp_display_inline | Mcp_display_fullscreen

let mcp_app_display_mode_to_string = function
  | Mcp_display_inline -> "inline"
  | Mcp_display_fullscreen -> "fullscreen"

let mcp_app_display_mode_of_string = function
  | "inline" -> Some Mcp_display_inline
  | "fullscreen" -> Some Mcp_display_fullscreen
  | _ -> None

type mcp_app_ui = {
  mau_resource_uri : string;
  mau_preferred_model_display_mode : mcp_app_display_mode;
}

let mcp_app_ui_to_json u =
  J.obj
    [
      ("resourceUri", J.some (J.String u.mau_resource_uri));
      ( "preferredModelDisplayMode",
        J.some (J.String (mcp_app_display_mode_to_string u.mau_preferred_model_display_mode)) );
    ]

(* Strict serde form (unit-test round 14): resourceUri is a
   required String and the display mode a required closed
   enum, never defaulted to inline. *)
let mcp_app_ui_of_json j =
  let ctx = "McpAppUi" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "resourceUri"; "preferredModelDisplayMode" ]
  in
  let* mau_resource_uri = req_string_r ctx j "resourceUri" in
  let* mau_preferred_model_display_mode =
    req_enum_r ctx j "preferredModelDisplayMode"
      mcp_app_display_mode_of_string
  in
  Ok { mau_resource_uri; mau_preferred_model_display_mode }

type call_tool_result = {
  ctr_content : J.t list; (* upstream Vec<Value> *)
  ctr_structured_content : J.t option; (* upstream Value *)
  ctr_is_error : bool option;
  ctr_meta : J.t option; (* upstream _meta Value *)
}

let call_tool_result_to_json r =
  J.obj
    [
      ("content", J.some (J.Array r.ctr_content));
      (* upstream rename_all camelCase (unit-test round 14):
         snake spellings would be ignored by an upstream
         reader, losing isError into a success read *)
      ("structuredContent", r.ctr_structured_content);
      ("isError", J.opt J.bool r.ctr_is_error);
      ("_meta", r.ctr_meta);
    ]

(* CallToolResult is rename_all camelCase upstream
   (structuredContent / isError / _meta); internal
   fixtures also carry the snake spellings, so read
   camel first, then snake (round 54: an isError=true
   result previously read as success). *)
(* Strict serde form (unit-test round 14): content is a
   required array, isError a defaulted Option<bool> whose
   wrong type errors instead of reading as success, and
   duplicate / dual-spelling fields error.  The snake
   spellings stay readable for internal legacy fixtures. *)
let call_tool_result_of_json j =
  let ctx = "CallToolResult" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "content"; "structuredContent"; "structured_content"; "isError";
        "is_error"; "_meta"; "meta" ]
  in
  let* () =
    if
      (J.find "structuredContent" j <> None
      && J.find "structured_content" j <> None)
      || (J.find "isError" j <> None && J.find "is_error" j <> None)
      || (J.find "_meta" j <> None && J.find "meta" j <> None)
    then Error (ctx ^ ": duplicate field (dual spelling)")
    else Ok ()
  in
  let* content = req_field_r ctx j "content" in
  let* ctr_content =
    match content with
    | J.Array xs -> Ok xs
    | _ -> Error (ctx ^ ".content: expected array")
  in
  let opt_bool_field camel snake =
    let read key =
      match J.find key j with
      | None | Some J.Null -> Ok None
      | Some (J.Bool b) -> Ok (Some b)
      | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)
    in
    let* a = read camel in
    let* b = read snake in
    Ok (match a with Some _ -> a | None -> b)
  in
  let* ctr_is_error = opt_bool_field "isError" "is_error" in
  let opt_field camel snake =
    match J.find camel j with
    | Some J.Null -> None
    | Some v -> Some v
    | None -> (
        match J.find snake j with
        | None | Some J.Null -> None
        | Some v -> Some v)
  in
  Ok
    {
      ctr_content;
      ctr_structured_content = opt_field "structuredContent" "structured_content";
      ctr_is_error;
      ctr_meta = opt_field "_meta" "meta";
    }

(* mcp.rs plain_output_text: unannotated text block only; JSON/fenced
   payloads stay inline (None). *)
let mcp_plain_output_text block =
  match block with
  | J.Object fields when List.length fields = 2 -> (
      match (J.opt_string block "type", J.opt_string block "text") with
      | Some "text", Some text ->
          let n = String.length text in
          let rec skip i =
            if i >= n then i
            else
              let c = text.[i] in
              if c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0b'
                 || c = '\x0c'
              then skip (i + 1)
              else if
                i + 2 < n && c = '\xef' && text.[i + 1] = '\xbb'
                && text.[i + 2] = '\xbf'
              then skip (i + 3)
              else i
          in
          let trimmed = String.sub text (skip 0) (n - skip 0) in
          if
            trimmed <> ""
            && (trimmed.[0] = '{' || trimmed.[0] = '['
                || (String.length trimmed >= 3
                    && (String.sub trimmed 0 3 = "```"
                        || String.sub trimmed 0 3 = "~~~")))
          then None
          else Some text
      | _ -> None)
  | _ -> None

type mcp_startup_failure_reason = Mcp_reauthentication_required

type mcp_startup_status =
  | Mcp_startup_starting
  | Mcp_startup_ready
  | Mcp_startup_failed of {
      error : string;
      reason : mcp_startup_failure_reason option;
    }
  | Mcp_startup_cancelled

let mcp_startup_status_to_json = function
  | Mcp_startup_starting -> J.obj [ ("state", J.some (J.String "starting")) ]
  | Mcp_startup_ready -> J.obj [ ("state", J.some (J.String "ready")) ]
  | Mcp_startup_cancelled -> J.obj [ ("state", J.some (J.String "cancelled")) ]
  | Mcp_startup_failed { error; reason } ->
      J.obj
        [
          ("state", J.some (J.String "failed"));
          ("error", J.some (J.String error));
          ( "reason",
            J.opt
              (fun Mcp_reauthentication_required ->
                J.String "reauthentication_required")
              reason );
        ]

let mcp_startup_status_of_json j =
  match J.opt_string j "state" with
  | Some "starting" -> Ok Mcp_startup_starting
  | Some "ready" -> Ok Mcp_startup_ready
  | Some "cancelled" -> Ok Mcp_startup_cancelled
  | Some "failed" ->
      Ok
        (Mcp_startup_failed
           {
             error = str_or j "error";
             reason =
               (if J.opt_string j "reason" = Some "reauthentication_required"
                then Some Mcp_reauthentication_required
                else None);
           })
  | Some other -> Error (Printf.sprintf "unknown mcp startup state: %s" other)
  | None -> Error "mcp_startup_status: missing state"

type mcp_startup_failure = { msf_server : string; msf_error : string }

let mcp_startup_failure_to_json f =
  J.obj
    [
      ("server", J.some (J.String f.msf_server));
      ("error", J.some (J.String f.msf_error));
    ]

let mcp_startup_failure_of_json j =
  Ok { msf_server = str_or j "server"; msf_error = str_or j "error" }

type mcp_auth_status =
  | Mcp_auth_unknown
  | Mcp_auth_unsupported
  | Mcp_auth_not_logged_in
  | Mcp_auth_bearer_token
  | Mcp_auth_oauth

(* serde rename_all = "snake_case" inserts '_' before every
   non-initial uppercase, so OAuth -> "o_auth" (round 30 variant
   wire census; was "oauth").  The v2 camelCase form is "oAuth". *)
let mcp_auth_status_to_string = function
  | Mcp_auth_unknown -> "unknown"
  | Mcp_auth_unsupported -> "unsupported"
  | Mcp_auth_not_logged_in -> "not_logged_in"
  | Mcp_auth_bearer_token -> "bearer_token"
  | Mcp_auth_oauth -> "o_auth"

let mcp_auth_status_of_string = function
  | "unknown" -> Ok Mcp_auth_unknown
  | "unsupported" -> Ok Mcp_auth_unsupported
  | "not_logged_in" -> Ok Mcp_auth_not_logged_in
  | "bearer_token" -> Ok Mcp_auth_bearer_token
  | "o_auth" -> Ok Mcp_auth_oauth
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `unknown`, \
            `unsupported`, `not_logged_in`, `bearer_token`, `o_auth`"
           other)

let mcp_auth_status_display = function
  | Mcp_auth_unknown -> "Unknown"
  | Mcp_auth_unsupported -> "Unsupported"
  | Mcp_auth_not_logged_in -> "Not logged in"
  | Mcp_auth_bearer_token -> "Bearer <redacted>"
  | Mcp_auth_oauth -> "OAuth"

(* ---------- Image generation / extension items
   (ext/items/src/{lib,image_generation,sleep,web_search}.rs) --------- *)

(* GeneratedImageRef untagged; File first upstream so migration-era
   records with both empty result and fileId keep the file reference. *)
type generated_image_ref =
  | Generated_image_file of { file_id : string }
  | Generated_image_inline of { result : string }

let generated_image_ref_fields = function
  | Generated_image_file { file_id } -> [ ("fileId", J.some (J.String file_id)) ]
  | Generated_image_inline { result } -> [ ("result", J.some (J.String result)) ]

(* Strict untagged form (round 72): File is tried first, so
   a single string fileId wins over any result spelling
   (transitional rollouts); a null / wrong-typed / duplicated
   fileId falls through to a single string result, and vice
   versa. Neither arm matching is an error, never a
   fabricated empty inline image. *)
let generated_image_ref_of_json j =
  let occurrences key =
    match j with
    | J.Object fields ->
        List.filter_map (fun (k, v) -> if k = key then Some v else None) fields
    | _ -> []
  in
  match occurrences "fileId" with
  | [ J.String file_id ] -> Ok (Generated_image_file { file_id })
  | _ -> (
      match occurrences "result" with
      | [ J.String result ] -> Ok (Generated_image_inline { result })
      | _ -> Error "generated_image_ref: missing fileId/result")

type image_generation_failure =
  | Image_failure_usage_limit_exceeded of {
      limit_id : string;
      resets_at : int64 option;
    }

let image_generation_failure_to_json = function
  | Image_failure_usage_limit_exceeded { limit_id; resets_at } ->
      J.obj
        [
          ("type", J.some (J.String "usageLimitExceeded"));
          ("limitId", J.some (J.String limit_id));
          ( "resetsAt",
            J.some (match resets_at with None -> J.Null | Some i -> J.int64 i) );
        ]

(* Strict serde form (round 72): internally tagged, limitId
   is a required string, resetsAt an Option<i64>
   (absent-or-null is None, wrong type errors), duplicate
   known fields error. *)
let image_generation_failure_of_json j =
  let ctx = "ImageGenerationFailure" in
  let* () = no_duplicate_fields_early_r ctx j [ "type"; "limitId"; "resetsAt" ] in
  let* tag = req_string_r ctx j "type" in
  match tag with
  | "usageLimitExceeded" ->
      let* limit_id = req_string_r ctx j "limitId" in
      let* resets_at = default_opt_int64_r ctx j "resetsAt" in
      Ok (Image_failure_usage_limit_exceeded { limit_id; resets_at })
  | other ->
      Error (Printf.sprintf "unknown image generation failure: %s" other)

type image_generation_input_image = {
  igii_path : legacy_app_path_string;
  igii_path_uri : environment_path_uri option;
  igii_sha256 : string;
}

let image_generation_input_image_to_json i =
  J.obj
    [
      ("path", J.some (J.String i.igii_path));
      ( "pathUri",
        J.some
          (match i.igii_path_uri with
           | None -> J.Null
           | Some u -> J.String (environment_path_uri_to_string u)) );
      ("sha256", J.some (J.String i.igii_sha256));
    ]

(* Strict serde form (round 72): path / sha256 are required
   strings (provenance is never fabricated), pathUri an
   Option<EnvironmentPathUri> (absent-or-null is None, an
   invalid or wrong-typed spelling errors instead of
   clearing), duplicate known fields error. *)
let image_generation_input_image_of_json j =
  let ctx = "ImageGenerationInputImage" in
  let* () = no_duplicate_fields_early_r ctx j [ "path"; "pathUri"; "sha256" ] in
  let* igii_path = req_string_r ctx j "path" in
  let* path_uri = default_opt_string_r ctx j "pathUri" in
  let* igii_path_uri =
    match path_uri with
    | None -> Ok None
    | Some spelling -> (
        match environment_path_uri_of_string spelling with
        | Ok u -> Ok (Some u)
        | Error _ -> Error (ctx ^ ".pathUri: invalid path uri"))
  in
  let* igii_sha256 = req_string_r ctx j "sha256" in
  Ok { igii_path; igii_path_uri; igii_sha256 }

(* deserialize_saved_image_path: absolute spelling only *)
let saved_image_path_is_absolute s =
  (not (String.contains s '\x00'))
  && (String.length s > 0 && s.[0] = '/'
      || (String.length s >= 3
          && ((s.[0] >= 'a' && s.[0] <= 'z') || (s.[0] >= 'A' && s.[0] <= 'Z'))
          && s.[1] = ':' && (s.[2] = '\\' || s.[2] = '/')))

type ext_image_generation_item = {
  eig_id : string;
  eig_status : string;
  eig_revised_prompt : string option;
  eig_image : generated_image_ref;
  eig_transparent_background : bool option;
  eig_failure : image_generation_failure option;
  eig_saved_path : legacy_app_path_string option;
  eig_saved_path_uri : environment_path_uri option;
  eig_saved_path_display : string option;
  eig_input_images : image_generation_input_image list;
  (* imagegen_request_id: serde(skip) upstream, in-process only *)
  eig_imagegen_request_id : string option;
  eig_generation_id : string option;
  eig_image_metadata : (string * J.t) list; (* upstream Map<String,Value> *)
}

let ext_image_generation_item_fields i =
  [
    ("id", J.some (J.String i.eig_id));
    ("status", J.some (J.String i.eig_status));
    ( "revisedPrompt",
      J.some
        (match i.eig_revised_prompt with None -> J.Null | Some s -> J.String s) );
  ]
  @ generated_image_ref_fields i.eig_image
  @ [
      ( "transparentBackground",
        J.some
          (match i.eig_transparent_background with
           | None -> J.Null
           | Some b -> J.Bool b) );
      ( "failure",
        J.some
          (match i.eig_failure with
           | None -> J.Null
           | Some f -> image_generation_failure_to_json f) );
      opt_str_field "savedPath" i.eig_saved_path;
      ( "savedPathUri",
        J.some
          (match i.eig_saved_path_uri with
           | None -> J.Null
           | Some u -> J.String (environment_path_uri_to_string u)) );
      opt_str_field "savedPathDisplay" i.eig_saved_path_display;
      ( "inputImages",
        if i.eig_input_images = [] then None
        else
          Some
            (J.Array (List.map image_generation_input_image_to_json i.eig_input_images)) );
      ( "generationId",
        J.some
          (match i.eig_generation_id with None -> J.Null | Some s -> J.String s) );
      ( "imageMetadata",
        if i.eig_image_metadata = [] then None
        else Some (J.Object i.eig_image_metadata) );
    ]

(* Strict serde form (round 72): id / status required
   strings, Option fields absent-or-null are None and a
   wrong type errors (never clears), failure / inputImages
   elements propagate their strict errors (never dropped),
   savedPath keeps the absolute-spelling check, savedPathUri
   must parse, duplicate known fields error. The flattened
   GeneratedImageRef spellings and the serde(skip)
   imagegenRequestId are not outer fields: the former follow
   untagged arm-try, the latter is ignored unknown input and
   never re-emitted. imageMetadata is DefaultOnError: a
   malformed shape defaults to an empty map and duplicate
   map keys are last-wins. *)
let ext_image_generation_item_of_json j =
  let ctx = "ImageGenerationItem" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "kind"; "id"; "status"; "revisedPrompt"; "transparentBackground";
        "failure"; "savedPath"; "savedPathUri"; "savedPathDisplay";
        "inputImages"; "generationId"; "imageMetadata" ]
  in
  let* eig_id = req_string_r ctx j "id" in
  let* eig_status = req_string_r ctx j "status" in
  let* eig_revised_prompt = default_opt_string_r ctx j "revisedPrompt" in
  let* eig_image = generated_image_ref_of_json j in
  let* eig_transparent_background =
    match J.find "transparentBackground" j with
    | None | Some J.Null -> Ok None
    | Some (J.Bool b) -> Ok (Some b)
    | Some _ -> Error (ctx ^ ".transparentBackground: expected bool")
  in
  let* eig_failure =
    match J.find "failure" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match image_generation_failure_of_json v with
        | Ok f -> Ok (Some f)
        | Error e -> Error e)
  in
  let* eig_saved_path = default_opt_string_r ctx j "savedPath" in
  let* () =
    match eig_saved_path with
    | Some path when not (saved_image_path_is_absolute path) ->
        Error "expected an absolute saved image path"
    | _ -> Ok ()
  in
  let* saved_path_uri = default_opt_string_r ctx j "savedPathUri" in
  let* eig_saved_path_uri =
    match saved_path_uri with
    | None -> Ok None
    | Some spelling -> (
        match environment_path_uri_of_string spelling with
        | Ok u -> Ok (Some u)
        | Error _ -> Error (ctx ^ ".savedPathUri: invalid path uri"))
  in
  let* eig_saved_path_display = default_opt_string_r ctx j "savedPathDisplay" in
  let* eig_input_images =
    match J.find "inputImages" j with
    | None -> Ok []
    | Some (J.Array xs) -> map_result image_generation_input_image_of_json xs
    | Some _ -> Error (ctx ^ ".inputImages: expected array")
  in
  let* eig_generation_id = default_opt_string_r ctx j "generationId" in
  let eig_image_metadata =
    match J.find "imageMetadata" j with
    | Some (J.Object fields) ->
        List.fold_left
          (fun acc (k, v) ->
            if List.mem_assoc k acc then
              List.map (fun (k', v') -> if k' = k then (k, v) else (k', v')) acc
            else acc @ [ (k, v) ])
          [] fields
    | _ -> []
  in
  Ok
    {
      eig_id;
      eig_status;
      eig_revised_prompt;
      eig_image;
      eig_transparent_background;
      eig_failure;
      eig_saved_path;
      eig_saved_path_uri;
      eig_saved_path_display;
      eig_input_images;
      eig_imagegen_request_id = None;
      eig_generation_id;
      eig_image_metadata;
    }

type ext_sleep_item = { sleep_id : string; sleep_duration_ms : int64 }

type ext_web_search_action =
  | Ext_search of { query : string option; queries : string list option }
  | Ext_open_page of { url : string option }
  | Ext_find_in_page of { url : string option; pattern : string option }
  | Ext_other (* serde(other) *)

(* Option fields carry no skip_serializing_if upstream, so
   None serializes as null (round 72). *)
let ext_web_search_action_to_json = function
  | Ext_search { query; queries } ->
      J.obj
        [
          ("type", J.some (J.String "search"));
          ( "query",
            J.some (match query with None -> J.Null | Some s -> J.String s) );
          ( "queries",
            J.some
              (match queries with
               | None -> J.Null
               | Some xs -> J.Array (List.map (fun s -> J.String s) xs)) );
        ]
  | Ext_open_page { url } ->
      J.obj
        [
          ("type", J.some (J.String "openPage"));
          ("url", J.some (match url with None -> J.Null | Some s -> J.String s));
        ]
  | Ext_find_in_page { url; pattern } ->
      J.obj
        [
          ("type", J.some (J.String "findInPage"));
          ("url", J.some (match url with None -> J.Null | Some s -> J.String s));
          ( "pattern",
            J.some (match pattern with None -> J.Null | Some s -> J.String s) );
        ]
  | Ext_other -> J.obj [ ("type", J.some (J.String "other")) ]

(* Strict serde form (round 72): internally tagged by type;
   a missing / wrong-typed / duplicated tag errors, known
   variants validate their Option fields (wrong types and
   duplicate known fields error, non-string queries elements
   are never dropped), and only an unknown tag string
   degrades to Other via serde(other), ignoring its payload. *)
let ext_web_search_action_of_json j =
  let ctx = "WebSearchAction" in
  let* () = no_duplicate_fields_early_r ctx j [ "type" ] in
  let* tag = req_string_r ctx j "type" in
  match tag with
  | "search" ->
      let* () = no_duplicate_fields_early_r ctx j [ "query"; "queries" ] in
      let* query = default_opt_string_r ctx j "query" in
      let* queries =
        match J.find "queries" j with
        | None | Some J.Null -> Ok None
        | Some (J.Array xs) -> (
            match
              map_result
                (function
                  | J.String s -> Ok s
                  | _ -> Error (ctx ^ ".queries: expected string array"))
                xs
            with
            | Ok ys -> Ok (Some ys)
            | Error e -> Error e)
        | Some _ -> Error (ctx ^ ".queries: expected array")
      in
      Ok (Ext_search { query; queries })
  | "openPage" ->
      let* () = no_duplicate_fields_early_r ctx j [ "url" ] in
      let* url = default_opt_string_r ctx j "url" in
      Ok (Ext_open_page { url })
  | "findInPage" ->
      let* () = no_duplicate_fields_early_r ctx j [ "url"; "pattern" ] in
      let* url = default_opt_string_r ctx j "url" in
      let* pattern = default_opt_string_r ctx j "pattern" in
      Ok (Ext_find_in_page { url; pattern })
  | _unknown_future_tag -> Ok Ext_other

type ext_web_search_item = {
  ews_id : string;
  ews_query : string;
  ews_action : ext_web_search_action option;
  ews_results : J.t list option; (* upstream Option<Vec<Value>> *)
}

(* ExtensionItem: flattened envelope tagged by "kind" *)
type extension_item =
  | Extension_image_generation of ext_image_generation_item
  | Extension_sleep of ext_sleep_item
  | Extension_web_search of ext_web_search_item

let extension_item_id = function
  | Extension_image_generation i -> i.eig_id
  | Extension_sleep i -> i.sleep_id
  | Extension_web_search i -> i.ews_id

let extension_item_to_json = function
  | Extension_image_generation i ->
      J.obj
        (("kind", J.some (J.String "image_gen.generation"))
         :: ext_image_generation_item_fields i)
  | Extension_sleep i ->
      J.obj
        [
          ("kind", J.some (J.String "clock.sleep"));
          ("id", J.some (J.String i.sleep_id));
          ("durationMs", J.some (J.int64 i.sleep_duration_ms));
        ]
  | Extension_web_search i ->
      J.obj
        [
          ("kind", J.some (J.String "web.search"));
          ("id", J.some (J.String i.ews_id));
          ("query", J.some (J.String i.ews_query));
          ( "action",
            J.some
              (match i.ews_action with
               | None -> J.Null
               | Some a -> ext_web_search_action_to_json a) );
          ( "results",
            J.some
              (match i.ews_results with
               | None -> J.Null
               | Some xs -> J.Array xs) );
        ]

(* Strict serde form (round 72): internally tagged by kind
   (missing / wrong-typed / duplicated / unknown kind
   errors); SleepItem id is a required string and
   durationMs a required u64; WebSearchItem id / query are
   required strings, action an Option (a malformed action
   errors instead of degrading to Other), results an
   Option<Vec<Value>> (absent-or-null is None, a non-array
   errors, elements stay opaque). Unknown fields are
   ignored everywhere (no deny_unknown_fields). *)
let extension_item_of_json j =
  let ctx = "ExtensionItem" in
  let* () = no_duplicate_fields_early_r ctx j [ "kind" ] in
  let* kind = req_string_r ctx j "kind" in
  match kind with
  | "image_gen.generation" -> (
      match ext_image_generation_item_of_json j with
      | Ok i -> Ok (Extension_image_generation i)
      | Error e -> Error e)
  | "clock.sleep" ->
      let ctx = "SleepItem" in
      let* () = no_duplicate_fields_early_r ctx j [ "id"; "durationMs" ] in
      let* sleep_id = req_string_r ctx j "id" in
      let* duration = req_field_r ctx j "durationMs" in
      let* sleep_duration_ms =
        match J.as_int64 duration with
        | Some i when i >= 0L -> Ok i
        | _ -> Error (ctx ^ ".durationMs: expected u64")
      in
      Ok (Extension_sleep { sleep_id; sleep_duration_ms })
  | "web.search" ->
      let ctx = "WebSearchItem" in
      let* () =
        no_duplicate_fields_early_r ctx j [ "id"; "query"; "action"; "results" ]
      in
      let* ews_id = req_string_r ctx j "id" in
      let* ews_query = req_string_r ctx j "query" in
      let* ews_action =
        match J.find "action" j with
        | None | Some J.Null -> Ok None
        | Some v -> (
            match ext_web_search_action_of_json v with
            | Ok a -> Ok (Some a)
            | Error e -> Error e)
      in
      let* ews_results =
        match J.find "results" j with
        | None | Some J.Null -> Ok None
        | Some (J.Array xs) -> Ok (Some xs)
        | Some _ -> Error (ctx ^ ".results: expected array")
      in
      Ok (Extension_web_search { ews_id; ews_query; ews_action; ews_results })
  | other -> Error (Printf.sprintf "unknown extension item kind: %s" other)

(* ---------- Exec / patch (protocol.rs) -------------------------------- *)

type exec_command_source =
  | Exec_source_agent
  | Exec_source_user_shell
  | Exec_source_unified_exec_startup
  | Exec_source_unified_exec_interaction

let exec_command_source_to_string = function
  | Exec_source_agent -> "agent"
  | Exec_source_user_shell -> "user_shell"
  | Exec_source_unified_exec_startup -> "unified_exec_startup"
  | Exec_source_unified_exec_interaction -> "unified_exec_interaction"

let exec_command_source_of_string = function
  | "agent" -> Some Exec_source_agent
  | "user_shell" -> Some Exec_source_user_shell
  | "unified_exec_startup" -> Some Exec_source_unified_exec_startup
  | "unified_exec_interaction" -> Some Exec_source_unified_exec_interaction
  | _ -> None

let exec_command_source_default = Exec_source_agent

(* strum Display (protocol.rs): no serialize_all, so variant
   names verbatim, unlike the snake_case serde wire above. *)
let exec_command_source_display = function
  | Exec_source_agent -> "Agent"
  | Exec_source_user_shell -> "UserShell"
  | Exec_source_unified_exec_startup -> "UnifiedExecStartup"
  | Exec_source_unified_exec_interaction -> "UnifiedExecInteraction"

type exec_command_status =
  | Exec_status_completed
  | Exec_status_failed
  | Exec_status_declined

let exec_command_status_to_string = function
  | Exec_status_completed -> "completed"
  | Exec_status_failed -> "failed"
  | Exec_status_declined -> "declined"

let exec_command_status_of_string = function
  | "completed" -> Some Exec_status_completed
  | "failed" -> Some Exec_status_failed
  | "declined" -> Some Exec_status_declined
  | _ -> None

type exec_output_stream = Stream_stdout | Stream_stderr

let exec_output_stream_to_string = function
  | Stream_stdout -> "stdout"
  | Stream_stderr -> "stderr"

let exec_output_stream_of_string = function
  | "stdout" -> Some Stream_stdout
  | "stderr" -> Some Stream_stderr
  | _ -> None

type patch_apply_status =
  | Patch_completed
  | Patch_failed
  | Patch_declined

let patch_apply_status_to_string = function
  | Patch_completed -> "completed"
  | Patch_failed -> "failed"
  | Patch_declined -> "declined"

let patch_apply_status_of_string = function
  | "completed" -> Some Patch_completed
  | "failed" -> Some Patch_failed
  | "declined" -> Some Patch_declined
  | _ -> None

(* HashMap<String, FileChange> changes maps *)
type file_changes = (string * Approvals.file_change) list

let file_changes_to_json changes =
  J.Object (List.map (fun (k, v) -> (k, Approvals.file_change_to_json v)) changes)

(* HashMap<String, FileChange>: duplicate paths are last-wins
   (round 83), never kept verbatim. *)
let dedupe_last_wins pairs =
  List.fold_left
    (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
    [] pairs
  |> List.rev

let file_changes_of_json = function
  | J.Object pairs ->
      dedupe_last_wins
        (List.filter_map
           (fun (k, v) ->
             match Approvals.file_change_of_json v with
             | Ok fc -> Some (k, fc)
             | Error _ -> None)
           pairs)
  | _ -> []

(* Round 53 strict form: a malformed FileChange element is a
   serde error, never silently dropped from the changes map. *)
let file_changes_of_json_result = function
  | J.Object pairs ->
      Result.map dedupe_last_wins
        (map_result
           (fun (k, v) ->
             match Approvals.file_change_of_json v with
             | Ok fc -> Ok (k, fc)
             | Error e -> Error e)
           pairs)
  | _ -> Error "file_changes: expected object"

(* ---------- Request permissions / user input -------------------------- *)

type permission_grant_scope = Grant_turn | Grant_session

let permission_grant_scope_to_string = function
  | Grant_turn -> "turn"
  | Grant_session -> "session"

let permission_grant_scope_of_string = function
  | "turn" -> Some Grant_turn
  | "session" -> Some Grant_session
  | _ -> None

(* RequestPermissionProfile { network, file_system } (deny_unknown_fields);
   same field types as AdditionalPermissionProfile, distinct upstream type *)
type request_permission_profile = {
  rpp_network : Models.network_permissions option;
  rpp_file_system : Models.file_system_permissions option;
}

let request_permission_profile_is_empty p =
  p.rpp_network = None && p.rpp_file_system = None

let request_permission_profile_to_json p =
  Models.additional_profile_to_json
    { Models.add_network = p.rpp_network; add_file_system = p.rpp_file_system }

(* Strict serde form (round 69): RequestPermissionProfile is
   deny_unknown_fields upstream, unlike AdditionalPermissionProfile,
   so a forged extra field (or the app-server camelCase
   fileSystem spelling) is an error, never silently ignored. *)
let request_permission_profile_of_json j =
  match j with
  | J.Object fields -> (
      match
        List.find_opt
          (fun (k, _) -> k <> "network" && k <> "file_system")
          fields
      with
      | Some (k, _) ->
          Error
            ("unknown field `" ^ k
           ^ "`, expected `network` or `file_system`")
      | None -> (
          match Models.additional_profile_of_json j with
          | Ok a ->
              Ok
                {
                  rpp_network = a.Models.add_network;
                  rpp_file_system = a.add_file_system;
                }
          | Error e -> Error e))
  | _ -> Error "invalid type for `permissions`, expected a struct"

let request_permission_profile_to_additional p : Models.additional_permission_profile =
  { Models.add_network = p.rpp_network; add_file_system = p.rpp_file_system }

let request_permission_profile_of_additional
    (a : Models.additional_permission_profile) =
  { rpp_network = a.Models.add_network; rpp_file_system = a.add_file_system }

type request_permissions_args = {
  rpa_environment_id : string option;
  rpa_reason : string option;
  rpa_permissions : request_permission_profile;
}

(* RequestPermissionsArgs serde shape (request_permissions.rs,
   round 34: previously no codec): environment_id renames to
   environment_id with alias environmentId (both spellings
   present is a duplicate-field error), reason is
   skip_serializing_if none, permissions is required. *)
let request_permissions_args_to_json a =
  J.obj
    [
      ("environment_id", J.opt (fun s -> J.String s) a.rpa_environment_id);
      ("reason", J.opt (fun s -> J.String s) a.rpa_reason);
      ( "permissions",
        J.some (request_permission_profile_to_json a.rpa_permissions) );
    ]

(* Strict serde form (round 69): duplicate known fields (either
   environment spelling, reason, permissions) are duplicate-field
   errors, and a present wrong-typed environment_id / reason is
   an error, never cleared to None. Unknown fields are ignored
   (no deny_unknown_fields upstream). *)
let request_permissions_args_of_json j =
  let ctx = "request_permissions_args" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "environment_id"; "environmentId"; "reason"; "permissions" ]
  in
  if J.find "environment_id" j <> None && J.find "environmentId" j <> None
  then Error "duplicate field `environment_id`"
  else
    let* rpa_environment_id =
      match default_opt_string_r ctx j "environment_id" with
      | Ok (Some _ as v) -> Ok v
      | Ok None -> default_opt_string_r ctx j "environmentId"
      | Error e -> Error e
    in
    let* rpa_reason = default_opt_string_r ctx j "reason" in
    match J.find "permissions" j with
    | None -> Error "request_permissions_args.permissions: missing"
    | Some permissions -> (
        match request_permission_profile_of_json permissions with
        | Error e -> Error e
        | Ok rpa_permissions ->
            Ok { rpa_environment_id; rpa_reason; rpa_permissions })

type request_permissions_response = {
  rpr_permissions : request_permission_profile;
  rpr_scope : permission_grant_scope;
  rpr_strict_auto_review : bool;
}

(* RequestPermissionsResponse serde shape (request_permissions.rs):
   scope defaults to turn, strict_auto_review defaults to false
   and is skipped when false; permissions is required. *)
let request_permissions_response_to_json r =
  J.obj
    [
      ( "permissions",
        J.some (request_permission_profile_to_json r.rpr_permissions) );
      ( "scope",
        J.some (J.String (permission_grant_scope_to_string r.rpr_scope)) );
      ( "strict_auto_review",
        if r.rpr_strict_auto_review then J.some (J.Bool true) else None );
    ]

(* Strict serde form (round 69): scope / strict_auto_review
   default only when absent; a present bogus or wrong-typed
   value is an error, never degraded to a turn grant or a
   cleared strict review. Duplicate known fields are
   duplicate-field errors; unknown fields are ignored. *)
let request_permissions_response_of_json j =
  let ctx = "request_permissions_response" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "permissions"; "scope"; "strict_auto_review" ]
  in
  let* rpr_scope =
    match J.find "scope" j with
    | None -> Ok Grant_turn
    | Some (J.String s) -> (
        match permission_grant_scope_of_string s with
        | Some scope -> Ok scope
        | None ->
            Error
              (Printf.sprintf
                 "%s.scope: unknown variant `%s`, expected `turn` or \
                  `session`"
                 ctx s))
    | Some _ -> Error (ctx ^ ".scope: expected string")
  in
  let* rpr_strict_auto_review =
    match J.find "strict_auto_review" j with
    | None -> Ok false
    | Some (J.Bool b) -> Ok b
    | Some _ -> Error (ctx ^ ".strict_auto_review: expected bool")
  in
  match J.find "permissions" j with
  | None -> Error "request_permissions_response.permissions: missing"
  | Some permissions -> (
      match request_permission_profile_of_json permissions with
      | Error e -> Error e
      | Ok rpr_permissions ->
          Ok { rpr_permissions; rpr_scope; rpr_strict_auto_review })

type request_user_input_question_option = {
  ruiqo_label : string;
  ruiqo_description : string;
}

type request_user_input_question = {
  ruiq_id : string;
  ruiq_header : string;
  ruiq_question : string;
  ruiq_is_other : bool; (* isOther *)
  ruiq_is_secret : bool; (* isSecret *)
  ruiq_options : request_user_input_question_option list option;
}

let request_user_input_question_to_json q =
  J.obj
    [
      ("id", J.some (J.String q.ruiq_id));
      ("header", J.some (J.String q.ruiq_header));
      ("question", J.some (J.String q.ruiq_question));
      ("isOther", J.some (J.Bool q.ruiq_is_other));
      ("isSecret", J.some (J.Bool q.ruiq_is_secret));
      ( "options",
        J.opt
          (fun xs ->
            J.Array
              (List.map
                 (fun o ->
                   J.obj
                     [
                       ("label", J.some (J.String o.ruiqo_label));
                       ("description", J.some (J.String o.ruiqo_description));
                     ])
                 xs))
          q.ruiq_options );
    ]

let request_user_input_question_of_json j =
  Ok
    {
      ruiq_id = str_or j "id";
      ruiq_header = str_or j "header";
      ruiq_question = str_or j "question";
      ruiq_is_other = J.bool_or j "isOther" false;
      ruiq_is_secret = J.bool_or j "isSecret" false;
      ruiq_options =
        (match J.opt_array j "options" with
         | None -> None
         | Some xs ->
             Some
               (List.map
                  (fun o ->
                    {
                      ruiqo_label = str_or o "label";
                      ruiqo_description = str_or o "description";
                    })
                  xs));
    }

(* Strict form (request_user_input.rs; round 71 correction
   of the round 53 overshoot): id/header/question required
   strings, isOther/isSecret serde(default) bools (missing
   is false, null / wrong type errors), options is a plain
   Option (missing or null is None, upstream serde Option
   semantics) of required label/description pairs, and
   duplicate known fields error like the serde derive.
   Unknown fields are ignored (no deny_unknown_fields). *)
let request_user_input_question_of_json_result j =
  let ctx = "request_user_input_question" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "id"; "header"; "question"; "isOther"; "isSecret"; "options" ]
  in
  let* _ = req_string_r ctx j "id" in
  let* _ = req_string_r ctx j "header" in
  let* _ = req_string_r ctx j "question" in
  let bool_default key =
    match J.find key j with
    | None -> Ok ()
    | Some (J.Bool _) -> Ok ()
    | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)
  in
  let* () = bool_default "isOther" in
  let* () = bool_default "isSecret" in
  let* () =
    match J.find "options" j with
    | None | Some J.Null -> Ok ()
    | Some (J.Array xs) ->
        let* _ =
          map_result
            (fun o ->
              let* () =
                no_duplicate_fields_early_r ctx o [ "label"; "description" ]
              in
              let* _ = req_string_r ctx o "label" in
              req_string_r ctx o "description")
            xs
        in
        Ok ()
    | Some _ -> Error (ctx ^ ".options: expected array")
  in
  request_user_input_question_of_json j

type request_user_input_args = {
  ruia_questions : request_user_input_question list;
  ruia_is_blocking : bool; (* isBlocking *)
  ruia_auto_resolution_ms : int64 option; (* autoResolutionMs *)
}

type request_user_input_answer = { ruia_answers : string list }

type request_user_input_response = {
  ruir_answers : (string * request_user_input_answer) list;
}

let request_user_input_args_to_json a =
  J.obj
    [
      ( "questions",
        J.some
          (J.Array (List.map request_user_input_question_to_json a.ruia_questions)) );
      ("isBlocking", J.some (J.Bool a.ruia_is_blocking));
      ("autoResolutionMs", J.opt J.int64 a.ruia_auto_resolution_ms);
    ]

(* Strict serde form (round 71): questions required array,
   isBlocking is a plain bool here (missing / null / wrong
   type errors, unlike the event legacy default),
   autoResolutionMs is Option<u64> (missing or null is
   None), duplicate known fields error, unknown ignored. *)
let request_user_input_args_of_json j =
  let ctx = "RequestUserInputArgs" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "questions"; "isBlocking"; "autoResolutionMs" ]
  in
  let* questions = req_field_r ctx j "questions" in
  let* ruia_questions =
    match questions with
    | J.Array xs -> map_result request_user_input_question_of_json_result xs
    | _ -> Error (ctx ^ ".questions: expected array")
  in
  let* ruia_is_blocking =
    match J.find "isBlocking" j with
    | None -> Error (ctx ^ ": missing field `isBlocking`")
    | Some (J.Bool b) -> Ok b
    | Some _ -> Error (ctx ^ ".isBlocking: expected bool")
  in
  let* ruia_auto_resolution_ms =
    match J.find "autoResolutionMs" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match J.as_int64 v with
        | Some i when i >= 0L -> Ok (Some i)
        | _ -> Error (ctx ^ ".autoResolutionMs: expected u64"))
  in
  Ok { ruia_questions; ruia_is_blocking; ruia_auto_resolution_ms }

let request_user_input_response_to_json r =
  J.obj
    [
      ( "answers",
        J.some
          (J.Object
             (List.map
                (fun (k, a) ->
                  ( k,
                    J.obj
                      [
                        ( "answers",
                          J.some
                            (J.Array
                               (List.map (fun s -> J.String s) a.ruia_answers)) );
                      ] ))
                r.ruir_answers)) );
    ]

(* Strict serde form (round 71): answers required map of
   {answers: Vec<String>}; a duplicate top-level answers
   field errors (derive), a duplicate map key is last-wins
   (HashMap insert), unknown fields ignored. *)
let request_user_input_response_of_json j =
  let ctx = "RequestUserInputResponse" in
  let* () = no_duplicate_fields_early_r ctx j [ "answers" ] in
  let* answers = req_field_r ctx j "answers" in
  match answers with
  | J.Object fields ->
      let* entries =
        map_result
          (fun (k, v) ->
            let* () = no_duplicate_fields_early_r ctx v [ "answers" ] in
            let* inner = req_field_r ctx v "answers" in
            match inner with
            | J.Array xs ->
                let* ruia_answers =
                  map_result
                    (function
                      | J.String s -> Ok s
                      | _ -> Error (ctx ^ ".answers: expected string"))
                    xs
                in
                Ok (k, { ruia_answers })
            | _ -> Error (ctx ^ ".answers: expected array"))
          fields
      in
      let ruir_answers =
        List.fold_left
          (fun acc (k, a) ->
            List.filter (fun (k', _) -> k' <> k) acc @ [ (k, a) ])
          [] entries
      in
      Ok { ruir_answers }
  | _ -> Error (ctx ^ ".answers: expected object")

(* ---------- Dynamic tools (dynamic_tools.rs) -------------------------- *)

type dynamic_tool_call_output_content_item =
  | Dyn_input_text of { text : string }
  | Dyn_input_image of { image_url : string }
  | Dyn_input_audio of { audio_url : string }

let dynamic_tool_call_output_content_item_to_json = function
  | Dyn_input_text { text } ->
      J.obj
        [ ("type", J.some (J.String "inputText")); ("text", J.some (J.String text)) ]
  | Dyn_input_image { image_url } ->
      J.obj
        [
          ("type", J.some (J.String "inputImage"));
          ("imageUrl", J.some (J.String image_url));
        ]
  | Dyn_input_audio { audio_url } ->
      J.obj
        [
          ("type", J.some (J.String "inputAudio"));
          ("audioUrl", J.some (J.String audio_url));
        ]

let dynamic_tool_call_output_content_item_of_json j =
  match J.opt_string j "type" with
  | Some "inputText" -> Ok (Dyn_input_text { text = str_or j "text" })
  | Some "inputImage" -> Ok (Dyn_input_image { image_url = str_or j "imageUrl" })
  | Some "inputAudio" -> Ok (Dyn_input_audio { audio_url = str_or j "audioUrl" })
  | Some other ->
      Error (Printf.sprintf "unknown dynamic tool output content type: %s" other)
  | None -> Error "dynamic_tool_call_output_content_item: missing type"

type dynamic_tool_response = {
  dtr_content_items : dynamic_tool_call_output_content_item list;
  dtr_success : bool;
}

(* DynamicToolCallResult (untagged) *)
type dynamic_tool_call_result =
  | Dyn_result_content_items of dynamic_tool_response
  | Dyn_result_structured_content of {
      structured_content : J.t; (* upstream Value *)
      success : bool;
    }
  | Dyn_result_error of { error_message : string }

let dynamic_tool_call_result_to_json = function
  | Dyn_result_content_items r ->
      J.obj
        [
          ( "contentItems",
            J.some
              (J.Array
                 (List.map dynamic_tool_call_output_content_item_to_json
                    r.dtr_content_items)) );
          ("success", J.some (J.Bool r.dtr_success));
        ]
  | Dyn_result_structured_content { structured_content; success } ->
      J.obj
        [
          ("structuredContent", J.some structured_content);
          ("success", J.some (J.Bool success));
        ]
  | Dyn_result_error { error_message } ->
      J.obj [ ("errorMessage", J.some (J.String error_message)) ]

(* Round 68: untagged variant-try semantics. Arms are tried
   in declaration order; a malformed arm falls through to a
   later matching arm instead of defaulting (success is never
   fabricated false, malformed content items are never
   dropped), duplicate known fields fail their arm, and
   unknown extra fields are ignored. *)
let dynamic_tool_call_result_success = function
  | Dyn_result_content_items r -> r.dtr_success
  | Dyn_result_structured_content { success; _ } -> success
  | Dyn_result_error _ -> false

let dynamic_tool_call_result_of_json j =
  let dup key =
    match j with
    | J.Object fields ->
        List.length (List.filter (fun (k, _) -> k = key) fields) > 1
    | _ -> false
  in
  let success_field () =
    if dup "success" then None
    else match J.find "success" j with Some (J.Bool b) -> Some b | _ -> None
  in
  let item_strict item =
    let item_dup key =
      match item with
      | J.Object fields ->
          List.length (List.filter (fun (k, _) -> k = key) fields) > 1
      | _ -> false
    in
    if item_dup "type" then Error "duplicate field `type`"
    else
      match J.opt_string item "type" with
      | Some ("inputText" as tag) | Some ("inputImage" as tag)
      | Some ("inputAudio" as tag) ->
          let key =
            match tag with
            | "inputText" -> "text"
            | "inputImage" -> "imageUrl"
            | _ -> "audioUrl"
          in
          if item_dup key then Error ("duplicate field `" ^ key ^ "`")
          else
            (match J.find key item with
             | Some (J.String _) ->
                 dynamic_tool_call_output_content_item_of_json item
             | _ -> Error ("missing or invalid field `" ^ key ^ "`"))
      | Some other ->
          Error ("unknown dynamic tool output content type: " ^ other)
      | None -> Error "dynamic_tool_call_output_content_item: missing type"
  in
  let try_content () =
    if dup "contentItems" then None
    else
      match J.find "contentItems" j, success_field () with
      | Some (J.Array items), Some success -> (
          match map_result item_strict items with
          | Ok dtr_content_items ->
              Some
                (Dyn_result_content_items
                   { dtr_content_items; dtr_success = success })
          | Error _ -> None)
      | _ -> None
  in
  let try_structured () =
    if dup "structuredContent" then None
    else
      match J.find "structuredContent" j, success_field () with
      | Some structured_content, Some success ->
          Some (Dyn_result_structured_content { structured_content; success })
      | _ -> None
  in
  let try_error () =
    if dup "errorMessage" then None
    else
      match J.find "errorMessage" j with
      | Some (J.String error_message) -> Some (Dyn_result_error { error_message })
      | _ -> None
  in
  match j with
  | J.Object _ -> (
      match try_content () with
      | Some r -> Ok r
      | None -> (
          match try_structured () with
          | Some r -> Ok r
          | None -> (
              match try_error () with
              | Some r -> Ok r
              | None -> Error "dynamic_tool_call_result: no variant matched")))
  | _ -> Error "dynamic_tool_call_result: no variant matched"

(* ---------- Elicitation (approvals.rs, tag="mode") -------------------- *)

type elicitation_request =
  | Elicit_user_verification of {
      meta : J.t option; (* _meta, upstream Value *)
      title : string;
      description : string;
      challenge : string;
    }
  | Elicit_form of {
      meta : J.t option;
      message : string;
      requested_schema : J.t; (* upstream Value *)
    }
  | Elicit_openai_form of {
      meta : J.t option;
      message : string;
      requested_schema : J.t;
    }
  | Elicit_openai_elicitation_form of {
      meta : J.t option;
      message : string;
      requested_schema : J.t;
    }
  | Elicit_url of {
      meta : J.t option;
      message : string;
      url : string;
      elicitation_id : string;
    }

let elicitation_request_to_json = function
  | Elicit_user_verification { meta; title; description; challenge } ->
      J.obj
        [
          ("mode", J.some (J.String "openai/userVerification"));
          ("_meta", meta);
          ("title", J.some (J.String title));
          ("description", J.some (J.String description));
          ("challenge", J.some (J.String challenge));
        ]
  | Elicit_form { meta; message; requested_schema } ->
      J.obj
        [
          ("mode", J.some (J.String "form"));
          ("_meta", meta);
          ("message", J.some (J.String message));
          ("requested_schema", J.some requested_schema);
        ]
  | Elicit_openai_form { meta; message; requested_schema } ->
      J.obj
        [
          ("mode", J.some (J.String "openai/form"));
          ("_meta", meta);
          ("message", J.some (J.String message));
          ("requested_schema", J.some requested_schema);
        ]
  | Elicit_openai_elicitation_form { meta; message; requested_schema } ->
      J.obj
        [
          ("mode", J.some (J.String "openaiForm"));
          ("_meta", meta);
          ("message", J.some (J.String message));
          ("requested_schema", J.some requested_schema);
        ]
  | Elicit_url { meta; message; url; elicitation_id } ->
      J.obj
        [
          ("mode", J.some (J.String "url"));
          ("_meta", meta);
          ("message", J.some (J.String message));
          ("url", J.some (J.String url));
          ("elicitation_id", J.some (J.String elicitation_id));
        ]

let elicitation_request_of_json j =
  let meta =
    match J.find "_meta" j with None | Some J.Null -> None | Some v -> Some v
  in
  let schema =
    Option.value (J.find "requested_schema" j) ~default:J.Null
  in
  match J.opt_string j "mode" with
  | Some "openai/userVerification" ->
      Ok
        (Elicit_user_verification
           {
             meta;
             title = str_or j "title";
             description = str_or j "description";
             challenge = str_or j "challenge";
           })
  | Some "form" ->
      Ok (Elicit_form { meta; message = str_or j "message"; requested_schema = schema })
  | Some "openai/form" ->
      Ok
        (Elicit_openai_form
           { meta; message = str_or j "message"; requested_schema = schema })
  | Some "openaiForm" ->
      Ok
        (Elicit_openai_elicitation_form
           { meta; message = str_or j "message"; requested_schema = schema })
  | Some "url" ->
      Ok
        (Elicit_url
           {
             meta;
             message = str_or j "message";
             url = str_or j "url";
             elicitation_id = str_or j "elicitation_id";
           })
  | Some other -> Error (Printf.sprintf "unknown elicitation mode: %s" other)
  | None -> Error "elicitation_request: missing mode"

(* Round 53 strict form (approvals.rs ElicitationRequest):
   every variant field is a required string / JsonValue;
   only _meta defaults. *)
let elicitation_request_of_json_result j =
  let ctx = "elicitation_request" in
  let* mode = req_string_r ctx j "mode" in
  let* () =
    match mode with
    | "openai/userVerification" ->
        let* () =
          no_duplicate_fields_early_r ctx j
            [ "mode"; "_meta"; "title"; "description"; "challenge" ]
        in
        let* _ = req_string_r ctx j "title" in
        let* _ = req_string_r ctx j "description" in
        let* _ = req_string_r ctx j "challenge" in
        Ok ()
    | "form" | "openai/form" | "openaiForm" ->
        let* () =
          no_duplicate_fields_early_r ctx j
            [ "mode"; "_meta"; "message"; "requested_schema" ]
        in
        let* _ = req_string_r ctx j "message" in
        let* _ = req_field_r ctx j "requested_schema" in
        Ok ()
    | "url" ->
        let* () =
          no_duplicate_fields_early_r ctx j
            [ "mode"; "_meta"; "message"; "url"; "elicitation_id" ]
        in
        let* _ = req_string_r ctx j "message" in
        let* _ = req_string_r ctx j "url" in
        let* _ = req_string_r ctx j "elicitation_id" in
        Ok ()
    | other -> Error (Printf.sprintf "unknown elicitation mode: %s" other)
  in
  elicitation_request_of_json j

type elicitation_action = Elicit_accept | Elicit_decline | Elicit_cancel

let elicitation_action_to_string = function
  | Elicit_accept -> "accept"
  | Elicit_decline -> "decline"
  | Elicit_cancel -> "cancel"

let elicitation_action_of_string = function
  | "accept" -> Some Elicit_accept
  | "decline" -> Some Elicit_decline
  | "cancel" -> Some Elicit_cancel
  | _ -> None

(* ---------- Guardian assessment (approvals.rs) ------------------------ *)

type guardian_risk_level = Risk_low | Risk_medium | Risk_high | Risk_critical

let guardian_risk_level_to_string = function
  | Risk_low -> "low"
  | Risk_medium -> "medium"
  | Risk_high -> "high"
  | Risk_critical -> "critical"

let guardian_risk_level_of_string = function
  | "low" -> Some Risk_low
  | "medium" -> Some Risk_medium
  | "high" -> Some Risk_high
  | "critical" -> Some Risk_critical
  | _ -> None

type guardian_user_authorization =
  | Authz_unknown
  | Authz_low
  | Authz_medium
  | Authz_high

let guardian_user_authorization_to_string = function
  | Authz_unknown -> "unknown"
  | Authz_low -> "low"
  | Authz_medium -> "medium"
  | Authz_high -> "high"

let guardian_user_authorization_of_string = function
  | "unknown" -> Some Authz_unknown
  | "low" -> Some Authz_low
  | "medium" -> Some Authz_medium
  | "high" -> Some Authz_high
  | _ -> None

type guardian_assessment_outcome = Guardian_allow | Guardian_deny

let guardian_assessment_outcome_to_string = function
  | Guardian_allow -> "allow"
  | Guardian_deny -> "deny"

type guardian_assessment_status =
  | Guardian_in_progress
  | Guardian_approved
  | Guardian_denied
  | Guardian_timed_out
  | Guardian_aborted

let guardian_assessment_status_to_string = function
  | Guardian_in_progress -> "in_progress"
  | Guardian_approved -> "approved"
  | Guardian_denied -> "denied"
  | Guardian_timed_out -> "timed_out"
  | Guardian_aborted -> "aborted"

let guardian_assessment_status_of_string = function
  | "in_progress" -> Some Guardian_in_progress
  | "approved" -> Some Guardian_approved
  | "denied" -> Some Guardian_denied
  | "timed_out" -> Some Guardian_timed_out
  | "aborted" -> Some Guardian_aborted
  | _ -> None

type guardian_assessment_decision_source = Guardian_source_agent

let guardian_assessment_decision_source_to_string = function
  | Guardian_source_agent -> "agent"

let guardian_assessment_decision_source_of_string = function
  | "agent" -> Some Guardian_source_agent
  | _ -> None

type guardian_command_source = Guardian_shell | Guardian_unified_exec

let guardian_command_source_to_string = function
  | Guardian_shell -> "shell"
  | Guardian_unified_exec -> "unified_exec"

let guardian_command_source_of_string = function
  | "shell" -> Some Guardian_shell
  | "unified_exec" -> Some Guardian_unified_exec
  | _ -> None

type guardian_review_reason =
  | Review_reason_policy
  | Review_reason_fresh_required
  | Review_reason_missing_score
  | Review_reason_stale_score
  | Review_reason_invalid_score
  | Review_reason_incompatible_compaction
  | Review_reason_elevated_risk
  | Review_reason_scoring_failure
  | Review_reason_authorization_changed
  | Review_reason_unknown (* serde(other) *)

let guardian_review_reason_to_string = function
  | Review_reason_policy -> "policy"
  | Review_reason_fresh_required -> "fresh_required"
  | Review_reason_missing_score -> "missing_score"
  | Review_reason_stale_score -> "stale_score"
  | Review_reason_invalid_score -> "invalid_score"
  | Review_reason_incompatible_compaction -> "incompatible_compaction"
  | Review_reason_elevated_risk -> "elevated_risk"
  | Review_reason_scoring_failure -> "scoring_failure"
  | Review_reason_authorization_changed -> "authorization_changed"
  | Review_reason_unknown -> "unknown"

let guardian_review_reason_of_string = function
  | "policy" -> Review_reason_policy
  | "fresh_required" -> Review_reason_fresh_required
  | "missing_score" -> Review_reason_missing_score
  | "stale_score" -> Review_reason_stale_score
  | "invalid_score" -> Review_reason_invalid_score
  | "incompatible_compaction" -> Review_reason_incompatible_compaction
  | "elevated_risk" -> Review_reason_elevated_risk
  | "scoring_failure" -> Review_reason_scoring_failure
  | "authorization_changed" -> Review_reason_authorization_changed
  | _ -> Review_reason_unknown

type guardian_assessment_action =
  | Guardian_command of {
      source : guardian_command_source;
      command : string;
      cwd : legacy_app_path_string;
    }
  | Guardian_execve of {
      source : guardian_command_source;
      program : string;
      argv : string list;
      cwd : string;
    }
  | Guardian_write_stdin of {
      approval_id : string;
      process_id : string;
      stdin : string;
      cwd : path_uri;
    }
  | Guardian_apply_patch of {
      cwd : legacy_app_path_string;
      files : legacy_app_path_string list;
    }
  | Guardian_network_access of {
      target : string;
      host : string;
      protocol : Approvals.network_approval_protocol;
      port : int64;
    }
  | Guardian_mcp_tool_call of {
      server : string;
      tool_name : string;
      connector_id : string option;
      connector_name : string option;
      tool_title : string option;
    }
  | Guardian_request_permissions of {
      reason : string option;
      permissions : request_permission_profile;
    }

let guardian_assessment_action_to_json = function
  | Guardian_command { source; command; cwd } ->
      J.obj
        [
          ("type", J.some (J.String "command"));
          ("source", J.some (J.String (guardian_command_source_to_string source)));
          ("command", J.some (J.String command));
          ("cwd", J.some (J.String cwd));
        ]
  | Guardian_execve { source; program; argv; cwd } ->
      J.obj
        [
          ("type", J.some (J.String "execve"));
          ("source", J.some (J.String (guardian_command_source_to_string source)));
          ("program", J.some (J.String program));
          str_list_field "argv" argv;
          ("cwd", J.some (J.String cwd));
        ]
  | Guardian_write_stdin { approval_id; process_id; stdin; cwd } ->
      J.obj
        [
          ("type", J.some (J.String "write_stdin"));
          ("approval_id", J.some (J.String approval_id));
          ("process_id", J.some (J.String process_id));
          ("stdin", J.some (J.String stdin));
          ("cwd", J.some (J.String (Path_uri.path_uri_to_string cwd)));
        ]
  | Guardian_apply_patch { cwd; files } ->
      J.obj
        [
          ("type", J.some (J.String "apply_patch"));
          ("cwd", J.some (J.String cwd));
          str_list_field "files" files;
        ]
  | Guardian_network_access { target; host; protocol; port } ->
      J.obj
        [
          ("type", J.some (J.String "network_access"));
          ("target", J.some (J.String target));
          ("host", J.some (J.String host));
          ( "protocol",
            J.some
              (J.String (Approvals.network_approval_protocol_to_string protocol)) );
          ("port", J.some (J.int64 port));
        ]
  | Guardian_mcp_tool_call { server; tool_name; connector_id; connector_name; tool_title } ->
      J.obj
        [
          ("type", J.some (J.String "mcp_tool_call"));
          ("server", J.some (J.String server));
          ("tool_name", J.some (J.String tool_name));
          ( "connector_id",
            J.some (match connector_id with None -> J.Null | Some s -> J.String s) );
          ( "connector_name",
            J.some (match connector_name with None -> J.Null | Some s -> J.String s) );
          ( "tool_title",
            J.some (match tool_title with None -> J.Null | Some s -> J.String s) );
        ]
  | Guardian_request_permissions { reason; permissions } ->
      J.obj
        [
          ("type", J.some (J.String "request_permissions"));
          ( "reason",
            J.some (match reason with None -> J.Null | Some s -> J.String s) );
          ("permissions", J.some (request_permission_profile_to_json permissions));
        ]

let guardian_assessment_action_of_json j =
  let source () =
    Option.value
      (Option.bind (J.opt_string j "source") guardian_command_source_of_string)
      ~default:Guardian_shell
  in
  match J.opt_string j "type" with
  | Some "command" ->
      Ok
        (Guardian_command
           { source = source (); command = str_or j "command"; cwd = str_or j "cwd" })
  | Some "execve" ->
      Ok
        (Guardian_execve
           {
             source = source ();
             program = str_or j "program";
             argv = J.string_list j "argv";
             cwd = str_or j "cwd";
           })
  | Some "write_stdin" ->
      Ok
        (Guardian_write_stdin
           {
             approval_id = str_or j "approval_id";
             process_id = str_or j "process_id";
             stdin = str_or j "stdin";
             cwd =
               (match Path_uri.path_uri_parse (str_or j "cwd") with
                | Ok u -> u
                | Error _ -> Path_uri.from_abs_path "/");
           })
  | Some "apply_patch" ->
      Ok
        (Guardian_apply_patch
           { cwd = str_or j "cwd"; files = J.string_list j "files" })
  | Some "network_access" ->
      Ok
        (Guardian_network_access
           {
             target = str_or j "target";
             host = str_or j "host";
             protocol =
               (match
                  Approvals.network_approval_protocol_of_string
                    (Option.value (J.opt_string j "protocol") ~default:"https")
                with
                | Ok p -> p
                | Error _ -> Approvals.Proto_https);
             port = J.int64_or j "port" 0L;
           })
  | Some "mcp_tool_call" ->
      Ok
        (Guardian_mcp_tool_call
           {
             server = str_or j "server";
             tool_name = str_or j "tool_name";
             connector_id = J.opt_string j "connector_id";
             connector_name = J.opt_string j "connector_name";
             tool_title = J.opt_string j "tool_title";
           })
  | Some "request_permissions" -> (
      match
        request_permission_profile_of_json
          (Option.value (J.find "permissions" j) ~default:(J.Object []))
      with
      | Ok permissions ->
          Ok
            (Guardian_request_permissions
               { reason = J.opt_string j "reason"; permissions })
      | Error e -> Error e)
  | Some other -> Error (Printf.sprintf "unknown guardian assessment action: %s" other)
  | None -> Error "guardian_assessment_action: missing type"

(* Round 53 strict form (approvals.rs GuardianAssessmentAction):
   source/protocol are closed enums, every variant field is
   required; a near-miss source never degrades to shell and a
   malformed network protocol never degrades to https. *)
let guardian_assessment_action_of_json_result j =
  let ctx = "guardian_assessment_action" in
  let string_list key =
    let* v = req_field_r ctx j key in
    match v with
    | J.Array xs ->
        let* _ =
          map_result
            (function
              | J.String s -> Ok s
              | _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key))
            xs
        in
        Ok ()
    | _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)
  in
  let* tag = req_string_r ctx j "type" in
  let* () =
    match tag with
    | "command" ->
        let* () =
          no_duplicate_fields_early_r ctx j
            [ "type"; "source"; "command"; "cwd" ]
        in
        let* _ = req_enum_r ctx j "source" guardian_command_source_of_string in
        let* _ = req_string_r ctx j "command" in
        let* _ = req_string_r ctx j "cwd" in
        Ok ()
    | "execve" ->
        let* () =
          no_duplicate_fields_early_r ctx j
            [ "type"; "source"; "program"; "argv"; "cwd" ]
        in
        let* _ = req_enum_r ctx j "source" guardian_command_source_of_string in
        let* _ = req_string_r ctx j "program" in
        let* () = string_list "argv" in
        let* cwd = req_string_r ctx j "cwd" in
        (* AbsolutePathBuf: relative spelling is an error
           without a deserialization base (round 83). *)
        if String.length cwd > 0 && cwd.[0] = '/' then Ok ()
        else Error (ctx ^ ".cwd: expected absolute path")
    | "write_stdin" ->
        let* () =
          no_duplicate_fields_early_r ctx j
            [ "type"; "approval_id"; "process_id"; "stdin"; "cwd" ]
        in
        let* _ = req_string_r ctx j "approval_id" in
        let* _ = req_string_r ctx j "process_id" in
        let* _ = req_string_r ctx j "stdin" in
        let* cwd = req_string_r ctx j "cwd" in
        (* PathUri deserialize is a strict parse, never a
           degradation to the root path (round 83). *)
        (match Path_uri.path_uri_parse cwd with
         | Ok _ -> Ok ()
         | Error e -> Error (Path_uri.parse_error_to_string e))
    | "apply_patch" ->
        let* () =
          no_duplicate_fields_early_r ctx j [ "type"; "cwd"; "files" ]
        in
        let* _ = req_string_r ctx j "cwd" in
        string_list "files"
    | "network_access" ->
        let* () =
          no_duplicate_fields_early_r ctx j
            [ "type"; "target"; "host"; "protocol"; "port" ]
        in
        let* _ = req_string_r ctx j "target" in
        let* _ = req_string_r ctx j "host" in
        let* protocol = req_string_r ctx j "protocol" in
        let* () =
          match Approvals.network_approval_protocol_of_string protocol with
          | Ok _ -> Ok ()
          | Error e -> Error e
        in
        let* port = req_int64_r ctx j "port" in
        if port < 0L || port > 65535L then
          Error (ctx ^ ".port: expected u16")
        else Ok ()
    | "mcp_tool_call" ->
        let* () =
          no_duplicate_fields_early_r ctx j
            [ "type"; "server"; "tool_name"; "connector_id";
              "connector_name"; "tool_title" ]
        in
        let* _ = req_string_r ctx j "server" in
        let* _ = req_string_r ctx j "tool_name" in
        (* Option fields: absent is None (round 83). *)
        let* _ = default_opt_string_r ctx j "connector_id" in
        let* _ = default_opt_string_r ctx j "connector_name" in
        let* _ = default_opt_string_r ctx j "tool_title" in
        Ok ()
    | "request_permissions" ->
        let* () =
          no_duplicate_fields_early_r ctx j
            [ "type"; "reason"; "permissions" ]
        in
        let* _ = default_opt_string_r ctx j "reason" in
        let* permissions = req_field_r ctx j "permissions" in
        (match request_permission_profile_of_json permissions with
         | Ok _ -> Ok ()
         | Error e -> Error e)
    | other ->
        Error (Printf.sprintf "unknown guardian assessment action: %s" other)
  in
  guardian_assessment_action_of_json j

(* ---------- Review (protocol.rs + review_format.rs) ------------------- *)

type review_target =
  | Review_uncommitted_changes
  | Review_base_branch of { branch : string }
  | Review_commit of { sha : string; title : string option }
  | Review_custom of { instructions : string }

let review_target_to_json = function
  | Review_uncommitted_changes ->
      J.obj [ ("type", J.some (J.String "uncommittedChanges")) ]
  | Review_base_branch { branch } ->
      J.obj
        [
          ("type", J.some (J.String "baseBranch"));
          ("branch", J.some (J.String branch));
        ]
  | Review_commit { sha; title } ->
      J.obj
        [
          ("type", J.some (J.String "commit"));
          ("sha", J.some (J.String sha));
          ( "title",
            J.some (match title with None -> J.Null | Some s -> J.String s) );
        ]
  | Review_custom { instructions } ->
      J.obj
        [
          ("type", J.some (J.String "custom"));
          ("instructions", J.some (J.String instructions));
        ]

(* Strict serde form (round 59): internally tagged
   camelCase enum; variant fields are required strings,
   commit title is Option (missing-as-None). *)
let review_target_of_json j =
  let ctx = "ReviewTarget" in
  match J.opt_string j "type" with
  | Some "uncommittedChanges" ->
      let* () = no_duplicate_fields_early_r ctx j [ "type" ] in
      Ok Review_uncommitted_changes
  | Some "baseBranch" ->
      let* () = no_duplicate_fields_early_r ctx j [ "type"; "branch" ] in
      let* branch = req_string_r ctx j "branch" in
      Ok (Review_base_branch { branch })
  | Some "commit" ->
      let* () =
        no_duplicate_fields_early_r ctx j [ "type"; "sha"; "title" ]
      in
      let* sha = req_string_r ctx j "sha" in
      let* title = default_opt_string_r ctx j "title" in
      Ok (Review_commit { sha; title })
  | Some "custom" ->
      let* () =
        no_duplicate_fields_early_r ctx j [ "type"; "instructions" ]
      in
      let* instructions = req_string_r ctx j "instructions" in
      Ok (Review_custom { instructions })
  | Some other -> Error (Printf.sprintf "unknown review target: %s" other)
  | None -> Error "review_target: missing type"

type review_request = {
  rr_target : review_target;
  rr_user_facing_hint : string option;
}

type review_line_range = { rlr_start : int64; rlr_end : int64 }

type review_code_location = {
  rcl_absolute_file_path : string;
  rcl_line_range : review_line_range;
}

type review_finding = {
  rf_title : string;
  rf_body : string;
  rf_confidence_score : float;
  rf_priority : int64;
  rf_code_location : review_code_location;
}

type review_output_event = {
  roe_findings : review_finding list;
  roe_overall_correctness : string;
  roe_overall_explanation : string;
  roe_overall_confidence_score : float;
}

let review_output_event_default =
  {
    roe_findings = [];
    roe_overall_correctness = "";
    roe_overall_explanation = "";
    roe_overall_confidence_score = 0.0;
  }

let review_finding_to_json f =
  J.obj
    [
      ("title", J.some (J.String f.rf_title));
      ("body", J.some (J.String f.rf_body));
      ("confidence_score", J.some (J.float f.rf_confidence_score));
      ("priority", J.some (J.int64 f.rf_priority));
      ( "code_location",
        J.some
          (J.obj
             [
               ( "absolute_file_path",
                 J.some (J.String f.rf_code_location.rcl_absolute_file_path) );
               ( "line_range",
                 J.some
                   (J.obj
                      [
                        ( "start",
                          J.some (J.int64 f.rf_code_location.rcl_line_range.rlr_start) );
                        ( "end",
                          J.some (J.int64 f.rf_code_location.rcl_line_range.rlr_end) );
                      ]) );
             ]) );
    ]

(* Strict serde form (round 59): findings are required
   structs, priority i32, line range u32 bounds. *)
let review_finding_of_json j =
  let ctx = "ReviewFinding" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "title"; "body"; "confidence_score"; "priority"; "code_location" ]
  in
  let* rf_title = req_string_r ctx j "title" in
  let* rf_body = req_string_r ctx j "body" in
  let* rf_confidence_score =
    let* v = req_field_r ctx j "confidence_score" in
    match J.as_float v with
    | Some f -> Ok f
    | None -> Error (ctx ^ ".confidence_score: expected f32")
  in
  let* rf_priority =
    let* i = req_int64_r ctx j "priority" in
    if i >= -2147483648L && i <= 2147483647L then Ok i
    else Error (ctx ^ ".priority: expected i32")
  in
  let* loc = req_field_r ctx j "code_location" in
  let* () =
    no_duplicate_fields_early_r "ReviewCodeLocation" loc
      [ "absolute_file_path"; "line_range" ]
  in
  let* rcl_absolute_file_path =
    req_string_r "ReviewCodeLocation" loc "absolute_file_path"
  in
  let* range = req_field_r "ReviewCodeLocation" loc "line_range" in
  let* () =
    no_duplicate_fields_early_r "ReviewLineRange" range [ "start"; "end" ]
  in
  let* rlr_start =
    req_bounded_int64_r "ReviewLineRange" range "start" "u32" 4294967295L
  in
  let* rlr_end =
    req_bounded_int64_r "ReviewLineRange" range "end" "u32" 4294967295L
  in
  Ok
    {
      rf_title;
      rf_body;
      rf_confidence_score;
      rf_priority;
      rf_code_location =
        { rcl_absolute_file_path;
          rcl_line_range = { rlr_start; rlr_end } };
    }

let review_output_event_to_json o =
  J.obj
    [
      ( "findings",
        J.some (J.Array (List.map review_finding_to_json o.roe_findings)) );
      ("overall_correctness", J.some (J.String o.roe_overall_correctness));
      ("overall_explanation", J.some (J.String o.roe_overall_explanation));
      ("overall_confidence_score", J.some (J.float o.roe_overall_confidence_score));
    ]

let review_output_event_of_json j =
  let ctx = "ReviewOutputEvent" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "findings"; "overall_correctness"; "overall_explanation";
        "overall_confidence_score" ]
  in
  let* findings_json = req_field_r ctx j "findings" in
  let* roe_findings =
    match findings_json with
    | J.Array xs -> map_result review_finding_of_json xs
    | _ -> Error (ctx ^ ".findings: expected array")
  in
  let* roe_overall_correctness = req_string_r ctx j "overall_correctness" in
  let* roe_overall_explanation = req_string_r ctx j "overall_explanation" in
  let* roe_overall_confidence_score =
    let* v = req_field_r ctx j "overall_confidence_score" in
    match J.as_float v with
    | Some f -> Ok f
    | None -> Error (ctx ^ ".overall_confidence_score: expected f32")
  in
  Ok
    {
      roe_findings;
      roe_overall_correctness;
      roe_overall_explanation;
      roe_overall_confidence_score;
    }

(* review_format.rs *)
let review_fallback_message = "Reviewer failed to output a response."

let format_review_location f =
  Printf.sprintf "%s:%Ld-%Ld" f.rf_code_location.rcl_absolute_file_path
    f.rf_code_location.rcl_line_range.rlr_start
    f.rf_code_location.rcl_line_range.rlr_end

let format_review_findings_block findings selection =
  let lines = ref [ "" ] in
  lines :=
    !lines
    @ [ if List.length findings > 1 then "Full review comments:" else "Review comment:" ];
  List.iteri
    (fun idx item ->
      lines := !lines @ [ "" ];
      let title = item.rf_title in
      let location = format_review_location item in
      (match selection with
       | Some flags ->
           let checked =
             match List.nth_opt flags idx with Some b -> b | None -> true
           in
           lines :=
             !lines
             @ [
                 Printf.sprintf "- %s %s \xe2\x80\x94 %s"
                   (if checked then "[x]" else "[ ]")
                   title location;
               ]
       | None ->
           lines :=
             !lines @ [ Printf.sprintf "- %s \xe2\x80\x94 %s" title location ]);
      (* Rust str::lines (unit-test round 10): an empty body
         has no lines, a trailing newline adds none, and a
         CR is stripped only as part of a CRLF terminator --
         a lone trailing CR on the final line stays. *)
      let body_lines =
        if item.rf_body = "" then []
        else
          let terminated =
            item.rf_body.[String.length item.rf_body - 1] = '\n'
          in
          let parts = String.split_on_char '\n' item.rf_body in
          let parts =
            if terminated then
              match List.rev parts with
              | "" :: rest -> List.rev rest
              | _ -> parts
            else parts
          in
          let last = List.length parts - 1 in
          List.mapi
            (fun idx line ->
              let n = String.length line in
              if (terminated || idx < last) && n > 0 && line.[n - 1] = '\r'
              then String.sub line 0 (n - 1)
              else line)
            parts
      in
      List.iter
        (fun body_line -> lines := !lines @ [ "  " ^ body_line ])
        body_lines)
    findings;
  String.concat "\n" !lines

let render_review_output_text output =
  let sections = ref [] in
  let explanation = J.rust_trim output.roe_overall_explanation in
  if explanation <> "" then sections := !sections @ [ explanation ];
  if output.roe_findings <> [] then begin
    let trimmed =
      J.rust_trim (format_review_findings_block output.roe_findings None)
    in
    if trimmed <> "" then sections := !sections @ [ trimmed ]
  end;
  match !sections with
  | [] -> review_fallback_message
  | _ -> String.concat "\n\n" !sections

(* ---------- Hooks (protocol.rs Hook* ) -------------------------------- *)

type hook_event_name =
  | Hook_pre_tool_use | Hook_permission_request | Hook_post_tool_use
  | Hook_pre_compact | Hook_post_compact | Hook_session_start
  | Hook_session_end | Hook_user_prompt_submit | Hook_subagent_start
  | Hook_subagent_stop | Hook_stop | Hook_interrupt | Hook_pre_model_request
  | Hook_post_model_request

let hook_event_name_to_string = function
  | Hook_pre_tool_use -> "pre_tool_use"
  | Hook_permission_request -> "permission_request"
  | Hook_post_tool_use -> "post_tool_use"
  | Hook_pre_compact -> "pre_compact"
  | Hook_post_compact -> "post_compact"
  | Hook_session_start -> "session_start"
  | Hook_session_end -> "session_end"
  | Hook_user_prompt_submit -> "user_prompt_submit"
  | Hook_subagent_start -> "subagent_start"
  | Hook_subagent_stop -> "subagent_stop"
  | Hook_stop -> "stop"
  | Hook_interrupt -> "interrupt"
  | Hook_pre_model_request -> "pre_model_request"
  | Hook_post_model_request -> "post_model_request"

let hook_event_name_of_string = function
  | "pre_tool_use" -> Some Hook_pre_tool_use
  | "permission_request" -> Some Hook_permission_request
  | "post_tool_use" -> Some Hook_post_tool_use
  | "pre_compact" -> Some Hook_pre_compact
  | "post_compact" -> Some Hook_post_compact
  | "session_start" -> Some Hook_session_start
  | "session_end" -> Some Hook_session_end
  | "user_prompt_submit" -> Some Hook_user_prompt_submit
  | "subagent_start" -> Some Hook_subagent_start
  | "subagent_stop" -> Some Hook_subagent_stop
  | "stop" -> Some Hook_stop
  | "interrupt" -> Some Hook_interrupt
  | "pre_model_request" -> Some Hook_pre_model_request
  | "post_model_request" -> Some Hook_post_model_request
  | _ -> None

type hook_handler_type =
  | Hook_handler_command
  | Hook_handler_mcp_tool
  | Hook_handler_prompt
  | Hook_handler_agent

let hook_handler_type_to_string = function
  | Hook_handler_command -> "command"
  | Hook_handler_mcp_tool -> "mcp_tool"
  | Hook_handler_prompt -> "prompt"
  | Hook_handler_agent -> "agent"

let hook_handler_type_of_string = function
  | "command" -> Some Hook_handler_command
  | "mcp_tool" -> Some Hook_handler_mcp_tool
  | "prompt" -> Some Hook_handler_prompt
  | "agent" -> Some Hook_handler_agent
  | _ -> None

type hook_execution_mode = Hook_sync | Hook_async

let hook_execution_mode_to_string = function
  | Hook_sync -> "sync"
  | Hook_async -> "async"

type hook_scope = Hook_scope_thread | Hook_scope_turn

let hook_scope_to_string = function
  | Hook_scope_thread -> "thread"
  | Hook_scope_turn -> "turn"

type hook_source =
  | Hook_source_system | Hook_source_user | Hook_source_project
  | Hook_source_mdm | Hook_source_session_flags | Hook_source_plugin
  | Hook_source_cloud_requirements | Hook_source_cloud_managed_config
  | Hook_source_legacy_managed_config_file
  | Hook_source_legacy_managed_config_mdm | Hook_source_unknown

let hook_source_to_string = function
  | Hook_source_system -> "system"
  | Hook_source_user -> "user"
  | Hook_source_project -> "project"
  | Hook_source_mdm -> "mdm"
  | Hook_source_session_flags -> "session_flags"
  | Hook_source_plugin -> "plugin"
  | Hook_source_cloud_requirements -> "cloud_requirements"
  | Hook_source_cloud_managed_config -> "cloud_managed_config"
  | Hook_source_legacy_managed_config_file -> "legacy_managed_config_file"
  | Hook_source_legacy_managed_config_mdm -> "legacy_managed_config_mdm"
  | Hook_source_unknown -> "unknown"

let hook_source_of_string = function
  | "system" -> Some Hook_source_system
  | "user" -> Some Hook_source_user
  | "project" -> Some Hook_source_project
  | "mdm" -> Some Hook_source_mdm
  | "session_flags" -> Some Hook_source_session_flags
  | "plugin" -> Some Hook_source_plugin
  | "cloud_requirements" -> Some Hook_source_cloud_requirements
  | "cloud_managed_config" -> Some Hook_source_cloud_managed_config
  | "legacy_managed_config_file" -> Some Hook_source_legacy_managed_config_file
  | "legacy_managed_config_mdm" -> Some Hook_source_legacy_managed_config_mdm
  | "unknown" -> Some Hook_source_unknown
  | _ -> None

type hook_trust_status =
  | Hook_trust_managed
  | Hook_trust_untrusted
  | Hook_trust_trusted
  | Hook_trust_modified

let hook_trust_status_to_string = function
  | Hook_trust_managed -> "managed"
  | Hook_trust_untrusted -> "untrusted"
  | Hook_trust_trusted -> "trusted"
  | Hook_trust_modified -> "modified"

type hook_run_status =
  | Hook_run_running
  | Hook_run_completed
  | Hook_run_failed
  | Hook_run_blocked
  | Hook_run_stopped

let hook_run_status_to_string = function
  | Hook_run_running -> "running"
  | Hook_run_completed -> "completed"
  | Hook_run_failed -> "failed"
  | Hook_run_blocked -> "blocked"
  | Hook_run_stopped -> "stopped"

let hook_run_status_of_string = function
  | "running" -> Some Hook_run_running
  | "completed" -> Some Hook_run_completed
  | "failed" -> Some Hook_run_failed
  | "blocked" -> Some Hook_run_blocked
  | "stopped" -> Some Hook_run_stopped
  | _ -> None

type hook_output_entry_kind =
  | Hook_entry_warning
  | Hook_entry_stop
  | Hook_entry_feedback
  | Hook_entry_context
  | Hook_entry_error

let hook_output_entry_kind_to_string = function
  | Hook_entry_warning -> "warning"
  | Hook_entry_stop -> "stop"
  | Hook_entry_feedback -> "feedback"
  | Hook_entry_context -> "context"
  | Hook_entry_error -> "error"

let hook_output_entry_kind_of_string = function
  | "warning" -> Some Hook_entry_warning
  | "stop" -> Some Hook_entry_stop
  | "feedback" -> Some Hook_entry_feedback
  | "context" -> Some Hook_entry_context
  | "error" -> Some Hook_entry_error
  | _ -> None

type hook_output_entry = { hoe_kind : hook_output_entry_kind; hoe_text : string }

type hook_run_summary = {
  (* builtin: serde(skip) upstream, never on the wire, defaults false *)
  hrs_builtin : bool;
  hrs_id : string;
  hrs_event_name : hook_event_name;
  hrs_handler_type : hook_handler_type;
  hrs_execution_mode : hook_execution_mode;
  hrs_scope : hook_scope;
  hrs_source_path : legacy_app_path_string;
  hrs_source : hook_source;
  hrs_display_order : int64;
  hrs_status : hook_run_status;
  hrs_status_message : string option;
  hrs_started_at : int64;
  hrs_completed_at : int64 option;
  hrs_duration_ms : int64 option;
  hrs_entries : hook_output_entry list;
}

let hook_run_summary_to_json r =
  J.obj
    [
      ("id", J.some (J.String r.hrs_id));
      ("event_name", J.some (J.String (hook_event_name_to_string r.hrs_event_name)));
      ( "handler_type",
        J.some (J.String (hook_handler_type_to_string r.hrs_handler_type)) );
      ( "execution_mode",
        J.some (J.String (hook_execution_mode_to_string r.hrs_execution_mode)) );
      ("scope", J.some (J.String (hook_scope_to_string r.hrs_scope)));
      ("source_path", J.some (J.String r.hrs_source_path));
      ("source", J.some (J.String (hook_source_to_string r.hrs_source)));
      ("display_order", J.some (J.int64 r.hrs_display_order));
      ("status", J.some (J.String (hook_run_status_to_string r.hrs_status)));
      ( "status_message",
        J.some
          (match r.hrs_status_message with None -> J.Null | Some s -> J.String s) );
      ("started_at", J.some (J.int64 r.hrs_started_at));
      ( "completed_at",
        J.some (match r.hrs_completed_at with None -> J.Null | Some i -> J.int64 i) );
      ( "duration_ms",
        J.some (match r.hrs_duration_ms with None -> J.Null | Some i -> J.int64 i) );
      ( "entries",
        J.some
          (J.Array
             (List.map
                (fun e ->
                  J.obj
                    [
                      ( "kind",
                        J.some (J.String (hook_output_entry_kind_to_string e.hoe_kind)) );
                      ("text", J.some (J.String e.hoe_text));
                    ])
                r.hrs_entries)) );
    ]

(* Strict serde form (round 52, Option correction round 57):
   every field required except source (serde default Unknown)
   and the Option fields (missing-as-None); builtin is
   serde(skip), so a wire builtin is ignored and never
   honoured. Duplicate known fields are serde errors. *)
let hook_output_entry_of_json j =
  let* () =
    no_duplicate_fields_early_r "HookOutputEntry" j [ "kind"; "text" ]
  in
  let* hoe_kind =
    req_enum_r "HookOutputEntry" j "kind" hook_output_entry_kind_of_string
  in
  let* hoe_text = req_string_r "HookOutputEntry" j "text" in
  Ok { hoe_kind; hoe_text }

let hook_execution_mode_of_string = function
  | "sync" -> Some Hook_sync
  | "async" -> Some Hook_async
  | _ -> None

let hook_scope_of_string = function
  | "thread" -> Some Hook_scope_thread
  | "turn" -> Some Hook_scope_turn
  | _ -> None

let hook_run_summary_of_json j =
  let ctx = "HookRunSummary" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "id"; "event_name"; "handler_type"; "execution_mode"; "scope";
        "source_path"; "source"; "display_order"; "status";
        "status_message"; "started_at"; "completed_at"; "duration_ms";
        "entries" ]
  in
  let* hrs_id = req_string_r ctx j "id" in
  let* hrs_event_name =
    req_enum_r ctx j "event_name" hook_event_name_of_string
  in
  let* hrs_handler_type =
    req_enum_r ctx j "handler_type" hook_handler_type_of_string
  in
  let* hrs_execution_mode =
    req_enum_r ctx j "execution_mode" hook_execution_mode_of_string
  in
  let* hrs_scope = req_enum_r ctx j "scope" hook_scope_of_string in
  let* hrs_source_path = req_string_r ctx j "source_path" in
  let* hrs_source =
    match J.find "source" j with
    | None -> Ok Hook_source_unknown
    | Some _ -> req_enum_r ctx j "source" hook_source_of_string
  in
  let* hrs_display_order = req_int64_r ctx j "display_order" in
  let* hrs_status =
    req_enum_r ctx j "status" hook_run_status_of_string
  in
  let* hrs_status_message = default_opt_string_r ctx j "status_message" in
  let* hrs_started_at = req_int64_r ctx j "started_at" in
  let* hrs_completed_at = default_opt_int64_r ctx j "completed_at" in
  let* hrs_duration_ms = default_opt_int64_r ctx j "duration_ms" in
  let* entries_json = req_field_r ctx j "entries" in
  let* hrs_entries =
    match entries_json with
    | J.Array xs -> map_result hook_output_entry_of_json xs
    | _ -> Error "HookRunSummary.entries: expected array"
  in
  Ok
    {
      hrs_builtin = false;
      hrs_id;
      hrs_event_name;
      hrs_handler_type;
      hrs_execution_mode;
      hrs_scope;
      hrs_source_path;
      hrs_source;
      hrs_display_order;
      hrs_status;
      hrs_status_message;
      hrs_started_at;
      hrs_completed_at;
      hrs_duration_ms;
      hrs_entries;
    }

(* ---------- Agent status / collab (protocol.rs) ----------------------- *)

type agent_status =
  | Agent_pending_init
  | Agent_running
  | Agent_interrupted
  | Agent_completed of string option
  | Agent_errored of string
  | Agent_shutdown
  | Agent_not_found

let agent_status_to_json = function
  | Agent_pending_init -> J.String "pending_init"
  | Agent_running -> J.String "running"
  | Agent_interrupted -> J.String "interrupted"
  | Agent_completed message ->
      J.obj
        [
          ( "completed",
            J.some (match message with None -> J.Null | Some s -> J.String s) );
        ]
  | Agent_errored message ->
      J.obj [ ("errored", J.some (J.String message)) ]
  | Agent_shutdown -> J.String "shutdown"
  | Agent_not_found -> J.String "not_found"

let agent_status_of_json = function
  | J.String "pending_init" -> Ok Agent_pending_init
  | J.String "running" -> Ok Agent_running
  | J.String "interrupted" -> Ok Agent_interrupted
  | J.String "shutdown" -> Ok Agent_shutdown
  | J.String "not_found" -> Ok Agent_not_found
  | J.Object [ ("completed", J.Null) ] -> Ok (Agent_completed None)
  | J.Object [ ("completed", J.String s) ] ->
      Ok (Agent_completed (Some s))
  | J.Object [ ("errored", J.String message) ] -> Ok (Agent_errored message)
  | _ -> Error "agent_status: unknown variant"

let agent_status_default = Agent_pending_init

type collab_agent_ref = {
  car_thread_id : string;
  car_agent_nickname : string option;
  car_agent_role : string option; (* alias agent_type *)
}

let collab_agent_ref_to_json r =
  J.obj
    [
      ("thread_id", J.some (J.String r.car_thread_id));
      opt_str_field "agent_nickname" r.car_agent_nickname;
      opt_str_field "agent_role" r.car_agent_role;
    ]

(* agent_role carries alias agent_type upstream; both present
   is a serde duplicate-field error. *)
let collab_role_r ctx j =
  match (J.find "agent_role" j, J.find "agent_type" j) with
  | Some _, Some _ ->
      Error (Printf.sprintf "%s: duplicate field `agent_role`" ctx)
  | Some _, None -> default_opt_string_r ctx j "agent_role"
  | None, Some _ -> default_opt_string_r ctx j "agent_type"
  | None, None -> Ok None

let collab_agent_ref_of_json j =
  let ctx = "CollabAgentRef" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "thread_id"; "agent_nickname"; "agent_role"; "agent_type" ]
  in
  let* car_thread_id =
    let* v = req_string_r ctx j "thread_id" in
    (* ThreadId is a UUID upstream (round 84) *)
    match Ids.normalize_uuid v with
    | Ok u -> Ok u
    | Error _ -> Error (ctx ^ ".thread_id: invalid UUID")
  in
  let* car_agent_nickname = default_opt_string_r ctx j "agent_nickname" in
  let* car_agent_role = collab_role_r ctx j in
  Ok { car_thread_id; car_agent_nickname; car_agent_role }

type collab_agent_status_entry = {
  case_thread_id : string;
  case_agent_nickname : string option;
  case_agent_role : string option;
  case_status : agent_status;
}

let collab_agent_status_entry_to_json e =
  J.obj
    [
      ("thread_id", J.some (J.String e.case_thread_id));
      opt_str_field "agent_nickname" e.case_agent_nickname;
      opt_str_field "agent_role" e.case_agent_role;
      ("status", J.some (agent_status_to_json e.case_status));
    ]

let collab_agent_status_entry_of_json j =
  let ctx = "CollabAgentStatusEntry" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "thread_id"; "agent_nickname"; "agent_role"; "agent_type";
        "status" ]
  in
  let* case_thread_id = req_string_r ctx j "thread_id" in
  let* case_agent_nickname =
    default_opt_string_r ctx j "agent_nickname"
  in
  let* case_agent_role = collab_role_r ctx j in
  let* status_json = req_field_r ctx j "status" in
  let* case_status = agent_status_of_json status_json in
  Ok { case_thread_id; case_agent_nickname; case_agent_role; case_status }

type sub_agent_activity_kind =
  | Sub_agent_started
  | Sub_agent_interacted
  | Sub_agent_interrupted
  | Sub_agent_completed

let sub_agent_activity_kind_to_string = function
  | Sub_agent_started -> "started"
  | Sub_agent_interacted -> "interacted"
  | Sub_agent_interrupted -> "interrupted"
  | Sub_agent_completed -> "completed"

let sub_agent_activity_kind_of_string = function
  | "started" -> Some Sub_agent_started
  | "interacted" -> Some Sub_agent_interacted
  | "interrupted" -> Some Sub_agent_interrupted
  | "completed" -> Some Sub_agent_completed
  | _ -> None

(* AgentPath (agent_path.rs, serde try_from String; round 60):
   /root[/segment...] or exactly /morpheus; segments are
   lowercase letters, digits, underscores; `root`, `.`, `..`
   reserved as names. Error wording verbatim upstream. *)
let agent_path_of_string_result path =
  let validate_name name =
    if name = "" then Error "agent_name must not be empty"
    else if name = "root" then Error "agent_name `root` is reserved"
    else if name = "." || name = ".." then
      Error (Printf.sprintf "agent_name `%s` is reserved" name)
    else if String.contains name '/' then
      Error "agent_name must not contain `/`"
    else if
      not
        (String.for_all
           (fun ch ->
             (ch >= 'a' && ch <= 'z')
             || (ch >= '0' && ch <= '9')
             || ch = '_')
           name)
    then
      Error
        "agent_name must use only lowercase letters, digits, and \
         underscores"
    else Ok ()
  in
  if path = "/morpheus" then Ok path
  else if String.length path = 0 || path.[0] <> '/' then
    Error "absolute agent paths must start with `/root` or be `/morpheus`"
  else
    let stripped = String.sub path 1 (String.length path - 1) in
    match String.split_on_char '/' stripped with
    | [] -> Error "absolute agent path must not be empty"
    | root :: segments ->
        if root <> "root" then
          Error
            "absolute agent paths must start with `/root` or be \
             `/morpheus`"
        else if
          String.length stripped > 0
          && stripped.[String.length stripped - 1] = '/'
        then Error "absolute agent path must not end with `/`"
        else
          let rec check = function
            | [] -> Ok path
            | segment :: rest -> (
                match validate_name segment with
                | Ok () -> check rest
                | Error _ as error -> error)
          in
          check segments

(* HashMap<ThreadId, AgentStatus> *)
type agent_statuses = (string * agent_status) list

let agent_statuses_to_json statuses =
  J.Object (List.map (fun (k, v) -> (k, agent_status_to_json v)) statuses)

(* HashMap<ThreadId, AgentStatus>: an invalid key or value
   is a serde error, never a silently dropped agent;
   duplicate keys are last-wins (round 84). *)
let agent_statuses_of_json = function
  | J.Object pairs ->
      let* entries =
        map_result
          (fun (k, v) ->
            let* key =
              match Ids.normalize_uuid k with
              | Ok u -> Ok u
              | Error _ -> Error "agent_statuses: invalid UUID key"
            in
            let* status = agent_status_of_json v in
            Ok (key, status))
          pairs
      in
      Ok
        (List.fold_left
           (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
           [] entries
        |> List.rev)
  | _ -> Error "agent_statuses: expected object"

(* ---------- Plan tool (plan_tool.rs) ---------------------------------- *)

type step_status = Step_pending | Step_in_progress | Step_completed

let step_status_to_string = function
  | Step_pending -> "pending"
  | Step_in_progress -> "in_progress"
  | Step_completed -> "completed"

let step_status_of_string = function
  | "pending" -> Some Step_pending
  | "in_progress" -> Some Step_in_progress
  | "completed" -> Some Step_completed
  | _ -> None

type plan_item_arg = { pia_step : string; pia_status : step_status }

type update_plan_args = {
  upa_explanation : string option;
  upa_plan : plan_item_arg list;
}

(* explanation is Option without skip_serializing_if
   upstream: always emitted, null when None (round 70). *)
let update_plan_args_to_json a =
  J.obj
    [
      ( "explanation",
        J.some
          (match a.upa_explanation with
           | Some s -> J.String s
           | None -> J.Null) );
      ( "plan",
        J.some
          (J.Array
             (List.map
                (fun p ->
                  J.obj
                    [
                      ("step", J.some (J.String p.pia_step));
                      ("status", J.some (J.String (step_status_to_string p.pia_status)));
                    ])
                a.upa_plan)) );
    ]

(* Strict serde form (round 70): both structs are
   deny_unknown_fields upstream; explanation is
   serde(default) Option (absent or null is None, wrong
   type errors); plan is a required Vec<PlanItemArg> whose
   step / status are required, status a snake_case enum.
   No fail-open defaults: a bogus status never degrades to
   pending and a missing plan never to an empty plan. *)
let plan_item_arg_of_json j =
  let ctx = "PlanItemArg" in
  let* () = no_duplicate_fields_early_r ctx j [ "step"; "status" ] in
  let* () =
    match extra_fields j [ "step"; "status" ] with
    | [] -> Ok ()
    | (key, _) :: _ ->
        Error (Printf.sprintf "%s: unknown field `%s`" ctx key)
  in
  let* pia_step = req_string_r ctx j "step" in
  let* pia_status = req_enum_r ctx j "status" step_status_of_string in
  Ok { pia_step; pia_status }

let update_plan_args_of_json j =
  let ctx = "UpdatePlanArgs" in
  let* () =
    no_duplicate_fields_early_r ctx j [ "explanation"; "plan" ]
  in
  let* () =
    match extra_fields j [ "explanation"; "plan" ] with
    | [] -> Ok ()
    | (key, _) :: _ ->
        Error (Printf.sprintf "%s: unknown field `%s`" ctx key)
  in
  let* upa_explanation = default_opt_string_r ctx j "explanation" in
  let* plan = req_field_r ctx j "plan" in
  let* upa_plan =
    match plan with
    | J.Array xs -> map_result plan_item_arg_of_json xs
    | _ -> Error (Printf.sprintf "%s.plan: expected array" ctx)
  in
  Ok { upa_explanation; upa_plan }

(* ---------- Raw response completed helpers (protocol.rs,
   response_usage.rs) --------------------------------------------------- *)

type guardian_response_attribution = {
  gra_parent_turn_id : string;
  gra_model : string;
  gra_incomplete_error : bool;
}

let guardian_response_attribution_to_json a =
  J.obj
    [
      ("parent_turn_id", J.some (J.String a.gra_parent_turn_id));
      ("model", J.some (J.String a.gra_model));
      ("incomplete_error", J.some (J.Bool a.gra_incomplete_error));
    ]

(* Strict serde form (round 60): parent_turn_id / model are
   required Strings; incomplete_error is serde(default) bool,
   so a present wrong type errors instead of defaulting. *)
let guardian_response_attribution_of_json j =
  let ctx = "GuardianResponseAttribution" in
  let* () =
    no_duplicate_fields_early_r ctx j
      [ "parent_turn_id"; "model"; "incomplete_error" ]
  in
  let* gra_parent_turn_id = req_string_r ctx j "parent_turn_id" in
  let* gra_model = req_string_r ctx j "model" in
  let* gra_incomplete_error =
    match J.find "incomplete_error" j with
    | None -> Ok false
    | Some (J.Bool b) -> Ok b
    | Some _ ->
        Error (ctx ^ ".incomplete_error: expected bool")
  in
  Ok { gra_parent_turn_id; gra_model; gra_incomplete_error }

type response_usage_metadata = {
  rum_amount : string option;
  rum_metadata : J.t option; (* upstream Option<Value> *)
}

let response_usage_metadata_to_json m =
  J.obj
    [
      ( "amount",
        J.some (match m.rum_amount with None -> J.Null | Some s -> J.String s) );
      ( "metadata",
        J.some (match m.rum_metadata with None -> J.Null | Some v -> v) );
    ]

(* Strict serde form (round 60): amount is Option<String>
   (missing-as-None, wrong type errors, never cleared);
   metadata is Option<Value>, any present value is kept. *)
let response_usage_metadata_of_json j =
  let ctx = "ResponseUsageMetadata" in
  let* () = no_duplicate_fields_early_r ctx j [ "amount"; "metadata" ] in
  let* rum_amount = default_opt_string_r ctx j "amount" in
  Ok
    {
      rum_amount;
      rum_metadata =
        (match J.find "metadata" j with
         | None | Some J.Null -> None
         | Some v -> Some v);
    }

type inference_timing_boundary =
  | Timing_first_output_text_or_refusal
  | Timing_response_end

let inference_timing_boundary_to_string = function
  | Timing_first_output_text_or_refusal -> "first_output_text_or_refusal"
  | Timing_response_end -> "response_end"

(* EngineTiming (camelCase; snake_case aliases on decode) *)
type engine_timing = {
  et_version : int64;
  et_complete : bool;
  et_boundary : inference_timing_boundary;
  et_num_engine_calls : int64;
  et_engine_service_ttft_ms : float option;
  et_engine_service_sampling_ms : float option;
}

let engine_timing_to_json t =
  let opt_float = function None -> J.Null | Some f -> J.float f in
  J.obj
    [
      ("version", J.some (J.int64 t.et_version));
      ("complete", J.some (J.Bool t.et_complete));
      ( "boundary",
        J.some (J.String (inference_timing_boundary_to_string t.et_boundary)) );
      ("numEngineCalls", J.some (J.int64 t.et_num_engine_calls));
      ("engineServiceTtftMs", J.some (opt_float t.et_engine_service_ttft_ms));
      ("engineServiceSamplingMs", J.some (opt_float t.et_engine_service_sampling_ms));
    ]

(* Strict serde form (unit-test round 13): version /
   numEngineCalls are required u32, complete a required
   bool and boundary a required closed enum -- none has
   serde(default), so absence or a wrong type errors
   instead of fabricating 0 / false / first-output.  The
   snake_case spellings are serde aliases for the three
   camelCase fields; canonical+alias together is a
   duplicate-field error like the derive.  The two
   Option<f64> fields are missing-as-None, null is None,
   a wrong type errors.  Unknown fields are ignored. *)
let engine_timing_of_json j =
  let ctx = "EngineTiming" in
  let occurrences key =
    match j with
    | J.Object fields ->
        List.filter_map
          (fun (k, v) -> if k = key then Some v else None)
          fields
    | _ -> []
  in
  let aliased canonical alias =
    match occurrences canonical @ occurrences alias with
    | [] -> Ok None
    | [ v ] -> Ok (Some v)
    | _ -> Error (Printf.sprintf "%s: duplicate field `%s`" ctx canonical)
  in
  let req_u32 canonical alias =
    let* found = aliased canonical alias in
    match found with
    | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx canonical)
    | Some v -> bounded_int64_r ctx canonical "u32" 4294967295L v
  in
  let opt_f64 canonical alias =
    let* found = aliased canonical alias in
    match found with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match J.as_float v with
        | Some f -> Ok (Some f)
        | None -> Error (Printf.sprintf "%s.%s: expected f64" ctx canonical))
  in
  let* () =
    no_duplicate_fields_early_r ctx j [ "version"; "complete"; "boundary" ]
  in
  let* et_version = req_bounded_int64_r ctx j "version" "u32" 4294967295L in
  let* et_complete =
    let* v = req_field_r ctx j "complete" in
    match v with
    | J.Bool b -> Ok b
    | _ -> Error (ctx ^ ".complete: expected bool")
  in
  let* et_boundary =
    let* s = req_string_r ctx j "boundary" in
    match s with
    | "first_output_text_or_refusal" -> Ok Timing_first_output_text_or_refusal
    | "response_end" -> Ok Timing_response_end
    | other ->
        Error
          (Printf.sprintf
             "%s.boundary: unknown variant `%s`, expected \
              `first_output_text_or_refusal` or `response_end`"
             ctx other)
  in
  let* et_num_engine_calls =
    req_u32 "numEngineCalls" "num_engine_calls"
  in
  let* et_engine_service_ttft_ms =
    opt_f64 "engineServiceTtftMs" "engine_service_ttft_ms"
  in
  let* et_engine_service_sampling_ms =
    opt_f64 "engineServiceSamplingMs" "engine_service_sampling_ms"
  in
  Ok
    {
      et_version;
      et_complete;
      et_boundary;
      et_num_engine_calls;
      et_engine_service_ttft_ms;
      et_engine_service_sampling_ms;
    }

(* UserMessageEvent image/audio order kinds (protocol.rs) *)
type user_message_image_kind = User_image_inline | User_image_file

let user_message_image_kind_to_string = function
  | User_image_inline -> "inline"
  | User_image_file -> "file"

let user_message_image_kind_of_string = function
  | "inline" -> Some User_image_inline
  | "file" -> Some User_image_file
  | _ -> None

type user_message_audio_kind = User_audio_inline | User_audio_file

let user_message_audio_kind_to_string = function
  | User_audio_inline -> "inline"
  | User_audio_file -> "file"

let user_message_audio_kind_of_string = function
  | "inline" -> Some User_audio_inline
  | "file" -> Some User_audio_file
  | _ -> None

(* ---------- Model-facing / context-window ids
   (utils/model-facing-id, protocol/src/context_window_id.rs;
   canonical home moved here so session_meta/compacted can be typed --
   codex_history aliases these) --------------------------------------- *)

type model_facing_id = {
  mfi_salt : string;
  mfi_ordinal : int64;
  mfi_value : int64;
}

let model_facing_id_to_json id =
  J.obj
    [
      ("salt", J.some (J.String id.mfi_salt));
      ("ordinal", J.some (J.int64 id.mfi_ordinal));
      ("value", J.some (J.int64 id.mfi_value));
    ]

(* ModelFacingId ordinal/value are u64 upstream: a negative
   or fractional number, a wrong-typed salt, or a duplicate
   known field is a deserialize error, never a wrapped or
   first-wins allocation. *)
let model_facing_id_of_json j =
  let duplicate =
    match j with
    | J.Object fields ->
        List.exists
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          [ "salt"; "ordinal"; "value" ]
    | _ -> false
  in
  if duplicate then None
  else
    match
      (J.opt_string j "salt", J.opt_int64 j "ordinal", J.opt_int64 j "value")
    with
    | Some salt, Some ordinal, Some value
      when ordinal >= 0L && value >= 0L ->
        Some { mfi_salt = salt; mfi_ordinal = ordinal; mfi_value = value }
    | _ -> None

let model_facing_id_digits id =
  let s = Int64.to_string id.mfi_value in
  let width = ((String.length s + 2) / 3) * 3 in
  String.make (width - String.length s) '0' ^ s

let model_facing_id_to_string id = id.mfi_salt ^ model_facing_id_digits id

type context_window_id =
  | Window_text of string
  | Window_generated of model_facing_id

let context_window_id_to_json = function
  | Window_text s -> J.String s
  | Window_generated id -> model_facing_id_to_json id

let context_window_id_of_json = function
  | J.String s -> Some (Window_text s)
  | J.Object _ as j ->
      Option.map (fun id -> Window_generated id) (model_facing_id_of_json j)
  | _ -> None

let context_window_id_allocation = function
  | Window_text _ -> None
  | Window_generated id -> if id.mfi_salt = "window" then Some id else None

let context_window_id_parse value =
  match Codex_ids.normalize_uuid value with
  | Ok uuid when String.length uuid = 36 && uuid.[14] = '7' ->
      Some (Window_text uuid)
  | _ -> None

let context_window_id_validated = function
  | Window_text text -> context_window_id_parse text
  | Window_generated _ as id ->
      Option.map (fun _ -> id) (context_window_id_allocation id)

let context_window_id_to_string = function
  | Window_text s -> s
  | Window_generated id -> model_facing_id_to_string id

let context_window_id_new_uuid_v7 () = Window_text (Codex_ids.new_uuid_v7 ())

(* ResponseItemId canonical home moved here round 4 (was codex_history)
   so retained ord_revision/source_revision can be typed before the
   ordered record; codex_history aliases everything below. *)

(* ResponseItemId (untagged): Text string | Generated {id, id_allocation}.
   On the rollout wire the allocation rides as a sibling "id_allocation"
   field of the flattened item (rollout_payload ItemPayload), NOT inside
   the id value; the untagged object form is the in-process/serde shape. *)
type response_item_id_allocation = {
  alloc_prefix : string option;
  alloc_model_id : model_facing_id;
  alloc_suffix : string option;
}

type response_item_id =
  | Item_id_text of string
  | Item_id_generated of { gen_id : string; gen_allocation : response_item_id_allocation }

let allocation_to_json a =
  J.obj
    [ ("prefix", J.opt (fun s -> J.String s) a.alloc_prefix);
      ("salt", J.some (J.String a.alloc_model_id.mfi_salt));
      ("ordinal", J.some (J.int64 a.alloc_model_id.mfi_ordinal));
      ("value", J.some (J.int64 a.alloc_model_id.mfi_value));
      ("suffix", J.opt (fun s -> J.String s) a.alloc_suffix) ]

(* Allocation prefix/suffix are Option<String>: absent or
   null is None, a present wrong-typed value or a duplicate
   known field is an error, never silently dropped
   provenance. *)
let allocation_of_json j =
  let duplicate =
    match j with
    | J.Object fields ->
        List.exists
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          [ "prefix"; "suffix" ]
    | _ -> false
  in
  let opt_field name =
    match J.find name j with
    | None | Some J.Null -> Some None
    | Some (J.String s) -> Some (Some s)
    | Some _ -> None
  in
  if duplicate then None
  else
    match
      ( model_facing_id_of_json j,
        opt_field "prefix",
        opt_field "suffix" )
    with
    | Some model_id, Some alloc_prefix, Some alloc_suffix ->
        Some { alloc_prefix; alloc_model_id = model_id; alloc_suffix }
    | _ -> None

let response_item_id_to_json = function
  | Item_id_text s -> J.String s
  | Item_id_generated { gen_id; gen_allocation } ->
      J.obj
        [ ("id", J.some (J.String gen_id));
          ("id_allocation", J.some (allocation_to_json gen_allocation)) ]

let response_item_id_of_json = function
  | J.String s -> Some (Item_id_text s)
  | J.Object fields as j -> (
      let duplicate =
        List.exists
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          [ "id"; "id_allocation" ]
      in
      if duplicate then None
      else
        match (J.opt_string j "id", J.find "id_allocation" j) with
        | Some id, Some alloc -> (
            match allocation_of_json alloc with
            | Some a ->
                Some (Item_id_generated { gen_id = id; gen_allocation = a })
            | None -> None)
        | _ -> None)
  | _ -> None

let response_item_id_as_str = function
  | Item_id_text s -> s
  | Item_id_generated { gen_id; _ } -> gen_id

let response_item_id_allocation = function
  | Item_id_text _ -> None
  | Item_id_generated { gen_allocation; _ } -> Some gen_allocation

(* item_ordinal (model_id_ordinals.rs): allocation provenance only;
   legacy/plain strings have none (trailing digits mean nothing). *)
let item_ordinal id =
  Option.map
    (fun a -> a.alloc_model_id.mfi_ordinal)
    (response_item_id_allocation id)

let response_item_id_with_suffix prefix suffix =
  Item_id_text (prefix ^ "_" ^ suffix)

let response_item_id_generated kind model_id =
  let prefix, id =
    if kind = model_id.mfi_salt then (None, model_facing_id_to_string model_id)
    else (Some kind, kind ^ "_" ^ model_facing_id_to_string model_id)
  in
  Item_id_generated
    { gen_id = id;
      gen_allocation =
        { alloc_prefix = prefix; alloc_model_id = model_id; alloc_suffix = None } }

let response_item_id_with_allocation id allocation =
  Item_id_generated { gen_id = response_item_id_as_str id; gen_allocation = allocation }

(* with_generation_prefix: provider may prepend a kind ("msg_item042_0"). *)
let response_item_id_with_generation_prefix id reservation =
  match response_item_id_allocation reservation with
  | None -> id
  | Some allocation ->
      let self_str = response_item_id_as_str id in
      let kind, handle =
        match String.index_opt self_str '_' with
        | Some i ->
            let k = String.sub self_str 0 i in
            if k <> "" && k <> response_item_id_as_str reservation then
              (Some k, String.sub self_str (i + 1) (String.length self_str - i - 1))
            else (None, self_str)
        | None -> (None, self_str)
      in
      let reservation_str = response_item_id_as_str reservation in
      let allocation =
        if
          String.length handle > String.length reservation_str
          && String.sub handle 0 (String.length reservation_str) = reservation_str
          && handle.[String.length reservation_str] = '_'
        then
          { allocation with
            alloc_prefix = kind;
            alloc_suffix =
              Some
                (String.sub handle (String.length reservation_str)
                   (String.length handle - String.length reservation_str)) }
        else allocation
      in
      response_item_id_with_allocation id allocation

let response_item_id_for_admitted_user_input uuid =
  response_item_id_with_suffix "msg_input" uuid

let response_item_id_user_message_item_id id =
  let s = response_item_id_as_str id in
  if String.length s >= 10 && String.sub s 0 10 = "msg_input_" then
    String.sub s 10 (String.length s - 10)
  else s

let response_item_id_is_admitted_user_input id =
  let s = response_item_id_as_str id in
  String.length s >= 10 && String.sub s 0 10 = "msg_input_"

let response_item_id_is_prefixed id =
  let s = response_item_id_as_str id in
  match String.index_opt s '_' with
  | Some i -> i > 0 && i < String.length s - 1
  | None -> false

(* SessionContextWindow { window_id } (protocol.rs) *)
type session_context_window = { scw_window_id : context_window_id }

let session_context_window_to_json w =
  J.obj [ ("window_id", J.some (context_window_id_to_json w.scw_window_id)) ]

let session_context_window_of_json j =
  match J.find "window_id" j with
  | Some v -> (
      match context_window_id_of_json v with
      | Some id -> Some { scw_window_id = id }
      | None -> None)
  | None -> None

(* McpToolCallEndEvent.result: Result<CallToolResult, String>,
   externally tagged {"Ok": {...}} / {"Err": "..."} *)
type mcp_tool_call_result =
  | Mcp_result_ok of call_tool_result
  | Mcp_result_err of string

let mcp_tool_call_result_to_json = function
  | Mcp_result_ok r -> J.obj [ ("Ok", J.some (call_tool_result_to_json r)) ]
  | Mcp_result_err message -> J.obj [ ("Err", J.some (J.String message)) ]

let mcp_tool_call_result_of_json = function
  | J.Object [ ("Ok", body) ] -> (
      match call_tool_result_of_json body with
      | Ok r -> Ok (Mcp_result_ok r)
      | Error e -> Error e)
  | J.Object [ ("Err", J.String message) ] -> Ok (Mcp_result_err message)
  | _ -> Error "mcp_tool_call_result: expected Ok/Err object"

(* McpToolCallEndEvent::is_success *)
let mcp_tool_call_result_is_success = function
  | Mcp_result_ok r -> not (Option.value r.ctr_is_error ~default:false)
  | Mcp_result_err _ -> false

(* ---------- Round 54 strict forms for tool-call event
   payloads: serde-form errors instead of total-decoder
   defaults. Total decoders above stay for other callers;
   event_msg arms validate through these first. ---------- *)

let no_duplicate_fields_r ctx j keys =
  match j with
  | J.Object fields ->
      let rec go = function
        | [] -> Ok ()
        | key :: rest ->
            if List.length (List.filter (fun (k, _) -> k = key) fields) > 1
            then Error (Printf.sprintf "%s: duplicate field `%s`" ctx key)
            else go rest
      in
      go keys
  | _ -> Error (Printf.sprintf "%s: expected object" ctx)

let req_u64_r ctx j key =
  let* v = req_field_r ctx j key in
  match J.as_int64 v with
  | Some i when i >= 0L -> Ok i
  | _ -> Error (Printf.sprintf "%s.%s: expected u64" ctx key)

let default_opt_bool_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

(* std Duration serde: {secs: u64, nanos: u32}, both
   required; Duration::new normalizes nanos, so no
   upper bound below u32 is imposed here. *)
let duration_of_json_result j =
  let ctx = "duration" in
  let* () = no_duplicate_fields_r ctx j [ "secs"; "nanos" ] in
  let* secs = req_u64_r ctx j "secs" in
  let* nanos = req_u64_r ctx j "nanos" in
  if nanos > 4294967295L then Error "duration.nanos: expected u32"
  else if
    secs
    > Int64.sub Int64.max_int (Int64.div nanos 1_000_000_000L)
  then Error "duration.secs: expected u64"
  else Ok (duration_normalized secs nanos)

let mcp_invocation_of_json_result j =
  let ctx = "mcp_invocation" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "server"; "environment_id"; "tool"; "arguments" ]
  in
  let* _ = req_string_r ctx j "server" in
  let* _ = default_opt_string_r ctx j "environment_id" in
  let* _ = req_string_r ctx j "tool" in
  (* arguments: Option<Value>, missing-as-None under serde
     Option semantics (unit-test round 14 correction) *)
  mcp_invocation_of_json j

let mcp_app_ui_of_json_result j =
  let ctx = "mcp_app_ui" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "resourceUri"; "preferredModelDisplayMode" ]
  in
  let* _ = req_string_r ctx j "resourceUri" in
  let* _ =
    req_enum_r ctx j "preferredModelDisplayMode"
      mcp_app_display_mode_of_string
  in
  mcp_app_ui_of_json j

let call_tool_result_of_json_result j =
  let ctx = "call_tool_result" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "content"; "structuredContent"; "structured_content"; "isError";
        "is_error"; "_meta"; "meta" ]
  in
  let* () =
    if
      (J.find "structuredContent" j <> None
      && J.find "structured_content" j <> None)
      || (J.find "isError" j <> None && J.find "is_error" j <> None)
      || (J.find "_meta" j <> None && J.find "meta" j <> None)
    then Error (ctx ^ ": duplicate field (dual spelling)")
    else Ok ()
  in
  let* content = req_field_r ctx j "content" in
  let* () =
    match content with
    | J.Array _ -> Ok ()
    | _ -> Error (ctx ^ ".content: expected array")
  in
  let* _ = default_opt_bool_r ctx j "isError" in
  let* _ = default_opt_bool_r ctx j "is_error" in
  call_tool_result_of_json j

let mcp_tool_call_result_of_json_result = function
  | J.Object [ ("Ok", body) ] -> (
      match call_tool_result_of_json_result body with
      | Ok r -> Ok (Mcp_result_ok r)
      | Error e -> Error e)
  | J.Object [ ("Err", J.String message) ] -> Ok (Mcp_result_err message)
  | _ -> Error "mcp_tool_call_result: expected Ok/Err object"

let mcp_startup_status_of_json_result j =
  let ctx = "mcp_startup_status" in
  let* () = no_duplicate_fields_r ctx j [ "state"; "error"; "reason" ] in
  let* state = req_string_r ctx j "state" in
  match state with
  | "starting" | "ready" | "cancelled" -> mcp_startup_status_of_json j
  | "failed" ->
      let* _ = req_string_r ctx j "error" in
      let* _ =
        default_opt_string_r ctx j "reason" |> function
        | Ok (None | Some "reauthentication_required") -> Ok ()
        | Ok (Some other) ->
            Error
              (Printf.sprintf "%s.reason: unknown variant `%s`" ctx other)
        | Error e -> Error e
      in
      mcp_startup_status_of_json j
  | other ->
      Error (Printf.sprintf "%s.state: unknown variant `%s`" ctx other)

let mcp_startup_failure_of_json_result j =
  let ctx = "mcp_startup_failure" in
  let* () = no_duplicate_fields_r ctx j [ "server"; "error" ] in
  let* _ = req_string_r ctx j "server" in
  let* _ = req_string_r ctx j "error" in
  mcp_startup_failure_of_json j

(* GeneratedImageRef untagged: fileId wins when both are
   present (migration records); a present-but-wrong-typed
   spelling is an error, neither present is an error. *)
let generated_image_ref_of_json_result j =
  let* () = no_duplicate_fields_r "generated_image_ref" j [ "fileId"; "result" ] in
  let* _ = default_opt_string_r "generated_image_ref" j "fileId" in
  let* _ = default_opt_string_r "generated_image_ref" j "result" in
  generated_image_ref_of_json j

let image_generation_failure_of_json_result j =
  let ctx = "image_generation_failure" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "limitId"; "resetsAt" ] in
  let* tag = req_string_r ctx j "type" in
  match tag with
  | "usageLimitExceeded" ->
      let* _ = req_string_r ctx j "limitId" in
      (* resets_at: Option<i64> without serde(default) *)
      let* _ = req_opt_int64_r ctx j "resetsAt" in
      image_generation_failure_of_json j
  | other ->
      Error (Printf.sprintf "%s.type: unknown variant `%s`" ctx other)

let image_generation_input_image_of_json_result j =
  let ctx = "image_generation_input_image" in
  let* () = no_duplicate_fields_r ctx j [ "path"; "pathUri"; "sha256" ] in
  let* _ = req_string_r ctx j "path" in
  (* path_uri: Option without serde(default) in the
     event struct's rename_all camelCase form *)
  let* path_uri = req_opt_string_r ctx j "pathUri" in
  let* () =
    match path_uri with
    | None -> Ok ()
    | Some s -> (
        match environment_path_uri_of_string s with
        | Ok _ -> Ok ()
        | Error _ -> Error (ctx ^ ".pathUri: invalid path uri"))
  in
  let* _ = req_string_r ctx j "sha256" in
  image_generation_input_image_of_json j

let dynamic_tool_call_output_content_item_of_json_result j =
  let ctx = "dynamic_tool_call_output_content_item" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "text"; "imageUrl"; "audioUrl" ]
  in
  let* tag = req_string_r ctx j "type" in
  match tag with
  | "inputText" ->
      let* _ = req_string_r ctx j "text" in
      dynamic_tool_call_output_content_item_of_json j
  | "inputImage" ->
      let* _ = req_string_r ctx j "imageUrl" in
      dynamic_tool_call_output_content_item_of_json j
  | "inputAudio" ->
      let* _ = req_string_r ctx j "audioUrl" in
      dynamic_tool_call_output_content_item_of_json j
  | other ->
      Error (Printf.sprintf "%s.type: unknown variant `%s`" ctx other)
