(* App-server v2 item/plugin wire codecs (completeness
   round 17, 2026-12-25), semantic 1:1 for the remaining
   protocol/v2/tests.rs surface its unit tests exercise:
   AgentMessageModeration display contract (core
   items/display.rs StoredModeration fold + app-server
   rendering), MessageFileEnvironment, ThreadItemPayload
   agent/user/mcp/sub-agent shapes, McpToolCallAppContext,
   v2 UserInput media references and their core conversion,
   HookHandlerMetadata, skills/marketplace/plugin params,
   entries, interface, source, share surface and summary
   (protocol/v2/plugin.rs), CodexErrorInfo camelCase
   translation with the untagged Other catchall
   (protocol/v2/shared.rs), and the dynamic-tool native
   result union, call params and content-item response
   (protocol/v2/item.rs). Modelled deltas, as in prior
   rounds: a typed value is its normalized camelCase wire
   JSON (Option fields render null unless
   skip_serializing_if, serde defaults fill on decode,
   unknown fields are dropped as serde ignores them);
   core values are their snake_case wire JSON.
   ococ overlap (registered only, per standing rule): ococ
   has no codex app-server v2 item/plugin surface; nothing
   reused. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs
module Mapping = Codex_app_server_event_mapping

let ( let* ) = Result.bind

let fields_of = W.fields_of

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

let remove_field json key =
  match json with
  | J.Object fields ->
      J.Object (List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

let is_string = function J.String _ -> true | _ -> false
let is_bool = function J.Bool _ -> true | _ -> false
let is_number = function J.Number _ -> true | _ -> false

let string_list_ok = function
  | J.Array items -> List.for_all is_string items
  | _ -> false

let validate_string_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.String _) -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a string")

let validate_absolute_path_list_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Array items) ->
      let rec go = function
        | [] -> Ok ()
        | J.String path :: rest ->
            if W.is_absolute_native_path path then go rest
            else Error ("path is not absolute: " ^ path)
        | _ :: _ ->
            Error ("invalid type for " ^ name ^ ", expected a string")
      in
      go items
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a sequence")

let validate_enum_list_field json name variants =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Array items) ->
      let rec go = function
        | [] -> Ok ()
        | J.String value :: rest ->
            if List.mem value variants then go rest
            else
              Error
                ("unknown variant `" ^ value ^ "`, expected one of "
                ^ String.concat ", " variants)
        | _ :: _ ->
            Error ("invalid type for " ^ name ^ ", expected a string")
      in
      go items
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a sequence")

(* Round 79 negative-probe hardening: normalize_specs is
   type-blind, so scalar/vec field shapes are validated
   here, and the hand-written decoders reject duplicate
   known fields as serde derived structs and internally
   tagged variants do. *)
let check_no_duplicates json names =
  match json with
  | J.Object fields ->
      let rec go = function
        | [] -> Ok ()
        | name :: rest ->
            if
              List.length (List.filter (fun (k, _) -> k = name) fields)
              > 1
            then Error ("duplicate field `" ^ name ^ "`")
            else go rest
      in
      go names
  | _ -> Error "invalid type, expected struct"

let validate_all checks =
  List.fold_left
    (fun acc check -> match acc with Ok () -> check | error -> error)
    (Ok ()) checks

let validate_req_string_field json name =
  match J.find name json with
  | Some (J.String _) -> Ok ()
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a string")
  | None -> Error ("missing field `" ^ name ^ "`")

let validate_opt_bool_field json name =
  match J.find name json with
  | None | Some J.Null | Some (J.Bool _) -> Ok ()
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a boolean")

let validate_req_bool_field json name =
  match J.find name json with
  | Some (J.Bool _) -> Ok ()
  | Some _ ->
      Error ("invalid type for " ^ name ^ ", expected a boolean")
  | None -> Error ("missing field `" ^ name ^ "`")

let is_i64_text text =
  match Int64.of_string_opt text with
  | Some _ -> true
  | None -> false

let validate_opt_i64_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Number text) when is_i64_text text -> Ok ()
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected i64")

let validate_string_list_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Array items) when List.for_all is_string items -> Ok ()
  | Some _ ->
      Error
        ("invalid type for " ^ name ^ ", expected a sequence of strings")

let validate_req_string_list_field json name =
  match J.find name json with
  | Some (J.Array items) when List.for_all is_string items -> Ok ()
  | Some _ ->
      Error
        ("invalid type for " ^ name ^ ", expected a sequence of strings")
  | None -> Error ("missing field `" ^ name ^ "`")

let validate_u32_field json name =
  match J.find name json with
  | Some (J.Number text) -> (
      match int_of_string_opt text with
      | Some value when 0 <= value && value <= 4294967295 -> Ok ()
      | _ -> Error ("invalid value for " ^ name ^ ", expected u32"))
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected u32")
  | None -> Error ("missing field `" ^ name ^ "`")

(* A required JsonValue field: present with any value,
   null included; only absence is missing. *)
let json_value_req name =
  W.custom name (function
    | None -> Error ("missing field `" ^ name ^ "`")
    | Some value -> Ok (Some value))


let map_array_field json name f =
  match J.find name json with
  | None | Some J.Null -> Ok json
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* normalized = f item in
            go (normalized :: acc) rest
      in
      let* normalized = go [] items in
      Ok (set_field json name (J.Array normalized))
  | Some _ -> Error ("invalid type for " ^ name ^ ", expected a sequence")

let map_object_field json name f =
  match J.find name json with
  | None | Some J.Null -> Ok json
  | Some value ->
      let* normalized = f value in
      Ok (set_field json name normalized)

(* ---- AgentMessageModeration / display contract ---- *)

(* AnswerAnnotation: tag "kind", wellbeingHelpline{subject}. *)
let answer_annotation_of_json json =
  let* () = check_no_duplicates json [ "kind"; "subject" ] in
  match (J.opt_string json "kind", J.opt_string json "subject") with
  | Some "wellbeingHelpline", Some ("answer" | "prompt" as subject) ->
      Ok
        (J.Object
           [ ("kind", J.String "wellbeingHelpline");
             ("subject", J.String subject) ])
  | _ -> Error "unknown variant for AnswerAnnotation"

(* BlockReason: tag "kind", protection{protectionType} |
   cyber{trustedAccess? skip-none}. *)
