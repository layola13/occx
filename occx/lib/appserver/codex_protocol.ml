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
   Nested payloads are typed at the end of this file (deep round:
   AskForApproval/SandboxMode/ApprovalsReviewer/Personality/
   WebSearchMode/ReasoningEffort/MultiAgentMode/ThreadStatus/
   SessionSource/ThreadHistoryMode/NetworkAccess); remaining raw
   Codex_json.t fields preserve the full upstream field inventory
   so nothing is silently dropped. *)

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

(* v2/config.rs Config: #[serde(rename_all = "snake_case")] --
   the typed prefix is snake_case on the wire, then the flattened
   [additional] map (config.toml keys verbatim) follows. *)
let config_fields =
  [
    "model"; "review_model"; "model_context_window";
    "model_auto_compact_token_limit";
    "model_auto_compact_token_limit_scope"; "model_provider";
    "approval_policy"; "approvals_reviewer"; "sandbox_mode";
    "sandbox_workspace_write"; "forced_chatgpt_workspace_id";
    "forced_login_method"; "web_search"; "tools"; "instructions";
    "developer_instructions"; "compact_prompt";
    "model_reasoning_effort"; "model_reasoning_summary";
    "model_verbosity"; "service_tier"; "analytics"; "apps";
    "browser_use"; "computer_use"; "desktop";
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

(* Nested payload types are typed below (deep round) and decoded
   by [thread_start_nested_of_json]; [raw] keeps the full params
   for fields owned by other tracks (DynamicToolSpec etc.).
   Upstream: v2/thread.rs ThreadStartParams. *)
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
   Typed form + codec at the end of this file (deep round,
   verified against v2/thread.rs ThreadActiveFlag). *)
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
   source is the SessionSource default "vscode" and historyMode
   the ThreadHistoryMode default "legacy" (typed codecs at the
   end of this file, deep round). *)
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

(* ---------- nested payload types, typed (deep round) ----------
   Upstream: protocol/src/protocol.rs (AskForApproval,
   GranularApprovalConfig, NetworkAccess, SandboxPolicy core shape,
   ThreadHistoryMode, SessionSource), protocol/src/config_types.rs
   (SandboxMode, ApprovalsReviewer, Personality, WebSearchMode,
   MultiAgentMode), protocol/src/openai_models.rs (ReasoningEffort),
   app-server-protocol v2/thread.rs (ThreadStatus/ThreadActiveFlag),
   v2/thread_data.rs (SessionSource wire), v2/permissions.rs
   (SandboxPolicy wire; full permissions module in codex_appserver_permissions_history_account_semantics.ml).
   Serde spellings verbatim; unknown variants produce the serde
   unknown-variant message shape used elsewhere in this file.
   Reuse note: no ococ equivalent (opencode permission modes carry
   opencode semantics, lion criterion: re-transcribe). *)

