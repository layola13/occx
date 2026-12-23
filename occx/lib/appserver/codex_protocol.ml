(* Core app-server protocol types transcribed from upstream
   (baseline 52baeae):
   - initialize: app-server-protocol/src/protocol/v1.rs
     (InitializeParams / ClientInfo / InitializeCapabilities /
     InitializeResponse)
   - thread/start, thread/resume: protocol/v2/thread.rs
     (ThreadStartParams/Response, ThreadResumeParams/Response),
     Thread object: protocol/v2/thread_data.rs, ThreadStatus:
     protocol/v2/thread.rs
   - turn/start, turn/steer, turn/interrupt, UserInput, TurnStatus:
     protocol/v2/turn.rs; Turn object: protocol/v2/thread_data.rs
   - model/list: protocol/v2/model.rs
   - config/read: protocol/v2/config.rs
   - approval server requests: protocol/v2/item.rs
     (CommandExecutionApprovalDecision, FileChangeApprovalDecision)
   Field names below are the serde camelCase wire names, verbatim.
   Nested enum/object payloads that belong to other tracks (config,
   protocol, provider) stay as raw Codex_json.t here and are marked
   STUB with the upstream type name; the field tables preserve the
   full upstream field inventory so nothing is silently dropped. *)

module J = Codex_json

(* ---------- initialize (v1.rs) ---------- *)

type client_info = { name : string; title : string option; version : string }

