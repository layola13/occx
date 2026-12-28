(* Semantic round 5 (T8 appserver long tail): the dispatch /
   ordering / backpressure / negotiation corners that the breadth,
   depth, backend, long-tail, deep and live rounds registered as
   Partial but did not transcribe as executable decisions.
   Upstream baseline openai/codex 52baeae, modules:
   - app-server/src/message_processor.rs (dispatch order,
     turn-admission classes, connection_closed / finish_json_
     initialize sequencing, CONNECTION_RPC_DRAIN_TIMEOUT)
   - app-server/src/connection_rpc_gate.rs, turn_admission.rs,
     connection_cleanup.rs, request_serialization.rs
   - app-server/src/outgoing_message.rs + transport.rs
     (DeliveryPolicy routing, reserved slots, slow-connection
     disconnect, optional-progress drop, pending-callback
     eligibility, replay)
   - app-server-transport/src/transport/{mod,stdio,websocket,
     unix_socket}.rs + outgoing_message.rs (frame classification,
     overload enqueue decision, serialize-error fallback, stdio
     watchdog, unix control socket = websocket-over-unix)
   - app-server-protocol/src/{experimental_api,rpc}.rs +
     codex-experimental-api-macros/src/lib.rs + protocol/common.rs
     (experimental_reason_expr / inspect_params) + every
     #[experimental(..)] field in protocol/v2/*.rs (113 entries,
     declaration order preserved: the derive checks fields in
     declaration order and returns the first reason)
   - app-server/src/thread_status.rs (ThreadWatchManager),
     thread_state.rs (TurnSummary / finish_prompt ordering),
     bespoke_event_handling.rs (approval / elicitation / user-
     input / permissions response mapping, turn terminal shapes),
     filters.rs, error_code.rs, server_request_error.rs,
     request_processors/initialize_processor.rs (negotiation).
   Everything here is a pure decision / state machine over the
   in-directory JSON + RPC types; no socket is opened and no
   login/dialogue flow runs (12h hard rule to 2026-12-24 07:36
   CST).  Live wiring points are named per section.

   Reuse note (iron rule): ococ assets reused in-directory are
   Codex_json / Codex_rpc / Codex_methods (themselves carried
   from ococ lib/json.ml + lib/mcp.ml framing shape; see
   COVERAGE.md).  No ococ module has app-server dispatch,
   serialization-queue, delivery-policy or thread-watch
   semantics (opencode session semantics, lion criterion:
   rewrite surface), so the state machines below are new write;
   the websocket frame codec itself stays in codex_transport.ml
   (ococ lib/websocket.ml carry-over), only its frame
   classification decisions are transcribed here. *)

module J = Codex_json
module R = Codex_rpc
module M = Codex_methods

(* ================= error classification ================= *)
(* error_code.rs: the complete code table.  Note there is no
   -32700 parse error and no -32000 server error anywhere in
   app-server: undecodable lines are dropped by the transport
   (parse_incoming_message), never answered. *)
let code_invalid_request = -32600
let code_method_not_found = -32601
let code_invalid_params = -32602
let code_internal = -32603
let code_overloaded = -32001
let code_input_too_large = "input_too_large"

(* server_request_error.rs *)
let turn_transition_pending_request_error_reason = "turnTransition"

let is_turn_transition_server_request_error (error : R.error) =
  match error.R.data with
  | Some data -> J.string_field "reason" data = Some "turnTransition"
  | None -> false

(* outgoing_message.rs ThreadScopedOutgoingMessageSender::
   abort_pending_server_requests error shape, verbatim. *)
let turn_transition_error () : R.error =
  {
    R.code = code_internal;
    message = "client request resolved because the turn state was changed";
    data = Some (J.Object [ ("reason", J.String "turnTransition") ]);
  }

(* error_code.rs::server_draining_error (also in codex_rpc). *)
let server_draining_error = R.server_draining_error

(* Which JSON-RPC code each dispatch-stage failure carries.
   Transcribed from message_processor.rs + initialize_processor
   + transport/mod.rs; processor-internal maps stay in
   codex_processors/codex_appserver_account_marketplace_processors/codex_appserver_oauth_feedback_remote_semantics. *)
type dispatch_failure =
  | Deserialize_client_request (* invalid_request "Invalid request: {err}" *)
  | Removed_permission_profile (* invalid_params, wording below *)
  | Not_initialized (* invalid_request "Not initialized" *)
  | Already_initialized (* invalid_request "Already initialized" *)
  | Experimental_required of string (* invalid_request "{reason} requires.." *)
  | Invalid_client_info_name of string (* invalid_request *)
  | Turn_admission_draining (* server_draining_error: -32600 + data *)
  | Turn_admission_paused (* invalid_request workspace-change wording *)
  | Incoming_queue_overload (* -32001 "Server overloaded; retry later." *)
  | Response_serialization of string (* -32603 "failed to serialize response: {err}" *)

let dispatch_failure_error = function
  | Deserialize_client_request ->
      (* caller appends the serde error text *)
      R.invalid_request "Invalid request: "
  | Removed_permission_profile ->
      (* caller formats with the method; see
         reject_removed_permission_profile below *)
      R.invalid_params ""
  | Not_initialized -> R.invalid_request "Not initialized"
  | Already_initialized -> R.invalid_request "Already initialized"
  | Experimental_required reason ->
      R.invalid_request (R.experimental_required_message reason)
  | Invalid_client_info_name name ->
      R.invalid_request
        (Printf.sprintf
           "Invalid clientInfo.name: '%s'. Must be a valid HTTP header value."
           name)
  | Turn_admission_draining -> server_draining_error ()
  | Turn_admission_paused ->
      R.invalid_request "Workspace change in progress; retry when it completes"
  | Incoming_queue_overload -> R.overloaded_error ()
  | Response_serialization err ->
      R.internal_error ("failed to serialize response: " ^ err)

(* rpc.rs RequestId: #[derive(PartialOrd, Ord)] on
   enum { String(String), Integer(i64) } -- every String id sorts
   before every Integer id; "1" and 1 are distinct ids (Hash/Eq
   are variant-tagged).  pending_requests_for_thread sorts by
   this order. *)
let compare_request_id (a : R.request_id) (b : R.request_id) =
  match (a, b) with
  | R.String_id x, R.String_id y -> String.compare x y
  | R.String_id _, R.Integer_id _ -> -1
  | R.Integer_id _, R.String_id _ -> 1
  | R.Integer_id x, R.Integer_id y -> Int64.compare x y

let request_id_equal a b = compare_request_id a b = 0

(* ================= experimentalApi negotiation ================= *)
(* experimental_api.rs + codex-experimental-api-macros derive:
   - struct field #[experimental("reason")]: presence expr by
     type: Option<_> -> is_some (JSON null deserializes to None,
     so an explicit null does NOT trigger), Vec/HashMap/BTreeMap
     -> !is_empty, bool -> the value itself, anything else ->
     always true (the field exists after deserialize).
   - #[experimental(nested)]: recurse into the field value
     (Option/Vec/Map impls: first Some reason in iteration
     order; HashMap order is unspecified upstream).
   - enum variant #[experimental("reason")]: that variant.
   - checks run in field declaration order, first reason wins.
   - inventory::collect!(ExperimentalField): type_name +
     serialized (snake_to_camel) field_name + reason, for every
     non-nested struct field; enum variants register nothing. *)

type presence = Opt | Bool | Nonempty | Always | Variant

