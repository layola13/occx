(* Completeness deepening round 11 (2026-12-24, tools line):
   registry-only shallow surface, next layer.  Word-boundary
   census (CamelCase name or acronym-aware snake_case token;
   registry/selftest text excluded) over the 18 owning
   crates, test files / *_tests mods / cfg(test) mods /
   bin test servers excluded: the private struct/enum layer
   is 173 occurrences absent (struct 140, enum 33), and the
   pub / pub-restricted leftovers are 18 (pub struct 6, pub
   fn 2, pub(crate) fn 9, pub(crate) const 1).  This module
   bodies all 191 occurrences: core/tools 66, core/
   unified_exec 6, tools 2, codex-mcp 39, rmcp-client 34,
   apply-patch 3, file-system 2, file-search 3, file-watcher
   3, exec-server-protocol 1, code-mode 6, code-mode-host 4,
   code-mode-protocol 2, code-mode-runtime 6, shell-command
   4, execpolicy 2, git-utils 3, ext/goal 5.  Field order,
   serde tags/renames/skip rules, defaults, deny_unknown_
   fields, guard drop semantics and error wording are
   upstream-verbatim (codex 52baeae); host-owned effects
   (sessions, channels, spans, process handles, futures)
   are type parameters or callbacks.  Remaining private
   layer after this round: fn only (629 by this census;
   1,166 by the round-10 ledger, whose fn denominator this
   census does not reproduce -- see COVERAGE.md).
   ococ overlap: registered only, no replacement. *)
module Json = Codex_json
let bodied_occurrences = 191
let opt_field name = function
  | None -> []
  | Some value -> [ (name, value) ]
let json_string_opt = function
  | None -> None
  | Some value -> Some (Json.String value)
let json_int_opt = function
  | None -> None
  | Some value -> Some (Json.Int value)

(* ---- core/tools context.rs: UnifiedExecCodeModeResult ---- *)
type unified_exec_code_mode_result = {
  uecmr_chunk_id : string option;
  uecmr_wall_time_seconds : float;
  uecmr_exit_code : int option;
  uecmr_session_id : int option;
  uecmr_original_token_count : int option;
  uecmr_output : string;
}
(* Serialize derive: skip_serializing_if = Option::is_none on
   every Option field, declaration order preserved. *)
let unified_exec_code_mode_result_to_json result =
  Json.Object
    (opt_field "chunk_id" (json_string_opt result.uecmr_chunk_id)
     @ [ ("wall_time_seconds", Json.Float result.uecmr_wall_time_seconds) ]
     @ opt_field "exit_code" (json_int_opt result.uecmr_exit_code)
     @ opt_field "session_id" (json_int_opt result.uecmr_session_id)
     @ opt_field "original_token_count"
         (json_int_opt result.uecmr_original_token_count)
     @ [ ("output", Json.String result.uecmr_output) ])

(* ---- core/tools events.rs: ExecCommandInput,
   ExecCommandResult ---- *)
type ('parsed_cmd, 'source, 'plugin_attribution) exec_command_input = {
  eci_command : string list;
  eci_cwd : string;
  eci_parsed_cmd : 'parsed_cmd list;
  eci_source : 'source;
  eci_interaction_input : string option;
  eci_process_id : string option;
  eci_plugin_attribution : 'plugin_attribution option;
}
type 'status exec_command_result = {
  ecr_aggregated_output : string;
  ecr_exit_code : int;
  ecr_duration_ms : int;
  ecr_status : 'status;
}

(* ---- core/tools executed_tool_calls.rs:
   RetainedResultBodies, ExecutedToolCallRecorderState,
   RetainedToolCalls, RecordedCell ---- *)
type 'body retained_result_bodies = {
  mutable rrb_by_id : (string * 'body) list;
  mutable rrb_bytes : int;
}
let retained_result_bodies_default () =
  { rrb_by_id = []; rrb_bytes = 0 }
(* Insert replaces any previous body under the id and keeps
   [bytes] as the sum of the retained body sizes. *)
let retained_result_bodies_insert bodies ~id ~size body =
  let kept =
    List.filter (fun (existing, _) -> existing <> id) bodies.rrb_by_id
  in
  bodies.rrb_by_id <- (id, body) :: kept;
  bodies.rrb_bytes <- bodies.rrb_bytes + size
let retained_result_bodies_remove bodies ~id ~size =
  bodies.rrb_by_id <-
    List.filter (fun (existing, _) -> existing <> id) bodies.rrb_by_id;
  bodies.rrb_bytes <- max 0 (bodies.rrb_bytes - size)
