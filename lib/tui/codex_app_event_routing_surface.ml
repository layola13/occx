(* App event routing: collab/sub-agent notification probes,
   default exec approval decisions, auto-review mode, rollout
   resumability, pending MCP login, runtime policy override,
   interrupt-race parsing, forked/resumed chatwidget init,
   shortcut-guide ownership, and the begin/prepare/route/
   dispatch TUI event pipeline plus frame rendering plan.
   Upstream: app.rs non-test residual body (33 declarations)
   at 52baeae.  Host facts arrive in explicit records and
   side effects are ordered effect strings; guard order
   follows upstream.
   ococ overlap: mini event loop shape; routing policy is
   codex. *)

module C = Codex_keymap_chord_context_surface
module A = Codex_approval_overlay_surface

let external_editor_hint =
  "Save and close external editor to continue."

let thread_event_channel_capacity = 32768

(* COMMIT_ANIMATION_TICK = tui TARGET_FRAME_INTERVAL. *)
let commit_animation_tick_is_frame_interval = true

(* ---- notification probes ---- *)

type thread_item_payload =
  | Collab_agent_tool_call of string list
      * (string * [ `Not_found | `Other_status ]) list
  | Sub_agent_activity of string
  | Other_item_payload

type server_notification =
  | Item_started of thread_item_payload
  | Item_completed of thread_item_payload
  | Other_server_notification

let collab_receiver_thread_ids = function
  | Item_started (Collab_agent_tool_call (ids, _))
  | Item_completed (Collab_agent_tool_call (ids, _)) ->
      Some ids
  | _ -> None

let sub_agent_activity_item = function
  | Item_started (Sub_agent_activity _ as payload)
  | Item_completed (Sub_agent_activity _ as payload) ->
      Some payload
  | _ -> None

let collab_receiver_is_not_found notification receiver_thread_id =
  match notification with
  | Item_completed (Collab_agent_tool_call (_, agents_states)) ->
      (match List.assoc_opt receiver_thread_id agents_states with
       | Some `Not_found -> true
       | _ -> false)
  | _ -> false

(* ---- default exec approval decisions ---- *)

type network_policy_amendment = {
  amendment_action : [ `Allow | `Deny ];
  amendment_id : string;
}

let default_exec_approval_decisions ~network_approval_context
    ~proposed_execpolicy_amendment
    ~proposed_network_policy_amendments ~additional_permissions =
  if network_approval_context <> None then
    [ A.Command_accept; A.Command_accept_for_session ]
    @ (match proposed_network_policy_amendments with
       | Some amendments -> (
           match
             List.find_opt
               (fun a -> a.amendment_action = `Allow)
               amendments
           with
           | Some amendment ->
               [ A.Command_apply_network_policy_amendment
                   amendment.amendment_id ]
           | None -> [])
       | None -> [])
    @ [ A.Command_cancel ]
  else if additional_permissions <> None then
    [ A.Command_accept; A.Command_cancel ]
  else
    [ A.Command_accept ]
    @ (match proposed_execpolicy_amendment with
       | Some amendment ->
           [ A.Command_accept_with_execpolicy_amendment amendment ]
       | None -> [])
    @ [ A.Command_cancel ]

(* ---- auto review / rollout / pending MCP login ---- *)

type auto_review_mode = {
  approval_policy : string;
  approvals_reviewer : string;
  active_permission_profile : string;
}

let built_in_permission_profile_workspace = ":workspace"

let auto_review_mode () =
  { approval_policy = "on_request";
    approvals_reviewer = "auto_review";
    active_permission_profile =
      built_in_permission_profile_workspace }

let is_saved_rollout ~is_file ~len = is_file && len > 0

let rollout_path_is_resumable ~metadata =
  match metadata with
  | Some (is_file, len) -> is_saved_rollout ~is_file ~len
  | None -> false