let block_reason_of_json json =
  let* () =
    check_no_duplicates json [ "kind"; "protectionType"; "trustedAccess" ]
  in
  match J.opt_string json "kind" with
  | Some "protection" -> (
      match J.opt_string json "protectionType" with
      | Some protection_type ->
          Ok
            (J.Object
               [ ("kind", J.String "protection");
                 ("protectionType", J.String protection_type) ])
      | None -> Error "missing field `protectionType`")
  | Some "cyber" -> (
      match J.find "trustedAccess" json with
      | None | Some J.Null -> Ok (J.Object [ ("kind", J.String "cyber") ])
      | Some (J.Bool trusted) ->
          Ok
            (J.Object
               [ ("kind", J.String "cyber");
                 ("trustedAccess", J.Bool trusted) ])
      | Some _ -> Error "invalid type for trustedAccess")
  | _ -> Error "unknown variant for BlockReason"

(* AgentMessageDisplay: tag "mode", version must be 1
   (AgentMessageDisplayVersion try_from u8); unknown fields
   are dropped as serde ignores them. *)
let agent_message_display_of_json json =
  let* () =
    check_no_duplicates json
      [ "version"; "mode"; "annotation"; "trustedContacts"; "replacement";
        "reason" ]
  in
  match J.find "version" json with
  | Some (J.Number "1") -> (
      match J.opt_string json "mode" with
      | Some "show" -> (
          match J.opt_string json "trustedContacts" with
          | Some ("check" | "skip" as trusted) ->
              let base =
                [ ("version", J.Number "1"); ("mode", J.String "show") ]
              in
              let* annotation =
                match J.find "annotation" json with
                | None | Some J.Null -> Ok []
                | Some value ->
                    let* normalized = answer_annotation_of_json value in
                    Ok [ ("annotation", normalized) ]
              in
              Ok
                (J.Object
                   (base @ annotation
                   @ [ ("trustedContacts", J.String trusted) ]))
          | _ -> Error "unknown variant for TrustedContacts")
      | Some "hide" -> (
          match J.find "replacement" json with
          | Some replacement
            when J.opt_string replacement "kind"
                 = Some "wellbeingPromptHelpline"
                 && Result.is_ok
                      (check_no_duplicates replacement [ "kind" ]) ->
              Ok
                (J.Object
                   [ ("version", J.Number "1");
                     ("mode", J.String "hide");
                     ( "replacement",
                       J.Object
                         [ ("kind", J.String "wellbeingPromptHelpline") ]
                     ) ])
          | _ -> Error "unknown variant for AnswerReplacement")
      | Some "block" -> (
          match J.find "reason" json with
          | Some reason ->
              let* normalized = block_reason_of_json reason in
              Ok
                (J.Object
                   [ ("version", J.Number "1");
                     ("mode", J.String "block"); ("reason", normalized) ])
          | None -> Error "missing field `reason`")
      | _ -> Error "unknown variant for AgentMessageDisplay")
  | Some _ -> Error "unsupported answer display version"
  | None -> Error "missing field `version`"

(* PromptWellbeingResult {inputItemId, scores, labels}. *)
let prompt_wellbeing_result_of_json json =
  let* () =
    check_no_duplicates json [ "inputItemId"; "scores"; "labels" ]
  in
  match
    ( J.opt_string json "inputItemId",
      J.find "scores" json,
      J.find "labels" json )
  with
  | Some input_item_id, Some (J.Object scores), Some labels
    when List.for_all (fun (_, v) -> is_number v) scores
         && string_list_ok labels ->
      (* scores is a BTreeMap: duplicate keys last-wins,
         serialized sorted by key. *)
      let scores =
        List.fold_left
          (fun acc (key, value) ->
            (key, value) :: List.remove_assoc key acc)
          [] scores
        |> List.sort (fun (a, _) (b, _) -> String.compare a b)
      in
      Ok
        (J.Object
           [ ("inputItemId", J.String input_item_id);
             ("scores", J.Object scores); ("labels", labels) ])
  | _ -> Error "invalid PromptWellbeingResult"

let prompt_wellbeing_results_of_json = function
  | J.Array items ->
      let rec go acc = function
        | [] -> Ok (J.Array (List.rev acc))
        | item :: rest ->
            let* normalized = prompt_wellbeing_result_of_json item in
            go (normalized :: acc) rest
      in
      go [] items
  | _ -> Error "invalid type, expected a sequence"

(* StoredModeration fold (items/display.rs): an unreadable
   display leaves the answer restricted (moderated), an
   invalid wellbeing result list is dropped without
   discarding the block. Core serialization skips None
   promptWellbeingResults/display. *)
let core_agent_message_moderation_of_json json =
  let* () =
    check_no_duplicates json
      [ "moderated"; "display"; "promptWellbeingResults" ]
  in
  match J.find "moderated" json with
  | Some (J.Bool moderated) ->
      let display_value = J.find "display" json in
      let has_display =
        match display_value with Some J.Null | None -> false | Some _ -> true
      in
      let display =
        match display_value with
        | None | Some J.Null -> None
        | Some value -> (
            match agent_message_display_of_json value with
            | Ok normalized -> Some normalized
            | Error _ -> None)
      in
      let results =
        match J.find "promptWellbeingResults" json with
        | None | Some J.Null -> None
        | Some value -> (
            match prompt_wellbeing_results_of_json value with
            | Ok normalized -> Some normalized
            | Error _ -> None)
      in
      let moderated = moderated || (has_display && display = None) in
      Ok
        (J.Object
           ((match results with
             | None -> []
             | Some value -> [ ("promptWellbeingResults", value) ])
           @ [ ("moderated", J.Bool moderated) ]
           @
           match display with
           | None -> []
           | Some value -> [ ("display", value) ]))
  | Some _ -> Error "invalid type for moderated, expected a boolean"
  | None -> Error "missing field `moderated`"

