(* Bottom-pane footer surface: mode transitions, single-line
   layout collapse, mode/goal/right indicators, side-context
   line, right-aligned context geometry, hint items and the
   passive status-line composition.
   Upstream: bottom_pane/footer.rs non-test residual body
   (27 declarations; cfg(test) default_bindings/left_fits/
   SummaryLeft/single_line_footer_layout included as
   registered) at 52baeae.  Lines are styled span lists;
   buffer painting is a paint-plan list, shortcut-overlay
   lines are a host hook, key hints are display labels.
   ococ overlap: mini footer shape; footer policy is codex. *)

type span = { span_text : string; span_style : string }
type line = span list

let span text style = { span_text = text; span_style = style }
let secondary text = span text "secondary"
let magenta text = span text "magenta"
let line_text l = String.concat "" (List.map (fun s -> s.span_text) l)

(* Display width: codepoint count with wide ranges counting 2
   (host unicode-width table is the exact source). *)
let char_width cp =
  if cp < 0x20 || (cp >= 0x7f && cp < 0xa0) then 0
  else if
    (cp >= 0x1100 && cp <= 0x115f) || (cp >= 0x2e80 && cp <= 0xa4cf)
    || (cp >= 0xac00 && cp <= 0xd7a3) || (cp >= 0xf900 && cp <= 0xfaff)
    || (cp >= 0xfe30 && cp <= 0xfe6f) || (cp >= 0xff00 && cp <= 0xff60)
    || (cp >= 0x1f300 && cp <= 0x1f9ff) || (cp >= 0x20000 && cp <= 0x3fffd)
  then 2
  else 1

let text_width s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else
      let b = Char.code s.[i] in
      let len, cp =
        if b < 0x80 then (1, b)
        else if b < 0xe0 then (2, b land 0x1f)
        else if b < 0xf0 then (3, b land 0x0f)
        else (4, b land 0x07)
      in
      let cp = ref cp in
      for k = 1 to len - 1 do
        if i + k < n then
          cp := (!cp lsl 6) lor (Char.code s.[i + k] land 0x3f)
      done;
      go (i + len) (acc + char_width !cp)
  in
  go 0 0

let line_width l =
  List.fold_left (fun a s -> a + text_width s.span_text) 0 l

let footer_indent_cols = 2 (* ui_consts LIVE_PREFIX_COLS *)
let footer_context_gap_cols = 1
let status_line_separator = " · "

type rect = { x : int; y : int; width : int; height : int }
let rect_is_empty r = r.width = 0 || r.height = 0
let sat_sub a b = max 0 (a - b)

type footer_mode =
  | History_search
  | Quit_shortcut_reminder
  | Shortcut_overlay of string (* shortcut_overlay::ShortcutView tag *)
  | Esc_hint
  | Composer_empty
  | Composer_has_draft

type collaboration_mode_indicator = Plan

type goal_status_indicator =
  | Goal_persistent of int option (* elapsed_secs *)
  | Goal_sleeping
  | Goal_active of string option (* usage *)
  | Goal_paused
  | Goal_blocked
  | Goal_usage_limited
  | Goal_budget_limited of string option
  | Goal_complete of string option

(* ShortcutHint display label, e.g. "?" / "ctrl + j" / "esc". *)
type footer_key_hints = {
  agents : string option;
  toggle_shortcuts : string option;
  shortcut_guide : string; (* ShortcutGuideKeys, host-rendered *)
  queue : string option;
  insert_newline : string option;
  external_editor : string option;
  edit_previous : string option;
  show_transcript : string option;
  find_transcript : string option;
  focus_activity : string option;
  history_search : string option;
  reasoning_down : string option;
  reasoning_up : string option;
  toggle_voice : string option;
}

(* cfg(test) upstream. *)
let default_bindings =
  { agents = None; toggle_shortcuts = Some "?";
    shortcut_guide = "ctrl + v"; queue = Some "tab";
    insert_newline = Some "ctrl + j";
    external_editor = Some "ctrl + g"; edit_previous = Some "esc";
    show_transcript = Some "ctrl + t"; find_transcript = Some "f3";
    focus_activity = Some "f4"; history_search = Some "ctrl + r";
    reasoning_down = Some "alt + ,"; reasoning_up = Some "alt + .";
    toggle_voice = Some "f8" }

