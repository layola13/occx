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

type spawn_agent_tool_options = {
  agent_type_description : string;
  expose_agent_type : bool;
  hide_agent_type_model_reasoning : bool;
  expose_service_tier : bool;
  expose_environment_ids : bool;
  model_catalog_in_context : bool;
  usage_hint_text : string option;
}

let default_spawn_agent_tool_options =
  {
    agent_type_description = "";
    expose_agent_type = true;
    hide_agent_type_model_reasoning = false;
    expose_service_tier = false;
    expose_environment_ids = false;
    model_catalog_in_context = false;
    usage_hint_text = None;
  }

let tool name description properties required : Spec.responses_api_tool =
  {
    Spec.name;
    description;
    strict = false;
    defer_loading = None;
    parameters =
      Spec.schema_object properties required
        (Some (Spec.Additional_bool false));
    output_schema = None;
  }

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

let collab_input_items_schema =
  Spec.schema_array
    (Spec.schema_object
       [
         ("type", Spec.schema_string None);
         ("text", Spec.schema_string None);
         ("image_url", Spec.schema_string None);
         ("name", Spec.schema_string None);
         ("path", Spec.schema_string None);
       ]
       (Some [ "type" ])
       (Some (Spec.Additional_bool false)))
    (Some "Structured input items. Use either message or items.")

let spawn_common_properties_v1 options =
  let props =
    [
      ( "message",
        Spec.schema_string
          (Some "Initial prompt for the new agent. Required unless items is provided.") );
      ("items", collab_input_items_schema);
      ( "fork_context",
        Spec.schema_boolean
          (Some
             "True forks the current thread history into the new agent; \
              false or omitted starts with only the initial prompt.") );
    ]
  in
  let props =
    if options.expose_agent_type then
      ( "agent_type",
        Spec.schema_string
          (Some
             (spawn_agent_type_override_description_v1 ^ "\n"
             ^ options.agent_type_description)) )
      :: props
    else props
  in
  if options.hide_agent_type_model_reasoning then props
  else
    ( "model",
      Spec.schema_string (Some spawn_agent_model_override_description) )
    :: ("reasoning_effort", Spec.schema_string None)
    :: props

let create_spawn_agent_tool_v1 options =
  let return_value_description =
    "Returns the spawned agent id plus the user-facing nickname when \
     available."
  in
  let description =
    Printf.sprintf "Spawn a sub-agent for a well-scoped task. %s %s"
      return_value_description spawn_agent_inherited_model_guidance
  in
  v1_spec
    (tool "spawn_agent" description (spawn_common_properties_v1 options) None)

let create_spawn_agent_tool_v2 options =
  let props =
    [
      ("task_name", Spec.schema_string (Some "Task name for the new agent."));
      ( "message",
        Spec.schema_string (Some "Initial prompt for the new agent.") );
      ( "agent_type",
        Spec.schema_string
          (Some
             ("Agent type override for the new agent. Omit unless \
               explicitly asked. The selected role applies regardless of \
               how much parent history is inherited.\n"
             ^ options.agent_type_description)) );
      ("fork_turns", Spec.schema_string None);
      ( "model",
        Spec.schema_string (Some spawn_agent_model_override_description) );
      ("reasoning_effort", Spec.schema_string None);
    ]
  in
  let props =
    if options.expose_environment_ids then
      ( "environment_ids",
        Spec.schema_array (Spec.schema_string None) None )
      :: props
    else props
  in
  let description =
    Printf.sprintf "Spawn a sub-agent for a well-scoped task. %s"
      spawn_agent_inherited_model_guidance_v2
  in
  v2_spec
    (tool "spawn_agent" description props (Some [ "task_name"; "message" ]))

let target_message_properties target_description message_description =
  [
    ("target", Spec.schema_string (Some target_description));
    ("message", Spec.schema_string (Some message_description));
  ]

