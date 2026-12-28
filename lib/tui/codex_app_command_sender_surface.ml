(* App command + event sender surface: typed commands with
   redacted realtime payloads, cloud submission intent, view
   routing/scoping, parked-voice allowance, view migration and
   the sender convenience constructors.
   Upstream: app_command.rs (15) + app_event_sender.rs (18)
   non-test residual bodies at 52baeae.  Events are tagged
   records; channel sends are effect values for the host.
   ococ overlap: none named; command surface is codex. *)

(* Keeps ICE credentials / spoken answers out of diagnostics. *)
type realtime_sdp = Realtime_sdp of string
type realtime_speech_text = Realtime_speech_text of string

let realtime_sdp_of_string value = Realtime_sdp value
let string_of_realtime_sdp (Realtime_sdp value) = value
let realtime_sdp_debug _ = "<redacted>"
let realtime_speech_text_of_string value = Realtime_speech_text value
let string_of_realtime_speech_text (Realtime_speech_text value) = value
let realtime_speech_text_as_str (Realtime_speech_text value) = value
let realtime_speech_text_debug _ = "<redacted>"

type cloud_submission_intent =
  | Use_known_turn
  | Start_or_steer
  | Start_if_idle
  | Question_answer of { during_turn : bool }

type user_turn = {
  turn_trigger : string;
  cloud_submission : cloud_submission_intent;
  client_user_message_id : string;
  selected_cloud_threads : string list;
  items : string list;
  cwd : string;
  approval_policy : string;
  approvals_reviewer : string option;
  active_permission_profile : string option;
  model : string;
  effort : string option;
  summary : string option;
  service_tier : string option option;
  final_output_json_schema : string option;
  collaboration_mode : string option;
}

type app_command =
  | Command_interrupt
  | Command_clean_background_terminals
  | Command_realtime_start of {
      thread_id : string;
      attempt_id : int;
      offer_sdp : realtime_sdp;
    }
  | Command_realtime_stop of { thread_id : string }
  | Command_realtime_speech of {
      thread_id : string;
      attempt_id : int;
      input_generation : int;
      delivery_id : int;
      text : realtime_speech_text;
    }
  | Command_run_user_shell_command of { command : string }
  | Command_user_turn of user_turn
  | Command_override_turn_context of {
      cwd : string option;
      approval_policy : string option;
      approvals_reviewer : string option;
      permission_profile : string option;
      active_permission_profile : string option;
      model : string option;
      effort : string option option;
      summary : string option;
      service_tier : string option option;
      collaboration_mode : string option;
    }
  | Command_exec_approval of {
      id : string;
      turn_id : string option;
      decision : string;
    }
  | Command_patch_approval of { id : string; decision : string }
  | Command_resolve_elicitation of {
      server_name : string;
      request_id : string;
      decision : string;
      content : string option;
      meta : string option;
    }
  | Command_resolve_app_sign_in of {
      server_name : string;
      request_id : string;
      decision : string;
    }
  | Command_resolve_user_verification of {
      server_name : string;
      request_id : string;
      response : string;
    }
  | Command_user_input_answer of { id : string; response : string }
  | Command_request_permissions_response of {
      id : string;
      response : string;
    }
  | Command_reload_user_config
  | Command_list_skills of { cwd : string; force_reload : bool }
  | Command_compact
  | Command_set_thread_name of { name : string }
  | Command_review of { target : string }
  | Command_approve_guardian_denied_action of { event : string }

(* Debug rendering for the realtime commands: payloads are
   always the redacted marker, never the SDP offer (ICE
   credentials) or the spoken text; the values themselves
   stay available for signaling via the accessors above. *)
