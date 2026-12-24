(* ChatWidget tool-lifecycle surface: patch / view-image /
   image-generation / file-change / MCP / web-search / collab /
   sub-agent events as transcript cells, pending MCP call
   tracking, computer-activity grouping and queued-item routing.
   Upstream: chatwidget/tool_lifecycle.rs non-test residual
   body (23 declarations) at 52baeae.  Cells are tagged
   records; host operations are an ordered effect list and
   cell-construction facts are explicit inputs.
   ococ overlap: tui_message tool-cell shape; routing is codex. *)

type cell = { cell_kind : string; cell_id : string; cell_text : string }

let cell kind id text = { cell_kind = kind; cell_id = id; cell_text = text }

type effect =
  | Flush_answer_stream_with_separator
  | Flush_answer_and_plan_streams
  | Flush_active_cell
  | Add_to_history of cell
  | Insert_history_cell of cell
  | Request_redraw
  | Bump_active_cell_revision
  | Ensure_status_indicator
  | Set_active_cell of cell
  | Take_active_cell
  | Record_generated_image of string * cell (* turn_id, image *)
  | Defer_item_started of string (* item id *)
  | Defer_item_completed of string
  | Request_pending_usage_output_insertion
  | Handle_command_execution_started of string
  | Handle_command_execution_completed of string
  | Handle_dynamic_tool_item of string

type pending_mcp_call = {
  pending_turn_id : string;
  pending_group : string option; (* ActiveMcpCalls group id *)
  pending_deferred_progress : string option;
}

type state = {
  mcp_calls : (string * pending_mcp_call) list;
  pending_collab_spawn_requests : (string * string) list;
  active_cell : cell option;
  active_cell_revision : int;
  generated_images : (string * cell list) list;
}

let state_default =
  { mcp_calls = []; pending_collab_spawn_requests = [];
    active_cell = None; active_cell_revision = 0; generated_images = [] }

let assoc_opt k l = List.assoc_opt k l
let assoc_set k v l = (k, v) :: List.remove_assoc k l
let assoc_remove k l = List.remove_assoc k l

let on_patch_apply_begin ~changes ~cwd =
  [ Add_to_history
      (cell "patch_event" "" (cwd ^ ":" ^ String.concat "," changes)) ]

let on_view_image_tool_call ~id ~path ~owner =
  [ Flush_answer_stream_with_separator;
    Add_to_history
      (cell "view_image_tool_call" id
         (path ^ Option.fold ~none:"" ~some:(fun o -> "@" ^ o) owner));
    Request_redraw ]

let on_image_generation_begin ~is_task_running =
  Flush_answer_stream_with_separator
  :: (if is_task_running then [ Ensure_status_indicator ] else [])

let on_image_generation_end state ~turn_id ~image ~transcript_owned =
  let fx =
    [ Flush_answer_stream_with_separator ]
    @ (if transcript_owned && turn_id <> ""
          && image.cell_kind = "image_generation_turn_output"
       then [ Record_generated_image (turn_id, image) ]
       else [ Add_to_history image ])
    @ [ Request_redraw ]
  in
  let state =
    if transcript_owned && turn_id <> ""
       && image.cell_kind = "image_generation_turn_output"
    then
      let prev =
        Option.value (assoc_opt turn_id state.generated_images) ~default:[]
      in
      { state with
        generated_images =
          assoc_set turn_id (prev @ [ image ]) state.generated_images }
    else state
  in
  (state, fx)

let flush_generated_images state turn_id =
  let images =
    Option.value (assoc_opt turn_id state.generated_images) ~default:[]
  in
  let state =
    { state with
      generated_images = assoc_remove turn_id state.generated_images }
  in
  if images = [] then (state, [])
  else
    ( state,
      Flush_answer_and_plan_streams
      :: List.map (fun image -> Add_to_history image) images )

(* defer_or_handle: the interrupt manager decides; [deferred]
   is that host decision. *)
