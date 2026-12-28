(* Completeness deepening round 19 (2026-12-25): analytics reducer
   response/notification root supply, semantic 1:1 at 52baeae. Transcribes the
   arms round 18 left host-side: analytics/src/reducer.rs ingest_response
   (ThreadStart / ThreadResume / ThreadFork via emit_thread_initialized,
   TurnStart, TurnSteer, TurnInterrupt), ingest_notification (ThreadArchived /
   ThreadUnarchived, ItemStarted / ItemCompleted tool-item lifecycle incl. CUA
   started events and elicitation classification consumption,
   ItemGuardianApprovalReviewCompleted, ThreadClosed, ThreadRealtimeStarted /
   ThreadRealtimeClosed, TurnStarted, TurnDiffUpdated, TurnCompleted),
   maybe_emit_turn_event with codex_turn_event_params (critical-path flatten,
   sandbox / collaboration / reasoning-summary / personality modes, codex-error
   subreason ladder) and accepted_lines.rs
   (accepted_line_counts_from_unified_diff, accepted_line_event_input,
   fingerprint event requests, real repo-hash probe reused from the round-17
   module), plus the Custom arms ArtifactOperation (events.rs
   codex_artifact_operation_event_request), CodeModeToolCall (cell table, child
   attribution, sampling-response completion with subsequent-response emission)
   and ControlToolCall. Helpers transcribed: tracked_tool_item_id,
   cua_mcp_tool_identity (protocol node-repl connector check),
   tool_response_attribution / enrich_tool_response_event,
   tool_item_base / tool_item_event for every tracked payload
   variant, outcome ladders, command/file-change/dynamic
   content counts, web-search action/query counts,
   safe_plugin_relative_script_path (protocol
   is_safe_plugin_relative_path), guardian review subject /
   permission ladders, thread_archive_event_params.
   ingest_full is the complete dispatch: ClientResponse /
   Notification / the three Custom arms above run here,
   TurnResolvedConfig / TurnTokenUsage / TurnProfile delegate
   to round 18 then run maybe_emit_turn_event exactly as
   upstream, everything else delegates unchanged.
   queue_reducer_full adapts that onto the round-17 queue host
   record.  Bounds are upstream's MAX_TOOL_RESPONSE_ENTRIES
   (256) for cells, child-call and response-id tables and the
   pending tool-event queue.
   JSON boundary: protocol-shaped facts keep camelCase fields
   (notification {kind, threadId, turnId, item:{type,...},
   startedAtMs, ...}; response {kind, thread, model} /
   {kind:"TurnStart", turn:{id}} / {kind:"TurnSteer", turnId});
   Custom inputs keep snake_case (CodeModeToolCall nests
   {variant, ...}); turn_metadata is the TurnAnalyticsMetadata
   snapshot {root_turn_id, turn_trigger, codex_turn_source};
   permission_profile carries the derived predicates upstream
   reads ({kind, has_full_disk_write_access, network_enabled,
   writable_roots_empty}); approval_policy is a string or
   {granular: <config>}.  Copy complete first; literals
   verbatim. *)
module J = Codex_json
module T = Codex_analytics_events_traces
module R = Codex_provider_analytics_reducer_root_semantics
module Q = Codex_provider_analytics_queue_delivery_root_semantics
let registry_count = 52
let codex_provider_analytics_reducer_notification_root_registry_count = registry_count
let field = R.field
let str_field = R.str_field
let opt_str_field = R.opt_str_field
let bool_field = R.bool_field
let int64_field = R.int64_field
let opt_int64_field = R.opt_int64_field
let list_field = R.list_field
let opt_json = R.opt_json
let opt_str_json = R.opt_str_json
let opt_int64_json = R.opt_int64_json
let set_field = R.set_field
let event = R.event
let wire = R.wire
let starts_with = R.starts_with
let option_i64_to_u64 = R.option_i64_to_u64
let observed_duration_ms = R.observed_duration_ms
(* camelCase protocol field with snake_case fallback, so both
   spellings ingest identically at this boundary. *)
let cfield camel snake json = match J.get camel json with Some v -> v | None -> field snake json
let cstr camel snake json =
  match opt_str_field camel json with
  | Some s -> s
  | None -> str_field snake json
let copt_str camel snake json =
  match opt_str_field camel json with
  | Some _ as v -> v
  | None -> opt_str_field snake json
let cint64 camel snake json =
  match opt_int64_field camel json with
  | Some n -> n
  | None -> int64_field snake json
let copt_int64 camel snake json =
  match opt_int64_field camel json with
  | Some _ as v -> v
  | None -> opt_int64_field snake json
let clist camel snake json =
  match J.get_list camel json with
  | Some xs -> xs
  | None -> list_field snake json
(* ---------- protocol helpers ---------- *)
let is_node_repl_backed_server server =
  server = "node_repl" || server = "cua_repl"
let is_node_repl_backed_connector server connector_id =
  is_node_repl_backed_server server
  || (server = "codex_apps" && connector_id = Some "connector_openai_browser")
let is_ascii_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
let is_safe_plugin_relative_path path =
  path <> ""
  && not (starts_with path "/")
  && not (String.contains path '\\')
  && List.for_all
       (fun component ->
         component <> "" && component <> "." && component <> ".."
         && not
              (String.length component >= 2
              && component.[1] = ':'
              && is_ascii_alpha component.[0]))
       (String.split_on_char '/' path)
let safe_plugin_relative_script_path plugin_id script_path =
  match script_path with
  | Some path when is_safe_plugin_relative_path path -> (
      match plugin_id with Some _ -> Some path | None -> None)
  | _ -> None
(* ---------- tool response attribution ---------- *)
type tool_response_attribution = {
  tool_event_type : string option;
  cell_id : string option;
  parent_call_id : string option;
  originating_response_id : string option;
}
let cell_field key cell = opt_str_field key cell
let tool_response_attribution reducer ~thread_id ~turn_id ~item_id ~cell_id =
  let state =
    Hashtbl.find_opt reducer.R.tool_response_states (thread_id, turn_id)
  in
  let cells = Hashtbl.find_opt reducer.R.code_mode_cells thread_id in
  let has_response_id =
    match state with
    | Some state -> Hashtbl.mem state.R.response_ids_by_call_id item_id
    | None -> false
  in
  let has_cell_id =
    match state with
    | Some state -> Hashtbl.mem state.R.cell_ids_by_child_call_id item_id
    | None -> false
  in
  (* Classify only from evidence about this exact call ID. *)
  let tool_event_type =
    match (has_response_id, has_cell_id) with
    | true, false -> Some "model_tool_call"
    | false, true -> Some "inner_tool_call"
    | false, false | true, true -> None
  in
  let cell_id =
    match cell_id with
    | Some _ as id -> id
    | None -> (
        match state with
        | Some state ->
            Hashtbl.find_opt state.R.cell_ids_by_child_call_id item_id
        | None -> None)
  in
  let cell =
    match (cell_id, cells) with
    | Some id, Some cells -> Hashtbl.find_opt cells id
    | _ -> None
  in
  let parent_call_id =
    match cell with
    | Some cell -> (
        match cell_field "parent_call_id" cell with
        | Some parent when parent <> item_id -> Some parent
        | _ -> None)
    | None -> None
  in
  let originating_response_id =
    match state with
    | Some state -> (
        match Hashtbl.find_opt state.R.response_ids_by_call_id item_id with
        | Some _ as id -> id
        | None -> (
            match cell with
            | Some cell -> cell_field "originating_response_id" cell
            | None -> None))
    | None -> (
        match cell with
        | Some cell -> cell_field "originating_response_id" cell
        | None -> None)
  in
  { tool_event_type;
    cell_id = (match cell with Some _ -> cell_id | None -> None);
    parent_call_id;
    originating_response_id }
(* enrich_tool_response_event over the flattened base params. *)
let enrich_tool_response_event reducer ~thread_id ~turn_id event_json =
  let params = field "event_params" event_json in
  match opt_str_field "item_id" params with
  | None -> event_json
  | Some item_id ->
      let attribution =
        tool_response_attribution reducer ~thread_id ~turn_id ~item_id
          ~cell_id:(opt_str_field "cell_id" params)
      in
      let params =
        params
        |> set_field "tool_event_type" (opt_str_json attribution.tool_event_type)
        |> set_field "cell_id" (opt_str_json attribution.cell_id)
        |> set_field "parent_call_id" (opt_str_json attribution.parent_call_id)
        |> set_field "originating_response_id"
             (opt_str_json attribution.originating_response_id)
      in
      set_field "event_params" params event_json
(* record_tool_event with enrichment (upstream order: root/trigger
   from turn metadata, enrich, correlated check, bounded queue). *)
let record_tool_event_full reducer ~thread_id ~turn_id ~turn_metadata
    event_json emission =
  match R.tool_event_base event_json with
  | None -> [ event_json ]
  | Some _ ->
      let root_turn_id =
        match turn_metadata with
        | Some metadata -> field "root_turn_id" metadata
        | None -> J.null
      in
      let turn_trigger =
        match turn_metadata with
        | Some metadata -> field "turn_trigger" metadata
        | None -> J.null
      in
      let params = field "event_params" event_json in
      let params =
        if turn_trigger = J.null then params
        else set_field "turn_trigger" turn_trigger params
      in
      let params = set_field "root_turn_id" root_turn_id params in
      let event_json = set_field "event_params" params event_json in
      let event_json =
        enrich_tool_response_event reducer ~thread_id ~turn_id event_json
      in
      let params = field "event_params" event_json in
      let correlated =
        opt_str_field "cell_id" params <> None
        || opt_str_field "originating_response_id" params <> None
      in
      if emission = R.Immediate_unless_correlated && not correlated then
        [ event_json ]
      else begin
        let key = (thread_id, turn_id) in
        let state =
          match Hashtbl.find_opt reducer.R.tool_response_states key with
          | Some state -> state
          | None ->
              let state = R.default_tool_response_state () in
              Hashtbl.replace reducer.R.tool_response_states key state;
              state
        in
        let emitted =
          if Queue.length state.R.pending_tool_events
             = R.max_tool_response_entries
          then
            match Queue.take_opt state.R.pending_tool_events with
            | Some oldest -> [ oldest ]
            | None -> []
          else []
        in
        Queue.add event_json state.R.pending_tool_events;
        emitted
      end
