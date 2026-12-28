(* Root-engine pipeline, tools side (round 11): how the
   session sampling loop drives the tool router, transcribed
   1:1 as plans and state machines over injected session
   effects. Planning itself stays in Codex_spec_plan,
   dispatch in Codex_registry, admission in
   Codex_parallel_call_scheduler; this module is the wiring between
   them and the turn loop that earlier rounds left as
   "router.rs surface / spec_plan integration other".

   Upstream:
   - core/src/tools/router.rs (ToolCall, direct_source,
     tool_log_payload, ToolRouter views, exposes_tool,
     build_tool_call, dispatch inner gate,
     record_registration_metrics).
   - core/src/session/turn.rs (built_tools,
     PreparedToolRecommendations, build_prompt tools filter,
     run_sampling_request tools wiring, try_run_sampling_
     request in-flight tool futures, drain_in_flight).
   - core/src/stream_events_utils.rs (handle_output_item_
     done tool branch, error branch).
   - core/src/client.rs inference_tools_changed.
   - core/src/tools/handlers/mod.rs request_tool_namespace,
     handlers/mcp_resource_spec.rs mcp_resource_tool_
     namespace.

   ococ reuse: registry/spec/naming types reused unchanged
   (Codex_registry, Codex_tool_spec, Codex_spec_plan tool
   mode, Codex_code_mode_tools naming, Codex_parallel_call_scheduler
   call source). ococ lib/ai_loop.ml carries opencode loop
   semantics and is not reused. *)

module Spec = Codex_tool_spec
module Registry = Codex_registry
module Plan = Codex_spec_plan
module Parallel = Codex_parallel_call_scheduler
module Code_mode_tools = Codex_code_mode_tools

(* ============================================================ *)
(* ToolCall + direct_source (router.rs)                         *)
(* ============================================================ *)

type tool_call = {
  tool_name : Spec.tool_name;
  call_id : string;
  payload : Registry.tool_payload;
  encrypted_function_args : string list option;
  native_call_retained : bool;
}

(* Debug for ToolCall prints only tool_name + call_id,
   finish_non_exhaustive: the original call can contain
   credentials, plaintext messages or replay ciphertext. *)
let tool_call_debug_fields = [ "tool_name"; "call_id" ]

(* direct_source: collaboration spawn/send/followup with
   Some(empty) encrypted args is a plaintext message;
   anything else (incl. None or non-empty encrypted) is
   Direct. *)
let direct_source call =
  match call.tool_name.Spec.namespace with
  | Some "collaboration"
    when List.mem call.tool_name.Spec.name
           [ "spawn_agent"; "send_message"; "followup_task" ]
         && call.encrypted_function_args = Some [] ->
      Parallel.Direct_plaintext_message
  | _ -> Parallel.Direct

(* tool_log_payload: plaintext-message arguments are never
   logged; every other source logs the payload verbatim
   (tool_search logs the query when it parses). *)
let plaintext_log_payload = "[plaintext arguments]"

let tool_log_payload call source =
  match source with
  | Parallel.Direct_plaintext_message -> plaintext_log_payload
  | _ -> Registry.payload_log_payload call.payload

(* ============================================================ *)
(* ToolRouter views (router.rs)                                 *)
(* ============================================================ *)

type router_view = {
  registry : Registry.registry;
  model_visible_specs : Spec.tool_spec list;
  tool_mode : Plan.tool_mode;
  code_mode_tool_names : (string * Spec.tool_name) list;
  has_exec_definitions : bool;
  has_namespaces_info : bool;
  can_manage_children : bool;
}

(* from_parts: can_manage_children is computed, not passed:
   non-empty child-management list and every name exposed. *)
let compute_can_manage_children ~child_management_tools ~exposes =
  child_management_tools <> []
  && List.for_all exposes child_management_tools

(* Code mode still needs its dispatcher when the nested
   tool set is empty. *)
