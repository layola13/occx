(* Completeness deepening round 20 (appserver line): field-level
   executable wire serialization for the payload types exercised by
   the serialize_*/deserialize_* tests in
   app-server-protocol/src/protocol/common.rs (openai/codex 52baeae),
   whose census verdicts were blocked on "field-level serde payload
   lives in v2/v1 types" in earlier rounds.  Each serializer below
   mirrors the upstream serde attributes for its type: camelCase
   renames, internally-tagged [type] discriminators, flattened
   elicitation requests, [skip_serializing_if] omissions (false
   booleans, absent double-option prompt, absent Option params on
   the envelope) versus explicit nulls (plain Option fields), and
   the legacy-deserialization defaults (missing threadUsage,
   missing usesCodexManagedCredentials, missing capability flags,
   ignored legacy codexResponseHandoffPrefix).  Live backends stay
   pending per COVERAGE.md.  ococ overlap registered only. *)

module J = Codex_json

let transcribed_modules =
  [ ("app-server-protocol/src/protocol/common.rs", 4864) ]

(* ---------- field helpers (serde attribute shapes) ---------- *)

let req name value = [ (name, value) ]

(* Plain Option field: always present, null when None. *)
let opt_null name = function
  | None -> [ (name, J.Null) ]
  | Some value -> [ (name, value) ]

let opt_string_null name value = opt_null name (Option.map J.str value)
let opt_bool_null name value = opt_null name (Option.map J.bool value)
let opt_int_null name value = opt_null name (Option.map J.int value)

(* skip_serializing_if = "Option::is_none" *)
let opt_skip name = function None -> [] | Some value -> [ (name, value) ]

(* skip_serializing_if = "is_false" / default-false booleans *)
let bool_skip_false name value = if value then [ (name, J.bool true) ] else []

let strings values = J.Array (List.map J.str values)

(* ---------- envelopes ---------- *)

type request_id = Integer of int | String_id of string

let request_id_json = function
  | Integer n -> J.int n
  | String_id s -> J.str s

(* ClientRequest / ServerRequest: params omitted entirely when the
   variant carries Option params = None; Some params (even an empty
   object) is always emitted. *)
let request_envelope ~method_ ~id ~params =
  J.obj
    (req "method" (J.str method_)
    @ req "id" (request_id_json id)
    @ opt_skip "params" params)

let response_envelope ~method_ ~id ~response =
  J.obj
    (req "method" (J.str method_)
    @ req "id" (request_id_json id)
    @ req "response" response)

let notification_envelope ~method_ ~params =
  J.obj (req "method" (J.str method_) @ req "params" params)

(* ---------- v1 initialize / conversation summary ---------- *)

type client_info = { name : string; title : string option; version : string }

let client_info_json info =
  J.obj
    (req "name" (J.str info.name)
    @ opt_string_null "title" info.title
    @ req "version" (J.str info.version))

type initialize_capabilities = {
  required_human_approval : bool;
  explicit_gateway_oauth : bool;
  experimental_api : bool;
  request_attestation : bool;
  mcp_server_openai_form_elicitation : bool;
  opt_out_notification_methods : string list option;
  extensions : (string * J.t) list option;
}

let initialize_capabilities_default =
  {
    required_human_approval = false;
    explicit_gateway_oauth = false;
    experimental_api = false;
    request_attestation = false;
    mcp_server_openai_form_elicitation = false;
    opt_out_notification_methods = None;
    extensions = None;
  }

(* False capability flags are skipped on the wire; absent optional
   collections are skipped too. *)
let initialize_capabilities_json caps =
  J.obj
    (bool_skip_false "requiredHumanApproval" caps.required_human_approval
    @ bool_skip_false "explicitGatewayOauth" caps.explicit_gateway_oauth
    @ bool_skip_false "experimentalApi" caps.experimental_api
    @ bool_skip_false "requestAttestation" caps.request_attestation
    @ bool_skip_false "mcpServerOpenaiFormElicitation"
        caps.mcp_server_openai_form_elicitation
    @ opt_skip "optOutNotificationMethods"
        (Option.map strings caps.opt_out_notification_methods)
    @ opt_skip "extensions" (Option.map J.obj caps.extensions))

