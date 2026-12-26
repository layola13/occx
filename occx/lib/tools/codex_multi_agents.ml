(* Multi-agent (collaboration) tool specs.
   Upstream: core/src/tools/handlers/multi_agents_spec.rs
   (spawn_agent v1/v2, send_input, send_message, followup_task,
   resume_agent, wait_agent v1/v2, list_agents, close_agent,
   stop_agent/interrupt_agent), multi_agents_common.rs (wait
   timeout bounds), multi_agent_tool.rs (v2 namespace).
   ococ reuse: lib/tool_task.ml is opencode's task tool (different
   name/semantics — lion criterion: rewrite the surface); no
   engine reuse. Handler execution (handlers/multi_agents{,_v2}/)
   needs the agent/session line; specs, arg types,
   spawn_agent_models_description and multi_agents_common
   error/input logic are transcribed here. *)

module Json = Codex_json
module Spec = Codex_tool_spec

let multi_agent_v1_namespace = "multi_agent_v1"
let multi_agent_v1_namespace_description =
  "Tools for spawning and managing sub-agents."

let multi_agent_v2_namespace = "collaboration"
let multi_agent_v2_namespace_description =
  "Tools for spawning and managing sub-agents."

let spawn_agent_inherited_model_guidance =
  "Spawned agents inherit your current model by default. Omit `model` to \
   use that preferred default; set `model` only when an explicit override \
   is needed."

let spawn_agent_inherited_model_guidance_v2 =
  "Spawned agents inherit your current model by default. Do not set the \
   `model` field unless the user explicitly asks for a different model."

let spawn_agent_model_catalog_guidance =
  "Pick model overrides from the latest <model_catalog> listing."

let spawn_agent_type_override_description_v1 =
  "Agent type override for the new agent. Omit to inherit the parent agent \
   type with a full-history fork; otherwise, `default` is used."

let spawn_agent_model_override_description =
  "Model override for the new agent. Omit unless an explicit override is \
   needed."

let max_reasoning_effort_chars_in_spawn_agent_description = 64

(* multi_agents_common.rs / config/mod.rs wait bounds *)
let default_wait_timeout_ms = 30_000
let min_wait_timeout_ms = 10_000
let hard_min_wait_timeout_ms = 0

type wait_agent_timeout_options = {
  default_timeout_ms : int;
  min_timeout_ms : int;
  max_timeout_ms : int;
}

let default_wait_agent_timeout_options =
  {
    default_timeout_ms = default_wait_timeout_ms;
    min_timeout_ms = min_wait_timeout_ms;
    (* HARD_MAX = DEFAULT_MULTI_AGENT_V2_MAX_WAIT_TIMEOUT_MS
       = 3600 * 1000 (core/src/config/mod.rs) *)
    max_timeout_ms = 3600 * 1000;
  }

let clamp_wait_timeout options timeout_ms =
  max options.min_timeout_ms (min options.max_timeout_ms timeout_ms)

(* ---- spawn_agent_models_description (multi_agents_spec.rs) ---- *)

let max_spawn_agent_model_overrides = 16

type multi_agent_version = Disabled | V1 | V2 | V3

let multi_agent_version_uses_v2_runtime = function
  | V2 | V3 -> true
  | Disabled | V1 -> false

let multi_agent_version_as_str = function
  | Disabled -> "disabled"
  | V1 -> "v1"
  | V2 -> "v2"
  | V3 -> "v3"

(* ModelPreset view (protocol openai_models): fields the
   description builder reads. *)
type model_preset = {
  model : string;
  description : string;
  show_in_picker : bool;
  default_reasoning_effort : string;
  supported_reasoning_efforts : string list;
  service_tiers : string list;
  multi_agent_version : multi_agent_version option;
}

(* model_supports_multi_agent_backend (agent/child_config.rs) *)
let model_supports_multi_agent_backend model version =
  (not (multi_agent_version_uses_v2_runtime version))
  || model.multi_agent_version <> Some Disabled

let truncate_chars s max_chars =
  (* char_indices().nth(max) byte index, UTF-8 aware *)
  let len = String.length s in
  let rec go i count =
    if i >= len then s
    else if count = max_chars then String.sub s 0 i
    else
      let b = Char.code s.[i] in
      let width =
        if b < 0x80 then 1
        else if b >= 0xF0 then 4
        else if b >= 0xE0 then 3
        else if b >= 0xC0 then 2
        else 1
      in
      go (min len (i + width)) (count + 1)
  in
  go 0 0

