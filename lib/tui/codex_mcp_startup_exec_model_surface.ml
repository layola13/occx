(* MCP startup tracking + exec-cell data model.
   Upstream: chatwidget/mcp_startup.rs (13 residual
   declarations) and exec_cell/model.rs (13) non-test bodies at
   52baeae.  History/status effects are ordered effect lists;
   diagnostic dedup, header wording, grouping and completion
   routing follow upstream.
   ococ overlap: tui_message exec shape registered only. *)

(* ---- chatwidget/mcp_startup.rs ---- *)

let mcp_startup_single_header_prefix = "Booting MCP server:"
let mcp_startup_multi_header_prefix = "Starting MCP servers"

type mcp_startup_status =
  | Mcp_starting
  | Mcp_ready
  | Mcp_failed of { error : string; failure_reason : string option }
  | Mcp_cancelled

let is_diagnostic = function
  | Mcp_failed _ | Mcp_cancelled -> true
  | Mcp_starting | Mcp_ready -> false

type server_key = string * string option (* name, environment *)

let mcp_server_label (name, environment) =
  match environment with
  | None -> name
  | Some env -> name ^ " (" ^ env ^ ")"

type mcp_widget = {
  current : (server_key * mcp_startup_status) list option;
  last_diagnostics : (server_key * mcp_startup_status) list;
  status_header : string;
  user_turn_pending_start : bool;
  task_running : bool;
}

type mcp_effect =
  | Add_mcp_warning of string list * string list * string option
  | Update_task_running_state
  | Set_status_header of string
  | Restore_reasoning_status_header
  | Set_task_running of bool
  | Maybe_send_next_queued_input
  | Request_redraw
  | Server_ready of string
  | Refresh_connector_mentions

let assoc_replace key value list =
  (key, value) :: List.remove_assoc key list

let report_mcp_startup_summary outcomes =
  let failed =
    List.filter_map
      (fun (server, status) ->
        match status with
        | Mcp_failed _ -> Some (mcp_server_label server)
        | _ -> None)
      outcomes
    |> List.sort String.compare
  in
  let cancelled =
    List.filter_map
      (fun (server, status) ->
        match status with
        | Mcp_cancelled -> Some (mcp_server_label server)
        | _ -> None)
      outcomes
    |> List.sort String.compare
  in
  let effects = ref [] in
  if cancelled <> [] then
    effects :=
      !effects
      @ [ Add_mcp_warning
            ( [ "MCP startup interrupted. The following servers were not \
                 initialized: "
                ^ String.concat ", " cancelled ],
              cancelled, None ) ];
  if failed <> [] then
    effects :=
      !effects
      @ [ Add_mcp_warning
            ( [ "MCP startup incomplete (failed: "
                ^ String.concat ", " failed ^ ")" ],
              failed, None ) ];
  !effects

let add_mcp_startup_warning messages servers failure_reason =
  Add_mcp_warning (messages, servers, failure_reason)

let report_mcp_startup_failure server status =
  match status with
  | Mcp_failed { error; failure_reason } ->
      [ add_mcp_startup_warning [ error ] [ mcp_server_label server ]
          failure_reason ]
  | _ -> []

let mcp_startup_status_header widget =
  match widget.current with
  | None -> None
  | Some current ->
      let total = List.length current in
      let starting =
        List.filter_map
          (fun (server, status) ->
            if status = Mcp_starting then Some server else None)
          current
        |> List.sort compare
      in
      let completed = total - List.length starting in
      let max_to_show = 3 in
      let to_show =
        starting
        |> List.filteri (fun i _ -> i < max_to_show)
        |> List.map mcp_server_label
      in
      let to_show =
        if List.length starting > max_to_show then
          to_show @ [ "\xe2\x80\xa6" ]
        else to_show
      in
      (match to_show with
       | [] -> None
       | first :: _ ->
           Some
             (if total > 1 then
                Printf.sprintf "%s (%d/%d): %s"
                  mcp_startup_multi_header_prefix completed total
                  (String.concat ", " to_show)
              else
                Printf.sprintf "%s %s" mcp_startup_single_header_prefix
                  first))

let status_header_is_mcp_startup_owned widget =
  let starts prefix =
    String.length widget.status_header >= String.length prefix
    && String.sub widget.status_header 0 (String.length prefix) = prefix
  in
  starts mcp_startup_single_header_prefix
  || starts mcp_startup_multi_header_prefix

