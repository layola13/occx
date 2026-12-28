(* Completeness deepening round 12 (2026-12-24, tools
   line): semantic 1:1 bodies for the private fn layer,
   core/tools/handlers (97 occurrences).  Host effects
   (sessions, channels, registries, caches) are callbacks;
   decision sequence, literals and error wording are
   upstream-verbatim (codex 52baeae). *)
module Json = Codex_json
let bodied_occurrences = 97
let opt_map f = function None -> None | Some v -> Some (f v)

(* handlers/apply_patch.rs *)
let finish_update_on_complete ~finish ~take_pending ~set_last_sent =
  match finish () with
  | Error err -> Error ("failed to parse apply_patch: " ^ err)
  | Ok () ->
      let event = take_pending () in
      if event <> None then set_last_sent ();
      Ok event
type patch_hunk =
  | Add_file of string * string
  | Delete_file of string
  | Update_file of string * string * string option
let hunk_source_path = function
  | Add_file (path, _) | Delete_file path | Update_file (path, _, _) ->
      path
let convert_apply_patch_hunks_to_protocol hunks =
  List.map
    (fun hunk ->
      let change =
        match hunk with
        | Add_file (_, contents) -> `Add contents
        | Delete_file _ -> `Delete ""
        | Update_file (_, unified_diff, move_path) ->
            `Update (unified_diff, move_path)
      in
      (hunk_source_path hunk, change))
    hunks
let file_paths_for_action changes =
  List.concat_map
    (fun (path, move_path) ->
      path :: (match move_path with Some dest -> [ dest ] | None -> []))
    changes
(* write_permissions_for_paths: already-writable targets
   skipped before parent derivation; parent fallback via
   host abs path only on Platform route; sorted, deduped;
   empty -> None; normalize per route, failure -> None. *)
let write_permissions_for_paths ~can_write ~parent ~abs_parent
    ~is_platform ~normalize_platform ~normalize_executor paths =
  let rec collect acc = function
    | [] -> Ok (List.rev acc)
    | path :: rest -> (
        match can_write path with
        | Error err -> Error err
        | Ok true -> collect acc rest
        | Ok false ->
            let parent =
              match parent path with
              | Some parent -> parent
              | None -> (
                  match (if is_platform then abs_parent path else None) with
                  | Some parent -> parent
                  | None -> path)
            in
            (match can_write parent with
             | Error err -> Error err
             | Ok true -> collect acc rest
             | Ok false -> collect (parent :: acc) rest))
  in
  match collect [] paths with
  | Error err -> Error err
  | Ok write_paths ->
      let sorted = List.sort_uniq String.compare write_paths in
      if sorted = [] then Ok None
      else if is_platform then Ok (normalize_platform sorted)
      else Ok (normalize_executor sorted)
let apply_patch_payload_command = function
  | `Custom input -> Some input
  | _ -> None
(* prepare_verified_patch: remote -> ExecutorManaged,
   else Platform(windows level); matching preparation and
   permission check errors are RespondToModel with the
   verbatim prefixes; granted permissions applied with
   UseDefault before approval requirement + conversion. *)
let prepare_verified_patch ~is_remote ~prepare_matching
    ~write_permissions ~apply_granted ~approval_requirement ~convert =
  let route = if is_remote then `Executor_managed else `Platform in
  match prepare_matching route with
  | Error err -> Error ("failed to prepare patch permissions: " ^ err)
  | Ok matching -> (
      match write_permissions matching with
      | Error err -> Error ("failed to check patch permissions: " ^ err)
      | Ok additional -> (
          let effective = apply_granted additional in
          match approval_requirement matching with
          | Error err -> Error err
          | Ok requirement -> (
              match convert () with
              | Error err -> Error err
              | Ok changes -> Ok (route, requirement, effective, changes))))

(* handlers/dynamic.rs *)
let native_text result =
  match result with
  | Json.Object fields -> (
      match List.assoc_opt "content" fields with
      | Some (Json.Array (Json.Object first :: _)) -> (
          match List.assoc_opt "text" first with
          | Some (Json.String text) -> text
          | _ -> "")
      | _ -> "")
  | _ -> ""
let native_result ~structured_content ~text ~success =
  let fields =
    [ ("content",
       Json.Array
         [ Json.Object
             [ ("type", Json.String "text"); ("text", Json.String text) ] ]);
      ("isError", Json.Bool (not success)) ]
  in
  let fields =
    match structured_content with
    | Some value -> fields @ [ ("structuredContent", value) ]
    | None -> fields
  in
  (Json.Object fields, [ text ])
module Dynamic_output = struct
  let into_code_mode_result ~code_mode_result = function
    | `Content_items output -> code_mode_result output
    | `Structured_content value -> `Mcp_call_tool_result value
end
(* request_dynamic_tool: cancelled or no active turn ->
   None before emitting; overwriting a pending call warns;
   cancelled/closed response completes Failed with the
   verbatim error and empty content items. *)
let request_dynamic_tool ~is_cancelled ~insert_pending ~warn_overwrite
    ~emit_started ~await_response ~from_response ~emit_completed =
  if is_cancelled () then None
  else
    match insert_pending () with
    | `Cancelled | `No_active_turn -> None
    | `Inserted previous ->
        if previous then warn_overwrite ();
        emit_started ();
        let output, status, error =
          match await_response () with
          | Some response ->
              let success, output = from_response response in
              (Some output, (if success then "Completed" else "Failed"), None)
          | None ->
              ( None, "Failed",
                Some
                  "dynamic tool call was cancelled before receiving a response" )
        in
        emit_completed status error;
        output
(* handlers/environment_info.rs *)
let selected_environment ~is_function ~parse ~get =
  if not is_function then
    Error "environment_info requires function arguments"
  else
    match parse () with
    | Error err -> Error err
    | Ok environment_id -> (
        match get environment_id with
        | Some selection -> Ok (environment_id, selection)
        | None -> Error ("NotSelected:" ^ environment_id))
(* handlers/extension_tools.rs *)
let emit_legacy_events ~send_raw ~turn_id events =
  List.iter (fun msg -> send_raw turn_id msg) events
(* to_extension_call: deferred history, metadata only
   when ASCII-JSON encoding succeeds. *)
let to_extension_call ~history ~metadata ~ascii_json ~build =
  let codex_turn_metadata =
    match metadata with
    | None -> None
    | Some metadata -> ascii_json metadata
  in
  build history codex_turn_metadata

let get_context_remaining_output_schema () =
  Json.Object
    [ ("type", Json.String "object");
      ("properties",
       Json.Object
         [ ("tokens_left",
            Json.Object
              [ ("anyOf",
                 Json.Array
                   [ Json.Object [ ("type", Json.String "integer") ];
                     Json.Object [ ("type", Json.String "null") ] ]);
                ("description",
                 Json.String
                   "Remaining tokens in the current context window, or null when unavailable.") ]) ]);
      ("required", Json.Array [ Json.String "tokens_left" ]);
      ("additionalProperties", Json.Bool false) ]
(* nth char index, byte-truncate there; fewer chars keeps
   the whole string. *)
let truncate_to_char_boundary value max_chars =
  let rec go index remaining =
    if remaining = 0 then Some index
    else if index >= String.length value then None
    else
      let width =
        let byte = Char.code value.[index] in
        if byte < 0x80 then 1
        else if byte < 0xe0 then 2
        else if byte < 0xf0 then 3
        else 4
      in
      go (index + width) (remaining - 1)
  in
  match go 0 max_chars with
  | Some index -> String.sub value 0 index
  | None -> value
(* handlers/mcp.rs *)
module Mcp_handler = struct
  let immutable_spec spec = Some spec
  (* Per-format cache; schemas stripped on build; a
     different schema_options than cached yields None. *)
  let cached_code_mode_definitions ~cache ~collect ~schema_options
      ~format =
    let cached_options, definitions =
      match !cache with
      | Some entry -> entry
      | None ->
          let definitions =
            List.map
              (fun definition -> (definition, None, None))
              (collect schema_options format)
          in
          let entry = (schema_options, definitions) in
          cache := Some entry;
          entry
    in
    if cached_options = schema_options then Some definitions else None
  let mcp_tool_info info = Some info
  (* on_tool_result_accepted: always record accepted
     result; node-repl evidence only for code-mode cells
     or Direct+Multimodal, backed connector, success, and
     not (Disabled without image capture).  Encrypted
     items dropped; text kept only non-direct non-blank;
     images need data+mimeType image/*, retained-byte cap
     with data: prefix accounting, cache warmed only for
     accepted details; direct empty -> nothing; structured
     content prepended as text when no text/encrypted. *)
  let on_tool_result_accepted ~record_accepted ~source ~evidence_mode
      ~image_capture_enabled ~is_backed ~success ~capture =
    record_accepted ();
    let cell_id =
      match source with
      | `Code_mode cell_id -> Some (Some cell_id)
      | `Direct when evidence_mode = `Multimodal -> Some None
      | `Direct | `Direct_plaintext -> None
    in
    match cell_id with
    | None -> ()
    | Some cell_id ->
        if
          (not is_backed) || not success
          || (evidence_mode = `Disabled && not image_capture_enabled)
        then ()
        else capture cell_id
end
(* handlers/mcp_resource.rs *)
let resource_environments ~parse ~resolve ~server_environment_id
    operation =
  match parse operation with
  | Error err -> Error err
  | Ok (None, _) -> Ok (None, None)
  | Ok (Some server, environment_id) -> (
      match resolve server environment_id with
      | Error err -> Error err
      | Ok key -> (
          match server_environment_id key with
          | Some owner -> Ok (Some server, Some owner)
          | None ->
              Error (Printf.sprintf "unknown MCP server '%s'" server)))
module Resource_with_server = struct
  let from_server ~make server resources exposure =
    List.map (fun resource -> make server resource exposure) resources
  let from_all_servers ~make by_server exposure =
    let entries =
      List.sort (fun (a, _) (b, _) -> String.compare a b) by_server
    in
    List.concat_map
      (fun (server, resources) ->
        from_server ~make server resources exposure)
      entries
end
module Deferred_resource_server = struct
  let from_key ~environment_id ~name key =
    match environment_id key with
    | Some environment_id -> `Scoped (name key, environment_id)
    | None -> `Unscoped (name key)
end
module List_resources_output = struct
  let from_single_server ~make ~name ~environment_id server resources
      next_cursor exposure =
    ( Resource_with_server.from_server ~make server resources exposure,
      Some (name server), environment_id server, next_cursor, [] )
  let from_all_servers ~make ~deferred_of_key by_server deferred_servers
      exposure =
    ( Resource_with_server.from_all_servers ~make by_server exposure,
      None, None, None,
      List.map (fun key -> deferred_of_key key exposure) deferred_servers )
end
module List_resource_templates_output = struct
  let from_single_server ~make ~name ~environment_id server templates
      next_cursor exposure =
    ( Resource_with_server.from_server ~make server templates exposure,
      Some (name server), environment_id server, next_cursor, [] )
  let from_all_servers ~make ~deferred_of_key by_server deferred_servers
      exposure =
    ( Resource_with_server.from_all_servers ~make by_server exposure,
      None, None, None,
      List.map (fun key -> deferred_of_key key exposure) deferred_servers )
end
let call_tool_result_from_content content success =
  ( [ Json.Object
        [ ("type", Json.String "text"); ("text", Json.String content) ] ],
    None, opt_map not success, None )
module Resource_tool_output = struct
  let into_code_mode_result full _payload = Json.String full
end
let serialize_function_output ~serialize ~truncate payload =
  match serialize payload with
  | Error err ->
      Error ("failed to serialize MCP resource response: " ^ err)
  | Ok content -> Ok (content, truncate content, Some true)
let parse_args ~deserialize = function
  | Some value -> (
      match deserialize value with
      | Ok parsed -> Ok parsed
      | Error err -> Error ("failed to parse function arguments: " ^ err))
  | None -> Error "failed to parse function arguments: expected value"
let parse_args_with_default ~deserialize ~default = function
  | Some value -> parse_args ~deserialize (Some value)
  | None -> Ok default
(* handlers/mod.rs *)
let resolve_sandbox_permissions ~sandbox_permissions ~justification
    ~default =
  if justification <> None && sandbox_permissions = None then
    Error
      "`justification` requires an explicit `sandbox_permissions`; use `sandbox_permissions: \"require_escalated\"` for unsandboxed execution, or omit `justification`."
  else
    Ok
      (match sandbox_permissions with
       | Some permissions -> permissions
       | None -> default)
let rewrite_function_arguments ~parse ~tool_name ~rewrite arguments =
  match parse arguments with
  | Error err -> Error err
  | Ok (Json.Object fields) -> Ok (Json.to_string (Json.Object (rewrite fields)))
  | Ok _ -> Error (tool_name ^ " arguments must be an object")
let rewrite_function_string_argument ~parse ~tool_name ~field_name
    ~value arguments =
  rewrite_function_arguments ~parse ~tool_name
    ~rewrite:(fun fields ->
      (field_name, Json.String value)
      :: List.filter (fun (name, _) -> name <> field_name) fields)
    arguments
let parse_arguments_with_base_path ~with_guard ~parse arguments =
  with_guard (fun () -> parse arguments)
(* handlers/multi_agents.rs *)
let delegated_media_source ~is_all ~registration_count
    ~selected_executor =
  if is_all && registration_count > 1 then
    Error "Local attachments require exactly one selected environment."
  else selected_executor ()
let multi_agent_tool_search_info ~from_spec ~source_name
    ~source_description search_text spec =
  from_spec search_text spec (Some (source_name, Some source_description))
module Agent_result = struct
  let serialization_error ~tool_name err =
    Json.String
      (Printf.sprintf "failed to serialize %s result: %s" tool_name err)
  let json_text ~tool_name result =
    Json.to_string result
    |> fun text ->
    if text = "" then
      Json.to_string (serialization_error ~tool_name "serialization")
    else text
end

(* handlers/multi_agents_spec.rs schemas: object with
   required list, additionalProperties false throughout. *)
let schema_object properties required =
  Json.Object
    [ ("type", Json.String "object");
      ("properties", Json.Object properties);
      ("required",
       Json.Array (List.map (fun name -> Json.String name) required));
      ("additionalProperties", Json.Bool false) ]
let schema_string description =
  Json.Object
    [ ("type", Json.String "string");
      ("description", Json.String description) ]
let schema_string_or_null description =
  Json.Object
    [ ("type", Json.Array [ Json.String "string"; Json.String "null" ]);
      ("description", Json.String description) ]
let agent_status_output_schema () =
  Json.Object
    [ ("oneOf",
       Json.Array
         [ Json.Object
             [ ("type", Json.String "string");
               ("enum",
                Json.Array
                  (List.map
                     (fun s -> Json.String s)
                     [ "pending_init"; "running"; "interrupted";
                       "shutdown"; "not_found" ])) ];
           schema_object
             [ ("completed",
                Json.Object
                  [ ("type",
                     Json.Array
                       [ Json.String "string"; Json.String "null" ]) ]) ]
             [ "completed" ];
           schema_object
             [ ("errored",
                Json.Object [ ("type", Json.String "string") ]) ]
             [ "errored" ] ]) ]
let spawn_agent_output_schema_v1 () =
  schema_object
    [ ("agent_id",
       schema_string "Thread identifier for the spawned agent.");
      ("nickname",
       schema_string_or_null
         "User-facing nickname for the spawned agent when available.") ]
    [ "agent_id"; "nickname" ]
let spawn_agent_output_schema_v2 hide_agent_metadata =
  if hide_agent_metadata then
    schema_object
      [ ("task_name",
         schema_string "Canonical task name for the spawned agent.") ]
      [ "task_name" ]
  else
    schema_object
      [ ("task_name",
         schema_string "Canonical task name for the spawned agent.");
        ("nickname",
         schema_string_or_null
           "User-facing nickname for the spawned agent when available.") ]
      [ "task_name"; "nickname" ]
let send_input_output_schema () =
  schema_object
    [ ("submission_id",
       schema_string "Identifier for the queued input submission.") ]
    [ "submission_id" ]
let list_agents_output_schema () =
  schema_object
    [ ("agents",
       Json.Object
         [ ("type", Json.String "array");
           ("items",
            schema_object
              [ ("agent_name",
                 schema_string
                   "Canonical task name for the agent when available, otherwise the agent id.");
                ("agent_status",
                 Json.Object
                   [ ("description",
                      Json.String "Last known status of the agent.");
                     ("allOf",
                      Json.Array [ agent_status_output_schema () ]) ]) ]
              [ "agent_name"; "agent_status" ]);
           ("description",
            Json.String
              "Live agents visible in the current root thread tree.") ]) ]
    [ "agents" ]
let resume_agent_output_schema () =
  schema_object [ ("status", agent_status_output_schema ()) ] [ "status" ]
let wait_output_schema_v1 () =
  schema_object
    [ ("status",
       Json.Object
         [ ("type", Json.String "object");
           ("description",
            Json.String "Final statuses keyed by agent id.");
           ("additionalProperties", agent_status_output_schema ()) ]);
      ("timed_out",
       Json.Object
         [ ("type", Json.String "boolean");
           ("description",
            Json.String
              "Whether the wait call returned due to timeout before any agent reached a final status.") ]) ]
    [ "status"; "timed_out" ]
let wait_output_schema_v2 () =
  schema_object
    [ ("message",
       schema_string
         "Brief wait summary without the agent's final content, including any timeout adjustment.");
      ("timed_out",
       Json.Object
         [ ("type", Json.String "boolean");
           ("description",
            Json.String
              "Whether the wait call returned because no mailbox update arrived before the timeout.") ]) ]
    [ "message"; "timed_out" ]
let agent_previous_status_output_schema previous_status_description =
  schema_object
    [ ("previous_status",
       Json.Object
         [ ("description", Json.String previous_status_description);
           ("allOf", Json.Array [ agent_status_output_schema () ]) ]) ]
    [ "previous_status" ]
(* JsonSchema (typed) properties as (name, kind, desc). *)
let create_collab_input_items_schema () =
  ( `Array,
    [ ("type", "string",
       "Input item type: text, image, local_image, audio, local_audio, skill, or mention.");
      ("text", "string", "Text content when type is text.");
      ("image_url", "string", "Image URL when type is image.");
      ("audio_url", "string", "Audio data URL when type is audio.");
      ("path", "string",
       "Path when type is local_image/local_audio/skill, or structured mention target such as app://<connector-id> or plugin://<plugin-name>@<marketplace-name> when type is mention.");
      ("name", "string", "Display name when type is skill or mention.") ],
    None, false,
    "Structured input items. Use this to pass explicit mentions (for example app:// connector paths)." )
let spawn_service_tier_schema () =
  ( "string",
    "Service tier override for this agent. Use `default` or a tier supported by its model. Omit unless explicitly requested." )
let spawn_agent_common_properties_v1 ~type_override_description
    ~model_override_description agent_type_description =
  [ ("message", "string",
     "Initial plain-text task for the new agent. Use either message or items.");
    ("items", "array", "create_collab_input_items_schema");
    ("agent_type", "string",
     type_override_description ^ "\n" ^ agent_type_description);
    ("fork_context", "boolean",
     "True forks the current thread history into the new agent; false or omitted starts with only the initial prompt.");
    ("model", "string", model_override_description);
    ("reasoning_effort", "string",
     "Reasoning effort override for the new agent. Omit to inherit the parent effort.") ]
let spawn_agent_common_properties_v2 ~model_override_description
    agent_type_description =
  [ ("message", "string_encrypted",
     "Initial plain-text task for the new agent.");
    ("agent_type", "string",
     "Agent type override for the new agent. Omit unless explicitly asked. The selected role applies regardless of how much parent history is inherited.\n"
     ^ agent_type_description);
    ("fork_turns", "string",
     "Parent history to inherit. Defaults to `all`; use `none` to start without parent history. Only `all` and `none` are supported.");
    ("model", "string", model_override_description);
    ("reasoning_effort", "string",
     "Reasoning effort override for the new agent. Omit to inherit the parent effort.") ]
let hide_spawn_agent_metadata_options properties =
  List.filter
    (fun (name, _, _) ->
      not (List.mem name [ "agent_type"; "model"; "reasoning_effort" ]))
    properties
let wait_agent_tool_parameters_v1 ~default_timeout_ms ~min_timeout_ms
    ~max_timeout_ms =
  ( [ ("targets", "array_string",
       "Agent ids to wait on. Pass multiple ids to wait for whichever finishes first.");
      ("timeout_ms", "number",
       Printf.sprintf
         "Timeout in milliseconds. Defaults to %d, min %d, max %d. Prefer longer waits (minutes) to avoid busy polling."
         default_timeout_ms min_timeout_ms max_timeout_ms) ],
    Some [ "targets" ], false )
let wait_agent_tool_parameters_v2 ~default_timeout_ms ~min_timeout_ms
    ~max_timeout_ms =
  ( [ ("timeout_ms", "number",
       Printf.sprintf
         "Timeout in milliseconds. Defaults to %d, min %d, max %d."
         default_timeout_ms min_timeout_ms max_timeout_ms) ],
    None, false )
(* spawn_agent_tool_description templates verbatim;
   usage hint short-circuits the long guidance. *)
let spawn_agent_tool_description ~available_models_description
    ~model_catalog_in_context ~model_catalog_guidance
    ~inherited_model_guidance ~return_value_description
    ~usage_hint_text =
  let model_catalog_guidance = Option.value model_catalog_guidance ~default:"" in
  let inherited_model_guidance = Option.value inherited_model_guidance ~default:"" in
  let tool_description =
    if model_catalog_in_context then "\n        Spawn a sub-agent for a well-scoped task. " ^ return_value_description ^ " " ^ inherited_model_guidance ^ "\n" ^ model_catalog_guidance
    else "\n        " ^ (Option.value available_models_description ~default:"") ^ "\n        Spawn a sub-agent for a well-scoped task. " ^ return_value_description ^ " " ^ inherited_model_guidance in
  match usage_hint_text with
  | Some usage_hint_text -> "\n        " ^ tool_description ^ "\n" ^ usage_hint_text
  | None ->
      let agent_role_usage_hint =
        if model_catalog_in_context then ""
        else if available_models_description <> None then
          "\nAgent-role guidance below only helps choose which agent to use after spawning is already authorized; it never authorizes spawning by itself."
        else "\n" in
      "\n        " ^ tool_description ^ "\nThis spawn_agent tool provides you access to sub-agents that inherit your current model by default. Do not set the `model` field unless the user explicitly asks for a different model. You should follow the rules and guidelines below to use this tool.\n\nDo not spawn sub-agents unless the user or applicable AGENTS.md/skill instructions explicitly ask for sub-agents, delegation, or parallel agent work.\nRequests for depth, thoroughness, research, investigation, or detailed codebase analysis do not count as permission to spawn." ^ agent_role_usage_hint ^ "\n\n### When to delegate vs. do the subtask yourself\n- First, quickly analyze the overall user task and form a succinct high-level plan. Identify which tasks are immediate blockers on the critical path, and which tasks are sidecar tasks that are needed but can run in parallel without blocking the next local step. As part of that plan, explicitly decide what immediate task you should do locally right now. Do this planning step before delegating to agents so you do not hand off the immediate blocking task to a submodel and then waste time waiting on it.\n- Use a subagent when a subtask is easy enough for it to handle and can run in parallel with your local work. Prefer delegating concrete, bounded sidecar tasks that materially advance the main task without blocking your immediate next local step.\n- Do not delegate urgent blocking work when your immediate next step depends on that result. If the very next action is blocked on that task, the main rollout should usually do it locally to keep the critical path moving.\n- Keep work local when the subtask is too difficult to delegate well and when it is tightly coupled, urgent, or likely to block your immediate next step.\n\n### Designing delegated subtasks\n- Subtasks must be concrete, well-defined, and self-contained.\n- Delegated subtasks must materially advance the main task.\n- Do not duplicate work between the main rollout and delegated subtasks.\n- Avoid issuing multiple delegate calls on the same unresolved thread unless the new delegated task is genuinely different and necessary.\n- Narrow the delegated ask to the concrete output you need next.\n- For coding tasks, prefer delegating concrete code-change worker subtasks over read-only explorer analysis when the subagent can make a bounded patch in a clear write scope.\n- When delegating coding work, instruct the submodel to edit files directly in its forked workspace and list the file paths it changed in the final answer.\n- For code-edit subtasks, decompose work so each delegated task has a disjoint write set.\n\n### After you delegate\n- Call wait_agent very sparingly. Only call wait_agent when you need the result immediately for the next critical-path step and you are blocked until it returns.\n- Do not redo delegated subagent tasks yourself; focus on integrating results or tackling non-overlapping work.\n- While the subagent is running in the background, do meaningful non-overlapping work immediately.\n- Do not repeatedly wait by reflex.\n- When a delegated coding task returns, quickly review the uploaded changes, then integrate or refine them.\n\n### Parallel delegation patterns\n- Run multiple independent information-seeking subtasks in parallel when you have distinct questions that can be answered independently.\n- Split implementation into disjoint codebase slices and spawn multiple agents for them in parallel when the write scopes do not overlap.\n- Delegate verification only when it can run in parallel with ongoing implementation and is likely to catch a concrete risk before final integration.\n- The key is to find opportunities to spawn multiple independent subtasks in parallel within the same round, while ensuring each subtask is well-defined, self-contained, and materially advances the main task."
let spawn_agent_tool_description_v2 ~available_models_description
    ~model_catalog_in_context ~model_catalog_guidance
    ~inherited_model_guidance ~usage_hint_text ~description =
  let model_catalog_guidance = Option.value model_catalog_guidance ~default:"" in
  let inherited_model_guidance = Option.value inherited_model_guidance ~default:"" in
  let catalog_prefix, catalog_suffix =
    if model_catalog_in_context then ("", "\n" ^ model_catalog_guidance)
    else ("        " ^ Option.value available_models_description ~default:"" ^ "\n", "") in
  let tool_description =
    match description with
    | Some description -> "\n" ^ catalog_prefix ^ "        " ^ description ^ "\n" ^ inherited_model_guidance ^ catalog_suffix
    | None -> "\n" ^ catalog_prefix ^ "        Spawns an agent to work on the specified task. If your current task is `/root/task1` and you spawn_agent with task_name \"task_3\" the agent will have canonical task name `/root/task1/task_3`.\nYou are then able to refer to this agent as `task_3` or `/root/task1/task_3` interchangeably. However an agent `/root/task2/task_3` would only be able to communicate with this agent via its canonical name `/root/task1/task_3`.\nThe spawned agent will have the same tools as you and the ability to spawn its own subagents.\n" ^ inherited_model_guidance ^ catalog_suffix ^ "\nIt will be able to send you and other running agents messages, and its final answer will be provided to you when it finishes.\nThe new agent's canonical task name will be provided to it along with the message.\n\nNote that passing `fork_turns=\"none\"` will not pass any surrounding context to the spawned subagent, which may cause the agent to lack the context it needs to complete its task, whereas `fork_turns=\"all\"` will provide the subagent with all surrounding context." in
  match usage_hint_text with
  | Some usage_hint_text -> "\n        " ^ tool_description ^ "\n" ^ usage_hint_text
  | None -> tool_description

let parse_update_plan_arguments ~deserialize arguments =
  match deserialize arguments with
  | Ok args -> Ok args
  | Error err -> Error ("failed to parse function arguments: " ^ err)
(* handlers/request_plugin_install.rs *)
let recommended_plugins_no_longer_available () =
  "The recommended plugins for this turn are no longer available."
let recommended_plugin_metadata_retryable () =
  "The selected recommended plugin could not be verified right now. Retry request_plugin_install with the same plugin_id."
let request_plugin_install_response_requests_persistent_disable
    ~action_is_decline ~meta ~persist_key ~persist_always_value =
  if not action_is_decline then false
  else
    match meta with
    | Some (Json.Object fields) ->
        List.assoc_opt persist_key fields
        = Some (Json.String persist_always_value)
    | _ -> false
let disabled_install_request = function
  | `Connector id -> `Connector_disabled id
  | `Plugin id -> `Plugin_disabled id
let persist_disabled_install_request ~apply_edits tool =
  apply_edits [ disabled_install_request tool ]
let maybe_persist_disabled_install_request ~requests_disable ~persist
    ~warn ~reload =
  if not requests_disable then ()
  else
    match persist () with
    | Error err -> warn err
    | Ok () -> reload ()
let verified_connector_install_completed tool_id accessible =
  List.exists (fun (id, is_accessible) -> id = tool_id && is_accessible)
    accessible
let all_requested_connectors_picked_up expected accessible =
  List.for_all
    (fun id -> verified_connector_install_completed id accessible)
    expected
let verified_plugin_install_completed tool_id marketplaces =
  List.exists
    (fun plugins ->
      List.exists (fun (id, installed) -> id = tool_id && installed)
        plugins)
    marketplaces
let refresh_remote_installed_plugins_cache_after_install ~build_and_cache
    ~remote_global_marketplace_name ~warn ~tool_id =
  match build_and_cache [ remote_global_marketplace_name ] None with
  | Ok () -> ()
  | Error err ->
      warn
        (Printf.sprintf
           "failed to refresh remote installed plugins cache after plugin install request for %s: %s"
           tool_id err)
(* Empty expected -> Some []; already picked up -> no
   refresh; hard refresh error -> warn + None. *)
let refresh_missing_requested_connectors ~accessible_now ~hard_refresh
    ~refresh_cache ~warn ~tool_id expected =
  if expected = [] then Some []
  else
    let accessible = accessible_now () in
    if all_requested_connectors_picked_up expected accessible then
      Some accessible
    else
      match hard_refresh () with
      | Ok accessible -> refresh_cache (); Some accessible
      | Error err ->
          warn
            (Printf.sprintf
               "failed to refresh codex apps tools cache after plugin install request for %s: %s"
               tool_id err);
          None
(* verify: connector via refresh+accessible; remote
   plugin invalidates recommendations for install+current
   auth (account may switch), joins cache refresh with
   connector refresh; local plugin reloads config, checks
   installed, still refreshes connectors (ignored). *)
let verify_request_plugin_install_completed ~tool ~refresh_connectors
    ~invalidate_recommendations ~refresh_cache ~reload_config
    ~verified_plugin =
  match tool with
  | `Connector id -> (
      match refresh_connectors [ id ] with
      | Some accessible -> verified_connector_install_completed id accessible
      | None -> false)
  | `Remote_plugin (id, connector_ids) ->
      invalidate_recommendations ();
      refresh_cache id;
      (match refresh_connectors connector_ids with
       | Some accessible ->
           all_requested_connectors_picked_up connector_ids accessible
       | None -> false)
  | `Local_plugin (id, connector_ids) ->
      reload_config ();
      let completed = verified_plugin id in
      ignore (refresh_connectors connector_ids);
      completed
let message_user_spec ~namespace tool =
  (namespace, "Ask the user questions.", [ `Function tool ])

(* handlers/unified_exec.rs *)
let resolve_cwd ~workdir ~cwd ~join =
  match workdir with
  | Some workdir when workdir <> "" -> join cwd workdir
  | _ -> Ok cwd
let default_tty () = false
let post_unified_exec_tool_use_payload ~is_function ~tool_input
    ~tool_use_id ~tool_response ~committed_tool ~call_id ~tool_cwd =
  if not is_function then None
  else
    match (tool_input, tool_response) with
    | Some tool_input, Some tool_response ->
        Some
          ( tool_cwd,
            (match committed_tool with
             | Some "apply_patch" -> `Apply_patch_hook
             | Some name -> `Named_hook name
             | None -> `Bash_hook),
            tool_use_id,
            opt_map (fun _ -> call_id) committed_tool,
            tool_input, tool_response )
    | _ -> None
let view_image_output_schema unified_image_budget =
  let properties =
    [ ("image_url",
       schema_string "Data URL for the loaded image.") ]
  in
  if unified_image_budget then schema_object properties [ "image_url" ]
  else
    schema_object
      (properties
       @ [ ("detail",
            Json.Object
              [ ("type", Json.String "string");
                ("enum",
                 Json.Array [ Json.String "high"; Json.String "original" ]);
                ("description",
                 Json.String
                   "Image detail hint returned by view_image. Returns `high` for default resized behavior or `original` when original resolution is preserved.") ]) ])
      [ "image_url"; "detail" ]
let environment_failure ~take_reason environment_id error =
  Printf.sprintf "Environment `%s` failed to start: %s" environment_id
    (take_reason error)
(* multi_agents close/resume/spawn v1: depth limit
   message verbatim; started/completed collab items;
   telemetry only on success. *)
let handle_close_agent ~receiver_known ~owner ~session_id
    ~emit_started ~close_unloaded ~previous_status ~close
    ~record_stop ~emit_completed =
  let close_unloaded_flag = owner = None && receiver_known in
  if owner <> Some session_id && not close_unloaded_flag then
    Error `Thread_not_found
  else begin
    emit_started ();
    let previous, result =
      if close_unloaded_flag then ("NotFound", close_unloaded ())
      else (previous_status (), close ())
    in
    let status =
      match result with
      | Ok status -> record_stop status; status
      | Error _ -> previous
    in
    emit_completed status;
    match result with Ok _ -> Ok status | Error err -> Error err
  end
let handle_resume_agent ~parse_id ~id ~exceeds_depth ~ensure_in_session
    ~emit_started ~resume ~status_on_error ~emit_completed ~counter =
  match parse_id id with
  | Error err ->
      Error (Printf.sprintf "invalid agent id %s: %s" id err)
  | Ok receiver ->
      if exceeds_depth then
        Error "Agent depth limit reached. Solve the task yourself."
      else
        (match ensure_in_session receiver with
         | Error err -> Error err
         | Ok () ->
             emit_started receiver;
             let status, error =
               match resume receiver with
               | Ok status -> (status, None)
               | Error err -> (status_on_error receiver, Some err)
             in
             emit_completed receiver status;
             (match error with
              | Some err -> Error err
              | None -> counter "codex.multi_agent.resume" 1 []; Ok status))
module Spawn_v1 = struct
  let handle_spawn_agent ~role_name ~exceeds_depth ~resolve_items
      ~prepare ~emit_started ~spawn ~record_failure ~emit_completed
      ~counter ~default_role_name =
    if exceeds_depth then
      Error "Agent depth limit reached. Solve the task yourself."
    else
      match resolve_items () with
      | Error err -> Error err
      | Ok items -> (
          match prepare role_name items with
          | Error err -> Error err
          | Ok prepared ->
              emit_started ();
              let result =
                match spawn prepared with
                | Ok spawned -> Ok spawned
                | Error err -> record_failure err; Error err
              in
              emit_completed result;
              (match result with
               | Error err -> Error err
               | Ok spawned ->
                   counter "codex.multi_agent.spawn" 1
                     [ ("role",
                        match role_name with
                        | Some role -> role
                        | None -> default_role_name);
                       ("version", "v1") ];
                   Ok spawned))
end
let wait_receiver_agents statuses receiver_agents =
  if statuses = [] then []
  else
    let known =
      List.filter
        (fun (thread_id, _, _) -> List.mem_assoc thread_id statuses)
        receiver_agents
    in
    let seen = List.map (fun (thread_id, _, _) -> thread_id) receiver_agents in
    let extras =
      statuses
      |> List.filter (fun (thread_id, _) -> not (List.mem thread_id seen))
      |> List.map (fun (thread_id, _) -> (thread_id, None, None))
      |> List.sort (fun (a, _, _) (b, _, _) -> String.compare a b)
    in
    known @ extras
let wait_for_final_status ~next ~is_final thread_id =
  let rec go () =
    match next () with
    | None -> Ok (Some (thread_id, "NotFound"))
    | Some (Error err) -> Error err
    | Some (Ok status) ->
        if is_final status then Ok (Some (thread_id, status)) else go ()
  in
  go ()
(* multi_agents_v2 *)
let handle_interrupt_agent ~action ~is_self ~worker_self_stop
    ~ensure_stoppable ~request_stop ~interrupt ~agent_path
    ~record_stop ~emit_activity =
  let accepted status =
    record_stop action status;
    match action with
    | `Interrupt -> `Previous_status status
    | `Stop -> `Empty_text
  in
  if action = `Stop && is_self && worker_self_stop then
    match ensure_stoppable () with
    | Error err -> Error err
    | Ok () -> request_stop (); Ok (accepted (Some "Running"))
  else
    match interrupt () with
    | Error err -> Error err
    | Ok status -> (
        match agent_path with
        | None -> Error "target agent is missing an agent_path"
        | Some path ->
            let output = accepted status in
            emit_activity path;
            Ok output)
module Spawn_v2 = struct
  let handle_spawn_agent ~environment_ids ~expose_environment_ids
      ~fork_mode ~message ~role_name ~spawn ~record_failure
      ~emit_activity ~counter ~default_role_name
      ~hide_agent_metadata =
    if environment_ids <> None && not expose_environment_ids then
      Error "environment_ids is disabled"
    else
      match (fork_mode (), message ()) with
      | Error err, _ | _, Error err -> Error err
      | Ok fork_mode, Ok message -> (
          match spawn fork_mode message with
          | Error (`Preparation message) -> Error message
          | Error (`Backend err) -> record_failure err; Error err
          | Ok (task_name, nickname, spawned) ->
              emit_activity spawned;
              counter "codex.multi_agent.spawn" 1
                [ ("role",
                   match role_name with
                   | Some role -> role
                   | None -> default_role_name);
                  ("version", "v2") ];
              Ok
                ( (if hide_agent_metadata then `Hidden_metadata task_name
                   else `With_nickname (task_name, nickname)),
                  spawned ))
end
let deserialize_environment_ids values = Some values
module Wait_result = struct
  let from_outcome outcome requested_timeout_ms timeout_ms =
    let message =
      match outcome with
      | `Mailbox_activity -> "Wait completed."
      | `Steered -> "Wait interrupted by new input."
      | `Timed_out -> "Wait timed out."
    in
    let message =
      match requested_timeout_ms with
      | Some requested when requested < timeout_ms ->
          Printf.sprintf
            "%s\n\nRequested timeout of %dms was clamped to the minimum of %dms."
            message requested timeout_ms
      | _ -> message
    in
    (message, outcome = `Timed_out)
end

(* handlers/unified_exec/exec_command.rs *)
module Exec_command_handler = struct
  let committed_tool_name () = Some "apply_patch"
  let post_tool_use_id ~hook_use_id _call_id = hook_use_id
  let post_tool_use_cwd ~output_cwd = output_cwd
  let post_tool_use_input ~output_input payload = output_input payload
  (* OneShot lifetime rewrites spec; allow_tty false
     removes the tty parameter property. *)
  let spec_for ~create ~one_shot ~lifetime ~allow_tty ~remove_tty
      context =
    let spec = create context in
    let spec =
      match lifetime with
      | `Interactive -> spec
      | `One_shot -> one_shot spec
    in
    if allow_tty then spec else remove_tty spec
  let code_mode_spec ~spec_for = Some (spec_for `Code_mode)
  (* Remote cwd never replaces host hook cwd. *)
  let pre_tool_use_cwd ~is_function ~parse ~selected ~resolve
      ~is_remote =
    if not is_function then Ok None
    else
      match parse () with
      | Error err -> Error err
      | Ok args -> (
          match selected () with
          | Error err -> Error err
          | Ok environment -> (
              match resolve args environment with
              | Error err -> Error err
              | Ok cwd ->
                  Ok (if is_remote environment then None else Some cwd)))
end
let shell_snapshot_mode_tag ~v2_enabled ~v1_enabled =
  ( "shell_snapshot_mode",
    if v2_enabled then "v2" else if v1_enabled then "v1" else "disabled" )
let emit_unified_exec_tty_metric ~counter ~metric tty =
  counter metric 1 [ ("tty", if tty then "true" else "false") ]
module Write_stdin_handler = struct
  let code_mode_spec ~create = Some (create `Code_mode)
end
