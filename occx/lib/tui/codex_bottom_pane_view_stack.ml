(* Bottom pane core: params, composer catalog delegates,
   status indicator/timer, transient view stack and
   delayed prompts.
   Upstream: bottom_pane/mod.rs lines 61-1687 (83 of the
   136 residual declarations; the rest live in
   Codex_bottom_pane_render_dispatch) at 52baeae.
   Upstream names: SESSION_CONFIRMATION_VIEW_ID,
   STATUS_VIEW_ID, QUIT_SHORTCUT_TIMEOUT, PASTE_REVIEW_HINT,
   PROMPT_TYPING_IDLE_DELAY,
   DOUBLE_PRESS_QUIT_SHORTCUT_ENABLED, CancellationEvent,
   DelayedApprovalRequest, BottomPaneParams.
   The composer is Codex_composer_draft_submission.composer;
   views are host records (the BottomPaneView trait object
   surface this file routes through); frame requests and
   app events are an ordered effect list; time is explicit
   milliseconds.  ococ overlap: lib/tui_input.ml modal
   stack and status row shape; session-confirmation
   replacement, delayed-prompt idle gating and the
   status-timer modal pause are codex. *)

module Sub = Codex_composer_draft_submission
module Draft = Codex_composer_draft_attachments
module Catalog = Codex_composer_config_catalog
module Core = Codex_textarea_core_state

let session_confirmation_view_id = "session-confirmation"
let status_view_id = "status"
let quit_shortcut_timeout_ms = 1000
let paste_review_hint =
  "Paste pending. Review the draft before sending."
let prompt_typing_idle_delay_ms = 1000
let double_press_quit_shortcut_enabled = false

type cancellation_event = Handled | Not_handled

type delayed_approval_request = {
  request : string;
  features : string list;
}

type effects = { effort : bool; shimmer : bool }

type bottom_pane_params = {
  app_event_tx : int;
  frame_requester : int;
  has_input_focus : bool;
  enhanced_keys_supported : bool;
  placeholder_text : string;
  disable_paste_burst : bool;
  animations_enabled : bool;
  effects : effects;
  skills : (string * string * string) list option;
}

type presentation = Inline | Centered
type view_completion = Accepted | Cancelled

(* The BottomPaneView trait-object surface routed here. *)
type view = {
  view_id : string option;
  presentation : presentation;
  mutable complete : bool;
  mutable completion : view_completion option;
  mutable dismiss_after_child_accept : bool;
  mutable search_query : string option;
  mutable selected_index : int option;
  mutable toggle_states : string option list;
  mutable active_tab_id : string option;
  mutable paste_burst : bool;
  mutable next_frame_delay_ms : int option;
  mutable will_interrupt : bool;
  mutable interrupt_key : string option;
  mutable queued_approvals : string list;
  mutable suggestion_request_id : string option;
  mutable suggestion : string option;
  mutable vim_insert : bool;
  mutable tick_count : int;
  mutable tick_needs_redraw : bool;
  mutable sign_in_target : string option;
}

let view_new ?view_id ?(presentation = Inline) () =
  { view_id; presentation; complete = false; completion = None;
    dismiss_after_child_accept = false; search_query = None;
    selected_index = None; toggle_states = [];
    active_tab_id = None; paste_burst = false;
    next_frame_delay_ms = None; will_interrupt = false;
    interrupt_key = None; queued_approvals = [];
    suggestion_request_id = None; suggestion = None;
    vim_insert = false; tick_count = 0; tick_needs_redraw = false;
    sign_in_target = None }

type status_indicator = {
  mutable header : string;
  mutable details : string option;
  mutable details_capitalization : string;
  mutable details_max_lines : int;
  mutable interrupt_hint_visible : bool;
  mutable interrupt_binding : string option;
  mutable inline_message : string option;
  mutable hook_message : string option;
  mutable animations_enabled : bool;
  mutable effects : effects;
  mutable frame_count : int;
  mutable interrupted : bool;
}

type status_timer = {
  mutable elapsed_base_ms : int;
  mutable started_at_ms : int option;
  mutable display_started_at_ms : int option;
  mutable paused_at_ms : int option;
  mutable accumulated_pause_ms : int;
}

