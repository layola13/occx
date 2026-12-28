(* Picker/theme/statusline corners, round 5.
   Upstream: bottom_pane/scroll_state.rs (wheel_rows_in,
   scroll_offset, ScrollState), bottom_pane/picker_rows.rs
   (COLUMNS, measure/render height, layout),
   theme_picker.rs (preview rows, centered_offset,
   subtitle rule, effective-name/initial-index),
   bottom_pane/status_line.rs (height/wrapped_rows/
   render_status_row/wrap_rows budget),
   bottom_pane/status_surface_preview.rs picker_items
   ordering + rate_limit_preview_copy,
   bottom_pane/title_setup.rs separator/preview/parse,
   terminal_title.rs sanitize_terminal_title.
   ococ reuse: lib/tui_dialog.ml select mechanism is
   the wiring picker; Codex_picker/Codex_theme/
   Codex_statusline/Codex_status_items carry the item
   tables. New here: codex scroll/wrap/ordering and
   title-sanitize policy, no opencode counterpart. *)

(* --- scroll_state.rs --- *)

type list_action =
  | Move_up
  | Move_down
  | Move_left
  | Move_right
  | Page_up
  | Page_down
  | Jump_top
  | Jump_bottom
  | Accept
  | Cancel

(* wheel_rows_in: unmodified wheel tick inside the
   painted rect moves 3 rows; any modifier, outside
   the rect, or a non-wheel kind is None. *)
