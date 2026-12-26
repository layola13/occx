(* App-server common envelope codecs (round 13, 2026-12-24),
   semantic 1:1 for the protocol/common.rs surface its unit tests
   exercise. Upstream (52baeae):
   - client_request_definitions! / server_request_definitions! /
     server_notification_definitions! /
     client_notification_definitions! macro arms: internally
     tagged {method, id, params} request envelopes, {method, id,
     response} response envelopes, {method, params} notifications
     (unit client notification has no params field),
     ClientRequest::id/method_name/serialization_scope (the
     serialization_scope_expr! arms), TryFrom<JSONRPCRequest>
     (trace dropped, params inserted only when present), and the
     ExperimentalApi fold (variant reason wins, inspect_params
     delegates to params field reasons).
   - The params/response/notification payload serde shapes the
     common.rs tests construct: v1 InitializeParams/
     InitializeCapabilities/GetConversationSummaryParams
     (untagged)/ExecCommandApprovalParams, v2 ThreadSectionMove,
     LoginAccountParams/Account (tag = "type"), GetAccount,
     ModelList, Apps*, EnvironmentAdd (redacted bearer token in
     Debug), Fs*, ExperimentalFeatureList, background terminals,
     ThreadRealtimeStart (double-option prompt, legacy
     codexResponseHandoffPrefix ignored as an unknown field),
     ThreadRealtimeAppendSpeech, ThreadStartResponse + Thread,
     GetAccountTokenUsageResponse (legacy threadUsage default),
     McpServerElicitationRequestParams (flattened mode-tagged
     request), ChatgptAuthTokensRefresh, AttestationGenerate,
     CommandExecutionRequestApproval response/params experimental
     field, ThreadSortKey (snake_case), and ThreadId plain-string
     wire form.
   Modelled deltas, as in prior rounds: payloads are the camelCase
   wire JSON upstream serde produces/consumes; a typed value is
   its normalized wire rendering (Option fields render null
   unless skip_serializing_if, bool defaults skip when false,
   serde defaults fill on decode, unknown fields are dropped as
   serde ignores them). Scope-only variants whose params bodies
   the tests do not serialize keep their params object as typed
   wire (Pass_object); their method/scope/experimental arms are
   transcribed exactly. Serialization scope reads the key field
   from normalized params, matching the macro field paths.
   ococ overlap (registered only, per standing rule): ococ has no
   codex app-server common envelope surface; nothing reused. *)

module J = Codex_json

let ( let* ) = Result.bind

(* ---- field specs: serde field rules ---- *)

type field_kind =
  | Required
  | Required_value (* required serde_json::Value: null is legitimate *)
  | Required_nullable (* deserialize_with Option::deserialize *)
  | Optional_null (* Option<T>: missing -> None -> null *)
  | Optional_skip (* skip_serializing_if Option::is_none *)
  | Bool_default_skip_false
  | Bool_default
  | Default_value of J.t
  | Double_option_skip (* Option<Option<T>> double-option helpers *)
  | Vec_skip_empty
  | Nested_required of field_spec list
  | Nested_skip of field_spec list
  | Nested_array_required of field_spec list

and field_spec = { fs_name : string; fs_kind : field_kind }

let req name = { fs_name = name; fs_kind = Required }
let req_value name = { fs_name = name; fs_kind = Required_value }
let req_null name = { fs_name = name; fs_kind = Required_nullable }
let opt name = { fs_name = name; fs_kind = Optional_null }
let opt_skip name = { fs_name = name; fs_kind = Optional_skip }
let bool_skip name = { fs_name = name; fs_kind = Bool_default_skip_false }
let bool_def name = { fs_name = name; fs_kind = Bool_default }
let def name value = { fs_name = name; fs_kind = Default_value value }
let double_opt name = { fs_name = name; fs_kind = Double_option_skip }
let nested_req name specs =
  { fs_name = name; fs_kind = Nested_required specs }

let nested_skip name specs = { fs_name = name; fs_kind = Nested_skip specs }

let fields_of = function J.Object fields -> fields | _ -> []

let rec normalize_specs specs json =
  match json with
  | J.Object fields ->
      let rec go acc = function
        | [] -> Ok (J.Object (List.rev acc))
        | spec :: rest -> (
            let occurrences =
              List.length
                (List.filter (fun (k, _) -> k = spec.fs_name) fields)
            in
            if occurrences > 1 then
              Error ("duplicate field `" ^ spec.fs_name ^ "`")
            else
            let present = List.assoc_opt spec.fs_name fields in
            let emit value = go ((spec.fs_name, value) :: acc) rest in
            let omit () = go acc rest in
            match (spec.fs_kind, present) with
            | Required, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Required, Some J.Null ->
                Error ("invalid type: null for " ^ spec.fs_name)
            | Required, Some value -> emit value
            | Required_value, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Required_value, Some value -> emit value
            | Required_nullable, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Required_nullable, Some value -> emit value
            | Optional_null, None -> emit J.Null
            | Optional_null, Some value -> emit value
            | Optional_skip, (None | Some J.Null) -> omit ()
            | Optional_skip, Some value -> emit value
            | Bool_default_skip_false, (None | Some (J.Bool false)) -> omit ()
            | Bool_default_skip_false, Some (J.Bool true as value) -> emit value
            | Bool_default_skip_false, Some _ ->
                Error ("invalid type: expected bool for " ^ spec.fs_name)
            | Bool_default, None -> emit (J.Bool false)
            | Bool_default, Some (J.Bool _ as value) -> emit value
            | Bool_default, Some _ ->
                Error ("invalid type: expected bool for " ^ spec.fs_name)
            | Default_value value, None -> emit value
            | Default_value _, Some value -> emit value
            | Double_option_skip, None -> omit ()
            | Double_option_skip, Some value -> emit value
            | Vec_skip_empty, (None | Some (J.Array [])) -> omit ()
            | Vec_skip_empty, Some (J.Array _ as value) -> emit value
            | Vec_skip_empty, Some _ ->
                Error ("invalid type: expected array for " ^ spec.fs_name)
            | Nested_required _, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Nested_required inner, Some value ->
                let* normalized = normalize_specs inner value in
                emit normalized
            | Nested_skip _, (None | Some J.Null) -> omit ()
            | Nested_skip inner, Some value ->
                let* normalized = normalize_specs inner value in
                emit normalized
            | Nested_array_required _, None ->
                Error ("missing field `" ^ spec.fs_name ^ "`")
            | Nested_array_required inner, Some (J.Array items) ->
                let rec map_items acc = function
                  | [] -> Ok (List.rev acc)
                  | item :: tl ->
                      let* normalized = normalize_specs inner item in
                      map_items (normalized :: acc) tl
                in
                let* normalized = map_items [] items in
                emit (J.Array normalized)
            | Nested_array_required _, Some _ ->
                Error ("invalid type for " ^ spec.fs_name))
      in
      go [] specs
  | J.Null -> Error "invalid type: null, expected struct"
  | _ -> Error "invalid type, expected struct"

