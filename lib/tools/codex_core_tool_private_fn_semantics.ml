(* Completeness deepening round 12 (2026-12-24, tools
   line): semantic 1:1 bodies for the private fn layer,
   core/tools non-handler files (64 occurrences:
   approvals, context, events, executed_tool_calls +
   request_metadata, network_approval, orchestrator,
   registry, router, sandboxing, spec_plan,
   tool_dispatch_trace, code_mode).  Host-owned effects
   (sessions, telemetry, channels, locks, futures) are
   callbacks / parameters; decision sequence, literals
   and error wording are upstream-verbatim (codex
   52baeae).  Duplicate upstream names live in owner
   submodules so each name is a real binding. *)
module Json = Codex_json
let bodied_occurrences = 64
let opt_map f = function None -> None | Some v -> Some (f v)
let opt_unzip = function
  | None -> (None, None)
  | Some (a, b) -> (Some a, Some b)

(* approvals.rs: every ApprovalAction variant carries
   environment_id; hook_environment_id projects it. *)
type approval_action =
  | Exec_command of string
  | Write_stdin of string
  | Apply_patch of string
  | Mcp_tool_call of string
  | Network_access of string
  | Request_permissions of string
let hook_environment_id = function
  | Exec_command id | Write_stdin id | Apply_patch id
  | Mcp_tool_call id | Network_access id
  | Request_permissions id -> id

(* context.rs *)
module Mcp_tool_output = struct
  let post_tool_use_input ~tool_input _payload = Some tool_input
end
module Exec_command_output = struct
  let post_tool_use_id ~event_call_id call_id =
    if event_call_id = "" then call_id else event_call_id
  let post_tool_use_input ~hook_command _payload =
    opt_map
      (fun command -> Json.Object [ ("command", Json.String command) ])
      hook_command
  let post_tool_use_cwd ~tool_cwd = tool_cwd
end
(* requested Tokens(resolve_max_tokens) wins only when its
   byte budget is strictly smaller. *)
let model_output_policy ~resolve_max_tokens ~max_output_tokens
    ~byte_budget ~truncation_policy =
  let requested = resolve_max_tokens max_output_tokens in
  if byte_budget requested < byte_budget truncation_policy then requested
  else truncation_policy
type function_output_body =
  | Text_body of string
  | Content_items of string list
type tool_response =
  | Custom_tool_call_output of
      string * string option * function_output_body * bool option
  | Function_call_output of string * function_output_body * bool option
let function_tool_response ~call_id ~is_custom ~body ~success =
  let body =
    match body with
    | [ text ] -> Text_body text
    | items -> Content_items items
  in
  if is_custom then
    Custom_tool_call_output (call_id, None, body, success)
  else Function_call_output (call_id, body, success)

(* events.rs *)
let plugin_attribution_fields ~serialized_fields attribution =
  opt_unzip (opt_map serialized_fields attribution)
type artifact_operation = {
  ao_plugin_name : string;
  ao_artifact_type : string;
  ao_operation_kind : string;
  ao_output_format : string;
  ao_expected_output_count : int;
  ao_script_path : string;
}
let artifact_metric_tags operation =
  [ ("skill", operation.ao_plugin_name);
    ("artifact_type", operation.ao_artifact_type);
    ("operation_kind", operation.ao_operation_kind);
    ("output_format", operation.ao_output_format);
    ("execution_backend", "unified_exec") ]
(* emit_exec_command_begin: artifact telemetry only for
   UnifiedExecStartup with recognized attribution; then
   legacy begin event when proposal_started_at_ms is set,
   else turn-item-started.  Item fields verbatim:
   executor_environment_id None, status InProgress,
   aggregated_output/exit_code/duration None. *)
let emit_exec_command_begin ~is_unified_exec_startup ~attribution
    ~recognize ~counter ~histogram ~track ~started_metric
    ~expected_metric ~build_item ~proposal_started_at_ms
    ~send_legacy_begin ~emit_started =
  (match (is_unified_exec_startup, attribution) with
   | true, Some attribution -> (
       match recognize (Some attribution) with
       | None -> ()
       | Some operation ->
           let tags = artifact_metric_tags operation in
           counter started_metric 1 tags;
           histogram expected_metric operation.ao_expected_output_count
             tags;
           track attribution operation)
   | _ -> ());
  let item = build_item () in
  match proposal_started_at_ms with
  | Some started_at_ms -> send_legacy_begin item started_at_ms
  | None -> emit_started item
