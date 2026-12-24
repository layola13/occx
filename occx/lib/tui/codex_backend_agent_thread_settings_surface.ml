(* Backend sessions + agent picker refresh + thread settings surface.
   Upstream: app/backend_sessions.rs (12 residual declarations),
   app/agent_picker.rs (12) and app/thread_settings.rs (11)
   non-test bodies at 52baeae.  Sessions/threads are explicit
   records; server effects are ordered effect lists.  ococ overlap:
   mini session registry shapes registered only; picker refresh
   and settings-sync policy are codex surface. *)

(* ---- app/backend_sessions.rs ---- *)

type discovered_cloud = string * string (* client id, config summary *)
type cloud_discovery = unit -> discovered_cloud option

type initial_backend_sessions = {
  initial : string;
  others : string list;
  discover_cloud : cloud_discovery option;
  check_cloud_login : string -> bool;
}

let singleton initial =
  { initial; others = []; discover_cloud = None;
    check_cloud_login = (fun _handle -> true) }

type session_entry = {
  preference_key : string option;
  session : string;
  listening : bool;
  pending_events : string list;
  side_startup : string list;
  remote_workspace : bool;
  network_policy_present : bool;
}

type session_slot = int

type backend_sessions = {
  entries : session_entry list;
  rediscover_cloud : bool;
  next_source : int;
}

let entry_of session =
  { preference_key = None; session; listening = true; pending_events = [];
    side_startup = []; remote_workspace = false;
    network_policy_present = false }

let backend_sessions_new session =
  { entries = [ entry_of session ]; rediscover_cloud = true; next_source = 0 }

let insert sessions session =
  if List.exists (fun e -> e.session = session) sessions.entries then
    invalid_arg "backend already registered";
  { sessions with entries = sessions.entries @ [ entry_of session ] }

let from_initial initial others =
  List.fold_left insert (backend_sessions_new initial) others

let slot sessions owner =
  let rec go i = function
    | [] -> None
    | e :: _ when e.session = owner -> Some i
    | _ :: t -> go (i + 1) t
  in
  go 0 sessions.entries

let session_at sessions slot = (List.nth sessions.entries slot).session

let registered_slot sessions owner =
  match slot sessions owner with
  | Some slot -> slot
  | None -> failwith "the selected backend is registered"

let session_at_mut sessions slot update =
  { sessions with
    entries =
      List.mapi
        (fun i e -> if i = slot then { e with session = update e.session }
          else e)
        sessions.entries }

let listening_slot sessions owner =
  match slot sessions owner with
  | Some s when (List.nth sessions.entries s).listening -> Some s
  | _ -> None

let stop_events sessions slot =
  { sessions with
    entries =
      List.mapi
        (fun i e -> if i = slot then { e with listening = false } else e)
        sessions.entries }

let displayed_name sessions slot ~is_cloud =
  let entry = List.nth sessions.entries slot in
  if not entry.listening then None
  else if is_cloud then Some "Cloud"
  else if slot = 0 then Some "Local"
  else Some (Printf.sprintf "Connection %d" (slot + 1))

let preferred_listening_backend sessions preference =
  let listening = List.filter (fun e -> e.listening) sessions.entries in
  let preferred =
    Option.bind preference (fun key ->
        List.find_opt (fun e -> e.preference_key = Some key) listening)
  in
  Option.map (fun e -> e.session)
    (match preferred with Some _ as p -> p
     | None -> (match listening with e :: _ -> Some e | [] -> None))

(* ---- app/agent_picker.rs ---- *)

let agent_picker_view_id = "agent-picker"
let agent_picker_page_size = 100
let agent_picker_max_threads = 1000

type collab_cell = { cell_id : int; refreshed : string option }

(* refresh_collab_rows: replace each refreshable collab cell. *)
let refresh_collab_rows cells =
  let changed = ref false in
  let cells =
    List.map
      (fun cell ->
        match cell.refreshed with
        | Some _ -> changed := true; cell
        | None -> cell)
      cells
  in
  (cells, !changed)

let prepare_collab_history ~offline ~root ~needs_names ~replay_buffer
    ~queue_refresh_ok =
  if (not offline) && root <> None && needs_names
     && (replay_buffer || not queue_refresh_ok)
  then [ "refresh_agent_picker_threads" ]
  else []

type thread_view_info = {
  key : string;
  backend : string;
  parked : bool;
  cells : collab_cell list;
}

