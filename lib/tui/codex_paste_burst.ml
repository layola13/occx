(* Paste-burst detection for terminals without bracketed
   paste.
   Upstream: codex-rs/tui/src/bottom_pane/paste_burst.rs
   (PASTE_BURST_MIN_CHARS=3, PASTE_ENTER_SUPPRESS_WINDOW=
   120ms, PASTE_BURST_CHAR_INTERVAL=8ms,
   PASTE_BURST_ACTIVE_IDLE_TIMEOUT=8ms non-Windows /
   60ms Windows, CharDecision, FlushResult Typed/Paste,
   flush uses > not >=).
   ococ reuse: lib/tui_input.ml paste folding is the
   opencode-side editor engine; burst classification timing
   is codex-specific and transcribed here as a pure machine
   (time injected as ms ints). *)

let paste_burst_min_chars = 3
let paste_enter_suppress_window_ms = 120
let paste_burst_char_interval_ms = 8
let paste_burst_active_idle_timeout_ms = 8 (* non-Windows; Windows 60 *)

type t = {
  active : bool;
  buffer : string;
  pending_first_char : char option;
  last_plain_char_ms : int option;
  consecutive : int;
  burst_window_until_ms : int option;
}

let empty =
  { active = false; buffer = ""; pending_first_char = None;
    last_plain_char_ms = None; consecutive = 0;
    burst_window_until_ms = None }

type char_decision =
  | Hold_first_char (* RetainFirstChar: do not commit *)
  | Begin_buffer of int (* retro_chars to capture *)
  | Begin_buffer_from_pending
  | Buffer_char (* BufferAppend: caller appends *)
  | Insert_normally

(* Upstream contract: the decision never appends the
   current char itself.  Begin_buffer_from_pending puts
   only the held char in the buffer; Buffer_char /
   Begin_buffer callers append via append_char_to_buffer
   (after decide_begin_buffer for the retro case). *)
let on_plain_char t ~now_ms c =
  let rapid =
    match t.last_plain_char_ms with
    | Some prev -> now_ms - prev <= paste_burst_char_interval_ms
    | None -> false
  in
  let consecutive = if rapid then t.consecutive + 1 else 1 in
  let t =
    { t with last_plain_char_ms = Some now_ms; consecutive }
  in
  if t.active then
    ( { t with
        burst_window_until_ms =
          Some (now_ms + paste_enter_suppress_window_ms) },
      Buffer_char )
  else if rapid && t.pending_first_char <> None then
    let first = Option.get t.pending_first_char in
    ( { t with active = true;
        buffer = t.buffer ^ String.make 1 first;
        pending_first_char = None;
        burst_window_until_ms =
          Some (now_ms + paste_enter_suppress_window_ms) },
      Begin_buffer_from_pending )
  else if consecutive >= paste_burst_min_chars then
    (t, Begin_buffer (consecutive - 1))
  else
    ({ t with pending_first_char = Some c }, Hold_first_char)

(* append_char_to_buffer: buffer + suppression window
   only; last_plain_char_ms is NOT refreshed upstream,
   so flush timing stays anchored to on_plain_char. *)
let append_char_to_buffer t ~now_ms c =
  { t with buffer = t.buffer ^ String.make 1 c;
    burst_window_until_ms =
      Some (now_ms + paste_enter_suppress_window_ms) }

let try_append_char_if_active t ~now_ms c =
  if t.active || t.buffer <> "" then
    (append_char_to_buffer t ~now_ms c, true)
  else (t, false)

let extend_window t ~now_ms =
  { t with
    burst_window_until_ms =
      Some (now_ms + paste_enter_suppress_window_ms) }

let pending_char t = t.pending_first_char

type flush_result = Nothing | Typed of char | Paste of string

(* flush_if_due: > threshold, not >= (upstream note). *)
let flush_if_due t ~now_ms =
  if t.active && t.buffer <> "" then
    match t.last_plain_char_ms with
    | Some prev when now_ms - prev > paste_burst_active_idle_timeout_ms ->
        (* suppression deadline was set by the last burst
           char; flush preserves it, not extends it *)
        ( { empty with
            burst_window_until_ms = t.burst_window_until_ms },
          Paste t.buffer )
    | _ -> (t, Nothing)
  else
    match (t.pending_first_char, t.last_plain_char_ms) with
    | Some c, Some prev
      when now_ms - prev > paste_burst_char_interval_ms ->
        ({ t with pending_first_char = None }, Typed c)
    | _ -> (t, Nothing)

