(* Completeness deepening round: behavioral 1:1 transcription of the
   small app-server-protocol / codex-mcp / app-server-transport
   modules that previously carried only the generic inventory note
   (openai/codex 52baeae).  Wire shapes with serde defaults / skip
   rules, enum wire names, Display/title text, pagination and
   capability-projection logic, stdio transport decisions; live
   network/core backends stay registered in COVERAGE.md. *)

module J = Codex_json

let field_or_null key json = Option.value (J.find key json) ~default:J.Null

let opt_field key json =
  match J.find key json with Some J.Null | None -> None | Some v -> Some v

(* Build a wire object keeping [required] keys always (null when
   absent, matching serde Option fields) and dropping [skip] keys
   whose value is absent/null/false/empty per their serde rule. *)
let wire_object ~required ~skip_none ~skip_false ~skip_empty json =
  let keep key value =
    if List.mem key required then true
    else if List.mem key skip_none then value <> J.Null
    else if List.mem key skip_false then value <> J.Bool false
    else if List.mem key skip_empty then
      value <> J.Array [] && value <> J.Object []
    else true
  in
  let keys = required @ skip_none @ skip_false @ skip_empty in
  J.Object
    (List.filter_map
       (fun key ->
         let value = field_or_null key json in
         if keep key value then Some (key, value) else None)
       keys)

let empty_response () = J.Object []

(* ---------- protocol/v2/rollout.rs ---------- *)
(* Fire-and-forget: ack of the trigger, not completion. *)

let rollout_compress_response = empty_response

(* ---------- protocol/mod.rs ---------- *)

let protocol_submodules =
  [
    ("common", true);
    ("event_mapping", true);
    ("item_builders", true);
    ("live_thread_projection", true);
    ("mappers", false);
    ("serde_helpers", false);
    ("thread_history", true);
    ("thread_history_projection", true);
    ("turn_items_view", false);
    ("v1", true);
    ("v2", true);
  ]

(* ---------- protocol/mappers.rs ---------- *)
(* v1 ExecOneOffCommandParams -> v2 CommandExecParams: everything not
   in v1 defaults off/None; timeout u64 -> i64 saturates to 60_000 on
   overflow (try_from failure). *)

let exec_one_off_to_command_exec_params value =
  let timeout_ms =
    match J.find "timeoutMs" value with
    | Some (J.Number text) -> (
        match Int64.of_string_opt text with
        | Some n when n >= 0L -> J.Number (Int64.to_string n)
        | _ -> J.int 60_000)
    | _ -> J.Null
  in
  J.Object
    [
      ("command", field_or_null "command" value);
      ("processId", J.Null);
      ("tty", J.Bool false);
      ("streamStdin", J.Bool false);
      ("streamStdoutStderr", J.Bool false);
      ("outputBytesCap", J.Null);
      ("disableOutputCap", J.Bool false);
      ("disableTimeout", J.Bool false);
      ("timeoutMs", timeout_ms);
      ("cwd", field_or_null "cwd" value);
      ("env", J.Null);
      ("size", J.Null);
      ("sandboxPolicy", field_or_null "sandboxPolicy" value);
      ("permissionProfile", J.Null);
    ]

(* ---------- protocol/v2/thread_usage.rs ---------- *)
(* Native dollars stay separate from credit estimates; None native
   usage means unknown, not zero, and is a double-option on the wire. *)

let thread_usage_wire =
  wire_object
    ~required:
      [
        "threadId";
        "estimatedUsageCreditsMicros";
        "estimatedUsageUsdMicros";
        "nativeUsageUsdMicros";
        "groups";
      ]
    ~skip_none:[] ~skip_false:[] ~skip_empty:[]

let thread_usage_breakdown_group_wire =
  wire_object
    ~required:
      [
        "model";
        "reasoningEffort";
        "speed";
        "estimatedUsageCreditsMicros";
        "netNewInputTokens";
        "cachedInputTokens";
        "inputTokens";
        "outputTokens";
        "totalTokens";
      ]
    ~skip_none:[] ~skip_false:[] ~skip_empty:[]

(* ---------- protocol/v2/thread_prediction.rs ---------- *)

let thread_prediction_request_params_wire =
  wire_object ~required:[ "threadId"; "sourceTurnId" ] ~skip_none:[]
    ~skip_false:[] ~skip_empty:[]

let thread_prediction_request_response = empty_response