let requires_code_mode_worker mode =
  match mode with
  | Plan.Code_mode | Plan.Code_mode_only -> true
  | Plan.Direct_mode -> false

let has_terminal_controls ~exposes =
  exposes (Spec.plain "exec_command")
  && exposes (Spec.plain "write_stdin")

let list_agent_models_tool_name = "list_agent_models"

(* exposes_agent_model_lookup: registered, trusted, and
   exposed -- all three. *)
let exposes_agent_model_lookup ~registered_trusted ~exposed =
  registered_trusted && exposed

(* exposes_tool, in upstream order: normalize to default
   namespace; code-mode nested names; model-visible specs
   (Function/Freeform only match default-namespace names,
   Namespace specs match namespace + member, ToolSearch
   and WebSearch specs never match); finally deferred
   tools behind a visible tool_search spec, requiring an
   immutable spec or search info. *)
type spec_match =
  | Spec_matches
  | Spec_no_match

let namespace_member_name = function
  | Spec.Namespace_function tool -> tool.Spec.name
  | Spec.Namespace_custom tool -> tool.Spec.name

let spec_matches_name (name : Spec.tool_name) = function
  | Spec.Function tool ->
      Spec.is_default_namespace name && tool.Spec.name = name.Spec.name
  | Spec.Freeform tool ->
      Spec.is_default_namespace name && tool.Spec.name = name.Spec.name
  | Spec.Namespace ns ->
      name.Spec.namespace = Some ns.Spec.name
      && List.exists
           (fun member -> namespace_member_name member = name.Spec.name)
           ns.Spec.tools
  | Spec.Tool_search _ | Spec.Web_search _ -> false

let exposes_tool router name =
  let name = Spec.with_default_namespace name in
  List.exists
    (fun (_, nested) -> Spec.with_default_namespace nested = name)
    router.code_mode_tool_names
  || List.exists (spec_matches_name name) router.model_visible_specs
  || (List.exists
        (function Spec.Tool_search _ -> true | _ -> false)
        router.model_visible_specs
      && List.exists
           (fun (_, runtime) ->
             Registry.exposure_is_deferred runtime.Registry.exposure
             && Spec.with_default_namespace
                  runtime.Registry.handler.Registry.tool_name
                = name
             && runtime.Registry.model_spec <> None)
           router.registry.Registry.entries)

(* tool_supports_parallel: unregistered tools are not
   parallel. *)
let tool_supports_parallel ~registered_supports =
  match registered_supports with Some b -> b | None -> false

(* ============================================================ *)
(* build_tool_call (router.rs)                                  *)
(* ============================================================ *)

(* Namespace rewrite tables: a previous model step may
   have used another namespace for these tools. *)
let message_user_namespace = "message_user"
let permissions_namespace = "permissions"
let mcp_resource_namespace = "mcp_utils"

let request_tool_namespace = function
  | "request_user_input" | "request_user_input_async"
  | "send_message_to_user_async" ->
      Some message_user_namespace
  | "request_permissions" -> Some permissions_namespace
  | _ -> None

let mcp_resource_tool_namespace = function
  | "list_mcp_resources" | "list_mcp_resource_templates"
  | "read_mcp_resource" ->
      Some mcp_resource_namespace
  | _ -> None

(* Alternate-name resolution: default-namespace call tries
   request namespace, then mcp-resource namespace; a call
   already in the mcp-resource namespace tries the plain
   default name. The alternate wins only when the original
   is unregistered AND the alternate is registered trusted. *)
let alternate_tool_name (tool_name : Spec.tool_name) =
  if Spec.is_default_namespace tool_name then
    match request_tool_namespace tool_name.Spec.name with
    | Some ns -> Some (Spec.namespaced ns tool_name.Spec.name)
    | None -> (
        match mcp_resource_tool_namespace tool_name.Spec.name with
        | Some ns -> Some (Spec.namespaced ns tool_name.Spec.name)
        | None -> None)
  else
    match mcp_resource_tool_namespace tool_name.Spec.name with
    | Some ns when tool_name.Spec.namespace = Some ns ->
        Some (Spec.with_default_namespace (Spec.plain tool_name.Spec.name))
    | _ -> None

