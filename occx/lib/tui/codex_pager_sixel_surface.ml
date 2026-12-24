(* Pager overlay + pet sixel surface.
   Upstream: pager_overlay.rs (21 residual declarations) and
   pets/sixel.rs (20) non-test bodies at 52baeae.  Renderables
   are height/paint plans, key hints are display labels, buffer
   painting is an ordered cell plan; sixel encoding is byte
   exact pure logic.  ococ overlap: tui_dialog/mini pager shape
   registered only; pager policy and sixel encoder are codex. *)

type rect = { x : int; y : int; width : int; height : int }
let rect_bottom r = r.y + r.height
let rect_right r = r.x + r.width
let sat_sub a b = max 0 (a - b)

(* ---- pager_overlay.rs ---- *)

type renderable = {
  desired_height : int -> int;
  render_plan : rect -> string list;
  render_scrolled_plan : rect -> int -> bool * string list;
}

let plain_renderable lines =
  { desired_height = (fun _ -> List.length lines);
    render_plan = (fun _ -> lines);
    render_scrolled_plan =
      (fun _ off ->
        let rec drop n = function
          | [] -> [] | _ :: t when n > 0 -> drop (n - 1) t | l -> l
        in
        (true, drop off lines)) }

type transcript_overlay = {
  cells : string list;
  dot_composer_focused : bool;
  bidi_layout : bool;
  copy_on_select : bool;
  copy_on_select_clear_selection : bool;
  mouse_scroll_speed : float;
  transcript_done : bool;
}

type pager_keymap = {
  scroll_up : string list; scroll_down : string list;
  page_up : string list; page_down : string list;
  half_page_up : string list; half_page_down : string list;
  jump_top : string list; jump_bottom : string list;
  close : string list;
  primary_hint : string -> string list -> string option;
}

type pager_view = {
  renderables : renderable list;
  scroll_offset : int;
  title : string;
  keymap : pager_keymap;
  last_content_height : int option;
}

(* PagerAction *)
type pager_action = { key : string; label : string; run : unit -> unit }

type static_overlay = {
  action : pager_action option;
  view : pager_view;
  is_done : bool;
}

type overlay =
  | Transcript of transcript_overlay
  | Static of static_overlay
  | Analytics of bool (* is_done *)

let input_transcript = function
  | Transcript v when v.dot_composer_focused -> None
  | Transcript v -> Some v
  | _ -> None

let new_transcript cells keymap ~copy_on_select ~mouse_scroll_speed
    ~bidi_layout =
  ignore keymap;
  Transcript
    { cells; dot_composer_focused = false; bidi_layout; copy_on_select;
      copy_on_select_clear_selection = false; mouse_scroll_speed;
      transcript_done = false }

let with_copy_on_select_clear_selection overlay enabled =
  match overlay with
  | Transcript v ->
      Transcript { v with copy_on_select_clear_selection = enabled }
  | other -> other

(* CachedRenderable *)
type cached_renderable = {
  cached_renderable : renderable;
  height : int option ref;
  last_width : int option ref;
}

let cached_new renderable =
  { cached_renderable = renderable; height = ref None;
    last_width = ref None }

let cached_as_renderable c =
  { desired_height =
      (fun width ->
        if !(c.last_width) <> Some width then begin
          c.height := Some (c.cached_renderable.desired_height width);
          c.last_width := Some width
        end;
        Option.value !(c.height) ~default:0);
    render_plan = c.cached_renderable.render_plan;
    render_scrolled_plan = c.cached_renderable.render_scrolled_plan }

let render_scrolled c area scroll_offset =
  c.cached_renderable.render_scrolled_plan area scroll_offset

let pager_view_new renderables title scroll_offset keymap =
  { renderables; scroll_offset; title; keymap;
    last_content_height = None }

let with_renderables renderables title keymap =
  { action = None; view = pager_view_new renderables title 0 keymap;
    is_done = false }