let finish_mcp_startup widget =
  let owned = status_header_is_mcp_startup_owned widget in
  let effects =
    match widget.current with
    | Some settled -> report_mcp_startup_summary settled
    | None -> []
  in
  let widget = { widget with current = None } in
  let effects = effects @ [ Update_task_running_state ] in
  let effects =
    if widget.user_turn_pending_start then
      effects @ [ Set_task_running true ]
    else effects
  in
  let effects =
    if widget.task_running && owned then
      effects @ [ Restore_reasoning_status_header ]
    else effects
  in
  (widget, effects @ [ Maybe_send_next_queued_input; Request_redraw ])

let update_mcp_startup_status widget server status =
  let report_diagnostic, widget =
    if is_diagnostic status then begin
      let previous = List.assoc_opt server widget.last_diagnostics in
      ( previous <> Some status,
        { widget with
          last_diagnostics =
            assoc_replace server status widget.last_diagnostics } )
    end else
      ( false,
        { widget with
          last_diagnostics =
            List.remove_assoc server widget.last_diagnostics } )
  in
  let effects =
    if report_diagnostic then report_mcp_startup_failure server status
    else []
  in
  if widget.current = None && status <> Mcp_starting then begin
    let effects =
      if report_diagnostic then
        effects @ report_mcp_startup_summary [ (server, status) ]
      else effects
    in
    (widget, effects)
  end else begin
    let current =
      assoc_replace server status (Option.value widget.current ~default:[])
    in
    let widget = { widget with current = Some current } in
    match mcp_startup_status_header widget with
    | Some header ->
        ( { widget with status_header = header },
          effects
          @ [ Update_task_running_state; Set_status_header header;
              Request_redraw ] )
    | None ->
        let widget, finish_effects = finish_mcp_startup widget in
        (widget, effects @ finish_effects)
  end

let finish_mcp_startup_after_lag widget =
  let widget, effects =
    if widget.current <> None then finish_mcp_startup widget
    else (widget, [])
  in
  ({ widget with last_diagnostics = [] }, effects)

type mcp_notification = {
  name : string;
  environment_id : string option;
  state : [ `Starting | `Ready | `Failed | `Cancelled ];
  error : string option;
  failure_reason : string option;
  has_statusline_footer : bool;
}

let on_mcp_server_status_updated widget notification =
  let effects =
    if notification.state = `Ready && notification.has_statusline_footer
    then [ Server_ready notification.name ]
    else []
  in
  let refresh_connector_mentions =
    notification.name = "codex_apps"
    && notification.environment_id = None
    && notification.state = `Ready
  in
  let status =
    match notification.state with
    | `Starting -> Mcp_starting
    | `Ready -> Mcp_ready
    | `Cancelled -> Mcp_cancelled
    | `Failed ->
        let server =
          mcp_server_label (notification.name, notification.environment_id)
        in
        Mcp_failed
          { failure_reason = notification.failure_reason;
            error =
              (match notification.error with
               | Some error when notification.environment_id <> None ->
                   server ^ ": " ^ error
               | Some error -> error
               | None ->
                   Printf.sprintf "MCP client for `%s` failed to start"
                     server) }
  in
  let widget, update_effects =
    update_mcp_startup_status widget
      (notification.name, notification.environment_id) status
  in
  ( widget,
    effects @ update_effects
    @ if refresh_connector_mentions then [ Refresh_connector_mentions ]
      else [] )

(* ---- exec_cell/model.rs ---- *)

type exec_source =
  | Source_agent | Source_user_shell | Source_unified_exec_startup
  | Source_unified_exec_interaction

(* CommandOutput *)
type command_output = {
  exit_code : int;
  aggregated_output : string;
  live_total_lines : int option;
  live_retained_lines : int option;
  live_lines : string list;
}

let command_output_default =
  { exit_code = 0; aggregated_output = ""; live_total_lines = None;
    live_retained_lines = None; live_lines = [] }

let command_output_new exit_code aggregated_output =
  { command_output_default with exit_code; aggregated_output }

let from_execution ~completed exit_code source output =
  let exit_code =
    if completed then Option.value exit_code ~default:0
    else
      match exit_code with
      | Some code when code <> 0 -> code
      | _ -> 1
  in
  let output =
    if source = Source_unified_exec_interaction then ""
    else Option.value output ~default:""
  in
  command_output_new exit_code output

let split_lines s =
  if s = "" then []
  else begin
    let lines = String.split_on_char '\n' s in
    match List.rev lines with
    | "" :: rest -> List.rev rest
    | _ -> lines
  end

