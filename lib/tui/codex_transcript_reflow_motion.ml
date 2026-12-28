(* Live execution bodies, round 16: transcript reflow
   scheduling, insert-history escape plan, rendered/text
   selection, motion/shimmer, screen-reader + system-motion
   seeding, thread colour, statusline metrics eligibility.

   Upstream (52baeae): transcript_reflow.rs (337),
   insert_history.rs (non-test ~520 of 1831),
   rendered_selection.rs (221), text_selection.rs (78),
   motion.rs (155), shimmer.rs (81), summary_shimmer.rs
   (100), screen_reader.rs (193), system_motion.rs (83),
   thread_color.rs (83), statusline_metrics.rs (95),
   ui_consts.rs (17).  Earlier rounds registered these
   files at surface level only (inventory/medium/top
   modules); no state machine body existed tui-side.

   Time is modelled as int milliseconds on a monotonic
   clock supplied by the caller (upstream Instant); no
   clock, tty, D-Bus, OS probe or app-server call is made
   here -- those are injected effects at wiring, exactly
   as upstream separates scheduling from rendering.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live scrollback+footer+loop is
   the insert-history/reflow consumer, tui_notty paint/
   events/OSC the escape writer, tui_input editor the
   selection consumer, tui_dialog picker, permission.ml
   hybrid Once/Always/Reject popup.  ococ has no
   scroll-region history insertion, reflow debounce,
   rendered-region selection, motion modes, screen-reader
   seeding, thread colours or statusline metrics; all
   new-written codex surface.  Estimate: 0 lines moved. *)

(* ================= transcript_reflow.rs ================= *)

let transcript_reflow_debounce_ms = 75

type reflow_state = {
  refill_deadline_ms : int option;
  last_observed_width : int option;
  last_reflow_width : int option;
  pending_reflow_width : int option;
  pending_until_ms : int option;
  visible_history_rows : int option;
  ran_during_stream : bool;
  resize_requested_during_stream : bool;
}

let reflow_default =
  { refill_deadline_ms = None; last_observed_width = None;
    last_reflow_width = None; pending_reflow_width = None;
    pending_until_ms = None; visible_history_rows = None;
    ran_during_stream = false;
    resize_requested_during_stream = false }

let reflow_clear _ = reflow_default

(* rows.max(1): a full-height composer still leaves one
   cached row for resize replay. *)
let reflow_set_visible_history_rows st rows =
  { st with visible_history_rows = Some (max rows 1) }

type width_change = { changed : bool; initialized : bool }

(* First observed width initializes the reflow baseline
   without scheduling: no old-width transcript exists yet. *)
let reflow_note_width st width =
  let previous = st.last_observed_width in
  let st = { st with last_observed_width = Some width } in
  let st =
    if previous = None then { st with last_reflow_width = Some width }
    else st
  in
  ( st,
    { changed =
        (match previous with Some p -> p <> width | None -> false);
      initialized = previous = None } )

(* Compares against the width that actually rebuilt
   scrollback, and a pending target suppresses reschedule
   for the same width. *)
let reflow_needed_for_width st width =
  st.last_reflow_width <> Some width
  && st.pending_reflow_width <> Some width

(* Trailing debounce; always returns false (never runs
   immediately).  Height-only (target None) keeps any
   earlier pending width target. *)
let reflow_schedule_debounced st ~now_ms target_width =
  let st =
    match target_width with
    | Some w -> { st with pending_reflow_width = Some w }
    | None -> st
  in
  ( { st with
      pending_until_ms = Some (now_ms + transcript_reflow_debounce_ms) },
    false )

(* Post-consolidation: due now, width target cleared. *)
let reflow_schedule_immediate st ~now_ms =
  { st with pending_reflow_width = None; pending_until_ms = Some now_ms }

let reflow_set_due_for_test st ~now_ms =
  { st with pending_until_ms = Some (now_ms - 1) }

let reflow_pending_is_due st ~now_ms =
  match st.pending_until_ms with
  | Some deadline -> now_ms >= deadline
  | None -> false

let reflow_has_pending st = st.pending_until_ms <> None

let reflow_clear_pending st =
  { st with pending_until_ms = None; pending_reflow_width = None }

(* Returns whether the rebuilt width actually changed. *)
let reflow_mark_reflowed_width st width =
  ( { st with last_reflow_width = Some width },
    st.last_reflow_width <> Some width )

let reflow_mark_ran_during_stream st =
  { st with ran_during_stream = true }

