(* Shared composer geometry keeps rendering, measurement,
   and the cursor aligned.  Upstream:
   codex-rs/tui/src/bottom_pane/chat_composer/
   composer_layout.rs at 52baeae, whole body (13 residual
   declarations): ComposerRows, FooterLayout, FooterRows,
   voice-strip placement, layout/cursor/desired-height and
   composer_rows allocation.  Rect/Layout are the ratatui
   shapes reduced to records; the vertical solver keeps
   upstream priority (draft Min first, popup Max capped,
   footer Length fixed).
   ococ overlap: lib/mini.ml footer geometry shape. *)

let live_prefix_cols = 2
let cols_with_margin = live_prefix_cols + 1

type rect = { x : int; y : int; width : int; height : int }

let rect_bottom r = r.y + r.height
let sat_sub a b = max 0 (a - b)
let clamp v lo hi = max lo (min hi v)

(* footer.rs inset_footer_hint_area *)
let inset_footer_hint_area area =
  if area.width > 2 then
    { area with x = area.x + 2; width = sat_sub area.width 2 }
  else area

type footer_layout = {
  cap : int;
  mutable wanted_hints : int;
  reserved_hints : int;
}

type footer_rows = { status : int; hints : int }

type composer_rows = {
  input : int;
  above_input : int;
  thumbnails : int;
  footer : footer_rows;
}

(* Allocates status and hint rows from the space left by
   the composer. *)
let footer_layout_new workspace_height wanted_hints
    priority_hint_rows =
  { cap =
      (match workspace_height with
       | None -> 2
       | Some height -> clamp ((height + 2) / 4) 2 4);
    wanted_hints;
    reserved_hints = min wanted_hints priority_hint_rows }

let status_budget layout available =
  sat_sub (min layout.cap available) layout.reserved_hints

let status_bounds layout width available =
  let area =
    inset_footer_hint_area
      { x = 0; y = 0; width;
        height = status_budget layout available }
  in
  (area.width, area.height)

let allocate layout available wanted_status =
  let limit = min layout.cap available in
  let reserved_status =
    min (min wanted_status 1) (status_budget layout available)
  in
  let hints = min layout.wanted_hints (limit - reserved_status) in
  { status = min wanted_status (limit - hints); hints }

let footer_rows_height rows = rows.status + rows.hints

let status_area rows area =
  inset_footer_hint_area
    { area with
      y = max area.y (sat_sub (rect_bottom area) (footer_rows_height rows));
      height = rows.status }

(* Voice strip: state carried opaquely, desired height by
   width. *)
type 'state voice_strip = {
  mutable strip_state : 'state;
  desired_height : int -> int;
}

let set_voice_strip current state desired_height =
  match (current, state) with
  | Some strip, Some state ->
      strip.strip_state <- state;
      Some strip
  | _, Some state -> Some { strip_state = state; desired_height }
  | _, None -> None

let render_voice_strip strip composer_rect =
  match strip with
  | Some strip
    when composer_rect.height
         >= strip.desired_height composer_rect.width + 4 ->
      Some
        { composer_rect with
          y = composer_rect.y + 1;
          height = strip.desired_height composer_rect.width }
  | _ -> None

type constraint_ = Max of int | Min of int | Length of int

let layout_vertical constraints area =
  let total = area.height in
  let base =
    List.map
      (function Max n | Min n | Length n -> n)
      constraints
  in
  let sum = List.fold_left ( + ) 0 base in
  let heights =
    if sum <= total then
      (* Extra space goes to the first Min segment (the
         draft), else the last segment. *)
      let extra = total - sum in
      let rec give = function
        | [] -> []
        | (Min _, h) :: rest -> (h + extra) :: List.map snd rest
        | (_, h) :: rest -> h :: give rest
      in
      let paired = List.combine constraints base in
      if List.exists (function Min _ -> true | _ -> false) constraints
      then give paired
      else
        match List.rev base with
        | last :: rest -> List.rev ((last + extra) :: rest)
        | [] -> []
    else
      (* Shrink Max segments first, then Min, then Length,
         from the last segment backwards. *)
      let deficit = ref (sum - total) in
      let shrink kind =
        List.rev_map
          (fun (c, h) ->
            if !deficit > 0 && kind c then
              let cut = min h !deficit in
              deficit := !deficit - cut;
              (c, h - cut)
            else (c, h))
          (List.rev (List.combine constraints base))
      in
      let paired =
        shrink (function Max _ -> true | _ -> false)
      in
      let base = List.map snd paired in
      let paired =
        if !deficit > 0 then
          List.rev_map
            (fun (c, h) ->
              if !deficit > 0 then
                match c with
                | Min _ | Length _ ->
                    let cut = min h !deficit in
                    deficit := !deficit - cut;
                    (c, h - cut)
                | Max _ -> (c, h)
              else (c, h))
            (List.rev (List.combine constraints base))
        else paired
      in
      List.map snd paired
  in
  let rec place y = function
    | [] -> []
    | h :: rest ->
        { area with y; height = h } :: place (y + h) rest
  in
  place area.y heights