type ('direct_call, 'cell, 'retained, 'seen_ids)
  executed_tool_call_recorder_state = {
  mutable etcrs_include_general_metadata : bool;
  (* Disabling drops this lifetime, permanently invalidating
     prepared Direct records. *)
  mutable etcrs_recording_alive : bool;
  etcrs_direct_calls : (string * 'direct_call) list ref;
  mutable etcrs_body_turn_alive : bool;
  etcrs_cells : (string * 'cell) list ref;
  etcrs_output_cells : (string * string) list ref;
  etcrs_retained_calls : (string * string * 'retained) list ref;
  mutable etcrs_pending_nested_calls : int;
  etcrs_seen_ids : 'seen_ids;
  (* Keep nested IDs separate so this conservative filter
     cannot change existing completeness. *)
  etcrs_seen_nested_ids : 'seen_ids;
  mutable etcrs_can_prove_wait_completion : bool;
  etcrs_pending_wrapper_origins : string list ref;
}
let executed_tool_call_recorder_state_default ~seen_ids
    ~seen_nested_ids =
  { etcrs_include_general_metadata = false;
    etcrs_recording_alive = true;
    etcrs_direct_calls = ref [];
    etcrs_body_turn_alive = false;
    etcrs_cells = ref [];
    etcrs_output_cells = ref [];
    etcrs_retained_calls = ref [];
    etcrs_pending_nested_calls = 0;
    etcrs_seen_ids = seen_ids;
    etcrs_seen_nested_ids = seen_nested_ids;
    etcrs_can_prove_wait_completion = false;
    etcrs_pending_wrapper_origins = ref [] }
let executed_tool_call_recorder_disable_recording state =
  state.etcrs_recording_alive <- false
type 'call retained_tool_calls = {
  mutable rtc_output_item_id : string option;
  mutable rtc_calls : 'call list;
  mutable rtc_complete : bool;
  mutable rtc_cell_id : string option;
  mutable rtc_runtime_cell_id : string option;
  (* Invocation IDs stay local and are retained only with
     their original output's calls. *)
  mutable rtc_call_index_by_id : (string * int) list;
  (* Track newly backfilled metadata separately from
     pre-existing observations. *)
  mutable rtc_truncated_call_index_by_id : (string * int) list;
  mutable rtc_late_truncated_indices : int list;
  mutable rtc_result_metadata_updated : bool;
}
let retained_tool_calls_default () =
  { rtc_output_item_id = None;
    rtc_calls = [];
    rtc_complete = false;
    rtc_cell_id = None;
    rtc_runtime_cell_id = None;
    rtc_call_index_by_id = [];
    rtc_truncated_call_index_by_id = [];
    rtc_late_truncated_indices = [];
    rtc_result_metadata_updated = false }
(* Appending indexes the call by invocation id at its
   position; the first index for an id wins. *)
let retained_tool_calls_push retained ~call_id call =
  let index = List.length retained.rtc_calls in
  retained.rtc_calls <- retained.rtc_calls @ [ call ];
  if not (List.mem_assoc call_id retained.rtc_call_index_by_id) then
    retained.rtc_call_index_by_id <-
      (call_id, index) :: retained.rtc_call_index_by_id;
  index
type ('call, 'completion) recorded_cell = {
  mutable rc_output_item_id : string option;
  mutable rc_pending_calls : (string * 'call) list;
  mutable rc_completion : 'completion;
  mutable rc_originating_call_id : string option;
  mutable rc_truncated_metadata_binding_valid : bool;
  mutable rc_observed_truncated_call : bool;
  mutable rc_dispatch_closed : bool;
}

(* ---- core/tools network_approval.rs:
   NetworkApprovalProxy, PendingHostApprovalKey,
   ActiveNetworkApprovalCall, ActiveNetworkApprovalAttribution,
   NetworkRequestAttribution, NetworkApprovalCallState,
   PendingNetworkApprovals ---- *)
type 'proxy network_approval_proxy = {
  nap_proxy : 'proxy;
  (* Only an executor-owned remote proxy can drain its
     decisions.  A shared listener can also attribute
     untagged traffic to this execution, even after a config
     refresh. *)
  nap_shared_ingress_for_remote : bool ref option;
}
let network_approval_proxy_can_drain proxy =
  match proxy.nap_shared_ingress_for_remote with
  | Some _ -> true
  | None -> false
type 'host pending_host_approval_key = {
  phak_host : 'host;
  phak_turn_id : string;
  phak_execution_id : string option;
}
type ('trigger, 'tool_name, 'permission_profile, 'environments)
  active_network_approval_call = {
  anac_registration_id : string;
  anac_turn_id : string;
  anac_root_turn_id : string option;
  anac_trigger : 'trigger;
  anac_tool_name : 'tool_name;
  anac_command : string;
  anac_environment_id : string;
  anac_permission_profile : 'permission_profile;
  anac_environments : 'environments;
  anac_cancelled : bool ref;
}
type 'call active_network_approval_attribution =
  | Attribution_none
  | Attribution_single of 'call
  | Attribution_ambiguous
let active_network_approval_attribution_of_calls = function
  | [] -> Attribution_none
  | [ call ] -> Attribution_single call
  | _ :: _ :: _ -> Attribution_ambiguous
type 'call network_request_attribution = {
  nra_owner_call : 'call option;
  nra_environment_id : string option;
  (* Only a verified execution tag establishes the action's
     root. *)
  nra_reviewed_action_root_turn_id : string option;
}
type 'call network_approval_call_state = {
  mutable nacs_active_calls : (string * 'call) list;
  mutable nacs_call_outcomes : (string * string) list;
}
let network_approval_call_state_default () =
  { nacs_active_calls = []; nacs_call_outcomes = [] }
(* IndexMap insert keeps first-insertion order for an
   existing key while replacing its value. *)
let network_approval_call_state_register state ~registration_id call =
  if List.mem_assoc registration_id state.nacs_active_calls then
    state.nacs_active_calls <-
      List.map
        (fun (id, existing) ->
          if id = registration_id then (id, call) else (id, existing))
        state.nacs_active_calls
  else
    state.nacs_active_calls <-
      state.nacs_active_calls @ [ (registration_id, call) ]
let network_approval_call_state_finish state ~registration_id ~outcome =
  state.nacs_active_calls <-
    List.filter
      (fun (id, _) -> id <> registration_id)
      state.nacs_active_calls;
  state.nacs_call_outcomes <-
    (registration_id, outcome)
    :: List.remove_assoc registration_id state.nacs_call_outcomes
type ('key, 'pending, 'host, 'semaphore) pending_network_approvals = {
  mutable pna_executions : ('key * 'pending) list;
  mutable pna_manual_prompts : ('host * 'semaphore) list;
}
let pending_network_approvals_default () =
  { pna_executions = []; pna_manual_prompts = [] }

(* ---- core/tools parallel.rs: DirectToolTiming ---- *)
type ('gate, 'batch) direct_tool_timing = {
  dtt_gate : 'gate;
  dtt_batch : 'batch;
}

(* ---- core/tools registry.rs: RESERVED_EXTERNAL_TOOL_NAMES,
   PostToolUseFeedbackOutput, register_trusted_with_exposure,
   register_trusted_with_native_review, prepend_trusted,
   register_external, record_collision, mcp_namespaces,
   deferred_tool_namespaces, dispatch_any_with_state ---- *)
let reserved_external_tool_names = [ "exec_command"; "shell_command" ]
type ('original, 'model_visible) post_tool_use_feedback_output = {
  ptfo_original : 'original;
  ptfo_model_visible : 'model_visible;
}
(* The registry machine below is the decision sequence of
   the pub(crate) registration methods over an ordered tool
   table; runtime/spec preparation and error_or_panic are
   host callbacks.  A tool name is (namespace option, name)
   with the default namespace already applied upstream. *)
type 'tool private_tool_registry = {
  mutable ptr_tools : ((string option * string) * 'tool) list;
  mutable ptr_first_collision : (string option * string) option;
  ptr_policy_allows : string option * string -> bool;
  ptr_error_or_panic : string -> unit;
}
let private_tool_registry_create ~policy_allows ~error_or_panic =
  { ptr_tools = [];
    ptr_first_collision = None;
    ptr_policy_allows = policy_allows;
    ptr_error_or_panic = error_or_panic }
let record_collision registry tool_name =
  match registry.ptr_first_collision with
  | Some _ -> ()
  | None -> registry.ptr_first_collision <- Some tool_name
let register_trusted_with_native_review registry ~tool_name ~prepare
    ~native_review ~set_native_review ~set_trusted =
  if registry.ptr_policy_allows tool_name then begin
    let tool = prepare () in
    set_native_review tool native_review;
    set_trusted tool true;
    if List.mem_assoc tool_name registry.ptr_tools then
      registry.ptr_error_or_panic
        (Printf.sprintf "tool %s already registered"
           (match tool_name with
            | None, name -> name
            | Some namespace, name -> namespace ^ "__" ^ name))
    else registry.ptr_tools <- registry.ptr_tools @ [ (tool_name, tool) ]
  end
let register_trusted_with_exposure registry ~tool_name ~prepare
    ~set_native_review ~set_trusted =
  register_trusted_with_native_review registry ~tool_name ~prepare
    ~native_review:"disabled" ~set_native_review ~set_trusted
let prepend_trusted registry ~tool_name ~prepare ~set_trusted =
  if registry.ptr_policy_allows tool_name then
    if List.mem_assoc tool_name registry.ptr_tools then begin
      registry.ptr_error_or_panic
        (Printf.sprintf "tool %s already registered"
           (match tool_name with
            | None, name -> name
            | Some namespace, name -> namespace ^ "__" ^ name))
    end
    else begin
      let tool = prepare () in
      set_trusted tool true;
      registry.ptr_tools <- (tool_name, tool) :: registry.ptr_tools
    end
(* register_external delegates to the exposure variant:
   policy gate, reserved default-namespace names skipped
   (collision recorded only when already registered), then
   vacant insert wins / occupied records first collision. *)
let register_external_with_exposure registry ~tool_name ~prepare =
  if not (registry.ptr_policy_allows tool_name) then false
  else
    match tool_name with
    | None, name when List.mem name reserved_external_tool_names ->
        if List.mem_assoc tool_name registry.ptr_tools then
          record_collision registry tool_name;
        false
    | _ ->
        if List.mem_assoc tool_name registry.ptr_tools then begin
          record_collision registry tool_name;
          false
        end
        else begin
          registry.ptr_tools <-
            registry.ptr_tools @ [ (tool_name, prepare ()) ];
          true
        end
let register_external registry ~tool_name ~exposure:_ ~prepare =
  register_external_with_exposure registry ~tool_name ~prepare
(* mcp_namespaces: (server name, callable namespace) for
   tools carrying both. *)
let mcp_namespaces registry ~mcp_server_name =
  List.filter_map
    (fun ((namespace, _name), tool) ->
      match (mcp_server_name tool, namespace) with
      | Some server, Some namespace -> Some (server, namespace)
      | _ -> None)
    registry.ptr_tools
(* deferred_tool_namespaces: deferred, non-default-namespace
   tools contribute their namespace description; the first
   non-empty description per namespace wins, result is a
   BTreeMap (sorted by namespace). *)
let deferred_tool_namespaces registry ~is_deferred
    ~namespace_description =
  let namespaces = ref [] in
  List.iter
    (fun ((namespace, _name), tool) ->
      match namespace with
      | None -> ()
      | Some namespace ->
          if is_deferred tool then begin
            let existing =
              match List.assoc_opt namespace !namespaces with
              | Some description -> description
              | None -> ""
            in
            if String.trim existing = "" then begin
              let description = namespace_description tool in
              if String.trim description <> "" then
                namespaces :=
                  (namespace, description)
                  :: List.remove_assoc namespace !namespaces
              else if not (List.mem_assoc namespace !namespaces) then
                namespaces := (namespace, "") :: !namespaces
            end
          end)
    registry.ptr_tools;
  List.sort (fun (a, _) (b, _) -> String.compare a b) !namespaces
(* dispatch_any_with_state admission sequence: standalone
   dispatch reserves the invocation id first (no outer task
   to reserve it), the active turn's tool_calls counter is
   saturating-incremented under cancellation, then the
   registered tool is looked up.  The dispatch body itself
   is the host callback. *)
let dispatch_any_with_state registry ~tool_name ~has_call_state
    ~reserve ~increment_tool_calls ~dispatch =
  let reservation =
    if has_call_state then Ok ()
    else reserve ()
  in
  match reservation with
  | Error _ as error -> error
  | Ok () -> begin
      increment_tool_calls ();
      match List.assoc_opt tool_name registry.ptr_tools with
      | None -> Error tool_name
      | Some tool -> dispatch tool
    end
(* core/tools router.rs deferred_tool_namespaces delegates
   straight to the registry. *)
let router_deferred_tool_namespaces registry ~is_deferred
    ~namespace_description =
  deferred_tool_namespaces registry ~is_deferred ~namespace_description

(* ---- core/tools code_mode/delegate.rs: CellDispatchGate,
   CoreTurnHost; wait_handler.rs: ExecWaitArgs ---- *)
type ('yielded, 'origin) cell_dispatch_gate = {
  mutable cdg_yielded : 'yielded option;
  cdg_ready : bool ref;
  (* Callbacks may create the gate before exec attaches its
     origin.  None means no origin is attached; Some retains
     the original item and window across waits, even if the
     best-effort item lookup found no ID. *)
  mutable cdg_originating_call : 'origin option;
}
type ('session, 'tool_runtime) core_turn_host = {
  cth_session : 'session;
  cth_tool_runtime : 'tool_runtime;
}
type exec_wait_args = {
  ewa_cell_id : string;
  ewa_yield_time_ms : int;
  ewa_max_tokens : int option;
  ewa_terminate : bool;
}
let default_wait_yield_time_ms = 10_000
let exec_wait_args_of_json json =
  match Json.member "cell_id" json with
  | Some (Json.String cell_id) ->
      Ok
        { ewa_cell_id = cell_id;
          ewa_yield_time_ms =
            (match Json.member "yield_time_ms" json with
             | Some (Json.Int ms) -> ms
             | _ -> default_wait_yield_time_ms);
          ewa_max_tokens =
            (match Json.member "max_tokens" json with
             | Some (Json.Int tokens) -> Some tokens
             | _ -> None);
          ewa_terminate =
            (match Json.member "terminate" json with
             | Some (Json.Bool terminate) -> terminate
             | _ -> false) }
  | _ -> Error "missing field `cell_id`"

(* ---- core/tools handlers: ApplyPatchHandler,
   ApplyPatchArgumentDiffConsumer, CurrentTimeOutput,
   CoreTurnItemEmitter, GetContextRemainingOutput,
   ListAgentModelsArgs, ResourceOperation, ResourceWithServer,
   DeferredResourceServer, ListResourcesPayload,
   ListResourceTemplatesPayload, ReadResourcePayload,
   ResourceToolOutput, ToolEnvironmentArgs,
   RequestPermissionsHandler,
   RequestPermissionsEnvironmentArgs,
   RecommendedPluginInstallArgs, RequestUserInputHandler,
   RequestUserInputAsyncArgs, SendMessageToUserAsyncArgs,
   CachedToolSearchHandler, ToolSearchSource,
   TerminalSessionArgs, ExecCommandWorkdirArgs,
   ViewImageHandler, WaitForEnvironmentArgs ---- *)
type apply_patch_handler = { aph_multi_environment : bool }
let apply_patch_handler_default = { aph_multi_environment = false }
type ('parser, 'pending) apply_patch_argument_diff_consumer = {
  mutable apadc_parser : 'parser;
  mutable apadc_last_sent_at_ms : int option;
  mutable apadc_pending : 'pending option;
}
let apply_patch_argument_diff_consumer_default parser =
  { apadc_parser = parser;
    apadc_last_sent_at_ms = None;
    apadc_pending = None }
type 'reminder current_time_output = { cto_reminder : 'reminder }
type ('session, 'turn) core_turn_item_emitter = {
  ctie_session : 'session option;
  ctie_turn : 'turn option;
}
type get_context_remaining_output = {
  gcro_tokens_left : int option;
}
(* deny_unknown_fields empty struct: any field is an error. *)
type list_agent_models_args = unit
let list_agent_models_args_of_json = function
  | Json.Object [] -> Ok ()
  | Json.Object ((field, _) :: _) ->
      Error (Printf.sprintf "unknown field `%s`" field)
  | _ -> Error "expected object"