type experimental_field = {
  type_name : string;
  field_name : string; (* serialized camelCase name / variant wire tag *)
  reason : string option; (* None = #[experimental(nested)] *)
  presence : presence;
}

let snake_to_camel s =
  let buf = Buffer.create (String.length s) in
  let upper = ref false in
  String.iter
    (fun ch ->
      if ch = '_' then upper := true
      else begin
        Buffer.add_char buf
          (if !upper then Char.uppercase_ascii ch else ch);
        upper := false
      end)
    s;
  Buffer.contents buf

(* All 113 #[experimental(..)] annotations in
   app-server-protocol/src/protocol/v2/*.rs at 52baeae, in file +
   declaration order (account, command_exec, config, feedback,
   item, mcp, shared, thread, thread_data, turn).  Response-side
   types (ThreadStartResponse, Config, Thread, ...) are included
   because the derive registers them and schema export prunes by
   them; only params types gate incoming requests (below). *)
let experimental_fields : experimental_field list =
  [
    { type_name = "LoginAccountParams"; field_name = "chatgptAuthTokens"; reason = (Some "account/login/start.chatgptAuthTokens"); presence = Variant }; (* account.rs:102 variant *)
    { type_name = "LoginAccountParams"; field_name = "amazonBedrock"; reason = (Some "account/login/start.amazonBedrock"); presence = Variant }; (* account.rs:119 variant *)
    { type_name = "LoginAccountParams"; field_name = "amazonBedrockAccessKeys"; reason = (Some "account/login/start.amazonBedrockAccessKeys"); presence = Variant }; (* account.rs:130 variant *)
    { type_name = "GetAccountResponse"; field_name = "workspaceRouting"; reason = (Some "account/read.workspaceRouting"); presence = Opt }; (* account.rs:689 Option<WorkspaceRouting> *)
    { type_name = "CommandExecParams"; field_name = "permissionProfile"; reason = (Some "command/exec.permissionProfile"); presence = Opt }; (* command_exec.rs:106 Option<String> *)
    { type_name = "Config"; field_name = "approvalPolicy"; reason = None; presence = Opt }; (* config.rs:291 Option<AskForApproval> *)
    { type_name = "Config"; field_name = "approvalsReviewer"; reason = (Some "config/read.approvalsReviewer"); presence = Opt }; (* config.rs:295 Option<ApprovalsReviewer> *)
    { type_name = "Config"; field_name = "apps"; reason = (Some "config/read.apps"); presence = Opt }; (* config.rs:311 Option<AppsConfig> *)
    { type_name = "ConfigReadResponse"; field_name = "config"; reason = None; presence = Always }; (* config.rs:409 Config *)
    { type_name = "ConfigRequirements"; field_name = "allowedApprovalPolicies"; reason = None; presence = Opt }; (* config.rs:434 Option<Vec<AskForApproval>> *)
    { type_name = "ConfigRequirements"; field_name = "allowedApprovalsReviewers"; reason = (Some "configRequirements/read.allowedApprovalsReviewers"); presence = Opt }; (* config.rs:436 Option<Vec<ApprovalsReviewer>> *)
    { type_name = "ConfigRequirements"; field_name = "hooks"; reason = (Some "configRequirements/read.hooks"); presence = Opt }; (* config.rs:456 Option<Box<ManagedHooksRequirements>> *)
    { type_name = "ConfigRequirements"; field_name = "network"; reason = (Some "configRequirements/read.network"); presence = Opt }; (* config.rs:459 Option<NetworkRequirements> *)
    { type_name = "ConfigRequirements"; field_name = "application"; reason = (Some "configRequirements/read.application"); presence = Opt }; (* config.rs:461 Option<ApplicationRequirements> *)
    { type_name = "ConfigRequirementsReadResponse"; field_name = "requirements"; reason = None; presence = Opt }; (* config.rs:913 Option<ConfigRequirements> *)
    { type_name = "FeedbackUploadParams"; field_name = "modelRequestShare"; reason = (Some "feedback/upload.modelRequestShare"); presence = Opt }; (* feedback.rs:37 Option<FeedbackModelRequestShare> *)
    { type_name = "CommandExecutionRequestApprovalParams"; field_name = "additionalPermissions"; reason = (Some "item/commandExecution/requestApproval.additionalPermissions"); presence = Opt }; (* item.rs:1817 Option<AdditionalPermissionProfile> *)
    { type_name = "CommandExecutionRequestApprovalParams"; field_name = "availableDecisions"; reason = (Some "item/commandExecution/requestApproval.availableDecisions"); presence = Opt }; (* item.rs:1830 Option<Vec<CommandExecutionApprovalDecision>> *)
    { type_name = "McpServerElicitationRequestParams"; field_name = "request"; reason = None; presence = Always }; (* mcp.rs:470 McpServerElicitationRequest *)
    { type_name = "McpServerElicitationRequest"; field_name = "openai/userVerification"; reason = (Some "mcpServer/elicitation/request.userVerification"); presence = Variant }; (* mcp.rs:829 variant *)
    { type_name = "AskForApproval"; field_name = "granular"; reason = (Some "askForApproval.granular"); presence = Variant }; (* shared.rs:238 variant *)
    { type_name = "ThreadStartParams"; field_name = "useSearchMcp"; reason = (Some "thread/start.useSearchMcp"); presence = Opt }; (* thread.rs:71 Option<bool> *)
    { type_name = "ThreadStartParams"; field_name = "allowProviderModelFallback"; reason = (Some "thread/start.allowProviderModelFallback"); presence = Bool }; (* thread.rs:80 bool *)
    { type_name = "ThreadStartParams"; field_name = "disableImplicitProjectTrust"; reason = (Some "thread/start.disableImplicitProjectTrust"); presence = Bool }; (* thread.rs:95 bool *)
    { type_name = "ThreadStartParams"; field_name = "runtimeWorkspaceRoots"; reason = (Some "thread/start.runtimeWorkspaceRoots"); presence = Opt }; (* thread.rs:99 Option<Vec<LegacyAppPathString>> *)
    { type_name = "ThreadStartParams"; field_name = "approvalPolicy"; reason = None; presence = Opt }; (* thread.rs:104 Option<AskForApproval> *)
    { type_name = "ThreadStartParams"; field_name = "permissions"; reason = (Some "thread/start.permissions"); presence = Opt }; (* thread.rs:114 Option<String> *)
    { type_name = "ThreadStartParams"; field_name = "multiAgentMode"; reason = (Some "thread/start.multiAgentMode"); presence = Opt }; (* thread.rs:129 Option<MultiAgentMode> *)
    { type_name = "ThreadStartParams"; field_name = "historyMode"; reason = (Some "thread/start.historyMode"); presence = Opt }; (* thread.rs:135 Option<ThreadHistoryMode> *)
    { type_name = "ThreadStartParams"; field_name = "projectId"; reason = (Some "thread/start.projectId"); presence = Opt }; (* thread.rs:145 Option<String> *)
    { type_name = "ThreadStartParams"; field_name = "daybreakEnabled"; reason = (Some "thread/start.daybreakEnabled"); presence = Opt }; (* thread.rs:151 Option<bool> *)
    { type_name = "ThreadStartParams"; field_name = "daybreakProgramPropagationEnrolled"; reason = (Some "thread/start.daybreakProgramPropagationEnrolled"); presence = Opt }; (* thread.rs:155 Option<bool> *)
    { type_name = "ThreadStartParams"; field_name = "environments"; reason = (Some "thread/start.environments"); presence = Opt }; (* thread.rs:163 Option<Vec<TurnEnvironmentParams>> *)
    { type_name = "ThreadStartParams"; field_name = "isolatedDynamicTools"; reason = (Some "thread/start.isolatedDynamicTools"); presence = Bool }; (* thread.rs:167 bool *)
    { type_name = "ThreadStartParams"; field_name = "dynamicTools"; reason = (Some "thread/start.dynamicTools"); presence = Opt }; (* thread.rs:170 Option<Vec<DynamicToolSpec>> *)
    { type_name = "ThreadStartParams"; field_name = "selectedCapabilityRoots"; reason = (Some "thread/start.selectedCapabilityRoots"); presence = Opt }; (* thread.rs:178 Option<Vec<SelectedCapabilityRoot>> *)
    { type_name = "ThreadStartParams"; field_name = "mockExperimentalField"; reason = (Some "thread/start.mockExperimentalField"); presence = Opt }; (* thread.rs:183 Option<String> *)
    { type_name = "ThreadStartParams"; field_name = "experimentalRawEvents"; reason = (Some "thread/start.experimentalRawEvents"); presence = Bool }; (* thread.rs:188 bool *)
    { type_name = "ThreadStartResponse"; field_name = "isolatedDynamicTools"; reason = (Some "thread/start.isolatedDynamicTools"); presence = Bool }; (* thread.rs:215 bool *)
    { type_name = "ThreadStartResponse"; field_name = "runtimeWorkspaceRoots"; reason = (Some "thread/start.runtimeWorkspaceRoots"); presence = Nonempty }; (* thread.rs:230 Vec<LegacyAppPathString> *)
    { type_name = "ThreadStartResponse"; field_name = "approvalPolicy"; reason = None; presence = Always }; (* thread.rs:238 AskForApproval *)
    { type_name = "ThreadStartResponse"; field_name = "activePermissionProfile"; reason = (Some "thread/start.activePermissionProfile"); presence = Opt }; (* thread.rs:247 Option<ActivePermissionProfile> *)
    { type_name = "ThreadStartResponse"; field_name = "multiAgentMode"; reason = (Some "thread/start.multiAgentMode"); presence = Always }; (* thread.rs:252 MultiAgentMode *)
    { type_name = "ThreadSettingsUpdateParams"; field_name = "environments"; reason = (Some "thread/settings/update.environments"); presence = Opt }; (* thread.rs:281 Option<Vec<TurnEnvironmentParams>> *)
    { type_name = "ThreadSettingsUpdateParams"; field_name = "approvalPolicy"; reason = None; presence = Opt }; (* thread.rs:285 Option<AskForApproval> *)
    { type_name = "ThreadSettingsUpdateParams"; field_name = "permissions"; reason = (Some "thread/settings/update.permissions"); presence = Opt }; (* thread.rs:296 Option<String> *)
    { type_name = "ThreadSettingsUpdateParams"; field_name = "collaborationMode"; reason = (Some "thread/settings/update.collaborationMode"); presence = Opt }; (* thread.rs:322 Option<CollaborationMode> *)
    { type_name = "ThreadSettingsUpdateParams"; field_name = "multiAgentMode"; reason = (Some "thread/settings/update.multiAgentMode"); presence = Opt }; (* thread.rs:326 Option<MultiAgentMode> *)
    { type_name = "ThreadSettings"; field_name = "environments"; reason = (Some "thread/settings.environments"); presence = Opt }; (* thread.rs:368 Option<Vec<ThreadEnvironment>> *)
    { type_name = "ThreadSettings"; field_name = "multiAgentMode"; reason = (Some "thread/settings.multiAgentMode"); presence = Always }; (* thread.rs:382 MultiAgentMode *)
    { type_name = "ThreadResumeParams"; field_name = "useSearchMcp"; reason = (Some "thread/resume.useSearchMcp"); presence = Opt }; (* thread.rs:421 Option<bool> *)
    { type_name = "ThreadResumeParams"; field_name = "history"; reason = (Some "thread/resume.history"); presence = Opt }; (* thread.rs:429 Option<Vec<ResponseItem>> *)
    { type_name = "ThreadResumeParams"; field_name = "path"; reason = (Some "thread/resume.path"); presence = Opt }; (* thread.rs:437 Option<PathBuf> *)
    { type_name = "ThreadResumeParams"; field_name = "runtimeWorkspaceRoots"; reason = (Some "thread/resume.runtimeWorkspaceRoots"); presence = Opt }; (* thread.rs:461 Option<Vec<LegacyAppPathString>> *)
    { type_name = "ThreadResumeParams"; field_name = "approvalPolicy"; reason = None; presence = Opt }; (* thread.rs:466 Option<AskForApproval> *)
    { type_name = "ThreadResumeParams"; field_name = "permissions"; reason = (Some "thread/resume.permissions"); presence = Opt }; (* thread.rs:477 Option<String> *)
    { type_name = "ThreadResumeParams"; field_name = "initialTurnsPage"; reason = (Some "thread/resume.initialTurnsPage"); presence = Opt }; (* thread.rs:499 Option<ThreadResumeInitialTurnsPageParams> *)
    { type_name = "ThreadResumeResponse"; field_name = "runtimeWorkspaceRoots"; reason = (Some "thread/resume.runtimeWorkspaceRoots"); presence = Nonempty }; (* thread.rs:520 Vec<LegacyAppPathString> *)
    { type_name = "ThreadResumeResponse"; field_name = "approvalPolicy"; reason = None; presence = Always }; (* thread.rs:528 AskForApproval *)
    { type_name = "ThreadResumeResponse"; field_name = "activePermissionProfile"; reason = (Some "thread/resume.activePermissionProfile"); presence = Opt }; (* thread.rs:537 Option<ActivePermissionProfile> *)
    { type_name = "ThreadResumeResponse"; field_name = "multiAgentMode"; reason = (Some "thread/resume.multiAgentMode"); presence = Always }; (* thread.rs:544 MultiAgentMode *)
    { type_name = "ThreadResumeResponse"; field_name = "initialTurnsPage"; reason = (Some "thread/resume.initialTurnsPage"); presence = Opt }; (* thread.rs:548 Option<TurnsPage> *)
    { type_name = "ThreadForkParams"; field_name = "useSearchMcp"; reason = (Some "thread/fork.useSearchMcp"); presence = Opt }; (* thread.rs:630 Option<bool> *)
    { type_name = "ThreadForkParams"; field_name = "experimentalPredictionMode"; reason = (Some "thread/fork.experimentalPredictionMode"); presence = Bool }; (* thread.rs:640 bool *)
    { type_name = "ThreadForkParams"; field_name = "experimentalDisablePredictionMcp"; reason = (Some "thread/fork.experimentalDisablePredictionMcp"); presence = Bool }; (* thread.rs:646 bool *)
    { type_name = "ThreadForkParams"; field_name = "beforeTurnId"; reason = (Some "thread/fork.beforeTurnId"); presence = Opt }; (* thread.rs:659 Option<String> *)
    { type_name = "ThreadForkParams"; field_name = "path"; reason = (Some "thread/fork.path"); presence = Opt }; (* thread.rs:665 Option<PathBuf> *)
    { type_name = "ThreadForkParams"; field_name = "runtimeWorkspaceRoots"; reason = (Some "thread/fork.runtimeWorkspaceRoots"); presence = Opt }; (* thread.rs:689 Option<Vec<LegacyAppPathString>> *)
    { type_name = "ThreadForkParams"; field_name = "approvalPolicy"; reason = None; presence = Opt }; (* thread.rs:694 Option<AskForApproval> *)
    { type_name = "ThreadForkParams"; field_name = "permissions"; reason = (Some "thread/fork.permissions"); presence = Opt }; (* thread.rs:705 Option<String> *)
    { type_name = "ThreadForkParams"; field_name = "attachToSource"; reason = (Some "thread/fork.attachToSource"); presence = Bool }; (* thread.rs:719 bool *)
    { type_name = "ThreadForkParams"; field_name = "deferGoalContinuation"; reason = (Some "thread/fork.deferGoalContinuation"); presence = Bool }; (* thread.rs:735 bool *)
    { type_name = "ThreadForkResponse"; field_name = "runtimeWorkspaceRoots"; reason = (Some "thread/fork.runtimeWorkspaceRoots"); presence = Nonempty }; (* thread.rs:756 Vec<LegacyAppPathString> *)
    { type_name = "ThreadForkResponse"; field_name = "approvalPolicy"; reason = None; presence = Always }; (* thread.rs:764 AskForApproval *)
    { type_name = "ThreadForkResponse"; field_name = "activePermissionProfile"; reason = (Some "thread/fork.activePermissionProfile"); presence = Opt }; (* thread.rs:773 Option<ActivePermissionProfile> *)
    { type_name = "ThreadForkResponse"; field_name = "multiAgentMode"; reason = (Some "thread/fork.multiAgentMode"); presence = Always }; (* thread.rs:778 MultiAgentMode *)
    { type_name = "ThreadDeleteParams"; field_name = "savedSideChatIds"; reason = (Some "thread/delete.savedSideChatIds"); presence = Opt }; (* thread.rs:825 Option<Vec<String>> *)
    { type_name = "ThreadMetadataUpdateParams"; field_name = "projectId"; reason = (Some "thread/metadata/update.projectId"); presence = Opt }; (* thread.rs:1155 Option<String> *)
    { type_name = "ThreadMetadataUpdateParams"; field_name = "daybreakEnabled"; reason = (Some "thread/metadata/update.daybreakEnabled"); presence = Opt }; (* thread.rs:1166 Option<bool> *)
    { type_name = "ThreadListParams"; field_name = "includeAttachedThreads"; reason = (Some "thread/list.includeAttachedThreads"); presence = Bool }; (* thread.rs:1537 bool *)
    { type_name = "ThreadListParams"; field_name = "projectId"; reason = (Some "thread/list.projectId"); presence = Opt }; (* thread.rs:1594 Option<Option<String>> *)
    { type_name = "ThreadListParams"; field_name = "parentThreadId"; reason = (Some "thread/list.parentThreadId"); presence = Opt }; (* thread.rs:1615 Option<String> *)
    { type_name = "ThreadListParams"; field_name = "ancestorThreadId"; reason = (Some "thread/list.ancestorThreadId"); presence = Opt }; (* thread.rs:1620 Option<String> *)
    { type_name = "ThreadListParams"; field_name = "attachedToThreadId"; reason = (Some "thread/list.attachedToThreadId"); presence = Opt }; (* thread.rs:1626 Option<String> *)
    { type_name = "ThreadListResponse"; field_name = "readStates"; reason = (Some "thread/list.readStates"); presence = Opt }; (* thread.rs:1725 Option<HashMap<String, ThreadReadState>> *)
    { type_name = "ThreadReadResponse"; field_name = "readState"; reason = (Some "thread/read.readState"); presence = Opt }; (* thread.rs:1908 Option<ThreadReadState> *)
    { type_name = "ThreadTurnsListParams"; field_name = "deferImages"; reason = (Some "thread/turns/list.deferImages"); presence = Bool }; (* thread.rs:2032 bool *)
    { type_name = "ThreadTurnsListTurn"; field_name = "metadata"; reason = (Some "thread/turns/list.metadata"); presence = Opt }; (* thread.rs:2059 Option<ThreadTurnMetadataPage> *)
    { type_name = "ThreadItemsListParams"; field_name = "deferImages"; reason = (Some "thread/items/list.deferImages"); presence = Bool }; (* thread.rs:2111 bool *)
    { type_name = "ThreadItemsListParams"; field_name = "deferOutput"; reason = None; presence = Opt }; (* thread.rs:2129 Option<ThreadItemOutputDeferral> *)
    { type_name = "ThreadItemOutputDeferral"; field_name = "commandExecution"; reason = (Some "thread/items/list.deferOutput.commandExecution"); presence = Bool }; (* thread.rs:2140 bool *)
    { type_name = "ThreadItemOutputDeferral"; field_name = "mcpToolCall"; reason = (Some "thread/items/list.deferOutput.mcpToolCall"); presence = Bool }; (* thread.rs:2144 bool *)
    { type_name = "ThreadItemEntry"; field_name = "outputDeferred"; reason = (Some "thread/items/list.outputDeferred"); presence = Bool }; (* thread.rs:2179 bool *)
    { type_name = "Thread"; field_name = "environments"; reason = (Some "thread.environments"); presence = Opt }; (* thread_data.rs:211 Option<Vec<ThreadEnvironment>> *)
    { type_name = "Thread"; field_name = "extra"; reason = (Some "thread.extra"); presence = Opt }; (* thread_data.rs:215 Option<ThreadExtra> *)
    { type_name = "Thread"; field_name = "attachedToThreadId"; reason = (Some "thread.attachedToThreadId"); presence = Opt }; (* thread_data.rs:222 Option<String> *)
    { type_name = "Thread"; field_name = "canAcceptDirectInput"; reason = (Some "thread.canAcceptDirectInput"); presence = Opt }; (* thread_data.rs:281 Option<bool> *)
    { type_name = "Thread"; field_name = "daybreakEnabled"; reason = (Some "thread.daybreakEnabled"); presence = Opt }; (* thread_data.rs:294 Option<bool> *)
    { type_name = "Thread"; field_name = "daybreakProgramPropagationEnrolled"; reason = (Some "thread.daybreakProgramPropagationEnrolled"); presence = Opt }; (* thread_data.rs:298 Option<bool> *)
    { type_name = "TurnSettingsUpdateParams"; field_name = "environments"; reason = (Some "turn/settings/update.environments"); presence = Opt }; (* turn.rs:62 Option<Vec<TurnEnvironmentParams>> *)
    { type_name = "TurnStartParams"; field_name = "responsesapiClientMetadata"; reason = (Some "turn/start.responsesapiClientMetadata"); presence = Opt }; (* turn.rs:227 Option<HashMap<String, String>> *)
    { type_name = "TurnStartParams"; field_name = "responsesapiClientMetadataPatch"; reason = (Some "turn/start.responsesapiClientMetadataPatch"); presence = Opt }; (* turn.rs:233 Option<HashMap<String, String>> *)
    { type_name = "TurnStartParams"; field_name = "additionalContext"; reason = (Some "turn/start.additionalContext"); presence = Opt }; (* turn.rs:241 Option<HashMap<String, AdditionalContextEntry>> *)
    { type_name = "TurnStartParams"; field_name = "environments"; reason = (Some "turn/start.environments"); presence = Opt }; (* turn.rs:248 Option<Vec<TurnEnvironmentParams>> *)
    { type_name = "TurnStartParams"; field_name = "runtimeWorkspaceRoots"; reason = (Some "turn/start.runtimeWorkspaceRoots"); presence = Opt }; (* turn.rs:256 Option<Vec<AbsolutePathBuf>> *)
    { type_name = "TurnStartParams"; field_name = "approvalPolicy"; reason = None; presence = Opt }; (* turn.rs:260 Option<AskForApproval> *)
    { type_name = "TurnStartParams"; field_name = "permissions"; reason = (Some "turn/start.permissions"); presence = Opt }; (* turn.rs:272 Option<String> *)
    { type_name = "TurnStartParams"; field_name = "collaborationMode"; reason = (Some "turn/start.collaborationMode"); presence = Opt }; (* turn.rs:312 Option<CollaborationMode> *)
    { type_name = "TurnStartParams"; field_name = "multiAgentMode"; reason = (Some "turn/start.multiAgentMode"); presence = Opt }; (* turn.rs:317 Option<MultiAgentMode> *)
    { type_name = "TurnStartParams"; field_name = "cyberAccessProgram"; reason = (Some "turn/start.cyberAccessProgram"); presence = Opt }; (* turn.rs:323 Option<CyberAccessProgram> *)
    { type_name = "TurnSteerParams"; field_name = "responsesapiClientMetadata"; reason = (Some "turn/steer.responsesapiClientMetadata"); presence = Opt }; (* turn.rs:353 Option<HashMap<String, String>> *)
    { type_name = "TurnSteerParams"; field_name = "responsesapiClientMetadataPatch"; reason = (Some "turn/steer.responsesapiClientMetadataPatch"); presence = Opt }; (* turn.rs:358 Option<HashMap<String, String>> *)
    { type_name = "TurnSteerParams"; field_name = "additionalContext"; reason = (Some "turn/steer.additionalContext"); presence = Opt }; (* turn.rs:366 Option<HashMap<String, AdditionalContextEntry>> *)
  ]

let experimental_fields_of_type type_name =
  List.filter (fun f -> f.type_name = type_name) experimental_fields

(* Presence of one annotated field in a params JSON object,
   following the derive's presence expr.  A field absent from
   the JSON deserializes to its default (None / false / empty
   for every annotated params field upstream), so absent never
   triggers except Always (non-Option scalar, e.g. response-side
   multiAgentMode -- present after deserialize by construction). *)
let field_present (f : experimental_field) (params : J.t) =
  match f.presence with
  | Always -> true
  | Variant -> false (* handled by variant_reason below *)
  | Opt -> (
      match J.find f.field_name params with
      | Some J.Null | None -> false
      | Some _ -> true)
  | Bool -> J.bool_field f.field_name params = Some true
  | Nonempty -> (
      match J.find f.field_name params with
      | Some (J.Array (_ :: _)) -> true
      | Some (J.Object (_ :: _)) -> true
      | _ -> false)

(* AskForApproval::Granular wire shape: serde rename_all =
   "kebab-case" struct variant -> {"granular": {...}}; the other
   variants are plain strings ("untrusted" / "on-request" /
   "never").  This is the only nested target reachable from
   client params (approvalPolicy in ThreadStart/Resume/Fork,
   ThreadSettingsUpdate, TurnStart; allowedApprovalPolicies in
   config requirements is response-side). *)
let ask_for_approval_reason (value : J.t) =
  match value with
  | J.Object fields when List.mem_assoc "granular" fields ->
      Some "askForApproval.granular"
  | _ -> None

(* ThreadItemOutputDeferral nested under ThreadItemsListParams
   .deferOutput: bool fields, declaration order
   commandExecution then mcpToolCall. *)
let defer_output_reason (value : J.t) =
  if J.bool_field "commandExecution" value = Some true then
    Some "thread/items/list.deferOutput.commandExecution"
  else if J.bool_field "mcpToolCall" value = Some true then
    Some "thread/items/list.deferOutput.mcpToolCall"
  else None

(* LoginAccountParams is an internally-tagged enum on "type"
   (serde tag; variant renames chatgptAuthTokens / amazonBedrock
   / amazonBedrockAccessKeys are the experimental ones). *)
let login_account_variant_reason (params : J.t) =
  match J.string_field "type" params with
  | Some ("chatgptAuthTokens" as tag) ->
      Some ("account/login/start." ^ tag)
  | Some ("amazonBedrock" as tag) -> Some ("account/login/start." ^ tag)
  | Some ("amazonBedrockAccessKeys" as tag) ->
      Some ("account/login/start." ^ tag)
  | _ -> None

(* ExperimentalApi::experimental_reason for one params type over
   raw JSON: fields in declaration order, first reason wins;
   nested entries recurse at their declaration position. *)
let params_experimental_reason ~type_name (params : J.t option) =
  let params = Option.value params ~default:(J.Object []) in
  if type_name = "LoginAccountParams" then
    login_account_variant_reason params
  else
    let rec go = function
      | [] -> None
      | f :: rest -> (
          match f.reason with
          | Some reason ->
              if field_present f params then Some reason else go rest
          | None -> (
              (* nested *)
              let nested =
                match J.find f.field_name params with
                | None | Some J.Null -> None
                | Some value ->
                    if f.field_name = "approvalPolicy" then
                      ask_for_approval_reason value
                    else if f.field_name = "deferOutput" then
                      defer_output_reason value
                    else if f.field_name = "allowedApprovalPolicies" then
                      (* Option<Vec<AskForApproval>>: first granular *)
                      match value with
                      | J.Array items ->
                          List.find_map ask_for_approval_reason items
                      | _ -> None
                    else None
              in
              match nested with Some _ as hit -> hit | None -> go rest))
    in
    go (experimental_fields_of_type type_name)

(* common.rs experimental_reason_expr: a method-level
   #[experimental(reason)] always wins and params are NOT
   inspected; otherwise only inspect_params: true methods get
   field-level gating.  The 15 inspect_params methods at
   52baeae (ThreadSettingsUpdate / TurnSettingsUpdate are also
   method-experimental, so their field reasons are unreachable
   through dispatch -- bug-compatible). *)
let inspect_params_methods =
  [
    "thread/start";
    "thread/resume";
    "thread/fork";
    "thread/delete";
    "thread/metadata/update";
    "thread/settings/update";
    "thread/list";
    "thread/turns/list";
    "thread/items/list";
    "turn/start";
    "turn/settings/update";
    "turn/steer";
    "account/login/start";
    "feedback/upload";
    "command/exec";
  ]

let params_type_name (entry : M.client_request) =
  let t = entry.M.params_type in
  if String.length t > 4 && String.sub t 0 4 = "v2::" then
    String.sub t 4 (String.length t - 4)
  else t

(* ClientRequest::experimental_reason over raw params JSON. *)
let client_request_experimental_reason (entry : M.client_request)
    (params : J.t option) =
  match entry.M.experimental with
  | Some reason -> Some reason
  | None ->
      if List.mem entry.M.wire inspect_params_methods then
        params_experimental_reason ~type_name:(params_type_name entry) params
      else None

(* Outbound side: transport.rs select() drops a server
   notification whose experimental_reason is Some when the
   connection did not opt in -- for BOTH targeted and broadcast
   audiences, and before the opt-out check.  Server requests are
   not dropped; only CommandExecutionRequestApproval params get
   strip_experimental_fields, which clears additionalPermissions
   ONLY (availableDecisions is annotated experimental but not
   stripped upstream -- bug-compatible, item.rs TODO). *)
let strip_command_approval_experimental_fields (params : J.t) =
  match params with
  | J.Object fields ->
      J.Object
        (List.filter (fun (k, _) -> k <> "additionalPermissions") fields)
  | other -> other

let notification_experimental_reason wire =
  match M.find_server_notification wire with
  | Some n -> n.M.experimental
  | None -> None

(* ================= initialize negotiation ================= *)
(* initialize_processor.rs.  Order inside initialize():
   Already-initialized check first (params already deserialized
   by message_processor, so a malformed second initialize is a
   deserialize error, not Already), then clientInfo.name header
   validation, then commit session (OnceLock set; a racing
   second initialize loses with Already), then side effects
   (human-approval / user-verification enablement, originator,
   gateway login).  The reply is enqueued after commit; the
   DeliveryPolicy is only published to the router after the
   reply send returns (ConnectionSessionState::activate), and
   broadcasts open only after finish_json_initialize queues
   config warnings + remote-control status + connection_
   initialized (see sequencing below). *)
let non_originating_client_names = [ "codex_app_server_daemon"; "codex-backend" ]
let chatgpt_mobile_client_names =
  [ "codex_chatgpt_android_remote"; "codex_chatgpt_ios_remote" ]

type connection_origin = Stdio | In_process | Web_socket | Remote_control

(* capabilities defaults: params.capabilities.unwrap_or_default()
   -- every flag false, optOutNotificationMethods empty. *)
type negotiated = {
  experimental_api : bool;
  request_attestation : bool;
  (* enable_human_approval_connection: only when BOTH
     experimental_api and required_human_approval *)
  human_approval_enabled : bool;
  (* user verification: experimental && (InProcess+"codex-tui"
     || Stdio+"Codex Desktop") && device_supported; then the
     OPENAI_ELICITATION_EXTENSION_ID settings object gains
     "userVerification": {} (non-object settings replaced) *)
  user_verification_eligible : bool;
  opt_out_notification_methods : string list;
  mutates_global_identity : bool;
  user_agent_suffix : string; (* "{name}; {version}" *)
}

let negotiate_initialize ~origin ~client_name ~client_version
    ~experimental_api ~request_attestation ~required_human_approval
    ~opt_out_notification_methods ~device_supported =
  let opt_out =
    if
      origin = Remote_control
      && List.mem client_name chatgpt_mobile_client_names
      && not (List.mem "mcpServer/startupStatus/updated" opt_out_notification_methods)
    then opt_out_notification_methods @ [ "mcpServer/startupStatus/updated" ]
    else opt_out_notification_methods
  in
  {
    experimental_api;
    request_attestation;
    human_approval_enabled = experimental_api && required_human_approval;
    user_verification_eligible =
      experimental_api
      && ((origin = In_process && client_name = "codex-tui")
         || (origin = Stdio && client_name = "Codex Desktop"))
      && device_supported;
    opt_out_notification_methods = opt_out;
    mutates_global_identity =
      not (List.mem client_name non_originating_client_names);
    user_agent_suffix = client_name ^ "; " ^ client_version;
  }

(* HeaderValue::from_str (http crate): bytes 32..=126 plus
   obs-text 128..=255 plus HTAB; empty is VALID for HeaderValue
   (the current codex_server approximation rejects empty and
   obs-text -- this is the exact predicate). *)
let valid_header_value s =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not ((code >= 32 && code <= 126) || code >= 128 || c = '\t') then
        ok := false)
    s;
  !ok

(* ================= message_processor dispatch ================= *)
(* deserialize_client_request: reject_obsolete_request_fields
   BEFORE ClientRequest::try_from, so permissionProfile on the
   four methods is invalid_params even when the rest of params
   would not deserialize, and even before initialize. *)
let reject_removed_permission_profile ~method_ (params : J.t option) =
  if
    List.mem method_
      [ "thread/start"; "thread/resume"; "thread/fork"; "turn/start" ]
  then
    match params with
    | Some (J.Object fields) when List.mem_assoc "permissionProfile" fields ->
        Some
          (R.invalid_params
             (Printf.sprintf
                "`permissionProfile` is no longer supported for `%s`; use \
                 `permissions` with a named profile id instead"
                method_))
    | _ -> None
  else None

(* Turn-admission classes in dispatch_initialized_client_request.
   Admit happens AFTER Not-initialized + experimental checks and
   BEFORE serialization enqueue; the permit is held by the
   queued future.  Recheck class: work that actually starts a
   turn re-admits inside the queue (a drain that began while
   queued rejects it with server_draining_error, sent as the
   request's error response, handler never runs).  Non-recheck
   class: admitted before drain finishes normally. *)
type turn_admission_class = No_admission | Admit | Admit_and_recheck

let turn_admission_class_of_method = function
  | "thread/start" | "thread/fork" | "thread/resume" | "thread/revert"
  | "thread/settings/update" | "thread/environment/attach"
  | "turn/settings/update" | "thread/delete" | "thread/archive" ->
      Admit
  | "thread/sample" | "thread/guardianReview" | "turn/start" | "turn/steer"
  | "review/start" | "thread/compact/start" | "thread/shellCommand"
  | "thread/queue/start" | "thread/realtime/start" ->
      Admit_and_recheck
  | _ -> No_admission

(* Full dispatch decision, in upstream order:
   1. deserialize (permissionProfile, then unknown method /
      params shape -> "Invalid request: {err}") -- happens for
      initialize too, before Already-initialized.
   2. initialize arm, or dispatch_initialized:
      a. Not initialized
      b. experimental gate (method reason wins over field)
      c. track_initialized_request, turn admission admit
      d. mcp event-stream start / search-cancel target capture
         (at ordered ingress, before queueing)
      e. serialization scope -> enqueue, else spawn. *)
type dispatch_decision =
  | Reject of R.error
  | Initialize
  | Dispatch of {
      entry : M.client_request;
      admission : turn_admission_class;
      serialization : string; (* scope expression from common.rs *)
    }

let dispatch_decision ~initialized ~experimental_api_enabled ~method_
    ~(params : J.t option) =
  match reject_removed_permission_profile ~method_ params with
  | Some error -> Reject error
  | None -> (
      match M.find_client_request method_ with
      | None ->
          (* serde unknown-variant; exact expected-list wording is
             built in codex_server.unknown_method_error *)
          Reject (R.invalid_request ("Invalid request: unknown variant `" ^ method_ ^ "`"))
      | Some entry ->
          if method_ = "initialize" then Initialize
          else if not initialized then
            Reject (dispatch_failure_error Not_initialized)
          else
            match client_request_experimental_reason entry params with
            | Some reason when not experimental_api_enabled ->
                Reject (dispatch_failure_error (Experimental_required reason))
            | _ ->
                Dispatch
                  {
                    entry;
                    admission = turn_admission_class_of_method method_;
                    serialization = entry.M.serialization;
                  })

(* process_notification / process_client_notification: log-only.
   The single client notification "initialized" has NO server
   effect in message_processor (session state was committed by
   the initialize request itself); unknown notifications are
   equally ignored, never answered. *)
let client_notification_effect _method = `Log_only

(* connection_closed sequencing (message_processor.rs), exact
   order; rpc drain bounded by CONNECTION_RPC_DRAIN_TIMEOUT. *)
let connection_rpc_drain_timeout_secs = 30

let connection_closed_steps =
  [
    "disconnect.cancel";
    "outgoing.stop_connection_replays";
    "rpc_gate.close";
    "account.gateway_connection_closed";
    "request_serialization_queues.discard_closed";
    "outgoing.disconnect_user_verification_connection";
    "mcp_event_streams.clear";
    "rpc_gate.shutdown (timeout 30s, warn on expiry)";
    "outgoing.connection_closed";
    "fs_processor.connection_closed";
    "command_exec_processor.connection_closed";
    "process_exec_processor.connection_closed";
    "thread_processor.connection_closed";
  ]

(* finish_json_initialize (JSON path): startup messages for the
   joining client are queued BEFORE broadcasts open, so it
   cannot receive a broadcast ahead of its config warnings /
   remote-control status.  The typed in-process path
   (process_client_request) instead opens broadcasts first,
   then connection_initialized, then config warnings to all. *)
let finish_json_initialize_steps =
  [
    "startup_warnings.send_config_to_connections([joining])";
    "send RemoteControlStatusChanged to [joining]";
    "catalog_processor.connection_initialized";
    "connection_initialized (outgoing replay slot, workspace \
     routing notify, thread listener capabilities)";
    "broadcasts.open";
  ]

let process_client_request_initialize_steps =
  [
    "broadcasts.open";
    "connection_initialized";
    "startup_warnings.send_config_to_connections(all)";
  ]

(* restore_daemon_threads: admit per thread; the FIRST failed
   admit breaks the loop (remaining threads not restored);
   resume uses exclude_turns=true + default params; failure is
   warn-logged with err.code only. *)
let daemon_restore_admit_failure = `Break_loop

(* ================= connection rpc gate ================= *)
(* connection_rpc_gate.rs: run() checks accepting && !is_closed
   under the accepting lock, takes a TaskTracker token, only
   then polls the future.  close() flips accepting + closes the
   tracker but returns while started runs continue; shutdown()
   = close + wait for tokens.  is_closed also true when the
   connection auth is no longer current (auth ownership change
   rejects queued work; started handlers finish).  A dropped
   queued future is never polled: its request gets NO response. *)
type rpc_gate = {
  mutable accepting : bool;
  mutable tracker_closed : bool;
  mutable inflight : int;
  mutable auth_current : bool; (* true when no auth bound *)
}

let rpc_gate_new () =
  { accepting = true; tracker_closed = false; inflight = 0; auth_current = true }

let rpc_gate_is_closed g = g.tracker_closed || not g.auth_current

type gate_run = Run_handler | Drop_without_polling

let rpc_gate_admit g =
  if (not g.accepting) || rpc_gate_is_closed g then Drop_without_polling
  else begin
    g.inflight <- g.inflight + 1;
    Run_handler
  end

let rpc_gate_finish g = g.inflight <- max 0 (g.inflight - 1)

let rpc_gate_close g =
  g.accepting <- false;
  g.tracker_closed <- true

let rpc_gate_shutdown_complete g = g.tracker_closed && g.inflight = 0

(* ================= turn admission ================= *)
(* turn_admission.rs: closed (drain) beats paused; pause()
   errors invalid_request "Runtime changes are already paused"
   when closed OR already paused, waits up to 10s for active==0
   ("Work is still starting; retry the workspace switch" on
   timeout, "Turn admission is unavailable" if the watch
   channel closes), and the pause guard's drop clears paused
   and wakes waiters only when not closed.  Permit drop
   decrements active.  admit_turn_start (extension API) maps
   any error to None -- silent refusal, no error surface. *)
type turn_admission = {
  mutable closed : bool;
  mutable paused : bool;
  mutable active : int;
}

let turn_admission_new () = { closed = false; paused = false; active = 0 }
let turn_admission_pause_timeout_secs = 10

let turn_admission_admit st : (unit, R.error) result =
  if st.closed then Error (server_draining_error ())
  else if st.paused then Error (dispatch_failure_error Turn_admission_paused)
  else begin
    st.active <- st.active + 1;
    Ok ()
  end

let turn_admission_permit_drop st = st.active <- max 0 (st.active - 1)
let turn_admission_begin_drain st = st.closed <- true

type pause_outcome =
  | Pause_acquired (* active already 0 *)
  | Pause_waiting (* paused set; wait for active==0, 10s bound *)
  | Pause_rejected of R.error

let turn_admission_pause st =
  if st.closed || st.paused then
    Pause_rejected (R.invalid_request "Runtime changes are already paused")
  else begin
    st.paused <- true;
    if st.active = 0 then Pause_acquired else Pause_waiting
  end

let turn_admission_pause_timeout_error =
  R.invalid_request "Work is still starting; retry the workspace switch"

let turn_admission_unavailable_error =
  R.invalid_request "Turn admission is unavailable"

(* returns whether resumed waiters are woken *)
let turn_admission_pause_drop st =
  st.paused <- false;
  not st.closed

(* ================= connection cleanup ================= *)
(* connection_cleanup.rs: JoinSet of cleanup tasks; reap_next
   pends forever when empty (select arm never fires); drain
   joins all; abort aborts all; a panicked task warns
   "connection cleanup task failed: {err}", a cancelled one is
   silent. *)
type cleanup_result = Cleanup_ok | Cleanup_cancelled | Cleanup_failed of string

let cleanup_log = function
  | Cleanup_ok | Cleanup_cancelled -> None
  | Cleanup_failed err -> Some ("connection cleanup task failed: " ^ err)

(* ================= request serialization queues ================= *)
(* request_serialization.rs + common.rs serialization_scope_expr.
   One FIFO queue per key; a drain task exists iff the queue is
   in the map.  Exclusive head runs alone; SharedRead head runs
   concurrently with the consecutive SharedRead run behind it,
   AND with SharedReads enqueued while that batch is running
   (changed Notify wakes the drain to absorb the new front run;
   an Exclusive behind them still waits for the whole batch).
   Different keys never block each other.  discard_closed
   retains only requests whose gate is open (background work,
   gate=None, always retained) and notifies queues that shrank.
   Queued gauge: "app.requests.queued". *)
type serialization_key =
  | Global of string
  | Thread of string
  | Thread_path of string
  | Command_exec_process of int * string (* connection_id, process_id *)
  | Process of int * string (* connection_id, process_handle *)
  | Fuzzy_file_search_session of string
  | Fs_watch of int * string (* connection_id, watch_id *)
  | Mcp_oauth of string

type serialization_access = Exclusive | Shared_read

let queued_requests_gauge = "app.requests.queued"
let in_flight_requests_gauge = "app.requests.in_flight"
let pending_server_requests_gauge = "app.server_requests.pending"

(* Resolve a common.rs scope expression against raw params.
   thread_or_path: non-empty thread_id wins, else path, else
   the (empty) thread_id queue.  optional_* with a missing/null
   field = no scope (spawn immediately).  Nested field paths
   (params.start.thread_id) walk camelCase keys. *)
let scope_field (params : J.t option) path =
  let params = Option.value params ~default:(J.Object []) in
  let camel = snake_to_camel path in
  (* path segments are snake_case in the macro; wire is camel *)
  let segments = String.split_on_char '.' camel in
  let rec walk value = function
    | [] -> Some value
    | seg :: rest -> (
        match J.find seg value with
        | Some next -> walk next rest
        | None -> None)
  in
  match segments with
  | "params" :: rest -> walk params rest
  | _ -> walk params segments

let scope_string params path =
  match scope_field params path with Some (J.String s) -> Some s | _ -> None

let serialization_scope_of_expr ~connection_id ~expr (params : J.t option) :
    (serialization_key * serialization_access) option =
  let starts prefix =
    String.length expr >= String.length prefix
    && String.sub expr 0 (String.length prefix) = prefix
  in
  let inner =
    match (String.index_opt expr '(', String.rindex_opt expr ')') with
    | Some i, Some j when j > i -> String.sub expr (i + 1) (j - i - 1)
    | _ -> ""
  in
  let unquote s =
    let s = String.trim s in
    if String.length s >= 2 && s.[0] = '"' then
      String.sub s 1 (String.length s - 2)
    else s
  in
  if expr = "None" then None
  else if starts "global_shared_read(" then
    Some (Global (unquote inner), Shared_read)
  else if starts "global(" then Some (Global (unquote inner), Exclusive)
  else if starts "thread_or_path(" then
    match String.split_on_char ',' inner with
    | [ thread_field; path_field ] -> (
        let thread_id =
          Option.value (scope_string params (String.trim thread_field))
            ~default:""
        in
        if thread_id <> "" then Some (Thread thread_id, Exclusive)
        else
          match scope_string params (String.trim path_field) with
          | Some path -> Some (Thread_path path, Exclusive)
          | None -> Some (Thread thread_id, Exclusive))
    | _ -> None
  else if starts "optional_thread_id(" then
    Option.map
      (fun id -> (Thread id, Exclusive))
      (scope_string params inner)
  else if starts "thread_id(" then
    Some
      ( Thread (Option.value (scope_string params inner) ~default:""),
        Exclusive )
  else if starts "optional_command_process_id(" then
    Option.map
      (fun id -> (Command_exec_process (connection_id, id), Exclusive))
      (scope_string params inner)
  else if starts "command_process_id(" then
    Some
      ( Command_exec_process
          (connection_id, Option.value (scope_string params inner) ~default:""),
        Exclusive )
  else if starts "process_handle(" then
    Some
      ( Process
          (connection_id, Option.value (scope_string params inner) ~default:""),
        Exclusive )
  else if starts "fuzzy_session_id(" then
    Some
      ( Fuzzy_file_search_session
          (Option.value (scope_string params inner) ~default:""),
        Exclusive )
  else if starts "fs_watch_id(" then
    Some
      ( Fs_watch
          (connection_id, Option.value (scope_string params inner) ~default:""),
        Exclusive )
  else if starts "mcp_oauth_server(" then
    Some
      ( Mcp_oauth (Option.value (scope_string params inner) ~default:""),
        Exclusive )
  else None

(* Drain batching decision over the queue front (access list in
   FIFO order): returns how many front requests run as one
   batch.  Exclusive head = 1; SharedRead head = the whole
   consecutive SharedRead prefix. *)
let serialization_batch_size (front : serialization_access list) =
  match front with
  | [] -> 0
  | Exclusive :: _ -> 1
  | Shared_read :: _ ->
      let rec count n = function
        | Shared_read :: rest -> count (n + 1) rest
        | _ -> n
      in
      count 0 front

(* ================= outgoing / backpressure ================= *)
(* transport/mod.rs CHANNEL_CAPACITY: every internal mpsc
   (transport events, per-connection writer except websocket,
   outgoing envelopes) is bounded at 128.  Websocket writer is
   32*1024 (WEBSOCKET_OUTBOUND_CHANNEL_CAPACITY, asserted >
   CHANNEL_CAPACITY); websocket control (pong) queue is 128. *)
let channel_capacity = 128
let websocket_outbound_channel_capacity = 32 * 1024
let websocket_control_channel_capacity = 128
let max_decompressed_message_size = 64 lsl 20
let mcp_input_slots = 2 (* transport.rs MCP_INPUT_SLOTS *)

(* transport.rs DeliveryPolicy / OutboundConnectionState::select.
   Before the policy is published (initialize reply not yet
   sent) only targeted messages pass, with experimental_api =
   false defaults.  Broadcast requires broadcasts_open.
   Notification filtering (experimental, then opt-out) applies
   to both audiences.  Responses/errors/server-requests are
   never filtered by opt-out. *)
type delivery_policy = {
  experimental_api : bool;
  opted_out : string list;
  broadcasts_open : bool;
}

type audience = Targeted | Broadcast

type outgoing_kind =
  | Outgoing_request of string (* server request wire method *)
  | Outgoing_notification of string (* notification wire method *)
  | Outgoing_response
  | Outgoing_error

let delivery_select ~(policy : delivery_policy option) ~audience ~kind =
  match audience with
  | Broadcast
    when not
           (match policy with
           | Some p -> p.broadcasts_open
           | None -> false) ->
      false
  | _ -> (
      let experimental_api =
        match policy with Some p -> p.experimental_api | None -> false
      in
      match kind with
      | Outgoing_notification wire ->
          if
            (not experimental_api)
            && notification_experimental_reason wire <> None
          then false
          else
            (match policy with
            | Some p when p.opted_out <> [] && List.mem wire p.opted_out ->
                false
            | _ -> true)
      | _ -> true)

(* transport.rs send_message_to_connection reserved slots:
   ThreadSearchPartial reserves 1, McpToolCallProgress reserves
   MCP_INPUT_SLOTS (the first elicitation can publish both a
   thread status change and the input request); when
   writer.capacity() <= slots the message is silently dropped
   (try_send, Closed disconnects).  All other messages: if the
   connection has a disconnect sender (websocket / unix /
   remote-control), try_send and DISCONNECT the slow connection
   on Full ("disconnecting slow connection after outbound queue
   filled"); stdio (no disconnect sender) blocks on send --
   backpressure propagates to the producer instead. *)
type writer_state = { capacity : int; closed : bool }

type send_decision =
  | Enqueue
  | Drop_reserved (* optional progress/search-partial shed *)
  | Disconnect_slow_connection
  | Disconnect_closed
  | Block_until_capacity (* stdio *)

let reserved_slots_for_notification = function
  | "thread/search/partial" -> Some 1
  | "item/mcpToolCall/progress" -> Some mcp_input_slots
  | _ -> None

let send_decision ~kind ~disconnect_on_full ~(writer : writer_state) =
  let reserved =
    match kind with
    | Outgoing_notification wire -> reserved_slots_for_notification wire
    | _ -> None
  in
  match reserved with
  | Some slots ->
      if writer.capacity <= slots then Drop_reserved
      else if writer.closed then Disconnect_closed
      else Enqueue
  | None ->
      if disconnect_on_full then
        if writer.closed then Disconnect_closed
        else if writer.capacity <= 0 then Disconnect_slow_connection
        else Enqueue
      else if writer.closed then Disconnect_closed
      else if writer.capacity <= 0 then Block_until_capacity
      else Enqueue

(* outgoing_message.rs try_send_optional_notification: reserve
   first; for a targeted connection, if that reservation took
   the last slot (capacity()==0 after reserve) give it back --
   leave room for the authoritative response.  Broadcast has
   no such guard but warns on failure.  send_server_
   notification_to_connections routes McpToolCallProgress
   through this optional path per connection; every other
   notification blocks on the envelope channel.  Empty target
   list = Broadcast envelope (not "no recipients"). *)
let try_send_optional_decision ~audience ~(writer : writer_state) =
  if writer.closed || writer.capacity <= 0 then `Drop
  else if audience = Targeted && writer.capacity - 1 = 0 then
    `Drop_leave_room_for_response
  else `Enqueue

let notification_is_optional_progress wire = wire = "item/mcpToolCall/progress"

(* transport/mod.rs enqueue_incoming_message: try_send to the
   128-deep transport-event channel.  Full + Request: answer
   immediately on the writer queue with -32001 overload (the
   request never reaches the processor; no Not-initialized /
   experimental check happens first); if the writer queue is
   also full the overload response is dropped with a warn and
   the reader continues (returns true).  Full + non-Request
   (response/error/notification): block until space -- client
   responses to server requests are never shed.  Closed:
   false, reader stops. *)
type incoming_kind = Incoming_request | Incoming_other

type enqueue_decision =
  | Enqueued
  | Overload_answered
  | Overload_dropped_writer_full
  | Wait_for_capacity
  | Reader_stops_closed

let enqueue_incoming_decision ~kind ~event_queue_full ~event_queue_closed
    ~writer_full ~writer_closed =
  if event_queue_closed then Reader_stops_closed
  else if not event_queue_full then Enqueued
  else
    match kind with
    | Incoming_other -> Wait_for_capacity
    | Incoming_request ->
        if writer_closed then Reader_stops_closed
        else if writer_full then Overload_dropped_writer_full
        else Overload_answered

(* serialize_outgoing_message: a Response that fails to
   serialize is replaced by error -32603 "failed to serialize
   response: {err}" with the same id; any other message kind
   that fails is dropped (None), write_complete never fires. *)
let serialize_failure_decision = function
  | Outgoing_response -> `Replace_with_internal_error
  | _ -> `Drop_message

(* outgoing_message.rs request contexts: cancellation scope by
   method (only these four scopes can be cancelled by their
   */cancel counterparts; search target is captured at ordered
   ingress so a reused id cannot be cancelled later);
   is_process_request routes the reply through the separate
   process_reply_sender and waits for physical write (spawn
   reply must reach the embedder before collectors publish).
   register replaces an unresolved context with a warn.
   connection_closed cancels only ThreadSearch /
   ThreadSearchStream contexts; others are just dropped. *)
