(* Capped head/tail output buffer and background-command
   construction: the utils/head-tail-buffer and
   utils/process crate bodies, which earlier config rounds
   only met through injected output/process facts.

   Upstream correspondence (baseline 52baeae):
   - utils/head-tail-buffer/src/lib.rs (170 lines):
     HeadTailBuffer<const MAX_BYTES> preserving a stable
     prefix and the most recent suffix, dropping the
     middle; push_chunk / push_buffer / to_bytes /
     to_bytes_with_omission_marker /
     format_output_omission_marker.
   - utils/process/src/lib.rs (80 lines with tests):
     background_command, suppressing Windows console
     allocation via CREATE_NO_WINDOW.

   The const-generic budget becomes a runtime max_bytes
   field with identical budget arithmetic; process spawning
   itself stays with the caller exactly as upstream (the
   decision transcribed is the command construction).
   Nothing here spawns a process (hard instruction to
   2026-12-24 07:36 CST: transcription only).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): byte-string handling follows
   Codex_config_string_truncation_template.  ococ has no
   symmetric head/tail capped buffer with omission
   accounting and no CREATE_NO_WINDOW command policy; those
   are new, transcribed from upstream.  照抄登记: omission
   marker wording, creation-flag value live in code only. *)

let capped_output_buffer_coverage =
  [ ("HeadTailBuffer budgets",
     "head MAX/2, tail the remainder, retained never over MAX");
    ("push_chunk",
     "fill head first, tail keeps newest, middle omitted");
    ("push_buffer",
     "concatenation summary incl. omission count preserved");
    ("to_bytes_with_omission_marker",
     "marker line between head and tail only when omitted");
    ("background_command",
     "CREATE_NO_WINDOW on Windows, plain command elsewhere") ]

(* Saturating usize arithmetic as upstream: counters pin at
   the maximum instead of wrapping. *)
let saturating_add left right =
  if left > max_int - right then max_int else left + right

let saturating_sub left right = if left < right then 0 else left - right

type capped_output_buffer = {
  buffer_max_bytes : int;
  mutable buffer_head : string;
  mutable buffer_tail : string;
  mutable buffer_omitted_bytes : int;
}

(* HEAD_BUDGET = MAX_BYTES / 2 (floor); TAIL_BUDGET is the
   saturating remainder, so an odd budget gives the tail
   the extra byte and MAX_BYTES = 1 keeps only a 1-byte
   tail. *)
let head_budget buffer = buffer.buffer_max_bytes / 2

let tail_budget buffer =
  saturating_sub buffer.buffer_max_bytes (head_budget buffer)

let capped_buffer_new max_bytes =
  { buffer_max_bytes = max_bytes;
    buffer_head = "";
    buffer_tail = "";
    buffer_omitted_bytes = 0 }

let capped_buffer_default max_bytes = capped_buffer_new max_bytes

let retained_bytes buffer =
  saturating_add (String.length buffer.buffer_head)
    (String.length buffer.buffer_tail)

let omitted_bytes buffer = buffer.buffer_omitted_bytes

let total_bytes buffer =
  saturating_add (retained_bytes buffer) buffer.buffer_omitted_bytes

(* fill_head: top up the stable prefix, return the bytes
   that did not fit.  A chunk shorter than the remaining
   head budget fits entirely. *)
let fill_head buffer chunk =
  let remaining_head =
    saturating_sub (head_budget buffer) (String.length buffer.buffer_head)
  in
  if String.length chunk <= remaining_head then (
    buffer.buffer_head <- buffer.buffer_head ^ chunk;
    "")
  else
    let head_part = String.sub chunk 0 remaining_head in
    buffer.buffer_head <- buffer.buffer_head ^ head_part;
    String.sub chunk remaining_head (String.length chunk - remaining_head)

(* push_tail: bytes known not to belong in the head; keep
   the newest tail_budget bytes.  Excess first drains old
   tail bytes, then skips excess incoming bytes; every
   excess byte counts as omitted. *)
let push_tail buffer chunk =
  let remaining_tail =
    saturating_sub (tail_budget buffer) (String.length buffer.buffer_tail)
  in
  let excess_tail = saturating_sub (String.length chunk) remaining_tail in
  buffer.buffer_omitted_bytes <-
    saturating_add buffer.buffer_omitted_bytes excess_tail;
  let chunk =
    if excess_tail <= String.length buffer.buffer_tail then (
      buffer.buffer_tail <-
        String.sub buffer.buffer_tail excess_tail
          (String.length buffer.buffer_tail - excess_tail);
      chunk)
    else
      let skip = excess_tail - String.length buffer.buffer_tail in
      buffer.buffer_tail <- "";
      String.sub chunk skip (String.length chunk - skip)
  in
  buffer.buffer_tail <- buffer.buffer_tail ^ chunk