type resource_operation = Resource_list | Resource_read
let resource_operation_to_string = function
  | Resource_list -> "list"
  | Resource_read -> "read"
type 'resource resource_with_server = {
  rws_server : string;
  rws_environment_id : string option;
  (* serde(flatten) *)
  rws_resource : 'resource;
}
let resource_with_server_to_json to_json value =
  match to_json value.rws_resource with
  | Json.Object fields ->
      Json.Object
        ([ ("server", Json.String value.rws_server) ]
         @ opt_field "environment_id"
             (json_string_opt value.rws_environment_id)
         @ fields)
  | other -> other
(* serde(untagged): bare string, or {server, environment_id}. *)
type deferred_resource_server =
  | Deferred_unscoped of string
  | Deferred_scoped of { drs_server : string; drs_environment_id : string }
let deferred_resource_server_to_json = function
  | Deferred_unscoped server -> Json.String server
  | Deferred_scoped { drs_server; drs_environment_id } ->
      Json.Object
        [ ("server", Json.String drs_server);
          ("environment_id", Json.String drs_environment_id) ]
(* rename_all = camelCase, environment_id explicitly kept
   snake_case, skip None / empty deferred_servers. *)
type 'resource list_resources_payload = {
  lrp_server : string option;
  lrp_environment_id : string option;
  lrp_resources : 'resource resource_with_server list;
  lrp_next_cursor : string option;
  lrp_deferred_servers : deferred_resource_server list;
}
let list_resources_payload_to_json resource_to_json payload =
  Json.Object
    (opt_field "server" (json_string_opt payload.lrp_server)
     @ opt_field "environment_id"
         (json_string_opt payload.lrp_environment_id)
     @ [ ( "resources",
           Json.Array
             (List.map
                (resource_with_server_to_json resource_to_json)
                payload.lrp_resources) ) ]
     @ opt_field "nextCursor" (json_string_opt payload.lrp_next_cursor)
     @ (if payload.lrp_deferred_servers = [] then []
        else
          [ ( "deferredServers",
              Json.Array
                (List.map deferred_resource_server_to_json
                   payload.lrp_deferred_servers) ) ]))
type 'template list_resource_templates_payload = {
  lrtp_server : string option;
  lrtp_environment_id : string option;
  lrtp_resource_templates : 'template resource_with_server list;
  lrtp_next_cursor : string option;
  lrtp_deferred_servers : deferred_resource_server list;
}
let list_resource_templates_payload_to_json template_to_json payload =
  Json.Object
    (opt_field "server" (json_string_opt payload.lrtp_server)
     @ opt_field "environment_id"
         (json_string_opt payload.lrtp_environment_id)
     @ [ ( "resourceTemplates",
           Json.Array
             (List.map
                (resource_with_server_to_json template_to_json)
                payload.lrtp_resource_templates) ) ]
     @ opt_field "nextCursor" (json_string_opt payload.lrtp_next_cursor)
     @ (if payload.lrtp_deferred_servers = [] then []
        else
          [ ( "deferredServers",
              Json.Array
                (List.map deferred_resource_server_to_json
                   payload.lrtp_deferred_servers) ) ]))
type 'result read_resource_payload = {
  rrp_server : string;
  rrp_environment_id : string option;
  rrp_uri : string;
  (* serde(flatten) *)
  rrp_result : 'result;
}
let read_resource_payload_to_json result_to_json payload =
  match result_to_json payload.rrp_result with
  | Json.Object fields ->
      Json.Object
        ([ ("server", Json.String payload.rrp_server) ]
         @ opt_field "environment_id"
             (json_string_opt payload.rrp_environment_id)
         @ [ ("uri", Json.String payload.rrp_uri) ]
         @ fields)
  | other -> other
type 'bounded resource_tool_output = {
  rto_full : string;
  rto_bounded : 'bounded;
}
type tool_environment_args = {
  tea_environment_id : string option;
}
let tool_environment_args_of_json json =
  { tea_environment_id =
      (match Json.member "environment_id" json with
       | Some (Json.String id) -> Some id
       | _ -> None) }
type request_permissions_handler = {
  rph_per_environment_context : bool;
}
let request_permissions_handler_default =
  { rph_per_environment_context = false }
type request_permissions_environment_args = {
  rpea_environment_id : string option;
}
(* serde alias = "environmentId". *)
let request_permissions_environment_args_of_json json =
  let pick name =
    match Json.member name json with
    | Some (Json.String id) -> Some id
    | _ -> None
  in
  { rpea_environment_id =
      (match pick "environment_id" with
       | Some _ as id -> id
       | None -> pick "environmentId") }
type recommended_plugin_install_args = {
  rpia_plugin_id : string;
  rpia_suggest_reason : string;
}
(* plugin_id carries serde alias = "tool_id". *)
let recommended_plugin_install_args_of_json json =
  let plugin_id =
    match Json.member "plugin_id" json with
    | Some (Json.String id) -> Some id
    | _ -> (
        match Json.member "tool_id" json with
        | Some (Json.String id) -> Some id
        | _ -> None)
  in
  match (plugin_id, Json.member "suggest_reason" json) with
  | Some plugin_id, Some (Json.String suggest_reason) ->
      Ok { rpia_plugin_id = plugin_id; rpia_suggest_reason = suggest_reason }
  | None, _ -> Error "missing field `plugin_id`"
  | _, _ -> Error "missing field `suggest_reason`"
type 'mode request_user_input_handler = {
  ruih_available_modes : 'mode list;
}
type 'question request_user_input_async_args = {
  ruiaa_questions : 'question list;
}
type send_message_to_user_async_args = {
  smtua_message : string;
}
let send_message_to_user_async_args_of_json = function
  | Json.Object fields -> (
      match List.assoc_opt "message" fields with
      | Some (Json.String message) ->
          if
            List.exists
              (fun (field, _) -> field <> "message")
              fields
          then Error "unknown field"
          else Ok { smtua_message = message }
      | _ -> Error "missing field `message`")
  | _ -> Error "expected object"
type ('handler, 'source) cached_tool_search_handler = {
  ctsh_handler : 'handler;
  ctsh_sources : 'source list;
}
type ('runtime, 'info) tool_search_source =
  | Tool_search_immutable of 'runtime option
  | Tool_search_dynamic of 'info
type terminal_session_args = { tsa_session_id : int }
let terminal_session_args_of_json json =
  match Json.member "session_id" json with
  | Some (Json.Int session_id) -> Ok { tsa_session_id = session_id }
  | _ -> Error "missing field `session_id`"
type exec_command_workdir_args = {
  ecwa_workdir : string option;
}
(* Keep this raw until after environment selection; relative
   paths must be resolved against the selected environment
   cwd, not the process cwd.  serde(default). *)
