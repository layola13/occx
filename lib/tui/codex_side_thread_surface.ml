(* Side conversation lifecycle + saved side-chat history surface.
   Upstream: app/side.rs (31 residual declarations) and
   app_server_session/side_chat_history.rs (12) non-test bodies at
   52baeae.  Host app/widget/server effects are explicit state
   records plus ordered effect lists; guard order, wording and
   state transitions follow upstream.  ococ overlap: mini/mini_live
   thread-view and tui_dialog chooser shapes registered only;
   side policy, labels and history discovery are codex surface. *)

type thread_id = string
type storage = Attached | Temporary

let side_rename_block_message = "Side conversations cannot be renamed."
let side_main_thread_unavailable_message =
  "'/side' is unavailable until the main thread is ready."
let side_no_started_conversation_message =
  "'/side' is unavailable until the current conversation has started. "
  ^ "Send a message first, then try /side again."
let side_already_open_message =
  "A side conversation is already open. Press ctrl + c to return before starting another."

type parent_status =
  | Needs_input | Needs_approval | Failed | Interrupted | Closed | Finished

let parent_status_label status parent_is_main =
  match (status, parent_is_main) with
  | Needs_input, true -> "main needs input"
  | Needs_input, false -> "parent needs input"
  | Needs_approval, true -> "main needs approval"
  | Needs_approval, false -> "parent needs approval"
  | Failed, true -> "main failed"
  | Failed, false -> "parent failed"
  | Interrupted, true -> "main interrupted"
  | Interrupted, false -> "parent interrupted"
  | Closed, true -> "main closed"
  | Closed, false -> "parent closed"
  | Finished, true -> "main finished"
  | Finished, false -> "parent finished"

let parent_status_is_actionable = function
  | Needs_input | Needs_approval -> true
  | Failed | Interrupted | Closed | Finished -> false

type server_request_kind =
  | Tool_request_user_input | Command_execution_request_approval
  | File_change_request_approval | Mcp_server_elicitation_request
  | Permissions_request_approval | Apply_patch_approval
  | Exec_command_approval | Dynamic_tool_call | Attestation_generate
  | Chatgpt_auth_tokens_refresh

let parent_status_for_request = function
  | Tool_request_user_input -> Some Needs_input
  | Command_execution_request_approval | File_change_request_approval
  | Mcp_server_elicitation_request | Permissions_request_approval
  | Apply_patch_approval | Exec_command_approval -> Some Needs_approval
  | Dynamic_tool_call | Attestation_generate | Chatgpt_auth_tokens_refresh ->
      None

(* SideParentStatusChange *)
type side_parent_status_change =
  | Change_set of parent_status | Change_clear | Change_clear_actionable

type turn_status = Turn_completed | Turn_interrupted | Turn_failed | Turn_in_progress
type server_notification =
  | Notif_turn_started | Notif_turn_completed of turn_status
  | Notif_thread_closed | Notif_item_started | Notif_server_request_resolved
  | Notif_other

let side_parent_status_change_for_notification = function
  | Notif_turn_started -> Some Change_clear
  | Notif_turn_completed Turn_completed -> Some (Change_set Finished)
  | Notif_turn_completed Turn_interrupted -> Some (Change_set Interrupted)
  | Notif_turn_completed Turn_failed -> Some (Change_set Failed)
  | Notif_turn_completed Turn_in_progress -> None
  | Notif_thread_closed -> Some (Change_set Closed)
  | Notif_item_started | Notif_server_request_resolved ->
      Some Change_clear_actionable
  | Notif_other -> None

type side_thread_state = {
  parent_thread_id : thread_id;
  parent_status : parent_status option;
  opening_message : string option;
  close_request : string option;
  storage : storage;
}

let side_thread_state_new parent_thread_id =
  { parent_thread_id; parent_status = None; opening_message = None;
    close_request = None; storage = Temporary }

