(* ChatWidget config-panel entry points, image submission,
   transcript bookkeeping and input-receipt surface.
   Upstream: chatwidget/config_panel.rs (10 residual
   declarations), image_submission.rs (10), transcript.rs
   (10) and input_receipts.rs (9) non-test bodies at
   52baeae.  Host widget/queue effects are explicit plans;
   routing order, limits and wording follow upstream.
   ococ overlap: tui_dialog/tui_message shapes registered
   only; config, image, transcript and receipt policy are
   codex surface. *)

(* ---- config_panel.rs ---- *)

type config_editor =
  | Model_providers
  | Reasoning_summary
  | Theme
  | Effects
  | Status_line
  | Terminal_title
  | Keyboard
  | Mouse_scroll_speed
  | Session_picker_layout
  | Resume_directory
  | Copy_on_select
  | Right_click_paste
  | Notification_condition

type config_open_effect =
  | Show_config_panel
  | Show_provider_loading
  | Send_provider_load_event
  | Show_reasoning_summary
  | Open_theme_picker
  | Show_effects
  | Open_status_line_setup
  | Open_terminal_title_setup
  | Open_keymap_picker
  | Show_mouse_scroll_speed
  | Show_session_picker_layout
  | Show_resume_directory
  | Show_copy_on_select
  | Show_right_click_paste
  | Show_notification_condition
  | Suppress_activation_key
  | Config_editor_opened
  | Editor_open_failed of string

let open_config_panel = [ Show_config_panel ]

let reasoning_summary_unavailable = "Reasoning summary is unavailable."

(* open_config_editor routing; a missing reasoning summary
   fails open with the notice, and every successful handoff
   suppresses the activation key until release. *)
let open_config_editor editor ~reasoning_summary_present
    ~has_activation =
  let effects =
    match editor with
    | Model_providers -> [ Show_provider_loading; Send_provider_load_event ]
    | Reasoning_summary ->
        if reasoning_summary_present then [ Show_reasoning_summary ]
        else [ Editor_open_failed reasoning_summary_unavailable ]
    | Theme -> [ Open_theme_picker ]
    | Effects -> [ Show_effects ]
    | Status_line -> [ Open_status_line_setup ]
    | Terminal_title -> [ Open_terminal_title_setup ]
    | Keyboard -> [ Open_keymap_picker ]
    | Mouse_scroll_speed -> [ Show_mouse_scroll_speed ]
    | Session_picker_layout -> [ Show_session_picker_layout ]
    | Resume_directory -> [ Show_resume_directory ]
    | Copy_on_select -> [ Show_copy_on_select ]
    | Right_click_paste -> [ Show_right_click_paste ]
    | Notification_condition -> [ Show_notification_condition ]
  in
  effects
  @ (if has_activation then [ Suppress_activation_key ] else [])
  @ [ Config_editor_opened ]

let interrupt_config_editor_transition =
  [ `Interrupt_config_editor_transition ]

type config_toggle =
  | Animations
  | Composer_stars
  | Paste_detection
  | Status_line_colors
  | Automatic_recaps
  | Auto_close_command_center
  | Collapse_turn_details
  | Copy_on_select_clear_selection
  | Notifications
  | Start_in_vim_mode
  | Tips

type preference_effect =
  | Adopt_preference
  | Set_motion_preferences
  | Stop_ineligible_sparkle
  | Select_sparkle_model
  | Set_disable_paste_burst of bool
  | Clear_status_line_color_override
  | Set_pet_animations of bool

(* apply_config_preference: adopt first, then live-apply the
   toggle's side effects. *)
let apply_config_preference toggle ~disable_paste_burst
    ~animations ~has_ambient_pet =
  [ Adopt_preference ]
  @ (match toggle with
     | Animations | Composer_stars ->
         [ Set_motion_preferences; Stop_ineligible_sparkle;
           Select_sparkle_model ]
     | Paste_detection ->
         [ Set_disable_paste_burst
             (match disable_paste_burst with
              | Some disabled -> disabled
              | None -> false) ]
     | Status_line_colors -> [ Clear_status_line_color_override ]
     | Automatic_recaps | Auto_close_command_center
     | Collapse_turn_details | Copy_on_select_clear_selection
     | Notifications | Start_in_vim_mode | Tips ->
         [])
  @ (if toggle = Animations && has_ambient_pet then
       [ Set_pet_animations animations ]
     else [])

let observe_config_editor_transition_key_event =
  [ `Observe_transition_key ]

let effects_view_id = "config-effects"

