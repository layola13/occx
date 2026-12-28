(* Completeness deepening round 80 (appserver line, dispatch
   round 79): blocked-arm re-audit plus account / plugin /
   mcp-oauth / windows-setup / thread-sample-prediction-
   guardian-plan production wiring.

   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive cfg(windows) mod windows -> windows_tests.rs),
   prepare-install windows (2, transitive cfg(windows) mod
   windows, junction test repeats cfg(windows)), process-exec
   console exit (1, cfg(windows) on the test), managed
   preferences (1, cfg(target_os = "macos") on test and
   loader), feedback sandbox log (1, cfg(target_os =
   "windows") on test and helper), permission validation
   before provisioning (5, cfg(target_os = "windows") on the
   fn).  All fourteen stay Blocked (13 windows / 1 macOS);
   none is fake-converted and the rescan criteria in the
   verdict registry are unchanged.

   Wiring layer: these production arms were fail-open at
   decode (serde derive in app-server-protocol
   v2/{account,plugin,mcp,windows_sandbox,bedrock,gcp,
   thread,thread_sample,thread_prediction}.rs runs before
   any processor body upstream, so a wrong-typed field
   rejects before auth gates, thread loads and side
   effects):
   - plugin/read|install read a wrong-typed marketplacePath
     or remoteMarketplaceName as absent (so the exactly-one
     gate could be satisfied by the other field), never
     required pluginName strictly, and install dropped a
     wrong-typed installAttemptId; plugin/skill/read ignored
     remotePluginId entirely; plugin/uninstall conflated a
     wrong-typed pluginId with a missing one.
   - account/gatewayOAuth/read defaulted a wrong-typed
     modelProvider to openai; login read wrong-typed
     deviceAuth as false and ignored modelProvider/target;
     bedrock/setup checked the region before the tagged
     type decode and ignored providerId; gcp/setup answered
     empty success for a wrong-typed credentialFile (the
     clear-override path) and ignored location.
   - account/login/cancel, accountSession list/add/switch,
     rateLimits/read, usage/read, voiceSettings read/write,
     organizationMessages/dismiss and
     sendAddCreditsNudgeEmail either conflated wrong-typed
     with missing, read defaulted bools as false, checked
     the auth gate before decoding, or (nudge) ignored the
     required creditType enum and answered sent;
     rateLimitResetCredit/consume dropped a wrong-typed
     creditId, so the backend would redeem an arbitrary
     credit instead of the named one.
   - mcpServer/oauth/login dropped wrong-typed
     environmentId/threadId/clientRegistration/scopes/
     timeoutSecs; windowsSandbox/setupStart conflated a
     wrong-typed mode/cwd with a missing one and could
     acknowledge started:true for a mistyped cwd.
   - thread/sample read defaulted bools and optional
     model/effort/metadata as absent; thread/prediction/
     request ignored sourceTurnId and fabricated a success
     payload where upstream answers method-not-found
     "thread/prediction/request is not implemented yet"
     after decode; thread/guardianReview ignored the
     required toolCall and treated a null rootEvidence as
     present; thread/prepareApprovedPlan ignored the
     required markdown, checked attachmentPath before the
     thread load, and never applied the 1<<20 markdown cap
     (upstream: load, cap, then absolute-path check).
   Decisions transcribed here, wired fail-closed in
   codex_appserver_account_marketplace_processors.ml,
   negative probes resident in codex_selftest.ml.  Live
   account/plugin/mcp-oauth/realtime backends and guardian
   execution stay behind these decisions (registered, not
   fake-wired).  ococ overlap: none beyond generic JSON
   shapes; registered, no code copied. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/account.rs", 0);
    ("app-server-protocol/src/protocol/v2/plugin.rs", 0);
    ("app-server-protocol/src/protocol/v2/mcp.rs", 0);
    ("app-server-protocol/src/protocol/v2/windows_sandbox.rs", 0);
    ("app-server-protocol/src/protocol/v2/bedrock.rs", 0);
    ("app-server-protocol/src/protocol/v2/gcp.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread_sample.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread_prediction.rs", 0);
    ("app-server/src/request_processors/plugins.rs", 0);
    ("app-server/src/request_processors/account_processor.rs", 0);
    ("app-server/src/message_processor.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let ( let* ) = Result.bind

(* ---- shared strict decode primitives ---- *)

let required_string params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

(* #[serde(default)] bool: absent is false, null/wrong type
   rejects instead of reading as false. *)
let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

let optional_bool params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a boolean")

let optional_enum params name variants =
  let* value = optional_string params name in
  match value with
  | None -> Ok None
  | Some value ->
      if List.mem value variants then Ok (Some value)
      else
        Error
          (Printf.sprintf "unknown variant `%s` for `%s`" value name)

let required_enum params name variants =
  let* value = required_string params name in
  if List.mem value variants then Ok value
  else
    Error (Printf.sprintf "unknown variant `%s` for `%s`" value name)

(* AbsolutePathBuf deserialized without a guard base: a
   relative or ~/... value rejects at decode. *)
let absolute_path_error =
  "Invalid request: AbsolutePathBuf deserialized without a base path"

let optional_absolute_path params name =
  let* value = optional_string params name in
  match value with
  | None -> Ok None
  | Some path ->
      if path <> "" && path.[0] = '/' then Ok (Some path)
      else Error absolute_path_error

let optional_string_array params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Array items) ->
      if List.for_all (function J.String _ -> true | _ -> false) items
      then Ok (Some (List.filter_map J.as_string items))
      else Error (type_error name "an array of strings")
  | Some _ -> Error (type_error name "an array of strings")

