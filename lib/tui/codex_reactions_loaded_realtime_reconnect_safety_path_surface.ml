(* Dot reactions, loaded subagent threads, realtime
   settings persistence, reconnect replacement, safety-
   buffered retry and sidebar document path actions.
   Upstream: app/dots/reactions.rs (4 residual
   declarations), app/loaded_threads.rs (4),
   app/realtime_settings.rs (4),
   app/reconnect/replacement.rs (4),
   app/safety_buffering.rs (4) and
   app/sidebar_document/path_actions.rs (4) non-test
   bodies at 52baeae.  Host app effects are explicit
   plans; wording and guard order follow upstream.  ococ
   overlap: tui_input/tui_dialog shapes registered only;
   no replacement. *)

(* Upstream declarations transcribed:
   latest_reaction_target, handle_dot_reaction_key,
   start_dot_reaction, finish_dot_reaction,
   LoadedSubagentThread, find_loaded_subagent_threads,
   thread_spawn_agent_path, thread_spawn_parent_thread_id,
   VOICE_SETTINGS_TIMEOUT, voice_settings_request,
   persist_realtime_audio, persist_realtime_voice,
   clear_disconnected_overview, recover_parked_fork,
   install_reconnected_session,
   register_reconnected_backend, SafetyBufferedRetry,
   retry_safety_buffered_turn, fail_safety_buffered_branch,
   safety_retry_fork_point, handle_file_action,
   desktop_actions, desktop_key, scroll_path *)

(* ---- app/dots/reactions.rs ---- *)

(* Latest own dot message in the focused reader or the
   transcript, unless its reaction write is pending;
   other overlays have no target. *)
let latest_reaction_target_plan ~has_room ~overlay
    ~reader_focused =
  if not has_room then `None
  else
    match overlay with
    | "Transcript" when reader_focused -> `Reader_cells
    | "None" -> `Transcript_cells
    | _ -> `None

let latest_reaction_target ~member cells =
  let rec scan = function
    | [] -> None
    | (id, author, pending) :: rest ->
        if author = member && not pending then Some id
        else scan rest
  in
  scan (List.rev cells)

(* Reaction keys need a dot room and a press; Esc in the
   picker with a live target closes it. *)
let handle_dot_reaction_key_plan ~has_room ~is_press ~is_esc
    ~picker_active ~target_alive =
  if (not has_room) || not is_press then `Unhandled
  else if is_esc && picker_active && target_alive then
    `Close_picker
  else `Picker_key

(* Starting requires the dot active and the room
   generation + displayed room matching. *)
let start_dot_reaction_plan ~dot_active ~generation_matches
    ~room_matches =
  dot_active && generation_matches && room_matches

(* Finishing applies only to the room holding the exact
   pending attempt; visibility follows the displayed
   room. *)
let finish_dot_reaction_plan ~pending_attempt_matches
    ~visible =
  if not pending_attempt_matches then `Ignore
  else if visible then `Apply_visible
  else `Apply_hidden

(* ---- app/loaded_threads.rs ---- *)

type loaded_subagent_thread = {
  lst_thread_id : string;
  lst_agent_nickname : string option;
  lst_agent_role : string option;
  lst_agent_path : string option;
  lst_blocks_direct_input : bool;
  lst_is_running : bool;
  lst_is_closed : bool;
}

(* Breadth-first over ThreadSpawn parent edges; non-spawn
   sources and chains not reaching root are excluded,
   root never included, included set guards cycles,
   results sorted by stringified id.  Unparseable thread
   ids are skipped when indexing. *)
let find_loaded_subagent_threads ~root threads =
  let rec walk included pending =
    match pending with
    | [] -> included
    | parent :: rest ->
        let children =
          List.filter_map
            (fun (id, parent_id) ->
              if
                parent_id = Some parent && id <> root
                && not (List.mem id included)
              then Some id
              else None)
            threads
        in
        walk (included @ children) (rest @ children)
  in
  List.sort String.compare (walk [] [ root ])

let thread_spawn_agent_path = function
  | `Thread_spawn (_, agent_path) -> agent_path
  | _ -> None

let thread_spawn_parent_thread_id = function
  | `Thread_spawn (parent, _) -> Some parent
  | _ -> None

(* ---- app/realtime_settings.rs ---- *)

let voice_settings_timeout_secs = 15

(* Every voice-settings request is bounded at 15s; both
   timeout and request errors propagate. *)
let voice_settings_request_plan request =
  (voice_settings_timeout_secs, request)

(* Audio runs on the TUI's machine even when the app
   server is remote: edits write audio.<key> locally,
   string/integer/array values as SetPath. *)
let persist_realtime_audio_plan ~key ~value_kind =
  ([ "audio"; key ], "SetPath", value_kind)

let microphone_channel_value = function
  | `Single channel -> `Integer channel
  | `Multiple channels -> `Array channels

(* Voice persist marks pending, captures origin, writes
   through the timed request, and reports the voice name
   on success. *)