let spawn_agent_models_description models version =
  let visible =
    models
    |> List.filter (fun model -> model.show_in_picker)
    |> List.filter (fun model ->
           model_supports_multi_agent_backend model version)
    |> List.filteri (fun i _ -> i < max_spawn_agent_model_overrides)
  in
  if visible = [] then
    "No picker-visible model overrides are currently loaded."
  else
    let descriptions =
      List.map
        (fun model ->
          let efforts =
            model.supported_reasoning_efforts
            |> List.map (fun effort ->
                   let effort =
                     truncate_chars effort
                       max_reasoning_effort_chars_in_spawn_agent_description
                   in
                   if effort = model.default_reasoning_effort then
                     effort ^ " (default)"
                   else effort)
            |> String.concat ", "
          in
          let efforts_suffix =
            if efforts = "" then ""
            else Printf.sprintf " Reasoning efforts: %s." efforts
          in
          let tiers = String.concat ", " model.service_tiers in
          let tiers_suffix =
            if tiers = "" then ""
            else Printf.sprintf " Service tiers: %s." tiers
          in
          Printf.sprintf "- `%s`: %s%s%s" model.model model.description
            efforts_suffix tiers_suffix)
        visible
    in
    "Available model overrides (optional; inherited parent model is \
     preferred):\n"
    ^ String.concat "\n" descriptions

type spawn_agent_tool_options = {
  available_models : model_preset list;
  agent_type_description : string;
  expose_agent_type : bool;
  hide_agent_type_model_reasoning : bool;
  expose_spawn_agent_model_overrides : bool;
  expose_service_tier : bool;
  expose_environment_ids : bool;
  multi_agent_version : multi_agent_version;
  model_catalog_in_context : bool;
  hide_model_catalog_in_context : bool;
  usage_hint_text : string option;
}

let default_spawn_agent_tool_options =
  {
    available_models = [];
    agent_type_description = "";
    expose_agent_type = true;
    hide_agent_type_model_reasoning = false;
    expose_spawn_agent_model_overrides = false;
    expose_service_tier = false;
    expose_environment_ids = false;
    multi_agent_version = Disabled;
    model_catalog_in_context = false;
    hide_model_catalog_in_context = false;
    usage_hint_text = None;
  }

let tool_with_output name description properties required output_schema :
    Spec.responses_api_tool =
  {
    Spec.name;
    description;
    strict = false;
    defer_loading = None;
    parameters =
      Spec.schema_object properties required
        (Some (Spec.Additional_bool false));
    output_schema;
  }

let tool name description properties required =
  tool_with_output name description properties required None

let v1_spec tool =
  Spec.Namespace
    {
      Spec.name = multi_agent_v1_namespace;
      description = multi_agent_v1_namespace_description;
      tools = [ Spec.Namespace_function tool ];
    }

(* v2 specs are plain functions upstream; spec_plan wraps them
   in the "collaboration" namespace (multi_agent_tool.rs). *)
let v2_spec tool = Spec.Function tool

let remove_property name props =
  List.filter (fun (key, _) -> key <> name) props

let collab_input_items_schema =
  Spec.schema_array
    (Spec.schema_object
       [
         ( "type",
           Spec.schema_string
             (Some
                "Input item type: text, image, local_image, audio, \
                 local_audio, skill, or mention.") );
         ( "text",
           Spec.schema_string (Some "Text content when type is text.") );
         ( "image_url",
           Spec.schema_string (Some "Image URL when type is image.") );
         ( "audio_url",
           Spec.schema_string (Some "Audio data URL when type is audio.") );
         ( "path",
           Spec.schema_string
             (Some
                "Path when type is local_image/local_audio/skill, or \
                 structured mention target such as app://<connector-id> \
                 or plugin://<plugin-name>@<marketplace-name> when type \
                 is mention.") );
         ( "name",
           Spec.schema_string
             (Some "Display name when type is skill or mention.") );
       ]
       None
       (Some (Spec.Additional_bool false)))
    (Some
       "Structured input items. Use this to pass explicit mentions (for \
        example app:// connector paths).")

let spawn_service_tier_schema =
  Spec.schema_string
    (Some
       "Service tier override for this agent. Use `default` or a tier \
        supported by its model. Omit unless explicitly requested.")