type effect =
  | Sync_dot_footer
  | Clear_side_ui
  | Set_context_label of string option
  | Set_side_active of bool
  | Set_rename_block of string option
  | Set_notice_mode_suppress of bool
  | Schedule_frame
  | Hide_sidebar
  | Focus_parent_composer of thread_id
  | Select_thread of thread_id
  | Add_error of string
  | Add_overview_error of string
  | Warn_log of string
  | Interrupt_thread of thread_id * string option
  | Startup_interrupt of thread_id
  | Unsubscribe_thread of thread_id
  | Abandon_side_thread of thread_id
  | Discard_local_state of thread_id
  | Cancel_thread_verification of thread_id
  | Spawn_background_cleanup of thread_id
  | Register_closing_chat of thread_id * thread_id
  | Restore_user_message of string
  | Submit_user_message of string
  | Surface_pending_requests
  | Confirm_archive of thread_id
  | Set_view_transition_guard
  | Leave_dot
  | Send_select_agent_thread of thread_id
  | Defer_parent_input
  | Upsert_agent_picker of thread_id
  | Sync_agent_picker of thread_id
  | Chat_ready of thread_id
  | Save_active_thread_state
  | Detach_thread_views
  | Park_view of thread_id
  | Install_snapshot of thread_id
  | Insert_side_thread of thread_id * side_thread_state
  | Record_selected_profile of thread_id * string

type app_state = {
  displayed : thread_id option;
  active : thread_id option;
  root : thread_id option;
  side_threads : (thread_id * side_thread_state) list;
  zoomed_thread : thread_id option;
  dot_room : bool;
  docked : (thread_id * thread_id) option;
  offline : bool;
  scrollback_enabled : bool;
  retention_enabled : bool;
  workspace_enabled : bool;
  dots_enabled : bool;
  dot_memberships : thread_id list;
  toggle_hint : string option;
  parent_label : thread_id -> string;
  sidebar_tabs : (thread_id list) option;
  sidebar_selected_chat : thread_id option;
  sidebar_visible_chat : thread_id option;
  sidebar_visible_document : bool;
  panel_focus_sidebar : bool;
  overlay_present : bool;
  no_modal_or_popup : bool;
  composer_empty : bool;
  workspace_center_owns_input : bool;
  sidebar_chooser_available : bool;
  completion_can_yield_focus : bool;
  transcript_owns_key : bool;
  task_root_present : bool;
  pending_thread_switch_resets : int;
  has_view_for_thread : thread_id -> bool;
  active_turn : thread_id -> string option;
  attachment_replay_only : thread_id -> bool;
}

let assoc_opt k l = List.assoc_opt k l
let side_state_of st id = assoc_opt id st.side_threads

let active_side_parent_thread_id st =
  match st.displayed with
  | None -> None
  | Some id ->
      Option.map (fun s -> s.parent_thread_id) (side_state_of st id)

let side_thread_for_parent st parent =
  match st.sidebar_selected_chat with
  | Some _ as selected -> selected
  | None ->
      List.find_map
        (fun (id, s) -> if s.parent_thread_id = parent then Some id else None)
        st.side_threads

let side_pair_key st thread_id =
  match st.docked with
  | Some (owner, agent) when thread_id = owner || thread_id = agent ->
      Some agent
  | _ ->
      if List.mem_assoc thread_id st.side_threads then Some thread_id
      else side_thread_for_parent st thread_id

let switchable_side_child st =
  if st.offline then None
  else Option.bind st.displayed (side_pair_key st)

let open_pane_focus st =
  match st.displayed with
  | None -> None
  | Some focused ->
      if st.panel_focus_sidebar && st.sidebar_visible_document then
        Some focused
      else
        match side_pair_key st focused with
        | None -> None
        | Some child ->
            if st.docked <> None || st.sidebar_visible_chat = Some child then
              Some focused
            else None

let conversation_focus_available st =
  st.retention_enabled && not st.overlay_present
  && (st.no_modal_or_popup || st.workspace_center_owns_input
      || (st.panel_focus_sidebar && st.sidebar_chooser_available
          && st.completion_can_yield_focus))

let conversation_navigation_hints st action =
  let switch =
    if st.scrollback_enabled && active_side_parent_thread_id st <> None then
      "cycle"
    else "switch"
  in
  let close = "ctrl + c" in
  match st.toggle_hint with
  | Some binding ->
      Printf.sprintf "%s to %s \xc2\xb7 %s to %s" binding switch close action
  | None -> Printf.sprintf "%s to %s" close action