type footer_props = {
  mode : footer_mode;
  supports_modifier_key_reporting : bool;
  esc_backtrack_hint : bool;
  is_task_running : bool;
  queue_submissions : bool;
  collaboration_modes_enabled : bool;
  quit_shortcut_key : string;
  status_line_value : line option; (* native StatusLine *)
  status_line_is_native : bool;
  status_line_enabled : bool;
  key_hints : footer_key_hints;
  active_agent_label : string option;
}

let esc_hint_mode current is_task_running =
  if is_task_running then current else Esc_hint

let reset_mode_after_activity = function
  | Esc_hint | Shortcut_overlay _ | Quit_shortcut_reminder
  | History_search | Composer_has_draft -> Composer_empty
  | other -> other

let shows_passive_line mode is_task_running =
  match mode with
  | Composer_empty -> true
  | Composer_has_draft -> not is_task_running
  | History_search | Quit_shortcut_reminder | Shortcut_overlay _
  | Esc_hint -> false

(* cfg(test) upstream. *)
let left_fits area left_width =
  left_width <= sat_sub area.width footer_indent_cols

type summary_hint_kind =
  | Hint_none | Hint_shortcuts | Hint_queue_message | Hint_queue_short

type left_side_state = { hint : summary_hint_kind; show_cycle_hint : bool }

(* cfg(test) upstream. *)
type summary_left =
  | Summary_default | Summary_custom of line | Summary_none

let key_spans label = [ span label "key" ]

let mode_indicator_label Plan show_cycle_hint =
  "Plan mode"
  ^ (if show_cycle_hint then " (shift + tab to cycle)" else "")

let collaboration_styled_line Plan show_cycle_hint =
  let base = [ magenta "Plan mode" ] in
  if show_cycle_hint then
    base @ [ secondary " (" ] @ key_spans "shift + tab"
    @ [ secondary " to cycle)" ]
  else base

let mode_indicator_line indicator show_cycle_hint =
  Option.map
    (fun ind -> collaboration_styled_line ind show_cycle_hint)
    indicator

let fmt_elapsed_compact secs =
  if secs < 60 then Printf.sprintf "%ds" secs
  else if secs < 3600 then
    Printf.sprintf "%dm %02ds" (secs / 60) (secs mod 60)
  else
    Printf.sprintf "%dh %02dm %02ds" (secs / 3600)
      (secs mod 3600 / 60) (secs mod 60)

let goal_status_indicator_line = function
  | None -> None
  | Some ind ->
      let label =
        match ind with
        | Goal_persistent (Some secs) ->
            (* Blank prefix keeps the layout budget of "∞". *)
            Printf.sprintf "  Persistent (%s)" (fmt_elapsed_compact secs)
        | Goal_persistent None -> "∞ Persistent"
        | Goal_sleeping -> "∞ Sleeping"
        | Goal_active (Some usage) -> "Pursuing goal (" ^ usage ^ ")"
        | Goal_active None -> "Pursuing goal"
        | Goal_paused -> "Goal paused (/goal resume)"
        | Goal_blocked -> "Goal stalled (/goal resume)"
        | Goal_usage_limited -> "Goal hit usage limits (/goal resume)"
        | Goal_budget_limited (Some usage) -> "Goal unmet (" ^ usage ^ ")"
        | Goal_budget_limited None -> "Goal abandoned"
        | Goal_complete (Some usage) -> "Goal achieved (" ^ usage ^ ")"
        | Goal_complete None -> "Goal achieved"
      in
      Some [ magenta label ]

let status_line_right_indicator_line collaboration goal ide_context_active
    show_cycle_hint =
  let primary =
    match mode_indicator_line collaboration show_cycle_hint with
    | Some _ as l -> l
    | None -> goal_status_indicator_line goal
  in
  let ide =
    if ide_context_active then Some [ span "IDE context" "cyan" ]
    else None
  in
  List.fold_left
    (fun acc ind ->
      match (acc, ind) with
      | _, None -> acc
      | None, Some l -> Some l
      | Some l, Some r -> Some (l @ [ secondary " · " ] @ r))
    None [ primary; ide ]

let strip_prefix ~prefix s =
  let lp = String.length prefix in
  if String.length s >= lp && String.sub s 0 lp = prefix then
    Some (String.sub s lp (String.length s - lp))
  else None

let strip_suffix ~suffix s =
  let ls = String.length suffix and n = String.length s in
  if n >= ls && String.sub s (n - ls) ls = suffix then
    Some (String.sub s 0 (n - ls))
  else None

