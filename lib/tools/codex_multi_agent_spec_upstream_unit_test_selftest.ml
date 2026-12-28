(* Upstream unit-test surface, twentieth round (tools
   line): core/src/tools/handlers/multi_agents_spec_tests.rs
   all 10 named cases (11 expansions; the
   keeps_model_controls case is a test_case pair) truly run
   semantic 1:1 against Codex_multi_agents
   (multi_agents_spec.rs).  Assertions are
   upstream-verbatim; a failure means the production body
   deviates, not the assertion.  Lion classification is
   registered in DIFFERENTIAL_SCAN_VERDICTS.md. *)

module Spec = Codex_tools.Codex_tool_spec
module Multi = Codex_tools.Codex_multi_agents
module Json = Codex_tools.Codex_json

let total = ref 0
let failures = ref 0

let check name condition =
  incr total;
  if not condition then begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let contains haystack needle =
  let hlen = String.length haystack and nlen = String.length needle in
  let rec go i =
    i + nlen <= hlen && (String.sub haystack i nlen = needle || go (i + 1))
  in
  nlen = 0 || go 0

let ends_with haystack suffix =
  let hlen = String.length haystack and slen = String.length suffix in
  hlen >= slen && String.sub haystack (hlen - slen) slen = suffix

let function_tool = function Spec.Function tool -> Some tool | _ -> None

let property name (tool : Spec.responses_api_tool) =
  match tool.parameters.properties with
  | Some props -> List.assoc_opt name props
  | None -> None

let has_property name tool = property name tool <> None

let encrypted_of name tool =
  match property name tool with Some s -> s.encrypted | None -> None

let description_of name tool =
  match property name tool with Some s -> s.description | None -> None

let is_object_params (tool : Spec.responses_api_tool) =
  tool.parameters.schema_type = Some (Spec.Single Spec.TObject)
  && tool.parameters.properties <> None

let output_member path (tool : Spec.responses_api_tool) =
  List.fold_left
    (fun acc key ->
      match acc with
      | Some (Json.Object fields) -> List.assoc_opt key fields
      | Some (Json.Array items) -> (
          match int_of_string_opt key with
          | Some i -> List.nth_opt items i
          | None -> None)
      | _ -> None)
    tool.output_schema path

let strings values = Json.Array (List.map (fun v -> Json.String v) values)

let base_options =
  {
    Multi.default_spawn_agent_tool_options with
    agent_type_description = "role help";
    expose_agent_type = true;
    hide_agent_type_model_reasoning = false;
    expose_spawn_agent_model_overrides = true;
    expose_service_tier = true;
    usage_hint_text = None;
  }

(* spawn_agent_tool_v2_requires_task_name *)
let () =
  match function_tool (Multi.create_spawn_agent_tool_v2 base_options None) with
  | None -> check "spawn_agent should be a function tool" false
  | Some tool ->
      check "v2 object params" (is_object_params tool);
      check "v2 description spawns"
        (contains tool.description
           "Spawns an agent to work on the specified task.");
      check "v2 description same tools"
        (contains tool.description "The spawned agent will have the same tools as you");
      check "v2 description no concurrency cap"
        (not (contains tool.description "max_concurrent_threads_per_session"));
      check "v2 inherited guidance"
        (contains tool.description Multi.spawn_agent_inherited_model_guidance);
      check "v2 task_name" (has_property "task_name" tool);
      check "v2 message" (has_property "message" tool);
      check "v2 message encrypted" (encrypted_of "message" tool = Some true);
      check "v2 fork_turns" (has_property "fork_turns" tool);
      check "v2 no items" (not (has_property "items" tool));
      check "v2 no fork_context" (not (has_property "fork_context" tool));
      check "v2 model description"
        (description_of "model" tool
        = Some Multi.spawn_agent_model_override_description);
      check "v2 reasoning description"
        (description_of "reasoning_effort" tool
        = Some
            "Reasoning effort override for the new agent. Omit to inherit \
             the parent effort.");
      check "v2 service_tier" (has_property "service_tier" tool);
      check "v2 required"
        (tool.parameters.required = Some [ "task_name"; "message" ]);
      check "v2 output required"
        (output_member [ "required" ] tool = Some (strings [ "task_name"; "nickname" ]))