let with_title lines title keymap =
  (* Paragraph wrap trim=false, cached. *)
  with_renderables [ cached_as_renderable (cached_new (plain_renderable lines)) ]
    title keymap

let new_static_with_lines lines title keymap =
  Static (with_title lines title keymap)

let new_static_with_renderables renderables title keymap =
  Static (with_renderables renderables title keymap)

let overlay_is_done = function
  | Transcript v -> v.transcript_done
  | Static s -> s.is_done
  | Analytics done_ -> done_

type mouse_capture = Mouse_enabled | Mouse_disabled | Mouse_inherit

let overlay_mouse_capture = function
  | Transcript _ | Analytics _ -> Mouse_enabled
  | Static _ -> Mouse_disabled

(* handle_event plan: set capture, dispatch, restore inherit on
   error or done (result.and(restore)). *)
let overlay_handle_event_plan overlay ~result_error =
  let restore = result_error || overlay_is_done overlay in
  (overlay_mouse_capture overlay, if restore then Some Mouse_inherit else None)

let first_or_empty keymap action bindings =
  match keymap.primary_hint action bindings with
  | Some hint -> [ hint ] | None -> []

(* render_key_hints: " " lead, " · " dim separators, "/" between
   keys of a pair, " " + description; whole line dim. *)
let render_key_hints pairs =
  let buf = Buffer.create 64 in
  Buffer.add_char buf ' ';
  List.iteri
    (fun i (keys, desc) ->
      if i > 0 then Buffer.add_string buf " \xc2\xb7 ";
      List.iteri
        (fun j key ->
          if j > 0 then Buffer.add_char buf '/';
          Buffer.add_string buf key)
        keys;
      Buffer.add_char buf ' ';
      Buffer.add_string buf desc)
    pairs;
  Buffer.contents buf

let actions_per_hint = 2

let render_navigation_hints keymap =
  let actions =
    [ ("scroll_up", keymap.scroll_up); ("scroll_down", keymap.scroll_down);
      ("page_up", keymap.page_up); ("page_down", keymap.page_down);
      ("jump_top", keymap.jump_top); ("jump_bottom", keymap.jump_bottom) ]
  in
  let rec chunks = function
    | a :: b :: rest -> [ a; b ] :: chunks rest
    | rest -> if rest = [] then [] else [ rest ]
  in
  let groups = chunks actions in
  let descriptions = [ "to scroll"; "to page"; "to jump" ] in
  let hints =
    List.map2
      (fun group description ->
        ( List.filter_map
            (fun (action, bindings) -> keymap.primary_hint action bindings)
            group,
          description ))
      groups descriptions
  in
  render_key_hints hints

let content_area area =
  { area with y = area.y + 1; height = sat_sub area.height 2 }

let content_height view width =
  List.fold_left (fun a r -> a + r.desired_height width) 0 view.renderables

let render_header view area =
  (* "/ " repeated width/2 dim, overlaid by "/ {title}" dim. *)
  let filler =
    String.concat "" (List.init (area.width / 2) (fun _ -> "/ "))
  in
  (filler, "/ " ^ view.title)

(* render_content plan: (renderable index, top offset, draw
   height or scrolled offset) plus '~' filler rows. *)
let render_content_plan view area =
  let y = ref (-view.scroll_offset) in
  let drawn_bottom = ref area.y in
  let draws = ref [] in
  let stop = ref false in
  List.iteri
    (fun idx r ->
      if not !stop then begin
        let top = !y in
        let height = r.desired_height area.width in
        y := !y + height;
        let bottom = !y in
        if bottom < area.y then ()
        else if top > area.y + area.height then stop := true
        else if top < 0 then begin
          draws := (idx, `Scrolled (-top)) :: !draws;
          drawn_bottom := max !drawn_bottom (area.y + min height area.height)
        end else begin
          let draw_height = min height (sat_sub area.height top) in
          draws := (idx, `At (area.y + top, draw_height)) :: !draws;
          drawn_bottom := max !drawn_bottom (area.y + top + draw_height)
        end
      end)
    view.renderables;
  let filler_rows =
    if area.width = 0 then []
    else
      List.init (sat_sub (rect_bottom area) !drawn_bottom)
        (fun i -> !drawn_bottom + i)
  in
  (List.rev !draws, filler_rows)