let side_conversation_target st active =
  if st.scrollback_enabled && not st.offline then
    match st.sidebar_tabs with
    | Some tabs ->
        (match side_state_of st active with
         | Some side ->
             let rec index i = function
               | [] -> None
               | x :: _ when x = active -> Some i
               | _ :: t -> index (i + 1) t
             in
             (match index 0 tabs with
              | Some i ->
                  (match List.nth_opt tabs (i + 1) with
                   | Some _ as next -> next
                   | None -> Some side.parent_thread_id)
              | None -> Some side.parent_thread_id)
         | None -> List.nth_opt tabs 1)
    | None ->
        (match st.docked with
         | Some (owner, agent) -> Some (if active = agent then owner else agent)
         | None ->
             (match side_state_of st active with
              | Some s -> Some s.parent_thread_id
              | None -> side_thread_for_parent st active))
  else
    match st.docked with
    | Some (owner, agent) -> Some (if active = agent then owner else agent)
    | None ->
        (match side_state_of st active with
         | Some s -> Some s.parent_thread_id
         | None -> side_thread_for_parent st active)

let sync_side_thread_ui st =
  let st =
    if st.zoomed_thread <> None && st.zoomed_thread <> open_pane_focus st then
      { st with zoomed_thread = None }
    else st
  in
  if st.dot_room then (st, [ Sync_dot_footer ])
  else
    match st.displayed with
    | None -> (st, [ Clear_side_ui ])
    | Some active ->
        (match side_state_of st active with
         | None ->
             let destination =
               match side_conversation_target st active with
               | Some _ when st.docked = None -> Some "side"
               | _ ->
                   if st.dots_enabled
                      && List.mem active st.dot_memberships
                      && side_conversation_target st active = None
                   then Some "Dot" else None
             in
             let label_effects =
               match (destination, st.toggle_hint) with
               | Some dest, Some binding ->
                   [ Set_context_label
                       (Some (Printf.sprintf "%s for %s" binding dest)) ]
               | _ -> []
             in
             (st, Clear_side_ui :: label_effects)
         | Some side ->
             let parent = side.parent_thread_id in
             let parent_is_main = st.root = Some parent in
             let saved_inline =
               st.scrollback_enabled && side.storage = Attached
             in
             let suffix = if saved_inline then "" else " thread" in
             let side_name =
               if st.scrollback_enabled then
                 match st.sidebar_tabs with
                 | Some tabs ->
                     let rec index i = function
                       | [] -> None
                       | x :: _ when x = active -> Some i
                       | _ :: t -> index (i + 1) t
                     in
                     (match index 0 tabs with
                      | Some i ->
                          Printf.sprintf "Side %d/%d" i (List.length tabs)
                      | None -> "Side")
                 | None -> "Side"
               else "Side"
             in
             let from_part =
               if parent_is_main then Printf.sprintf "from main%s" suffix
               else
                 Printf.sprintf "from parent%s (%s)" suffix
                   (st.parent_label parent)
             in
             let status_part =
               match side.parent_status with
               | Some s -> [ parent_status_label s parent_is_main ]
               | None -> []
             in
             let action =
               if side.storage = Attached && st.workspace_enabled then
                 "archive"
               else if saved_inline then "stop & leave"
               else "close"
             in
             let label =
               Printf.sprintf "%s %s" side_name
                 (String.concat " \xc2\xb7 "
                    (from_part :: status_part
                     @ [ conversation_navigation_hints st action ]))
             in
             ( st,
               [ Set_rename_block
                   (match side.storage with
                    | Attached -> None
                    | Temporary -> Some side_rename_block_message);
                 Set_side_active true; Set_notice_mode_suppress true;
                 Set_context_label (Some label) ] ))