type composer_layout = {
  thumbnails : rect;
  status : rect;
  composer : rect;
  remote_images : rect;
  textarea : rect;
  popup : rect;
  footer : rect;
}

type options = {
  textarea_right_reserve : int;
  surface_right_reserve : int;
  shortcuts_above : bool;
  popup_above_composer : bool;
  command_popup_above : bool;
  separate_status_line : bool;
  max_height : int option;
  footer_cursor_column : int option;
  footer_interactive : bool;
  footer_has_keyboard_focus : bool;
  is_dialog_backdrop : bool;
  image_previews_height : int option;
}

type host = {
  voice_desired_height : int option;
  remote_image_lines : int;
  textarea_desired_height : int -> int;
  shortcuts_footer_height : int;
  popup_required_height : int;
  editing_hint_mode : bool;
  footer_hint_height : int;
  status_surface_height : int * int -> int;
  status_line_enabled : bool;
  attachments_empty : bool;
  passive_hints_present : bool;
  local_images_len : int;
  height_budget : int;
}

let composer_rows host options width height =
  let inner_width =
    sat_sub width (cols_with_margin + options.textarea_right_reserve)
  in
  let remote_images_height = host.remote_image_lines in
  let remote_images_separator =
    if remote_images_height > 0 then 1 else 0
  in
  let input_height =
    host.textarea_desired_height inner_width
    + remote_images_height + remote_images_separator + 2
    + (match host.voice_desired_height with
       | Some h -> h + 1
       | None -> 0)
  in
  let above_input =
    if options.shortcuts_above then host.shortcuts_footer_height
    else if options.command_popup_above then
      host.popup_required_height
    else 0
  in
  let editing_hint =
    options.footer_interactive || host.editing_hint_mode
  in
  (* The draft can scroll when another interaction owns the
     bottom row. *)
  let available =
    max (sat_sub height input_height)
      (if editing_hint && height > 3 then 1 else 0)
  in
  (* Use the frame's budget so measurement and painting
     choose the same cap. *)
  let workspace_height =
    if options.separate_status_line then
      Some (match options.max_height with Some h -> h | None -> 65535)
    else None
  in
  (* Find needs its query and result before the status line
     can use a row. *)
  let find_active = options.footer_cursor_column <> None in
  let footer =
    footer_layout_new workspace_height host.footer_hint_height
      (if find_active then 2 else 1)
  in
  let wanted_status =
    host.status_surface_height (status_bounds footer width available)
  in
  let basic = min (footer.reserved_hints + min wanted_status 1) 2 in
  let above_input = min above_input (sat_sub available basic) in
  let available = available - above_input in
  let thumbnails =
    match options.image_previews_height with
    | Some h -> h
    | None -> 0
  in
  let thumbnails, available =
    if thumbnails <= sat_sub available basic then
      (thumbnails, available - thumbnails)
    else (0, available)
  in
  if
    host.status_line_enabled && footer.wanted_hints = 0
    && wanted_status > 0
    && wanted_status < min footer.cap available
    && host.attachments_empty
    && not options.is_dialog_backdrop
    && host.passive_hints_present
  then footer.wanted_hints <- 1;
  { input = input_height; above_input; thumbnails;
    footer = allocate footer available wanted_status }

