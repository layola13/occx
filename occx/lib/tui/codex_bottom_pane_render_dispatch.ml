(* Bottom pane selection-view replacement, dismissal,
   pending previews, interrupt routing, clipboard/history
   delegates and the renderable layout plan.
   Upstream: bottom_pane/mod.rs lines 1706-3052 (53 of
   the 136 residual declarations; core state lives in
   Codex_bottom_pane_view_stack) at 52baeae.
   Upstream name: ChatComposerPresentation.
   Painting is an ordered layout plan (flex rows) the host
   walks; view widgets are Stack.view records.  ococ
   overlap: lib/tui_input.ml overlay replacement; the
   status-row/status-view flex, steer-status wrapping and
   popup-placement demotion are codex. *)

module Stack = Codex_bottom_pane_view_stack
module Sub = Codex_composer_draft_submission
module Draft = Codex_composer_draft_attachments

(* Re-exported core entry points whose upstream bodies sit
   in this half of mod.rs. *)
let show_user_input_request = Stack.show_user_input_request
let on_active_view_complete = Stack.on_active_view_complete
let pause_status_timer_for_modal =
  Stack.pause_status_timer_for_modal
let resume_status_timer_after_modal =
  Stack.resume_status_timer_after_modal
let request_redraw_in = Stack.request_redraw_in
let sync_status_inline_message =
  Stack.sync_status_inline_message
let active_view_id = Stack.active_view_id

(* ---- selection views ---- *)

type selection_item = {
  label : string;
  mutable secondary_action_key : string option;
}

type selection_view_params = {
  items : selection_item list;
  allow_cancel : bool;
  mutable footer_hint : string option;
  is_searchable : bool;
  view_id : string option;
}

(* Configured list actions take precedence over optional
   row shortcuts; the standard popup hint is replaced by
   the keymap picker hint, or dropped when cancel is not
   allowed. *)
let apply_standard_popup_hint _pane params ~list_action_for
    ~standard_hint ~picker_hint =
  List.iter
    (fun item ->
      match item.secondary_action_key with
      | Some key when list_action_for key <> None ->
          item.secondary_action_key <- None
      | _ -> ())
    params.items;
  if not params.allow_cancel then begin
    if params.footer_hint = None
       || params.footer_hint = Some standard_hint
    then params.footer_hint <- None
  end
  else if params.footer_hint = None
          || params.footer_hint = Some standard_hint
  then params.footer_hint <- Some picker_hint

let selection_view_of_params params =
  let view = Stack.view_new ?view_id:params.view_id () in
  view.Stack.selected_index <- Some 0;
  view

let replace_selection_view_if_active pane view_id params
    ~list_action_for ~standard_hint ~picker_hint =
  let is_match =
    match Stack.active_view pane with
    | Some view -> view.Stack.view_id = Some view_id
    | None -> false
  in
  if not is_match then false
  else begin
    let search_query =
      if params.is_searchable then
        match Stack.active_view pane with
        | Some view -> view.Stack.search_query
        | None -> None
      else None
    in
    (match List.rev pane.Stack.view_stack with
     | _ :: rest -> pane.Stack.view_stack <- List.rev rest
     | [] -> ());
    apply_standard_popup_hint pane params ~list_action_for
      ~standard_hint ~picker_hint;
    let view = selection_view_of_params params in
    view.Stack.search_query <- search_query;
    Stack.push_view pane view;
    true
  end

let rposition_view pane view_id =
  let rec go index = function
    | [] -> None
    | view :: rest ->
        (match go (index + 1) rest with
         | Some found -> Some found
         | None ->
             if view.Stack.view_id = Some view_id then Some index
             else None)
  in
  go 0 pane.Stack.view_stack

let replace_at pane index view =
  pane.Stack.view_stack <-
    List.mapi
      (fun i existing -> if i = index then view else existing)
      pane.Stack.view_stack

let remove_at pane index =
  pane.Stack.view_stack <-
    List.filteri (fun i _ -> i <> index) pane.Stack.view_stack

let replace_view_if_present pane view_id view =
  match rposition_view pane view_id with
  | Some index ->
      replace_at pane index view;
      Stack.request_redraw pane
  | None -> ()