(* Internally tagged enum payload: {tag, ...fields}. *)
let count_field name = function
  | J.Object fields ->
      List.length (List.filter (fun (k, _) -> k = name) fields)
  | _ -> 0

let normalize_tagged tag_field variants json =
  if count_field tag_field json > 1 then
    Error ("duplicate field `" ^ tag_field ^ "`")
  else
  match J.find tag_field json with
  | Some (J.String tag) -> (
      match List.assoc_opt tag variants with
      | None -> Error ("unknown variant `" ^ tag ^ "`")
      | Some specs ->
          let* normalized = normalize_specs specs json in
          Ok
            (J.Object
               ((tag_field, J.String tag) :: fields_of normalized)))
  | _ -> Error ("missing field `" ^ tag_field ^ "`")

(* Untagged enum: first variant whose required fields are present. *)
let normalize_untagged variants json =
  let rec go = function
    | [] -> Error "data did not match any variant of untagged enum"
    | specs :: rest -> (
        match normalize_specs specs json with
        | Ok _ as ok -> ok
        | Error _ -> go rest)
  in
  go variants

(* Flattened internally tagged enum inside a struct. *)
let normalize_flatten_tagged base_specs tag_field variants json =
  let* base = normalize_specs base_specs json in
  let* tagged = normalize_tagged tag_field variants json in
  Ok (J.Object (fields_of base @ fields_of tagged))

(* ---- payload specs transcribed from the v1/v2 types ---- *)

let initialize_capabilities_specs =
  [ bool_skip "requiredHumanApproval";
    bool_skip "explicitGatewayOauth";
    bool_def "experimentalApi";
    bool_def "requestAttestation";
    bool_skip "mcpServerOpenaiFormElicitation";
    opt "optOutNotificationMethods";
    opt_skip "extensions" ]

let initialize_specs =
  [ nested_req "clientInfo"
      [ req "name"; opt "title"; req "version" ];
    nested_skip "capabilities" initialize_capabilities_specs ]

let login_account_variants =
  [ ("apiKey", [ req "apiKey" ]);
    ( "chatgpt",
      [ bool_skip "codexStreamlinedLogin";
        bool_skip "useHostedLoginSuccessPage";
        opt "appBrand" ] );
    ("chatgptDeviceCode", []);
    ( "chatgptAuthTokens",
      [ req "accessToken"; req "chatgptAccountId"; opt "chatgptPlanType" ] );
    ("amazonBedrock", [ req "apiKey"; req "region"; opt "providerId" ]);
    ( "amazonBedrockAccessKeys",
      [ req "accessKeyId";
        req "secretAccessKey";
        opt "sessionToken";
        req "region";
        opt "providerId" ] ) ]

let login_account_experimental_reasons =
  [ ("chatgptAuthTokens", "account/login/start.chatgptAuthTokens");
    ("amazonBedrock", "account/login/start.amazonBedrock");
    ( "amazonBedrockAccessKeys",
      "account/login/start.amazonBedrockAccessKeys" ) ]

let account_variants =
  [ ("apiKey", []);
    ("chatgpt", [ opt "email"; req "planType"; opt "workspaceName" ]);
    ("amazonBedrock", [ bool_def "usesCodexManagedCredentials" ]);
    ("gcp", []) ]

let account_to_json json = normalize_tagged "type" account_variants json
let account_of_json json = normalize_tagged "type" account_variants json

let login_account_response_variants =
  [ ("apiKey", []);
    ("chatgpt", [ req "loginId"; req "authUrl" ]);
    ( "chatgptDeviceCode",
      [ req "loginId"; req "verificationUrl"; req "userCode" ] );
    ("chatgptAuthTokens", []);
    ("amazonBedrock", []) ]

let login_account_response_to_json json =
  normalize_tagged "type" login_account_response_variants json