(* ---------- tool item base / events ---------- *)
let tool_item_base ~thread_id ~turn_id ~item_id ~tool_name ~terminal_status
    ~failure_kind ~execution_duration_ms ~started_at_ms ~completed_at_ms
    ~connection ~thread ~metadata ~review_summary =
  let summary_field name default =
    match review_summary with
    | Some summary -> (
        match name with
        | "review_count" -> J.int64 summary.R.review_count
        | "guardian_review_count" -> J.int64 summary.R.guardian_review_count
        | "user_review_count" -> J.int64 summary.R.user_review_count
        | "final_approval_outcome" ->
            J.str
              (match summary.R.final_approval_outcome with
               | Some outcome -> outcome
               | None -> "unknown")
        | "requested_additional_permissions" ->
            J.bool summary.R.requested_additional_permissions
        | "requested_network_access" ->
            J.bool summary.R.requested_network_access
        | _ -> default)
    | None -> default
  in
  (* turn_trigger is skip_serializing_if None upstream; it is
     inserted by record_tool_event_full when metadata supplies it. *)
  [ ("thread_id", J.str thread_id);
    ("session_id", J.str metadata.R.session_id);
    ("turn_id", J.str turn_id);
    ("root_turn_id", J.null);
    ("item_id", J.str item_id);
    ("cell_id", J.null);
    ("parent_call_id", J.null);
    ("originating_response_id", J.null);
    ("subsequent_response_id", J.null);
    ("app_server_client", R.app_server_client thread connection);
    ("runtime", connection.R.runtime);
    ("thread_source", metadata.R.thread_source);
    ("subagent_source", opt_str_json metadata.R.subagent_source);
    ("parent_thread_id", opt_str_json metadata.R.parent_thread_id);
    ("tool_name", J.str tool_name);
    ("tool_event_type", J.null);
    ("started_at_ms", J.int64 started_at_ms);
    ("completed_at_ms", J.int64 completed_at_ms);
    ( "duration_ms",
      opt_int64_json (observed_duration_ms started_at_ms completed_at_ms) );
    ("execution_duration_ms", opt_int64_json execution_duration_ms);
    ("review_count", summary_field "review_count" (J.int 0));
    ("guardian_review_count", summary_field "guardian_review_count" (J.int 0));
    ("user_review_count", summary_field "user_review_count" (J.int 0));
    ( "final_approval_outcome",
      summary_field "final_approval_outcome" (J.str "unknown") );
    ("terminal_status", J.str (wire T.tool_item_terminal_status_wire terminal_status));
    ( "failure_kind",
      match failure_kind with
      | Some kind -> J.str (wire T.tool_item_failure_kind_wire kind)
      | None -> J.null );
    ( "requested_additional_permissions",
      summary_field "requested_additional_permissions" (J.bool false) );
    ( "requested_network_access",
      summary_field "requested_network_access" (J.bool false) ) ]
let command_execution_tool_name = function
  | "unifiedExecStartup" | "unifiedExecInteraction" | "UnifiedExecStartup"
  | "UnifiedExecInteraction" ->
      "unified_exec"
  | "userShell" | "UserShell" -> "user_shell"
  | _ -> "shell"
let command_execution_outcome = function
  | "completed" | "Completed" -> Some ("Completed", None)
  | "failed" | "Failed" -> Some ("Failed", Some "ToolError")
  | "declined" | "Declined" -> Some ("Rejected", Some "ApprovalDenied")
  | _ -> None
let patch_apply_outcome = command_execution_outcome
let mcp_tool_call_outcome = function
  | "completed" | "Completed" -> Some ("Completed", None)
  | "failed" | "Failed" -> Some ("Failed", Some "ToolError")
  | _ -> None
let dynamic_tool_call_outcome = mcp_tool_call_outcome
let collab_tool_call_outcome = function
  | "completed" | "Completed" -> Some ("Completed", None)
  | "interrupted" | "Interrupted" -> Some ("Interrupted", None)
  | "failed" | "Failed" -> Some ("Failed", Some "ToolError")
  | _ -> None
let image_generation_outcome status =
  match status with
  | "failed" | "error" -> ("Failed", Some "ToolError")
  | _ -> ("Completed", None)
let collab_agent_tool_name = function
  | "spawnAgent" | "SpawnAgent" -> "spawn_agent"
  | "sendInput" | "SendInput" -> "send_input"
  | "resumeAgent" | "ResumeAgent" -> "resume_agent"
  | "wait" | "Wait" -> "wait_agent"
  | "closeAgent" | "CloseAgent" -> "close_agent"
  | "sendMessage" | "SendMessage" -> "send_message"
  | "followupTask" | "FollowupTask" -> "followup_task"
  | "interruptAgent" | "InterruptAgent" -> "interrupt_agent"
  | "listAgents" | "ListAgents" -> "list_agents"
  | other -> other
let command_action_counts actions =
  let count kind =
    List.fold_left
      (fun acc action ->
        if str_field "type" action = kind then acc + 1 else acc)
      0 actions
  in
  ( List.length actions,
    count "read",
    count "listFiles",
    count "search",
    count "unknown" )
let file_change_counts changes =
  List.fold_left
    (fun (add, update, delete, move) change ->
      let kind = cfield "kind" "kind" change in
      match str_field "type" kind with
      | "add" -> (add + 1, update, delete, move)
      | "delete" -> (add, update, delete + 1, move)
      | "update" ->
          if copt_str "movePath" "move_path" kind <> None then
            (add, update, delete, move + 1)
          else (add, update + 1, delete, move)
      | _ -> (add, update, delete, move))
    (0, 0, 0, 0) changes
let dynamic_content_counts items =
  let count kind =
    List.fold_left
      (fun acc item ->
        if str_field "type" item = kind then acc + 1 else acc)
      0 items
  in
  (List.length items, count "inputText", count "inputImage", count "inputAudio")
let web_search_action_kind action =
  match str_field "type" action with
  | "search" -> "search"
  | "openPage" -> "open_page"
  | "findInPage" -> "find_in_page"
  | _ -> "other"
let trim s =
  let len = String.length s in
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec first i = if i < len && is_space s.[i] then first (i + 1) else i in
  let rec last i = if i > 0 && is_space s.[i - 1] then last (i - 1) else i in
  let a = first 0 and b = last len in
  if b <= a then "" else String.sub s a (b - a)
let web_search_query_count query action =
  match action with
  | Some action -> (
      match str_field "type" action with
      | "search" -> (
          match J.get_list "queries" action with
          | Some queries -> Some (List.length queries)
          | None -> (
              match opt_str_field "query" action with
              | Some _ -> Some 1
              | None -> None))
      | _ -> None)
  | None -> if trim query <> "" then Some 1 else None
let tracked_tool_item_id item =
  match str_field "type" item with
  | "commandExecution" | "fileChange" | "mcpToolCall" | "dynamicToolCall"
  | "collabAgentToolCall" | "webSearch" | "imageGeneration" ->
      opt_str_field "id" item
  | _ -> None
let cua_mcp_tool_identity item =
  if str_field "type" item <> "mcpToolCall" then None
  else
    let server = str_field "server" item in
    let tool = str_field "tool" item in
    let connector_id =
      match cfield "appContext" "app_context" item with
      | J.Null -> None
      | context -> copt_str "connectorId" "connector_id" context
    in
    if tool = "js" && is_node_repl_backed_connector server connector_id then
      Some
        ( server,
          tool,
          copt_str "pluginId" "plugin_id" item,
          connector_id )
    else None
let sandbox_backend_tag = function
  | "none" | "None" -> Some "none"
  | "macosSeatbelt" | "MacosSeatbelt" -> Some "seatbelt"
  | "linuxSeccomp" | "LinuxSeccomp" -> Some "seccomp"
  | "windowsRestrictedToken" | "WindowsRestrictedToken" ->
      Some "windows_sandbox"
  | "windowsMxc" | "WindowsMxc" -> Some "windows_mxc"
  | other -> Some other