let exec_command_workdir_args_of_json json =
  { ecwa_workdir =
      (match Json.member "workdir" json with
       | Some (Json.String workdir) -> Some workdir
       | _ -> None) }
type 'options view_image_handler = { vih_options : 'options }
type wait_for_environment_args = {
  wfea_environment_id : string;
}
let wait_for_environment_args_of_json = function
  | Json.Object fields -> (
      match List.assoc_opt "environment_id" fields with
      | Some (Json.String environment_id) ->
          if
            List.exists
              (fun (field, _) -> field <> "environment_id")
              fields
          then Error "unknown field"
          else Ok { wfea_environment_id = environment_id }
      | _ -> Error "missing field `environment_id`")
  | _ -> Error "expected object"

(* ---- core/tools handlers/multi_agents: CloseAgentArgs,
   ResumeAgentArgs, SendInputArgs, SpawnAgentArgs (v1);
   multi_agents_v2: InterruptAgentArgs, ListAgentsArgs,
   ListedAgent, SpawnAgentArgs (v2, deny_unknown_fields);
   unified_exec: ExecCommandHandler,
   InterceptedApplyPatchOutput, WriteStdinHandler ---- *)
type close_agent_args = { caa_target : string }
type resume_agent_args = { raa_id : string }
type 'item send_input_args = {
  sia_target : string;
  sia_message : string option;
  sia_items : 'item list option;
  sia_interrupt : bool;
}
type ('item, 'reasoning_effort) spawn_agent_args_v1 = {
  saav1_message : string option;
  saav1_items : 'item list option;
  saav1_agent_type : string option;
  saav1_model : string option;
  saav1_reasoning_effort : 'reasoning_effort option;
  saav1_service_tier : string option;
  saav1_fork_context : bool;
}
type interrupt_agent_args = { iaa_target : string }
type list_agents_args = { laa_path_prefix : string option }
type 'status listed_agent = {
  lag_agent_name : string;
  lag_agent_status : 'status;
}
let listed_agent_to_json status_to_json agent =
  Json.Object
    [ ("agent_name", Json.String agent.lag_agent_name);
      ("agent_status", status_to_json agent.lag_agent_status) ]
type 'reasoning_effort spawn_agent_args_v2 = {
  saav2_message : string;
  saav2_task_name : string;
  saav2_agent_type : string option;
  saav2_model : string option;
  saav2_reasoning_effort : 'reasoning_effort option;
  saav2_service_tier : string option;
  (* deserialize_with: a present value must be a Vec, mapped
     to Some; absent stays None. *)
  saav2_environment_ids : string list option;
  saav2_fork_turns : string option;
  saav2_fork_context : bool option;
}
type ('options, 'lifetime) exec_command_handler = {
  ech_options : 'options;
  ech_lifetime : 'lifetime;
}
type 'output intercepted_apply_patch_output = {
  iapo_output : 'output;
  iapo_hook_use_id : string;
}
type write_stdin_handler = unit

(* ---- core/unified_exec: ProcessStore,
   PreparedProcessHandles, InitialExecCommandGuard,
   OutputRetention, ProcessStatus, TerminalPolicy ---- *)
type 'entry process_store = {
  mutable ps_processes : (int * 'entry) list;
  ps_launch_ids : int list ref;
  mutable ps_last_deterministic_id : int;
}
let process_store_default () =
  { ps_processes = [];
    ps_launch_ids = ref [];
    ps_last_deterministic_id = 0 }
type ('process, 'output, 'network_approval) prepared_process_handles = {
  pph_process : 'process;
  pph_output : 'output;
  pph_pause_state : bool option;
  pph_network_approval : 'network_approval option;
  pph_call_id : string;
  pph_hook_command : string;
  pph_tool_cwd : string option;
  pph_process_id : int;
  pph_tty : bool;
}
type 'metrics_sidecar initial_exec_command_guard = {
  mutable iecg_active : bool ref option;
  iecg_metrics_sidecar : 'metrics_sidecar option;
  iecg_collection_finished : bool ref;
}
(* Drop clears the active flag exactly once. *)
let initial_exec_command_guard_drop guard =
  match guard.iecg_active with
  | None -> ()
  | Some active ->
      guard.iecg_active <- None;
      active := false
type output_retention = Retain_until_exit | Retain_until_collected
type 'entry process_status =
  | Process_alive of { pst_call_id : string; pst_process_id : int }
  | Process_exited of {
      pst_exit_code : int option;
      pst_entry : 'entry;
    }
  | Process_unknown
(* Host-owned launch settings.  Never serialize these into
   approval messages. *)
type ('sandbox, 'environment_network, 'controller_network) terminal_policy = {
  tp_sandbox : 'sandbox;
  tp_has_denied_reads : bool;
  tp_environment_network : 'environment_network option;
  tp_controller_network : 'controller_network option;
  tp_controller_proxy : bool;
}

(* ---- tools: OutputSchemaStorage, log_payload ---- *)
type output_schema_storage =
  | Output_schema_json of Json.t
  | Output_schema_mcp_call_tool_result of (string * Json.t) list option
type tool_payload =
  | Payload_function of { tpl_arguments : string }
  | Payload_tool_search of { tpl_query : string }
  | Payload_custom of { tpl_input : string }
let log_payload = function
  | Payload_function { tpl_arguments } -> tpl_arguments
  | Payload_tool_search { tpl_query } -> tpl_query
  | Payload_custom { tpl_input } -> tpl_input

(* ---- codex-mcp agent_plugin_config.rs: AgentPluginMcpServer,
   AgentPluginCwdRoot; auth.rs: RuntimeMcpRequestAuth;
   catalog.rs: set_exposure ---- *)
(* serde(tag = "type", deny_unknown_fields) *)
type agent_plugin_mcp_server =
  | Agent_plugin_stdio of {
      apms_command : string;
      apms_args : string list;
      apms_env : (string * string) list;
      apms_cwd : string option;
    }
  | Agent_plugin_streamable_http of {
      apms_url : string;
      apms_headers : (string * string) list option;
    }
  | Agent_plugin_sse of {
      apms_sse_url : string;
      apms_sse_headers : (string * string) list option;
    }
let agent_plugin_mcp_server_type_tag = function
  | Agent_plugin_stdio _ -> "stdio"
  | Agent_plugin_streamable_http _ -> "streamable-http"
  | Agent_plugin_sse _ -> "sse"
type agent_plugin_cwd_root = Cwd_root_package | Cwd_root_data
type ('auth, 'http_client_factory) runtime_mcp_request_auth = {
  rmra_auth : 'auth;
  rmra_http_client_factory : 'http_client_factory;
}
type 'exposure catalog_entry = { mutable ce_exposure : 'exposure }
let set_exposure entry exposure = entry.ce_exposure <- exposure

(* ---- codex-mcp connection_manager.rs: McpServerView;
   connection_pool.rs: LeaseOwners, AcquisitionRole,
   SlotState; elicitation.rs: ActiveElicitation,
   ElicitationRequestGuard, ElicitationDeliveryGuard ---- *)
type ('connection, 'protocol_mode, 'readiness, 'metadata, 'tool_filter)
  mcp_server_view = {
  msv_connection : 'connection;
  (* A retry shares a fresh grace period without restarting
     the wait for pending servers. *)
  msv_optional_startup_deadline_ms : int option ref;
  msv_protocol_mode : 'protocol_mode;
  msv_startup_readiness : 'readiness;
  msv_metadata : 'metadata;
  msv_tool_filter : 'tool_filter;
  msv_tool_timeout_ms : int option;
  msv_catalog_item_limit : int;
  msv_refresh_tool_list : bool;
  msv_refresh_timeout_ms : int;
}
(* One strong reference per active chat lease, independent of
   retained client bindings.  Every strong reference must be
   consumed by ConnectionLease::release. *)
type lease_owners = unit
type acquisition_role =
  | Acquisition_creator of int
  | Acquisition_joiner
type 'entry slot_state =
  | Slot_available
  | Slot_acquired of 'entry option
  | Slot_retired
let slot_state_default = Slot_available
type 'registration active_elicitation = {
  ae_registration : 'registration;
}
type 'router elicitation_request_guard = {
  mutable erg_router : 'router option;
  erg_key : string * string;
}
(* Drop unregisters the (server, request id) key once. *)
let elicitation_request_guard_drop guard ~unregister =
  match guard.erg_router with
  | None -> ()
  | Some router ->
      guard.erg_router <- None;
      unregister router guard.erg_key
type 'router elicitation_delivery_guard = {
  mutable edg_router : 'router option;
}
let elicitation_delivery_guard_drop guard ~release =
  match guard.edg_router with
  | None -> ()
  | Some router ->
      guard.edg_router <- None;
      release router

(* ---- codex-mcp ema_auth.rs: EnterpriseExchangeHttpClient;
   ema_token_source.rs: IdpLease, ExchangeReceipt;
   openai_docs_source_attribution.rs: OpenAiDocsHttpClient;
   plugin_config.rs: PluginMcpServersFile, PluginMcpFile;
   resource_client.rs: McpEventListResult ---- *)