let refresh_collab_history views ~selected ~selected_backend =
  let changed = ref false in
  let views =
    List.map
      (fun view ->
        if view.parked && Some view.key <> selected then view
        else if selected <> None && view.backend <> selected_backend then view
        else
          let cells, view_changed = refresh_collab_rows view.cells in
          if view_changed then changed := true;
          { view with cells })
      views
  in
  (views, if !changed then [ "request_redraw" ] else [])

type picker_page = {
  thread_ids : string list;
  next_cursor : string option;
  error : string option;
}

(* refresh_agent_picker_threads pagination core for one archived
   pass: stops at max threads, repeated cursor, or error (first
   unarchived page error is fatal). *)
let refresh_agent_picker_threads ~archived pages =
  let rec go listed seen_cursors acc = function
    | [] -> Ok (List.rev acc)
    | page :: rest ->
        if listed >= agent_picker_max_threads then Ok (List.rev acc)
        else
          match page.error with
          | Some err when (not archived) && listed = 0 -> Error err
          | Some _ -> Ok (List.rev acc)
          | None ->
              let take =
                let rec take n = function
                  | [] -> [] | _ :: _ when n = 0 -> []
                  | x :: t -> x :: take (n - 1) t
                in
                take (agent_picker_max_threads - listed) page.thread_ids
              in
              let listed = listed + List.length take in
              let acc = List.rev_append take acc in
              (match page.next_cursor with
               | None -> Ok (List.rev acc)
               | Some cursor ->
                   if List.mem cursor seen_cursors then Ok (List.rev acc)
                   else go listed (cursor :: seen_cursors) acc rest)
  in
  go 0 [] [] pages

type picker_thread = {
  id : string;
  nickname : string option;
  role : string option;
  status : string; (* active | not_loaded | other *)
  can_accept_direct_input : bool option;
  live : bool;
  claim_ok : bool;
  sidebar_agent : bool;
}

type picker_entry = {
  entry_id : string;
  entry_nickname : string option;
  entry_role : string option;
  is_closed : bool;
  running : bool;
  parent_owned : bool;
  visibility : string;
}

(* apply_agent_picker_thread_refresh per-thread decision. *)
let apply_picker_thread ~visibility_changed previous thread =
  if not thread.claim_ok then (previous, [])
  else
    let visibility_effects =
      if List.mem thread.id visibility_changed then []
      else [ "visibility:visible:" ^ thread.id ]
    in
    let is_running = thread.status = "active" in
    let update_liveness = previous = None || not is_running in
    let is_closed = (not thread.live) && thread.status = "not_loaded" in
    match previous with
    | Some closed when (not is_closed) && closed.is_closed ->
        if closed.entry_nickname = None && thread.nickname <> None then
          let role =
            match closed.entry_role with
            | Some _ as r -> r | None -> thread.role
          in
          ( Some { closed with entry_nickname = thread.nickname;
                               entry_role = role },
            visibility_effects @ [ "upsert_closed:" ^ thread.id ] )
        else (previous, visibility_effects)
    | _ ->
        let nickname =
          match thread.nickname with
          | Some _ as n -> n
          | None -> Option.bind previous (fun p -> p.entry_nickname)
        in
        let role =
          match thread.role with
          | Some _ as r -> r
          | None -> Option.bind previous (fun p -> p.entry_role)
        in
        let entry =
          { entry_id = thread.id; entry_nickname = nickname;
            entry_role = role; is_closed;
            running =
              (if (not thread.live) && update_liveness then is_running
               else match previous with Some p -> p.running | None -> false);
            parent_owned = thread.can_accept_direct_input = Some false;
            visibility = "visible" }
        in
        ( Some entry,
          visibility_effects
          @ [ "upsert:" ^ thread.id ]
          @ (if thread.sidebar_agent && not thread.live then
               [ "seed_sidebar_agent:" ^ thread.id ] else []) )

let apply_agent_picker_thread_refresh ~root ~current_root ~result_threads
    ~archived ~visibility_changed ~previous_of =
  if current_root <> Some root then ([], None)
  else
    let entries, effects =
      List.fold_left
        (fun (entries, effects) thread ->
          let entry, thread_effects =
            apply_picker_thread ~visibility_changed
              (previous_of thread.id) thread
          in
          ( (match entry with Some e -> e :: entries | None -> entries),
            effects @ thread_effects ))
        ([], []) result_threads
    in
    let archived_effects =
      List.concat_map
        (fun (id, nickname) ->
          (if nickname <> None then [ "set_collab_metadata:" ^ id ] else [])
          @ (if List.mem id visibility_changed then []
             else [ "visibility:hidden:" ^ id ]))
        archived
    in
    ( List.rev entries,
      Some
        (effects @ archived_effects
         @ [ "prune_untracked_exclusions"; "refresh_collab_history";
             "refresh_agent_picker"; "request_redraw" ]) )