type pending_input_preview = {
  mutable queued_messages : string list;
  mutable pending_steers : string list;
  mutable rejected_steers : string list;
  mutable painted_steer_hint : bool;
}

type activation_key_guard = {
  guard_key : string;
  activated_at_ms : int;
  reported_repeats_only : bool;
  mutable guard_active : bool;
}

type effect =
  | Request_redraw
  | Request_redraw_in of int
  | Append_message_history_entry of string * string
  | Warn_no_thread_for_ctrl_c
  | Cancel_vim_count
  | Composer_delegate of string
  | Interrupt_turn

type bottom_pane = {
  composer : Sub.composer;
  mutable view_stack : view list;
  mutable drawn_sign_in : string option;
  mutable prompt_needs_redraw : bool;
  mutable key_chord_reset_requested : bool;
  mutable key_chord_pending : bool;
  mutable warnings_active_flag : bool;
  mutable suppress_warning_keep_repeat : bool;
  mutable view_transition_key_guard : activation_key_guard option;
  mutable questions_expanded : bool;
  mutable questions_next_frame_delay_ms : int option;
  mutable questions_paste_burst : bool;
  mutable delayed_approval_requests : delayed_approval_request list;
  mutable delayed_user_input : view option;
  mutable last_composer_activity_at_ms : int option;
  app_event_tx : int;
  frame_requester : int;
  mutable thread_id : string option;
  mutable has_input_focus : bool;
  enhanced_keys_supported : bool;
  disable_paste_burst : bool;
  mutable is_task_running : bool;
  mutable esc_backtrack_hint : bool;
  mutable animations_enabled : bool;
  mutable effects : effects;
  mutable status : status_indicator option;
  mutable hook_status_message : string option;
  mutable inline_banner : string option;
  mutable inline_banner_visible : bool;
  status_timer : status_timer;
  mutable unified_exec_processes : string list;
  pending_input_preview : pending_input_preview;
  mutable pending_thread_approvals : string list;
  mutable context_window_percent : int option;
  mutable context_window_used_tokens : int option;
  mutable keymap_hints : (string * string) list;
  mutable now_ms : int;
  mutable composer_flags : (string * bool) list;
  mutable composer_labels : (string * string option) list;
  mutable vim_enabled : bool;
  mutable vim_insert_mode : bool;
  mutable picker_usage_home : string option;
  mutable picker_usage : string list;
  mutable voice_strip : string option;
  mutable history_metadata : (string * int * int) option;
  mutable image_paste_reservation : (string * bool) option;
  mutable custom_footer_height : int option;
  mutable footer_flash_delay_ms : int option;
  mutable effects_out : effect list;
}

let record pane effect =
  pane.effects_out <- pane.effects_out @ [ effect ]

let take_effects pane =
  let effects = pane.effects_out in
  pane.effects_out <- [];
  effects

let request_redraw pane = record pane Request_redraw

let request_redraw_in pane delay_ms =
  record pane (Request_redraw_in delay_ms)

let delegate pane name = record pane (Composer_delegate name)

let set_flag pane name value =
  pane.composer_flags <-
    (name, value)
    :: List.remove_assoc name pane.composer_flags

let flag pane name =
  match List.assoc_opt name pane.composer_flags with
  | Some value -> value
  | None -> false

let set_label pane name value =
  pane.composer_labels <-
    (name, value)
    :: List.remove_assoc name pane.composer_labels

let label pane name =
  match List.assoc_opt name pane.composer_labels with
  | Some value -> value
  | None -> None

let active_view pane =
  match List.rev pane.view_stack with
  | view :: _ -> Some view
  | [] -> None

let active_view_id pane =
  match active_view pane with
  | Some view -> view.view_id
  | None -> None

let has_active_view pane =
  pane.warnings_active_flag || pane.view_stack <> []

let has_delayed_prompt pane =
  pane.delayed_user_input <> None
  || pane.delayed_approval_requests <> []

(* ---- construction ---- *)

let set_picker_usage_home pane ~codex_home ~load_usage =
  pane.picker_usage_home <- Some codex_home;
  pane.picker_usage <- load_usage codex_home;
  delegate pane "set_picker_usage_home"