let bool_field_default json name =
  match J.find name json with Some (J.Bool b) -> b | _ -> false

let initialize_capabilities_of_json json =
  {
    required_human_approval = bool_field_default json "requiredHumanApproval";
    explicit_gateway_oauth = bool_field_default json "explicitGatewayOauth";
    experimental_api = bool_field_default json "experimentalApi";
    request_attestation = bool_field_default json "requestAttestation";
    mcp_server_openai_form_elicitation =
      bool_field_default json "mcpServerOpenaiFormElicitation";
    opt_out_notification_methods =
      (match J.find "optOutNotificationMethods" json with
      | Some (J.Array items) ->
          Some (List.filter_map J.as_string items)
      | _ -> None);
    extensions =
      (match J.find "extensions" json with
      | Some (J.Object fields) -> Some fields
      | _ -> None);
  }

type initialize_params = {
  client_info : client_info;
  capabilities : initialize_capabilities option;
}

let initialize_params_json params =
  J.obj
    (req "clientInfo" (client_info_json params.client_info)
    @ opt_skip "capabilities"
        (Option.map initialize_capabilities_json params.capabilities))

let initialize_request ~id params =
  request_envelope ~method_:"initialize" ~id
    ~params:(Some (initialize_params_json params))

(* GetConversationSummaryParams is untagged: ThreadId variant emits
   only conversationId. *)
let get_conversation_summary_request ~id ~conversation_id =
  request_envelope ~method_:"getConversationSummary" ~id
    ~params:(Some (J.obj (req "conversationId" (J.str conversation_id))))

(* ---------- server requests: auth refresh, attestation, elicitation ---------- *)

let chatgpt_auth_tokens_refresh_request ~id ~reason ~previous_account_id =
  request_envelope ~method_:"account/chatgptAuthTokens/refresh" ~id
    ~params:
      (Some
         (J.obj
            (req "reason" (J.str reason)
            @ opt_string_null "previousAccountId" previous_account_id)))

let attestation_generate_request ~id =
  request_envelope ~method_:"attestation/generate" ~id ~params:(Some (J.obj []))

type elicitation_request =
  | Elicitation_form of {
      meta : J.t option;
      message : string;
      requested_schema : J.t;
    }
  | Elicitation_url of {
      meta : J.t option;
      message : string;
      url : string;
      elicitation_id : string;
    }

(* The request enum is flattened into the params object with a
   [mode] discriminator; _meta is present (null when absent). *)
let elicitation_request_fields = function
  | Elicitation_form { meta; message; requested_schema } ->
      req "mode" (J.str "form")
      @ opt_null "_meta" meta
      @ req "message" (J.str message)
      @ req "requestedSchema" requested_schema
  | Elicitation_url { meta; message; url; elicitation_id } ->
      req "mode" (J.str "url")
      @ opt_null "_meta" meta
      @ req "message" (J.str message)
      @ req "url" (J.str url)
      @ req "elicitationId" (J.str elicitation_id)

type elicitation_params = {
  thread_id : string;
  turn_id : string option;
  server_name : string;
  environment_id : string option;
  request : elicitation_request;
}

let mcp_server_elicitation_request ~id params =
  request_envelope ~method_:"mcpServer/elicitation/request" ~id
    ~params:
      (Some
         (J.obj
            (req "threadId" (J.str params.thread_id)
            @ opt_string_null "turnId" params.turn_id
            @ req "serverName" (J.str params.server_name)
            @ opt_string_null "environmentId" params.environment_id
            @ elicitation_request_fields params.request)))

(* ---------- account reads (Option params envelope) ---------- *)

let account_rate_limits_request ~id =
  request_envelope ~method_:"account/rateLimits/read" ~id ~params:None

