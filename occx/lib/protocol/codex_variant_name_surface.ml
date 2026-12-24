(* Completeness round 30 (2026-12-25), protocol line: variant
   name / variant wire-name layer.

   Census: upstream codex 52baeae, owned crates protocol /
   history / rollout / state / app-server-protocol / prompts +
   utils/{absolute-path,string,output-truncation,json-equality,
   path-uri,model-facing-id,redacted-string}; non-test .rs
   (not tests/, *_tests.rs, tests.rs; #[cfg(test)] stripped).
   529 enums, 2,069 variants (1,311 unit, 336 tuple, 422
   struct).  A variant is absent when its serde snake_case
   spelling (underscore before every non-initial uppercase, so
   OAuth -> o_auth, APISpendLimitExceeded ->
   a_p_i_spend_limit_exceeded) occurs nowhere as an identifier
   in occx/lib/protocol at round start (b518119a): 258
   occurrences, 226 unique spellings, 122 enums (protocol 96,
   app-server-protocol 119, state 17, rollout 6, history 2,
   utils/path-uri 16, utils/model-facing-id 2).  Absent is an
   upper bound: most bodies already exist under prefixed
   constructors (Plan_prolite, Mcp_auth_oauth) or Capitalized
   constructors (Prefer_structured, Keep_all).  Every absent
   occurrence gets an exact-name home below: one submodule per
   owning enum, the binding named by the snake spelling and
   carrying the upstream variant, its serde wire name (rename
   rule or explicit rename), payload kind and ordinal.
   The wire name is not just recorded: [serde_rename] below is
   the serde rename_all engine transcribed 1:1, and the pins
   check every non-explicit descriptor against it.

   Wire audit over all 1,455 serde-derived non-untagged
   variants: 34 wire names occurred nowhere as a quoted string
   in occx.  Triage: ThreadSource / ContentItemNamespace are
   serde from/into String (plain-string bodies already exact);
   CodexErrorDetails::APISpendLimitExceeded is a strum
   discriminant (serde form a_p_i_spend_limit_exceeded, strum
   analytics form api_spend_limit_exceeded, the latter already
   bodied); the rest were real gaps/deviations, fixed in
   production bodies this round: McpAuthStatus OAuth
   "oauth" -> "o_auth" (codex_event_payloads), SandboxType
   camelCase wire + SandboxOverride type/codec/is_no_override
   (codex_items), AsyncClassifierMode typed instead of opaque
   JSON (codex_openai_models), RolloutImageMode wire codec
   (codex_rollout_recorder), AwsCredentialType /
   TurnSettingsUpdateStatus codecs and InitialHistory /
   RetainedContextOrder externally-tagged JSON shapes below.
   ococ overlap registered only; nothing reused (ococ has no
   codex variant wire surface). *)

module J = Codex_json

type variant_kind = Unit | Tuple | Struct

type variant_descriptor = {
  variant_name : string;
  snake_name : string;
  wire_name : string;
  rename_rule : string option;
  explicit_rename : bool;
  kind : variant_kind;
  ordinal : int;
  has_serde : bool;
  untagged : bool;
}

(* serde_derive rename rules (RenameRule::apply_to_variant):
   snake/kebab insert the separator before every non-initial
   uppercase and lowercase; camelCase lowercases only the first
   character (OAuth -> oAuth); PascalCase is identity. *)
let serde_snake variant =
  let buf = Buffer.create (String.length variant + 4) in
  String.iteri
    (fun i c ->
      if c >= 'A' && c <= 'Z' then begin
        if i > 0 then Buffer.add_char buf '_';
        Buffer.add_char buf (Char.lowercase_ascii c)
      end
      else Buffer.add_char buf c)
    variant;
  Buffer.contents buf

let serde_rename rule variant =
  match rule with
  | "snake_case" -> serde_snake variant
  | "SCREAMING_SNAKE_CASE" -> String.uppercase_ascii (serde_snake variant)
  | "kebab-case" ->
      String.map (fun c -> if c = '_' then '-' else c) (serde_snake variant)
  | "SCREAMING-KEBAB-CASE" ->
      String.map
        (fun c -> if c = '_' then '-' else c)
        (String.uppercase_ascii (serde_snake variant))
  | "camelCase" ->
      if variant = "" then variant
      else
        String.make 1 (Char.lowercase_ascii variant.[0])
        ^ String.sub variant 1 (String.length variant - 1)
  | "PascalCase" -> variant
  | "lowercase" -> String.lowercase_ascii variant
  | "UPPERCASE" -> String.uppercase_ascii variant
  | _ -> variant

let descriptor_wire_consistent d =
  d.explicit_rename
  ||
  match d.rename_rule with
  | Some rule -> serde_rename rule d.variant_name = d.wire_name
  | None -> d.wire_name = d.variant_name

(* ---- AwsCredentialType (app-server-protocol v2/bedrock.rs,
   camelCase) ---- *)
type aws_credential_type = Aws_access_keys | Aws_bedrock_api_key

let aws_credential_type_to_wire = function
  | Aws_access_keys -> "accessKeys"
  | Aws_bedrock_api_key -> "bedrockApiKey"

let aws_credential_type_of_wire = function
  | "accessKeys" -> Ok Aws_access_keys
  | "bedrockApiKey" -> Ok Aws_bedrock_api_key
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `accessKeys` or             `bedrockApiKey`"
           other)

(* ---- TurnSettingsUpdateStatus (app-server-protocol v2/turn.rs,
   camelCase; core TurnSettingsUpdateOutcome additionally has a
   Rejected arm that never reaches the v2 status) ---- *)
type turn_settings_update_status =
  | Settings_applied
  | Settings_target_unavailable

let turn_settings_update_status_to_wire = function
  | Settings_applied -> "applied"
  | Settings_target_unavailable -> "targetUnavailable"

let turn_settings_update_status_of_wire = function
  | "applied" -> Ok Settings_applied
  | "targetUnavailable" -> Ok Settings_target_unavailable
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `applied` or             `targetUnavailable`"
           other)

let turn_settings_update_status_of_outcome = function
  | Codex_protocol_types.Turn_settings_applied -> Some Settings_applied
  | Codex_protocol_types.Turn_settings_target_unavailable ->
      Some Settings_target_unavailable
  | Codex_protocol_types.Turn_settings_rejected _ -> None

(* ---- InitialHistory (history/src/lib.rs): externally tagged,
   unit variants as bare strings, tuple variants as single-key
   objects; ResumedHistory.history_revision is serde(skip). ---- *)
let resumed_history_to_json (r : Codex_rollout.resumed_history) =
  J.obj
    [
      ("conversation_id", J.some (J.String r.conversation_id));
      ( "history",
        J.some (J.Array (List.map Codex_rollout.rollout_item_to_json r.history)) );
      ( "rollout_path",
        J.some
          (match r.rollout_path with
           | None -> J.Null
           | Some s -> J.String s) );
    ]

let initial_history_to_json = function
  | Codex_rollout.Initial_new -> J.String "New"
  | Codex_rollout.Initial_cleared -> J.String "Cleared"
  | Codex_rollout.Initial_resumed r ->
      J.obj [ ("Resumed", J.some (resumed_history_to_json r)) ]
  | Codex_rollout.Initial_forked items ->
      J.obj
        [
          ( "Forked",
            J.some
              (J.Array (List.map Codex_rollout.rollout_item_to_json items)) );
        ]

let initial_history_of_json j =
  match j with
  | J.String "New" -> Ok Codex_rollout.Initial_new
  | J.String "Cleared" -> Ok Codex_rollout.Initial_cleared
  | J.Object _ -> (
      match (J.find "Resumed" j, J.find "Forked" j) with
      | Some r, None -> (
          match J.opt_string r "conversation_id" with
          | None -> Error "missing field `conversation_id`"
          | Some cid -> (
              match Codex_ids.Thread_id.from_string cid with
              | Error e -> Error e
              | Ok conversation_id ->
                  let items =
                    match J.find "history" r with
                    | Some (J.Array xs) ->
                        List.filter_map
                          (fun x ->
                            match Codex_rollout.rollout_item_of_json x with
                            | Ok item -> Some item
                            | Error _ -> None)
                          xs
                    | _ -> []
                  in
                  Ok
                    (Codex_rollout.Initial_resumed
                       {
                         conversation_id;
                         history = items;
                         rollout_path = J.opt_string r "rollout_path";
                       })))
      | None, Some (J.Array xs) ->
          Ok
            (Codex_rollout.Initial_forked
               (List.filter_map
                  (fun x ->
                    match Codex_rollout.rollout_item_of_json x with
                    | Ok item -> Some item
                    | Error _ -> None)
                  xs))
      | _ ->
          Error
            "unknown variant, expected `New`, `Cleared`, `Resumed`              or `Forked`")
  | _ ->
      Error
        "unknown variant, expected `New`, `Cleared`, `Resumed` or          `Forked`"

(* ---- RetainedContextOrder (history/src/retained_context.rs):
   externally tagged newtype variants over u64. ---- *)
let retained_context_order_to_json = function
  | Codex_history.Order_inherited n ->
      J.obj [ ("Inherited", J.some (J.int64 n)) ]
  | Codex_history.Order_local n -> J.obj [ ("Local", J.some (J.int64 n)) ]

let retained_context_order_of_json j =
  match (J.find "Inherited" j, J.find "Local" j) with
  | Some v, None -> (
      match J.as_int64 v with
      | Some n -> Ok (Codex_history.Order_inherited n)
      | None -> Error "invalid type: expected u64")
  | None, Some v -> (
      match J.as_int64 v with
      | Some n -> Ok (Codex_history.Order_local n)
      | None -> Error "invalid type: expected u64")
  | _ -> Error "unknown variant, expected `Inherited` or `Local`"