type pending_mcp_login_start = {
  pending_request_id : string;
  pending_name : string;
  pending_environment_id : string option;
  pending_thread_id : string;
  pending_completions : string list;
}

(* ---- runtime policy override ---- *)

type runtime_policy_override_scope = Scope_all | Scope_explicit_only

type runtime_permission_profile = {
  permission_profile : string;
  active_profile : string option;
  network : string option;
  turn_override : [ `Legacy_sandbox | `Preserve ];
}

type permissions_config = {
  config_permission_profile : string;
  config_active_profile : string option;
  config_network : string option;
}

let runtime_profile_from_config config =
  { permission_profile = config.config_permission_profile;
    active_profile = config.config_active_profile;
    network = config.config_network;
    turn_override = `Legacy_sandbox }

let runtime_profile_from_restored_config config =
  { (runtime_profile_from_config config) with
    turn_override = `Preserve }

let runtime_profile_matches_config profile config =
  profile.permission_profile = config.config_permission_profile
  && profile.active_profile = config.config_active_profile
  && profile.network = config.config_network

let turn_permission_profile profile =
  if profile.turn_override = `Legacy_sandbox then
    Some profile.permission_profile
  else None

(* ---- interrupt race ---- *)

let strip_prefix prefix s =
  let n = String.length prefix in
  if String.length s >= n && String.sub s 0 n = prefix then
    Some (String.sub s n (String.length s - n))
  else None

let active_turn_interrupt_race ~method_name ~message =
  if method_name <> "turn/interrupt" then None
  else
    match strip_prefix "expected active turn id " message with
    | None -> None
    | Some rest -> (
        let separator = " but found " in
        let rec find i =
          if i + String.length separator > String.length rest then
            None
          else if
            String.sub rest i (String.length separator) = separator
          then
            Some
              (String.sub rest
                 (i + String.length separator)
                 (String.length rest - i
                  - String.length separator))
          else find (i + 1)
        in
        find 0)

(* ---- chatwidget init for forked/resumed thread ---- *)

type chatwidget_init = {
  init_is_first_run : bool;
  init_model : string option;
  init_startup_tooltip_override : string option;
  init_has_chatgpt_account : bool;
  init_requires_openai_auth : bool;
  init_has_codex_backend_auth : bool;
  init_enhanced_keys_supported : bool;
  init_has_initial_user_message : bool;
}

let chatwidget_init_for_forked_or_resumed_thread
    ~enhanced_keys_supported ~has_chatgpt_account
    ~requires_openai_auth ~has_codex_backend_auth ~current_model
    ~has_initial_user_message =
  { init_is_first_run = false;
    init_model = Some current_model;
    init_startup_tooltip_override = None;
    init_has_chatgpt_account = has_chatgpt_account;
    init_requires_openai_auth = requires_openai_auth;
    init_has_codex_backend_auth = has_codex_backend_auth;
    init_enhanced_keys_supported = enhanced_keys_supported;
    init_has_initial_user_message = has_initial_user_message }

(* ---- TUI event pipeline ---- *)

type tui_event =
  | Event_key of C.key_event
  | Event_paste of string
  | Event_mouse of
      [ `Down | `Up | `Moved | `Drag | `Scroll_up | `Scroll_down ]
  | Event_draw
  | Event_resume
  | Event_resize
  | Event_focus_gained
  | Event_focus_lost

type app_state = {
  mutable sidebar_press : bool;
  mutable overlay_present : bool;
  mutable transcript_overlay : bool;
  mutable reconnect_offline : bool;
  mutable effects : string list;
}

let emit state effect = state.effects <- state.effects @ [ effect ]

type guide_facts = {
  shortcut_overlay_visible : bool;
  composer_is_empty : bool;
  workspace_center_owns_input : bool;
  focused_sidebar_chooser : bool;
  owned_screen : bool;
  backtrack_overlay_preview_active : bool;
  transcript_has_active_interaction : bool;
  transcript_owns_tab : bool;
  shortcut_guide_is_keyboard : bool;
  terminal_focused : bool;
}

let shortcut_guide_owns_input state facts =
  (not state.overlay_present)
  && facts.shortcut_overlay_visible && facts.composer_is_empty
  && (not facts.workspace_center_owns_input)
  && (not facts.focused_sidebar_chooser)
  && not
       (facts.owned_screen
        && (facts.backtrack_overlay_preview_active
            || facts.transcript_has_active_interaction
            || facts.transcript_owns_tab))

let sync_shortcut_guide_keyboard_mode state facts =
  let enabled =
    shortcut_guide_owns_input state facts
    && facts.shortcut_guide_is_keyboard && facts.terminal_focused
  in
  emit state
    ("set_shortcut_guide_keyboard_mode:" ^ string_of_bool enabled);
  enabled

type begin_facts = {
  suspend_timeout_message : string option;
  consume_view_transition_key : bool;
  mouse_capture_disabled : bool;
  queued_prompt_needs_draw : bool;
  modal_replaced_sidebar : bool;
  overlay_owns_input : bool;
}

type incoming_event = {
  incoming_event : tui_event;
  incoming_queued_prompt_needs_draw : bool;
}

let begin_tui_event state facts event =
  if event = Event_resume then emit state "cancel_cloud_selection";
  (match facts.suspend_timeout_message with
   | Some message -> emit state ("error:" ^ message)
   | None -> ());
  let consumed =
    match event with
    | Event_key _ ->
        emit state "resolve_key_layout";
        (* Suppress a held chord completion before legacy Vim
           input splits Alt into Escape. *)
        facts.consume_view_transition_key
    | _ -> false
  in
  if consumed then None
  else begin
    if event = Event_draw && facts.mouse_capture_disabled then begin
      state.sidebar_press <- false;
      emit state "end_composer_drag";
      emit state "end_selection_drag"
    end;
    (match event with
     (* A terminal can report focus between mouse-down and
        mouse-up. *)
     | Event_draw | Event_focus_gained
     | Event_mouse (`Up | `Moved) ->
         ()
     | Event_mouse `Drag ->
         if state.sidebar_press then begin
           state.sidebar_press <- false;
           emit state "sidebar_press_consumed"
         end
     | _ -> state.sidebar_press <- false);
    let drag_consumed =
      match event with
      | Event_mouse `Drag ->
          List.mem "sidebar_press_consumed" state.effects
      | _ -> false
    in
    if drag_consumed then None
    else begin
      emit state "sync_transcript_view_links";
      emit state "sync_patch_approval";
      (* Input for a chooser or the previous prompt must not
         decide an unseen request. *)
      let queued_prompt_needs_draw =
        (not facts.overlay_owns_input)
        && facts.queued_prompt_needs_draw
      in
      if (queued_prompt_needs_draw || facts.modal_replaced_sidebar)
         && (match event with
             | Event_key _ | Event_mouse _ | Event_paste _ -> true
             | _ -> false)
      then begin
        (match event with
         | Event_key key
           when (not facts.consume_view_transition_key)
                && key.C.event_kind <> `Release ->
             emit state "suppress_current_view_key_until_release"
         | _ -> ());
        emit state "schedule_frame";
        None
      end
      else begin
        emit state "observe_pointer";
        Some
          { incoming_event = event;
            incoming_queued_prompt_needs_draw =
              queued_prompt_needs_draw }
      end
    end
  end