let replace_active_views_with_selection_view pane view_ids
    params ~list_action_for ~standard_hint ~picker_hint =
  let top_matches () =
    match Stack.active_view pane with
    | Some view ->
        (match view.Stack.view_id with
         | Some id -> List.mem id view_ids
         | None -> false)
    | None -> false
  in
  if not (top_matches ()) then false
  else begin
    while top_matches () do
      match List.rev pane.Stack.view_stack with
      | _ :: rest -> pane.Stack.view_stack <- List.rev rest
      | [] -> ()
    done;
    apply_standard_popup_hint pane params ~list_action_for
      ~standard_hint ~picker_hint;
    Stack.push_view pane (selection_view_of_params params);
    true
  end

let active_view_matching pane view_id =
  match Stack.active_view pane with
  | Some view when view.Stack.view_id = Some view_id -> Some view
  | _ -> None

let selection_toggle_states_for_active_view pane view_id =
  match active_view_matching pane view_id with
  | Some view -> Some view.Stack.toggle_states
  | None -> None

let complete_selection_toggle_for_active_view pane view_id index =
  match active_view_matching pane view_id with
  | Some view ->
      view.Stack.toggle_states <-
        List.mapi
          (fun i state ->
            if i = index then Some "complete" else state)
          view.Stack.toggle_states
  | None -> ()

let active_tab_id_for_active_view pane view_id =
  match active_view_matching pane view_id with
  | Some view -> view.Stack.active_tab_id
  | None -> None

(* Forward a suggestion to its matching prompt, even
   beneath another view; newest match wins. *)
let apply_text_suggestion pane request_id suggestion =
  let changed = ref false in
  List.iter
    (fun view ->
      if not !changed
         && view.Stack.suggestion_request_id = Some request_id
      then begin
        view.Stack.suggestion <- suggestion;
        changed := true
      end)
    (List.rev pane.Stack.view_stack);
  if !changed then Stack.request_redraw pane;
  !changed

let dismiss_active_view_if_id pane view_id =
  match Stack.active_view pane with
  | Some view when view.Stack.view_id = Some view_id ->
      pane.Stack.key_chord_reset_requested <- true;
      (match List.rev pane.Stack.view_stack with
       | _ :: rest -> pane.Stack.view_stack <- List.rev rest
       | [] -> ());
      Stack.request_redraw pane;
      true
  | _ -> false

(* Dismiss the newest matching view without disturbing
   views stacked above it. *)
let dismiss_view_by_id pane view_id =
  match rposition_view pane view_id with
  | None -> false
  | Some index ->
      let removed_active =
        index + 1 = List.length pane.Stack.view_stack
      in
      remove_at pane index;
      if removed_active then begin
        pane.Stack.key_chord_reset_requested <- true;
        Stack.schedule_active_view_frame pane
      end;
      Stack.request_redraw pane;
      true

(* ---- pending previews and status sync ---- *)

let set_pending_input_preview pane queued pending_steers
    rejected_steers =
  pane.Stack.pending_input_preview.Stack.pending_steers <-
    pending_steers;
  pane.Stack.pending_input_preview.Stack.rejected_steers <-
    rejected_steers;
  pane.Stack.pending_input_preview.Stack.queued_messages <-
    queued;
  Stack.request_redraw pane

let set_unified_exec_processes pane processes =
  if pane.Stack.unified_exec_processes <> processes then begin
    pane.Stack.unified_exec_processes <- processes;
    sync_status_inline_message pane;
    Stack.request_redraw pane
  end

let set_hook_status_message pane message =
  if pane.Stack.hook_status_message = message then ()
  else begin
    pane.Stack.hook_status_message <- message;
    if message <> None && pane.Stack.status = None
       && pane.Stack.is_task_running
    then Stack.ensure_status_indicator pane
    else begin
      sync_status_inline_message pane;
      Stack.request_redraw pane
    end
  end

let composer_should_handle_vim_insert_escape pane key =
  pane.Stack.vim_enabled && pane.Stack.vim_insert_mode
  && key = "esc"

let take_painted_steer_hint pane =
  let painted =
    pane.Stack.pending_input_preview.Stack.painted_steer_hint
  in
  pane.Stack.pending_input_preview.Stack.painted_steer_hint <-
    false;
  painted

let should_interrupt_running_task pane key
    ~interrupt_pressed ~shortcut_overlay_visible
    ~is_agent_command ~no_modal_or_popup_active =
  interrupt_pressed
  && not (shortcut_overlay_visible && key = "esc")
  && pane.Stack.is_task_running
  && not (key = "esc" && is_agent_command)
  && no_modal_or_popup_active
  && not (composer_should_handle_vim_insert_escape pane key)

