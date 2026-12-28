(* Exit summary, thread attachment preparation, shared
   rename queue, turn tips and sidebar chooser input
   surface.  Upstream: app/exit_summary.rs (7 residual
   declarations), app/thread_attachment.rs (7),
   app/thread_rename.rs (7), app/turn_tips.rs (7) and
   app/sidebar_input_chooser.rs (7) non-test bodies at
   52baeae.  Host app effects are explicit plans; guard
   order and wording follow upstream.  ococ overlap: mini
   thread-view shapes registered only; exit/attachment/
   rename/tip/chooser policy is codex surface. *)

(* Upstream declarations transcribed: ResumableThread, DisconnectInfo, terminal_resume_candidate,
   finish_pending_archives, exit_info, print_exit_messages,
   format_exit_messages, SelectionMode, CloseState,
   SubscriptionUpdates, Incoming, uses_channel, prepare_saved,
   install_saved_chat, name_update, observe_rename,
   restore_thread_rename, rename_thread, remember_name,
   interrupt_thread_renames, settle_rename, WORKING_DELAY,
   COMPLETION_INTERVAL, COMPLETION_LIMIT, TurnTipState, Phase,
   is_final_answer, keep_working_tip_space, ChooserContext,
   ChooserInput, OpenTarget, handle_chooser_input,
   decode_chooser_input, execute_chooser_action, guard_chooser_key *)

(* ---- app/exit_summary.rs ---- *)

type resumable_thread = {
  rt_thread_id : string;
  rt_thread_name : string option;
}

(* DisconnectInfo command carries no credential values;
   stop_hint only when a turn may still be running. *)
type disconnect_info = {
  di_command : string list;
  di_stop_hint : string option;
}

(* terminal_resume_candidate: displayed local conversation
   only -- remote, offline, live-attach, parent-owned,
   mismatched/read-only, removed or archiving threads are
   excluded; the session must be writable with a rollout
   and a server-local (or absent) environment cwd. *)
let terminal_resume_candidate_gate ~has_parent ~remote ~offline
    ~should_attach_live ~parent_owned ~widget_matches_displayed
    ~read_only_view ~removed ~archiving ~session_matches
    ~read_only_history ~has_rollout ~cwd_server_local =
  has_parent && not remote && not offline
  && not should_attach_live && not parent_owned
  && widget_matches_displayed && not read_only_view && not removed
  && not archiving && session_matches && not read_only_history
  && has_rollout && cwd_server_local