let new_with_composer_config params config =
  let composer =
    { (Sub.composer_default ()) with Sub.config = config }
  in
  composer.Sub.placeholder_text <- params.placeholder_text;
  composer.Sub.has_focus <- params.has_input_focus;
  composer.Sub.disable_paste_burst <- params.disable_paste_burst;
  composer.Sub.skills <- params.skills;
  { composer;
    view_stack = [];
    drawn_sign_in = None;
    prompt_needs_redraw = false;
    key_chord_reset_requested = false;
    key_chord_pending = false;
    warnings_active_flag = false;
    suppress_warning_keep_repeat = false;
    view_transition_key_guard = None;
    questions_expanded = false;
    questions_next_frame_delay_ms = None;
    questions_paste_burst = false;
    delayed_approval_requests = [];
    delayed_user_input = None;
    last_composer_activity_at_ms = None;
    app_event_tx = params.app_event_tx;
    frame_requester = params.frame_requester;
    thread_id = None;
    has_input_focus = params.has_input_focus;
    enhanced_keys_supported = params.enhanced_keys_supported;
    disable_paste_burst = params.disable_paste_burst;
    is_task_running = false;
    esc_backtrack_hint = false;
    animations_enabled = params.animations_enabled;
    effects = params.effects;
    status = None;
    hook_status_message = None;
    inline_banner = None;
    inline_banner_visible = false;
    status_timer =
      { elapsed_base_ms = 0; started_at_ms = None;
        display_started_at_ms = None; paused_at_ms = None;
        accumulated_pause_ms = 0 };
    unified_exec_processes = [];
    pending_input_preview =
      { queued_messages = []; pending_steers = [];
        rejected_steers = []; painted_steer_hint = false };
    pending_thread_approvals = [];
    context_window_percent = None;
    context_window_used_tokens = None;
    keymap_hints = [];
    now_ms = 0;
    composer_flags = [];
    composer_labels = [];
    vim_enabled = false;
    vim_insert_mode = false;
    picker_usage_home = None;
    picker_usage = [];
    voice_strip = None;
    history_metadata = None;
    image_paste_reservation = None;
    custom_footer_height = None;
    footer_flash_delay_ms = None;
    effects_out = [] }

(* ---- composer catalog delegates ---- *)

let set_image_paste_enabled pane enabled =
  pane.composer.Sub.config.Catalog.image_paste_enabled <- enabled;
  delegate pane "set_image_paste_enabled";
  request_redraw pane

let set_motion_preferences pane animations_enabled effects =
  pane.animations_enabled <- animations_enabled;
  pane.effects <- effects;
  (match pane.status with
   | Some status ->
       status.animations_enabled <- animations_enabled;
       status.effects <- effects
   | None -> ());
  delegate pane "set_motion_preferences";
  request_redraw pane

(* Animation gate: animations && effects.effort, further
   gated by the stdout color level upstream; only a true
   return from the composer requests a redraw. *)
let set_active_reasoning_effort pane ~effort ~color_level_allows
    ~apply =
  let animate =
    pane.animations_enabled && pane.effects.effort
    && color_level_allows
  in
  if apply ~animate effort then request_redraw pane

let set_active_reasoning_effort_baseline pane ~effort ~apply =
  apply effort;
  delegate pane "set_active_reasoning_effort_baseline"

let set_connectors_snapshot pane snapshot =
  pane.composer.Sub.connectors <- Some snapshot;
  delegate pane "set_connectors_snapshot";
  request_redraw pane

let set_cloud_plugin_refresh pane refresh =
  pane.composer.Sub.refresh_cloud_plugins <- refresh;
  delegate pane "set_cloud_plugin_refresh"

let set_plugin_mentions pane plugins =
  pane.composer.Sub.plugins <- Some plugins;
  delegate pane "set_plugin_mentions";
  request_redraw pane

let enable_agents_navigation pane =
  set_flag pane "command_center_enabled" true;
  delegate pane "enable_agents_navigation"

let set_dot_command_enabled pane enabled =
  set_flag pane "dots_enabled" enabled;
  delegate pane "set_dot_command_enabled"

let enable_dot_images pane =
  set_flag pane "dot_images" true;
  pane.composer.Sub.config.Catalog.image_paste_enabled <- true;
  delegate pane "enable_dot_images"

let agents_navigation_hint_for pane =
  if flag pane "command_center_enabled" then
    List.assoc_opt "agents_navigation" pane.keymap_hints
  else None