let reasoning_effort_schema =
  Spec.schema_string
    (Some
       "Reasoning effort override for the new agent. Omit to inherit the \
        parent effort.")

let spawn_common_properties_v1 agent_type_description =
  [
    ( "message",
      Spec.schema_string
        (Some
           "Initial plain-text task for the new agent. Use either message \
            or items.") );
    ("items", collab_input_items_schema);
    ( "agent_type",
      Spec.schema_string
        (Some
           (spawn_agent_type_override_description_v1 ^ "\n"
           ^ agent_type_description)) );
    ( "fork_context",
      Spec.schema_boolean
        (Some
           "True forks the current thread history into the new agent; \
            false or omitted starts with only the initial prompt.") );
    ( "model",
      Spec.schema_string (Some spawn_agent_model_override_description) );
    ("reasoning_effort", reasoning_effort_schema);
  ]

let spawn_common_properties_v2 agent_type_description =
  [
    ( "message",
      Spec.with_encrypted
        (Spec.schema_string
           (Some "Initial plain-text task for the new agent.")) );
    ( "agent_type",
      Spec.schema_string
        (Some
           ("Agent type override for the new agent. Omit unless explicitly \
             asked. The selected role applies regardless of how much \
             parent history is inherited.\n"
           ^ agent_type_description)) );
    ( "fork_turns",
      Spec.schema_string
        (Some
           "Parent history to inherit. Defaults to `all`; use `none` to \
            start without parent history. Only `all` and `none` are \
            supported.") );
    ( "model",
      Spec.schema_string (Some spawn_agent_model_override_description) );
    ("reasoning_effort", reasoning_effort_schema);
  ]

let hide_spawn_agent_metadata_options props =
  props |> remove_property "agent_type" |> remove_property "model"
  |> remove_property "reasoning_effort"

(* ---- output schemas (serde_json::Value, multi_agents_spec.rs) ---- *)

let json_string value = Json.String value
let json_strings values = Json.Array (List.map json_string values)

let agent_status_output_schema =
  Json.Object
    [
      ( "oneOf",
        Json.Array
          [
            Json.Object
              [
                ("type", json_string "string");
                ( "enum",
                  json_strings
                    [
                      "pending_init";
                      "running";
                      "interrupted";
                      "shutdown";
                      "not_found";
                    ] );
              ];
            Json.Object
              [
                ("type", json_string "object");
                ( "properties",
                  Json.Object
                    [
                      ( "completed",
                        Json.Object
                          [
                            ( "type",
                              json_strings [ "string"; "null" ] );
                          ] );
                    ] );
                ("required", json_strings [ "completed" ]);
                ("additionalProperties", Json.Bool false);
              ];
            Json.Object
              [
                ("type", json_string "object");
                ( "properties",
                  Json.Object
                    [
                      ( "errored",
                        Json.Object [ ("type", json_string "string") ] );
                    ] );
                ("required", json_strings [ "errored" ]);
                ("additionalProperties", Json.Bool false);
              ];
          ] );
    ]

let output_object properties required =
  Json.Object
    [
      ("type", json_string "object");
      ("properties", Json.Object properties);
      ("required", json_strings required);
      ("additionalProperties", Json.Bool false);
    ]

let typed_description ty description =
  Json.Object
    [ ("type", ty); ("description", json_string description) ]

let spawn_agent_output_schema_v1 =
  output_object
    [
      ( "agent_id",
        typed_description (json_string "string")
          "Thread identifier for the spawned agent." );
      ( "nickname",
        typed_description
          (json_strings [ "string"; "null" ])
          "User-facing nickname for the spawned agent when available." );
    ]
    [ "agent_id"; "nickname" ]

let spawn_agent_output_schema_v2 hide_agent_metadata =
  if hide_agent_metadata then
    output_object
      [
        ( "task_name",
          typed_description (json_string "string")
            "Canonical task name for the spawned agent." );
      ]
      [ "task_name" ]
  else
    output_object
      [
        ( "task_name",
          typed_description (json_string "string")
            "Canonical task name for the spawned agent." );
        ( "nickname",
          typed_description
            (json_strings [ "string"; "null" ])
            "User-facing nickname for the spawned agent when available." );
      ]
      [ "task_name"; "nickname" ]