let tool_item_event ~thread_id ~turn_id ~item ~model_context ~started_at_ms
    ~completed_at_ms ~connection ~thread ~metadata ~review_summary
    ~elicitation_type =
  let base tool_name outcome execution_duration_ms =
    match outcome with
    | None -> None
    | Some (terminal_status, failure_kind) ->
        Some
          (tool_item_base ~thread_id ~turn_id
             ~item_id:(str_field "id" item) ~tool_name ~terminal_status
             ~failure_kind ~execution_duration_ms ~started_at_ms
             ~completed_at_ms ~connection ~thread ~metadata ~review_summary)
  in
  let duration_field () =
    option_i64_to_u64 (copt_int64 "durationMs" "duration_ms" item)
  in
  match str_field "type" item with
  | "commandExecution" -> (
      match
        base
          (command_execution_tool_name (str_field "source" item))
          (command_execution_outcome (str_field "status" item))
          (duration_field ())
      with
      | None -> None
      | Some base ->
          let total, read, list_files, search, unknown =
            command_action_counts (clist "commandActions" "command_actions" item)
          in
          let plugin_id = copt_str "pluginId" "plugin_id" item in
          Some
            (event "codex_command_execution_event"
               (base
               @ [ ( "executor_environment_id",
                     cfield "executorEnvironmentId" "executor_environment_id"
                       item );
                   ( "sandbox_backend",
                     match copt_str "sandboxType" "sandbox_type" item with
                     | Some sandbox ->
                         opt_str_json (sandbox_backend_tag sandbox)
                     | None -> J.null );
                   ( "model_slug",
                     match model_context with
                     | Some context -> cfield "modelSlug" "model_slug" context
                     | None -> J.null );
                   ( "reasoning_effort",
                     match model_context with
                     | Some context ->
                         cfield "reasoningEffort" "reasoning_effort" context
                     | None -> J.null );
                   ("plugin_id", opt_str_json plugin_id);
                   ( "script_path",
                     opt_str_json
                       (safe_plugin_relative_script_path plugin_id
                          (copt_str "scriptPath" "script_path" item)) );
                   ( "command_execution_source",
                     let source = str_field "source" item in
                     J.str (if source = "" then "agent" else source) );
                   ("exit_code", cfield "exitCode" "exit_code" item);
                   ("command_total_action_count", J.int total);
                   ("command_read_action_count", J.int read);
                   ("command_list_files_action_count", J.int list_files);
                   ("command_search_action_count", J.int search);
                   ("command_unknown_action_count", J.int unknown) ])))
  | "fileChange" -> (
      match
        base "apply_patch" (patch_apply_outcome (str_field "status" item)) None
      with
      | None -> None
      | Some base ->
          let changes = list_field "changes" item in
          let add, update, delete, move = file_change_counts changes in
          Some
            (event "codex_file_change_event"
               (base
               @ [ ("file_change_count", J.int (List.length changes));
                   ("file_add_count", J.int add);
                   ("file_update_count", J.int update);
                   ("file_delete_count", J.int delete);
                   ("file_move_count", J.int move) ])))
  | "mcpToolCall" -> (
      match
        base (str_field "tool" item)
          (mcp_tool_call_outcome (str_field "status" item))
          (duration_field ())
      with
      | None -> None
      | Some base ->
          Some
            (event "codex_mcp_tool_call_event"
               (base
               @ [ ("mcp_server_name", J.str (str_field "server" item));
                   ("mcp_tool_name", J.str (str_field "tool" item));
                   ( "mcp_error_present",
                     J.bool
                       (match J.get "error" item with
                        | Some J.Null | None -> false
                        | Some _ -> true) );
                   ("plugin_id", cfield "pluginId" "plugin_id" item);
                   ( "connector_id",
                     match cfield "appContext" "app_context" item with
                     | J.Null -> J.null
                     | context -> cfield "connectorId" "connector_id" context );
                   ("voice_session_id", J.null);
                   ("elicitation_type", opt_str_json elicitation_type) ])))
  | "dynamicToolCall" -> (
      match
        base (str_field "tool" item)
          (dynamic_tool_call_outcome (str_field "status" item))
          (duration_field ())
      with
      | None -> None
      | Some base ->
          let counts =
            match J.get_list "contentItems" item with
            | Some items -> Some (dynamic_content_counts items)
            | None -> (
                match J.get_list "content_items" item with
                | Some items -> Some (dynamic_content_counts items)
                | None -> None)
          in
          let count_json pick =
            match counts with Some c -> J.int (pick c) | None -> J.null
          in
          Some
            (event "codex_dynamic_tool_call_event"
               (base
               @ [ ("dynamic_tool_name", J.str (str_field "tool" item));
                   ("success", field "success" item);
                   ( "output_content_item_count",
                     count_json (fun (total, _, _, _) -> total) );
                   ( "output_text_item_count",
                     count_json (fun (_, text, _, _) -> text) );
                   ( "output_image_item_count",
                     count_json (fun (_, _, image, _) -> image) );
                   ( "output_audio_item_count",
                     count_json (fun (_, _, _, audio) -> audio) ) ])))
  | "collabAgentToolCall" -> (
      match
        base
          (collab_agent_tool_name (str_field "tool" item))
          (collab_tool_call_outcome (str_field "status" item))
          (observed_duration_ms started_at_ms completed_at_ms)
      with
      | None -> None
      | Some base ->
          let receiver_ids =
            clist "receiverThreadIds" "receiver_thread_ids" item
          in
          let agents_states = cfield "agentsStates" "agents_states" item in
          let states =
            match agents_states with
            | J.Obj fields -> List.map snd fields
            | _ -> []
          in
          let count_status wanted =
            List.fold_left
              (fun acc state ->
                if List.mem (str_field "status" state) wanted then acc + 1
                else acc)
              0 states
          in
          Some
            (event "codex_collab_agent_tool_call_event"
               (base
               @ [ ( "sender_thread_id",
                     cfield "senderThreadId" "sender_thread_id" item );
                   ("receiver_thread_count", J.int (List.length receiver_ids));
                   ("receiver_thread_ids", J.arr receiver_ids);
                   ("requested_model", field "model" item);
                   ( "requested_reasoning_effort",
                     cfield "reasoningEffort" "reasoning_effort" item );
                   ("agent_state_count", J.int (List.length states));
                   ( "completed_agent_count",
                     J.int (count_status [ "completed"; "Completed" ]) );
                   ( "failed_agent_count",
                     J.int
                       (count_status
                          [ "errored"; "shutdown"; "notFound"; "Errored";
                            "Shutdown"; "NotFound" ]) ) ])))
  | "webSearch" -> (
      match base "web_search" (Some ("Completed", None)) None with
      | None -> None
      | Some base ->
          let action =
            match J.get "action" item with
            | Some J.Null | None -> None
            | Some action -> Some action
          in
          Some
            (event "codex_web_search_event"
               (base
               @ [ ( "web_search_action",
                     match action with
                     | Some action -> J.str (web_search_action_kind action)
                     | None -> J.null );
                   ( "query_present",
                     J.bool (trim (str_field "query" item) <> "") );
                   ( "query_count",
                     match
                       web_search_query_count (str_field "query" item) action
                     with
                     | Some count -> J.int count
                     | None -> J.null ) ])))
  | "imageGeneration" -> (
      match
        base "image_generation"
          (Some (image_generation_outcome (str_field "status" item)))
          None
      with
      | None -> None
      | Some base ->
          let present key =
            match J.get key item with
            | Some J.Null | None -> false
            | Some _ -> true
          in
          Some
            (event "codex_image_generation_event"
               (base
               @ [ ( "revised_prompt_present",
                     J.bool (present "revisedPrompt" || present "revised_prompt") );
                   ( "saved_path_present",
                     J.bool
                       (present "savedPath" || present "saved_path"
                       || present "savedPathUri" || present "saved_path_uri") );
                   ( "transparent_background",
                     cfield "transparentBackground" "transparent_background"
                       item );
                   ( "imagegen_request_id",
                     cfield "imagegenRequestId" "imagegen_request_id" item );
                   ("generation_id", cfield "generationId" "generation_id" item)
                 ])))
  | _ -> None
(* ---------- artifact / code-mode / control custom arms ---------- *)
(* codex_artifact_operation_event_request (events.rs). *)
let codex_artifact_operation_event_request tracking operation =
  let turn_trigger =
    match J.get "turn_metadata" tracking with
    | Some metadata -> field "turn_trigger" metadata
    | None -> J.null
  in
  let params =
    [ ("thread_id", field "thread_id" tracking);
      ("turn_id", field "turn_id" tracking);
      ("item_id", field "item_id" operation);
      ("lifecycle", field "lifecycle" operation);
      ("occurred_at_ms", field "occurred_at_ms" operation);
      ("product_client_id", field "product_client_id" tracking);
      ("runtime", Q.current_runtime_metadata ());
      ("model_slug", field "model_slug" tracking);
      ("plugin_id", field "plugin_id" operation);
      ("script_path", field "script_path" operation);
      ("skill", field "skill" operation);
      ("artifact_type", field "artifact_type" operation);
      ("operation_kind", field "operation_kind" operation);
      ("expected_output_count", field "expected_output_count" operation);
      ("output_format", field "output_format" operation);
      ("execution_backend", field "execution_backend" operation) ]
  in
  (* turn_trigger skip_serializing_if None. *)
  let params =
    if turn_trigger = J.null then params
    else ("turn_trigger", turn_trigger) :: params
  in
  event "codex_artifact_operation" params
let ingest_artifact_operation input =
  [ codex_artifact_operation_event_request (field "tracking" input)
      (field "operation" input) ]
let tool_response_state_entry reducer thread_id turn_id =
  let key = (thread_id, turn_id) in
  match Hashtbl.find_opt reducer.R.tool_response_states key with
  | Some state -> state
  | None ->
      let state = R.default_tool_response_state () in
      Hashtbl.replace reducer.R.tool_response_states key state;
      state
