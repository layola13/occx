(* App-server v2 thread/turn wire codecs (completeness
   round 17, 2026-12-25), semantic 1:1 for the remaining
   protocol/v2/tests.rs thread/turn surface: thread
   start/resume/fork lifecycle responses with older-server
   defaults and instruction-source PathUri projection,
   ThreadSortKey snake_case labels, ModelAccessPrograms /
   CyberAccessProgram across core (snake_case) and
   app-server (camelCase) wire formats, thread/turn start
   and thread settings update params with double-option
   serviceTier, field-level experimental gates and turn
   environments, realtime append/start params and the
   realtime item wire shape, ToolRequestUserInputParams
   legacy isBlocking default, and feedback save
   params/response native path spelling. Modelled deltas,
   as in prior rounds: a typed value is its normalized
   camelCase wire JSON (Option fields render null unless
   skip_serializing_if, double options distinguish
   omitted/null/value, serde defaults fill on decode,
   unknown fields are dropped); core values are their
   snake_case wire JSON; LegacyAppPathString values keep
   their native spelling verbatim.
   ococ overlap (registered only, per standing rule): ococ
   has no codex app-server v2 thread/turn surface; nothing
   reused. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs
module Path_uri = Codex_path_uri

let ( let* ) = Result.bind

let set_field json key value =
  match json with
  | J.Object fields ->
      if List.mem_assoc key fields then
        J.Object
          (List.map
             (fun (k, v) -> if k = key then (k, value) else (k, v))
             fields)
      else J.Object (fields @ [ (key, value) ])
  | other -> other

let present_non_null json name =
  match J.find name json with
  | Some J.Null | None -> false
  | Some _ -> true

let present_true json name = J.find name json = Some (J.Bool true)

let granular_approval_present json name =
  match J.find name json with
  | Some (J.Object fields) -> List.mem_assoc "granular" fields
  | _ -> false

(* ---- thread lifecycle responses ---- *)

let thread_lifecycle_response_specs ~isolated ~collaboration ~page =
  (if isolated then [ W.bool_skip "isolatedDynamicTools" ] else [])
  @ [ W.req "thread"; W.req "model"; W.req "modelProvider";
      W.opt "serviceTier"; W.def "disabledPluginIds" (J.Array []);
      W.req "cwd"; W.def "runtimeWorkspaceRoots" (J.Array []);
      W.def "instructionSources" (J.Array []);
      W.req "approvalPolicy"; W.req "approvalsReviewer";
      W.req "sandbox"; W.def "activePermissionProfile" J.Null;
      W.opt "reasoningEffort" ]
  @ (if collaboration then [ W.opt "collaborationMode" ] else [])
  @ [ W.def "multiAgentMode" (J.String "explicitRequestOnly") ]
  @
  if page then
    [ W.nested_opt "initialTurnsPage" W.turns_page_specs;
      W.def "turnsBackwardsCursor" J.Null;
      W.def "itemsBackwardsCursor" J.Null;
      W.def "itemsRevision" J.Null ]
  else []

let thread_lifecycle_response_of_json specs json =
  let* normalized = W.normalize_specs specs json in
  match J.find "thread" normalized with
  | Some thread ->
      let* thread = W.thread_of_json thread in
      Ok (set_field normalized "thread" thread)
  | None -> Error "missing field `thread`"

let thread_start_response_specs =
  thread_lifecycle_response_specs ~isolated:true ~collaboration:false
    ~page:false

let thread_start_response_of_json json =
  thread_lifecycle_response_of_json thread_start_response_specs json

let thread_start_response_to_json = thread_start_response_of_json

let thread_fork_response_specs =
  thread_lifecycle_response_specs ~isolated:false ~collaboration:false
    ~page:false

let thread_fork_response_of_json json =
  thread_lifecycle_response_of_json thread_fork_response_specs json

let thread_fork_response_to_json = thread_fork_response_of_json

(* instruction_source_path_uris: parse valid absolute
   instruction source paths, omit malformed legacy values
   (fail open). *)
let instruction_source_path_uris sources =
  List.filter_map
    (fun source ->
      match
        Path_uri.legacy_app_path_string_to_inferred_path_uri
          (Path_uri.legacy_app_path_string_from_string source)
      with
      | Some uri -> Some (Path_uri.path_uri_to_string uri)
      | None -> None)
    sources

let response_instruction_source_path_uris response =
  match J.find "instructionSources" response with
  | Some (J.Array items) ->
      instruction_source_path_uris
        (List.filter_map J.as_string items)
  | _ -> []

(* ---- ThreadSortKey ---- *)

let thread_sort_key_variants =
  [ "created_at"; "updated_at"; "recency_at"; "section_position" ]

let thread_sort_key_to_json = function
  | "createdAt" -> Ok (J.String "created_at")
  | "updatedAt" -> Ok (J.String "updated_at")
  | "recencyAt" -> Ok (J.String "recency_at")
  | "sectionPosition" -> Ok (J.String "section_position")
  | other -> Error ("unknown variant `" ^ other ^ "`")

let thread_sort_key_of_json = function
  | J.String value when List.mem value thread_sort_key_variants ->
      Ok (J.String value)
  | J.String other -> Error ("unknown variant `" ^ other ^ "`")
  | _ -> Error "invalid type, expected a string"

(* ---- CyberAccessProgram / ModelAccessPrograms ---- *)

let cyber_access_program_map =
  [ ("standard", "standard"); ("daybreakBlue", "daybreak_blue");
    ("daybreakRed", "daybreak_red") ]

let cyber_access_program_of_json = function
  | J.String value when List.mem_assoc value cyber_access_program_map ->
      Ok (J.String value)
  | J.String other -> Error ("unknown variant `" ^ other ^ "`")
  | _ -> Error "invalid type, expected a string"

let cyber_access_program_to_json = cyber_access_program_of_json

let cyber_access_program_to_core value =
  match List.assoc_opt value cyber_access_program_map with
  | Some core -> Ok (J.String core)
  | None -> Error ("unknown variant `" ^ value ^ "`")

let cyber_access_program_of_core value =
  let rec find = function
    | [] -> Error ("unknown variant `" ^ value ^ "`")
    | (app, core) :: _ when core = value -> Ok (J.String app)
    | _ :: rest -> find rest
  in
  find cyber_access_program_map

(* DaybreakAvailability: #[serde(other)] Default on both
   sides; core snake_case, app-server camelCase. *)
let daybreak_availability_map =
  [ ("available", "available");
    ("enrollmentRequired", "enrollment_required");
    ("unavailableForModel", "unavailable_for_model");
    ("default", "default") ]

let daybreak_availability_of_app = function
  | J.String value -> (
      match List.assoc_opt value daybreak_availability_map with
      | Some _ -> J.String value
      | None -> J.String "default")
  | _ -> J.String "default"

let daybreak_availability_of_core = function
  | J.String value ->
      let rec find = function
        | [] -> J.String "default"
        | (app, core) :: _ when core = value -> J.String app
        | _ :: rest -> find rest
      in
      find daybreak_availability_map
  | _ -> J.String "default"

let model_access_programs_specs =
  [ W.req "cyber"; W.def "daybreakAvailability" (J.String "default") ]

let model_access_programs_of_json json =
  let* normalized = W.normalize_specs model_access_programs_specs json in
  match J.find "cyber" normalized with
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* program = cyber_access_program_of_json item in
            go (program :: acc) rest
      in
      let* cyber = go [] items in
      Ok
        (set_field
           (set_field normalized "cyber" (J.Array cyber))
           "daybreakAvailability"
           (daybreak_availability_of_app
              (match J.find "daybreakAvailability" normalized with
               | Some value -> value
               | None -> J.String "default")))
  | _ -> Error "invalid type for cyber, expected a sequence"

let model_access_programs_to_json = model_access_programs_of_json

(* Core ModelAccessPrograms deserialize keeps known cyber
   programs and drops unknown ones (recording
   has_unknown_cyber_programs, serde-skipped); availability
   defaults and unknown values read as Default. *)
let core_model_access_programs_of_json json =
  match J.find "cyber" json with
  | Some (J.Array items) ->
      let cyber =
        List.filter_map
          (fun item ->
            match item with
            | J.String value -> (
                match cyber_access_program_of_core value with
                | Ok _ -> Some (J.String value)
                | Error _ -> None)
            | _ -> None)
          items
      in
      let availability =
        daybreak_availability_of_core
          (match J.find "daybreak_availability" json with
           | Some value -> value
           | None -> J.String "default")
      in
      let core_availability =
        match
          List.assoc_opt
            (match availability with
             | J.String value -> value
             | _ -> "default")
            daybreak_availability_map
        with
        | Some core -> core
        | None -> "default"
      in
      Ok
        (J.Object
           [ ("cyber", J.Array cyber);
             ("daybreak_availability", J.String core_availability) ])
  | Some _ -> Error "invalid type for cyber, expected a sequence"
  | None -> Error "missing field `cyber`"

let core_model_access_programs_to_json =
  core_model_access_programs_of_json

let model_access_programs_of_core core =
  let* core = core_model_access_programs_of_json core in
  let cyber =
    match J.find "cyber" core with
    | Some (J.Array items) ->
        List.filter_map
          (fun item ->
            match item with
            | J.String value -> (
                match cyber_access_program_of_core value with
                | Ok program -> Some program
                | Error _ -> None)
            | _ -> None)
          items
    | _ -> []
  in
  Ok
    (J.Object
       [ ("cyber", J.Array cyber);
         ( "daybreakAvailability",
           daybreak_availability_of_core
             (match J.find "daybreak_availability" core with
              | Some value -> value
              | None -> J.String "default") ) ])

let core_model_access_programs_of_model_access_programs app =
  let* app = model_access_programs_of_json app in
  let cyber =
    match J.find "cyber" app with
    | Some (J.Array items) ->
        List.filter_map
          (fun item ->
            match item with
            | J.String value -> (
                match cyber_access_program_to_core value with
                | Ok program -> Some program
                | Error _ -> None)
            | _ -> None)
          items
    | _ -> []
  in
  let availability =
    match J.find "daybreakAvailability" app with
    | Some (J.String value) -> (
        match List.assoc_opt value daybreak_availability_map with
        | Some core -> core
        | None -> "default")
    | _ -> "default"
  in
  Ok
    (J.Object
       [ ("cyber", J.Array cyber);
         ("daybreak_availability", J.String availability) ])

(* ---- turn environments ---- *)

let turn_environment_params_specs =
  [ W.req "environmentId"; W.req "cwd"; W.opt "runtimeWorkspaceRoots" ]

let turn_environment_params_of_json json =
  W.normalize_specs turn_environment_params_specs json

let normalize_environments_field json =
  match J.find "environments" json with
  | None | Some J.Null -> Ok json
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* normalized = turn_environment_params_of_json item in
            go (normalized :: acc) rest
      in
      let* normalized = go [] items in
      Ok (set_field json "environments" (J.Array normalized))
  | Some _ -> Error "invalid type for environments, expected a sequence"

(* ---- thread/turn start + settings update params ---- *)

let multi_agent_mode_variants =
  [ "explicitRequestOnly"; "proactive" ]

let validate_multi_agent_mode json =
  match J.find "multiAgentMode" json with
  | None | Some J.Null -> Ok ()
  | Some (J.String value)
    when List.mem value multi_agent_mode_variants ->
      Ok ()
  | Some (J.Object [ ("custom", J.String _) ]) -> Ok ()
  | Some (J.String "none") -> Ok ()
  | Some _ -> Error "unknown variant for MultiAgentMode"

(* MultiAgentMode deserializes via MultiAgentModeWire, where
   "none" becomes Custom(""); serializing emits {"custom":""},
   never "none" (round 28 private-decl audit). *)
let normalize_multi_agent_mode_field json =
  match J.find "multiAgentMode" json with
  | Some (J.String "none") ->
      set_field json "multiAgentMode"
        (J.obj [ ("custom", J.some (J.String "")) ])
  | _ -> json

let thread_start_params_of_json json =
  let* normalized = W.thread_start_params_of_json json in
  let* () = validate_multi_agent_mode normalized in
  normalize_environments_field (normalize_multi_agent_mode_field normalized)

let thread_start_params_to_json = thread_start_params_of_json

let turn_start_params_of_json json =
  let* normalized = W.turn_start_params_of_json json in
  let* () = validate_multi_agent_mode normalized in
  let* () =
    W.validate_enum_field normalized "cyberAccessProgram"
      (List.map fst cyber_access_program_map)
  in
  normalize_environments_field (normalize_multi_agent_mode_field normalized)

let turn_start_params_to_json = turn_start_params_of_json

let thread_settings_update_params_specs =
  [ W.req "threadId"; W.opt "disabledPluginIds"; W.opt "cwd";
    W.opt "environments"; W.opt "approvalPolicy";
    W.opt "approvalsReviewer"; W.opt "sandboxPolicy";
    W.opt "permissions"; W.opt "model";
    W.double_opt "serviceTier"; W.opt "effort"; W.opt "summary";
    W.opt "collaborationMode"; W.opt "multiAgentMode";
    W.opt "personality" ]

let thread_settings_update_params_of_json json =
  let* normalized =
    W.normalize_specs thread_settings_update_params_specs json
  in
  let* () = validate_multi_agent_mode normalized in
  normalize_environments_field (normalize_multi_agent_mode_field normalized)

let thread_settings_update_params_to_json =
  thread_settings_update_params_of_json

(* Field-level experimental gates, in declaration order.
   A bool gate fires only when true; an Option gate fires
   when present non-null; approvalPolicy is nested (only
   the granular variant is experimental). *)
let experimental_reason_of_fields json fields =
  let rec go = function
    | [] -> None
    | (name, reason, kind) :: rest ->
        let fires =
          match kind with
          | `Bool_true -> present_true json name
          | `Present -> present_non_null json name
          | `Granular -> granular_approval_present json name
        in
        if fires then Some reason else go rest
  in
  go fields

let thread_start_params_experimental_reason json =
  experimental_reason_of_fields json
    [ ("useSearchMcp", "thread/start.useSearchMcp", `Present);
      ( "allowProviderModelFallback",
        "thread/start.allowProviderModelFallback", `Bool_true );
      ( "disableImplicitProjectTrust",
        "thread/start.disableImplicitProjectTrust", `Bool_true );
      ( "runtimeWorkspaceRoots", "thread/start.runtimeWorkspaceRoots",
        `Present );
      ("approvalPolicy", "askForApproval.granular", `Granular);
      ("permissions", "thread/start.permissions", `Present);
      ("multiAgentMode", "thread/start.multiAgentMode", `Present);
      ("historyMode", "thread/start.historyMode", `Present);
      ("projectId", "thread/start.projectId", `Present);
      ("daybreakEnabled", "thread/start.daybreakEnabled", `Present);
      ( "daybreakProgramPropagationEnrolled",
        "thread/start.daybreakProgramPropagationEnrolled", `Present );
      ("environments", "thread/start.environments", `Present);
      ( "isolatedDynamicTools", "thread/start.isolatedDynamicTools",
        `Bool_true );
      ("dynamicTools", "thread/start.dynamicTools", `Present);
      ( "selectedCapabilityRoots",
        "thread/start.selectedCapabilityRoots", `Present );
      ( "mockExperimentalField", "thread/start.mockExperimentalField",
        `Present );
      ( "experimentalRawEvents", "thread/start.experimentalRawEvents",
        `Bool_true ) ]

