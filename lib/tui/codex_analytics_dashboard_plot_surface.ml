(* Analytics dashboard, chart, chat/summary panels, controls,
   plot annotations, styles, plan window, task descendants and
   token-history filtering.
   Upstream: analytics/{chart,chat_panel,chats,controls,
   dashboard,mouse,normalize,plan,plan_panel,plot,
   plot/annotations,render,styles,summary_panel,tasks,
   tokens}.rs non-test bodies at 52baeae.  Ratatui lines are
   plain strings here (styled spans stay in codex_style);
   host effects (report loads, buffer paint, thread-list
   requests) are explicit state records, hooks and ordered
   effect lists.  Guard order, wording, constants and state
   transitions follow upstream.
   ococ overlap: tui_dialog picker / mini scrollback shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed: day_has_details,
   history_lines, chat_lines, chat_window, list_params,
   control_available, activate_control, render_controls,
   invalidate_mouse_targets, has_complete_attribution,
   Period, plan_action, axis_max, Chart, annotate_missing,
   annotate_selection, annotate_calendar, join_columns,
   series_colors, secondary_style, select_row *)

(* ---- shared analytics vocabulary ---- *)

type section =
  | Summary | Usage | Credits | Activity | Plugins | Skills
  | Chats | Plan

type analytics_unit =
  | Unit_tokens | Unit_count | Unit_credits | Unit_relative_usage

type day_value = { dv_key : string; dv_label : string; dv_value : float }

type analytics_day = {
  ad_date : string; (* ISO yyyy-mm-dd, compared lexicographically *)
  ad_total : float;
  ad_values : day_value list;
}

type analytics_history = {
  ah_unit : analytics_unit;
  ah_updated_at : int option;
  ah_data : analytics_day list;
}

(* plot::Chart *)
type chart = { chart_lines : string list; chart_bands : int }

let find_index_opt predicate list =
  let rec go index = function
    | [] -> None
    | x :: xs -> if predicate x then Some index else go (index + 1) xs
  in
  go 0 list

let clamp lo hi x = max lo (min hi x)
let sat_sub a b = max 0 (a - b)

let repeat_string s n =
  let buf = Buffer.create (String.length s * max 0 n) in
  for _ = 1 to n do Buffer.add_string buf s done;
  Buffer.contents buf

(* Display width approximation used by the plain-line surface:
   byte length, matching upstream for the ASCII labels here;
   multibyte markers count once per codepoint lead byte. *)
let line_width s =
  let n = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr n)
    s;
  !n

let truncate_ellipsis s width =
  if line_width s <= width then s
  else if width <= 0 then ""
  else
    (* keep width-1 columns, then the ellipsis *)
    let buf = Buffer.create (String.length s) in
    let cols = ref 0 in
    let i = ref 0 in
    while !i < String.length s && !cols < width - 1 do
      let c = s.[!i] in
      Buffer.add_char buf c;
      if Char.code c land 0xC0 <> 0x80 then incr cols;
      incr i;
      while
        !i < String.length s && Char.code s.[!i] land 0xC0 = 0x80
      do
        Buffer.add_char buf s.[!i];
        incr i
      done
    done;
    Buffer.contents buf ^ "…"

(* render::columns: left, at least one space of padding, right. *)
let columns left right width =
  let padding = max 1 (width - line_width left - line_width right) in
  left ^ repeat_string " " padding ^ right

(* ---- analytics/styles.rs ---- *)

(* series_colors: Cyan, Magenta, Green, Reset. *)
let series_colors = [ "Cyan"; "Magenta"; "Green"; "Reset" ]

type color_level = Level_true_color | Level_ansi256 | Level_other

type secondary_style_plan =
  | Secondary_dim
  | Secondary_blend of float (* blend(fg, bg, 0.70), best_color *)

(* secondary_style: below TrueColor/Ansi256, or when either
   default colour is unknown, plain dim; otherwise the
   foreground blended 70% toward the background. *)
let secondary_style ~level ~fg_known ~bg_known =
  match level with
  | Level_other -> Secondary_dim
  | Level_true_color | Level_ansi256 ->
      if fg_known && bg_known then Secondary_blend 0.70
      else Secondary_dim

(* select_row: pad to width with spaces, then the whole line
   and every span take the bottom-pane selection style. *)
let select_row line width =
  let padded = line ^ repeat_string " " (sat_sub width (line_width line)) in
  (padded, "selection_style")

(* ---- analytics/render.rs ---- *)

(* join_columns: rows up to the taller side; each left row is
   column-padded to column_width + 4 before the right row's
   spans are appended; missing rows are blank. *)
let join_columns left right column_width =
  let rows = max (List.length left) (List.length right) in
  List.init rows (fun row ->
      let l = Option.value (List.nth_opt left row) ~default:"" in
      let base = columns l "" (column_width + 4) in
      match List.nth_opt right row with
      | Some r -> base ^ r
      | None -> base)

(* ---- analytics/plot.rs ---- *)

(* axis_max: zero peak is 2 for count/tokens, else 1.  The
   half-peak step (floored at 1 for count/tokens) is rounded
   up to the next 1/1.5/2/2.5/3/4/5/7.5/10 multiple of its
   decade -- integral steps only for count/tokens -- and
   doubled; a non-finite or below-peak ceiling falls back to
   the peak itself. *)
let axis_max peak unit =
  let integral = unit = Unit_count || unit = Unit_tokens in
  if peak = 0.0 then if integral then 2.0 else 1.0
  else
    let step =
      if integral then max 1.0 (peak /. 2.0) else peak /. 2.0
    in
    let magnitude = 10.0 ** floor (log10 step) in
    let normalized = step /. magnitude in
    let multiple =
      List.find_opt
        (fun m ->
          m >= normalized
          && ((not integral) || Float.is_integer (m *. magnitude)))
        [ 1.0; 1.5; 2.0; 2.5; 3.0; 4.0; 5.0; 7.5; 10.0 ]
      |> Option.value ~default:10.0
    in
    let ceiling = multiple *. magnitude *. 2.0 in
    if Float.is_finite ceiling && ceiling >= peak then ceiling
    else peak