(* finish_pending_archives warnings, sorted *)
let archive_warning ~thread_id = function
  | `Failed error ->
      Some
        (Printf.sprintf "Failed to archive thread %s: %s" thread_id
           error)
  | `Unconfirmed ->
      Some
        (Printf.sprintf "Archive of thread %s was not confirmed."
           thread_id)
  | `Done -> None

(* exit_info: after embedded shutdown a parent-owned
   sub-agent reopens only through its root; removed
   threads drop; disconnect info exists only for daemon/
   remote targets. *)
let exit_info_thread ~embedded ~displayed_parent_owned ~root_id
    ~displayed_id ~removed =
  let id =
    if embedded && displayed_parent_owned then
      match root_id with Some _ -> root_id | None -> displayed_id
    else displayed_id
  in
  match id with
  | Some id when List.mem id removed -> None
  | other -> other

let disconnect_command ~target ~address =
  match target with
  | "Embedded" | "Cloud" -> None
  | "LocalDaemon" -> Some [ "codex" ]
  | _ -> Some [ "codex"; "--remote"; address ]

(* Turn-may-be-running by exit reason: only a live view
   confirms idle on user request; fatal assumes running;
   interrupted confirms stopped. *)
let turn_may_be_running ~reason ~live_idle_confirmed =
  match reason with
  | "Fatal" -> true
  | "TurnInterrupted" -> false
  | _ -> not live_idle_confirmed

let stop_hint ~key_label =
  match key_label with
  | Some key -> "press " ^ key
  | None -> "use the configured stop shortcut"

(* print_exit_messages prints formatted lines after the
   terminal is restored *)
let print_exit_messages_plan = [ `Format; `Print_lines ]

(* format_exit_messages: archive warnings first; the
   disconnect branch returns early with reconnect/stop
   guidance and "so far" usage while work may run; the
   embedded branch offers resume by id or name. *)
let format_exit_messages ~archive_warnings ~disconnect
    ~thread_id ~reason ~usage ~resume_hint =
  let color command = command in
  match (disconnect, thread_id) with
  | Some disconnect, Some thread_id ->
      let message =
        match reason with
        | "Fatal" ->
            "Disconnected from this task. Work may still be running."
        | "TurnInterrupted" ->
            "Disconnected from this task. The current turn was stopped."
        | _ ->
            if disconnect.di_stop_hint = None then
              "Disconnected. No turn is running."
            else
              "Disconnected from this task. Any running work continues."
      in
      archive_warnings
      @ [ message; "To reconnect, run:";
          "  "
          ^ color
              (String.concat " "
                 (disconnect.di_command
                  @ [ "resume"; thread_id ])) ]
      @ (match disconnect.di_stop_hint with
         | Some hint ->
             [ Printf.sprintf
                 "Stop the current turn: run %s, select this task, and %s."
                 (color
                    (String.concat " "
                       (disconnect.di_command @ [ "agents" ])))
                 hint ]
         | None -> [])
      @ (match usage with
         | None -> []
         | Some usage ->
             [ if disconnect.di_stop_hint = None then usage
               else
                 let prefix = "Token usage:" in
                 if
                   String.length usage >= String.length prefix
                   && String.sub usage 0 (String.length prefix)
                      = prefix
                 then
                   "Token usage so far:"
                   ^ String.sub usage (String.length prefix)
                       (String.length usage - String.length prefix)
                 else usage ])
  | _ ->
      archive_warnings
      @ (match usage with Some usage -> [ usage ] | None -> [])
      @ (match resume_hint with
         | Some thread ->
             [ "To continue this session, run:";
               "  " ^ color ("codex resume " ^ thread.rt_thread_id) ]
             @ (match thread.rt_thread_name with
                | Some name when name <> "" ->
                    [ Printf.sprintf "Or run %s and select %s."
                        (color "codex resume --all") (color name) ]
                | _ -> [])
         | None ->
             (match thread_id with
              | Some id -> [ "Session ID: " ^ id ]
              | None -> []))

(* ---- app/thread_attachment.rs ---- *)

type selection_mode = Select_live | Select_closed
  | Select_replay_only

(* CloseState: a close identifies a thread, but multiple
   runtimes can have used that thread ID. *)
type close_state = Close_open | Close_reported | Close_checking
  | Close_closed

(* SubscriptionUpdates take precedence over the earlier
   snapshot when the subscription installs. *)
type subscription_updates = {
  su_has_settings : bool;
  su_name : string option option;
  su_turn_changed : bool;
  su_read_state_changed : bool;
  su_close : close_state;
}

(* Incoming owns the input buffer and unsubscribe request
   for one attachment attempt *)
type incoming = {
  inc_received : subscription_updates;
  inc_created_channel : bool;
  inc_store_id : string;
}

(* uses_channel is store identity *)
let uses_channel incoming ~channel_store_id =
  incoming.inc_store_id = channel_store_id

(* prepare_saved: NotLoaded preserves side-conversation
   settings; terminal read errors fail; everything else
   preserves the existing thread. *)
let prepare_saved_mode ~read_status ~terminal_error =
  if terminal_error then `Fail
  else if read_status = Some "NotLoaded" then
    `Preserve_side_conversation
  else `Preserve_existing_thread

(* prepare fallback: once subscribed, a second unanchored
   read could overlap live events; ephemeral or turn-less
   threads are not yet available for replay or attach. *)
let prepare_fallback_decision ~subscribed ~ephemeral ~turns_empty
    ~hydrate_error_fallbackable =
  if subscribed then `Propagate_resume_error
  else if ephemeral || turns_empty then `Not_yet_available
  else if hydrate_error_fallbackable then `Replay_only
  else `Replay_only