(* InitializeCapabilities, field order + wire names verbatim:
   requiredHumanApproval, explicitGatewayOauth, experimentalApi,
   requestAttestation, mcpServerOpenaiFormElicitation,
   optOutNotificationMethods, extensions.  Bool fields default
   false (#[serde(default)]); optOutNotificationMethods/extensions
   are nullable options. *)
type initialize_capabilities = {
  required_human_approval : bool;
  explicit_gateway_oauth : bool;
  experimental_api : bool;
  request_attestation : bool;
  mcp_server_openai_form_elicitation : bool;
  opt_out_notification_methods : string list option;
  extensions : J.t option;
}

let default_capabilities =
  {
    required_human_approval = false;
    explicit_gateway_oauth = false;
    experimental_api = false;
    request_attestation = false;
    mcp_server_openai_form_elicitation = false;
    opt_out_notification_methods = None;
    extensions = None;
  }

type initialize_params = {
  client_info : client_info;
  capabilities : initialize_capabilities;
}

(* Decode like serde: clientInfo.name/version required strings,
   title nullable, capabilities optional.  Error strings mimic the
   serde messages wrapped by message_processor.rs as
   "Invalid request: {err}". *)
let initialize_params_of_json params : (initialize_params, string) result =
  let params = match params with Some p -> p | None -> J.Object [] in
  match J.find "clientInfo" params with
  | None -> Error "missing field `clientInfo`"
  | Some client_info -> (
      match
        ( J.string_field "name" client_info,
          J.string_field "version" client_info )
      with
      | None, _ -> Error "missing field `name`"
      | _, None -> Error "missing field `version`"
      | Some name, Some version ->
          let title =
            match J.find "title" client_info with
            | Some (J.String s) -> Some s
            | _ -> None
          in
          let caps_json =
            match J.find "capabilities" params with
            | Some (J.Object _ as c) -> c
            | _ -> J.Object []
          in
          let bool_field key =
            match J.find key caps_json with
            | Some (J.Bool b) -> b
            | _ -> false
          in
          let opt_out =
            match J.find "optOutNotificationMethods" caps_json with
            | Some (J.Array items) ->
                Some
                  (List.filter_map
                     (function J.String s -> Some s | _ -> None)
                     items)
            | _ -> None
          in
          let extensions =
            match J.find "extensions" caps_json with
            | Some (J.Object _ as e) -> Some e
            | _ -> None
          in
          Ok
            {
              client_info = { name; title; version };
              capabilities =
                {
                  required_human_approval = bool_field "requiredHumanApproval";
                  explicit_gateway_oauth = bool_field "explicitGatewayOauth";
                  experimental_api = bool_field "experimentalApi";
                  request_attestation = bool_field "requestAttestation";
                  mcp_server_openai_form_elicitation =
                    bool_field "mcpServerOpenaiFormElicitation";
                  opt_out_notification_methods = opt_out;
                  extensions;
                };
            })

(* InitializeResponse { userAgent, codexHome, platformFamily,
   platformOs } -- platform values are Rust std::env::consts::FAMILY
   / OS ("unix"/"linux" here), per initialize_processor.rs. *)
type initialize_response = {
  user_agent : string;
  codex_home : string;
  platform_family : string;
  platform_os : string;
}

let initialize_response_to_json r =
  J.Object
    [
      ("userAgent", J.String r.user_agent);
      ("codexHome", J.String r.codex_home);
      ("platformFamily", J.String r.platform_family);
      ("platformOs", J.String r.platform_os);
    ]

(* ---------- field inventories (verbatim wire names) ---------- *)

(* v2/thread.rs ThreadStartParams *)
let thread_start_params_fields =
  [
    "useSearchMcp"; "model"; "modelProvider";
    "allowProviderModelFallback"; "serviceTier"; "cwd";
    "disableImplicitProjectTrust"; "runtimeWorkspaceRoots";
    "approvalPolicy"; "approvalsReviewer"; "sandbox"; "permissions";
    "config"; "serviceName"; "baseInstructions";
    "developerInstructions"; "personality"; "multiAgentMode";
    "ephemeral"; "historyMode"; "sessionStartSource"; "threadSource";
    "projectId"; "daybreakEnabled"; "daybreakProgramPropagationEnrolled";
    "environments"; "isolatedDynamicTools"; "dynamicTools";
    "selectedCapabilityRoots"; "mockExperimentalField";
    "experimentalRawEvents";
  ]

(* v2/thread.rs ThreadStartResponse *)
let thread_start_response_fields =
  [
    "isolatedDynamicTools"; "thread"; "model"; "modelProvider";
    "serviceTier"; "disabledPluginIds"; "cwd"; "runtimeWorkspaceRoots";
    "instructionSources"; "approvalPolicy"; "approvalsReviewer";
    "sandbox"; "activePermissionProfile"; "reasoningEffort";
    "multiAgentMode";
  ]

(* v2/thread.rs ThreadResumeParams (threadId required) *)
let thread_resume_params_fields =
  [
    "useSearchMcp"; "threadId"; "history"; "path"; "model";
    "modelProvider"; "serviceTier"; "cwd"; "runtimeWorkspaceRoots";
    "approvalPolicy"; "approvalsReviewer"; "sandbox"; "permissions";
    "config"; "baseInstructions"; "developerInstructions";
    "personality"; "excludeTurns"; "initialTurnsPage";
  ]

(* v2/thread.rs ThreadResumeResponse *)
let thread_resume_response_fields =
  [
    "thread"; "model"; "modelProvider"; "serviceTier";
    "disabledPluginIds"; "cwd"; "runtimeWorkspaceRoots";
    "instructionSources"; "approvalPolicy"; "approvalsReviewer";
    "sandbox"; "activePermissionProfile"; "reasoningEffort";
    "collaborationMode"; "multiAgentMode"; "initialTurnsPage";
    "turnsBackwardsCursor"; "itemsBackwardsCursor"; "itemsRevision";
  ]

(* v2/thread_data.rs Thread *)
let thread_fields =
  [
    "id"; "environments"; "extra"; "sessionId"; "forkedFromId";
    "attachedToThreadId"; "parentThreadId"; "preview"; "ephemeral";
    "section"; "sectionEnteredAt"; "projectId"; "historyMode";
    "modelProvider"; "model"; "reasoningEffort"; "createdAt";
    "updatedAt"; "recencyAt"; "status"; "path"; "cwd"; "cliVersion";
    "originator"; "source"; "canAcceptDirectInput"; "threadSource";
    "agentNickname"; "agentRole"; "gitInfo"; "name"; "daybreakEnabled";
    "daybreakProgramPropagationEnrolled"; "turns";
  ]

(* v2/turn.rs TurnStartParams (threadId + input required) *)
let turn_start_params_fields =
  [
    "threadId"; "disabledPluginIds"; "clientUserMessageId"; "input";
    "turnTrigger"; "parentTurnId"; "rootTurnId"; "toolOutput";
    "responsesapiClientMetadata"; "responsesapiClientMetadataPatch";
    "additionalContext"; "environments"; "cwd"; "runtimeWorkspaceRoots";
    "approvalPolicy"; "approvalsReviewer"; "sandboxPolicy";
    "permissions"; "model"; "serviceTier"; "serviceTierForTurn";
    "effort"; "summary"; "personality"; "outputSchema";
    "collaborationMode"; "multiAgentMode"; "cyberAccessProgram";
  ]

(* v2/turn.rs TurnSteerParams (threadId + input + expectedTurnId) *)
let turn_steer_params_fields =
  [
    "threadId"; "clientUserMessageId"; "input";
    "responsesapiClientMetadata"; "responsesapiClientMetadataPatch";
    "additionalContext"; "expectedTurnId";
  ]

(* v2/thread_data.rs Turn *)
let turn_fields =
  [
    "id"; "clientTurnId"; "rootTurnId"; "items"; "itemsView"; "status";
    "error"; "startedAt"; "completedAt"; "durationMs";
  ]

(* v2/model.rs ModelListParams / ModelListResponse / Model *)
let model_list_params_fields =
  [ "modelProvider"; "cursor"; "limit"; "includeHidden" ]

let model_list_response_fields = [ "data"; "nextCursor" ]

let model_fields =
  [
    "id"; "model"; "upgrade"; "upgradeInfo"; "availabilityNux";
    "displayName"; "description"; "modelSpecialty"; "hidden";
    "supportedReasoningEfforts"; "defaultReasoningEffort";
    "inputModalities"; "supportsPersonality"; "multiAgentVersion";
    "additionalSpeedTiers"; "serviceTiers"; "defaultServiceTier";
    "availableAccessPrograms"; "isDefault";
  ]

(* v2/config.rs ConfigReadParams / ConfigReadResponse *)
let config_read_params_fields = [ "includeLayers"; "excludeOrigins"; "cwd" ]
let config_read_response_fields = [ "config"; "origins"; "layers" ]

(* v2/config.rs Config (flattened [additional] map follows these) *)
let config_fields =
  [
    "model"; "reviewModel"; "modelContextWindow";
    "modelAutoCompactTokenLimit"; "modelAutoCompactTokenLimitScope";
    "modelProvider"; "approvalPolicy"; "approvalsReviewer";
    "sandboxMode"; "sandboxWorkspaceWrite"; "forcedChatgptWorkspaceId";
    "forcedLoginMethod"; "webSearch"; "tools"; "instructions";
    "developerInstructions"; "compactPrompt"; "modelReasoningEffort";
    "modelReasoningSummary"; "modelVerbosity"; "serviceTier";
    "analytics"; "apps"; "browserUse"; "computerUse"; "desktop";
  ]

(* ---------- UserInput (v2/turn.rs, #[serde(tag="type",
   rename_all="camelCase")]) ---------- *)