(* ---- analytics/chart.rs ---- *)

(* day_has_details: false unless the section history is ready
   and the day at day_index in the section range exists in
   the report with some non-zero value. *)
let day_has_details ~history ~range_dates ~day_index =
  match history with
  | None -> false
  | Some history ->
      let date = List.nth_opt range_dates day_index in
      List.exists
        (fun day ->
          (match date with Some d -> day.ad_date = d | None -> false)
          && List.exists (fun v -> v.dv_value <> 0.0) day.ad_values)
        history.ah_data

type history_lines_input = {
  hl_section : section;
  hl_width : int;
  hl_height : int;
  hl_message : string option; (* state message when not ready *)
  hl_history : analytics_history option;
  hl_range_dates : string list; (* section range, ascending *)
  hl_cursor : int;
  hl_zoomed : bool;
  hl_detail : int option;
  hl_group : int;
  hl_business : bool;
  hl_viewport_height : int;
  hl_categories : day_value list;
  hl_tool_name : string -> string;
  hl_model_name : string -> string;
  hl_group_label : string;
  hl_selected_date_label : string; (* "%b %-d" of cursor day *)
  hl_plot : analytics_day option list -> day_value list -> int
            -> int -> int -> chart;
  hl_format_amount : float -> string;
  hl_format_credit_amount : float -> string;
  hl_format_compact_amount : float -> string;
  hl_updated_label : string option; (* "Updated ... UTC" *)
}

(* history_lines: not-ready shows the state message (or
   nothing); empty data shows the no-data line.  Otherwise a
   total header (relative units, or formatted total with the
   section unit; Activity inserts "reported"), the zoomed
   Usage approximation note, the group-3 origin note, the
   plot (side-by-side with a 44-wide table at width >= 140
   when zoomed) or a no-activity line, then the selected-day
   table: date + summary, zoomed column header, category
   rows sorted by |value| descending with a "{n} more"
   remainder past the row budget (viewport/4, at least 4,
   when zoomed; 4 otherwise), at most 2 rows unzoomed.
   An empty Plugins/Activity/Skills breakdown collapses the
   table to one not-reported/no-{unit} line, preserving the
   measured allocation with blanks.  Unzoomed appends the
   updated-at line. *)