let update_agent_picker_thread_visibility ~has_channel thread_id visibility =
  (if visibility = "hidden" && has_channel then
     [ "mark_replay_only:" ^ thread_id ] else [])
  @ [ "set_picker_visibility:" ^ thread_id ^ ":" ^ visibility ]

let set_agent_picker_thread_visibility ~has_channel thread_id visibility =
  update_agent_picker_thread_visibility ~has_channel thread_id visibility
  @ [ "refresh_agent_picker" ]

let handle_agent_picker_visibility_notification ~visibility ~thread_id
    ~known ~root ~queue_refresh_ok =
  match (visibility, thread_id) with
  | None, _ | _, None -> []
  | Some visibility, Some thread_id ->
      let refresh_uncached = visibility = "visible" && not known in
      set_agent_picker_thread_visibility ~has_channel:true thread_id
        visibility
      @ (if refresh_uncached && root <> None && not queue_refresh_ok then
           [ "refresh_agent_picker_threads" ] else [])

let refresh_agent_picker ~pending_labels ~has_active_modal ~replace_ok =
  let effects =
    [ "sync_active_agent_label";
      "set_pending_thread_approvals:" ^ String.concat "," pending_labels ]
  in
  if not has_active_modal then (effects, false)
  else (effects @ [ "replace_selection_view:" ^ agent_picker_view_id ],
        replace_ok)

(* ---- app/thread_settings.rs ---- *)

type settings_params = {
  thread_id : string;
  cwd : string option;
  approval_policy : string option;
  approvals_reviewer : string option;
  sandbox_policy : string option;
  permissions : string option;
  model : string option;
  service_tier : string option;
  effort : string option;
  summary : string option;
  collaboration_mode : string option;
}

let settings_params_default thread_id =
  { thread_id; cwd = None; approval_policy = None;
    approvals_reviewer = None; sandbox_policy = None; permissions = None;
    model = None; service_tier = None; effort = None; summary = None;
    collaboration_mode = None }

let thread_settings_update_has_changes params =
  params.cwd <> None || params.approval_policy <> None
  || params.approvals_reviewer <> None || params.sandbox_policy <> None
  || params.permissions <> None || params.model <> None
  || params.service_tier <> None || params.effort <> None
  || params.summary <> None || params.collaboration_mode <> None

let built_in_permission_profile_workspace = "workspace"
let model_specialty_cyber = "cyber"

let active_thread_model_setting_update_params ~active_thread ~model
    ~is_cyber_model ~collaboration_mode ~workspace_allowed ~cyber_reviewer =
  match active_thread with
  | None -> None
  | Some thread_id ->
      let params =
        { (settings_params_default thread_id) with
          model = Some model; collaboration_mode = Some collaboration_mode }
      in
      if is_cyber_model && workspace_allowed then
        match cyber_reviewer with
        | Some reviewer ->
            Some
              { params with
                permissions =
                  Some built_in_permission_profile_workspace;
                approval_policy = Some "on-request";
                approvals_reviewer = Some reviewer }
        | None -> Some params
      else Some params

let active_thread_reasoning_setting_update_params ~active_thread ~effort
    ~collaboration_mode =
  Option.map
    (fun thread_id ->
      { (settings_params_default thread_id) with
        effort; collaboration_mode = Some collaboration_mode })
    active_thread

(* send_model_settings_update outcome handling. *)
let send_model_settings_update params ~config_reviewer ~config_policy
    ~settings_updated ~active_thread =
  let defaulted_to_auto_review =
    params.approvals_reviewer = Some "auto-review"
    && (config_reviewer <> "auto-review" || config_policy <> "on-request")
  in
  let pending_profile =
    Option.map
      (fun profile_id ->
        (profile_id, params.approval_policy, params.approvals_reviewer))
      params.permissions
  in
  let effects =
    (match (settings_updated, active_thread, pending_profile) with
     | true, Some thread_id, Some (profile_id, _, _) ->
         [ "pending_server_profile:" ^ thread_id ^ ":" ^ profile_id ]
     | _ -> [])
    @ (if defaulted_to_auto_review && settings_updated then
         [ "cyber_model_auto_review_notice" ] else [])
  in
  (effects, settings_updated)