let agent_not_available_error thread_id =
  "Agent thread " ^ thread_id
  ^ " is not yet available for replay or live attach."

(* install_saved_chat installs the anchored snapshot before
   transferring input/transcript; closed replays mark the
   picker thread closed; selection mode follows liveness. *)
let install_saved_chat_plan ~close_closed ~replay_not_loaded
    ~agent_known ~live =
  let is_closed = close_closed || replay_not_loaded in
  [ `Install_metadata; `Ensure_side_thread; `Install_attachment ]
  @ (if not agent_known then [ `Upsert_and_sync_picker ]
     else if is_closed then [ `Mark_picker_closed ]
     else [])
  @ [ `Commit_selection
        (if live then Select_live else Select_replay_only) ]

(* ---- app/thread_rename.rs ---- *)

(* name_update notification *)
let name_update ~thread_id ~thread_name =
  ("ThreadNameUpdated", thread_id, thread_name)

(* observe_rename only for the owning backend with a live
   edit queue *)
let observe_rename_gate ~is_name_update ~id_parses ~owner_matches
    ~has_edits =
  is_name_update && id_parses && owner_matches && has_edits

(* restore_thread_rename reapplies UI-owned edits after
   replaying older server metadata, and surfaces a stored
   error once. *)
let restore_thread_rename_plan ~has_thread ~has_edits ~has_error =
  if not has_thread then []
  else
    (if has_edits then [ `Display_name ] else [])
    @ if has_error then [ `Show_stored_error ] else []

(* rename_thread: unobserved backends are ignored; title
   generation cancels; confirmed name seeds the shared
   queue; display updates optimistically. *)
let rename_thread_plan ~observed =
  if not observed then `Ignore
  else
    `Rename
      [ `Clear_error; `Cancel_title_generation; `Seed_queue;
        `Queue_write; `Display_name; `Track_side_title;
        `Repaint_overview ]

(* remember_name: pending writes change presentation only;
   replay keeps the latest confirmed name in live or
   parked stores. *)
let remember_name_plan ~has_live_store ~has_parked_store =
  [ `Observe_saved_opening ]
  @ if has_live_store || has_parked_store then
      [ `Update_session_name; `Push_notification ]
    else []

(* interrupt_thread_renames settles before fresh metadata:
   a retired connection cannot send receipts. *)
let interrupt_rename_failure title =
  ( title,
    "Connection lost before confirming the title \xe2\x80\x9c"
    ^ title ^ "\xe2\x80\x9d." )

(* settle_rename: display in the owning view, restore the
   overview draft only when selection/focus/input still
   allow, route errors by origin. *)
let settle_rename_plan ~origin ~failure ~can_restore_draft =
  [ `Display_name; `Track_overview; `Track_side_title;
    `Observe_cloud_row; `Repaint_overview ]
  @ (if failure && origin = "Overview" && can_restore_draft then
       [ `Restore_overview_draft ]
     else [])
  @ if failure then
      if origin = "Overview" then [ `Overview_error ]
      else [ `Store_error_and_restore ]
    else []

let rename_failure_message ~origin ~error =
  "Failed to rename "
  ^ (if origin = "Chat" then "thread" else "task")
  ^ ": " ^ error

(* ---- app/turn_tips.rs ---- *)

let working_delay_secs = 30
let completion_interval = 3
let completion_limit = 2

type turn_tip_state = {
  tts_thread_id : string;
  tts_turn_id : string;
  tts_phase : string;
  tts_has_final_answer : bool;
  tts_template : string option;
  tts_shown : bool;
  tts_working_tip_visible : bool;
}

type phase = Phase_working | Phase_waiting_for_history
  | Phase_complete | Phase_finished

(* is_final_answer: non-empty agent message with final or
   absent phase *)
let is_final_answer ~text ~phase =
  Codex_markdown_table_render.trim_whitespace text <> ""
  && (phase = None || phase = Some "FinalAnswer")

(* Completion tips: completed status, final answer, not
   already shown, under the limit, and at least every
   third start; the FIFO event anchors after queued
   history and replay never creates tips. *)