let send_input_output_schema =
  output_object
    [
      ( "submission_id",
        typed_description (json_string "string")
          "Identifier for the queued input submission." );
    ]
    [ "submission_id" ]

let list_agents_output_schema =
  output_object
    [
      ( "agents",
        Json.Object
          [
            ("type", json_string "array");
            ( "items",
              output_object
                [
                  ( "agent_name",
                    typed_description (json_string "string")
                      "Canonical task name for the agent when available, \
                       otherwise the agent id." );
                  ( "agent_status",
                    Json.Object
                      [
                        ( "description",
                          json_string "Last known status of the agent." );
                        ( "allOf",
                          Json.Array [ agent_status_output_schema ] );
                      ] );
                ]
                [ "agent_name"; "agent_status" ] );
            ( "description",
              json_string
                "Live agents visible in the current root thread tree." );
          ] );
    ]
    [ "agents" ]

let resume_agent_output_schema =
  output_object [ ("status", agent_status_output_schema) ] [ "status" ]

let wait_output_schema_v1 =
  output_object
    [
      ( "status",
        Json.Object
          [
            ("type", json_string "object");
            ( "description",
              json_string "Final statuses keyed by agent id." );
            ("additionalProperties", agent_status_output_schema);
          ] );
      ( "timed_out",
        typed_description (json_string "boolean")
          "Whether the wait call returned due to timeout before any \
           agent reached a final status." );
    ]
    [ "status"; "timed_out" ]

let wait_output_schema_v2 =
  output_object
    [
      ( "message",
        typed_description (json_string "string")
          "Brief wait summary without the agent's final content, \
           including any timeout adjustment." );
      ( "timed_out",
        typed_description (json_string "boolean")
          "Whether the wait call returned because no mailbox update \
           arrived before the timeout." );
    ]
    [ "message"; "timed_out" ]

let agent_previous_status_output_schema previous_status_description =
  output_object
    [
      ( "previous_status",
        Json.Object
          [
            ("description", json_string previous_status_description);
            ("allOf", Json.Array [ agent_status_output_schema ]);
          ] );
    ]
    [ "previous_status" ]

(* ---- spawn descriptions ---- *)

let spawn_agent_tool_description ~available_models_description
    ~model_catalog_in_context ~model_catalog_guidance
    ~inherited_model_guidance ~return_value_description ~usage_hint_text =
  let model_catalog_guidance = Option.value model_catalog_guidance ~default:"" in
  let inherited_model_guidance =
    Option.value inherited_model_guidance ~default:""
  in
  let tool_description =
    if model_catalog_in_context then
      Printf.sprintf "\n        Spawn a sub-agent for a well-scoped task. %s %s\n%s"
        return_value_description inherited_model_guidance
        model_catalog_guidance
    else
      Printf.sprintf "\n        %s\n        Spawn a sub-agent for a well-scoped task. %s %s"
        (Option.value available_models_description ~default:"")
        return_value_description inherited_model_guidance
  in
  match usage_hint_text with
  | Some usage_hint_text ->
      Printf.sprintf "\n        %s\n%s" tool_description usage_hint_text
  | None ->
      let agent_role_usage_hint =
        if model_catalog_in_context then ""
        else if available_models_description <> None then
          "\nAgent-role guidance below only helps choose which agent to use after spawning is already authorized; it never authorizes spawning by itself."
        else "\n"
      in
      "\n        " ^ tool_description
      ^ {|
This spawn_agent tool provides you access to sub-agents that inherit your current model by default. Do not set the `model` field unless the user explicitly asks for a different model. You should follow the rules and guidelines below to use this tool.

Do not spawn sub-agents unless the user or applicable AGENTS.md/skill instructions explicitly ask for sub-agents, delegation, or parallel agent work.
Requests for depth, thoroughness, research, investigation, or detailed codebase analysis do not count as permission to spawn.|}
      ^ agent_role_usage_hint
      ^ {|

### When to delegate vs. do the subtask yourself
- First, quickly analyze the overall user task and form a succinct high-level plan. Identify which tasks are immediate blockers on the critical path, and which tasks are sidecar tasks that are needed but can run in parallel without blocking the next local step. As part of that plan, explicitly decide what immediate task you should do locally right now. Do this planning step before delegating to agents so you do not hand off the immediate blocking task to a submodel and then waste time waiting on it.
- Use a subagent when a subtask is easy enough for it to handle and can run in parallel with your local work. Prefer delegating concrete, bounded sidecar tasks that materially advance the main task without blocking your immediate next local step.
- Do not delegate urgent blocking work when your immediate next step depends on that result. If the very next action is blocked on that task, the main rollout should usually do it locally to keep the critical path moving.
- Keep work local when the subtask is too difficult to delegate well and when it is tightly coupled, urgent, or likely to block your immediate next step.

### Designing delegated subtasks
- Subtasks must be concrete, well-defined, and self-contained.
- Delegated subtasks must materially advance the main task.
- Do not duplicate work between the main rollout and delegated subtasks.
- Avoid issuing multiple delegate calls on the same unresolved thread unless the new delegated task is genuinely different and necessary.
- Narrow the delegated ask to the concrete output you need next.
- For coding tasks, prefer delegating concrete code-change worker subtasks over read-only explorer analysis when the subagent can make a bounded patch in a clear write scope.
- When delegating coding work, instruct the submodel to edit files directly in its forked workspace and list the file paths it changed in the final answer.
- For code-edit subtasks, decompose work so each delegated task has a disjoint write set.

### After you delegate
- Call wait_agent very sparingly. Only call wait_agent when you need the result immediately for the next critical-path step and you are blocked until it returns.
- Do not redo delegated subagent tasks yourself; focus on integrating results or tackling non-overlapping work.
- While the subagent is running in the background, do meaningful non-overlapping work immediately.
- Do not repeatedly wait by reflex.
- When a delegated coding task returns, quickly review the uploaded changes, then integrate or refine them.

### Parallel delegation patterns
- Run multiple independent information-seeking subtasks in parallel when you have distinct questions that can be answered independently.
- Split implementation into disjoint codebase slices and spawn multiple agents for them in parallel when the write scopes do not overlap.
- Delegate verification only when it can run in parallel with ongoing implementation and is likely to catch a concrete risk before final integration.
- The key is to find opportunities to spawn multiple independent subtasks in parallel within the same round, while ensuring each subtask is well-defined, self-contained, and materially advances the main task.|}

