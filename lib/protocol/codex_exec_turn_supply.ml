(* Exec turn one-call root supply (T2 protocol, differential
   fix round 14).

   Pass 13/14 pattern: every protocol supply entry existed
   (assemble_request_entry, record_turn_with_initial_entry,
   generate_dispatch_entry, recorder_create
   ?base_instructions_text, fill_turn_complete_ttft_entry)
   and root consumed none of them, so the binary kept the
   pass-13 gaps (request message ids absent, tools 12 vs
   oracle 13, rollout 10 vs 14: initial developer/
   environment, world_state and thread_settings_applied
   absent, base_instructions null, turn_trigger and
   model_context_window null). Each entry was individually
   optional, so wiring one half and missing the other
   stayed possible.

   This module removes the optionality: root makes three
   calls per exec turn and supplies only live values it
   already owns (section texts, prompt items, config
   policy, catalog context window, provider usage and
   instants). Protocol owns every shape, default and
   ordering decision in between.

   Root wiring (occx/lib/codex_session.ml +
   occx/bin/main.ml exec path; protocol cannot edit root):

   1. Session create replaces the hand-built session_meta
      + Entry.recorder_create call:
        Codex_exec_turn_supply.exec_session_entry
          ~codex_home
          { session_thread_id = thread_id; session_cwd = cwd;
            session_model_provider = model_provider;
            session_originator = originator;
            session_source = source;
            session_ephemeral = ephemeral;
            session_cli_version = Codex_version.occx_version;
            session_base_instructions_text =
              Some base_instructions_text }
      base_instructions_text is the model base-instruction
      text provider already sends; passing None keeps the
      #350 gap, so the field is explicit, never defaulted.

   2. Before the provider request, one prepare call over
      the live inputs (developer section texts via
      Entry.skills_instructions_section /
      permissions_instructions_section /
      developer_instructions_section, environment text via
      Entry.environment_context_text_entry, prompt response
      items, world sections, config approval policy plus
      permission_profile or legacy_sandbox_policy from
      config, catalog model_context_window, turn_trigger
      "exec" for exec turns, assembled request tools):
        let plan = prepare_exec_turn_entry live in
        run_turn ~input:plan.plan_request_input
          ~tools:plan.plan_request_tools ...
      plan_request_input is the initial items serialized
      and id-stamped (the same items record persists, so
      request and rollout cannot drift); plan_request_tools
      carries request_user_input when enabled. Prior-turn
      replay items root prepends itself, stamped with
      Codex_request_input_assembly.stamp_request_input_ids_entry.
      Without permission_profile AND legacy_sandbox_policy
      the thread_settings_applied event cannot be derived
      (protocol invents no profile); config owns that value.
      Fix round 15: live_* also carries the
      context_item_with_mode fields (approvals reviewer,
      active profile, comp_hash, collaboration mode,
      multi-agent version, realtime, cyber program,
      disabled plugins, direct-only namespaces); None takes
      the construction default, plan_turn_context is the
      persisted shape (legacy policy normalized to
      permission_profile at prepare time).

   3. After the turn, one record call replaces
      Codex_session.record_turn's hand-built
      turn_record_inputs (which passed initial=user items
      only, world/settings/attribution/context-window
      absent):
        record_exec_turn_entry recorder plan
          ~output_items ~agent_text ~usage ~response_id
          ~completed_at_ms ~first_token_at_ms
      first_token_at_ms is the provider first-token instant
      (None keeps ttft absent, #359). Root must also stop
      appending history.jsonl on exec (#345: oracle exec
      writes none; that append is root's, not protocol's).

   Generate stays Entry.generate_dispatch_entry
   (kind verbatim); app-server consumption is that track's.

   Reuse: sibling protocol entries copy-style; ococ has no
   codex exec-turn surface (overlap registry only). *)

module J = Codex_json
module Proto = Codex_protocol_types
module Models = Codex_models
module Cfg = Codex_config_types
module Entry = Codex_binary_protocol_entry
module Assembly = Codex_request_input_assembly

(* ================= session create ================= *)

type exec_session_inputs = {
  session_thread_id : string;
  session_cwd : string;
  session_model_provider : string;
  session_originator : string;
  session_source : Proto.session_source;
  session_ephemeral : bool;
  session_cli_version : string;
  session_base_instructions_text : string option;
}

let exec_session_entry ~codex_home inputs =
  let meta =
    { (Proto.session_meta_default ()) with
      Proto.id = inputs.session_thread_id;
      session_id = inputs.session_thread_id;
      timestamp = Codex_rollout.now_timestamp ();
      cwd = inputs.session_cwd;
      originator = inputs.session_originator;
      cli_version = inputs.session_cli_version;
      source = inputs.session_source;
      model_provider = Some inputs.session_model_provider }
  in
  Entry.recorder_create ~codex_home
    ~thread_id:inputs.session_thread_id
    ~meta_line:{ Proto.meta; git = None }
    ~ephemeral:inputs.session_ephemeral
    ?base_instructions_text:inputs.session_base_instructions_text ()

(* ================= turn prepare ================= *)

type exec_turn_live_inputs = {
  live_turn_id : string;
  live_root_turn_id : string option;
  live_client_turn_id : string option;
  live_developer_sections :
    (string * Models.content_item_provenance * string) list;
  live_environment_context : string option;
  live_prompt_items : Models.response_item list;
  live_world_sections : (string * J.t) list option;
  live_cwd : string;
  live_model : string;
  live_approval_policy : Cfg.ask_for_approval;
  live_permission_profile : Models.permission_profile option;
  live_legacy_sandbox_policy : Cfg.sandbox_policy option;
  live_effort : Cfg.reasoning_effort option;
  (* context_item_with_mode live fields (fix round 15):
     root/config/catalog-owned values the persisted
     turn_context always carries; None takes the upstream
     construction default where one exists (reviewer user,
     disabled plugins [], multi-agent disabled, realtime
     false), never an invented live value. *)
  live_approvals_reviewer : Cfg.approvals_reviewer option;
  live_active_permission_profile :
    Models.active_permission_profile option;
  live_comp_hash : string option;
  live_collaboration_mode : Cfg.collaboration_mode option;
  live_multi_agent_version : Proto.multi_agent_version option;
  live_realtime_active : bool option;
  live_cyber_access_program : Proto.cyber_access_program option;
  live_disabled_plugin_ids : string list option;
  live_direct_only_tool_namespaces : string list option;
  live_model_context_window : int64 option;
  live_turn_trigger : string option;
  live_started_at_ms : int64;
  live_request_tools : J.t list;
  live_request_user_input_enabled : bool;
  live_request_user_input_description : string;
}

type exec_turn_plan = {
  plan_request_input : J.t list;
  plan_request_tools : J.t list;
  plan_initial_items : Models.response_item list;
  plan_world_state : Proto.world_state_item option;
  plan_turn_context : Proto.turn_context_item;
  plan_turn_started : Proto.turn_started_event;
  plan_turn_id : string;
  plan_root_turn_id : string;
  plan_model : string;
  plan_started_at_ms : int64;
  plan_model_context_window : int64 option;
}

let prepare_exec_turn_entry live =
  let root_turn_id =
    Option.value live.live_root_turn_id ~default:live.live_turn_id
  in
  let initial_items =
    Entry.initial_input_items_entry ~turn_id:live.live_turn_id
      ~developer_sections:live.live_developer_sections
      ~environment_context:live.live_environment_context
      ~prompt_items:live.live_prompt_items
  in
  let request_input, request_tools =
    Assembly.assemble_request_entry
      ~input:(List.map Models.response_item_to_json initial_items)
      ~tools:live.live_request_tools
      ~request_user_input_enabled:live.live_request_user_input_enabled
      ~request_user_input_description:
        live.live_request_user_input_description
  in
  let world_state =
    Option.map
      (fun sections -> Entry.world_state_item_entry ~full:true sections)
      live.live_world_sections
  in
  (* Persisted shape at prepare time (fix round 15): the
     plan context is context_item_with_mode's output, not a
     sparse draft record synthesis later repairs -- a
     legacy-only policy normalizes to the required
     permission_profile here, and the always-present
     reviewer/disabled/summary/multi-agent/realtime fields
     carry their construction defaults. *)
  let permission_profile =
    match
      (live.live_permission_profile, live.live_legacy_sandbox_policy)
    with
    | Some _ as profile, _ -> profile
    | None, Some legacy ->
        Some
          (Proto.permission_profile_of_legacy_sandbox_policy
             ~cwd:live.live_cwd legacy)
    | None, None -> None
  in
  let turn_context : Proto.turn_context_item =
    { Proto.turn_id = Some live.live_turn_id;
      root_turn_id = Some root_turn_id;
      direct_only_tool_namespaces =
        live.live_direct_only_tool_namespaces;
      disabled_plugin_ids =
        Some (Option.value live.live_disabled_plugin_ids ~default:[]);
      cwd = live.live_cwd;
      approval_policy = live.live_approval_policy;
      approvals_reviewer =
        Some
          (Option.value live.live_approvals_reviewer
             ~default:Cfg.Reviewer_user);
      permission_profile;
      legacy_sandbox_policy = live.live_legacy_sandbox_policy;
      active_permission_profile =
        live.live_active_permission_profile;
      model = live.live_model;
      comp_hash = live.live_comp_hash;
      collaboration_mode = live.live_collaboration_mode;
      multi_agent_version =
        Some
          (Option.value live.live_multi_agent_version
             ~default:Proto.Multi_disabled);
      realtime_active =
        Some (Option.value live.live_realtime_active ~default:false);
      cyber_access_program = live.live_cyber_access_program;
      effort = live.live_effort;
      summary = Some Cfg.Summary_none }
  in
  let turn_started : Proto.turn_started_event =
    { Proto.turn_id = live.live_turn_id;
      client_turn_id = live.live_client_turn_id;
      root_turn_id = Some root_turn_id;
      trace_id = None;
      started_at = Some (Int64.div live.live_started_at_ms 1000L);
      model_context_window = live.live_model_context_window;
      collaboration_mode_kind = Cfg.Mode_default;
      turn_attribution =
        Some
          { Proto.attribution_turn_id = live.live_turn_id;
            attribution_client_turn_id = live.live_client_turn_id;
            turn_trigger = live.live_turn_trigger;
            parent_turn_id = None;
            initiating_agent_path = None;
            attribution_root_turn_id = Some root_turn_id } }
  in
  { plan_request_input = request_input;
    plan_request_tools = request_tools;
    plan_initial_items = initial_items;
    plan_world_state = world_state;
    plan_turn_context = turn_context;
    plan_turn_started = turn_started;
    plan_turn_id = live.live_turn_id;
    plan_root_turn_id = root_turn_id;
    plan_model = live.live_model;
    plan_started_at_ms = live.live_started_at_ms;
    plan_model_context_window = live.live_model_context_window }

(* ================= turn record ================= *)

(* One record call: initial/world/context from the plan,
   output items with the final agent_message event paired
   on the last item (the root convention record_turn
   synthesis turns into the AgentMessage completion),
   usage record + token_count (default rate-limit snapshot
   and window cross-fill synthesized in record_turn), and
   task_complete with duration and ttft filled from the
   instants. thread_settings_applied is derived in
   record_turn from the plan context when a permission
   profile or legacy policy was supplied. *)
let record_exec_turn_entry recorder plan ~output_items ~agent_text
    ~usage ~turn_token_usage ~thread_token_usage ~response_id
    ~completed_at_ms ~first_token_at_ms =
  (* Empty provider output with agent text (fix round 15):
     synthesize the assistant message item so the rollout
     never carries a completion without its response item.
     Cumulative turn/thread usage is root/provider-owned;
     absent cumulative values fall back to per-response. *)
  let output_items =
    match (output_items, agent_text) with
    | [], text when text <> "" ->
        [ Models.Message
            { encrypted_content = None; status = None; id = None;
              role = "assistant";
              content =
                [ Models.Output_text
                    { text; annotations = None; logprobs = None } ];
              phase = Some Models.Phase_final_answer;
              passthrough = None } ]
    | items, _ -> items
  in
  let agent_event =
    Proto.Agent_message_event
      { Proto.agent_message_event_default with
        message = agent_text;
        phase = Some Models.Phase_final_answer }
  in
  let turn_items =
    List.mapi
      (fun i item ->
        ( item,
          None,
          if i = List.length output_items - 1 then Some agent_event
          else None ))
      output_items
  in
  let token_usage_record =
    match (usage, response_id) with
    | Some usage, Some response_id ->
        Some
          { Proto.thread_id = Entry.recorder_thread_id recorder;
            turn_id = plan.plan_turn_id;
            session_id = Entry.recorder_thread_id recorder;
            root_turn_id = plan.plan_root_turn_id;
            response_id;
            model = Some plan.plan_model;
            usage;
            turn_token_usage =
              Option.value turn_token_usage ~default:usage;
            thread_token_usage =
              Option.value thread_token_usage ~default:usage }
    | _ -> None
  in
  let token_count =
    match usage with
    | Some usage ->
        Some
          ( Some
              { Proto.total_token_usage = usage;
                last_token_usage = usage;
                last_usage_includes_reasoning = None;
                model_context_window = plan.plan_model_context_window },
            None )
    | None -> None
  in
  let turn_complete =
    Entry.fill_turn_complete_ttft_entry
      ~started_at_ms:(Some plan.plan_started_at_ms)
      ~first_token_at_ms
      { Proto.root_turn_id = Some plan.plan_root_turn_id;
        turn_id = plan.plan_turn_id;
        client_turn_id = None;
        last_agent_message =
          (if agent_text = "" then None else Some agent_text);
        error = None;
        started_at = Some (Int64.div plan.plan_started_at_ms 1000L);
        completed_at = Some (Int64.div completed_at_ms 1000L);
        duration_ms =
          Some
            (let delta =
               Int64.sub completed_at_ms plan.plan_started_at_ms
             in
             if delta < 0L then 0L else delta);
        time_to_first_token_ms = None }
  in
  Entry.record_turn recorder
    { Entry.turn_started = Some plan.plan_turn_started;
      initial_response_items =
        List.map (fun item -> (item, None)) plan.plan_initial_items;
      world_state = plan.plan_world_state;
      turn_context = Some plan.plan_turn_context;
      thread_settings_applied = None;
      turn_items;
      token_usage_record;
      token_count;
      turn_complete = Some turn_complete }