let thread_prediction_result_wire = function
  | `Completed text ->
      J.Object
        [ ("type", J.String "completed"); ("text", J.opt_string text) ]
  | `Failed -> J.Object [ ("type", J.String "failed") ]

let thread_prediction_updated_notification_wire ~thread_id ~source_turn_id
    result =
  J.Object
    [
      ("threadId", J.String thread_id);
      ("sourceTurnId", J.String source_turn_id);
      ("result", thread_prediction_result_wire result);
    ]

(* ---------- protocol/serde_helpers.rs ---------- *)

let deserialize_empty_path_as_none = function
  | Some "" -> None
  | other -> other

(* double_option: absent = None (preserve), null = Some None (clear),
   value = Some (Some v).  Serialization skips the absent case via
   skip_serializing_if on the field. *)
type 'a double_option = Absent | Clear | Set of 'a

let deserialize_double_option json key =
  match J.find key json with
  | None -> Absent
  | Some J.Null -> Clear
  | Some value -> Set value

let serialize_double_option = function
  | Absent -> None (* field omitted *)
  | Clear -> Some J.Null
  | Set value -> Some value

(* ---------- turn_metadata_extractors/web_search.rs ---------- *)
(* One record per search action; links keep provider order, only
   text_result entries with a url survive, title optional. *)

let web_search_record item =
  let action = opt_field "action" item in
  let query, queries, viewed_url =
    match action with
    | Some a when J.string_field "type" a = Some "search" ->
        let queries =
          match J.find "queries" a with
          | Some (J.Array qs) -> J.Array qs
          | _ -> J.Array []
        in
        (field_or_null "query" a, queries, J.Null)
    | Some a
      when J.string_field "type" a = Some "openPage"
           || J.string_field "type" a = Some "findInPage" ->
        (J.Null, J.Array [], field_or_null "url" a)
    | _ ->
        (* Other / no action: fall back to the item query *)
        (J.Null, J.Array [ field_or_null "query" item ], J.Null)
  in
  let links =
    match J.find "results" item with
    | Some (J.Array results) ->
        List.filter_map
          (fun result ->
            if J.string_field "type" result <> Some "text_result" then None
            else
              match J.string_field "url" result with
              | None -> None
              | Some url ->
                  Some
                    (J.Object
                       [
                         ("url", J.String url);
                         ( "title",
                           J.opt_string (J.string_field "title" result) );
                       ]))
          results
    | _ -> []
  in
  J.Object
    [
      ("type", J.String "webSearch");
      ("query", query);
      ("queries", queries);
      ("viewedUrl", viewed_url);
      ("links", J.Array links);
    ]

(* ---------- protocol/v2/plugin_search.rs ---------- *)

let plugin_search_scopes = [ "global"; "workspace"; "personal" ]

let plugin_search_params_wire =
  wire_object ~required:[ "searchTerm"; "scope"; "cwds"; "cursor"; "limit" ]
    ~skip_none:[] ~skip_false:[] ~skip_empty:[]

let plugin_search_response_wire ~data ~next_cursor =
  J.Object
    [
      ("data", J.Array data);
      ("nextCursor", J.opt_string next_cursor);
    ]

(* ---------- protocol/v2/model_provider_error.rs ---------- *)
(* Tagged by "type", camelCase; title + Display verbatim, including
   the same-provider policy-conflict fallback wording. *)

type model_provider_error =
  | Model_provider_mismatch of {
      model_provider : string;
      current_model_provider : string;
    }
  | Model_provider_not_configured of { model_provider : string }
  | Model_provider_policy_conflict of {
      model_provider : string;
      required_model_provider : string;
    }

let model_provider_error_wire = function
  | Model_provider_mismatch { model_provider; current_model_provider } ->
      J.Object
        [
          ("type", J.String "modelProviderMismatch");
          ("modelProvider", J.String model_provider);
          ("currentModelProvider", J.String current_model_provider);
        ]
  | Model_provider_not_configured { model_provider } ->
      J.Object
        [
          ("type", J.String "modelProviderNotConfigured");
          ("modelProvider", J.String model_provider);
        ]
  | Model_provider_policy_conflict { model_provider; required_model_provider }
    ->
      J.Object
        [
          ("type", J.String "modelProviderPolicyConflict");
          ("modelProvider", J.String model_provider);
          ("requiredModelProvider", J.String required_model_provider);
        ]

