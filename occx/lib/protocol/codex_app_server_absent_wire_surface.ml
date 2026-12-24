(* Completeness round 27 (2026-12-25), protocol line: attribute /
   impl / field layer audit, app-server-protocol crate.  Pub
   types/constants whose names occurred nowhere in
   occx/lib/protocol (see Codex_attribute_impl_field_census):
   v1 LoginApiKeyParams / UserSavedConfig / SandboxSettings /
   InterruptConversationResponse (+ Tools, the v1 nested struct);
   v2 AccountSessionsLogoutParams, FeedbackParams,
   AgentMessageDeltaExtension, the six Guardian*ReviewAction
   structs, McpServerRefreshParams, ThreadTurnsListPage /
   ThreadItemsListPage / DeferredItemOutput, ConfigWriteErrorCode,
   ThreadRealtimeItemContent (camelCase wire + From<core> /
   from_persisted conversions; the core snake_case form lives in
   Codex_event_payloads), the whole protocol/v2/thread_list.rs
   deferred-image surface, SchemaFixtureOptions, and the
   MESSAGE_BOARD_CLIENT_NAME / JSONRPC_VERSION constants.
   Serde attributes are the semantics: rename_all camelCase,
   skip_serializing_none / skip_serializing_if, serde(default),
   untagged ThreadListInput/Item/Rows, flatten entries/turns,
   schemars/ts renames (ThreadTurnsListResponse /
   ThreadItemsListResponse).  Nested ThreadItem / Turn /
   UserInput values ride as their normalized wire JSON, as in
   the round-15..17 v2 codecs.  ococ overlap registered only. *)

module J = Codex_json
module Cfg = Codex_config_types
module P = Codex_event_payloads
module Proto = Codex_protocol_types
module Approvals = Codex_approvals
module V2 = Codex_app_server_v2_wire_codecs

let ( let* ) = Result.bind
let is_error = function Error _ -> true | Ok _ -> false
let opt_or_null f = function None -> J.Null | Some v -> f v
let str_field name value = (name, J.some (J.String value))
let opt_str_field name value =
  (name, J.some (opt_or_null (fun s -> J.String s) value))

let req_string ctx j field =
  match J.find field j with
  | Some (J.String s) -> Ok s
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx field)
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx field)

let opt_string_strict ctx j field =
  match J.find field j with
  | None | Some J.Null -> Ok None
  | Some (J.String s) -> Ok (Some s)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string or null" ctx field)

let required_opt_string ctx j field =
  match J.find field j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx field)
  | Some _ -> opt_string_strict ctx j field

(* ---- constants ---- *)
let message_board_client_name = "codex_message_board"
let jsonrpc_version = "2.0"

(* ---- protocol/v1.rs ---- *)
type login_api_key_params = { api_key : string }

let login_api_key_params_to_json p =
  J.obj [ str_field "apiKey" p.api_key ]

let login_api_key_params_of_json j =
  let* api_key = req_string "login_api_key_params" j "apiKey" in
  Ok { api_key }

type sandbox_settings = {
  writable_roots : string list;
  network_access : bool option;
  exclude_tmpdir_env_var : bool option;
  exclude_slash_tmp : bool option;
}

let sandbox_settings_to_json s =
  J.obj
    [
      ( "writableRoots",
        J.some (J.Array (List.map (fun r -> J.String r) s.writable_roots)) );
      ("networkAccess", J.some (opt_or_null J.bool s.network_access));
      ( "excludeTmpdirEnvVar",
        J.some (opt_or_null J.bool s.exclude_tmpdir_env_var) );
      ("excludeSlashTmp", J.some (opt_or_null J.bool s.exclude_slash_tmp));
    ]