let history_lines input =
  match input.hl_history with
  | None ->
      { chart_lines =
          (match input.hl_message with
           | Some m -> [ m ] | None -> []);
        chart_bands = 0 }
  | Some history when history.ah_data = [] ->
      { chart_lines = [ "No data reported for this range." ];
        chart_bands = 0 }
  | Some history ->
      let days =
        List.map
          (fun date ->
            ( date,
              List.find_opt
                (fun day -> day.ad_date = date)
                history.ah_data ))
          input.hl_range_dates
      in
      let cursor = min input.hl_cursor (List.length days - 1) in
      let day = snd (List.nth days cursor) in
      let expanded = input.hl_zoomed && input.hl_detail <> None in
      let categories =
        List.map
          (fun c ->
            let label =
              if input.hl_section = Plugins
                 || input.hl_section = Skills
              then input.hl_tool_name c.dv_label
              else c.dv_label
            in
            let label =
              if input.hl_group = 2 then input.hl_model_name label
              else label
            in
            { c with dv_label = label })
          input.hl_categories
      in
      let unit =
        match input.hl_section with
        | Usage when history.ah_unit = Unit_tokens -> "tokens"
        | Summary -> "tokens"
        | Activity -> "messages"
        | Plugins -> "calls"
        | Skills -> "uses"
        | Usage | Credits | Chats | Plan -> "credits"
      in
      let empty_breakdown =
        (input.hl_section = Plugins || input.hl_section = Activity
         || input.hl_section = Skills)
        && (match day with
            | None -> true
            | Some d ->
                d.ad_total = 0.0
                && List.for_all
                     (fun v -> v.dv_value = 0.0)
                     d.ad_values)
      in
      let relative = history.ah_unit = Unit_relative_usage in
      let format_amount =
        if history.ah_unit = Unit_credits then
          input.hl_format_credit_amount
        else input.hl_format_amount
      in
      let total =
        List.fold_left (fun acc d -> acc +. d.ad_total) 0.0
          history.ah_data
      in
      let formatted_total =
        if abs_float total >= 1000.0 then
          input.hl_format_compact_amount total
        else format_amount total
      in
      let lines = ref [] in
      let push l = lines := !lines @ [ l ] in
      push
        (if relative then "Total usage · relative units"
         else
           Printf.sprintf "%s %s%s" formatted_total
             (if input.hl_section = Activity then "reported "
              else "")
             unit);
      if input.hl_section = Usage && not input.hl_business
         && input.hl_zoomed
      then push "Approximate · may be delayed up to 6 hours";
      if input.hl_group = 3 then
        push "All usage by how each turn started";
      let has_activity =
        List.exists
          (fun d ->
            d.ad_total <> 0.0
            || List.exists (fun v -> v.dv_value <> 0.0) d.ad_values)
          history.ah_data
      in
      let side_by_side =
        input.hl_zoomed && input.hl_width >= 140
        && input.hl_height > 0
      in
      let plot_width =
        if side_by_side then input.hl_width - 48 else input.hl_width
      in
      let bands = ref 0 in
      if has_activity && input.hl_height > 0 then begin
        let plotted =
          input.hl_plot (List.map snd days) categories cursor
            plot_width input.hl_height
        in
        bands := plotted.chart_bands;
        lines := !lines @ plotted.chart_lines
      end
      else if not has_activity then
        push
          (if input.hl_section = Plugins
              || input.hl_section = Activity
              || input.hl_section = Skills
           then Printf.sprintf "No %s reported in this range." unit
           else "No activity reported in this range.");
      let chart_end = List.length !lines in
      let table_width =
        if side_by_side then 44 else min input.hl_width 56
      in
      push "";
      if input.hl_zoomed then push (repeat_string "─" table_width);
      let table_start = List.length !lines in
      let summary =
        match day with
        | None -> " · Not reported"
        | Some d
          when d.ad_total = 0.0
               && List.for_all
                    (fun v -> v.dv_value = 0.0)
                    d.ad_values ->
            " · No activity (0)"
        | Some d when relative ->
            Printf.sprintf " · %s usage units"
              (input.hl_format_amount d.ad_total)
        | Some d ->
            Printf.sprintf " · %s %s"
              (if expanded then string_of_float d.ad_total
               else format_amount d.ad_total)
              unit
      in
      push
        (truncate_ellipsis
           (input.hl_selected_date_label ^ summary) table_width);
      if input.hl_zoomed then begin
        let left =
          match input.hl_section with
          | Plugins -> "Plugin"
          | Skills -> "Skill"
          | Chats -> "Chat"
          | Summary | Usage | Credits | Activity | Plan ->
              input.hl_group_label
        in
        let right =
          if history.ah_unit = Unit_tokens then "Tokens"
          else if input.hl_section = Usage then "Share"
          else if input.hl_section = Activity then "Messages"
          else if input.hl_section = Plugins then "Calls"
          else if input.hl_section = Skills then "Uses"
          else "Credits"
        in
        push (columns left right table_width)
      end;
      let values =
        List.mapi
          (fun index category ->
            let value =
              match day with
              | None -> 0.0
              | Some d ->
                  (match
                     List.find_opt
                       (fun v -> v.dv_key = category.dv_key)
                       d.ad_values
                   with
                   | Some v -> v.dv_value
                   | None -> 0.0)
            in
            (index, { category with dv_value = value }))
          categories
        |> List.sort (fun (_, a) (_, b) ->
               compare (abs_float b.dv_value)
                 (abs_float a.dv_value))
      in
      let row_budget =
        if input.hl_zoomed then max 4 (input.hl_viewport_height / 4)
        else 4
      in
      let shown, remainder =
        if (not expanded) && List.length values > row_budget then
          let rec split n acc = function
            | [] -> (List.rev acc, [])
            | rest when n = 0 -> (List.rev acc, rest)
            | x :: xs -> split (n - 1) (x :: acc) xs
          in
          let kept, rest = split (row_budget - 1) [] values in
          ( kept,
            Some
              ( Printf.sprintf "%d more" (List.length rest),
                List.fold_left
                  (fun acc (_, v) -> acc +. v.dv_value)
                  0.0 rest ) )
        else (values, None)
      in
      let rows =
        List.map
          (fun (index, v) ->
            ( Printf.sprintf "● %s" v.dv_label,
              v.dv_value,
              List.nth series_colors (min index 3) ))
          shown
        @ (match remainder with
           | Some (label, value) ->
               [ ("… " ^ label, value, "Dim") ]
           | None -> [])
      in
      let row_limit = if input.hl_zoomed then max_int else 2 in
      List.iteri
        (fun i (label, value, _color) ->
          if i < row_limit then begin
            let amount =
              match day with
              | None -> "—"
              | Some d
                when input.hl_section = Usage
                     && history.ah_unit <> Unit_tokens ->
                  Printf.sprintf "%.1f%%"
                    (if d.ad_total = 0.0 then 0.0
                     else value /. d.ad_total *. 100.0)
              | Some _ when expanded -> string_of_float value
              | Some _ -> format_amount value
            in
            push
              (columns
                 (truncate_ellipsis label
                    (sat_sub table_width
                       (String.length amount + 2)))
                 amount table_width)
          end)
        rows;
      if empty_breakdown then begin
        let table_end = List.length !lines in
        let kept =
          List.filteri (fun i _ -> i < table_start) !lines
        in
        let note =
          truncate_ellipsis
            (match day with
             | None ->
                 Printf.sprintf "Data not reported for %s."
                   input.hl_selected_date_label
             | Some _ ->
                 Printf.sprintf "No %s reported for %s." unit
                   input.hl_selected_date_label)
            table_width
        in
        let blanks =
          List.init
            (max 0 (table_end - table_start - 1))
            (fun _ -> "")
        in
        lines := kept @ (note :: blanks)
      end;
      (if not input.hl_zoomed then
         match input.hl_updated_label with
         | Some label -> push label
         | None -> ());
      let final_lines =
        if side_by_side then
          let head =
            List.filteri (fun i _ -> i < chart_end) !lines
          in
          let table =
            List.filteri (fun i _ -> i > chart_end) !lines
          in
          join_columns head table plot_width
        else !lines
      in
      { chart_lines = final_lines; chart_bands = !bands }

(* ---- analytics/chats.rs ---- *)

type thread_list_params = {
  tlp_include_attached_threads : bool;
  tlp_current_account_only : bool;
  tlp_limit : int option;
  tlp_sort_key : string option;
  tlp_sort_direction : string option;
  tlp_model_providers : string list option;
  tlp_archived : bool option;
  tlp_cursor : string option;
  tlp_ancestor_thread_id : string option;
  tlp_use_state_db_only : bool;
}

(* list_params: current account only, unarchived, newest
   first, at most 100, no provider filter list (empty, not
   absent), state DB not required; every other filter absent. *)
let list_params =
  { tlp_include_attached_threads = false;
    tlp_current_account_only = true;
    tlp_limit = Some 100;
    tlp_sort_key = Some "UpdatedAt";
    tlp_sort_direction = Some "Desc";
    tlp_model_providers = Some [];
    tlp_archived = Some false;
    tlp_cursor = None;
    tlp_ancestor_thread_id = None;
    tlp_use_state_db_only = false }

(* ---- analytics/mouse.rs ---- *)

type mouse_targets = {
  mt_context : string option;
  mt_tab_hits : (string * int * int * int * int) list;
  mt_control_hits : (string * int * int * int * int) list;
}