let account_token_usage_request ~id ~thread_id =
  request_envelope ~method_:"account/usage/read" ~id
    ~params:
      (Option.map
         (fun thread_id ->
           J.obj (req "threadId" (J.str thread_id)))
         thread_id)

let workspace_messages_request ~id =
  request_envelope ~method_:"account/workspaceMessages/read" ~id ~params:None

let config_requirements_read_request ~id =
  request_envelope ~method_:"configRequirements/read" ~id ~params:None

let account_logout_request ~id =
  request_envelope ~method_:"account/logout" ~id ~params:None

(* GetAccountParams.refresh_token defaults false and is skipped. *)
let get_account_request ~id ~refresh_token =
  request_envelope ~method_:"account/read" ~id
    ~params:(Some (J.obj (bool_skip_false "refreshToken" refresh_token)))

(* Legacy token-usage response: threadUsage absent on decode becomes
   None and re-serializes as explicit null. *)
type token_usage_summary = {
  lifetime_tokens : int option;
  peak_daily_tokens : int option;
  longest_running_turn_sec : int option;
  current_streak_days : int option;
  longest_streak_days : int option;
}

type token_usage_response = {
  summary : token_usage_summary;
  daily_usage_buckets : J.t option;
  thread_usage : J.t option;
}

let opt_int_field json name =
  match J.find name json with Some value -> J.as_int value | None -> None

let token_usage_response_of_json json =
  let summary_json =
    match J.find "summary" json with Some value -> value | None -> J.obj []
  in
  {
    summary =
      {
        lifetime_tokens = opt_int_field summary_json "lifetimeTokens";
        peak_daily_tokens = opt_int_field summary_json "peakDailyTokens";
        longest_running_turn_sec =
          opt_int_field summary_json "longestRunningTurnSec";
        current_streak_days = opt_int_field summary_json "currentStreakDays";
        longest_streak_days = opt_int_field summary_json "longestStreakDays";
      };
    daily_usage_buckets =
      (match J.find "dailyUsageBuckets" json with
      | Some J.Null | None -> None
      | Some value -> Some value);
    thread_usage =
      (match J.find "threadUsage" json with
      | Some J.Null | None -> None
      | Some value -> Some value);
  }

let token_usage_response_json response =
  J.obj
    (req "summary"
       (J.obj
          (opt_int_null "lifetimeTokens" response.summary.lifetime_tokens
          @ opt_int_null "peakDailyTokens" response.summary.peak_daily_tokens
          @ opt_int_null "longestRunningTurnSec"
              response.summary.longest_running_turn_sec
          @ opt_int_null "currentStreakDays"
              response.summary.current_streak_days
          @ opt_int_null "longestStreakDays"
              response.summary.longest_streak_days))
    @ opt_null "dailyUsageBuckets" response.daily_usage_buckets
    @ opt_null "threadUsage" response.thread_usage)

(* ---------- account login / account ---------- *)

type login_account_params =
  | Login_api_key of { api_key : string }
  | Login_amazon_bedrock of {
      api_key : string;
      region : string;
      provider_id : string option;
    }
  | Login_amazon_bedrock_access_keys of {
      access_key_id : string;
      secret_access_key : string;
      session_token : string option;
      region : string;
      provider_id : string option;
    }
  | Login_chatgpt of {
      app_brand : string option;
      codex_streamlined_login : bool;
      use_hosted_login_success_page : bool;
    }
  | Login_chatgpt_device_code
  | Login_chatgpt_auth_tokens of {
      access_token : string;
      chatgpt_account_id : string;
      chatgpt_plan_type : string option;
    }