let sandbox_settings_of_json j =
  (* writable_roots: #[serde(default)] *)
  let writable_roots =
    match J.find "writableRoots" j with
    | Some (J.Array xs) -> List.filter_map J.as_string xs
    | _ -> []
  in
  let opt_bool field =
    match J.find field j with
    | None ->
        Error (Printf.sprintf "sandbox_settings: missing field `%s`" field)
    | Some J.Null -> Ok None
    | Some (J.Bool b) -> Ok (Some b)
    | Some _ -> Error ("sandbox_settings." ^ field ^ ": expected bool or null")
  in
  let* network_access = opt_bool "networkAccess" in
  let* exclude_tmpdir_env_var = opt_bool "excludeTmpdirEnvVar" in
  let* exclude_slash_tmp = opt_bool "excludeSlashTmp" in
  Ok
    {
      writable_roots;
      network_access;
      exclude_tmpdir_env_var;
      exclude_slash_tmp;
    }

(* ForcedLoginMethod (protocol config_types, lowercase + Display);
   absent from occx before this round. *)
type forced_login_method = Forced_login_chatgpt | Forced_login_api

let forced_login_method_to_string = function
  | Forced_login_chatgpt -> "chatgpt"
  | Forced_login_api -> "api"

let forced_login_method_display = forced_login_method_to_string

let forced_login_method_of_string = function
  | "chatgpt" -> Ok Forced_login_chatgpt
  | "api" -> Ok Forced_login_api
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `chatgpt` or `api`" s)

(* ForcedChatgptWorkspaceIds (v2/config.rs): untagged
   Single(String) | Multiple(Vec<String>), into_vec. *)
type forced_chatgpt_workspace_ids =
  | Forced_workspace_single of string
  | Forced_workspace_multiple of string list

let forced_chatgpt_workspace_ids_into_vec = function
  | Forced_workspace_single value -> [ value ]
  | Forced_workspace_multiple values -> values

let forced_chatgpt_workspace_ids_to_json = function
  | Forced_workspace_single value -> J.String value
  | Forced_workspace_multiple values ->
      J.Array (List.map (fun v -> J.String v) values)

let forced_chatgpt_workspace_ids_of_json = function
  | J.String value -> Ok (Forced_workspace_single value)
  | J.Array xs ->
      let rec go acc = function
        | [] -> Ok (Forced_workspace_multiple (List.rev acc))
        | J.String s :: rest -> go (s :: acc) rest
        | _ :: _ -> Error "forced_chatgpt_workspace_ids: expected string array"
      in
      go [] xs
  | _ -> Error "forced_chatgpt_workspace_ids: expected string or string array"

type tools = { web_search : bool option }

let tools_to_json t =
  J.obj [ ("webSearch", J.some (opt_or_null J.bool t.web_search)) ]

let tools_of_json j =
  match J.find "webSearch" j with
  | None -> Error "tools: missing field `webSearch`"
  | Some J.Null -> Ok { web_search = None }
  | Some (J.Bool b) -> Ok { web_search = Some b }
  | Some _ -> Error "tools.webSearch: expected bool or null"

type user_saved_config = {
  approval_policy : Cfg.ask_for_approval option;
  sandbox_mode : Cfg.sandbox_mode option;
  sandbox_settings : sandbox_settings option;
  forced_chatgpt_workspace_id : forced_chatgpt_workspace_ids option;
  forced_login_method : forced_login_method option;
  model : string option;
  model_reasoning_effort : Cfg.reasoning_effort option;
  model_reasoning_summary : Cfg.reasoning_summary option;
  model_verbosity : Cfg.verbosity option;
  tools : tools option;
}

let user_saved_config_to_json c =
  J.obj
    [
      ( "approvalPolicy",
        J.some (opt_or_null Cfg.ask_for_approval_to_json c.approval_policy) );
      ( "sandboxMode",
        J.some
          (opt_or_null
             (fun m -> J.String (Cfg.sandbox_mode_to_string m))
             c.sandbox_mode) );
      ( "sandboxSettings",
        J.some (opt_or_null sandbox_settings_to_json c.sandbox_settings) );
      ( "forcedChatgptWorkspaceId",
        J.some
          (opt_or_null forced_chatgpt_workspace_ids_to_json
             c.forced_chatgpt_workspace_id) );
      ( "forcedLoginMethod",
        J.some
          (opt_or_null
             (fun m -> J.String (forced_login_method_to_string m))
             c.forced_login_method) );
      opt_str_field "model" c.model;
      ( "modelReasoningEffort",
        J.some
          (opt_or_null Cfg.reasoning_effort_to_json c.model_reasoning_effort)
      );
      ( "modelReasoningSummary",
        J.some
          (opt_or_null
             (fun s -> J.String (Cfg.reasoning_summary_to_string s))
             c.model_reasoning_summary) );
      ( "modelVerbosity",
        J.some
          (opt_or_null
             (fun v -> J.String (Cfg.verbosity_to_string v))
             c.model_verbosity) );
      ("tools", J.some (opt_or_null tools_to_json c.tools));
    ]

let user_saved_config_of_json j =
  let nested field decode =
    match J.find field j with
    | None -> Error ("user_saved_config: missing field `" ^ field ^ "`")
    | Some J.Null -> Ok None
    | Some v -> (
        match decode v with Ok x -> Ok (Some x) | Error e -> Error e)
  in
  let scalar field of_string =
    nested field (function
      | J.String s -> of_string s
      | _ -> Error ("user_saved_config." ^ field ^ ": expected string"))
  in
  let* approval_policy =
    nested "approvalPolicy" Cfg.ask_for_approval_of_json
  in
  let* sandbox_mode = scalar "sandboxMode" Cfg.sandbox_mode_of_string in
  let* sandbox_settings = nested "sandboxSettings" sandbox_settings_of_json in
  let* forced_chatgpt_workspace_id =
    nested "forcedChatgptWorkspaceId" forced_chatgpt_workspace_ids_of_json
  in
  let* forced_login_method =
    scalar "forcedLoginMethod" forced_login_method_of_string
  in
  let* model = required_opt_string "user_saved_config" j "model" in
  let* model_reasoning_effort =
    nested "modelReasoningEffort" Cfg.reasoning_effort_of_json
  in
  let* model_reasoning_summary =
    scalar "modelReasoningSummary" Cfg.reasoning_summary_of_string
  in
  let* model_verbosity = scalar "modelVerbosity" Cfg.verbosity_of_string in
  let* tools = nested "tools" tools_of_json in
  Ok
    {
      approval_policy;
      sandbox_mode;
      sandbox_settings;
      forced_chatgpt_workspace_id;
      forced_login_method;
      model;
      model_reasoning_effort;
      model_reasoning_summary;
      model_verbosity;
      tools;
    }

type interrupt_conversation_response = {
  abort_reason : Proto.turn_abort_reason;
}

let turn_abort_reason_of_string = function
  | "interrupted" -> Ok Proto.Abort_interrupted
  | "replaced" -> Ok Proto.Abort_replaced
  | "review_ended" -> Ok Proto.Abort_review_ended
  | "budget_limited" -> Ok Proto.Abort_budget_limited
  | s -> Error ("unknown turn abort reason: " ^ s)

let interrupt_conversation_response_to_json r =
  J.obj
    [ str_field "abortReason" (Proto.turn_abort_reason_to_string r.abort_reason) ]

let interrupt_conversation_response_of_json j =
  let* text = req_string "interrupt_conversation_response" j "abortReason" in
  let* abort_reason = turn_abort_reason_of_string text in
  Ok { abort_reason }

(* ---- protocol/v2/account.rs ---- *)
type account_sessions_logout_params = { session_id : string }

let account_sessions_logout_params_to_json p =
  J.obj [ str_field "sessionId" p.session_id ]

let account_sessions_logout_params_of_json j =
  let* session_id = req_string "account_sessions_logout_params" j "sessionId" in
  Ok { session_id }

(* ---- protocol/v2/feedback.rs ----
   include_logs: default + skip_serializing_if Not::not;
   reason/thread_id/extra_log_files/tags are required-nullable
   (ts optional = nullable is a TS-only annotation). *)
type feedback_params = {
  classification : string;
  reason : string option;
  thread_id : string option;
  include_logs : bool;
  extra_log_files : string list option;
  tags : (string * string) list option;
}

let feedback_params_to_json p =
  J.obj
    [
      str_field "classification" p.classification;
      opt_str_field "reason" p.reason;
      opt_str_field "threadId" p.thread_id;
      ("includeLogs", if p.include_logs then J.some (J.Bool true) else None);
      ( "extraLogFiles",
        J.some
          (opt_or_null
             (fun xs -> J.Array (List.map (fun s -> J.String s) xs))
             p.extra_log_files) );
      ( "tags",
        J.some
          (opt_or_null
             (fun pairs ->
               J.Object (List.map (fun (k, v) -> (k, J.String v)) pairs))
             p.tags) );
    ]

let feedback_params_of_json j =
  let* classification = req_string "feedback_params" j "classification" in
  let* reason = required_opt_string "feedback_params" j "reason" in
  let* thread_id = required_opt_string "feedback_params" j "threadId" in
  let include_logs = J.bool_or j "includeLogs" false in
  let* extra_log_files =
    match J.find "extraLogFiles" j with
    | None -> Error "feedback_params: missing field `extraLogFiles`"
    | Some J.Null -> Ok None
    | Some (J.Array xs) -> Ok (Some (List.filter_map J.as_string xs))
    | Some _ -> Error "feedback_params.extraLogFiles: expected array or null"
  in
  let* tags =
    match J.find "tags" j with
    | None -> Error "feedback_params: missing field `tags`"
    | Some J.Null -> Ok None
    | Some (J.Object fields) ->
        let rec go acc = function
          | [] -> Ok (Some (List.rev acc))
          | (k, J.String v) :: rest -> go ((k, v) :: acc) rest
          | (k, _) :: _ -> Error ("feedback_params.tags." ^ k ^ ": expected string")
        in
        go [] fields
    | Some _ -> Error "feedback_params.tags: expected object or null"
  in
  Ok { classification; reason; thread_id; include_logs; extra_log_files; tags }

(* ---- protocol/v2/item.rs ----
   AgentMessageDeltaExtension: public builds omit all encoded
   fields; the struct is empty and skip_serializing_none. *)
type agent_message_delta_extension = Agent_message_delta_extension

let agent_message_delta_extension_to_json Agent_message_delta_extension =
  J.obj []

let agent_message_delta_extension_of_json = function
  | J.Object _ -> Ok Agent_message_delta_extension
  | _ -> Error "agent_message_delta_extension: expected object"

(* GuardianCommandSource (v2): rename_all camelCase --
   shell | unifiedExec (core label is unified_exec). *)
type guardian_command_source = P.guardian_command_source =
  | Guardian_shell
  | Guardian_unified_exec

let guardian_command_source_to_string = function
  | Guardian_shell -> "shell"
  | Guardian_unified_exec -> "unifiedExec"

let guardian_command_source_of_string = function
  | "shell" -> Ok Guardian_shell
  | "unifiedExec" -> Ok Guardian_unified_exec
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `shell` or `unifiedExec`" s)

type guardian_command_review_action = {
  source : guardian_command_source;
  command : string;
  cwd : string;
}

let guardian_command_review_action_to_json a =
  J.obj
    [
      str_field "source" (guardian_command_source_to_string a.source);
      str_field "command" a.command;
      str_field "cwd" a.cwd;
    ]

let guardian_command_review_action_of_json j =
  let* source_text = req_string "guardian_command_review_action" j "source" in
  let* source = guardian_command_source_of_string source_text in
  let* command = req_string "guardian_command_review_action" j "command" in
  let* cwd = req_string "guardian_command_review_action" j "cwd" in
  Ok { source; command; cwd }

type guardian_execve_review_action = {
  source : guardian_command_source;
  program : string;
  argv : string list;
  cwd : string;
}

let guardian_execve_review_action_to_json a =
  J.obj
    [
      str_field "source" (guardian_command_source_to_string a.source);
      str_field "program" a.program;
      ("argv", J.some (J.Array (List.map (fun s -> J.String s) a.argv)));
      str_field "cwd" a.cwd;
    ]

let guardian_execve_review_action_of_json j =
  let* source_text = req_string "guardian_execve_review_action" j "source" in
  let* source = guardian_command_source_of_string source_text in
  let* program = req_string "guardian_execve_review_action" j "program" in
  let* cwd = req_string "guardian_execve_review_action" j "cwd" in
  Ok { source; program; argv = J.string_list j "argv"; cwd }

type guardian_apply_patch_review_action = {
  cwd : string;
  files : string list;
}

let guardian_apply_patch_review_action_to_json a =
  J.obj
    [
      str_field "cwd" a.cwd;
      ("files", J.some (J.Array (List.map (fun s -> J.String s) a.files)));
    ]

let guardian_apply_patch_review_action_of_json j =
  let* cwd = req_string "guardian_apply_patch_review_action" j "cwd" in
  Ok { cwd; files = J.string_list j "files" }

type guardian_network_access_review_action = {
  target : string;
  host : string;
  protocol : Approvals.network_approval_protocol;
  port : int;
}

let guardian_network_access_review_action_to_json a =
  J.obj
    [
      str_field "target" a.target;
      str_field "host" a.host;
      str_field "protocol"
        (Approvals.network_approval_protocol_to_string a.protocol);
      ("port", J.some (J.int a.port));
    ]

let guardian_network_access_review_action_of_json j =
  let* target = req_string "guardian_network_access_review_action" j "target" in
  let* host = req_string "guardian_network_access_review_action" j "host" in
  let* protocol_text =
    req_string "guardian_network_access_review_action" j "protocol"
  in
  let* protocol =
    Approvals.network_approval_protocol_of_string protocol_text
  in
  match Option.bind (J.find "port" j) J.as_int with
  | Some port when port >= 0 && port <= 65535 ->
      Ok { target; host; protocol; port }
  | _ -> Error "guardian_network_access_review_action.port: expected u16"

type guardian_mcp_tool_call_review_action = {
  server : string;
  tool_name : string;
  connector_id : string option;
  connector_name : string option;
  tool_title : string option;
}

let guardian_mcp_tool_call_review_action_to_json a =
  J.obj
    [
      str_field "server" a.server;
      str_field "toolName" a.tool_name;
      opt_str_field "connectorId" a.connector_id;
      opt_str_field "connectorName" a.connector_name;
      opt_str_field "toolTitle" a.tool_title;
    ]

let guardian_mcp_tool_call_review_action_of_json j =
  let ctx = "guardian_mcp_tool_call_review_action" in
  let* server = req_string ctx j "server" in
  let* tool_name = req_string ctx j "toolName" in
  let* connector_id = required_opt_string ctx j "connectorId" in
  let* connector_name = required_opt_string ctx j "connectorName" in
  let* tool_title = required_opt_string ctx j "toolTitle" in
  Ok { server; tool_name; connector_id; connector_name; tool_title }

(* permissions rides as the v2 RequestPermissionProfile wire
   (camelCase, deny_unknown_fields), normalized by the round-15
   codec. *)
type guardian_request_permissions_review_action = {
  reason : string option;
  permissions : J.t;
}

let guardian_request_permissions_review_action_to_json a =
  match V2.request_permission_profile_to_json a.permissions with
  | Error e -> Error e
  | Ok permissions ->
      Ok
        (J.obj
           [
             opt_str_field "reason" a.reason;
             ("permissions", J.some permissions);
           ])

let guardian_request_permissions_review_action_of_json j =
  let* reason =
    required_opt_string "guardian_request_permissions_review_action" j "reason"
  in
  match J.find "permissions" j with
  | None ->
      Error "guardian_request_permissions_review_action: missing field `permissions`"
  | Some permissions -> (
      match V2.request_permission_profile_of_json permissions with
      | Ok permissions -> Ok { reason; permissions }
      | Error e -> Error e)

(* ---- protocol/v2/mcp.rs ---- *)
type mcp_server_refresh_params = Mcp_server_refresh_params

let mcp_server_refresh_params_to_json Mcp_server_refresh_params = J.obj []

let mcp_server_refresh_params_of_json = function
  | J.Object _ -> Ok Mcp_server_refresh_params
  | _ -> Error "mcp_server_refresh_params: expected object"

(* ---- protocol/v2/thread.rs pages ----
   ThreadTurnsListPage<Rows> / ThreadItemsListPage<Rows>:
   schemars/ts rename to *Response; items_revision is
   #[serde(default)] (missing -> null on re-render), cursors are
   required-nullable. *)
type 'rows thread_turns_list_page = {
  turns_data : 'rows;
  items_revision : string option;
  turns_next_cursor : string option;
  turns_backwards_cursor : string option;
}