let ingest_sampling_response_completed reducer ~thread_id ~turn_id
    ~response_id ~tool_call_ids =
  let state = tool_response_state_entry reducer thread_id turn_id in
  List.iter
    (fun call_id ->
      if
        Hashtbl.mem state.R.response_ids_by_call_id call_id
        || Hashtbl.length state.R.response_ids_by_call_id
           < R.max_tool_response_entries
      then
        Hashtbl.replace state.R.response_ids_by_call_id call_id response_id)
    tool_call_ids;
  (match Hashtbl.find_opt reducer.R.code_mode_cells thread_id with
   | None -> ()
   | Some cells ->
       Hashtbl.filter_map_inplace
         (fun _ cell ->
           if cell_field "originating_response_id" cell = None then
             match cell_field "parent_call_id" cell with
             | Some parent -> (
                 match
                   Hashtbl.find_opt state.R.response_ids_by_call_id parent
                 with
                 | Some originating ->
                     Some
                       (set_field "originating_response_id"
                          (J.str originating) cell)
                 | None -> Some cell)
             | None -> Some cell
           else Some cell)
         cells);
  let remaining = Queue.create () in
  let emitted = ref [] in
  Queue.iter
    (fun event_json ->
      let event_json =
        enrich_tool_response_event reducer ~thread_id ~turn_id event_json
      in
      let params = field "event_params" event_json in
      let is_subsequent =
        match opt_str_field "originating_response_id" params with
        | Some originating -> originating <> response_id
        | None -> false
      in
      if is_subsequent then begin
        let params =
          set_field "subsequent_response_id" (J.str response_id) params
        in
        emitted := set_field "event_params" params event_json :: !emitted
      end
      else Queue.add event_json remaining)
    state.R.pending_tool_events;
  Queue.clear state.R.pending_tool_events;
  Queue.transfer remaining state.R.pending_tool_events;
  List.rev !emitted
let has_thread_context reducer thread_id =
  match Hashtbl.find_opt reducer.R.threads thread_id with
  | Some thread ->
      thread.R.metadata <> None
      && (match R.thread_connection_id reducer thread_id with
          | Some connection_id ->
              Hashtbl.mem reducer.R.connections connection_id
          | None -> false)
  | None -> false
let ingest_code_mode_tool_call reducer input =
  let thread_id = str_field "thread_id" input in
  if not (has_thread_context reducer thread_id) then []
  else
    match str_field "variant" input with
    | "CellStarted" ->
        let turn_id = str_field "turn_id" input in
        let call_id = str_field "call_id" input in
        let cell_id = str_field "cell_id" input in
        let cells =
          match Hashtbl.find_opt reducer.R.code_mode_cells thread_id with
          | Some cells -> cells
          | None ->
              let cells = Hashtbl.create 8 in
              Hashtbl.replace reducer.R.code_mode_cells thread_id cells;
              cells
        in
        if
          Hashtbl.mem cells cell_id
          || Hashtbl.length cells < R.max_tool_response_entries
        then begin
          let originating_response_id =
            match
              Hashtbl.find_opt reducer.R.tool_response_states
                (thread_id, turn_id)
            with
            | Some state ->
                Hashtbl.find_opt state.R.response_ids_by_call_id call_id
            | None -> None
          in
          Hashtbl.replace cells cell_id
            (J.obj
               [ ("parent_call_id", J.str call_id);
                 ( "originating_response_id",
                   opt_str_json originating_response_id );
                 ("closed_in_turn_id", J.null) ])
        end;
        []
    | "ChildStarted" ->
        let turn_id = str_field "turn_id" input in
        let call_id = str_field "call_id" input in
        let cell_id = str_field "cell_id" input in
        let known_cell =
          match Hashtbl.find_opt reducer.R.code_mode_cells thread_id with
          | Some cells -> Hashtbl.mem cells cell_id
          | None -> false
        in
        if known_cell then begin
          let state = tool_response_state_entry reducer thread_id turn_id in
          if
            Hashtbl.mem state.R.cell_ids_by_child_call_id call_id
            || Hashtbl.length state.R.cell_ids_by_child_call_id
               < R.max_tool_response_entries
          then
            Hashtbl.replace state.R.cell_ids_by_child_call_id call_id cell_id
        end;
        []
    | "CellClosed" ->
        let turn_id = str_field "turn_id" input in
        let cell_id = str_field "cell_id" input in
        (match Hashtbl.find_opt reducer.R.code_mode_cells thread_id with
         | Some cells -> (
             match Hashtbl.find_opt cells cell_id with
             | Some cell ->
                 Hashtbl.replace cells cell_id
                   (set_field "closed_in_turn_id" (J.str turn_id) cell)
             | None -> ())
         | None -> ());
        []
    | "SamplingResponseCompleted" ->
        ingest_sampling_response_completed reducer ~thread_id
          ~turn_id:(str_field "turn_id" input)
          ~response_id:(str_field "response_id" input)
          ~tool_call_ids:
            (List.filter_map J.as_string (list_field "tool_call_ids" input))
    | "Completed" ->
        let turn_id = str_field "turn_id" input in
        let call_id = str_field "call_id" input in
        let tool_name = str_field "tool_name" input in
        let started_at_ms = int64_field "started_at_ms" input in
        let completed_at_ms = int64_field "completed_at_ms" input in
        let status = str_field "status" input in
        let site =
          R.drop_site "code mode tool" thread_id (Some turn_id) None
            (Some call_id)
        in
        (match R.thread_context_or_warn reducer site with
         | None -> []
         | Some (connection, thread, metadata) ->
             let terminal_status =
               match status with
               | "Failed" -> "Failed"
               | "Interrupted" -> "Interrupted"
               | _ -> "Completed"
             in
             let base =
               tool_item_base ~thread_id ~turn_id ~item_id:call_id ~tool_name
                 ~terminal_status
                 ~failure_kind:
                   (if status = "Failed" then Some "ToolError" else None)
                 ~execution_duration_ms:
                   (observed_duration_ms started_at_ms completed_at_ms)
                 ~started_at_ms ~completed_at_ms ~connection ~thread ~metadata
                 ~review_summary:None
             in
             let base =
               List.map
                 (fun (key, value) ->
                   if key = "cell_id" then
                     (key, field "cell_id" input)
                   else (key, value))
                 base
             in
             let event_json =
               event "codex_dynamic_tool_call_event"
                 (base
                 @ [ ("dynamic_tool_name", J.str tool_name);
                     ("success", J.bool (status = "Completed"));
                     ("output_content_item_count", J.null);
                     ("output_text_item_count", J.null);
                     ("output_image_item_count", J.null);
                     ("output_audio_item_count", J.null) ])
             in
             let counts =
               (R.turn_state reducer turn_id).R.tool_counts
             in
             counts.R.total <- counts.R.total + 1;
             counts.R.dynamic_tool_call <- counts.R.dynamic_tool_call + 1;
             record_tool_event_full reducer ~thread_id ~turn_id
               ~turn_metadata:(J.get "turn_metadata" input) event_json
               R.Await_response)
    | _ -> []
let ingest_control_tool_call reducer input =
  let thread_id = str_field "thread_id" input in
  let turn_id = str_field "turn_id" input in
  let call_id = str_field "call_id" input in
  let tool_name = str_field "tool_name" input in
  let started_at_ms = int64_field "started_at_ms" input in
  let completed_at_ms = int64_field "completed_at_ms" input in
  let status = str_field "status" input in
  let site =
    R.drop_site "control tool" thread_id (Some turn_id) None (Some call_id)
  in
  match R.thread_context_or_warn reducer site with
  | None -> []
  | Some (connection, thread, metadata) ->
      let terminal_status =
        match status with
        | "Failed" -> "Failed"
        | "Rejected" -> "Rejected"
        | "Interrupted" -> "Interrupted"
        | _ -> "Completed"
      in
      let failure_kind =
        match status with
        | "Failed" -> Some "ToolError"
        | "Rejected" -> Some "PolicyForbidden"
        | _ -> None
      in
      let base =
        tool_item_base ~thread_id ~turn_id ~item_id:call_id ~tool_name
          ~terminal_status ~failure_kind
          ~execution_duration_ms:
            (observed_duration_ms started_at_ms completed_at_ms)
          ~started_at_ms ~completed_at_ms ~connection ~thread ~metadata
          ~review_summary:None
      in
      let base =
        List.map
          (fun (key, value) ->
            if key = "cell_id" then (key, field "cell_id" input)
            else (key, value))
          base
      in
      let event_json =
        event "codex_control_tool_call_event"
          (base @ [ ("success", J.bool (status = "Completed")) ])
      in
      let counts = (R.turn_state reducer turn_id).R.tool_counts in
      counts.R.total <- counts.R.total + 1;
      record_tool_event_full reducer ~thread_id ~turn_id
        ~turn_metadata:(J.get "turn_metadata" input) event_json
        R.Await_response
(* ---------- accepted lines ---------- *)
let accepted_line_counts_from_unified_diff diff =
  let in_hunk = ref false in
  let added = ref 0 in
  let deleted = ref 0 in
  List.iter
    (fun line ->
      if starts_with line "diff --git " then in_hunk := false
      else if starts_with line "@@ " then in_hunk := true
      else if
        (not !in_hunk) && (starts_with line "+++ " || starts_with line "--- ")
      then ()
      else if starts_with line "+" then incr added
      else if starts_with line "-" then incr deleted)
    (String.split_on_char '\n' diff);
  (!added, !deleted)
let accepted_line_fingerprint_event_requests ~turn_id ~thread_id ~model_slug
    ~completed_at ~repo_hash ~added ~deleted =
  [ event "codex_accepted_line_fingerprints"
      [ ("event_type", J.str "codex.accepted_line_fingerprints");
        ("turn_id", J.str turn_id);
        ("thread_id", J.str thread_id);
        ("product_surface", J.str "codex");
        ("model_slug", opt_str_json model_slug);
        ("completed_at", J.int64 completed_at);
        ("repo_hash", opt_str_json repo_hash);
        ("accepted_added_lines", J.int added);
        ("accepted_deleted_lines", J.int deleted);
        ("line_fingerprints", J.arr []) ] ]