let is_i64_text text =
  let digits =
    if String.length text > 0 && text.[0] = '-' then
      String.sub text 1 (String.length text - 1)
    else text
  in
  digits <> ""
  && String.for_all (fun c -> c >= '0' && c <= '9') digits
  && Option.is_some (Int64.of_string_opt text)

let optional_i64 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Number text) when is_i64_text text ->
      Ok (Some (Int64.of_string text))
  | Some _ -> Error (type_error name "an i64")

let optional_string_map params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Object fields) ->
      if
        List.for_all
          (function _, J.String _ -> true | _ -> false)
          fields
      then
        Ok
          (Some
             (List.map
                (function
                  | key, J.String value -> (key, value)
                  | key, _ -> (key, ""))
                fields))
      else Error (type_error name "a map of strings")
  | Some _ -> Error (type_error name "a map of strings")

(* ---- plugin ---- *)

(* PluginReadParams / PluginInstallParams: exactly one of
   marketplacePath (AbsolutePathBuf) / remoteMarketplaceName,
   pluginName required; install also carries an optional
   installAttemptId.  Decode precedes the exactly-one gate. *)
let plugin_marketplace_of_params params ~method_ =
  let* marketplace_path =
    optional_absolute_path params "marketplacePath"
  in
  let* remote_name = optional_string params "remoteMarketplaceName" in
  match (marketplace_path, remote_name) with
  | Some path, None -> Ok (`Local path)
  | None, Some name -> Ok (`Remote name)
  | _ ->
      Error
        (Printf.sprintf
           "%s requires exactly one of marketplacePath or \
            remoteMarketplaceName"
           method_)

let plugin_read_of_params params =
  let* marketplace =
    plugin_marketplace_of_params params ~method_:"plugin/read"
  in
  let* plugin_name = required_string params "pluginName" in
  Ok (marketplace, plugin_name)

let plugin_install_of_params params =
  let* marketplace =
    plugin_marketplace_of_params params ~method_:"plugin/install"
  in
  let* _install_attempt_id =
    optional_string params "installAttemptId"
  in
  let* plugin_name = required_string params "pluginName" in
  Ok (marketplace, plugin_name)

(* PluginSkillReadParams: all three fields required. *)
let plugin_skill_read_of_params params =
  let* remote_marketplace_name =
    required_string params "remoteMarketplaceName"
  in
  let* remote_plugin_id = required_string params "remotePluginId" in
  let* skill_name = required_string params "skillName" in
  Ok (remote_marketplace_name, remote_plugin_id, skill_name)

let plugin_uninstall_of_params params =
  required_string params "pluginId"

(* ---- gateway oauth / bedrock / gcp ---- *)

let gateway_read_of_params params =
  optional_string params "modelProvider"

(* GatewayOAuthLoginParams: modelProvider and target are
   mutually exclusive upstream; target is the tagged
   {kind: "configServer"} enum. *)
