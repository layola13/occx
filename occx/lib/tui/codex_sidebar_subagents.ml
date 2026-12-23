(* Sidebar subagents orchestration, round 21:
   app/sidebar_subagents.rs (540) +
   app/sidebar_agent_status.rs (181) semantics.
   Transcription only (hard rule).  ococ reuse
   (header-named, no dune dep): mini/mini_live,
   tui_notty paint/events, tui_input selection/pager,
   tui_dialog picker, permission.ml hybrid shape,
   tui_util width/grapheme.  ococ has no spawn-tree
   sidebar overview/outcome retention; new-written
   codex surface reusing sidebar_chooser_tabstrip agent rows.
   Estimate: 0 lines moved.  Approximations:
   ThreadId/BackendId strings, HashSet as lists,
   navigation entries injected, async select as plan. *)
module B = Codex_sidebar_chooser_tabstrip
module S = Codex_sidebar_orchestration

type agent_state =
  | Starting | Running | Waiting | Idle | Completed
  | Stopped | Failed | Closed | Unavailable

let state_active = function
  | Starting | Running | Waiting -> true
  | _ -> false

let state_done = function
  | Completed | Stopped | Failed | Closed -> true
  | _ -> false

(* Only explicit work starts clear an outcome; idle
   alone never implies completion.  Spawn activity can
   arrive after child's own completion. *)
let supersedes state previous start_hint =
  not
    (match previous with
     | Some prev ->
         (state_done prev
          && ((state = Idle || state = Unavailable)
              || (start_hint && not (state_done state))))
         || ((prev = Running || prev = Waiting)
             && state = Starting)
     | None -> false)

let state_label = function
  | Starting -> ("●", "Starting")
  | Running -> ("●", "Running")
  | Waiting -> ("●", "Waiting")
  | Idle -> ("○", "Idle")
  | Completed -> ("○", "Completed")
  | Stopped -> ("○", "Stopped")
  | Failed -> ("!", "Failed")
  | Closed -> ("○", "Closed")
  | Unavailable -> ("○", "Unavailable")

type thread_status =
  | Status_active of bool (* has active flags *)
  | Status_idle
  | Status_system_error
  | Status_not_loaded

let thread_status_state = function
  | Status_active true -> Waiting
  | Status_active false -> Running
  | Status_idle -> Idle
  | Status_system_error -> Failed
  | Status_not_loaded -> Unavailable

type turn_status =
  | Turn_completed | Turn_interrupted | Turn_failed
  | Turn_in_progress

let turn_status_state = function
  | Turn_completed -> Completed
  | Turn_interrupted -> Stopped
  | Turn_failed -> Failed
  | Turn_in_progress -> Running

type collab_status =
  | Collab_pending_init | Collab_running
  | Collab_interrupted | Collab_completed
  | Collab_errored | Collab_shutdown | Collab_not_found

let collab_state = function
  | Collab_pending_init -> Starting
  | Collab_running -> Running
  | Collab_interrupted -> Stopped
  | Collab_completed -> Completed
  | Collab_errored -> Failed
  | Collab_shutdown -> Closed
  | Collab_not_found -> Unavailable

type outcome_replay = History | Reconnect

type pending_link = {
  link_backend : string;
  link_source : string;
  link_agent : string;
}

type overview = {
  members : string list;
  confirmed_members : string list;
  pending_link : pending_link option;
  states : (string * agent_state) list;
  restored_outcomes : string list;
  rows : B.agent_row list;
  detail : string option;
  has_pending_reading : bool;
}

let overview_default =
  { members = []; confirmed_members = [];
    pending_link = None; states = [];
    restored_outcomes = []; rows = []; detail = None;
    has_pending_reading = false }

let add_unique x l = if List.mem x l then l else l @ [ x ]

let state_of ov id = List.assoc_opt id ov.states

let set_state ov id state =
  { ov with states =
      (id, state)
      :: List.filter (fun (k, _) -> k <> id) ov.states }

(* observe update closure: member-only, supersedes
   gate, restored outcome cleared on accepted update. *)
let observe_update ov id state start_hint =
  if not (List.mem id ov.members)
     || not (supersedes state (state_of ov id) start_hint)
  then (ov, false)
  else
    let changed = state_of ov id <> Some state in
    ({ (set_state ov id state) with
       restored_outcomes =
         List.filter (fun x -> x <> id) ov.restored_outcomes },
     changed)

type status_event =
  | Ev_thread_started of string * thread_status
  | Ev_thread_status_changed of string * thread_status
  | Ev_thread_closed of string
  | Ev_turn_started of string
  | Ev_turn_completed of string * turn_status
  | Ev_item of item_event
  | Ev_other

and item_event =
  | Item_sub_agent_activity of
      string * [ `Started | `Completed | `Interrupted
               | `Interacted ]
  | Item_collab of
      bool (* spawn tool *) * (string * collab_status) list
  | Item_other

let visit_item item =
  match item with
  | Item_sub_agent_activity (id, kind) ->
      (match kind with
       | `Started -> [ (id, Running, true) ]
       | `Completed -> [ (id, Completed, false) ]
       | `Interrupted -> [ (id, Stopped, false) ]
       | `Interacted -> [])
  | Item_collab (spawn, states) ->
      List.map
        (fun (id, st) -> (id, collab_state st, spawn)) states
  | Item_other -> []

let observe ov event =
  let updates =
    match event with
    | Ev_thread_started (id, st) ->
        [ (id, thread_status_state st, false) ]
    | Ev_thread_status_changed (id, st) ->
        [ (id, thread_status_state st, false) ]
    | Ev_thread_closed id -> [ (id, Unavailable, false) ]
    | Ev_turn_started id -> [ (id, Running, false) ]
    | Ev_turn_completed (id, st) ->
        [ (id, turn_status_state st, false) ]
    | Ev_item item -> visit_item item
    | Ev_other -> []
  in
  List.fold_left
    (fun (ov, changed) (id, st, hint) ->
      let ov, c = observe_update ov id st hint in
      (ov, changed || c))
    (ov, false) updates

(* observe_parked_child: returns still-needs-confirmation *)
let observe_parked_child ov ~root ~parent ~child ~confirmed =
  let ov =
    if child <> root
       && (root = parent || List.mem parent ov.members)
    then
      let ov = { ov with members = add_unique child ov.members } in
      if confirmed
         && (root = parent
             || List.mem parent ov.confirmed_members)
      then { ov with confirmed_members =
               add_unique child ov.confirmed_members }
      else ov
    else ov
  in
  (ov, List.mem child ov.members
       && not (List.mem child ov.confirmed_members))

type nav_entry = {
  nav_id : string;
  nav_closed : bool;
  nav_running : bool;
  agent_path : string option;
  agent_nickname : string option;
  agent_role : string option;
}

let strip_root_prefix path =
  if String.starts_with ~prefix:"/root/" path then
    String.sub path 6 (String.length path - 6)
  else path

let agent_row_name entry ~picker_name =
  match entry.agent_path with
  | Some path -> strip_root_prefix path
  | None ->
      if entry.agent_nickname = None
         && entry.agent_role = None
      then entry.nav_id
      else picker_name entry.agent_nickname entry.agent_role

(* chooser_rows: members only, sort active first then
   not-done (stable), selectable = confirmed && not
   Starting, status label/loading/unavailable. *)
let chooser_rows ov nav ~picker_refresh ~picker_name =
  let rows =
    List.filter_map
      (fun entry ->
        if not (List.mem entry.nav_id ov.members) then None
        else
          let state =
            match state_of ov entry.nav_id with
            | Some s -> s
            | None ->
                if entry.nav_closed then Unavailable
                else if entry.nav_running then Running
                else Idle
          in
          Some (entry, state))
      nav
  in
  let key (_, state) =
    ((if state_active state then 0 else 1),
     (if state_done state then 1 else 0))
  in
  let rows =
    List.stable_sort
      (fun a b -> compare (key a) (key b)) rows
  in
  List.map
    (fun (entry, state) ->
      let symbol, label = state_label state in
      let confirmed =
        List.mem entry.nav_id ov.confirmed_members
      in
      let selectable = confirmed && state <> Starting in
      let status =
        if selectable || state = Starting then label
        else if picker_refresh then "Loading transcript…"
        else "Transcript unavailable"
      in
      { B.agent_id = entry.nav_id;
        agent_name = agent_row_name entry ~picker_name;
        symbol; status; selectable })
    rows

let observe_parked_spawn_decision item =
  List.filter_map
    (fun (id, state, spawned) ->
      if spawned && state <> Unavailable then Some id
      else None)
    (visit_item item)

(* docked agent input *)
let docked_agent ~root ~visible ~detail =
  match root, visible, detail with
  | Some parent, Some S.Subagents, Some agent ->
      Some (parent, agent)
  | _ -> None

let displayed_docked_agent ~docked ~displayed =
  match docked with
  | Some (_, agent) as d when displayed = Some agent -> d
  | _ -> None

type docked_input =
  | Docked_unhandled
  | Docked_pager
  | Docked_close_tab
  | Docked_return_root

let docked_input_decision ~has_docked ~is_key
    ~no_modal ~transcript_interaction ~parent_owned
    ~pager_navigated ~kind_press ~is_cancel
    ~has_link_history =
  if not has_docked || not is_key then Docked_unhandled
  else if not no_modal || transcript_interaction then
    Docked_unhandled
  else if parent_owned && pager_navigated then Docked_pager
  else if not kind_press || not is_cancel then
    Docked_unhandled
  else if has_link_history then Docked_close_tab
  else Docked_return_root

let close_sidebar_agent ov ~visible_subagents =
  let agent = ov.detail in
  let ov = { ov with detail = None;
                     has_pending_reading = false } in
  (ov, agent, visible_subagents)

let close_agents_link_history ~active history =
  if active then history
  else
    List.filter
      (fun (e : S.link_origin) -> e.S.origin_agent = None)
      history

(* open_sidebar_agent gate + rollback plan *)
let open_agent_gate ~root ~misalignment ~confirmed
    ~sidebar_parent =
  match root with
  | None -> false
  | Some parent ->
      (not misalignment) && confirmed
      && sidebar_parent = Some parent

let open_agent_rollback ~previous_agent ~previous_content =
  (previous_agent,
   Option.value previous_content ~default:S.Chooser,
   previous_agent = None)

let open_agent_success_reading ~previous ~agent
    ~has_pending_reading =
  previous = Some agent && has_pending_reading

let sidebar_agent_link_root ~root ~sidebar_parent
    ~conversation_focus ~source ~docked ~displayed
    ~passive_thread =
  match root with
  | None -> None
  | Some root ->
      if sidebar_parent <> Some root
         || not conversation_focus then None
      else if source <> root && docked <> Some (root, source)
      then None
      else if displayed = Some source
              || (docked <> None
                  && passive_thread = Some source)
      then Some root else None

let is_confirmed ov agent = List.mem agent ov.confirmed_members
let is_member ov id = List.mem id ov.members

let register_agent_decision ~root ~workspace_enabled
    ~parent ~child ~parent_is_member =
  match root with
  | None -> false
  | Some root ->
      workspace_enabled && root <> child
      && (parent = root || parent_is_member)

let confirm_agent_decision ~root ~parent ~parent_confirmed
    ~register_ok =
  match root with
  | None -> false
  | Some root ->
      (parent = root || parent_confirmed) && register_ok

(* restore outcomes: only done, registered, and (no
   state or reconnect-over-active) *)
let restore_outcomes ov ~source ~restored ~register_ok =
  List.fold_left
    (fun ov (id, state) ->
      if state_done state && register_ok id
         && (match state_of ov id with
             | None -> true
             | Some prev ->
                 source = Reconnect && state_active prev)
      then
        { (set_state ov id state) with
          members = add_unique id ov.members;
          restored_outcomes =
            add_unique id ov.restored_outcomes }
      else ov)
    ov restored

let collect_restored items =
  List.fold_left
    (fun acc item ->
      List.fold_left
        (fun acc (id, state, hint) ->
          if supersedes state (List.assoc_opt id acc) hint
          then (id, state)
               :: List.filter (fun (k, _) -> k <> id) acc
          else acc)
        acc (visit_item item))
    [] items

(* seed_discovered: idle/not-loaded clears provisional
   Starting; active/error supersedes restored/starting *)
let seed_discovered ov child status =
  match status with
  | Status_idle | Status_not_loaded ->
      if state_of ov child = Some Starting then
        { ov with states =
            List.filter (fun (k, _) -> k <> child) ov.states }
      else ov
  | Status_active _ | Status_system_error ->
      if List.mem child ov.restored_outcomes
         || (match state_of ov child with
             | None -> true
             | Some s -> s = Starting)
      then
        { (set_state ov child (thread_status_state status)) with
          restored_outcomes =
            List.filter (fun x -> x <> child)
              ov.restored_outcomes }
      else ov

let queue_discovery_decision ~task_root =
  task_root <> None

let discover_observed_decision ~root ~confirmed
    ~picker_refresh_queued =
  root <> None && not confirmed
  && not picker_refresh_queued

type agent_event_plan =
  | Plan_ignore
  | Plan_thread_started_confirm
  | Plan_status_running of bool
  | Plan_item_activity
  | Plan_item_collab

let observe_agent_event_gate ~workspace_enabled =
  workspace_enabled

let collab_receiver_decision ~status_not_found ~is_spawn
    ~register_ok ~is_member =
  if status_not_found then `Skip
  else if is_spawn && register_ok then `Register_discover
  else if is_member then `Set_running
  else `Skip

let collab_running = function
  | Collab_pending_init | Collab_running -> true
  | _ -> false

let r21_subagents_pins =
  [ ("supersedes done idle",
     not (supersedes Idle (Some Completed) false));
    ("supersedes running starting",
     not (supersedes Starting (Some Running) false));
    ("label failed", state_label Failed = ("!", "Failed"));
    ("waiting flags",
     thread_status_state (Status_active true) = Waiting);
    ("interacted noop",
     visit_item
       (Item_sub_agent_activity ("a", `Interacted)) = []) ]

let sidebar_subagents_pins_hold =
  List.for_all snd r21_subagents_pins