(* Enter inside burst window inserts newline, not submit. *)
let enter_is_newline t ~now_ms =
  t.active
  || match t.burst_window_until_ms with
     | Some until -> now_ms <= until
     | None -> false

let append_control_char_if_active t ~now_ms c =
  if t.active || t.pending_first_char <> None then
    let prefix =
      match t.pending_first_char with
      | Some first -> String.make 1 first
      | None -> ""
    in
    { t with active = true;
      buffer = t.buffer ^ prefix ^ String.make 1 c;
      pending_first_char = None;
      burst_window_until_ms =
        Some (now_ms + paste_enter_suppress_window_ms);
      last_plain_char_ms = Some now_ms }
  else t

let is_active t =
  t.active || t.buffer <> "" || t.pending_first_char <> None

(* flush_before_modified_input: buffered text plus any
   pending first char, immediately; None when idle. *)
let flush_before_modified_input t =
  if not (is_active t) then (t, None)
  else
    let out =
      t.buffer
      ^ (match t.pending_first_char with
         | Some c -> String.make 1 c
         | None -> "")
    in
    ({ t with active = false; buffer = "";
       pending_first_char = None }, Some out)

(* decide_begin_buffer: retro-grab the last [retro_chars]
   chars of [before] only when paste-like (contains
   whitespace or >= 16 chars); grab = (start_byte, text). *)
let decide_begin_buffer t ~now_ms ~before ~retro_chars =
  let n = String.length before in
  let starts =
    let rec go i acc =
      if i >= n then List.rev acc
      else
        let len =
          let c = Char.code before.[i] in
          if c < 0x80 then 1
          else if c < 0xE0 then 2
          else if c < 0xF0 then 3
          else 4
        in
        go (i + len) (i :: acc)
    in
    go 0 []
  in
  let total = List.length starts in
  let keep = min retro_chars total in
  let start_byte =
    if keep = 0 then n else List.nth starts (total - keep)
  in
  let grabbed = String.sub before start_byte (n - start_byte) in
  (* char::is_whitespace = Unicode White_Space property *)
  let is_white_space cp =
    (cp >= 0x09 && cp <= 0x0D)
    || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
    || (cp >= 0x2000 && cp <= 0x200A)
    || cp = 0x2028 || cp = 0x2029 || cp = 0x202F
    || cp = 0x205F || cp = 0x3000
  in
  let rec any_white i =
    if i >= String.length grabbed then false
    else
      let len =
        let c = Char.code grabbed.[i] in
        if c < 0x80 then 1
        else if c < 0xE0 then 2
        else if c < 0xF0 then 3
        else 4
      in
      let cp =
        let b k = Char.code grabbed.[i + k] in
        match len with
        | 1 -> b 0
        | 2 -> ((b 0 land 0x1F) lsl 6) lor (b 1 land 0x3F)
        | 3 ->
            ((b 0 land 0x0F) lsl 12)
            lor ((b 1 land 0x3F) lsl 6)
            lor (b 2 land 0x3F)
        | _ ->
            ((b 0 land 0x07) lsl 18)
            lor ((b 1 land 0x3F) lsl 12)
            lor ((b 2 land 0x3F) lsl 6)
            lor (b 3 land 0x3F)
      in
      is_white_space cp || any_white (i + len)
  in
  let pastey = any_white 0 || keep >= 16
  in
  if pastey then
    ( { t with active = true; buffer = t.buffer ^ grabbed;
        burst_window_until_ms =
          Some (now_ms + paste_enter_suppress_window_ms) },
      Some (start_byte, grabbed) )
  else (t, None)

(* clear_window_after_non_char: classification window
   only; the buffered text itself is preserved upstream
   (callers flush first, but the buffer is not cleared). *)
let clear_window_after_non_char t =
  { t with active = false; pending_first_char = None;
    last_plain_char_ms = None; consecutive = 0;
    burst_window_until_ms = None }

let clear_after_explicit_paste _t = empty