let defer_or_handle ~deferred ~started item_id handle_now =
  if deferred then
    if started then [ Defer_item_started item_id ]
    else [ Defer_item_completed item_id ]
  else handle_now

let handle_file_change_completed_now ~is_file_change ~patch_failed =
  if not is_file_change then []
  else if patch_failed then
    [ Add_to_history (cell "patch_apply_failure" "" "") ]
  else []

let on_file_change_completed ~deferred item_id ~is_file_change
    ~patch_failed =
  defer_or_handle ~deferred ~started:false item_id
    (handle_file_change_completed_now ~is_file_change ~patch_failed)

type mcp_item = {
  mcp_id : string;
  mcp_server : string;
  mcp_environment_id : string option;
  mcp_tool : string;
  mcp_arguments : string;
  mcp_status : string; (* "in_progress" | other *)
  mcp_is_computer_activity : bool;
}

let on_mcp_tool_call_started state item turn_id ~deferred handle_now =
  if assoc_opt item.mcp_id state.mcp_calls <> None then (state, [])
  else
    let state =
      { state with
        mcp_calls =
          assoc_set item.mcp_id
            { pending_turn_id = turn_id; pending_group = None;
              pending_deferred_progress = None }
            state.mcp_calls }
    in
    ( state,
      defer_or_handle ~deferred ~started:true item.mcp_id handle_now )

let completes_pending_mcp_call state ~is_mcp_tool_call ~id ~status
    ~has_item_completion turn_id =
  is_mcp_tool_call && status <> "in_progress"
  && (match assoc_opt id state.mcp_calls with
      | Some call -> call.pending_turn_id = turn_id
      | None -> false)
  && not has_item_completion

let handle_mcp_tool_call_started_now state item ~animations_progress
    ~read_only_history =
  ignore animations_progress;
  let call =
    cell
      (if read_only_history then "active_mcp_tool_call_frozen"
       else "active_mcp_tool_call")
      item.mcp_id
      (item.mcp_server ^ "/" ^ item.mcp_tool ^ " " ^ item.mcp_arguments)
  in
  let pending = assoc_opt item.mcp_id state.mcp_calls in
  let call =
    match pending with
    | Some { pending_deferred_progress = Some progress; _ } ->
        { call with cell_text = call.cell_text ^ " " ^ progress }
    | _ -> call
  in
  let state =
    match pending with
    | Some p ->
        { state with
          mcp_calls =
            assoc_set item.mcp_id
              { p with pending_deferred_progress = None }
              state.mcp_calls }
    | None -> state
  in
  if item.mcp_is_computer_activity then
    (* update_computer_activity: reuse adjacent computer cell. *)
    let reuse =
      match state.active_cell with
      | Some c -> c.cell_kind = "computer_activity"
      | None -> false
    in
    let computer =
      cell "computer_activity" item.mcp_id call.cell_text
    in
    ( { state with active_cell = Some computer;
                   active_cell_revision = state.active_cell_revision + 1 },
      [ Flush_answer_stream_with_separator ]
      @ (if reuse then [] else [ Flush_active_cell ])
      @ [ Set_active_cell computer; Bump_active_cell_revision;
          Request_redraw ] )
  else
    let existing_group =
      match state.active_cell with
      | Some c when c.cell_kind = "active_mcp_calls" -> Some c
      | _ -> None
    in
    let group, group_fx =
      match existing_group with
      | Some g -> (g, [])
      | None ->
          let g = cell "active_mcp_calls" item.mcp_id "" in
          (g, [ Flush_active_cell; Set_active_cell g ])
    in
    let state =
      match assoc_opt item.mcp_id state.mcp_calls with
      | Some p ->
          { state with
            mcp_calls =
              assoc_set item.mcp_id
                { p with pending_group = Some group.cell_id }
                state.mcp_calls }
      | None -> state
    in
    ( { state with active_cell = Some group;
                   active_cell_revision = state.active_cell_revision + 1 },
      [ Flush_answer_stream_with_separator ] @ group_fx
      @ [ Bump_active_cell_revision; Request_redraw ] )