type user_input =
  | Text of { text : string; text_elements : J.t list }
  | Image of { url : string option; file_id : string option; detail : J.t }
  | Local_image of { path : string; detail : J.t }
  | Audio of { url : string option; file_id : string option }
  | Local_audio of { path : string }
  | Skill of { name : string; path : string }
  | Mention of { name : string; path : string }

let user_input_of_json json : (user_input, string) result =
  match J.string_field "type" json with
  | Some "text" -> (
      match J.string_field "text" json with
      | Some text ->
          let text_elements =
            match J.find "textElements" json with
            | Some (J.Array items) -> items
            | _ -> []
          in
          Ok (Text { text; text_elements })
      | None -> Error "missing field `text`")
  | Some "image" ->
      Ok
        (Image
           {
             url = J.string_field "url" json;
             file_id = J.string_field "fileId" json;
             detail =
               (match J.find "detail" json with Some d -> d | None -> J.Null);
           })
  | Some "localImage" -> (
      match J.string_field "path" json with
      | Some path ->
          Ok
            (Local_image
               {
                 path;
                 detail =
                   (match J.find "detail" json with
                   | Some d -> d
                   | None -> J.Null);
               })
      | None -> Error "missing field `path`")
  | Some "audio" ->
      Ok
        (Audio
           {
             url = J.string_field "url" json;
             file_id = J.string_field "fileId" json;
           })
  | Some "localAudio" -> (
      match J.string_field "path" json with
      | Some path -> Ok (Local_audio { path })
      | None -> Error "missing field `path`")
  | Some "skill" -> (
      match (J.string_field "name" json, J.string_field "path" json) with
      | Some name, Some path -> Ok (Skill { name; path })
      | None, _ -> Error "missing field `name`"
      | _, None -> Error "missing field `path`")
  | Some "mention" -> (
      match (J.string_field "name" json, J.string_field "path" json) with
      | Some name, Some path -> Ok (Mention { name; path })
      | None, _ -> Error "missing field `name`"
      | _, None -> Error "missing field `path`")
  | Some other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `text`, `image`, \
            `localImage`, `audio`, `localAudio`, `skill`, `mention`"
           other)
  | None -> Error "missing field `type`"