let accepted_line_event_input reducer _turn_id turn =
  match turn.R.latest_diff with
  | None -> None
  | Some diff ->
      let added, deleted = accepted_line_counts_from_unified_diff diff in
      if added = 0 && deleted = 0 then None
      else
        match (turn.R.thread_id, turn.R.resolved_config) with
        | Some thread_id, Some config ->
            ignore reducer;
            Some (thread_id, config, added, deleted)
        | _ -> None
(* ---------- turn event ---------- *)
let sandbox_policy_mode profile =
  match str_field "kind" profile with
  | "Disabled" | "disabled" -> "full_access"
  | "External" | "external" -> "external_sandbox"
  | _ ->
      if bool_field "has_full_disk_write_access" profile then
        if bool_field "network_enabled" profile then "full_access"
        else "external_sandbox"
      else if bool_field "writable_roots_empty" profile then "read_only"
      else "workspace_write"
let collaboration_mode_mode = function
  | "Plan" | "plan" -> "plan"
  | _ -> "default"
let reasoning_summary_mode summary =
  match summary with
  | None | Some "None" | Some "none" -> None
  | Some _ as value -> value
let personality_mode personality =
  match personality with
  | None | Some "None" | Some "none" -> None
  | Some _ as value -> value
let analytics_turn_status = function
  | "completed" | "Completed" -> Some "completed"
  | "failed" | "Failed" -> Some "failed"
  | "interrupted" | "Interrupted" -> Some "interrupted"
  | _ -> None
let critical_path_params profile =
  let critical_path = field "critical_path" profile in
  let kind = str_field "kind" critical_path in
  let status =
    match kind with
    | "Incomplete" | "incomplete" -> "incomplete"
    | "Complete" | "complete" -> "complete"
    | _ -> "disabled"
  in
  let durations =
    if status = "complete" then field "durations" critical_path else J.null
  in
  let duration_field name =
    match durations with J.Null -> J.null | _ -> field name durations
  in
  let params =
    [ ("critical_path_status", J.str status);
      ("critical_path_duration_ms", duration_field "duration_ms");
      ("critical_path_inference_ms", duration_field "inference_ms");
      ("critical_path_sampling_ms", duration_field "sampling_ms");
      ( "critical_path_sampling_engine_ttft_ms",
        duration_field "sampling_engine_ttft_ms" );
      ( "critical_path_sampling_engine_generation_ms",
        duration_field "sampling_engine_generation_ms" );
      ("critical_path_compaction_ms", duration_field "compaction_ms");
      ("critical_path_auto_review_ms", duration_field "auto_review_ms");
      ( "critical_path_auto_review_overhead_ms",
        duration_field "auto_review_overhead_ms" );
      ("critical_path_user_wait_ms", duration_field "user_wait_ms");
      ("critical_path_tools_ms", duration_field "tools_ms");
      ("critical_path_overhead_ms", duration_field "overhead_ms");
      ("critical_path_unknown_ms", duration_field "unknown_ms") ]
  in
  let reasons =
    if status = "incomplete" then list_field "reasons" critical_path else []
  in
  if reasons = [] then params
  else params @ [ ("critical_path_incomplete_reasons", J.arr reasons) ]
let codex_error_subreason ~status ~turn_error ~codex_error =
  let subreason =
    match codex_error with
    | Some error -> opt_str_field "subreason" error
    | None -> None
  in
  let error_kind =
    match turn_error with
    | J.Obj _ -> str_field "kind" turn_error
    | J.Str kind -> kind
    | _ -> ""
  in
  let http_status =
    match turn_error with
    | J.Obj _ -> J.get_int "http_status_code" turn_error
    | _ -> None
  in
  match (status, error_kind, http_status, subreason) with
  | Some "failed", "httpConnectionFailed", Some 403,
    Some "requestAuthorizationDenied"
  | Some "failed", "modelNotFound", _, Some "modelNotInAccessibleCatalog"
  | Some "failed", "other", _, Some "unsupportedValue"
  | Some "failed", "responseTooManyFailedAttempts", Some 429,
    Some "routeRateLimitExceeded" ->
      subreason
  | _ -> None
let codex_turn_event_params ~connection ~thread ~metadata ~turn_id ~turn =
  let config =
    match turn.R.resolved_config with Some config -> config | None -> J.null
  in
  let profile =
    match turn.R.profile with Some profile -> profile | None -> J.null
  in
  let completed =
    match turn.R.completed with Some completed -> completed | None -> J.null
  in
  let turn_metadata = field "turn_metadata" config in
  let metadata_field name = field name turn_metadata in
  let status = opt_str_field "status" completed in
  let turn_error = field "turn_error" completed in
  let codex_error = turn.R.codex_error in
  let codex_error_field name =
    match codex_error with Some error -> field name error | None -> J.null
  in
  let token_field name =
    match turn.R.token_usage with
    | Some usage -> field name usage
    | None -> J.null
  in
  let counts = turn.R.tool_counts in
  let approval_policy = field "approval_policy" config in
  let granular =
    match approval_policy with
    | J.Obj _ -> J.get "granular" approval_policy
    | _ -> None
  in
  let approval_policy_json =
    match approval_policy with
    | J.Str _ -> approval_policy
    | J.Obj _ when granular <> None -> J.str "granular"
    | other -> other
  in
  let params =
    critical_path_params profile
    @ [ ("thread_id", opt_str_json turn.R.thread_id);
        ("session_id", J.str metadata.R.session_id);
        ("turn_id", J.str turn_id);
        ( "active_plugin_ids_at_turn_start",
          field "active_plugin_ids_at_turn_start" config );
        ("voice_session_id", opt_str_json turn.R.voice_session_id);
        ("root_turn_id", metadata_field "root_turn_id");
        ("turn_trigger", metadata_field "turn_trigger");
        ("codex_turn_source", metadata_field "codex_turn_source");
        ("submission_type", field "submission_type" config);
        ("app_server_client", R.app_server_client thread connection);
        ("runtime", connection.R.runtime);
        ("ephemeral", field "ephemeral" config);
        ("thread_source", metadata.R.thread_source);
        ("initialization_mode", metadata.R.initialization_mode);
        ("subagent_source", opt_str_json metadata.R.subagent_source);
        ("parent_thread_id", opt_str_json metadata.R.parent_thread_id);
        ("model", field "model" config);
        ("model_provider", field "model_provider" config);
        ( "sandbox_policy",
          J.str (sandbox_policy_mode (field "permission_profile" config)) );
        ("reasoning_effort", field "reasoning_effort" config);
        ( "reasoning_summary",
          opt_str_json
            (reasoning_summary_mode (opt_str_field "reasoning_summary" config)) );
        ( "service_tier",
          match opt_str_field "service_tier" config with
          | Some tier -> J.str tier
          | None -> J.str "default" );
        ("approval_policy", approval_policy_json) ]
  in
  let params =
    match granular with
    | Some config_json ->
        params @ [ ("granular_approval_config", config_json) ]
    | None -> params
  in
  let params =
    params
    @ [ ("approvals_reviewer", field "approvals_reviewer" config);
        ("guardian_v2_enabled", field "guardian_v2_enabled" config);
        ("multi_agent_version", field "multi_agent_version" config);
        ("sandbox_network_access", field "sandbox_network_access" config);
        ("windows_mxc_opt_out", field "windows_mxc_opt_out" config);
        ( "collaboration_mode",
          J.str
            (collaboration_mode_mode (str_field "collaboration_mode" config)) );
        ( "personality",
          opt_str_json
            (personality_mode (opt_str_field "personality" config)) );
        ("workspace_kind", field "workspace_kind" config);
        ( "num_input_images",
          match turn.R.num_input_images with
          | Some n -> J.int n
          | None -> J.null );
        ("image_preparations", J.arr turn.R.image_preparations);
        ("is_first_turn", field "is_first_turn" config);
        ("status", opt_str_json status);
        ( "explicit_client_interrupt_requested_at_ms",
          opt_int64_json turn.R.explicit_client_interrupt_requested_at_ms );
        ("turn_error", turn_error);
        ("codex_error_kind", codex_error_field "kind");
        ( "codex_error_subreason",
          opt_str_json
            (codex_error_subreason ~status ~turn_error ~codex_error) );
        ("codex_error_http_status_code", codex_error_field "http_status_code");
        ( "usage_limit_window_minutes",
          codex_error_field "usage_limit_window_minutes" );
        ("steer_count", J.int turn.R.steer_count) ]
  in
  let params =
    match turn.R.dictation with
    | R.Known value -> params @ [ ("used_dictation", J.bool value) ]
    | R.No_user_input | R.Unknown -> params
  in
  params
  @ [ ("total_tool_call_count", J.int counts.R.total);
      ("shell_command_count", J.int counts.R.shell_command);
      ("file_change_count", J.int counts.R.file_change);
      ("mcp_tool_call_count", J.int counts.R.mcp_tool_call);
      ("dynamic_tool_call_count", J.int counts.R.dynamic_tool_call);
      ("subagent_tool_call_count", J.int counts.R.subagent_tool_call);
      ("web_search_count", J.int counts.R.web_search);
      ("image_generation_count", J.int counts.R.image_generation);
      ("input_tokens", token_field "input_tokens");
      ("cached_input_tokens", token_field "cached_input_tokens");
      ("cache_write_input_tokens", token_field "cache_write_input_tokens");
      ("output_tokens", token_field "output_tokens");
      ("reasoning_output_tokens", token_field "reasoning_output_tokens");
      ("total_tokens", token_field "total_tokens");
      ("before_first_sampling_ms", field "before_first_sampling_ms" profile);
      ("sampling_ms", field "sampling_ms" profile);
      ("compaction_ms", field "compaction_ms" profile);
      ( "between_sampling_overhead_ms",
        field "between_sampling_overhead_ms" profile );
      ("tool_blocking_ms", field "tool_blocking_ms" profile);
      ("after_last_sampling_ms", field "after_last_sampling_ms" profile);
      ("sampling_request_count", field "sampling_request_count" profile);
      ("sampling_retry_count", field "sampling_retry_count" profile);
      ("tools_change_count", field "tools_change_count" profile);
      ("duration_ms", field "duration_ms" completed);
      ("started_at", opt_int64_json turn.R.started_at);
      ("completed_at", field "completed_at" completed) ]