type granular_approval_config = {
  sandbox_approval : bool;
  rules : bool;
  skill_approval : bool; (* #[serde(default)] *)
  request_permissions : bool; (* #[serde(default)] *)
  mcp_elicitations : bool;
}

(* GranularApprovalConfig fields are snake_case on the wire (no
   rename_all on the struct).  sandbox_approval/rules/
   mcp_elicitations are required; skill_approval and
   request_permissions default false. *)
let granular_of_json json : (granular_approval_config, string) result =
  let required name =
    match J.bool_field name json with
    | Some b -> Ok b
    | None -> Error (Printf.sprintf "missing field `%s`" name)
  in
  match
    ( required "sandbox_approval",
      required "rules",
      required "mcp_elicitations" )
  with
  | Ok sandbox_approval, Ok rules, Ok mcp_elicitations ->
      Ok
        {
          sandbox_approval;
          rules;
          skill_approval =
            Option.value (J.bool_field "skill_approval" json) ~default:false;
          request_permissions =
            Option.value (J.bool_field "request_permissions" json)
              ~default:false;
          mcp_elicitations;
        }
  | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e

let granular_to_json g =
  J.Object
    [
      ("sandbox_approval", J.Bool g.sandbox_approval);
      ("rules", J.Bool g.rules);
      ("skill_approval", J.Bool g.skill_approval);
      ("request_permissions", J.Bool g.request_permissions);
      ("mcp_elicitations", J.Bool g.mcp_elicitations);
    ]

(* AskForApproval: #[serde(rename_all="kebab-case")], UnlessTrusted
   renamed "untrusted", OnRequest alias "on-failure" (decode only),
   Granular is externally tagged: {"granular": {...}}.  Default
   OnRequest. *)
type ask_for_approval =
  | Unless_trusted
  | On_request
  | Granular of granular_approval_config
  | Never

let default_ask_for_approval = On_request

let ask_for_approval_to_json = function
  | Unless_trusted -> J.String "untrusted"
  | On_request -> J.String "on-request"
  | Never -> J.String "never"
  | Granular g -> J.Object [ ("granular", granular_to_json g) ]

let ask_for_approval_of_json json : (ask_for_approval, string) result =
  match json with
  | J.String "untrusted" -> Ok Unless_trusted
  | J.String ("on-request" | "on-failure") -> Ok On_request
  | J.String "never" -> Ok Never
  | J.Object [ ("granular", payload) ] -> (
      match granular_of_json payload with
      | Ok g -> Ok (Granular g)
      | Error e -> Error e)
  | J.String other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `untrusted`, \
            `on-request`, `granular`, `never`"
           other)
  | _ -> Error "invalid type: expected enum AskForApproval"

(* Display/strum spelling: same kebab-case strings; Granular
   displays as "granular" (payload dropped). *)
let ask_for_approval_to_string = function
  | Unless_trusted -> "untrusted"
  | On_request -> "on-request"
  | Granular _ -> "granular"
  | Never -> "never"

(* GranularApprovalConfig::allows_* accessors; non-granular
   policies allow every category to prompt (the prompt decision
   itself is made by the policy, not gated here). *)
let approval_allows_sandbox_approval = function
  | Granular g -> g.sandbox_approval
  | _ -> true

let approval_allows_rules_approval = function
  | Granular g -> g.rules
  | _ -> true

let approval_allows_skill_approval = function
  | Granular g -> g.skill_approval
  | _ -> true

let approval_allows_request_permissions = function
  | Granular g -> g.request_permissions
  | _ -> true

let approval_allows_mcp_elicitations = function
  | Granular g -> g.mcp_elicitations
  | _ -> true

(* SandboxMode (config_types.rs): read-only (default) |
   workspace-write | danger-full-access. *)
type sandbox_mode = Read_only | Workspace_write | Danger_full_access

let default_sandbox_mode = Read_only

let sandbox_mode_to_string = function
  | Read_only -> "read-only"
  | Workspace_write -> "workspace-write"
  | Danger_full_access -> "danger-full-access"

let sandbox_mode_of_string = function
  | "read-only" -> Ok Read_only
  | "workspace-write" -> Ok Workspace_write
  | "danger-full-access" -> Ok Danger_full_access
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `read-only`, \
            `workspace-write`, `danger-full-access`"
           other)

let sandbox_mode_to_json m = J.String (sandbox_mode_to_string m)

let sandbox_mode_of_json = function
  | J.String s -> sandbox_mode_of_string s
  | _ -> Error "invalid type: expected enum SandboxMode"

(* ApprovalsReviewer: "user" (default) | "auto_review", legacy
   alias "guardian_subagent" decodes to AutoReview, never encodes. *)
type approvals_reviewer = Reviewer_user | Reviewer_auto_review

let default_approvals_reviewer = Reviewer_user

let approvals_reviewer_to_string = function
  | Reviewer_user -> "user"
  | Reviewer_auto_review -> "auto_review"