(* protocol protocol/src/account.rs PlanType *)
module Protocol_account_plan_type = struct
  let pro_lite = { variant_name = "ProLite"; snake_name = "pro_lite"; wire_name = "prolite"; rename_rule = Some "lowercase"; explicit_rename = false; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
  let pro_max = { variant_name = "ProMax"; snake_name = "pro_max"; wire_name = "promax"; rename_rule = Some "lowercase"; explicit_rename = false; kind = Unit; ordinal = 5; has_serde = true; untagged = false }
  let self_serve_business_pro_lite = { variant_name = "SelfServeBusinessProLite"; snake_name = "self_serve_business_pro_lite"; wire_name = "self_serve_business_prolite"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 7; has_serde = true; untagged = false }
  let fin_serv = { variant_name = "FinServ"; snake_name = "fin_serv"; wire_name = "finserv"; rename_rule = Some "lowercase"; explicit_rename = false; kind = Unit; ordinal = 13; has_serde = true; untagged = false }
end

(* protocol protocol/src/account.rs ProviderAccount *)
module Protocol_account_provider_account = struct
  let amazon_bedrock = { variant_name = "AmazonBedrock"; snake_name = "amazon_bedrock"; wire_name = "AmazonBedrock"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 2; has_serde = false; untagged = false }
end

(* protocol protocol/src/approvals.rs ElicitationRequest *)
module Protocol_approvals_elicitation_request = struct
  let open_ai_form = { variant_name = "OpenAiForm"; snake_name = "open_ai_form"; wire_name = "openai/form"; rename_rule = Some "snake_case"; explicit_rename = true; kind = Struct; ordinal = 2; has_serde = true; untagged = false }
  let open_ai_elicitation_form = { variant_name = "OpenAiElicitationForm"; snake_name = "open_ai_elicitation_form"; wire_name = "openaiForm"; rename_rule = Some "snake_case"; explicit_rename = true; kind = Struct; ordinal = 3; has_serde = true; untagged = false }
end

(* protocol protocol/src/auth.rs AuthMode *)
module Protocol_auth_auth_mode = struct
  let chatgpt_auth_tokens = { variant_name = "ChatgptAuthTokens"; snake_name = "chatgpt_auth_tokens"; wire_name = "chatgptAuthTokens"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
  let agent_identity = { variant_name = "AgentIdentity"; snake_name = "agent_identity"; wire_name = "agentIdentity"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
  let personal_access_token = { variant_name = "PersonalAccessToken"; snake_name = "personal_access_token"; wire_name = "personalAccessToken"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 5; has_serde = true; untagged = false }
  let bedrock_api_key = { variant_name = "BedrockApiKey"; snake_name = "bedrock_api_key"; wire_name = "bedrockApiKey"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 6; has_serde = true; untagged = false }
  let bedrock_access_keys = { variant_name = "BedrockAccessKeys"; snake_name = "bedrock_access_keys"; wire_name = "bedrockAccessKeys"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 7; has_serde = true; untagged = false }
end

(* protocol protocol/src/auth.rs KnownPlan *)
module Protocol_auth_known_plan = struct
  let pro_lite = { variant_name = "ProLite"; snake_name = "pro_lite"; wire_name = "prolite"; rename_rule = Some "lowercase"; explicit_rename = false; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
  let pro_max = { variant_name = "ProMax"; snake_name = "pro_max"; wire_name = "promax"; rename_rule = Some "lowercase"; explicit_rename = false; kind = Unit; ordinal = 5; has_serde = true; untagged = false }
  let self_serve_business_pro_lite = { variant_name = "SelfServeBusinessProLite"; snake_name = "self_serve_business_pro_lite"; wire_name = "self_serve_business_prolite"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 7; has_serde = true; untagged = false }
  let fin_serv = { variant_name = "FinServ"; snake_name = "fin_serv"; wire_name = "finserv"; rename_rule = Some "lowercase"; explicit_rename = false; kind = Unit; ordinal = 13; has_serde = true; untagged = false }
end

(* protocol protocol/src/auth.rs RefreshTokenFailedReason *)
module Protocol_auth_refresh_token_failed_reason = struct
  let revoked = { variant_name = "Revoked"; snake_name = "revoked"; wire_name = "Revoked"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = false; untagged = false }
end

(* protocol protocol/src/config_types.rs MultiAgentMode *)
module Protocol_config_types_multi_agent_mode = struct
  let explicit_request_only = { variant_name = "ExplicitRequestOnly"; snake_name = "explicit_request_only"; wire_name = "explicitRequestOnly"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* protocol protocol/src/config_types.rs MultiAgentModeWire *)
module Protocol_config_types_multi_agent_mode_wire = struct
  let explicit_request_only = { variant_name = "ExplicitRequestOnly"; snake_name = "explicit_request_only"; wire_name = "explicitRequestOnly"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
end

(* protocol protocol/src/environment.rs EnvironmentConfigState *)
module Protocol_environment_environment_config_state = struct
  let from_thread = { variant_name = "FromThread"; snake_name = "from_thread"; wire_name = "FromThread"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
end

(* protocol protocol/src/error.rs SandboxErr *)
module Protocol_error_sandbox_err = struct
  let seccomp_install = { variant_name = "SeccompInstall"; snake_name = "seccomp_install"; wire_name = "SeccompInstall"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = false; untagged = false }
  let seccomp_backend = { variant_name = "SeccompBackend"; snake_name = "seccomp_backend"; wire_name = "SeccompBackend"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 2; has_serde = false; untagged = false }
end

(* protocol protocol/src/error.rs AudioInputErrorKind *)
module Protocol_error_audio_input_error_kind = struct
  let recording_too_long = { variant_name = "RecordingTooLong"; snake_name = "recording_too_long"; wire_name = "RecordingTooLong"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
  let combined_too_large = { variant_name = "CombinedTooLarge"; snake_name = "combined_too_large"; wire_name = "CombinedTooLarge"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = false; untagged = false }
  let unknown_size_limit = { variant_name = "UnknownSizeLimit"; snake_name = "unknown_size_limit"; wire_name = "UnknownSizeLimit"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = false; untagged = false }
end

(* protocol protocol/src/error.rs RetryPolicy *)
module Protocol_error_retry_policy = struct
  let server_directed = { variant_name = "ServerDirected"; snake_name = "server_directed"; wire_name = "ServerDirected"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
  let fall_back_to_http = { variant_name = "FallBackToHttp"; snake_name = "fall_back_to_http"; wire_name = "FallBackToHttp"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = false; untagged = false }
end

(* protocol protocol/src/error.rs CodexErrorDetails *)
module Protocol_error_codex_error_details = struct
  let a_p_i_spend_limit_exceeded = { variant_name = "APISpendLimitExceeded"; snake_name = "a_p_i_spend_limit_exceeded"; wire_name = "a_p_i_spend_limit_exceeded"; rename_rule = Some "snake_case"; explicit_rename = false; kind = Tuple; ordinal = 37; has_serde = true; untagged = false }
  let linux_sandbox_executable_not_provided = { variant_name = "LinuxSandboxExecutableNotProvided"; snake_name = "linux_sandbox_executable_not_provided"; wire_name = "landlock_sandbox_executable_not_provided"; rename_rule = Some "snake_case"; explicit_rename = true; kind = Unit; ordinal = 44; has_serde = true; untagged = false }
end

(* protocol protocol/src/mcp.rs McpServerConnectionStatus *)
module Protocol_mcp_mcp_server_connection_status = struct
  let not_started = { variant_name = "NotStarted"; snake_name = "not_started"; wire_name = "notStarted"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let authentication_required = { variant_name = "AuthenticationRequired"; snake_name = "authentication_required"; wire_name = "authenticationRequired"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = true; untagged = false }
end

(* protocol protocol/src/models.rs McpOutputMode *)
module Protocol_models_mcp_output_mode = struct
  let prefer_structured = { variant_name = "PreferStructured"; snake_name = "prefer_structured"; wire_name = "PreferStructured"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
  let preserve_both = { variant_name = "PreserveBoth"; snake_name = "preserve_both"; wire_name = "PreserveBoth"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

(* protocol protocol/src/openai_models.rs ReasoningEffort *)
module Protocol_openai_models_reasoning_effort = struct
  let x_high = { variant_name = "XHigh"; snake_name = "x_high"; wire_name = "XHigh"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 5; has_serde = false; untagged = false }
end

(* protocol protocol/src/openai_models.rs ModelOrigin *)
module Protocol_openai_models_model_origin = struct
  let explicit_config = { variant_name = "ExplicitConfig"; snake_name = "explicit_config"; wire_name = "ExplicitConfig"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = false; untagged = false }
end

(* protocol protocol/src/permission_profile_intersection.rs PermissionIntersectionError *)
module Protocol_permission_profile_intersection_permission_intersection_error = struct
  let platform_defaults = { variant_name = "PlatformDefaults"; snake_name = "platform_defaults"; wire_name = "PlatformDefaults"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
  let unsupported_path = { variant_name = "UnsupportedPath"; snake_name = "unsupported_path"; wire_name = "UnsupportedPath"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 2; has_serde = false; untagged = false }
end

(* protocol protocol/src/permissions.rs LegacySandboxPolicyProjection *)
module Protocol_permissions_legacy_sandbox_policy_projection = struct
  let remote_response = { variant_name = "RemoteResponse"; snake_name = "remote_response"; wire_name = "RemoteResponse"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = false; untagged = false }
end

(* protocol protocol/src/permissions.rs InvalidDenyReadGlobBehavior *)
module Protocol_permissions_invalid_deny_read_glob_behavior = struct
  let fail_closed = { variant_name = "FailClosed"; snake_name = "fail_closed"; wire_name = "FailClosed"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
  let return_error = { variant_name = "ReturnError"; snake_name = "return_error"; wire_name = "ReturnError"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

(* protocol protocol/src/protocol.rs RealtimeExistingCallAuth *)
module Protocol_protocol_realtime_existing_call_auth = struct
  let external_headers = { variant_name = "ExternalHeaders"; snake_name = "external_headers"; wire_name = "ExternalHeaders"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

(* protocol protocol/src/protocol.rs ConversationStartTransport *)
module Protocol_protocol_conversation_start_transport = struct
  let existing_call = { variant_name = "ExistingCall"; snake_name = "existing_call"; wire_name = "ExistingCall"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 2; has_serde = false; untagged = false }
end

(* protocol protocol/src/protocol.rs RealtimeEvent *)
module Protocol_protocol_realtime_event = struct
  let session_updated = { variant_name = "SessionUpdated"; snake_name = "session_updated"; wire_name = "SessionUpdated"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 0; has_serde = true; untagged = false }
  let input_audio_speech_started = { variant_name = "InputAudioSpeechStarted"; snake_name = "input_audio_speech_started"; wire_name = "InputAudioSpeechStarted"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = true; untagged = false }
  let input_transcript_delta = { variant_name = "InputTranscriptDelta"; snake_name = "input_transcript_delta"; wire_name = "InputTranscriptDelta"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 2; has_serde = true; untagged = false }
  let input_transcript_done = { variant_name = "InputTranscriptDone"; snake_name = "input_transcript_done"; wire_name = "InputTranscriptDone"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 3; has_serde = true; untagged = false }
  let output_transcript_delta = { variant_name = "OutputTranscriptDelta"; snake_name = "output_transcript_delta"; wire_name = "OutputTranscriptDelta"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 4; has_serde = true; untagged = false }
  let output_transcript_done = { variant_name = "OutputTranscriptDone"; snake_name = "output_transcript_done"; wire_name = "OutputTranscriptDone"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 5; has_serde = true; untagged = false }
  let audio_out = { variant_name = "AudioOut"; snake_name = "audio_out"; wire_name = "AudioOut"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 6; has_serde = true; untagged = false }
  let response_created = { variant_name = "ResponseCreated"; snake_name = "response_created"; wire_name = "ResponseCreated"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 7; has_serde = true; untagged = false }
  let response_cancelled = { variant_name = "ResponseCancelled"; snake_name = "response_cancelled"; wire_name = "ResponseCancelled"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 8; has_serde = true; untagged = false }
  let response_done = { variant_name = "ResponseDone"; snake_name = "response_done"; wire_name = "ResponseDone"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 9; has_serde = true; untagged = false }
  let conversation_item_added = { variant_name = "ConversationItemAdded"; snake_name = "conversation_item_added"; wire_name = "ConversationItemAdded"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 10; has_serde = true; untagged = false }
  let conversation_item_done = { variant_name = "ConversationItemDone"; snake_name = "conversation_item_done"; wire_name = "ConversationItemDone"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 11; has_serde = true; untagged = false }
  let history_item_started = { variant_name = "HistoryItemStarted"; snake_name = "history_item_started"; wire_name = "HistoryItemStarted"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 12; has_serde = true; untagged = false }
  let history_transcript_delta = { variant_name = "HistoryTranscriptDelta"; snake_name = "history_transcript_delta"; wire_name = "HistoryTranscriptDelta"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 13; has_serde = true; untagged = false }
  let history_item_completed = { variant_name = "HistoryItemCompleted"; snake_name = "history_item_completed"; wire_name = "HistoryItemCompleted"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 14; has_serde = true; untagged = false }
  let handoff_requested = { variant_name = "HandoffRequested"; snake_name = "handoff_requested"; wire_name = "HandoffRequested"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 15; has_serde = true; untagged = false }
  let noop_requested = { variant_name = "NoopRequested"; snake_name = "noop_requested"; wire_name = "NoopRequested"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 16; has_serde = true; untagged = false }
end

(* protocol protocol/src/protocol.rs TurnSettingsUpdateOutcome *)
module Protocol_protocol_turn_settings_update_outcome = struct
  let target_unavailable = { variant_name = "TargetUnavailable"; snake_name = "target_unavailable"; wire_name = "TargetUnavailable"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

(* protocol protocol/src/protocol.rs Op *)
module Protocol_protocol_op = struct
  let cancel_patch_approval = { variant_name = "CancelPatchApproval"; snake_name = "cancel_patch_approval"; wire_name = "CancelPatchApproval"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 22; has_serde = false; untagged = false }
  let dynamic_tool_result = { variant_name = "DynamicToolResult"; snake_name = "dynamic_tool_result"; wire_name = "DynamicToolResult"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 25; has_serde = false; untagged = false }
end

(* protocol protocol/src/protocol.rs CodexResponseHandoffMode *)
module Protocol_protocol_codex_response_handoff_mode = struct
  let bem_tags = { variant_name = "BemTags"; snake_name = "bem_tags"; wire_name = "bemTags"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
end

(* protocol protocol/src/protocol.rs PrivateSessionEventPayload *)
module Protocol_protocol_private_session_event_payload = struct
  let recorded_item = { variant_name = "RecordedItem"; snake_name = "recorded_item"; wire_name = "RecordedItem"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 0; has_serde = false; untagged = false }
end

(* protocol protocol/src/protocol.rs SessionSource *)
module Protocol_protocol_session_source = struct
  let v_s_code = { variant_name = "VSCode"; snake_name = "v_s_code"; wire_name = "vscode"; rename_rule = Some "lowercase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* protocol protocol/src/protocol.rs ReviewTarget *)
module Protocol_protocol_review_target = struct
  let uncommitted_changes = { variant_name = "UncommittedChanges"; snake_name = "uncommitted_changes"; wire_name = "uncommittedChanges"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* protocol protocol/src/protocol.rs McpAuthStatus *)
module Protocol_protocol_mcp_auth_status = struct
  let o_auth = { variant_name = "OAuth"; snake_name = "o_auth"; wire_name = "o_auth"; rename_rule = Some "snake_case"; explicit_rename = false; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
end

(* protocol protocol/src/sandbox.rs SandboxOverride *)
module Protocol_sandbox_sandbox_override = struct
  let escalated_sandbox_with_restrictions = { variant_name = "EscalatedSandboxWithRestrictions"; snake_name = "escalated_sandbox_with_restrictions"; wire_name = "escalatedSandboxWithRestrictions"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
  let bypass_sandbox_first_attempt = { variant_name = "BypassSandboxFirstAttempt"; snake_name = "bypass_sandbox_first_attempt"; wire_name = "bypassSandboxFirstAttempt"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
end

(* protocol protocol/src/turn_input.rs SuspendTurnOutcome *)
module Protocol_turn_input_suspend_turn_outcome = struct
  let not_active = { variant_name = "NotActive"; snake_name = "not_active"; wire_name = "NotActive"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
  let unsupported_task = { variant_name = "UnsupportedTask"; snake_name = "unsupported_task"; wire_name = "UnsupportedTask"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = false; untagged = false }
end

(* protocol protocol/src/turn_input.rs ItemRetention *)
module Protocol_turn_input_item_retention = struct
  let always_in_thread = { variant_name = "AlwaysInThread"; snake_name = "always_in_thread"; wire_name = "alwaysInThread"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = true; untagged = false }
  let always_in_children = { variant_name = "AlwaysInChildren"; snake_name = "always_in_children"; wire_name = "alwaysInChildren"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
end

(* protocol protocol/src/turn_input.rs TurnInputMode *)
module Protocol_turn_input_turn_input_mode = struct
  let start_or_steer = { variant_name = "StartOrSteer"; snake_name = "start_or_steer"; wire_name = "StartOrSteer"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
  let start_if_idle = { variant_name = "StartIfIdle"; snake_name = "start_if_idle"; wire_name = "StartIfIdle"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
  let continue_if_idle = { variant_name = "ContinueIfIdle"; snake_name = "continue_if_idle"; wire_name = "ContinueIfIdle"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 2; has_serde = false; untagged = false }
end

(* protocol protocol/src/turn_input.rs PromptCacheTtl *)
module Protocol_turn_input_prompt_cache_ttl = struct
  let thirty_minutes = { variant_name = "ThirtyMinutes"; snake_name = "thirty_minutes"; wire_name = "30m"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let twelve_hours = { variant_name = "TwelveHours"; snake_name = "twelve_hours"; wire_name = "12h"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* protocol protocol/src/turn_input.rs TurnInputSubmission *)
module Protocol_turn_input_turn_input_submission = struct
  let not_submitted = { variant_name = "NotSubmitted"; snake_name = "not_submitted"; wire_name = "NotSubmitted"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 3; has_serde = false; untagged = false }
end

(* protocol protocol/src/turn_input.rs StartIfIdleSubmission *)
module Protocol_turn_input_start_if_idle_submission = struct
  let not_submitted = { variant_name = "NotSubmitted"; snake_name = "not_submitted"; wire_name = "NotSubmitted"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 1; has_serde = false; untagged = false }
end

(* protocol protocol/src/turn_input.rs SteerSubmission *)
module Protocol_turn_input_steer_submission = struct
  let not_submitted = { variant_name = "NotSubmitted"; snake_name = "not_submitted"; wire_name = "NotSubmitted"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 1; has_serde = false; untagged = false }
end

(* protocol protocol/src/turn_input.rs NotSubmittedReason *)
module Protocol_turn_input_not_submitted_reason = struct
  let server_draining = { variant_name = "ServerDraining"; snake_name = "server_draining"; wire_name = "ServerDraining"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
  let not_idle = { variant_name = "NotIdle"; snake_name = "not_idle"; wire_name = "NotIdle"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = false; untagged = false }
  let pending_trigger_turn = { variant_name = "PendingTriggerTurn"; snake_name = "pending_trigger_turn"; wire_name = "PendingTriggerTurn"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = false; untagged = false }
  let plan_mode = { variant_name = "PlanMode"; snake_name = "plan_mode"; wire_name = "PlanMode"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 4; has_serde = false; untagged = false }
  let no_active_turn = { variant_name = "NoActiveTurn"; snake_name = "no_active_turn"; wire_name = "NoActiveTurn"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 5; has_serde = false; untagged = false }
  let expected_turn_mismatch = { variant_name = "ExpectedTurnMismatch"; snake_name = "expected_turn_mismatch"; wire_name = "ExpectedTurnMismatch"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 6; has_serde = false; untagged = false }
  let active_turn_output_schema_mismatch = { variant_name = "ActiveTurnOutputSchemaMismatch"; snake_name = "active_turn_output_schema_mismatch"; wire_name = "ActiveTurnOutputSchemaMismatch"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 8; has_serde = false; untagged = false }
  let empty_input = { variant_name = "EmptyInput"; snake_name = "empty_input"; wire_name = "EmptyInput"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 9; has_serde = false; untagged = false }
end

(* protocol protocol/src/items/display.rs AnswerAnnotation *)
module Protocol_display_answer_annotation = struct
  let wellbeing_helpline = { variant_name = "WellbeingHelpline"; snake_name = "wellbeing_helpline"; wire_name = "wellbeingHelpline"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 0; has_serde = true; untagged = false }
end

(* protocol protocol/src/items/display.rs AnswerReplacement *)
module Protocol_display_answer_replacement = struct
  let wellbeing_prompt_helpline = { variant_name = "WellbeingPromptHelpline"; snake_name = "wellbeing_prompt_helpline"; wire_name = "wellbeingPromptHelpline"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 0; has_serde = true; untagged = false }
end

(* protocol protocol/src/models/mcp_content.rs McpToolOutput *)
module Protocol_mcp_content_mcp_tool_output = struct
  let encrypted_text = { variant_name = "EncryptedText"; snake_name = "encrypted_text"; wire_name = "EncryptedText"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = false; untagged = false }
end

(* protocol protocol/src/permissions/deny_read_validator.rs DenyReadViolation *)
module Protocol_deny_read_validator_deny_read_violation = struct
  let readable_path = { variant_name = "ReadablePath"; snake_name = "readable_path"; wire_name = "ReadablePath"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = false; untagged = false }
end

(* protocol protocol/src/permissions/enforcement.rs FileSystemPolicyProjection *)
module Protocol_enforcement_file_system_policy_projection = struct
  let preserve_mutable_roots = { variant_name = "PreserveMutableRoots"; snake_name = "preserve_mutable_roots"; wire_name = "PreserveMutableRoots"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
  let pre_sandbox_executable = { variant_name = "PreSandboxExecutable"; snake_name = "pre_sandbox_executable"; wire_name = "PreSandboxExecutable"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = false; untagged = false }
end

(* protocol protocol/src/permissions/enforcement.rs RootResolution *)
module Protocol_enforcement_root_resolution = struct
  let prepare_linux_mounts = { variant_name = "PrepareLinuxMounts"; snake_name = "prepare_linux_mounts"; wire_name = "PrepareLinuxMounts"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 2; has_serde = false; untagged = false }
end

(* history history/src/retained_context.rs RetainedContextEntry *)
module History_retained_context_retained_context_entry = struct
  let assistant_message = { variant_name = "AssistantMessage"; snake_name = "assistant_message"; wire_name = "AssistantMessage"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = false; untagged = false }
end

(* history history/src/rollout_payload.rs WindowIdWire *)
module History_rollout_payload_window_id_wire = struct
  let legacy_window_number = { variant_name = "LegacyWindowNumber"; snake_name = "legacy_window_number"; wire_name = "LegacyWindowNumber"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = true; untagged = true }
end

(* rollout rollout/src/compression.rs ColdFileState *)
module Rollout_compression_cold_file_state = struct
  let not_cold = { variant_name = "NotCold"; snake_name = "not_cold"; wire_name = "NotCold"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = false; untagged = false }
end

(* rollout rollout/src/images.rs ImageRepresentation *)
module Rollout_images_image_representation = struct
  let replay_source = { variant_name = "ReplaySource"; snake_name = "replay_source"; wire_name = "ReplaySource"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

(* rollout rollout/src/list.rs ThreadListLayout *)
module Rollout_list_thread_list_layout = struct
  let nested_by_date = { variant_name = "NestedByDate"; snake_name = "nested_by_date"; wire_name = "NestedByDate"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
end

(* rollout rollout/src/recorder.rs RolloutImageMode *)
module Rollout_recorder_rollout_image_mode = struct
  let blob_references = { variant_name = "BlobReferences"; snake_name = "blob_references"; wire_name = "blob_references"; rename_rule = Some "snake_case"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* rollout rollout/src/recorder.rs RolloutGitInfo *)
module Rollout_recorder_rollout_git_info = struct
  let collect_on_write = { variant_name = "CollectOnWrite"; snake_name = "collect_on_write"; wire_name = "CollectOnWrite"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
end

(* rollout rollout/src/recorder.rs RolloutCmd *)
module Rollout_recorder_rollout_cmd = struct
  let read_unpersisted_session_meta = { variant_name = "ReadUnpersistedSessionMeta"; snake_name = "read_unpersisted_session_meta"; wire_name = "ReadUnpersistedSessionMeta"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 1; has_serde = false; untagged = false }
end

(* state state/src/sqlite.rs RecoveryMode *)
module State_sqlite_recovery_mode = struct
  let backup_and_rebuild = { variant_name = "BackupAndRebuild"; snake_name = "backup_and_rebuild"; wire_name = "BackupAndRebuild"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
end

(* state state/src/model/memories.rs Stage1JobClaimOutcome *)
module State_memories_stage1_job_claim_outcome = struct
  let skipped_up_to_date = { variant_name = "SkippedUpToDate"; snake_name = "skipped_up_to_date"; wire_name = "SkippedUpToDate"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
  let skipped_running = { variant_name = "SkippedRunning"; snake_name = "skipped_running"; wire_name = "SkippedRunning"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = false; untagged = false }
  let skipped_retry_backoff = { variant_name = "SkippedRetryBackoff"; snake_name = "skipped_retry_backoff"; wire_name = "SkippedRetryBackoff"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = false; untagged = false }
  let skipped_retry_exhausted = { variant_name = "SkippedRetryExhausted"; snake_name = "skipped_retry_exhausted"; wire_name = "SkippedRetryExhausted"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 4; has_serde = false; untagged = false }
end

(* state state/src/model/memories.rs Phase2JobClaimOutcome *)
module State_memories_phase2_job_claim_outcome = struct
  let skipped_retry_unavailable = { variant_name = "SkippedRetryUnavailable"; snake_name = "skipped_retry_unavailable"; wire_name = "SkippedRetryUnavailable"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
  let skipped_cooldown = { variant_name = "SkippedCooldown"; snake_name = "skipped_cooldown"; wire_name = "SkippedCooldown"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = false; untagged = false }
  let skipped_running = { variant_name = "SkippedRunning"; snake_name = "skipped_running"; wire_name = "SkippedRunning"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = false; untagged = false }
end

(* state state/src/model/thread_metadata.rs ThreadRelationFilter *)
module State_thread_metadata_thread_relation_filter = struct
  let direct_children_of = { variant_name = "DirectChildrenOf"; snake_name = "direct_children_of"; wire_name = "DirectChildrenOf"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = false; untagged = false }
  let descendants_of = { variant_name = "DescendantsOf"; snake_name = "descendants_of"; wire_name = "DescendantsOf"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 2; has_serde = false; untagged = false }
  let attached_threads_of = { variant_name = "AttachedThreadsOf"; snake_name = "attached_threads_of"; wire_name = "AttachedThreadsOf"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 3; has_serde = false; untagged = false }
end

(* state state/src/nfs_migration/replacement.rs Recovery *)
module State_replacement_recovery = struct
  let inspect_source = { variant_name = "InspectSource"; snake_name = "inspect_source"; wire_name = "InspectSource"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
end

(* state state/src/runtime/goals.rs GoalAccountingMode *)
module State_goals_goal_accounting_mode = struct
  let active_status_only = { variant_name = "ActiveStatusOnly"; snake_name = "active_status_only"; wire_name = "ActiveStatusOnly"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
  let active_or_complete = { variant_name = "ActiveOrComplete"; snake_name = "active_or_complete"; wire_name = "ActiveOrComplete"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = false; untagged = false }
end

(* state state/src/sqlite/connection.rs JournalModePolicy *)
module State_connection_journal_mode_policy = struct
  let initialize_delete = { variant_name = "InitializeDelete"; snake_name = "initialize_delete"; wire_name = "InitializeDelete"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

(* state state/src/sqlite/private.rs AclPolicy *)
module State_private_acl_policy = struct
  let deny_only = { variant_name = "DenyOnly"; snake_name = "deny_only"; wire_name = "DenyOnly"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
end

(* state state/src/sqlite/validation.rs QuickCheckOutcome *)
module State_validation_quick_check_outcome = struct
  let corrupted_needs_fixed = { variant_name = "CorruptedNeedsFixed"; snake_name = "corrupted_needs_fixed"; wire_name = "CorruptedNeedsFixed"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = false; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/common.rs AuthMode *)
module App_server_protocol_common_auth_mode = struct
  let chatgpt_auth_tokens = { variant_name = "ChatgptAuthTokens"; snake_name = "chatgpt_auth_tokens"; wire_name = "chatgptAuthTokens"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
  let agent_identity = { variant_name = "AgentIdentity"; snake_name = "agent_identity"; wire_name = "agentIdentity"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
  let personal_access_token = { variant_name = "PersonalAccessToken"; snake_name = "personal_access_token"; wire_name = "personalAccessToken"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 5; has_serde = true; untagged = false }
  let bedrock_api_key = { variant_name = "BedrockApiKey"; snake_name = "bedrock_api_key"; wire_name = "bedrockApiKey"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 6; has_serde = true; untagged = false }
  let bedrock_access_keys = { variant_name = "BedrockAccessKeys"; snake_name = "bedrock_access_keys"; wire_name = "bedrockAccessKeys"; rename_rule = Some "lowercase"; explicit_rename = true; kind = Unit; ordinal = 7; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/common.rs ClientRequestSerializationScope *)
module App_server_protocol_common_client_request_serialization_scope = struct
  let global_shared_read = { variant_name = "GlobalSharedRead"; snake_name = "global_shared_read"; wire_name = "GlobalSharedRead"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = false; untagged = false }
  let command_exec_process = { variant_name = "CommandExecProcess"; snake_name = "command_exec_process"; wire_name = "CommandExecProcess"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 4; has_serde = false; untagged = false }
  let fuzzy_file_search_session = { variant_name = "FuzzyFileSearchSession"; snake_name = "fuzzy_file_search_session"; wire_name = "FuzzyFileSearchSession"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 6; has_serde = false; untagged = false }
  let fs_watch = { variant_name = "FsWatch"; snake_name = "fs_watch"; wire_name = "FsWatch"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 7; has_serde = false; untagged = false }
  let mcp_oauth = { variant_name = "McpOauth"; snake_name = "mcp_oauth"; wire_name = "McpOauth"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 8; has_serde = false; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/live_thread_projection.rs CompletedAgentMessageRetention *)
module App_server_protocol_live_thread_projection_completed_agent_message_retention = struct
  let keep_all = { variant_name = "KeepAll"; snake_name = "keep_all"; wire_name = "KeepAll"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
  let keep_latest_text = { variant_name = "KeepLatestText"; snake_name = "keep_latest_text"; wire_name = "KeepLatestText"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/live_thread_projection.rs ItemRetention *)
module App_server_protocol_live_thread_projection_item_retention = struct
  let in_progress_only = { variant_name = "InProgressOnly"; snake_name = "in_progress_only"; wire_name = "InProgressOnly"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/account.rs Account *)
module App_server_protocol_account_account = struct
  let amazon_bedrock = { variant_name = "AmazonBedrock"; snake_name = "amazon_bedrock"; wire_name = "amazonBedrock"; rename_rule = Some "camelCase"; explicit_rename = true; kind = Struct; ordinal = 2; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/account.rs LoginAccountParams *)
module App_server_protocol_account_login_account_params = struct
  let chatgpt_device_code = { variant_name = "ChatgptDeviceCode"; snake_name = "chatgpt_device_code"; wire_name = "chatgptDeviceCode"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
  let chatgpt_auth_tokens = { variant_name = "ChatgptAuthTokens"; snake_name = "chatgpt_auth_tokens"; wire_name = "chatgptAuthTokens"; rename_rule = None; explicit_rename = true; kind = Struct; ordinal = 3; has_serde = true; untagged = false }
  let amazon_bedrock = { variant_name = "AmazonBedrock"; snake_name = "amazon_bedrock"; wire_name = "amazonBedrock"; rename_rule = None; explicit_rename = true; kind = Struct; ordinal = 4; has_serde = true; untagged = false }
  let amazon_bedrock_access_keys = { variant_name = "AmazonBedrockAccessKeys"; snake_name = "amazon_bedrock_access_keys"; wire_name = "amazonBedrockAccessKeys"; rename_rule = None; explicit_rename = true; kind = Struct; ordinal = 5; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/account.rs LoginAccountResponse *)
module App_server_protocol_account_login_account_response = struct
  let chatgpt_device_code = { variant_name = "ChatgptDeviceCode"; snake_name = "chatgpt_device_code"; wire_name = "chatgptDeviceCode"; rename_rule = Some "camelCase"; explicit_rename = true; kind = Struct; ordinal = 2; has_serde = true; untagged = false }
  let chatgpt_auth_tokens = { variant_name = "ChatgptAuthTokens"; snake_name = "chatgpt_auth_tokens"; wire_name = "chatgptAuthTokens"; rename_rule = Some "camelCase"; explicit_rename = true; kind = Struct; ordinal = 3; has_serde = true; untagged = false }
  let amazon_bedrock = { variant_name = "AmazonBedrock"; snake_name = "amazon_bedrock"; wire_name = "amazonBedrock"; rename_rule = Some "camelCase"; explicit_rename = true; kind = Struct; ordinal = 4; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/account.rs AccountSessionsSwitchResponse *)
module App_server_protocol_account_account_sessions_switch_response = struct
  let switched = { variant_name = "Switched"; snake_name = "switched"; wire_name = "Switched"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 0; has_serde = true; untagged = true }
  let browser_login = { variant_name = "BrowserLogin"; snake_name = "browser_login"; wire_name = "BrowserLogin"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 1; has_serde = true; untagged = true }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/account.rs RateLimitResetType *)
module App_server_protocol_account_rate_limit_reset_type = struct
  let codex_rate_limits = { variant_name = "CodexRateLimits"; snake_name = "codex_rate_limits"; wire_name = "codexRateLimits"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/account.rs ConsumeAccountRateLimitResetCreditOutcome *)
module App_server_protocol_account_consume_account_rate_limit_reset_credit_outcome = struct
  let nothing_to_reset = { variant_name = "NothingToReset"; snake_name = "nothing_to_reset"; wire_name = "nothingToReset"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
  let no_credit = { variant_name = "NoCredit"; snake_name = "no_credit"; wire_name = "noCredit"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
  let already_redeemed = { variant_name = "AlreadyRedeemed"; snake_name = "already_redeemed"; wire_name = "alreadyRedeemed"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/account.rs AccountUpdateReason *)
module App_server_protocol_account_account_update_reason = struct
  let workspace_routing_ready = { variant_name = "WorkspaceRoutingReady"; snake_name = "workspace_routing_ready"; wire_name = "workspaceRoutingReady"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/account.rs GatewayOAuthStatus *)
module App_server_protocol_account_gateway_o_auth_status = struct
  let not_ready = { variant_name = "NotReady"; snake_name = "not_ready"; wire_name = "notReady"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/account.rs GatewayOAuthTarget *)
module App_server_protocol_account_gateway_o_auth_target = struct
  let config_server = { variant_name = "ConfigServer"; snake_name = "config_server"; wire_name = "configServer"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/bedrock.rs AwsCredentialType *)
module App_server_protocol_bedrock_aws_credential_type = struct
  let access_keys = { variant_name = "AccessKeys"; snake_name = "access_keys"; wire_name = "accessKeys"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let bedrock_api_key = { variant_name = "BedrockApiKey"; snake_name = "bedrock_api_key"; wire_name = "bedrockApiKey"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/config.rs ConfigLayerSource *)
module App_server_protocol_config_config_layer_source = struct
  let packaged_defaults = { variant_name = "PackagedDefaults"; snake_name = "packaged_defaults"; wire_name = "packagedDefaults"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 0; has_serde = true; untagged = false }
  let enterprise_managed = { variant_name = "EnterpriseManaged"; snake_name = "enterprise_managed"; wire_name = "enterpriseManaged"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 3; has_serde = true; untagged = false }
  let legacy_managed_config_toml_from_file = { variant_name = "LegacyManagedConfigTomlFromFile"; snake_name = "legacy_managed_config_toml_from_file"; wire_name = "legacyManagedConfigTomlFromFile"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 7; has_serde = true; untagged = false }
  let legacy_managed_config_toml_from_mdm = { variant_name = "LegacyManagedConfigTomlFromMdm"; snake_name = "legacy_managed_config_toml_from_mdm"; wire_name = "legacyManagedConfigTomlFromMdm"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 8; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/config.rs WriteStatus *)
module App_server_protocol_config_write_status = struct
  let ok_overridden = { variant_name = "OkOverridden"; snake_name = "ok_overridden"; wire_name = "okOverridden"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/config.rs ConfigWriteErrorCode *)
module App_server_protocol_config_config_write_error_code = struct
  let config_layer_readonly = { variant_name = "ConfigLayerReadonly"; snake_name = "config_layer_readonly"; wire_name = "configLayerReadonly"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let config_requirement_readonly = { variant_name = "ConfigRequirementReadonly"; snake_name = "config_requirement_readonly"; wire_name = "configRequirementReadonly"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
  let config_version_conflict = { variant_name = "ConfigVersionConflict"; snake_name = "config_version_conflict"; wire_name = "configVersionConflict"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
  let config_validation_error = { variant_name = "ConfigValidationError"; snake_name = "config_validation_error"; wire_name = "configValidationError"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = true; untagged = false }
  let config_path_not_found = { variant_name = "ConfigPathNotFound"; snake_name = "config_path_not_found"; wire_name = "configPathNotFound"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
  let config_schema_unknown_key = { variant_name = "ConfigSchemaUnknownKey"; snake_name = "config_schema_unknown_key"; wire_name = "configSchemaUnknownKey"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 5; has_serde = true; untagged = false }
  let user_layer_not_found = { variant_name = "UserLayerNotFound"; snake_name = "user_layer_not_found"; wire_name = "userLayerNotFound"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 6; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/config.rs ExternalAgentConfigMigrationItemType *)
module App_server_protocol_config_external_agent_config_migration_item_type = struct
  let mcp_server_config = { variant_name = "McpServerConfig"; snake_name = "mcp_server_config"; wire_name = "MCP_SERVER_CONFIG"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/config.rs ExternalAgentImportedConnectorSource *)
module App_server_protocol_config_external_agent_imported_connector_source = struct
  let remote_mcp_servers_config = { variant_name = "RemoteMcpServersConfig"; snake_name = "remote_mcp_servers_config"; wire_name = "remoteMcpServersConfig"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/config.rs ExternalAgentDetectedConnectorSource *)
module App_server_protocol_config_external_agent_detected_connector_source = struct
  let remote_mcp_servers_config = { variant_name = "RemoteMcpServersConfig"; snake_name = "remote_mcp_servers_config"; wire_name = "remoteMcpServersConfig"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let session_tool_use = { variant_name = "SessionToolUse"; snake_name = "session_tool_use"; wire_name = "sessionToolUse"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/experimental_feature.rs ExperimentalFeatureStage *)
module App_server_protocol_experimental_feature_experimental_feature_stage = struct
  let under_development = { variant_name = "UnderDevelopment"; snake_name = "under_development"; wire_name = "underDevelopment"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/item.rs CommandExecutionApprovalDecision *)
module App_server_protocol_item_command_execution_approval_decision = struct
  let accept_for_session = { variant_name = "AcceptForSession"; snake_name = "accept_for_session"; wire_name = "acceptForSession"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
  let accept_with_execpolicy_amendment = { variant_name = "AcceptWithExecpolicyAmendment"; snake_name = "accept_with_execpolicy_amendment"; wire_name = "acceptWithExecpolicyAmendment"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 2; has_serde = true; untagged = false }
  let apply_network_policy_amendment = { variant_name = "ApplyNetworkPolicyAmendment"; snake_name = "apply_network_policy_amendment"; wire_name = "applyNetworkPolicyAmendment"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 3; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/item.rs FileChangeApprovalDecision *)
module App_server_protocol_item_file_change_approval_decision = struct
  let accept_for_session = { variant_name = "AcceptForSession"; snake_name = "accept_for_session"; wire_name = "acceptForSession"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/mcp.rs McpServerConnectionStatus *)
module App_server_protocol_mcp_mcp_server_connection_status = struct
  let not_started = { variant_name = "NotStarted"; snake_name = "not_started"; wire_name = "NotStarted"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = false; untagged = false }
  let authentication_required = { variant_name = "AuthenticationRequired"; snake_name = "authentication_required"; wire_name = "AuthenticationRequired"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = false; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/mcp.rs McpServerStatusDetail *)
module App_server_protocol_mcp_mcp_server_status_detail = struct
  let tools_and_auth_only = { variant_name = "ToolsAndAuthOnly"; snake_name = "tools_and_auth_only"; wire_name = "toolsAndAuthOnly"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/mcp.rs McpElicitationStringFormat *)
module App_server_protocol_mcp_mcp_elicitation_string_format = struct
  let date_time = { variant_name = "DateTime"; snake_name = "date_time"; wire_name = "date-time"; rename_rule = Some "kebab-case"; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/mcp.rs McpElicitationEnumSchema *)
module App_server_protocol_mcp_mcp_elicitation_enum_schema = struct
  let single_select = { variant_name = "SingleSelect"; snake_name = "single_select"; wire_name = "SingleSelect"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 0; has_serde = true; untagged = true }
  let multi_select = { variant_name = "MultiSelect"; snake_name = "multi_select"; wire_name = "MultiSelect"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = true; untagged = true }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/mcp.rs McpServerElicitationRequest *)
module App_server_protocol_mcp_mcp_server_elicitation_request = struct
  let open_ai_form = { variant_name = "OpenAiForm"; snake_name = "open_ai_form"; wire_name = "openai/form"; rename_rule = Some "camelCase"; explicit_rename = true; kind = Struct; ordinal = 2; has_serde = true; untagged = false }
  let open_ai_elicitation_form = { variant_name = "OpenAiElicitationForm"; snake_name = "open_ai_elicitation_form"; wire_name = "openaiForm"; rename_rule = Some "camelCase"; explicit_rename = true; kind = Struct; ordinal = 3; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/model_provider.rs ProviderSettings *)
module App_server_protocol_model_provider_provider_settings = struct
  let open_ai = { variant_name = "OpenAi"; snake_name = "open_ai"; wire_name = "openai"; rename_rule = Some "camelCase"; explicit_rename = true; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let custom_gateway = { variant_name = "CustomGateway"; snake_name = "custom_gateway"; wire_name = "customGateway"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/model_provider.rs GatewayAuth *)
module App_server_protocol_model_provider_gateway_auth = struct
  let environment_variable = { variant_name = "EnvironmentVariable"; snake_name = "environment_variable"; wire_name = "environmentVariable"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 1; has_serde = true; untagged = false }
  let externally_configured = { variant_name = "ExternallyConfigured"; snake_name = "externally_configured"; wire_name = "externallyConfigured"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 2; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/model_provider.rs ProviderSettingsPatch *)
module App_server_protocol_model_provider_provider_settings_patch = struct
  let custom_gateway = { variant_name = "CustomGateway"; snake_name = "custom_gateway"; wire_name = "customGateway"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Tuple; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/model_provider.rs BedrockProviderId *)
module App_server_protocol_model_provider_bedrock_provider_id = struct
  let amazon_bedrock = { variant_name = "AmazonBedrock"; snake_name = "amazon_bedrock"; wire_name = "amazon-bedrock"; rename_rule = Some "kebab-case"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let amazon_bedrock_runtime = { variant_name = "AmazonBedrockRuntime"; snake_name = "amazon_bedrock_runtime"; wire_name = "amazon-bedrock-runtime"; rename_rule = Some "kebab-case"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/model_provider_error.rs ModelProviderError *)
module App_server_protocol_model_provider_error_model_provider_error = struct
  let model_provider_mismatch = { variant_name = "ModelProviderMismatch"; snake_name = "model_provider_mismatch"; wire_name = "ModelProviderMismatch"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 0; has_serde = false; untagged = false }
  let model_provider_not_configured = { variant_name = "ModelProviderNotConfigured"; snake_name = "model_provider_not_configured"; wire_name = "ModelProviderNotConfigured"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 1; has_serde = false; untagged = false }
  let model_provider_policy_conflict = { variant_name = "ModelProviderPolicyConflict"; snake_name = "model_provider_policy_conflict"; wire_name = "ModelProviderPolicyConflict"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 2; has_serde = false; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/plugin.rs PluginListMarketplaceKind *)
module App_server_protocol_plugin_plugin_list_marketplace_kind = struct
  let workspace_directory = { variant_name = "WorkspaceDirectory"; snake_name = "workspace_directory"; wire_name = "workspace-directory"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
  let shared_with_me = { variant_name = "SharedWithMe"; snake_name = "shared_with_me"; wire_name = "shared-with-me"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 3; has_serde = true; untagged = false }
  let created_by_me_remote = { variant_name = "CreatedByMeRemote"; snake_name = "created_by_me_remote"; wire_name = "created-by-me-remote"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/plugin.rs PluginInstallPolicy *)
module App_server_protocol_plugin_plugin_install_policy = struct
  let not_available = { variant_name = "NotAvailable"; snake_name = "not_available"; wire_name = "NOT_AVAILABLE"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let installed_by_default = { variant_name = "InstalledByDefault"; snake_name = "installed_by_default"; wire_name = "INSTALLED_BY_DEFAULT"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/plugin.rs PluginInstallPolicySource *)
module App_server_protocol_plugin_plugin_install_policy_source = struct
  let workspace_setting = { variant_name = "WorkspaceSetting"; snake_name = "workspace_setting"; wire_name = "WORKSPACE_SETTING"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let implicit_canonical_app = { variant_name = "ImplicitCanonicalApp"; snake_name = "implicit_canonical_app"; wire_name = "IMPLICIT_CANONICAL_APP"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/plugin.rs PluginAuthPolicy *)
module App_server_protocol_plugin_plugin_auth_policy = struct
  let on_install = { variant_name = "OnInstall"; snake_name = "on_install"; wire_name = "ON_INSTALL"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let on_use = { variant_name = "OnUse"; snake_name = "on_use"; wire_name = "ON_USE"; rename_rule = None; explicit_rename = true; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/plugin.rs ScheduledTaskWeekday *)
module App_server_protocol_plugin_scheduled_task_weekday = struct
  let tu = { variant_name = "Tu"; snake_name = "tu"; wire_name = "TU"; rename_rule = Some "SCREAMING_SNAKE_CASE"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
  let fr = { variant_name = "Fr"; snake_name = "fr"; wire_name = "FR"; rename_rule = Some "SCREAMING_SNAKE_CASE"; explicit_rename = false; kind = Unit; ordinal = 4; has_serde = true; untagged = false }
  let su = { variant_name = "Su"; snake_name = "su"; wire_name = "SU"; rename_rule = Some "SCREAMING_SNAKE_CASE"; explicit_rename = false; kind = Unit; ordinal = 6; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/plugin.rs AppTemplateUnavailableReason *)
module App_server_protocol_plugin_app_template_unavailable_reason = struct
  let not_configured_for_workspace = { variant_name = "NotConfiguredForWorkspace"; snake_name = "not_configured_for_workspace"; wire_name = "NOT_CONFIGURED_FOR_WORKSPACE"; rename_rule = Some "SCREAMING_SNAKE_CASE"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let no_active_workspace = { variant_name = "NoActiveWorkspace"; snake_name = "no_active_workspace"; wire_name = "NO_ACTIVE_WORKSPACE"; rename_rule = Some "SCREAMING_SNAKE_CASE"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/realtime.rs ThreadRealtimeStartTransport *)
module App_server_protocol_realtime_thread_realtime_start_transport = struct
  let existing_call = { variant_name = "ExistingCall"; snake_name = "existing_call"; wire_name = "existingCall"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 2; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/realtime_history.rs ThreadRealtimeOrder *)
module App_server_protocol_realtime_history_thread_realtime_order = struct
  let observed_at = { variant_name = "ObservedAt"; snake_name = "observed_at"; wire_name = "observedAt"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/review.rs ReviewTarget *)
module App_server_protocol_review_review_target = struct
  let uncommitted_changes = { variant_name = "UncommittedChanges"; snake_name = "uncommitted_changes"; wire_name = "uncommittedChanges"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/thread.rs ThreadUnsubscribeStatus *)
module App_server_protocol_thread_thread_unsubscribe_status = struct
  let not_subscribed = { variant_name = "NotSubscribed"; snake_name = "not_subscribed"; wire_name = "notSubscribed"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/thread.rs ThreadSourceKind *)
module App_server_protocol_thread_thread_source_kind = struct
  let vs_code = { variant_name = "VsCode"; snake_name = "vs_code"; wire_name = "vscode"; rename_rule = Some "camelCase"; explicit_rename = true; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
  let sub_agent_review = { variant_name = "SubAgentReview"; snake_name = "sub_agent_review"; wire_name = "subAgentReview"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 5; has_serde = true; untagged = false }
  let sub_agent_compact = { variant_name = "SubAgentCompact"; snake_name = "sub_agent_compact"; wire_name = "subAgentCompact"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 6; has_serde = true; untagged = false }
  let sub_agent_other = { variant_name = "SubAgentOther"; snake_name = "sub_agent_other"; wire_name = "subAgentOther"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 8; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/thread.rs ThreadStatus *)
module App_server_protocol_thread_thread_status = struct
  let system_error = { variant_name = "SystemError"; snake_name = "system_error"; wire_name = "systemError"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/thread.rs ThreadActiveFlag *)
module App_server_protocol_thread_thread_active_flag = struct
  let waiting_on_approval = { variant_name = "WaitingOnApproval"; snake_name = "waiting_on_approval"; wire_name = "waitingOnApproval"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let waiting_on_user_input = { variant_name = "WaitingOnUserInput"; snake_name = "waiting_on_user_input"; wire_name = "waitingOnUserInput"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/thread_data.rs SessionSource *)
module App_server_protocol_thread_data_session_source = struct
  let vs_code = { variant_name = "VsCode"; snake_name = "vs_code"; wire_name = "vscode"; rename_rule = Some "camelCase"; explicit_rename = true; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/turn.rs TurnSettingsUpdateStatus *)
module App_server_protocol_turn_turn_settings_update_status = struct
  let target_unavailable = { variant_name = "TargetUnavailable"; snake_name = "target_unavailable"; wire_name = "targetUnavailable"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/turn_metadata.rs ThreadTurnMetadataRecord *)
module App_server_protocol_turn_metadata_thread_turn_metadata_record = struct
  let steer_inline_image = { variant_name = "SteerInlineImage"; snake_name = "steer_inline_image"; wire_name = "steerInlineImage"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Struct; ordinal = 8; has_serde = true; untagged = false }
  let generated_image = { variant_name = "GeneratedImage"; snake_name = "generated_image"; wire_name = "generatedImage"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Tuple; ordinal = 10; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/turn_metadata.rs ThreadTurnToolCard *)
module App_server_protocol_turn_metadata_thread_turn_tool_card = struct
  let browser_tool = { variant_name = "BrowserTool"; snake_name = "browser_tool"; wire_name = "BrowserTool"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 4; has_serde = false; untagged = false }
  let environment_review = { variant_name = "EnvironmentReview"; snake_name = "environment_review"; wire_name = "EnvironmentReview"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 5; has_serde = false; untagged = false }
  let created_task = { variant_name = "CreatedTask"; snake_name = "created_task"; wire_name = "CreatedTask"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 6; has_serde = false; untagged = false }
  let automation_view = { variant_name = "AutomationView"; snake_name = "automation_view"; wire_name = "AutomationView"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 7; has_serde = false; untagged = false }
  let automation_delete = { variant_name = "AutomationDelete"; snake_name = "automation_delete"; wire_name = "AutomationDelete"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 8; has_serde = false; untagged = false }
  let environment_setup = { variant_name = "EnvironmentSetup"; snake_name = "environment_setup"; wire_name = "EnvironmentSetup"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 9; has_serde = false; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/turn_metadata.rs WebMcpCallKind *)
module App_server_protocol_turn_metadata_web_mcp_call_kind = struct
  let list_tools = { variant_name = "ListTools"; snake_name = "list_tools"; wire_name = "listTools"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let invoke_tool = { variant_name = "InvokeTool"; snake_name = "invoke_tool"; wire_name = "invokeTool"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/user_verification.rs UserVerificationUnavailableReason *)
module App_server_protocol_user_verification_user_verification_unavailable_reason = struct
  let credential_missing = { variant_name = "CredentialMissing"; snake_name = "credential_missing"; wire_name = "credentialMissing"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let biometrics_unavailable = { variant_name = "BiometricsUnavailable"; snake_name = "biometrics_unavailable"; wire_name = "biometricsUnavailable"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
  let provider_unavailable = { variant_name = "ProviderUnavailable"; snake_name = "provider_unavailable"; wire_name = "providerUnavailable"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/user_verification.rs UserVerificationCancellationReason *)
module App_server_protocol_user_verification_user_verification_cancellation_reason = struct
  let user_cancelled = { variant_name = "UserCancelled"; snake_name = "user_cancelled"; wire_name = "userCancelled"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/user_verification.rs UserVerificationFailureReason *)
module App_server_protocol_user_verification_user_verification_failure_reason = struct
  let authentication_failed = { variant_name = "AuthenticationFailed"; snake_name = "authentication_failed"; wire_name = "authenticationFailed"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
  let provider_error = { variant_name = "ProviderError"; snake_name = "provider_error"; wire_name = "providerError"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
  let service_error = { variant_name = "ServiceError"; snake_name = "service_error"; wire_name = "serviceError"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 3; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/user_verification.rs UserVerificationInvalidRequestReason *)
module App_server_protocol_user_verification_user_verification_invalid_request_reason = struct
  let invalid_params = { variant_name = "InvalidParams"; snake_name = "invalid_params"; wire_name = "invalidParams"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 0; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/protocol/v2/windows_sandbox.rs WindowsSandboxReadiness *)
module App_server_protocol_windows_sandbox_windows_sandbox_readiness = struct
  let not_configured = { variant_name = "NotConfigured"; snake_name = "not_configured"; wire_name = "notConfigured"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = true; untagged = false }
  let update_required = { variant_name = "UpdateRequired"; snake_name = "update_required"; wire_name = "updateRequired"; rename_rule = Some "camelCase"; explicit_rename = false; kind = Unit; ordinal = 2; has_serde = true; untagged = false }
end

(* app-server-protocol app-server-protocol/src/turn_metadata_extractors/mcp.rs CardExtraction *)
module App_server_protocol_mcp_card_extraction = struct
  let no_card = { variant_name = "NoCard"; snake_name = "no_card"; wire_name = "NoCard"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

(* utils/path-uri utils/path-uri/src/api_path_string.rs LegacyAppPathStringError *)
module Utils_path_uri_api_path_string_legacy_app_path_string_error = struct
  let opaque_fallback = { variant_name = "OpaqueFallback"; snake_name = "opaque_fallback"; wire_name = "OpaqueFallback"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 0; has_serde = false; untagged = false }
  let invalid_native_path = { variant_name = "InvalidNativePath"; snake_name = "invalid_native_path"; wire_name = "InvalidNativePath"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 2; has_serde = false; untagged = false }
  let unsupported_config_path = { variant_name = "UnsupportedConfigPath"; snake_name = "unsupported_config_path"; wire_name = "UnsupportedConfigPath"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 3; has_serde = false; untagged = false }
  let missing_base_convention = { variant_name = "MissingBaseConvention"; snake_name = "missing_base_convention"; wire_name = "MissingBaseConvention"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 4; has_serde = false; untagged = false }
  let missing_home_directory = { variant_name = "MissingHomeDirectory"; snake_name = "missing_home_directory"; wire_name = "MissingHomeDirectory"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 5; has_serde = false; untagged = false }
  let mismatched_convention = { variant_name = "MismatchedConvention"; snake_name = "mismatched_convention"; wire_name = "MismatchedConvention"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 6; has_serde = false; untagged = false }
end

(* utils/path-uri utils/path-uri/src/lib.rs PathUriParseError *)
module Utils_path_uri_lib_path_uri_parse_error = struct
  let invalid_reference = { variant_name = "InvalidReference"; snake_name = "invalid_reference"; wire_name = "InvalidReference"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 0; has_serde = false; untagged = false }
  let invalid_uri = { variant_name = "InvalidUri"; snake_name = "invalid_uri"; wire_name = "InvalidUri"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 1; has_serde = false; untagged = false }
  let unsupported_scheme = { variant_name = "UnsupportedScheme"; snake_name = "unsupported_scheme"; wire_name = "UnsupportedScheme"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 2; has_serde = false; untagged = false }
  let invalid_file_uri_path = { variant_name = "InvalidFileUriPath"; snake_name = "invalid_file_uri_path"; wire_name = "InvalidFileUriPath"; rename_rule = None; explicit_rename = false; kind = Struct; ordinal = 3; has_serde = false; untagged = false }
  let credentials_not_allowed = { variant_name = "CredentialsNotAllowed"; snake_name = "credentials_not_allowed"; wire_name = "CredentialsNotAllowed"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 4; has_serde = false; untagged = false }
  let port_not_allowed = { variant_name = "PortNotAllowed"; snake_name = "port_not_allowed"; wire_name = "PortNotAllowed"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 5; has_serde = false; untagged = false }
  let query_not_allowed = { variant_name = "QueryNotAllowed"; snake_name = "query_not_allowed"; wire_name = "QueryNotAllowed"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 6; has_serde = false; untagged = false }
  let fragment_not_allowed = { variant_name = "FragmentNotAllowed"; snake_name = "fragment_not_allowed"; wire_name = "FragmentNotAllowed"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 7; has_serde = false; untagged = false }
  let join_path_must_be_descendant = { variant_name = "JoinPathMustBeDescendant"; snake_name = "join_path_must_be_descendant"; wire_name = "JoinPathMustBeDescendant"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 8; has_serde = false; untagged = false }
  let parent_component = { variant_name = "ParentComponent"; snake_name = "parent_component"; wire_name = "ParentComponent"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 9; has_serde = false; untagged = false }
end

(* utils/model-facing-id utils/model-facing-id/src/lib.rs RestoreError *)
module Utils_model_facing_id_lib_restore_error = struct
  let unsupported_version = { variant_name = "UnsupportedVersion"; snake_name = "unsupported_version"; wire_name = "UnsupportedVersion"; rename_rule = None; explicit_rename = false; kind = Tuple; ordinal = 0; has_serde = false; untagged = false }
  let invalid_salt = { variant_name = "InvalidSalt"; snake_name = "invalid_salt"; wire_name = "InvalidSalt"; rename_rule = None; explicit_rename = false; kind = Unit; ordinal = 1; has_serde = false; untagged = false }
end

let all_descriptors =
  [
    Protocol_account_plan_type.pro_lite;
    Protocol_account_plan_type.pro_max;
    Protocol_account_plan_type.self_serve_business_pro_lite;
    Protocol_account_plan_type.fin_serv;
    Protocol_account_provider_account.amazon_bedrock;
    Protocol_approvals_elicitation_request.open_ai_form;
    Protocol_approvals_elicitation_request.open_ai_elicitation_form;
    Protocol_auth_auth_mode.chatgpt_auth_tokens;
    Protocol_auth_auth_mode.agent_identity;
    Protocol_auth_auth_mode.personal_access_token;
    Protocol_auth_auth_mode.bedrock_api_key;
    Protocol_auth_auth_mode.bedrock_access_keys;
    Protocol_auth_known_plan.pro_lite;
    Protocol_auth_known_plan.pro_max;
    Protocol_auth_known_plan.self_serve_business_pro_lite;
    Protocol_auth_known_plan.fin_serv;
    Protocol_auth_refresh_token_failed_reason.revoked;
    Protocol_config_types_multi_agent_mode.explicit_request_only;
    Protocol_config_types_multi_agent_mode_wire.explicit_request_only;
    Protocol_environment_environment_config_state.from_thread;
    Protocol_error_sandbox_err.seccomp_install;
    Protocol_error_sandbox_err.seccomp_backend;
    Protocol_error_audio_input_error_kind.recording_too_long;
    Protocol_error_audio_input_error_kind.combined_too_large;
    Protocol_error_audio_input_error_kind.unknown_size_limit;
    Protocol_error_retry_policy.server_directed;
    Protocol_error_retry_policy.fall_back_to_http;
    Protocol_error_codex_error_details.a_p_i_spend_limit_exceeded;
    Protocol_error_codex_error_details.linux_sandbox_executable_not_provided;
    Protocol_mcp_mcp_server_connection_status.not_started;
    Protocol_mcp_mcp_server_connection_status.authentication_required;
    Protocol_models_mcp_output_mode.prefer_structured;
    Protocol_models_mcp_output_mode.preserve_both;
    Protocol_openai_models_reasoning_effort.x_high;
    Protocol_openai_models_model_origin.explicit_config;
    Protocol_permission_profile_intersection_permission_intersection_error.platform_defaults;
    Protocol_permission_profile_intersection_permission_intersection_error.unsupported_path;
    Protocol_permissions_legacy_sandbox_policy_projection.remote_response;
    Protocol_permissions_invalid_deny_read_glob_behavior.fail_closed;
    Protocol_permissions_invalid_deny_read_glob_behavior.return_error;
    Protocol_protocol_realtime_existing_call_auth.external_headers;
    Protocol_protocol_conversation_start_transport.existing_call;
    Protocol_protocol_realtime_event.session_updated;
    Protocol_protocol_realtime_event.input_audio_speech_started;
    Protocol_protocol_realtime_event.input_transcript_delta;
    Protocol_protocol_realtime_event.input_transcript_done;
    Protocol_protocol_realtime_event.output_transcript_delta;
    Protocol_protocol_realtime_event.output_transcript_done;
    Protocol_protocol_realtime_event.audio_out;
    Protocol_protocol_realtime_event.response_created;
    Protocol_protocol_realtime_event.response_cancelled;
    Protocol_protocol_realtime_event.response_done;
    Protocol_protocol_realtime_event.conversation_item_added;
    Protocol_protocol_realtime_event.conversation_item_done;
    Protocol_protocol_realtime_event.history_item_started;
    Protocol_protocol_realtime_event.history_transcript_delta;
    Protocol_protocol_realtime_event.history_item_completed;
    Protocol_protocol_realtime_event.handoff_requested;
    Protocol_protocol_realtime_event.noop_requested;
    Protocol_protocol_turn_settings_update_outcome.target_unavailable;
    Protocol_protocol_op.cancel_patch_approval;
    Protocol_protocol_op.dynamic_tool_result;
    Protocol_protocol_codex_response_handoff_mode.bem_tags;
    Protocol_protocol_private_session_event_payload.recorded_item;
    Protocol_protocol_session_source.v_s_code;
    Protocol_protocol_review_target.uncommitted_changes;
    Protocol_protocol_mcp_auth_status.o_auth;
    Protocol_sandbox_sandbox_override.escalated_sandbox_with_restrictions;
    Protocol_sandbox_sandbox_override.bypass_sandbox_first_attempt;
    Protocol_turn_input_suspend_turn_outcome.not_active;
    Protocol_turn_input_suspend_turn_outcome.unsupported_task;
    Protocol_turn_input_item_retention.always_in_thread;
    Protocol_turn_input_item_retention.always_in_children;
    Protocol_turn_input_turn_input_mode.start_or_steer;
    Protocol_turn_input_turn_input_mode.start_if_idle;
    Protocol_turn_input_turn_input_mode.continue_if_idle;
    Protocol_turn_input_prompt_cache_ttl.thirty_minutes;
    Protocol_turn_input_prompt_cache_ttl.twelve_hours;
    Protocol_turn_input_turn_input_submission.not_submitted;
    Protocol_turn_input_start_if_idle_submission.not_submitted;
    Protocol_turn_input_steer_submission.not_submitted;
    Protocol_turn_input_not_submitted_reason.server_draining;
    Protocol_turn_input_not_submitted_reason.not_idle;
    Protocol_turn_input_not_submitted_reason.pending_trigger_turn;
    Protocol_turn_input_not_submitted_reason.plan_mode;
    Protocol_turn_input_not_submitted_reason.no_active_turn;
    Protocol_turn_input_not_submitted_reason.expected_turn_mismatch;
    Protocol_turn_input_not_submitted_reason.active_turn_output_schema_mismatch;
    Protocol_turn_input_not_submitted_reason.empty_input;
    Protocol_display_answer_annotation.wellbeing_helpline;
    Protocol_display_answer_replacement.wellbeing_prompt_helpline;
    Protocol_mcp_content_mcp_tool_output.encrypted_text;
    Protocol_deny_read_validator_deny_read_violation.readable_path;
    Protocol_enforcement_file_system_policy_projection.preserve_mutable_roots;
    Protocol_enforcement_file_system_policy_projection.pre_sandbox_executable;
    Protocol_enforcement_root_resolution.prepare_linux_mounts;
    History_retained_context_retained_context_entry.assistant_message;
    History_rollout_payload_window_id_wire.legacy_window_number;
    Rollout_compression_cold_file_state.not_cold;
    Rollout_images_image_representation.replay_source;
    Rollout_list_thread_list_layout.nested_by_date;
    Rollout_recorder_rollout_image_mode.blob_references;
    Rollout_recorder_rollout_git_info.collect_on_write;
    Rollout_recorder_rollout_cmd.read_unpersisted_session_meta;
    State_sqlite_recovery_mode.backup_and_rebuild;
    State_memories_stage1_job_claim_outcome.skipped_up_to_date;
    State_memories_stage1_job_claim_outcome.skipped_running;
    State_memories_stage1_job_claim_outcome.skipped_retry_backoff;
    State_memories_stage1_job_claim_outcome.skipped_retry_exhausted;
    State_memories_phase2_job_claim_outcome.skipped_retry_unavailable;
    State_memories_phase2_job_claim_outcome.skipped_cooldown;
    State_memories_phase2_job_claim_outcome.skipped_running;
    State_thread_metadata_thread_relation_filter.direct_children_of;
    State_thread_metadata_thread_relation_filter.descendants_of;
    State_thread_metadata_thread_relation_filter.attached_threads_of;
    State_replacement_recovery.inspect_source;
    State_goals_goal_accounting_mode.active_status_only;
    State_goals_goal_accounting_mode.active_or_complete;
    State_connection_journal_mode_policy.initialize_delete;
    State_private_acl_policy.deny_only;
    State_validation_quick_check_outcome.corrupted_needs_fixed;
    App_server_protocol_common_auth_mode.chatgpt_auth_tokens;
    App_server_protocol_common_auth_mode.agent_identity;
    App_server_protocol_common_auth_mode.personal_access_token;
    App_server_protocol_common_auth_mode.bedrock_api_key;
    App_server_protocol_common_auth_mode.bedrock_access_keys;
    App_server_protocol_common_client_request_serialization_scope.global_shared_read;
    App_server_protocol_common_client_request_serialization_scope.command_exec_process;
    App_server_protocol_common_client_request_serialization_scope.fuzzy_file_search_session;
    App_server_protocol_common_client_request_serialization_scope.fs_watch;
    App_server_protocol_common_client_request_serialization_scope.mcp_oauth;
    App_server_protocol_live_thread_projection_completed_agent_message_retention.keep_all;
    App_server_protocol_live_thread_projection_completed_agent_message_retention.keep_latest_text;
    App_server_protocol_live_thread_projection_item_retention.in_progress_only;
    App_server_protocol_account_account.amazon_bedrock;
    App_server_protocol_account_login_account_params.chatgpt_device_code;
    App_server_protocol_account_login_account_params.chatgpt_auth_tokens;
    App_server_protocol_account_login_account_params.amazon_bedrock;
    App_server_protocol_account_login_account_params.amazon_bedrock_access_keys;
    App_server_protocol_account_login_account_response.chatgpt_device_code;
    App_server_protocol_account_login_account_response.chatgpt_auth_tokens;
    App_server_protocol_account_login_account_response.amazon_bedrock;
    App_server_protocol_account_account_sessions_switch_response.switched;
    App_server_protocol_account_account_sessions_switch_response.browser_login;
    App_server_protocol_account_rate_limit_reset_type.codex_rate_limits;
    App_server_protocol_account_consume_account_rate_limit_reset_credit_outcome.nothing_to_reset;
    App_server_protocol_account_consume_account_rate_limit_reset_credit_outcome.no_credit;
    App_server_protocol_account_consume_account_rate_limit_reset_credit_outcome.already_redeemed;
    App_server_protocol_account_account_update_reason.workspace_routing_ready;
    App_server_protocol_account_gateway_o_auth_status.not_ready;
    App_server_protocol_account_gateway_o_auth_target.config_server;
    App_server_protocol_bedrock_aws_credential_type.access_keys;
    App_server_protocol_bedrock_aws_credential_type.bedrock_api_key;
    App_server_protocol_config_config_layer_source.packaged_defaults;
    App_server_protocol_config_config_layer_source.enterprise_managed;
    App_server_protocol_config_config_layer_source.legacy_managed_config_toml_from_file;
    App_server_protocol_config_config_layer_source.legacy_managed_config_toml_from_mdm;
    App_server_protocol_config_write_status.ok_overridden;
    App_server_protocol_config_config_write_error_code.config_layer_readonly;
    App_server_protocol_config_config_write_error_code.config_requirement_readonly;
    App_server_protocol_config_config_write_error_code.config_version_conflict;
    App_server_protocol_config_config_write_error_code.config_validation_error;
    App_server_protocol_config_config_write_error_code.config_path_not_found;
    App_server_protocol_config_config_write_error_code.config_schema_unknown_key;
    App_server_protocol_config_config_write_error_code.user_layer_not_found;
    App_server_protocol_config_external_agent_config_migration_item_type.mcp_server_config;
    App_server_protocol_config_external_agent_imported_connector_source.remote_mcp_servers_config;
    App_server_protocol_config_external_agent_detected_connector_source.remote_mcp_servers_config;
    App_server_protocol_config_external_agent_detected_connector_source.session_tool_use;
    App_server_protocol_experimental_feature_experimental_feature_stage.under_development;
    App_server_protocol_item_command_execution_approval_decision.accept_for_session;
    App_server_protocol_item_command_execution_approval_decision.accept_with_execpolicy_amendment;
    App_server_protocol_item_command_execution_approval_decision.apply_network_policy_amendment;
    App_server_protocol_item_file_change_approval_decision.accept_for_session;
    App_server_protocol_mcp_mcp_server_connection_status.not_started;
    App_server_protocol_mcp_mcp_server_connection_status.authentication_required;
    App_server_protocol_mcp_mcp_server_status_detail.tools_and_auth_only;
    App_server_protocol_mcp_mcp_elicitation_string_format.date_time;
    App_server_protocol_mcp_mcp_elicitation_enum_schema.single_select;
    App_server_protocol_mcp_mcp_elicitation_enum_schema.multi_select;
    App_server_protocol_mcp_mcp_server_elicitation_request.open_ai_form;
    App_server_protocol_mcp_mcp_server_elicitation_request.open_ai_elicitation_form;
    App_server_protocol_model_provider_provider_settings.open_ai;
    App_server_protocol_model_provider_provider_settings.custom_gateway;
    App_server_protocol_model_provider_gateway_auth.environment_variable;
    App_server_protocol_model_provider_gateway_auth.externally_configured;
    App_server_protocol_model_provider_provider_settings_patch.custom_gateway;
    App_server_protocol_model_provider_bedrock_provider_id.amazon_bedrock;
    App_server_protocol_model_provider_bedrock_provider_id.amazon_bedrock_runtime;
    App_server_protocol_model_provider_error_model_provider_error.model_provider_mismatch;
    App_server_protocol_model_provider_error_model_provider_error.model_provider_not_configured;
    App_server_protocol_model_provider_error_model_provider_error.model_provider_policy_conflict;
    App_server_protocol_plugin_plugin_list_marketplace_kind.workspace_directory;
    App_server_protocol_plugin_plugin_list_marketplace_kind.shared_with_me;
    App_server_protocol_plugin_plugin_list_marketplace_kind.created_by_me_remote;
    App_server_protocol_plugin_plugin_install_policy.not_available;
    App_server_protocol_plugin_plugin_install_policy.installed_by_default;
    App_server_protocol_plugin_plugin_install_policy_source.workspace_setting;
    App_server_protocol_plugin_plugin_install_policy_source.implicit_canonical_app;
    App_server_protocol_plugin_plugin_auth_policy.on_install;
    App_server_protocol_plugin_plugin_auth_policy.on_use;
    App_server_protocol_plugin_scheduled_task_weekday.tu;
    App_server_protocol_plugin_scheduled_task_weekday.fr;
    App_server_protocol_plugin_scheduled_task_weekday.su;
    App_server_protocol_plugin_app_template_unavailable_reason.not_configured_for_workspace;
    App_server_protocol_plugin_app_template_unavailable_reason.no_active_workspace;
    App_server_protocol_realtime_thread_realtime_start_transport.existing_call;
    App_server_protocol_realtime_history_thread_realtime_order.observed_at;
    App_server_protocol_review_review_target.uncommitted_changes;
    App_server_protocol_thread_thread_unsubscribe_status.not_subscribed;
    App_server_protocol_thread_thread_source_kind.vs_code;
    App_server_protocol_thread_thread_source_kind.sub_agent_review;
    App_server_protocol_thread_thread_source_kind.sub_agent_compact;
    App_server_protocol_thread_thread_source_kind.sub_agent_other;
    App_server_protocol_thread_thread_status.system_error;
    App_server_protocol_thread_thread_active_flag.waiting_on_approval;
    App_server_protocol_thread_thread_active_flag.waiting_on_user_input;
    App_server_protocol_thread_data_session_source.vs_code;
    App_server_protocol_turn_turn_settings_update_status.target_unavailable;
    App_server_protocol_turn_metadata_thread_turn_metadata_record.steer_inline_image;
    App_server_protocol_turn_metadata_thread_turn_metadata_record.generated_image;
    App_server_protocol_turn_metadata_thread_turn_tool_card.browser_tool;
    App_server_protocol_turn_metadata_thread_turn_tool_card.environment_review;
    App_server_protocol_turn_metadata_thread_turn_tool_card.created_task;
    App_server_protocol_turn_metadata_thread_turn_tool_card.automation_view;
    App_server_protocol_turn_metadata_thread_turn_tool_card.automation_delete;
    App_server_protocol_turn_metadata_thread_turn_tool_card.environment_setup;
    App_server_protocol_turn_metadata_web_mcp_call_kind.list_tools;
    App_server_protocol_turn_metadata_web_mcp_call_kind.invoke_tool;
    App_server_protocol_user_verification_user_verification_unavailable_reason.credential_missing;
    App_server_protocol_user_verification_user_verification_unavailable_reason.biometrics_unavailable;
    App_server_protocol_user_verification_user_verification_unavailable_reason.provider_unavailable;
    App_server_protocol_user_verification_user_verification_cancellation_reason.user_cancelled;
    App_server_protocol_user_verification_user_verification_failure_reason.authentication_failed;
    App_server_protocol_user_verification_user_verification_failure_reason.provider_error;
    App_server_protocol_user_verification_user_verification_failure_reason.service_error;
    App_server_protocol_user_verification_user_verification_invalid_request_reason.invalid_params;
    App_server_protocol_windows_sandbox_windows_sandbox_readiness.not_configured;
    App_server_protocol_windows_sandbox_windows_sandbox_readiness.update_required;
    App_server_protocol_mcp_card_extraction.no_card;
    Utils_path_uri_api_path_string_legacy_app_path_string_error.opaque_fallback;
    Utils_path_uri_api_path_string_legacy_app_path_string_error.invalid_native_path;
    Utils_path_uri_api_path_string_legacy_app_path_string_error.unsupported_config_path;
    Utils_path_uri_api_path_string_legacy_app_path_string_error.missing_base_convention;
    Utils_path_uri_api_path_string_legacy_app_path_string_error.missing_home_directory;
    Utils_path_uri_api_path_string_legacy_app_path_string_error.mismatched_convention;
    Utils_path_uri_lib_path_uri_parse_error.invalid_reference;
    Utils_path_uri_lib_path_uri_parse_error.invalid_uri;
    Utils_path_uri_lib_path_uri_parse_error.unsupported_scheme;
    Utils_path_uri_lib_path_uri_parse_error.invalid_file_uri_path;
    Utils_path_uri_lib_path_uri_parse_error.credentials_not_allowed;
    Utils_path_uri_lib_path_uri_parse_error.port_not_allowed;
    Utils_path_uri_lib_path_uri_parse_error.query_not_allowed;
    Utils_path_uri_lib_path_uri_parse_error.fragment_not_allowed;
    Utils_path_uri_lib_path_uri_parse_error.join_path_must_be_descendant;
    Utils_path_uri_lib_path_uri_parse_error.parent_component;
    Utils_model_facing_id_lib_restore_error.unsupported_version;
    Utils_model_facing_id_lib_restore_error.invalid_salt;
  ]


let checks =
  let module P = Codex_event_payloads in
  let module I = Codex_items in
  let module O = Codex_openai_models in
  let module R = Codex_rollout_recorder in
  [
    ( "descriptor count and wire-engine consistency",
      List.length all_descriptors = 258
      && List.for_all descriptor_wire_consistent all_descriptors
      && List.for_all
           (fun d -> serde_snake d.variant_name = d.snake_name)
           all_descriptors );
    ( "serde rename engine acronym arms",
      serde_rename "snake_case" "OAuth" = "o_auth"
      && serde_rename "snake_case" "APISpendLimitExceeded"
         = "a_p_i_spend_limit_exceeded"
      && serde_rename "camelCase" "OAuth" = "oAuth"
      && serde_rename "camelCase" "VSCode" = "vSCode"
      && serde_rename "lowercase" "ProLite" = "prolite"
      && serde_rename "kebab-case" "NotLoggedIn" = "not-logged-in"
      && serde_rename "SCREAMING_SNAKE_CASE" "NotLoggedIn"
         = "NOT_LOGGED_IN" );
    ( "mcp auth status core wire o_auth",
      P.mcp_auth_status_to_string P.Mcp_auth_oauth = "o_auth"
      && P.mcp_auth_status_of_string "o_auth" = Ok P.Mcp_auth_oauth
      && (match P.mcp_auth_status_of_string "oauth" with
          | Error _ -> true
          | Ok _ -> false)
      && P.mcp_auth_status_display P.Mcp_auth_oauth = "OAuth" );
    ( "sandbox type and override camelCase wire",
      I.sandbox_type_to_wire I.Sandbox_macos_seatbelt = "macosSeatbelt"
      && I.sandbox_type_to_wire I.Sandbox_windows_mxc = "windowsMxc"
      && I.sandbox_type_of_wire "linuxSeccomp"
         = Ok I.Sandbox_linux_seccomp
      && I.sandbox_type_metric_tag I.Sandbox_macos_seatbelt = "seatbelt"
      && I.sandbox_override_default = I.Override_none
      && I.sandbox_override_is_no_override I.Override_none
      && not
           (I.sandbox_override_is_no_override
              I.Override_bypass_first_attempt)
      && I.sandbox_override_to_wire
           I.Override_escalated_with_restrictions
         = "escalatedSandboxWithRestrictions"
      && I.sandbox_override_of_wire "bypassSandboxFirstAttempt"
         = Ok I.Override_bypass_first_attempt
      && (match I.sandbox_override_of_wire "no_override" with
          | Error _ -> true
          | Ok _ -> false) );
    ( "async classifier mode typed wire and default",
      O.async_classifier_mode_default = O.Classifier_conversation
      && O.async_classifier_mode_to_string O.Classifier_snapshot
         = "snapshot"
      && O.async_classifier_mode_of_string "conversation"
         = Ok O.Classifier_conversation
      && (match O.async_classifier_mode_of_string "bogus" with
          | Error _ -> true
          | Ok _ -> false) );
    ( "rollout image mode wire and default",
      R.rollout_image_mode_default = R.Image_inline
      && R.rollout_image_mode_to_wire R.Image_blob_references
         = "blob_references"
      && R.rollout_image_mode_of_wire "inline" = Ok R.Image_inline
      && R.image_mode_is_inline R.Image_inline
      && not (R.image_mode_is_inline R.Image_blob_references) );
    ( "aws credential type and turn settings status wire",
      aws_credential_type_to_wire Aws_access_keys = "accessKeys"
      && aws_credential_type_of_wire "bedrockApiKey"
         = Ok Aws_bedrock_api_key
      && turn_settings_update_status_to_wire Settings_target_unavailable
         = "targetUnavailable"
      && turn_settings_update_status_of_wire "applied"
         = Ok Settings_applied
      && turn_settings_update_status_of_outcome
           Codex_protocol_types.Turn_settings_target_unavailable
         = Some Settings_target_unavailable
      && turn_settings_update_status_of_outcome
           (Codex_protocol_types.Turn_settings_rejected { reason = "x" })
         = None );
    ( "initial history externally tagged shapes",
      initial_history_to_json Codex_rollout.Initial_new = J.String "New"
      && initial_history_to_json Codex_rollout.Initial_cleared
         = J.String "Cleared"
      && initial_history_to_json (Codex_rollout.Initial_forked [])
         = J.obj [ ("Forked", J.some (J.Array [])) ]
      && initial_history_of_json (J.String "New")
         = Ok Codex_rollout.Initial_new
      && (match initial_history_of_json (J.String "Bogus") with
          | Error _ -> true
          | Ok _ -> false) );
    ( "retained context order externally tagged shapes",
      retained_context_order_to_json (Codex_history.Order_inherited 7L)
      = J.obj [ ("Inherited", J.some (J.int64 7L)) ]
      && retained_context_order_of_json
           (J.obj [ ("Local", J.some (J.int64 3L)) ])
         = Ok (Codex_history.Order_local 3L)
      && (match retained_context_order_of_json (J.String "Local") with
          | Error _ -> true
          | Ok _ -> false) );
    ( "thread source and namespace plain-string bodies",
      Codex_protocol_types.thread_source_to_string
        Codex_protocol_types.Thread_guardian_review
      = "guardian_review"
      && Codex_protocol_types.thread_source_of_string "custom_feature"
         = Codex_protocol_types.Thread_feature "custom_feature"
      && Codex_models.content_item_namespace_to_string
           Codex_models.Ns_tool_search
         = "tool_search"
      && Codex_models.content_item_namespace_of_string "multi_agent_v1"
         = Codex_models.Ns_multi_agent_v1 );
  ]

let check_count = List.length checks