(* invalidate_mouse_targets: drop the mouse context and both
   hit lists (labels may have changed width). *)
let invalidate_mouse_targets _targets =
  { mt_context = None; mt_tab_hits = []; mt_control_hits = [] }

(* ---- analytics/controls.rs ---- *)

type control =
  | Control_range | Control_group | Control_model
  | Control_task_metric | Control_dashboard
  | Control_plan_window | Control_zero_credit_groups

type controls_state = {
  cs_visible_sections : section list;
  cs_section : section;
  cs_section_has_report : bool;
  cs_group_option_count : int;
  cs_business : bool;
  cs_chats_detail : int option;
}

(* control_available: nothing is available with no visible
   sections.  Range needs a report, Group more than one
   option, Model the business Usage section, TaskMetric the
   non-business Chats section, Dashboard always, PlanWindow
   the Plan section, ZeroCreditGroups a business Chats detail. *)
let control_available state control =
  if state.cs_visible_sections = [] then false
  else
    match control with
    | Control_range -> state.cs_section_has_report
    | Control_group -> state.cs_group_option_count > 1
    | Control_model -> state.cs_section = Usage && state.cs_business
    | Control_task_metric ->
        state.cs_section = Chats && not state.cs_business
    | Control_dashboard -> true
    | Control_plan_window -> state.cs_section = Plan
    | Control_zero_credit_groups ->
        state.cs_section = Chats && state.cs_business
        && state.cs_chats_detail <> None

type activate_state = {
  as_show_zero_credit_groups : bool;
  as_follow_selection : bool;
  as_token_model : string option;
  as_token_models : string list;
  as_group : int;
  as_group_options : int list;
  as_chat_metric : int;
  as_task_metrics : int list;
  as_chats_detail : int option;
}

type activate_effect =
  | Fx_invalidate_mouse_targets
  | Fx_change_range
  | Fx_toggle_dashboard
  | Fx_plan_move_right
  | Fx_load_report of section

(* activate_control: unavailable controls do nothing at all.
   Otherwise mouse targets are invalidated first, then:
   ZeroCreditGroups toggles; Range cycles the range;
   Dashboard toggles zoom; PlanWindow moves right and follows
   the selection; Model advances to the next token model
   (wrapping to none past the last, starting at the first)
   and reloads Usage; Group advances cyclically (unknown
   current group restarts at the first option) and reloads;
   TaskMetric advances cyclically and clears the chats detail. *)
let activate_control ~available ~section state control =
  if not available then (state, [])
  else
    let base = [ Fx_invalidate_mouse_targets ] in
    match control with
    | Control_zero_credit_groups ->
        ( { state with
            as_show_zero_credit_groups =
              not state.as_show_zero_credit_groups },
          base )
    | Control_range -> (state, base @ [ Fx_change_range ])
    | Control_dashboard -> (state, base @ [ Fx_toggle_dashboard ])
    | Control_plan_window ->
        ( { state with as_follow_selection = true },
          base @ [ Fx_plan_move_right ] )
    | Control_model ->
        let next =
          match state.as_token_model with
          | Some model ->
              (match
                 find_index_opt
                   (fun candidate -> candidate = model)
                   state.as_token_models
               with
               | Some index ->
                   List.nth_opt state.as_token_models (index + 1)
               | None -> List.nth_opt state.as_token_models 0)
          | None -> List.nth_opt state.as_token_models 0
        in
        ( { state with as_token_model = next },
          base @ [ Fx_load_report Usage ] )
    | Control_group ->
        let next_index =
          match
            find_index_opt
              (fun group -> group = state.as_group)
              state.as_group_options
          with
          | Some index ->
              (index + 1) mod List.length state.as_group_options
          | None -> 0
        in
        ( { state with
            as_group = List.nth state.as_group_options next_index },
          base @ [ Fx_load_report section ] )
    | Control_task_metric ->
        let index =
          match
            find_index_opt
              (fun metric -> metric = state.as_chat_metric)
              state.as_task_metrics
          with
          | Some i -> i
          | None -> 0
        in
        ( { state with
            as_chat_metric =
              List.nth state.as_task_metrics
                ((index + 1) mod List.length state.as_task_metrics);
            as_chats_detail = None },
          base )

type render_controls_input = {
  rc_area_width : int;
  rc_area_height : int;
  rc_area_x : int;
  rc_area_y : int;
  rc_show_help : bool;
  rc_visible_sections : section list;
  rc_available : control -> bool;
  rc_range : int; (* 0 = 7d, 1 = 30d *)
  rc_interval_label : string;
  rc_group_label : string;
  rc_token_model : string option;
  rc_task_metric_label : string;
  rc_plan_window : int; (* 0 = 5-hour, 1 = Weekly *)
  rc_plan_hints : string; (* joined left/right hints, may be "" *)
  rc_zoomed : bool;
  rc_dashboard_hint : string option;
  rc_updated_label : string; (* "" when unknown *)
}

(* render_controls: hits are cleared first; an empty area
   paints nothing, help paints only "Usage shortcuts", and no
   visible sections paints nothing.  Range (r, 7d/30d with
   the active side accented, plus the interval) sits on row
   0; Group (g) and Model (m) move to row 1 below width 100
   when Range is present; TaskMetric (s sort:) stays on row
   0; PlanWindow (5-hour / Weekly) moves to row 1 below
   width 100; Dashboard is inserted at the front of row 0
   only when not zoomed, with the accept hint when bound.
   Rows paint up to height-1, controls separated by " · ",
   truncated to the remaining width, each non-empty hit
   recorded; the updated-at metadata paints on the last row. *)