let has_centered_view pane =
  match Stack.active_view pane with
  | Some view -> view.Stack.presentation = Stack.Centered
  | None -> false

let active_view_will_interrupt_turn_on_key_event pane key =
  pane.Stack.is_task_running
  &&
  match Stack.active_view pane with
  | Some view ->
      view.Stack.will_interrupt
      && view.Stack.interrupt_key = Some key
  | None -> false

let finish_composer_copy pane completion visible ~finish =
  let current = visible && not (Stack.has_active_view pane) in
  finish completion current

(* ---- showing views and prompts ---- *)

let show_view pane view = Stack.push_view pane view

let consume_view_transition_key pane key kind =
  match pane.Stack.view_transition_key_guard with
  | None -> false
  | Some guard ->
      if not guard.Stack.guard_active then begin
        pane.Stack.view_transition_key_guard <- None;
        false
      end
      else if key <> guard.Stack.guard_key then false
      else begin
        (match kind with
         | `Release -> guard.Stack.guard_active <- false
         | `Press | `Repeat -> ());
        if not guard.Stack.guard_active then
          pane.Stack.view_transition_key_guard <- None;
        true
      end

let show_text_prompt pane view =
  Stack.delegate pane "set_keymap_bindings";
  if pane.Stack.vim_enabled then view.Stack.vim_insert <- true;
  Stack.push_view pane view

let push_user_input_request pane request_id
    ~starts_with_options ~try_consume_top
    ~try_consume_delayed =
  let consumed_by_top =
    match Stack.active_view pane with
    | Some _ -> try_consume_top request_id
    | None -> false
  in
  if consumed_by_top then Stack.request_redraw pane
  else
    match pane.Stack.delayed_user_input with
    | Some _ ->
        ignore (try_consume_delayed request_id);
        Stack.maybe_show_delayed_prompts_at pane pane.Stack.now_ms
    | None ->
        let modal = Stack.view_new () in
        modal.Stack.suggestion_request_id <- Some request_id;
        if starts_with_options
           && (pane.Stack.key_chord_pending
               || Stack.prompt_delay_remaining pane
                    pane.Stack.now_ms
                  <> None)
        then begin
          pane.Stack.delayed_user_input <- Some modal;
          Stack.maybe_show_delayed_prompts_at pane
            pane.Stack.now_ms
        end
        else show_user_input_request pane modal

let set_history_metadata pane thread_id log_id entry_count =
  pane.Stack.thread_id <- Some thread_id;
  pane.Stack.history_metadata <-
    Some (thread_id, log_id, entry_count);
  Stack.delegate pane "set_history_metadata"

(* ---- clipboard, history and submission delegates ---- *)

let prepare_composer_clipboard_paste pane =
  Stack.delegate pane "flush_pending_paste_burst";
  pane.Stack.composer.Sub.paste_burst_active <- false;
  if not pane.Stack.vim_enabled then
    Stack.delegate pane "finish_edit"

let completion_can_yield_focus pane =
  not (Stack.has_active_view pane)
  && not (Sub.query_active pane.Stack.composer)
  && not pane.Stack.questions_expanded

let accepts_image_paste pane =
  completion_can_yield_focus pane
  && pane.Stack.composer.Sub.config
       .Codex_composer_config_catalog.image_paste_enabled

let reserve_image_paste pane cancel_id implicit =
  prepare_composer_clipboard_paste pane;
  pane.Stack.image_paste_reservation <- Some (cancel_id, implicit);
  Stack.delegate pane "reserve_image_paste"

let image_paste_is_current pane =
  not (Stack.has_active_view pane)
  && pane.Stack.image_paste_reservation <> None

let finish_image_paste pane paths =
  pane.Stack.image_paste_reservation <- None;
  let cursor = Sub.current_cursor pane.Stack.composer in
  Sub.attach_images_at pane.Stack.composer paths
    { Codex_textarea_core_state.range = (cursor, cursor) }
    ~begin_direct_edit:(fun () -> true);
  Stack.delegate pane "finish_image_paste"

let other_editor_in_paste_burst pane =
  (match Stack.active_view pane with
   | Some view -> view.Stack.paste_burst
   | None -> false)
  || pane.Stack.questions_paste_burst

type history_lookup_response =
  | Entry of { offset : int; log_id : int; entry : string }
  | Batch of {
      cursor : string;
      log_id : int;
      entries : string list;
      next_older_cursor : string option;
    }
  | Batch_error of { cursor : string; log_id : int }

let on_history_lookup_response pane response ~apply =
  let updated = apply response in
  let updated =
    if pane.Stack.questions_expanded then
      apply response || updated
    else updated
  in
  if updated then Stack.request_redraw pane

let record_local_user_message_history pane entry =
  Stack.delegate pane ("record_local_user_message_history:" ^ entry)

let record_replayed_user_message_history pane entry =
  Stack.delegate pane
    ("record_replayed_user_message_history:" ^ entry)

let on_file_search_result pane query matches ~set_matches
    ~set_file_matches =
  Sub.on_file_search_result pane.Stack.composer query matches
    ~set_matches ~set_file_matches;
  Stack.request_redraw pane

let invalidate_mcp_server_names pane =
  Stack.delegate pane "invalidate_mcp_server_names"

(* Settle typing before an accepted handoff image without
   starting shell mode. *)
let settle_before_handoff_image pane =
  Stack.delegate pane "flush_pending_input_literal"

let take_recent_submission_images pane =
  Sub.take_recent_submission_images pane.Stack.composer

let take_recent_submission_images_with_placeholders pane =
  Sub.take_recent_submission_images_with_placeholders
    pane.Stack.composer

let prepare_inline_args_submission pane ~record_history
    ~validate_unknown ~queued_action ~is_goal_prompt
    ~slash_commands_enabled ~prepared_args =
  Sub.prepare_inline_args_submission pane.Stack.composer
    ~record_history ~validate_unknown ~queued_action
    ~is_goal_prompt ~slash_commands_enabled ~prepared_args

(* ---- renderable layout plan ---- *)

type composer_render_options = {
  mutable question_preview : bool;
  composer_gap : bool option; (* needs_separator *)
  mutable command_popup_placement : string;
  working_tip : bool;
  unfocused : bool;
  max_height : int option;
  stream_interrupt_key : string option;
  image_previews : bool;
  textarea_right_reserve : int;
  warning_count : int;
  footer : bool;
  separate_status_line : bool;
  mutable is_dialog_backdrop : bool;
}

let render_options_default () =
  { question_preview = false; composer_gap = None;
    command_popup_placement = "above_composer";
    working_tip = false; unfocused = false; max_height = None;
    stream_interrupt_key = None; image_previews = false;
    textarea_right_reserve = 0; warning_count = 0;
    footer = false; separate_status_line = false;
    is_dialog_backdrop = false }

type render_row =
  | Row_banner
  | Row_status
  | Row_status_with_steers
  | Row_hook_status
  | Row_unified_exec_footer
  | Row_working_tip
  | Row_separator
  | Row_pending_thread_approvals
  | Row_question_summary
  | Row_pending_input_preview
  | Row_composer
  | Row_composer_presentation
  | Row_questions_editor

type render_plan =
  | Plan_warnings
  | Plan_view of Stack.view
  | Plan_view_stack of Stack.view list
  | Plan_status_with_view of Stack.view
  | Plan_column of (int * render_row) list

let renderable_for_views pane options views =
  if pane.Stack.warnings_active_flag then Plan_warnings
  else begin
    if (pane.Stack.is_task_running
        || pane.Stack.view_stack <> [])
       && pane.Stack.inline_banner <> None
    then pane.Stack.inline_banner_visible <- false;
    match List.rev views with
    | view :: _ ->
        let panel =
          if view.Stack.presentation = Stack.Centered then
            Plan_view_stack views
          else Plan_view view
        in
        if pane.Stack.status <> None
           && view.Stack.view_id = Some Stack.status_view_id
        then Plan_status_with_view view
        else panel
    | [] ->
        let rows = ref [] in
        let push flex row = rows := !rows @ [ (flex, row) ] in
        if pane.Stack.inline_banner <> None
           && not pane.Stack.is_task_running
        then push 0 Row_banner;
        let preview = pane.Stack.pending_input_preview in
        let steer_status = ref false in
        if pane.Stack.status <> None then
          if preview.Stack.pending_steers = [] then
            push 0 Row_status
          else steer_status := true;
        if pane.Stack.status = None
           && pane.Stack.hook_status_message <> None
        then push 0 Row_hook_status;
        if pane.Stack.status = None
           && pane.Stack.unified_exec_processes <> []
        then push 0 Row_unified_exec_footer;
        let has_pending_thread_approvals =
          pane.Stack.pending_thread_approvals <> []
        in
        let question_editor = pane.Stack.questions_expanded in
        let has_outgoing =
          preview.Stack.queued_messages <> []
          || preview.Stack.pending_steers <> []
          || preview.Stack.rejected_steers <> []
        in
        let needs_question_gap =
          options.question_preview
          && options.composer_gap = None
        in
        let has_pending_input =
          has_outgoing || needs_question_gap
        in
        let has_status_or_footer =
          pane.Stack.status <> None
          || pane.Stack.hook_status_message <> None
          || pane.Stack.unified_exec_processes <> []
        in
        let has_inline_previews =
          has_pending_thread_approvals || has_outgoing
          || options.question_preview
        in
        if options.working_tip && not has_inline_previews
           && not question_editor && pane.Stack.status <> None
        then push 1 Row_working_tip;
        let separator_flex =
          if options.question_preview then 1 else 0
        in
        let content_flex =
          if options.question_preview then 0 else 1
        in
        if has_status_or_footer
           && (has_pending_thread_approvals || has_pending_input)
        then push separator_flex Row_separator;
        push content_flex Row_pending_thread_approvals;
        if has_pending_thread_approvals && has_pending_input
        then push separator_flex Row_separator;
        push content_flex
          (if options.question_preview then Row_question_summary
           else Row_pending_input_preview);
        if not has_inline_previews && has_status_or_footer
           && (match options.composer_gap with
               | None -> true
               | Some needs_separator -> needs_separator)
           && not question_editor
        then push 0 Row_separator;
        if options.command_popup_placement = "overlay"
           && (has_status_or_footer || has_inline_previews
               || pane.Stack.inline_banner <> None)
        then
          options.command_popup_placement <- "above_composer";
        if !steer_status then push 0 Row_status_with_steers;
        push 1 Row_separator;
        push 0
          (if question_editor then Row_questions_editor
           else if not options.question_preview
                   && not options.unfocused
                   && options.max_height = None
                   && options.stream_interrupt_key = None
                   && not options.image_previews
                   && options.textarea_right_reserve = 0
                   && options.warning_count = 0
                   && not options.footer
                   && not options.separate_status_line
                   && not options.is_dialog_backdrop
                   && options.command_popup_placement
                      = "above_composer"
           then Row_composer
           else Row_composer_presentation);
        Plan_column !rows
  end

let backdrop_with_options pane options =
  let views =
    if has_centered_view pane
       && not pane.Stack.warnings_active_flag
    then begin
      options.is_dialog_backdrop <- true;
      match List.rev pane.Stack.view_stack with
      | _ :: rest -> List.rev rest
      | [] -> []
    end
    else pane.Stack.view_stack
  in
  renderable_for_views pane options views

let can_preview_link pane =
  not (image_paste_is_current pane)
  && pane.Stack.custom_footer_height = None
  && Sub.is_empty pane.Stack.composer

(* ---- changed-only footer delegates ---- *)

let set_luna_reserve_active pane active =
  if Stack.flag pane "luna_reserve_active" <> active then begin
    Stack.set_flag pane "luna_reserve_active" active;
    Stack.delegate pane "set_luna_reserve_active";
    Stack.request_redraw pane
  end

let set_status_line_enabled pane enabled =
  if Stack.flag pane "status_line_enabled" <> enabled then begin
    Stack.set_flag pane "status_line_enabled" enabled;
    Stack.delegate pane "set_status_line_enabled";
    Stack.request_redraw pane
  end

let set_side_conversation_context_label pane label =
  if Stack.label pane "side_conversation_context_label" <> label
  then begin
    Stack.set_label pane "side_conversation_context_label" label;
    Stack.delegate pane "set_side_conversation_context_label";
    Stack.request_redraw pane
  end

(* ChatComposerPresentation: composer plus resolved render
   options; height is the desired height capped by the
   height budget. *)
type chat_composer_presentation = {
  composer : Sub.composer;
  options : composer_render_options;
}

let presentation_desired_height _presentation
    ~desired_height ~height_budget =
  min desired_height height_budget

let presentation_cursor_pos _presentation ~cursor_pos =
  cursor_pos

let presentation_cursor_style _presentation ~cursor_style =
  cursor_style