let sync_active_thread_model_setting ~active_thread ~model ~effort
    ~is_cyber_model ~collaboration_mode ~workspace_allowed ~cyber_reviewer =
  match
    active_thread_model_setting_update_params ~active_thread ~model
      ~is_cyber_model ~collaboration_mode ~workspace_allowed ~cyber_reviewer
  with
  | None -> []
  | Some params -> [ { params with effort } ]

let sync_active_thread_reasoning_setting ~active_thread ~effort
    ~collaboration_mode =
  match
    active_thread_reasoning_setting_update_params ~active_thread ~effort
      ~collaboration_mode
  with
  | None -> []
  | Some params -> [ params ]

let sync_active_thread_plan_mode_reasoning_setting ~active_thread
    ~collaboration_mode =
  match active_thread with
  | None -> []
  | Some thread_id ->
      [ { (settings_params_default thread_id) with
          collaboration_mode = Some collaboration_mode } ]

type override_turn_context = {
  oc_cwd : string option;
  oc_approval_policy : string option;
  oc_approvals_reviewer : string option;
  oc_active_profile_id : string option;
  oc_model : string option;
  oc_effort : string option;
  oc_summary : string option;
  oc_service_tier : string option;
  oc_collaboration_mode : string option;
}

let sync_override_turn_context_settings ~thread_id op =
  match op with
  | None -> []
  | Some op ->
      [ { thread_id; cwd = op.oc_cwd;
          approval_policy = op.oc_approval_policy;
          approvals_reviewer = op.oc_approvals_reviewer;
          sandbox_policy = None; permissions = op.oc_active_profile_id;
          model = op.oc_model; service_tier = op.oc_service_tier;
          effort = op.oc_effort; summary = op.oc_summary;
          collaboration_mode = op.oc_collaboration_mode } ]

type thread_settings = {
  settings_model : string;
  settings_effort : string option;
  model_provider : string;
  settings_service_tier : string option;
  settings_approval_policy : string;
  settings_approvals_reviewer : string;
  active_permission_profile : string option;
  collaboration_mode_kind : string;
  environments_present : bool;
  single_non_local_environment : bool;
}

type session_state = {
  session_model : string;
  session_reasoning_effort : string option;
  session_model_provider : string;
  session_service_tier : string option;
  session_approval_policy : string;
  session_approvals_reviewer : string;
  session_permission_profile : string;
  session_active_profile : string option;
  session_cwd : string;
  runtime_workspace_roots : string list;
  session_collaboration_mode : (string * string * string option) option;
  thread_settings_confirmed : bool;
}

(* apply_thread_settings_to_session *)
let apply_thread_settings_to_session session settings ~cwd
    ~permission_profile ~confirmed_roots =
  match permission_profile with
  | Error _ -> (session, [ "warn: invalid sandbox policy in thread settings" ])
  | Ok profile ->
      let session =
        if settings.collaboration_mode_kind = "default" then
          { session with session_model = settings.settings_model;
                         session_reasoning_effort = settings.settings_effort }
        else session
      in
      let roots =
        if settings.environments_present
           && not settings.single_non_local_environment
        then confirmed_roots
        else session.runtime_workspace_roots
      in
      ( { session with
          session_model_provider = settings.model_provider;
          session_service_tier = settings.settings_service_tier;
          session_approval_policy = settings.settings_approval_policy;
          session_approvals_reviewer = settings.settings_approvals_reviewer;
          session_permission_profile = profile;
          session_active_profile = settings.active_permission_profile;
          session_cwd = cwd; runtime_workspace_roots = roots;
          session_collaboration_mode =
            Some
              (settings.collaboration_mode_kind, settings.settings_model,
               settings.settings_effort);
          thread_settings_confirmed = true },
        [] )

let apply_thread_settings_to_cached_session ~cwd_ok ~has_blank ~has_channel =
  if not cwd_ok then []
  else
    (if has_blank then [ "apply_to_blank_session" ] else [])
    @ (if has_channel then [ "apply_to_channel_session" ] else [])

let update_retained_blank_settings ~is_blank ~has_channel ~thread_id =
  if (not is_blank) || has_channel then []
  else
    [ "apply_to_cached_session:" ^ thread_id;
      "pending_thread_settings:" ^ thread_id ]
