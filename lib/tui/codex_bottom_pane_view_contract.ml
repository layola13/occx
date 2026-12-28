(* Trait implemented by every view that can be shown in
   the bottom pane.  Upstream:
   codex-rs/tui/src/bottom_pane/bottom_pane_view.rs at
   52baeae, whole body (18 residual declarations):
   ViewCompletion, ViewPresentation, BottomPaneView with
   every default method.  The trait is a record of
   functions; [default_view] is the upstream default impl,
   concrete views override fields.
   ococ overlap: lib/tui_dialog.ml modal-view shape. *)

(* Reason an active bottom-pane view finished. *)
type view_completion = Accepted | Cancelled

(* How a view is placed over the preceding view in the
   bottom-pane stack. *)
type view_presentation = Inline | Centered

type cancellation_event = Not_handled | Handled

type key_event = { code : string; kind : [ `Press | `Repeat | `Release ] }
type key_binding = string
type selection_toggle_state = bool
type program_status_kind = string

(* Request payloads carried opaquely by identity. *)
type approval_request = { approval_id : string }
type user_input_request = { user_input_id : string }
type mcp_elicitation_form_request = { elicitation_id : string }
type resolved_app_server_request = { resolved_id : string }
type app_link_elicitation_target = { target_id : string }
type apply_patch_approval_request = { patch_id : string }
type config_panel_update = { update_id : string }

type bottom_pane_view = {
  (* Centered views preserve the preceding view as backdrop. *)
  presentation : unit -> view_presentation;
  (* Refresh an open configuration panel, including one
     below a child editor.  Returns whether this view
     contains a configuration panel. *)
  update_config_panel : config_panel_update -> bool;
  (* Acknowledge that a queued configuration editor opened. *)
  config_editor_opened : unit -> unit;
  (* Mark a queued editor activation inactive after a
     non-key interaction. *)
  interrupt_config_editor_transition : unit -> unit;
  (* Handle a key event while the view is active.  A redraw
     is always scheduled after this call. *)
  handle_key_event : key_event -> unit;
  (* Handle a configured action while preserving the
     physical key that triggered it. *)
  handle_key_event_with_activation_key :
    key_event -> key_binding option -> unit;
  (* Observe a press or repeat while another view is on top
     without handling it as input. *)
  observe_key_event_while_covered :
    key_event -> key_binding -> unit;
  (* Observe key releases the bottom pane otherwise filters
     before view dispatch. *)
  handle_key_release : key_event -> unit;
  (* Discard a count when the focused input's key chord is
     canceled. *)
  cancel_vim_count : unit -> unit;
  (* Keymap context bits whose handlers are active here. *)
  keymap_contexts : unit -> int64;
  (* Whether this local-only view can continue handling
     input while disconnected. *)
  accepts_input_when_disconnected : unit -> bool;
  (* True if the view has finished and should be removed. *)
  is_complete : unit -> bool;
  completion : unit -> view_completion option;
  (* True when this view should be removed after a child
     view is accepted. *)
  dismiss_after_child_accept : unit -> bool;
  (* Clear any pending child-flow cleanup marker after a
     child view is cancelled. *)
  clear_dismiss_after_child_accept : unit -> unit;
  (* Stable identifier for views that need external
     refreshes while open. *)
  view_id : unit -> string option;
  (* Actual item index for list-based views preserving
     selection across external refreshes. *)
  selected_index : unit -> int option;
  (* Current toggle values for list items preserving local
     choices across refreshes. *)
  selection_toggle_states : unit -> selection_toggle_state option list;
  (* Mark one previously emitted toggle action complete. *)
  complete_selection_toggle : int -> unit;
  search_query : unit -> string option;
  (* Apply a matching background suggestion when this view
     supports text prefills. *)
  apply_text_suggestion : string -> string option -> bool;
  (* Active tab id for tabbed list-based views. *)
  active_tab_id : unit -> string option;
  on_ctrl_c : unit -> cancellation_event;
  (* True if Esc routes through handle_key_event instead of
     the on_ctrl_c cancellation path. *)
  prefer_esc_to_handle_key_event : unit -> bool;
  will_interrupt_turn_on_key_event : key_event -> bool;
  (* Optional paste handler; true if state changed. *)
  handle_paste : string -> bool;
  (* Flush pending paste-burst state; true if changed. *)
  flush_paste_burst_if_due : unit -> bool;
  is_in_paste_burst : unit -> bool;
  (* Process time-based state immediately before rendering;
     true when the pane should redraw or complete. *)
  pre_draw_tick : int -> bool;
  (* A queued prompt replaced the previous one; ignore old
     input until the next draw. *)
  queued_prompt_needs_draw : unit -> bool;
  (* The patch whose inline review ends when answered. *)
  current_patch_approval : unit -> apply_patch_approval_request option;
  (* Try to handle approval request; return the original
     value if not consumed. *)
  try_consume_approval_request :
    approval_request -> approval_request option;
  try_consume_user_input_request :
    user_input_request -> user_input_request option;
  try_consume_mcp_server_elicitation_request :
    mcp_elicitation_form_request ->
    mcp_elicitation_form_request option;
  (* A sign-in prompt can belong to an inactive subagent. *)
  sign_in_target : unit -> app_link_elicitation_target option;
  (* True when this view already presents the matching
     app-server request. *)
  matches_app_server_request : resolved_app_server_request -> bool;
  (* Dismiss a request resolved by another client; true
     when the view changed state. *)
  dismiss_app_server_request : resolved_app_server_request -> bool;
  (* Views returning true surface an "Action Required"
     terminal title instead of the working spinner. *)
  terminal_title_requires_action : unit -> bool;
  (* Classify interactive requests preventing the agent
     from continuing; ordinary settings/navigation views
     do not block a running agent. *)
  program_status_blocked_kind : unit -> program_status_kind option;
  (* Next time-based redraw this view needs, milliseconds. *)
  next_frame_delay_ms : unit -> int option;
}

let default_view () =
  let rec view =
    { presentation = (fun () -> Inline);
      update_config_panel = (fun _ -> false);
      config_editor_opened = (fun () -> ());
      interrupt_config_editor_transition = (fun () -> ());
      handle_key_event = (fun _ -> ());
      handle_key_event_with_activation_key =
        (fun key _activation_key -> view.handle_key_event key);
      observe_key_event_while_covered = (fun _ _ -> ());
      handle_key_release = (fun _ -> ());
      cancel_vim_count = (fun () -> ());
      keymap_contexts = (fun () -> 0L);
      accepts_input_when_disconnected = (fun () -> false);
      is_complete = (fun () -> false);
      completion = (fun () -> None);
      dismiss_after_child_accept = (fun () -> false);
      clear_dismiss_after_child_accept = (fun () -> ());
      view_id = (fun () -> None);
      selected_index = (fun () -> None);
      selection_toggle_states = (fun () -> []);
      complete_selection_toggle = (fun _ -> ());
      search_query = (fun () -> None);
      apply_text_suggestion = (fun _ _ -> false);
      active_tab_id = (fun () -> None);
      on_ctrl_c = (fun () -> Not_handled);
      prefer_esc_to_handle_key_event = (fun () -> false);
      will_interrupt_turn_on_key_event = (fun _ -> false);
      handle_paste = (fun _ -> false);
      flush_paste_burst_if_due = (fun () -> false);
      is_in_paste_burst = (fun () -> false);
      pre_draw_tick = (fun _ -> false);
      queued_prompt_needs_draw = (fun () -> false);
      current_patch_approval = (fun () -> None);
      try_consume_approval_request = (fun request -> Some request);
      try_consume_user_input_request =
        (fun request -> Some request);
      try_consume_mcp_server_elicitation_request =
        (fun request -> Some request);
      sign_in_target = (fun () -> None);
      matches_app_server_request = (fun _ -> false);
      dismiss_app_server_request = (fun _ -> false);
      terminal_title_requires_action = (fun () -> false);
      program_status_blocked_kind = (fun () -> None);
      next_frame_delay_ms = (fun () -> None) }
  in
  view