type cancellation_scope =
  | Scope_unavailable
  | Scope_user_verification
  | Scope_thread_sample
  | Scope_thread_search
  | Scope_thread_search_stream

let cancellation_scope_of_method = function
  | "userVerification/status" | "userVerification/enroll"
  | "userVerification/delete" | "userVerification/verify" ->
      Scope_user_verification
  | "thread/sample" -> Scope_thread_sample
  | "thread/search" -> Scope_thread_search
  | "thread/search/stream" -> Scope_thread_search_stream
  | _ -> Scope_unavailable

let is_process_request_method = function
  | "process/spawn" | "process/writeStdin" | "process/resizePty"
  | "process/kill" ->
      true
  | _ -> false

(* Server request ids: AtomicI64 starting at 0, fetch_add --
   the FIRST server request id is Integer(0). *)
let first_server_request_id = 0L

(* requires_human_approval: only CommandExecutionRequestApproval
   with kind == HumanCommand.  Such requests go only to
   human-approval-enabled connections among the targets (empty
   eligible set: callback registered nowhere, receiver never
   resolves until cancel -- the prompt simply never appears);
   a response is accepted only from a connection that is both
   human-approval-enabled AND in the recorded recipient set
   (replay adds recipients).  User-verification elicitation:
   exactly one owner (first eligible target), auth revision +
   identity snapshotted before locks and rechecked after
   registration and on response; mismatch on response removes
   the callback and the response is ignored. *)