(* App-server AgentMessageModeration: plain Option fields
   render null; decode goes through the core type
   (#[serde(from = "CoreAgentMessageModeration")]). *)
let agent_message_moderation_of_core core =
  J.Object
    [ ( "promptWellbeingResults",
        match J.find "promptWellbeingResults" core with
        | Some value -> value
        | None -> J.Null );
      ( "moderated",
        match J.find "moderated" core with
        | Some value -> value
        | None -> J.Bool false );
      ( "display",
        match J.find "display" core with
        | Some value -> value
        | None -> J.Null ) ]

let agent_message_moderation_of_json json =
  let* core = core_agent_message_moderation_of_json json in
  Ok (agent_message_moderation_of_core core)

let agent_message_moderation_to_json = agent_message_moderation_of_json

(* ---- MessageFileEnvironment ---- *)

let message_file_environment_specs =
  [ W.req "environmentId"; W.opt "cwd"; W.req "workspaceRoots" ]

let message_file_environment_of_json json =
  let* normalized =
    W.normalize_specs message_file_environment_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "environmentId";
        validate_string_field normalized "cwd";
        validate_req_string_list_field normalized "workspaceRoots" ]
  in
  Ok normalized

(* ---- McpToolCallAppContext ---- *)

let mcp_tool_call_app_context_specs =
  [ W.req "connectorId"; W.opt "linkId"; W.opt "resourceUri";
    W.opt "appName"; W.opt "actionName" ]

let mcp_tool_call_app_context_of_json json =
  let* normalized =
    W.normalize_specs mcp_tool_call_app_context_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "connectorId";
        validate_string_field normalized "linkId";
        validate_string_field normalized "resourceUri";
        validate_string_field normalized "appName";
        validate_string_field normalized "actionName" ]
  in
  Ok normalized

let mcp_tool_call_app_context_to_json =
  mcp_tool_call_app_context_of_json

(* ---- v2 UserInput + core conversion ---- *)

let image_detail_variants = [ "auto"; "low"; "high"; "original" ]

(* The core <-> v2 media conversion itself lives with the
   ThreadItemPayload::from(TurnItem) transcription in
   Codex_app_server_event_mapping; these are the v2 wire
   decode/encode entries over it. *)
let user_input_of_json = Mapping.user_input_of_json
let user_input_to_json = Mapping.user_input_of_json
let user_input_into_core = Mapping.user_input_into_core
let user_input_of_core = Mapping.user_input_of_core

(* ---- ThreadItemPayload shapes the tests exercise ---- *)

let memory_citation_specs =
  [ W.array_req "entries"
      [ W.req "path"; W.req "lineStart"; W.req "lineEnd"; W.req "note" ];
    W.req "threadIds" ]

let async_question_specs =
  [ W.req "title"; W.opt "options" ]

let async_question_of_json json =
  (* AsyncUserInputQuestion is deny_unknown_fields. *)
  let* () = W.deny_unknown json [ "title"; "options" ] in
  let* normalized = W.normalize_specs async_question_specs json in
  let* () =
    validate_all
      [ validate_req_string_field normalized "title";
        validate_string_list_field normalized "options" ]
  in
  Ok normalized

let memory_citation_of_json json =
  let* normalized = W.normalize_specs memory_citation_specs json in
  let* () =
    validate_req_string_list_field normalized "threadIds"
  in
  match J.find "entries" normalized with
  | Some (J.Array entries) ->
      let* () =
        validate_all
          (List.concat_map
             (fun entry ->
               [ validate_req_string_field entry "path";
                 validate_u32_field entry "lineStart";
                 validate_u32_field entry "lineEnd";
                 validate_req_string_field entry "note" ])
             entries)
      in
      Ok normalized
  | _ -> Error "invalid type for entries, expected a sequence"

let mcp_tool_call_error_of_json json =
  let* normalized = W.normalize_specs [ W.req "message" ] json in
  let* () = validate_req_string_field normalized "message" in
  Ok normalized

let mcp_app_ui_of_json json =
  let* normalized =
    W.normalize_specs
      [ W.req "resourceUri"; W.req "preferredModelDisplayMode" ]
      json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "resourceUri";
        W.validate_enum_field normalized "preferredModelDisplayMode"
          [ "inline"; "fullscreen" ] ]
  in
  Ok normalized

let thread_item_payload_of_json json =
  match J.opt_string json "type" with
  | Some "agentMessage" ->
      let specs =
        [ W.req "type"; W.opt "moderation"; W.req "id"; W.req "text";
          W.opt "phase"; W.opt "memoryCitation"; W.opt "delivery";
          W.opt "questions"; W.opt "fileEnvironment" ]
      in
      let* normalized = W.normalize_specs specs json in
      let* () =
        validate_all
          [ validate_req_string_field normalized "id";
            validate_req_string_field normalized "text";
            W.validate_enum_field normalized "phase"
              [ "commentary"; "partial_answer"; "final_answer" ];
            W.validate_enum_field normalized "delivery" [ "async" ] ]
      in
      let* normalized =
        map_object_field normalized "moderation"
          agent_message_moderation_of_json
      in
      let* normalized =
        map_object_field normalized "memoryCitation"
          memory_citation_of_json
      in
      let* normalized =
        map_array_field normalized "questions" async_question_of_json
      in
      map_object_field normalized "fileEnvironment"
        message_file_environment_of_json
  | Some "userMessage" ->
      let specs =
        [ W.req "type"; W.req "id"; W.opt "clientId"; W.req "content" ]
      in
      let* normalized = W.normalize_specs specs json in
      let* () =
        validate_all
          [ validate_req_string_field normalized "id";
            validate_string_field normalized "clientId" ]
      in
      map_array_field normalized "content" user_input_of_json
  | Some "mcpToolCall" ->
      let specs =
        [ W.req "type"; W.req "id"; W.req "server";
          W.opt "environmentId"; W.req "tool"; W.req "status";
          json_value_req "arguments"; W.opt "appContext";
          W.opt_skip "mcpAppResourceUri"; W.opt "mcpAppUi";
          W.opt "pluginId"; W.opt "readOnlyHint"; W.opt "result";
          W.opt "error"; W.opt "durationMs" ]
      in
      let* normalized = W.normalize_specs specs json in
      let* () =
        validate_all
          [ validate_req_string_field normalized "id";
            validate_req_string_field normalized "server";
            validate_string_field normalized "environmentId";
            validate_req_string_field normalized "tool";
            W.validate_enum_field normalized "status"
              [ "inProgress"; "completed"; "failed" ];
            validate_string_field normalized "mcpAppResourceUri";
            validate_string_field normalized "pluginId";
            validate_opt_bool_field normalized "readOnlyHint";
            validate_opt_i64_field normalized "durationMs" ]
      in
      let* normalized =
        map_object_field normalized "appContext"
          mcp_tool_call_app_context_of_json
      in
      let* normalized =
        map_object_field normalized "mcpAppUi" mcp_app_ui_of_json
      in
      map_object_field normalized "error" mcp_tool_call_error_of_json
  | Some "subAgentActivity" ->
      let specs =
        [ W.req "type"; W.opt "model"; W.opt "reasoningEffort";
          W.req "id"; W.req "kind"; W.req "agentThreadId";
          W.req "agentPath" ]
      in
      let* normalized = W.normalize_specs specs json in
      let* () =
        validate_all
          [ validate_string_field normalized "model";
            validate_string_field normalized "reasoningEffort";
            validate_req_string_field normalized "id";
            W.validate_enum_field normalized "kind"
              [ "started"; "interacted"; "interrupted"; "completed" ];
            validate_req_string_field normalized "agentThreadId";
            validate_req_string_field normalized "agentPath" ]
      in
      Ok normalized
  | Some _ -> Ok json
  | None -> Error "missing field `type`"