(* ---------- core params decoding (dispatch skeleton) ---------- *)

(* STUB: nested payload types (AskForApproval, SandboxMode,
   Personality, DynamicToolSpec, ...) belong to the protocol/config
   tracks; they are carried as raw JSON in [raw] until those types
   land.  Upstream: v2/thread.rs ThreadStartParams. *)
type thread_start_params = {
  model : string option;
  model_provider : string option;
  cwd : string option;
  ephemeral : bool option;
  raw : J.t;
}

let thread_start_params_of_json params =
  let params = match params with Some p -> p | None -> J.Object [] in
  {
    model = J.string_field "model" params;
    model_provider = J.string_field "modelProvider" params;
    cwd = J.string_field "cwd" params;
    ephemeral = J.bool_field "ephemeral" params;
    raw = params;
  }

type thread_resume_params = {
  thread_id : string;
  path : string option;
  model : string option;
  cwd : string option;
  exclude_turns : bool;
  raw : J.t;
}

let thread_resume_params_of_json params
    : (thread_resume_params, string) result =
  let params = match params with Some p -> p | None -> J.Object [] in
  match J.string_field "threadId" params with
  | None -> Error "missing field `threadId`"
  | Some thread_id ->
      Ok
        {
          thread_id;
          path = J.string_field "path" params;
          model = J.string_field "model" params;
          cwd = J.string_field "cwd" params;
          exclude_turns =
            (match J.bool_field "excludeTurns" params with
            | Some b -> b
            | None -> false);
          raw = params;
        }

type turn_start_params = {
  thread_id : string;
  client_user_message_id : string option;
  input : user_input list;
  model : string option;
  raw : J.t;
}

let decode_input params : (user_input list, string) result =
  match J.find "input" params with
  | None -> Error "missing field `input`"
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match user_input_of_json item with
            | Ok u -> go (u :: acc) rest
            | Error e -> Error e)
      in
      go [] items
  | Some _ -> Error "invalid type: expected a sequence"

let turn_start_params_of_json params : (turn_start_params, string) result =
  let params = match params with Some p -> p | None -> J.Object [] in
  match J.string_field "threadId" params with
  | None -> Error "missing field `threadId`"
  | Some thread_id -> (
      match decode_input params with
      | Error e -> Error e
      | Ok input ->
          Ok
            {
              thread_id;
              client_user_message_id =
                J.string_field "clientUserMessageId" params;
              input;
              model = J.string_field "model" params;
              raw = params;
            })

type turn_steer_params = {
  thread_id : string;
  input : user_input list;
  expected_turn_id : string;
  raw : J.t;
}

let turn_steer_params_of_json params : (turn_steer_params, string) result =
  let params = match params with Some p -> p | None -> J.Object [] in
  match
    (J.string_field "threadId" params, J.string_field "expectedTurnId" params)
  with
  | None, _ -> Error "missing field `threadId`"
  | _, None -> Error "missing field `expectedTurnId`"
  | Some thread_id, Some expected_turn_id -> (
      match decode_input params with
      | Error e -> Error e
      | Ok input -> Ok { thread_id; input; expected_turn_id; raw = params })

(* TurnInterruptParams { threadId, turnId }; response is {} *)
type turn_interrupt_params = { thread_id : string; turn_id : string }

let turn_interrupt_params_of_json params
    : (turn_interrupt_params, string) result =
  let params = match params with Some p -> p | None -> J.Object [] in
  match (J.string_field "threadId" params, J.string_field "turnId" params) with
  | None, _ -> Error "missing field `threadId`"
  | _, None -> Error "missing field `turnId`"
  | Some thread_id, Some turn_id -> Ok { thread_id; turn_id }

type model_list_params = {
  model_provider : string option;
  cursor : string option;
  limit : int option;
  include_hidden : bool option;
}

let model_list_params_of_json params =
  let params = match params with Some p -> p | None -> J.Object [] in
  {
    model_provider = J.string_field "modelProvider" params;
    cursor = J.string_field "cursor" params;
    limit =
      (match J.find "limit" params with
      | Some v -> J.as_int v
      | None -> None);
    include_hidden = J.bool_field "includeHidden" params;
  }

type config_read_params = {
  include_layers : bool;
  exclude_origins : bool option;
  cwd : string option;
}