let requires_human_approval ~wire ~kind =
  wire = "item/commandExecution/requestApproval" && kind = Some "humanCommand"

type pending_callback = {
  request_id : R.request_id;
  thread_id : string option;
  human_approval : bool;
  human_recipients : int list;
  verification_owner : int option;
}

type callback_take =
  | Take_callback
  | Ignore_not_recipient (* human-approval gate *)
  | Ignore_not_owner (* verification owner mismatch, entry kept *)
  | Remove_and_ignore (* verification auth changed, entry removed *)
  | No_such_callback

let take_connection_callback_decision ~connection_id ~human_approval_enabled
    ~verification_auth_current (entry : pending_callback option) =
  match entry with
  | None -> No_such_callback
  | Some entry ->
      if
        entry.human_approval
        && ((not human_approval_enabled)
           || not (List.mem connection_id entry.human_recipients))
      then Ignore_not_recipient
      else
        match entry.verification_owner with
        | Some owner when owner <> connection_id -> Ignore_not_owner
        | Some _ when not verification_auth_current -> Remove_and_ignore
        | _ -> Take_callback

(* pending_requests_for_thread: thread match AND
   verification_owner none, sorted by RequestId order.
   cancel_requests_for_thread / cancel_all_requests: drain
   first, then notify each with the error clone if given;
   without an error the receiver just drops (RecvError path in
   bespoke handlers).  cancel_request (resolve/withdraw) drops
   without notifying. *)