let thread_item_payload_to_json = thread_item_payload_of_json

(* ---- HookHandlerMetadata ---- *)

let hook_handler_metadata_of_json json =
  match J.opt_string json "handlerType" with
  | Some "command" ->
      let* normalized =
        W.normalize_specs
          [ W.req "handlerType"; W.req "command"; W.bool_def "async" ]
          json
      in
      let* () = validate_req_string_field normalized "command" in
      Ok normalized
  | Some "mcpTool" ->
      let* normalized =
        W.normalize_specs
          [ W.req "handlerType"; W.req "server"; W.req "tool" ]
          json
      in
      let* () =
        validate_all
          [ validate_req_string_field normalized "server";
            validate_req_string_field normalized "tool" ]
      in
      Ok normalized
  | Some ("prompt" | "agent") ->
      W.normalize_specs [ W.req "handlerType" ] json
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `handlerType`"

let hook_handler_metadata_to_json = hook_handler_metadata_of_json

(* ---- skills / marketplace params ---- *)

let skills_list_params_specs =
  [ W.vec_skip_empty "cwds"; W.bool_skip "forceReload" ]

let skills_list_params_of_json json =
  let* normalized =
    W.normalize_specs skills_list_params_specs json
  in
  let* () = validate_string_list_field normalized "cwds" in
  Ok normalized

let skills_list_params_to_json = skills_list_params_of_json

let skills_extra_roots_set_params_of_json json =
  let* normalized =
    W.normalize_specs [ W.req "extraRoots" ] json
  in
  let* () = validate_absolute_path_list_field normalized "extraRoots" in
  Ok normalized

let skills_extra_roots_set_params_to_json =
  skills_extra_roots_set_params_of_json

let marketplace_add_params_specs =
  [ W.req "source"; W.opt "refName"; W.opt "sparsePaths" ]

let marketplace_add_params_of_json json =
  let* normalized =
    W.normalize_specs marketplace_add_params_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "source";
        validate_string_field normalized "refName";
        validate_string_list_field normalized "sparsePaths" ]
  in
  Ok normalized

let marketplace_add_params_to_json = marketplace_add_params_of_json

let marketplace_upgrade_params_specs = [ W.opt "marketplaceName" ]

let marketplace_upgrade_params_of_json json =
  let* normalized =
    W.normalize_specs marketplace_upgrade_params_specs json
  in
  let* () = validate_string_field normalized "marketplaceName" in
  Ok normalized

let marketplace_upgrade_params_to_json =
  marketplace_upgrade_params_of_json

let marketplace_remove_response_specs =
  [ W.req "marketplaceName"; W.opt "installedRoot" ]

let marketplace_remove_response_of_json json =
  let* normalized =
    W.normalize_specs marketplace_remove_response_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "marketplaceName";
        W.validate_absolute_path_field normalized "installedRoot" ]
  in
  Ok normalized

let marketplace_remove_response_to_json =
  marketplace_remove_response_of_json

let marketplace_upgrade_error_info_specs =
  [ W.req "marketplaceName"; W.req "message" ]

let marketplace_upgrade_response_specs =
  [ W.req "selectedMarketplaces"; W.req "upgradedRoots";
    W.array_req "errors" marketplace_upgrade_error_info_specs ]

let marketplace_upgrade_response_of_json json =
  let* normalized =
    W.normalize_specs marketplace_upgrade_response_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_list_field normalized
          "selectedMarketplaces";
        validate_absolute_path_list_field normalized "upgradedRoots" ]
  in
  let* () =
    match J.find "errors" normalized with
    | Some (J.Array errors) ->
        validate_all
          (List.concat_map
             (fun error ->
               [ validate_req_string_field error "marketplaceName";
                 validate_req_string_field error "message" ])
             errors)
    | _ -> Error "invalid type for errors, expected a sequence"
  in
  Ok normalized

let marketplace_upgrade_response_to_json =
  marketplace_upgrade_response_of_json

(* ---- plugin surface (protocol/v2/plugin.rs) ---- *)

let plugin_source_of_json json =
  match J.opt_string json "type" with
  | Some "local" ->
      let* normalized =
        W.normalize_specs [ W.req "type"; W.req "path" ] json
      in
      let* () = W.validate_absolute_path_field normalized "path" in
      Ok normalized
  | Some "git" ->
      let* normalized =
        W.normalize_specs
          [ W.req "type"; W.req "url"; W.opt "path"; W.opt "refName";
            W.opt "sha" ]
          json
      in
      let* () =
        validate_all
          [ validate_req_string_field normalized "url";
            validate_string_field normalized "path";
            validate_string_field normalized "refName";
            validate_string_field normalized "sha" ]
      in
      Ok normalized
  | Some "npm" ->
      let* normalized =
        W.normalize_specs
          [ W.req "type"; W.req "package"; W.opt "version";
            W.opt "registry" ]
          json
      in
      let* () =
        validate_all
          [ validate_req_string_field normalized "package";
            validate_string_field normalized "version";
            validate_string_field normalized "registry" ]
      in
      Ok normalized
  | Some "remote" -> W.normalize_specs [ W.req "type" ] json
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"

let plugin_source_to_json = plugin_source_of_json

let marketplace_interface_specs = [ W.opt "displayName" ]

(* PluginSummary is defined below; marketplace entry plugins
   normalize through it. *)
let plugin_interface_specs =
  [ W.opt "displayName"; W.opt "shortDescription";
    W.opt "longDescription"; W.opt "developerName"; W.opt "category";
    W.req "capabilities"; W.opt "websiteUrl"; W.opt "privacyPolicyUrl";
    W.opt "termsOfServiceUrl"; W.opt "defaultPrompt"; W.opt "brandColor";
    W.opt "composerIcon"; W.opt "composerIconUrl"; W.opt "logo";
    W.opt "logoDark"; W.opt "logoUrl"; W.opt "logoUrlDark";
    W.req "screenshots"; W.req "screenshotUrls" ]

