(* Unit-test transcription round 27 (appserver line,
   tui-support fifth round): name / identity normalization
   value arms, semantic 1:1 from upstream
   app-server/src/request_processors/projects.rs
   (validate_name: name.trim() stored, empty rejects
   invalid_params "project name must not be empty";
   validate_idempotency_key: key.trim() empty rejects
   invalid_params "idempotencyKey must not be empty",
   then the 512-byte cap, key stored verbatim),
   app-server/src/request_processors/thread_sections.rs
   (create/update: name.trim() stored, empty rejects
   invalid_params "section name must not be empty";
   update/delete: section_id.trim() empty rejects
   invalid_params "sectionId must not be empty", checked
   after the name on update and before the pinned-id arm),
   app-server/src/request_processors/thread_processor.rs
   (thread_section_move: a present section_id whose trim
   is empty rejects invalid_request "sectionId must not
   be empty" after the thread-id parse and before the
   beforeThreadId / store arms) and core/src/util.rs
   (normalize_thread_name: name.trim(), empty is None,
   surfaced by thread/name/set as invalid_request
   "thread name must not be empty" after the thread-id
   parse and before the store lookup).

   What the probes found: every one of those arms trimmed
   with ASCII String.trim in production (project wiring
   validate_name / validate_idempotency_key, section
   validate in thread_processor_semantics, queue/goal
   wiring normalize_thread_name, and the section/move
   guard in codex_processors.ml), while upstream Rust
   str::trim removes the Unicode White_Space property.
   So an NBSP / ideographic-space-only project, section
   or thread name was accepted and stored verbatim where
   upstream rejects, a unicode-padded name kept its
   padding in the stored/echoed name, an NBSP-only
   idempotency key minted a project, and an NBSP-only
   sectionId fell through to section-not-found / does-
   not-exist instead of the empty-sectionId wording.
   This module is the shared Unicode trim the production
   arms now call; interior whitespace and non-White_Space
   code points (zero-width space U+200B included) are
   preserved exactly as Rust trim preserves them, and a
   padded idempotency key stays stored verbatim (only
   its blankness is judged on the trim).

   Lion four-class: pure semantic = the trim / blankness
   decisions and per-arm error wording + codes below;
   mock IO = in-process dispatch probes in
   codex_selftest.ml (rejections leave project / section
   / thread-name state untouched, padded names echo
   trimmed); blocked = the 14 native census arms
   (13 windows / 1 macOS, re-audited per arm this round,
   none fake-converted); implementation detail = none
   beyond the pinned wording.  ococ overlap: none (no
   app-server project/section/name surface); registered
   only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server/src/request_processors/projects.rs";
    "app-server/src/request_processors/thread_sections.rs";
    "app-server/src/request_processors/thread_processor.rs";
    "core/src/util.rs";
  ]

let invalid_params_code = -32602
let invalid_request_code = -32600

(* Rust char::is_whitespace is the Unicode White_Space
   property: U+0009..U+000D, U+0020, U+0085, U+00A0,
   U+1680, U+2000..U+200A, U+2028, U+2029, U+202F,
   U+205F, U+3000.  U+200B (zero-width space) is not in
   the set and must survive a trim. *)
let is_white_space cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
  || cp = 0x3000

let utf8_code_point text i =
  let byte j = Char.code text.[j] in
  let cont j = j < String.length text && byte j land 0xc0 = 0x80 in
  let b0 = byte i in
  if b0 < 0x80 then (b0, 1)
  else if b0 land 0xe0 = 0xc0 && cont (i + 1) then
    (((b0 land 0x1f) lsl 6) lor (byte (i + 1) land 0x3f), 2)
  else if b0 land 0xf0 = 0xe0 && cont (i + 1) && cont (i + 2) then
    ( ((b0 land 0x0f) lsl 12)
      lor ((byte (i + 1) land 0x3f) lsl 6)
      lor (byte (i + 2) land 0x3f),
      3 )
  else if
    b0 land 0xf8 = 0xf0 && cont (i + 1) && cont (i + 2) && cont (i + 3)
  then
    ( ((b0 land 0x07) lsl 18)
      lor ((byte (i + 1) land 0x3f) lsl 12)
      lor ((byte (i + 2) land 0x3f) lsl 6)
      lor (byte (i + 3) land 0x3f),
      4 )
  else (-1, 1)

(* str::trim: drop leading/trailing White_Space code
   points; invalid UTF-8 bytes are kept verbatim (wire
   strings are valid UTF-8 by serde_json construction). *)
let trim text =
  let length = String.length text in
  let rec first i =
    if i >= length then length
    else
      let cp, width = utf8_code_point text i in
      if cp >= 0 && is_white_space cp then first (i + width) else i
  in
  let start = first 0 in
  let rec last i kept_end =
    if i >= length then kept_end
    else
      let cp, width = utf8_code_point text i in
      if cp >= 0 && is_white_space cp then last (i + width) kept_end
      else last (i + width) (i + width)
  in
  let stop = last start start in
  String.sub text start (stop - start)

let is_blank text = trim text = ""

(* Per-arm decisions: (error code, wording) on rejection,
   the stored value on acceptance.  Guard order inside
   each production arm is unchanged; only the trim
   alphabet moves from ASCII to Unicode White_Space. *)
let project_name name =
  let trimmed = trim name in
  if trimmed = "" then
    Error (invalid_params_code, "project name must not be empty")
  else Ok trimmed

let max_idempotency_key_bytes = 512

let idempotency_key key =
  if is_blank key then
    Error (invalid_params_code, "idempotencyKey must not be empty")
  else if String.length key > max_idempotency_key_bytes then
    Error
      ( invalid_params_code,
        "idempotencyKey must be at most 512 bytes" )
  else Ok key

let section_name name =
  let trimmed = trim name in
  if trimmed = "" then
    Error (invalid_params_code, "section name must not be empty")
  else Ok trimmed

(* threadSection/update|delete sectionId arm. *)
let section_id_params section_id =
  if is_blank section_id then
    Error (invalid_params_code, "sectionId must not be empty")
  else Ok section_id

(* thread/section/move sectionId arm (invalid_request). *)
let section_id_move section_id =
  if is_blank section_id then
    Error (invalid_request_code, "sectionId must not be empty")
  else Ok section_id

let thread_name name =
  let trimmed = trim name in
  if trimmed = "" then
    Error (invalid_request_code, "thread name must not be empty")
  else Ok trimmed