let render_controls input =
  if input.rc_area_width <= 0 || input.rc_area_height <= 0 then
    ([], [])
  else if input.rc_show_help then ([ "Usage shortcuts" ], [])
  else if input.rc_visible_sections = [] then ([], [])
  else
    let width = input.rc_area_width in
    let rows = [| []; [] |] in
    let push row item = rows.(row) <- rows.(row) @ [ item ] in
    let report = input.rc_available Control_range in
    if report then
      push 0
        ( Control_range,
          Printf.sprintf "r %s/%s · %s"
            (if input.rc_range = 0 then "7d*" else "7d")
            (if input.rc_range = 1 then "30d*" else "30d")
            input.rc_interval_label );
    let option_row = if width < 100 && report then 1 else 0 in
    if input.rc_available Control_group then
      push option_row
        (Control_group, "g " ^ input.rc_group_label);
    if input.rc_available Control_model then
      push option_row
        ( Control_model,
          "m "
          ^ Option.value input.rc_token_model
              ~default:"All models" );
    if input.rc_available Control_task_metric then
      push 0
        ( Control_task_metric,
          "s sort: " ^ input.rc_task_metric_label );
    if input.rc_available Control_plan_window then begin
      let row = if width < 100 then 1 else 0 in
      let hints =
        if input.rc_plan_hints = "" then ""
        else input.rc_plan_hints ^ " "
      in
      push row
        ( Control_plan_window,
          Printf.sprintf "%s%s / %s" hints
            (if input.rc_plan_window = 0 then "5-hour*"
             else "5-hour")
            (if input.rc_plan_window = 1 then "Weekly*"
             else "Weekly") )
    end;
    if not input.rc_zoomed then begin
      let dashboard =
        "Dashboard"
        ^ (match input.rc_dashboard_hint with
           | Some hint -> " · " ^ hint ^ " focus"
           | None -> "")
      in
      rows.(0) <- (Control_dashboard, dashboard) :: rows.(0)
    end;
    let painted = ref [] in
    let hits = ref [] in
    let row_count = min 2 (sat_sub input.rc_area_height 1) in
    for row = 0 to row_count - 1 do
      let x = ref input.rc_area_x in
      let line = Buffer.create width in
      List.iter
        (fun (key, text) ->
          if !x > input.rc_area_x then begin
            Buffer.add_string line " · ";
            x := !x + 3
          end;
          let remaining =
            sat_sub (input.rc_area_x + width) !x
          in
          if remaining > 0 then begin
            let text = truncate_ellipsis text remaining in
            let hit_width = line_width text in
            Buffer.add_string line text;
            if hit_width > 0 then
              hits :=
                !hits
                @ [ ( key, !x, input.rc_area_y + row, hit_width, 1 ) ];
            x := !x + hit_width
          end)
        rows.(row);
      painted := !painted @ [ Buffer.contents line ]
    done;
    let metadata =
      truncate_ellipsis input.rc_updated_label width
    in
    (!painted @ [ metadata ], !hits)

(* The interval label render_controls formats from the section
   date range: same year "Jan 1–Jan 7, 2026"; different years
   below width 50 numeric "12/30/2025–01/05/2026", otherwise
   both sides carry the year. *)
let controls_interval_label ~width ~start_year ~end_year
    ~start_short ~end_short ~start_numeric ~end_numeric
    ~start_long ~end_long =
  if start_year <> end_year && width < 50 then
    start_numeric ^ "–" ^ end_numeric
  else if start_year = end_year then start_short ^ "–" ^ end_long
  else start_long ^ "–" ^ end_long
  |> fun label ->
  ignore end_short;
  label

(* ---- analytics/normalize.rs ---- *)

type attribution_record = {
  ar_date : string;
  ar_has_attribution : bool;
}

(* has_complete_attribution: every record's date (first 10
   chars) must parse as %Y-%m-%d or the whole check errors
   with "Analytics returned an invalid date."; records inside
   [start, end] must carry attribution. *)
let has_complete_attribution records start_date end_date =
  let valid_date s =
    String.length s = 10 && s.[4] = '-' && s.[7] = '-'
    && (let digits a b =
          let ok = ref true in
          for i = a to b do
            if s.[i] < '0' || s.[i] > '9' then ok := false
          done;
          !ok
        in
        digits 0 3 && digits 5 6 && digits 8 9)
    && (let num a b =
          int_of_string (String.sub s a (b - a + 1))
        in
        let year = num 0 3 and month = num 5 6 and day = num 8 9 in
        let leap =
          year mod 4 = 0 && (year mod 100 <> 0 || year mod 400 = 0)
        in
        let month_days =
          [| 31; (if leap then 29 else 28); 31; 30; 31; 30; 31;
             31; 30; 31; 30; 31 |]
        in
        month >= 1 && month <= 12 && day >= 1
        && day <= month_days.(month - 1))
  in
  List.fold_left
    (fun acc record ->
      match acc with
      | Error _ -> acc
      | Ok complete ->
          let date =
            if String.length record.ar_date >= 10 then
              String.sub record.ar_date 0 10
            else record.ar_date
          in
          if not (valid_date date) then
            Error "Analytics returned an invalid date."
          else
            Ok
              (complete
              && (date < start_date || date > end_date
                  || record.ar_has_attribution)))
    (Ok true) records

(* ---- analytics/plan.rs ---- *)

(* Period *)
type period = {
  period_id : string;
  period_start : string; (* DateTime<Utc> *)
  period_end : string;
  period_complete : bool;
  period_used : float option;
  period_breakdowns : string list option;
}

(* ---- analytics/plan_panel.rs ---- *)

type list_action =
  | Action_move_left | Action_move_right | Action_move_up
  | Action_move_down | Action_jump_top | Action_jump_bottom
  | Action_accept | Action_cancel | Action_page_down
  | Action_page_up

type plan_state = {
  ps_window : int; (* 0 or 1, toggled by left/right *)
  ps_cursor : int array; (* per window *)
  ps_expanded : string option array; (* per window *)
  ps_period_ids : string list array; (* per window, ready report *)
  ps_is_done : bool;
  ps_follow_selection : bool;
  ps_scroll_offset : int;
  ps_viewport_height : int;
  ps_zoomed : bool;
  ps_follow_on_focus : bool;
}