let model_provider_error_title = function
  | Model_provider_mismatch _ -> "Model provider mismatch"
  | Model_provider_not_configured _ -> "Model provider unavailable"
  | Model_provider_policy_conflict _ -> "Model provider blocked by policy"

let model_provider_error_display = function
  | Model_provider_mismatch { model_provider; current_model_provider } ->
      Printf.sprintf
        "This chat uses %s, but your current provider is %s. Switch to %s to \
         continue."
        model_provider current_model_provider model_provider
  | Model_provider_not_configured { model_provider } ->
      Printf.sprintf
        "This chat uses model provider \xe2\x80\x9c%s\xe2\x80\x9d, which is \
         no longer configured. Restore this provider\xe2\x80\x99s \
         configuration to continue."
        model_provider
  | Model_provider_policy_conflict { model_provider; required_model_provider }
    when model_provider <> required_model_provider ->
      Printf.sprintf
        "This chat uses model provider \xe2\x80\x9c%s\xe2\x80\x9d, but your \
         organization requires \xe2\x80\x9c%s\xe2\x80\x9d. Contact your \
         administrator or start a new chat using the required provider."
        model_provider required_model_provider
  | Model_provider_policy_conflict _ ->
      "This chat\xe2\x80\x99s model provider settings no longer match your \
       organization\xe2\x80\x99s requirements. Contact your administrator or \
       start a new chat using the current provider settings."

(* ---------- protocol/v2/notification.rs ---------- *)

let notification_wire_fields =
  [
    ( "authRecovery",
      [ "threadId"; "turnId"; "provider"; "message" ] );
    ("deprecationNotice", [ "summary"; "details" ]);
    ("warning", [ "threadId"; "message" ]);
    ("guardianWarning", [ "threadId"; "message" ]);
    ("strictReviewRequired", [ "threadId"; "turnId"; "startedAtMs" ]);
    ("error", [ "error"; "willRetry"; "threadId"; "turnId" ]);
    ("serverRequestResolved", [ "threadId"; "requestId" ]);
  ]

let notification_wire kind json =
  match List.assoc_opt kind notification_wire_fields with
  | Some fields ->
      wire_object ~required:fields ~skip_none:[] ~skip_false:[]
        ~skip_empty:[] json
  | None -> json

(* ---------- protocol/v2/thread_sample.rs ---------- *)
(* Bool flags default false and are skipped when false; cancel params
   deny unknown fields. *)

let thread_sample_params_wire json =
  wire_object
    ~required:
      [
        "threadId";
        "expectedTurnId";
        "prompt";
        "model";
        "effort";
        "threadSource";
        "turnTrigger";
        "responsesapiClientMetadata";
        "interruptOnCancel";
      ]
    ~skip_none:[]
    ~skip_false:[ "allowInProgressTurn"; "stream"; "disableMcp" ]
    ~skip_empty:[] json

let thread_sample_response_wire =
  wire_object
    ~required:
      [
        "sourceTurnId";
        "responseId";
        "text";
        "inputTokens";
        "cachedInputTokens";
        "outputTokens";
      ]
    ~skip_none:[] ~skip_false:[] ~skip_empty:[]

let thread_sample_cancel_params_valid json =
  match json with
  | J.Object fields ->
      List.for_all (fun (k, _) -> k = "requestId") fields
      && J.find "requestId" json <> None
  | _ -> false

let thread_sample_cancel_response = empty_response

(* ---------- protocol/v2/thread_attachment.rs ---------- *)

let thread_attachment_add_outcomes = [ "created"; "existing" ]
let thread_attachment_operations = [ "created"; "deleted" ]

let thread_attachment_wire =
  wire_object
    ~required:[ "id"; "attachmentType"; "identityKey"; "payload"; "createdAt" ]
    ~skip_none:[] ~skip_false:[] ~skip_empty:[]

let thread_attachment_list_params_wire =
  wire_object ~required:[ "threadId"; "cursor"; "limit" ] ~skip_none:[]
    ~skip_false:[] ~skip_empty:[]

let thread_attachment_owner_list_params_wire =
  wire_object
    ~required:[ "attachmentType"; "identityKey"; "archived"; "cursor"; "limit" ]
    ~skip_none:[] ~skip_false:[] ~skip_empty:[]

(* Owner archived filter: omitted/null = all, false = non-archived. *)
let thread_attachment_owner_matches ~archived_filter ~owner_archived =
  match archived_filter with
  | None -> true
  | Some wanted -> wanted = owner_archived