let approvals_reviewer_of_string = function
  | "user" -> Ok Reviewer_user
  | "auto_review" | "guardian_subagent" -> Ok Reviewer_auto_review
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `user` or `auto_review`" other)

(* Personality: lowercase none|friendly|pragmatic (deprecated as a
   style selector upstream, wire shape retained). *)
type personality = Personality_none | Friendly | Pragmatic

let personality_to_string = function
  | Personality_none -> "none"
  | Friendly -> "friendly"
  | Pragmatic -> "pragmatic"

let personality_of_string = function
  | "none" -> Ok Personality_none
  | "friendly" -> Ok Friendly
  | "pragmatic" -> Ok Pragmatic
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `none`, `friendly`, \
            `pragmatic`"
           other)

(* WebSearchMode: disabled|cached (default)|indexed|live,
   restrict_to verbatim: the more restrictive mode wins, in
   Disabled < Cached < Indexed < Live order. *)
type web_search_mode = Search_disabled | Search_cached | Search_indexed | Search_live

let default_web_search_mode = Search_cached

let web_search_mode_to_string = function
  | Search_disabled -> "disabled"
  | Search_cached -> "cached"
  | Search_indexed -> "indexed"
  | Search_live -> "live"

let web_search_mode_of_string = function
  | "disabled" -> Ok Search_disabled
  | "cached" -> Ok Search_cached
  | "indexed" -> Ok Search_indexed
  | "live" -> Ok Search_live
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `disabled`, `cached`, \
            `indexed`, `live`"
           other)

let web_search_restrict_to self requested =
  match (self, requested) with
  | Search_disabled, _ | _, Search_disabled -> Search_disabled
  | Search_cached, _ | _, Search_cached -> Search_cached
  | Search_indexed, _ | _, Search_indexed -> Search_indexed
  | Search_live, Search_live -> Search_live

(* ReasoningEffort: none|minimal|low|medium (default)|high|xhigh|
   max|ultra|persistent, anything else is Custom(String) and
   round-trips verbatim (as_str). *)
type reasoning_effort =
  | Effort_none
  | Effort_minimal
  | Effort_low
  | Effort_medium
  | Effort_high
  | Effort_xhigh
  | Effort_max
  | Effort_ultra
  | Effort_persistent
  | Effort_custom of string

let default_reasoning_effort = Effort_medium

let reasoning_effort_to_string = function
  | Effort_none -> "none"
  | Effort_minimal -> "minimal"
  | Effort_low -> "low"
  | Effort_medium -> "medium"
  | Effort_high -> "high"
  | Effort_xhigh -> "xhigh"
  | Effort_max -> "max"
  | Effort_ultra -> "ultra"
  | Effort_persistent -> "persistent"
  | Effort_custom s -> s

let reasoning_effort_of_string = function
  | "none" -> Effort_none
  | "minimal" -> Effort_minimal
  | "low" -> Effort_low
  | "medium" -> Effort_medium
  | "high" -> Effort_high
  | "xhigh" -> Effort_xhigh
  | "max" -> Effort_max
  | "ultra" -> Effort_ultra
  | "persistent" -> Effort_persistent
  | other -> Effort_custom other

(* MultiAgentMode: camelCase custom(string, externally tagged via
   MultiAgentModeWire) | explicitRequestOnly (default) | proactive.
   The wire form of Custom is {"custom": "..."} like other
   externally-tagged newtype variants. *)
type multi_agent_mode =
  | Multi_agent_custom of string
  | Explicit_request_only
  | Proactive

let default_multi_agent_mode = Explicit_request_only

let multi_agent_mode_to_json = function
  | Multi_agent_custom s -> J.Object [ ("custom", J.String s) ]
  | Explicit_request_only -> J.String "explicitRequestOnly"
  | Proactive -> J.String "proactive"