let resolve_tool_name ~registered ~alternate_registered_trusted
    tool_name =
  match alternate_tool_name tool_name with
  | Some alternate when (not registered) && alternate_registered_trusted ->
      alternate
  | _ -> tool_name

(* Native call retention: required native review, or an
   MCP tool whose input schema has encrypted arguments. *)
let retain_native_call ~native_review_required
    ~mcp_has_encrypted_arguments =
  native_review_required || mcp_has_encrypted_arguments

type response_item_kind =
  | Item_function_call
  | Item_tool_search_call of {
      call_id : string option;
      execution : string;
      arguments_parse_ok : bool;
    }
  | Item_custom_tool_call
  | Item_other

type build_tool_call_outcome =
  | Built_call of string (* payload kind *)
  | Built_none
  | Built_respond_to_model of string

(* build_tool_call: FunctionCall and CustomToolCall always
   build (registration is checked later, at dispatch);
   ToolSearchCall builds only with call_id present and
   execution = "client", argument parse failure is
   RespondToModel with this wording; every other item is
   None. Tool-search payload keeps parsed arguments, the
   other payloads keep raw strings. *)
let tool_search_parse_error err =
  "failed to parse tool_search arguments: " ^ err

let build_tool_call_outcome = function
  | Item_function_call -> Built_call "function"
  | Item_custom_tool_call -> Built_call "custom"
  | Item_tool_search_call { call_id = Some _; execution = "client";
                            arguments_parse_ok = true } ->
      Built_call "tool_search"
  | Item_tool_search_call { call_id = Some _; execution = "client";
                            arguments_parse_ok = false } ->
      Built_respond_to_model (tool_search_parse_error "serde error")
  | Item_tool_search_call _ -> Built_none
  | Item_other -> Built_none

(* build_tool_call entity (router.rs): the outcome table
   above made concrete over the registry.  A function call
   always builds (registration is a dispatch concern): the
   name is default-namespace normalized, then the alternate
   namespace wins only when the primary is unregistered and
   the alternate is registered trusted; the native item is
   retained only for a registered tool whose native review
   is required or an MCP tool with encrypted arguments
   (the schema predicate enters through the seam, the
   registry carries no MCP input schema).  A custom call
   builds with the normalized name and no alternate retry,
   no encrypted args and no native retention.  A client
   tool-search call with a call id builds the plain
   tool_search name, argument parse failure is
   RespondToModel; every other item is None. *)
type response_item =
  | Function_call_item of {
      name : string;
      namespace : string option;
      arguments : string;
      call_id : string;
      encrypted_function_args : string list option;
    }
  | Custom_tool_call_item of {
      name : string;
      namespace : string option;
      input : string;
      call_id : string;
    }
  | Tool_search_call_item of {
      call_id : string option;
      execution : string;
      arguments : string;
    }
  | Other_item

