(* Terminal layer: inline viewport frame model, ANSI paint,
   notifications, clipboard, frame-rate limiting.
   Upstream: codex-rs/tui/src/tui.rs (inline viewport, not
   alternate screen by default), custom_terminal.rs,
   insert_history.rs (scrollback insertion above viewport),
   tui/frame_rate_limiter.rs (MIN_FRAME_INTERVAL),
   tui/alternate_screen.rs, notifications/{mod,bel,osc}.rs
   (OSC 9 / OSC 777 / BEL, tmux wrapping), clipboard_copy.rs
   (OSC52_MAX_RAW_BYTES=100_000, UNCONFIRMED_COPY_MESSAGE),
   terminal_palette.rs DEFAULT_COLOR_QUERY.
   ococ reuse: lib/mini.ml split-footer scrollback+footer is
   the same model (engine, wiring target); lib/tui_notty.ml
   vendored notty paints cells. This module transcribes the
   codex frame/sequence shapes as pure data for goldens.
   STUB: real tty IO, resize reflow (transcript_reflow.rs),
   kitty keyboard enhancement negotiation, image protocols
   (sixel/kitty graphics) — tui.rs, terminal_capabilities/. *)

(* Escape sequences (crossterm shapes) *)
let enter_alternate_screen = "\x1b[?1049h"
let leave_alternate_screen = "\x1b[?1049l"
let enable_bracketed_paste = "\x1b[?2004h"
let disable_bracketed_paste = "\x1b[?2004l"
let enable_mouse_capture = "\x1b[?1000h\x1b[?1002h\x1b[?1003h\x1b[?1006h"
let disable_mouse_capture = "\x1b[?1006l\x1b[?1003l\x1b[?1002l\x1b[?1000l"
let hide_cursor = "\x1b[?25l"
let show_cursor = "\x1b[?25h"
let clear_line = "\r\x1b[2K"
let default_color_query = "\x1b]10;?\x1b\\\x1b]11;?\x1b\\"

let move_up n = if n <= 0 then "" else Printf.sprintf "\x1b[%dA" n
let move_down n = if n <= 0 then "" else Printf.sprintf "\x1b[%dB" n

(* Frame: committed scrollback lines are inserted above the
   inline viewport; viewport lines repaint in place. *)
type frame = {
  insert_lines : string list; (* new scrollback, ANSI-ready *)
  viewport_lines : string list;
  cursor_row : int; (* within viewport *)
  cursor_col : int;
}

(* Paint diff between previous viewport height and new frame:
   move to viewport top, clear+write each line, clear leftover
   lines, position cursor. Pure string builder. *)
let paint ~prev_viewport_height frame =
  let buf = Buffer.create 1024 in
  if prev_viewport_height > 1 then
    Buffer.add_string buf (move_up (prev_viewport_height - 1));
  Buffer.add_string buf "\r";
  List.iter
    (fun l ->
      Buffer.add_string buf "\x1b[2K";
      Buffer.add_string buf l;
      Buffer.add_string buf "\r\n")
    frame.insert_lines;
  let total = List.length frame.viewport_lines in
  List.iteri
    (fun i l ->
      Buffer.add_string buf "\x1b[2K";
      Buffer.add_string buf l;
      if i < total - 1 then Buffer.add_string buf "\r\n")
    frame.viewport_lines;
  let leftover = prev_viewport_height - total in
  if leftover > 0 then
    for _ = 1 to leftover do
      Buffer.add_string buf "\r\n\x1b[2K"
    done;
  (* cursor back up to cursor_row *)
  let from_bottom =
    max total prev_viewport_height - 1 - frame.cursor_row
  in
  if from_bottom > 0 then Buffer.add_string buf (move_up from_bottom);
  Buffer.add_string buf "\r";
  if frame.cursor_col > 0 then
    Buffer.add_string buf (Printf.sprintf "\x1b[%dC" frame.cursor_col);
  Buffer.contents buf

(* frame_rate_limiter.rs MIN_FRAME_INTERVAL =
   8_333_334ns (~120fps); ms model rounds to 8. *)
let min_frame_interval_ns = 8_333_334
let min_frame_interval_ms = 8

type frame_limiter = { last_draw_ms : int option }

let limiter = { last_draw_ms = None }

let should_draw lim ~now_ms =
  match lim.last_draw_ms with
  | None -> true
  | Some t -> now_ms - t >= min_frame_interval_ms

let mark_drawn _lim ~now_ms = { last_draw_ms = Some now_ms }

(* notifications: method selection + sequences *)
type notification_method = Auto | Osc9 | Osc777 | Bel

let bel_sequence = "\x07"
let osc9_sequence message = "\x1b]9;" ^ message ^ "\x07"
let osc777_sequence ~title message =
  "\x1b]777;notify;" ^ title ^ ";" ^ message ^ "\x07"

(* tmux passthrough wrapping (notifications/osc.rs): DCS
   tmux; <esc doubled> ST *)
let wrap_tmux seq =
  let buf = Buffer.create (String.length seq + 16) in
  Buffer.add_string buf "\x1bPtmux;";
  String.iter
    (fun c ->
      if c = '\x1b' then Buffer.add_string buf "\x1b\x1b"
      else Buffer.add_char buf c)
    seq;
  Buffer.add_string buf "\x1b\\";
  Buffer.contents buf

let notify_sequence ?(in_tmux = false) method_ ~title message =
  let seq =
    match method_ with
    | Bel -> bel_sequence
    | Osc9 | Auto -> osc9_sequence message
    | Osc777 -> osc777_sequence ~title message
  in
  if in_tmux && method_ <> Bel then wrap_tmux seq else seq

(* clipboard_copy.rs *)
let osc52_max_raw_bytes = 100_000

let unconfirmed_copy_message =
  "Try pasting. If the text isn\xe2\x80\x99t there, use /export to save the chat."

let base64_encode s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buf (if i + 2 < n then alphabet.[c land 63] else '=');
      go (i + 3)
  in
  go 0;
  Buffer.contents buf

type copy_result = Copied_osc52 of string | Too_large of int

let osc52_copy text =
  let n = String.length text in
  if n > osc52_max_raw_bytes then Too_large n
  else Copied_osc52 ("\x1b]52;c;" ^ base64_encode text ^ "\x07")
