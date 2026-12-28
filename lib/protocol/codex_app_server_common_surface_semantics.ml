(* Shallow-pin deepening round 13 (2026-12-24), protocol line:
   executable semantic 1:1 pins for the 63 Registered_semantics
   cases of app-server-protocol protocol/common.rs tests.
   Each check is named by its upstream test fn and transcribes
   that test's assertion semantics against
   Codex_app_server_common_envelope_codecs (the
   client/server request, response and notification envelope
   definitions, serialization-scope and experimental-reason
   macro arms, and the v1/v2 payload serde shapes they carry).
   Modelled deltas pinned at their observable surface, as in
   prior rounds: typed params/responses are fed as the camelCase
   wire JSON upstream serde produces (including fields serde
   skips when false/None, which normalization must drop, and
   defaults it fills), envelopes compared through canonical JSON
   equality (object field order is not observable in
   serde_json::Value), absolute-path fixtures as the "/tmp/..."
   paths they construct on this platform, and serde error
   distinctness pinned where upstream only asserts the two decode
   paths agree.
   ococ overlap registered only: ococ has no codex app-server
   common envelope surface; nothing reused. *)

module J = Codex_json
module C = Codex_app_server_common_envelope_codecs

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let rec canonical = function
  | J.Object fields ->
      J.Object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (key, value) -> (key, canonical value)) fields))
  | J.Array values -> J.Array (List.map canonical values)
  | other -> other

let json_eq a b = canonical a = canonical b
let all cases = List.for_all (fun ok -> ok) cases

(* Client request built from typed params wire JSON (Some) or an
   omitted params slot (None), rendered and compared. *)
let client_eq variant id params expected =
  match C.make_client_request variant (C.Integer_id id) params with
  | Ok request -> json_eq (C.client_request_to_json request) (parse expected)
  | Error _ -> false

let client_params_eq variant id params expected =
  client_eq variant id (Some (parse params)) expected

let scope_eq variant params expected =
  match C.make_client_request variant (C.Integer_id 1) (Some (parse params)) with
  | Ok request -> C.client_request_serialization_scope request = expected
  | Error _ -> false

let scope_none variant params = scope_eq variant params None

let server_eq variant id params expected =
  match
    ( C.make_server_request variant (C.Integer_id id) (Some (parse params)),
      C.make_server_request_payload variant (Some (parse params)) )
  with
  | Ok request, Ok payload ->
      json_eq (C.server_request_to_json request) (parse expected)
      && C.server_request_id request = C.Integer_id id
      && C.server_request_payload_request_with_id payload (C.Integer_id id)
         = request
  | _ -> false

let notification_eq variant params expected =
  match C.make_server_notification variant (parse params) with
  | Ok notification ->
      json_eq (C.server_notification_to_json notification) (parse expected)
  | Error _ -> false

let notification_reason variant params expected =
  match C.make_server_notification variant (parse params) with
  | Ok notification ->
      C.server_notification_experimental_reason notification = expected
  | Error _ -> false

let client_reason variant params expected =
  match C.make_client_request variant (C.Integer_id 1) (Some (parse params)) with
  | Ok request -> C.client_request_experimental_reason request = expected
  | Error _ -> false