let spawn_agent_tool_description_v2 ~available_models_description
    ~model_catalog_in_context ~model_catalog_guidance
    ~inherited_model_guidance ~usage_hint_text ~description =
  let model_catalog_guidance = Option.value model_catalog_guidance ~default:"" in
  let inherited_model_guidance =
    Option.value inherited_model_guidance ~default:""
  in
  let catalog_prefix, catalog_suffix =
    if model_catalog_in_context then
      ("", "\n" ^ model_catalog_guidance)
    else
      ( Printf.sprintf "        %s\n"
          (Option.value available_models_description ~default:""),
        "" )
  in
  let tool_description =
    match description with
    | Some description ->
        Printf.sprintf "\n%s        %s\n%s%s" catalog_prefix description
          inherited_model_guidance catalog_suffix
    | None ->
        "\n" ^ catalog_prefix
        ^ {|        Spawns an agent to work on the specified task. If your current task is `/root/task1` and you spawn_agent with task_name "task_3" the agent will have canonical task name `/root/task1/task_3`.
You are then able to refer to this agent as `task_3` or `/root/task1/task_3` interchangeably. However an agent `/root/task2/task_3` would only be able to communicate with this agent via its canonical name `/root/task1/task_3`.
The spawned agent will have the same tools as you and the ability to spawn its own subagents.
|}
        ^ inherited_model_guidance ^ catalog_suffix
        ^ {|
It will be able to send you and other running agents messages, and its final answer will be provided to you when it finishes.
The new agent's canonical task name will be provided to it along with the message.

Note that passing `fork_turns="none"` will not pass any surrounding context to the spawned subagent, which may cause the agent to lack the context it needs to complete its task, whereas `fork_turns="all"` will provide the subagent with all surrounding context.|}
  in
  match usage_hint_text with
  | Some usage_hint_text ->
      Printf.sprintf "\n        %s\n%s" tool_description usage_hint_text
  | None -> tool_description