type exec_stage =
  | Stage_begin
  | Stage_success of string * int * int
  | Stage_failure_output of string * int * int
  | Stage_failure_message of string
  | Stage_failure_rejected of string
(* emit_exec_stage: exit 0 Completed else Failed; message
   and rejected use exit -1, zero duration, Failed vs
   Declined. *)
let emit_exec_stage ~begin_ ~end_ stage =
  match stage with
  | Stage_begin -> begin_ ()
  | Stage_success (text, exit_code, duration_ms)
  | Stage_failure_output (text, exit_code, duration_ms) ->
      end_ text exit_code duration_ms
        (if exit_code = 0 then "Completed" else "Failed")
  | Stage_failure_message message -> end_ message (-1) 0 "Failed"
  | Stage_failure_rejected message -> end_ message (-1) 0 "Declined"
(* emit_exec_end: interaction_input None, aggregated
   output/exit/duration Some, executor id from ctx. *)
let emit_exec_end ~attribution ~serialized_fields ~build_item
    ~emit_completed =
  let plugin_id, script_path =
    plugin_attribution_fields ~serialized_fields attribution
  in
  emit_completed (build_item plugin_id script_path)
type tracker_update = Track_delta | Invalidate_tracker | No_tracker_update
(* emit_patch_end: FileChange completed first
   (auto_approved None, stdout/stderr Some); turn diff
   only when tracker changed and a diff existed before
   or exists after; missing diff renders empty. *)
let emit_patch_end ~emit_completed ~tracker ~track_delta ~invalidate
    ~has_unified_diff ~get_unified_diff ~send_turn_diff update =
  emit_completed ();
  match tracker with
  | None -> ()
  | Some () ->
      let had = has_unified_diff () in
      let changed =
        match update with
        | Track_delta -> track_delta (); true
        | Invalidate_tracker -> invalidate (); true
        | No_tracker_update -> false
      in
      let diff = get_unified_diff () in
      if changed && (had || diff <> None) then
        send_turn_diff (match diff with Some d -> d | None -> "")

(* executed_tool_calls.rs: poisoned locks recover the
   inner value (PoisonError::into_inner). *)
let lock_bodies ~lock = lock ()
module Executed_tool_calls_debug = struct
  let fmt () = "ExecutedToolCalls { .. }"
end
type recorded_state = {
  mutable rs_output_item_id : string option;
  mutable rs_calls : string list;
  mutable rs_late_truncated_indices : int list;
  mutable rs_result_metadata_updated : bool;
  mutable rs_truncated_call_index_by_id : (string * int) list;
  mutable rs_binding_valid : bool;
  mutable rs_pending_calls : string list;
}
let clear_late_truncated_metadata state ~discard ~set_default_metadata =
  let indices = state.rs_late_truncated_indices in
  state.rs_late_truncated_indices <- [];
  List.iter
    (fun index ->
      match List.nth_opt state.rs_calls index with
      | None -> ()
      | Some call ->
          discard call;
          set_default_metadata call;
          state.rs_result_metadata_updated <- true)
    indices;
  state.rs_truncated_call_index_by_id <- []
let invalidate_output state ~discard_call ~discard
    ~set_default_metadata =
  (match state.rs_output_item_id with
   | Some _ ->
       state.rs_output_item_id <- None;
       List.iter discard_call state.rs_calls
   | None -> ());
  clear_late_truncated_metadata state ~discard ~set_default_metadata
(* Unbound rows lose IDs at attachment; only a live turn
   (strong_count <> 0) has bytes to release. *)
let invalidate_binding state ~turn_strong_count ~discard_call =
  let was_valid = state.rs_binding_valid in
  state.rs_binding_valid <- false;
  if was_valid && turn_strong_count <> 0 then
    List.iter discard_call state.rs_pending_calls
let lock_state ~lock = lock ()
(* reserve_direct_call: no recorder state or a full
   pending counter (MAX_PENDING_EXECUTED_TOOL_CALLS)
   yields None; otherwise increments (Relaxed CAS). *)
let reserve_direct_call ~state ~pending ~max_pending ~make_permit =
  match state with
  | None -> None
  | Some recording ->
      if !pending < max_pending then begin
        incr pending;
        Some (make_permit recording)
      end
      else None

(* network_approval.rs *)
type host_approval_key = {
  hak_environment_id : string;
  hak_host : string;
  hak_protocol : string;
  hak_port : int;
}
let from_request ~host ~port ~protocol_label ~protocol ~environment_id =
  { hak_environment_id = environment_id;
    hak_host = String.lowercase_ascii host;
    hak_protocol = protocol_label protocol;
    hak_port = port }