type prepare_facts = {
  chord_matcher_pending : bool;
  quick_dial_menu_open : bool;
  shortcut_hud_contains_mouse : bool;
  guard_pending_paste_submission : bool;
  startup_protected_boundary : bool;
  startup_pending_protected_request : bool;
  has_active_modal : bool;
  guide_owns_input : bool;
  handle_shortcut_guide_event : bool;
  dot_reply_present : bool;
  no_modal_or_popup_active : bool;
  transcript_has_active_interaction : bool;
  should_handle_vim_insert_escape : bool;
  select_exit_key_matches : bool;
  enhanced_keys_supported : bool;
  reports_key_releases : bool;
  continue_passive_link_drag : bool;
}

type prepared_input = {
  prepared_event : tui_event;
  prepared_queued_prompt_needs_draw : bool;
  prepared_composer_paste : bool;
  prepared_guide_owns_input : bool;
}

let prepare_tui_event state facts incoming =
  let event = incoming.incoming_event in
  let mouse_in_hud =
    match event with
    | Event_mouse kind
      when (facts.chord_matcher_pending
            || facts.quick_dial_menu_open)
           && kind <> `Scroll_up && kind <> `Scroll_down
           && facts.shortcut_hud_contains_mouse ->
        if kind = `Down then begin
          emit state "cancel_pending_key_chord";
          emit state "schedule_frame"
        end;
        emit state "refresh_link_hover";
        true
    | _ -> false
  in
  if mouse_in_hud then None
  else begin
    emit state "refresh_link_hover";
    if facts.guard_pending_paste_submission then None
    else
      let modifier_report =
        match event with
        | Event_key key -> (
            match key.C.event_code with
            | C.Other_key "modifier" -> true
            | _ -> false)
        | _ -> false
      in
      (* Defer invalidation for standalone reports the
         keyboard guide may consume. *)
      if not modifier_report then
        emit state "invalidate_right_click_paste";
      emit state "finish_clipboard";
      (* Clipboard reads started by the composer already have
         a validated target. *)
      let composer_paste = event = Event_draw in
      emit state "finish_right_click_paste";
      let composer_paste = composer_paste && false in
      if facts.startup_protected_boundary
         && facts.startup_pending_protected_request
         && facts.has_active_modal
         && (match event with
             | Event_key _ | Event_paste _ | Event_mouse _ -> true
             | _ -> false)
      then begin
        if modifier_report then
          emit state "invalidate_right_click_paste";
        emit state "discard_startup_modal_input";
        None
      end
      else begin
        emit state "sync_shortcut_guide_keyboard_mode";
        if (modifier_report
            || (match event with Event_key _ -> false | _ -> true)
            || not facts.guide_owns_input)
           && facts.handle_shortcut_guide_event
        then None
        else begin
          if modifier_report then
            emit state "invalidate_right_click_paste";
          (* A terminal can queue modifier reports before the
             chord hint disables guide mode. *)
          if modifier_report && facts.chord_matcher_pending then
            None
          else begin
            (match event with
             | Event_key key when key.C.event_kind <> `Release ->
                 emit state "acknowledge_program_status"
             | Event_paste text when text <> "" ->
                 emit state "acknowledge_program_status"
             | Event_mouse kind when kind <> `Moved ->
                 emit state "acknowledge_program_status"
             | _ -> ());
            let dot_escape =
              (not state.overlay_present) && facts.dot_reply_present
              && facts.no_modal_or_popup_active
              && (not facts.transcript_has_active_interaction)
              &&
              match event with
              | Event_key key ->
                  key.C.event_kind = `Press
                  && key.C.event_code = C.Esc
                  && key.C.event_modifiers = 0
                  && not facts.should_handle_vim_insert_escape
              | _ -> false
            in
            if dot_escape then begin
              emit state "clear_dot_reply";
              emit state "schedule_frame";
              None
            end
            else begin
              emit state "observe_dot_input";
              (match event with
               | Event_key _ ->
                   emit state "observe_pending_select_exit_key"
               | _ -> ());
              if facts.select_exit_key_matches then begin
                emit state "clear_select_exit_key";
                None
              end
              else if facts.continue_passive_link_drag then None
              else
                Some
                  { prepared_event = event;
                    prepared_queued_prompt_needs_draw =
                      incoming.incoming_queued_prompt_needs_draw;
                    prepared_composer_paste = composer_paste;
                    prepared_guide_owns_input =
                      facts.guide_owns_input }
            end
          end
        end
      end
  end