let login_account_params_json = function
  | Login_api_key { api_key } ->
      J.obj (req "type" (J.str "apiKey") @ req "apiKey" (J.str api_key))
  | Login_amazon_bedrock { api_key; region; provider_id } ->
      J.obj
        (req "type" (J.str "amazonBedrock")
        @ req "apiKey" (J.str api_key)
        @ req "region" (J.str region)
        @ opt_string_null "providerId" provider_id)
  | Login_amazon_bedrock_access_keys
      { access_key_id; secret_access_key; session_token; region; provider_id }
    ->
      J.obj
        (req "type" (J.str "amazonBedrockAccessKeys")
        @ req "accessKeyId" (J.str access_key_id)
        @ req "secretAccessKey" (J.str secret_access_key)
        @ opt_string_null "sessionToken" session_token
        @ req "region" (J.str region)
        @ opt_string_null "providerId" provider_id)
  | Login_chatgpt
      { app_brand; codex_streamlined_login; use_hosted_login_success_page } ->
      J.obj
        (req "type" (J.str "chatgpt")
        @ opt_string_null "appBrand" app_brand
        @ bool_skip_false "codexStreamlinedLogin" codex_streamlined_login
        @ bool_skip_false "useHostedLoginSuccessPage"
            use_hosted_login_success_page)
  | Login_chatgpt_device_code ->
      J.obj (req "type" (J.str "chatgptDeviceCode"))
  | Login_chatgpt_auth_tokens
      { access_token; chatgpt_account_id; chatgpt_plan_type } ->
      J.obj
        (req "type" (J.str "chatgptAuthTokens")
        @ req "accessToken" (J.str access_token)
        @ req "chatgptAccountId" (J.str chatgpt_account_id)
        @ opt_string_null "chatgptPlanType" chatgpt_plan_type)

let login_account_request ~id params =
  request_envelope ~method_:"account/login/start" ~id
    ~params:(Some (login_account_params_json params))

let login_account_response_json = function
  | `Amazon_bedrock -> J.obj (req "type" (J.str "amazonBedrock"))
  | `Api_key -> J.obj (req "type" (J.str "apiKey"))

type account =
  | Account_api_key
  | Account_chatgpt of {
      email : string option;
      plan_type : string;
      workspace_name : string option;
    }
  | Account_amazon_bedrock of { uses_codex_managed_credentials : bool }

let account_json = function
  | Account_api_key -> J.obj (req "type" (J.str "apiKey"))
  | Account_chatgpt { email; plan_type; workspace_name } ->
      J.obj
        (req "type" (J.str "chatgpt")
        @ opt_string_null "email" email
        @ req "planType" (J.str plan_type)
        @ opt_string_null "workspaceName" workspace_name)
  | Account_amazon_bedrock { uses_codex_managed_credentials } ->
      J.obj
        (req "type" (J.str "amazonBedrock")
        @ req "usesCodexManagedCredentials"
            (J.bool uses_codex_managed_credentials))

(* Legacy payloads omit usesCodexManagedCredentials; default false. *)
let account_of_json json =
  match J.string_field "type" json with
  | Some "apiKey" -> Some Account_api_key
  | Some "chatgpt" ->
      Some
        (Account_chatgpt
           {
             email = J.string_field "email" json;
             plan_type =
               Option.value (J.string_field "planType" json) ~default:"";
             workspace_name = J.string_field "workspaceName" json;
           })
  | Some "amazonBedrock" ->
      Some
        (Account_amazon_bedrock
           {
             uses_codex_managed_credentials =
               bool_field_default json "usesCodexManagedCredentials";
           })
  | _ -> None

(* ---------- catalog list/read params ---------- *)

type model_list_params = {
  limit : int option;
  cursor : string option;
  include_hidden : bool option;
  model_provider : string option;
}

let model_list_params_default =
  { limit = None; cursor = None; include_hidden = None; model_provider = None }

let model_list_request ~id params =
  request_envelope ~method_:"model/list" ~id
    ~params:
      (Some
         (J.obj
            (opt_int_null "limit" params.limit
            @ opt_string_null "cursor" params.cursor
            @ opt_bool_null "includeHidden" params.include_hidden
            @ opt_string_null "modelProvider" params.model_provider)))

let model_provider_capabilities_read_request ~id =
  request_envelope ~method_:"modelProvider/capabilities/read" ~id
    ~params:(Some (J.obj []))

let collaboration_mode_list_request ~id =
  request_envelope ~method_:"collaborationMode/list" ~id
    ~params:(Some (J.obj []))