let thread_attachment_remove_response = empty_response

(* ---------- protocol/v2/thread_list.rs ---------- *)
(* Deferred image projection shapes: untagged input/item/rows,
   savedPath skipped when None, inputImages skipped when empty,
   imageMetadata skipped when empty, transparentBackground default. *)

let thread_image_ref_wire =
  wire_object
    ~required:[ "turnId"; "itemId"; "index"; "width"; "height"; "sourceKey" ]
    ~skip_none:[] ~skip_false:[] ~skip_empty:[]

let deferred_image_input_wire ~image_ref ~detail =
  J.Object
    [
      ("type", J.String "image");
      ("imageRef", image_ref);
      ("detail", Option.value detail ~default:J.Null);
    ]

let deferred_image_generation_wire json =
  wire_object
    ~required:
      [
        "type";
        "id";
        "status";
        "revisedPrompt";
        "imageRef";
        "transparentBackground";
        "failure";
        "generationId";
      ]
    ~skip_none:[ "savedPath" ] ~skip_false:[]
    ~skip_empty:[ "inputImages"; "imageMetadata" ]
    json

let deferred_user_message_wire json =
  wire_object ~required:[ "type"; "id"; "clientId"; "content" ] ~skip_none:[]
    ~skip_false:[] ~skip_empty:[] json

(* ThreadListRows is untagged: both variants serialize as one array. *)
let thread_list_rows_wire rows = J.Array rows

let thread_items_list_page_wire ~data ~next_cursor ~backwards_cursor =
  J.Object
    [
      ("data", thread_list_rows_wire data);
      ("nextCursor", J.opt_string next_cursor);
      ("backwardsCursor", J.opt_string backwards_cursor);
    ]

let thread_turns_list_page_wire ~data ~items_revision ~next_cursor
    ~backwards_cursor =
  J.Object
    [
      ("data", thread_list_rows_wire data);
      ("itemsRevision", items_revision);
      ("nextCursor", J.opt_string next_cursor);
      ("backwardsCursor", J.opt_string backwards_cursor);
    ]

(* ---------- protocol/v2/command_exec.rs ---------- *)
(* Bool flags skipped when false; permissionProfile is experimental
   (command/exec.permissionProfile); output stream labels. *)

let command_exec_params_wire json =
  wire_object
    ~required:
      [
        "command";
        "processId";
        "outputBytesCap";
        "timeoutMs";
        "cwd";
        "env";
        "size";
        "sandboxPolicy";
        "permissionProfile";
      ]
    ~skip_none:[]
    ~skip_false:
      [ "tty"; "streamStdin"; "streamStdoutStderr"; "disableOutputCap";
        "disableTimeout" ]
    ~skip_empty:[] json

let command_exec_permission_profile_experimental =
  "command/exec.permissionProfile"

let command_exec_output_streams = [ "stdout"; "stderr" ]

let command_exec_write_params_wire json =
  wire_object ~required:[ "processId"; "deltaBase64" ] ~skip_none:[]
    ~skip_false:[ "closeStdin" ] ~skip_empty:[] json

let command_exec_empty_responses =
  [ "write"; "terminate"; "resize" ]

(* ---------- protocol/v1.rs ---------- *)
(* Legacy wire shapes: capabilities bools default false (three of
   them skipped when false), git info is snake_case, conversation
   summary params are untagged rolloutPath | conversationId. *)

let v1_initialize_capabilities_wire json =
  wire_object
    ~required:
      [ "experimentalApi"; "requestAttestation"; "optOutNotificationMethods" ]
    ~skip_none:[ "extensions" ]
    ~skip_false:
      [
        "requiredHumanApproval";
        "explicitGatewayOauth";
        "mcpServerOpenaiFormElicitation";
      ]
    ~skip_empty:[] json

let v1_initialize_params_wire json =
  wire_object ~required:[ "clientInfo" ] ~skip_none:[ "capabilities" ]
    ~skip_false:[] ~skip_empty:[] json

let v1_conversation_git_info_wire =
  wire_object ~required:[ "sha"; "branch"; "origin_url" ] ~skip_none:[]
    ~skip_false:[] ~skip_empty:[]

let v1_get_conversation_summary_params json =
  match (J.string_field "rolloutPath" json, J.string_field "conversationId" json)
  with
  | Some path, _ -> Some (`Rollout_path path)
  | None, Some id -> Some (`Conversation_id id)
  | None, None -> None