let on_mcp_tool_call_completed ~deferred item_id handle_now =
  defer_or_handle ~deferred ~started:false item_id handle_now

let on_web_search_begin ~call_id ~animations_progress =
  let active =
    cell "active_web_search_call" call_id
      (if animations_progress then "animated" else "")
  in
  [ Flush_answer_stream_with_separator; Flush_active_cell;
    Set_active_cell active; Bump_active_cell_revision; Request_redraw ]

let on_web_search_end state ~call_id ~query ~action =
  let handled =
    match state.active_cell with
    | Some c ->
        c.cell_kind = "active_web_search_call" && c.cell_id = call_id
    | None -> false
  in
  if handled then
    ( { state with active_cell = None;
                   active_cell_revision = state.active_cell_revision + 1 },
      [ Flush_answer_stream_with_separator; Bump_active_cell_revision;
        Flush_active_cell ] )
  else
    ( state,
      [ Flush_answer_stream_with_separator;
        Add_to_history (cell "web_search_call" call_id (query ^ " " ^ action)) ]
    )

let on_collab_event c =
  [ Flush_answer_stream_with_separator; Add_to_history c; Request_redraw ]

let on_collab_agent_tool_call state ~is_collab_agent_tool_call ~id ~tool
    ~status ~spawn_request_summary ~history_cell =
  if not is_collab_agent_tool_call then (state, [])
  else
    let state =
      if tool = "spawn_agent" then
        match spawn_request_summary with
        | Some summary ->
            { state with
              pending_collab_spawn_requests =
                assoc_set id summary state.pending_collab_spawn_requests }
        | None -> state
      else state
    in
    let cached, state =
      if tool = "spawn_agent" && status <> "in_progress" then
        ( assoc_opt id state.pending_collab_spawn_requests,
          { state with
            pending_collab_spawn_requests =
              assoc_remove id state.pending_collab_spawn_requests } )
      else (None, state)
    in
    match history_cell cached with
    | Some c -> (state, on_collab_event c)
    | None -> (state, [])

let handle_sub_agent_activity_now ~history_cell =
  match history_cell with Some c -> on_collab_event c | None -> []

let on_sub_agent_activity ~agent_turn_running ~has_stream_controller
    ~deferred item_id ~history_cell =
  if (not agent_turn_running) && not has_stream_controller then
    handle_sub_agent_activity_now ~history_cell
  else
    defer_or_handle ~deferred ~started:false item_id
      (handle_sub_agent_activity_now ~history_cell)

type mcp_progress = {
  progress_thread_id : string;
  progress_item_id : string;
  progress_turn_id : string;
  progress_message : string;
}

(* [group_changed] / [computer_changed]: host update result,
   None when that container is absent. *)
let handle_mcp_progress_now state progress ~own_thread_id ~group_changed
    ~computer_changed =
  if
    match own_thread_id with
    | Some id -> id <> progress.progress_thread_id
    | None -> false
  then (state, [])
  else
    match assoc_opt progress.progress_item_id state.mcp_calls with
    | None -> (state, [])
    | Some pending ->
        if pending.pending_turn_id <> progress.progress_turn_id then
          (state, [])
        else
          let changed =
            if pending.pending_group <> None then group_changed
            else computer_changed
          in
          (match changed with
           | None ->
               (* Queued start keeps only the latest status. *)
               ( { state with
                   mcp_calls =
                     assoc_set progress.progress_item_id
                       { pending with
                         pending_deferred_progress =
                           Some progress.progress_message }
                       state.mcp_calls },
                 [] )
           | Some true ->
               ( { state with
                   active_cell_revision = state.active_cell_revision + 1 },
                 [ Bump_active_cell_revision; Request_redraw ] )
           | Some false -> (state, []))