let abandoned_network_approval_outcome ~is_cancelled ~message =
  if is_cancelled then Some message else None
type pending_decision = Allow_once | Allow_for_session | Deny_decision
let to_network_decision ~reason_not_allowed = function
  | Allow_once | Allow_for_session -> `Allow
  | Deny_decision -> `Deny reason_not_allowed
(* OnceCell set: notify waiters only on first set. *)
let set_decision cell ~notify decision =
  match !cell with
  | Some _ -> ()
  | None -> cell := Some decision; notify ()
(* review_user_prompt: per-host 1-permit queue; queued
   waiters hold elicitation/timing guards; a closed
   queue (session grant committed) approves; then a
   session host decision short-circuits the prompt,
   deny carrying policy_denial. *)
let review_user_prompt ~try_acquire ~hold_queued ~acquire ~set_permit
    ~session_host_decision ~policy_denial ~prompt =
  let queued =
    match try_acquire () with
    | Some permit -> set_permit permit; false
    | None -> hold_queued (); true
  in
  if queued then
    match acquire () with
    | None -> `Approved
    | Some permit ->
        set_permit permit;
        (match session_host_decision () with
         | Some `Allow -> `Approved
         | Some `Deny -> `Denied policy_denial
         | None -> prompt ())
  else
    match session_host_decision () with
    | Some `Allow -> `Approved
    | Some `Deny -> `Denied policy_denial
    | None -> prompt ()
let cancel_execution_if_denied ~execution_cancellation decision =
  match (decision, execution_cancellation) with
  | Deny_decision, Some cancel -> cancel ()
  | _ -> ()
let approval_id_for_key key =
  Printf.sprintf "network#%s#%s#%s#%d" key.hak_environment_id
    key.hak_protocol key.hak_host key.hak_port

(* orchestrator.rs *)
(* run_attempt: begin network approval first (error
   returns with no deferred); run with approval-derived
   cancellation token/proxy; success defers approval,
   error finalizes it (finalize error replaces result). *)
let run_attempt ~begin_approval ~run ~into_deferred ~finish_deferred =
  match begin_approval () with
  | Error err -> (Error err, None)
  | Ok None -> (run None, None)
  | Ok (Some approval) ->
      let result = run (Some approval) in
      let deferred = into_deferred approval in
      (match result with
       | Ok _ -> (result, Some deferred)
       | Error _ -> (
           match finish_deferred deferred with
           | Error err -> (Error err, None)
           | Ok () -> (result, None)))
let sandbox_outcome_from_tool_error = function
  | `Sandbox_denied -> Some "denied"
  | `Sandbox_timeout -> Some "timed_out"
  | `Sandbox_signal -> Some "signal"
  | `Other_codex_error | `Rejected -> None
let build_denial_reason_from_output _output =
  "command failed; retry without sandbox?"

(* registry.rs trait defaults *)
module Tool_runtime_defaults = struct
  let immutable_spec () = None
  let code_mode_spec () = None
  let cached_code_mode_definitions _schema_options _catalog_format = None
  let mcp_tool_info () = None
  let on_tool_result_accepted _invocation _result = ()
  let pre_tool_use_cwd _invocation = Ok None
end
let preserve_hook_selector input ~field ~expected =
  match input with
  | Json.Object fields ->
      (match List.assoc_opt field fields with
       | Some value when value <> expected ->
           Error
             (Printf.sprintf
                "PreToolUse hook cannot change the tool environment (%s)"
                field)
       | _ ->
           if expected = Json.Null then Ok fields
           else
             Ok
               ((field, expected)
                :: List.filter (fun (name, _) -> name <> field) fields))
  | _ -> Error "expected an object for rewritten tool arguments"
module Observed_output = struct
  let set_handler_duration_ms ~original ms = original ms
  let into_code_mode_result ~original payload = original payload
end
(* First terminal outcome claims the finish notification. *)
let notify_tool_finish_if_unclaimed ~call_state ~notify outcome =
  match call_state with
  | Some cell when !cell <> None -> false
  | Some cell -> cell := Some outcome; notify outcome; true
  | None -> notify outcome; true
(* handle_any_tool: stamp handler start, run, build
   result, capture delivery, then pollute memory mode
   ("tool_output") only for external context when
   disable_on_external_context is set. *)