type 'rows thread_items_list_page = {
  items_data : 'rows;
  items_next_cursor : string option;
  items_backwards_cursor : string option;
}

let thread_turns_list_page_to_json rows_to_json page =
  J.obj
    [
      ("data", J.some (rows_to_json page.turns_data));
      opt_str_field "itemsRevision" page.items_revision;
      opt_str_field "nextCursor" page.turns_next_cursor;
      opt_str_field "backwardsCursor" page.turns_backwards_cursor;
    ]

let thread_turns_list_page_of_json rows_of_json j =
  match J.find "data" j with
  | None -> Error "thread_turns_list_page: missing field `data`"
  | Some data -> (
      match rows_of_json data with
      | Error e -> Error e
      | Ok turns_data ->
          let* items_revision =
            opt_string_strict "thread_turns_list_page" j "itemsRevision"
          in
          let* turns_next_cursor =
            required_opt_string "thread_turns_list_page" j "nextCursor"
          in
          let* turns_backwards_cursor =
            required_opt_string "thread_turns_list_page" j "backwardsCursor"
          in
          Ok
            {
              turns_data;
              items_revision;
              turns_next_cursor;
              turns_backwards_cursor;
            })

let thread_items_list_page_to_json rows_to_json page =
  J.obj
    [
      ("data", J.some (rows_to_json page.items_data));
      opt_str_field "nextCursor" page.items_next_cursor;
      opt_str_field "backwardsCursor" page.items_backwards_cursor;
    ]