let split_on_sep s =
  let sep = " · " and ls = String.length " · " in
  let rec find i =
    if i + ls > String.length s then None
    else if String.sub s i ls = sep then Some i
    else find (i + 1)
  in
  let rec go s acc =
    match find 0 with
    | None -> List.rev (s :: acc)
    | Some i ->
        go
          (String.sub s (i + ls) (String.length s - i - ls))
          (String.sub s 0 i :: acc)
  in
  (* find closes over the original s; recompute per segment *)
  let rec go2 s acc =
    let rec find2 i =
      if i + ls > String.length s then None
      else if String.sub s i ls = sep then Some i
      else find2 (i + 1)
    in
    match find2 0 with
    | None -> List.rev (s :: acc)
    | Some i ->
        go2
          (String.sub s (i + ls) (String.length s - i - ls))
          (String.sub s 0 i :: acc)
  in
  ignore go;
  go2 s []

let side_conversation_context_line label =
  let prefix, rest =
    match strip_prefix ~prefix:"Side " label with
    | Some rest -> ([ span "Side" "magenta bold"; span " " "" ], rest)
    | None -> ([], label)
  in
  let actions =
    [ " to cycle"; " to switch"; " to close"; " to stop & leave";
      " to archive"; " for side"; " for Dot"; " react to latest" ]
  in
  let parts = split_on_sep rest in
  prefix
  @ List.concat
      (List.mapi
         (fun index part ->
           let sep = if index > 0 then [ secondary " · " ] else [] in
           let matched =
             List.find_map
               (fun action ->
                 Option.map (fun keys -> (keys, action))
                   (strip_suffix ~suffix:action part))
               actions
           in
           sep
           @ (match matched with
              | Some (keys, action) ->
                  key_spans keys @ [ secondary action ]
              | None -> [ magenta part ]))
         parts)

let right_aligned_x area content_width =
  if rect_is_empty area then None
  else
    let right_padding = footer_indent_cols in
    let max_width = sat_sub area.width right_padding in
    if content_width = 0 || max_width = 0 then None
    else if content_width >= max_width then Some (area.x + right_padding)
    else
      Some
        (sat_sub (sat_sub (area.x + area.width) content_width)
           right_padding)

let max_left_width_for_right area right_width =
  match right_aligned_x area right_width with
  | None -> None
  | Some context_x ->
      let left_start = area.x + footer_indent_cols in
      if context_x <= left_start + footer_context_gap_cols then Some 0
      else Some (sat_sub context_x (left_start + footer_context_gap_cols))

let can_show_left_with_context area left_width context_width =
  match right_aligned_x area context_width with
  | None -> true
  | Some context_x ->
      left_width = 0
      || left_width
         <= sat_sub (sat_sub context_x area.x)
              (footer_indent_cols + footer_context_gap_cols)

(* Paint plan: (x, y, span, draw_width) in upstream draw order. *)
let render_context_right area (l : line) =
  if rect_is_empty area then []
  else
    match right_aligned_x area (line_width l) with
    | None -> []
    | Some x0 ->
        let y = area.y + sat_sub area.height 1 in
        let max_x = area.x + area.width in
        let rec go x = function
          | [] -> []
          | s :: rest ->
              if x >= max_x then []
              else
                let w = text_width s.span_text in
                if w = 0 then go x rest
                else
                  (x, y, s, min w (sat_sub max_x x))
                  :: go (x + w) rest
        in
        go x0 l

let inset_footer_hint_area area =
  if area.width > 2 then
    { area with x = area.x + 2; width = sat_sub area.width 2 }
  else area

let footer_hint_items_line items =
  List.concat
    (List.mapi
       (fun idx (key, label) ->
         let sep = if idx > 0 then [ secondary " · " ] else [] in
         sep @ key_spans key
         @
         if idx = 0 && key = "voice" then
           match strip_prefix ~prefix:"● " label with
           | Some rest ->
               [ span " ●" "red"; secondary (" " ^ rest) ]
           | None -> [ secondary (" " ^ label) ]
         else [ secondary (" " ^ label) ])
       items)

let footer_hint_items_width items =
  if items = [] then 0 else line_width (footer_hint_items_line items)

let render_footer_hint_items area items =
  if items = [] then None
  else Some (inset_footer_hint_area area, footer_hint_items_line items)