let thread_specs =
  [ req "id";
    def "environments" J.Null;
    opt "extra";
    req "sessionId";
    opt "forkedFromId";
    opt "attachedToThreadId";
    opt "parentThreadId";
    req "preview";
    req "ephemeral";
    def "section" J.Null;
    def "sectionEnteredAt" J.Null;
    opt "projectId";
    def "historyMode" (J.String "legacy");
    req "modelProvider";
    opt "model";
    opt "reasoningEffort";
    req "createdAt";
    req "updatedAt";
    opt "recencyAt";
    req "status";
    opt "path";
    req "cwd";
    req "cliVersion";
    opt "originator";
    req "source";
    opt "canAcceptDirectInput";
    opt "threadSource";
    opt "agentNickname";
    opt "agentRole";
    opt "gitInfo";
    opt "name";
    opt "daybreakEnabled";
    opt "daybreakProgramPropagationEnrolled";
    req "turns" ]

let thread_start_response_specs =
  [ bool_skip "isolatedDynamicTools";
    nested_req "thread" thread_specs;
    req "model";
    req "modelProvider";
    opt "serviceTier";
    def "disabledPluginIds" (J.Array []);
    req "cwd";
    def "runtimeWorkspaceRoots" (J.Array []);
    def "instructionSources" (J.Array []);
    req "approvalPolicy";
    req "approvalsReviewer";
    req "sandbox";
    def "activePermissionProfile" J.Null;
    opt "reasoningEffort";
    def "multiAgentMode" (J.String "explicitRequestOnly") ]

let token_usage_summary_specs =
  [ opt "lifetimeTokens";
    opt "peakDailyTokens";
    opt "longestRunningTurnSec";
    opt "currentStreakDays";
    opt "longestStreakDays" ]

let token_usage_response_specs =
  [ nested_req "summary" token_usage_summary_specs;
    opt "dailyUsageBuckets";
    def "threadUsage" J.Null ]

let get_account_token_usage_response_of_json json =
  normalize_specs token_usage_response_specs json

let get_account_token_usage_response_to_json json =
  normalize_specs token_usage_response_specs json

let installed_app_specs =
  [ req "id"; opt "runtimeName"; req "enabled"; req "callable" ]

let apps_installed_response_to_json json =
  normalize_specs
    [ { fs_name = "apps";
        fs_kind = Nested_array_required installed_app_specs } ]
    json

let thread_goal_specs =
  [ req "threadId";
    req "objective";
    req "status";
    opt "tokenBudget";
    req "tokensUsed";
    req "timeUsedSeconds";
    req "createdAt";
    req "updatedAt" ]

let realtime_start_specs =
  [ req "threadId";
    opt "clientManagedHandoffs";
    opt "delegationAckFiller";
    opt "flushTranscriptTailOnSessionEnd";
    opt "codexResponsesAsItems";
    opt "codexResponseItemPrefix";
    opt "codexResponseHandoffMode";
    bool_skip "backendReasoningStatus";
    opt "codexResponseHandoffChannelPrefixes";
    opt "model";
    req "outputModality";
    opt "includeStartupContext";
    opt "initialItems";
    opt "realtimeStartInstructions";
    opt "realtimeEndInstructions";
    double_opt "prompt";
    opt "realtimeSessionId";
    opt "voiceSessionId";
    opt "transport";
    opt "version" ]

let command_exec_specs =
  [ req "command";
    opt "processId";
    bool_skip "tty";
    bool_skip "streamStdin";
    bool_skip "streamStdoutStderr";
    opt "outputBytesCap";
    bool_skip "disableOutputCap";
    bool_skip "disableTimeout";
    opt "timeoutMs";
    opt "cwd";
    opt "env";
    opt "size";
    opt "sandboxPolicy";
    opt "permissionProfile" ]

let elicitation_base_specs =
  [ req "threadId"; opt "turnId"; req "serverName"; opt "environmentId" ]

let elicitation_variants =
  [ ( "form",
      [ opt "_meta"; req "message"; req_value "requestedSchema" ] );
    ( "openai/form",
      [ opt "_meta"; req "message"; req_value "requestedSchema" ] );
    ( "openai/userVerification",
      [ opt "_meta"; req "title"; req "description"; req "challenge" ] ) ]

(* ---- ThreadId / ThreadSortKey ---- *)

let thread_id_of_string text =
  let hex c =
    (c >= '0' && c <= '9')
    || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  let shape =
    String.length text = 36
    && List.for_all
         (fun i -> text.[i] = '-')
         [ 8; 13; 18; 23 ]
    && List.for_all
         (fun i -> List.mem i [ 8; 13; 18; 23 ] || hex text.[i])
         (List.init 36 Fun.id)
  in
  if shape then Ok text else Error ("invalid thread id: " ^ text)

let thread_id_to_json id = J.String id

let thread_id_of_json = function
  | J.String text -> thread_id_of_string text
  | _ -> Error "invalid type, expected a string"

let thread_sort_key_to_json = function
  | "CreatedAt" -> J.String "created_at"
  | "UpdatedAt" -> J.String "updated_at"
  | "RecencyAt" -> J.String "recency_at"
  | "SectionPosition" -> J.String "section_position"
  | other -> J.String other

(* ---- envelope definitions ---- *)

type request_id = Integer_id of int | String_id of string

let request_id_to_json = function
  | Integer_id value -> J.int value
  | String_id value -> J.String value

let request_id_of_json = function
  | J.Number text -> (
      (* serde i64 accepts only the JSON number spelling
         minus-then-digits JSON spelling; int_of_string also accepts
         0x.., +1, 01 and 1_0, which no wire decode produces. *)
      let digits =
        if String.length text > 0 && text.[0] = '-' then
          String.sub text 1 (String.length text - 1)
        else text
      in
      let spelling_ok =
        String.length digits > 0
        && (digits = "0" || digits.[0] <> '0')
        && String.for_all (fun c -> c >= '0' && c <= '9') digits
      in
      match if spelling_ok then int_of_string_opt text else None with
      | Some value -> Ok (Integer_id value)
      | None -> Error "invalid request id")
  | J.String text -> Ok (String_id text)
  | _ -> Error "invalid request id"