let build_tool_call registry ~mcp_has_encrypted_arguments item =
  match item with
  | Function_call_item
      { name; namespace; arguments; call_id; encrypted_function_args } ->
      let primary =
        Spec.with_default_namespace
          (match namespace with
           | Some namespace -> Spec.namespaced namespace name
           | None -> Spec.plain name)
      in
      let registered = Registry.registered_tool registry primary <> None in
      let alternate_registered_trusted =
        match alternate_tool_name primary with
        | Some alternate -> (
            match Registry.registered_tool registry alternate with
            | Some runtime -> runtime.Registry.is_trusted
            | None -> false)
        | None -> false
      in
      let tool_name =
        resolve_tool_name ~registered ~alternate_registered_trusted primary
      in
      let native_review_required =
        match Registry.registered_tool registry tool_name with
        | Some runtime ->
            runtime.Registry.native_review = Registry.Review_required
        | None -> false
      in
      Ok
        (Some
           {
             tool_name;
             call_id;
             payload = Registry.Function_payload { arguments };
             encrypted_function_args;
             native_call_retained =
               Registry.registered_tool registry tool_name <> None
               && retain_native_call ~native_review_required
                    ~mcp_has_encrypted_arguments:
                      (mcp_has_encrypted_arguments tool_name);
           })
  | Custom_tool_call_item { name; namespace; input; call_id } ->
      Ok
        (Some
           {
             tool_name =
               Spec.with_default_namespace
                 (match namespace with
                  | Some namespace -> Spec.namespaced namespace name
                  | None -> Spec.plain name);
             call_id;
             payload = Registry.Custom_payload { input };
             encrypted_function_args = None;
             native_call_retained = false;
           })
  | Tool_search_call_item
      { call_id = Some call_id; execution = "client"; arguments } -> (
      match Codex_tool_search.parse_tool_search_args arguments with
      | Ok _ ->
          Ok
            (Some
               {
                 tool_name = Spec.plain "tool_search";
                 call_id;
                 payload = Registry.Tool_search_payload { arguments };
                 encrypted_function_args = None;
                 native_call_retained = false;
               })
      | Error err -> Error (tool_search_parse_error err))
  | Tool_search_call_item _ | Other_item -> Ok None

(* Multi-agent V2 native review assignment (spec_plan.rs):
   spawn/send/followup/interrupt (stop in V3) register with
   the guardian native-history review when enabled, wait
   and list register plain trusted and never retain. *)
let multi_agent_v2_native_review ~guardian_native_history_enabled name =
  match name with
  | "spawn_agent" | "send_message" | "followup_task" | "interrupt_agent"
  | "stop_agent" ->
      if guardian_native_history_enabled then Registry.Review_required
      else Registry.Review_disabled
  | _ -> Registry.Review_disabled

(* Dynamic tool runtime (handlers/dynamic.rs +
   append_dynamic_tool_runtimes): defer_loading becomes
   Deferred exposure and is cleared from the advertised
   spec (exposure controls deferral; tool search restores
   the marker), a blank namespace description falls back
   to the default wording, dynamic tools support parallel
   calls, and registration is external (first wins). *)
type dynamic_function_tool = {
  dynamic_name : string;
  dynamic_description : string;
  dynamic_defer_loading : bool;
  dynamic_parameters : Spec.json_schema;
}

let dynamic_tool_runtime ?namespace_name ?namespace_description tool handle =
  let output_tool : Spec.responses_api_tool =
    {
      Spec.name = tool.dynamic_name;
      description = tool.dynamic_description;
      strict = false;
      defer_loading = None;
      parameters = tool.dynamic_parameters;
      output_schema = None;
    }
  in
  let tool_name, spec =
    match namespace_name with
    | Some namespace ->
        ( Spec.namespaced namespace tool.dynamic_name,
          Spec.Namespace
            {
              Spec.name = namespace;
              description =
                (match namespace_description with
                 | Some description when String.trim description <> "" ->
                     description
                 | _ -> Spec.default_namespace_description namespace);
              tools = [ Spec.Namespace_function output_tool ];
            } )
    | None -> (Spec.plain tool.dynamic_name, Spec.Function output_tool)
  in
  Registry.make_runtime
    ~exposure:
      (if tool.dynamic_defer_loading then Registry.Deferred
       else Registry.Direct)
    {
      Registry.tool_name;
      spec;
      supports_parallel_tool_calls = true;
      handle;
    }

let append_dynamic_tool_runtimes registry runtimes =
  List.iter
    (fun runtime -> ignore (Registry.register_runtime_external registry runtime))
    runtimes

(* Extension executor registration (append_extension_tool_
   executors): the adapter forwards name/spec/exposure/
   parallel from the executor and registers external, so
   the executor is model-visible at its own exposure and
   dispatchable by its exact namespaced name.  The web/run
   and imagegen gates stay with the spec-plan caller. *)