let restart_open_search pane =
  delegate pane "restart_open_search"

let set_plugins_command_enabled pane enabled =
  pane.composer.Sub.plugins_command_enabled <- enabled;
  delegate pane "set_plugins_command_enabled";
  request_redraw pane

let set_mentions_v2_enabled pane enabled =
  pane.composer.Sub.mentions_v2_enabled <- enabled;
  delegate pane "set_mentions_v2_enabled";
  request_redraw pane

let take_mention_bindings pane =
  let bindings = Sub.snapshot_mention_bindings pane.composer in
  pane.composer.Sub.mention_bindings <- [];
  bindings

let take_recent_submission_mention_bindings pane =
  Sub.take_recent_submission_mention_bindings pane.composer

let record_pending_slash_command_history pane =
  Sub.record_pending_slash_command_history pane.composer

let transcript_shortcut_hint pane =
  List.assoc_opt "open_transcript" pane.keymap_hints

type pending_submission_state = {
  images_with_placeholders : Draft.local_image list;
  remote_image_urls : string list;
  recent_mention_bindings : Sub.mention_binding list;
  mention_bindings : Sub.mention_binding list;
}

(* Drain order is upstream order: recent images with
   placeholders, remote image urls, recent mention
   bindings, mention bindings. *)
let drain_pending_submission_state pane =
  let images_with_placeholders =
    Sub.take_recent_submission_images_with_placeholders
      pane.composer
  in
  let remote_image_urls =
    Draft.take_remote_image_urls pane.composer.Sub.attachments
  in
  let recent_mention_bindings =
    take_recent_submission_mention_bindings pane
  in
  let mention_bindings = take_mention_bindings pane in
  { images_with_placeholders; remote_image_urls;
    recent_mention_bindings; mention_bindings }

let set_collaboration_modes_enabled pane enabled =
  set_flag pane "collaboration_modes_enabled" enabled;
  delegate pane "set_collaboration_modes_enabled";
  request_redraw pane

let set_connectors_enabled pane enabled =
  pane.composer.Sub.connectors_enabled <- enabled;
  delegate pane "set_connectors_enabled"

let set_windows_degraded_sandbox_active pane active =
  set_flag pane "windows_degraded_sandbox_active" active;
  delegate pane "set_windows_degraded_sandbox_active";
  request_redraw pane

let set_collaboration_mode_indicator pane indicator =
  set_label pane "collaboration_mode_indicator" indicator;
  delegate pane "set_collaboration_mode_indicator";
  request_redraw pane

let set_goal_status_indicator pane indicator =
  set_label pane "goal_status_indicator" indicator;
  delegate pane "set_goal_status_indicator";
  request_redraw pane

let set_ide_context_active pane active =
  set_flag pane "ide_context_active" active;
  delegate pane "set_ide_context_active";
  request_redraw pane

let set_service_tier_commands_enabled pane enabled =
  set_flag pane "service_tier_commands_enabled" enabled;
  delegate pane "set_service_tier_commands_enabled";
  request_redraw pane

let set_model_commands pane ~description ~commands ~speeds =
  set_label pane "model_command_description" description;
  set_label pane "model_commands"
    (Some (String.concat "," commands));
  set_label pane "model_speeds" (Some speeds);
  delegate pane "set_model_commands";
  request_redraw pane

let set_voice_command_enabled pane enabled =
  set_flag pane "voice_command_enabled" enabled;
  delegate pane "set_voice_command_enabled";
  request_redraw pane

let set_side_conversation_active pane active =
  set_flag pane "side_conversation_active" active;
  delegate pane "set_side_conversation_active";
  request_redraw pane

let set_placeholder_text pane placeholder =
  Sub.set_placeholder_text pane.composer placeholder;
  delegate pane "set_placeholder_text";
  request_redraw pane

let set_vim_enabled pane enabled =
  pane.vim_enabled <- enabled;
  delegate pane "set_vim_enabled";
  if pane.questions_expanded then
    delegate pane "questions.set_vim_enabled";
  request_redraw pane

let toggle_vim_enabled pane =
  let enabled = not pane.vim_enabled in
  pane.vim_enabled <- enabled;
  delegate pane "toggle_vim_enabled";
  if pane.questions_expanded then
    delegate pane "questions.set_vim_enabled";
  request_redraw pane;
  enabled