let push_chunk buffer chunk =
  let rest = fill_head buffer chunk in
  push_tail buffer rest

let buffer_to_bytes buffer = buffer.buffer_head ^ buffer.buffer_tail

let format_output_omission_marker omitted =
  Printf.sprintf "... %d bytes omitted ..." omitted

(* The marker sits on its own line between head and tail,
   and only when bytes were actually omitted; omitted bytes
   are otherwise not represented in the output. *)
let buffer_to_bytes_with_omission_marker buffer =
  if buffer.buffer_omitted_bytes = 0 then buffer_to_bytes buffer
  else
    buffer.buffer_head ^ "\n"
    ^ format_output_omission_marker buffer.buffer_omitted_bytes
    ^ "\n" ^ buffer.buffer_tail

(* push_buffer: append a later buffer with the same budget,
   preserving the summary of the original concatenated
   output including its omission count.  An empty
   destination head adopts the source head whole; otherwise
   the source head tops up ours and its overflow competes
   for the tail.  A full source tail displaces both the old
   tail and the unused source head (both count omitted);
   a partial source tail is pushed after the overflow, and
   an empty destination tail adopts it without copying
   (modelled by value here). *)
let push_buffer buffer source =
  buffer.buffer_omitted_bytes <-
    saturating_add buffer.buffer_omitted_bytes source.buffer_omitted_bytes;
  let overflow =
    if buffer.buffer_head = "" then (
      buffer.buffer_head <- source.buffer_head;
      "")
    else fill_head buffer source.buffer_head
  in
  if String.length source.buffer_tail = tail_budget buffer then (
    buffer.buffer_omitted_bytes <-
      saturating_add buffer.buffer_omitted_bytes
        (saturating_add (String.length buffer.buffer_tail)
           (String.length overflow));
    buffer.buffer_tail <- source.buffer_tail)
  else (
    push_tail buffer overflow;
    if buffer.buffer_tail = "" then
      buffer.buffer_tail <- source.buffer_tail
    else push_tail buffer source.buffer_tail)

(* Derived Eq/Debug shape upstream: equality is over head,
   tail and omitted count (the budget is const-generic
   there, a field here). *)
let capped_buffer_equal left right =
  left.buffer_max_bytes = right.buffer_max_bytes
  && left.buffer_head = right.buffer_head
  && left.buffer_tail = right.buffer_tail
  && left.buffer_omitted_bytes = right.buffer_omitted_bytes

(* Round 38: head is Vec<u8> and tail VecDeque<u8> upstream, so
   derived Debug renders byte lists ([104, 105]), not quoted
   strings; the %S spelling was a production deviation. *)
let capped_buffer_debug buffer =
  let byte_list s =
    "["
    ^ String.concat ", "
        (List.init (String.length s) (fun i ->
             string_of_int (Char.code s.[i])))
    ^ "]"
  in
  Printf.sprintf
    "HeadTailBuffer { head: %s, tail: %s, omitted_bytes: %d }"
    (byte_list buffer.buffer_head) (byte_list buffer.buffer_tail)
    buffer.buffer_omitted_bytes

(* ---------- background_command (utils/process) ---------- *)

(* CREATE_NO_WINDOW: background processes must not allocate
   a Windows console.  Callers retain control of
   environment, stdio and process lifetime; interactive,
   detached and private-desktop launches select their own
   console policy.  Subsequent Windows creation_flags calls
   must retain this bit. *)
let create_no_window_flag = 0x0800_0000

type background_command_decision = {
  command_program : string;
  command_creation_flags : int option;
      (* Some on Windows, None elsewhere *)
}

let background_command_decision is_windows program =
  { command_program = program;
    command_creation_flags =
      (if is_windows then Some create_no_window_flag else None) }

(* A later creation_flags call replaces the flag word
   upstream, so retaining CREATE_NO_WINDOW is the caller's
   obligation; this is the retaining composition. *)
let retain_create_no_window flags = flags lor create_no_window_flag

let capped_output_buffer_remaining_long_tail =
  [ "VecDeque tail chunking (as_slices order in push_buffer) \
     modelled by value; byte content identical, allocation \
     shape not transcribed";
    "tokio::process::Command conversion and real Windows \
     console allocation behind the decision (platform \
     capture)" ]