let turn_start_params_experimental_reason json =
  experimental_reason_of_fields json
    [ ( "responsesapiClientMetadata",
        "turn/start.responsesapiClientMetadata", `Present );
      ( "responsesapiClientMetadataPatch",
        "turn/start.responsesapiClientMetadataPatch", `Present );
      ("additionalContext", "turn/start.additionalContext", `Present);
      ("environments", "turn/start.environments", `Present);
      ( "runtimeWorkspaceRoots", "turn/start.runtimeWorkspaceRoots",
        `Present );
      ("approvalPolicy", "askForApproval.granular", `Granular);
      ("permissions", "turn/start.permissions", `Present);
      ("collaborationMode", "turn/start.collaborationMode", `Present);
      ("multiAgentMode", "turn/start.multiAgentMode", `Present);
      ("cyberAccessProgram", "turn/start.cyberAccessProgram", `Present) ]

let thread_settings_update_params_experimental_reason json =
  experimental_reason_of_fields json
    [ ( "environments", "thread/settings/update.environments",
        `Present );
      ("approvalPolicy", "askForApproval.granular", `Granular);
      ("permissions", "thread/settings/update.permissions", `Present);
      ( "collaborationMode",
        "thread/settings/update.collaborationMode", `Present );
      ( "multiAgentMode", "thread/settings/update.multiAgentMode",
        `Present ) ]

(* ---- realtime params / item ---- *)

let conversation_text_role_variants = [ "user"; "developer"; "assistant" ]

let thread_realtime_append_text_params_specs =
  [ W.req "threadId"; W.req "text";
    W.def "role" (J.String "user") ]

let thread_realtime_append_text_params_of_json json =
  let* normalized =
    W.normalize_specs thread_realtime_append_text_params_specs json
  in
  let* () =
    W.validate_enum_field normalized "role"
      conversation_text_role_variants
  in
  Ok normalized

let thread_realtime_append_text_params_to_json =
  thread_realtime_append_text_params_of_json

let thread_realtime_initial_item_specs =
  [ W.req "role"; W.req "text" ]

let thread_realtime_start_params_specs =
  [ W.req "threadId"; W.opt "clientManagedHandoffs";
    W.opt "delegationAckFiller";
    W.opt "flushTranscriptTailOnSessionEnd";
    W.opt "codexResponsesAsItems"; W.opt "codexResponseItemPrefix";
    W.opt "codexResponseHandoffMode";
    W.bool_skip "backendReasoningStatus";
    W.opt "codexResponseHandoffChannelPrefixes"; W.opt "model";
    W.req "outputModality"; W.opt "includeStartupContext";
    W.opt "initialItems"; W.opt "realtimeStartInstructions";
    W.opt "realtimeEndInstructions"; W.double_opt "prompt";
    W.opt "realtimeSessionId"; W.opt "voiceSessionId";
    W.opt "transport"; W.opt "version" ]

let thread_realtime_start_params_of_json json =
  let* normalized =
    W.normalize_specs thread_realtime_start_params_specs json
  in
  let* () =
    W.validate_enum_field normalized "outputModality"
      [ "text"; "audio" ]
  in
  match J.find "initialItems" normalized with
  | None | Some J.Null -> Ok normalized
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* item =
              W.normalize_specs thread_realtime_initial_item_specs item
            in
            let* () =
              W.validate_enum_field item "role"
                conversation_text_role_variants
            in
            go (item :: acc) rest
      in
      let* items = go [] items in
      Ok (set_field normalized "initialItems" (J.Array items))
  | Some _ -> Error "invalid type for initialItems, expected a sequence"

let thread_realtime_start_params_to_json =
  thread_realtime_start_params_of_json

(* ThreadRealtimeItem: id + realtimeSessionId +
   observedAtMs (skip-none) flattened over the tagged
   content variants. *)
let thread_realtime_item_content_specs = function
  | "realtimeSessionStarted" -> Some []
  | "frame" -> Some [ W.req "channels" ]
  | "transcriptSegment" -> Some [ W.req "role"; W.req "text" ]
  | "bemItemPromoted" ->
      Some [ W.req "turnId"; W.req "itemId"; W.req "presentation" ]
  | "realtimeSessionClosed" -> Some [ W.req "outcome" ]
  | "turnInputAccepted" ->
      Some
        [ W.req "handoffId"; W.req "turnId"; W.req "mode";
          W.req "sourceEventIds"; W.req "inputItemId"; W.req "input" ]
  | "sessionInputSaved" ->
      Some
        [ W.req "reason"; W.req "sourceEventIds";
          W.req "inputItemId"; W.req "input" ]
  | _ -> None

let thread_realtime_item_of_json json =
  match J.opt_string json "type" with
  | Some kind -> (
      match thread_realtime_item_content_specs kind with
      | Some content_specs ->
          let specs =
            [ W.req "id"; W.req "realtimeSessionId";
              W.opt_skip "observedAtMs"; W.req "type" ]
            @ content_specs
          in
          let* normalized = W.normalize_specs specs json in
          if kind = "transcriptSegment" then
            let* () =
              W.validate_enum_field normalized "role"
                [ "user"; "assistant" ]
            in
            Ok normalized
          else Ok normalized
      | None -> Error ("unknown variant `" ^ kind ^ "`"))
  | None -> Error "missing field `type`"

let thread_realtime_item_to_json = thread_realtime_item_of_json

(* ---- ToolRequestUserInputParams ---- *)

let tool_request_user_input_option_specs =
  [ W.req "label"; W.req "description" ]

let tool_request_user_input_question_specs =
  [ W.req "id"; W.req "header"; W.req "question";
    W.bool_def "isOther"; W.bool_def "isSecret"; W.opt "options" ]

let tool_request_user_input_question_of_json json =
  let* normalized =
    W.normalize_specs tool_request_user_input_question_specs json
  in
  match J.find "options" normalized with
  | None | Some J.Null -> Ok normalized
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* option =
              W.normalize_specs tool_request_user_input_option_specs item
            in
            go (option :: acc) rest
      in
      let* options = go [] items in
      Ok (set_field normalized "options" (J.Array options))
  | Some _ -> Error "invalid type for options, expected a sequence"

(* Legacy payloads without isBlocking read as blocking. *)
let tool_request_user_input_params_specs =
  [ W.req "threadId"; W.req "turnId"; W.req "itemId";
    W.req "questions"; W.def "isBlocking" (J.Bool true);
    W.opt "autoResolutionMs" ]

let tool_request_user_input_params_of_json json =
  let* normalized =
    W.normalize_specs tool_request_user_input_params_specs json
  in
  match J.find "questions" normalized with
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* question =
              tool_request_user_input_question_of_json item
            in
            go (question :: acc) rest
      in
      let* questions = go [] items in
      Ok (set_field normalized "questions" (J.Array questions))
  | _ -> Error "invalid type for questions, expected a sequence"

let tool_request_user_input_params_to_json =
  tool_request_user_input_params_of_json

(* ---- feedback save ---- *)

let feedback_params_specs =
  [ W.req "classification"; W.opt "reason"; W.opt "threadId";
    W.bool_skip "includeLogs"; W.opt "extraLogFiles"; W.opt "tags" ]

(* savePath is a LegacyAppPathString: native spelling is
   preserved verbatim, host validation happens later. *)
let feedback_save_params_specs =
  feedback_params_specs @ [ W.req "savePath" ]

let feedback_save_params_of_json json =
  let* normalized = W.normalize_specs feedback_save_params_specs json in
  match J.find "savePath" normalized with
  | Some (J.String _) -> Ok normalized
  | _ -> Error "invalid type for savePath, expected a string"

let feedback_save_params_to_json = feedback_save_params_of_json

let feedback_save_response_specs =
  [ W.req "savedPath"; W.req "threadId"; W.opt "promptHash" ]

let feedback_save_response_of_json json =
  let* normalized =
    W.normalize_specs feedback_save_response_specs json
  in
  match J.find "savedPath" normalized with
  | Some (J.String _) -> Ok normalized
  | _ -> Error "invalid type for savedPath, expected a string"

let feedback_save_response_to_json = feedback_save_response_of_json