let multi_agent_mode_of_json = function
  | J.String "explicitRequestOnly" -> Ok Explicit_request_only
  | J.String "proactive" -> Ok Proactive
  | J.Object [ ("custom", J.String s) ] -> Ok (Multi_agent_custom s)
  | J.String other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `custom`, \
            `explicitRequestOnly`, `proactive`"
           other)
  | _ -> Error "invalid type: expected enum MultiAgentMode"

(* ThreadStatus (v2/thread.rs), internally tagged on "type",
   camelCase: notLoaded | idle | systemError |
   active{activeFlags:[waitingOnApproval|waitingOnUserInput]}.
   This replaces the earlier stub note: the activeFlags variant
   list is exactly those two. *)
type thread_active_flag = Waiting_on_approval | Waiting_on_user_input

let thread_active_flag_to_string = function
  | Waiting_on_approval -> "waitingOnApproval"
  | Waiting_on_user_input -> "waitingOnUserInput"

let thread_active_flag_of_string = function
  | "waitingOnApproval" -> Ok Waiting_on_approval
  | "waitingOnUserInput" -> Ok Waiting_on_user_input
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `waitingOnApproval` or \
            `waitingOnUserInput`"
           other)

type thread_status =
  | Status_not_loaded
  | Status_idle
  | Status_system_error
  | Status_active of thread_active_flag list

let thread_status_to_json = function
  | Status_not_loaded -> J.Object [ ("type", J.String "notLoaded") ]
  | Status_idle -> J.Object [ ("type", J.String "idle") ]
  | Status_system_error -> J.Object [ ("type", J.String "systemError") ]
  | Status_active flags ->
      J.Object
        [
          ("type", J.String "active");
          ( "activeFlags",
            J.Array
              (List.map
                 (fun f -> J.String (thread_active_flag_to_string f))
                 flags) );
        ]

let thread_status_of_json json : (thread_status, string) result =
  match J.string_field "type" json with
  | Some "notLoaded" -> Ok Status_not_loaded
  | Some "idle" -> Ok Status_idle
  | Some "systemError" -> Ok Status_system_error
  | Some "active" -> (
      match J.find "activeFlags" json with
      | Some (J.Array items) ->
          let rec go acc = function
            | [] -> Ok (Status_active (List.rev acc))
            | J.String s :: rest -> (
                match thread_active_flag_of_string s with
                | Ok f -> go (f :: acc) rest
                | Error e -> Error e)
            | _ :: _ -> Error "invalid type: expected enum ThreadActiveFlag"
          in
          go [] items
      | _ -> Error "missing field `activeFlags`")
  | Some other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `notLoaded`, `idle`, \
            `systemError`, `active`"
           other)
  | None -> Error "missing field `type`"