let handle_any_tool ~set_handler_started ~handle ~post_payload
    ~capture_delivery ~contains_external_context
    ~disable_on_external_context ~mark_polluted =
  set_handler_started ();
  match handle () with
  | Error err -> Error err
  | Ok output ->
      let payload = post_payload output in
      capture_delivery output payload;
      if contains_external_context output && disable_on_external_context
      then
        match mark_polluted "tool_output" with
        | Error err -> Error err
        | Ok () -> Ok (output, payload)
      else Ok (output, payload)
let apply_post_tool_use ~run_hooks ~record_contexts = function
  | None -> Ok None
  | Some payload -> (
      match run_hooks payload with
      | Error err -> Error err
      | Ok outcome -> (
          match record_contexts outcome with
          | Error err -> Error err
          | Ok () -> Ok (Some outcome)))
(* function_post_tool_use_payload: Function payload,
   success_for_logging and a hook match are all required;
   parent id None; input falls back to parsed arguments;
   response falls back to serialized FunctionCallOutput
   body, and no response means no payload. *)
let function_post_tool_use_payload ~is_function ~arguments
    ~success_for_logging ~has_match ~tool_cwd ~tool_name ~tool_use_id
    ~post_input ~post_response ~fallback_response =
  if not is_function then None
  else if not success_for_logging then None
  else if not (has_match tool_name) then None
  else
    match
      (match post_response with
       | Some _ as response -> response
       | None -> fallback_response ())
    with
    | None -> None
    | Some tool_response ->
        Some
          ( tool_cwd, tool_name, tool_use_id, None,
            (match post_input with
             | Some input -> input
             | None -> arguments ()),
            tool_response )
let function_hook_tool_input arguments =
  if String.trim arguments = "" then Json.Object []
  else
    match Json.of_string arguments with
    | Ok value -> value
    | Error _ -> Json.String arguments
let unsupported_tool_call_message ~is_custom ~tool_name =
  if is_custom then "unsupported custom tool call: " ^ tool_name
  else "unsupported call: " ^ tool_name
module Tool_call_debug = struct
  let fmt ~tool_name ~call_id =
    Printf.sprintf "ToolCall { tool_name: %S, call_id: %S, .. }"
      tool_name call_id
end