let left_side_line collaboration state key_hints =
  let hint_spans =
    match state.hint with
    | Hint_none -> []
    | Hint_shortcuts ->
        let agents =
          match key_hints.agents with
          | None -> []
          | Some key ->
              key_spans key @ [ secondary " for agents" ]
              @ (if key_hints.toggle_shortcuts <> None then
                   [ secondary " · " ]
                 else [])
        in
        let toggle =
          match key_hints.toggle_shortcuts with
          | None -> []
          | Some key -> key_spans key @ [ secondary " for shortcuts" ]
        in
        agents @ toggle
    | Hint_queue_message -> (
        match key_hints.queue with
        | None -> []
        | Some key -> key_spans key @ [ secondary " to queue message" ])
    | Hint_queue_short -> (
        match key_hints.queue with
        | None -> []
        | Some key -> key_spans key @ [ secondary " to queue" ])
  in
  match collaboration with
  | None -> hint_spans
  | Some ind ->
      hint_spans
      @ (if state.hint <> Hint_none then [ secondary " · " ] else [])
      @ collaboration_styled_line ind state.show_cycle_hint

(* cfg(test) upstream; collapse/fallback order preserved. *)
let single_line_footer_layout area context_width collaboration
    show_cycle_hint show_shortcuts_hint show_queue_hint key_hints =
  let hint_kind =
    if show_queue_hint then Hint_queue_message
    else if show_shortcuts_hint then Hint_shortcuts
    else Hint_none
  in
  let default_state = { hint = hint_kind; show_cycle_hint } in
  let default_line = left_side_line collaboration default_state key_hints in
  let default_width = line_width default_line in
  if default_width > 0
     && can_show_left_with_context area default_width context_width
  then (Summary_default, true)
  else
    let state_line state =
      if state = default_state then default_line
      else left_side_line collaboration state key_hints
    in
    let state_width state = line_width (state_line state) in
    let compact =
      if show_shortcuts_hint && key_hints.agents <> None then
        let compact_line =
          left_side_line collaboration default_state
            { key_hints with toggle_shortcuts = None }
        in
        if can_show_left_with_context area (line_width compact_line)
             context_width
        then Some (Summary_custom compact_line, true)
        else None
      else None
    in
    match compact with
    | Some r -> r
    | None ->
        let context_requires_cycle_hint =
          show_cycle_hint && not show_queue_hint
        in
        let try_states states fits =
          let rec go prev = function
            | [] -> None
            | state :: rest ->
                if prev = Some state then go prev rest
                else
                  let width = state_width state in
                  if width > 0 && fits width then
                    Some
                      ( (if state = default_state then Summary_default
                         else Summary_custom (state_line state)),
                        width )
                  else go (Some state) rest
          in
          go None states
        in
        let queue_result =
          if show_queue_hint then
            let queue_states =
              [ default_state;
                { hint = Hint_queue_message; show_cycle_hint = false };
                { hint = Hint_queue_short; show_cycle_hint = false } ]
            in
            (* Pass 1: keep context; pass 2: drop context first. *)
            match
              try_states queue_states (fun w ->
                  can_show_left_with_context area w context_width)
            with
            | Some (left, _) -> Some (left, true)
            | None -> (
                match try_states queue_states (left_fits area) with
                | Some (left, _) -> Some (left, false)
                | None -> None)
          else None
        in
        (match queue_result with
         | Some r -> r
         | None ->
             let collab_result =
               if (not show_queue_hint) && collaboration <> None then
                 let cycle_result =
                   if show_cycle_hint then
                     let cycle_state =
                       { hint = Hint_none; show_cycle_hint = true }
                     in
                     let cycle_width = state_width cycle_state in
                     if cycle_width > 0
                        && can_show_left_with_context area cycle_width
                             context_width
                     then
                       Some (Summary_custom (state_line cycle_state), true)
                     else if cycle_width > 0 && left_fits area cycle_width
                     then
                       Some (Summary_custom (state_line cycle_state), false)
                     else None
                   else None
                 in
                 match cycle_result with
                 | Some _ as r -> r
                 | None ->
                     let mode_only_state =
                       { hint = Hint_none; show_cycle_hint = false }
                     in
                     let mode_only_width = state_width mode_only_state in
                     if (not context_requires_cycle_hint)
                        && mode_only_width > 0
                        && can_show_left_with_context area mode_only_width
                             context_width
                     then
                       Some
                         (Summary_custom (state_line mode_only_state), true)
                     else if mode_only_width > 0
                             && left_fits area mode_only_width
                     then
                       Some
                         (Summary_custom (state_line mode_only_state), false)
                     else None
               else None
             in
             (match collab_result with
              | Some r -> r
              | None -> (
                  match collaboration with
                  | None -> (Summary_none, true)
                  | Some ind ->
                      let mode_only_state =
                        { hint = Hint_none; show_cycle_hint = false }
                      in
                      let mode_only_line =
                        left_side_line (Some ind) mode_only_state key_hints
                      in
                      let mode_only_width = line_width mode_only_line in
                      if (not context_requires_cycle_hint)
                         && can_show_left_with_context area mode_only_width
                              context_width
                      then (Summary_custom mode_only_line, true)
                      else if left_fits area mode_only_width then
                        (Summary_custom mode_only_line, false)
                      else (Summary_none, true))))