(* ---- status widget and timer ---- *)

let status_widget pane = pane.status
let status_widget_mut pane = pane.status

let timer_elapsed_at timer now_ms =
  let running =
    match timer.started_at_ms with
    | None -> 0
    | Some started ->
        let end_ms =
          match timer.paused_at_ms with
          | Some paused -> paused
          | None -> now_ms
        in
        max 0 (end_ms - started - timer.accumulated_pause_ms)
  in
  timer.elapsed_base_ms + running

let status_elapsed pane =
  if pane.is_task_running then
    Some (timer_elapsed_at pane.status_timer pane.now_ms)
  else None

let reset_status_timer pane elapsed_ms =
  pane.status_timer.elapsed_base_ms <- elapsed_ms;
  pane.status_timer.started_at_ms <- Some pane.now_ms;
  pane.status_timer.paused_at_ms <- None;
  pane.status_timer.accumulated_pause_ms <- 0

let set_status_timer_origin pane started_at_ms =
  pane.status_timer.display_started_at_ms <- started_at_ms;
  request_redraw pane

let pause_status_timer_for_modal pane =
  if pane.status_timer.paused_at_ms = None then
    pane.status_timer.paused_at_ms <- Some pane.now_ms

let resume_status_timer_after_modal pane =
  (match pane.status_timer.paused_at_ms with
   | Some paused ->
       pane.status_timer.accumulated_pause_ms <-
         pane.status_timer.accumulated_pause_ms
         + max 0 (pane.now_ms - paused);
       pane.status_timer.paused_at_ms <- None
   | None -> ());
  request_redraw pane

let sync_status_inline_message pane =
  match pane.status with
  | Some status ->
      status.inline_message <-
        (match pane.unified_exec_processes with
         | [] -> None
         | processes ->
             Some
               (Printf.sprintf "%d background process%s"
                  (List.length processes)
                  (if List.length processes = 1 then "" else "es")));
      status.hook_message <- pane.hook_status_message
  | None -> ()

let new_status_indicator pane =
  { header = "Working"; details = None;
    details_capitalization = "default"; details_max_lines = 1;
    interrupt_hint_visible = false;
    interrupt_binding =
      List.assoc_opt "interrupt_turn" pane.keymap_hints;
    inline_message = None; hook_message = None;
    animations_enabled = pane.animations_enabled;
    effects = pane.effects; frame_count = 0; interrupted = false }

let hide_status_indicator pane =
  if pane.status <> None then begin
    pane.status <- None;
    request_redraw pane
  end

let ensure_status_indicator pane =
  if pane.status = None then begin
    pane.status <- Some (new_status_indicator pane);
    sync_status_inline_message pane;
    request_redraw pane
  end

let inactive_status_row pane =
  let row = new_status_indicator pane in
  row.interrupt_hint_visible <- false;
  (row, pane.status_timer)

let set_interrupt_hint_visible pane visible =
  match pane.status with
  | Some status ->
      status.interrupt_hint_visible <- visible;
      request_redraw pane
  | None -> ()

let update_status pane ~header ~details ~details_capitalization
    ~details_max_lines =
  match pane.status with
  | Some status ->
      status.header <- header;
      status.details <- details;
      status.details_capitalization <- details_capitalization;
      status.details_max_lines <- max 1 details_max_lines;
      request_redraw pane;
      true
  | None -> false

let status_indicator_visible pane = pane.status <> None

let set_persistent_turn pane persistent =
  set_flag pane "persistent_turn" persistent

let set_task_running pane running =
  let was_running = pane.is_task_running in
  pane.is_task_running <- running;
  pane.composer.Sub.is_task_running <- running;
  delegate pane "set_task_running";
  if running then begin
    if not was_running then begin
      reset_status_timer pane 0;
      if pane.status = None then
        pane.status <- Some (new_status_indicator pane);
      (match pane.status with
       | Some status ->
           status.interrupt_hint_visible <- true;
           status.interrupt_binding <-
             List.assoc_opt "interrupt_turn" pane.keymap_hints
       | None -> ());
      sync_status_inline_message pane;
      request_redraw pane
    end
  end
  else hide_status_indicator pane

