(* Desktop notifications + render primitives depth
   (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/notifications/{mod,bel,osc}.rs,
   render/{mod,line_utils,renderable}.rs at 52baeae.
   (render/highlight*.rs + model_themes.rs already surface
   in Codex_theme/Codex_markdown.)
   ococ reuse: lib/tui_notty.ml paint/OSC emission is the
   engine at wiring; backend selection/escaping is codex. *)

(* ---- notifications/mod.rs ---- *)
type notification_method =
  | Notify_auto
  | Notify_osc9
  | Notify_osc777
  | Notify_bel
  | Notify_off

type osc_protocol = Osc9 | Osc777

type backend = Osc of osc_protocol | Bel | No_backend

(* detect_backend: explicit method wins; auto picks OSC9
   for terminals known to support it, BEL otherwise.
   Terminal names transcribed from terminal detection. *)
(* NotificationCapabilities::for_terminal: exactly these
   five names (telemetry labels) support OSC 9; alacritty,
   vscode, windows_terminal etc. do not (notifications/mod.rs
   tests).  Ghostty caps the body at 255 bytes and hides
   focused banners; every other terminal is uncapped. *)
let osc9_supported_terminals =
  [ "ghostty"; "iterm2"; "kitty"; "warp"; "wezterm" ]

let notification_max_body_bytes terminal =
  if String.lowercase_ascii terminal = "ghostty" then 255
  else max_int

let notification_focused_notice terminal =
  if String.lowercase_ascii terminal = "ghostty" then
    Some "Test sent \xc2\xb7 Ghostty hides banners while focused"
  else None

let supports_osc9 terminal =
  List.mem (String.lowercase_ascii terminal) osc9_supported_terminals

let detect_backend ~method_ ~terminal ~in_tmux =
  match method_ with
  | Notify_off -> No_backend
  | Notify_bel -> Bel
  | Notify_osc9 -> Osc Osc9
  | Notify_osc777 -> Osc Osc777
  | Notify_auto ->
      (* tmux only adds DCS passthrough; it does not make an
         unsupported terminal OSC 9 capable. *)
      let _ = in_tmux in
      if supports_osc9 terminal then Osc Osc9 else Bel

let backend_method = function
  | Osc Osc9 -> Notify_osc9
  | Osc Osc777 -> Notify_osc777
  | Bel -> Notify_bel
  | No_backend -> Notify_off

(* ---- notifications/bel.rs ---- *)
let bel_sequence = "\x07"
let bel_notify _message = bel_sequence

(* ---- notifications/osc.rs ---- *)
(* Body sanitization: control chars (incl. BEL/ESC/C1) are
   replaced with spaces so they cannot break out of the
   OSC sequence (osc.rs tests). *)
let sanitize_osc_body_for protocol s =
  let buf = Buffer.create (String.length s) in
  let i = ref 0 in
  while !i < String.length s do
    let code = Char.code s.[!i] in
    if
      code = 0xc2 && !i + 1 < String.length s
      && Char.code s.[!i + 1] >= 0x80
      && Char.code s.[!i + 1] <= 0x9f
    then (
      (* C1 control (e.g. U+009C) is one char upstream. *)
      Buffer.add_char buf ' ';
      i := !i + 2)
    else if code < 0x20 || code = 0x7f then (
      Buffer.add_char buf ' ';
      incr i)
    else if s.[!i] = ';' && protocol = Osc777 then (
      (* ';' delimits OSC 777 fields; use fullwidth. *)
      Buffer.add_string buf "\xef\xbc\x9b";
      incr i)
    else (
      Buffer.add_char buf s.[!i];
      incr i)
  done;
  Buffer.contents buf

let sanitize_osc_body s = sanitize_osc_body_for Osc9 s

(* Truncate body to max bytes on a char boundary, adding
   an ellipsis when truncated. *)
let truncate_osc_body ~max_bytes s =
  if String.length s <= max_bytes then s
  else
    let ellipsis = "…" in
    let keep = max 0 (max_bytes - String.length ellipsis) in
    let rec boundary i =
      if i <= 0 then 0
      else if Char.code s.[i] land 0xC0 = 0x80 then boundary (i - 1)
      else i
    in
    String.sub s 0 (boundary keep) ^ ellipsis

type osc_backend = {
  protocol : osc_protocol;
  max_body_bytes : int;
  dcs_passthrough : bool;
}

let osc_backend_new protocol =
  { protocol; max_body_bytes = max_int; dcs_passthrough = false }

let osc_backend_for_terminal ~terminal ~in_tmux protocol =
  {
    protocol;
    max_body_bytes = notification_max_body_bytes terminal;
    dcs_passthrough = in_tmux;
  }

(* Plain: ESC ] 9 ; body BEL
   777:   ESC ] 777 ; notify ; Codex ; body ESC \
   tmux DCS passthrough wraps and doubles ESC. *)
let osc_sequence backend message =
  let body =
    truncate_osc_body ~max_bytes:backend.max_body_bytes
      (sanitize_osc_body_for backend.protocol message)
  in
  let plain =
    match backend.protocol with
    | Osc9 -> "\x1b]9;" ^ body ^ "\x07"
    | Osc777 -> "\x1b]777;notify;Codex;" ^ body ^ "\x1b\\"
  in
  if backend.dcs_passthrough then
    let doubled =
      let buf = Buffer.create (String.length plain * 2) in
      String.iter
        (fun c ->
          if c = '\x1b' then Buffer.add_string buf "\x1b\x1b"
          else Buffer.add_char buf c)
        plain;
      Buffer.contents buf
    in
    "\x1bPtmux;" ^ doubled ^ "\x1b\\"
  else plain