type ('inner, 'authority) enterprise_exchange_http_client = {
  eehc_inner : 'inner;
  eehc_authority : 'authority;
  eehc_cancelled : bool ref;
}
type ('account, 'keyring) idp_lease =
  | Idp_lease_account of 'account
  | Idp_lease_keyring of 'keyring
type ('account, 'keyring) exchange_receipt =
  | Exchange_receipt_account of 'account
  | Exchange_receipt_keyring of 'keyring
type 'inner open_ai_docs_http_client = { oadhc_http_client : 'inner }
(* rename_all = camelCase: mcpServers. *)
type plugin_mcp_servers_file = {
  pmsf_mcp_servers : (string * Json.t) list;
}
let plugin_mcp_servers_file_default = { pmsf_mcp_servers = [] }
(* serde(untagged): the wrapped object wins over a bare
   server map when it carries mcpServers. *)
type plugin_mcp_file =
  | Plugin_mcp_servers_object of plugin_mcp_servers_file
  | Plugin_mcp_server_map of (string * Json.t) list
let plugin_mcp_file_of_json = function
  | Json.Object fields -> (
      match List.assoc_opt "mcpServers" fields with
      | Some (Json.Object servers) ->
          Plugin_mcp_servers_object { pmsf_mcp_servers = servers }
      | _ -> Plugin_mcp_server_map fields)
  | _ -> Plugin_mcp_server_map []
(* rename_all = camelCase. *)
type 'event mcp_event_list_result = { melr_events : 'event list }

(* ---- codex-mcp rmcp_client.rs:
   CodexAppsStartupReconnectState,
   CodexAppsStartupStatusContext, ManagedClientStartup,
   StartServerTaskParams; runtime.rs: CachedMcpBinding,
   McpReconnectGuard; sandbox_metadata.rs: SandboxLauncher;
   tool_catalog_cache.rs: ToolCatalogCacheEntry,
   ToolCatalogCacheState, ToolCatalogIdentity,
   ToolCatalogTransportIdentity; tools.rs:
   CallableToolCandidate; trusted_access.rs:
   VerifiedAccessResponse, VerifiedAccessProgram,
   VerifiedAccessState, VerifiedAccessGrant,
   TrustedAccessLevel, VerifiedAccessSource;
   codex_apps/file_params.rs: OpenAiFileSchemaInfo;
   connection_manager/tool_catalog.rs: PendingCallToolInfo,
   StartupWaitOutcome ---- *)
type ('client, 'error, 'future) codex_apps_startup_reconnect_state = {
  mutable casrs_current_client : 'client option;
  mutable casrs_last_error : 'error option;
  mutable casrs_reconnect_in_flight : 'future option;
  mutable casrs_consecutive_failures : int;
  mutable casrs_retry_not_before_ms : int option;
}
let codex_apps_startup_reconnect_state_default () =
  { casrs_current_client = None;
    casrs_last_error = None;
    casrs_reconnect_in_flight = None;
    casrs_consecutive_failures = 0;
    casrs_retry_not_before_ms = None }
type ('server_key, 'event_sender) codex_apps_startup_status_context = {
  cassc_submit_id : string;
  cassc_server_key : 'server_key;
  cassc_tx_event : 'event_sender;
}
type ('ema_auth, 'originator, 'server_key, 'server, 'store_mode,
      'keyring_backend_kind, 'oauth_refresh_mode, 'event_sender,
      'elicitation_requests, 'apps_cache_context,
      'catalog_cache_context, 'runtime_context, 'environment,
      'auth_provider, 'elicitation_capability, 'extensions,
      'auth_changes, 'protocol_mode, 'session_tags)
  managed_client_startup = {
  mcs_ema_auth : ('ema_auth, string) result option;
  mcs_originator : 'originator;
  mcs_server_key : 'server_key;
  mcs_server : 'server;
  mcs_store_mode : 'store_mode;
  mcs_keyring_backend_kind : 'keyring_backend_kind;
  mcs_oauth_refresh_mode : 'oauth_refresh_mode;
  mcs_tx_event : 'event_sender option;
  mcs_elicitation_requests : 'elicitation_requests;
  mcs_codex_apps_tools_cache_context : 'apps_cache_context option;
  mcs_tool_catalog_cache_context : 'catalog_cache_context option;
  mcs_runtime_context : 'runtime_context;
  mcs_resolved_environment : ('environment option, string) result;
  mcs_runtime_auth_provider : 'auth_provider option;
  mcs_client_elicitation_capability : 'elicitation_capability;
  mcs_client_mcp_extensions : 'extensions;
  mcs_auth_changes : 'auth_changes option;
  mcs_protocol_mode : 'protocol_mode;
  mcs_session_tags : 'session_tags;
  mcs_catalog_item_limit : int;
  mcs_cancelled : bool ref;
  mcs_startup_complete : bool ref;
  mcs_startup_warning_emitted : bool ref option;
  mcs_server_capabilities : Json.t option ref;
}
type ('server_key, 'publish_apps, 'elicitation_requests,
      'apps_cache_context, 'catalog_cache_context, 'fetch_ticket,
      'elicitation_capability, 'extensions, 'auth_changes,
      'session_tags, 'event_sender)
  start_server_task_params = {
  sstp_server_key : 'server_key;
  sstp_publish_apps : 'publish_apps option;
  sstp_sharing_declined : bool ref option;
  sstp_server_capabilities : Json.t option ref;
  sstp_is_codex_apps_mcp_server : bool;
  sstp_session_tags : 'session_tags;
  sstp_startup_timeout_ms : int;
  sstp_tx_event : 'event_sender option;
  sstp_elicitation_requests : 'elicitation_requests;
  sstp_codex_apps_tools_cache_context : 'apps_cache_context option;
  sstp_tool_catalog_cache_context : 'catalog_cache_context option;
  sstp_tool_catalog_fetch_ticket : 'fetch_ticket option;
  sstp_client_elicitation_capability : 'elicitation_capability;
  sstp_client_mcp_extensions : 'extensions;
  sstp_auth_changes : 'auth_changes option;
  sstp_catalog_item_limit : int;
}
type ('revision, 'catalog, 'binding) cached_mcp_binding = {
  cmb_model : string option;
  cmb_catalog_revisions : (string * 'revision) list;
  (* Keep descriptions between turns.  Only live callers
     retain execution handles. *)
  cmb_catalog : 'catalog;
  cmb_binding : 'binding option;
}
type mcp_reconnect_guard = {
  mrg_pending : bool ref;
  mutable mrg_claimed : bool;
}
(* Claim sets the pending flag; drop clears it only when
   this guard claimed it. *)
let mcp_reconnect_guard_claim guard =
  if !(guard.mrg_pending) then false
  else begin
    guard.mrg_pending := true;
    guard.mrg_claimed <- true;
    true
  end
let mcp_reconnect_guard_drop guard =
  if guard.mrg_claimed then begin
    guard.mrg_claimed <- false;
    guard.mrg_pending := false
  end
(* The known launcher envelope is distinct from the opaque
   policy.  Absence never authorizes searching PATH or
   falling back to an unsandboxed process.
   rename_all = camelCase. *)
type sandbox_launcher = { sl_codex_executable : string }
let sandbox_launcher_to_json launcher =
  Json.Object
    [ ("codexExecutable", Json.String launcher.sl_codex_executable) ]
type 'state tool_catalog_cache_entry = {
  tcce_state : 'state ref;
  tcce_next_fetch_generation : int ref;
}
type ('snapshot, 'deadline) tool_catalog_cache_state = {
  mutable tccs_snapshot : 'snapshot option;
  mutable tccs_optional_startup_deadline : 'deadline option;
  mutable tccs_last_catalog_generation : int;
  mutable tccs_last_modern_discovery_generation : int;
  mutable tccs_disabled_by_server : bool;
}
let tool_catalog_cache_state_default () =
  { tccs_snapshot = None;
    tccs_optional_startup_deadline = None;
    tccs_last_catalog_generation = 0;
    tccs_last_modern_discovery_generation = 0;
    tccs_disabled_by_server = false }
(* Fetch generations are monotonic per entry. *)
let tool_catalog_cache_entry_next_generation entry =
  let generation = !(entry.tcce_next_fetch_generation) in
  entry.tcce_next_fetch_generation := generation + 1;
  generation
type tool_catalog_transport_identity =
  | Catalog_transport_stdio of string
  | Catalog_transport_streamable_http of string
type 'environment tool_catalog_identity = {
  tci_server_name : string;
  tci_transport : tool_catalog_transport_identity;
  tci_environment : 'environment option;
  tci_local_stdio_fallback_cwd : string option;
}
type 'tool callable_tool_candidate = {
  ctc_tool : 'tool;
  ctc_raw_namespace_identity : string;
  ctc_raw_tool_identity : string;
  ctc_callable_namespace : string;
  ctc_callable_name : string;
}
type verified_access_response = {
  var_programs : Json.t list;
}
type verified_access_state =
  | Verified_active
  | Verified_inactive
  | Verified_unavailable
let verified_access_state_to_string = function
  | Verified_active -> "active"
  | Verified_inactive -> "inactive"
  | Verified_unavailable -> "unavailable"
let verified_access_state_of_string = function
  | "active" -> Some Verified_active
  | "inactive" -> Some Verified_inactive
  | "unavailable" -> Some Verified_unavailable
  | _ -> None
type trusted_access_level =
  | Tac1
  | Tac2
  | Tac3
  | Trusted_government
let trusted_access_level_to_string = function
  | Tac1 -> "tac1"
  | Tac2 -> "tac2"
  | Tac3 -> "tac3"
  | Trusted_government -> "government"
let trusted_access_level_of_string = function
  | "tac1" -> Some Tac1
  | "tac2" -> Some Tac2
  | "tac3" -> Some Tac3
  | "government" -> Some Trusted_government
  | _ -> None
type verified_access_source =
  | Verified_individual
  | Verified_organization
let verified_access_source_of_string = function
  | "individual" -> Some Verified_individual
  | "organization" -> Some Verified_organization
  | _ -> None
type verified_access_grant = {
  vag_level : trusted_access_level;
  vag_source : verified_access_source;
}
type verified_access_program = {
  vap_state : verified_access_state;
  vap_grants : verified_access_grant list;
}
type open_ai_file_schema_info = {
  oafsi_accepts_mime_type : bool;
  oafsi_accepts_file_name : bool;
}
let open_ai_file_schema_info_default =
  { oafsi_accepts_mime_type = false; oafsi_accepts_file_name = false }
type 'prepared pending_call_tool_info =
  | Pending_binding_catalog of int
  | Pending_owned of 'prepared
type 'span startup_wait_outcome = {
  swo_span : 'span;
  swo_value : string;
}