let set_queue_submissions pane queue =
  pane.composer.Sub.queue_submissions <- queue;
  delegate pane "set_queue_submissions"

let set_context_window pane percent used_tokens =
  if pane.context_window_percent = percent
     && pane.context_window_used_tokens = used_tokens
  then ()
  else begin
    pane.context_window_percent <- percent;
    pane.context_window_used_tokens <- used_tokens;
    delegate pane "set_context_window";
    request_redraw pane
  end

let set_context_window_hidden pane hidden =
  set_flag pane "context_window_hidden" hidden;
  delegate pane "set_context_window_hidden";
  request_redraw pane

(* ---- view stack ---- *)

let set_composer_input_enabled pane enabled placeholder =
  if not enabled then begin
    pane.composer.Sub.vim_query_active <- false;
    pane.composer.Sub.history_search_active <- false;
    delegate pane "cancel_vim_search";
    delegate pane "cancel_history_search"
  end;
  pane.composer.Sub.input_enabled_flag <- enabled;
  pane.composer.Sub.input_disabled_placeholder <- placeholder;
  delegate pane "set_input_enabled";
  request_redraw pane

let on_active_view_complete pane =
  resume_status_timer_after_modal pane;
  set_composer_input_enabled pane true None

let on_view_stack_depth_decreased pane =
  pane.key_chord_reset_requested <- true;
  if pane.view_stack = [] then on_active_view_complete pane

let schedule_active_view_frame pane =
  (match pane.questions_next_frame_delay_ms with
   | Some delay -> request_redraw_in pane delay
   | None -> ());
  if pane.questions_paste_burst then
    request_redraw_in pane
      (Sub.recommended_paste_flush_delay ());
  let delay =
    match active_view pane with
    | Some view -> view.next_frame_delay_ms
    | None -> pane.footer_flash_delay_ms
  in
  match delay with
  | Some delay -> request_redraw_in pane delay
  | None -> ()

let push_view pane view =
  if pane.key_chord_pending then record pane Cancel_vim_count;
  pane.key_chord_reset_requested <- true;
  (* A prompt replacing a session decision must not consume
     its keys or reveal an armed destructive choice. *)
  if active_view_id pane = Some session_confirmation_view_id
  then begin
    (match List.rev pane.view_stack with
     | _ :: rest -> pane.view_stack <- List.rev rest
     | [] -> ());
    pane.prompt_needs_redraw <- true
  end;
  pane.view_stack <- pane.view_stack @ [ view ];
  schedule_active_view_frame pane;
  request_redraw pane

let pop_active_view_with_completion pane completion =
  match List.rev pane.view_stack with
  | [] -> ()
  | view :: rest ->
      pane.view_stack <- List.rev rest;
      if view.view_id = Some session_confirmation_view_id then
        pane.prompt_needs_redraw <- true;
      (match completion with
       | Some Accepted ->
           let rec pop_parents () =
             match List.rev pane.view_stack with
             | parent :: rest
               when parent.dismiss_after_child_accept ->
                 pane.view_stack <- List.rev rest;
                 pop_parents ()
             | _ -> ()
           in
           pop_parents ()
       | Some Cancelled ->
           (match active_view pane with
            | Some parent ->
                parent.dismiss_after_child_accept <- false
            | None -> ())
       | None -> ());
      on_view_stack_depth_decreased pane

let show_user_input_request pane modal =
  pause_status_timer_for_modal pane;
  set_composer_input_enabled pane false
    (Some "Answer the questions to continue.");
  push_view pane modal

(* ---- delayed prompts ---- *)

let prompt_delay_remaining pane now_ms =
  match pane.last_composer_activity_at_ms with
  | None -> None
  | Some last ->
      let delay = last + prompt_typing_idle_delay_ms - now_ms in
      if delay > 0 then Some delay else None

let record_composer_activity_at pane now_ms =
  pane.last_composer_activity_at_ms <- Some now_ms;
  if has_delayed_prompt pane then
    match prompt_delay_remaining pane now_ms with
    | Some delay -> request_redraw_in pane delay
    | None -> ()

let clear_delayed_prompts pane =
  pane.delayed_approval_requests <- [];
  pane.delayed_user_input <- None