let pending_requests_for_thread ~thread_id entries =
  entries
  |> List.filter (fun e ->
         e.thread_id = Some thread_id && e.verification_owner = None)
  |> List.sort (fun a b -> compare_request_id a.request_id b.request_id)

(* Replay (replay_requests_to_connection): per connection, one
   replay at a time (semaphore 1) and each replayed request
   waits for the previous physical write receipt before
   reserving envelope capacity; human-approval requests are
   skipped (continue) when the connection is not eligible,
   requests whose callback vanished are skipped; disconnect at
   any wait aborts the whole replay.  A dropped receipt
   (encoding rejection / retained for reconnect) does NOT end
   replay; only logical disconnect does. *)
type replay_step =
  | Replay_send
  | Replay_skip_not_eligible
  | Replay_skip_callback_gone
  | Replay_abort_disconnected

let replay_step_decision ~disconnected ~human_approval ~eligible
    ~callback_present =
  if disconnected then Replay_abort_disconnected
  else if human_approval && not eligible then Replay_skip_not_eligible
  else if not callback_present then Replay_skip_callback_gone
  else Replay_send

(* Notification timestamp: one emittedAtMs per
   send_server_notification_to_connections call, shared by all
   recipients (timestamped once, cloned).  Thread-scoped send
   with empty connection list is a no-op (analytics still
   tracked); global send with empty list means Broadcast. *)