(* SessionSource wire (v2/thread_data.rs mirrors
   protocol/src/protocol.rs): cli | vscode (default) | exec | mcp |
   custom{...} | internal{...} | subAgent{...} | unknown
   (#[serde(other)] catch-all on decode).  Payload variants ride
   as raw JSON; the tag is typed. *)
type session_source =
  | Source_cli
  | Source_vscode
  | Source_exec
  | Source_mcp
  | Source_custom of J.t
  | Source_internal of J.t
  | Source_sub_agent of J.t
  | Source_unknown

let default_session_source = Source_vscode

let session_source_to_json = function
  | Source_cli -> J.String "cli"
  | Source_vscode -> J.String "vscode"
  | Source_exec -> J.String "exec"
  | Source_mcp -> J.String "mcp"
  | Source_custom payload -> J.Object [ ("custom", payload) ]
  | Source_internal payload -> J.Object [ ("internal", payload) ]
  | Source_sub_agent payload -> J.Object [ ("subAgent", payload) ]
  | Source_unknown -> J.String "unknown"

let session_source_of_json = function
  | J.String "cli" -> Source_cli
  | J.String "vscode" -> Source_vscode
  | J.String "exec" -> Source_exec
  | J.String "mcp" -> Source_mcp
  | J.Object [ ("custom", payload) ] -> Source_custom payload
  | J.Object [ ("internal", payload) ] -> Source_internal payload
  | J.Object [ ("subAgent", payload) ] -> Source_sub_agent payload
  | _ -> Source_unknown (* #[serde(other)] *)

(* ThreadHistoryMode: legacy (default) | paginated; FromStr error
   wording verbatim. *)
type thread_history_mode = History_legacy | History_paginated

let default_thread_history_mode = History_legacy

let thread_history_mode_to_string = function
  | History_legacy -> "legacy"
  | History_paginated -> "paginated"

let thread_history_mode_of_string = function
  | "legacy" -> Ok History_legacy
  | "paginated" -> Ok History_paginated
  | other ->
      Error (Printf.sprintf "unknown thread history mode `%s`" other)

(* NetworkAccess (core, kebab-case): restricted (default) |
   enabled.  The v2 permissions spelling is camelCase and lives
   in codex_appserver_permissions_history_account_semantics.ml; do not mix the two tables. *)
type network_access = Network_restricted | Network_enabled

let default_network_access = Network_restricted

let network_access_to_string = function
  | Network_restricted -> "restricted"
  | Network_enabled -> "enabled"

let network_access_is_enabled = function
  | Network_enabled -> true
  | Network_restricted -> false

(* Typed views over ThreadStartParams nested fields (v2/thread.rs):
   approvalPolicy / approvalsReviewer / sandbox / permissions /
   personality / reasoning effort arrive nullable-optional; absent
   and explicit null both decode to None (double-option fields
   like serviceTier keep the distinction in [raw]). *)
type thread_start_nested = {
  approval_policy : ask_for_approval option;
  approvals_reviewer : approvals_reviewer option;
  sandbox : sandbox_mode option;
  permissions : string option;
  personality : personality option;
  use_search_mcp : bool option;
  allow_provider_model_fallback : bool;
  disable_implicit_project_trust : bool;
}

let thread_start_nested_of_json params
    : (thread_start_nested, string) result =
  let params = match params with Some p -> p | None -> J.Object [] in
  let opt_field name decode =
    match J.find name params with
    | None | Some J.Null -> Ok None
    | Some value -> (
        match decode value with
        | Ok v -> Ok (Some v)
        | Error e -> Error e)
  in
  let string_enum decode = function
    | J.String s -> decode s
    | _ -> Error "invalid type: expected a string"
  in
  match
    ( opt_field "approvalPolicy" ask_for_approval_of_json,
      opt_field "approvalsReviewer"
        (string_enum approvals_reviewer_of_string),
      opt_field "sandbox" sandbox_mode_of_json,
      opt_field "personality" (string_enum personality_of_string) )
  with
  | Ok approval_policy, Ok approvals_reviewer, Ok sandbox, Ok personality ->
      Ok
        {
          approval_policy;
          approvals_reviewer;
          sandbox;
          permissions = J.string_field "permissions" params;
          personality;
          use_search_mcp = J.bool_field "useSearchMcp" params;
          allow_provider_model_fallback =
            Option.value
              (J.bool_field "allowProviderModelFallback" params)
              ~default:false;
          disable_implicit_project_trust =
            Option.value
              (J.bool_field "disableImplicitProjectTrust" params)
              ~default:false;
        }
  | Error e, _, _, _ | _, Error e, _, _ | _, _, Error e, _
  | _, _, _, Error e ->
      Error e

(* "Cannot be combined with `sandbox`" (ThreadStartParams.permissions
   doc): both set is a client error; wording is the doc sentence
   until the processor arm that enforces it is transcribed. *)
let thread_start_permissions_conflict nested =
  match (nested.sandbox, nested.permissions) with
  | Some _, Some _ ->
      Some "permissions cannot be combined with sandbox"
  | _ -> None