let reflow_mark_resize_requested_during_stream st =
  { st with resize_requested_during_stream = true }

(* Draining read: each resize-during-stream episode forces
   at most one post-consolidation repair. *)
let reflow_take_stream_finish_needed st =
  ( { st with ran_during_stream = false;
      resize_requested_during_stream = false },
    st.ran_during_stream || st.resize_requested_during_stream )

(* Preserves width/deadline state (unlike clear). *)
let reflow_clear_stream_flags st =
  { st with ran_during_stream = false;
    resize_requested_during_stream = false }

(* Upstream unit-test names, transcribed as the deciding
   cases for this state machine (see goldens_reflow_motion). *)
let reflow_upstream_tests =
  [ "visible_history_rows_are_cached_for_resize_replay";
    "visible_history_rows_keep_one_row_for_a_full_height_composer";
    "schedule_debounced_postpones_existing_reflow";
    "schedule_debounced_postpones_due_existing_reflow";
    "first_observed_width_marks_reflow_baseline";
    "mark_reflowed_width_records_actual_rebuild_width";
    "reflow_needed_compares_against_actual_rebuild_width";
    "pending_reflow_target_prevents_repeated_reschedule";
    "clear_pending_reflow_allows_same_width_to_be_rescheduled";
    "mark_reflowed_width_reports_unchanged_width";
    "take_stream_finish_reflow_needed_drains_resize_request";
    "take_stream_finish_reflow_needed_drains_ran_during_stream";
    "clear_resets_stream_reflow_flags" ]

(* ================= insert_history.rs ================= *)

type history_wrap_policy =
  | Pre_wrap
  | Pre_wrap_at_width of int
  | Terminal_wrap

type insert_history_mode = Standard | Full_screen

let default_wrap_policy = Pre_wrap
let default_insert_mode = Standard

(* Cap applies only when strictly below the terminal wrap
   width; PreWrapAtWidth(>= width) is plain PreWrap. *)
let history_cap policy wrap_width =
  match policy with
  | Pre_wrap_at_width w when w < wrap_width -> Some w
  | _ -> None

type line_wrap_decision =
  | Keep_intact (* terminal soft-wraps; URL stays clickable *)
  | Adaptive_wrap of { width : int; subsequent_indent : bool }
  | Source_wrap of { width : int; prefix_bytes : int }

(* wrap_history_hyperlink_lines per-line decision.
   [url_like]/[mixed] from wrapping.rs classifiers,
   [source] present only under AmbiguousWidth::Wide,
   [line_width]/[indent_width] measured cells. *)
let history_line_decision ~policy ~wrap_width ~url_like ~mixed
    ~has_source ~right_reserve ~prefix_bytes ~line_width
    ~indent_nonempty ~indent_width =
  let cap = history_cap policy wrap_width in
  if policy = Terminal_wrap
     || (cap = None && url_like && not mixed)
  then Keep_intact
  else
    let reserve = if has_source then right_reserve else 0 in
    let width =
      max 1 ((match cap with Some c -> c | None -> wrap_width) - reserve)
    in
    if (cap <> None || has_source) && line_width <= width then
      Keep_intact
    else
      let subsequent =
        (cap = None && not has_source) || indent_width < width
      in
      ignore indent_nonempty;
      if prefix_bytes = 0 && cap = None then
        Adaptive_wrap { width; subsequent_indent = subsequent }
      else Source_wrap { width; prefix_bytes }
      (* cap.is_some -> adaptive_wrap_line_to_width +
         with_detected_web_links(truncated=false) remap;
         else adaptive_wrap_line_with_source; row ranges
         shift by prefix_bytes when prefix <> 0 *)