let thread_items_list_page_of_json rows_of_json j =
  match J.find "data" j with
  | None -> Error "thread_items_list_page: missing field `data`"
  | Some data -> (
      match rows_of_json data with
      | Error e -> Error e
      | Ok items_data ->
          let* items_next_cursor =
            required_opt_string "thread_items_list_page" j "nextCursor"
          in
          let* items_backwards_cursor =
            required_opt_string "thread_items_list_page" j "backwardsCursor"
          in
          Ok { items_data; items_next_cursor; items_backwards_cursor })

(* DeferredItemOutput: thiserror Display. *)
type deferred_item_output = { turn_id : string; item_id : string }

let deferred_item_output_to_string e =
  Printf.sprintf "output for item %s in turn %s is deferred" e.item_id
    e.turn_id

(* ---- protocol/v2/config.rs: ConfigWriteErrorCode ---- *)
type config_write_error_code =
  | Config_layer_readonly
  | Config_requirement_readonly
  | Config_version_conflict
  | Config_validation_error
  | Config_path_not_found
  | Config_schema_unknown_key
  | User_layer_not_found

let config_write_error_code_to_string = function
  | Config_layer_readonly -> "configLayerReadonly"
  | Config_requirement_readonly -> "configRequirementReadonly"
  | Config_version_conflict -> "configVersionConflict"
  | Config_validation_error -> "configValidationError"
  | Config_path_not_found -> "configPathNotFound"
  | Config_schema_unknown_key -> "configSchemaUnknownKey"
  | User_layer_not_found -> "userLayerNotFound"

let config_write_error_code_of_string = function
  | "configLayerReadonly" -> Ok Config_layer_readonly
  | "configRequirementReadonly" -> Ok Config_requirement_readonly
  | "configVersionConflict" -> Ok Config_version_conflict
  | "configValidationError" -> Ok Config_validation_error
  | "configPathNotFound" -> Ok Config_path_not_found
  | "configSchemaUnknownKey" -> Ok Config_schema_unknown_key
  | "userLayerNotFound" -> Ok User_layer_not_found
  | s -> Error ("unknown config write error code: " ^ s)

(* ---- protocol/v2/realtime.rs: ThreadRealtimeItemContent ----
   tag = "type", rename_all camelCase, rename_all_fields
   camelCase.  From<CoreRealtimeItem> presents Frame as
   TranscriptSegment (live/mixed timeline APIs);
   from_persisted preserves the canonical sealed shape.  Core
   RealtimeSessionClosed carries final_frame_sequence, which the
   app-server content drops. *)
type thread_realtime_transcript_role = P.realtime_transcript_role =
  | Transcript_user
  | Transcript_assistant

type thread_realtime_handoff_mode = P.realtime_handoff_mode =
  | Realtime_handoff_start
  | Realtime_handoff_steer

type thread_realtime_session_input_reason = P.session_input_reason =
  | Session_input_chunk
  | Session_input_session_end

type thread_realtime_session_outcome = P.realtime_session_outcome =
  | Realtime_ended
  | Realtime_failed

type thread_realtime_bem_item_presentation = P.bem_item_presentation =
  | Bem_whole_item
  | Bem_inline_markdown
  | Bem_inline_visualization of { index : int64 }

type thread_realtime_voice_transcript = {
  role : thread_realtime_transcript_role;
  text : string;
}

type thread_realtime_frame_channels = {
  voice_transcript : thread_realtime_voice_transcript;
}

type thread_realtime_item_content =
  | Thread_realtime_session_started
  | Thread_realtime_frame of { channels : thread_realtime_frame_channels }
  | Thread_realtime_transcript_segment of {
      role : thread_realtime_transcript_role;
      text : string;
    }
  | Thread_realtime_bem_item_promoted of {
      turn_id : string;
      item_id : string;
      presentation : thread_realtime_bem_item_presentation;
    }
  | Thread_realtime_session_closed of {
      outcome : thread_realtime_session_outcome;
    }
  | Thread_realtime_turn_input_accepted of {
      handoff_id : string;
      turn_id : string;
      mode : thread_realtime_handoff_mode;
      source_event_ids : string list;
      input_item_id : string;
      input : string;
    }
  | Thread_realtime_session_input_saved of {
      reason : thread_realtime_session_input_reason;
      source_event_ids : string list;
      input_item_id : string;
      input : string;
    }