let checks =
  [ ( "jsonrpc_request_conversion_preserves_serde_enum_decoding",
      let jr id method_ params trace =
        { C.jr_id = C.Integer_id id;
          C.jr_method = method_;
          C.jr_params = Option.map parse params;
          C.jr_trace = Option.map parse trace }
      in
      let requests =
        [ jr 1 "thread/archive" (Some {|{"threadId":"thread-1"}|})
            (Some
               {|{"traceparent":"traceparent","tracestate":"tracestate"}|});
          jr 2 "thread/archive" None None;
          jr 3 "thread/archive" (Some "null") None;
          jr 4 "memory/reset" None None;
          jr 5 "memory/reset" (Some "null") None;
          jr 6 "memory/reset" (Some "{}") None;
          jr 7 "getConversationSummary"
            (Some
               {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8"}|})
            None;
          jr 8 "unknown/method" (Some "{}") None ]
      in
      let agree =
        List.for_all
          (fun request ->
            C.client_request_try_from_jsonrpc request
            = C.client_request_decode_through_json request)
          requests
      in
      (* Required params: omitted vs explicit null are distinct
         errors; optional unit params: omitted and null both
         decode, an empty object does not; unknown method fails;
         trace is dropped from the decoded request. *)
      let outcome index =
        C.client_request_try_from_jsonrpc (List.nth requests index)
      in
      let is_error = function Error _ -> true | Ok _ -> false in
      agree
      && (match outcome 0 with
         | Ok request ->
             json_eq (C.client_request_to_json request)
               (parse
                  {|{"method":"thread/archive","id":1,"params":{"threadId":"thread-1"}}|})
         | Error _ -> false)
      && is_error (outcome 1) && is_error (outcome 2)
      && outcome 1 <> outcome 2
      && (match (outcome 3, outcome 4) with
         | Ok a, Ok b ->
             C.client_request_to_json a
             = parse {|{"method":"memory/reset","id":4}|}
             && C.client_request_to_json b
                = parse {|{"method":"memory/reset","id":5}|}
         | _ -> false)
      && is_error (outcome 5)
      && (match outcome 6 with Ok _ -> true | Error _ -> false)
      && is_error (outcome 7) );
    ( "thread_section_move_round_trips_and_serializes_by_thread",
      json_eq (C.thread_sort_key_to_json "SectionPosition")
        (parse {|"section_position"|})
      && client_params_eq "ThreadSectionMove" 1
           {|{"threadId":"thread-1","sectionId":"01984de2-8f74-7c91-a3b2-5c5e937cf318","beforeThreadId":"thread-2"}|}
           {|{"method":"thread/section/move","id":1,"params":{"threadId":"thread-1","sectionId":"01984de2-8f74-7c91-a3b2-5c5e937cf318","beforeThreadId":"thread-2"}}|}
      && scope_eq "ThreadSectionMove"
           {|{"threadId":"thread-1","sectionId":"01984de2-8f74-7c91-a3b2-5c5e937cf318","beforeThreadId":"thread-2"}|}
           (Some (C.Thread "thread-1"))
      && (match
            C.client_request_try_from_jsonrpc
              { C.jr_id = C.Integer_id 1;
                C.jr_method = "thread/section/move";
                C.jr_params =
                  Some
                    (parse
                       {|{"threadId":"thread-1","sectionId":"01984de2-8f74-7c91-a3b2-5c5e937cf318"}|});
                C.jr_trace = None }
          with
         | Ok request ->
             json_eq (C.client_request_to_json request)
               (parse
                  {|{"method":"thread/section/move","id":1,"params":{"threadId":"thread-1","sectionId":"01984de2-8f74-7c91-a3b2-5c5e937cf318","beforeThreadId":null}}|})
         | Error _ -> false)
      && (match
            C.client_request_try_from_jsonrpc
              { C.jr_id = C.Integer_id 1;
                C.jr_method = "thread/section/move";
                C.jr_params =
                  Some (parse {|{"threadId":"thread-1","sectionId":null}|});
                C.jr_trace = None }
          with
         | Ok request ->
             json_eq (C.client_request_to_json request)
               (parse
                  {|{"method":"thread/section/move","id":1,"params":{"threadId":"thread-1","sectionId":null,"beforeThreadId":null}}|})
         | Error _ -> false)
      (* sectionId presence is required (deserialize_with
         Option::deserialize): omitting it is an error. *)
      && (match
            C.client_request_try_from_jsonrpc
              { C.jr_id = C.Integer_id 1;
                C.jr_method = "thread/section/move";
                C.jr_params = Some (parse {|{"threadId":"thread-1"}|});
                C.jr_trace = None }
          with
         | Error _ -> true
         | Ok _ -> false) );
    ( "client_request_serialization_scope_covers_keyed_families",
      all
        [ scope_eq "ThreadResume" {|{"threadId":"thread-1"}|}
            (Some (C.Thread "thread-1"));
          scope_eq "ThreadResume"
            {|{"threadId":"thread-1","path":"/tmp/resume-thread.jsonl"}|}
            (Some (C.Thread "thread-1"));
          scope_eq "ThreadFork"
            {|{"threadId":"thread-1","path":"/tmp/source-thread.jsonl"}|}
            (Some (C.Thread "thread-1"));
          scope_eq "OneOffCommandExec"
            {|{"command":["sleep","10"],"processId":"proc-1"}|}
            (Some (C.Command_exec_process "proc-1"));
          scope_eq "FuzzyFileSearchSessionUpdate"
            {|{"sessionId":"search-1","query":"lib"}|}
            (Some (C.Fuzzy_file_search_session "search-1"));
          scope_eq "FsWatch" {|{"watchId":"watch-1","path":"/tmp/repo"}|}
            (Some (C.Fs_watch "watch-1"));
          scope_eq "PluginInstall"
            {|{"marketplacePath":"/tmp/marketplace","pluginName":"plugin-a"}|}
            (Some (C.Global "config"));
          scope_eq "SkillsList" {|{"cwds":[],"forceReload":false}|}
            (Some (C.Global_shared_read "config"));
          scope_eq "HooksList" {|{}|}
            (Some (C.Global_shared_read "config"));
          scope_eq "SkillsExtraRootsSet" {|{"extraRoots":["/tmp/skills"]}|}
            (Some (C.Global "config"));
          scope_none "PluginList" {|{"forceRefetch":false}|};
          scope_none "PluginRead"
            {|{"marketplacePath":"/tmp/marketplace","pluginName":"plugin-a"}|};
          scope_none "PluginInstalled" {|{}|};
          scope_eq "PluginUninstall" {|{"pluginId":"plugin-a"}|}
            (Some (C.Global "config"));
          scope_eq "McpServerOauthLogin" {|{"name":"server-a"}|}
            (Some (C.Mcp_oauth "server-a"));
          scope_eq "McpResourceRead"
            {|{"threadId":"thread-1","server":"server-a","uri":"file:///tmp/resource"}|}
            (Some (C.Thread "thread-1"));
          scope_eq "ConfigRead" {|{"includeLayers":false}|}
            (Some (C.Global_shared_read "config"));
          (match C.make_client_request "ConfigRequirementsRead"
                   (C.Integer_id 1) None with
           | Ok request ->
               C.client_request_serialization_scope request
               = Some (C.Global_shared_read "config")
           | Error _ -> false);
          scope_eq "GetAccount" {|{"refreshToken":false}|}
            (Some (C.Global "account-auth"));
          scope_eq "ThreadGoalSet"
            {|{"threadId":"goal-thread","objective":"ship it"}|}
            (Some (C.Thread "goal-thread"));
          scope_eq "ThreadApproveGuardianDeniedAction"
            {|{"threadId":"guardian-thread","event":{"type":"guardian"}}|}
            (Some (C.Thread "guardian-thread"));
          scope_eq "MarketplaceRemove" {|{"marketplaceName":"marketplace"}|}
            (Some (C.Global "config"));
          scope_eq "SendAddCreditsNudgeEmail" {|{"creditType":"credits"}|}
            (Some (C.Global "account-auth"));
          scope_eq "EnvironmentAdd"
            {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765"}|}
            (Some (C.Global "environment")) ] );
    ( "client_request_serialization_scope_covers_unkeyed_representatives",
      all
        [ scope_none "Initialize"
            {|{"clientInfo":{"name":"test","title":null,"version":"0.1.0"}}|};
          scope_none "ThreadStart" {|{}|};
          scope_none "OneOffCommandExec" {|{"command":["true"]}|};
          scope_none "FsReadFile" {|{"path":"/tmp/file.txt"}|};
          scope_none "ThreadTurnsList" {|{"threadId":"thread-1"}|};
          scope_none "ThreadItemsList" {|{"threadId":"thread-1"}|};
          scope_none "McpResourceRead"
            {|{"server":"server-a","uri":"file:///tmp/resource"}|};
          scope_eq "RemoteControlPairingStart" {|{}|}
            (Some (C.Global "remote-control-pairing"));
          scope_eq "RemoteControlPairingStatus"
            {|{"pairingCode":"pairing-code"}|}
            (Some (C.Global_shared_read "remote-control-pairing"));
          scope_eq "RemoteControlClientsList" {|{"environmentId":""}|}
            (Some (C.Global_shared_read "remote-control-clients"));
          scope_eq "RemoteControlClientsRevoke"
            {|{"environmentId":"environment-id","clientId":"client-id"}|}
            (Some (C.Global "remote-control-clients")) ] );
    ( "serialize_get_conversation_summary",
      client_params_eq "GetConversationSummary" 42
        {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8"}|}
        {|{"method":"getConversationSummary","id":42,"params":{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8"}}|} );
    ( "serialize_initialize_capabilities",
      client_params_eq "Initialize" 42
        {|{"clientInfo":{"name":"codex_vscode","title":"Codex VS Code Extension","version":"0.1.0"},"capabilities":{"requiredHumanApproval":false,"explicitGatewayOauth":false,"experimentalApi":true,"requestAttestation":true,"mcpServerOpenaiFormElicitation":true,"optOutNotificationMethods":["thread/started","item/agentMessage/delta"],"extensions":{"io.modelcontextprotocol/ui":{"mimeTypes":["text/html;profile=mcp-app"]}}}}|}
        {|{"method":"initialize","id":42,"params":{"clientInfo":{"name":"codex_vscode","title":"Codex VS Code Extension","version":"0.1.0"},"capabilities":{"experimentalApi":true,"requestAttestation":true,"mcpServerOpenaiFormElicitation":true,"optOutNotificationMethods":["thread/started","item/agentMessage/delta"],"extensions":{"io.modelcontextprotocol/ui":{"mimeTypes":["text/html;profile=mcp-app"]}}}}}|} );
    ( "deserialize_initialize_capabilities",
      match
        C.client_request_of_json
          (parse
             {|{"method":"initialize","id":42,"params":{"clientInfo":{"name":"codex_vscode","title":"Codex VS Code Extension","version":"0.1.0"},"capabilities":{"experimentalApi":true,"requestAttestation":true,"mcpServerOpenaiFormElicitation":true,"optOutNotificationMethods":["thread/started","item/agentMessage/delta"],"extensions":{"io.modelcontextprotocol/ui":{"mimeTypes":["text/html;profile=mcp-app"]}}}}}|})
      with
      | Ok request ->
          (* Typed rendering: skipped-false capability flags stay
             absent, the rest round-trips exactly. *)
          json_eq (C.client_request_to_json request)
            (parse
               {|{"method":"initialize","id":42,"params":{"clientInfo":{"name":"codex_vscode","title":"Codex VS Code Extension","version":"0.1.0"},"capabilities":{"experimentalApi":true,"requestAttestation":true,"mcpServerOpenaiFormElicitation":true,"optOutNotificationMethods":["thread/started","item/agentMessage/delta"],"extensions":{"io.modelcontextprotocol/ui":{"mimeTypes":["text/html;profile=mcp-app"]}}}}}|})
      | Error _ -> false );
    ( "conversation_id_serializes_as_plain_string",
      match C.thread_id_of_string "67e55044-10b1-426f-9247-bb680e5fe0c8" with
      | Ok id ->
          json_eq (C.thread_id_to_json id)
            (parse {|"67e55044-10b1-426f-9247-bb680e5fe0c8"|})
      | Error _ -> false );
    ( "conversation_id_deserializes_from_plain_string",
      match
        ( C.thread_id_of_json
            (parse {|"67e55044-10b1-426f-9247-bb680e5fe0c8"|}),
          C.thread_id_of_string "67e55044-10b1-426f-9247-bb680e5fe0c8" )
      with
      | Ok decoded, Ok expected -> decoded = expected
      | _ -> false );
    ( "serialize_client_notification",
      json_eq C.client_notification_initialized_to_json
        (parse {|{"method":"initialized"}|}) );
    ( "serialize_server_request",
      server_eq "ExecCommandApproval" 7
        {|{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-42","approvalId":"approval-42","command":["echo","hello"],"cwd":"/tmp","reason":"because tests","parsedCmd":[{"type":"unknown","cmd":"echo hello"}]}|}
        {|{"method":"execCommandApproval","id":7,"params":{"conversationId":"67e55044-10b1-426f-9247-bb680e5fe0c8","callId":"call-42","approvalId":"approval-42","command":["echo","hello"],"cwd":"/tmp","reason":"because tests","parsedCmd":[{"type":"unknown","cmd":"echo hello"}]}}|} );
    ( "serialize_chatgpt_auth_tokens_refresh_request",
      server_eq "ChatgptAuthTokensRefresh" 8
        {|{"reason":"unauthorized","previousAccountId":"org-123"}|}
        {|{"method":"account/chatgptAuthTokens/refresh","id":8,"params":{"reason":"unauthorized","previousAccountId":"org-123"}}|} );
    ( "serialize_attestation_generate_request",
      server_eq "AttestationGenerate" 9 {|{}|}
        {|{"method":"attestation/generate","id":9,"params":{}}|} );
    ( "serialize_server_response",
      match
        C.make_server_response "CommandExecutionRequestApproval"
          (C.Integer_id 8) (parse {|{"decision":"acceptForSession"}|})
      with
      | Ok response ->
          C.server_response_id response = C.Integer_id 8
          && C.server_response_method response
             = "item/commandExecution/requestApproval"
          && json_eq (C.server_response_to_json response)
               (parse
                  {|{"method":"item/commandExecution/requestApproval","id":8,"response":{"decision":"acceptForSession"}}|})
      | Error _ -> false );
    ( "serialize_mcp_server_elicitation_request",
      server_eq "McpServerElicitationRequest" 9
        {|{"threadId":"thr_123","turnId":"turn_123","serverName":"codex_apps","environmentId":null,"mode":"form","_meta":{"suggestion_id":"request_plugin_install_install-github"},"message":"Allow this request?","requestedSchema":{"type":"object","properties":{"confirmed":{"type":"boolean"}},"required":["confirmed"]}}|}
        {|{"method":"mcpServer/elicitation/request","id":9,"params":{"threadId":"thr_123","turnId":"turn_123","serverName":"codex_apps","environmentId":null,"mode":"form","_meta":{"suggestion_id":"request_plugin_install_install-github"},"message":"Allow this request?","requestedSchema":{"type":"object","properties":{"confirmed":{"type":"boolean"}},"required":["confirmed"]}}}|} );
    ( "serialize_get_account_rate_limits",
      (match C.make_client_request "GetAccountRateLimits" (C.Integer_id 1)
               None with
       | Ok request -> C.client_request_id request = C.Integer_id 1
       | Error _ -> false)
      && client_eq "GetAccountRateLimits" 1 None
           {|{"method":"account/rateLimits/read","id":1}|} );
    ( "serialize_get_account_token_usage",
      (match C.make_client_request "GetAccountTokenUsage" (C.Integer_id 1)
               None with
       | Ok request -> C.client_request_id request = C.Integer_id 1
       | Error _ -> false)
      && client_eq "GetAccountTokenUsage" 1 None
           {|{"method":"account/usage/read","id":1}|} );
    ( "serialize_get_account_thread_usage",
      client_params_eq "GetAccountTokenUsage" 1
        {|{"threadId":"thread-123"}|}
        {|{"method":"account/usage/read","id":1,"params":{"threadId":"thread-123"}}|} );
    ( "deserialize_legacy_get_account_token_usage_response",
      match
        C.get_account_token_usage_response_of_json
          (parse
             {|{"summary":{"lifetimeTokens":null,"peakDailyTokens":null,"longestRunningTurnSec":null,"currentStreakDays":null,"longestStreakDays":null},"dailyUsageBuckets":null}|})
      with
      | Ok response ->
          json_eq response
            (parse
               {|{"summary":{"lifetimeTokens":null,"peakDailyTokens":null,"longestRunningTurnSec":null,"currentStreakDays":null,"longestStreakDays":null},"dailyUsageBuckets":null,"threadUsage":null}|})
          && (match C.get_account_token_usage_response_to_json response with
             | Ok rendered -> J.find "threadUsage" rendered = Some J.Null
             | Error _ -> false)
      | Error _ -> false );
    ( "serialize_get_workspace_messages",
      (match C.make_client_request "GetWorkspaceMessages" (C.Integer_id 1)
               None with
       | Ok request -> C.client_request_id request = C.Integer_id 1
       | Error _ -> false)
      && client_eq "GetWorkspaceMessages" 1 None
           {|{"method":"account/workspaceMessages/read","id":1}|} );
    ( "serialize_client_response",
      match
        C.make_client_response "ThreadStart" (C.Integer_id 7)
          (parse
             {|{"isolatedDynamicTools":false,"disabledPluginIds":[],"thread":{"id":"67e55044-10b1-426f-9247-bb680e5fe0c8","sessionId":"67e55044-10b1-426f-9247-bb680e5fe0c7","preview":"first prompt","ephemeral":true,"modelProvider":"openai","createdAt":1,"updatedAt":2,"recencyAt":3,"status":{"type":"idle"},"cwd":"/tmp","cliVersion":"0.0.0","source":"exec","turns":[]},"model":"gpt-5","modelProvider":"openai","serviceTier":null,"cwd":"/tmp","runtimeWorkspaceRoots":[],"instructionSources":["/tmp/AGENTS.md"],"approvalPolicy":"on-request","approvalsReviewer":"user","sandbox":{"type":"dangerFullAccess"},"activePermissionProfile":null,"reasoningEffort":null,"multiAgentMode":"explicitRequestOnly"}|})
      with
      | Ok response ->
          C.client_response_id response = C.Integer_id 7
          && C.client_response_method response = "thread/start"
          && json_eq (C.client_response_to_json response)
               (parse
                  {|{"method":"thread/start","id":7,"response":{"thread":{"id":"67e55044-10b1-426f-9247-bb680e5fe0c8","environments":null,"extra":null,"sessionId":"67e55044-10b1-426f-9247-bb680e5fe0c7","forkedFromId":null,"attachedToThreadId":null,"parentThreadId":null,"preview":"first prompt","ephemeral":true,"section":null,"sectionEnteredAt":null,"projectId":null,"historyMode":"legacy","modelProvider":"openai","model":null,"reasoningEffort":null,"createdAt":1,"updatedAt":2,"recencyAt":3,"status":{"type":"idle"},"path":null,"cwd":"/tmp","cliVersion":"0.0.0","originator":null,"source":"exec","canAcceptDirectInput":null,"threadSource":null,"agentNickname":null,"agentRole":null,"gitInfo":null,"name":null,"daybreakEnabled":null,"daybreakProgramPropagationEnrolled":null,"turns":[]},"model":"gpt-5","modelProvider":"openai","serviceTier":null,"disabledPluginIds":[],"cwd":"/tmp","runtimeWorkspaceRoots":[],"instructionSources":["/tmp/AGENTS.md"],"approvalPolicy":"on-request","approvalsReviewer":"user","sandbox":{"type":"dangerFullAccess"},"activePermissionProfile":null,"reasoningEffort":null,"multiAgentMode":"explicitRequestOnly"}}|})
      | Error _ -> false );
    ( "serialize_config_requirements_read",
      client_eq "ConfigRequirementsRead" 1 None
        {|{"method":"configRequirements/read","id":1}|} );
    ( "serialize_account_login_api_key",
      client_params_eq "LoginAccount" 2 {|{"type":"apiKey","apiKey":"secret"}|}
        {|{"method":"account/login/start","id":2,"params":{"type":"apiKey","apiKey":"secret"}}|} );
    ( "serialize_account_login_amazon_bedrock",
      client_params_eq "LoginAccount" 2
        {|{"type":"amazonBedrock","apiKey":"secret","region":"us-west-2","providerId":null}|}
        {|{"method":"account/login/start","id":2,"params":{"type":"amazonBedrock","apiKey":"secret","region":"us-west-2","providerId":null}}|}
      && client_params_eq "LoginAccount" 2
           {|{"type":"amazonBedrockAccessKeys","accessKeyId":"access-key-id","secretAccessKey":"secret-access-key","sessionToken":"session-token","region":"us-west-2","providerId":"amazon-bedrock-runtime"}|}
           {|{"method":"account/login/start","id":2,"params":{"type":"amazonBedrockAccessKeys","accessKeyId":"access-key-id","secretAccessKey":"secret-access-key","sessionToken":"session-token","region":"us-west-2","providerId":"amazon-bedrock-runtime"}}|}
      && (match
            C.login_account_response_to_json
              (parse {|{"type":"amazonBedrock"}|})
          with
         | Ok rendered ->
             json_eq rendered (parse {|{"type":"amazonBedrock"}|})
         | Error _ -> false) );
    ( "serialize_account_login_chatgpt",
      client_params_eq "LoginAccount" 3
        {|{"type":"chatgpt","appBrand":null,"codexStreamlinedLogin":false,"useHostedLoginSuccessPage":false}|}
        {|{"method":"account/login/start","id":3,"params":{"type":"chatgpt","appBrand":null}}|} );
    ( "serialize_account_login_chatgpt_streamlined",
      client_params_eq "LoginAccount" 3
        {|{"type":"chatgpt","appBrand":null,"codexStreamlinedLogin":true,"useHostedLoginSuccessPage":false}|}
        {|{"method":"account/login/start","id":3,"params":{"type":"chatgpt","appBrand":null,"codexStreamlinedLogin":true}}|} );
    ( "serialize_account_login_chatgpt_with_hosted_success_page",
      client_params_eq "LoginAccount" 3
        {|{"type":"chatgpt","appBrand":"chatgpt","codexStreamlinedLogin":true,"useHostedLoginSuccessPage":true}|}
        {|{"method":"account/login/start","id":3,"params":{"type":"chatgpt","appBrand":"chatgpt","codexStreamlinedLogin":true,"useHostedLoginSuccessPage":true}}|} );
    ( "serialize_account_login_chatgpt_device_code",
      client_params_eq "LoginAccount" 4 {|{"type":"chatgptDeviceCode"}|}
        {|{"method":"account/login/start","id":4,"params":{"type":"chatgptDeviceCode"}}|} );
    ( "serialize_account_logout",
      client_eq "LogoutAccount" 5 None
        {|{"method":"account/logout","id":5}|} );
    ( "serialize_account_login_chatgpt_auth_tokens",
      client_params_eq "LoginAccount" 6
        {|{"type":"chatgptAuthTokens","accessToken":"access-token","chatgptAccountId":"org-123","chatgptPlanType":"business"}|}
        {|{"method":"account/login/start","id":6,"params":{"type":"chatgptAuthTokens","accessToken":"access-token","chatgptAccountId":"org-123","chatgptPlanType":"business"}}|} );
    ( "serialize_get_account",
      client_params_eq "GetAccount" 6 {|{"refreshToken":false}|}
        {|{"method":"account/read","id":6,"params":{}}|}
      && client_params_eq "GetAccount" 7 {|{"refreshToken":true}|}
           {|{"method":"account/read","id":7,"params":{"refreshToken":true}}|} );
    ( "account_serializes_fields_in_camel_case",
      all
        (List.map
           (fun text ->
             match C.account_to_json (parse text) with
             | Ok rendered -> json_eq rendered (parse text)
             | Error _ -> false)
           [ {|{"type":"apiKey"}|};
             {|{"type":"chatgpt","email":"user@example.com","planType":"plus","workspaceName":null}|};
             {|{"type":"chatgpt","email":null,"planType":"pro","workspaceName":null}|};
             {|{"type":"amazonBedrock","usesCodexManagedCredentials":true}|};
             {|{"type":"amazonBedrock","usesCodexManagedCredentials":false}|} ]) );
    ( "account_defaults_legacy_bedrock_managed_credentials_flag",
      match C.account_of_json (parse {|{"type":"amazonBedrock"}|}) with
      | Ok decoded ->
          json_eq decoded
            (parse
               {|{"type":"amazonBedrock","usesCodexManagedCredentials":false}|})
      | Error _ -> false );
    ( "serialize_list_models",
      client_params_eq "ModelList" 6 {|{}|}
        {|{"method":"model/list","id":6,"params":{"limit":null,"cursor":null,"includeHidden":null,"modelProvider":null}}|} );
    ( "serialize_model_provider_capabilities_read",
      client_params_eq "ModelProviderCapabilitiesRead" 7 {|{}|}
        {|{"method":"modelProvider/capabilities/read","id":7,"params":{}}|} );
    ( "serialize_list_collaboration_modes",
      client_params_eq "CollaborationModeList" 7 {|{}|}
        {|{"method":"collaborationMode/list","id":7,"params":{}}|} );
    ( "serialize_list_apps",
      client_params_eq "AppsList" 8 {|{"forceRefetch":false}|}
        {|{"method":"app/list","id":8,"params":{"cursor":null,"limit":null,"threadId":null}}|} );
    ( "serialize_installed_apps",
      client_params_eq "AppsInstalled" 9 {|{"forceRefresh":false}|}
        {|{"method":"app/installed","id":9,"params":{"threadId":null}}|}
      && client_params_eq "AppsInstalled" 10
           {|{"threadId":"thread-1","forceRefresh":true}|}
           {|{"method":"app/installed","id":10,"params":{"threadId":"thread-1","forceRefresh":true}}|} );
    ( "serialize_installed_apps_response",
      match
        C.apps_installed_response_to_json
          (parse
             {|{"apps":[{"id":"demo-app","runtimeName":"Demo App","enabled":false,"callable":false}]}|})
      with
      | Ok rendered ->
          json_eq rendered
            (parse
               {|{"apps":[{"id":"demo-app","runtimeName":"Demo App","enabled":false,"callable":false}]}|})
      | Error _ -> false );
    ( "serialize_read_apps",
      client_params_eq "AppsRead" 9
        {|{"appIds":["app-a","app-b"],"threadId":null,"includeTools":true}|}
        {|{"method":"app/read","id":9,"params":{"appIds":["app-a","app-b"],"threadId":null,"includeTools":true}}|} );
    ( "serialize_environment_add",
      (match
         C.make_client_request "EnvironmentAdd" (C.Integer_id 9)
           (Some
              (parse
                 {|{"skills":null,"authBearerToken":"private-executor-token","websocketRequestId":"caller-sample-id","environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","connectTimeoutMs":300000}|}))
       with
       | Ok request ->
           let debug = C.client_request_debug request in
           let contains needle =
             let n = String.length debug and m = String.length needle in
             let rec go i =
               i + m <= n && (String.sub debug i m = needle || go (i + 1))
             in
             go 0
           in
           not (contains "private-executor-token")
       | Error _ -> false)
      && client_params_eq "EnvironmentAdd" 9
           {|{"skills":null,"authBearerToken":"private-executor-token","websocketRequestId":"caller-sample-id","environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","connectTimeoutMs":300000}|}
           {|{"method":"environment/add","id":9,"params":{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765","connectTimeoutMs":300000,"authBearerToken":"private-executor-token","websocketRequestId":"caller-sample-id","skills":null}}|} );
    ( "serialize_fs_get_metadata",
      client_params_eq "FsGetMetadata" 10 {|{"path":"/tmp/example"}|}
        {|{"method":"fs/getMetadata","id":10,"params":{"path":"/tmp/example"}}|} );
    ( "serialize_fs_watch",
      client_params_eq "FsWatch" 10
        {|{"watchId":"watch-git","path":"/tmp/repo/.git"}|}
        {|{"method":"fs/watch","id":10,"params":{"watchId":"watch-git","path":"/tmp/repo/.git"}}|} );
    ( "serialize_list_experimental_features",
      client_params_eq "ExperimentalFeatureList" 8 {|{}|}
        {|{"method":"experimentalFeature/list","id":8,"params":{"cursor":null,"limit":null,"threadId":null,"names":null,"compact":null}}|}
      && (match
            ( C.client_request_of_json
                (parse
                   {|{"method":"experimentalFeature/list","id":8,"params":{"compact":null}}|}),
              C.make_client_request "ExperimentalFeatureList"
                (C.Integer_id 8) (Some (parse {|{}|})) )
          with
         | Ok decoded, Ok expected -> decoded = expected
         | _ -> false) );
    ( "serialize_list_experimental_features_with_thread_id",
      client_params_eq "ExperimentalFeatureList" 8
        {|{"cursor":"3","limit":2,"threadId":"00000000-0000-4000-8000-000000000001","names":null,"compact":null}|}
        {|{"method":"experimentalFeature/list","id":8,"params":{"cursor":"3","limit":2,"threadId":"00000000-0000-4000-8000-000000000001","names":null,"compact":null}}|} );
    ( "serialize_thread_background_terminals_clean",
      client_params_eq "ThreadBackgroundTerminalsClean" 8
        {|{"threadId":"thr_123"}|}
        {|{"method":"thread/backgroundTerminals/clean","id":8,"params":{"threadId":"thr_123"}}|} );
    ( "serialize_thread_background_terminals_list",
      client_params_eq "ThreadBackgroundTerminalsList" 8
        {|{"threadId":"thr_123","cursor":null,"limit":null}|}
        {|{"method":"thread/backgroundTerminals/list","id":8,"params":{"threadId":"thr_123","cursor":null,"limit":null}}|} );
    ( "serialize_thread_background_terminals_terminate",
      client_params_eq "ThreadBackgroundTerminalsTerminate" 8
        {|{"threadId":"thr_123","processId":"42"}|}
        {|{"method":"thread/backgroundTerminals/terminate","id":8,"params":{"threadId":"thr_123","processId":"42"}}|} );
    ( "serialize_thread_realtime_start",
      client_params_eq "ThreadRealtimeStart" 9
        {|{"clientManagedHandoffs":true,"delegationAckFiller":false,"flushTranscriptTailOnSessionEnd":true,"codexResponsesAsItems":null,"codexResponseItemPrefix":null,"codexResponseHandoffMode":"bemTags","backendReasoningStatus":false,"codexResponseHandoffChannelPrefixes":{"analysis":["[THINKING]"],"commentary":["[PROGRESS]","[UPDATE]"],"final":["[DONE]"]},"threadId":"thr_123","model":"realtime-treatment-model","outputModality":"audio","includeStartupContext":false,"initialItems":[{"role":"developer","text":"Remember this."},{"role":"assistant","text":"Understood."}],"realtimeStartInstructions":"Use realtime output channels.","realtimeEndInstructions":"Resume normal text responses.","prompt":"You are on a call","realtimeSessionId":"sess_456","voiceSessionId":"voice_789","transport":null,"version":"v3"}|}
        {|{"method":"thread/realtime/start","id":9,"params":{"threadId":"thr_123","clientManagedHandoffs":true,"delegationAckFiller":false,"flushTranscriptTailOnSessionEnd":true,"codexResponsesAsItems":null,"codexResponseItemPrefix":null,"codexResponseHandoffMode":"bemTags","codexResponseHandoffChannelPrefixes":{"analysis":["[THINKING]"],"commentary":["[PROGRESS]","[UPDATE]"],"final":["[DONE]"]},"model":"realtime-treatment-model","outputModality":"audio","includeStartupContext":false,"initialItems":[{"role":"developer","text":"Remember this."},{"role":"assistant","text":"Understood."}],"realtimeStartInstructions":"Use realtime output channels.","realtimeEndInstructions":"Resume normal text responses.","prompt":"You are on a call","realtimeSessionId":"sess_456","voiceSessionId":"voice_789","transport":null,"version":"v3"}}|} );
    ( "serialize_thread_realtime_start_prompt_default_and_null",
      let base =
        {|{"threadId":"thr_123","outputModality":"audio","backendReasoningStatus":false}|}
      in
      let nulls =
        {|"clientManagedHandoffs":null,"delegationAckFiller":null,"flushTranscriptTailOnSessionEnd":null,"codexResponsesAsItems":null,"codexResponseItemPrefix":null,"codexResponseHandoffMode":null,"codexResponseHandoffChannelPrefixes":null,"model":null,"outputModality":"audio","includeStartupContext":null,"initialItems":null,"realtimeStartInstructions":null,"realtimeEndInstructions":null,"realtimeSessionId":null,"voiceSessionId":null,"transport":null,"version":null|}
      in
      client_params_eq "ThreadRealtimeStart" 9 base
        ({|{"method":"thread/realtime/start","id":9,"params":{"threadId":"thr_123",|}
        ^ nulls ^ "}}")
      && client_params_eq "ThreadRealtimeStart" 9
           {|{"threadId":"thr_123","outputModality":"audio","prompt":null}|}
           ({|{"method":"thread/realtime/start","id":9,"params":{"threadId":"thr_123",|}
           ^ nulls ^ {|,"prompt":null}}|})
      (* Decode: legacy codexResponseHandoffPrefix is ignored and
         a missing prompt stays missing; explicit null prompt is
         the double-option Some(None). *)
      && (match
            ( C.client_request_of_json
                (parse
                   {|{"method":"thread/realtime/start","id":9,"params":{"threadId":"thr_123","codexResponseHandoffPrefix":"","outputModality":"audio","realtimeSessionId":null,"transport":null}}|}),
              C.make_client_request "ThreadRealtimeStart" (C.Integer_id 9)
                (Some (parse base)) )
          with
         | Ok decoded, Ok expected -> decoded = expected
         | _ -> false)
      && (match
            ( C.client_request_of_json
                (parse
                   {|{"method":"thread/realtime/start","id":9,"params":{"threadId":"thr_123","outputModality":"audio","prompt":null,"realtimeSessionId":null,"transport":null}}|}),
              C.make_client_request "ThreadRealtimeStart" (C.Integer_id 9)
                (Some
                   (parse
                      {|{"threadId":"thr_123","outputModality":"audio","prompt":null}|}))
            )
          with
         | Ok decoded, Ok expected -> decoded = expected
         | _ -> false) );
    ( "serialize_thread_realtime_append_speech",
      client_params_eq "ThreadRealtimeAppendSpeech" 10
        {|{"threadId":"thr_123","text":"Short voice update"}|}
        {|{"method":"thread/realtime/appendSpeech","id":10,"params":{"threadId":"thr_123","text":"Short voice update"}}|} );
    ( "serialize_thread_status_changed_notification",
      notification_eq "ThreadStatusChanged"
        {|{"threadId":"thr_123","status":{"type":"idle"}}|}
        {|{"method":"thread/status/changed","params":{"threadId":"thr_123","status":{"type":"idle"}}}|} );
    ( "serialize_model_safety_buffering_updated_notification",
      notification_eq "ModelSafetyBufferingUpdated"
        {|{"threadId":"thr_123","turnId":"turn_123","model":"current-model","useCases":["cyber"],"reasons":["user_risk"],"showBufferingUi":true,"fasterModel":"faster-model"}|}
        {|{"method":"model/safetyBuffering/updated","params":{"threadId":"thr_123","turnId":"turn_123","model":"current-model","useCases":["cyber"],"reasons":["user_risk"],"showBufferingUi":true,"fasterModel":"faster-model"}}|} );
    ( "serialize_thread_realtime_output_audio_delta_notification",
      notification_eq "ThreadRealtimeOutputAudioDelta"
        {|{"threadId":"thr_123","audio":{"data":"AQID","sampleRate":24000,"numChannels":1,"samplesPerChannel":512,"itemId":null}}|}
        {|{"method":"thread/realtime/outputAudio/delta","params":{"threadId":"thr_123","audio":{"data":"AQID","sampleRate":24000,"numChannels":1,"samplesPerChannel":512,"itemId":null}}}|} );
    ( "environment_add_is_marked_experimental",
      client_reason "EnvironmentAdd"
        {|{"environmentId":"remote-a","execServerUrl":"ws://127.0.0.1:8765"}|}
        (Some "environment/add") );
    ( "command_exec_permission_profile_is_marked_experimental",
      client_reason "OneOffCommandExec"
        {|{"command":["pwd"],"permissionProfile":":read-only"}|}
        (Some "command/exec.permissionProfile") );
    ( "thread_goal_methods_are_not_marked_experimental",
      client_reason "ThreadGoalSet"
        {|{"threadId":"thr_123","objective":"ship goal mode","status":"active","tokenBudget":10000}|}
        None
      && client_reason "ThreadGoalGet" {|{"threadId":"thr_123"}|} None
      && client_reason "ThreadGoalClear" {|{"threadId":"thr_123"}|} None );
    ( "thread_goal_notifications_are_not_marked_experimental",
      notification_reason "ThreadGoalUpdated"
        {|{"threadId":"thr_123","turnId":null,"goal":{"threadId":"thr_123","objective":"ship goal mode","status":"active","tokenBudget":10000,"tokensUsed":123,"timeUsedSeconds":45,"createdAt":1700000000,"updatedAt":1700000123}}|}
        None
      && notification_reason "ThreadGoalCleared" {|{"threadId":"thr_123"}|}
           None );
    ( "thread_settings_updated_notification_is_marked_experimental",
      notification_reason "ThreadSettingsUpdated"
        {|{"threadId":"thr_123","threadSettings":{"disabledPluginIds":[],"environments":[],"cwd":"/tmp/repo","approvalPolicy":"never","approvalsReviewer":"user","sandboxPolicy":{"type":"dangerFullAccess"},"activePermissionProfile":null,"model":"gpt-5.4","modelProvider":"openai","serviceTier":null,"effort":null,"summary":null,"collaborationMode":{"mode":"default","settings":{"model":"gpt-5.4","reasoning_effort":null,"developer_instructions":null}},"multiAgentMode":"explicitRequestOnly","personality":null}}|}
        (Some "thread/settings/updated") );
    ( "turn_moderation_metadata_notification_is_marked_experimental",
      notification_reason "TurnModerationMetadata"
        {|{"threadId":"thr_123","turnId":"turn_123","metadata":{"presentation":"inline"}}|}
        (Some "turn/moderationMetadata") );
    ( "thread_realtime_started_notification_is_marked_experimental",
      notification_reason "ThreadRealtimeStarted"
        {|{"threadId":"thr_123","realtimeSessionId":"sess_456","version":"v1"}|}
        (Some "thread/realtime/started") );
    ( "thread_realtime_output_audio_delta_notification_is_marked_experimental",
      notification_reason "ThreadRealtimeOutputAudioDelta"
        {|{"threadId":"thr_123","audio":{"data":"AQID","sampleRate":24000,"numChannels":1,"samplesPerChannel":512,"itemId":null}}|}
        (Some "thread/realtime/outputAudio/delta") );
    ( "command_execution_request_approval_additional_permissions_is_marked_experimental",
      C.command_execution_request_approval_params_experimental_reason
        (parse
           {|{"threadId":"thr_123","turnId":"turn_123","itemId":"call_123","startedAtMs":0,"command":"cat file","additionalPermissions":{"network":null,"fileSystem":{"read":["/tmp/allowed"],"write":null,"globScanMaxDepth":null,"entries":null}}}|})
      = Some "item/commandExecution/requestApproval.additionalPermissions" ) ]

let check_count = List.length checks