let render_bottom_bar view full_area content_area total_len =
  let sep_y = rect_bottom content_area in
  let separator = String.concat "" (List.init full_area.width (fun _ -> "\xe2\x94\x80")) in
  let percent =
    if total_len = 0 then 100
    else
      let max_scroll = sat_sub total_len content_area.height in
      if max_scroll = 0 then 100
      else
        int_of_float
          (Float.round
             (float_of_int (min view.scroll_offset max_scroll)
              /. float_of_int max_scroll *. 100.0))
  in
  let pct_text = Printf.sprintf " %d%% " percent in
  let pct_w = String.length pct_text in
  let pct_x = full_area.x + full_area.width - pct_w - 1 in
  (sep_y, separator, pct_text, pct_x)

let update_last_content_height view height =
  { view with last_content_height = Some height }

let page_height view viewport_area =
  match view.last_content_height with
  | Some h -> h
  | None -> (content_area viewport_area).height

(* PagerView::render: clear, header, clamp scroll, content, bar. *)
let pager_render view area =
  let ca = content_area area in
  let view = update_last_content_height view ca.height in
  let total = content_height view ca.width in
  let view =
    { view with
      scroll_offset =
        min view.scroll_offset (sat_sub total ca.height) }
  in
  (view, render_header view area, render_content_plan view ca,
   render_bottom_bar view area ca total)

type pager_key =
  | Key_scroll_up | Key_scroll_down | Key_page_up | Key_page_down
  | Key_half_page_down | Key_half_page_up | Key_jump_top
  | Key_jump_bottom | Key_other

(* handle_key_event: unmatched returns without frame request. *)
let pager_handle_key view viewport key =
  let page = page_height view viewport in
  let half = (page + 1) / 2 in
  let offset = view.scroll_offset in
  match key with
  | Key_other -> (view, false)
  | Key_scroll_up -> ({ view with scroll_offset = sat_sub offset 1 }, true)
  | Key_scroll_down -> ({ view with scroll_offset = offset + 1 }, true)
  | Key_page_up -> ({ view with scroll_offset = sat_sub offset page }, true)
  | Key_page_down -> ({ view with scroll_offset = offset + page }, true)
  | Key_half_page_down ->
      ({ view with scroll_offset = offset + half }, true)
  | Key_half_page_up ->
      ({ view with scroll_offset = sat_sub offset half }, true)
  | Key_jump_top -> ({ view with scroll_offset = 0 }, true)
  | Key_jump_bottom -> ({ view with scroll_offset = max_int }, true)

type transcript_history_state =
  | History_idle | History_loading_older | History_loading_beginning
  | History_partial | History_failed | History_complete

let has_unloaded_history = function
  | History_loading_older | History_loading_beginning | History_partial
  | History_failed -> true
  | History_idle | History_complete -> false

let hints_height = 3

let static_render_hints overlay =
  let line1 = render_navigation_hints overlay.view.keymap in
  let pairs =
    [ (first_or_empty overlay.view.keymap "close" overlay.view.keymap.close,
       "close") ]
  in
  let pairs =
    match overlay.action with
    | Some action -> pairs @ [ ([ action.key ], action.label) ]
    | None -> pairs
  in
  (line1, render_key_hints pairs)

let static_render overlay (area : rect) =
  let top_h = sat_sub area.height hints_height in
  let top = { area with height = top_h } in
  let bottom =
    { area with y = area.y + top_h; height = hints_height }
  in
  (pager_render overlay.view top, static_render_hints overlay, bottom)