let thread_realtime_bem_item_presentation_to_json = function
  | Bem_whole_item -> J.obj [ str_field "type" "wholeItem" ]
  | Bem_inline_markdown -> J.obj [ str_field "type" "inlineMarkdown" ]
  | Bem_inline_visualization { index } ->
      J.obj
        [ str_field "type" "inlineVisualization"; ("index", J.some (J.int64 index)) ]

let thread_realtime_bem_item_presentation_of_json j =
  match J.opt_string j "type" with
  | Some "wholeItem" -> Ok Bem_whole_item
  | Some "inlineMarkdown" -> Ok Bem_inline_markdown
  | Some "inlineVisualization" ->
      Ok (Bem_inline_visualization { index = J.int64_or j "index" 0L })
  | Some other -> Error ("unknown bem presentation: " ^ other)
  | None -> Error "thread_realtime_bem_item_presentation: missing type"

let thread_realtime_item_content_to_json = function
  | Thread_realtime_session_started ->
      J.obj [ str_field "type" "realtimeSessionStarted" ]
  | Thread_realtime_frame { channels } ->
      J.obj
        [
          str_field "type" "frame";
          ( "channels",
            J.some
              (J.obj
                 [
                   ( "voiceTranscript",
                     J.some
                       (J.obj
                          [
                            str_field "role"
                              (P.realtime_transcript_role_to_string
                                 channels.voice_transcript.role);
                            str_field "text" channels.voice_transcript.text;
                          ]) );
                 ]) );
        ]
  | Thread_realtime_transcript_segment { role; text } ->
      J.obj
        [
          str_field "type" "transcriptSegment";
          str_field "role" (P.realtime_transcript_role_to_string role);
          str_field "text" text;
        ]
  | Thread_realtime_bem_item_promoted { turn_id; item_id; presentation } ->
      J.obj
        [
          str_field "type" "bemItemPromoted";
          str_field "turnId" turn_id;
          str_field "itemId" item_id;
          ( "presentation",
            J.some (thread_realtime_bem_item_presentation_to_json presentation) );
        ]
  | Thread_realtime_session_closed { outcome } ->
      J.obj
        [
          str_field "type" "realtimeSessionClosed";
          str_field "outcome" (P.realtime_session_outcome_to_string outcome);
        ]
  | Thread_realtime_turn_input_accepted
      { handoff_id; turn_id; mode; source_event_ids; input_item_id; input } ->
      J.obj
        [
          str_field "type" "turnInputAccepted";
          str_field "handoffId" handoff_id;
          str_field "turnId" turn_id;
          str_field "mode" (P.realtime_handoff_mode_to_string mode);
          ( "sourceEventIds",
            J.some (J.Array (List.map (fun s -> J.String s) source_event_ids)) );
          str_field "inputItemId" input_item_id;
          str_field "input" input;
        ]
  | Thread_realtime_session_input_saved
      { reason; source_event_ids; input_item_id; input } ->
      J.obj
        [
          str_field "type" "sessionInputSaved";
          str_field "reason"
            (match reason with
             | Session_input_chunk -> "chunk"
             | Session_input_session_end -> "sessionEnd");
          ( "sourceEventIds",
            J.some (J.Array (List.map (fun s -> J.String s) source_event_ids)) );
          str_field "inputItemId" input_item_id;
          str_field "input" input;
        ]

let thread_realtime_item_content_of_json j =
  let ctx = "thread_realtime_item_content" in
  match J.opt_string j "type" with
  | Some "realtimeSessionStarted" -> Ok Thread_realtime_session_started
  | Some "frame" -> (
      match J.find "channels" j with
      | Some channels -> (
          match J.find "voiceTranscript" channels with
          | Some transcript -> (
              match
                ( Option.bind (J.opt_string transcript "role")
                    P.realtime_transcript_role_of_string,
                  J.opt_string transcript "text" )
              with
              | Some role, Some text ->
                  Ok
                    (Thread_realtime_frame
                       { channels = { voice_transcript = { role; text } } })
              | _ -> Error (ctx ^ ".channels.voiceTranscript: invalid"))
          | None -> Error (ctx ^ ".channels: missing field `voiceTranscript`"))
      | None -> Error (ctx ^ ": missing field `channels`"))
  | Some "transcriptSegment" -> (
      match
        ( Option.bind (J.opt_string j "role")
            P.realtime_transcript_role_of_string,
          J.opt_string j "text" )
      with
      | Some role, Some text ->
          Ok (Thread_realtime_transcript_segment { role; text })
      | _ -> Error (ctx ^ ": invalid transcriptSegment"))
  | Some "bemItemPromoted" ->
      let* turn_id = req_string ctx j "turnId" in
      let* item_id = req_string ctx j "itemId" in
      (match J.find "presentation" j with
       | None -> Error (ctx ^ ": missing field `presentation`")
       | Some presentation -> (
           match thread_realtime_bem_item_presentation_of_json presentation with
           | Ok presentation ->
               Ok
                 (Thread_realtime_bem_item_promoted
                    { turn_id; item_id; presentation })
           | Error e -> Error e))
  | Some "realtimeSessionClosed" -> (
      match J.opt_string j "outcome" with
      | Some "ended" ->
          Ok (Thread_realtime_session_closed { outcome = Realtime_ended })
      | Some "failed" ->
          Ok (Thread_realtime_session_closed { outcome = Realtime_failed })
      | _ -> Error (ctx ^ ".outcome: unknown variant"))
  | Some "turnInputAccepted" ->
      let* handoff_id = req_string ctx j "handoffId" in
      let* turn_id = req_string ctx j "turnId" in
      let* mode =
        match J.opt_string j "mode" with
        | Some "start" -> Ok Realtime_handoff_start
        | Some "steer" -> Ok Realtime_handoff_steer
        | _ -> Error (ctx ^ ".mode: unknown variant")
      in
      let* input_item_id = req_string ctx j "inputItemId" in
      let* input = req_string ctx j "input" in
      Ok
        (Thread_realtime_turn_input_accepted
           {
             handoff_id;
             turn_id;
             mode;
             source_event_ids = J.string_list j "sourceEventIds";
             input_item_id;
             input;
           })
  | Some "sessionInputSaved" ->
      let* reason =
        match J.opt_string j "reason" with
        | Some "chunk" -> Ok Session_input_chunk
        | Some "sessionEnd" -> Ok Session_input_session_end
        | _ -> Error (ctx ^ ".reason: unknown variant")
      in
      let* input_item_id = req_string ctx j "inputItemId" in
      let* input = req_string ctx j "input" in
      Ok
        (Thread_realtime_session_input_saved
           {
             reason;
             source_event_ids = J.string_list j "sourceEventIds";
             input_item_id;
             input;
           })
  | Some other -> Error ("unknown variant `" ^ other ^ "` for " ^ ctx)
  | None -> Error (ctx ^ ": missing field `type`")