let create_spawn_agent_tool_v1 options =
  let available_models_description =
    if
      (not options.model_catalog_in_context)
      && not options.hide_agent_type_model_reasoning
    then
      Some
        (spawn_agent_models_description options.available_models
           options.multi_agent_version)
    else None
  in
  let inherited_model_guidance =
    if options.hide_agent_type_model_reasoning then None
    else Some spawn_agent_inherited_model_guidance
  in
  let return_value_description =
    "Returns the spawned agent id plus the user-facing nickname when \
     available."
  in
  let props = spawn_common_properties_v1 options.agent_type_description in
  let props =
    if options.expose_agent_type then props
    else remove_property "agent_type" props
  in
  let props =
    if options.hide_agent_type_model_reasoning then
      hide_spawn_agent_metadata_options props
    else if options.expose_service_tier then
      ("service_tier", spawn_service_tier_schema) :: props
    else props
  in
  v1_spec
    (tool_with_output "spawn_agent"
       (spawn_agent_tool_description ~available_models_description
          ~model_catalog_in_context:options.model_catalog_in_context
          ~model_catalog_guidance:
            (if
               (not options.hide_agent_type_model_reasoning)
               && not options.hide_model_catalog_in_context
             then Some spawn_agent_model_catalog_guidance
             else None)
          ~inherited_model_guidance ~return_value_description
          ~usage_hint_text:options.usage_hint_text)
       props None (Some spawn_agent_output_schema_v1))

let create_spawn_agent_tool_v2 options description_override =
  let available_models_description =
    if
      (not options.model_catalog_in_context)
      && options.expose_spawn_agent_model_overrides
    then
      Some
        (spawn_agent_models_description options.available_models
           options.multi_agent_version)
    else None
  in
  let inherited_model_guidance =
    if options.model_catalog_in_context then
      if options.expose_spawn_agent_model_overrides then
        Some spawn_agent_inherited_model_guidance_v2
      else None
    else if
      options.expose_spawn_agent_model_overrides
      && not options.hide_agent_type_model_reasoning
    then Some spawn_agent_inherited_model_guidance
    else None
  in
  let props = spawn_common_properties_v2 options.agent_type_description in
  let props =
    if options.expose_environment_ids then
      ( "environment_ids",
        Spec.schema_array (Spec.schema_string None)
          (Some
             "Limit the child and its descendants to these ready, \
              inheritable environment IDs. Omit to inherit as usual. An \
              empty list grants no execution environments.") )
      :: props
    else props
  in
  let props =
    if options.expose_agent_type then props
    else remove_property "agent_type" props
  in
  let props =
    if not options.expose_spawn_agent_model_overrides then
      props |> remove_property "model" |> remove_property "reasoning_effort"
    else if options.expose_service_tier then
      ("service_tier", spawn_service_tier_schema) :: props
    else props
  in
  let props =
    ( "task_name",
      Spec.schema_string
        (Some
           "Task name for the new agent. Use lowercase letters, digits, \
            and underscores.") )
    :: props
  in
  v2_spec
    (tool_with_output "spawn_agent"
       (spawn_agent_tool_description_v2 ~available_models_description
          ~model_catalog_in_context:options.model_catalog_in_context
          ~model_catalog_guidance:
            (if
               options.expose_spawn_agent_model_overrides
               && not options.hide_model_catalog_in_context
             then Some spawn_agent_model_catalog_guidance
             else None)
          ~inherited_model_guidance ~usage_hint_text:options.usage_hint_text
          ~description:description_override)
       props
       (Some [ "task_name"; "message" ])
       (Some
          (spawn_agent_output_schema_v2
             options.hide_agent_type_model_reasoning)))

let create_send_input_tool_v1 () =
  v1_spec
    (tool_with_output "send_input"
       "Send a message to an existing agent. Use interrupt=true to \
        redirect work immediately. You should reuse the agent by \
        send_input if you believe your assigned task is highly dependent \
        on the context of a previous task."
       [
         ( "target",
           Spec.schema_string
             (Some "Agent id to message (from spawn_agent).") );
         ( "message",
           Spec.schema_string
             (Some
                "Legacy plain-text message to send to the agent. Use \
                 either message or items.") );
         ("items", collab_input_items_schema);
         ( "interrupt",
           Spec.schema_boolean
             (Some
                "True interrupts the current task and handles this \
                 message immediately; false or omitted queues it.") );
       ]
       (Some [ "target" ]) (Some send_input_output_schema))