let v1_sandbox_settings_wire json =
  let json =
    match J.find "writableRoots" json with
    | Some _ -> json
    | None -> (
        match json with
        | J.Object fields ->
            J.Object (("writableRoots", J.Array []) :: fields)
        | other -> other)
  in
  wire_object
    ~required:
      [
        "writableRoots";
        "networkAccess";
        "excludeTmpdirEnvVar";
        "excludeSlashTmp";
      ]
    ~skip_none:[] ~skip_false:[] ~skip_empty:[] json

let v1_type_fields =
  [
    ("ClientInfo", [ "name"; "title"; "version" ]);
    ( "InitializeResponse",
      [ "userAgent"; "codexHome"; "platformFamily"; "platformOs" ] );
    ( "ConversationSummary",
      [
        "conversationId"; "path"; "preview"; "timestamp"; "updatedAt";
        "modelProvider"; "cwd"; "cliVersion"; "source"; "gitInfo";
      ] );
    ("LoginApiKeyParams", [ "apiKey" ]);
    ("GitDiffToRemoteResponse", [ "sha"; "diff" ]);
    ( "ApplyPatchApprovalParams",
      [ "conversationId"; "callId"; "fileChanges"; "reason"; "grantRoot" ] );
    ( "ExecCommandApprovalParams",
      [
        "conversationId"; "callId"; "approvalId"; "command"; "cwd"; "reason";
        "parsedCmd";
      ] );
    ("GitDiffToRemoteParams", [ "cwd" ]);
    ("GetAuthStatusParams", [ "includeToken"; "refreshToken" ]);
    ( "ExecOneOffCommandParams",
      [ "command"; "timeoutMs"; "cwd"; "sandboxPolicy" ] );
    ( "GetAuthStatusResponse",
      [ "authMethod"; "authToken"; "requiresOpenaiAuth" ] );
    ( "UserSavedConfig",
      [
        "approvalPolicy"; "sandboxMode"; "sandboxSettings";
        "forcedChatgptWorkspaceId"; "forcedLoginMethod"; "model";
        "modelReasoningEffort"; "modelReasoningSummary"; "modelVerbosity";
        "tools";
      ] );
    ("Tools", [ "webSearch" ]);
    ("InterruptConversationResponse", [ "abortReason" ]);
  ]

(* ---------- protocol/v2/model.rs ---------- *)
(* MultiAgentVersion V3 collapses to wire v2; DaybreakAvailability
   unknown -> default; Model defaults: modelSpecialty None,
   inputModalities [text; image], supportsPersonality false,
   additionalSpeedTiers/serviceTiers [], defaultServiceTier and
   availableAccessPrograms None. *)

let multi_agent_version_to_wire = function
  | "disabled" -> Some "disabled"
  | "v1" -> Some "v1"
  | "v2" | "v3" -> Some "v2"
  | _ -> None

let multi_agent_version_to_core = function
  | "disabled" -> Some "disabled"
  | "v1" -> Some "v1"
  | "v2" -> Some "v2"
  | _ -> None

let daybreak_availability_of_wire = function
  | "available" -> "available"
  | "enrollmentRequired" -> "enrollmentRequired"
  | "unavailableForModel" -> "unavailableForModel"
  | _ -> "default" (* serde other + Default *)

let default_input_modalities = [ "text"; "image" ]

let model_wire json =
  let with_default key value json =
    match (J.find key json, json) with
    | Some _, _ -> json
    | None, J.Object fields -> J.Object ((key, value) :: fields)
    | None, other -> other
  in
  let json =
    json
    |> with_default "modelSpecialty" J.Null
    |> with_default "inputModalities"
         (J.Array (List.map (fun m -> J.String m) default_input_modalities))
    |> with_default "supportsPersonality" (J.Bool false)
    |> with_default "additionalSpeedTiers" (J.Array [])
    |> with_default "serviceTiers" (J.Array [])
    |> with_default "defaultServiceTier" J.Null
    |> with_default "availableAccessPrograms" J.Null
  in
  wire_object
    ~required:
      [
        "id"; "model"; "upgrade"; "upgradeInfo"; "availabilityNux";
        "displayName"; "description"; "modelSpecialty"; "hidden";
        "supportedReasoningEfforts"; "defaultReasoningEffort";
        "inputModalities"; "supportsPersonality"; "multiAgentVersion";
        "additionalSpeedTiers"; "serviceTiers"; "defaultServiceTier";
        "availableAccessPrograms"; "isDefault";
      ]
    ~skip_none:[] ~skip_false:[] ~skip_empty:[] json