type serialization_scope =
  | Global of string
  | Global_shared_read of string
  | Thread of string
  | Thread_path of string
  | Command_exec_process of string
  | Process of string
  | Fuzzy_file_search_session of string
  | Fs_watch of string
  | Mcp_oauth of string

type scope_spec =
  | Scope_none
  | Scope_global of string
  | Scope_global_shared_read of string
  | Scope_thread of string
  | Scope_optional_thread of string
  | Scope_thread_or_path of string * string
  | Scope_optional_command_process of string
  | Scope_command_process of string
  | Scope_process_handle of string
  | Scope_fuzzy_session of string
  | Scope_fs_watch of string
  | Scope_mcp_oauth of string

type experimental_spec =
  | Exp_none
  | Exp_reason of string
  | Exp_inspect_fields of (string * string) list
  | Exp_inspect_login_tag
  | Exp_inspect_granular_approval

type params_kind =
  | Unit_optional
  | Nullable_object of field_spec list
  | Object_specs of field_spec list
  | Tagged_params of string * (string * field_spec list) list
  | Untagged_params of field_spec list list
  | Flatten_tagged_params of
      field_spec list * string * (string * field_spec list) list
  | Pass_object

type definition = {
  def_variant : string;
  def_method : string;
  def_params : params_kind;
  def_scope : scope_spec;
  def_experimental : experimental_spec;
}

let define variant method_ params scope experimental =
  { def_variant = variant;
    def_method = method_;
    def_params = params;
    def_scope = scope;
    def_experimental = experimental }

