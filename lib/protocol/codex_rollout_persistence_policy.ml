(* Protocol round 20, part 3: rollout policy.rs live
   bodies (T2 protocol, 2026-12-23; transcription only,
   hard rule until 2026-12-24 07:36 CST).

   Upstream: codex-rs/rollout/src/policy.rs --
   persisted_rollout_item(s)/into_persisted_rollout_items,
   should_persist_response_item(_for_memories),
   persisted_event_msg, persisted_item_completed_event,
   truncate_mcp_tool_call, has_ambiguous_account, and
   the persisted-size constants/markers verbatim
   (copy-first). Earlier rounds named policy.rs in
   census tables but never transcribed these bodies
   (round-20 pub-fn census: persisted_* unnamed).

   Representation: rollout JSONL envelope JSON
   ({type,payload} as in Codex_rollout) + EventMsg /
   TurnItem / ResponseItem wire JSON. Borrowed vs Owned
   (Cow) collapses to value equality: [persisted_*]
   returns None for dropped, Some item otherwise, with
   the projected/truncated copy when upstream rewrites.

   Reuse (iron rule): truncate_middle_with_marker,
   serialized_json_bytes, truncate_mcp_tool_result and
   call_tool_result_without_auth_challenge from round
   18 utils live; call_tool_result record shape from
   Codex_event_payloads; Codex_json (ococ lib/json.ml
   shape). ococ has no rollout persistence policy with
   codex semantics; no dune dependency on the ococ
   library. *)

module J = Codex_json
module P = Codex_event_payloads
module U = Codex_output_truncation_utils

(* Persisted-size constants + markers verbatim. *)
let persisted_mcp_arguments_max_bytes = 256 * 1024
let persisted_mcp_error_max_bytes = 64 * 1024
let persisted_mcp_error_truncation_marker =
  "\n... MCP error truncated for persistence ...\n"

let persisted_mcp_result_max_bytes = 64 * 1024
let persisted_command_output_max_bytes = 64 * 1024
let persisted_command_output_truncation_marker =
  "\n... command output truncated for persistence ...\n"

type thread_history_mode = Legacy | Paginated