(* ModelAccessPrograms -> core always clears has_unknown_cyber_programs. *)
let model_access_programs_to_core json =
  J.Object
    [
      ("cyber", field_or_null "cyber" json);
      ( "daybreakAvailability",
        match J.string_field "daybreakAvailability" json with
        | Some v -> J.String (daybreak_availability_of_wire v)
        | None -> J.String "default" );
      ("hasUnknownCyberPrograms", J.Bool false);
    ]

(* ---------- protocol/v2/model_provider.rs ---------- *)
(* ProviderSettings/GatewayAuth tagged unions, patch double-options
   (absent preserves, null clears), patch name must be a string when
   present, Debug redacts base_url. *)

let provider_settings_wire = function
  | `Open_ai -> J.Object [ ("type", J.String "openai") ]
  | `Custom_gateway auth ->
      J.Object [ ("type", J.String "customGateway"); ("auth", auth) ]
  | `Bedrock (profile, region) ->
      J.Object
        [
          ("type", J.String "bedrock");
          ("profile", J.opt_string profile);
          ("region", J.opt_string region);
        ]
  | `Gcp (project_id, location, credential_file) ->
      J.Object
        [
          ("type", J.String "gcp");
          ("projectId", J.opt_string project_id);
          ("location", J.opt_string location);
          ("credentialFile", J.opt_string credential_file);
        ]