type apps_list_params = {
  cursor : string option;
  limit : int option;
  thread_id : string option;
}

let apps_list_params_default = { cursor = None; limit = None; thread_id = None }

let apps_list_request ~id params =
  request_envelope ~method_:"app/list" ~id
    ~params:
      (Some
         (J.obj
            (opt_string_null "cursor" params.cursor
            @ opt_int_null "limit" params.limit
            @ opt_string_null "threadId" params.thread_id)))

(* force_refresh defaults false and is skipped. *)
let apps_installed_request ~id ~thread_id ~force_refresh =
  request_envelope ~method_:"app/installed" ~id
    ~params:
      (Some
         (J.obj
            (opt_string_null "threadId" thread_id
            @ bool_skip_false "forceRefresh" force_refresh)))

type installed_app = {
  id : string;
  runtime_name : string option;
  enabled : bool;
  callable : bool;
}

let apps_installed_response_json apps =
  J.obj
    (req "apps"
       (J.Array
          (List.map
             (fun app ->
               J.obj
                 (req "id" (J.str app.id)
                 @ opt_string_null "runtimeName" app.runtime_name
                 @ req "enabled" (J.bool app.enabled)
                 @ req "callable" (J.bool app.callable)))
             apps)))

let apps_read_request ~id ~app_ids ~thread_id ~include_tools =
  request_envelope ~method_:"app/read" ~id
    ~params:
      (Some
         (J.obj
            (req "appIds" (strings app_ids)
            @ opt_string_null "threadId" thread_id
            @ req "includeTools" (J.bool include_tools))))

(* ---------- environment/add (debug redaction) ---------- *)

type environment_add_params = {
  environment_id : string;
  exec_server_url : string;
  connect_timeout_ms : int option;
  auth_bearer_token : string option;
  websocket_request_id : string option;
  skills : J.t option;
}

let environment_add_request ~id params =
  request_envelope ~method_:"environment/add" ~id
    ~params:
      (Some
         (J.obj
            (req "environmentId" (J.str params.environment_id)
            @ req "execServerUrl" (J.str params.exec_server_url)
            @ opt_int_null "connectTimeoutMs" params.connect_timeout_ms
            @ opt_string_null "authBearerToken" params.auth_bearer_token
            @ opt_string_null "websocketRequestId"
                params.websocket_request_id
            @ opt_null "skills" params.skills)))

(* The bearer token never appears in Debug output. *)
let environment_add_debug params =
  Printf.sprintf
    "EnvironmentAddParams { environment_id: %S, exec_server_url: %S, \
     auth_bearer_token: %s }"
    params.environment_id params.exec_server_url
    (match params.auth_bearer_token with None -> "None" | Some _ -> "Some(<redacted>)")

(* ---------- fs params ---------- *)

let fs_get_metadata_request ~id ~path =
  request_envelope ~method_:"fs/getMetadata" ~id
    ~params:(Some (J.obj (req "path" (J.str path))))

let fs_watch_request ~id ~watch_id ~path =
  request_envelope ~method_:"fs/watch" ~id
    ~params:
      (Some
         (J.obj
            (req "watchId" (J.str watch_id) @ req "path" (J.str path))))

(* ---------- experimental feature list ---------- *)

type experimental_feature_list_params = {
  cursor : string option;
  limit : int option;
  thread_id : string option;
  names : string list option;
  compact : bool option;
}

let experimental_feature_list_params_default =
  { cursor = None; limit = None; thread_id = None; names = None; compact = None }

let experimental_feature_list_request ~id params =
  request_envelope ~method_:"experimentalFeature/list" ~id
    ~params:
      (Some
         (J.obj
            (opt_string_null "cursor" params.cursor
            @ opt_int_null "limit" params.limit
            @ opt_string_null "threadId" params.thread_id
            @ opt_null "names" (Option.map strings params.names)
            @ opt_bool_null "compact" params.compact)))

(* Missing fields decode to None, so {"compact": null} round-trips
   to the default params. *)
