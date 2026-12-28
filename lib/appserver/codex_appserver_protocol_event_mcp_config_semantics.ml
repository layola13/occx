(* Completeness deepening round 4 (appserver line): behavioral 1:1
   transcription of generic-note Partial modules protocol
   event_mapping, protocol v2/mcp, protocol v2/config
   (openai/codex 52baeae).  Stateless event-to-notification
   projection decisions and the serde wire shapes (renames,
   defaults, skip rules, untagged/tagged discrimination) behind
   the typed protocol surface. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/event_mapping.rs", 761);
    ("app-server-protocol/src/protocol/v2/mcp.rs", 969);
    ("app-server-protocol/src/protocol/v2/config.rs", 1321);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

(* ---------- event_mapping.rs ---------- *)
(* item_event_to_server_notification covers only stateless 1:1
   projections; anything else is unreachable!("unsupported item
   event").  Begin events start items, end events complete them
   with started_at_ms None. *)

type event_projection = {
  notification : string; (* item/started | item/completed | delta kind *)
  item_type : string option;
  tool : string option;
  status : string option;
  turn_id_source : string; (* caller | event *)
}

let collab_status_of_agent_status = function
  | "errored" | "notFound" -> "failed"
  | _ -> "completed"

let event_projection = function
  | `Dynamic_tool_call_response success ->
      {
        notification = "item/completed";
        item_type = Some "dynamicToolCall";
        tool = None;
        status = Some (if success then "completed" else "failed");
        turn_id_source = "event";
      }
  | `Collab_spawn_begin ->
      {
        notification = "item/started";
        item_type = Some "collabAgentToolCall";
        tool = Some "spawnAgent";
        status = Some "inProgress";
        turn_id_source = "caller";
      }
  | `Collab_spawn_end (agent_status, has_receiver) ->
      (* Errored/NotFound fails; otherwise a receiver is required. *)
      let status =
        if agent_status = "errored" || agent_status = "notFound" then
          "failed"
        else if has_receiver then "completed"
        else "failed"
      in
      {
        notification = "item/completed";
        item_type = Some "collabAgentToolCall";
        tool = Some "spawnAgent";
        status = Some status;
        turn_id_source = "caller";
      }
  | `Collab_interaction_begin ->
      {
        notification = "item/started";
        item_type = Some "collabAgentToolCall";
        tool = Some "sendInput";
        status = Some "inProgress";
        turn_id_source = "caller";
      }
  | `Collab_interaction_end agent_status ->
      {
        notification = "item/completed";
        item_type = Some "collabAgentToolCall";
        tool = Some "sendInput";
        status = Some (collab_status_of_agent_status agent_status);
        turn_id_source = "caller";
      }
  | `Sub_agent_activity ->
      {
        notification = "item/completed";
        item_type = Some "subAgentActivity";
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Collab_waiting_begin ->
      {
        notification = "item/started";
        item_type = Some "collabAgentToolCall";
        tool = Some "wait";
        status = Some "inProgress";
        turn_id_source = "caller";
      }
  | `Collab_waiting_end agent_statuses ->
      let status =
        if
          List.exists
            (fun s -> s = "errored" || s = "notFound")
            agent_statuses
        then "failed"
        else "completed"
      in
      {
        notification = "item/completed";
        item_type = Some "collabAgentToolCall";
        tool = Some "wait";
        status = Some status;
        turn_id_source = "caller";
      }
  | `Collab_close_begin ->
      {
        notification = "item/started";
        item_type = Some "collabAgentToolCall";
        tool = Some "closeAgent";
        status = Some "inProgress";
        turn_id_source = "caller";
      }
  | `Collab_close_end agent_status ->
      {
        notification = "item/completed";
        item_type = Some "collabAgentToolCall";
        tool = Some "closeAgent";
        status = Some (collab_status_of_agent_status agent_status);
        turn_id_source = "caller";
      }
  | `Collab_resume_begin ->
      {
        notification = "item/started";
        item_type = Some "collabAgentToolCall";
        tool = Some "resumeAgent";
        status = Some "inProgress";
        turn_id_source = "caller";
      }
  | `Collab_resume_end agent_status ->
      {
        notification = "item/completed";
        item_type = Some "collabAgentToolCall";
        tool = Some "resumeAgent";
        status = Some (collab_status_of_agent_status agent_status);
        turn_id_source = "caller";
      }
  | `Agent_message_content_delta ->
      {
        notification = "item/agentMessage/delta";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Plan_delta ->
      {
        notification = "item/plan/delta";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Reasoning_content_delta ->
      (* summary text delta, carrying summary_index *)
      {
        notification = "item/reasoning/summaryTextDelta";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Reasoning_raw_content_delta ->
      {
        notification = "item/reasoning/textDelta";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Agent_reasoning_section_break ->
      {
        notification = "item/reasoning/summaryPartAdded";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Item_started ->
      {
        notification = "item/started";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Item_completed ->
      {
        notification = "item/completed";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Patch_apply_updated ->
      {
        notification = "item/fileChange/patchUpdated";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Exec_command_begin ->
      {
        notification = "item/started";
        item_type = Some "commandExecution";
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Mcp_tool_call_progress ->
      {
        notification = "item/mcpToolCall/progress";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "event";
      }
  | `Exec_command_output_delta ->
      {
        notification = "item/commandExecution/outputDelta";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Terminal_interaction ->
      {
        notification = "item/commandExecution/terminalInteraction";
        item_type = None;
        tool = None;
        status = None;
        turn_id_source = "caller";
      }
  | `Exec_command_end ->
      {
        notification = "item/completed";
        item_type = Some "commandExecution";
        tool = None;
        status = None;
        turn_id_source = "caller";
      }

let unsupported_item_event = "unsupported item event"

(* Dynamic tool duration: i64 millis, None on overflow. *)
let dynamic_tool_duration_ms millis =
  if millis < 0 then None else Some millis

let dynamic_tool_content_item = function
  | `Input_text text -> J.Object [ ("type", J.String "inputText"); ("text", J.String text) ]
  | `Input_image url ->
      J.Object [ ("type", J.String "inputImage"); ("imageUrl", J.String url) ]
  | `Input_audio url ->
      J.Object [ ("type", J.String "inputAudio"); ("audioUrl", J.String url) ]

(* ItemStarted agent messages with a content format are blanked
   until a rendered update arrives. *)
let item_started_agent_message_blanked ~is_agent_message ~has_content_format =
  is_agent_message && has_content_format

(* Exec output delta is lossy UTF-8. *)
let exec_output_delta_lossy bytes =
  let buf = Buffer.create (String.length bytes) in
  let rec go i =
    if i < String.length bytes then
      let byte = Char.code bytes.[i] in
      if byte < 0x80 then begin
        Buffer.add_char buf bytes.[i];
        go (i + 1)
      end
      else
        let width, min_code =
          if byte >= 0xF0 then (4, 0x10000)
          else if byte >= 0xE0 then (3, 0x800)
          else if byte >= 0xC0 then (2, 0x80)
          else (1, 0)
        in
        let valid =
          width > 1 && i + width <= String.length bytes
          && List.for_all
               (fun j ->
                 let b = Char.code bytes.[i + j] in
                 b >= 0x80 && b < 0xC0)
               (List.init (width - 1) (fun j -> j + 1))
        in
        if valid then begin
          let _ = min_code in
          Buffer.add_substring buf bytes i width;
          go (i + width)
        end
        else begin
          Buffer.add_string buf "\239\191\189";
          go (i + 1)
        end
  in
  go 0;
  Buffer.contents buf

(* Collab begin items carry no receivers/states except interaction,
   close and resume, which name their single receiver. *)
let collab_begin_receivers = function
  | `Spawn | `Wait -> `From_event_or_empty
  | `Send_input | `Close_agent | `Resume_agent -> `Single_receiver

let collab_prompt_model_effort = function
  | `Spawn -> (true, true, true)
  | `Send_input -> (true, false, false)
  | `Wait | `Close_agent | `Resume_agent -> (false, false, false)

(* ---------- v2/mcp.rs ---------- *)

let mcp_auth_statuses =
  [ "unknown"; "unsupported"; "notLoggedIn"; "bearerToken"; "oauth" ]

let mcp_server_startup_failure_reasons = [ "reauthenticationRequired" ]

let mcp_server_connection_statuses =
  [
    "notStarted";
    "starting";
    "connected";
    "authenticationRequired";
    "failed";
    "cancelled";
    "disabled";
  ]

let mcp_server_status_detail_default = "full"
let mcp_server_status_details = [ "full"; "toolsAndAuthOnly" ]

let mcp_server_startup_states = [ "starting"; "ready"; "failed"; "cancelled" ]

let mcp_oauth_client_registrations = [ "auto"; "cimd"; "dcr" ]
let mcp_oauth_client_registration_default = "auto"

(* Optional-field wire rules: (field, omit_when_none).  Fields not
   listed serialize as explicit null. *)
let mcp_tool_call_params_omit_when_none = [ "arguments"; "_meta" ]

let mcp_tool_call_response_omit_when_none =
  [ "structuredContent"; "isError"; "_meta" ]

(* McpToolCallResult (item payload) keeps structuredContent and
   _meta as explicit nulls, unlike the response shape above. *)
let mcp_tool_call_result_omit_when_none = []

let mcp_oauth_login_params_omit_when_none = [ "scopes"; "timeoutSecs" ]

let mcp_oauth_completed_omit_when_none = [ "error" ]

(* loginId defaults to None when an older server omits it. *)
let mcp_oauth_login_id json = J.string_field "loginId" json

(* McpResourceReadTarget.linkId is required-but-nullable: the key
   must be present, null means explicit no-auth. *)
let resource_read_target_link_id json =
  match J.find "linkId" json with
  | None -> Error "missing field `linkId`"
  | Some J.Null -> Ok None
  | Some (J.String link_id) -> Ok (Some link_id)
  | Some _ -> Error "invalid type for `linkId`"

(* Elicitation action conversions; unknown rmcp actions cancel. *)
let elicitation_action_of_rmcp = function
  | "accept" -> "accept"
  | "decline" -> "decline"
  | _ -> "cancel"

(* ElicitResult -> response drops meta to None. *)
let elicitation_response_of_elicit_result ~action ~content =
  J.Object
    [
      ("action", J.String (elicitation_action_of_rmcp action));
      ("content", Option.value content ~default:J.Null);
      ("_meta", J.Null);
    ]

(* McpServerElicitationRequest is tagged by "mode". *)
let elicitation_request_modes =
  [
    "openai/userVerification";
    "form";
    "openai/form";
    "openaiForm";
    "url";
  ]

let elicitation_request_mode_of_kind = function
  | `User_verification -> "openai/userVerification"
  | `Form -> "form"
  | `Open_ai_form -> "openai/form"
  | `Open_ai_elicitation_form -> "openaiForm"
  | `Url -> "url"

(* Form requestedSchema is re-parsed into the typed schema; a
   malformed schema fails the whole conversion. *)
let elicitation_form_schema_typed json =
  match J.find "type" json with
  | Some (J.String "object") -> (
      match J.find "properties" json with
      | Some (J.Object _) -> Ok json
      | _ -> Error "missing field `properties`")
  | _ -> Error "unknown variant for McpElicitationObjectType"

(* McpElicitationSchema: deny_unknown_fields, $schema/required
   omitted when None, properties is a BTreeMap (sorted keys). *)
let elicitation_schema_fields = [ "$schema"; "type"; "properties"; "required" ]

let elicitation_schema_unknown_fields json =
  match json with
  | J.Object fields ->
      List.filter_map
        (fun (key, _) ->
          if List.mem key elicitation_schema_fields then None else Some key)
        fields
  | _ -> []

let elicitation_schema_sorted_property_names json =
  match J.find "properties" json with
  | Some (J.Object fields) ->
      List.sort String.compare (List.map fst fields)
  | _ -> []

(* Primitive schema discrimination (untagged, in declaration
   order): Enum, String, Number, Boolean. *)
let elicitation_primitive_kind json =
  let type_ = J.string_field "type" json in
  let has key = J.find key json <> None in
  if
    (type_ = Some "string" && (has "enum" || has "oneOf" || has "enumNames"))
    || (type_ = Some "array" && has "items")
  then Some "enum"
  else if type_ = Some "string" then Some "string"
  else if type_ = Some "number" || type_ = Some "integer" then Some "number"
  else if type_ = Some "boolean" then Some "boolean"
  else None

let elicitation_string_formats = [ "email"; "uri"; "date"; "date-time" ]

(* Integer schemas serialize integral minimum/maximum/default as
   JSON integers, not floats. *)
let elicitation_integer_number_json value =
  match value with
  | J.Number text -> (
      match float_of_string_opt text with
      | Some number
        when Float.is_integer number
             && number >= -9223372036854775808.0
             && number < 9223372036854775808.0 ->
          J.Number (Int64.to_string (Int64.of_float number))
      | _ -> value)
  | other -> other

(* Enum schema shapes: legacy titled (enum+enumNames), untitled /
   titled single-select (enum / oneOf), untitled / titled
   multi-select (array items enum / anyOf|oneOf). *)
let elicitation_enum_kind json =
  let type_ = J.string_field "type" json in
  let has key = J.find key json <> None in
  if type_ = Some "array" then
    match J.find "items" json with
    | Some items when J.find "enum" items <> None -> Some "untitledMultiSelect"
    | Some items
      when J.find "anyOf" items <> None || J.find "oneOf" items <> None ->
        Some "titledMultiSelect"
    | _ -> None
  else if has "oneOf" then Some "titledSingleSelect"
  else if has "enumNames" then Some "legacyTitled"
  else if has "enum" then Some "untitledSingleSelect"
  else None

(* Titled items serialize anyOf; oneOf is accepted as an alias. *)
let elicitation_titled_items_key json =
  if J.find "anyOf" json <> None then Some "anyOf"
  else if J.find "oneOf" json <> None then Some "oneOf"
  else None

(* ---------- v2/config.rs ---------- *)

(* ConfigLayerSource precedence ladder. *)
let config_layer_precedence = function
  | `Packaged_defaults -> -10
  | `Mdm -> 0
  | `System -> 10
  | `Enterprise_managed -> 15
  | `User None -> 20
  | `User (Some _) -> 21
  | `Project -> 25
  | `Session_flags -> 30
  | `Legacy_managed_toml_from_file -> 40
  | `Legacy_managed_toml_from_mdm -> 50

let config_layer_source_types =
  [
    "packagedDefaults";
    "mdm";
    "system";
    "enterpriseManaged";
    "user";
    "project";
    "sessionFlags";
    "legacyManagedConfigTomlFromFile";
    "legacyManagedConfigTomlFromMdm";
  ]

let config_layer_compare a b =
  compare (config_layer_precedence a) (config_layer_precedence b)

(* SandboxWorkspaceWrite defaults: empty roots, all flags false. *)
let sandbox_workspace_write_defaults json =
  let bool_field key =
    Option.value (J.bool_field key json) ~default:false
  in
  ( Option.value (J.as_array (Option.value (J.find "writable_roots" json)
                                  ~default:(J.Array [])))
      ~default:[],
    bool_field "network_access",
    bool_field "exclude_tmpdir_env_var",
    bool_field "exclude_slash_tmp" )

let app_tool_approvals = [ "auto"; "prompt"; "writes"; "approve" ]

(* default_enabled fields default to true when omitted. *)
let default_enabled_field json key =
  Option.value (J.bool_field key json) ~default:true

let apps_default_enabled_fields =
  [ "enabled"; "destructive_enabled"; "open_world_enabled" ]

(* AppsConfig: "_default" plus flattened per-app entries. *)
let apps_config_split json =
  match json with
  | J.Object fields ->
      let default = List.assoc_opt "_default" fields in
      let apps =
        List.filter (fun (key, _) -> key <> "_default") fields
      in
      (default, apps)
  | _ -> (None, [])

(* ForcedChatgptWorkspaceIds is untagged: string or string list. *)
let forced_workspace_ids = function
  | J.String single -> Ok [ single ]
  | J.Array values ->
      let rec collect acc = function
        | [] -> Ok (List.rev acc)
        | J.String value :: rest -> collect (value :: acc) rest
        | _ -> Error "invalid type for ForcedChatgptWorkspaceIds"
      in
      collect [] values
  | _ -> Error "invalid type for ForcedChatgptWorkspaceIds"

(* Config.additional flattens unknown keys; known keys stay typed. *)
let config_known_keys =
  [
    "model";
    "review_model";
    "model_context_window";
    "model_auto_compact_token_limit";
    "model_auto_compact_token_limit_scope";
    "model_provider";
    "approval_policy";
    "approvals_reviewer";
    "sandbox_mode";
    "sandbox_workspace_write";
    "forced_chatgpt_workspace_id";
    "forced_login_method";
    "web_search";
    "tools";
    "instructions";
    "developer_instructions";
    "compact_prompt";
    "model_reasoning_effort";
    "model_reasoning_summary";
    "model_verbosity";
    "service_tier";
    "analytics";
    "apps";
    "browser_use";
    "computer_use";
    "desktop";
  ]

let config_additional_keys json =
  match json with
  | J.Object fields ->
      List.filter_map
        (fun (key, _) ->
          if List.mem key config_known_keys then None else Some key)
        fields
  | _ -> []

let merge_strategies = [ "replace"; "upsert" ]
let write_statuses = [ "ok"; "okOverridden" ]

let config_write_error_codes =
  [
    "configLayerReadonly";
    "configRequirementReadonly";
    "configVersionConflict";
    "configValidationError";
    "configPathNotFound";
    "configSchemaUnknownKey";
    "userLayerNotFound";
  ]

(* ConfigReadParams.includeLayers is skipped when false;
   ConfigReadResponse.layers is skipped when None. *)
let config_read_params_json ~include_layers ~exclude_origins ~cwd =
  let fields = [] in
  let fields =
    if include_layers then ("includeLayers", J.Bool true) :: fields else fields
  in
  let fields =
    fields @ [ ("excludeOrigins", J.opt_bool exclude_origins) ]
  in
  J.Object (fields @ [ ("cwd", J.opt_string cwd) ])

let cli_auth_credentials_store_modes = [ "file"; "keyring"; "auto"; "ephemeral" ]

(* ConfigRequirements.allowLocal defaults to true, including when
   an older server omits it. *)
let requirements_allow_local json = default_enabled_field json "allowLocal"

let otel_exporter_kinds = [ "none"; "gateway"; "statsig"; "otlp-http"; "otlp-grpc" ]
let otel_http_protocols = [ "binary"; "json" ]

(* RequestHeader Debug redacts the value. *)
let request_header_debug ~name ~value:_ =
  Printf.sprintf "RequestHeader { name: %S, value: \"[REDACTED]\" }" name

let allow_deny_requirements = [ "allow"; "deny" ]
let browser_access_approval_lifetimes = [ "turn"; "thread" ]

(* ManagedHooksRequirements: Pre/PostModelRequest, SessionEnd and
   Interrupt default to empty; the rest are required. *)
let managed_hooks_defaulted_events =
  [ "PreModelRequest"; "PostModelRequest"; "SessionEnd"; "Interrupt" ]

let managed_hooks_required_events =
  [
    "managedDir";
    "windowsManagedDir";
    "PreToolUse";
    "PermissionRequest";
    "PostToolUse";
    "PreCompact";
    "PostCompact";
    "SessionStart";
    "UserPromptSubmit";
    "SubagentStart";
    "SubagentStop";
    "Stop";
  ]

let configured_hook_failure_policies = [ "continue"; "block" ]
let configured_hook_handler_types = [ "command"; "mcp_tool"; "prompt"; "agent" ]

(* includeWorkspaceRoots is skipped when false on both handler
   shapes; additionalContextLimit null means 2,500 tokens. *)
let hook_handler_include_workspace_roots_omitted value = not value
let hook_additional_context_default_limit = 2500
let mcp_hook_additional_context_ceiling = 10000

(* MCP hook limit: 0 or above 10,000 warns and uses 10,000;
   command hooks may disable (0) or exceed. *)
let hook_additional_context_limit_decide ~is_mcp_tool = function
  | None -> `Default hook_additional_context_default_limit
  | Some 0 when is_mcp_tool -> `Warn_use mcp_hook_additional_context_ceiling
  | Some limit when is_mcp_tool && limit > mcp_hook_additional_context_ceiling ->
      `Warn_use mcp_hook_additional_context_ceiling
  | Some limit -> `Use limit

let network_domain_permissions = [ "allow"; "deny" ]
let network_unix_socket_permissions = [ "allow"; "deny" ]
let residency_requirements = [ "us" ]

(* ConfigRequirementsReadResponse: supportsIndependentSpeedModes
   defaults to None on older servers. *)
let supports_independent_speed_modes json =
  J.bool_field "supportsIndependentSpeedModes" json

let external_agent_migration_item_types =
  [
    "AGENTS_MD";
    "CONFIG";
    "SKILLS";
    "PLUGINS";
    "MCP_SERVER_CONFIG";
    "SUBAGENTS";
    "HOOKS";
    "COMMANDS";
    "MEMORY";
    "SESSIONS";
  ]

(* MigrationDetails.memory is skipped when empty; other lists
   default to empty. *)
let migration_details_memory_omitted memory = memory = []

let external_agent_detect_include_home_omitted include_home = not include_home

let external_agent_connector_sources_detected =
  [ "remoteMcpServersConfig"; "sessionToolUse" ]

let external_agent_connector_sources_imported = [ "remoteMcpServersConfig" ]

(* ConfigBatchWriteParams.reloadUserConfig is skipped when false. *)
let config_batch_write_reload_omitted reload = not reload

(* TextPosition is 1-based; column counts Unicode scalar values. *)
let text_position_valid ~line ~column = line >= 1 && column >= 1

let unicode_scalar_count s =
  let count = ref 0 in
  let i = ref 0 in
  while !i < String.length s do
    let byte = Char.code s.[!i] in
    let width =
      if byte < 0x80 then 1
      else if byte >= 0xF0 then 4
      else if byte >= 0xE0 then 3
      else 2
    in
    incr count;
    i := !i + width
  done;
  !count

(* ConfigWarningNotification path/range are omitted when None. *)
let config_warning_omit_when_none = [ "path"; "range" ]

let config_layer_disabled_reason_omitted = function
  | None -> true
  | Some _ -> false

(* AnalyticsConfig / AppToolsConfig / AppLinksConfig flatten their
   maps; unknown keys are entries, not errors. *)
let flattened_map_entries json =
  match json with J.Object fields -> fields | _ -> []

let _ = starts_with