let create_send_message_tool () =
  v2_spec
    (tool "send_message"
       "Send a message to an existing agent. The message will be \
        delivered promptly. Does not trigger a new turn."
       [
         ( "target",
           Spec.schema_string
             (Some
                "Relative or canonical task name to message (from \
                 spawn_agent).") );
         ( "message",
           Spec.with_encrypted
             (Spec.schema_string
                (Some "Message text to queue on the target agent.")) );
       ]
       (Some [ "target"; "message" ]))

let create_followup_task_tool () =
  v2_spec
    (tool "followup_task"
       "Send a follow-up task to an existing non-root target agent and \
        trigger a turn if it is idle. If the target is already running, \
        deliver the task promptly at message boundaries while sampling, \
        or after the pending tool call completes."
       [
         ( "target",
           Spec.schema_string
             (Some
                "Agent id or canonical task name to send a follow-up task \
                 to (from spawn_agent).") );
         ( "message",
           Spec.with_encrypted
             (Spec.schema_string
                (Some "Message text to send to the target agent.")) );
       ]
       (Some [ "target"; "message" ]))

let create_resume_agent_tool () =
  v1_spec
    (tool_with_output "resume_agent"
       "Resume a previously closed agent by id so it can receive \
        send_input and wait_agent calls."
       [ ("id", Spec.schema_string (Some "Agent id to resume.")) ]
       (Some [ "id" ]) (Some resume_agent_output_schema))

let wait_agent_tool_parameters_v1 options =
  Spec.schema_object
    [
      ( "targets",
        Spec.schema_array (Spec.schema_string None)
          (Some
             "Agent ids to wait on. Pass multiple ids to wait for \
              whichever finishes first.") );
      ( "timeout_ms",
        Spec.schema_number
          (Some
             (Printf.sprintf
                "Timeout in milliseconds. Defaults to %d, min %d, max \
                 %d. Prefer longer waits (minutes) to avoid busy polling."
                options.default_timeout_ms options.min_timeout_ms
                options.max_timeout_ms)) );
    ]
    (Some [ "targets" ])
    (Some (Spec.Additional_bool false))

let wait_agent_tool_parameters_v2 options =
  Spec.schema_object
    [
      ( "timeout_ms",
        Spec.schema_number
          (Some
             (Printf.sprintf
                "Timeout in milliseconds. Defaults to %d, min %d, max %d."
                options.default_timeout_ms options.min_timeout_ms
                options.max_timeout_ms)) );
    ]
    None
    (Some (Spec.Additional_bool false))

let tool_with_parameters name description parameters output_schema :
    Spec.responses_api_tool =
  {
    Spec.name;
    description;
    strict = false;
    defer_loading = None;
    parameters;
    output_schema;
  }

let create_wait_agent_tool_v1 options =
  v1_spec
    (tool_with_parameters "wait_agent"
       "Wait for agents to reach a final status. Completed statuses may \
        include the agent's final message. Returns empty status when \
        timed out. Once the agent reaches a final status, a notification \
        message will be received containing the same completed status."
       (wait_agent_tool_parameters_v1 options)
       (Some wait_output_schema_v1))

let create_wait_agent_tool_v2 options =
  v2_spec
    (tool_with_parameters "wait_agent"
       "Wait for a mailbox update from any live agent, including queued \
        messages and final-status notifications. The wait also ends \
        early when new user input is steered into the active turn. Does \
        not return the content; returns either a summary of which \
        agents have updates (if any), an interruption summary for \
        steered input, or a timeout summary if no activity arrives \
        before the deadline."
       (wait_agent_tool_parameters_v2 options)
       (Some wait_output_schema_v2))

let create_list_agents_tool () =
  v2_spec
    (tool_with_output "list_agents"
       "List live agents in the current root thread tree. Optionally \
        filter by task-path prefix."
       [
         ( "path_prefix",
           Spec.schema_string
             (Some
                "Task-path prefix filter without a trailing slash. Omit \
                 to list all live agents.") );
       ]
       None (Some list_agents_output_schema))

let create_close_agent_tool_v1 () =
  v1_spec
    (tool_with_output "close_agent"
       "Close an agent and any open descendants when they are no longer \
        needed, and return the target agent's previous status before \
        shutdown was requested. Completed agents remain open and count \
        toward the concurrency limit until closed. Don't keep agents \
        open for too long if they are not needed anymore."
       [
         ( "target",
           Spec.schema_string (Some "Agent id to close (from spawn_agent).") );
       ]
       (Some [ "target" ])
       (Some
          (agent_previous_status_output_schema
             "The agent status observed before shutdown was requested.")))