let gateway_login_of_params params =
  let* model_provider = optional_string params "modelProvider" in
  let* target =
    match J.find "target" params with
    | None | Some J.Null -> Ok None
    | Some (J.Object _ as target) ->
        let* kind = required_string target "kind" in
        if kind = "configServer" then Ok (Some kind)
        else
          Error
            (Printf.sprintf "unknown variant `%s` for `kind`" kind)
    | Some _ -> Error (type_error "target" "an object")
  in
  let* device_auth = defaulted_bool params "deviceAuth" in
  Ok (model_provider, target, device_auth)

(* BedrockSetupParams is internally tagged on type:
   profile {profile, region, providerId?} /
   environment {region, providerId?}. *)
let bedrock_setup_of_params params =
  let* kind = required_enum params "type" [ "profile"; "environment" ] in
  let* provider_id =
    optional_enum params "providerId"
      [ "amazonBedrock"; "amazonBedrockRuntime" ]
  in
  let* region = required_string params "region" in
  let* profile =
    if kind = "profile" then
      let* profile = required_string params "profile" in
      Ok (Some profile)
    else Ok None
  in
  Ok (kind, profile, region, provider_id)

(* GcpSetupParams: projectId required; location and
   credentialFile optional (null credentialFile clears the
   override, a wrong-typed one must not). *)
let gcp_setup_of_params params =
  let* project_id = required_string params "projectId" in
  let* location = optional_string params "location" in
  let* credential_file = optional_string params "credentialFile" in
  Ok (project_id, location, credential_file)

(* ---- account ---- *)

let login_cancel_of_params params =
  required_string params "loginId"

let account_session_list_of_params params =
  defaulted_bool params "refreshWorkspaceMetadata"

let account_session_add_of_params params =
  defaulted_bool params "switchToAddedAccount"

let account_session_switch_of_params params =
  let* session_id = required_string params "sessionId" in
  let* account_id = required_string params "accountId" in
  let* allow_browser_login =
    defaulted_bool params "allowBrowserLogin"
  in
  Ok (session_id, account_id, allow_browser_login)

let rate_limits_read_of_params params =
  let* thread_id = optional_string params "threadId" in
  let* supports_luna_reserve =
    defaulted_bool params "supportsLunaReserve"
  in
  let* exclude_reset_credit_details =
    defaulted_bool params "excludeResetCreditDetails"
  in
  Ok (thread_id, supports_luna_reserve, exclude_reset_credit_details)

(* ConsumeAccountRateLimitResetCreditParams: a wrong-typed
   creditId must reject, never fall back to redeeming an
   arbitrary credit. *)
let rate_limit_consume_of_params params =
  let* idempotency_key = required_string params "idempotencyKey" in
  let* credit_id = optional_string params "creditId" in
  Ok (idempotency_key, credit_id)

let usage_read_of_params params =
  optional_string params "threadId"

let voice_settings_read_of_params params =
  optional_string params "spokenLanguage"

let voice_settings_write_of_params params =
  required_string params "voice"

let dismiss_message_of_params params =
  let* scope_id = required_string params "scopeId" in
  let* message_id = required_string params "messageId" in
  Ok (scope_id, message_id)

(* SendAddCreditsNudgeEmailParams: creditType is a required
   snake_case enum. *)
let nudge_email_of_params params =
  required_enum params "creditType" [ "credits"; "usage_limit" ]

(* ---- mcp oauth / windows setup ---- *)

let mcp_oauth_login_of_params params =
  let* name = required_string params "name" in
  let* environment_id = optional_string params "environmentId" in
  let* thread_id = optional_string params "threadId" in
  let* client_registration =
    optional_enum params "clientRegistration" [ "auto"; "cimd"; "dcr" ]
  in
  let* scopes = optional_string_array params "scopes" in
  let* timeout_secs = optional_i64 params "timeoutSecs" in
  Ok
    ( name,
      environment_id,
      thread_id,
      client_registration,
      scopes,
      timeout_secs )

let windows_setup_start_of_params params =
  let* mode =
    required_enum params "mode" [ "elevated"; "unelevated" ]
  in
  let* cwd = optional_absolute_path params "cwd" in
  Ok (mode, cwd)

(* ---- thread sample / prediction / guardian / plan ---- *)

