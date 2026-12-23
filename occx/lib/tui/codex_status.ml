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

(* Shortcut overlay list layout (shortcut_overlay.rs
   guide_lines + shortcut_help.rs group_lines): heading,
   blank, Compose/Session columns (Transcript below
   Session in the right column), /keymap footer; the
   render area truncates with a dim resize note. Key
   labels are the oracle Linux spellings. At keyboard
   widths upstream switches to the keyboard diagram /
   Tab heading (registered drift); the three-column list
   below is kept for wide terminals. *)
let shortcut_groups =
  [ ("Compose",
     [ ("/", "Commands"); ("@", "Mention files");
       ("!", "Shell command"); ("^j", "New line");
       ("^v", "Paste image"); ("^g", "External editor");
       ("^r", "Search history");
       ("esc esc", "Edit last message") ]);
    ("Session",
     [ ("tab", "Send message"); ("shift+tab", "Change mode");
       ("alt+,", "Less reasoning"); ("alt+.", "More reasoning");
       ("alt+\xe2\x86\x90 / alt+\xe2\x86\x92",
        "Subagents (empty prompt)");
       ("f4", "Inspect activity"); ("^c", "Quit") ]);
    ("Transcript (open first)",
     [ ("^t", "Open transcript"); ("f3", "Find text");
       ("pgup / pgdn", "Scroll");
       ("^space", "Start selection");
       ("^home / ^end", "Top / latest") ]) ]

let shortcut_overlay_spans ~width : Codex_style.line list =
  let open Codex_style in
  let accent =
    fg (Indexed (rgb_to_indexed ui_accent)) default_style
  in
  if width >= 100 then
    (* wide: previous three-column snapshot, plain spans *)
    [ "  Keyboard shortcuts  \xc2\xb7  Tab: Keyboard"; "";
      "  Compose                      Session                              Transcript (open first)";
      "  /       Commands             tab      Send message                ^t            Open transcript";
      "  @       Mention files        alt+,    Less reasoning              f3            Find text";
      "  !       Shell command        alt+.    More reasoning              pgup / pgdn   Scroll";
      "  ^j      New line             alt+\xe2\x86\x90 / alt+\xe2\x86\x92  Subagents (empty prompt)    ^space        Start selection";
      "  ^v      Paste image          f4       Inspect activity            ^home / ^end  Top / latest";
      "  ^g      External editor      ^c       Quit";
      "  ^r      Search history";
      "  esc esc Edit last message";
      "";
      "  /keymap customize";
      "" ]
    |> List.map (fun l ->
           [ span (Codex_text.truncate_to_width l width) ])
  else
    let group_lines (title, entries) =
      let key_width =
        List.fold_left
          (fun acc (k, _) -> max acc (Codex_text.display_width k))
          0 entries
      in
      [ span ~style:(bold default_style) title ]
      :: List.map
           (fun (k, action) ->
             [ span ~style:accent k;
               span
                 (String.make
                    (key_width - Codex_text.display_width k + 2)
                    ' ');
               span action ])
           entries
    in
    let groups = List.map group_lines shortcut_groups in
    let widths =
      List.map
        (List.fold_left
           (fun acc l -> max acc (Codex_text.display_width (line_text l)))
           0)
        groups
    in
    let columns cols col_widths =
      let height =
        List.fold_left (fun acc c -> max acc (List.length c)) 0 cols
      in
      List.init height (fun row ->
          List.concat
            (List.mapi
               (fun ci col ->
                 let entry =
                   match List.nth_opt col row with
                   | Some l -> l
                   | None -> []
                 in
                 if ci + 1 < List.length cols then
                   entry
                   @ [ span
                         (String.make
                            (List.nth col_widths ci
                             - Codex_text.display_width
                                 (line_text entry)
                             + 4)
                            ' ') ]
                 else entry)
               cols))
    in
    let body =
      match (groups, widths) with
      | [ g0; g1; g2 ], [ w0; w1; w2 ] ->
          if w0 + w1 + w2 + 8 <= width then
            columns [ g0; g1; g2 ] [ w0; w1; w2 ]
          else if w0 + 4 + max w1 w2 <= width then
            columns [ g0; g1 @ [ [] ] @ g2 ] [ w0; max w1 w2 ]
          else g0 @ [ [] ] @ g1 @ [ [] ] @ g2
      | _ -> []
    in
    let heading =
      [ span "  ";
        span ~style:(bold default_style) "Keyboard shortcuts" ]
    in
    let footer =
      [ span "  "; span ~style:accent "/keymap";
        span ~style:(dim default_style) " customize" ]
    in
    let lines =
      heading :: [] :: List.map (fun l -> span "  " :: l) body
      @ [ []; footer ]
    in
    (* render-area truncation (oracle 80x24 frame: 11
       overlay rows, resize note above the footer) *)
    let budget = 11 in
    if List.length lines <= budget then lines
    else
      List.filteri (fun i _ -> i < budget - 2) lines
      @ [ [ span "  ";
            span ~style:(dim default_style)
              "\xe2\x80\xa6 resize to see all" ];
          footer ]

let shortcut_overlay_lines ~width =
  if width < 40 then
    shortcut_rows
    |> List.map (fun (key, desc) ->
           Codex_text.truncate_to_width
             (Printf.sprintf "  %-18s %s" key desc)
             width)
  else
    shortcut_overlay_spans ~width |> Codex_style.lines_text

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
