(* Hooks browser rendering, mentions filtering, picker
   rows/style, selection tabs, status line content/setup
   and the bottom-pane view stack.  Upstream:
   bottom_pane/hooks_browser_render.rs (3 residual
   declarations), bottom_pane/mentions_v2/filter.rs (4),
   bottom_pane/picker_rows.rs (3),
   bottom_pane/picker_style.rs (3),
   bottom_pane/selection_tabs.rs (4),
   bottom_pane/status_line.rs (3),
   bottom_pane/status_line_setup.rs (4) and
   bottom_pane/view_stack.rs (4) non-test bodies at
   52baeae.  Painting is explicit geometry/style plans;
   wording and constants follow upstream.  ococ overlap:
   tui_dialog/tui_message shapes registered only. *)

(* Upstream declarations transcribed: event_parts,
   render_line_rows, detail_wrapped_lines,
   filtered_candidates, best_tool_match,
   compare_within_rank, file_match_to_row,
   measure_rows_height, render_rows,
   render_rows_single_line, PickerSurface, active_tab_style,
   render_scroll_indicators, SelectionTab, tab_bar_height,
   render_tab_bar, render_filled_tab_bar, StatusLineFocus,
   StatusContent, as_native,
   STATUS_LINE_USE_THEME_COLORS_ITEM_ID, preview_item,
   StatuslineProviderActions,
   accepts_input_when_disconnected, ViewStack, dialog_area,
   CenteredView, DialogOverlay *)

(* ---- bottom_pane/hooks_browser_render.rs ---- *)

let hooks_narrow_width = 72
let hooks_narrow_header = "Event               Active/Installed"

(* Below 72 columns rows become "name<18  active/installed"
   with " !" for review; selected rows take the selection
   style, review rows yellow.  Every row gets a "› " or
   two-space prefix. *)
let event_parts_plan ~width ~selected ~needs_review =
  ( width < hooks_narrow_width,
    (if selected then "selection"
     else if needs_review > 0 then "yellow"
     else "plain"),
    (if selected then "\226\128\186 " else "  ") )

let hooks_event_row ~name ~active ~installed ~needs_review =
  Printf.sprintf "%-18s  %d/%d%s" name active installed
    (if needs_review > 0 then " !" else "")

(* The body insets vertically only at height >= 3; scroll
   indicators follow scroll_top against the visible count. *)
let render_line_rows_plan ~area_height ~rows ~scroll_top =
  let inset = if area_height >= 3 then 1 else 0 in
  let visible = max 0 (area_height - (2 * inset)) in
  (inset, visible, scroll_top > 0,
   scroll_top + visible < rows)

(* Label column is at least 10 wide; overflow truncates to
   max_lines with an ellipsis on the last line and clips
   hyperlinks to the visible end. *)
let detail_wrapped_lines_plan ~label_width ~width ~lines
    ~max_lines =
  let label_width = max 10 (label_width + 1) in
  let available = max 1 (width - label_width) in
  let truncated =
    match max_lines with
    | Some max_lines -> lines > max_lines
    | None -> false
  in
  (label_width, available, truncated)

(* ---- bottom_pane/mentions_v2/filter.rs ---- *)

(* Empty filter keeps accepted candidates at score 0;
   otherwise the best tool match must hit.  File matches
   append only when shown and accepted, then rows sort. *)
let filtered_candidates_plan ~accepted ~filter_empty
    ~matched ~show_file_matches =
  if not accepted then `Skip
  else if filter_empty then `Keep_score_0
  else if matched then `Keep_matched
  else `Skip_file_matches_shown show_file_matches

(* Display-name fuzzy wins with indices; search terms
   (excluding the display name) contribute only the best
   score, without indices. *)
let best_tool_match_plan ~display_match ~term_scores =
  match display_match with
  | Some (indices, score) -> Some (Some indices, score)
  | None ->
      (match term_scores with
       | [] -> None
       | first :: rest ->
           Some (None, List.fold_left min first rest))

(* Filesystem pairs rank by descending score; empty filter
   by name; otherwise indexed matches first, then score. *)
let compare_within_rank_plan ~both_filesystem ~filter_empty
    ~a_name ~b_name ~a_score ~b_score ~a_indexed ~b_indexed =
  if both_filesystem then compare b_score a_score
  else if filter_empty then compare a_name b_name
  else
    let by_indexed = compare (not a_indexed) (not b_indexed) in
    if by_indexed <> 0 then by_indexed
    else compare a_score b_score

let file_match_to_row_plan ~match_type ~path ~score =
  ( (if match_type = "Directory" then "Directory" else "File"),
    path, None, "Plain", score )

(* ---- bottom_pane/picker_rows.rs ---- *)

(* Measured/rendered heights add the two border rows;
   rendered height also clamps to the area. *)
let measure_rows_height_plan inner = inner + 2