let emitted_at_ms_shared_across_recipients = true

(* ================= transport frame semantics ================= *)
(* stdio.rs: NDJSON lines (BufRead::lines strips \n and a
   trailing \r); undecodable line dropped, reader continues;
   stdin/stdout forwarding channels buffer 1 each, so at most
   one line is in flight per direction beyond the 128 writer
   queue; stdout BufWriter 64KiB (FILE_RESPONSE_BUFFER_SIZE,
   batches streaming-base64 fs/readFile chunks; a FileRead
   response is written through the buffer + flush, a normal
   line bypasses it with write_all on the inner handle because
   the previous frame was flushed).  EOF or SIGTERM arms a
   one-shot 45s process watchdog (exit 1) even if cleanup
   hangs; SIGTERM also cancels both forwarding futures and
   sends ConnectionClosed.  The initialize client name is
   sniffed from the first parseable initialize request for
   originator purposes, before enqueue. *)
let stdio_file_response_buffer_size = 64 * 1024
let stdio_forwarding_channel_buffer = 1
let stdio_shutdown_watchdog_secs = 45
let stdio_processor_unavailable_error = "processor unavailable"

let stdio_initialize_client_name (message : R.message) =
  match message with
  | R.Request { method_ = "initialize"; params = Some params; _ } ->
      J.string_field "name"
        (Option.value (J.find "clientInfo" params) ~default:J.Null)
  | _ -> None

(* websocket.rs inbound classification.  Plain connection:
   binary dropped with warn, connection stays up.  Compressed
   (zstd negotiated): text is a protocol error, connection
   breaks; binary must decompress or break.  Ping -> pong via
   the 128-deep control queue try_send; full or closed breaks
   the connection.  Pong ignored.  Close breaks.  Raw Frame
   (tungstenite) ignored.  Receive error breaks.  Outbound:
   control and data race in one select (no priority); a
   serialize failure skips that message only; compression or
   send error breaks; write_complete fires after send. *)
type ws_incoming =
  | Ws_text of string
  | Ws_binary of string
  | Ws_ping of string
  | Ws_pong
  | Ws_close
  | Ws_raw_frame

type ws_inbound_decision =
  | Ws_parse_text of string
  | Ws_decompress_binary of string
  | Ws_drop_binary_continue
  | Ws_break_unexpected_text
  | Ws_reply_pong of string
  | Ws_ignore_continue
  | Ws_break_close

let ws_inbound_decision ~compressed = function
  | Ws_text text ->
      if compressed then Ws_break_unexpected_text else Ws_parse_text text
  | Ws_binary payload ->
      if compressed then Ws_decompress_binary payload
      else Ws_drop_binary_continue
  | Ws_ping payload -> Ws_reply_pong payload
  | Ws_pong | Ws_raw_frame -> Ws_ignore_continue
  | Ws_close -> Ws_break_close

(* Upgrade routing: Origin header middleware wraps EVERY route
   (including /readyz and /healthz) -> 403 before auth.  Auth
   failure returns its status+message.  Health routes are GET
   only; everything else falls through to the websocket
   upgrade handler (any method).  Non-loopback without auth is
   refused at startup, wording in codex_transport. *)
let ws_origin_rejection_status = 403
let ws_health_routes = [ "/readyz"; "/healthz" ]