type mcp_history = {
  history_id : string;
  history_is_computer_activity : bool;
  history_duration : string;
  history_result : string;
  history_cell : cell;
}

let handle_mcp_tool_call_completed_now state history_opt
    ~animations_progress ~active_group_ready ~active_group_empty =
  ignore animations_progress;
  match history_opt with
  | None -> (state, [ Flush_answer_stream_with_separator ])
  | Some history ->
      let pending = assoc_opt history.history_id state.mcp_calls in
      let state =
        { state with
          mcp_calls = assoc_remove history.history_id state.mcp_calls;
          active_cell_revision = state.active_cell_revision + 1 }
      in
      let body =
        if history.history_is_computer_activity then
          let reuse =
            match state.active_cell with
            | Some c -> c.cell_kind = "computer_activity"
            | None -> false
          in
          (if reuse then [] else [ Flush_active_cell ])
          @ [ Set_active_cell
                (cell "computer_activity" history.history_id
                   (history.history_duration ^ " " ^ history.history_result)) ]
        else
          match pending with
          | Some { pending_group = Some _; _ } ->
              (* Displaced group owns its history position; only
                 the live tail emits completed rows. *)
              let active_is_group =
                match state.active_cell with
                | Some c -> c.cell_kind = "active_mcp_calls"
                | None -> false
              in
              if not active_is_group then []
              else
                (if active_group_empty then [ Take_active_cell ] else [])
                @ List.map
                    (fun c -> Insert_history_cell c)
                    active_group_ready
                @ (if active_group_ready <> [] then
                     [ Request_pending_usage_output_insertion ]
                   else [])
          | _ ->
              (* Replay may deliver only the completed item. *)
              [ Add_to_history history.history_cell ]
      in
      ( state,
        [ Flush_answer_stream_with_separator ] @ body
        @ [ Bump_active_cell_revision; Request_redraw ] )

let prepend_active_computer_history state ~older_group =
  let previous_revision = state.active_cell_revision in
  match state.active_cell with
  | Some c when c.cell_kind = "computer_activity" -> (
      match older_group with
      | None -> (state, None)
      | Some older ->
          let state =
            { state with
              active_cell =
                Some { c with cell_text = older ^ c.cell_text };
              active_cell_revision = state.active_cell_revision + 1 }
          in
          (state, Some (previous_revision, state.active_cell_revision)))
  | _ -> (state, None)

let update_computer_activity state update =
  match state.active_cell with
  | Some c when c.cell_kind = "computer_activity" ->
      let c = update c in
      ({ state with active_cell = Some c }, [ Set_active_cell c ])
  | _ ->
      let c = update (cell "computer_activity" "" "") in
      ( { state with active_cell = Some c },
        [ Flush_active_cell; Set_active_cell c ] )

type queued_item_kind =
  | Queued_command_execution
  | Queued_file_change
  | Queued_mcp_tool_call
  | Queued_dynamic_tool_call
  | Queued_sub_agent_activity
  | Queued_other

let handle_queued_item_started_now kind item_id handle_mcp =
  match kind with
  | Queued_command_execution ->
      [ Handle_command_execution_started item_id ]
  | Queued_mcp_tool_call -> handle_mcp
  | Queued_dynamic_tool_call -> [ Handle_dynamic_tool_item item_id ]
  | Queued_file_change | Queued_sub_agent_activity | Queued_other -> []

let handle_queued_item_completed_now kind item_id handle_file_change
    handle_mcp handle_sub_agent =
  match kind with
  | Queued_command_execution ->
      [ Handle_command_execution_completed item_id ]
  | Queued_file_change -> handle_file_change
  | Queued_mcp_tool_call -> handle_mcp
  | Queued_dynamic_tool_call -> [ Handle_dynamic_tool_item item_id ]
  | Queued_sub_agent_activity -> handle_sub_agent
  | Queued_other -> []