let experimental_feature_list_params_of_json json =
  {
    cursor = J.string_field "cursor" json;
    limit = opt_int_field json "limit";
    thread_id = J.string_field "threadId" json;
    names =
      (match J.find "names" json with
      | Some (J.Array items) -> Some (List.filter_map J.as_string items)
      | _ -> None);
    compact = J.bool_field "compact" json;
  }

(* ---------- background terminals ---------- *)

let thread_background_terminals_clean_request ~id ~thread_id =
  request_envelope ~method_:"thread/backgroundTerminals/clean" ~id
    ~params:(Some (J.obj (req "threadId" (J.str thread_id))))

let thread_background_terminals_list_request ~id ~thread_id ~cursor ~limit =
  request_envelope ~method_:"thread/backgroundTerminals/list" ~id
    ~params:
      (Some
         (J.obj
            (req "threadId" (J.str thread_id)
            @ opt_string_null "cursor" cursor
            @ opt_int_null "limit" limit)))

let thread_background_terminals_terminate_request ~id ~thread_id ~process_id =
  request_envelope ~method_:"thread/backgroundTerminals/terminate" ~id
    ~params:
      (Some
         (J.obj
            (req "threadId" (J.str thread_id)
            @ req "processId" (J.str process_id))))

(* ---------- realtime start / append speech ---------- *)

type realtime_initial_item = { role : string; text : string }

type thread_realtime_start_params = {
  thread_id : string;
  client_managed_handoffs : bool option;
  delegation_ack_filler : bool option;
  flush_transcript_tail_on_session_end : bool option;
  codex_responses_as_items : bool option;
  codex_response_item_prefix : string option;
  codex_response_handoff_mode : string option;
  backend_reasoning_status : bool;
  codex_response_handoff_channel_prefixes :
    (string * string list) list option;
  model : string option;
  output_modality : string;
  include_startup_context : bool option;
  initial_items : realtime_initial_item list option;
  realtime_start_instructions : string option;
  realtime_end_instructions : string option;
  (* Double option: None = field omitted (server default prompt),
     Some None = explicit null (no prompt), Some (Some s) = prompt. *)
  prompt : string option option;
  realtime_session_id : string option;
  voice_session_id : string option;
  transport : J.t option;
  version : string option;
}

let thread_realtime_start_params_default thread_id =
  {
    thread_id;
    client_managed_handoffs = None;
    delegation_ack_filler = None;
    flush_transcript_tail_on_session_end = None;
    codex_responses_as_items = None;
    codex_response_item_prefix = None;
    codex_response_handoff_mode = None;
    backend_reasoning_status = false;
    codex_response_handoff_channel_prefixes = None;
    model = None;
    output_modality = "audio";
    include_startup_context = None;
    initial_items = None;
    realtime_start_instructions = None;
    realtime_end_instructions = None;
    prompt = None;
    realtime_session_id = None;
    voice_session_id = None;
    transport = None;
    version = None;
  }

let thread_realtime_start_params_json params =
  J.obj
    (req "threadId" (J.str params.thread_id)
    @ opt_bool_null "clientManagedHandoffs" params.client_managed_handoffs
    @ opt_bool_null "delegationAckFiller" params.delegation_ack_filler
    @ opt_bool_null "flushTranscriptTailOnSessionEnd"
        params.flush_transcript_tail_on_session_end
    @ opt_bool_null "codexResponsesAsItems" params.codex_responses_as_items
    @ opt_string_null "codexResponseItemPrefix"
        params.codex_response_item_prefix
    @ opt_string_null "codexResponseHandoffMode"
        params.codex_response_handoff_mode
    @ bool_skip_false "backendReasoningStatus" params.backend_reasoning_status
    @ opt_null "codexResponseHandoffChannelPrefixes"
        (Option.map
           (fun prefixes ->
             J.obj
               (List.map
                  (fun (channel, values) -> (channel, strings values))
                  prefixes))
           params.codex_response_handoff_channel_prefixes)
    @ opt_string_null "model" params.model
    @ req "outputModality" (J.str params.output_modality)
    @ opt_bool_null "includeStartupContext" params.include_startup_context
    @ opt_null "initialItems"
        (Option.map
           (fun items ->
             J.Array
               (List.map
                  (fun item ->
                    J.obj
                      (req "role" (J.str item.role)
                      @ req "text" (J.str item.text)))
                  items))
           params.initial_items)
    @ opt_string_null "realtimeStartInstructions"
        params.realtime_start_instructions
    @ opt_string_null "realtimeEndInstructions"
        params.realtime_end_instructions
    @ (match params.prompt with
      | None -> []
      | Some prompt -> opt_string_null "prompt" prompt)
    @ opt_string_null "realtimeSessionId" params.realtime_session_id
    @ opt_string_null "voiceSessionId" params.voice_session_id
    @ opt_null "transport" params.transport
    @ opt_string_null "version" params.version)