(* From<core> conversions. *)
let thread_realtime_item_content_of_core_persisted
    (content : P.realtime_item_content) =
  match content with
  | P.Realtime_session_started -> Thread_realtime_session_started
  | P.Realtime_frame { voice_transcript } ->
      Thread_realtime_frame
        {
          channels =
            {
              voice_transcript =
                {
                  role = voice_transcript.P.rvt_role;
                  text = voice_transcript.P.rvt_text;
                };
            };
        }
  | P.Realtime_transcript_segment { role; text } ->
      Thread_realtime_transcript_segment { role; text }
  | P.Realtime_bem_item_promoted { turn_id; item_id; presentation } ->
      Thread_realtime_bem_item_promoted { turn_id; item_id; presentation }
  | P.Realtime_session_closed { outcome; final_frame_sequence = _ } ->
      Thread_realtime_session_closed { outcome }
  | P.Realtime_turn_input_accepted
      { handoff_id; turn_id; mode; source_event_ids; input_item_id; input } ->
      Thread_realtime_turn_input_accepted
        { handoff_id; turn_id; mode; source_event_ids; input_item_id; input }
  | P.Realtime_session_input_saved
      { reason; source_event_ids; input_item_id; input } ->
      Thread_realtime_session_input_saved
        { reason; source_event_ids; input_item_id; input }

(* impl From<CoreRealtimeItem>: Frame presents as TranscriptSegment. *)
let thread_realtime_item_content_of_core content =
  match thread_realtime_item_content_of_core_persisted content with
  | Thread_realtime_frame { channels } ->
      Thread_realtime_transcript_segment
        {
          role = channels.voice_transcript.role;
          text = channels.voice_transcript.text;
        }
  | other -> other

(* ---- protocol/v2/thread_list.rs ----
   Deferred-image history surface.  ThreadListInput / Item /
   Rows are untagged; DeferredImageInput / Payload are
   tag = "type" camelCase with camelCase fields. *)
type thread_image_ref = {
  turn_id : string;
  item_id : string;
  index : int64;
  width : int64 option;
  height : int64 option;
  source_key : string option;
}

let thread_image_ref_to_json r =
  J.obj
    [
      str_field "turnId" r.turn_id;
      str_field "itemId" r.item_id;
      ("index", J.some (J.int64 r.index));
      ("width", J.some (opt_or_null J.int64 r.width));
      ("height", J.some (opt_or_null J.int64 r.height));
      opt_str_field "sourceKey" r.source_key;
    ]

let thread_image_ref_of_json j =
  let ctx = "thread_image_ref" in
  let* turn_id = req_string ctx j "turnId" in
  let* item_id = req_string ctx j "itemId" in
  match J.opt_int64 j "index" with
  | None -> Error (ctx ^ ": missing field `index`")
  | Some index ->
      let* width =
        match J.find "width" j with
        | None -> Error (ctx ^ ": missing field `width`")
        | Some J.Null -> Ok None
        | Some v -> Ok (J.as_int64 v)
      in
      let* height =
        match J.find "height" j with
        | None -> Error (ctx ^ ": missing field `height`")
        | Some J.Null -> Ok None
        | Some v -> Ok (J.as_int64 v)
      in
      let* source_key = required_opt_string ctx j "sourceKey" in
      Ok { turn_id; item_id; index; width; height; source_key }

type deferred_image_input =
  | Deferred_image of {
      image_ref : thread_image_ref;
      detail : string option;
    }

let image_detail_variants = [ "auto"; "low"; "high"; "original" ]

let deferred_image_input_to_json = function
  | Deferred_image { image_ref; detail } ->
      J.obj
        [
          str_field "type" "image";
          ("imageRef", J.some (thread_image_ref_to_json image_ref));
          opt_str_field "detail" detail;
        ]

let deferred_image_input_of_json j =
  match J.opt_string j "type" with
  | Some "image" -> (
      match J.find "imageRef" j with
      | None -> Error "deferred_image_input: missing field `imageRef`"
      | Some image_ref -> (
          match thread_image_ref_of_json image_ref with
          | Error e -> Error e
          | Ok image_ref ->
              let detail = J.opt_string j "detail" in
              (match detail with
               | Some d when not (List.mem d image_detail_variants) ->
                   Error ("unknown image detail: " ^ d)
               | _ -> Ok (Deferred_image { image_ref; detail }))))
  | Some other -> Error ("unknown variant `" ^ other ^ "` for deferred_image_input")
  | None -> Error "deferred_image_input: missing field `type`"

(* ThreadListInput: untagged Input(UserInput) | Deferred.
   UserInput rides as normalized wire JSON; a deferred image is
   recognized by its imageRef, which no UserInput variant has. *)
type thread_list_input =
  | Thread_list_input of J.t
  | Thread_list_deferred of deferred_image_input

let thread_list_input_to_json = function
  | Thread_list_input json -> json
  | Thread_list_deferred deferred -> deferred_image_input_to_json deferred

let thread_list_input_of_json j =
  match J.find "imageRef" j with
  | Some _ -> (
      match deferred_image_input_of_json j with
      | Ok deferred -> Ok (Thread_list_deferred deferred)
      | Error e -> Error e)
  | None -> Ok (Thread_list_input j)

type deferred_image_payload =
  | Deferred_user_message of {
      id : string;
      client_id : string option;
      content : thread_list_input list;
    }
  | Deferred_image_generation of {
      id : string;
      status : string;
      revised_prompt : string option;
      image_ref : thread_image_ref;
      transparent_background : bool option;
      failure : J.t option;
      saved_path : string option;
      saved_path_uri : J.t option;
      saved_path_display : string option;
      input_images : J.t list;
      generation_id : string option;
      image_metadata : (string * J.t) list;
    }