(* refresh_config_panel_after_effective_save: complete the
   saved Effects toggle (Animations 0, ComposerStars 1)
   without discarding newer queued choices. *)
let refresh_after_effective_save toggle =
  match toggle with
  | Some Animations -> [ `Complete_effects_toggle 0 ]
  | Some Composer_stars -> [ `Complete_effects_toggle 1 ]
  | _ -> []

(* refresh_config_panel_with_effects_state: panel update and
   effects-view replacement OR together; notice overrides
   the effects subtitle; selection index is preserved. *)
let refresh_config_panel ~panel_updated ~effects_selected
    ~effects_updated =
  panel_updated || (effects_selected && effects_updated)

let reasoning_summary_status_error =
  "Reconnect or update the connected server to change this setting"

(* report_config_save_error / config_editor_open_failed:
   error message plus panel refresh carrying the notice. *)
let report_config_save_error message =
  [ `Add_error_message message; `Refresh_panel (Some message) ]

let config_editor_open_failed message =
  [ `Config_editor_opened; `Add_error_message message;
    `Refresh_panel (Some message) ]

(* ---- image_submission.rs ---- *)

(* IMAGE_PREPARATION: preparation is serialized so canceled
   decodes cannot pile up across retries or thread switches. *)
let image_preparation_serialized = true

type pending_image_submission = {
  submission_id : string;
  message : string;
  source : string;
}

(* Leave headroom below the WebSocket server's 64 MiB limit. *)
let max_image_bytes = 32 * 1024 * 1024

let image_too_large_error =
  "image attachments exceed the 32 MiB transport limit"

(* prepare_image_submission plan: biased select lets a
   dropped receiver cancel before the permit is taken. *)
let prepare_image_submission_effects =
  [ `Spawn_worker; `Await_permit_or_cancel; `Refresh_preview;
    `Request_redraw ]

let prepare_images_failed error = "Failed to prepare images: " ^ error
let prepare_image_failed path error =
  "Failed to prepare image: " ^ path ^ ": " ^ error

(* prepare_images budget: remote URL bytes count first; each
   local file must fit remaining/4*3 before snapshotting
   (base64 inflates by 4/3), then its inline URL length is
   deducted.  Source pixels are preserved (detail Original),
   detail cleared on the prepared input. *)
let prepare_image_budget ~remote_bytes ~file_sizes ~inline_lengths =
  let remaining = ref (max 0 (max_image_bytes - remote_bytes)) in
  let rec go sizes lengths =
    match (sizes, lengths) with
    | [], [] -> Ok !remaining
    | size :: sizes, length :: lengths ->
        if size > !remaining / 4 * 3 then Error image_too_large_error
        else if length > !remaining then Error image_too_large_error
        else begin
          remaining := !remaining - length;
          go sizes lengths
        end
    | _ -> Error image_too_large_error
  in
  go file_sizes inline_lengths

type images_prepared_decision =
  | Ignore_retired
  | Submit_prepared
  | Restore_with_error of string

(* on_images_prepared: worker notifications from a retired
   submission are ignored; rejection recovers the queue. *)
let on_images_prepared ~pending_id ~prepared_id ~result =
  if pending_id <> Some prepared_id then Ignore_retired
  else
    match result with
    | Ok _ -> Submit_prepared
    | Error error -> Restore_with_error error

let submit_recovered_queue ~accepted ~has_queued_follow_ups ~recovered =
  recovered || ((not accepted) && has_queued_follow_ups)

(* hold_cloud_input *)
let hold_cloud_input =
  [ `Clear_pending_cloud_status; `Mark_stream_disconnected;
    `Requeue_image_submission ]

(* requeue_image_submission: prepared images only ride along
   when the stream is disconnected and already ready. *)
let requeue_prepared_images ~stream_disconnected ~result_ready =
  stream_disconnected && result_ready

