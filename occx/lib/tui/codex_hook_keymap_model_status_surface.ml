(* Hook run lifecycle, /keymap picker integration, inline
   /model + Persistent resolution and status-indicator
   state surface.  Upstream: chatwidget/hook_lifecycle.rs
   (8 residual declarations), chatwidget/keymap_picker.rs
   (8), chatwidget/model_command.rs (8) and
   chatwidget/status_state.rs (8) non-test bodies at
   52baeae.  Host widget effects are explicit plans; guard
   order and wording follow upstream.  ococ overlap:
   tui_dialog picker and mini status shapes registered
   only; hook/keymap/model policy is codex surface. *)

(* Upstream declarations transcribed: clear_active_hook_cell, on_hook_started, on_hook_completed,
   flush_completed_hook_output, finish_active_hook_cell_if_idle,
   update_due_hook_visibility, sync_hook_status_message,
   schedule_hook_timer_if_needed, open_keymap_picker,
   open_keymap_action_menu, open_keymap_capture, open_keymap_debug,
   open_keymap_replace_binding_menu, return_to_keymap_picker,
   keymap_action_filter, apply_keymap_update, ModelCommandArgs,
   ModelCommand, resolve_reasoning_effort, resolve_service_tier,
   resolve_model_command, persistent_models, handle_persistent_command,
   handle_model_command_args, StatusIndicatorState,
   TerminalTitleStatusKind, PendingGuardianReviewStatusEntry,
   start_or_update, status_indicator_state, StatusState,
   take_retry_status_header, remember_retry_status_header *)

(* ---- chatwidget/hook_lifecycle.rs ---- *)

type hook_cell_state = {
  hcs_present : bool;
  hcs_empty : bool;
  hcs_should_flush : bool;
  hcs_has_visible_running : bool;
  hcs_running_summary : string option;
}

(* clear_active_hook_cell drops transient status without
   flushing into history *)
let clear_active_hook_cell cell =
  [ `Clear_hook_status_message ]
  @ if cell.hcs_present then
      [ `Drop_cell; `Bump_revision; `Request_usage_insertion ]
    else []

(* on_hook_started flushes answer stream and completed
   hook output before starting/creating the cell *)
let on_hook_started_plan ~cell_present =
  [ `Flush_answer_stream_separator; `Flush_completed_hook_output;
    (if cell_present then `Start_run_in_cell else `New_active_cell);
    `Bump_revision; `Sync_hook_status; `Request_redraw ]

(* on_hook_completed: complete in place, else add to the
   cell, else create a completed cell only if non-empty;
   then flush, finish-if-idle, sync, redraw. *)
let on_hook_completed_plan ~completed_existing ~cell_present
    ~new_cell_empty =
  (if completed_existing then `Completed_existing
   else if cell_present then `Added_completed
   else if new_cell_empty then `Dropped_empty
   else `New_completed_cell)
  :: [ `Flush_completed_hook_output; `Finish_if_idle;
       `Sync_hook_status; `Request_redraw ]

(* flush_completed_hook_output: persistent completed runs
   move to history; an emptied active cell drops. *)
let flush_completed_hook_output_plan ~has_completed
    ~active_empty =
  if not has_completed then []
  else
    (if active_empty then [ `Drop_active_cell ] else [])
    @ [ `Flush_completed_tool_activity; `Bump_revision;
        `Insert_history_cell; `Request_usage_insertion ]

(* finish_active_hook_cell_if_idle *)
let finish_active_hook_cell_if_idle cell =
  if not cell.hcs_present then `No_cell
  else if cell.hcs_empty then `Drop_and_request_usage
  else if cell.hcs_should_flush then `Insert_history_cell
  else `Keep

(* update_due_hook_visibility advances time, then finishes
   and syncs *)