let wheel_rows_in ~modifiers_empty ~inside ~kind =
  if (not modifiers_empty) || not inside then None
  else
    match kind with
    | `Scroll_up -> Some (-3)
    | `Scroll_down -> Some 3
    | `Other -> None

(* scroll_offset: text viewport, stops at both ends
   (no wrap); top is clamped to limit first; page
   steps by height; left/right/accept/cancel keep top. *)
let scroll_offset ~top ~limit ~height action =
  let top = min top limit in
  match action with
  | Move_up -> max 0 (top - 1)
  | Move_down -> min (top + 1) limit
  | Page_up -> max 0 (top - height)
  | Page_down -> min (top + height) limit
  | Jump_top -> 0
  | Jump_bottom -> limit
  | Move_left | Move_right | Accept | Cancel -> top

type scroll_state = { mutable selected : int option; mutable scroll_top : int }

let scroll_state_new () = { selected = None; scroll_top = 0 }
let scroll_reset s = s.selected <- None; s.scroll_top <- 0

let clear_if_empty s len =
  if len <> 0 then false
  else begin
    s.selected <- None;
    s.scroll_top <- 0;
    true
  end

(* clamp_selection: None becomes Some 0 on a nonempty
   list; an out-of-range selection clamps to len-1.
   scroll_top is NOT adjusted here. *)
let clamp_selection s len =
  if not (clear_if_empty s len) then
    s.selected <- Some (min (Option.value s.selected ~default:0) (len - 1))

(* move_up_wrap: None -> 0 (not len-1); Some 0 wraps
   to len-1. move_down_wrap: None or last -> 0. *)
let move_up_wrap s len =
  if not (clear_if_empty s len) then
    s.selected <-
      Some
        (match s.selected with
         | Some idx when idx > 0 -> idx - 1
         | Some _ -> len - 1
         | None -> 0)

let move_down_wrap s len =
  if not (clear_if_empty s len) then
    s.selected <-
      Some
        (match s.selected with
         | Some idx when idx + 1 < len -> idx + 1
         | _ -> 0)

(* ensure_visible: empty list or zero visible rows
   resets scroll_top to 0 (selection untouched);
   no selection also resets scroll_top. *)
let ensure_visible s len visible_rows =
  if len = 0 || visible_rows = 0 then s.scroll_top <- 0
  else
    match s.selected with
    | Some sel ->
        if sel < s.scroll_top then s.scroll_top <- sel
        else begin
          let bottom = s.scroll_top + visible_rows - 1 in
          if sel > bottom then s.scroll_top <- sel + 1 - visible_rows
        end
    | None -> s.scroll_top <- 0

(* Page moves clamp, never wrap; step is
   max(1, visible_rows); current selection is first
   clamped into range. *)
let page_up_clamped s len visible_rows =
  if not (clear_if_empty s len) then begin
    let step = max 1 visible_rows in
    let current = min (Option.value s.selected ~default:0) (len - 1) in
    s.selected <- Some (max 0 (current - step));
    ensure_visible s len visible_rows
  end

let page_down_clamped s len visible_rows =
  if not (clear_if_empty s len) then begin
    let step = max 1 visible_rows in
    let current = min (Option.value s.selected ~default:0) (len - 1) in
    s.selected <- Some (min (current + step) (len - 1));
    ensure_visible s len visible_rows
  end

let jump_top s len visible_rows =
  if not (clear_if_empty s len) then begin
    s.selected <- Some 0;
    ensure_visible s len visible_rows
  end

let jump_bottom s len visible_rows =
  if not (clear_if_empty s len) then begin
    s.selected <- Some (len - 1);
    ensure_visible s len visible_rows
  end

let apply_vertical_action s action len visible_rows =
  match action with
  | Move_up ->
      move_up_wrap s len;
      ensure_visible s len visible_rows
  | Move_down ->
      move_down_wrap s len;
      ensure_visible s len visible_rows
  | Page_up -> page_up_clamped s len visible_rows
  | Page_down -> page_down_clamped s len visible_rows
  | Jump_top -> jump_top s len visible_rows
  | Jump_bottom -> jump_bottom s len visible_rows
  | Move_left | Move_right | Accept | Cancel -> ()

(* --- picker_rows.rs ---
   COLUMNS: AutoAllRows, no fixed name width,
   descriptions hidden when narrower than 24 cells.
   Measured/rendered height adds 2 (top+bottom
   spacer) saturating, render caps at area height;
   body is inset vertically by 1 only when the area
   is at least 3 high. layout insets (1,2,0,2),
   header_gap 1, rows budget reduced by 2. *)
let picker_min_description_width = 24
let picker_measure_height rows_height = min 0xFFFF (rows_height + 2)

let picker_render_height ~rendered_lines ~area_height =
  min (min 0xFFFF (rendered_lines + 2)) area_height

let picker_body_vertical_inset area_height = if area_height >= 3 then 1 else 0
let picker_layout_insets = (1, 2, 0, 2) (* top,left,bottom,right *)
let picker_layout_header_gap = 1
let picker_layout_rows_budget rows = max 0 (rows - 2)

(* --- theme_picker.rs --- *)

type preview_kind = Context | Added | Removed

type preview_row = { line_no : int; kind : preview_kind; code : string }

let narrow_preview_rows =
  [ { line_no = 12; kind = Context; code = "fn greet(name: &str) -> String {" };
    { line_no = 13; kind = Removed;
      code = "    format!(\"Hello, {}!\", name)" };
    { line_no = 13; kind = Added; code = "    format!(\"Hello, {name}!\")" };
    { line_no = 14; kind = Context; code = "}" } ]

let wide_preview_rows =
  [ { line_no = 31; kind = Context;
      code = "fn summarize(users: &[User]) -> String {" };
    { line_no = 32; kind = Removed;
      code = "    let active = users.iter().filter(|u| u.is_active).count();" };
    { line_no = 32; kind = Added;
      code = "    let active = users.iter().filter(|u| u.is_active()).count();" };
    { line_no = 33; kind = Context;
      code =
        "    let names: Vec<&str> = users.iter().map(User::name).take(3).collect();" };
    { line_no = 34; kind = Removed;
      code = "    format!(\"{} active: {}\", active, names.join(\", \"))" };
    { line_no = 34; kind = Added;
      code = "    format!(\"{active} active users: {}\", names.join(\", \"))" };
    { line_no = 35; kind = Added; code = "        .trim()" };
    { line_no = 36; kind = Context; code = "}" } ]

let wide_preview_min_width = 44
let wide_preview_left_inset = 2
let preview_frame_padding = 1
let preview_fallback_subtitle = "Move up/down to live preview themes"
let theme_picker_title = "Select Syntax Theme"
let theme_picker_search_placeholder = "Type to filter themes..."

(* centered_offset: keep min_frame padding top and
   bottom when free space allows both, else no frame;
   remainder splits with the odd cell going below. *)
let centered_offset ~available ~content ~min_frame =
  let free = max 0 (available - content) in
  let frame = if free >= min_frame * 2 then min_frame else 0 in
  frame + (max 0 (free - (frame * 2)) / 2)

(* render_preview geometry: left pad capped at
   width-1 so at least one column renders; content
   height capped at area height; only the first
   wrapped line of each preview row is painted. *)
let preview_geometry ~area_width ~area_height ~rows ~center_vertically
    ~left_inset =
  if area_height = 0 || area_width = 0 || rows = 0 then None
  else begin
    let content_height = min rows area_height in
    let left_pad = min left_inset (max 0 (area_width - 1)) in
    let top_pad =
      if center_vertically then
        centered_offset ~available:area_height ~content:content_height
          ~min_frame:preview_frame_padding
      else 0
    in
    Some (left_pad, top_pad, area_width - left_pad, content_height)
  end

let wide_preview_desired_height = 0xFFFF (* u16::MAX: fills side panel *)
let narrow_preview_desired_height = List.length narrow_preview_rows

(* Subtitle: the tilde-path variant is used only when
   the display path starts with '~' AND the whole
   sentence fits the subtitle width (list width in
   side-by-side, else popup content width; terminal
   width defaults to 80). *)
let theme_picker_subtitle ~themes_dir_display ~available_width =
  match themes_dir_display with
  | Some path
    when String.length path > 0 && path.[0] = '~' ->
      let subtitle =
        "Custom .tmTheme files can be added to the " ^ path ^ " directory."
      in
      if Codex_width_line_truncation.display_width subtitle <= available_width then
        subtitle
      else preview_fallback_subtitle
  | _ -> preview_fallback_subtitle

(* Effective theme: explicit current name only when
   still available, else configured/default name.
   Display name appends " (custom)"; search value is
   the bare name; initial index is the effective
   entry's position, None when absent. *)
let theme_picker_items ~entries ~current_name ~configured_name =
  let effective =
    match current_name with
    | Some name when List.exists (fun (n, _) -> n = name) entries -> name
    | _ -> configured_name
  in
  let initial = ref None in
  let items =
    List.mapi
      (fun idx (name, is_custom) ->
        let is_current = name = effective in
        if is_current then initial := Some idx;
        ( (if is_custom then name ^ " (custom)" else name),
          name (* search value *),
          is_current ))
      entries
  in
  (effective, items, !initial)

(* --- status_line.rs ---
   height: zero bounds -> 0. Native unwrapped (height
   <= 1 or content fits): 1 iff content width > 0.
   Wrapped: rows clamped to [1, bounds.height].
   wrapped_rows cache key uses height max(4) so small
   height changes reuse the wrapped prefix; wrapping
   only happens when content is wider than bounds. *)
let status_line_height ~bounds_width ~bounds_height ~content_width
    ~wrapped_row_count =
  if bounds_width = 0 || bounds_height = 0 then 0
  else
    match wrapped_row_count with
    | None -> if content_width > 0 then 1 else 0
    | Some rows -> max 1 (min rows bounds_height)

let status_wrap_cache_height bounds_height = max 4 bounds_height
let status_needs_wrap ~bounds_height ~content_width ~bounds_width =
  bounds_height > 1 && content_width > bounds_width

(* wrap_rows budget: one lookahead row (limit =
   height+1); the prefix budget is width*limit cells
   of NON-whitespace graphemes (whitespace discarded
   by wrapping must not count, or it could hide a
   later word); each grapheme charges
   min(display_width, width). The grapheme that
   exhausts the budget is included in the prefix. *)
let status_wrap_prefix ~spans ~width ~height =
  let limit = height + 1 in
  let remaining = ref (width * limit) in
  let out = ref [] in
  let stop = ref false in
  List.iter
    (fun (text, style) ->
      if not !stop then begin
        let buf = Buffer.create (String.length text) in
        let rec go = function
          | [] -> ()
          | g :: rest ->
              Buffer.add_string buf g;
              let all_ws =
                List.for_all
                  (fun cp ->
                    cp = 0x20 || cp = 0x09 || cp = 0x0A || cp = 0x0D
                    || cp = 0x0B || cp = 0x0C)
                  (Codex_fuzzy_match.codepoints g)
              in
              if not all_ws then
                remaining :=
                  max 0
                    (!remaining
                    - min (Codex_width_line_truncation.display_width g) width);
              if !remaining = 0 then stop := true else go rest
        in
        go (Codex_width_line_truncation.graphemes text);
        out := (Buffer.contents buf, style) :: !out
      end)
    spans;
  (List.rev !out, limit)

(* render_status_row: ellipsis truncation when the
   row overflows OR when more rows exist below and
   this is the last visible row; hyperlinks clip to
   width-1 after truncation. Unfocused: hyperlinks
   cleared, line style reset+dim, span styles reset. *)
let status_row_needs_ellipsis ~more_rows ~is_last_visible ~line_width ~width =
  (more_rows && is_last_visible) || line_width > width

(* --- status_surface_preview.rs picker_items ---
   Configured ids first, in configured order, enabled;
   then every item in declaration order, disabled.
   Dedup is by canonical id, so an alias keeps its
   first position and the canonical entry later in
   declaration order is dropped. Unknown configured
   ids are skipped. Rate-limit items rename from the
   live (non-placeholder) value prefix. *)
let picker_items_order ~configured ~all_canonical ~canonical_of =
  let seen = ref [] in
  let emit enabled id acc =
    if List.mem id !seen then acc
    else begin
      seen := id :: !seen;
      (id, enabled) :: acc
    end
  in
  let acc = ref [] in
  List.iter
    (fun id ->
      match canonical_of id with
      | Some canonical -> acc := emit true canonical !acc
      | None -> ())
    configured;
  List.iter (fun id -> acc := emit false id !acc) all_canonical;
  List.rev !acc

let rate_limit_preview_copy value =
  let v =
    let i = ref 0 in
    while !i < String.length value && (value.[!i] = ' ' || value.[!i] = '\t') do
      incr i
    done;
    String.sub value !i (String.length value - !i)
  in
  let starts p =
    String.length v >= String.length p && String.sub v 0 (String.length p) = p
  in
  (* order matters: "secondary usage " before "usage " *)
  if starts "secondary usage " then
    Some
      ( "secondary-usage-limit",
        "Remaining usage on the secondary usage limit (omitted when unavailable)" )
  else if starts "usage " then
    Some
      ( "usage-limit",
        "Remaining usage on the primary usage limit (omitted when unavailable)" )
  else if starts "5h " then
    Some
      ( "five-hour-limit",
        "Remaining usage on the 5-hour usage limit (omitted when unavailable)" )
  else if starts "daily " then
    Some
      ( "daily-limit",
        "Remaining usage on the daily usage limit (omitted when unavailable)" )
  else if starts "weekly " then
    Some
      ( "weekly-limit",
        "Remaining usage on the weekly usage limit (omitted when unavailable)" )
  else if starts "monthly " then
    Some
      ( "monthly-limit",
        "Remaining usage on the monthly usage limit (omitted when unavailable)" )
  else if starts "annual " then
    Some
      ( "annual-limit",
        "Remaining usage on the annual usage limit (omitted when unavailable)" )
  else None

(* --- title_setup.rs ---
   Separator: activity (spinner) takes a plain space
   on either side; other adjacent items join " | ";
   first rendered item has no separator. Items with
   no preview value are skipped and do not become
   "previous". Parse is all-or-nothing. *)
let title_separator ~is_spinner ~previous_is_spinner ~has_previous =
  if not has_previous then ""
  else if previous_is_spinner || is_spinner then " "
  else " | "

let title_preview_line items =
  (* items: (is_spinner, value option) in order,
     spinner preview handled by caller upstream via
     action-required text; here the plain fold. *)
  let previous = ref None in
  let buf = Buffer.create 32 in
  List.iter
    (fun (is_spinner, value) ->
      match value with
      | None -> ()
      | Some v ->
          Buffer.add_string buf
            (title_separator ~is_spinner
               ~previous_is_spinner:(Option.value !previous ~default:false)
               ~has_previous:(!previous <> None));
          Buffer.add_string buf v;
          previous := Some is_spinner)
    items;
  let s = Buffer.contents buf in
  if s = "" then None else Some s

let parse_title_items ~canonical_of ids =
  let rec go acc = function
    | [] -> Some (List.rev acc)
    | id :: rest ->
        (match canonical_of id with
         | Some c -> go (c :: acc) rest
         | None -> None)
  in
  go [] ids

(* --- terminal_title.rs sanitize ---
   Whitespace runs collapse to one pending space,
   emitted only before a following visible char and
   only when >1 char of budget remains (so a title
   never ends in a space and the 240th char is
   visible, not a space). Disallowed: controls plus
   bidi/invisible format ranges below. One exception:
   U+FE0F directly after U+2601 (cloud) in Unicode
   mode with no pending space. ASCII mode maps the
   braille spinner frames and ● to ASCII, every other
   non-ASCII char to '?'. Budget counts emitted
   chars (pending space included). *)
let max_terminal_title_chars = 240

type title_encoding = Unicode | Ascii

let is_disallowed_title_cp cp =
  cp < 0x20
  || (cp >= 0x7F && cp < 0xA0)
  || cp = 0x00AD || cp = 0x034F || cp = 0x061C || cp = 0x180E
  || (cp >= 0x200B && cp <= 0x200F)
  || (cp >= 0x202A && cp <= 0x202E)
  || (cp >= 0x2060 && cp <= 0x206F)
  || (cp >= 0xFE00 && cp <= 0xFE0F)
  || cp = 0xFEFF
  || (cp >= 0xFFF9 && cp <= 0xFFFB)
  || (cp >= 0x1BCA0 && cp <= 0x1BCA3)
  || (cp >= 0xE0100 && cp <= 0xE01EF)

let is_title_whitespace cp =
  cp = 0x20 || cp = 0x09 || cp = 0x0A || cp = 0x0B || cp = 0x0C || cp = 0x0D
  || cp = 0x85 || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F || cp = 0x3000

let sanitize_terminal_title encoding title =
  let buf = Buffer.create 64 in
  let written = ref 0 in
  let pending_space = ref false in
  let last_cp = ref (-1) in
  let stop = ref false in
  List.iter
    (fun cp ->
      if not !stop then begin
        if is_title_whitespace cp then
          pending_space := Buffer.length buf > 0
        else begin
          let cloud_selector =
            encoding = Unicode && cp = 0xFE0F && (not !pending_space)
            && !last_cp = 0x2601
          in
          if is_disallowed_title_cp cp && not cloud_selector then ()
          else begin
            let cp =
              match (encoding, cp) with
              | Ascii, (0x280B | 0x283C | 0x2807) -> Char.code '|'
              | Ascii, (0x2819 | 0x2834 | 0x280F) -> Char.code '/'
              | Ascii, (0x2839 | 0x2826) -> Char.code '-'
              | Ascii, (0x2838 | 0x2827) -> Char.code '\\'
              | Ascii, 0x25CF -> Char.code '*'
              | Ascii, c when c >= 0x80 -> Char.code '?'
              | _, c -> c
            in
            if !pending_space then begin
              let remaining = max_terminal_title_chars - !written in
              if remaining > 1 then begin
                Buffer.add_char buf ' ';
                incr written;
                pending_space := false
              end
            end;
            if !written >= max_terminal_title_chars then stop := true
            else begin
              Codex_fuzzy_match.encode_cp buf cp;
              incr written;
              last_cp := cp
            end
          end
        end
      end)
    (Codex_fuzzy_match.codepoints title);
  Buffer.contents buf

(* OSC 0 with BEL terminator (not ST). *)
let osc_title_sequence title = "\x1b]0;" ^ title ^ "\x07"