(* ---- rmcp-client auth_status.rs: AuthStatusCheck;
   elicitation_client_service.rs: PendingVerification;
   ema_auth.rs: EmaAuthorizationMetadata; ema_claims.rs:
   JwtHeader, OAuthResource; ema_http_client.rs: CachedToken;
   ema_resource.rs: EmaResourceMetadata;
   event_notification_transport.rs: QueuedEventNotification;
   executor_process_transport.rs: LineTooLong;
   http_client_redirect.rs: RedirectResponse;
   http_headers.rs: HttpHeadersProvider, HeadersCache,
   RequestHeaders, HttpHeadersClient ---- *)
type ('auth_state, 'headers) auth_status_check =
  | Auth_status_complete of 'auth_state
  | Auth_status_discover of 'headers
type 'cancellations pending_verification = {
  pv_request_id : string;
  pv_cancellations : 'cancellations ref;
}
(* Token-only Resource AS metadata must not require an
   unused authorization endpoint; extra fields flatten. *)
type ema_authorization_metadata = {
  eam_issuer : string option;
  eam_token_endpoint : string;
  eam_additional_fields : (string * Json.t) list;
}
let ema_authorization_metadata_of_json = function
  | Json.Object fields -> (
      match List.assoc_opt "token_endpoint" fields with
      | Some (Json.String token_endpoint) ->
          Ok
            { eam_issuer =
                (match List.assoc_opt "issuer" fields with
                 | Some (Json.String issuer) -> Some issuer
                 | _ -> None);
              eam_token_endpoint = token_endpoint;
              eam_additional_fields =
                List.filter
                  (fun (field, _) ->
                    field <> "issuer" && field <> "token_endpoint")
                  fields }
      | _ -> Error "missing field `token_endpoint`")
  | _ -> Error "expected object"
type jwt_header = { jh_alg : string }
(* serde(untagged) *)
type oauth_resource =
  | OAuth_resource_single of string
  | OAuth_resource_multiple of string list
let oauth_resource_of_json = function
  | Json.String resource -> Some (OAuth_resource_single resource)
  | Json.Array items ->
      let rec collect acc = function
        | [] -> Some (OAuth_resource_multiple (List.rev acc))
        | Json.String item :: rest -> collect (item :: acc) rest
        | _ :: _ -> None
      in
      collect [] items
  | _ -> None
let oauth_resource_to_list = function
  | OAuth_resource_single resource -> [ resource ]
  | OAuth_resource_multiple resources -> resources
type cached_token = {
  ct_value : string;
  ct_refresh_at_ms : int;
}
let cached_token_needs_refresh token ~now_ms =
  now_ms >= token.ct_refresh_at_ms
type ema_resource_metadata = {
  erm_resource : string;
  erm_authorization_server : string option;
  erm_authorization_servers : string list;
}
let ema_resource_metadata_of_json = function
  | Json.Object fields -> (
      match List.assoc_opt "resource" fields with
      | Some (Json.String resource) ->
          Ok
            { erm_resource = resource;
              erm_authorization_server =
                (match List.assoc_opt "authorization_server" fields with
                 | Some (Json.String server) -> Some server
                 | _ -> None);
              erm_authorization_servers =
                (match List.assoc_opt "authorization_servers" fields with
                 | Some (Json.Array servers) ->
                     List.filter_map
                       (function Json.String s -> Some s | _ -> None)
                       servers
                 | _ -> []) }
      | _ -> Error "missing field `resource`")
  | _ -> Error "expected object"
type ('notification, 'permit) queued_event_notification = {
  qen_notification : 'notification;
  qen_bytes_permit : 'permit;
}
type line_too_long = { ltl_max_line_bytes : int }
type ('response, 'body_stream) redirect_response =
  | Redirect_buffered of 'response
  | Redirect_streaming of 'response * 'body_stream
type 'headers cached_headers = {
  ch_values : 'headers;
  ch_refresh_epoch : int;
}
type 'headers headers_cache = {
  (* Identifies a cohort of rejected requests, not a
     credential version.  Advance even after failed or
     unchanged refreshes so concurrent rejections share one
     helper invocation. *)
  mutable hc_refresh_epoch : int;
  mutable hc_current : 'headers cached_headers;
  mutable hc_refresh : 'headers cached_headers option;
}
type 'headers request_headers = {
  rh_refresh_epoch : int;
  rh_values : 'headers;
}
type ('origin, 'helper, 'headers) http_headers_provider = {
  hhp_server_origin : 'origin;
  hhp_helper : 'helper;
  hhp_cwd : string;
  hhp_cache : 'headers headers_cache ref;
}
type ('inner, 'provider) http_headers_client = {
  hhc_inner : 'inner;
  hhc_provider : 'provider;
}

(* ---- rmcp-client local_stdio_transport.rs: StdioTransport;
   oauth.rs: OAuthKeyringLoadError, OAuthPersistorInner;
   parent_socket_windows.rs: HostIdentity;
   perform_oauth_login.rs: CallbackServerGuard,
   OauthCallbackResult; request_input.rs: RequiredInput;
   stdio_server_launcher.rs: StdioServerTransportInner,
   LocalProcessTerminator (unix struct + windows enum),
   KillProcessGroupOnDrop, StdioServerProcessKind;
   streamable_http_retry.rs: HttpHandshakeGuard;
   tool_task.rs: PollSchedule; user_verification.rs:
   RequestParams; local_stdio_io/windows.rs: PipeSecurity;
   oauth/credential_store.rs: OAuthCredentialStoreInner;
   oauth/store_lock.rs: LockHoldTelemetry,
   OAuthStoreLockMode ---- *)
type ('legacy, 'modern) stdio_transport =
  (* Preserve rmcp's existing framing for servers using the
     initialize handshake. *)
  | Stdio_legacy of 'legacy
  (* Bound frames and skip messages unknown to the client
     during 2026-07-28 discovery. *)
  | Stdio_modern of 'modern
  | Stdio_closed
(* Classifies keyring load failures that affect Auto
   fallback policy. *)
type oauth_keyring_load_error =
  (* Store coordination failed, so consulting another
     authority would be unsafe. *)
  | Keyring_store_lock of string
  (* The selected keyring backend itself was unavailable or
     its data was invalid. *)
  | Keyring_backend of string
let oauth_keyring_load_error_to_string = function
  | Keyring_store_lock message -> message
  | Keyring_backend message -> message
let oauth_keyring_load_error_allows_fallback = function
  | Keyring_store_lock _ -> false
  | Keyring_backend _ -> true
type ('authorization_manager, 'credential_store, 'oauth_config,
      'stored_tokens)
  oauth_persistor_inner = {
  opi_server_name : string;
  opi_url : string;
  opi_authorization_manager : 'authorization_manager ref;
  opi_credential_store : 'credential_store;
  opi_oauth_config : 'oauth_config option;
  opi_last_credentials : 'stored_tokens option ref;
}
(* binding_field defaults: absent pid / creation_time take
   the type default rather than failing. *)
type host_identity = {
  hi_pid : int;
  hi_creation_time : string;
}
let host_identity_of_json json =
  { hi_pid =
      (match Json.member "pid" json with
       | Some (Json.Int pid) -> pid
       | _ -> 0);
    hi_creation_time =
      (match Json.member "creation_time" json with
       | Some (Json.String creation_time) -> creation_time
       | _ -> "") }
type 'server callback_server_guard = {
  mutable csg_server : 'server option;
}
let callback_server_guard_drop guard ~shutdown =
  match guard.csg_server with
  | None -> ()
  | Some server ->
      guard.csg_server <- None;
      shutdown server
type oauth_callback_result = {
  ocr_code : string;
  ocr_state : string;
  ocr_issuer : string option;
}
(* rename_all = camelCase. *)
type required_input = {
  ri_input_requests : (string * Json.t) list option;
  ri_request_state : string option;
}
let required_input_of_json json =
  { ri_input_requests =
      (match Json.member "inputRequests" json with
       | Some (Json.Object requests) -> Some requests
       | _ -> None);
    ri_request_state =
      (match Json.member "requestState" json with
       | Some (Json.String state) -> Some state
       | _ -> None) }