(* plan_action: left/right flip the window; up/down/jump move
   the current window's cursor within its period count;
   Accept toggles expansion of the cursor period; Cancel
   collapses an expansion, else finishes; PageDown/PageUp
   scroll by the viewport and stop following.  A cursor move
   clears expansion; an unzoomed window/cursor change arms
   follow-selection-on-focus. *)
let plan_action state action =
  let window = state.ps_window in
  let periods = state.ps_period_ids.(window) in
  let count = List.length periods in
  let cursor = ref state.ps_cursor.(window) in
  let previous_cursor = !cursor in
  let scroll_offset = ref state.ps_scroll_offset in
  let follow = ref state.ps_follow_selection in
  let is_done = ref state.ps_is_done in
  let new_window = ref window in
  let expanded = Array.copy state.ps_expanded in
  (match action with
   | Some (Action_move_left | Action_move_right) ->
       new_window := window lxor 1
   | Some Action_move_up -> cursor := sat_sub !cursor 1
   | Some Action_move_down ->
       cursor := min (!cursor + 1) (sat_sub count 1)
   | Some Action_jump_top -> cursor := 0
   | Some Action_jump_bottom -> cursor := sat_sub count 1
   | Some Action_accept ->
       (match List.nth_opt periods !cursor with
        | Some id ->
            expanded.(window) <-
              (if expanded.(window) = Some id then None
               else Some id)
        | None -> ())
   | Some Action_cancel ->
       let had = expanded.(window) <> None in
       expanded.(window) <- None;
       is_done := !is_done || not had
   | Some Action_page_down ->
       scroll_offset := !scroll_offset + state.ps_viewport_height;
       follow := false
   | Some Action_page_up ->
       scroll_offset :=
         sat_sub !scroll_offset state.ps_viewport_height;
       follow := false
   | None -> ());
  if !cursor <> previous_cursor then expanded.(window) <- None;
  let cursors = Array.copy state.ps_cursor in
  cursors.(window) <- !cursor;
  { state with
    ps_window = !new_window;
    ps_cursor = cursors;
    ps_expanded = expanded;
    ps_is_done = !is_done;
    ps_follow_selection = !follow;
    ps_scroll_offset = !scroll_offset;
    ps_follow_on_focus =
      state.ps_follow_on_focus
      || ((not state.ps_zoomed)
          && (!new_window <> window
              || !cursor <> previous_cursor)) }

(* ---- analytics/plot/annotations.rs ---- *)

type plot_layout = {
  pl_count : int;
  pl_height : int;
  pl_start : int;
  pl_axis_width : int;
  pl_baseline : int;
  pl_marker_row : int;
  pl_plot_width : int;
  pl_width : int;
  pl_center : int -> int; (* column centre of visible index *)
}

type cell_paint = {
  cp_x : int;
  cp_y : int;
  cp_text : string;
  cp_style : string;
}