let thread_history_mode_of_wire = function
  | "paginated" -> Paginated
  | _ -> Legacy (* #[default] Legacy *)

let thread_history_mode_to_wire = function
  | Legacy -> "legacy"
  | Paginated -> "paginated"

(* ---------- JSON helpers ---------- *)

let payload_of envelope =
  Option.value (J.find "payload" envelope)
    ~default:(J.Object [])

let with_payload envelope payload =
  match envelope with
  | J.Object fields ->
      J.Object
        (List.map
           (fun (k, v) ->
             if k = "payload" then (k, payload) else (k, v))
           fields)
  | other -> other

let set_field obj key value =
  match obj with
  | J.Object fields ->
      if List.mem_assoc key fields then
        J.Object
          (List.map
             (fun (k, v) ->
               if k = key then (k, value) else (k, v))
             fields)
      else J.Object (fields @ [ (key, value) ])
  | other -> other

let remove_field obj key =
  match obj with
  | J.Object fields ->
      J.Object (List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

(* ---------- ResponseItem persistence gates ---------- *)

(* should_persist_response_item: everything except
   compaction_trigger and Other (unknown type). *)
let should_persist_response_item item =
  match J.opt_string item "type" with
  | Some
      ("additional_tools" | "message" | "agent_message"
      | "reasoning" | "local_shell_call" | "function_call"
      | "tool_search_call" | "function_call_output"
      | "tool_search_output" | "custom_tool_call"
      | "custom_tool_call_output" | "web_search_call"
      | "image_generation_call" | "configuration_update"
      | "compaction" | "context_compaction") -> true
  | _ -> false

(* should_persist_response_item_for_memories: developer
   messages excluded; reasoning/additional-tools/
   configuration/image/compaction excluded. *)
let should_persist_response_item_for_memories item =
  match J.opt_string item "type" with
  | Some "message" -> J.opt_string item "role" <> Some "developer"
  | Some
      ("agent_message" | "local_shell_call" | "function_call"
      | "tool_search_call" | "function_call_output"
      | "tool_search_output" | "custom_tool_call"
      | "custom_tool_call_output" | "web_search_call") ->
      true
  | _ -> false

(* ---------- MCP call truncation ---------- *)

(* CallToolResult JSON <-> round-18 record shape. *)
(* Wire CallToolResult is camelCase (mcp.rs rename_all);
   snake spellings are internal legacy fixtures.  Read camel
   first, then snake, null as None, so a wire isError is
   never dropped on the truncation / auth-strip path
   (unit-test round 14). *)
let call_tool_result_of_json j : P.call_tool_result =
  let opt_field camel snake =
    match J.find camel j with
    | Some J.Null -> None
    | Some v -> Some v
    | None -> (
        match J.find snake j with
        | None | Some J.Null -> None
        | Some v -> Some v)
  in
  { P.ctr_content = J.array_or j "content";
    ctr_structured_content =
      opt_field "structuredContent" "structured_content";
    ctr_is_error =
      (match J.opt_bool j "isError" with
       | Some _ as b -> b
       | None -> J.opt_bool j "is_error");
    ctr_meta = opt_field "_meta" "meta" }

(* has_ambiguous_account: codex_apps call whose
   requested link_id is non-blank and differs from the
   resolved link_id. Blank check is Rust trim
   (Pattern_White_Space, fix round 3). *)
let has_ambiguous_account call =
  J.opt_string call "server" = Some "codex_apps"
  &&
  match J.find "arguments" call with
  | Some arguments -> (
      match J.opt_string arguments "link_id" with
      | Some requested ->
          (* McpToolCallItem wire is camelCase (items.rs
             rename_all); snake was read here and the
             ambiguous-account check never fired on wire
             items (upstream policy unit tests). *)
          J.rust_trim requested <> ""
          && Some requested
             <> (match J.opt_string call "linkId" with
                 | Some _ as v -> v
                 | None -> J.opt_string call "link_id")
      | None -> false)
  | None -> false

(* truncate_mcp_tool_call: arguments projection (unless
   metadata.persist_full_mcp_arguments), auth-challenge
   strip, result truncation, error truncation -- in
   upstream order, each step reading the ORIGINAL call
   fields where upstream does. *)
let truncate_mcp_tool_call call metadata =
  let projected = ref call in
  let persist_full =
    match metadata with
    | Some meta ->
        J.bool_or meta "persist_full_mcp_arguments" false
    | None -> false
  in
  let arguments =
    Option.value (J.find "arguments" call) ~default:J.Null
  in
  if
    (not persist_full)
    && U.serialized_json_bytes arguments
       > persisted_mcp_arguments_max_bytes
  then begin
    projected := set_field !projected "arguments" J.Null;
    if has_ambiguous_account call then begin
      projected :=
        remove_field
          (remove_field !projected "mcpAppResourceUri")
          "mcp_app_resource_uri";
      projected :=
        remove_field (remove_field !projected "mcpAppUi") "mcp_app_ui";
      (* Retain the mismatch for resource links when
         replaying the call. *)
      let selector =
        J.Object
          [ ( "link_id",
              Option.value (J.find "link_id" arguments)
                ~default:J.Null ) ]
      in
      if
        U.serialized_json_bytes selector
        <= persisted_mcp_arguments_max_bytes
      then
        projected := set_field !projected "arguments" selector
      else
        projected :=
          remove_field
            (remove_field !projected "connectorId")
            "connector_id"
    end
  end;
  (* Truncation can include serialized metadata in the
     text preview: strip auth challenge first. *)
  (match J.find "result" call with
   | Some (J.Object _ as result) ->
       let stripped =
         U.call_tool_result_without_auth_challenge
           (call_tool_result_of_json result)
       in
       projected :=
         set_field !projected "result"
           (P.call_tool_result_to_json stripped)
   | _ -> ());
  (match J.find "result" !projected with
   | Some (J.Object _ as result) ->
       let truncated =
         U.truncate_mcp_tool_result
           (call_tool_result_of_json result)
           persisted_mcp_result_max_bytes
       in
       projected :=
         set_field !projected "result"
           (P.call_tool_result_to_json truncated)
   | _ -> ());
  (match J.find "error" call with
   | Some error -> (
       match J.opt_string error "message" with
       | Some message
         when String.length message
              > persisted_mcp_error_max_bytes ->
           projected :=
             set_field !projected "error"
               (J.Object
                  [ ( "message",
                      J.String
                        (U.truncate_middle_with_marker message
                           persisted_mcp_error_max_bytes
                           persisted_mcp_error_truncation_marker)
                    ) ])
       | _ -> ())
   | None -> ());
  !projected

(* ---------- ItemCompleted persistence ---------- *)

(* persisted_item_completed_event. Legacy keeps only
   items with no lossless raw ResponseItem or legacy
   equivalent; Paginated truncates oversized command
   output and MCP calls. *)
let persisted_item_completed_event ev history_mode metadata =
  let item =
    Option.value (J.find "item" ev) ~default:(J.Object [])
  in
  let item_type = J.opt_string item "type" in
  match history_mode with
  | Legacy ->
      let keep =
        match item_type with
        | Some ("FunctionCallOutput" | "Plan") -> true
        | Some "Extension" ->
            (* ExtensionItem::Sleep only; the flattened
               envelope kind is clock.sleep (ext/items) *)
            J.opt_string item "kind" = Some "clock.sleep"
        | Some "ImageView" ->
            Option.is_some (J.opt_string item "environment_id")
        | Some "SubAgentActivity" ->
            J.opt_string item "kind" = Some "completed"
        | _ -> false
      in
      if keep then Some ev else None
  | Paginated -> (
      match item_type with
      | Some "CommandExecution" -> (
          match J.opt_string item "aggregated_output" with
          | Some output
            when String.length output
                 > persisted_command_output_max_bytes ->
              let truncated =
                U.truncate_middle_with_marker output
                  persisted_command_output_max_bytes
                  persisted_command_output_truncation_marker
              in
              Some
                (set_field ev "item"
                   (set_field item "aggregated_output"
                      (J.String truncated)))
          | _ -> Some ev)
      | Some "McpToolCall" ->
          Some
            (set_field ev "item"
               (truncate_mcp_tool_call item metadata))
      | _ -> Some ev)

(* ---------- EventMsg persistence ---------- *)

(* persisted_event_msg: durable set, legacy-only set,
   transient set -- membership verbatim from upstream
   match arms (EventMsg snake_case tags). *)
let persisted_event_msg ev history_mode metadata =
  match J.opt_string ev "type" with
  | Some "raw_response_completed" ->
      (* only with a guardian assessment attached *)
      if Option.is_some (J.find "guardian" ev) then Some ev
      else None
  | Some "item_completed" ->
      persisted_item_completed_event ev history_mode metadata
  | Some
      ("token_count" | "thread_goal_updated"
      | "thread_rolled_back" | "turn_aborted" | "task_started"
      | "turn_started" | "task_complete" | "turn_complete"
      | "thread_settings_applied") ->
      Some ev
  | Some "mcp_tool_call_end" ->
      if history_mode <> Legacy then None
      else
        (* strip auth challenge from an Ok result *)
        (match J.find "result" ev with
         | Some (J.Object fields) -> (
             match List.assoc_opt "Ok" fields with
             | Some (J.Object _ as result) ->
                 let stripped =
                   U.call_tool_result_without_auth_challenge
                     (call_tool_result_of_json result)
                 in
                 Some
                   (set_field ev "result"
                      (J.Object
                         [ ( "Ok",
                             P.call_tool_result_to_json
                               stripped ) ]))
             | _ -> Some ev)
         | _ -> Some ev)
  | Some
      ("user_message" | "agent_message" | "agent_reasoning"
      | "agent_reasoning_raw_content" | "entered_review_mode"
      | "exited_review_mode" | "patch_apply_end"
      | "context_compacted" | "web_search_end"
      | "image_generation_end") ->
      if history_mode = Legacy then Some ev else None
  | Some "sub_agent_activity" ->
      if
        history_mode = Legacy
        && J.opt_string ev "kind" <> Some "completed"
      then Some ev
      else None
  | Some
      ("error" | "thread_queue_changed" | "guardian_assessment"
      | "exec_command_end" | "view_image_tool_call"
      | "collab_agent_spawn_end"
      | "collab_agent_interaction_end" | "collab_waiting_end"
      | "collab_close_end" | "collab_resume_end"
      | "dynamic_tool_call_request"
      | "dynamic_tool_call_response" | "warning"
      | "auth_recovery_started" | "auth_recovery_completed"
      | "guardian_warning" | "realtime_conversation_started"
      | "realtime_conversation_sdp"
      | "realtime_conversation_realtime"
      | "realtime_conversation_closed" | "safety_buffering"
      | "model_reroute" | "model_verification"
      | "turn_moderation_metadata"
      | "agent_reasoning_section_break" | "private_session_event"
      | "raw_response_item" | "session_configured"
      | "environment_connected" | "environment_disconnected"
      | "mcp_tool_call_begin" | "exec_command_begin"
      | "terminal_interaction" | "mcp_tool_call_progress"
      | "exec_command_output_delta" | "exec_approval_request"
      | "request_permissions" | "request_user_input"
      | "elicitation_request" | "elicitation_abandoned"
      | "network_approval_resolved" | "permission_reply_error"
      | "apply_patch_approval_request" | "stream_error"
      | "patch_apply_begin" | "patch_apply_updated" | "turn_diff"
      | "realtime_conversation_list_voices_response"
      | "mcp_startup_update" | "mcp_startup_complete"
      | "web_search_begin" | "plan_update" | "shutdown_complete"
      | "deprecation_notice" | "item_started" | "hook_started"
      | "hook_completed" | "agent_message_content_delta"
      | "plan_delta" | "reasoning_content_delta"
      | "reasoning_raw_content_delta" | "image_generation_begin"
      | "collab_agent_spawn_begin"
      | "collab_agent_interaction_begin" | "collab_waiting_begin"
      | "collab_close_begin" | "collab_resume_begin") ->
      None
  | _ -> None

(* ---------- RolloutItem persistence ---------- *)

(* persisted_rollout_item over the JSONL envelope.
   Event metadata rides in payload-adjacent "metadata"
   when present (RolloutEventMetadata). *)
let persisted_rollout_item envelope history_mode =
  match J.opt_string envelope "type" with
  | Some "response_item" ->
      let payload = payload_of envelope in
      (* ResponseItemEnvelope wraps the item; bare item
         payloads are accepted as-is. *)
      let item =
        Option.value (J.find "item" payload) ~default:payload
      in
      if should_persist_response_item item then Some envelope
      else None
  | Some
      ("inter_agent_communication"
      | "inter_agent_communication_metadata") ->
      Some envelope
  | Some "event_msg" ->
      let metadata = J.find "metadata" envelope in
      Option.map
        (fun ev -> with_payload envelope ev)
        (persisted_event_msg (payload_of envelope)
           history_mode metadata)
  | Some "realtime_item" ->
      if history_mode = Paginated then Some envelope
      else None
  | Some
      ("compacted" | "turn_context" | "token_usage_record"
      | "world_state" | "retained_context"
      | "security_risk_score" | "dynamic_tools_updated"
      | "session_meta") ->
      (* Persist executive markers so flows (compaction,
         API turns) can be analyzed. *)
      Some envelope
  | _ -> None

let persisted_rollout_items items history_mode =
  List.filter_map
    (fun item -> persisted_rollout_item item history_mode)
    items

(* into_persisted_rollout_items: same filter over owned
   items (Borrowed keeps the original value). *)
let into_persisted_rollout_items = persisted_rollout_items