let completion_tip_decision ~status_completed ~has_final_answer
    ~shown ~completions_shown ~starts ~next_completion =
  status_completed && has_final_answer && not shown
  && completions_shown < completion_limit
  && starts >= max next_completion completion_interval

(* keep_working_tip_space keeps the answer in place when
   the shorter completion summary replaces Working+tip *)
let keep_working_tip_space ~working_tip_visible ~phase_finished
    ~tail_is_separator ~tail_turn_matches ~tail_lines =
  working_tip_visible && phase_finished && tail_is_separator
  && tail_turn_matches && tail_lines = 1

(* Working tips wait 30s; template choice avoids the
   previous tip when another renders on one line. *)
let working_tip_ready ~elapsed_secs =
  elapsed_secs >= working_delay_secs

let choose_tip_template ~previous ~renderable templates =
  let shuffled = templates in
  match
    List.find_opt
      (fun template ->
        Some template <> previous && renderable template)
      shuffled
  with
  | Some _ as found -> found
  | None -> List.find_opt renderable shuffled

(* ---- app/sidebar_input_chooser.rs ---- *)

type chooser_context = {
  cc_new_chat : string;
  cc_has_area : bool;
  cc_selection_visible : bool;
}

type chooser_input =
  | Chooser_consumed
  | Chooser_unhandled
  | Chooser_action of string

(* OpenTarget resolves after visibility/revision checks *)
type open_target =
  | Open_agent of string
  | Open_retry
  | Open_document of string
  | Open_chat of string
  | Open_new_chat

(* handle_chooser_input maps decode outcomes to handled *)
let handle_chooser_input_plan = function
  | Chooser_consumed -> `Handled
  | Chooser_unhandled -> `Unhandled
  | Chooser_action _ -> `Execute

(* decode_chooser_input: pointer actions win; wheel scroll
   in the panel consumes (delta 3); unfocused chooser is
   unhandled; 'p' toggles file path; file-path view
   swallows non-cancel keys; waiting-for-main-message
   swallows non-cancel keys with no files/agents; Accept/
   Cancel/Left/Right act on press, other list actions
   navigate; paste consumes. *)
let decode_chooser_input_plan ~pointer_action ~wheel_in_panel
    ~focused ~is_paste ~list_action ~kind =
  if pointer_action then Chooser_action "pointer"
  else if wheel_in_panel then Chooser_consumed
  else if not focused then
    if is_paste then Chooser_consumed else Chooser_unhandled
  else
    match (list_action, kind) with
    | Some "Accept", "Press" -> Chooser_action "Open"
    | Some "Cancel", "Press" -> Chooser_action "Back"
    | Some ("MoveLeft" | "MoveRight"), "Press" ->
        Chooser_action "BackOrNavigate"
    | Some _, _ -> Chooser_consumed
    | None, _ -> Chooser_consumed

let chooser_wheel_delta ~scroll_up = if scroll_up then -3 else 3

(* execute_chooser_action guards: file-path toggling,
   waiting/invisible/unavailable opens, stale painted
   revision+choice, disabled agents; then agent/retry/
   document/chat/new-chat dispatch, creation states, and
   the activation guard for key repeats. *)
let execute_chooser_action_plan ~action ~waiting_for_main
    ~choice_invisible ~preview_unavailable ~stale_painted
    ~agent_disabled =
  if action = "FilePath" then `Toggle_file_path
  else if action = "Open" && waiting_for_main then `Consumed
  else if action = "Open"
          && (choice_invisible || preview_unavailable)
  then `Consumed
  else if action = "Open" && stale_painted then
    `Guard_key_consumed
  else if agent_disabled then `Guard_key_consumed
  else `Dispatch

let resolve_open_target ~agent ~retry ~document ~chat =
  match agent with
  | Some id -> Open_agent id
  | None ->
      if retry then Open_retry
      else
        (match document with
         | Some path -> Open_document path
         | None ->
             (match chat with
              | Some id -> Open_chat id
              | None -> Open_new_chat))

(* guard_chooser_key suppresses repeats until release in
   the view that receives them *)
let guard_chooser_key_plan ~has_activation =
  if has_activation then [ `Suppress_until_release ] else []