let plugin_interface_of_json json =
  let* normalized = W.normalize_specs plugin_interface_specs json in
  let* () =
    validate_all
      (List.map (validate_string_field normalized)
         [ "displayName"; "shortDescription"; "longDescription";
           "developerName"; "category"; "websiteUrl";
           "privacyPolicyUrl"; "termsOfServiceUrl"; "brandColor";
           "composerIconUrl"; "logoUrl"; "logoUrlDark" ]
      @ [ validate_req_string_list_field normalized "capabilities";
          validate_string_list_field normalized "defaultPrompt";
          W.validate_absolute_path_field normalized "composerIcon";
          W.validate_absolute_path_field normalized "logo";
          W.validate_absolute_path_field normalized "logoDark";
          validate_absolute_path_list_field normalized "screenshots";
          validate_req_string_list_field normalized "screenshotUrls" ])
  in
  Ok normalized

let plugin_interface_to_json = plugin_interface_of_json

let plugin_share_discoverability_variants =
  [ "LISTED"; "UNLISTED"; "PRIVATE" ]

let plugin_share_principal_type_variants =
  [ "user"; "group"; "workspace" ]

let plugin_share_target_specs =
  [ W.req "principalType"; W.req "principalId"; W.req "role" ]

let plugin_share_target_of_json json =
  let* normalized = W.normalize_specs plugin_share_target_specs json in
  let* () =
    W.validate_enum_field normalized "principalType"
      plugin_share_principal_type_variants
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "principalId";
        W.validate_enum_field normalized "role" [ "reader"; "editor" ] ]
  in
  Ok normalized

let plugin_share_principal_specs =
  [ W.req "principalType"; W.req "principalId"; W.req "role";
    W.req "name" ]

let plugin_share_principal_of_json json =
  let* normalized = W.normalize_specs plugin_share_principal_specs json in
  let* () =
    W.validate_enum_field normalized "principalType"
      plugin_share_principal_type_variants
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "principalId";
        validate_req_string_field normalized "name";
        W.validate_enum_field normalized "role"
          [ "reader"; "editor"; "owner" ] ]
  in
  Ok normalized

let plugin_share_context_specs =
  [ W.req "remotePluginId"; W.opt "remoteVersion";
    W.opt "discoverability"; W.opt "shareUrl";
    W.opt "creatorAccountUserId"; W.opt "creatorName";
    W.opt "sharePrincipals"; W.opt "canPublishToWorkspace" ]

let plugin_share_context_of_json json =
  let* normalized = W.normalize_specs plugin_share_context_specs json in
  let* () =
    validate_all
      ([ validate_req_string_field normalized "remotePluginId";
         W.validate_enum_field normalized "discoverability"
           plugin_share_discoverability_variants;
         validate_opt_bool_field normalized "canPublishToWorkspace" ]
      @ List.map (validate_string_field normalized)
          [ "remoteVersion"; "shareUrl"; "creatorAccountUserId";
            "creatorName" ])
  in
  map_array_field normalized "sharePrincipals"
    plugin_share_principal_of_json

(* PluginAvailability: AVAILABLE (alias ENABLED on decode) |
   DISABLED_BY_ADMIN; default Available. *)
let plugin_availability_of_json = function
  | J.String ("AVAILABLE" | "ENABLED") -> Ok (J.String "AVAILABLE")
  | J.String "DISABLED_BY_ADMIN" -> Ok (J.String "DISABLED_BY_ADMIN")
  | J.String other -> Error ("unknown variant `" ^ other ^ "`")
  | _ -> Error "invalid type, expected a string"

let plugin_availability_to_json = plugin_availability_of_json

let plugin_install_policy_variants =
  [ "NOT_AVAILABLE"; "AVAILABLE"; "INSTALLED_BY_DEFAULT" ]

let plugin_install_policy_source_variants =
  [ "WORKSPACE_SETTING"; "IMPLICIT_CANONICAL_APP" ]

let plugin_auth_policy_variants = [ "ON_INSTALL"; "ON_USE" ]

(* PluginDisabledReason: snake_case with #[serde(other)]
   Unknown. *)
let plugin_disabled_reason_of_json = function
  | J.String
      ("disabled_by_admin" | "plan_not_eligible"
      | "required_app_unavailable" | "unknown" as value) ->
      Ok (J.String value)
  | J.String _ -> Ok (J.String "unknown")
  | _ -> Error "invalid type, expected a string"

let plugin_summary_specs =
  [ W.req "id"; W.opt "remotePluginId"; W.opt "version";
    W.opt "localVersion"; W.req "name"; W.opt "shareContext";
    W.req "source"; W.req "installed"; W.opt "installedAt";
    W.req "enabled"; W.req "installPolicy";
    W.opt "installPolicySource";
    W.opt "mustShowInstallationInterstitial"; W.req "authPolicy";
    W.def "availability" (J.String "AVAILABLE");
    W.opt "disabledReason"; W.opt "eligiblePlanTypes";
    W.opt "interface"; W.def "keywords" (J.Array []) ]

let plugin_summary_of_json json =
  let* normalized = W.normalize_specs plugin_summary_specs json in
  let* () =
    validate_all
      ([ validate_req_string_field normalized "id";
         validate_req_string_field normalized "name";
         validate_req_bool_field normalized "installed";
         validate_req_bool_field normalized "enabled";
         validate_opt_i64_field normalized "installedAt";
         validate_opt_bool_field normalized
           "mustShowInstallationInterstitial";
         validate_string_list_field normalized "eligiblePlanTypes";
         validate_req_string_list_field normalized "keywords" ]
      @ List.map (validate_string_field normalized)
          [ "remotePluginId"; "version"; "localVersion" ])
  in
  let* () =
    W.validate_enum_field normalized "installPolicy"
      plugin_install_policy_variants
  in
  let* () =
    W.validate_enum_field normalized "installPolicySource"
      plugin_install_policy_source_variants
  in
  let* () =
    W.validate_enum_field normalized "authPolicy"
      plugin_auth_policy_variants
  in
  let* normalized =
    map_object_field normalized "availability"
      plugin_availability_of_json
  in
  let* normalized =
    map_object_field normalized "disabledReason"
      plugin_disabled_reason_of_json
  in
  let* normalized =
    map_object_field normalized "shareContext"
      plugin_share_context_of_json
  in
  let* normalized =
    map_object_field normalized "source" plugin_source_of_json
  in
  map_object_field normalized "interface" plugin_interface_of_json