let persist_realtime_voice_plan ~voice ~name =
  [ "voice_settings_pending=true"; "capture_origin";
    "AccountVoiceSettingsWrite:" ^ voice;
    "on_success_name:" ^ name ]

(* ---- app/reconnect/replacement.rs ---- *)

(* Disconnected overview data retains only other-backend
   entries across notifications, usage, activity, last
   messages and blank sessions; unknown owners count as
   displayed. *)
let clear_disconnected_overview_retain ~displayed
    ~disconnected ~owner =
  Option.value owner ~default:displayed <> disconnected

let clear_disconnected_overview_maps =
  [ "refresh_notifications"; "usage"; "activity";
    "last_messages"; "blank_sessions" ]

(* An interrupted fork may finish while a different task
   is visible: check before exposing Retry on its
   parent, even if normal completion is still queued.
   Saved results take only when returning or non-empty,
   and routing ownership must claim cleanly. *)
let recover_parked_fork_plan ~owner_matches ~no_request
    ~returning ~saved_nonempty ~saved_ok ~owns_child
    ~claim_ok =
  owner_matches && no_request
  && (returning || saved_nonempty)
  && saved_ok && (not owns_child) && claim_ok

(* Installing a reconnected session fails in-flight side
   creations of that backend with the fixed message,
   taking saved results only when it is displayed. *)
let install_reconnected_session_plan ~creation_owner_matches
    ~has_request ~displayed_is_reconnecting =
  if creation_owner_matches && has_request then
    ( displayed_is_reconnecting,
      "Lost the connection while creating the side chat." )
  else (false, "")

(* Registering discovers missed tasks without clearing
   retained rows, connects, and only then accepts fresh
   task-tool calls over MCP. *)
let register_reconnected_backend_plan ~is_mcp =
  [ "reset_agents_overview_discovery"; "registry_connect" ]
  @ if is_mcp then [ "mcp_reconnect_task_tool_sender" ]
    else []

(* ---- app/safety_buffering.rs ---- *)

type safety_buffered_retry = {
  sbr_thread_id : string;
  sbr_turn_id : string;
  sbr_model : string;
  sbr_turn : string;
  sbr_prompt : string;
}

(* Retry requires active, widget and root thread all
   matching the buffered thread. *)
let retry_safety_buffered_turn_plan ~active ~widget ~root
    ~thread_id =
  active = Some thread_id && widget = Some thread_id
  && root = Some thread_id

(* Branch failure restores input state (not preserving
   the in-flight turn), cancels the retry submission,
   restores the prompt, and reports the fixed error. *)
let fail_safety_buffered_branch_plan error =
  [ "restore_thread_input_state:preserve_in_flight=false";
    "cancel_safety_buffered_retry_submission";
    "restore_user_message_to_composer";
    "add_error_message:Failed to retry with a faster model: "
    ^ error ]

(* Fork point must exist, be latest, and not still run. *)
let safety_retry_fork_point turns turn_id =
  let rec find index = function
    | [] -> None
    | (id, status) :: rest ->
        if id = turn_id then Some (index, status)
        else find (index + 1) rest
  in
  match find 0 turns with
  | None ->
      Error
        (Printf.sprintf
           "interrupted turn %s is missing from the source \
            thread"
           turn_id)
  | Some (index, _) when index + 1 <> List.length turns ->
      Error
        (Printf.sprintf
           "interrupted turn %s is no longer the latest turn"
           turn_id)
  | Some (_, "InProgress") ->
      Error
        (Printf.sprintf
           "interrupted turn %s is still in progress" turn_id)
  | Some (index, _) -> (
      (* The previous turn must not still be running either:
         forking after it would race its in-flight work. *)
      let previous =
        if index = 0 then None
        else Some (List.nth turns (index - 1))
      in
      match previous with
      | Some (previous_id, "InProgress") ->
          Error
            (Printf.sprintf
               "previous turn %s is still in progress" previous_id)
      | _ -> Ok index)

(* ---- app/sidebar_document/path_actions.rs ---- *)

(* File actions need a sidebar parent, a visible document
   content, and that document present. *)
let handle_file_action_plan ~has_parent ~visible_document
    ~has_doc =
  has_parent && visible_document && has_doc

(* Desktop actions exist only for a local file with no
   pending desktop operation and no path scroll. *)
let desktop_actions_available ~has_local_file
    ~desktop_pending ~scrolling =
  has_local_file && (not desktop_pending) && not scrolling

(* Desktop keys need a settled paint and a press matching
   a plain char binding still available in the keymap. *)
let desktop_key_plan ~awaiting_paint ~is_press ~matches
    ~available =
  (not awaiting_paint) && is_press && matches && available

(* Path scrolling applies only while a scroll top exists,
   over the first file-path area and inferred native
   path string. *)
let scroll_path_plan ~has_scroll =
  if has_scroll then
    [ "file_path_areas[0]"; "inferred_native_path_string";
      "scroll_file_path" ]
  else []

let sidebar_footer_limit ~has_local_file =
  if has_local_file then 4 else 2