let has_pending_tool_items_for_turn reducer turn_id =
  Hashtbl.fold
    (fun (key : R.tool_item_key) _ found -> found || key.R.turn_id = turn_id)
    reducer.R.tool_items_started_at_ms false
let maybe_emit_turn_event reducer turn_id =
  match Hashtbl.find_opt reducer.R.turns turn_id with
  | None -> []
  | Some turn ->
      if
        turn.R.turn_event_emitted || turn.R.thread_id = None
        || turn.R.num_input_images = None || turn.R.resolved_config = None
        || turn.R.profile = None || turn.R.completed = None
      then []
      else
        let thread_id =
          match turn.R.thread_id with Some id -> id | None -> ""
        in
        let site = R.drop_site "turn" thread_id (Some turn_id) None None in
        match R.context_or_warn reducer site turn.R.connection_id with
        | None -> []
        | Some (connection, thread, metadata) ->
            let turn_event =
              event "codex_turn_event"
                (codex_turn_event_params ~connection ~thread ~metadata
                   ~turn_id ~turn)
            in
            let accepted_events =
              match accepted_line_event_input reducer turn_id turn with
              | None -> []
              | Some (accepted_thread_id, config, added, deleted) ->
                  let cwd = str_field "permission_profile_cwd" config in
                  let repo_hash =
                    if cwd = "" then None
                    else Q.accepted_line_repo_hash_for_cwd cwd
                  in
                  accepted_line_fingerprint_event_requests ~turn_id
                    ~thread_id:accepted_thread_id
                    ~model_slug:(opt_str_field "model" config)
                    ~completed_at:(R.now_unix_seconds ()) ~repo_hash ~added
                    ~deleted
            in
            let events = turn_event :: accepted_events in
            if has_pending_tool_items_for_turn reducer turn_id then begin
              (match Hashtbl.find_opt reducer.R.turns turn_id with
               | Some turn -> turn.R.turn_event_emitted <- true
               | None -> ());
              events
            end
            else begin
              Hashtbl.remove reducer.R.turns turn_id;
              events
            end