let config_read_params_of_json params =
  let params = match params with Some p -> p | None -> J.Object [] in
  {
    include_layers =
      (match J.bool_field "includeLayers" params with
      | Some b -> b
      | None -> false);
    exclude_origins = J.bool_field "excludeOrigins" params;
    cwd = J.string_field "cwd" params;
  }

(* ---------- Thread / Turn skeleton encoders ---------- *)

(* ThreadStatus (v2/thread.rs): notLoaded | idle | systemError |
   active{activeFlags:[waitingOnApproval|waitingOnUserInput]}.
   STUB: verify activeFlags variant list against thread.rs when the
   thread lifecycle lands (OCCX-038). *)
let thread_status_idle = J.Object [ ("type", J.String "idle") ]
let thread_status_not_loaded = J.Object [ ("type", J.String "notLoaded") ]

(* TurnStatus (v2/turn.rs): completed | interrupted | failed |
   inProgress (serde rename_all camelCase, plain string). *)
let turn_status_to_json = function
  | `Completed -> J.String "completed"
  | `Interrupted -> J.String "interrupted"
  | `Failed -> J.String "failed"
  | `In_progress -> J.String "inProgress"

(* Skeleton Thread object with every upstream field present.
   STUB: source is the SessionSource default "vscode"
   (protocol/src/protocol.rs, serde rename_all lowercase; variants
   cli/vscode/exec/mcp/custom/internal/subAgent/unknown) and
   historyMode the ThreadHistoryMode default "legacy" until the
   core thread store lands (OCCX-008/038). *)
let thread_to_json ~id ~session_id ~model_provider ~model ~cwd ~cli_version
    ~created_at ~updated_at ~status ~ephemeral ~preview =
  J.Object
    [
      ("id", J.String id);
      ("environments", J.Null);
      ("extra", J.Null);
      ("sessionId", J.String session_id);
      ("forkedFromId", J.Null);
      ("attachedToThreadId", J.Null);
      ("parentThreadId", J.Null);
      ("preview", J.String preview);
      ("ephemeral", J.Bool ephemeral);
      ("section", J.Null);
      ("sectionEnteredAt", J.Null);
      ("projectId", J.Null);
      ("historyMode", J.String "legacy");
      ("modelProvider", J.String model_provider);
      ("model", J.opt_string model);
      ("reasoningEffort", J.Null);
      ("createdAt", J.int created_at);
      ("updatedAt", J.int updated_at);
      ("recencyAt", J.Null);
      ("status", status);
      ("path", J.Null);
      ("cwd", J.String cwd);
      ("cliVersion", J.String cli_version);
      ("originator", J.Null);
      ("source", J.String "vscode");
      ("canAcceptDirectInput", J.Null);
      ("threadSource", J.Null);
      ("agentNickname", J.Null);
      ("agentRole", J.Null);
      ("gitInfo", J.Null);
      ("name", J.Null);
      ("daybreakEnabled", J.Null);
      ("daybreakProgramPropagationEnrolled", J.Null);
      ("turns", J.Array []);
    ]

let turn_to_json ~id ~status ~started_at =
  J.Object
    [
      ("id", J.String id);
      ("clientTurnId", J.Null);
      ("rootTurnId", J.Null);
      ("items", J.Array []);
      ("itemsView", J.String "full");
      ("status", turn_status_to_json status);
      ("error", J.Null);
      ("startedAt", J.opt_string None);
      ("completedAt", J.Null);
      ("durationMs", J.Null);
    ]
  |> fun json ->
  (* startedAt is Option<i64> seconds; patch in the real value *)
  match json with
  | J.Object fields ->
      J.Object
        (List.map
           (fun (k, v) ->
             if k = "startedAt" then
               ( k,
                 match started_at with
                 | Some n -> J.int n
                 | None -> J.Null )
             else (k, v))
           fields)
  | other -> other

(* ---------- approval server-request decisions (v2/item.rs) ---------- *)

(* CommandExecutionApprovalDecision wire values (serde camelCase):
   accept, acceptForSession,
   acceptWithExecpolicyAmendment{execpolicyAmendment},
   applyNetworkPolicyAmendment{networkPolicyAmendment}, decline,
   cancel. *)
let command_execution_approval_decisions =
  [
    "accept"; "acceptForSession"; "acceptWithExecpolicyAmendment";
    "applyNetworkPolicyAmendment"; "decline"; "cancel";
  ]

(* FileChangeApprovalDecision: accept, acceptForSession, decline,
   cancel. *)
let file_change_approval_decisions =
  [ "accept"; "acceptForSession"; "decline"; "cancel" ]