let quit_shortcut_reminder_line key =
  key_spans key @ [ secondary " again to quit" ]

let esc_hint_line esc_backtrack_hint =
  if esc_backtrack_hint then
    key_spans "esc" @ [ secondary " again to edit previous message" ]
  else
    key_spans "esc" @ [ secondary " " ] @ key_spans "esc"
    @ [ secondary " to edit previous message" ]

let passive_footer_suffix props has_status =
  let base =
    match props.active_agent_label with
    | Some label -> [ secondary label ]
    | None -> []
  in
  if props.mode = Composer_empty then
    match props.key_hints.agents with
    | Some key when has_status || base <> [] ->
        base
        @ (if base <> [] then [ secondary " · " ] else [])
        @ key_spans key @ [ secondary " for agents" ]
    | _ -> base
  else base

(* [shortcut_overlay_lines] is the host hook for
   shortcut_overlay::lines(props, u16::MAX). *)
let footer_from_props_lines ~shortcut_overlay_lines props collaboration
    show_cycle_hint show_shortcuts_hint show_queue_hint =
  let key_hints = props.key_hints in
  if shows_passive_line props.mode props.is_task_running
     && props.active_agent_label <> None
  then [ passive_footer_suffix props false ]
  else
    match props.mode with
    | Quit_shortcut_reminder ->
        [ quit_shortcut_reminder_line props.quit_shortcut_key ]
    | History_search -> [ [ secondary "reverse-i-search: " ] ]
    | Composer_empty ->
        let state =
          { hint =
              (if show_shortcuts_hint then Hint_shortcuts else Hint_none);
            show_cycle_hint }
        in
        [ left_side_line collaboration state key_hints ]
    | Shortcut_overlay _ -> shortcut_overlay_lines props
    | Esc_hint -> [ esc_hint_line props.esc_backtrack_hint ]
    | Composer_has_draft ->
        let state =
          { hint =
              (if show_queue_hint then Hint_queue_message
               else if show_shortcuts_hint then Hint_shortcuts
               else Hint_none);
            show_cycle_hint }
        in
        [ left_side_line collaboration state key_hints ]

type footer_render_plan =
  | Render_shortcut_overlay of rect
  | Render_prefixed_lines of line list (* indent-prefixed *)

let render_footer_from_props ~shortcut_overlay_lines area props
    collaboration show_cycle_hint show_shortcuts_hint show_queue_hint =
  match props.mode with
  | Shortcut_overlay _ -> Render_shortcut_overlay (inset_footer_hint_area area)
  | _ ->
      let indent = String.make footer_indent_cols ' ' in
      Render_prefixed_lines
        (List.map
           (fun l -> span indent "" :: l)
           (footer_from_props_lines ~shortcut_overlay_lines props
              collaboration show_cycle_hint show_shortcuts_hint
              show_queue_hint))

let passive_footer_status_line props =
  if not (shows_passive_line props.mode props.is_task_running) then None
  else
    let status =
      if props.status_line_enabled then props.status_line_value else None
    in
    match status with
    | Some _ when not props.status_line_is_native ->
        (* Non-native status clones through unchanged. *)
        status
    | _ ->
        let base = Option.value status ~default:[] in
        let suffix = passive_footer_suffix props (status <> None) in
        if status = None && suffix = [] then None
        else
          let sep =
            if line_width base > 0 && line_width suffix > 0 then
              [ secondary status_line_separator ]
            else []
          in
          Some (base @ sep @ suffix)

let footer_line_width ~shortcut_overlay_lines props collaboration
    show_cycle_hint show_shortcuts_hint show_queue_hint =
  match
    List.rev
      (footer_from_props_lines ~shortcut_overlay_lines props collaboration
         show_cycle_hint show_shortcuts_hint show_queue_hint)
  with
  | last :: _ -> line_width last
  | [] -> 0