(* annotate_missing: every visible day except the cursor that
   is unreported gets a dim "—" on the bottom row, and a
   reported all-zero day a dim "0"; reported activity is
   left alone (the cursor's own callout covers it). *)
let annotate_missing layout ~cursor ~days ~values =
  List.init layout.pl_count (fun index ->
      let absolute = layout.pl_start + index in
      if absolute = cursor then None
      else
        let marker =
          match List.nth_opt days absolute with
          | Some None -> Some "—"
          | Some (Some day)
            when day.ad_total = 0.0
                 && List.for_all
                      (fun v -> v = 0.0)
                      (Option.value
                         (List.nth_opt values absolute)
                         ~default:[]) ->
              Some "0"
          | _ -> None
        in
        Option.map
          (fun text ->
            { cp_x = layout.pl_center index;
              cp_y = layout.pl_height;
              cp_text = text;
              cp_style = "dim" })
          marker)
  |> List.filter_map Fun.id

type selection_input = {
  si_layout : plot_layout;
  si_cursor : int;
  si_days : analytics_day option list;
  si_values : float list list;
  si_peak : float;
  si_format_amount : float -> string;
  si_occupied : int -> int -> bool; (* buffer cell non-blank *)
  si_light_background : bool option;
}

(* annotate_selection: the cursor label gets first choice of
   space, then (for ranges of at most 7 days) other reported
   non-zero days.  A label wider than the plot is skipped
   whole.  It sits just past the bar cap (above positive,
   below negative), shifting away from neighbouring bars
   until its occupied span is blank or the edge is hit --
   still blocked means skipped.  A dotted guide connects any
   gap.  The cursor label is bold (white unless the default
   background is light), others dim; the cursor marker "▲"
   always paints on the marker row. *)
let annotate_selection input =
  let layout = input.si_layout in
  let others =
    if List.length input.si_days <= 7 then
      List.init layout.pl_count (fun i -> layout.pl_start + i)
      |> List.filter (fun index ->
             index <> input.si_cursor
             &&
             match List.nth_opt input.si_days index with
             | Some (Some day) ->
                 day.ad_total <> 0.0
                 || List.exists
                      (fun v -> v <> 0.0)
                      (Option.value
                         (List.nth_opt input.si_values index)
                         ~default:[])
             | _ -> false)
    else []
  in
  let paints = ref [] in
  List.iter
    (fun index ->
      let day =
        Option.value (List.nth_opt input.si_days index)
          ~default:None
      in
      let total =
        match day with Some d -> d.ad_total | None -> 0.0
      in
      let label =
        match day with
        | None -> "—"
        | Some _ -> input.si_format_amount total
      in
      let label_width = line_width label in
      if label_width <= layout.pl_plot_width then begin
        let x = layout.pl_center (index - layout.pl_start) in
        let label_x =
          clamp layout.pl_axis_width
            (layout.pl_width - label_width)
            (sat_sub x (label_width / 2))
        in
        let occupied_lo =
          max layout.pl_axis_width (sat_sub label_x 1)
        in
        let occupied_hi =
          min layout.pl_width (label_x + label_width + 1)
        in
        let blocked y =
          let rec go col =
            col < occupied_hi
            && (input.si_occupied col y || go (col + 1))
          in
          go occupied_lo
        in
        let below = total < 0.0 in
        let extent =
          List.fold_left
            (fun acc v ->
              acc +. (if below then min 0.0 (-.v) else max 0.0 v))
            0.0
            (Option.value (List.nth_opt input.si_values index)
               ~default:[])
        in
        (* band amount: positive band keeps positives, the
           negative band keeps magnitudes of negatives *)
        let extent =
          if below then
            List.fold_left
              (fun acc v -> acc +. max 0.0 (-.v))
              0.0
              (Option.value (List.nth_opt input.si_values index)
                 ~default:[])
          else extent
        in
        let rows =
          min layout.pl_height
            (int_of_float
               (ceil
                  (extent *. float_of_int layout.pl_height
                   /. input.si_peak)))
        in
        let cap =
          if below then layout.pl_baseline + rows
          else layout.pl_baseline - rows
        in
        let label_y =
          ref (if below then cap + 1 else sat_sub cap 1)
        in
        let shifting = ref true in
        while !shifting && blocked !label_y do
          if below && !label_y + 1 < layout.pl_marker_row then
            incr label_y
          else if (not below) && !label_y > 0 then decr label_y
          else shifting := false
        done;
        if !label_y >= 0 && not (blocked !label_y) then begin
          let style =
            if index = input.si_cursor then
              match input.si_light_background with
              | Some true -> "bold"
              | _ -> "bold white"
            else "dim"
          in
          let guide_lo, guide_hi =
            if below then (cap + 1, !label_y)
            else (!label_y + 1, cap)
          in
          for y = guide_lo to guide_hi - 1 do
            if not (input.si_occupied x y) then
              paints :=
                !paints
                @ [ { cp_x = x; cp_y = y; cp_text = "┊";
                      cp_style = style } ]
          done;
          paints :=
            !paints
            @ [ { cp_x = label_x; cp_y = !label_y;
                  cp_text = label; cp_style = style } ]
        end
      end)
    (input.si_cursor :: others);
  !paints
  @ [ { cp_x =
          layout.pl_center (input.si_cursor - layout.pl_start);
        cp_y = layout.pl_marker_row;
        cp_text = "▲";
        cp_style = "accent" } ]

(* annotate_calendar: endpoints get priority, then weekly
   ticks in reverse (every day for ranges of at most 7).
   Labels are "%b %-d", shrinking to "%-d" when the plot is
   narrow or the label cannot fit; a label still too wide,
   or colliding with an already-placed label (one column of
   clearance), is skipped.  The cursor date is accented and
   underlined, others secondary; all sit below the marker. *)
let annotate_calendar layout ~cursor ~day_count ~labels =
  let occupied = Array.make layout.pl_width false in
  let paints = ref [] in
  let order =
    0 :: List.init (max 0 (layout.pl_count - 1))
           (fun i -> layout.pl_count - 1 - i)
  in
  List.iter
    (fun index ->
      let absolute = layout.pl_start + index in
      if
        day_count <= 7 || absolute mod 7 = 0
        || index + 1 = layout.pl_count
      then
        match List.nth_opt labels absolute with
        | None -> ()
        | Some (long_label, short_label) ->
            let label =
              if day_count <= 7
                 && layout.pl_plot_width / max 1 layout.pl_count < 7
              then short_label
              else long_label
            in
            let label =
              if line_width label > layout.pl_plot_width then
                short_label
              else label
            in
            if line_width label <= layout.pl_plot_width then begin
              let len = String.length label in
              let offset =
                clamp layout.pl_axis_width
                  (layout.pl_width - len)
                  (sat_sub (layout.pl_center index) (len / 2))
              in
              let lo = sat_sub offset 1 in
              let hi = min layout.pl_width (offset + len + 1) in
              let collides =
                let rec go i =
                  i < hi && (occupied.(i) || go (i + 1))
                in
                go lo
              in
              if not collides then begin
                for i = offset to offset + len - 1 do
                  if i < layout.pl_width then occupied.(i) <- true
                done;
                paints :=
                  !paints
                  @ [ { cp_x = offset;
                        cp_y = layout.pl_marker_row + 1;
                        cp_text = label;
                        cp_style =
                          (if absolute = cursor then
                             "accent underlined"
                           else "secondary") } ]
              end
            end)
    order;
  !paints

(* ---- analytics/chat_panel.rs ---- *)

type chat_row = {
  cr_title : string;
  cr_credits : string option; (* formatted lifetime credits *)
  cr_usd_micros : int option;
  cr_groups : (string * string * string * string * int) list;
    (* model, effort, speed, formatted credits, micros *)
  cr_zero_groups : int;
}

type chat_lines_input = {
  cl_width : int;
  cl_message : string option;
  cl_rows : chat_row list option; (* None = not ready *)
  cl_cursor : int;
  cl_section_is_chats : bool;
  cl_detail : int option;
  cl_show_zero_credit_groups : bool;
  cl_viewport_height : int;
  cl_wrap : string list -> int -> string list;
}

(* chat_window: the budget is the viewport minus header,
   coverage, the wrapped range line and 2; neighbours expand
   upward first, then downward, while whole rows fit.  The
   selection range tracks the cursor row; a blank, the
   "Showing a–b of n chats" line and coverage follow. *)
let chat_window ~viewport_height ~lines ~rows ~coverage ~wrap
    ~width ~cursor =
  let count = List.length rows in
  let range_height =
    List.length
      (wrap
         [ Printf.sprintf "Showing %d–%d of %d chats" count count
             count ]
         width)
  in
  let budget =
    sat_sub viewport_height
      (List.length lines + List.length coverage + range_height + 2)
  in
  let cursor = min cursor (count - 1) in
  let row_len i = List.length (List.nth rows i) in
  let first = ref cursor in
  let stop = ref (cursor + 1) in
  let used = ref (row_len cursor) in
  while
    !first > 0 && !used + row_len (!first - 1) <= budget
  do
    decr first;
    used := !used + row_len !first
  done;
  while !stop < count && !used + row_len !stop <= budget do
    used := !used + row_len !stop;
    incr stop
  done;
  let out = ref lines in
  let selection = ref (0, 1) in
  for index = !first to !stop - 1 do
    let row = List.nth rows index in
    if index = cursor then
      selection :=
        (List.length !out, List.length !out + List.length row);
    out := !out @ row
  done;
  out := !out @ [ "" ];
  out :=
    !out
    @ wrap
        [ Printf.sprintf "Showing %d–%d of %d chats" (!first + 1)
            !stop count ]
        width;
  (!out @ coverage, !selection)

(* chat_lines: header, optional state message; not-ready and
   empty stop at selection 0..1 ("No recent local chats.").
   Missing estimates are counted; USD appears when any row
   carries it, stacking under the title below width 70.
   Rows carry the › cursor, detail expands model/effort/
   speed groups (zero-credit groups hidden unless shown,
   sorted by credits descending, table at width >= 70), the
   zero-group toggle hint, and coverage closes the window. *)
let chat_lines input =
  let row_width = clamp 1 97 input.cl_width in
  let width = max 1 (sat_sub row_width 1) in
  let wrap lines = input.cl_wrap lines width in
  let lines =
    ref (wrap [ "Active in past 30 days · sorted by lifetime credits" ])
  in
  (match input.cl_message with
   | Some message -> lines := !lines @ wrap [ message ]
   | None -> ());
  match input.cl_rows with
  | None -> (!lines, (0, 1))
  | Some [] ->
      (!lines @ wrap [ "No recent local chats." ], (0, 1))
  | Some chats ->
      let missing =
        List.length
          (List.filter (fun r -> r.cr_credits = None) chats)
      in
      if missing > 0 then
        lines :=
          !lines
          @ wrap
              [ Printf.sprintf "%d chat estimate%s unavailable"
                  missing
                  (if missing = 1 then "" else "s") ];
      lines := !lines @ [ "" ];
      let show_usd =
        List.exists (fun r -> r.cr_usd_micros <> None) chats
      in
      let stacked = show_usd && width < 70 in
      lines :=
        !lines
        @ wrap
            [ columns "  Chat"
                (if stacked then "Est. $ / credits"
                 else if show_usd then
                   "Est. $ spent  Lifetime credits"
                 else "Lifetime credits")
                width ];
      let rows =
        List.mapi
          (fun index chat ->
            let selected =
              input.cl_section_is_chats && index = input.cl_cursor
            in
            let amount =
              Option.value chat.cr_credits ~default:"—"
            in
            let amount =
              if show_usd then
                let usd =
                  match chat.cr_usd_micros with
                  | Some micros ->
                      Printf.sprintf "$%.2f"
                        (float_of_int micros /. 1_000_000.0)
                  | None -> "—"
                in
                Printf.sprintf "%12s  %16s" usd amount
              else amount
            in
            let label =
              Printf.sprintf "%s %s"
                (if selected then "›" else " ")
                chat.cr_title
            in
            let label_width =
              if stacked then width
              else sat_sub width (String.length amount + 1)
            in
            let truncated = line_width label > label_width in
            let row =
              if stacked then
                [ truncate_ellipsis label label_width;
                  "  " ^ String.trim amount ]
              else
                [ columns
                    (truncate_ellipsis label label_width)
                    amount width ]
            in
            let header_len = List.length row in
            let details = ref [] in
            if input.cl_detail = Some index
               && chat.cr_credits <> None
            then begin
              details :=
                [ "  " ^ repeat_string "─" (sat_sub width 2) ];
              if truncated then
                details := !details @ [ "    " ^ chat.cr_title ];
              let groups =
                List.filter
                  (fun (_, _, _, _, micros) ->
                    input.cl_show_zero_credit_groups || micros <> 0)
                  chat.cr_groups
                |> List.sort
                     (fun (_, _, _, _, a) (_, _, _, _, b) ->
                       compare b a)
              in
              let table = width >= 70 in
              if groups <> [] then
                details :=
                  !details
                  @ [ columns
                        (if table then
                           Printf.sprintf
                             "  %-*s  %-12s  %-12s"
                             (width - 46) "Model" "Effort" "Speed"
                         else "  Model / effort / speed")
                        "Credits" width ];
              List.iter
                (fun (model, effort, speed, credits, _) ->
                  let label =
                    if table then
                      Printf.sprintf "  %-*s  %-12s  %-12s"
                        (width - 46) model effort speed
                    else "  " ^ model
                  in
                  let label =
                    if (not table)
                       && line_width label + String.length credits + 1
                          > width
                    then begin
                      details := !details @ [ label ];
                      "  "
                    end
                    else label
                  in
                  details :=
                    !details @ [ columns label credits width ];
                  if not table then
                    details :=
                      !details
                      @ [ Printf.sprintf "    %s · %s" effort speed ])
                groups;
              if chat.cr_groups = [] then
                details :=
                  !details @ [ "  Breakdown unavailable" ];
              if chat.cr_zero_groups > 0 then
                details :=
                  !details
                  @ [ Printf.sprintf
                        "  %d zero-credit %s%s · a %s"
                        chat.cr_zero_groups
                        (if chat.cr_zero_groups = 1 then "group"
                         else "groups")
                        (if input.cl_show_zero_credit_groups then ""
                         else " hidden")
                        (if input.cl_show_zero_credit_groups then
                           "hide zeros"
                         else "show all") ];
              details := !details @ [ "" ]
            end;
            let header = wrap row in
            let header =
              if selected then
                List.map
                  (fun line -> fst (select_row line row_width))
                  header
              else header
            in
            ignore header_len;
            header @ wrap !details)
          chats
      in
      let coverage =
        wrap
          [ "Local chats · excludes archived chats and subagent usage" ]
      in
      chat_window ~viewport_height:input.cl_viewport_height
        ~lines:!lines ~rows ~coverage ~wrap:input.cl_wrap ~width
        ~cursor:input.cl_cursor