let client_definitions =
  [ define "Initialize" "initialize" (Object_specs initialize_specs)
      Scope_none Exp_none;
    define "ThreadStart" "thread/start" Pass_object Scope_none
      Exp_inspect_granular_approval;
    define "ThreadResume" "thread/resume" Pass_object
      (Scope_thread_or_path ("threadId", "path"))
      Exp_inspect_granular_approval;
    define "ThreadFork" "thread/fork" Pass_object
      (Scope_thread_or_path ("threadId", "path"))
      Exp_inspect_granular_approval;
    define "ThreadArchive" "thread/archive"
      (Object_specs [ req "threadId" ]) (Scope_thread "threadId") Exp_none;
    define "ThreadGoalSet" "thread/goal/set"
      (Object_specs
         [ req "threadId";
           opt "origin";
           opt "objective";
           opt "status";
           double_opt "tokenBudget" ])
      (Scope_thread "threadId") Exp_none;
    define "ThreadGoalGet" "thread/goal/get"
      (Object_specs [ req "threadId" ]) (Scope_thread "threadId") Exp_none;
    define "ThreadGoalClear" "thread/goal/clear"
      (Object_specs [ req "threadId"; opt "origin" ])
      (Scope_thread "threadId") Exp_none;
    define "ThreadSectionMove" "thread/section/move"
      (Object_specs
         [ req "threadId"; req_null "sectionId"; opt "beforeThreadId" ])
      (Scope_thread "threadId") Exp_none;
    define "MemoryReset" "memory/reset" Unit_optional
      (Scope_global "memory") (Exp_reason "memory/reset");
    define "ThreadApproveGuardianDeniedAction"
      "thread/approveGuardianDeniedAction"
      (Object_specs [ req "threadId"; req_value "event" ])
      (Scope_thread "threadId") Exp_none;
    define "ThreadBackgroundTerminalsClean"
      "thread/backgroundTerminals/clean"
      (Object_specs [ req "threadId" ]) (Scope_thread "threadId")
      (Exp_reason "thread/backgroundTerminals/clean");
    define "ThreadBackgroundTerminalsList"
      "thread/backgroundTerminals/list"
      (Object_specs [ req "threadId"; opt "cursor"; opt "limit" ])
      (Scope_thread "threadId")
      (Exp_reason "thread/backgroundTerminals/list");
    define "ThreadBackgroundTerminalsTerminate"
      "thread/backgroundTerminals/terminate"
      (Object_specs [ req "threadId"; req "processId" ])
      (Scope_thread "threadId")
      (Exp_reason "thread/backgroundTerminals/terminate");
    define "ThreadTurnsList" "thread/turns/list" Pass_object Scope_none
      Exp_none;
    define "ThreadItemsList" "thread/items/list" Pass_object Scope_none
      Exp_none;
    define "SkillsList" "skills/list"
      (Object_specs
         [ { fs_name = "cwds"; fs_kind = Vec_skip_empty };
           bool_skip "forceReload" ])
      (Scope_global_shared_read "config") Exp_none;
    define "SkillsExtraRootsSet" "skills/extraRoots/set"
      (Object_specs [ req "extraRoots" ]) (Scope_global "config") Exp_none;
    define "HooksList" "hooks/list"
      (Object_specs
         [ { fs_name = "cwds"; fs_kind = Vec_skip_empty };
           opt "threadId" ])
      (Scope_global_shared_read "config") Exp_none;
    define "MarketplaceRemove" "marketplace/remove"
      (Object_specs [ req "marketplaceName" ]) (Scope_global "config")
      Exp_none;
    define "PluginList" "plugin/list" Pass_object Scope_none Exp_none;
    define "PluginInstalled" "plugin/installed" Pass_object Scope_none
      Exp_none;
    define "PluginRead" "plugin/read" Pass_object Scope_none Exp_none;
    define "AppsRead" "app/read"
      (Object_specs
         [ req "appIds"; opt "threadId"; bool_skip "includeTools" ])
      Scope_none Exp_none;
    define "AppsList" "app/list"
      (Object_specs
         [ opt "cursor"; opt "limit"; opt "threadId"; bool_skip "forceRefetch" ])
      Scope_none Exp_none;
    define "AppsInstalled" "app/installed"
      (Object_specs [ opt "threadId"; bool_skip "forceRefresh" ]) Scope_none
      Exp_none;
    define "FsReadFile" "fs/readFile" (Object_specs [ req "path" ])
      Scope_none Exp_none;
    define "FsGetMetadata" "fs/getMetadata" (Object_specs [ req "path" ])
      Scope_none Exp_none;
    define "FsWatch" "fs/watch"
      (Object_specs [ req "watchId"; req "path" ])
      (Scope_fs_watch "watchId") Exp_none;
    define "PluginInstall" "plugin/install" Pass_object
      (Scope_global "config") Exp_none;
    define "PluginUninstall" "plugin/uninstall"
      (Object_specs [ req "pluginId" ]) (Scope_global "config") Exp_none;
    define "ThreadRealtimeStart" "thread/realtime/start"
      (Object_specs realtime_start_specs) (Scope_thread "threadId")
      (Exp_reason "thread/realtime/start");
    define "ThreadRealtimeAppendSpeech" "thread/realtime/appendSpeech"
      (Object_specs [ req "threadId"; req "text" ])
      (Scope_thread "threadId")
      (Exp_reason "thread/realtime/appendSpeech");
    define "ModelList" "model/list"
      (Object_specs
         [ opt "limit"; opt "cursor"; opt "includeHidden"; opt "modelProvider" ])
      Scope_none Exp_none;
    define "ModelProviderCapabilitiesRead"
      "modelProvider/capabilities/read" (Object_specs []) Scope_none Exp_none;
    define "ExperimentalFeatureList" "experimentalFeature/list"
      (Object_specs
         [ opt "cursor";
           opt "limit";
           opt "threadId";
           opt "names";
           opt "compact" ])
      (Scope_global "config") Exp_none;
    define "RemoteControlPairingStart" "remoteControl/pairing/start"
      (Object_specs [ bool_skip "manualCode" ])
      (Scope_global "remote-control-pairing")
      (Exp_reason "remoteControl/pairing/start");
    define "RemoteControlPairingStatus" "remoteControl/pairing/status"
      (Object_specs [ opt "pairingCode"; opt "manualPairingCode" ])
      (Scope_global_shared_read "remote-control-pairing")
      (Exp_reason "remoteControl/pairing/status");
    define "RemoteControlClientsList" "remoteControl/client/list"
      (Object_specs
         [ def "environmentId" (J.String "");
           opt "cursor";
           opt "limit";
           opt "order" ])
      (Scope_global_shared_read "remote-control-clients")
      (Exp_reason "remoteControl/client/list");
    define "RemoteControlClientsRevoke" "remoteControl/client/revoke"
      (Object_specs [ req "environmentId"; req "clientId" ])
      (Scope_global "remote-control-clients")
      (Exp_reason "remoteControl/client/revoke");
    define "CollaborationModeList" "collaborationMode/list"
      (Object_specs []) Scope_none Exp_none;
    define "EnvironmentAdd" "environment/add"
      (Object_specs
         [ req "environmentId";
           req "execServerUrl";
           opt "authBearerToken";
           opt "websocketRequestId";
           opt "connectTimeoutMs";
           opt "skills" ])
      (Scope_global "environment") (Exp_reason "environment/add");
    define "McpServerOauthLogin" "mcpServer/oauth/login" Pass_object
      (Scope_mcp_oauth "name") Exp_none;
    define "McpResourceRead" "mcpServer/resource/read" Pass_object
      (Scope_optional_thread "threadId") Exp_none;
    define "LoginAccount" "account/login/start"
      (Tagged_params ("type", login_account_variants))
      (Scope_global "account-auth") Exp_inspect_login_tag;
    define "LogoutAccount" "account/logout" Unit_optional
      (Scope_global "account-auth") Exp_none;
    define "GetAccountRateLimits" "account/rateLimits/read"
      (Nullable_object
         [ opt "threadId";
           bool_skip "supportsLunaReserve";
           bool_skip "excludeResetCreditDetails" ])
      Scope_none Exp_none;
    define "GetAccountTokenUsage" "account/usage/read"
      (Nullable_object [ opt "threadId" ]) Scope_none Exp_none;
    define "GetWorkspaceMessages" "account/workspaceMessages/read"
      Unit_optional Scope_none Exp_none;
    define "SendAddCreditsNudgeEmail" "account/sendAddCreditsNudgeEmail"
      (Object_specs [ req "creditType" ]) (Scope_global "account-auth")
      Exp_none;
    define "OneOffCommandExec" "command/exec"
      (Object_specs command_exec_specs)
      (Scope_optional_command_process "processId")
      (Exp_inspect_fields
         [ ("permissionProfile", "command/exec.permissionProfile") ]);
    define "ConfigRead" "config/read"
      (Object_specs
         [ bool_skip "includeLayers"; opt "excludeOrigins"; opt "cwd" ])
      (Scope_global_shared_read "config") Exp_none;
    define "ConfigRequirementsRead" "configRequirements/read" Unit_optional
      (Scope_global_shared_read "config") Exp_none;
    define "GetAccount" "account/read"
      (Object_specs [ bool_skip "refreshToken" ])
      (Scope_global "account-auth") Exp_none;
    define "GetConversationSummary" "getConversationSummary"
      (Untagged_params
         [ [ req "rolloutPath" ]; [ req "conversationId" ] ])
      Scope_none Exp_none;
    define "FuzzyFileSearchSessionUpdate" "fuzzyFileSearch/sessionUpdate"
      (Object_specs [ req "sessionId"; req "query" ])
      (Scope_fuzzy_session "sessionId")
      (Exp_reason "fuzzyFileSearch/sessionUpdate") ]

