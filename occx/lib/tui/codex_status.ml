(* Footer + status line fields.
   Upstream: codex-rs/tui/src/bottom_pane/footer.rs
   (FooterProps, FooterMode, CollaborationModeIndicator,
   GoalStatusIndicator, FooterKeyHints, toggle_shortcut_mode)
   + status_line.rs (StatusLine) + status_line_setup.rs
   items (codex_status_items).
   ococ reuse: lib/mini.ml / mini_live.ml footer repaint;
   lib/tui_event_loop.ml status fields.
   Status-line/title rendering: Codex_statusline.
   Depth pass: styled footer spans + shortcut overlay
   rows (footer.rs, shortcut_overlay.rs). *)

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

(* --- shortcut overlay content (shortcut_overlay.rs /
   footer.rs ShortcutView): key-hint rows shown when the
   footer expands with '?'. Labels are Linux key_hint
   spellings. --- *)
let shortcut_rows =
  [
    ("enter", "send message");
    ("shift-enter", "insert newline");
    ("tab", "queue message / complete");
    ("esc", "interrupt / edit previous message");
    ("ctrl-c", "clear draft / quit");
    ("ctrl-r", "search history");
    ("ctrl-p / ctrl-n", "previous / next in popup or history");
    ("up / down", "browse history");
    ("@", "mention a file");
    ("/", "slash commands");
    ("!", "run a shell command");
    ("shift-tab", "cycle collaboration mode");
    ("ctrl-t", "view transcript");
    ("?", "toggle shortcuts");
  ]

(* Upstream footer_mode_shortcut_overlay snapshot layout:
   three columns above the composer. *)
let shortcut_overlay_lines ~width =
  if width < 60 then
    shortcut_rows
    |> List.map (fun (key, desc) ->
           Codex_text.truncate_to_width
             (Printf.sprintf "  %-18s %s" key desc)
             width)
  else
    [ "  Keyboard shortcuts  \xc2\xb7  Tab: Keyboard";
      "";
      "  Compose                      Session                              Transcript (open first)";
      "  /       Commands             tab      Send message                \xe2\x8c\x83t            Open transcript";
      "  @       Mention files        \xe2\x8c\xa5,       Less reasoning              f3            Find text";
      "  !       Shell command        \xe2\x8c\xa5.       More reasoning              pgup / pgdn   Scroll";
      "  \xe2\x87\xa7enter  New line             \xe2\x8c\xa5\xe2\x86\x90 / \xe2\x8c\xa5\xe2\x86\x92  Subagents (empty prompt)    \xe2\x8c\x83space        Start selection";
      "  \xe2\x8c\x83v      Paste image          f4       Inspect activity            \xe2\x8c\x83home / \xe2\x8c\x83end  Top / latest";
      "  \xe2\x8c\x83g      External editor      \xe2\x8c\x83c       Quit                        \xe2\x87\xa7\xe2\x8c\xa5, / \xe2\x87\xa7\xe2\x8c\xa5.     Top / latest";
      "  \xe2\x8c\x83r      Search history";
      "  esc     Edit last message";
      "";
      "  /keymap customize";
      "" ]
    |> List.map (fun l -> Codex_text.truncate_to_width l width)

(* Styled footer: hint key bold, rest dim (footer.rs
   left_side_line spans). *)
let render_footer_spans props =
  let open Codex_style in
  match props.mode with
  | Shortcut_overlay ->
      [ span ~style:(bold default_style) "?";
        span ~style:(dim default_style) " for shortcuts" ]
  | _ ->
      [ span ~style:(dim default_style) (render_footer_line props) ]