let deferred_image_payload_to_json = function
  | Deferred_user_message { id; client_id; content } ->
      J.obj
        [
          str_field "type" "userMessage";
          str_field "id" id;
          opt_str_field "clientId" client_id;
          ( "content",
            J.some (J.Array (List.map thread_list_input_to_json content)) );
        ]
  | Deferred_image_generation p ->
      J.obj
        [
          str_field "type" "imageGeneration";
          str_field "id" p.id;
          str_field "status" p.status;
          opt_str_field "revisedPrompt" p.revised_prompt;
          ("imageRef", J.some (thread_image_ref_to_json p.image_ref));
          (* transparent_background: default, rendered null *)
          ( "transparentBackground",
            J.some (opt_or_null J.bool p.transparent_background) );
          ("failure", J.some (opt_or_null (fun v -> v) p.failure));
          (* saved_path: default + skip_serializing_if none *)
          ("savedPath", J.opt (fun s -> J.String s) p.saved_path);
          ("savedPathUri", J.some (opt_or_null (fun v -> v) p.saved_path_uri));
          opt_str_field "savedPathDisplay" p.saved_path_display;
          ( "inputImages",
            if p.input_images = [] then None
            else J.some (J.Array p.input_images) );
          opt_str_field "generationId" p.generation_id;
          ( "imageMetadata",
            if p.image_metadata = [] then None
            else J.some (J.Object p.image_metadata) );
        ]

let deferred_image_payload_of_json j =
  match J.opt_string j "type" with
  | Some "userMessage" ->
      let* id = req_string "deferred_image_payload" j "id" in
      let* client_id =
        required_opt_string "deferred_image_payload" j "clientId"
      in
      let content_json =
        match J.find "content" j with Some (J.Array xs) -> xs | _ -> []
      in
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match thread_list_input_of_json x with
            | Ok input -> go (input :: acc) rest
            | Error e -> Error e)
      in
      let* content = go [] content_json in
      Ok (Deferred_user_message { id; client_id; content })
  | Some "imageGeneration" ->
      let ctx = "deferred_image_payload" in
      let* id = req_string ctx j "id" in
      let* status = req_string ctx j "status" in
      let* revised_prompt = required_opt_string ctx j "revisedPrompt" in
      (match J.find "imageRef" j with
       | None -> Error (ctx ^ ": missing field `imageRef`")
       | Some image_ref_json -> (
           match thread_image_ref_of_json image_ref_json with
           | Error e -> Error e
           | Ok image_ref ->
               let* generation_id = required_opt_string ctx j "generationId" in
               Ok
                 (Deferred_image_generation
                    {
                      id;
                      status;
                      revised_prompt;
                      image_ref;
                      transparent_background =
                        J.opt_bool j "transparentBackground";
                      failure =
                        (match J.find "failure" j with
                         | Some J.Null | None -> None
                         | Some v -> Some v);
                      saved_path = J.opt_string j "savedPath";
                      saved_path_uri =
                        (match J.find "savedPathUri" j with
                         | Some J.Null | None -> None
                         | Some v -> Some v);
                      saved_path_display = J.opt_string j "savedPathDisplay";
                      input_images =
                        (match J.find "inputImages" j with
                         | Some (J.Array xs) -> xs
                         | _ -> []);
                      generation_id;
                      image_metadata =
                        (match J.find "imageMetadata" j with
                         | Some (J.Object fields) -> fields
                         | _ -> []);
                    })))
  | Some other ->
      Error ("unknown variant `" ^ other ^ "` for deferred_image_payload")
  | None -> Error "deferred_image_payload: missing field `type`"