(* spawn_agent_catalog_description_preserves_generated_context *)
let () =
  let options =
    {
      Multi.default_spawn_agent_tool_options with
      agent_type_description = "Available agent roles: explorer";
      expose_spawn_agent_model_overrides = true;
      usage_hint_text = Some "Local usage hint.";
    }
  in
  match
    ( function_tool (Multi.create_spawn_agent_tool_v2 options None),
      function_tool
        (Multi.create_spawn_agent_tool_v2 options
           (Some "Catalog spawning guidance.")) )
  with
  | Some default_tool, Some configured_tool ->
      check "catalog guidance kept"
        (contains configured_tool.description "Catalog spawning guidance.");
      check "catalog inherited guidance kept"
        (contains configured_tool.description
           Multi.spawn_agent_inherited_model_guidance);
      check "catalog usage hint last"
        (ends_with configured_tool.description "Local usage hint.");
      check "catalog replaces default lead"
        (not
           (contains configured_tool.description
              "Spawns an agent to work on the specified task."));
      check "catalog only description differs"
        ({ configured_tool with description = default_tool.description }
        = default_tool)
  | _ -> check "catalog spawn_agent should be a function tool" false

(* spawn_agent_tool_v1_keeps_legacy_fork_context_field *)
let () =
  match Multi.create_spawn_agent_tool_v1 base_options with
  | Spec.Namespace namespace -> (
      check "v1 namespace name"
        (namespace.name = Multi.multi_agent_v1_namespace);
      match namespace.tools with
      | [ Spec.Namespace_function tool ] ->
          check "v1 object params" (is_object_params tool);
          check "v1 fork_context" (has_property "fork_context" tool);
          check "v1 no fork_turns" (not (has_property "fork_turns" tool));
          check "v1 agent_type schema"
            (property "agent_type" tool
            = Some
                (Spec.schema_string
                   (Some
                      (Multi.spawn_agent_type_override_description_v1
                     ^ "\nrole help"))));
          check "v1 message not encrypted"
            (encrypted_of "message" tool = None);
          check "v1 model description"
            (description_of "model" tool
            = Some Multi.spawn_agent_model_override_description);
          check "v1 service_tier" (has_property "service_tier" tool)
      | _ -> check "spawn_agent should be a namespace function tool" false)
  | _ -> check "spawn_agent v1 should be a namespace tool" false

(* spawn_agent_tool_keeps_model_controls_when_spawn_metadata_is_hidden
   (test_case inline_catalog / context_catalog) *)
let () =
  List.iter
    (fun model_catalog_in_context ->
      let options =
        {
          Multi.default_spawn_agent_tool_options with
          agent_type_description = "role help";
          expose_agent_type = false;
          hide_agent_type_model_reasoning = true;
          expose_spawn_agent_model_overrides = true;
          expose_service_tier = true;
          model_catalog_in_context;
          usage_hint_text = None;
        }
      in
      match function_tool (Multi.create_spawn_agent_tool_v2 options None) with
      | None -> check "keeps-controls function tool" false
      | Some tool ->
          let tag = if model_catalog_in_context then "context" else "inline" in
          check (tag ^ " no agent_type") (not (has_property "agent_type" tool));
          check (tag ^ " model kept") (has_property "model" tool);
          check (tag ^ " reasoning kept")
            (has_property "reasoning_effort" tool);
          check (tag ^ " service_tier kept") (has_property "service_tier" tool);
          check (tag ^ " no v1 guidance")
            (not
               (contains tool.description
                  Multi.spawn_agent_inherited_model_guidance));
          check (tag ^ " v2 guidance by catalog context")
            (contains tool.description
               Multi.spawn_agent_inherited_model_guidance_v2
            = model_catalog_in_context))
    [ false; true ]

(* spawn_agent_tool_hides_model_controls_without_override_exposure *)
let () =
  let options =
    {
      Multi.default_spawn_agent_tool_options with
      agent_type_description = "role help";
      expose_agent_type = false;
      hide_agent_type_model_reasoning = true;
      expose_spawn_agent_model_overrides = false;
      expose_service_tier = true;
      usage_hint_text = None;
    }
  in
  match function_tool (Multi.create_spawn_agent_tool_v2 options (Some "")) with
  | None -> check "hides-controls function tool" false
  | Some tool ->
      List.iter
        (fun name ->
          check ("hidden " ^ name) (not (has_property name tool)))
        [ "agent_type"; "model"; "reasoning_effort"; "service_tier" ];
      check "hidden no guidance"
        (not
           (contains tool.description
              Multi.spawn_agent_inherited_model_guidance));
      check "hidden no model overrides list"
        (not (contains tool.description "Available model overrides"))

(* send_message_tool_requires_message_and_has_no_output_schema *)
let () =
  match function_tool (Multi.create_send_message_tool ()) with
  | None -> check "send_message should be a function tool" false
  | Some tool ->
      check "send object params" (is_object_params tool);
      check "send target" (has_property "target" tool);
      check "send message" (has_property "message" tool);
      check "send message encrypted" (encrypted_of "message" tool = Some true);
      check "send no interrupt" (not (has_property "interrupt" tool));
      check "send no items" (not (has_property "items" tool));
      check "send target description"
        (description_of "target" tool
        = Some "Relative or canonical task name to message (from spawn_agent).");
      check "send required"
        (tool.parameters.required = Some [ "target"; "message" ]);
      check "send no output schema" (tool.output_schema = None)