let map_side_threads st parent f =
  let changed = ref false in
  let side_threads =
    List.map
      (fun (id, s) ->
        if s.parent_thread_id = parent then
          let s' = f s in
          if s' <> s then changed := true;
          (id, s')
        else (id, s))
      st.side_threads
  in
  ({ st with side_threads }, !changed)

let set_side_parent_status st parent status =
  let st, changed =
    map_side_threads st parent (fun s -> { s with parent_status = status })
  in
  if changed then
    let st, effects = sync_side_thread_ui st in
    (st, effects)
  else (st, [])

let clear_side_parent_action_status st parent =
  let st, changed =
    map_side_threads st parent (fun s ->
        match s.parent_status with
        | Some status when parent_status_is_actionable status ->
            { s with parent_status = None }
        | _ -> s)
  in
  if changed then sync_side_thread_ui st else (st, [])

let apply_side_parent_status_change st parent = function
  | Change_set status -> set_side_parent_status st parent (Some status)
  | Change_clear -> set_side_parent_status st parent None
  | Change_clear_actionable -> clear_side_parent_action_status st parent

let side_thread_to_discard_after_switch st target =
  match st.displayed with
  | None -> None
  | Some active ->
      (match side_state_of st active with
       | Some s when target = s.parent_thread_id -> Some active
       | _ -> None)

(* maybe_return_from_side: key is the pressed char (ctrl implied by caller);
   host select/discard outcome is supplied as [select_ok]. *)
let maybe_return_from_side st ~key_char ~leave_dot_error ~select_ok =
  if st.overlay_present || not st.no_modal_or_popup || not st.composer_empty
  then (st, [], false)
  else if st.dot_room then
    let effects =
      Leave_dot
      :: (match leave_dot_error with
          | Some err -> [ Add_error ("Could not leave your Dot: " ^ err) ]
          | None -> [])
    in
    (st, effects, true)
  else
    match st.displayed with
    | None -> (st, [], false)
    | Some target ->
        (match side_state_of st target with
         | None -> (st, [], false)
         | Some side ->
             if (key_char = 'c' || key_char = 'C') && st.retention_enabled
                && st.sidebar_chooser_available
                && not st.transcript_owns_key && side.storage = Attached
             then (st, [ Confirm_archive target; Set_view_transition_guard ], true)
             else if not select_ok then
               (st, [ Select_thread side.parent_thread_id ], false)
             else
               ( st,
                 [ Select_thread side.parent_thread_id ],
                 active_side_parent_thread_id st = None ))

let hide_focused_side_pane st ~select_ok =
  match st.displayed with
  | None -> (st, [], Ok ())
  | Some child ->
      let parent =
        match side_state_of st child with
        | Some s -> Some s.parent_thread_id
        | None ->
            (match st.docked with
             | Some (parent, agent) when agent = child -> Some parent
             | _ -> None)
      in
      (match parent with
       | None -> (st, [], Ok ())
       | Some parent ->
           if not select_ok then
             (st, [ Select_thread parent ], Error "select failed")
           else
             let st = { st with displayed = Some parent } in
             ( st,
               [ Select_thread parent; Hide_sidebar; Schedule_frame;
                 Focus_parent_composer parent ],
               Ok () ))

type close_error = { method_ : string; code : int; message : string }

(* interrupt_for_close decision core: [first] is the initial interrupt
   result, [race_turn] the replacement turn from an interrupt race,
   [retry] the retried result. *)
let interrupt_for_close st thread ~first ~race_turn ~retry =
  let turn = st.active_turn thread in
  let initial_effect =
    match turn with
    | Some t -> Interrupt_thread (thread, Some t)
    | None -> Startup_interrupt thread
  in
  match first with
  | Ok () -> ([ initial_effect ], Ok ())
  | Error _ when race_turn <> None ->
      let current = Option.get race_turn in
      (match retry with
       | Ok () ->
           ([ initial_effect; Interrupt_thread (thread, Some current) ], Ok ())
       | Error e ->
           if e.method_ = "turn/interrupt" && e.code = -32600
              && (e.message = "no active turn to interrupt"
                  || (st.attachment_replay_only thread
                      && e.message = "thread not found: " ^ thread))
           then
             ([ initial_effect; Interrupt_thread (thread, Some current) ], Ok ())
           else
             ( [ initial_effect; Interrupt_thread (thread, Some current) ],
               Error e ))
  | Error e ->
      if e.method_ = "turn/interrupt" && e.code = -32600
         && (e.message = "no active turn to interrupt"
             || (st.attachment_replay_only thread
                 && e.message = "thread not found: " ^ thread))
      then ([ initial_effect ], Ok ())
      else ([ initial_effect ], Error e)

let discard_side_thread st thread ~interrupt_result ~unsubscribe_error =
  match interrupt_result with
  | Error message ->
      (st, [ Warn_log message; Add_overview_error message ], false)
  | Ok () ->
      (match unsubscribe_error with
       | Some err ->
           let message =
             Printf.sprintf
               "Failed to close side conversation %s; it is still open: %s"
               thread err
           in
           ( st,
             [ Unsubscribe_thread thread; Warn_log message;
               Add_overview_error message ],
             false )
       | None ->
           ( st,
             [ Unsubscribe_thread thread; Abandon_side_thread thread;
               Discard_local_state thread ],
             true ))

let discard_side_thread_in_background st thread =
  let saved_parent =
    match side_state_of st thread with
    | Some s when s.storage = Attached -> Some s.parent_thread_id
    | _ -> None
  in
  let effects =
    [ Abandon_side_thread thread; Cancel_thread_verification thread;
      Discard_local_state thread; Spawn_background_cleanup thread ]
    @ (match saved_parent with
       | Some parent -> [ Register_closing_chat (parent, thread) ]
       | None -> [])
  in
  (st, effects)

let discard_closed_side_thread st thread =
  (st, [ Discard_local_state thread ])

let keep_side_thread_visible_after_cleanup_failure st thread ~select_error =
  if st.active <> Some thread then
    match select_error with
    | Some err ->
        [ Select_thread thread;
          Warn_log
            (Printf.sprintf
               "failed to restore side conversation after cleanup failure for %s: %s"
               thread err) ]
    | None -> [ Select_thread thread ]
  else []

let discard_side_thread_or_keep_visible st thread ~discard_ok ~select_error =
  if discard_ok then (st, [], true)
  else
    ( st,
      keep_side_thread_visible_after_cleanup_failure st thread ~select_error,
      false )

type fork_config = {
  model : string option;
  reasoning_effort : string option;
  service_tier : string option;
  daybreak_enabled : bool;
}

let side_fork_config config ~parent_model ~reasoning_effort ~service_tier =
  { model =
      (if Codex_markdown_table_render.trim_whitespace parent_model = "" then config.model
       else Some parent_model);
    reasoning_effort; service_tier; daybreak_enabled = false }

let side_start_block_message st =
  if not st.task_root_present then Some side_main_thread_unavailable_message
  else if active_side_parent_thread_id st <> None then
    Some side_already_open_message
  else None

let contains_sub s sub =
  let ls = String.length s and lb = String.length sub in
  let rec go i =
    i + lb <= ls && (String.sub s i lb = sub || go (i + 1))
  in
  lb = 0 || go 0

let side_start_error_message chain =
  if List.exists
       (fun message ->
         contains_sub message "no rollout found for thread id"
         || contains_sub message
              "includeTurns is unavailable before first user message")
       chain
  then side_no_started_conversation_message
  else
    "Failed to start side conversation: "
    ^ (match chain with [] -> "" | m :: _ -> m)

let restore_side_user_message = function
  | Some message -> [ Restore_user_message message ]
  | None -> []

type session_snapshot = {
  forked_from_id : thread_id option;
  turns : string list;
}

let install_side_thread_snapshot _session _forked_turns =
  ({ forked_from_id = None; turns = [] }, [ Install_snapshot "" ])

let select_agent_thread_and_discard_side st target ~select_ok =
  let to_discard = side_thread_to_discard_after_switch st target in
  if st.pending_thread_switch_resets <> 0 && st.root = st.active
     && to_discard = None && st.has_view_for_thread target
  then (st, [ Send_select_agent_thread target; Defer_parent_input ], Ok ())
  else if not select_ok then (st, [ Select_thread target ], Error "select failed")
  else
    let st = { st with active = Some target; displayed = Some target } in
    let effects =
      [ Select_thread target ]
      @ (match to_discard with
         | Some side when st.active = Some target ->
             [ Discard_local_state side; Surface_pending_requests ]
         | _ -> [])
    in
    (st, effects, Ok ())

type fork_result = {
  child : thread_id;
  boundary_error : string option;
  conflict : bool;
  storage : storage;
  inherited_profile : string option;
  user_message : string option;
}

(* apply_side_creation decision core; host select outcome supplied. *)
let apply_side_creation st parent ~enter ~result ~discard_ok ~select_ok
    ~pending_present =
  match result with
  | Error err ->
      ( st,
        restore_side_user_message None @ [ Add_error err ],
        `Failed )
  | Ok fork ->
      (match fork.boundary_error with
       | Some err ->
           let message =
             Printf.sprintf "Failed to prepare side conversation %s: %s"
               fork.child err
           in
           let discarded = fork.conflict || discard_ok in
           if pending_present then
             (st, [ Add_error message ], `Pending_failed (message, discarded))
           else
             let insert_effects =
               if discarded then []
               else
                 [ Insert_side_thread
                     (fork.child, side_thread_state_new parent) ]
             in
             ( st,
               insert_effects
               @ restore_side_user_message fork.user_message
               @ [ Add_error message ],
               `Failed )
       | None ->
           let already_selected = st.active = Some fork.child in
           let enter = enter || already_selected in
           let profile_effects =
             match fork.inherited_profile with
             | Some profile -> [ Record_selected_profile (fork.child, profile) ]
             | None -> []
           in
           let park_effects =
             if not enter && not (st.has_view_for_thread fork.child) then
               [ Park_view fork.child ]
             else []
           in
           let parent_status =
             Option.bind (side_thread_for_parent st parent) (fun id ->
                 Option.bind (side_state_of st id) (fun s -> s.parent_status))
           in
           let child_state =
             { (side_thread_state_new parent) with
               storage = fork.storage; parent_status;
               opening_message = (if enter then None else fork.user_message) }
           in
           let base_effects =
             profile_effects @ park_effects
             @ [ Install_snapshot fork.child;
                 Insert_side_thread (fork.child, child_state);
                 Upsert_agent_picker fork.child; Sync_agent_picker fork.child;
                 Chat_ready fork.child ]
           in
           if not enter then
             let _, sync_effects = sync_side_thread_ui st in
             (st, base_effects @ sync_effects, `Parked)
           else
             let replay_effects =
               if already_selected then
                 [ Save_active_thread_state; Detach_thread_views ]
               else []
             in
             if not select_ok then
               ( st,
                 base_effects @ replay_effects
                 @ restore_side_user_message fork.user_message
                 @ [ Add_error
                       (Printf.sprintf
                          "Failed to switch into side conversation %s."
                          fork.child) ],
                 `Failed )
             else
               let submit_effects =
                 match fork.user_message with
                 | Some m -> [ Submit_user_message m ]
                 | None -> []
               in
               ( st,
                 base_effects @ replay_effects
                 @ [ Select_thread fork.child ] @ submit_effects,
                 `Entered ))