let update_due_hook_visibility_plan ~cell_present ~advanced =
  if not cell_present then []
  else
    (if advanced then [ `Bump_revision ] else [])
    @ [ `Finish_if_idle; `Sync_hook_status ]

(* sync_hook_status_message mirrors the running summary *)
let sync_hook_status_message cell = cell.hcs_running_summary

(* schedule_hook_timer_if_needed: 50ms shimmer frames only
   with animations+shimmer and a visible running run; the
   next timer deadline always schedules. *)
let schedule_hook_timer_if_needed ~animations ~shimmer cell
    ~deadline_delay_ms =
  (if animations && shimmer && cell.hcs_has_visible_running then
     [ 50 ]
   else [])
  @ match deadline_delay_ms with Some delay -> [ delay ] | None -> []

(* ---- chatwidget/keymap_picker.rs ---- *)

type keymap_action_filter = {
  kaf_fast_mode_enabled : bool;
  kaf_multi_backend_enabled : bool;
  kaf_workspace_enabled : bool;
}

let keymap_action_filter ~fast_mode ~multi_backend ~workspace =
  { kaf_fast_mode_enabled = fast_mode;
    kaf_multi_backend_enabled = multi_backend;
    kaf_workspace_enabled = workspace }

(* open_keymap_picker validates persisted config first;
   invalid config shows the parse error, never a partial
   picker against stale runtime state. *)
let open_keymap_picker_plan = function
  | Ok () -> `Show_selection_view
  | Error err ->
      `Error ("Invalid `tui.keymap` configuration: " ^ err)

(* open_keymap_action_menu uses the caller's resolved
   runtime keymap, never recomputes. *)
let open_keymap_action_menu_plan =
  [ `Use_caller_runtime_keymap; `Show_selection_view ]

(* open_keymap_capture routes the captured key through the
   app-event path so persistence and caches update. *)
let open_keymap_capture_plan =
  [ `Show_capture_view; `Request_redraw ]

let open_keymap_debug_plan = [ `Show_debug_view; `Request_redraw ]

(* open_keymap_replace_binding_menu only for multi-binding
   actions; the chosen binding rides the capture intent. *)
let open_keymap_replace_binding_menu_plan ~binding_count =
  if binding_count > 1 then `Show_selection_view else `Not_needed

let keymap_picker_view_ids =
  [ "keymap_picker"; "keymap_action_menu";
    "keymap_replace_binding_menu" ]

(* return_to_keymap_picker replaces the submenu stack in
   place; a missing stack falls back to a fresh picker. *)
let return_to_keymap_picker_plan ~replaced =
  (if replaced then [ `Replaced_in_place ]
   else [ `Show_fresh_picker ])
  @ [ `Request_redraw ]

(* apply_keymap_update invariant: stored config, cached
   copy binding, chat keymap and bottom-pane bindings move
   together, then config panel and realtime footer. *)
let apply_keymap_update_effects =
  [ `Store_config; `Update_copy_binding; `Update_chat_keymap;
    `Set_bottom_pane_bindings; `Refresh_config_panel;
    `Update_realtime_footer; `Request_redraw ]

(* ---- chatwidget/model_command.rs ---- *)

type model_command_args = {
  mca_model : string option;
  mca_effort : string option;
  mca_speed : string option;
}

type model_command = {
  mc_model : string;
  mc_effort : string;
  mc_service_tier : string option;
}

let service_tier_default_request_value = "default"

let parse_model_command_args ~positionals ~reasoning ~speed =
  match positionals with
  | _ :: unexpected :: _ ->
      Error
        (Printf.sprintf
           "Unexpected argument '%s'. Use '--reasoning=<level>' or '--speed=<tier>'."
           unexpected)
  | _ ->
      Ok
        { mca_model =
            (match positionals with
             | first :: _ -> Some first
             | [] -> None);
          mca_effort = reasoning; mca_speed = speed }

type model_preset = {
  mp_model : string;
  mp_default_effort : string;
  mp_supported_efforts : string list;
  mp_show_in_picker : bool;
  mp_speed_tiers : (string * string) list; (* id, name *)
}

(* resolve_reasoning_effort: no explicit effort keeps the
   current effort only when no model was named; an empty
   supported list means only the default. *)
let resolve_reasoning_effort ~current_effort args model =
  match args.mca_effort with
  | None ->
      Ok
        (if args.mca_model = None then
           Option.value current_effort
             ~default:model.mp_default_effort
         else model.mp_default_effort)
  | Some effort ->
      let supported =
        if model.mp_supported_efforts = [] then
          if model.mp_default_effort = effort then Some effort
          else None
        else
          List.find_opt (fun option -> option = effort)
            model.mp_supported_efforts
      in
      (match supported with
       | Some effort -> Ok effort
       | None ->
           let available =
             if model.mp_supported_efforts = [] then
               model.mp_default_effort
             else String.concat ", " model.mp_supported_efforts
           in
           Error
             (Printf.sprintf
                "Reasoning level '%s' is unavailable for %s. Available: %s."
                effort model.mp_model available))

(* resolve_service_tier: standard maps to the default
   request value; unadvertised speeds pass when allowed;
   tiers match by id or case-insensitive name. *)
let resolve_service_tier ~allows_unadvertised ~speed model =
  match speed with
  | None -> Ok None
  | Some "standard" -> Ok (Some service_tier_default_request_value)
  | Some speed ->
      if allows_unadvertised speed then Ok (Some speed)
      else
        (match
           List.find_opt
             (fun (id, name) ->
               id = speed
               || String.lowercase_ascii name
                  = String.lowercase_ascii speed)
             model.mp_speed_tiers
         with
         | Some (id, _) -> Ok (Some id)
         | None ->
             let available =
               String.concat ", "
                 ("standard"
                  :: List.map fst model.mp_speed_tiers)
             in
             Error
               (Printf.sprintf
                  "Speed '%s' is unavailable for %s. Available: %s."
                  speed model.mp_model available))

(* resolve_model_command guard order: parse, session
   started, Reserve restriction, picker availability, then
   catalog lookup (named models must show in picker). *)
let resolve_model_command ~positionals ~reasoning ~speed
    ~thread_started ~reserve_restricted ~picker_unavailable
    ~selected_model ~catalog ~current_effort
    ~allows_unadvertised =
  match parse_model_command_args ~positionals ~reasoning ~speed with
  | Error _ as error -> error
  | Ok args ->
      if not thread_started then
        Error "Session is still starting; try /model again in a moment."
      else if reserve_restricted then
        Error
          "Model arguments are unavailable while using Reserve. Use /model to adjust effort."
      else if picker_unavailable <> None then
        Error (Option.get picker_unavailable)
      else
        let model_name =
          Option.value args.mca_model ~default:selected_model
        in
        (match
           List.find_opt
             (fun model ->
               model.mp_model = model_name
               && (args.mca_model = None || model.mp_show_in_picker))
             catalog
         with
         | None ->
             Error
               (Printf.sprintf
                  "Model '%s' is unavailable. Use /model to see available models."
                  model_name)
         | Some model ->
             (match
                resolve_reasoning_effort ~current_effort args model
              with
              | Error _ as error -> error
              | Ok effort ->
                  (match
                     resolve_service_tier ~allows_unadvertised
                       ~speed:args.mca_speed model
                   with
                   | Error _ as error -> error
                   | Ok service_tier ->
                       Ok
                         { mc_model = model.mp_model;
                           mc_effort = effort;
                           mc_service_tier = service_tier })))

(* persistent_models excludes cyber-specialty models in
   Cloud thread-params mode *)
let persistent_models ~cloud_mode models =
  List.filter
    (fun (supports, specialty) ->
      supports && ((not cloud_mode) || specialty <> Some "cyber"))
    models

(* handle_persistent_command: /goal can enable persistent
   mode, only /persistent turns it off; disabling restores
   the previous effort when still supported, else the
   first non-persistent default/supported effort. *)
let handle_persistent_command_plan ~session_configured
    ~picker_unavailable ~reserve_restricted ~active
    ~current_supports_persistent ~command_is_persistent =
  if not session_configured then
    `Info "Model selection is disabled until startup completes."
  else if picker_unavailable <> None then
    `Info (Option.get picker_unavailable)
  else if reserve_restricted then
    `Info "Persistent mode is unavailable while using Reserve."
  else if (not active) && not current_supports_persistent then
    `Open_picker_defer_input
  else if (not active) || command_is_persistent then
    `Toggle_effort
  else `Close_settings_only

let persistent_disable_effort ~previous ~default ~supported =
  match previous with
  | Some previous when List.mem previous supported -> Some previous
  | _ ->
      List.find_opt
        (fun effort -> effort <> "persistent")
        (default :: supported)

let persistent_no_effort_error current =
  "No non-persistent reasoning effort is available for " ^ current
  ^ "."

(* handle_model_command_args: resolve, suppress queue
   autosend, scoped select event, warning cell after. *)
let handle_model_command_args_plan ~resolved ~has_warning =
  if not resolved then [ `Error_message ]
  else
    [ `Suppress_queue_autosend; `Scoped_select_session_model ]
    @ if has_warning then [ `Insert_warning_cell ] else []

(* ---- chatwidget/status_state.rs ---- *)

let status_details_default_max_lines = 3

type status_indicator_state = {
  sis_header : string;
  sis_details : string option;
  sis_details_max_lines : int;
}

let status_indicator_working =
  { sis_header = "Working"; sis_details = None;
    sis_details_max_lines = status_details_default_max_lines }

let is_guardian_review state =
  state.sis_header = "Reviewing approval request"
  || (String.length state.sis_header >= 10
      && String.sub state.sis_header 0 10 = "Reviewing ")

(* TerminalTitleStatusKind: short stable title buckets;
   default Thinking, StatusState starts Working. *)
type terminal_title_status_kind =
  | Title_working
  | Title_waiting_for_background_terminal
  | Title_thinking

type pending_guardian_review_status_entry = {
  pgrse_id : string;
  pgrse_detail : string;
}

(* start_or_update replaces detail in place *)
let start_or_update entries ~id ~detail =
  if List.exists (fun e -> e.pgrse_id = id) entries then
    List.map
      (fun e ->
        if e.pgrse_id = id then { e with pgrse_detail = detail }
        else e)
      entries
  else entries @ [ { pgrse_id = id; pgrse_detail = detail } ]

let guardian_finish entries ~id =
  let kept = List.filter (fun e -> e.pgrse_id <> id) entries in
  (kept, List.length kept <> List.length entries)

(* status_indicator_state (guardian): one entry is a
   single-line detail; many show three bullets plus
   "+N more", capped at four lines. *)
let guardian_status_indicator_state entries =
  match entries with
  | [] -> None
  | [ entry ] ->
      Some
        { sis_header = "Reviewing approval request";
          sis_details = Some entry.pgrse_detail;
          sis_details_max_lines = 1 }
  | _ ->
      let shown =
        List.filteri (fun i _ -> i < 3) entries
        |> List.map (fun e -> "\xe2\x80\xa2 " ^ e.pgrse_detail)
      in
      let remaining = List.length entries - 3 in
      let lines =
        shown
        @ if remaining > 0 then
            [ Printf.sprintf "+%d more" remaining ]
          else []
      in
      Some
        { sis_header =
            Printf.sprintf "Reviewing %d approval requests"
              (List.length entries);
          sis_details = Some (String.concat "\n" lines);
          sis_details_max_lines = 4 }

type status_state = {
  ss_reasoning_item_id : string option;
  ss_reasoning_resume_turn_id : string option;
  ss_has_compaction : bool;
  ss_current_status : status_indicator_state;
  ss_pending_guardian : pending_guardian_review_status_entry list;
  ss_terminal_title_kind : terminal_title_status_kind;
  ss_program_status_after_turn : string;
  ss_retry_status_header : string option;
  ss_pending_restore : bool;
}

let default_status_state =
  { ss_reasoning_item_id = None; ss_reasoning_resume_turn_id = None;
    ss_has_compaction = false;
    ss_current_status = status_indicator_working;
    ss_pending_guardian = [];
    ss_terminal_title_kind = Title_working;
    ss_program_status_after_turn = "Idle";
    ss_retry_status_header = None; ss_pending_restore = false }

(* take_retry_status_header *)
let take_retry_status_header state =
  ({ state with ss_retry_status_header = None },
   state.ss_retry_status_header)

(* remember_retry_status_header keeps the first header *)
let remember_retry_status_header state =
  if state.ss_retry_status_header = None then
    { state with
      ss_retry_status_header = Some state.ss_current_status.sis_header }
  else state