(* followup_task_tool_requires_message_and_has_no_output_schema *)
let () =
  match function_tool (Multi.create_followup_task_tool ()) with
  | None -> check "followup_task should be a function tool" false
  | Some tool ->
      check "followup name" (tool.name = "followup_task");
      check "followup description"
        (tool.description
        = "Send a follow-up task to an existing non-root target agent and \
           trigger a turn if it is idle. If the target is already running, \
           deliver the task promptly at message boundaries while sampling, \
           or after the pending tool call completes.");
      check "followup object params" (is_object_params tool);
      check "followup target" (has_property "target" tool);
      check "followup message" (has_property "message" tool);
      check "followup message encrypted"
        (encrypted_of "message" tool = Some true);
      check "followup no items" (not (has_property "items" tool));
      check "followup required"
        (tool.parameters.required = Some [ "target"; "message" ]);
      check "followup no output schema" (tool.output_schema = None)

(* wait_agent_tool_v2_uses_timeout_only_summary_output *)
let () =
  let options : Multi.wait_agent_timeout_options =
    { default_timeout_ms = 30_000; min_timeout_ms = 10_000; max_timeout_ms = 3_600_000 }
  in
  match function_tool (Multi.create_wait_agent_tool_v2 options) with
  | None -> check "wait_agent should be a function tool" false
  | Some tool ->
      check "wait object params" (is_object_params tool);
      check "wait no targets" (not (has_property "targets" tool));
      check "wait timeout_ms" (has_property "timeout_ms" tool);
      check "wait summary description"
        (contains tool.description
           "Does not return the content; returns either a summary of which \
            agents have updates (if any)");
      check "wait timeout description"
        (description_of "timeout_ms" tool
        = Some "Timeout in milliseconds. Defaults to 30000, min 10000, max 3600000.");
      check "wait no required" (tool.parameters.required = None);
      check "wait output message description"
        (output_member [ "properties"; "message"; "description" ] tool
        = Some
            (Json.String
               "Brief wait summary without the agent's final content, \
                including any timeout adjustment."))

(* list_agents_tool_includes_path_prefix_and_agent_fields *)
let () =
  match function_tool (Multi.create_list_agents_tool ()) with
  | None -> check "list_agents should be a function tool" false
  | Some tool ->
      check "list object params" (is_object_params tool);
      check "list path_prefix" (has_property "path_prefix" tool);
      check "list path_prefix description"
        (description_of "path_prefix" tool
        = Some
            "Task-path prefix filter without a trailing slash. Omit to list \
             all live agents.");
      check "list item required"
        (output_member
           [ "properties"; "agents"; "items"; "required" ]
           tool
        = Some (strings [ "agent_name"; "agent_status" ]))

(* list_agents_tool_status_schema_includes_interrupted *)
let () =
  match function_tool (Multi.create_list_agents_tool ()) with
  | None -> check "list status function tool" false
  | Some tool ->
      check "list status enum"
        (output_member
           [
             "properties";
             "agents";
             "items";
             "properties";
             "agent_status";
             "allOf";
             "0";
             "oneOf";
             "0";
             "enum";
           ]
           tool
        = Some
            (strings
               [
                 "pending_init";
                 "running";
                 "interrupted";
                 "shutdown";
                 "not_found";
               ]))

(* ---- resident negative probes (fail-open priority) ---- *)

(* Default options expose no model controls: override
   exposure is opt-in, never default-on. *)
let () =
  match
    function_tool
      (Multi.create_spawn_agent_tool_v2
         Multi.default_spawn_agent_tool_options None)
  with
  | None -> check "probe default function tool" false
  | Some tool ->
      List.iter
        (fun name ->
          check ("probe default hides " ^ name)
            (not (has_property name tool)))
        [ "model"; "reasoning_effort"; "service_tier"; "environment_ids" ];
      check "probe default no guidance"
        (not
           (contains tool.description
              Multi.spawn_agent_inherited_model_guidance));
      check "probe default additionalProperties false"
        (tool.parameters.additional_properties
        = Some (Spec.Additional_bool false));
      check "probe default not strict" (not tool.strict)

(* Hidden spawn metadata narrows the v2 output schema to
   task_name only; environment_ids appears only when
   exposed. *)
let () =
  let options =
    {
      base_options with
      hide_agent_type_model_reasoning = true;
      expose_environment_ids = true;
    }
  in
  match function_tool (Multi.create_spawn_agent_tool_v2 options None) with
  | None -> check "probe hidden-metadata function tool" false
  | Some tool ->
      check "probe hidden output required"
        (output_member [ "required" ] tool = Some (strings [ "task_name" ]));
      check "probe environment_ids exposed"
        (has_property "environment_ids" tool);
      check "probe environment_ids description"
        (description_of "environment_ids" tool
        = Some
            "Limit the child and its descendants to these ready, \
             inheritable environment IDs. Omit to inherit as usual. An \
             empty list grants no execution environments.")