let create_interrupt_agent_tool_v2 () =
  v2_spec
    (tool_with_output "interrupt_agent"
       "Interrupt an agent's current turn, if any, and return its \
        previous status. The agent remains available for messages and \
        follow-up tasks."
       [
         ( "target",
           Spec.schema_string
             (Some
                "Agent id or canonical task name to interrupt (from \
                 spawn_agent).") );
       ]
       (Some [ "target" ])
       (Some
          (agent_previous_status_output_schema
             "The agent status observed before the interrupt request was \
              handled.")))

(* stop_agent is the v1 spelling kept for compatibility
   (create_stop_agent_tool). *)
let create_stop_agent_tool () =
  Spec.Function
    (tool "stop_agent"
       "Stop a worker's current turn and release its slot. A message \
        resumes the worker. If one is already queued, the worker can \
        reclaim the slot immediately. Target your own path to finish \
        after this batch unless new input is waiting or a send failed."
       [
         ( "target",
           Spec.schema_string
             (Some "Relative or canonical task name of the worker to stop.") );
       ]
       (Some [ "target" ]))


let v1_tool_names =
  [
    "spawn_agent"; "send_input"; "resume_agent"; "wait_agent"; "close_agent";
    "stop_agent";
  ]

let v2_tool_names =
  [
    "spawn_agent"; "send_message"; "followup_task"; "wait_agent";
    "list_agents"; "interrupt_agent";
  ]

(* ---- multi_agents_common.rs ---- *)

let collab_unsupported_payload = "collab handler received unsupported payload"

type agent_tool_output = {
  tool_name : string;
  result : Json.t;
  success : bool option;
}

let agent_tool_output tool_name result =
  { tool_name; result; success = Some true }

(* Both wait_agent versions omit the success flag. *)
let wait_agent_output result =
  { tool_name = "wait_agent"; result; success = None }

let agent_tool_output_text output = Json.to_string output.result

let agent_tool_serialization_error tool_name error =
  Printf.sprintf "failed to serialize %s result: %s" tool_name error

type collab_error_kind =
  | Agent_limit_reached
  | Invalid_request of string
  | Thread_not_found of string
  | Unsupported_operation of string
  | Internal_agent_died
  | Other_error of string

let collab_spawn_error = function
  | Unsupported_operation "thread manager dropped" ->
      "collab manager unavailable"
  | Unsupported_operation message -> message
  | Other_error err -> Printf.sprintf "collab spawn failed: %s" err
  | Agent_limit_reached ->
      "collab spawn failed: agent thread limit reached"
  | Invalid_request message ->
      Printf.sprintf "collab spawn failed: %s" message
  | Thread_not_found id ->
      Printf.sprintf "collab spawn failed: agent with id %s not found" id
  | Internal_agent_died -> "collab spawn failed"

let collab_spawn_failure_reason = function
  | Agent_limit_reached -> "limit_reached"
  | Invalid_request _ -> "invalid_request"
  | Thread_not_found _ -> "thread_not_found"
  | Unsupported_operation _ -> "unsupported_operation"
  | Internal_agent_died | Other_error _ -> "internal"

let collab_agent_error agent_id = function
  | Thread_not_found id -> Printf.sprintf "agent with id %s not found" id
  | Internal_agent_died ->
      Printf.sprintf "agent with id %s is closed" agent_id
  | Unsupported_operation _ -> "collab manager unavailable"
  | Other_error err -> Printf.sprintf "collab tool failed: %s" err
  | Agent_limit_reached | Invalid_request _ -> "collab tool failed"

(* V2 keeps request validation distinct from a dropped manager. *)
let collab_v2_agent_error agent_id = function
  | Unsupported_operation message when message <> "thread manager dropped" ->
      message
  | error -> collab_agent_error agent_id error

type collab_input_item = Text_item of string | Structured_item of Json.t

let parse_collab_input message items =
  match (message, items) with
  | Some _, Some _ -> Error "Provide either message or items, but not both"
  | None, None -> Error "Provide one of: message or items"
  | Some message, None ->
      if String.trim message = "" then
        Error "Empty message can't be sent to an agent"
      else Ok [ Text_item message ]
  | None, Some [] -> Error "Items can't be empty"
  | None, Some items -> Ok items