let gateway_auth_wire = function
  | `None -> J.Object [ ("mode", J.String "none") ]
  | `Environment_variable env_key ->
      J.Object
        [ ("mode", J.String "environmentVariable"); ("envKey", J.String env_key) ]
  | `Externally_configured env_key ->
      J.Object
        [
          ("mode", J.String "externallyConfigured");
          ("envKey", J.opt_string env_key);
        ]

let bedrock_provider_ids = [ "amazon-bedrock"; "amazon-bedrock-runtime" ]
let gcp_provider_ids = [ "gcp" ]

let provider_settings_patch_types = [ "customGateway"; "bedrock"; "gcp" ]

(* deserialize_patch_name: present name must deserialize as String. *)
let deserialize_patch_name json =
  match J.find "name" json with
  | None -> Ok None
  | Some (J.String name) -> Ok (Some name)
  | Some _ -> Error "invalid type: expected a string"

let model_provider_summary_debug json =
  Printf.sprintf
    "ModelProviderSummary { id: %s, name: %s, can_edit: %s, base_url: \
     \"[REDACTED]\", settings: %s }"
    (Option.value (J.string_field "id" json) ~default:"")
    (Option.value (J.string_field "name" json) ~default:"")
    (match J.bool_field "canEdit" json with
     | Some true -> "true"
     | _ -> "false")
    (J.to_string (field_or_null "settings" json))

(* ---------- codex-mcp/user_verification_elicitation.rs ---------- *)
(* Device verification routes to the app only for the host-owned
   plugin service with both event sink and authority present;
   otherwise Cancel + ApprovalUnavailable meta. *)

type user_verification_route = Route_to_app | Cancel_unavailable

let user_verification_route_decision ~has_events ~has_authority
    ~plugin_service =
  if has_events && has_authority && plugin_service then Route_to_app
  else Cancel_unavailable

let user_verification_cancel_response meta =
  J.Object
    [
      ("action", J.String "cancel");
      ("content", J.Null);
      ("meta", meta);
    ]

(* ---------- codex-mcp/pagination.rs ---------- *)
(* collect_paginated state machine: 100-page cap checked before the
   fetch, item cap via saturating subtraction, cursor byte cap and
   repeat detection after extending, 30s default overall timeout,
   error wording verbatim. *)

let max_mcp_catalog_pages = 100
let max_mcp_catalog_items = 2_048
let max_codex_apps_tool_catalog_items = 8_192
let max_mcp_pagination_cursor_bytes = 64 * 1024
let default_mcp_pagination_timeout_secs = 30

type 'a pagination_state = {
  mutable collected : 'a list;
  mutable cursor : string option;
  mutable seen_cursors : string list;
  mutable page_count : int;
}

let pagination_new () =
  { collected = []; cursor = None; seen_cursors = []; page_count = 0 }

(* Call before each fetch; Error = page limit already reached. *)
let pagination_begin_page ~method_ state =
  if state.page_count = max_mcp_catalog_pages then
    Error
      (Printf.sprintf "%s exceeded the pagination limit of %d pages" method_
         max_mcp_catalog_pages)
  else begin
    state.page_count <- state.page_count + 1;
    Ok state.cursor
  end

(* Call with the fetched page; Ok true = done, Ok false = continue. *)
let pagination_accept_page ~method_ ~max_items state items next_cursor =
  let remaining = max 0 (max_items - List.length state.collected) in
  if List.length items > remaining then
    Error
      (Printf.sprintf "%s exceeded the catalog limit of %d items" method_
         max_items)
  else begin
    state.collected <- state.collected @ items;
    match next_cursor with
    | None -> Ok true
    | Some cursor ->
        if String.length cursor > max_mcp_pagination_cursor_bytes then
          Error
            (Printf.sprintf
               "%s returned a pagination cursor exceeding %d bytes" method_
               max_mcp_pagination_cursor_bytes)
        else if List.mem cursor state.seen_cursors then
          Error
            (Printf.sprintf "%s returned a repeated pagination cursor" method_)
        else begin
          state.seen_cursors <- cursor :: state.seen_cursors;
          state.cursor <- Some cursor;
          Ok false
        end
  end

let pagination_timeout_error ~method_ ~timeout_secs =
  Printf.sprintf "%s pagination timed out after %ds" method_ timeout_secs

(* ---------- codex-mcp/client_capabilities.rs ---------- *)
(* Extension projection: only trusted namespaces survive client ->
   codex; elicitation settings keep only "form"; legacy form opt-in
   inserts an empty openai/form entry; server projection strips
   userVerification unless host-owned plugin service, always drops a
   caller-supplied network-policy capability and re-adds it only for
   a trusted ChatGPT server when advertised. *)

let openai_elicitation_extension_id = "openai/elicitation"
let openai_form_extension_id = "openai/form"
let openai_standard_form_input_extension_id = "openai/standard-form-input"
let mcp_app_ui_extension_id = "io.modelcontextprotocol/ui"
let mcp_network_policy_meta_capability = "codex/network-policy-meta"

let trusted_client_extension_ids =
  [
    openai_form_extension_id;
    openai_elicitation_extension_id;
    openai_standard_form_input_extension_id;
    mcp_app_ui_extension_id;
  ]

let client_mcp_extensions extensions ~legacy_openai_form_elicitation =
  let selected =
    List.filter
      (fun (id, _) -> List.mem id trusted_client_extension_ids)
      extensions
  in
  let selected =
    List.map
      (fun (id, settings) ->
        if id = openai_elicitation_extension_id then
          match settings with
          | J.Object fields ->
              ( id,
                J.Object
                  (List.filter (fun (k, _) -> k = "form") fields) )
          | other -> (id, other)
        else (id, settings))
      selected
  in
  if
    legacy_openai_form_elicitation
    && not (List.mem_assoc openai_form_extension_id selected)
  then selected @ [ (openai_form_extension_id, J.Object []) ]
  else selected

let server_mcp_extensions extensions ~plugin_service ~network_policy =
  let projected =
    extensions
    |> List.filter (fun (id, _) -> id <> mcp_network_policy_meta_capability)
    |> List.map (fun (id, settings) ->
           if (not plugin_service) && id = openai_elicitation_extension_id
           then
             match settings with
             | J.Object fields ->
                 ( id,
                   J.Object
                     (List.filter
                        (fun (k, _) -> k <> "userVerification")
                        fields) )
             | other -> (id, other)
           else (id, settings))
  in
  if network_policy then
    projected @ [ (mcp_network_policy_meta_capability, J.Object []) ]
  else projected

(* ---------- app-server-transport/outgoing_message.rs ---------- *)
(* Untagged enum: request / notification envelope / response / error;
   QueuedOutgoingMessage::new has no write-complete sender. *)

let outgoing_message_kinds =
  [ "request"; "appServerNotification"; "response"; "error" ]

let outgoing_response_wire ~id ~result =
  J.Object [ ("id", id); ("result", result) ]

let outgoing_error_wire ~id ~error =
  J.Object [ ("error", error); ("id", id) ]

let queued_outgoing_message_new message =
  (message, None (* write_complete_tx *))

(* ---------- app-server-transport/connection_auth.rs ---------- *)
(* Owner-generation binding: current iff generation unchanged and the
   watch channel is still open; ensure_current errors Interrupted. *)

type connection_auth = {
  owner_generation : int;
  mutable current_generation : int;
  mutable channel_open : bool;
}

let connection_auth_capture generation =
  {
    owner_generation = generation;
    current_generation = generation;
    channel_open = true;
  }

let connection_auth_is_current auth =
  auth.current_generation = auth.owner_generation && auth.channel_open

let connection_auth_ensure_current auth =
  if connection_auth_is_current auth then Ok ()
  else Error (`Interrupted, "remote control authentication changed")