(* ---- app_server_session/side_chat_history.rs ---- *)

type rollout_record =
  | Session_meta of bool (* attached_thread *)
  | Message of string * string list (* role, single-text contents *)
  | Turn_started_record
  | Other_record

(* side_context_checkpoint: [records] are (timestamp, record) in file
   order; [matches_policy] is SideConversationPolicy::matches_text and
   [boundary_title] SIDE_BOUNDARY_TITLE from the host. *)
let side_context_checkpoint ~path_present ~matches_policy ~boundary_title
    records =
  if not path_present then Ok None
  else
    let rec go has_policy = function
      | [] -> Ok None
      | (_, Session_meta attached) :: _ when not attached -> Ok None
      | (timestamp, Message (role, [ text ])) :: rest ->
          if role = "developer" then
            go (has_policy || matches_policy text) rest
          else if role = "user" && has_policy
                  && (match String.split_on_char '\n' text with
                      | first :: _ -> first = boundary_title
                      | [] -> false)
          then Ok (Some timestamp)
          else go has_policy rest
      | (_, Turn_started_record) :: _ -> Ok None
      | _ :: rest -> go has_policy rest
    in
    go false records

(* RFC3339 timestamps compare lexicographically when same offset form;
   host parse failure yields false, as upstream [ok().zip]. *)