type input_target =
  | Target_handled
  | Target_workspace
  | Target_document
  | Target_exit
  | Target_shared_key
  | Target_conversation of bool * bool
(* draws_history, defer_inline_draw *)

type route_facts = {
  rendered_selection_handled : bool;
  ctrl_r_pressed : bool;
  can_retry_reconnect : bool;
  agents_overview_has_focus : bool;
  chord_matcher_pending : bool;
  workspace_center_owns_input : bool;
  workspace_mouse_handled : bool;
  copy_composer_selection : bool;
  owned_screen : bool;
  conversation_focus_available : bool;
  is_copy_key : bool;
  focused_document_owns_key : bool;
  transcript_owns_input : bool;
  passive_copy_handled : bool;
  chooser_focus_sidebar : bool;
  warnings_context : bool;
  active_view_accepts_when_disconnected : bool;
  offline_exit_key : [ `None | `Exit | `Retry ];
  has_pending_stream_consolidation : bool;
  has_active_modal : bool;
  workspace_leader_pending : bool;
  dot_panel_pointer_handled : bool;
  dot_toggle_route : bool;
  warning_event_handled : bool;
}

let route_tui_event state facts input =
  let event = input.prepared_event in
  if facts.rendered_selection_handled then Target_handled
  else if
    (* Reserve the advertised retry key before either command
       center routes list chords. *)
    facts.ctrl_r_pressed && not state.overlay_present
    && facts.can_retry_reconnect && facts.agents_overview_has_focus
    && not facts.chord_matcher_pending
  then begin
    emit state "retry_reconnect";
    Target_handled
  end
  else if facts.workspace_center_owns_input
          && (match event with Event_key _ -> true | _ -> false)
  then Target_workspace
  else if
    facts.workspace_center_owns_input
    && (match event with
        | Event_paste _ -> not input.prepared_composer_paste
        | _ -> false)
  then begin
    emit state "cancel_pending_key_chord";
    emit state "workspace_handle_paste";
    emit state "schedule_frame";
    Target_handled
  end
  else if
    (match event with Event_mouse _ -> true | _ -> false)
    && facts.workspace_mouse_handled
  then Target_handled
  else if
    (match event with Event_key _ -> true | _ -> false)
    && facts.copy_composer_selection
  then Target_handled
  else begin
    (match event with
     | Event_resize | Event_resume ->
         emit state "invalidate_animation_window_size"
     | _ -> ());
    (* Resume arrives after suspension; retain the last
       painted phase across hidden owners. *)
    if event = Event_resume || not facts.owned_screen
       || state.overlay_present
    then emit state "pause_animation_clock";
    if state.reconnect_offline
       && facts.conversation_focus_available && facts.is_copy_key
       && facts.focused_document_owns_key
    then begin
      emit state "cancel_pending_key_chord";
      Target_document
    end
    else if facts.is_copy_key && facts.passive_copy_handled then begin
      emit state "cancel_pending_key_chord";
      Target_handled
    end
    else if
      state.reconnect_offline && not facts.transcript_owns_input
      && not facts.chooser_focus_sidebar
      && not facts.warnings_context
      && not facts.active_view_accepts_when_disconnected
      && facts.offline_exit_key <> `None
    then
      match facts.offline_exit_key with
      | `Exit -> Target_exit
      | `Retry ->
          emit state "retry_reconnect";
          Target_handled
      | `None -> Target_handled
    else begin
      let draws_history =
        match event with
        | Event_draw | Event_resume | Event_resize
        | Event_focus_gained ->
            true
        | _ -> false
      in
      (* Reflow and paint must agree on width.  Offline
         sessions drop those events. *)
      let defer_inline_draw =
        draws_history && not state.overlay_present
        && not state.reconnect_offline && not facts.owned_screen
        && facts.has_pending_stream_consolidation
        && not facts.has_active_modal
      in
      if draws_history then begin
        emit state "expire_pending_key_chord";
        if not defer_inline_draw then
          emit state "handle_draw_pre_render"
      end;
      let dismiss_chord =
        match event with
        | Event_paste _ | Event_focus_lost -> true
        | Event_mouse `Moved -> false
        | Event_mouse (`Scroll_up | `Scroll_down) ->
            not facts.workspace_leader_pending
        | Event_mouse _ -> true
        | _ -> false
      in
      if dismiss_chord then emit state "cancel_pending_key_chord";
      (match event with
       | Event_focus_lost ->
           emit state "interrupt_config_editor_transition"
       | Event_mouse kind when kind <> `Moved ->
           emit state "interrupt_config_editor_transition"
       | _ -> ());
      if facts.dot_panel_pointer_handled then Target_handled
      else if facts.dot_toggle_route then begin
        emit state "cancel_pending_key_chord";
        Target_shared_key
      end
      else if (not state.overlay_present)
              && facts.warning_event_handled
      then begin
        emit state "cancel_primed_browsing_for_event";
        Target_handled
      end
      else Target_conversation (draws_history, defer_inline_draw)
    end
  end

let route_conversation_key state ~route_key_chord_event
    ~guide_owns_input ~handle_shortcut_guide_event input key_event =
  match route_key_chord_event key_event with
  | None -> None
  | Some key_event ->
      if input.prepared_guide_owns_input
         && handle_shortcut_guide_event key_event guide_owns_input
      then begin
        emit state "sync_shortcut_guide_keyboard_mode";
        None
      end
      else Some key_event

type passive_press =
  | Passive_handled
  | Passive_focus of string
  | Passive_outside

let passive_pane_press state ~conversation_focus_available
    ~painted_passive_contains ~layout_matches ~link_at_press
    ~press_modifiers_empty ~peer event =
  match event with
  | Event_mouse `Down
    when conversation_focus_available && painted_passive_contains ->
      (* A hidden, resized or replaced pane can still be in
         the last painted frame. *)
      if not layout_matches then Passive_handled
      else if link_at_press then begin
        if press_modifiers_empty then
          emit state "begin_passive_link_drag";
        emit state "handle_passive_transcript_event";
        Passive_handled
      end
      else if state.reconnect_offline then Passive_handled
      else Passive_focus peer
  | _ -> Passive_outside

type input_action =
  | Action_handled
  | Action_toggle_voice
  | Action_mute
  | Action_key

type dispatch_facts = {
  voice_toggle_pressed : bool;
  transcript_owns_key : bool;
  transcript_select_mode : bool;
  owned_transcript_handled : bool;
  owned_screen : bool;
  backtrack_preview_active : bool;
  cloud_connection_pending : bool;
  voice_context_active : bool;
  toggle_voice_mute_pressed : bool;
  handle_startup_submission_key : bool;
  warnings_context : bool;
  overlay_is_transcript : bool;
  open_warnings_pressed : bool;
  no_modal_or_popup_active : bool;
  read_only_escape_or_command_center : bool;
  active_view_accepts_when_disconnected : bool;
  overlay_owns_input : bool;
  dot_composer_focused : bool;
  leave_dot_or_reaction : bool;
  backtrack_primed : bool;
  paste_burst_tick : bool;
  has_active_modal_before : bool;
  has_active_modal_after : bool;
  queued_prompt_needs_draw : bool;
  external_editor_requested : bool;
}

let normalize_paste pasted =
  (* CRLF pairs before bare CRs so each pasted line break
     becomes one LF. *)
  let buf = Buffer.create (String.length pasted) in
  let rec go i =
    if i < String.length pasted then
      if pasted.[i] = '\r' then begin
        Buffer.add_char buf '\n';
        if i + 1 < String.length pasted && pasted.[i + 1] = '\n'
        then go (i + 2)
        else go (i + 1)
      end
      else begin
        Buffer.add_char buf pasted.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let dispatch_tui_event state facts input draws_history
    defer_inline_draw =
  let event = input.prepared_event in
  let idle_draw = event = Event_draw in
  (* Transcript interactions consume otherwise-unhandled
     keys; let enabled voice controls reach App. *)
  let voice_bypass =
    match event with
    | Event_key _ ->
        facts.voice_toggle_pressed
        && ((not facts.transcript_owns_key)
            || facts.transcript_select_mode)
    | _ -> false
  in
  if (not voice_bypass) && not input.prepared_composer_paste
     && facts.owned_transcript_handled
  then Action_handled
  else begin
    (* Leave browsing before unhandled editing input reaches
       shortcuts or offline input. *)
    if facts.owned_screen && not state.overlay_present
       && facts.backtrack_preview_active
       && (match event with
           | Event_key key ->
               (key.C.event_kind = `Press
                || key.C.event_kind = `Repeat)
               && not
                    (state.reconnect_offline
                     && key.C.event_code = C.Enter)
           | Event_paste text -> text <> ""
           | _ -> false)
    then emit state "cancel_transcript_browsing";
    if (match event with Event_key _ -> true | _ -> false)
       && facts.voice_toggle_pressed
    then Action_toggle_voice
    else if
      (match event with
       | Event_key key -> key.C.event_kind = `Press
       | _ -> false)
      && not facts.cloud_connection_pending
      && facts.voice_context_active
      && facts.toggle_voice_mute_pressed
    then
      if not facts.handle_startup_submission_key then Action_mute
      else Action_handled
    else if
      state.reconnect_offline && not facts.warnings_context
      && not facts.overlay_is_transcript
      && (match event with Event_key _ -> true | _ -> false)
      && not
           ((not state.overlay_present)
            && facts.no_modal_or_popup_active
            && facts.open_warnings_pressed)
    then begin
      if (not state.overlay_present)
         && facts.no_modal_or_popup_active
         && facts.read_only_escape_or_command_center
      then emit state "open_agents_overview_from_key"
      else if facts.active_view_accepts_when_disconnected then
        emit state "handle_disconnected_view_key"
      else begin
        emit state "leave_reconnect_overview";
        emit state "handle_restricted_key:disconnected"
      end;
      Action_handled
    end
    else begin
      (match event with
       | Event_focus_lost ->
           emit state "clear_focused_conversation";
           emit state "set_sparkle_terminal_focus:false";
           emit state "recap_note_focus_lost"
       | Event_focus_gained -> emit state "recap_note_focus_gained"
       | _ -> ());
      if defer_inline_draw then begin
        emit state "defer_screen_size";
        emit state "schedule_frame";
        Action_handled
      end
      else begin
        if facts.overlay_owns_input then
          emit state "handle_backtrack_overlay_event"
        else
          (match event with
           | Event_key _ when facts.leave_dot_or_reaction ->
               emit state "schedule_frame"
           | Event_mouse (`Scroll_up | `Scroll_down)
             when facts.dot_composer_focused ->
               emit state "handle_backtrack_overlay_event"
           | Event_key _ -> emit state "action_key"
           | Event_paste pasted ->
               let pasted = normalize_paste pasted in
               if facts.backtrack_primed && pasted <> "" then
                 emit state
                   (if facts.backtrack_preview_active then
                      "cancel_transcript_browsing"
                    else "reset_backtrack_state");
               emit state ("handle_paste:" ^ pasted);
               emit state "sync_shortcut_guide_keyboard_mode"
           | Event_draw | Event_resume | Event_resize
           | Event_focus_gained ->
               emit state "maybe_post_pending_notification";
               if facts.paste_burst_tick then
                 emit state "defer_screen_size"
               else begin
                 emit state "pre_draw_tick";
                 let drain_input =
                   input.prepared_queued_prompt_needs_draw
                   || facts.queued_prompt_needs_draw
                 in
                 if drain_input && not facts.has_active_modal_after
                 then emit state "finish_thread_input_drain";
                 emit state "render_chat_frame";
                 if drain_input && facts.has_active_modal_after
                 then emit state "finish_thread_input_drain";
                 if facts.owned_screen then
                   emit state "refill_after_draw";
                 emit state "draw_pet_images";
                 if facts.external_editor_requested then begin
                   emit state "set_external_editor_state:active";
                   emit state "launch_external_editor"
                 end
               end
           | Event_mouse _ ->
               emit state "start_right_click_paste:composer"
           | Event_focus_lost -> ());
        if draws_history then emit state "request_dot_previews";
        if idle_draw then begin
          emit state "acknowledge_visible_dot";
          (* Both transcript owners must consume completions
             before automatic work advances. *)
          emit state "cancel_hidden_sidebar_primary";
          emit state "clipboard_advance"
        end;
        if List.mem "action_key" state.effects then Action_key
        else Action_handled
      end
    end
  end

(* ---- shutdown / frame rendering ---- *)

let show_shutdown_feedback state =
  emit state "disable_ambient_pet_before_shutdown";
  emit state "show_shutdown_in_progress";
  emit state "handle_draw_pre_render";
  emit state "pre_draw_tick";
  emit state "render_chat_widget_frame"

type image_protocol = Protocol_kitty | Protocol_other

let preview_image_protocol ~probed_kitty_graphics
    ~pet_image_protocol =
  match probed_kitty_graphics with
  | Some true -> Some Protocol_kitty
  | Some false -> None
  | None -> pet_image_protocol

let prepare_frame_images state ~probed_kitty_graphics
    ~pet_image_protocol ~uses_remote_workspace
    ~only_local_environments =
  let protocol =
    preview_image_protocol ~probed_kitty_graphics
      ~pet_image_protocol
  in
  emit state "set_transcript_cell_size";
  let protocol =
    match protocol with
    | Some _ when uses_remote_workspace
                  || not only_local_environments ->
        None
    | other -> other
  in
  emit state "prepare_composer_images";
  protocol

let inline_backdrop_width ~agents_overview_present
    ~conversation_width viewport_width =
  if agents_overview_present then viewport_width
  else conversation_width viewport_width

let with_chat_widget_frame ~footer_present ~offer_compact_width
    ~hint_width ~desired_height viewport_width width =
  let offer =
    if (not footer_present) && offer_compact_width + 2 <= hint_width
    then Some "model_welcome_offer"
    else None
  in
  (desired_height viewport_width, offer, viewport_width - width)

let render_chat_frame state ~owned_screen ~dot_overlay_input_view
    ~agents_overview_present ~dashboard_was_visible
    ~restoring_inline_viewport ~screen_width ~screen_height
    ~backdrop_width =
  emit state "begin_prompt_draw";
  emit state "set_sparkle_terminal_focus";
  if dot_overlay_input_view && not owned_screen then begin
    emit state "render_owned_frame";
    (screen_width, screen_height)
  end
  else if owned_screen then begin
    emit state "render_owned_frame";
    (screen_width, screen_height)
  end
  else begin
    emit state "prepare_frame_images";
    emit state "pause_animation_clock";
    emit state "sync_warnings";
    if (not agents_overview_present)
       && (dashboard_was_visible || restoring_inline_viewport)
    then begin
      (* Full-height inline overlays scroll history off
         screen without a terminal resize; rebuild once when
         returning to a content-height chat viewport. *)
      emit state "schedule_immediate_resize_reflow";
      emit state "maybe_run_resize_reflow"
    end;
    emit state "begin_steer_hint_draw";
    emit state "draw_with_resize_reflow";
    emit state "present_model_welcome";
    emit state "finish_steer_hint_draw";
    (min screen_width backdrop_width, screen_height)
  end