(* ThreadListItem: untagged Item(ThreadItem) |
   Deferred{#[serde(flatten)] item: ThreadItem<DeferredImagePayload>}.
   Both ride as wire JSON; the deferred form is the one whose
   payload carries an imageRef. *)
type thread_list_item =
  | Thread_list_item of J.t
  | Thread_list_deferred_item of J.t

let thread_list_item_to_json = function
  | Thread_list_item json -> json
  | Thread_list_deferred_item json -> json

let thread_list_item_of_json j =
  match J.find "imageRef" j with
  | Some _ -> Ok (Thread_list_deferred_item j)
  | None -> Ok (Thread_list_item j)

(* ThreadListEntry / ThreadListTurn: flatten wrappers. *)
type thread_list_entry = { entry : J.t }

let thread_list_entry_to_json e = e.entry
let thread_list_entry_of_json j = Ok { entry = j }

type thread_list_turn = { turn : J.t; metadata : J.t option }

let thread_list_turn_to_json t =
  match t.turn with
  | J.Object fields ->
      J.Object
        (fields
        @ [ ("metadata", opt_or_null (fun v -> v) t.metadata) ])
  | other -> other

let thread_list_turn_of_json j =
  match j with
  | J.Object fields ->
      let metadata =
        match List.assoc_opt "metadata" fields with
        | Some J.Null | None -> None
        | Some v -> Some v
      in
      Ok { turn = J.Object (List.remove_assoc "metadata" fields); metadata }
  | _ -> Error "thread_list_turn: expected object"

(* ThreadListRows<T,U>: untagged Original(Vec<T>) |
   Projected(Vec<U>); both serialize as a single array. *)
type ('original, 'projected) thread_list_rows =
  | Thread_list_original of 'original list
  | Thread_list_projected of 'projected list

let thread_list_rows_to_json original_to_json projected_to_json = function
  | Thread_list_original rows ->
      J.Array (List.map original_to_json rows)
  | Thread_list_projected rows ->
      J.Array (List.map projected_to_json rows)

type thread_item_rows = (J.t, thread_list_entry) thread_list_rows
type thread_turn_rows = (J.t, thread_list_turn) thread_list_rows

(* From<ThreadItemsListResponse> / From<ThreadTurnsListResponse>
   for ClientResponsePayload: original rows, cursors preserved. *)
let thread_items_list_page_of_response page =
  {
    items_data = Thread_list_original page.items_data;
    items_next_cursor = page.items_next_cursor;
    items_backwards_cursor = page.items_backwards_cursor;
  }

let thread_turns_list_page_of_response page =
  {
    turns_data = Thread_list_original page.turns_data;
    items_revision = page.items_revision;
    turns_next_cursor = page.turns_next_cursor;
    turns_backwards_cursor = page.turns_backwards_cursor;
  }

(* ---- schema_fixtures.rs ---- *)
type schema_fixture_options = { experimental_api : bool }

let schema_fixture_options_default = { experimental_api = false }

(* ---- executable pins ---- *)

let checks =
  [
    ( "constants_and_v1_login",
      message_board_client_name = "codex_message_board"
      && jsonrpc_version = "2.0"
      && login_api_key_params_to_json { api_key = "k" }
         = J.of_string "{\"apiKey\":\"k\"}"
      && login_api_key_params_of_json (J.of_string "{\"apiKey\":\"k\"}")
         = Ok { api_key = "k" }
      && is_error (login_api_key_params_of_json (J.Object [])) );
    ( "sandbox_settings_writable_roots_default",
      (match
         sandbox_settings_of_json
           (J.of_string
              "{\"networkAccess\":null,\"excludeTmpdirEnvVar\":true,\"excludeSlashTmp\":null}")
       with
       | Ok s -> s.writable_roots = [] && s.exclude_tmpdir_env_var = Some true
       | Error _ -> false)
      && is_error (sandbox_settings_of_json (J.Object [])) );
    ( "user_saved_config_round_trip",
      let config =
        {
          approval_policy = Some Cfg.On_request;
          sandbox_mode = Some Cfg.Sandbox_workspace_write;
          sandbox_settings = None;
          forced_chatgpt_workspace_id =
            Some (Forced_workspace_multiple [ "a"; "b" ]);
          forced_login_method = Some Forced_login_chatgpt;
          model = Some "m";
          model_reasoning_effort = Some Cfg.Effort_high;
          model_reasoning_summary = Some Cfg.Summary_auto;
          model_verbosity = Some Cfg.Verbosity_low;
          tools = Some { web_search = Some true };
        }
      in
      user_saved_config_of_json (user_saved_config_to_json config) = Ok config
      && forced_chatgpt_workspace_ids_into_vec (Forced_workspace_single "x")
         = [ "x" ]
      && forced_login_method_display Forced_login_api = "api" );
    ( "interrupt_and_logout_params",
      interrupt_conversation_response_of_json
        (interrupt_conversation_response_to_json
           { abort_reason = Proto.Abort_budget_limited })
      = Ok { abort_reason = Proto.Abort_budget_limited }
      && account_sessions_logout_params_of_json
           (J.of_string "{\"sessionId\":\"s\"}")
         = Ok { session_id = "s" } );
    ( "feedback_params_include_logs_skip",
      let params =
        {
          classification = "bug";
          reason = None;
          thread_id = Some "t";
          include_logs = false;
          extra_log_files = None;
          tags = Some [ ("k", "v") ];
        }
      in
      (match feedback_params_to_json params with
       | J.Object fields -> not (List.mem_assoc "includeLogs" fields)
       | _ -> false)
      && feedback_params_of_json (feedback_params_to_json params) = Ok params
      && feedback_params_of_json
           (feedback_params_to_json { params with include_logs = true })
         = Ok { params with include_logs = true } );
    ( "guardian_review_actions_camel_case",
      guardian_command_source_to_string Guardian_unified_exec = "unifiedExec"
      && is_error (guardian_command_source_of_string "unified_exec")
      && guardian_command_review_action_of_json
           (guardian_command_review_action_to_json
              {
                source = Guardian_shell;
                command = "ls";
                cwd = "/tmp";
              })
         = Ok { source = Guardian_shell; command = "ls"; cwd = "/tmp" }
      && guardian_mcp_tool_call_review_action_of_json
           (guardian_mcp_tool_call_review_action_to_json
              {
                server = "s";
                tool_name = "t";
                connector_id = None;
                connector_name = Some "n";
                tool_title = None;
              })
         = Ok
             {
               server = "s";
               tool_name = "t";
               connector_id = None;
               connector_name = Some "n";
               tool_title = None;
             }
      && is_error
           (guardian_network_access_review_action_of_json
              (J.of_string
                 "{\"target\":\"t\",\"host\":\"h\",\"protocol\":\"https\",\"port\":70000}")) );
    ( "empty_params_and_delta_extension",
      mcp_server_refresh_params_to_json Mcp_server_refresh_params = J.Object []
      && agent_message_delta_extension_to_json Agent_message_delta_extension
         = J.Object []
      && agent_message_delta_extension_of_json (J.Object [])
         = Ok Agent_message_delta_extension );
    ( "list_pages_items_revision_default",
      let page =
        {
          turns_data = [ J.int 1 ];
          items_revision = None;
          turns_next_cursor = Some "n";
          turns_backwards_cursor = None;
        }
      in
      thread_turns_list_page_of_json
        (function J.Array xs -> Ok xs | _ -> Error "rows")
        (J.of_string "{\"data\":[1],\"nextCursor\":\"n\",\"backwardsCursor\":null}")
      = Ok page
      && deferred_item_output_to_string { turn_id = "t"; item_id = "i" }
         = "output for item i in turn t is deferred"
      && config_write_error_code_of_string "configSchemaUnknownKey"
         = Ok Config_schema_unknown_key
      && config_write_error_code_to_string User_layer_not_found
         = "userLayerNotFound" );
    ( "thread_realtime_content_camel_case_and_from_core",
      let frame =
        P.Realtime_frame
          {
            voice_transcript =
              { P.rvt_role = P.Transcript_user; rvt_text = "hi" };
          }
      in
      thread_realtime_item_content_of_core frame
      = Thread_realtime_transcript_segment
          { role = Transcript_user; text = "hi" }
      && (match thread_realtime_item_content_of_core_persisted frame with
          | Thread_realtime_frame _ -> true
          | _ -> false)
      && thread_realtime_item_content_to_json
           (Thread_realtime_session_input_saved
              {
                reason = Session_input_session_end;
                source_event_ids = [ "e" ];
                input_item_id = "i";
                input = "x";
              })
         = J.of_string
             "{\"type\":\"sessionInputSaved\",\"reason\":\"sessionEnd\",\"sourceEventIds\":[\"e\"],\"inputItemId\":\"i\",\"input\":\"x\"}"
      && thread_realtime_item_content_of_json
           (J.of_string "{\"type\":\"realtimeSessionStarted\"}")
         = Ok Thread_realtime_session_started );
    ( "thread_list_deferred_surface",
      let image_ref =
        {
          turn_id = "t";
          item_id = "i";
          index = 0L;
          width = None;
          height = Some 10L;
          source_key = None;
        }
      in
      thread_image_ref_of_json (thread_image_ref_to_json image_ref)
      = Ok image_ref
      && (match
            thread_list_input_of_json
              (deferred_image_input_to_json
                 (Deferred_image { image_ref; detail = Some "high" }))
          with
          | Ok (Thread_list_deferred _) -> true
          | _ -> false)
      && (match
            thread_list_input_of_json
              (J.of_string "{\"type\":\"text\",\"text\":\"hi\"}")
          with
          | Ok (Thread_list_input _) -> true
          | _ -> false)
      && deferred_image_payload_of_json
           (deferred_image_payload_to_json
              (Deferred_user_message
                 { id = "m"; client_id = None; content = [] }))
         = Ok
             (Deferred_user_message
                { id = "m"; client_id = None; content = [] })
      && thread_list_rows_to_json (fun x -> x) thread_list_entry_to_json
           (Thread_list_original [ J.int 1 ] : thread_item_rows)
         = J.Array [ J.int 1 ]
      && schema_fixture_options_default.experimental_api = false );
  ]

let check_count = List.length checks