let app_command_debug = function
  | Command_realtime_start { thread_id; attempt_id; offer_sdp } ->
      Printf.sprintf
        "RealtimeConversationStart { thread_id: %s, attempt_id: %d, \
         offer_sdp: %s }"
        thread_id attempt_id (realtime_sdp_debug offer_sdp)
  | Command_realtime_speech
      { thread_id; attempt_id; input_generation; delivery_id; text } ->
      Printf.sprintf
        "RealtimeConversationSpeech { thread_id: %s, attempt_id: %d, \
         input_generation: %d, delivery_id: %d, text: %s }"
        thread_id attempt_id input_generation delivery_id
        (realtime_speech_text_debug text)
  | _ -> "<app command>"

let realtime_thread_id = function
  | Command_realtime_start { thread_id; _ }
  | Command_realtime_stop { thread_id }
  | Command_realtime_speech { thread_id; _ } -> Some thread_id
  | _ -> None

let run_user_shell_command command =
  Command_run_user_shell_command { command }

let user_turn ~turn_trigger ~cloud_submission ~client_user_message_id
    ~selected_cloud_threads ~items ~cwd ~approval_policy
    ~active_permission_profile ~model ~effort ~summary ~service_tier
    ~final_output_json_schema ~collaboration_mode =
  Command_user_turn
    { turn_trigger; cloud_submission; client_user_message_id;
      selected_cloud_threads; items; cwd; approval_policy;
      approvals_reviewer = None; active_permission_profile; model;
      effort; summary; service_tier; final_output_json_schema;
      collaboration_mode }

let exec_approval id turn_id decision =
  Command_exec_approval { id; turn_id; decision }

let patch_approval id decision = Command_patch_approval { id; decision }

let resolve_user_verification server_name request_id response =
  Command_resolve_user_verification { server_name; request_id; response }

let user_input_answer id response =
  Command_user_input_answer { id; response }

let request_permissions_response id response =
  Command_request_permissions_response { id; response }

let list_skills cwd force_reload =
  Command_list_skills { cwd; force_reload }

let set_thread_name name = Command_set_thread_name { name }

let approve_guardian_denied_action event =
  Command_approve_guardian_denied_action { event }

let is_review = function Command_review _ -> true | _ -> false

(* ---- app_event_sender.rs ---- *)

type view_routing = Routing_direct | Routing_app | Routing_view

type thread_view_id = {
  view_backend_id : string option;
  view_parked_key : string option;
}

let thread_view_id_default =
  { view_backend_id = None; view_parked_key = None }

type app_event =
  | Event_codex_op of app_command
  | Event_submit_thread_op of { thread_id : string; op : app_command }
  | Event_thread_view of { view_id : thread_view_id; event : app_event }
  | Event_backend_completion of {
      backend_id : string;
      generation : string;
      event : app_event;
    }
  | Event_named of string (* other AppEvent variants by name *)
  | Event_config_toggle_saved

let is_allowed_from_parked_voice = function
  | Event_codex_op
      ( Command_realtime_start _ | Command_realtime_stop _
      | Command_realtime_speech _ ) -> true
  | Event_named
      ( "realtime_webrtc_offer_created" | "realtime_webrtc_connected"
      | "stop_realtime_conversation" | "realtime_session_lock_stopped"
      | "realtime_sleep_stop_timeout" | "realtime_conversation_state_changed"
      | "background_voice_error" | "sync_thread_git_branch"
      | "refresh_rate_limits" ) -> true
  | _ -> false

type sender = {
  channel : string;
  supports_model_provider_selector : bool;
  ambiguous_width : string; (* "narrow" | "wide" *)
  voice_only : bool;
  cloud_task_routing : bool;
  backend_id : string option;
  generation : string option;
  view_routing : view_routing;
  view : thread_view_id;
}

let sender_new channel =
  { channel; supports_model_provider_selector = false;
    ambiguous_width = "narrow"; voice_only = false;
    cloud_task_routing = false; backend_id = None; generation = None;
    view_routing = Routing_direct; view = thread_view_id_default }

let with_ambiguous_width sender width =
  { sender with ambiguous_width = width }