let append_extension_tool_runtime registry runtime =
  Registry.register_runtime_external registry runtime

(* tool_supports_parallel over the registry (router.rs):
   exact registered name only, Hidden forces false,
   unregistered is false. *)
let router_tool_supports_parallel registry (call : tool_call) =
  tool_supports_parallel
    ~registered_supports:
      (Registry.supports_parallel_tool_calls registry call.tool_name)

(* ============================================================ *)
(* Dispatch inner gate (router.rs)                              *)
(* ============================================================ *)

(* Only async messages require the code-mode-only dispatch
   restriction; other tools' exposure remains advertisement
   policy. The error names the code-mode name. *)
let requires_code_mode_error tool_name =
  Code_mode_tools.code_mode_name_for_tool_name tool_name
  ^ " requires code mode"

let code_mode_only_gate ~tool_mode ~source_is_code_mode ~registered
    ~is_builtin_async_send ~hidden_by_code_mode_only =
  tool_mode = Plan.Code_mode_only
  && (not source_is_code_mode)
  && registered && is_builtin_async_send && hidden_by_code_mode_only

(* Worker self-stop observation: send_message/post to a
   native agent tool registers the stop handle before
   dispatch so a pre-handler denial still reaches the
   worker; it fires unless the result is Ok with
   success_for_logging. *)
let worker_stop_observed ~tool_name ~is_native_agent_tool =
  (tool_name = "send_message" || tool_name = "post")
  && is_native_agent_tool

let worker_stop_fires ~result_ok ~success_for_logging =
  not (result_ok && success_for_logging)

(* Invocation construction: environments default empty at
   router level (handlers resolve their own), native_call
   forwarded, call_state only on the with_state entry. *)
type dispatch_entry =
  | Dispatch_with_code_mode_result (* call_state None *)
  | Dispatch_with_state (* call_state Some *)

(* ============================================================ *)
(* Registration metrics (router.rs)                             *)
(* ============================================================ *)

(* Recorded once per sampling request, before transport
   retries; registrations do not imply visibility;
   hosted tools excluded. One histogram per exposure with
   tool_mode + incremental_tools labels; count saturates
   at i64::MAX. *)
let exposure_metric_name = function
  | Registry.Direct -> "direct"
  | Registry.Direct_model_only -> "direct_model_only"
  | Registry.Deferred -> "deferred"
  | Registry.Deferred_model_only -> "deferred_model_only"
  | Registry.Code_mode_only -> "code_mode_only"
  | Registry.Hidden -> "hidden"

let registration_metric_exposures =
  [ Registry.Direct; Registry.Direct_model_only; Registry.Deferred;
    Registry.Deferred_model_only; Registry.Code_mode_only;
    Registry.Hidden ]

let count_exposures registry =
  List.map
    (fun exposure ->
      ( exposure_metric_name exposure,
        List.length
          (List.filter
             (fun (_, runtime) ->
               runtime.Registry.exposure = exposure)
             registry.Registry.entries) ))
    registration_metric_exposures

let incremental_tools_label incremental =
  if incremental then "true" else "false"

(* ============================================================ *)
(* built_tools (session/turn.rs)                                *)
(* ============================================================ *)

type tool_suggest_presentation =
  | Suggest_list_tool
  | Suggest_recommendation_context

type prepared_recommendations =
  | Prepared_endpoint of int (* candidate count *)
  | Prepared_legacy of bool (* auth present *)
  | Prepared_none

type suggest_candidates = {
  count : int;
  presentation : tool_suggest_presentation;
}

(* built_tools candidate selection: endpoint candidates
   always become RecommendationContext (even empty);
   legacy loads only when apps are enabled, filters for
   the client, empty becomes None, load error warns and
   becomes None; legacy without apps / no preparation is
   None. After build_tool_router, RecommendationContext
   candidates are inserted into the step store;
   ListTool candidates are not. *)