let plugin_summary_to_json = plugin_summary_of_json

let plugin_marketplace_entry_specs =
  [ W.req "name"; W.opt "path"; W.opt "interface"; W.req "plugins" ]

let plugin_marketplace_entry_of_json json =
  let* normalized =
    W.normalize_specs plugin_marketplace_entry_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "name";
        W.validate_absolute_path_field normalized "path" ]
  in
  let* normalized =
    map_object_field normalized "interface" (fun interface ->
        let* interface =
          W.normalize_specs marketplace_interface_specs interface
        in
        let* () = validate_string_field interface "displayName" in
        Ok interface)
  in
  map_array_field normalized "plugins" plugin_summary_of_json

let plugin_marketplace_entry_to_json = plugin_marketplace_entry_of_json

let plugin_list_marketplace_kind_variants =
  [ "local"; "vertical"; "workspace-directory"; "shared-with-me";
    "created-by-me-remote" ]

let plugin_list_params_specs =
  [ W.opt "cwds"; W.opt "marketplaceKinds"; W.bool_skip "forceRefetch" ]

let plugin_list_params_of_json json =
  let* normalized = W.normalize_specs plugin_list_params_specs json in
  let* () = validate_absolute_path_list_field normalized "cwds" in
  let* () =
    validate_enum_list_field normalized "marketplaceKinds"
      plugin_list_marketplace_kind_variants
  in
  Ok normalized

let plugin_list_params_to_json = plugin_list_params_of_json

let plugin_installed_params_specs =
  [ W.opt "cwds"; W.opt "installSuggestionPluginNames" ]

let plugin_installed_params_of_json json =
  let* normalized =
    W.normalize_specs plugin_installed_params_specs json
  in
  let* () =
    validate_all
      [ validate_absolute_path_list_field normalized "cwds";
        validate_string_list_field normalized
          "installSuggestionPluginNames" ]
  in
  Ok normalized

let plugin_installed_params_to_json = plugin_installed_params_of_json

let plugin_read_params_specs =
  [ W.opt "marketplacePath"; W.opt "remoteMarketplaceName";
    W.req "pluginName" ]

let plugin_read_params_of_json json =
  let* normalized = W.normalize_specs plugin_read_params_specs json in
  let* () =
    validate_all
      [ W.validate_absolute_path_field normalized "marketplacePath";
        validate_string_field normalized "remoteMarketplaceName";
        validate_req_string_field normalized "pluginName" ]
  in
  Ok normalized

let plugin_read_params_to_json = plugin_read_params_of_json

let plugin_install_params_specs =
  [ W.opt "marketplacePath"; W.opt "remoteMarketplaceName";
    W.opt "installAttemptId"; W.req "pluginName" ]

let plugin_install_params_of_json json =
  let* normalized =
    W.normalize_specs plugin_install_params_specs json
  in
  let* () =
    validate_all
      [ W.validate_absolute_path_field normalized "marketplacePath";
        validate_string_field normalized "remoteMarketplaceName";
        validate_string_field normalized "installAttemptId";
        validate_req_string_field normalized "pluginName" ]
  in
  Ok normalized

let plugin_install_params_to_json = plugin_install_params_of_json

let plugin_uninstall_params_specs = [ W.req "pluginId" ]

let plugin_uninstall_params_of_json json =
  let* normalized =
    W.normalize_specs plugin_uninstall_params_specs json
  in
  let* () = validate_req_string_field normalized "pluginId" in
  Ok normalized

let plugin_uninstall_params_to_json = plugin_uninstall_params_of_json

let plugin_skill_read_params_specs =
  [ W.req "remoteMarketplaceName"; W.req "remotePluginId";
    W.req "skillName" ]

let plugin_skill_read_params_of_json json =
  let* normalized =
    W.normalize_specs plugin_skill_read_params_specs json
  in
  let* () =
    validate_all
      (List.map (validate_req_string_field normalized)
         [ "remoteMarketplaceName"; "remotePluginId"; "skillName" ])
  in
  Ok normalized

let plugin_skill_read_params_to_json = plugin_skill_read_params_of_json

let plugin_share_save_params_specs =
  [ W.req "pluginPath"; W.opt "remotePluginId";
    W.opt "discoverability"; W.opt "shareTargets" ]

let plugin_share_save_params_of_json json =
  let* normalized =
    W.normalize_specs plugin_share_save_params_specs json
  in
  let* () =
    validate_all
      [ W.validate_absolute_path_field normalized "pluginPath";
        validate_string_field normalized "remotePluginId";
        W.validate_enum_field normalized "discoverability"
          plugin_share_discoverability_variants ]
  in
  map_array_field normalized "shareTargets" plugin_share_target_of_json

let plugin_share_save_params_to_json = plugin_share_save_params_of_json

let plugin_share_save_response_specs =
  [ W.req "remotePluginId"; W.req "shareUrl";
    W.opt "canPublishToWorkspace" ]

let plugin_share_save_response_of_json json =
  let* normalized =
    W.normalize_specs plugin_share_save_response_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "remotePluginId";
        validate_req_string_field normalized "shareUrl";
        validate_opt_bool_field normalized "canPublishToWorkspace" ]
  in
  Ok normalized

let plugin_share_save_response_to_json =
  plugin_share_save_response_of_json

let plugin_share_update_targets_params_specs =
  [ W.req "remotePluginId"; W.req "discoverability";
    W.req "shareTargets" ]

let plugin_share_update_targets_params_of_json json =
  let* normalized =
    W.normalize_specs plugin_share_update_targets_params_specs json
  in
  let* () =
    validate_all
      [ validate_req_string_field normalized "remotePluginId";
        W.validate_enum_field normalized "discoverability"
          plugin_share_discoverability_variants ]
  in
  map_array_field normalized "shareTargets" plugin_share_target_of_json

let plugin_share_update_targets_params_to_json =
  plugin_share_update_targets_params_of_json

let plugin_share_update_targets_response_specs =
  [ W.req "principals"; W.req "discoverability" ]