let thread_realtime_start_request ~id params =
  request_envelope ~method_:"thread/realtime/start" ~id
    ~params:(Some (thread_realtime_start_params_json params))

(* Decode keeps the prompt tri-state and ignores the legacy
   codexResponseHandoffPrefix field retained for old clients. *)
let thread_realtime_start_prompt_of_json json =
  match J.find "prompt" json with
  | None -> None
  | Some J.Null -> Some None
  | Some (J.String s) -> Some (Some s)
  | Some _ -> None

let thread_realtime_append_speech_request ~id ~thread_id ~text =
  request_envelope ~method_:"thread/realtime/appendSpeech" ~id
    ~params:
      (Some
         (J.obj
            (req "threadId" (J.str thread_id) @ req "text" (J.str text))))

(* ---------- notifications ---------- *)

let thread_status_json status = J.obj (req "type" (J.str status))

let thread_status_changed_notification ~thread_id ~status =
  notification_envelope ~method_:"thread/status/changed"
    ~params:
      (J.obj
         (req "threadId" (J.str thread_id)
         @ req "status" (thread_status_json status)))

let model_safety_buffering_updated_notification ~thread_id ~turn_id ~model
    ~use_cases ~reasons ~show_buffering_ui ~faster_model =
  notification_envelope ~method_:"model/safetyBuffering/updated"
    ~params:
      (J.obj
         (req "threadId" (J.str thread_id)
         @ req "turnId" (J.str turn_id)
         @ req "model" (J.str model)
         @ req "useCases" (strings use_cases)
         @ req "reasons" (strings reasons)
         @ req "showBufferingUi" (J.bool show_buffering_ui)
         @ opt_string_null "fasterModel" faster_model))

type realtime_audio_chunk = {
  data : string;
  sample_rate : int;
  num_channels : int;
  samples_per_channel : int option;
  item_id : string option;
}

let thread_realtime_output_audio_delta_notification ~thread_id ~audio =
  notification_envelope ~method_:"thread/realtime/outputAudio/delta"
    ~params:
      (J.obj
         (req "threadId" (J.str thread_id)
         @ req "audio"
             (J.obj
                (req "data" (J.str audio.data)
                @ req "sampleRate" (J.int audio.sample_rate)
                @ req "numChannels" (J.int audio.num_channels)
                @ opt_int_null "samplesPerChannel" audio.samples_per_channel
                @ opt_string_null "itemId" audio.item_id))))

(* ---------- thread/start client response ---------- *)

type thread_wire = {
  id : string;
  environments : J.t option;
  extra : J.t option;
  session_id : string;
  forked_from_id : string option;
  attached_to_thread_id : string option;
  parent_thread_id : string option;
  preview : string;
  ephemeral : bool;
  section : J.t option;
  section_entered_at : int option;
  project_id : string option;
  history_mode : string;
  model_provider : string;
  model : string option;
  reasoning_effort : string option;
  created_at : int;
  updated_at : int;
  recency_at : int option;
  status : string;
  path : string option;
  cwd : string;
  cli_version : string;
  originator : string option;
  source : string;
  can_accept_direct_input : bool option;
  thread_source : string option;
  agent_nickname : string option;
  agent_role : string option;
  git_info : J.t option;
  name : string option;
  daybreak_enabled : bool option;
  daybreak_program_propagation_enrolled : bool option;
  turns : J.t list;
}

