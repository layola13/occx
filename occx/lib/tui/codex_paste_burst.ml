(* Paste-burst detection for terminals without bracketed
   paste.
   Upstream: codex-rs/tui/src/bottom_pane/paste_burst.rs
   (PASTE_BURST_MIN_CHARS=3, PASTE_ENTER_SUPPRESS_WINDOW=
   120ms, PASTE_BURST_CHAR_INTERVAL=8ms,
   PASTE_BURST_ACTIVE_IDLE_TIMEOUT=60ms non-Windows /
   8ms Windows, CharDecision, FlushResult Typed/Paste,
   flush uses > not >=).
   ococ reuse: lib/tui_input.ml paste folding is the
   opencode-side editor engine; burst classification timing
   is codex-specific and transcribed here as a pure machine
   (time injected as ms ints). *)

let paste_burst_min_chars = 3
let paste_enter_suppress_window_ms = 120
let paste_burst_char_interval_ms = 8
let paste_burst_active_idle_timeout_ms = 60 (* non-Windows *)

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
  | Hold_first_char (* tentative, do not commit *)
  | Begin_buffer_from_pending
  | Buffer_char
  | Insert_normally

let on_plain_char t ~now_ms c =
  let rapid =
    match t.last_plain_char_ms with
    | Some prev -> now_ms - prev <= paste_burst_char_interval_ms
    | None -> false
  in
  if t.active then
    ( { t with buffer = t.buffer ^ String.make 1 c;
        last_plain_char_ms = Some now_ms;
        consecutive = t.consecutive + 1 },
      Buffer_char )
  else if rapid && t.pending_first_char <> None then
    let first = Option.get t.pending_first_char in
    ( { t with active = true;
        buffer = String.make 1 first ^ String.make 1 c;
        pending_first_char = None;
        last_plain_char_ms = Some now_ms;
        consecutive = t.consecutive + 1 },
      Begin_buffer_from_pending )
  else if rapid && t.consecutive + 1 >= paste_burst_min_chars then
    ( { t with active = true; buffer = String.make 1 c;
        last_plain_char_ms = Some now_ms;
        consecutive = t.consecutive + 1 },
      Buffer_char )
  else
    ( { t with pending_first_char = Some c;
        last_plain_char_ms = Some now_ms;
        consecutive = if rapid then t.consecutive + 1 else 1 },
      Hold_first_char )

type flush_result = Nothing | Typed of char | Paste of string

(* flush_if_due: > threshold, not >= (upstream note). *)
let flush_if_due t ~now_ms =
  if t.active && t.buffer <> "" then
    match t.last_plain_char_ms with
    | Some prev when now_ms - prev > paste_burst_active_idle_timeout_ms ->
        ( { empty with
            burst_window_until_ms =
              Some (now_ms + paste_enter_suppress_window_ms) },
          Paste t.buffer )
    | _ -> (t, Nothing)
  else
    match (t.pending_first_char, t.last_plain_char_ms) with
    | Some c, Some prev
      when now_ms - prev > paste_burst_char_interval_ms ->
        ({ t with pending_first_char = None; consecutive = 0 }, Typed c)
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
      last_plain_char_ms = Some now_ms }
  else t

let clear_window_after_non_char t =
  { t with consecutive = 0; pending_first_char = None }