let server_definitions =
  [ define "CommandExecutionRequestApproval"
      "item/commandExecution/requestApproval" Pass_object Scope_none Exp_none;
    define "McpServerElicitationRequest" "mcpServer/elicitation/request"
      (Flatten_tagged_params
         (elicitation_base_specs, "mode", elicitation_variants))
      Scope_none Exp_none;
    define "ChatgptAuthTokensRefresh" "account/chatgptAuthTokens/refresh"
      (Object_specs [ req "reason"; opt "previousAccountId" ]) Scope_none
      Exp_none;
    define "AttestationGenerate" "attestation/generate" (Object_specs [])
      Scope_none Exp_none;
    define "ExecCommandApproval" "execCommandApproval"
      (Object_specs
         [ req "conversationId";
           req "callId";
           opt "approvalId";
           req "command";
           req "cwd";
           opt "reason";
           req "parsedCmd" ])
      Scope_none Exp_none ]

let notification_definitions =
  [ define "ThreadStatusChanged" "thread/status/changed"
      (Object_specs [ req "threadId"; req "status" ]) Scope_none Exp_none;
    define "ThreadGoalUpdated" "thread/goal/updated"
      (Object_specs
         [ req "threadId";
           opt "turnId";
           nested_req "goal" thread_goal_specs ])
      Scope_none Exp_none;
    define "ThreadGoalCleared" "thread/goal/cleared"
      (Object_specs [ req "threadId" ]) Scope_none Exp_none;
    define "ThreadSettingsUpdated" "thread/settings/updated"
      (Object_specs [ req "threadId"; req "threadSettings" ]) Scope_none
      (Exp_reason "thread/settings/updated");
    define "TurnModerationMetadata" "turn/moderationMetadata"
      (Object_specs [ req "threadId"; req "turnId"; req_value "metadata" ])
      Scope_none (Exp_reason "turn/moderationMetadata");
    define "ModelSafetyBufferingUpdated" "model/safetyBuffering/updated"
      (Object_specs
         [ req "threadId";
           req "turnId";
           req "model";
           req "useCases";
           req "reasons";
           req "showBufferingUi";
           opt "fasterModel" ])
      Scope_none Exp_none;
    define "ThreadRealtimeStarted" "thread/realtime/started"
      (Object_specs
         [ req "threadId"; opt "realtimeSessionId"; req "version" ])
      Scope_none (Exp_reason "thread/realtime/started");
    define "ThreadRealtimeOutputAudioDelta"
      "thread/realtime/outputAudio/delta"
      (Object_specs
         [ req "threadId";
           nested_req "audio"
             [ req "data";
               req "sampleRate";
               req "numChannels";
               opt "samplesPerChannel";
               opt "itemId" ] ])
      Scope_none (Exp_reason "thread/realtime/outputAudio/delta") ]

let find_definition definitions variant =
  List.find_opt (fun def -> def.def_variant = variant) definitions

let find_definition_by_method definitions method_ =
  List.find_opt (fun def -> def.def_method = method_) definitions

(* Normalize the params slot of an envelope. [params] is the raw
   presence: None = field omitted, Some json = present (possibly
   null). Returns the normalized presence to render. *)
let normalize_params kind params =
  match (kind, params) with
  | Unit_optional, None -> Ok None
  | Unit_optional, Some J.Null -> Ok None
  | Unit_optional, Some _ ->
      Error "invalid type: map, expected unit"
  | Nullable_object _, None -> Ok None
  | Nullable_object _, Some J.Null -> Ok None
  | Nullable_object specs, Some json ->
      let* normalized = normalize_specs specs json in
      Ok (Some normalized)
  | Object_specs _, None -> Error "missing field `params`"
  | Object_specs specs, Some json ->
      let* normalized = normalize_specs specs json in
      Ok (Some normalized)
  | Tagged_params _, None -> Error "missing field `params`"
  | Tagged_params (tag, variants), Some json ->
      let* normalized = normalize_tagged tag variants json in
      Ok (Some normalized)
  | Untagged_params _, None -> Error "missing field `params`"
  | Untagged_params variants, Some json ->
      let* normalized = normalize_untagged variants json in
      Ok (Some normalized)
  | Flatten_tagged_params _, None -> Error "missing field `params`"
  | Flatten_tagged_params (base, tag, variants), Some json ->
      let* normalized = normalize_flatten_tagged base tag variants json in
      Ok (Some normalized)
  | Pass_object, None -> Error "missing field `params`"
  | Pass_object, Some (J.Object _ as json) -> Ok (Some json)
  | Pass_object, Some J.Null ->
      Error "invalid type: null, expected struct"
  | Pass_object, Some _ -> Error "invalid type, expected struct"

(* ---- client request ---- *)

type client_request = {
  cr_variant : string;
  cr_id : request_id;
  cr_params : J.t option;
}

let make_client_request variant id params =
  match find_definition client_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some def ->
      let* normalized = normalize_params def.def_params params in
      Ok { cr_variant = variant; cr_id = id; cr_params = normalized }

let client_request_definition request =
  find_definition client_definitions request.cr_variant

let client_request_id request = request.cr_id

let client_request_method_name request =
  match client_request_definition request with
  | Some def -> def.def_method
  | None -> ""

let envelope_to_json method_ id params =
  J.obj
    [ ("method", J.some (J.String method_));
      ("id", J.some (request_id_to_json id));
      ("params", params) ]