let suggest_candidates prepared ~apps_enabled ~legacy_loaded =
  match prepared with
  | Prepared_endpoint count ->
      Some { count; presentation = Suggest_recommendation_context }
  | Prepared_legacy _ when apps_enabled -> (
      match legacy_loaded with
      | Some count when count > 0 ->
          Some { count; presentation = Suggest_list_tool }
      | _ -> None)
  | Prepared_legacy _ | Prepared_none -> None

let suggest_inserted_into_step_store = function
  | Some { presentation = Suggest_recommendation_context; _ } -> true
  | _ -> false

let legacy_suggest_warn err =
  "failed to load discoverable tool suggestions: " ^ err

type built_tools_step =
  | Built_load_suggestions
  | Built_build_router
  | Built_insert_candidates
  | Built_wrap_arc

let built_tools_steps ~insert_candidates =
  [ Built_load_suggestions; Built_build_router ]
  @ (if insert_candidates then [ Built_insert_candidates ] else [])
  @ [ Built_wrap_arc ]

(* ============================================================ *)
(* build_prompt tools filter (session/turn.rs)                  *)
(* ============================================================ *)

(* Without top-level instructions only hosted WebSearch
   specs ride the prompt (they still require top-level
   Responses configuration); with instructions the full
   model-visible set does. parallel_tool_calls is always
   true; output_schema_strict is false only for basic
   (guardian) session sources. *)
let prompt_tools ~top_level_instructions_present specs =
  if top_level_instructions_present then specs
  else
    List.filter
      (function Spec.Web_search _ -> true | _ -> false)
      specs

let prompt_parallel_tool_calls = true

let prompt_output_schema_strict ~basic_session_source =
  not basic_session_source

(* inference_tools_changed: previous set replaced
   atomically (poisoned lock recovered); first call is
   never a change; equality is full spec equality. *)
let inference_tools_changed ~previous ~current =
  match previous with
  | None -> false
  | Some previous -> previous <> current

(* ============================================================ *)
(* handle_output_item_done, tool branches                        *)
(* (stream_events_utils.rs)                                     *)
(* ============================================================ *)

(* Tool-call branch order: call_trace received
   (ModelTurn receipt), accept mailbox delivery for the
   current turn, info log, record completed response item,
   build the dispatch future, needs_follow_up = true.
   Dispatch gate: allowed && token not cancelled runs the
   runtime; otherwise an immediately-ready
   aborted_before_dispatch response (file_backed_tool_
   audio false). AfterCompleteResponse mode rechecks
   admission under the active-turn lock: running turn with
   no pending user input and preempt not cancelled. *)
type output_item_step =
  | Output_trace_received
  | Output_accept_mailbox
  | Output_log_tool_call
  | Output_record_item
  | Output_build_future
  | Output_needs_follow_up

let tool_call_branch_steps =
  [ Output_trace_received; Output_accept_mailbox;
    Output_log_tool_call; Output_record_item; Output_build_future;
    Output_needs_follow_up ]

let aborted_before_dispatch_message = "aborted before dispatch"

type dispatch_admission =
  | Admit_run
  | Admit_aborted_before_dispatch

let dispatch_admission ~allowed ~cancelled =
  if allowed && not cancelled then Admit_run
  else Admit_aborted_before_dispatch

let after_complete_allowed ~running ~pending_user_input
    ~preempt_cancelled =
  running && (not pending_user_input) && not preempt_cancelled

(* Non-tool branch: observe_non_dispatched_call, finalize,
   record with finalized facts. Error branch
   (RespondToModel / FailedBeforeExecution / Blocked):
   observe, record item, record a FunctionCallOutput with
   EMPTY call_id and the message as text, needs_follow_up.
   Fatal propagates as CodexErr::Fatal. *)
type output_branch =
  | Branch_tool_call
  | Branch_non_tool
  | Branch_error_response of string (* empty call_id output *)
  | Branch_fatal of string

