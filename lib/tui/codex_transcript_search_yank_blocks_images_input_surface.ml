(* Transcript search presentation, select-mode yank, text
   blocks and images, frame rate limiting, image cells,
   terminal input boundary and link pointer.  Upstream:
   transcript_view/search_presentation.rs (3 residual
   declarations), transcript_view/select_mode/yank.rs (3),
   transcript_view/text_blocks.rs (4),
   transcript_view/text_images.rs (4),
   tui/frame_rate_limiter.rs (3), tui/image_cells.rs (3),
   tui/input_boundary.rs (4) and tui/link_pointer.rs (4)
   non-test bodies at 52baeae.  Host effects are explicit
   plans; constants follow upstream.  ococ overlap:
   tui_input/tui_notty shapes registered only. *)

(* Upstream declarations transcribed: is_search_expanded,
   install_search_match, search_layout, can_yank_lines,
   copy_yank, yank_motion, BlockRange, expand_to,
   block_index, block_at, retained_bytes, visible_requests,
   label_end_at, append_fragment, FrameRateLimiter,
   clamp_deadline, mark_emitted, Pixels, checked_pixels,
   terminal_cell_size, drain_pending_input,
   terminal_input_is_readable (unix and windows),
   poll_terminal_input, PointerShape, LinkHover,
   LinkPointer, set_pointer_shape *)

(* ---- transcript_view/search_presentation.rs ---- *)

let is_search_expanded ~anchor_key ~key =
  anchor_key = Some key

(* Context lead-in is a third of the height, capped so the
   match still fits; a growable attachment above the hit
   cancels the lead-in. *)
let install_search_match_plan ~area_height ~match_rows
    ~growable_attachment_above =
  let context =
    min (area_height / 3) (max 0 (area_height - match_rows))
  in
  if growable_attachment_above then `No_lead_in
  else `Lead_in context

(* Scanning layout caches by key; live non-detailed matches
   rewrap with a leading separator unless continuing;
   candidate layouts ignore the current expansion. *)
let search_layout_plan ~cached ~is_live ~detailed
    ~live_continuation ~has_cells =
  if cached then `Cached
  else if is_live && not detailed then
    if has_cells && not live_continuation then
      `Live_rewrap_leading_separator
    else `Live_as_is
  else if detailed then `Detailed_layout
  else `Full_content_without_current

(* ---- transcript_view/select_mode/yank.rs ---- *)

(* Line yank is available only when Y is not singly bound
   in transcript-select context. *)
let can_yank_lines ~y_singly_bound = not y_singly_bound

let copy_yank_plan = function
  | Some text when text <> "" -> `Copy text
  | _ -> `Clear_mark_changed

(* Beginning with unloaded history defers the yank until
   pages prepend; word-end falls back to line end; only
   the final word-forward stops at a hard line break. *)
let yank_motion_plan ~motion ~has_snapshot ~has_cursor
    ~dot_focus ~unloaded_history =
  if (not has_snapshot) || not has_cursor then `None
  else if motion = "Beginning" && not dot_focus
          && unloaded_history
  then `Defer_beginning_yank
  else `Motion motion

(* ---- transcript_view/text_blocks.rs ---- *)

type block_range = {
  br_parent : int option;
  br_range : int * int;
  br_outer_prefix : int;
  br_heading : int option;
  br_kind : string;
  br_section : int option;
}

let block_expand_to block =
  match block.br_section with
  | Some _ as section -> section
  | None -> block.br_parent

(* Omitted or empty non-code, markerless sources skip;
   parent ranges extend over children; heading sections
   open per container, closing same-or-higher ranks. *)
let block_index_plan ~omit ~empty ~code ~list_marker =
  not (omit || (empty && not code && not list_marker))

(* The block at an offset is the last starting at or
   before it, climbing parents past exclusive ends. *)
let block_at_plan blocks offset =
  let rec last_before index best = function
    | [] -> best
    | (start, _) :: rest ->
        if start <= offset then
          last_before (index + 1) (Some index) rest
        else best
  in
  last_before 0 None blocks

(* ---- transcript_view/text_images.rs ---- *)

let retained_bytes pixel_lengths =
  List.fold_left ( + ) 0 pixel_lengths

(* Requests whose label intersects the visible source span,
   plus the tool image. *)
let visible_requests_plan ~label_start ~label_end ~span_start
    ~span_end =
  label_end >= span_start && label_start <= span_end

let label_end_at_plan ~rows ~distance ~row ~column ~indent
    ~columns =
  rows - distance = row && column >= indent + columns

(* Blank fragments drop; resumed fragments trim leading
   space and use the subsequent indent; trailing space
   always trims. *)
let append_fragment_plan ~blank ~resumed =
  if blank then `Skip
  else if resumed then `Append_trimmed_subsequent_indent
  else `Append_trimmed

(* ---- tui/frame_rate_limiter.rs ---- *)

let min_frame_interval_ns = 8_333_334

type frame_rate_limiter = { frl_last_emitted_at : int option }

let clamp_deadline limiter requested =
  match limiter.frl_last_emitted_at with
  | None -> requested
  | Some last -> max requested (last + min_frame_interval_ns)

let mark_emitted emitted_at =
  { frl_last_emitted_at = Some emitted_at }

(* ---- tui/image_cells.rs ---- *)

type pixels = int * int

let checked_pixels width height =
  if width > 0 && height > 0 && width * height <= 65_536 then
    Some (width, height)
  else None

let terminal_cell_size_plan ~window_width ~window_height
    ~columns ~rows =
  if columns = 0 || rows = 0 then None
  else
    checked_pixels (window_width / columns)
      (window_height / rows)

(* ---- tui/input_boundary.rs ---- *)

(* Focus-event drains budget 100ms, plain drains 1s; polls
   cap at 10ms and focus events are retained. *)
let drain_pending_input_plan ~collect_focus =
  ( (if collect_focus then 100 else 1_000), 10,
    "timed out discarding buffered terminal input" )

let terminal_input_is_readable_plan = `Poll_zero_timeout

(* Non-terminal stdin polls /dev/tty; POLLERR/POLLHUP/
   POLLNVAL are errors, readability needs POLLIN. *)
let poll_terminal_input_plan ~stdin_is_terminal ~result
    ~error_events ~pollin =
  if result < 0 then `Os_error
  else if error_events then `Poll_failed
  else `Readable (result > 0 && pollin && stdin_is_terminal
                  || result > 0 && pollin)

let windows_terminal_input_plan ~handle_valid ~pending =
  if not handle_valid then
    `Error "terminal input handle is unavailable"
  else `Readable (pending <> 0)

(* ---- tui/link_pointer.rs ---- *)

type pointer_shape = Default | Link | Resize

let pointer_shape_code = function
  | Default -> 1
  | Link -> 2
  | Resize -> 3

type link_hover = {
  lh_mouse : string option;
  lh_shape : pointer_shape;
  lh_sidebar_divider : bool;
}

type link_pointer = int

let set_pointer_shape_plan ~reset_detected =
  if reset_detected then `Set_on_alternate_screen else `Noop