let client_request_to_json request =
  envelope_to_json (client_request_method_name request) request.cr_id
    request.cr_params

let string_param params name =
  match params with
  | Some json -> (
      match J.find name json with Some (J.String s) -> Some s | _ -> None)
  | None -> None

let client_request_serialization_scope request =
  match client_request_definition request with
  | None -> None
  | Some def -> (
      let params = request.cr_params in
      match def.def_scope with
      | Scope_none -> None
      | Scope_global key -> Some (Global key)
      | Scope_global_shared_read key -> Some (Global_shared_read key)
      | Scope_thread field -> (
          match string_param params field with
          | Some thread_id -> Some (Thread thread_id)
          | None -> None)
      | Scope_optional_thread field -> (
          match string_param params field with
          | Some thread_id -> Some (Thread thread_id)
          | None -> None)
      | Scope_thread_or_path (thread_field, path_field) -> (
          match string_param params thread_field with
          | Some thread_id when thread_id <> "" -> Some (Thread thread_id)
          | _ -> (
              match string_param params path_field with
              | Some path -> Some (Thread_path path)
              | None ->
                  Some
                    (Thread
                       (Option.value (string_param params thread_field)
                          ~default:""))))
      | Scope_optional_command_process field -> (
          match string_param params field with
          | Some process_id -> Some (Command_exec_process process_id)
          | None -> None)
      | Scope_command_process field -> (
          match string_param params field with
          | Some process_id -> Some (Command_exec_process process_id)
          | None -> None)
      | Scope_process_handle field -> (
          match string_param params field with
          | Some handle -> Some (Process handle)
          | None -> None)
      | Scope_fuzzy_session field -> (
          match string_param params field with
          | Some session_id -> Some (Fuzzy_file_search_session session_id)
          | None -> None)
      | Scope_fs_watch field -> (
          match string_param params field with
          | Some watch_id -> Some (Fs_watch watch_id)
          | None -> None)
      | Scope_mcp_oauth field -> (
          match string_param params field with
          | Some server_name -> Some (Mcp_oauth server_name)
          | None -> None))