(* unix_socket.rs: the control socket is WebSocket-over-unix
   (tungstenite accept_hdr), NOT NDJSON -- same frame semantics
   as websocket.rs via run_websocket_connection, origin
   WebSocket.  Socket mode 0o600, parent dir 0o700 created if
   missing and validated (owned by user/root, not group/world
   writable unless sticky); advertised path is a symlink
   rendezvous to a protected physical path; startup lock held
   through bind+publish.  Handshake response advertises
   x-codex-websocket-max-unfragmented-message-bytes =
   min(max_frame_size, max_message_size) when set.
   /daemon/shutdown path: 403 "unmanaged server" unless
   DaemonShutdownAccess::Managed; managed flow is pid text
   frame -> pid echo -> wait up to 2s for next frame ->
   DaemonShutdown event.  Accept errors ConnectionAborted /
   ConnectionReset / Interrupted retry immediately, others
   sleep 1s and retry (acceptor never dies on accept error).
   prepare_control_socket_path: connectable socket = AddrInUse
   "app-server control socket is already in use at {path}";
   existing non-socket = AlreadyExists "... exists and is not
   a socket: {path}"; stale socket file removed. *)
let control_socket_mode = 0o600
let control_socket_parent_mode = 0o700
let max_unfragmented_message_bytes_header =
  "x-codex-websocket-max-unfragmented-message-bytes"

let daemon_shutdown_path = "/daemon/shutdown"
let daemon_shutdown_unmanaged_status = 403
let daemon_shutdown_unmanaged_body = "unmanaged server"
let daemon_shutdown_ack_wait_secs = 2
let control_socket_accept_error_sleep_secs = 1

type daemon_shutdown_decision =
  | Shutdown_reject_unmanaged
  | Shutdown_expect_pid_frame
  | Shutdown_echo_pid_then_wait
  | Shutdown_ignore (* wrong first frame / send failure *)

let daemon_shutdown_decision ~managed ~first_frame ~pid =
  if not managed then Shutdown_reject_unmanaged
  else
    match first_frame with
    | None -> Shutdown_expect_pid_frame
    | Some text when text = pid -> Shutdown_echo_pid_then_wait
    | Some _ -> Shutdown_ignore

(* ================= thread status watch ================= *)
(* thread_status.rs ThreadWatchManager / ThreadWatchState.
   Status derivation precedence: not loaded -> NotLoaded; else
   Active when running OR any pending counter > 0 (flags in
   order waitingOnApproval, waitingOnUserInput); else
   SystemError when has_system_error; else Idle.  Note a
   pending permission/user-input request makes a non-running
   thread Active, and systemError is masked while running.
   Notifications fire only on actual status change
   (previous == current -> none); upsert_silently never
   notifies; remove_thread notifies NotLoaded only when the
   previous status existed and was not already NotLoaded.
   running_turn_count tracks running transitions only.
   note_turn_started clears has_system_error; completed /
   interrupted clear running + both counters (failed flag is
   ignored: _failed); shutdown also unloads; system_error
   keeps is_loaded.  Pending counters saturate. *)
type thread_status =
  | Not_loaded
  | Idle
  | System_error
  | Active of string list (* activeFlags wire values *)

type runtime_facts = {
  mutable is_loaded : bool;
  mutable running : bool;
  mutable pending_permission_requests : int;
  mutable pending_user_input_requests : int;
  mutable has_system_error : bool;
}

let runtime_facts_default () =
  {
    is_loaded = false;
    running = false;
    pending_permission_requests = 0;
    pending_user_input_requests = 0;
    has_system_error = false;
  }

let loaded_thread_status (r : runtime_facts) =
  if not r.is_loaded then Not_loaded
  else
    let flags =
      (if r.pending_permission_requests > 0 then [ "waitingOnApproval" ]
       else [])
      @ if r.pending_user_input_requests > 0 then [ "waitingOnUserInput" ]
        else []
    in
    if r.running || flags <> [] then Active flags
    else if r.has_system_error then System_error
    else Idle

(* resolve_thread_status: an in-progress turn upgrades Idle /
   NotLoaded to Active([]) (listener race window); SystemError
   and Active pass through unchanged. *)
let resolve_thread_status status ~has_in_progress_turn =
  if has_in_progress_turn then
    match status with Idle | Not_loaded -> Active [] | other -> other
  else status

type thread_watch = {
  runtimes : (string, runtime_facts) Hashtbl.t;
  mutable running_turn_count : int;
}

let thread_watch_new () =
  { runtimes = Hashtbl.create 16; running_turn_count = 0 }

let thread_watch_status watch thread_id =
  match Hashtbl.find_opt watch.runtimes thread_id with
  | Some r -> Some (loaded_thread_status r)
  | None -> None

let thread_watch_loaded_status watch thread_id =
  Option.value (thread_watch_status watch thread_id) ~default:Not_loaded

(* mutate_and_publish core: returns the status-changed
   notification payload (thread_id, status) iff changed. *)
let thread_watch_update watch thread_id mutate =
  let previous = thread_watch_status watch thread_id in
  let runtime =
    match Hashtbl.find_opt watch.runtimes thread_id with
    | Some r -> r
    | None ->
        let r = runtime_facts_default () in
        Hashtbl.replace watch.runtimes thread_id r;
        r
  in
  let was_running = runtime.running in
  runtime.is_loaded <- true;
  mutate runtime;
  (match (was_running, runtime.running) with
  | false, true -> watch.running_turn_count <- watch.running_turn_count + 1
  | true, false -> watch.running_turn_count <- watch.running_turn_count - 1
  | _ -> ());
  let status = loaded_thread_status runtime in
  if previous = Some status then None else Some (thread_id, status)

let thread_watch_upsert ?(emit = true) watch thread_id =
  let previous = thread_watch_status watch thread_id in
  let runtime =
    match Hashtbl.find_opt watch.runtimes thread_id with
    | Some r -> r
    | None ->
        let r = runtime_facts_default () in
        Hashtbl.replace watch.runtimes thread_id r;
        r
  in
  runtime.is_loaded <- true;
  if not emit then None
  else
    let status = loaded_thread_status runtime in
    if previous = Some status then None else Some (thread_id, status)

let thread_watch_remove watch thread_id =
  let previous = thread_watch_status watch thread_id in
  (match Hashtbl.find_opt watch.runtimes thread_id with
  | Some r when r.running ->
      watch.running_turn_count <- watch.running_turn_count - 1
  | _ -> ());
  Hashtbl.remove watch.runtimes thread_id;
  match previous with
  | Some status when status <> Not_loaded -> Some (thread_id, Not_loaded)
  | _ -> None

let thread_watch_note_turn_started watch thread_id =
  thread_watch_update watch thread_id (fun r ->
      r.is_loaded <- true;
      r.running <- true;
      r.has_system_error <- false)

let thread_watch_clear_active watch thread_id =
  thread_watch_update watch thread_id (fun r ->
      r.running <- false;
      r.pending_permission_requests <- 0;
      r.pending_user_input_requests <- 0)

(* note_turn_completed(_failed ignored) and note_turn_
   interrupted are the same clear. *)
let thread_watch_note_turn_completed watch thread_id ~failed:_ =
  thread_watch_clear_active watch thread_id

let thread_watch_note_turn_interrupted = thread_watch_clear_active

let thread_watch_note_shutdown watch thread_id =
  thread_watch_update watch thread_id (fun r ->
      r.running <- false;
      r.pending_permission_requests <- 0;
      r.pending_user_input_requests <- 0;
      r.is_loaded <- false)

let thread_watch_note_system_error watch thread_id =
  thread_watch_update watch thread_id (fun r ->
      r.running <- false;
      r.pending_permission_requests <- 0;
      r.pending_user_input_requests <- 0;
      r.has_system_error <- true)

type pending_guard_kind = Permission_guard | User_input_guard

let thread_watch_note_pending watch thread_id kind =
  thread_watch_update watch thread_id (fun r ->
      r.is_loaded <- true;
      match kind with
      | Permission_guard ->
          r.pending_permission_requests <-
            min max_int (r.pending_permission_requests + 1)
      | User_input_guard ->
          r.pending_user_input_requests <-
            min max_int (r.pending_user_input_requests + 1))

let thread_watch_guard_released watch thread_id kind =
  thread_watch_update watch thread_id (fun r ->
      match kind with
      | Permission_guard ->
          r.pending_permission_requests <-
            max 0 (r.pending_permission_requests - 1)
      | User_input_guard ->
          r.pending_user_input_requests <-
            max 0 (r.pending_user_input_requests - 1))

(* ================= thread state / turn summary ================= *)
(* thread_state.rs.  set_listener: cancels the previous
   listener, clears forwarded_turn_id + turn_summaries, bumps
   generation (wrapping), clears listener_shutdown, resets the
   settings baseline; clear_listener additionally resets the
   live projection and last_started_turn_id.  take_turn_summary
   removes or defaults.  track_current_turn_event:
   TurnStarted records summary + forwarded id when the payload
   turn id differs from the event turn id (review delegate);
   EnteredReviewMode item-start marks awaiting_review_delegate
   on an or_default summary; final-answer (phase FinalAnswer
   or None) agent message with non-blank text becomes
   last_agent_message, only if the summary already exists;
   TurnAborted/TurnComplete set last_terminal_turn_id. *)
type turn_summary = {
  mutable awaiting_review_delegate : bool;
  mutable started_at : int option;
  mutable last_error : J.t option;
  mutable last_agent_message : J.t option;
}

let turn_summary_default () =
  {
    awaiting_review_delegate = false;
    started_at = None;
    last_error = None;
    last_agent_message = None;
  }

type listener_state = {
  mutable generation : int;
  mutable listener_shutdown : bool;
  mutable experimental_raw_events : bool;
  mutable last_started_turn_id : string option;
  mutable forwarded_turn_id : string option;
  mutable last_terminal_turn_id : string option;
  summaries : (string, turn_summary) Hashtbl.t;
}

let listener_state_new () =
  {
    generation = 0;
    listener_shutdown = false;
    experimental_raw_events = false;
    last_started_turn_id = None;
    forwarded_turn_id = None;
    last_terminal_turn_id = None;
    summaries = Hashtbl.create 8;
  }

let listener_set st =
  st.forwarded_turn_id <- None;
  Hashtbl.clear st.summaries;
  st.generation <- st.generation + 1;
  st.listener_shutdown <- false;
  st.generation

let listener_clear st =
  st.last_started_turn_id <- None;
  st.forwarded_turn_id <- None;
  Hashtbl.clear st.summaries

let take_turn_summary st turn_id =
  match Hashtbl.find_opt st.summaries turn_id with
  | Some summary ->
      Hashtbl.remove st.summaries turn_id;
      summary
  | None -> turn_summary_default ()

let note_turn_started_summary st ~event_turn_id ~payload_turn_id ~started_at =
  st.last_started_turn_id <- Some event_turn_id;
  Hashtbl.replace st.summaries event_turn_id
    { (turn_summary_default ()) with started_at };
  st.forwarded_turn_id <-
    if payload_turn_id <> event_turn_id then Some payload_turn_id else None

let note_entered_review_mode st ~event_turn_id =
  let summary =
    match Hashtbl.find_opt st.summaries event_turn_id with
    | Some s -> s
    | None ->
        let s = turn_summary_default () in
        Hashtbl.replace st.summaries event_turn_id s;
        s
  in
  summary.awaiting_review_delegate <- true

let note_agent_message_completed st ~event_turn_id ~phase ~has_nonblank_text
    ~item =
  let phase_ok = phase = None || phase = Some "finalAnswer" in
  if phase_ok && has_nonblank_text then
    match Hashtbl.find_opt st.summaries event_turn_id with
    | Some summary -> summary.last_agent_message <- Some item
    | None -> ()

let note_terminal_event st ~event_turn_id =
  st.last_terminal_turn_id <- Some event_turn_id

(* finish_prompt: biased select -- withdrawn wins over a
   simultaneously-ready receiver.  Either way the server
   request is resolved on the thread listener (ordered with
   the request itself) and the watch guard drops AFTER that
   resolution.  Withdrawn: withdraw_prompt retires replay and
   the handler returns without replying to core. *)
type prompt_outcome = Prompt_withdrawn | Prompt_answered

let finish_prompt_decision ~withdrawn_ready ~receiver_ready =
  if withdrawn_ready then Prompt_withdrawn
  else if receiver_ready then Prompt_answered
  else Prompt_answered (* neither ready: upstream awaits *)

let finish_prompt_steps =
  [
    "select biased: withdrawn | receiver";
    "withdrawn -> outgoing.withdraw_prompt";
    "resolve_server_request_on_thread_listener (await ack)";
    "drop watch guard";
  ]

(* resolve_server_request_on_thread_listener failures are
   error-logged, never propagated: no listener, closed command
   channel, dropped ack. *)
let resolve_listener_error_messages =
  [
    "failed to remove pending client request: thread listener is not running";
    "failed to remove pending client request: thread listener command \
     channel is closed";
  ]

(* ================= bespoke approval / elicitation ================= *)
(* bespoke_event_handling.rs response mapping.  Every prompt
   handler distinguishes four receiver outcomes: Ok(Ok(value))
   client result, Ok(Err(turn-transition)) synthesized cancel,
   Ok(Err(other)) client error, Err(_) channel dropped.  The
   turn-transition arm NEVER submits a decision to core for
   approval/user-input/permissions (the turn already moved on);
   elicitation is the exception: it submits Cancel. *)
type client_result =
  | Client_value of J.t
  | Client_turn_transition
  | Client_error of R.error
  | Channel_dropped

let client_result_of ~(result : (J.t, R.error) result option) =
  match result with
  | None -> Channel_dropped
  | Some (Ok value) -> Client_value value
  | Some (Error error) ->
      if is_turn_transition_server_request_error error then
        Client_turn_transition
      else Client_error error

(* McpServerElicitationAction wire values. *)
type elicitation_action = Elicit_accept | Elicit_decline | Elicit_cancel

let elicitation_action_wire = function
  | Elicit_accept -> "accept"
  | Elicit_decline -> "decline"
  | Elicit_cancel -> "cancel"

let elicitation_action_of_wire = function
  | "accept" -> Some Elicit_accept
  | "decline" -> Some Elicit_decline
  | "cancel" -> Some Elicit_cancel
  | _ -> None

(* mcp_server_elicitation_response_from_client_result:
   unparseable client value -> Decline (not Cancel); client
   error -> Decline; channel dropped -> Decline; only the
   turn-transition synthesized error -> Cancel. *)
let elicitation_response_decision = function
  | Client_value value -> (
      match J.string_field "action" value with
      | Some wire -> (
          match elicitation_action_of_wire wire with
          | Some action ->
              (action, J.find "content" value, J.find "_meta" value)
          | None -> (Elicit_decline, None, None))
      | None -> (Elicit_decline, None, None))
  | Client_turn_transition -> (Elicit_cancel, None, None)
  | Client_error _ | Channel_dropped -> (Elicit_decline, None, None)

(* MCP tool-call approval elicitation (form meta
   codex_approval_kind == "mcp_tool_call"): when the response
   was synthesized by interruption (not Ok(Ok)) and the action
   is Cancel, meta gains codex_approval_cancellation_reason =
   "interrupted" (existing object meta preserved, non-object
   replaced).  Successful client replies keep their provenance
   untouched, including an absent reason. *)
let approval_kind_key = "codex_approval_kind"
let approval_kind_mcp_tool_call = "mcp_tool_call"
let cancellation_reason_key = "codex_approval_cancellation_reason"
let cancellation_reason_interrupted = "interrupted"

let elicitation_is_mcp_tool_approval (request : J.t) =
  match J.find "_meta" request with
  | Some meta -> J.string_field approval_kind_key meta = Some "mcp_tool_call"
  | None -> false

let apply_elicitation_cancellation_reason ~mcp_tool_approval ~interrupted
    ~action ~meta =
  if mcp_tool_approval && interrupted && action = Elicit_cancel then
    let fields =
      match meta with Some (J.Object fields) -> fields | _ -> []
    in
    let fields =
      List.filter (fun (k, _) -> k <> cancellation_reason_key) fields
    in
    Some
      (J.Object
         (fields
         @ [ (cancellation_reason_key, J.String cancellation_reason_interrupted) ]))
  else meta

(* ElicitationRequest event: permission guard taken BEFORE the
   typed-schema conversion; conversion failure submits
   ResolveElicitation Cancel immediately and never sends the
   server request (guard drops on return).  turn_id falls back
   to the thread's active turn. *)
let elicitation_schema_failure_action = Elicit_cancel

(* File-change approval: Accept->Approved, AcceptForSession->
   ApprovedForSession, Decline->denied("rejected by user"),
   Cancel->Abort (Op::CancelPatchApproval with turn id; every
   other decision Op::PatchApproval).  Unparseable / client
   error / dropped -> denied("approval request failed").
   Turn-transition -> submit nothing. *)
type review_decision =
  | Approved
  | Approved_for_session
  | Approved_execpolicy_amendment
  | Network_policy_amendment
  | Denied of string
  | Abort
  | Submit_nothing

let file_change_decision = function
  | Client_value value -> (
      match J.string_field "decision" value with
      | Some "accept" -> Approved
      | Some "acceptForSession" -> Approved_for_session
      | Some "decline" -> Denied "rejected by user"
      | Some "cancel" -> Abort
      | _ -> Denied "approval request failed")
  | Client_turn_transition -> Submit_nothing
  | Client_error _ | Channel_dropped -> Denied "approval request failed"

(* Command-execution approval: same accept family plus
   acceptWithExecpolicyAmendment / applyNetworkPolicyAmendment
   (tagged-object decisions).  Failure modes do NOT deny: they
   call fail_exec_approval with a log line -- "invalid approval
   response" (unparseable), "client approval request failed"
   (client error), "approval response channel closed"
   (dropped).  Network approvals (no permission guard): a
   dropped channel with the approval no longer in
   network_approvals returns silently; core resolves network
   prompts in event order. *)
type command_approval_outcome =
  | Command_decision of review_decision
  | Command_fail_exec_approval of string (* log message *)
  | Command_submit_nothing
  | Command_silent_return

let command_approval_decision ~network_approval_still_pending = function
  | Client_value value -> (
      match J.find "decision" value with
      | Some (J.String "accept") -> Command_decision Approved
      | Some (J.String "acceptForSession") ->
          Command_decision Approved_for_session
      | Some (J.String "decline") -> Command_decision (Denied "rejected by user")
      | Some (J.String "cancel") -> Command_decision Abort
      | Some (J.Object fields) when List.mem_assoc "acceptWithExecpolicyAmendment" fields ->
          Command_decision Approved_execpolicy_amendment
      | Some (J.Object fields) when List.mem_assoc "applyNetworkPolicyAmendment" fields ->
          Command_decision Network_policy_amendment
      | _ -> Command_fail_exec_approval "invalid approval response")
  | Client_turn_transition -> Command_submit_nothing
  | Client_error _ -> Command_fail_exec_approval "client approval request failed"
  | Channel_dropped ->
      if network_approval_still_pending then
        Command_fail_exec_approval "approval response channel closed"
      else Command_silent_return

(* Request-user-input: unparseable / client error / dropped ->
   empty answers map (still submitted); turn-transition ->
   submit nothing. *)
let user_input_answers_decision = function
  | Client_value value -> (
      match J.find "answers" value with
      | Some (J.Object _ as answers) -> Some answers
      | _ -> Some (J.Object []))
  | Client_turn_transition -> None
  | Client_error _ | Channel_dropped -> Some (J.Object [])

(* Request-permissions: client error / dropped -> empty grant,
   scope Turn, strict_auto_review false.  Turn-transition ->
   submit nothing.  strictAutoReview with session scope is
   rejected to the same empty turn grant.  Unparseable value ->
   default profile / Turn / None.  Granted paths that fail
   localization withdraw the prompt and interrupt the turn
   ("failed to localize granted filesystem paths: {err}"). *)
type permissions_outcome =
  | Permissions_grant of { scope : string; strict_auto_review : bool }
  | Permissions_submit_nothing

let permissions_decision = function
  | Client_value value ->
      let scope =
        Option.value (J.string_field "scope" value) ~default:"turn"
      in
      let strict = J.bool_field "strictAutoReview" value = Some true in
      if strict && scope = "session" then
        Permissions_grant { scope = "turn"; strict_auto_review = false }
      else Permissions_grant { scope; strict_auto_review = strict }
  | Client_turn_transition -> Permissions_submit_nothing
  | Client_error _ | Channel_dropped ->
      Permissions_grant { scope = "turn"; strict_auto_review = false }

(* NetworkApprovalResolved: remove pending entry, resolve the
   server request (cancel callback + serverRequest/resolved
   notification to thread connections), then drop the guard.
   resolve_server_request order in outgoing_message.rs:
   cancel_request first, notification second. *)
let resolve_server_request_steps =
  [ "cancel_request callback"; "send serverRequest/resolved" ]

(* Turn terminal notifications (handle_turn_complete /
   interrupted): summary is taken (removed) first; a recorded
   last_error makes TurnComplete report status failed WITH the
   error and NO last agent message, even though the core event
   was a completion.  Interrupted always drops the last agent
   message and carries the abort error if any.  items =
   [lastAgentMessage] with itemsView summary, else [] with
   itemsView notLoaded.  Pending interrupt requests for the
   turn are answered (TurnInterruptResponse {}) after the
   terminal notification, in queue order. *)
type turn_terminal = {
  status : string; (* completed | failed | interrupted *)
  has_error : bool;
  items_view : string; (* summary | notLoaded *)
  item_count : int;
}

let turn_complete_terminal ~last_error ~has_last_agent_message =
  match last_error with
  | Some _ ->
      { status = "failed"; has_error = true; items_view = "notLoaded"; item_count = 0 }
  | None ->
      if has_last_agent_message then
        { status = "completed"; has_error = false; items_view = "summary"; item_count = 1 }
      else
        { status = "completed"; has_error = false; items_view = "notLoaded"; item_count = 0 }

let turn_interrupted_terminal ~has_error =
  { status = "interrupted"; has_error; items_view = "notLoaded"; item_count = 0 }

(* Error notification: recorded into the turn summary BEFORE
   the error notification is sent (willRetry false on this
   path), so the later TurnComplete sees it.  Token-count:
   thread/tokenUsage/updated first, account/rateLimits/updated
   second, each only when present.  Turn diff / plan updates
   are plain notifications, not tracked in thread state.
   track_and_send: observe into live projection BEFORE
   sending; media omission applies to the sent copy only. *)
let track_and_send_steps =
  [ "observe_server_notification"; "omit media (sent copy)"; "send" ]

let token_count_notification_order =
  [ "thread/tokenUsage/updated"; "account/rateLimits/updated" ]

(* Command item start/complete dedup: start emits item/started
   only when the projection has no in-progress item for
   (turn, item) -- approval-time start wins; complete emits
   only when an in-progress start was observed, reusing its
   startedAtMs, completedAtMs defaulting to now. *)
let command_item_start_decision ~has_in_progress_item =
  if has_in_progress_item then `Already_started else `Emit_started

let command_item_complete_decision ~observed_started_at_ms =
  match observed_started_at_ms with
  | Some started -> `Emit_completed started
  | None -> `Emit_nothing

(* ================= filters ================= *)
(* filters.rs compute_source_filters: None or empty source
   kinds -> INTERACTIVE_SESSION_SOURCES, no post-filter.  Any
   non-interactive kind (exec/appServer/subAgent*/unknown)
   forces post-filtering with an EMPTY allowed-sources list
   (store scan unfiltered, filter in memory); cli/vscode-only
   maps to core sources and still returns the post-filter.
   AppServer kind matches core SessionSource::Mcp. *)
let interactive_session_sources = [ "cli"; "vsCode" ]

let source_kind_requires_post_filter = function
  | "exec" | "appServer" | "subAgent" | "subAgentReview" | "subAgentCompact"
  | "subAgentThreadSpawn" | "subAgentOther" | "unknown" ->
      true
  | _ -> false

let compute_source_filters (source_kinds : string list option) :
    string list * string list option =
  match source_kinds with
  | None | Some [] -> (interactive_session_sources, None)
  | Some kinds ->
      if List.exists source_kind_requires_post_filter kinds then
        ([], Some kinds)
      else
        let allowed =
          List.filter_map
            (function
              | "cli" -> Some "cli" | "vsCode" -> Some "vsCode" | _ -> None)
            kinds
        in
        (allowed, Some kinds)

(* source_kind_matches over a core source descriptor:
   "cli" | "vsCode" | "exec" | "mcp" | "unknown" |
   "subAgent:review" | "subAgent:compact" |
   "subAgent:threadSpawn" | "subAgent:other". *)
let source_kind_matches ~core_source ~filter =
  List.exists
    (fun kind ->
      match kind with
      | "cli" -> core_source = "cli"
      | "vsCode" -> core_source = "vsCode"
      | "exec" -> core_source = "exec"
      | "appServer" -> core_source = "mcp"
      | "subAgent" ->
          String.length core_source >= 9
          && String.sub core_source 0 9 = "subAgent:"
      | "subAgentReview" -> core_source = "subAgent:review"
      | "subAgentCompact" -> core_source = "subAgent:compact"
      | "subAgentThreadSpawn" -> core_source = "subAgent:threadSpawn"
      | "subAgentOther" -> core_source = "subAgent:other"
      | "unknown" -> core_source = "unknown"
      | _ -> false)
    filter