(* ---------- client response ---------- *)
(* is_worktree: repository identity must resolve, then whether
   the repo root's .git is a file (linked worktree). *)
let is_worktree_of_cwd cwd =
  if cwd = "" then None
  else
    let start =
      try Unix.realpath cwd with Unix.Unix_error _ -> cwd
    in
    let rec walk dir =
      let git = Filename.concat dir ".git" in
      if Sys.file_exists git then
        Some (not (Sys.is_directory git))
      else
        let parent = Filename.dirname dir in
        if parent = dir then None else walk parent
    in
    walk start
let subagent_source_of_thread thread =
  let source = field "source" thread in
  match source with
  | J.Obj _ -> (
      match copt_str "subagentSource" "subagent_source" source with
      | Some _ as value -> value
      | None -> (
          match J.get "subAgent" source with
          | Some (J.Str kind) -> Some kind
          | Some sub -> opt_str_field "kind" sub
          | None ->
              if str_field "kind" source = "SubAgent" then
                opt_str_field "subagent_kind" source
              else None))
  | _ -> None
let emit_thread_initialized reducer ~connection_id ~thread ~model
    ~initialization_mode ~thread_originator =
  match Hashtbl.find_opt reducer.R.connections connection_id with
  | None -> []
  | Some connection ->
      let thread_id = str_field "id" thread in
      let session_id = cstr "sessionId" "session_id" thread in
      let parent_thread_id =
        copt_str "parentThreadId" "parent_thread_id" thread
      in
      let metadata : R.thread_metadata_state =
        { session_id;
          thread_source = cfield "threadSource" "thread_source" thread;
          initialization_mode = J.str initialization_mode;
          subagent_source = subagent_source_of_thread thread;
          parent_thread_id }
      in
      let thread_state = R.thread_entry reducer thread_id in
      (match thread_originator with
       | Some originator -> thread_state.R.originator <- Some originator
       | None -> ());
      thread_state.R.connection_id <- Some connection_id;
      thread_state.R.metadata <- Some metadata;
      let initialized =
        event "codex_thread_initialized"
          [ ("thread_id", J.str thread_id);
            ("session_id", J.str session_id);
            ( "app_server_client",
              R.app_server_client thread_state connection );
            ("runtime", connection.R.runtime);
            ("model", J.str model);
            ("ephemeral", field "ephemeral" thread);
            ( "is_worktree",
              match is_worktree_of_cwd (str_field "cwd" thread) with
              | Some value -> J.bool value
              | None -> J.null );
            ("thread_source", metadata.R.thread_source);
            ("initialization_mode", J.str initialization_mode);
            ("subagent_source", opt_str_json metadata.R.subagent_source);
            ("parent_thread_id", opt_str_json parent_thread_id);
            ( "forked_from_thread_id",
              cfield "forkedFromId" "forked_from_id" thread );
            ( "created_at",
              let created = cint64 "createdAt" "created_at" thread in
              J.int64 (if created < 0L then 0L else created) ) ]
      in
      initialized :: R.flush_pending_mcp_runtime_refreshes reducer
let take_request reducer connection_id request_id =
  let key = (connection_id, request_id) in
  match Hashtbl.find_opt reducer.R.requests key with
  | None -> None
  | Some request ->
      Hashtbl.remove reducer.R.requests key;
      Some request
let ingest_response reducer fact =
  let connection_id = int64_field "connection_id" fact in
  let request_id = str_field "request_id" fact in
  let response = field "response" fact in
  match str_field "kind" response with
  | "ThreadStart" | "ThreadResume" | "ThreadFork" as kind ->
      let initialization_mode =
        match kind with
        | "ThreadResume" -> "resumed"
        | "ThreadFork" -> "forked"
        | _ -> "new"
      in
      emit_thread_initialized reducer ~connection_id
        ~thread:(field "thread" response)
        ~model:(str_field "model" response) ~initialization_mode
        ~thread_originator:(opt_str_field "thread_originator" fact)
  | "TurnStart" -> (
      let turn_id = str_field "id" (field "turn" response) in
      match take_request reducer connection_id request_id with
      | Some (R.Turn_start { thread_id; num_input_images }) ->
          let turn = R.turn_state reducer turn_id in
          (match turn.R.initiating_connection_id with
           | None -> turn.R.initiating_connection_id <- Some connection_id
           | Some _ -> ());
          turn.R.connection_id <- Some connection_id;
          turn.R.thread_id <- Some thread_id;
          turn.R.num_input_images <- Some num_input_images;
          maybe_emit_turn_event reducer turn_id
      | _ -> [])
  | "TurnSteer" -> (
      match take_request reducer connection_id request_id with
      | Some (R.Turn_steer _ as pending) ->
          let turn_id = cstr "turnId" "turn_id" response in
          (match Hashtbl.find_opt reducer.R.turns turn_id with
           | Some turn -> turn.R.steer_count <- turn.R.steer_count + 1
           | None -> ());
          R.emit_turn_steer_event reducer connection_id pending
            (Some turn_id) "Accepted" None
      | _ -> [])
  | "TurnInterrupt" -> (
      match take_request reducer connection_id request_id with
      | Some (R.Explicit_client_interrupt { turn_id; requested_at_ms }) ->
          let turn = R.turn_state reducer turn_id in
          let earliest =
            match turn.R.explicit_client_interrupt_requested_at_ms with
            | Some existing -> min existing requested_at_ms
            | None -> requested_at_ms
          in
          turn.R.explicit_client_interrupt_requested_at_ms <- Some earliest;
          maybe_emit_turn_event reducer turn_id
      | _ -> [])
  | _ -> []
(* ---------- notifications ---------- *)
let thread_archive_event_params reducer thread_id action =
  let thread_state = Hashtbl.find_opt reducer.R.threads thread_id in
  let connection_state =
    match R.thread_connection_id reducer thread_id with
    | Some connection_id ->
        Hashtbl.find_opt reducer.R.connections connection_id
    | None -> None
  in
  let metadata =
    match thread_state with
    | Some thread -> thread.R.metadata
    | None -> None
  in
  let thread_source =
    match metadata with
    | Some metadata -> (
        match metadata.R.thread_source with
        | J.Obj _ as source
          when str_field "kind" source = "feature"
               && opt_str_field "feature" source <> Some "automation" ->
            J.null
        | source -> source)
    | None -> J.null
  in
  [ ("thread_id", J.str thread_id);
    ("action", J.str action);
    ("occurred_at_ms", J.int64 (R.now_unix_millis ()));
    ( "app_server_client",
      match (thread_state, connection_state) with
      | Some thread, Some connection -> R.app_server_client thread connection
      | _ -> J.null );
    ( "runtime",
      match connection_state with
      | Some connection -> connection.R.runtime
      | None -> J.null );
    ("thread_source", thread_source);
    ( "parent_thread_id",
      match metadata with
      | Some metadata -> opt_str_json metadata.R.parent_thread_id
      | None -> J.null ) ]
let guardian_review_subject_metadata action =
  match str_field "type" action with
  | "command" -> ("CommandExecution", "command_execution", "Initial")
  | "writeStdin" -> ("WriteStdin", "write_stdin", "Initial")
  | "execve" -> ("CommandExecution", "command_execution", "ExecveIntercept")
  | "applyPatch" -> ("FileChange", "apply_patch", "SandboxDenial")
  | "networkAccess" -> ("NetworkAccess", "network_access", "NetworkPolicyDenial")
  | "requestPermissions" ->
      let permissions = field "permissions" action in
      let network_enabled =
        match J.get "network" permissions with
        | Some network -> (
            match J.get_bool "enabled" network with
            | Some enabled -> enabled
            | None -> false)
        | None -> false
      in
      let trigger =
        if network_enabled then "NetworkPolicyDenial"
        else if
          match cfield "fileSystem" "file_system" permissions with
          | J.Null -> false
          | _ -> true
        then "SandboxDenial"
        else "Initial"
      in
      ("Permissions", "permissions", trigger)
  | "mcpToolCall" ->
      ("McpToolCall", cstr "toolName" "tool_name" action, "Initial")
  | _ -> ("CommandExecution", "command_execution", "Initial")
let guardian_permissions_network_enabled action =
  let permissions = field "permissions" action in
  match J.get "network" permissions with
  | Some network -> (
      match J.get_bool "enabled" network with
      | Some enabled -> enabled
      | None -> false)
  | None -> false
let guardian_review_requested_additional_permissions action =
  match str_field "type" action with
  | "applyPatch" | "networkAccess" -> true
  | "requestPermissions" ->
      guardian_permissions_network_enabled action
      || (match
            cfield "fileSystem" "file_system" (field "permissions" action)
          with
          | J.Null -> false
          | _ -> true)
  | _ -> false
let guardian_review_requested_network_access action =
  match str_field "type" action with
  | "networkAccess" -> true
  | "requestPermissions" -> guardian_permissions_network_enabled action
  | _ -> false
let ingest_guardian_review_completed reducer notification =
  let review = field "review" notification in
  match R.guardian_review_result (str_field "status" review) with
  | None -> []
  | Some (status, resolution) -> (
      let action = field "action" notification in
      let subject_kind, subject_name, trigger =
        guardian_review_subject_metadata action
      in
      match
        ( option_i64_to_u64
            (Some (cint64 "startedAtMs" "started_at_ms" notification)),
          option_i64_to_u64
            (Some (cint64 "completedAtMs" "completed_at_ms" notification)) )
      with
      | Some started_at_ms, Some completed_at_ms ->
          let pending : R.pending_review_state =
            { thread_id = cstr "threadId" "thread_id" notification;
              turn_id = cstr "turnId" "turn_id" notification;
              item_id = copt_str "targetItemId" "target_item_id" notification;
              review_id = cstr "reviewId" "review_id" notification;
              subject_kind;
              subject_name;
              trigger;
              started_at_ms;
              requested_additional_permissions =
                guardian_review_requested_additional_permissions action;
              requested_network_access =
                guardian_review_requested_network_access action }
          in
          R.emit_review_event reducer pending "Guardian" status resolution
            completed_at_ms
      | _ -> [])
let warn_drop reducer ~thread_id ~turn_id ~item_id message =
  let fields =
    [ ("level", J.str "WARN");
      ("thread_id", J.str thread_id);
      ("turn_id", J.str turn_id) ]
    @ (match item_id with
       | Some item_id -> [ ("item_id", J.str item_id) ]
       | None -> [])
    @ [ ("message", J.str message) ]
  in
  R.log_line reducer (J.to_string (J.obj fields))
let turn_metadata_of_turn reducer turn_id =
  match Hashtbl.find_opt reducer.R.turns turn_id with
  | Some turn -> (
      match turn.R.resolved_config with
      | Some config -> J.get "turn_metadata" config
      | None -> None)
  | None -> None
let ingest_item_started reducer notification =
  let thread_id = cstr "threadId" "thread_id" notification in
  let turn_id = cstr "turnId" "turn_id" notification in
  let item = field "item" notification in
  match tracked_tool_item_id item with
  | None -> []
  | Some item_id -> (
      match
        option_i64_to_u64
          (Some (cint64 "startedAtMs" "started_at_ms" notification))
      with
      | None -> []
      | Some started_at_ms ->
          let model_context =
            if str_field "type" item = "commandExecution" then
              match cfield "modelContext" "model_context" item with
              | J.Null -> J.null
              | context -> context
            else J.null
          in
          let turn = R.turn_state reducer turn_id in
          (match turn.R.thread_id with
           | None -> turn.R.thread_id <- Some thread_id
           | Some _ -> ());
          let key : R.tool_item_key = { thread_id; turn_id; item_id } in
          let cua_identity = cua_mcp_tool_identity item in
          let already_completed_cua =
            cua_identity <> None
            &&
            match Hashtbl.find_opt reducer.R.turns turn_id with
            | Some turn ->
                Hashtbl.mem turn.R.completed_cua_tool_item_ids item_id
            | None -> false
          in
          if already_completed_cua then []
          else begin
            let first_notification =
              not (Hashtbl.mem reducer.R.tool_items_started_at_ms key)
            in
            (match
               Hashtbl.find_opt reducer.R.tool_items_started_at_ms key
             with
             | Some (_, existing_context) ->
                 Hashtbl.replace reducer.R.tool_items_started_at_ms key
                   (started_at_ms, existing_context)
             | None ->
                 Hashtbl.replace reducer.R.tool_items_started_at_ms key
                   (started_at_ms, model_context));
            if not first_notification then []
            else
              match cua_identity with
              | None -> []
              | Some (server, tool, plugin_id, connector_id) -> (
                  let site =
                    R.drop_site "cua tool call started" thread_id
                      (Some turn_id) None (Some item_id)
                  in
                  match R.thread_context_or_warn reducer site with
                  | None -> []
                  | Some (connection, thread, metadata) ->
                      let attribution =
                        tool_response_attribution reducer ~thread_id ~turn_id
                          ~item_id ~cell_id:None
                      in
                      let turn_metadata =
                        turn_metadata_of_turn reducer turn_id
                      in
                      let metadata_field name =
                        match turn_metadata with
                        | Some metadata -> field name metadata
                        | None -> J.null
                      in
                      let params =
                        [ ("thread_id", J.str thread_id);
                          ("session_id", J.str metadata.R.session_id);
                          ("turn_id", J.str turn_id);
                          ("root_turn_id", metadata_field "root_turn_id");
                          ("item_id", J.str item_id);
                          ("cell_id", opt_str_json attribution.cell_id);
                          ( "parent_call_id",
                            opt_str_json attribution.parent_call_id );
                          ( "originating_response_id",
                            opt_str_json attribution.originating_response_id );
                          ( "app_server_client",
                            R.app_server_client thread connection );
                          ("runtime", connection.R.runtime);
                          ("thread_source", metadata.R.thread_source);
                          ( "subagent_source",
                            opt_str_json metadata.R.subagent_source );
                          ( "parent_thread_id",
                            opt_str_json metadata.R.parent_thread_id );
                          ( "tool_event_type",
                            opt_str_json attribution.tool_event_type );
                          ("started_at_ms", J.int64 started_at_ms);
                          ("mcp_server_name", J.str server);
                          ("mcp_tool_name", J.str tool);
                          ("plugin_id", opt_str_json plugin_id);
                          ("connector_id", opt_str_json connector_id) ]
                      in
                      let params =
                        match metadata_field "turn_trigger" with
                        | J.Null -> params
                        | trigger -> ("turn_trigger", trigger) :: params
                      in
                      [ event "codex_cua_tool_call_started" params ])
          end)
let take_elicitation reducer key =
  let entries =
    Queue.fold (fun acc entry -> entry :: acc) []
      reducer.R.pending_mcp_tool_elicitations
    |> List.rev
  in
  let rec split before = function
    | [] -> None
    | (pending, kind) :: rest when pending = key ->
        Queue.clear reducer.R.pending_mcp_tool_elicitations;
        List.iter
          (fun entry -> Queue.add entry reducer.R.pending_mcp_tool_elicitations)
          (List.rev before @ rest);
        Some kind
    | entry :: rest -> split (entry :: before) rest
  in
  split [] entries
let ingest_item_completed reducer notification =
  let thread_id = cstr "threadId" "thread_id" notification in
  let turn_id = cstr "turnId" "turn_id" notification in
  let item = field "item" notification in
  if str_field "type" item = "subAgentActivity" then begin
    match Hashtbl.find_opt reducer.R.turns turn_id with
    | None ->
        warn_drop reducer ~thread_id ~turn_id ~item_id:None
          "dropping sub-agent activity tool count update: missing turn state";
        []
    | Some turn ->
        R.record_tool_count turn.R.tool_counts item;
        []
  end
  else
    match tracked_tool_item_id item with
    | None -> []
    | Some item_id ->
        let key : R.tool_item_key = { thread_id; turn_id; item_id } in
        let is_cua = cua_mcp_tool_identity item <> None in
        let already_completed_cua =
          is_cua
          &&
          match Hashtbl.find_opt reducer.R.turns turn_id with
          | Some turn -> Hashtbl.mem turn.R.completed_cua_tool_item_ids item_id
          | None -> false
        in
        if already_completed_cua then []
        else begin
          let elicitation_type =
            if str_field "type" item = "mcpToolCall" then
              take_elicitation reducer key
            else None
          in
          match Hashtbl.find_opt reducer.R.turns turn_id with
          | None ->
              warn_drop reducer ~thread_id ~turn_id ~item_id:(Some item_id)
                "dropping turn tool count update: missing turn state";
              []
          | Some turn -> (
              R.record_tool_count turn.R.tool_counts item;
              match
                Hashtbl.find_opt reducer.R.tool_items_started_at_ms key
              with
              | None ->
                  warn_drop reducer ~thread_id ~turn_id
                    ~item_id:(Some item_id)
                    "dropping tool item analytics event: missing item \
                     started notification";
                  []
              | Some (started_at_ms, model_context) -> (
                  Hashtbl.remove reducer.R.tool_items_started_at_ms key;
                  match
                    option_i64_to_u64
                      (Some
                         (cint64 "completedAtMs" "completed_at_ms"
                            notification))
                  with
                  | None -> []
                  | Some completed_at_ms -> (
                      let site =
                        R.drop_site "tool item" thread_id (Some turn_id) None
                          (Some item_id)
                      in
                      match R.thread_context_or_warn reducer site with
                      | None -> []
                      | Some (connection, thread, metadata) ->
                          let events =
                            match
                              tool_item_event ~thread_id ~turn_id ~item
                                ~model_context:
                                  (match model_context with
                                   | J.Null -> None
                                   | context -> Some context)
                                ~started_at_ms ~completed_at_ms ~connection
                                ~thread ~metadata
                                ~review_summary:
                                  (Hashtbl.find_opt
                                     reducer.R.item_review_summaries key)
                                ~elicitation_type
                            with
                            | None -> []
                            | Some event_json ->
                                let event_json =
                                  if
                                    str_field "type" item = "mcpToolCall"
                                  then
                                    let voice_session_id =
                                      match
                                        Hashtbl.find_opt reducer.R.turns
                                          turn_id
                                      with
                                      | Some turn -> turn.R.voice_session_id
                                      | None -> None
                                    in
                                    set_field "event_params"
                                      (set_field "voice_session_id"
                                         (opt_str_json voice_session_id)
                                         (field "event_params" event_json))
                                      event_json
                                  else event_json
                                in
                                let emission =
                                  if
                                    str_field "type" item
                                    = "collabAgentToolCall"
                                  then R.Await_response
                                  else R.Immediate_unless_correlated
                                in
                                let recorded =
                                  record_tool_event_full reducer ~thread_id
                                    ~turn_id
                                    ~turn_metadata:
                                      (turn_metadata_of_turn reducer turn_id)
                                    event_json emission
                                in
                                if is_cua then
                                  (match
                                     Hashtbl.find_opt reducer.R.turns turn_id
                                   with
                                   | Some turn ->
                                       Hashtbl.replace
                                         turn.R.completed_cua_tool_item_ids
                                         item_id ()
                                   | None -> ());
                                recorded
                          in
                          Hashtbl.remove reducer.R.item_review_summaries key;
                          (match Hashtbl.find_opt reducer.R.turns turn_id with
                           | Some turn
                             when turn.R.turn_event_emitted
                                  && not
                                       (has_pending_tool_items_for_turn
                                          reducer turn_id) ->
                               Hashtbl.remove reducer.R.turns turn_id
                           | _ -> ());
                          events)))
        end
let ingest_thread_closed reducer thread_id =
  let flushed =
    Hashtbl.fold
      (fun (pending_thread_id, _) state acc ->
        if pending_thread_id <> thread_id then acc
        else begin
          let drained =
            Queue.fold (fun acc e -> e :: acc) [] state.R.pending_tool_events
            |> List.rev
          in
          Queue.clear state.R.pending_tool_events;
          acc @ drained
        end)
      reducer.R.tool_response_states []
  in
  Hashtbl.filter_map_inplace
    (fun (pending_thread_id, _) state ->
      if pending_thread_id = thread_id then None else Some state)
    reducer.R.tool_response_states;
  let closed_turns =
    Hashtbl.fold
      (fun turn_id (turn : R.turn_state) acc ->
        if turn.R.thread_id = Some thread_id then turn_id :: acc else acc)
      reducer.R.turns []
  in
  List.iter (R.discard_turn reducer) closed_turns;
  Hashtbl.filter_map_inplace
    (fun _ (review : R.pending_review_state) ->
      if review.R.thread_id <> thread_id then Some review else None)
    reducer.R.pending_reviews;
  Hashtbl.remove reducer.R.code_mode_cells thread_id;
  let kept = Queue.create () in
  Queue.iter
    (fun ((key : R.tool_item_key), kind) ->
      if key.R.thread_id <> thread_id then Queue.add (key, kind) kept)
    reducer.R.pending_mcp_tool_elicitations;
  Queue.clear reducer.R.pending_mcp_tool_elicitations;
  Queue.transfer kept reducer.R.pending_mcp_tool_elicitations;
  (match Hashtbl.find_opt reducer.R.threads thread_id with
   | Some thread ->
       thread.R.active_voice_session <- None;
       Queue.clear thread.R.recent_voice_sessions;
       thread.R.active_turn_id <- None;
       Queue.clear thread.R.pending_voice_handoffs
   | None -> ());
  flushed
let ingest_notification reducer notification =
  match str_field "kind" notification with
  | "ThreadArchived" ->
      [ event "codex_thread_archive_event"
          (thread_archive_event_params reducer
             (cstr "threadId" "thread_id" notification) "archived") ]
  | "ThreadUnarchived" ->
      [ event "codex_thread_archive_event"
          (thread_archive_event_params reducer
             (cstr "threadId" "thread_id" notification) "unarchived") ]
  | "ItemStarted" -> ingest_item_started reducer notification
  | "ItemCompleted" -> ingest_item_completed reducer notification
  | "ItemGuardianApprovalReviewStarted" -> []
  | "ItemGuardianApprovalReviewCompleted" ->
      ingest_guardian_review_completed reducer notification
  | "ThreadClosed" ->
      ingest_thread_closed reducer
        (cstr "threadId" "thread_id" notification)
  | "ThreadRealtimeStarted" ->
      R.start_voice_session reducer
        (cstr "threadId" "thread_id" notification)
        (copt_str "realtimeSessionId" "realtime_session_id" notification)
        (R.now_unix_seconds ());
      []
  | "ThreadRealtimeClosed" ->
      R.close_voice_session reducer
        (cstr "threadId" "thread_id" notification)
        (R.now_unix_seconds ());
      []
  | "TurnStarted" ->
      let thread_id = cstr "threadId" "thread_id" notification in
      let turn_json = field "turn" notification in
      let turn_id = str_field "id" turn_json in
      let thread = R.thread_entry reducer thread_id in
      thread.R.active_turn_id <- Some turn_id;
      let voice_session_id =
        match Queue.take_opt thread.R.pending_voice_handoffs with
        | Some queued -> queued
        | None -> R.active_voice_session_id thread
      in
      let turn = R.turn_state reducer turn_id in
      turn.R.thread_id <- Some thread_id;
      turn.R.voice_session_id <- voice_session_id;
      turn.R.started_at <-
        option_i64_to_u64 (copt_int64 "startedAt" "started_at" turn_json);
      []
  | "TurnDiffUpdated" ->
      let turn_id = cstr "turnId" "turn_id" notification in
      let turn = R.turn_state reducer turn_id in
      turn.R.thread_id <-
        Some (cstr "threadId" "thread_id" notification);
      turn.R.latest_diff <- Some (str_field "diff" notification);
      []
  | "TurnCompleted" ->
      let thread_id = cstr "threadId" "thread_id" notification in
      let turn_json = field "turn" notification in
      let turn_id = str_field "id" turn_json in
      (match Hashtbl.find_opt reducer.R.threads thread_id with
       | Some thread when thread.R.active_turn_id = Some turn_id ->
           thread.R.active_turn_id <- None
       | _ -> ());
      let flushed = R.flush_pending_tool_events reducer thread_id turn_id in
      let turn = R.turn_state reducer turn_id in
      turn.R.thread_id <- Some thread_id;
      let turn_error =
        match J.get "error" turn_json with
        | Some error when error <> J.null ->
            cfield "codexErrorInfo" "codex_error_info" error
        | _ -> J.null
      in
      turn.R.completed <-
        Some
          (J.obj
             [ ( "status",
                 opt_str_json
                   (analytics_turn_status (str_field "status" turn_json)) );
               ("turn_error", turn_error);
               ( "completed_at",
                 J.int64
                   (match
                      option_i64_to_u64
                        (copt_int64 "completedAt" "completed_at" turn_json)
                    with
                    | Some completed_at -> completed_at
                    | None -> 0L) );
               ( "duration_ms",
                 opt_int64_json
                   (option_i64_to_u64
                      (copt_int64 "durationMs" "duration_ms" turn_json)) ) ]);
      flushed @ maybe_emit_turn_event reducer turn_id
  | _ -> []
(* ---------- complete dispatch ---------- *)
let ingest_full reducer fact =
  match str_field "fact" fact with
  | "ClientResponse" -> ingest_response reducer fact
  | "Notification" -> ingest_notification reducer (field "notification" fact)
  | "Custom" -> (
      let input = field "input" fact in
      match str_field "custom" fact with
      | "ArtifactOperation" -> ingest_artifact_operation input
      | "CodeModeToolCall" -> ingest_code_mode_tool_call reducer input
      | "ControlToolCall" -> ingest_control_tool_call reducer input
      | "TurnResolvedConfig" | "TurnTokenUsage" | "TurnProfile" ->
          let events = R.ingest reducer fact in
          events @ maybe_emit_turn_event reducer (str_field "turn_id" input)
      | _ -> R.ingest reducer fact)
  | _ -> R.ingest reducer fact
let queue_reducer_full reducer : Q.reducer =
  { Q.ingest = ingest_full reducer;
    Q.flush = (fun () -> R.flush reducer);
    Q.flush_thread = R.flush_thread reducer }