let notify_sequence ~backend ~in_tmux message =
  match backend with
  | No_backend -> ""
  | Bel -> bel_sequence
  | Osc protocol ->
      osc_sequence
        { (osc_backend_new protocol) with dcs_passthrough = in_tmux }
        message

let approval_notification command =
  "Approval requested: " ^ command

(* ---- render/mod.rs: Insets + RectExt ---- *)
type rect = { x : int; y : int; width : int; height : int }

type insets = { left : int; top : int; right : int; bottom : int }

let insets_tlbr ~top ~left ~bottom ~right =
  { left; top; right; bottom }

let insets_vh ~v ~h = { left = h; top = v; right = h; bottom = v }
let insets_zero = { left = 0; top = 0; right = 0; bottom = 0 }

let rect_inset r i =
  {
    x = r.x + i.left;
    y = r.y + i.top;
    width = max 0 (r.width - i.left - i.right);
    height = max 0 (r.height - i.top - i.bottom);
  }

let rect_area r = r.width * r.height
let rect_is_empty r = r.width <= 0 || r.height <= 0

let rect_contains r ~x ~y =
  x >= r.x && x < r.x + r.width && y >= r.y && y < r.y + r.height

let rect_intersection a b =
  let x = max a.x b.x and y = max a.y b.y in
  let right = min (a.x + a.width) (b.x + b.width) in
  let bottom = min (a.y + a.height) (b.y + b.height) in
  {
    x;
    y;
    width = max 0 (right - x);
    height = max 0 (bottom - y);
  }

(* ---- render/line_utils.rs ---- *)
let is_blank_line_spaces_only line =
  String.for_all (fun c -> c = ' ') line

let prefix_lines lines ~initial ~subsequent =
  List.mapi
    (fun i l -> (if i = 0 then initial else subsequent) ^ l)
    lines

let push_owned_lines acc lines = acc @ lines

(* ---- render/renderable.rs ---- *)
(* Renderable trait surface as a record; Column/Flex/Inset
   combinators allocate rects per upstream layout rules. *)
type renderable = {
  render : rect -> string list;
  desired_height : int -> int;
  cursor_pos : rect -> (int * int) option;
}

let renderable_of_lines lines =
  {
    render = (fun _ -> lines);
    desired_height = (fun _ -> List.length lines);
    cursor_pos = (fun _ -> None);
  }

let empty_renderable = renderable_of_lines []

(* ColumnRenderable: children stacked, each gets its
   desired height, clipped to the area. *)
let column_allocate children area =
  let rec go y acc = function
    | [] -> List.rev acc
    | child :: rest ->
        let h =
          min (child.desired_height area.width)
            (max 0 (area.y + area.height - y))
        in
        go (y + h)
          ({ area with y; height = h } :: acc)
          rest
  in
  go area.y [] children

let column_renderable children =
  {
    render =
      (fun area ->
        let rects = column_allocate children area in
        List.concat_map
          (fun (child, r) -> child.render r)
          (List.combine children rects));
    desired_height =
      (fun width ->
        List.fold_left
          (fun acc c -> acc + c.desired_height width)
          0 children);
    cursor_pos =
      (fun area ->
        let rects = column_allocate children area in
        List.fold_left
          (fun acc (child, r) ->
            match acc with
            | Some _ -> acc
            | None -> child.cursor_pos r)
          None
          (List.combine children rects));
  }

(* FlexRenderable: fixed children (flex <= 0) take desired
   height; remaining space split proportionally to flex,
   remainder to earliest flex children. *)
type flex_child = { flex : int; child : renderable }

let flex_allocate children area =
  let fixed_total =
    List.fold_left
      (fun acc fc ->
        if fc.flex <= 0 then
          acc + fc.child.desired_height area.width
        else acc)
      0 children
  in
  let flex_total =
    List.fold_left
      (fun acc fc -> if fc.flex > 0 then acc + fc.flex else acc)
      0 children
  in
  let remaining = max 0 (area.height - fixed_total) in
  let distributed = ref 0 in
  let heights =
    List.map
      (fun fc ->
        if fc.flex <= 0 then fc.child.desired_height area.width
        else if flex_total = 0 then 0
        else
          let h = remaining * fc.flex / flex_total in
          distributed := !distributed + h;
          h)
      children
  in
  let leftover = remaining - !distributed in
  let heights =
    if leftover <= 0 || flex_total = 0 then heights
    else
      let rec add_first = function
        | [] -> []
        | (fc, h) :: rest ->
            if fc.flex > 0 then (fc, h + leftover) :: rest
            else (fc, h) :: add_first rest
      in
      List.map snd (add_first (List.combine children heights))
  in
  let rec go y acc = function
    | [] -> List.rev acc
    | h :: rest ->
        go (y + h) ({ area with y; height = h } :: acc) rest
  in
  go area.y [] heights

let flex_renderable children =
  {
    render =
      (fun area ->
        let rects = flex_allocate children area in
        List.concat_map
          (fun (fc, r) -> fc.child.render r)
          (List.combine children rects));
    desired_height =
      (fun width ->
        List.fold_left
          (fun acc fc ->
            if fc.flex <= 0 then
              acc + fc.child.desired_height width
            else acc)
          0 children);
    cursor_pos =
      (fun area ->
        let rects = flex_allocate children area in
        List.fold_left
          (fun acc (fc, r) ->
            match acc with
            | Some _ -> acc
            | None -> fc.child.cursor_pos r)
          None
          (List.combine children rects));
  }

(* InsetRenderable: child rendered inside insets. *)
let inset_renderable child insets =
  {
    render = (fun area -> child.render (rect_inset area insets));
    desired_height =
      (fun width ->
        child.desired_height
          (max 0 (width - insets.left - insets.right))
        + insets.top + insets.bottom);
    cursor_pos =
      (fun area -> child.cursor_pos (rect_inset area insets));
  }