let create_send_input_tool_v1 () =
  let props =
    ("items", collab_input_items_schema)
    :: ( "interrupt",
         Spec.schema_boolean
           (Some "True interrupts the target agent's current turn.") )
    :: target_message_properties "Agent id to message (from spawn_agent)."
         "Message to send to the agent."
  in
  v1_spec
    (tool "send_input"
       "Send a message to an existing agent. Use interrupt=true to redirect \
        work immediately. You should reuse the agent by send_input if you \
        believe your assigned task is highly dependent on the context of a \
        previous task."
       props (Some [ "target" ]))

let create_send_message_tool () =
  v2_spec
    (tool "send_message"
       "Send a message to an existing agent. The message will be delivered \
        promptly. Does not trigger a new turn."
       (target_message_properties "Agent id to message (from spawn_agent)."
          "Message to send to the agent.")
       (Some [ "target"; "message" ]))

let create_followup_task_tool () =
  v2_spec
    (tool "followup_task"
       "Send a follow-up task to an existing non-root target agent and \
        trigger a turn if it is idle. If the target is already running, \
        deliver the task promptly at message boundaries while sampling, \
        or after the pending tool call completes."
       (target_message_properties "Agent id to message (from spawn_agent)."
          "Follow-up task to send to the agent.")
       (Some [ "target"; "message" ]))

let create_resume_agent_tool () =
  v1_spec
    (tool "resume_agent"
       "Resume a previously closed agent by id so it can receive send_input \
        and wait_agent calls."
       [ ("id", Spec.schema_string (Some "Agent id to resume.")) ]
       (Some [ "id" ]))

let wait_properties options =
  [
    ( "timeout_ms",
      Spec.schema_integer
        (Some
           (Printf.sprintf
              "Timeout in milliseconds. Defaults to %d, minimum %d, \
               maximum %d."
              options.default_timeout_ms options.min_timeout_ms
              options.max_timeout_ms)) );
  ]

let create_wait_agent_tool_v1 options =
  let props =
    ( "targets",
      Spec.schema_array (Spec.schema_string None)
        (Some "Agent ids to wait for.") )
    :: wait_properties options
  in
  v1_spec
    (tool "wait_agent"
       "Wait for agents to reach a final status. Completed statuses may \
        include the agent's final message. Returns empty status when \
        timed out. Once the agent reaches a final status, a notification \
        message will be received containing the same completed status."
       props None)

let create_wait_agent_tool_v2 options =
  v2_spec
    (tool "wait_agent"
       "Wait for a mailbox update from any live agent, including queued \
        messages and final-status notifications. The wait also ends early \
        when new user input is steered into the active turn. Does not \
        return the content; returns either a summary of which agents have \
        updates (if any), an interruption summary for steered input, or a \
        timeout summary if no activity arrives before the deadline."
       (wait_properties options) None)

let create_list_agents_tool () =
  v2_spec
    (tool "list_agents"
       "List live agents in the current root thread tree. Optionally \
        filter by task-path prefix."
       [
         ( "path_prefix",
           Spec.schema_string
             (Some
                "Task-path prefix filter without a trailing slash. Omit to \
                 list all live agents.") );
       ]
       None)

let create_close_agent_tool_v1 () =
  v1_spec
    (tool "close_agent"
       "Close an agent and any open descendants when they are no longer \
        needed, and return the target agent's previous status before \
        shutdown was requested. Completed agents remain open and count \
        toward the concurrency limit until closed. Don't keep agents open \
        for too long if they are not needed anymore."
       [
         ( "target",
           Spec.schema_string (Some "Agent id to close (from spawn_agent).") );
       ]
       (Some [ "target" ]))

let create_interrupt_agent_tool_v2 () =
  v2_spec
    (tool "interrupt_agent"
       "Interrupt an agent's current turn, if any, and return its previous \
        status."
       [
         ( "target",
           Spec.schema_string
             (Some "Agent id to interrupt (from spawn_agent).") );
       ]
       (Some [ "target" ]))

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