let name_written_before_boundary ~parse_ok written checkpoint =
  parse_ok written && parse_ok checkpoint && written <= checkpoint

let take_inherited_side_chat_name ~name ~checkpoint ~entry =
  match (name, checkpoint, entry) with
  | Some name, Some checkpoint, Some (entry_name, updated_at)
    when entry_name = name
         && name_written_before_boundary ~parse_ok:(fun _ -> true) updated_at
              checkpoint ->
      Some name
  | _ -> None

type user_input =
  | Input_text of string
  | Input_image | Input_local_image | Input_audio | Input_local_audio
  | Input_other

let first_line_trimmed text =
  match String.split_on_char '\n' text with
  | [] -> None
  | first :: _ ->
      Some
        (Codex_markdown_table_render.trim_whitespace first)

let side_chat_prompt_preview ~is_realtime_delegation ~decode_mentions inputs =
  if is_realtime_delegation then None
  else
    let rec text_preview = function
      | [] -> None
      | Input_text text :: rest ->
          (match first_line_trimmed text with
           | None -> text_preview rest
           | Some line ->
               if contains_sub line "plugin://" then
                 match first_line_trimmed (decode_mentions text) with
                 | Some decoded -> Some decoded
                 | None -> text_preview rest
               else Some line)
      | _ :: rest -> text_preview rest
    in
    match text_preview inputs with
    | Some _ as found -> found
    | None ->
        List.find_map
          (function
            | Input_image | Input_local_image -> Some "[Image]"
            | Input_audio | Input_local_audio -> Some "[Audio]"
            | Input_text _ | Input_other -> None)
          inputs