type ('local, 'executor) stdio_server_transport_inner =
  | Stdio_server_local of 'local
  | Stdio_server_executor of 'executor
(* cfg(unix): reserve the group ID until the final signal
   or until a pidfd can address the group. *)
type ('child, 'runtime) local_process_terminator_unix = {
  lptu_leader : 'child option ref;
  lptu_runtime : 'runtime;
}
(* cfg(windows) *)
type ('job, 'handle) local_process_terminator_windows =
  | Terminator_job of {
      lptw_job : 'job;
      lptw_discovery_root : 'handle option;
    }
  | Terminator_process of 'handle
type 'child kill_process_group_on_drop = {
  mutable kpgod_child : 'child option;
}
let kill_process_group_on_drop_drop guard ~kill_group =
  match guard.kpgod_child with
  | None -> ()
  | Some child ->
      guard.kpgod_child <- None;
      kill_group child
type ('terminator, 'executor) stdio_server_process_kind =
  | Stdio_process_local of 'terminator option
  | Stdio_process_executor of 'executor
type 'handshake http_handshake_guard = {
  hhg_handshake : 'handshake ref;
}
type poll_schedule = {
  mutable psch_server_ms : int option;
  mutable psch_fallback_ms : int;
}
let poll_schedule_default () =
  { psch_server_ms = None; psch_fallback_ms = 0 }
(* Server-provided delay wins over the local fallback. *)
let poll_schedule_delay_ms schedule =
  match schedule.psch_server_ms with
  | Some server_ms -> server_ms
  | None -> schedule.psch_fallback_ms
(* rename_all = camelCase, deny_unknown_fields, _meta
   renamed. *)
type request_params = {
  rp_mode : string;
  rp_meta : (string * Json.t) list option;
  rp_title : string;
  rp_description : string;
  rp_challenge : string;
}
let request_params_of_json = function
  | Json.Object fields ->
      let known = [ "mode"; "_meta"; "title"; "description"; "challenge" ] in
      if List.exists (fun (field, _) -> not (List.mem field known)) fields
      then Error "unknown field"
      else
        let string_field name =
          match List.assoc_opt name fields with
          | Some (Json.String value) -> Some value
          | _ -> None
        in
        (match
           ( string_field "mode", string_field "title",
             string_field "description", string_field "challenge" )
         with
         | Some mode, Some title, Some description, Some challenge ->
             Ok
               { rp_mode = mode;
                 rp_meta =
                   (match List.assoc_opt "_meta" fields with
                    | Some (Json.Object meta) -> Some meta
                    | _ -> None);
                 rp_title = title;
                 rp_description = description;
                 rp_challenge = challenge }
         | None, _, _, _ -> Error "missing field `mode`"
         | _, None, _, _ -> Error "missing field `title`"
         | _, _, None, _ -> Error "missing field `description`"
         | _, _, _, None -> Error "missing field `challenge`")
  | _ -> Error "expected object"
type 'descriptor pipe_security = { pse_descriptor : 'descriptor }
type ('keyring, 'store, 'oauth_config, 'stored_tokens, 'refresh_lock)
  oauth_credential_store_inner = {
  ocsi_server_name : string;
  ocsi_url : string;
  ocsi_client_id : string;
  ocsi_issuer : string option;
  ocsi_store : 'store;
  ocsi_keyring : 'keyring;
  ocsi_oauth_config : 'oauth_config option;
  ocsi_last_credentials : 'stored_tokens option ref;
  ocsi_rejected_credentials : 'stored_tokens option ref;
  ocsi_refresh_guard : 'refresh_lock option ref;
}
type lock_hold_telemetry = {
  lht_acquired_at_ms : int;
  lht_tags : (string * string) list;
}
type 'write_operation oauth_store_lock_mode =
  | Store_lock_shared
  | Store_lock_exclusive of 'write_operation

(* ---- apply-patch parser.rs: ParseMode; streaming_parser.rs:
   StreamingParserState, StreamingParserMode ---- *)
type parse_mode = Parse_strict | Parse_lenient
(* Lenient mode strips a leading <<'EOF' heredoc marker and
   trailing EOF line, then trims; strict parses as is. *)
let parse_mode_normalize mode text =
  match mode with
  | Parse_strict -> text
  | Parse_lenient ->
      let prefix = "<<'EOF'\n" in
      let suffix = "EOF\n" in
      let starts =
        String.length text >= String.length prefix
        && String.sub text 0 (String.length prefix) = prefix
      in
      let ends =
        String.length text >= String.length suffix
        && String.sub text
             (String.length text - String.length suffix)
             (String.length suffix)
           = suffix
      in
      if starts && ends then
        String.trim
          (String.sub text (String.length prefix)
             (String.length text - String.length prefix
              - String.length suffix))
      else text
type streaming_parser_mode =
  | Streaming_not_started
  | Streaming_started_patch
  | Streaming_add_file
  | Streaming_delete_file
  | Streaming_update_file of { spm_hunk_line_number : int }
  | Streaming_ended_patch
let streaming_parser_mode_default = Streaming_not_started
type 'hunk streaming_parser_state = {
  mutable sps_mode : streaming_parser_mode;
  mutable sps_hunks : 'hunk list;
  mutable sps_environment_id : string option;
}
let streaming_parser_state_default () =
  { sps_mode = streaming_parser_mode_default;
    sps_hunks = [];
    sps_environment_id = None }

(* ---- file-system lib.rs: WireFileSystemPolicyContext;
   local_logs.rs: LocalLogsDirLock; file-search lib.rs:
   IndexedEntry, UnicodeEntry; main.rs: StdioReporter;
   file-watcher lib.rs: SubscriberWatchRegistration,
   ReceiverInner, FileWatcherInner;
   exec-server-protocol rpc.rs: BoundedValueSeed ---- *)
(* New filesystem clients provide these paths independently
   of the legacy helper launch cwd.  rename_all = camelCase,
   cwd skipped when None, workspace_roots default. *)
type wire_file_system_policy_context = {
  wfspc_cwd : string option;
  wfspc_workspace_roots : string list;
}
let wire_file_system_policy_context_to_json context =
  Json.Object
    (opt_field "cwd" (json_string_opt context.wfspc_cwd)
     @ [ ( "workspaceRoots",
           Json.Array
             (List.map
                (fun root -> Json.String root)
                context.wfspc_workspace_roots) ) ])
let wire_file_system_policy_context_of_json json =
  { wfspc_cwd =
      (match Json.member "cwd" json with
       | Some (Json.String cwd) -> Some cwd
       | _ -> None);
    wfspc_workspace_roots =
      (match Json.member "workspaceRoots" json with
       | Some (Json.Array roots) ->
           List.filter_map
             (function Json.String root -> Some root | _ -> None)
             roots
       | _ -> []) }
type 'file local_logs_dir_lock = {
  lldl_cleanup_lock : 'file option;
}
(* Carries the selected root and entry type without
   duplicating ASCII matcher paths. *)
type 'match_type unicode_entry = {
  ue_root_idx : int;
  ue_relative_path : string;
  ue_match_type : 'match_type;
}
type 'match_type indexed_entry =
  | Indexed_ascii of {
      ie_root_idx : int;
      ie_match_type : 'match_type;
    }
  | Indexed_unicode of 'match_type unicode_entry
let indexed_entry_root_idx = function
  | Indexed_ascii { ie_root_idx; _ } -> ie_root_idx
  | Indexed_unicode entry -> entry.ue_root_idx
type stdio_reporter = {
  sr_write_output_as_json : bool;
  sr_show_indices : bool;
}
(* Registration-time watch data before it is merged into
   subscriber state.  The key is stable for unregistering
   while [actual] may later move closer to the requested
   path as missing path components are created. *)
type ('key, 'watch_path) subscriber_watch_registration = {
  swr_key : 'key;
  swr_actual : 'watch_path;
  swr_fallback : bool;
}
type receiver_inner = {
  ri_changed_paths : string list ref;
  ri_notify : unit -> unit;
  ri_sender_count : int ref;
}
type ('watcher, 'recursive_mode) file_watcher_inner = {
  fwi_watcher : 'watcher;
  fwi_watched_paths : (string * 'recursive_mode) list ref;
}
type bounded_value_seed = { bvs_remaining : int ref }
(* Each visited value consumes one unit of budget; an
   exhausted budget rejects the value. *)
let bounded_value_seed_consume seed =
  if !(seed.bvs_remaining) <= 0 then false
  else begin
    seed.bvs_remaining := !(seed.bvs_remaining) - 1;
    true
  end

(* ---- code-mode grpc_session: GrpcCodeModeSession,
   OpeningSession, ExecutionOwnership, WaitCancellation,
   ReconnectInner, SessionBinding; code-mode-host:
   StdioConnection, PendingToolCall, QueuedEvent,
   ExecutionAdmission; code-mode-protocol: CodeModeExecPragma,
   JsonSchemaTypeRenderer; code-mode-runtime: CellContext,
   RetainedItem, PartialText, OpenOutput, MediaBytes,
   HeadTailOutput ---- *)
type 'inner grpc_code_mode_session = { gcms_inner : 'inner }
type 'inner opening_session = { os_inner : 'inner option ref }
type 'session execution_ownership = {
  eo_session : 'session;
  eo_execution_id : string;
  mutable eo_armed : bool;
}
(* Drop releases ownership only while still armed. *)
let execution_ownership_drop ownership ~release =
  if ownership.eo_armed then begin
    ownership.eo_armed <- false;
    release ownership.eo_session ownership.eo_execution_id
  end