let for_app channel =
  { (sender_new channel) with view_routing = Routing_app }

(* Reset callback routing without invalidating drafts. *)
let new_scope sender channel =
  { channel; voice_only = false;
    cloud_task_routing = sender.cloud_task_routing;
    supports_model_provider_selector =
      sender.supports_model_provider_selector;
    ambiguous_width = sender.ambiguous_width; backend_id = None;
    generation = None; view_routing = sender.view_routing;
    view = thread_view_id_default }

let for_widget sender backend_id =
  let scoped = new_scope sender sender.channel in
  let view_backend_id =
    match backend_id with Some _ -> backend_id | None -> sender.backend_id
  in
  { scoped with
    view = { scoped.view with view_backend_id };
    backend_id = sender.backend_id; generation = sender.generation;
    view_routing =
      (if scoped.view_routing = Routing_app then Routing_view
       else scoped.view_routing) }

let view_focused sender = sender.view.view_parked_key = None

let routes_to_view sender =
  sender.view_routing = Routing_view || not (view_focused sender)

let for_connection sender backend_id generation =
  { (new_scope sender sender.channel) with
    backend_id = Some backend_id; generation = Some generation }

let scope_event sender event =
  let event =
    if routes_to_view sender then
      Event_thread_view { view_id = sender.view; event }
    else event
  in
  match (sender.backend_id, sender.generation) with
  | Some backend_id, Some generation ->
      Event_backend_completion { backend_id; generation; event }
  | _ -> event

(* Preserve queued callbacks before surviving widgets send on
   the new mailbox: only ConfigToggleSaved and ThreadViewEvent
   for surviving views are forwarded. *)
let migrate_views views queued_events =
  let inner = function
    | Event_backend_completion { event; _ } -> event
    | event -> event
  in
  List.filter
    (fun event ->
      match inner event with
      | Event_config_toggle_saved -> true
      | Event_thread_view { view_id; _ } ->
          List.exists (fun sender -> sender.view = view_id) views
      | _ -> false)
    queued_events

let try_send_scoped sender event ~channel_open =
  if channel_open then Some (scope_event sender event) else None

let parked_voice_extra_allowed = function
  | Event_named
      ( "insert_history_cell" | "start_commit_animation"
      | "stop_commit_animation" | "commit_realtime_transcript_history"
      | "complete_background_command" | "consolidate_agent_message"
      | "consolidate_proposed_plan" | "discard_cloud_fragment"
      | "correct_flushed_agent_message" ) -> true
  | _ -> false

(* send: parked voice owner drops non-allowed events. *)
let send sender event ~channel_open =
  if sender.voice_only && not (is_allowed_from_parked_voice event)
     && not
          (sender.view.view_parked_key <> None
           && parked_voice_extra_allowed event)
  then None
  else try_send_scoped sender event ~channel_open

let sender_set_thread_name sender name ~channel_open =
  send sender (Event_codex_op (set_thread_name name)) ~channel_open

let sender_user_input_answer sender thread_id id response ~channel_open =
  send sender
    (Event_submit_thread_op
       { thread_id; op = user_input_answer id response })
    ~channel_open

let sender_exec_approval sender thread_id id decision ~channel_open =
  send sender
    (Event_submit_thread_op
       { thread_id; op = exec_approval id None decision })
    ~channel_open

let sender_request_permissions_response sender thread_id id response
    ~channel_open =
  send sender
    (Event_submit_thread_op
       { thread_id; op = request_permissions_response id response })
    ~channel_open

let sender_patch_approval sender thread_id id decision ~channel_open =
  send sender
    (Event_submit_thread_op
       { thread_id; op = patch_approval id decision })
    ~channel_open

let sender_resolve_user_verification sender thread_id server_name
    request_id response ~channel_open =
  send sender
    (Event_submit_thread_op
       { thread_id;
         op = resolve_user_verification server_name request_id response })
    ~channel_open