(* leading_whitespace_prefix: per span, take the leading
   whitespace run (char::is_whitespace); stop after the
   first span containing a non-whitespace char.  ASCII
   whitespace modelled; full White_Space table is
   Codex_bidi_masking's generated table at wiring. *)
let is_ws_ascii c =
  c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0c'

let leading_whitespace_prefix spans =
  let rec go acc = function
    | [] -> List.rev acc
    | span :: rest ->
        let n = String.length span in
        let i = ref 0 in
        while !i < n && is_ws_ascii span.[!i] do incr i done;
        let acc =
          if !i > 0 then String.sub span 0 !i :: acc else acc
        in
        if !i < n then List.rev acc else go acc rest
  in
  go [] spans

(* Scroll-region escape alphabet (verbatim). *)
let set_scroll_region_ansi start_row end_row =
  Printf.sprintf "\x1b[%d;%dr" start_row end_row

let reset_scroll_region_ansi = "\x1b[r"
let reverse_index_ansi = "\x1bM" (* Print("\x1bM") per row *)
let winapi_panic_wording command =
  "tried to execute " ^ command
  ^ " command using WinAPI, use ANSI instead"
let scroll_region_ansi_supported_windows = true

type rect = { x : int; y : int; width : int; height : int }
let rect_top r = r.y
let rect_bottom r = r.y + r.height
let rect_right r = r.x + r.width
let rect_is_empty r = r.width = 0 || r.height = 0
let rect_contains r col row =
  col >= r.x && col < rect_right r && row >= r.y
  && row < rect_bottom r
let rect_intersection a b =
  let x = max a.x b.x and y = max a.y b.y in
  { x; y; width = max 0 (min (rect_right a) (rect_right b) - x);
    height = max 0 (min (rect_bottom a) (rect_bottom b) - y) }

let saturating_add_u16 a b = min 65535 (a + b)
let saturating_sub_u16 a b = max 0 (a - b)

type history_step =
  | Clear_after_position of int * int
  | Move_to of int * int
  | Print_crlf
  | Print_text of string
  | Clear_until_newline
  | Set_scroll_region of int * int
  | Reset_scroll_region
  | Reverse_index
  | Write_history_line of int (* wrapped row index *)
  | Restore_cursor of (int * int)

type history_plan = {
  steps : history_step list;
  new_viewport_y : int option; (* Some iff should_update_area *)
  note_history_rows : int; (* 0 = not noted *)
  wrap_width : int;
}

(* insert_history_hyperlink_lines_with_mode_and_wrap_policy
   as an effect plan.  [wrapped_lines] is the sum of
   physical_row_count over wrapped rows (post-bidi paint,
   mirroring can change glyph width), cast to u16
   upstream (wrapping cast, not saturating). *)
let insert_history_plan ~mode ~area ~screen_height ~wrapped_count
    ~wrapped_lines ~last_cursor =
  let wrap_width = max area.width 1 in
  let wrapped_lines_u16 = wrapped_lines land 0xffff in
  let note = if wrapped_lines_u16 > 0 then wrapped_lines_u16 else 0 in
  match mode with
  | Full_screen ->
      let steps = ref [ Clear_after_position (area.x, area.y);
                        Move_to (0, rect_top area) ] in
      for i = 0 to wrapped_count - 1 do
        if i > 0 then steps := !steps @ [ Print_crlf ];
        steps := !steps @ [ Write_history_line i ]
      done;
      for _ = 1 to area.height do
        steps := !steps @ [ Print_crlf; Clear_until_newline ]
      done;
      steps := !steps @ [ Restore_cursor last_cursor ];
      let viewport_top =
        min
          (saturating_add_u16 (rect_top area) wrapped_lines_u16)
          (saturating_sub_u16 screen_height area.height)
      in
      { steps = !steps;
        new_viewport_y =
          (if area.y <> viewport_top then Some viewport_top
           else None);
        note_history_rows = note; wrap_width }
  | Standard ->
      let steps = ref [] in
      let area_y = ref area.y in
      let should_update = ref false in
      let cursor_top =
        if rect_bottom area < screen_height then begin
          let scroll_amount =
            min wrapped_lines_u16 (screen_height - rect_bottom area)
          in
          steps :=
            !steps
            @ [ Set_scroll_region (rect_top area + 1, screen_height);
                Move_to (0, rect_top area) ];
          for _ = 1 to scroll_amount do
            steps := !steps @ [ Reverse_index ]
          done;
          steps := !steps @ [ Reset_scroll_region ];
          let top = saturating_sub_u16 (rect_top area) 1 in
          area_y := area.y + scroll_amount;
          should_update := true;
          top
        end
        else saturating_sub_u16 (rect_top area) 1
      in
      steps :=
        !steps
        @ [ Set_scroll_region (1, rect_top area);
            Move_to (0, cursor_top) ];
      for i = 0 to wrapped_count - 1 do
        steps := !steps @ [ Print_crlf; Write_history_line i ]
      done;
      steps :=
        !steps @ [ Reset_scroll_region; Restore_cursor last_cursor ];
      { steps = !steps;
        new_viewport_y =
          (if !should_update then Some !area_y else None);
        note_history_rows = note; wrap_width }

(* write_buffered: BufWriter coalescing; on closure error
   the drop-time retry is disarmed (into_parts) and the
   error propagates without draining; on success the
   remainder is write_all'ed without flushing stdout. *)
type buffered_outcome = Drained_without_flush | Error_no_drain
let write_buffered_outcome closure_ok =
  if closure_ok then Drained_without_flush else Error_no_drain

(* write_history_line: multi-row lines first clear their
   continuation rows (Save, per extra row MoveDown(1)+
   MoveToColumn(0)+Clear UntilNewLine, Restore), then
   line fg/bg SetColors (Reset when absent), Clear
   UntilNewLine, span style patched with line style,
   decorate_spans, write_spans. *)
type history_line_step =
  | Save_position
  | Move_down_clear_row
  | Restore_position
  | Set_line_colors
  | Clear_line
  | Write_spans

let write_history_line_steps physical_rows =
  let pre =
    if physical_rows > 1 then
      [ Save_position ]
      @ List.init (physical_rows - 1) (fun _ -> Move_down_clear_row)
      @ [ Restore_position ]
    else []
  in
  pre @ [ Set_line_colors; Clear_line; Write_spans ]

(* write_spans state machine: modifier diff only on
   change (add then remove), SetColors fg+bg together
   only on change, Print per span, final fg Reset +
   bg Reset + Attribute::Reset unconditionally. *)
type span_style = { fg : string; bg : string; modifier : int }
type span_step =
  | Modifier_diff of int * int
  | Set_colors of string * string
  | Print_span of string
  | Final_reset

let write_spans_plan spans =
  let fg = ref "Reset" and bg = ref "Reset" in
  let last_modifier = ref 0 in
  let steps = ref [] in
  List.iter
    (fun (style, content) ->
      if style.modifier <> !last_modifier then begin
        steps := !steps @ [ Modifier_diff (!last_modifier, style.modifier) ];
        last_modifier := style.modifier
      end;
      if style.fg <> !fg || style.bg <> !bg then begin
        steps := !steps @ [ Set_colors (style.fg, style.bg) ];
        fg := style.fg; bg := style.bg
      end;
      steps := !steps @ [ Print_span content ])
    spans;
  !steps @ [ Final_reset ]

(* ================= text_selection.rs ================= *)

type selection_unit = Character | Word | Line

let selection_unit_of_clicks = function
  | 2 -> Word
  | 3 -> Line
  | _ -> Character

let multi_click_interval_ms = 400

(* floor_char_boundary: largest boundary <= offset.
   UTF-8 continuation bytes are 10xxxxxx. *)
let floor_char_boundary text offset =
  let n = String.length text in
  let offset = min offset n in
  let i = ref offset in
  while !i > 0 && !i < n
        && Char.code text.[!i] land 0xc0 = 0x80 do
    decr i
  done;
  !i

let is_word_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_' || Char.code c >= 0x80

(* split_word_bound_indices (UAX #29 WB) approximated by
   maximal word-char / whitespace / other runs; exact WB
   table is the unicode-segmentation crate surface,
   registered in goldens_reflow_motion.  Character = empty range
   at the floored offset; Word = containing segment or
   len..len; Line = logical line incl. hard newline. *)
let word_bound_segments text =
  let n = String.length text in
  let cls c =
    if is_word_char c then 0 else if is_ws_ascii c then 1 else 2
  in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let k = cls text.[i] in
      let j = ref (i + 1) in
      while !j < n && cls text.[!j] = k do incr j done;
      go !j ((i, !j) :: acc)
  in
  go 0 []

let selection_range unit text offset =
  let offset = floor_char_boundary text offset in
  match unit with
  | Character -> (offset, offset)
  | Word ->
      (match
         List.find_opt
           (fun (s, e) -> offset >= s && offset < e)
           (word_bound_segments text)
       with
       | Some r -> r
       | None -> (String.length text, String.length text))
  | Line ->
      let start =
        match String.rindex_from_opt text (offset - 1) '\n' with
        | Some i when offset > 0 -> i + 1
        | _ -> 0
      in
      let finish =
        match String.index_from_opt text offset '\n' with
        | Some i -> i + 1
        | None -> String.length text
      in
      (start, finish)

(* click_count: same cell and strictly < 400ms cycles
   1->2->3->1 (clicks % 3 + 1); else 1.  Always records. *)
let click_count last ~now_ms column row =
  let clicks =
    match last with
    | Some (at, x, y, c)
      when now_ms - at < multi_click_interval_ms
           && x = column && y = row ->
        c mod 3 + 1
    | _ -> 1
  in
  (Some (now_ms, column, row, clicks), clicks)

type key_kind = Press | Repeat | Release
type modifiers = { ctrl : bool; alt : bool; shift : bool; super_ : bool }

(* is_copy_key after normalize_key_parts: not Release, and
   (c with exactly Control, exactly Super, or exactly
   Control|Shift) or Insert with exactly Control. *)
let is_copy_key ~kind ~code ~mods =
  kind <> Release
  && ((code = "c"
       && ((mods.ctrl && not mods.alt && not mods.shift
            && not mods.super_)
           || (mods.super_ && not mods.ctrl && not mods.alt
               && not mods.shift)
           || (mods.ctrl && mods.shift && not mods.alt
               && not mods.super_)))
      || (code = "Insert" && mods.ctrl && not mods.alt
          && not mods.shift && not mods.super_))

(* ================= rendered_selection.rs ================= *)

type rendered_selection = {
  areas : rect list;
  source_layout_area : rect option;
  snapshot_area : rect option;
  pressed : (int * int) option;
  view_active : bool;
  view_has_selection_range : bool;
}

let rendered_default =
  { areas = []; source_layout_area = None; snapshot_area = None;
    pressed = None; view_active = false;
    view_has_selection_range = false }

(* clear: jump_to_latest + snapshot/pressed dropped;
   areas and source_layout survive. *)
let rendered_clear st =
  { st with snapshot_area = None; pressed = None }

let rendered_end_drag st = { st with pressed = None }

(* register: invalidate clears only when the snapshot is
   exactly this area; empty areas are not registered. *)
let rendered_register st area invalidate =
  let st =
    if invalidate && st.snapshot_area = Some area then
      rendered_clear st
    else st
  in
  if rect_is_empty area then st
  else { st with areas = st.areas @ [ area ] }

let rendered_register_layout st layout_area =
  let st =
    match layout_area with
    | Some area -> rendered_register st area false
    | None -> st
  in
  { st with source_layout_area = layout_area }

(* render: snapshot whose area is no longer registered is
   cleared; inactive view drops the snapshot; a live
   snapshot repaints symbol+diff_option+bg per cell over
   the view render (native hyperlinks/forced widths). *)
let rendered_render st =
  let st =
    match st.snapshot_area with
    | Some area when not (List.mem area st.areas) ->
        rendered_clear st
    | _ -> st
  in
  let st =
    if not st.view_active then { st with snapshot_area = None }
    else st
  in
  (st, st.snapshot_area)

let rendered_needs_refresh st ~kind_is_moved column row =
  (not kind_is_moved)
  && List.exists (fun a -> rect_contains a column row) st.areas

type region_action = Selection_action | Click_action of int * int

type tui_event_kind =
  | Mouse_event
  | Key_release
  | Key_other
  | Paste_event
  | Resize_event
  | Focus_lost
  | Resume_event
  | Draw_event
  | Focus_gained

(* handle_event routing: Draw/FocusGained and key Release
   return None untouched; active-view keys may produce a
   Selection; everything else falls through to clear. *)
let rendered_handle_event_route st kind selection_key_result =
  match kind with
  | Draw_event | Focus_gained | Key_release -> (st, None)
  | Key_other when st.view_active ->
      (match selection_key_result with
       | Some () -> (st, Some Selection_action)
       | None -> (rendered_clear st, None))
  | Mouse_event -> (st, None) (* handle_mouse below *)
  | _ -> (rendered_clear st, None)

type mouse_kind =
  | Down_left | Drag_left | Up_left | Scroll_up | Scroll_down
  | Other_mouse

(* handle_mouse decision order.  Down outside every area
   clears; Down on a new area captures only that rectangle
   from the completed frame (source layout iff its area
   matches the intersected area, else PlainHistoryCell of
   surface_lines); stationary Up with no selection range
   replays Click(pressed) after end_selection; scroll
   clears; Drag/Up coordinates clamp into the snapshot
   (column to right() inclusive, row to bottom()-1). *)
let rendered_handle_mouse st kind column row completed_area =
  match kind with
  | Scroll_up | Scroll_down -> (rendered_clear st, None, None)
  | Down_left ->
      (match
         List.find_opt
           (fun a -> rect_contains a column row) st.areas
       with
       | None -> (rendered_clear st, None, None)
       | Some area ->
           let captured =
             if st.snapshot_area <> Some area then
               Some (rect_intersection area completed_area)
             else st.snapshot_area
           in
           ( { st with snapshot_area = captured;
               pressed = Some (column, row) },
             None, captured ))
  | Drag_left -> ({ st with pressed = None }, None, st.snapshot_area)
  | Up_left ->
      (match st.pressed with
       | Some (px, py)
         when px = column && py = row
              && not st.view_has_selection_range ->
           ( { st with pressed = None },
             Some (Click_action (px, py)), st.snapshot_area )
       | _ -> ({ st with pressed = None }, None, st.snapshot_area))
  | Other_mouse -> (st, None, st.snapshot_area)

let clamp_drag_coords snapshot column row =
  ( min (max column snapshot.x) (rect_right snapshot),
    min (max row snapshot.y) (rect_bottom snapshot - 1) )

(* surface_lines: per row, one span per cell advancing by
   max(cell_width,1), symbol ANSI-escaped, trailing
   single-space spans popped. *)
let surface_line_trim spans =
  let rec go = function
    | [] -> []
    | [ " " ] -> []
    | x :: rest ->
        (match go rest with
         | [] when x = " " -> []
         | tail -> x :: tail)
  in
  go spans

(* ================= motion.rs / shimmer.rs ================= *)

type motion_mode = Animated | Reduced
let motion_of_animations_enabled enabled =
  if enabled then Animated else Reduced

type reduced_motion_indicator = Hidden | Static_bullet

let loading_frame_interval_ms = 100
let loading_frames =
  [| "⠋"; "⠙"; "⠹"; "⠸"; "⠼"; "⠴"; "⠦"; "⠧"; "⠇"; "⠏" |]
let reduced_loading_glyph = "◌"

(* Returns (glyph, schedule_frame_in_ms option).  Reduced
   never schedules; during delay schedules the remainder;
   else schedules 100ms and indexes by elapsed/100 % 10
   (elapsed includes the delay). *)
let loading_glyph ~elapsed_ms ~delay_ms mode =
  match mode with
  | Reduced -> (reduced_loading_glyph, None)
  | Animated ->
      if elapsed_ms < delay_ms then
        ("", Some (delay_ms - elapsed_ms))
      else
        ( loading_frames.(
            (elapsed_ms / loading_frame_interval_ms)
            mod Array.length loading_frames),
          Some loading_frame_interval_ms )

type indicator_span = Dim_bullet | Plain_bullet | Shimmer_bullet
let activity_indicator ~elapsed_ms ~true_color mode fallback =
  match mode with
  | Animated ->
      Some
        (if true_color then Shimmer_bullet
         else if (elapsed_ms / 600) mod 2 = 0 then Plain_bullet
         else Dim_bullet (* "◦".dim() *))
  | Reduced ->
      (match fallback with
       | Hidden -> None
       | Static_bullet -> Some Dim_bullet (* "•".dim() *))

type shimmer_result =
  | No_spans
  | Plain_span of string
  | Dim_span of string
  | Shimmer_spans

let shimmer_text_decision text mode ~contains_rtl =
  match mode with
  | Animated when contains_rtl -> Dim_span text
  | Animated -> Shimmer_spans
  | Reduced -> if text = "" then No_spans else Plain_span text

(* shimmer_spans geometry: padding 10, period len+20,
   sweep 2.0s from process start, band half-width 5,
   t = 0.5(1+cos(pi*dist/5)) inside the band else 0;
   true-colour blends highlight->base at t*0.9 + BOLD,
   fallback levels DIM <0.2, plain <0.6, BOLD else.
   Default colours fall back to ((128,128,128),
   (255,255,255)) when fg/bg unknown. *)
let shimmer_padding = 10
let shimmer_sweep_seconds = 2.0
let shimmer_band_half_width = 5.0
let shimmer_fallback_colors = ((128, 128, 128), (255, 255, 255))

let shimmer_position ~char_count ~elapsed_seconds =
  let period = char_count + shimmer_padding * 2 in
  int_of_float
    (mod_float elapsed_seconds shimmer_sweep_seconds
     /. shimmer_sweep_seconds *. float_of_int period)

let shimmer_intensity ~index ~pos =
  let dist =
    abs_float
      (float_of_int (index + shimmer_padding) -. float_of_int pos)
  in
  if dist <= shimmer_band_half_width then
    0.5
    *. (1.0
        +. cos (Float.pi *. (dist /. shimmer_band_half_width)))
  else 0.0

type shimmer_level = Level_dim | Level_plain | Level_bold
let shimmer_color_level intensity =
  if intensity < 0.2 then Level_dim
  else if intensity < 0.6 then Level_plain
  else Level_bold

(* summary_shimmer.rs constants (verbatim). *)
let summary_start_delay_ms = 600
let summary_sweep_seconds = 1.0
let summary_interval_seconds = 4.0
let summary_fade_seconds = 0.1
let summary_reveal_seconds = 0.74
let summary_soft_edge_columns = 2.0

type summary_phase =
  | Summary_plain of string (* reduced *)
  | Summary_dim of string (* no palette: RTL or not true-colour *)
  | Summary_fade_outgoing of float (* alpha *)
  | Summary_sweep of { sweep_seconds_elapsed : float; reveal : float }

let summary_phase ~text ~elapsed_seconds mode ~has_palette
    ~has_outgoing =
  match mode with
  | Reduced -> Summary_plain text
  | Animated ->
      if not has_palette then Summary_dim text
      else if has_outgoing then
        if elapsed_seconds < summary_fade_seconds then
          Summary_fade_outgoing
            (0.5 *. (1.0 -. elapsed_seconds /. summary_fade_seconds))
        else
          Summary_sweep
            { sweep_seconds_elapsed = elapsed_seconds;
              reveal =
                min 1.0
                  (1.08 *. elapsed_seconds /. summary_reveal_seconds
                   -. 0.08) }
      else
        Summary_sweep
          { sweep_seconds_elapsed =
              max 0.0 (elapsed_seconds -. 0.6); reveal = 1.0 }

(* Per-grapheme sweep geometry. *)
let summary_geometry ~width ~columns ~reveal ~sweep_elapsed =
  let width = float_of_int (min width columns) in
  let half_width = max (width *. 0.25) 3.0 in
  let edge = reveal *. (width +. summary_soft_edge_columns) in
  let sweep =
    min (mod_float sweep_elapsed summary_interval_seconds)
      summary_sweep_seconds
  in
  let travel = max (1.75 *. width) (width +. 2.0 *. half_width) in
  let position =
    sweep /. summary_sweep_seconds *. travel -. half_width
  in
  (half_width, edge, position)

let summary_cell ~center ~position ~half_width ~edge =
  let distance =
    min (abs_float (center -. position) /. half_width) 1.0
  in
  let intensity = 0.5 *. (1.0 +. cos (Float.pi *. distance)) in
  let opacity =
    max 0.0
      (min 1.0 ((edge -. center) /. summary_soft_edge_columns))
  in
  (* opacity 0 renders spaces of glyph width, alpha 0 *)
  ((0.5 +. 0.5 *. intensity) *. opacity, opacity)

(* ================= screen_reader / system_motion ============ *)

let screen_reader_detection_timeout_ms = 450
let system_motion_linux_timeout_ms = 250
let invalid_toml_wording = "invalid TOML in user config"
let screen_reader_thread_name = "screen-reader"

type screen_reader_plan =
  | No_user_config (* Animated, Ok, probe never runs *)
  | Detection_done (* marker present, any value incl. false *)
  | Probe_then_persist of { animations_configured : bool }

let screen_reader_plan ~has_user_config ~marker_present
    ~animations_configured =
  if not has_user_config then No_user_config
  else if marker_present then Detection_done
  else Probe_then_persist { animations_configured }

(* initialize_file: read (NotFound = empty doc, parse
   error = invalid TOML wording), marker re-check, probe
   bounded 450ms (timeout = false), re-read to preserve
   preferences saved during detection, marker re-check,
   set animations=false only if detected && not configured
   before && still absent, always set
   screen_reader_detection_done=true, atomic write via
   symlink-resolved path.  Session default is set from
   the probe result even if persistence fails. *)
type persist_decision = {
  set_animations_false : bool;
  set_marker_true : bool;
  session_default : motion_mode;
}

let screen_reader_persist ~detected ~animations_configured_before
    ~animations_present_after ~marker_after =
  if marker_after then
    { set_animations_false = false; set_marker_true = false;
      session_default = motion_of_animations_enabled (not detected) }
  else
    { set_animations_false =
        detected && not animations_configured_before
        && not animations_present_after;
      set_marker_true = true;
      session_default = motion_of_animations_enabled (not detected) }

(* Linux detect: AT-SPI ScreenReaderEnabled preferred,
   IsEnabled fallback; Orca bus names; positive wins
   immediately (select race).  macOS VoiceOver / Windows
   SPI_GETSCREENREADER or Narrator, detached thread,
   channel failure = false.  Other platforms false. *)
let orca_bus_names =
  [ "org.gnome.Orca.Service"; "org.gnome.Orca1.Service" ]
let atspi_bus = "org.a11y.Bus"
let atspi_path = "/org/a11y/bus"
let atspi_interface = "org.a11y.Status"

let linux_screen_reader ~atspi ~orca =
  atspi = Some true || orca = Some true

(* system_motion: read once, never persisted, unavailable
   = Animated.  Linux portal reduced-motion: 1 = Reduced,
   any other value (incl. unknown) = Animated; 250ms cap.
   Windows SPI_GETCLIENTAREAANIMATION failure = None.
   macOS accessibilityDisplayShouldReduceMotion. *)
let portal_reduced_motion value =
  if value = 1 then Reduced else Animated
let portal_namespace = "org.freedesktop.appearance"
let portal_key = "reduced-motion"

(* ================= thread_color.rs ================= *)

(* FNV-1a 64 over the thread-id string bytes; explicit
   constants, never a process-random hasher. *)
let fnv1a64 text =
  let hash = ref 0xcbf29ce484222325L in
  String.iter
    (fun c ->
      hash :=
        Int64.mul
          (Int64.logxor !hash (Int64.of_int (Char.code c)))
          0x100000001b3L)
    text;
  !hash

(* Empty palette = Reset; index hash % max(len,1). *)
let thread_color_index thread_id palette_len =
  if palette_len = 0 then None
  else
    Some
      (Int64.to_int
         (Int64.unsigned_rem (fnv1a64 thread_id)
            (Int64.of_int palette_len)))

(* theme_accents filter: scope rules whose background is
   absent or the theme background, foreground present,
   plus settings.accent last; exclude theme fg/bg and
   comment/punctuation foregrounds; convert, dedup
   preserving first occurrence.  Palette cached per
   syntax-theme revision (thread-local). *)
let theme_accents ~excluded ~rule_foregrounds ~accent =
  let candidates =
    rule_foregrounds
    @ (match accent with Some a -> [ a ] | None -> [])
  in
  let rec go seen acc = function
    | [] -> List.rev acc
    | c :: rest ->
        if List.mem c excluded || List.mem c seen then go seen acc rest
        else go (c :: seen) (c :: acc) rest
  in
  go [] [] candidates

(* ================= statusline_metrics.rs ================= *)

let default_otel_environment = "dev"
let statusline_first_prompt_metric = "codex.statusline.first_prompt"
let statsig_env_gate_keys =
  [ "OTEL_RESOURCE_ATTRIBUTES";
    "OTEL_EXPORTER_OTLP_METRICS_HEADERS";
    "OTEL_EXPORTER_OTLP_HEADERS" ]

type otel_exporter =
  | Exporter_none | Exporter_statsig | Exporter_gateway
  | Exporter_otlp_http | Exporter_otlp_grpc

(* Statsig eligible only at the default environment, with
   a bounded originator tag equal to the originator, and
   no non-empty resource-attribute/header env vars (custom
   values may identify the installation). *)
let statusline_metrics_eligible exporter ~environment
    ~originator_bounded_ok ~env_present_nonempty =
  match exporter with
  | Exporter_none -> false
  | Exporter_statsig ->
      environment = default_otel_environment
      && originator_bounded_ok
      && not env_present_nonempty
  | Exporter_gateway | Exporter_otlp_http | Exporter_otlp_grpc ->
      true

(* analytics consent captured at launch: only explicit
   Some(false) disables. *)
let analytics_enabled_of = function
  | Some false -> false
  | Some true | None -> true

type statusline_mode = Feature_off | Custom | Builtin
let statusline_mode_label = function
  | Feature_off -> "feature_off"
  | Custom -> "custom"
  | Builtin -> "builtin"

let statusline_mode ~custom_enabled ~provider_selected =
  if not custom_enabled then Feature_off
  else if provider_selected then Custom
  else Builtin

(* record_first_prompt fires once per visit; begin_visit
   re-arms.  record is counter(name, 1, labels, consent),
   errors ignored. *)
type statusline_metrics_state = { first_prompt_recorded : bool }
let statusline_begin_visit _ = { first_prompt_recorded = false }
let statusline_record_first_prompt st mode =
  if st.first_prompt_recorded then (st, None)
  else
    ( { first_prompt_recorded = true },
      Some
        ( statusline_first_prompt_metric,
          [ ("mode", statusline_mode_label mode) ] ) )

(* ================= ui_consts.rs ================= *)

let live_prefix_cols = 2
let footer_indent_cols = live_prefix_cols
let transcript_hint ctrl_t_label =
  ctrl_t_label ^ " to view transcript"
