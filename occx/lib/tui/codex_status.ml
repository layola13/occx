(* Footer + status line fields.
   Upstream: codex-rs/tui/src/bottom_pane/footer.rs
   (FooterProps, FooterMode, CollaborationModeIndicator,
   GoalStatusIndicator, FooterKeyHints, toggle_shortcut_mode)
   + status_line.rs (StatusLine) + status_line_setup.rs
   items (codex_status_items).
   ococ reuse: lib/mini.ml / mini_live.ml footer repaint;
   lib/tui_live.ml status fields.
   Status-line/title rendering: Codex_statusline (second
   pass). STUB: styled footer + shortcut overlay content
   — upstream footer.rs, shortcut_overlay.rs. *)

type collaboration_mode_indicator = Plan

type goal_status_indicator =
  | Persistent of int option (* elapsed_secs *)
  | Sleeping
  | Active of string option (* usage *)
  | Paused
  | Blocked
  | Usage_limited
  | Budget_limited of string option
  | Complete of string option

(* FooterMode; ShortcutOverlay carries upstream ShortcutView,
   reduced to a tag first pass. *)
type footer_mode =
  | History_search
  | Quit_shortcut_reminder
  | Shortcut_overlay
  | Esc_hint
  | Composer_empty
  | Composer_has_draft

(* toggle_shortcut_mode() transcribed. *)
let toggle_shortcut_mode current ~ctrl_c_hint ~is_empty =
  if ctrl_c_hint && current = Quit_shortcut_reminder then current
  else
    let base = if is_empty then Composer_empty else Composer_has_draft in
    match current with
    | Shortcut_overlay -> base
    | History_search | Quit_shortcut_reminder | Esc_hint
    | Composer_empty | Composer_has_draft -> Shortcut_overlay

type footer_props = {
  mode : footer_mode;
  supports_modifier_key_reporting : bool;
  esc_backtrack_hint : bool;
  is_task_running : bool;
  queue_submissions : bool;
  collaboration_modes_enabled : bool;
  quit_shortcut_key : string; (* spec, e.g. "ctrl-c" *)
  status_line_value : string option;
  status_line_enabled : bool;
  active_agent_label : string option;
}

(* "Plan mode" / "Plan mode (shift-tab to cycle)" —
   CollaborationModeIndicator::label, shift-tab hint via
   key_hint display (first-pass literal). *)
let collaboration_label Plan ~show_cycle_hint =
  if show_cycle_hint then "Plan mode (shift-tab to cycle)"
  else "Plan mode"

(* Status line assembly: configured item values joined with
   " · " (footer.rs separator), missing values omitted.
   [values] maps item id -> rendered value. *)
let render_status_line item_ids values =
  let parts =
    List.filter_map
      (fun id ->
        match List.assoc_opt id values with
        | Some v when v <> "" -> Some v
        | _ -> None)
      item_ids
  in
  String.concat " \xc2\xb7 " parts

(* Hint fragments verbatim from footer.rs left_side_line /
   quit_shortcut_reminder_line / esc_hint_line; key labels
   are plain-text stand-ins for key_hint spans. *)
let render_footer_line props =
  match props.mode with
  | Quit_shortcut_reminder -> props.quit_shortcut_key ^ " again to quit"
  | Esc_hint ->
      if props.esc_backtrack_hint then "esc again to edit previous message"
      else "esc esc to edit previous message"
  | History_search -> ""
  | Shortcut_overlay -> ""
  | Composer_has_draft when props.is_task_running && props.queue_submissions ->
      "tab to queue message"
  | Composer_empty | Composer_has_draft -> (
      match (props.status_line_enabled, props.status_line_value,
             props.active_agent_label) with
      | true, Some sl, Some label -> label ^ " \xc2\xb7 " ^ sl
      | true, Some sl, None -> sl
      | _, _, Some label -> label
      | _ -> "? for shortcuts")