let line_counts output =
  match (output.live_total_lines, output.live_retained_lines) with
  | Some total, Some retained -> (total, retained)
  | _ ->
      let total = List.length (split_lines output.aggregated_output) in
      (total, total)

let output_lines output =
  if output.live_total_lines <> None then output.live_lines
  else split_lines output.aggregated_output

type parsed_command =
  | Parsed_read | Parsed_list_files | Parsed_search | Parsed_other

(* ExecCall *)
type exec_call = {
  call_id : string;
  command : string list;
  parsed : parsed_command list;
  output : command_output option;
  source : exec_source;
  start_time_ms : int option;
  duration_ms : int option;
  interaction_input : string option;
}

let is_exploring_call call =
  call.source <> Source_user_shell
  && call.parsed <> []
  && List.for_all
       (function
         | Parsed_read | Parsed_list_files | Parsed_search -> true
         | Parsed_other -> false)
       call.parsed

let is_user_shell_command call = call.source = Source_user_shell
let is_unified_exec_interaction call =
  call.source = Source_unified_exec_interaction

type exec_cell = {
  calls : exec_call list;
  details : string list;
  animations_enabled : bool;
}

let exec_cell_new call animations_enabled =
  { calls = [ call ]; details = []; animations_enabled }

let is_exploring_cell cell = List.for_all is_exploring_call cell.calls

let add_call cell call_id command parsed source interaction_input ~now_ms =
  let call =
    { call_id; command; parsed; output = None; source;
      start_time_ms = Some now_ms; duration_ms = None; interaction_input }
  in
  if is_exploring_cell cell && is_exploring_call call then
    ({ cell with calls = cell.calls @ [ call ] }, true)
  else (cell, false)

let should_flush cell =
  (not (is_exploring_cell cell))
  && List.for_all (fun c -> c.duration_ms <> None) cell.calls

(* append_completed: historical grouping boundary. *)
let append_completed cell newer =
  if not (is_exploring_cell cell) || should_flush cell
     || not (is_exploring_cell newer) then Error newer
  else
    Ok
      { cell with
        details = cell.details @ newer.details;
        calls = cell.calls @ newer.calls }

let prepend_cell cell older =
  { cell with
    calls = older.calls @ cell.calls;
    details = older.details @ cell.details }

(* complete_call: most recent matching call_id. *)
let complete_call cell call_id output duration_ms =
  let rec go acc = function
    | [] -> None
    | call :: rest when call.call_id = call_id ->
        Some
          (List.rev acc
           @ [ { call with output = Some output;
                           duration_ms = Some duration_ms;
                           start_time_ms = None } ]
           @ rest)
    | call :: rest -> go (call :: acc) rest
  in
  match go [] (List.rev cell.calls) with
  | None -> (cell, false)
  | Some reversed -> ({ cell with calls = List.rev reversed }, true)

let mark_failed cell ~now_ms =
  { cell with
    calls =
      List.map
        (fun call ->
          if call.duration_ms = None
             && call.source <> Source_unified_exec_startup then begin
            let elapsed =
              match call.start_time_ms with
              | Some started -> now_ms - started
              | None -> 0
            in
            let output =
              Option.value call.output ~default:command_output_default
            in
            { call with
              start_time_ms = None;
              duration_ms = Some elapsed;
              output = Some { output with exit_code = 1 } }
          end else call)
        cell.calls }

let is_active cell =
  List.exists (fun c -> c.duration_ms = None) cell.calls

let active_start_time cell =
  match List.find_opt (fun c -> c.duration_ms = None) cell.calls with
  | Some call -> call.start_time_ms
  | None -> None

let freeze_snapshot cell = { cell with animations_enabled = false }
let iter_calls cell = cell.calls

let append_output cell call_id chunk =
  if chunk = "" then (cell, false)
  else begin
    let rec go acc = function
      | [] -> None
      | call :: rest when call.call_id = call_id ->
          let output =
            Option.value call.output ~default:command_output_default
          in
          let live_lines = output.live_lines @ split_lines chunk in
          let output =
            { output with
              live_lines;
              live_total_lines = Some (List.length live_lines);
              live_retained_lines = Some (List.length live_lines) }
          in
          Some (List.rev acc @ [ { call with output = Some output } ] @ rest)
      | call :: rest -> go (call :: acc) rest
    in
    match go [] (List.rev cell.calls) with
    | None -> (cell, false)
    | Some reversed -> ({ cell with calls = List.rev reversed }, true)
  end