let thread_wire_json thread =
  J.obj
    (req "id" (J.str thread.id)
    @ opt_null "environments" thread.environments
    @ opt_null "extra" thread.extra
    @ req "sessionId" (J.str thread.session_id)
    @ opt_string_null "forkedFromId" thread.forked_from_id
    @ opt_string_null "attachedToThreadId" thread.attached_to_thread_id
    @ opt_string_null "parentThreadId" thread.parent_thread_id
    @ req "preview" (J.str thread.preview)
    @ req "ephemeral" (J.bool thread.ephemeral)
    @ opt_null "section" thread.section
    @ opt_int_null "sectionEnteredAt" thread.section_entered_at
    @ opt_string_null "projectId" thread.project_id
    @ req "historyMode" (J.str thread.history_mode)
    @ req "modelProvider" (J.str thread.model_provider)
    @ opt_string_null "model" thread.model
    @ opt_string_null "reasoningEffort" thread.reasoning_effort
    @ req "createdAt" (J.int thread.created_at)
    @ req "updatedAt" (J.int thread.updated_at)
    @ opt_int_null "recencyAt" thread.recency_at
    @ req "status" (thread_status_json thread.status)
    @ opt_string_null "path" thread.path
    @ req "cwd" (J.str thread.cwd)
    @ req "cliVersion" (J.str thread.cli_version)
    @ opt_string_null "originator" thread.originator
    @ req "source" (J.str thread.source)
    @ opt_bool_null "canAcceptDirectInput" thread.can_accept_direct_input
    @ opt_string_null "threadSource" thread.thread_source
    @ opt_string_null "agentNickname" thread.agent_nickname
    @ opt_string_null "agentRole" thread.agent_role
    @ opt_null "gitInfo" thread.git_info
    @ opt_string_null "name" thread.name
    @ opt_bool_null "daybreakEnabled" thread.daybreak_enabled
    @ opt_bool_null "daybreakProgramPropagationEnrolled"
        thread.daybreak_program_propagation_enrolled
    @ req "turns" (J.Array thread.turns))

type thread_start_response = {
  isolated_dynamic_tools : bool;
  disabled_plugin_ids : string list;
  thread : thread_wire;
  model : string;
  model_provider : string;
  service_tier : string option;
  cwd : string;
  runtime_workspace_roots : string list;
  instruction_sources : string list;
  approval_policy : string;
  approvals_reviewer : string;
  sandbox_type : string;
  active_permission_profile : J.t option;
  reasoning_effort : string option;
  multi_agent_mode : string;
}

(* isolatedDynamicTools defaults false and is skipped. *)
let thread_start_response_json response =
  J.obj
    (bool_skip_false "isolatedDynamicTools" response.isolated_dynamic_tools
    @ req "thread" (thread_wire_json response.thread)
    @ req "model" (J.str response.model)
    @ req "modelProvider" (J.str response.model_provider)
    @ opt_string_null "serviceTier" response.service_tier
    @ req "disabledPluginIds" (strings response.disabled_plugin_ids)
    @ req "cwd" (J.str response.cwd)
    @ req "runtimeWorkspaceRoots" (strings response.runtime_workspace_roots)
    @ req "instructionSources" (strings response.instruction_sources)
    @ req "approvalPolicy" (J.str response.approval_policy)
    @ req "approvalsReviewer" (J.str response.approvals_reviewer)
    @ req "sandbox" (J.obj (req "type" (J.str response.sandbox_type)))
    @ opt_null "activePermissionProfile" response.active_permission_profile
    @ opt_string_null "reasoningEffort" response.reasoning_effort
    @ req "multiAgentMode" (J.str response.multi_agent_mode))

let thread_start_client_response ~id response =
  response_envelope ~method_:"thread/start" ~id
    ~response:(thread_start_response_json response)