let tick_delayed_question_at pane _now_ms =
  (* Keep the original timeout running even if typing
     never pauses. *)
  match pane.delayed_user_input with
  | Some question ->
      question.tick_count <- question.tick_count + 1;
      if question.complete then pane.delayed_user_input <- None
  | None -> ()

let maybe_show_delayed_prompts_at pane now_ms =
  tick_delayed_question_at pane now_ms;
  (* A leader can stay pending beyond the idle deadline. *)
  if pane.key_chord_pending && pane.delayed_user_input <> None
  then begin
    (match pane.delayed_user_input with
     | Some question ->
         (match question.next_frame_delay_ms with
          | Some delay -> request_redraw_in pane delay
          | None -> ())
     | None -> ());
    ()
  end
  else if not (has_delayed_prompt pane)
          || (pane.view_stack <> []
              && pane.delayed_user_input = None)
  then ()
  else
    match prompt_delay_remaining pane now_ms with
    | Some delay -> request_redraw_in pane delay
    | None ->
        (* Questions stay ahead of delayed approvals. *)
        (match pane.delayed_user_input with
         | Some request ->
             pane.delayed_user_input <- None;
             show_user_input_request pane request
         | None ->
             (match pane.delayed_approval_requests with
              | [] -> ()
              | first :: rest ->
                  pane.delayed_approval_requests <- [];
                  let modal = view_new () in
                  (* ApprovalOverlay advances its queue with
                     pop(); enqueueing the rest from the back
                     preserves FIFO display order, which is
                     [rest] in original order here. *)
                  modal.queued_approvals <-
                    List.map (fun d -> d.request) rest;
                  ignore first;
                  pause_status_timer_for_modal pane;
                  push_view pane modal))

let tick_active_view pane _now_ms =
  match active_view pane with
  | None -> ()
  | Some view ->
      view.tick_count <- view.tick_count + 1;
      let needs_redraw = view.tick_needs_redraw in
      view.tick_needs_redraw <- false;
      let complete = view.complete in
      if complete then
        pop_active_view_with_completion pane view.completion;
      if needs_redraw || complete then begin
        pane.key_chord_reset_requested <- true;
        request_redraw pane
      end

let pre_draw_tick_at pane now_ms =
  pane.now_ms <- now_ms;
  Sub.sync_popups pane.composer;
  maybe_show_delayed_prompts_at pane now_ms;
  (match pane.status with
   | Some status -> status.frame_count <- status.frame_count + 1
   | None -> ());
  tick_active_view pane now_ms;
  schedule_active_view_frame pane

(* ---- composer accessors ---- *)

let set_composer_text_with_mention_bindings pane text elements
    local_image_paths mention_bindings command_prefix =
  Sub.set_text_content_with_command_prefix pane.composer text
    elements local_image_paths mention_bindings command_prefix;
  Sub.move_cursor_to_end pane.composer;
  request_redraw pane

let clear_composer_for_ctrl_c pane =
  let text = Sub.current_text pane.composer in
  if text <> "" then begin
    Sub.set_text_content pane.composer "" [] [];
    match pane.thread_id with
    | Some thread_id ->
        record pane (Append_message_history_entry (thread_id, text))
    | None -> record pane Warn_no_thread_for_ctrl_c
  end;
  request_redraw pane

let composer_cursor pane = Sub.current_cursor pane.composer

let composer_text_elements pane =
  Sub.current_text_elements pane.composer

let composer_local_images pane =
  pane.composer.Sub.attachments.Draft.local_images

let composer_local_image_paths pane =
  List.map
    (fun (img : Draft.local_image) -> img.Draft.path)
    (composer_local_images pane)

let composer_draft_preview pane =
  (pane.composer.Sub.placeholder_text,
   pane.composer.Sub.textarea)

let composer_input_enabled pane =
  Sub.input_enabled pane.composer

let composer_pending_pastes pane =
  (Sub.snapshot_draft pane.composer).Sub.pending_pastes

let set_voice_strip pane state =
  pane.voice_strip <- state;
  delegate pane "set_voice_strip";
  request_redraw pane

let set_composer_pending_pastes pane pending_pastes =
  Sub.set_pending_pastes pane.composer pending_pastes;
  delegate pane "set_pending_pastes";
  request_redraw pane