let render_rows_plan ~area_height ~rendered_lines =
  min area_height (rendered_lines + 2)

let render_rows_single_line_plan = render_rows_plan

let picker_rows_body_inset area_height =
  if area_height >= 3 then 1 else 0

(* ---- bottom_pane/picker_style.rs ---- *)

type picker_surface = Terminal | Panel

let default_picker_surface = Terminal

(* Fallback is reset-on-reset bold underlined; with a
   background the fill is light/dark gray by luminance and
   the tab is bold, not dim, not underlined. *)
let active_tab_style_plan ~has_background ~is_light
    ~fill_is_reset =
  if (not has_background) || fill_is_reset then
    `Fallback_reset_bold_underlined
  else
    `Filled
      ((if is_light then (220, 220, 220) else (76, 76, 76)),
       `Bold_not_dim_not_underlined)

let render_scroll_indicators_plan ~height ~width ~has_above
    ~has_below =
  if height < 3 || width = 0 then []
  else
    (if has_above then [ ("\226\134\145", 0) ] else [])
    @ if has_below then [ ("\226\134\147", height - 1) ] else []

(* ---- bottom_pane/selection_tabs.rs ---- *)

type selection_tab = {
  st_id : string;
  st_label : string;
  st_header : string;
  st_items : string list;
}

let tab_bar_height ~tabs ~width =
  if tabs > 0 && width > 0 then 1 else 0

let render_tab_bar_plan labels active = (labels, active)

(* The visible window grows left from the active tab, then
   right, while occupied width (label+2 each, one-space
   gaps, two per overflow side) fits.  Overflow hints need
   width >= 5 (left) / >= 7 (right). *)
let render_filled_tab_bar_plan ~labels ~active_idx ~width =
  match labels with
  | [] -> `Empty
  | _ ->
      let active = min active_idx (List.length labels - 1) in
      let widths =
        List.map (fun label -> String.length label + 2) labels
      in
      let occupied start stop =
        let rec sum i acc =
          if i >= stop then acc
          else sum (i + 1) (acc + List.nth widths i)
        in
        sum start 0 + (stop - start - 1)
        + (if start > 0 then 2 else 0)
        + if stop < List.length labels then 2 else 0
      in
      let rec grow_left start =
        if start > 0 && occupied (start - 1) (active + 1) <= width
        then grow_left (start - 1)
        else start
      in
      let start = grow_left active in
      let rec grow_right stop =
        if stop < List.length labels
           && occupied start (stop + 1) <= width
        then grow_right (stop + 1)
        else stop
      in
      let stop = grow_right (active + 1) in
      `Window
        ( start, stop, start > 0 && width >= 5,
          stop < List.length labels && width >= 7 )

(* ---- bottom_pane/status_line.rs ---- *)

type status_line_focus = Focused | Unfocused

type status_content =
  | Native of string
  | Extension of string

let status_content_as_native = function
  | Native line -> Some line
  | Extension _ -> None

(* ---- bottom_pane/status_line_setup.rs ---- *)

let status_line_use_theme_colors_item_id =
  "status-line-use-theme-colors"

(* Every status-line item maps to the same-named preview
   item except ModelName, which previews as Model. *)
let status_line_preview_item = function
  | "ModelName" -> "Model"
  | item -> item

let status_line_preview_items =
  [ "ModelName"; "ModelWithReasoning"; "Reasoning"; "Profile";
    "Provider"; "CurrentDir"; "ProjectRoot"; "Hostname";
    "GitBranch"; "PullRequestNumber"; "BranchChanges";
    "Status"; "Permissions"; "ApprovalMode";
    "ContextRemaining"; "ContextUsed"; "FiveHourLimit";
    "WeeklyLimit"; "CodexVersion"; "ContextWindowSize";
    "UsedTokens"; "TotalInputTokens"; "TotalOutputTokens";
    "ThreadCredits"; "EstimatedThreadCost"; "SessionId";
    "FastMode"; "Daybreak"; "RawOutput"; "ThreadName";
    "ThreadTitle"; "WorkspaceHeadline"; "TaskProgress" ]

type statusline_provider_actions =
  | Provider_hidden
  | Create_and_choose of string option * string option

let status_line_setup_accepts_input_when_disconnected = true

(* ---- bottom_pane/view_stack.rs ---- *)

type view_stack = string list

(* Dialog width is area-4, at least min(area,8), at most
   72; height is the desired height clamped to the area;
   the dialog centers. *)
let dialog_area ~area_x ~area_y ~area_width ~area_height
    ~desired_height =
  let width =
    min 72 (max (min area_width 8) (area_width - 4))
  in
  let height = min desired_height area_height in
  ( area_x + ((area_width - width) / 2),
    area_y + ((area_height - height) / 2), width, height )

type centered_view = string

type dialog_overlay = {
  do_backdrop : string;
  do_dialog : centered_view;
}