(* cancel_image_submission restores the draft. *)
let cancel_image_submission ~pending_present =
  if pending_present then
    (true, [ `Restore_submission; `Refresh_preview; `Request_redraw ])
  else (false, [])

(* restore_image_submission: shell escape disallowed on
   retry. *)
let restore_image_submission ~has_queued_follow_ups ~recovered =
  (recovered || has_queued_follow_ups, `No_shell_escape)

(* ---- transcript.rs ---- *)

type active_cell_layout_cache_key = {
  cell_identity : int;
  revision : int;
  width : int;
  render_mode : string;
  syntax_theme_revision : int;
}

(* Semantic and actual wrapped heights are retained
   independently; desired height cannot substitute for the
   rendered row count anchoring overflow to the bottom. *)
type active_cell_layout_cache = {
  key : active_cell_layout_cache_key;
  desired_height : int option;
  rendered_height : int option;
}

(* ReplayedCloudItems: unfinished source and reply order
   within a turn; live prompts have no reply order. *)
type replayed_cloud_items = (string * (string option * int)) list

type pending_mcp_call = {
  turn_id : string;
  group_present : bool;
  deferred_progress : string option;
}

type transcript_state = {
  active_cell_present : bool;
  pending_command_rows : string list;
  missing_command_result : bool;
  getting_started_present : bool;
  dynamic_calls : string list;
  mcp_calls : (string * pending_mcp_call) list;
  active_cell_revision : int;
  active_cell_layout : active_cell_layout_cache option;
  last_agent_markdown : string option;
  last_agent_source : string option;
  last_agent_copy_item : (string * string) option;
  last_completed_agent_message : (string * string) option;
  replayed_cloud_text : (string * replayed_cloud_items) list option;
  optimistic_cloud_prompts : string list;
  legacy_prompt_ids : (string * string) list;
  cloud_prompt_id : string option;
  recovered_cloud_partials : (string * string) list;
  recording_finished_cloud_text : bool;
  recovering_cloud_prompt : bool;
  recording_historical_order : int option;
  active_streamed_agent_message : (string * string) option;
  file_environments : ((string * string) * string) list;
  last_flushed_agent_message : (string * string) option;
  latest_proposed_plan_markdown : string option;
  response_order : int;
  older_response_order : int;
  historical_copy_order : int option;
  committed_turn_response : (int * string) option;
  saw_plan_update_this_turn : bool;
  saw_plan_item_this_turn : bool;
  last_plan_progress : (int * int) option;
  plan_delta_buffer : string;
  plan_item_active : bool;
}

let transcript_state_default =
  { active_cell_present = false; pending_command_rows = [];
    missing_command_result = false; getting_started_present = false;
    dynamic_calls = []; mcp_calls = []; active_cell_revision = 0;
    active_cell_layout = None; last_agent_markdown = None;
    last_agent_source = None; last_agent_copy_item = None;
    last_completed_agent_message = None; replayed_cloud_text = None;
    optimistic_cloud_prompts = []; legacy_prompt_ids = [];
    cloud_prompt_id = None; recovered_cloud_partials = [];
    recording_finished_cloud_text = false;
    recovering_cloud_prompt = false; recording_historical_order = None;
    active_streamed_agent_message = None; file_environments = [];
    last_flushed_agent_message = None;
    latest_proposed_plan_markdown = None; response_order = 0;
    older_response_order = 0; historical_copy_order = None;
    committed_turn_response = None; saw_plan_update_this_turn = false;
    saw_plan_item_this_turn = false; last_plan_progress = None;
    plan_delta_buffer = ""; plan_item_active = false }

let cloud_item state turn item =
  match state.replayed_cloud_text with
  | None -> None
  | Some turns ->
      (match List.assoc_opt turn turns with
       | None -> None
       | Some items -> List.assoc_opt item items)

let unfinished_cloud_source state turn item =
  match cloud_item state turn item with
  | Some (source, _) -> source
  | None -> None

(* has_replayed_cloud_text: finished entries store no
   partial source. *)
let has_replayed_cloud_text state turn item =
  match cloud_item state turn item with
  | Some (None, _) -> true
  | _ -> false

(* bump_active_cell_revision wraps; wraparound would need
   2^64 bumps and at worst collides once. *)
let bump_active_cell_revision state =
  { state with
    active_cell_revision = state.active_cell_revision + 1;
    active_cell_layout = None }

(* take_active_cell invalidates layout before the address can
   be reused. *)
let take_active_cell state =
  if state.active_cell_present then
    ( { state with active_cell_present = false;
                   active_cell_layout = None },
      true )
  else (state, false)

(* record_agent_markdown: followup labels applied to the
   copy text; raw source kept for exact block copying. *)
let record_agent_markdown state ~markdown ~source ~followup_labels =
  let markdown = followup_labels markdown in
  { state with
    last_agent_markdown = Some markdown;
    last_agent_source = Some source;
    last_agent_copy_item = None;
    historical_copy_order = None;
    committed_turn_response = Some (state.response_order, markdown) }

let reset_copy_history state =
  { state with
    last_agent_markdown = None; last_agent_source = None;
    last_agent_copy_item = None; historical_copy_order = None;
    committed_turn_response = None }

let reset_turn_flags state =
  { state with
    committed_turn_response = None;
    last_completed_agent_message = None;
    active_streamed_agent_message = None;
    file_environments = [];
    last_flushed_agent_message = None;
    saw_plan_update_this_turn = false;
    saw_plan_item_this_turn = false;
    latest_proposed_plan_markdown = None;
    plan_delta_buffer = "";
    plan_item_active = false }

(* ---- input_receipts.rs ---- *)

(* has_undispatched_input *)
let has_undispatched_input awaiting =
  List.exists (fun (_, receipt) -> receipt = None) awaiting

(* accept_user_turn_dispatch: remove by client id and set
   the receipt exactly once. *)
let accept_user_turn_dispatch awaiting client_id =
  let rec go before = function
    | [] -> (awaiting, false)
    | (id, receipt) :: rest when id = client_id ->
        (List.rev before @ rest, receipt = None)
    | entry :: rest -> go (entry :: before) rest
  in
  go [] awaiting

type admission =
  | Started of string
  | Steered of string
  | Start_response of string
  | Queued_admission of string
  | Duplicate

(* user_message_admitted turn tracking gate: StartResponse
   only counts in Cloud mode; a running turn with the same
   id is not re-admitted. *)
let admitted_turn_updates ~admission ~cloud_mode ~agent_turn_running
    ~last_turn_id =
  match admission with
  | Started turn_id | Steered turn_id | Start_response turn_id ->
      let start_response_ok =
        match admission with
        | Start_response _ -> cloud_mode
        | _ -> true
      in
      start_response_ok
      && ((not agent_turn_running) || last_turn_id <> Some turn_id)
  | Queued_admission _ | Duplicate -> false

type admission_effect =
  | Record_safety_buffering_turn
  | Enqueue_rejected_steer
  | Show_admission_error of string
  | Display_pending_steer
  | Hold_unconfirmed
  | Mark_pending_steer_admitted
  | Push_pending_steer
  | Clear_pending_start

let admission_effects admission ~rejected_steer_enqueued
    ~pending_steer_present ~submitted_present ~pending_is_client =
  match admission with
  | Start_response _ -> [ Record_safety_buffering_turn ]
  | Queued_admission message ->
      if rejected_steer_enqueued then [ Enqueue_rejected_steer ]
      else [ Show_admission_error message ]
  | Started _ ->
      (if pending_steer_present then [ Display_pending_steer ] else [])
      @ [ Record_safety_buffering_turn ]
  | Duplicate ->
      (* A duplicate identifies the message, but only its
         history event confirms whether a steer committed. *)
      [ Hold_unconfirmed ]
  | Steered _ ->
      (if pending_steer_present then [ Mark_pending_steer_admitted ]
       else if submitted_present then [ Push_pending_steer ]
       else [])
      @ (if pending_is_client then [ Clear_pending_start ] else [])

(* take_submitted_message delegates to the input queue with
   the safety-buffering prompt/source. *)
let take_submitted_message submitted client_id =
  List.assoc_opt client_id submitted

(* hold_unconfirmed_user_message: a later echo confirms the
   prompt but cannot rule out a missed interruption. *)
let hold_unconfirmed_recovered ~cloud_mode ~pending_start
    ~has_queued_follow_ups ~recovered =
  recovered
  || (cloud_mode && pending_start && has_queued_follow_ups)

let is_pending_startup_prompt ~source_is_startup ~pending_client_id
    client_id =
  source_is_startup && pending_client_id = Some client_id

(* requeue_startup_prompt: a permanent loss can move the
   pending prompt into the paused queue before its definitive
   pre-admission rejection arrives. *)
let requeue_startup_prompt ~is_pending ~front_unconfirmed_id
    ~recovering ~queued =
  if is_pending && front_unconfirmed_id then `Retarget_front
  else if recovering && queued then `Queued
  else `Not_queued

(* queue_submitted_message pushes front with its history
   record, refreshes preview and task state. *)
let queue_submitted_effects =
  [ `Push_front_message; `Push_front_history; `Refresh_preview;
    `Update_task_running ]

type restore_rejected_decision =
  | Queue_unsent_literal
  | Restore_composer_no_shell
  | Error_only

(* restore_rejected_user_message: Cloud with a non-empty
   composer queues unsent as a literal; otherwise the draft
   restores with NO_SHELL (a rejected model turn is not a
   shell command on retry). *)
let restore_rejected_user_message ~cloud_mode ~composer_empty
    ~queued ~submitted_present =
  if cloud_mode && not composer_empty && queued then
    Queue_unsent_literal
  else if submitted_present then Restore_composer_no_shell
  else Error_only