type ('session, 'slot, 'permit) wait_cancellation = {
  wc_session : 'session;
  mutable wc_slot : 'slot option;
  mutable wc_wait_id : string option;
  mutable wc_permit : 'permit option;
}
type ('provider, 'options, 'binding, 'truncation, 'shutdown_result)
  reconnect_inner = {
  rci_provider : 'provider;
  rci_options : 'options;
  rci_binding : 'binding option ref;
  (* The negotiated mode belongs to the logical session,
     including after shutdown releases the binding.  Never
     pin a mode from an unpublished open. *)
  rci_output_truncation : 'truncation option ref;
  rci_opening_permit : int ref;
  rci_shutdown_requested : bool ref;
  rci_shutdown_result : 'shutdown_result option ref;
}
type 'session session_binding = {
  sb_session : 'session;
  sb_generation : int;
}
type 'io stdio_connection = {
  sc_io : 'io;
  sc_closed : bool ref;
}
type 'session pending_tool_call = {
  ptc_session : 'session;
  ptc_id : string option;
}
type ('message, 'permit) queued_event = {
  qe_message : 'message;
  qe_queue_permit : 'permit;
  qe_cell_permit : 'permit option;
}
type 'session execution_admission = {
  ea_session : 'session;
  ea_execution_id : string option;
}
(* deny_unknown_fields, both fields default None. *)
type code_mode_exec_pragma = {
  cmep_yield_time_ms : int option;
  cmep_max_output_tokens : int option;
}
let code_mode_exec_pragma_of_json = function
  | Json.Object fields ->
      if
        List.exists
          (fun (field, _) ->
            field <> "yield_time_ms" && field <> "max_output_tokens")
          fields
      then Error "unknown field"
      else
        let int_field name =
          match List.assoc_opt name fields with
          | Some (Json.Int value) -> Some value
          | _ -> None
        in
        Ok
          { cmep_yield_time_ms = int_field "yield_time_ms";
            cmep_max_output_tokens = int_field "max_output_tokens" }
  | _ -> Error "expected object"
type 'composition json_schema_type_renderer = {
  jstr_root : Json.t;
  jstr_composition : 'composition;
  mutable jstr_nested_schema_resource_depth : int;
  jstr_active_local_ref_expansions : (string * int) list ref;
  mutable jstr_remaining_local_ref_expansions : int;
  mutable jstr_remaining_render_work_bytes : int;
  mutable jstr_render_work_budget_exhausted : bool;
  jstr_show_numeric_bounds : bool;
}
type ('runtime_tx, 'control_tx, 'terminate_handle, 'cell_state, 'output)
  cell_context = {
  cc_runtime_tx : 'runtime_tx;
  cc_runtime_control_tx : 'control_tx;
  cc_runtime_terminate_handle : 'terminate_handle;
  cc_cell_state : 'cell_state;
  cc_output : 'output;
}
(* Store a partially evicted suffix in blocks so later
   writes can release its oldest bytes without copying the
   rest.  Only the first block has an offset. *)
type partial_text = {
  mutable pt_blocks : string list;
  mutable pt_front_offset : int;
  mutable pt_bytes : int;
  mutable pt_omitted : int;
  mutable pt_continues_prefix : bool;
}
type ('content, 'omission) retained_item =
  | Retained_content of 'content
  | Retained_partial of partial_text
  | Retained_gap of 'omission
type ('content, 'omission) open_output = {
  mutable oo_items : ('content, 'omission) retained_item list;
  mutable oo_content_bytes : int;
}
let open_output_default () = { oo_items = []; oo_content_bytes = 0 }
type media_bytes = {
  mutable mb_images : int;
  mutable mb_audio : int;
}
let media_bytes_default () = { mb_images = 0; mb_audio = 0 }
type ('content, 'omission) head_tail_output = {
  mutable hto_head : ('content, 'omission) retained_item list;
  mutable hto_head_bytes : int;
  mutable hto_tail : ('content, 'omission) retained_item list;
  (* The first tail item that might still have text bytes. *)
  mutable hto_cursor : int;
  (* Adjacent tail gaps occupy one logical item.  Repack
     their physical slots in batches. *)
  mutable hto_adjacent_gaps : int;
  (* Text bytes retained in the entire observation,
     including the head. *)
  mutable hto_content_bytes : int;
  (* Gaps at the front of the tail no longer need their own
     slots. *)
  mutable hto_middle : 'omission;
}

(* ---- shell-command powershell_parser.rs:
   PowershellParserProcess, PowershellParserRequest,
   PowershellParserResponse; windows_dangerous_commands.rs:
   PowerShellCommandKind; execpolicy: ExecPolicyCheckOutput,
   PendingExampleValidation; git-utils: GitBaselineFileEntry,
   LocalFsmonitorProbeRunner, GitRun; ext/goal:
   GoalAccountingInner, GoalTurnAccounting,
   GoalWallClockAccounting, GoalRuntimeInner, UpdateGoalArgs ---- *)
type ('child, 'stdin, 'stdout) powershell_parser_process = {
  ppp_child : 'child;
  ppp_stdin : 'stdin;
  ppp_stdout : 'stdout;
  (* Request ids are monotonic within one child process so
     the caller can detect protocol desynchronization if
     stdout is contaminated or the child is unexpectedly
     replaced. *)
  mutable ppp_next_request_id : int;
}
let powershell_parser_process_next_id process =
  let id = process.ppp_next_request_id in
  process.ppp_next_request_id <- id + 1;
  id
type powershell_parser_request = {
  ppr_id : int;
  ppr_payload : string;
}
let powershell_parser_request_to_json request =
  Json.Object
    [ ("id", Json.Int request.ppr_id);
      ("payload", Json.String request.ppr_payload) ]
(* deny_unknown_fields *)
type powershell_parser_response = {
  pprs_id : int;
  pprs_status : string;
  pprs_commands : string list list option;
}
type power_shell_command_kind =
  | Power_shell_opaque
  | Power_shell_independent_literal
(* rename_all = camelCase with matchedRules explicit;
   decision skipped when None. *)
type ('rule_match, 'decision) exec_policy_check_output = {
  epco_matched_rules : 'rule_match list;
  epco_decision : 'decision option;
}
type ('rule_ref, 'location) pending_example_validation = {
  pev_rules : 'rule_ref list;
  pev_matches : string list list;
  pev_not_matches : string list list;
  pev_location : 'location option;
}
type ('oid, 'mode) git_baseline_file_entry = {
  gbfe_oid : 'oid;
  gbfe_mode : 'mode;
}
type local_fsmonitor_probe_runner = {
  lfpr_git : string;
  lfpr_cwd : string;
}
type 'output git_run = {
  gr_command : string;
  gr_output : 'output;
}
type 'token_usage goal_turn_accounting = {
  mutable gta_current_token_usage : 'token_usage;
  mutable gta_last_accounted_token_usage : 'token_usage;
  mutable gta_active_goal_id : string option;
  mutable gta_account_tokens : bool;
  mutable gta_failed_execution : bool;
  mutable gta_successful_tool : bool;
  mutable gta_empty_final : bool;
  mutable gta_has_activity : bool;
}
type goal_wall_clock_accounting = {
  mutable gwca_last_accounted_at_ms : int;
  mutable gwca_active_goal_id : string option;
}
type 'token_usage goal_accounting_inner = {
  mutable gai_current_turn_id : string option;
  mutable gai_interrupted_turn_id : string option;
  gai_turns : (string * 'token_usage goal_turn_accounting) list ref;
  gai_wall_clock : goal_wall_clock_accounting;
  mutable gai_budget_limit_reported_goal_id : string option;
  mutable gai_execution_failure_goal_id : string option;
  mutable gai_consecutive_execution_failure_turns : int;
  mutable gai_automatic_goal_turn_id : string option;
  mutable gai_consecutive_empty_turns : int;
  mutable gai_last_accounted_descendant_token_usage : int;
}
type ('thread_id, 'state_dbs, 'analytics, 'event_emitter, 'metrics,
      'thread_manager, 'accounting_state)
  goal_runtime_inner = {
  gri_thread_id : 'thread_id;
  gri_state_dbs : 'state_dbs;
  gri_analytics : 'analytics;
  gri_event_emitter : 'event_emitter;
  gri_metrics : 'metrics;
  gri_thread_manager : 'thread_manager option;
  gri_accounting_state : 'accounting_state;
  gri_root_accounting_state : 'accounting_state option;
  gri_enabled : bool ref;
  mutable gri_tools_available_for_thread : bool;
  mutable gri_tools_visible_for_thread : bool;
  gri_goal_state_lock : int ref;
}
(* rename_all = snake_case. *)
type 'status update_goal_args = { uga_status : 'status }