let plugin_share_update_targets_response_of_json json =
  let* normalized =
    W.normalize_specs plugin_share_update_targets_response_specs json
  in
  let* () =
    W.validate_enum_field normalized "discoverability"
      plugin_share_discoverability_variants
  in
  map_array_field normalized "principals" plugin_share_principal_of_json

let plugin_share_update_targets_response_to_json =
  plugin_share_update_targets_response_of_json

let plugin_share_list_params_of_json json =
  W.normalize_specs [] json

let plugin_share_list_params_to_json = plugin_share_list_params_of_json

let plugin_share_checkout_params_specs = [ W.req "remotePluginId" ]

let plugin_share_checkout_params_of_json json =
  let* normalized =
    W.normalize_specs plugin_share_checkout_params_specs json
  in
  let* () = validate_req_string_field normalized "remotePluginId" in
  Ok normalized

let plugin_share_checkout_params_to_json =
  plugin_share_checkout_params_of_json

let plugin_share_checkout_response_specs =
  [ W.req "remotePluginId"; W.req "pluginId"; W.req "pluginName";
    W.req "pluginPath"; W.req "marketplaceName";
    W.req "marketplacePath"; W.opt "remoteVersion" ]

let plugin_share_checkout_response_of_json json =
  let* normalized =
    W.normalize_specs plugin_share_checkout_response_specs json
  in
  let* () =
    validate_all
      ([ W.validate_absolute_path_field normalized "pluginPath";
         W.validate_absolute_path_field normalized "marketplacePath";
         validate_string_field normalized "remoteVersion" ]
      @ List.map (validate_req_string_field normalized)
          [ "remotePluginId"; "pluginId"; "pluginName";
            "marketplaceName" ])
  in
  Ok normalized

let plugin_share_checkout_response_to_json =
  plugin_share_checkout_response_of_json

let plugin_share_delete_params_specs = [ W.req "remotePluginId" ]

let plugin_share_delete_params_of_json json =
  let* normalized =
    W.normalize_specs plugin_share_delete_params_specs json
  in
  let* () = validate_req_string_field normalized "remotePluginId" in
  Ok normalized

let plugin_share_delete_params_to_json =
  plugin_share_delete_params_of_json

let plugin_share_list_item_specs =
  [ W.req "plugin"; W.opt "localPluginPath" ]

let plugin_share_list_item_of_json json =
  let* normalized =
    W.normalize_specs plugin_share_list_item_specs json
  in
  let* () = W.validate_absolute_path_field normalized "localPluginPath" in
  map_object_field normalized "plugin" plugin_summary_of_json

let plugin_share_list_response_specs = [ W.req "data" ]

let plugin_share_list_response_of_json json =
  let* normalized =
    W.normalize_specs plugin_share_list_response_specs json
  in
  map_array_field normalized "data" plugin_share_list_item_of_json

let plugin_share_list_response_to_json =
  plugin_share_list_response_of_json

(* ---- CodexErrorInfo (protocol/v2/shared.rs) ---- *)

let codex_error_info_unit_variants =
  [ "contextWindowExceeded"; "sessionBudgetExceeded";
    "usageLimitExceeded"; "apiKeySpendLimitExceeded";
    "projectSpendLimitExceeded"; "organizationSpendLimitExceeded";
    "gatewaySpendLimitExceeded"; "rateLimitExceeded";
    "flexUnavailable"; "serverOverloaded"; "modelNotFound";
    "policyCapacityUnavailable"; "inferenceHookDenied"; "cyberPolicy";
    "bioPolicy"; "misalignmentPolicyViolation"; "tooManyDenials";
    "internalServerError"; "unauthorized"; "badRequest";
    "threadRollbackFailed"; "sandboxError" ]

let codex_error_info_http_variants =
  [ "httpConnectionFailed"; "responseStreamConnectionFailed";
    "responseStreamDisconnected"; "responseTooManyFailedAttempts" ]

let non_steerable_turn_kind_variants = [ "review"; "compact" ]

let valid_http_status_code = function
  | J.Null -> true
  | J.Number text -> (
      match int_of_string_opt text with
      | Some code -> 0 <= code && code <= 65535
      | None -> false)
  | _ -> false

(* Untagged enum with the Other catchall last: a known
   structured variant with a malformed payload, an unknown
   string and an unknown object all read as Other, which
   serializes back as "other". Only string/object shapes
   reach the catchall; anything else is rejected. *)
let codex_error_info_of_json = function
  | J.String value ->
      if List.mem value codex_error_info_unit_variants then
        Ok (J.String value)
      else Ok (J.String "other")
  | J.Object [ (key, payload) ]
    when List.mem key codex_error_info_http_variants -> (
      match payload with
      | J.Object fields -> (
          match List.assoc_opt "httpStatusCode" fields with
          | Some code when valid_http_status_code code ->
              Ok
                (J.Object
                   [ (key, J.Object [ ("httpStatusCode", code) ]) ])
          | _ -> Ok (J.String "other"))
      | _ -> Ok (J.String "other"))
  | J.Object [ ("activeTurnNotSteerable", payload) ] -> (
      match J.opt_string payload "turnKind" with
      | Some kind when List.mem kind non_steerable_turn_kind_variants ->
          Ok
            (J.Object
               [ ( "activeTurnNotSteerable",
                   J.Object [ ("turnKind", J.String kind) ] ) ])
      | _ -> Ok (J.String "other"))
  | J.Object _ -> Ok (J.String "other")
  | _ -> Error "expected an error string or object"

let codex_error_info_to_json = codex_error_info_of_json

(* Core CodexErrorInfo (snake_case wire) -> v2 camelCase;
   InvalidPrompt has no v2 variant and reads as Other. *)
let core_codex_error_info_unit_map =
  [ ("context_window_exceeded", "contextWindowExceeded");
    ("session_budget_exceeded", "sessionBudgetExceeded");
    ("usage_limit_exceeded", "usageLimitExceeded");
    ("api_key_spend_limit_exceeded", "apiKeySpendLimitExceeded");
    ("project_spend_limit_exceeded", "projectSpendLimitExceeded");
    ( "organization_spend_limit_exceeded",
      "organizationSpendLimitExceeded" );
    ("gateway_spend_limit_exceeded", "gatewaySpendLimitExceeded");
    ("rate_limit_exceeded", "rateLimitExceeded");
    ("flex_unavailable", "flexUnavailable");
    ("server_overloaded", "serverOverloaded");
    ("model_not_found", "modelNotFound");
    ("policy_capacity_unavailable", "policyCapacityUnavailable");
    ("inference_hook_denied", "inferenceHookDenied");
    ("cyber_policy", "cyberPolicy"); ("bio_policy", "bioPolicy");
    ("misalignment_policy_violation", "misalignmentPolicyViolation");
    ("too_many_denials", "tooManyDenials");
    ("internal_server_error", "internalServerError");
    ("unauthorized", "unauthorized"); ("bad_request", "badRequest");
    ("invalid_prompt", "other");
    ("thread_rollback_failed", "threadRollbackFailed");
    ("sandbox_error", "sandboxError"); ("other", "other") ]