let output_branch_of_build = function
  | Built_call _ -> Branch_tool_call
  | Built_none -> Branch_non_tool
  | Built_respond_to_model message -> Branch_error_response message

let error_branch_call_id = ""
let error_branch_needs_follow_up = true

(* ============================================================ *)
(* Sampling loop tools wiring (session/turn.rs)                 *)
(* ============================================================ *)

(* run_sampling_request: fresh ToolCallRuntime per request;
   code-mode worker started for the turn (guard held);
   registration metrics recorded once with incremental =
   top_level_instructions.is_none(); per attempt the
   sampling step context is rebuilt (sampled_through_
   sequence, native realtime origin, worker_self_stop only
   for multi-agent v3) and swapped into the runtime --
   a yielded cell retains its issuing attempt across
   retries. *)
type sampling_wiring_step =
  | Sampling_new_runtime
  | Sampling_start_code_mode_worker
  | Sampling_top_level_instructions
  | Sampling_record_metrics
  | Sampling_attempt_loop

let sampling_wiring_steps =
  [ Sampling_new_runtime; Sampling_start_code_mode_worker;
    Sampling_top_level_instructions; Sampling_record_metrics;
    Sampling_attempt_loop ]

let registration_incremental ~top_level_instructions_present =
  not top_level_instructions_present

let worker_self_stop_present ~multi_agent_v3 = multi_agent_v3

(* try_run_sampling_request tools state: in_flight is
   FuturesOrdered (completion observed in call order,
   execution concurrent); completed_tools buffers outputs
   drained while stopping; analytics tool call ids capped
   at 256 per response; one active argument-diff consumer
   (custom tool calls only, replaced/cleared per item). *)
let max_analytics_tool_call_ids = 256

let analytics_id_recorded ~already_recorded ~has_call_id =
  has_call_id && already_recorded < max_analytics_tool_call_ids

type analytics_id_source =
  | Analytics_function_or_custom (* call_id *)
  | Analytics_tool_search_or_local_shell (* optional call_id *)
  | Analytics_web_search_or_image (* item id *)
  | Analytics_none

(* OutputItemAdded diff consumer: only when not draining
   for mailbox and the item is a CustomToolCall; a
   FunctionCall clears it; other items leave it. At
   OutputItemDone the consumer is taken and finish()
   events are sent before handling the item. *)
type diff_consumer_action =
  | Diff_create
  | Diff_clear
  | Diff_leave
  | Diff_finish_and_send

let diff_consumer_on_added ~draining_for_mailbox ~item =
  match item with
  | Item_custom_tool_call when not draining_for_mailbox -> Diff_create
  | Item_function_call -> Diff_clear
  | _ -> Diff_leave

(* OutputItemDone tools order: saw_output, between_items,
   guardian probe matched by item id, reserve assistant
   order, analytics id, diff consumer finish, plan-mode
   handling, source response id init (function/custom
   only, supported id), runtime clone with probe applied
   via Arc::make_mut, mailbox drain cancels the item
   token, handle_output_item_done, push tool future to
   in_flight, record last agent message, OR needs_follow_
   up, mailbox preemption check. *)
type item_done_step =
  | Done_mark_saw_output
  | Done_guardian_probe
  | Done_reserve_order
  | Done_analytics_id
  | Done_diff_finish
  | Done_plan_mode
  | Done_source_response_id
  | Done_clone_runtime
  | Done_drain_cancel
  | Done_handle_item
  | Done_push_in_flight
  | Done_record_message
  | Done_or_follow_up
  | Done_mailbox_preempt_check

let item_done_steps =
  [ Done_mark_saw_output; Done_guardian_probe; Done_reserve_order;
    Done_analytics_id; Done_diff_finish; Done_plan_mode;
    Done_source_response_id; Done_clone_runtime; Done_drain_cancel;
    Done_handle_item; Done_push_in_flight; Done_record_message;
    Done_or_follow_up; Done_mailbox_preempt_check ]