let connection_auth_invalidated auth =
  auth.current_generation <> auth.owner_generation

(* ---------- app-server-transport/transport/stdio.rs ---------- *)
(* Stdio decisions: FsReadFileBytes responses stream unframed through
   the 64KiB buffer, other frames are one JSON line; initialize
   client name is captured once from the first initialize request;
   EOF/SIGTERM arm a single 45s shutdown watchdog (exit 1); thread
   names and log lines verbatim. *)

let stdio_file_response_buffer_size = 64 * 1024
let stdio_shutdown_watchdog_secs = 45
let stdio_signal_thread_name = "app-server-signal"
let stdio_stdin_thread_name = "app-server-stdin"
let stdio_stdout_thread_name = "app-server-stdout"
let stdio_shutdown_thread_name = "app-server-shutdown"
let stdio_processor_unavailable_error = "processor unavailable"
let stdio_sigterm_log =
  "SIGTERM received; closing stdio connection (45s shutdown deadline)"

type stdout_message_kind = Line_frame | File_read_stream

let stdout_message_kind ~is_response ~is_fs_read_file_bytes =
  if is_response && is_fs_read_file_bytes then File_read_stream else Line_frame

let stdio_initialize_client_name message =
  if J.string_field "method" message <> Some "initialize" then None
  else
    match opt_field "params" message with
    | Some params -> (
        match opt_field "clientInfo" params with
        | Some info -> J.string_field "name" info
        | None -> None)
    | None -> None

(* Watchdog arms once; EOF arms it only on unix with the signal
   handler installed, SIGTERM always (handler thread exists). *)
type shutdown_watchdog = { mutable armed : bool }

let shutdown_watchdog_new () = { armed = false }

let shutdown_watchdog_arm watchdog =
  if watchdog.armed then `Already_armed
  else begin
    watchdog.armed <- true;
    `Arm_thread_exit_1_after_45s
  end

let stdio_eof_arms_watchdog ~unix ~install_shutdown_signal_handler =
  unix && install_shutdown_signal_handler

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/rollout.rs", 13);
    ("app-server-protocol/src/protocol/mod.rs", 14);
    ("app-server-protocol/src/protocol/mappers.rs", 24);
    ("app-server-protocol/src/protocol/v2/thread_usage.rs", 34);
    ("app-server-protocol/src/protocol/v2/thread_prediction.rs", 35);
    ("app-server-protocol/src/protocol/serde_helpers.rs", 40);
    ( "app-server-protocol/src/turn_metadata_extractors/web_search.rs",
      41 );
    ("app-server-protocol/src/protocol/v2/plugin_search.rs", 47);
    ("app-server-protocol/src/protocol/v2/model_provider_error.rs", 70);
    ("app-server-protocol/src/protocol/v2/notification.rs", 77);
    ("app-server-protocol/src/protocol/v2/thread_sample.rs", 81);
    ("app-server-protocol/src/protocol/v2/thread_attachment.rs", 142);
    ("app-server-protocol/src/protocol/v2/thread_list.rs", 163);
    ("app-server-protocol/src/protocol/v2/command_exec.rs", 213);
    ("app-server-protocol/src/protocol/v1.rs", 251);
    ("app-server-protocol/src/protocol/v2/model.rs", 270);
    ("app-server-protocol/src/protocol/v2/model_provider.rs", 258);
    ("codex-mcp/src/user_verification_elicitation.rs", 33);
    ("codex-mcp/src/pagination.rs", 84);
    ("codex-mcp/src/client_capabilities.rs", 92);
    ("app-server-transport/src/outgoing_message.rs", 49);
    ("app-server-transport/src/connection_auth.rs", 51);
    ("app-server-transport/src/transport/stdio.rs", 252);
  ]