type thread_sample_params = {
  thread_id : string;
  expected_turn_id : string;
  prompt : string;
  allow_in_progress_turn : bool;
  stream : bool;
  disable_mcp : bool;
}

(* ThreadSampleParams: effort is a ReasoningEffort (custom
   string values allowed) and threadSource a string-backed
   enum, so both decode as optional strings; the metadata
   map must be string-valued. *)
let thread_sample_of_params params =
  let* thread_id = required_string params "threadId" in
  let* expected_turn_id = required_string params "expectedTurnId" in
  let* allow_in_progress_turn =
    defaulted_bool params "allowInProgressTurn"
  in
  let* prompt = required_string params "prompt" in
  let* stream = defaulted_bool params "stream" in
  let* _model = optional_string params "model" in
  let* _effort = optional_string params "effort" in
  let* _thread_source = optional_string params "threadSource" in
  let* _turn_trigger = optional_string params "turnTrigger" in
  let* _metadata =
    optional_string_map params "responsesapiClientMetadata"
  in
  let* disable_mcp = defaulted_bool params "disableMcp" in
  let* _interrupt_on_cancel =
    optional_bool params "interruptOnCancel"
  in
  Ok
    {
      thread_id;
      expected_turn_id;
      prompt;
      allow_in_progress_turn;
      stream;
      disable_mcp;
    }

let thread_prediction_of_params params =
  let* thread_id = required_string params "threadId" in
  let* source_turn_id = required_string params "sourceTurnId" in
  Ok (thread_id, source_turn_id)

let prediction_not_implemented_error =
  "thread/prediction/request is not implemented yet"

(* ThreadGuardianReviewParams: toolCall is a required
   ResponseItem; rootEvidence is optional (null = absent)
   and deny_unknown_fields with required messages /
   missingUserInstructions / missingAssistantContext. *)
let guardian_review_of_params params =
  let* thread_id = required_string params "threadId" in
  let* _tool_call =
    match J.find "toolCall" params with
    | None -> Error "missing field `toolCall`"
    | Some (J.Object _ as tool_call) -> Ok tool_call
    | Some _ -> Error (type_error "toolCall" "an object")
  in
  let* root_evidence =
    match J.find "rootEvidence" params with
    | None | Some J.Null -> Ok None
    | Some (J.Object fields as evidence) ->
        let known =
          [
            "messages";
            "missingUserInstructions";
            "missingAssistantContext";
          ]
        in
        (match
           List.find_opt
             (fun (key, _) -> not (List.mem key known))
             fields
         with
        | Some (key, _) ->
            Error (Printf.sprintf "unknown field `%s`" key)
        | None ->
            let* _messages =
              match J.find "messages" evidence with
              | None -> Error "missing field `messages`"
              | Some (J.Array _) -> Ok ()
              | Some _ -> Error (type_error "messages" "an array")
            in
            let* _missing_user =
              match J.find "missingUserInstructions" evidence with
              | None ->
                  Error "missing field `missingUserInstructions`"
              | Some (J.Bool _) -> Ok ()
              | Some _ ->
                  Error
                    (type_error "missingUserInstructions" "a boolean")
            in
            let* _missing_assistant =
              match J.find "missingAssistantContext" evidence with
              | None ->
                  Error "missing field `missingAssistantContext`"
              | Some (J.Bool _) -> Ok ()
              | Some _ ->
                  Error
                    (type_error "missingAssistantContext" "a boolean")
            in
            Ok (Some evidence))
    | Some _ -> Error (type_error "rootEvidence" "an object")
  in
  Ok (thread_id, root_evidence)

(* ThreadPrepareApprovedPlanParams plus the processor order:
   load the thread, cap markdown at MAX_USER_INPUT_TEXT_CHARS
   (1<<20 chars), then the attachmentPath absolute check. *)
let max_user_input_text_chars = 1 lsl 20

let prepare_approved_plan_of_params params =
  let* thread_id = required_string params "threadId" in
  let* markdown = required_string params "markdown" in
  let* attachment_path = optional_string params "attachmentPath" in
  Ok (thread_id, markdown, attachment_path)

let markdown_too_large_error _actual_chars =
  Printf.sprintf "Input exceeds the maximum length of %d characters."
    max_user_input_text_chars