type static_event =
  | Event_key of { close_pressed : bool; is_press : bool;
                   action_pressed : bool; pager_key : pager_key }
  | Event_draw | Event_resume | Event_resize | Event_focus_gained
  | Event_other

(* StaticOverlay::handle_event plan. *)
let static_handle_event overlay viewport event =
  match event with
  | Event_key k when k.close_pressed ->
      ({ overlay with is_done = true }, `Done)
  | Event_key k when k.is_press && k.action_pressed ->
      (match overlay.action with
       | Some action ->
           action.run ();
           ({ overlay with is_done = true; action = None }, `Done)
       | None -> (overlay, `Ignored))
  | Event_key k ->
      let view, frame = pager_handle_key overlay.view viewport k.pager_key in
      ({ overlay with view }, if frame then `Frame else `Ignored)
  | Event_draw | Event_resume | Event_resize | Event_focus_gained ->
      (overlay, `Draw_max_height)
  | Event_other -> (overlay, `Ignored)

(* ---- pets/sixel.rs ---- *)

let st = "\x1b\\"
let sixel_band_height = 6
let palette_color_count = 256
let transparent_alpha_threshold = 128
let transparent_background_dcs = "\x1bP9;1;0q"
let rgba_channels = 4

let pixel_count width height =
  (* u64 checked mul, usize fit: OCaml int guard. *)
  if width < 0 || height < 0 then Error "sixel pixel count overflow"
  else if width <> 0 && height > max_int / width then
    Error "sixel pixel count overflow"
  else Ok (width * height)

let pixel_offset width x y =
  match pixel_count width y with
  | Error _ -> Error "sixel pixel index overflow"
  | Ok row ->
      let idx = row + x in
      if idx > max_int / 4 then Error "sixel byte index overflow"
      else Ok (idx * 4)

let rgb332_index red green blue =
  ((red lsr 5) lsl 5) lor ((green lsr 5) lsl 2) lor (blue lsr 6)

let scale_bucket_to_byte bucket max_ =
  min 255 (bucket * 255 / max_)

let rgb332_color index =
  ( scale_bucket_to_byte (index lsr 5) 7,
    scale_bucket_to_byte ((index lsr 2) land 0b111) 7,
    scale_bucket_to_byte (index land 0b11) 3 )

let byte_to_sixel_percent value = min 100 (value * 100 / 255)

type palette = { used : bool array }

let from_rgba rgba =
  let used = Array.make palette_color_count false in
  let n = String.length rgba / rgba_channels in
  for i = 0 to n - 1 do
    let o = i * rgba_channels in
    if Char.code rgba.[o + 3] >= transparent_alpha_threshold then
      used.(rgb332_index (Char.code rgba.[o]) (Char.code rgba.[o + 1])
              (Char.code rgba.[o + 2])) <- true
  done;
  { used }

let palette_indices palette =
  List.filter (fun i -> palette.used.(i)) (List.init 256 (fun i -> i))

let write_definitions palette =
  let buf = Buffer.create 64 in
  List.iter
    (fun idx ->
      let r, g, b = rgb332_color idx in
      Buffer.add_string buf
        (Printf.sprintf "#%d;2;%d;%d;%d" idx (byte_to_sixel_percent r)
           (byte_to_sixel_percent g) (byte_to_sixel_percent b)))
    (palette_indices palette);
  Buffer.contents buf

let color_index_at rgba width x y =
  match pixel_offset width x y with
  | Error e -> Error e
  | Ok o ->
      if Char.code rgba.[o + 3] < transparent_alpha_threshold then Ok None
      else
        Ok
          (Some
             (rgb332_index (Char.code rgba.[o]) (Char.code rgba.[o + 1])
                (Char.code rgba.[o + 2])))

let active_colors_for_band rgba width height band_top palette =
  let active = Array.make palette_color_count false in
  let rec rows y =
    if y >= min height (band_top + sixel_band_height) then Ok ()
    else
      let rec cols x =
        if x >= width then Ok ()
        else
          match color_index_at rgba width x y with
          | Error e -> Error e
          | Ok (Some idx) -> active.(idx) <- true; cols (x + 1)
          | Ok None -> cols (x + 1)
      in
      match cols 0 with Error e -> Error e | Ok () -> rows (y + 1)
  in
  match rows band_top with
  | Error e -> Error e
  | Ok () ->
      Ok (List.filter (fun i -> active.(i)) (palette_indices palette))

let sixel_data_for_column rgba width height band_top x color_index =
  let mask = ref 0 in
  let rec go bit =
    if bit >= sixel_band_height then Ok (Char.code '?' + !mask)
    else
      let y = band_top + bit in
      if y >= height then go (bit + 1)
      else
        match color_index_at rgba width x y with
        | Error e -> Error e
        | Ok (Some idx) when idx = color_index ->
            mask := !mask lor (1 lsl bit); go (bit + 1)
        | Ok _ -> go (bit + 1)
  in
  go 0

let flush_run run_char run_len buf =
  match !run_char with
  | None -> ()
  | Some byte ->
      run_char := None;
      if !run_len > 3 then begin
        Buffer.add_string buf (Printf.sprintf "!%d" !run_len);
        Buffer.add_char buf (Char.chr byte)
      end else
        for _ = 1 to !run_len do Buffer.add_char buf (Char.chr byte) done;
      run_len := 0

let push_run run_char run_len buf byte =
  match !run_char with
  | Some current when current = byte -> incr run_len
  | _ ->
      flush_run run_char run_len buf;
      run_char := Some byte;
      run_len := 1

let write_pixels rgba width height palette =
  let buf = Buffer.create 256 in
  let band_count = (height + sixel_band_height - 1) / sixel_band_height in
  let rec bands band_index =
    if band_index >= band_count then Ok (Buffer.contents buf)
    else
      let band_top = band_index * sixel_band_height in
      match active_colors_for_band rgba width height band_top palette with
      | Error e -> Error e
      | Ok colors ->
          let rec per_color position = function
            | [] -> Ok ()
            | color_index :: rest ->
                Buffer.add_string buf (Printf.sprintf "#%d" color_index);
                let run_char = ref None and run_len = ref 0 in
                let rec cols x =
                  if x >= width then Ok ()
                  else
                    match
                      sixel_data_for_column rgba width height band_top x
                        color_index
                    with
                    | Error e -> Error e
                    | Ok data ->
                        push_run run_char run_len buf data; cols (x + 1)
                in
                (match cols 0 with
                 | Error e -> Error e
                 | Ok () ->
                     flush_run run_char run_len buf;
                     if rest <> [] then Buffer.add_char buf '$';
                     per_color (position + 1) rest)
          in
          (match per_color 0 colors with
           | Error e -> Error e
           | Ok () ->
               if band_index + 1 < band_count then
                 Buffer.add_string buf (if colors = [] then "-" else "$-");
               bands (band_index + 1))
  in
  bands 0

let encode_rgba rgba width height =
  if width = 0 || height = 0 then
    Error "sixel image dimensions must be non-zero"
  else
    match pixel_count width height with
    | Error e -> Error e
    | Ok count ->
        if count > max_int / 4 then
          Error "sixel RGBA buffer length overflow"
        else
          let expected = count * 4 in
          if String.length rgba <> expected then
            Error
              (Printf.sprintf
                 "sixel RGBA buffer has %d bytes, expected %d"
                 (String.length rgba) expected)
          else
            let palette = from_rgba rgba in
            match write_pixels rgba width height palette with
            | Error e -> Error e
            | Ok pixels ->
                Ok
                  (transparent_background_dcs
                   ^ Printf.sprintf "\"1;1;%d;%d" width height
                   ^ write_definitions palette ^ pixels ^ st)