(* Mailbox preemption after an item: only assistant
   Commentary/PartialAnswer messages and Reasoning items
   preempt; never while interrupt-cancelled or already
   draining, never with DeferMailboxPreemption, only when
   mail is actually queued. Effect: drain interrupt (lite
   models with interrupt handle) or consumer_dropped
   cancel; draining_for_mailbox set; later tools receive
   the denial via the cancelled item token. *)
type preempt_item =
  | Preempt_commentary_or_partial
  | Preempt_reasoning
  | Preempt_other

let mailbox_preempts ~item ~interrupt_cancelled ~draining
    ~defer_feature ~mail_queued =
  (match item with
   | Preempt_commentary_or_partial | Preempt_reasoning -> true
   | Preempt_other -> false)
  && (not interrupt_cancelled) && (not draining)
  && (not defer_feature) && mail_queued

type preempt_effect = Preempt_drain_interrupt | Preempt_drop_consumer

let preempt_effect ~use_responses_lite ~has_interrupt
    ~settlement_started =
  if use_responses_lite && has_interrupt && not settlement_started
  then Preempt_drain_interrupt
  else Preempt_drop_consumer

(* Stopping tools at an interrupt boundary: first
   cancellation sets stopping_tools; in-flight outputs are
   driven and buffered into completed_tools (recorded
   after the retained item); between items the turn
   aborts immediately. *)
type stopping_state =
  | Stopping_no
  | Stopping_draining_in_flight
  | Stopping_abort_between_items

let stopping_transition ~interrupt_at_boundary ~between_items
    ~already_stopping =
  if not interrupt_at_boundary then Stopping_no
  else if between_items then Stopping_abort_between_items
  else if already_stopping then Stopping_draining_in_flight
  else Stopping_draining_in_flight

(* Completion: response_completed with no accepted
   resampling output ends the loop; needs_follow_up ORs
   mailbox preemption rechecked at the boundary; lineage
   Completed / InterruptedContinuation (only when a drain
   was requested and follow-up is needed) / None. *)
type sample_lineage =
  | Lineage_completed
  | Lineage_interrupted_continuation
  | Lineage_none

let sample_lineage ~terminal ~requested_drain ~needs_follow_up =
  match terminal with
  | Some false -> Lineage_completed
  | Some true when requested_drain && needs_follow_up ->
      Lineage_interrupted_continuation
  | Some true | None -> Lineage_none

(* drain_in_flight: completed_tools chained before
   in_flight, each output recorded as step items under
   the tool cancellation token; a failed future is
   error_or_panic with this wording. Token-count event
   waits until pending tools resolve. *)
let drain_failure_message err =
  "in-flight tool future failed during drain: " ^ err

type drain_step =
  | Drain_begin_tool_blocking
  | Drain_completed_then_in_flight
  | Drain_record_each
  | Drain_token_count_after

let drain_steps =
  [ Drain_begin_tool_blocking; Drain_completed_then_in_flight;
    Drain_record_each; Drain_token_count_after ]

let drain_needed ~in_flight_empty ~completed_empty =
  not (in_flight_empty && completed_empty)

(* Retry tools aspects: saw_output marks lineage unknown
   and clears predecessor; SamplingInterrupt + cancelled
   tool token aborts before error classification; can_retry
   is false when preempted or draining for mailbox;
   preempt/drain converts a retryable failure into a
   needs_follow_up result instead of an error. *)
let can_retry_sampling ~preempt_cancelled ~draining_for_mailbox =
  (not preempt_cancelled) && not draining_for_mailbox

type retry_outcome =
  | Retry_continue
  | Retry_follow_up_result
  | Retry_propagate

let retry_outcome ~preempt_cancelled ~draining_for_mailbox
    ~retry_ok =
  if preempt_cancelled || (draining_for_mailbox && retry_ok) then
    Retry_follow_up_result
  else if retry_ok then Retry_continue
  else Retry_propagate