let experimental_reason_of definition params =
  match definition.def_experimental with
  | Exp_none -> None
  | Exp_reason reason -> Some reason
  | Exp_inspect_fields fields ->
      List.find_map
        (fun (field, reason) ->
          match params with
          | Some json -> (
              match J.find field json with
              | Some J.Null | None -> None
              | Some _ -> Some reason)
          | None -> None)
        fields
  | Exp_inspect_login_tag -> (
      match string_param params "type" with
      | Some tag -> List.assoc_opt tag login_account_experimental_reasons
      | None -> None)
  | Exp_inspect_granular_approval -> (
      (* AskForApproval::Granular carries
         #[experimental("askForApproval.granular")]; the params
         approvalPolicy field is #[experimental(nested)]. *)
      match params with
      | Some json -> (
          match J.find "approvalPolicy" json with
          | Some (J.Object fields) when List.mem_assoc "granular" fields ->
              Some "askForApproval.granular"
          | _ -> None)
      | None -> None)

let client_request_experimental_reason request =
  match client_request_definition request with
  | None -> None
  | Some def -> experimental_reason_of def request.cr_params

let envelope_duplicate json names =
  List.find_opt (fun name -> count_field name json > 1) names

let client_request_of_json json =
  match envelope_duplicate json [ "method"; "id"; "params" ] with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> (
  match (J.find "method" json, J.find "id" json) with
  | Some (J.String method_), Some id_json -> (
      match find_definition_by_method client_definitions method_ with
      | None ->
          Error
            ("unknown variant `" ^ method_
           ^ "`, expected one of the client request methods")
      | Some def ->
          let* id = request_id_of_json id_json in
          make_client_request def.def_variant id (J.find "params" json))
  | _ -> Error "missing field `method` or `id`")

(* TryFrom<JSONRPCRequest>: trace dropped, params inserted only
   when present, then the serde enum decode runs. *)
type jsonrpc_request = {
  jr_id : request_id;
  jr_method : string;
  jr_params : J.t option;
  jr_trace : J.t option;
}

let jsonrpc_request_to_json request =
  J.obj
    [ ("id", J.some (request_id_to_json request.jr_id));
      ("method", J.some (J.String request.jr_method));
      ("params", request.jr_params);
      ("trace", request.jr_trace) ]

let client_request_try_from_jsonrpc request =
  let map =
    J.obj
      [ ("id", J.some (request_id_to_json request.jr_id));
        ("method", J.some (J.String request.jr_method));
        ("params", request.jr_params) ]
  in
  client_request_of_json map

(* The through-JSON path: serialize the JSONRPCRequest (trace
   included) and decode the ClientRequest enum from it. *)
let client_request_decode_through_json request =
  client_request_of_json (jsonrpc_request_to_json request)

(* Debug rendering redacts credential fields (RedactedString). *)
let sensitive_keys =
  [ "authBearerToken"; "apiKey"; "accessToken"; "secretAccessKey";
    "sessionToken" ]

let rec redact_json = function
  | J.Object fields ->
      J.Object
        (List.map
           (fun (key, value) ->
             if List.mem key sensitive_keys then
               (key, J.String "<redacted>")
             else (key, redact_json value))
           fields)
  | J.Array items -> J.Array (List.map redact_json items)
  | other -> other

let client_request_debug request =
  request.cr_variant ^ " "
  ^ J.to_string (redact_json (client_request_to_json request))

(* ---- server request / response ---- *)

type server_request = {
  sr_variant : string;
  sr_id : request_id;
  sr_params : J.t option;
}

type server_request_payload = {
  srp_variant : string;
  srp_params : J.t option;
}

let make_server_request variant id params =
  match find_definition server_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some def ->
      let* normalized = normalize_params def.def_params params in
      Ok { sr_variant = variant; sr_id = id; sr_params = normalized }

let make_server_request_payload variant params =
  match find_definition server_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some def ->
      let* normalized = normalize_params def.def_params params in
      Ok { srp_variant = variant; srp_params = normalized }

let server_request_payload_request_with_id payload id =
  { sr_variant = payload.srp_variant;
    sr_id = id;
    sr_params = payload.srp_params }

let server_request_id request = request.sr_id

let server_request_method request =
  match find_definition server_definitions request.sr_variant with
  | Some def -> def.def_method
  | None -> ""

let server_request_to_json request =
  envelope_to_json (server_request_method request) request.sr_id
    request.sr_params

type server_response = {
  srv_variant : string;
  srv_id : request_id;
  srv_response : J.t;
}

let server_response_specs = function
  | "CommandExecutionRequestApproval" -> [ req "decision" ]
  | _ -> []

let make_server_response variant id response =
  match find_definition server_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some _ ->
      let* normalized =
        normalize_specs (server_response_specs variant) response
      in
      Ok { srv_variant = variant; srv_id = id; srv_response = normalized }

let server_response_id response = response.srv_id

let server_response_method response =
  match find_definition server_definitions response.srv_variant with
  | Some def -> def.def_method
  | None -> ""

let server_response_to_json response =
  J.obj
    [ ("method", J.some (J.String (server_response_method response)));
      ("id", J.some (request_id_to_json response.srv_id));
      ("response", J.some response.srv_response) ]

(* CommandExecutionRequestApprovalParams experimental field. *)
let command_execution_request_approval_params_experimental_reason params =
  match J.find "additionalPermissions" params with
  | Some J.Null | None -> None
  | Some _ ->
      Some "item/commandExecution/requestApproval.additionalPermissions"

(* ---- client response ---- *)

type client_response = {
  cres_variant : string;
  cres_id : request_id;
  cres_response : J.t;
}

let client_response_specs = function
  | "ThreadStart" -> thread_start_response_specs
  | _ -> []

let make_client_response variant id response =
  match find_definition client_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some _ ->
      let* normalized =
        normalize_specs (client_response_specs variant) response
      in
      Ok { cres_variant = variant; cres_id = id; cres_response = normalized }

let client_response_id response = response.cres_id

let client_response_method response =
  match find_definition client_definitions response.cres_variant with
  | Some def -> def.def_method
  | None -> ""

let client_response_to_json response =
  J.obj
    [ ("method", J.some (J.String (client_response_method response)));
      ("id", J.some (request_id_to_json response.cres_id));
      ("response", J.some response.cres_response) ]

(* ---- notifications ---- *)

type server_notification = {
  sn_variant : string;
  sn_params : J.t option;
}

let make_server_notification variant params =
  match find_definition notification_definitions variant with
  | None -> Error ("unknown variant `" ^ variant ^ "`")
  | Some def ->
      let* normalized = normalize_params def.def_params (Some params) in
      Ok { sn_variant = variant; sn_params = normalized }

let server_notification_method notification =
  match find_definition notification_definitions notification.sn_variant with
  | Some def -> def.def_method
  | None -> ""

let server_notification_to_json notification =
  J.obj
    [ ("method", J.some (J.String (server_notification_method notification)));
      ("params", notification.sn_params) ]

let server_notification_to_params notification =
  Option.value notification.sn_params ~default:J.Null

let server_notification_experimental_reason notification =
  match find_definition notification_definitions notification.sn_variant with
  | None -> None
  | Some def -> experimental_reason_of def notification.sn_params

(* ClientNotification::Initialized is a unit variant: method only,
   no params field. *)
let client_notification_initialized_to_json =
  J.obj [ ("method", J.some (J.String "initialized")) ]

(* ---- wire decoders for server envelopes (round 75) ----
   Upstream ServerRequest / ServerResponse are internally
   tagged {method,id,params} / {method,id,response} and
   ServerNotification is adjacently tagged {method,params};
   duplicate known envelope fields error, unknown fields are
   ignored, unknown methods are unknown variants. *)

let server_request_of_json json =
  match envelope_duplicate json [ "method"; "id"; "params" ] with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> (
      match (J.find "method" json, J.find "id" json) with
      | Some (J.String method_), Some id_json -> (
          match find_definition_by_method server_definitions method_ with
          | None -> Error ("unknown variant `" ^ method_ ^ "`")
          | Some def ->
              let* id = request_id_of_json id_json in
              make_server_request def.def_variant id (J.find "params" json))
      | _ -> Error "missing field `method` or `id`")

let server_response_of_json json =
  match envelope_duplicate json [ "method"; "id"; "response" ] with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> (
      match (J.find "method" json, J.find "id" json, J.find "response" json) with
      | Some (J.String method_), Some id_json, Some response -> (
          match find_definition_by_method server_definitions method_ with
          | None -> Error ("unknown variant `" ^ method_ ^ "`")
          | Some def ->
              let* id = request_id_of_json id_json in
              make_server_response def.def_variant id response)
      | _ -> Error "missing field `method`, `id` or `response`")

let server_notification_of_json json =
  match envelope_duplicate json [ "method"; "params" ] with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> (
      match (J.find "method" json, J.find "params" json) with
      | Some (J.String method_), Some params -> (
          match find_definition_by_method notification_definitions method_ with
          | None -> Error ("unknown variant `" ^ method_ ^ "`")
          | Some def -> make_server_notification def.def_variant params)
      | _ -> Error "missing field `method` or `params`")