let layout_with_options host options area =
  let rows = composer_rows host options area.width area.height in
  let status = status_area rows.footer area in
  let footer_hint_height = rows.footer.hints in
  let area = { area with height = area.height - status.height } in
  let voice_rows =
    match host.voice_desired_height with
    | Some h -> h + 1
    | None -> 0
  in
  let composer_rect, popup_rect, footer_rect =
    if options.shortcuts_above then
      match
        layout_vertical
          [ Max rows.above_input; Min (3 + voice_rows);
            Length footer_hint_height ]
          area
      with
      | [ shortcuts; composer; footer ] -> (composer, shortcuts, footer)
      | _ -> assert false
    else if options.popup_above_composer then
      (* Preserve the draft first, then its footer, and use
         remaining space for suggestions. *)
      match
        layout_vertical
          [ Min (3 + voice_rows); Max rows.above_input;
            Length footer_hint_height ]
          area
      with
      | [ composer; popup; footer ] ->
          let popup = { popup with y = area.y } in
          let composer = { composer with y = rect_bottom popup } in
          (composer, popup, footer)
      | _ -> assert false
    else
      match
        layout_vertical
          [ Min (3 + voice_rows); Max footer_hint_height ]
          area
      with
      | [ composer; popup ] -> (composer, popup, popup)
      | _ -> assert false
  in
  let footer_rect =
    { footer_rect with y = footer_rect.y + status.height }
  in
  (* Keep the draft visible when clipped. *)
  let voice_rows =
    if composer_rect.height >= voice_rows + 3 then voice_rows else 0
  in
  let textarea_rect =
    { x = composer_rect.x + live_prefix_cols;
      y = composer_rect.y + 1 + voice_rows;
      width =
        sat_sub composer_rect.width
          (live_prefix_cols + 1 + options.textarea_right_reserve);
      height = sat_sub composer_rect.height (2 + voice_rows) }
  in
  let remote_images_height =
    min host.remote_image_lines (sat_sub textarea_rect.height 2)
  in
  let remote_images_separator =
    if remote_images_height > 0 then 1 else 0
  in
  let consumed = remote_images_height + remote_images_separator in
  let remote_images_rect =
    { x = textarea_rect.x; y = textarea_rect.y;
      width = textarea_rect.width; height = remote_images_height }
  in
  let thumbnails =
    { textarea_rect with
      y = textarea_rect.y + consumed; height = rows.thumbnails }
  in
  let available = sat_sub textarea_rect.height consumed in
  let textarea_rect =
    { textarea_rect with
      y = rect_bottom thumbnails;
      height = available - thumbnails.height }
  in
  (* A default-background tail keeps fading stars from
     triggering a clear to the end of the row through an
     out-of-band Sixel image. *)
  let composer_rect =
    if composer_rect.width > options.surface_right_reserve then
      { composer_rect with
        width = composer_rect.width - options.surface_right_reserve }
    else composer_rect
  in
  { thumbnails; status; composer = composer_rect;
    remote_images = remote_images_rect; textarea = textarea_rect;
    popup = popup_rect; footer = footer_rect }

let preview_at ~preview_started ~pending_char ~suffix_width =
  match (preview_started, pending_char, suffix_width) with
  | true, Some ch, Some suffix -> Some (ch, suffix)
  | _ -> None

let cursor_pos_with_options host options area ~input_enabled
    ~selected_remote_image ~search_cursor ~textarea_cursor
    ~preview_advance =
  let layout = layout_with_options host options area in
  if options.footer_has_keyboard_focus then
    let area = inset_footer_hint_area layout.footer in
    match options.footer_cursor_column with
    | Some column when column < area.width && area.height > 0 ->
        Some (area.x + column, area.y)
    | _ -> None
  else if (not input_enabled) || selected_remote_image then None
  else
    match search_cursor layout.footer with
    | Some pos -> Some pos
    | None -> (
        match textarea_cursor layout.textarea with
        | None -> None
        | Some (x, y) ->
            let advance = preview_advance layout.textarea x in
            Some (x + (if advance then 1 else 0), y))

let desired_height_with_options host options width =
  let height = host.height_budget in
  let rows = composer_rows host options width height in
  rows.input + rows.above_input + rows.thumbnails
  + footer_rows_height rows.footer