let core_codex_error_info_http_map =
  [ ("http_connection_failed", "httpConnectionFailed");
    ( "response_stream_connection_failed",
      "responseStreamConnectionFailed" );
    ("response_stream_disconnected", "responseStreamDisconnected");
    ( "response_too_many_failed_attempts",
      "responseTooManyFailedAttempts" ) ]

let codex_error_info_of_core = function
  | J.String value -> (
      match List.assoc_opt value core_codex_error_info_unit_map with
      | Some mapped -> Ok (J.String mapped)
      | None -> Error ("unknown variant `" ^ value ^ "`"))
  | J.Object [ (key, payload) ] -> (
      match List.assoc_opt key core_codex_error_info_http_map with
      | Some mapped -> (
          match J.find "http_status_code" payload with
          | Some code when valid_http_status_code code ->
              Ok
                (J.Object
                   [ (mapped, J.Object [ ("httpStatusCode", code) ]) ])
          | _ -> Error "missing field `http_status_code`")
      | None -> (
          match (key, J.opt_string payload "turn_kind") with
          | "active_turn_not_steerable", Some kind
            when List.mem kind non_steerable_turn_kind_variants ->
              Ok
                (J.Object
                   [ ( "activeTurnNotSteerable",
                       J.Object [ ("turnKind", J.String kind) ] ) ])
          | _ -> Error ("unknown variant `" ^ key ^ "`")))
  | _ -> Error "invalid type, expected a string or object"

(* ---- dynamic tool native result / params / response ---- *)

let dynamic_tool_call_output_content_item_of_json json =
  let content_item field =
    let* normalized =
      W.normalize_specs [ W.req "type"; W.req field ] json
    in
    let* () = validate_req_string_field normalized field in
    Ok normalized
  in
  match J.opt_string json "type" with
  | Some "inputText" -> content_item "text"
  | Some "inputImage" -> content_item "imageUrl"
  | Some "inputAudio" -> content_item "audioUrl"
  | Some other -> Error ("unknown variant `" ^ other ^ "`")
  | None -> Error "missing field `type`"

let dynamic_tool_call_output_content_item_to_json =
  dynamic_tool_call_output_content_item_of_json

let dynamic_tool_call_response_specs =
  [ W.req "contentItems"; W.req "success" ]

let dynamic_tool_call_response_of_json json =
  let* normalized =
    W.normalize_specs dynamic_tool_call_response_specs json
  in
  match J.find "success" normalized with
  | Some (J.Bool _) ->
      map_array_field normalized "contentItems"
        dynamic_tool_call_output_content_item_of_json
  | _ -> Error "invalid type for success, expected a boolean"

let dynamic_tool_call_response_to_json =
  dynamic_tool_call_response_of_json

(* Required field sets of the untagged result union's
   JsonSchema anyOf variants, in declaration order. *)
let dynamic_tool_call_result_schema_required_field_sets =
  [ [ "contentItems"; "success" ]; [ "structuredContent"; "success" ];
    [ "errorMessage"; "success" ] ]

(* Custom Deserialize: client extensions are ignored, but
   each result field counts by presence (unwrap_or_skip),
   exactly one must be present, and an error message
   requires success: false. *)
let dynamic_tool_call_result_of_json json =
  let* () =
    check_no_duplicates json
      [ "success"; "contentItems"; "structuredContent"; "errorMessage" ]
  in
  match J.find "success" json with
  | Some (J.Bool success) ->
      let present name =
        match J.find name json with Some value -> Some value | None -> None
      in
      let content_items = present "contentItems" in
      let structured = present "structuredContent" in
      let error_message = present "errorMessage" in
      let count =
        List.length
          (List.filter Option.is_some
             [ content_items; structured; error_message ])
      in
      if count <> 1 then
        Error
          "expected exactly one of contentItems, structuredContent or \
           errorMessage"
      else
        (match (content_items, structured, error_message) with
         | Some items, None, None ->
             dynamic_tool_call_response_of_json
               (J.Object
                  [ ("contentItems", items);
                    ("success", J.Bool success) ])
         | None, Some value, None ->
             Ok
               (J.Object
                  [ ("structuredContent", value);
                    ("success", J.Bool success) ])
         | None, None, Some (J.String message) ->
             if success then
               Error "a dynamic tool error requires success: false"
             else
               Ok
                 (J.Object
                    [ ("errorMessage", J.String message);
                      ("success", J.Bool false) ])
         | None, None, Some _ ->
             Error "invalid type for errorMessage, expected a string"
         | _ ->
             Error
               "expected exactly one of contentItems, \
                structuredContent or errorMessage")
  | Some _ -> Error "invalid type for success, expected a boolean"
  | None -> Error "missing field `success`"

let dynamic_tool_call_result_to_json = dynamic_tool_call_result_of_json

let dynamic_tool_result_format_variants = [ "structuredContent" ]

let dynamic_tool_call_params_specs =
  [ W.opt_skip "supportedResultFormat"; W.req "threadId";
    W.req "turnId"; W.req "callId"; W.opt "namespace"; W.req "tool";
    json_value_req "arguments" ]

let dynamic_tool_call_params_of_json json =
  let* normalized =
    W.normalize_specs dynamic_tool_call_params_specs json
  in
  let* () =
    validate_all
      ([ W.validate_enum_field normalized "supportedResultFormat"
           dynamic_tool_result_format_variants;
         validate_string_field normalized "namespace" ]
      @ List.map (validate_req_string_field normalized)
          [ "threadId"; "turnId"; "callId"; "tool" ])
  in
  Ok normalized

let dynamic_tool_call_params_to_json = dynamic_tool_call_params_of_json

let dynamic_tool_call_params_with_supported_result_format params format =
  match format with
  | None -> remove_field params "supportedResultFormat"
  | Some value -> set_field params "supportedResultFormat" (J.String value)