let is_attached_thread_store_unsupported ~code ~message =
  code = -32601 && message = "attached threads is not supported yet"

type saved_chat_thread = {
  id : string;
  name : string option;
  ephemeral : bool;
  thread_source : string option;
  turns_empty : bool;
  path_present : bool;
}

let side_chat_source = "side_chat"

let restore_saved_chat_title ~remote_workspace ~inherited thread =
  if remote_workspace || thread.ephemeral
     || thread.thread_source <> Some side_chat_source
  then []
  else if thread.name = None && thread.turns_empty then
    [ (thread.id, inherited) ]
  else []

let can_list_saved_side_chats ~remote_workspace ~history_paginated
    ~parent_mode =
  (not remote_workspace) && history_paginated
  && (match parent_mode with None -> true | Some mode -> mode = "paginated")

type thread_list_query = {
  attached_to_thread_id : string option;
  include_attached_threads : bool;
  current_account_only : bool;
  archived : bool option;
  model_providers_empty : bool;
  sort_ascending : bool;
  use_state_db_only : bool;
  limit : int option;
  parent_thread_id : string option;
}

let attached_side_chat_query ~remote_workspace ~in_process ~probe_result parent
    =
  if remote_workspace then Ok None
  else
    let query =
      { attached_to_thread_id = Some parent; include_attached_threads = false;
        current_account_only = true; archived = Some false;
        model_providers_empty = true; sort_ascending = true;
        use_state_db_only = true; limit = None; parent_thread_id = None }
    in
    if in_process then Ok (Some query)
    else
      match probe_result with
      | Ok () -> Ok None
      | Error (code, message) ->
          if code = -32602
             && message
                = "attachedToThreadId cannot be combined with parentThreadId or ancestorThreadId"
          then Ok (Some query)
          else if code = 0 then Error message
          else Ok None

type side_chat = { chat_id : string; chat_name : string option; preview : string }

let list_saved_side_chats ~query_present ~threads ~indexed_names ~checkpoint_of
    ~prompt_of =
  if not query_present then []
  else
    List.filter_map
      (fun thread ->
        match checkpoint_of thread with
        | None -> None
        | Some checkpoint ->
            let name =
              match thread.name with
              | Some name ->
                  let inherited =
                    match List.assoc_opt thread.id indexed_names with
                    | Some (entry_name, updated_at) ->
                        entry_name = name
                        && name_written_before_boundary
                             ~parse_ok:(fun _ -> true) updated_at checkpoint
                    | None -> false
                  in
                  if inherited then None else Some name
              | None -> None
            in
            let preview =
              if name = None then prompt_of thread.id else ""
            in
            Some { chat_id = thread.id; chat_name = name; preview })
      threads

let delete_thread_with_saved_side_chats ~can_list ~query_present ~active_ids
    ~archived_ids parent =
  let children =
    if can_list && query_present then
      List.sort_uniq String.compare (active_ids @ archived_ids)
    else []
  in
  (parent, children)

let list_attached_threads pages =
  let rec go seen cursors acc = function
    | [] -> Ok (List.rev acc)
    | (ids, next_cursor) :: rest ->
        let fresh =
          List.filter (fun id -> not (List.mem id seen)) ids
        in
        let seen = seen @ fresh in
        let acc = List.rev_append fresh acc in
        (match next_cursor with
         | None -> Ok (List.rev acc)
         | Some cursor ->
             if List.mem cursor cursors then
               Error "Repeated side chat list cursor"
             else go seen (cursor :: cursors) acc rest)
  in
  go [] [] [] pages

let latest_side_chat_prompts_concurrency = 4

let latest_side_chat_prompts ids prompt_of =
  List.map (fun id -> (id, prompt_of id)) ids

let side_chat_prompt_page_limit = 16

(* side_chat_prompt over already-fetched pages: each page is
   (prompt candidate, next cursor). *)
let side_chat_prompt pages =
  let rec go cursors = function
    | [] -> Ok ""
    | (Some prompt, _) :: _ -> Ok prompt
    | (None, None) :: _ -> Ok ""
    | (None, Some cursor) :: rest ->
        if List.mem cursor cursors then
          Error "Repeated side chat item cursor"
        else go (cursor :: cursors) rest
  in
  go [] pages