(* v1 hide removes agent_type/model/reasoning and never
   adds service_tier; v1 output requires agent_id+nickname. *)
let () =
  let options =
    {
      base_options with
      hide_agent_type_model_reasoning = true;
      expose_service_tier = true;
    }
  in
  match Multi.create_spawn_agent_tool_v1 options with
  | Spec.Namespace { tools = [ Spec.Namespace_function tool ]; _ } ->
      List.iter
        (fun name ->
          check ("probe v1 hidden " ^ name) (not (has_property name tool)))
        [ "agent_type"; "model"; "reasoning_effort"; "service_tier" ];
      check "probe v1 output required"
        (output_member [ "required" ] tool
        = Some (strings [ "agent_id"; "nickname" ]));
      check "probe v1 no required params" (tool.parameters.required = None)
  | _ -> check "probe v1 namespace shape" false

(* Available-model listing reaches the description only
   when overrides are exposed. *)
let () =
  let model : Multi.model_preset =
    {
      model = "probe-model";
      description = "Probe model.";
      show_in_picker = true;
      default_reasoning_effort = "medium";
      supported_reasoning_efforts = [ "medium" ];
      service_tiers = [];
      multi_agent_version = None;
    }
  in
  let exposed =
    { base_options with available_models = [ model ] }
  in
  let hidden =
    {
      exposed with
      expose_spawn_agent_model_overrides = false;
    }
  in
  (match function_tool (Multi.create_spawn_agent_tool_v2 exposed None) with
   | Some tool ->
       check "probe models listed when exposed"
         (contains tool.description "Available model overrides"
         && contains tool.description "probe-model")
   | None -> check "probe exposed function tool" false);
  match function_tool (Multi.create_spawn_agent_tool_v2 hidden None) with
  | Some tool ->
      check "probe models withheld when hidden"
        (not (contains tool.description "probe-model"))
  | None -> check "probe hidden function tool" false

(* Sibling v1/v2 specs: send_input keeps interrupt+items
   and its output schema; wait v1 requires targets with a
   number timeout; resume/close/interrupt carry previous-
   status output schemas. *)
let () =
  let namespace_tool = function
    | Spec.Namespace { tools = [ Spec.Namespace_function tool ]; _ } ->
        Some tool
    | _ -> None
  in
  (match namespace_tool (Multi.create_send_input_tool_v1 ()) with
   | Some tool ->
       check "probe send_input interrupt" (has_property "interrupt" tool);
       check "probe send_input items" (has_property "items" tool);
       check "probe send_input required"
         (tool.parameters.required = Some [ "target" ]);
       check "probe send_input output"
         (output_member [ "required" ] tool
         = Some (strings [ "submission_id" ]));
       check "probe send_input message not encrypted"
         (encrypted_of "message" tool = None)
   | None -> check "probe send_input shape" false);
  (match
     namespace_tool
       (Multi.create_wait_agent_tool_v1
          Multi.default_wait_agent_timeout_options)
   with
   | Some tool ->
       check "probe wait v1 required targets"
         (tool.parameters.required = Some [ "targets" ]);
       check "probe wait v1 timeout is number"
         (match property "timeout_ms" tool with
          | Some s -> s.schema_type = Some (Spec.Single Spec.TNumber)
          | None -> false);
       check "probe wait v1 output required"
         (output_member [ "required" ] tool
         = Some (strings [ "status"; "timed_out" ]))
   | None -> check "probe wait v1 shape" false);
  (match namespace_tool (Multi.create_resume_agent_tool ()) with
   | Some tool ->
       check "probe resume output"
         (output_member [ "required" ] tool = Some (strings [ "status" ]))
   | None -> check "probe resume shape" false);
  (match namespace_tool (Multi.create_close_agent_tool_v1 ()) with
   | Some tool ->
       check "probe close output"
         (output_member [ "required" ] tool
         = Some (strings [ "previous_status" ]))
   | None -> check "probe close shape" false);
  match function_tool (Multi.create_interrupt_agent_tool_v2 ()) with
  | Some tool ->
      check "probe interrupt output"
        (output_member [ "required" ] tool
        = Some (strings [ "previous_status" ]));
      check "probe interrupt description"
        (contains tool.description "remains available for messages")
  | None -> check "probe interrupt shape" false

let () =
  Printf.printf "multi_agent_spec upstream unit tests: %d/%d\n%!"
    (!total - !failures) !total;
  if !failures > 0 then exit 1