(* router.rs: CodeModeOnly hides builtin async-send
   tools from non-code-mode sources ("{name} requires
   code mode"); worker self-stop is observed for native
   send_message/post and fires unless dispatch succeeds
   with success_for_logging. *)
let dispatch_tool_call_with_code_mode_result_inner ~code_mode_only
    ~from_code_mode ~registered ~is_builtin_async_send ~is_hidden
    ~code_mode_name ~worker_stop ~dispatch ~send_failed =
  if
    code_mode_only && not from_code_mode && registered
    && is_builtin_async_send && is_hidden
  then Error (code_mode_name ^ " requires code mode")
  else
    let result = dispatch () in
    (match (worker_stop, result) with
     | Some (), Ok true -> ()
     | Some (), _ -> send_failed ()
     | None, _ -> ());
    result
(* sandboxing.rs defaults *)
type ask_for_approval =
  | Unless_trusted
  | Never_ask
  | On_request
  | Granular of bool
module Sandboxing_defaults = struct
  let wants_no_sandbox_approval = function
    | Unless_trusted -> true
    | Never_ask | On_request -> false
    | Granular sandbox_approval -> sandbox_approval
  let command_approval () = None
  let uses_executor_managed_process_sandbox _req = false
  let network_approval_spec _req _ctx = None
end
(* spec_plan.rs *)
let append_tool_search_executor ~deferred_tool_world_state ~get_or_build
    ~register ~exposure =
  let listing =
    if deferred_tool_world_state then "Omit" else "Include"
  in
  register (get_or_build listing) exposure
let code_mode_namespace_name ~namespace ~descriptions =
  match namespace with
  | None -> None
  | Some namespace -> List.assoc_opt namespace descriptions
(* tool_dispatch_trace.rs *)
type dispatch_source =
  | Direct_source
  | Direct_plaintext_source
  | Code_mode_source of string * string
let tool_dispatch_payload = function
  | `Function arguments -> `Function arguments
  | `Tool_search arguments -> `Tool_search arguments
  | `Custom input -> `Custom input
let tool_dispatch_invocation ~thread_id ~turn_id ~call_id ~tool_name
    ~namespace ~is_default_namespace ~payload source =
  let requester =
    match source with
    | Direct_source | Direct_plaintext_source -> `Model call_id
    | Code_mode_source (cell_id, runtime_call_id) ->
        `Code_cell (cell_id, runtime_call_id)
  in
  Some
    ( thread_id, turn_id, call_id, tool_name,
      (if is_default_namespace then None else namespace),
      requester, tool_dispatch_payload payload )
let tool_dispatch_result ~response_item ~code_mode_json source =
  match source with
  | Direct_source | Direct_plaintext_source ->
      Some (`Direct_response response_item)
  | Code_mode_source _ -> Some (`Code_mode_response code_mode_json)
(* code_mode/mod.rs *)
let truncate_code_mode_result ~resolve_max_tokens ~truncate items
    max_output_tokens =
  truncate items (resolve_max_tokens max_output_tokens)
let serialize_function_tool_arguments ~tool_name input =
  match input with
  | None -> Ok "{}"
  | Some (Json.Object _ as value) -> Ok (Json.to_string value)
  | Some _ ->
      Error
        (Printf.sprintf "tool `%s` expects a JSON object for arguments"
           tool_name)
let build_function_tool_payload ~tool_name input =
  match serialize_function_tool_arguments ~tool_name input with
  | Ok arguments -> Ok (`Function arguments)
  | Error err -> Error err
let build_freeform_tool_payload ~tool_name input =
  match input with
  | Some (Json.String input) -> Ok (`Custom input)
  | _ -> Error (Printf.sprintf "tool `%s` expects a string input" tool_name)
(* code_mode/output.rs: no host duration, no rewrite;
   body[0] becomes the wall-time header, overhead may be
   slightly negative from ms quantization. *)
module Code_mode_output = struct
  let set_handler_duration_ms ~host_seconds ~status body
      handler_duration_ms =
    match host_seconds with
    | None -> body
    | Some host_seconds ->
        let total_seconds = float_of_int handler_duration_ms /. 1000.0 in
        let overhead_seconds = total_seconds -. host_seconds in
        let header =
          Printf.sprintf
            "%s\nWall time %.3f seconds (code-mode %.3f seconds; overhead %.3f seconds)\nOutput:\n"
            status total_seconds host_seconds overhead_seconds
        in
        (match body with
         | _ :: rest -> header :: rest
         | [] -> [ header ])
end

(* executed_tool_calls/request_metadata.rs *)
let has_direct_call_metadata ~cell_id ~has_calls =
  cell_id = None && has_calls
let clear_direct_call_metadata ~has_direct ~clear items =
  List.iter (fun item -> if has_direct item then clear item) items
(* code_mode_input_matches_output: exec CustomToolCall
   with call_id = origin, or wait FunctionCall (default
   namespace, WAIT_TOOL_NAME, call_id <> origin) whose
   JSON arguments cell_id equals the runtime cell. *)
let code_mode_input_matches_output ~wait_tool_name input output ~origin
    ~runtime_cell =
  match (input, output) with
  | `Custom_call (is_exec_name, call_id), `Custom_output ->
      call_id = origin && is_exec_name
  | `Function_call (name, is_default_namespace, call_id, arguments),
    `Function_output ->
      call_id <> origin && name = wait_tool_name && is_default_namespace
      && (match Json.of_string arguments with
          | Ok (Json.Object fields) ->
              List.assoc_opt "cell_id" fields
              = Some (Json.String runtime_cell)
          | _ -> false)
  | _ -> false
(* attach_pending_to_prompt_with_state phase order:
   1 clear pending wrapper origins; empty output cells,
     retained calls and retry cache -> false.
   2 count outputs; input index unique-or-None.
   3 truncated bindings: any output with count <> 1,
      unmatched input, non-empty inventory or retry
      mismatch marks its cell untrusted; invalidate those
      bindings/outputs before cloning anything.
   4 retry cache drops updated records; walk items in
      reverse attaching retained/cached calls (direct
      metadata skipped), validating first delta input,
      completeness needs can_prove_wait_completion or a
      CustomToolCallOutput; keep truncated binding while
      dispatch open or late backfill eligible.
   5 Sampling requests drop still-pending retained
      outputs; compaction retries keep them.
   6 revalidate inventory/input; lost evidence clears
      complete permanently and invalidates siblings.
   7 clear tool result ids unless retained output id
      matches; sync complete marks; return attached. *)
let attach_pending_to_prompt_with_state ~clear_wrapper_origins
    ~is_empty ~validate_truncated ~prune_retry_cache ~attach_reverse
    ~is_sampling ~drop_pending ~revalidate ~sync_marks =
  clear_wrapper_origins ();
  if is_empty () then false
  else begin
    validate_truncated ();
    prune_retry_cache ();
    let attached = attach_reverse () in
    if is_sampling then drop_pending ();
    revalidate ();
    sync_marks ();
    attached
  end
