(* Completeness deepening round 56 (2026-12-25): diagnostics
   + async-utils + thread-context-ids execution本体, semantic
   1:1 at 52baeae.  Earlier rounds transcribed these as
   shaping over supplied state (Codex_attachment_diagnostics_
   timing section 5 gauge/statm, Codex_call_identity_
   cancellation_backoff watch/or_cancel/backoff verdicts,
   Codex_guardian_reviewer id_by_content); this module
   executes the layer that shaping left out — gauge
   registration-once with guard drop-once and u64 wrap/
   saturating arithmetic, snapshot sorting and every
   process-snapshot platform arm (macOS rusage resident+
   footprint, Linux statm field 2 x page size saturating,
   Windows working set, other empty), watch receiver
   has_changed/pending_completion over a live cell,
   CancellationToken clone sharing, or_cancel race execution,
   backoff with the wrapping u64 -> i32 exponent cast and
   full-u64 saturation, and ThreadContextIds allocation
   (next_item with_suffix v7, next_turn_item bare v7,
   user_input msg_input reuse, next_window v7 text,
   assign_prefix_ids no-op in UUID mode, request_ids OID
   namespace derivation and id_by_content v5) plus the
   ResponseItemId/ContextWindowId spellings they ride on
   (msg_input strip, admitted check, v7-only window parse
   with normalization).  Clock, randomness and OS probes are
   host callbacks with upstream ordering.  Overlap registered
   only: shaping from the modules above, UUIDv5/v7 from
   Codex_encoding_utilities; nothing replaced.  DEMO
   web_search/default tool supply and the permissions bridge
   are untouched.  ococ overlap unchanged. *)

module A = Codex_attachment_diagnostics_timing
module C = Codex_call_identity_cancellation_backoff
module G = Codex_guardian_reviewer
module U = Codex_encoding_utilities

let registry =
  [
    "diag gauge new unregistered zero";
    "diag gauge increment registers once";
    "diag gauge track increments guard lifetime";
    "diag gauge guard drop decrements once";
    "diag gauge guard forget leaks increment";
    "diag gauge decrement saturates zero no register";
    "diag gauge decrement above i64 max";
    "diag gauge increment wraps u64";
    "diag snapshot gauges sorted by name";
    "diag snapshot unregistered gauge absent";
    "diag snapshot values loaded current";
    "diag process macos rusage resident footprint";
    "diag process macos failure empty both none";
    "diag process linux statm field2 pagesize";
    "diag process linux footprint none";
    "diag process linux saturating multiply u64";
    "diag process linux bad statm none";
    "diag process linux page size nonpositive none";
    "diag process windows working set resident";
    "diag process windows failure empty";
    "diag process other platform empty";
    "diag statm split unicode whitespace";
    "diag statm parse u64 full range plus sign";
    "diag statm parse rejects hex underscore negative";
    "async thread stack size 16 mib";
    "async watch unchanged pending kept";
    "async watch changed pending kept";
    "async watch sender dropped pending none";
    "async watch none pending none";
    "async watch mark seen clears changed";
    "async token cancel sticky idempotent";
    "async token clone shares state";
    "async or cancel future first ok";
    "async or cancel token first cancelled";
    "async or cancel already cancelled pending future";
    "async cancel err debug spelling";
    "async backoff attempts zero one initial";
    "async backoff doubles subsequent attempts";
    "async backoff jitter truncates milliseconds";
    "async backoff jitter range exclusive high";
    "async backoff exponent i32 wrap collapses";
    "async backoff u64 saturates max";
    "async backoff negative exponent base truncates";
    "ctx for thread uuid allocator";
    "ctx next item kind suffix v7";
    "ctx next turn item bare v7";
    "ctx user input response msg input uuid";
    "ctx next window v7 text";
    "ctx assign prefix ids noop uuid mode";
    "ctx request ids oid namespace thread string";
    "ctx id by content kind v5 namespace";
    "ctx id by content deterministic content split";
    "ctx response id with suffix spelling";
    "ctx response id admitted check prefix";
    "ctx response id user message strips msg input";
    "ctx response id opaque passthrough";
    "ctx window parse v7 only";
    "ctx window parse normalizes case braces";
    "ctx window validated text parse generated salt";
    "ctx window display text verbatim";
  ]

let registry_count = List.length registry

(* ---------- diagnostics execution ---------- *)

type gauge = A.gauge
type process_snapshot = A.process_snapshot

let gauge_create = A.gauge_create
let gauge_increment = A.gauge_increment
let gauge_decrement = A.gauge_decrement
let gauge_value gauge = gauge.A.g_value
let gauge_registered gauge = gauge.A.g_registered

(* GaugeGuard: increments for its lifetime; Drop decrements
   exactly once (forgetting the guard leaks the increment,
   which the [forgotten] flag models). *)
type gauge_guard = {
  guard_gauge : gauge;
  mutable guard_dropped : bool;
}

let gauge_track gauge =
  gauge_increment gauge;
  { guard_gauge = gauge; guard_dropped = false }

let gauge_guard_drop guard =
  if not guard.guard_dropped then (
    guard.guard_dropped <- true;
    gauge_decrement guard.guard_gauge)

let gauge_guard_forget guard = guard.guard_dropped <- true

(* snapshot(): registered gauges only, sorted by name
   (sort_unstable_by_key; equal names keep no promised
   order), values loaded at snapshot time. *)
let diagnostics_snapshot process = A.diagnostics_snapshot process

let empty_process_snapshot ~pid =
  {
    A.ps_id = pid;
    A.ps_resident_memory_bytes = None;
    A.ps_physical_footprint_bytes = None;
  }

(* macOS: proc_pid_rusage RUSAGE_INFO_V0; any failure is the
   empty snapshot (pid still reported). *)
let macos_process_snapshot ~pid ~rusage =
  match rusage () with
  | Some (resident, footprint) ->
      {
        A.ps_id = pid;
        A.ps_resident_memory_bytes = Some resident;
        A.ps_physical_footprint_bytes = Some footprint;
      }
  | None -> empty_process_snapshot ~pid

(* Linux: page size from sysconf (i64 -> u64, filtered > 0),
   resident pages are statm field index 1. *)
let linux_process_snapshot ~pid ~page_size ~statm =
  A.diagnostics_linux_snapshot ~pid ~page_size ~statm

let linux_page_size_of_sysconf value =
  if value > 0L then Some value else None

(* Windows: K32GetProcessMemoryInfo working set; failure is
   the empty snapshot. *)
let windows_process_snapshot ~pid ~working_set =
  match working_set () with
  | Some resident ->
      {
        A.ps_id = pid;
        A.ps_resident_memory_bytes = Some resident;
        A.ps_physical_footprint_bytes = None;
      }
  | None -> empty_process_snapshot ~pid

let process_snapshot ~target_os ~pid ~rusage ~page_size ~statm
    ~working_set =
  match target_os with
  | "macos" -> macos_process_snapshot ~pid ~rusage
  | "linux" -> linux_process_snapshot ~pid ~page_size ~statm
  | "windows" -> windows_process_snapshot ~pid ~working_set
  | _ -> empty_process_snapshot ~pid

let parse_statm = A.diagnostics_parse_statm
let parse_u64 = A.diagnostics_parse_u64
let split_whitespace = A.diagnostics_split_whitespace

(* ---------- async-utils execution ---------- *)

let thread_stack_size_bytes = C.thread_stack_size_bytes

(* watch channel cell: has_changed is Ok(true/false) while a
   sender lives, Err once every sender dropped. *)
type watch_cell = {
  mutable watch_version : int;
  mutable watch_senders : int;
}

type watch_receiver = {
  receiver_cell : watch_cell;
  mutable receiver_seen : int;
}

let watch_channel () =
  let cell = { watch_version = 0; watch_senders = 1 } in
  (cell, { receiver_cell = cell; receiver_seen = 0 })

let watch_send cell = cell.watch_version <- cell.watch_version + 1

let watch_drop_sender cell =
  if cell.watch_senders > 0 then
    cell.watch_senders <- cell.watch_senders - 1

let watch_has_changed receiver =
  if receiver.receiver_cell.watch_senders = 0 then Error ()
  else Ok (receiver.receiver_cell.watch_version <> receiver.receiver_seen)

let watch_mark_seen receiver =
  receiver.receiver_seen <- receiver.receiver_cell.watch_version

(* pending_completion: keep the receiver only while
   has_changed() is Ok. *)
let pending_completion wait =
  match wait with
  | Some receiver -> (
      match watch_has_changed receiver with
      | Ok _ -> Some receiver
      | Error () -> None)
  | None -> None

(* CancellationToken: clones share the cancelled latch. *)
type cancellation_token = { token_cancelled : bool ref }

let token_new () = { token_cancelled = ref false }
let token_clone token = { token_cancelled = token.token_cancelled }
let token_cancel token = token.token_cancelled := true
let token_is_cancelled token = !(token.token_cancelled)

type cancel_err = C.cancel_err = Cancelled

(* or_cancel race execution: poll the token and the future;
   whichever completes first wins.  An already-cancelled
   token beats a pending future; a ready future in the same
   poll is taken (select branch readiness). *)
(* One select poll: a ready future wins while the token is
   live; a cancelled token beats a pending future (and, in
   this deterministic driving, a future that only becomes
   ready after cancellation).  The runtime re-polls on
   [`Pending]. *)
let or_cancel_step ~token ~poll_future =
  match poll_future () with
  | Some value when not (token_is_cancelled token) -> `Ready (Ok value)
  | _ when token_is_cancelled token -> `Ready (Error Cancelled)
  | _ -> `Pending

let backoff_base_ms = C.backoff_base_ms
let backoff_with_jitter = C.backoff_with_jitter
let backoff_bounds_ms = C.backoff_bounds_ms
let backoff_base_ms_u64 = C.backoff_base_ms_u64
let backoff_with_jitter_u64 = C.backoff_with_jitter_u64
let backoff_exponent_i32 = C.backoff_exponent_i32

(* ---------- thread-context-ids execution ---------- *)

(* ResponseItemId spellings the allocator rides on. *)
let response_id_with_suffix prefix suffix = prefix ^ "_" ^ suffix
let response_id_for_admitted_user_input uuid =
  response_id_with_suffix "msg_input" uuid

let response_id_is_admitted_user_input id =
  String.length id >= 10 && String.sub id 0 10 = "msg_input_"

let response_id_user_message_item_id id =
  if response_id_is_admitted_user_input id then
    String.sub id 10 (String.length id - 10)
  else id

let response_id_from_server value = value

(* ContextWindowId: Text is a UUIDv7 string; parse accepts
   the Uuid spellings (hyphenated, simple, braced, urn) and
   normalizes to lowercase hyphenated, version 7 only. *)
let uuid_parse_normalized value =
  let len = String.length value in
  let inner =
    if len = 38 && value.[0] = '{' && value.[37] = '}' then
      Some (String.sub value 1 36)
    else if
      len = 45
      && String.lowercase_ascii (String.sub value 0 9) = "urn:uuid:"
    then Some (String.sub value 9 36)
    else if len = 36 || len = 32 then Some value
    else None
  in
  match inner with
  | None -> None
  | Some text ->
      let hex = Buffer.create 32 in
      let ok = ref true in
      String.iteri
        (fun index c ->
          if String.length text = 36
             && (index = 8 || index = 13 || index = 18 || index = 23)
          then (if c <> '-' then ok := false)
          else if
            (c >= '0' && c <= '9')
            || (c >= 'a' && c <= 'f')
            || (c >= 'A' && c <= 'F')
          then Buffer.add_char hex (Char.lowercase_ascii c)
          else ok := false)
        text;
      if not !ok || Buffer.length hex <> 32 then None
      else
        let digits = Buffer.contents hex in
        Some
          (String.sub digits 0 8 ^ "-" ^ String.sub digits 8 4 ^ "-"
           ^ String.sub digits 12 4 ^ "-" ^ String.sub digits 16 4
           ^ "-" ^ String.sub digits 20 12)

let uuid_version normalized =
  Char.code normalized.[14] - Char.code '0'

let window_id_parse value =
  match uuid_parse_normalized value with
  | Some normalized when uuid_version normalized = 7 -> Some normalized
  | _ -> None

type window_id =
  | Window_text of string
  | Window_generated of string (* model-facing salt *)

let window_id_allocation = function
  | Window_text _ -> None
  | Window_generated salt -> if salt = "window" then Some salt else None

let window_id_validated = function
  | Window_text text ->
      Option.map (fun parsed -> Window_text parsed) (window_id_parse text)
  | Window_generated _ as generated ->
      Option.map (fun _ -> generated) (window_id_allocation generated)

let window_id_display = function
  | Window_text text -> text
  | Window_generated salt -> salt

(* ThreadContextIds allocator (UUID mode is the only live
   variant).  The v7 supplier is injected so allocation
   order is observable; production passes U.uuid_v7. *)
type thread_context_ids = { next_uuid_v7 : unit -> string }

let for_thread ?(next_uuid_v7 = U.uuid_v7) () = { next_uuid_v7 }

let next_item ids kind =
  response_id_with_suffix kind (ids.next_uuid_v7 ())

let next_turn_item_id ids = ids.next_uuid_v7 ()

let user_input_response_id _ids uuid =
  Some (response_id_for_admitted_user_input uuid)

let next_window ids = Window_text (ids.next_uuid_v7 ())

(* UUID mode assigns no prefix ids and does not advance any
   sequence. *)
let assign_prefix_ids _ids _items = ()

type request_ids = { request_namespace : string }

let request_ids _ids thread_id =
  {
    request_namespace =
      G.request_id_namespace thread_id;
  }

let id_by_content request kind content =
  response_id_with_suffix kind
    (U.uuid_v5 ~namespace:request.request_namespace content)

(* ---------- production agreement ---------- *)

let production_agrees () =
  registry_count = 60
  && thread_stack_size_bytes = 16_777_216
  && (let gauge = gauge_create "r56_gauge" in
      gauge_decrement gauge;
      gauge_value gauge = 0L
      && not (gauge_registered gauge)
      &&
      let guard = gauge_track gauge in
      gauge_value gauge = 1L
      && gauge_registered gauge
      &&
      (gauge_guard_drop guard;
       gauge_guard_drop guard;
       gauge_value gauge = 0L))
  && (let gauge = gauge_create "r56_gauge_big" in
      gauge.A.g_value <- -1L;
      gauge_decrement gauge;
      gauge_value gauge = -2L
      &&
      (gauge.A.g_value <- -1L;
       gauge_increment gauge;
       gauge_value gauge = 0L))
  && parse_statm "100\t+25\n3" = Some 25L
  && parse_statm "100 18446744073709551615 3" = Some (-1L)
  && parse_statm "100 0x19 3" = None
  && parse_statm "100 2_5 3" = None
  && parse_statm "100 -25 3" = None
  && split_whitespace "a\xc2\xa0b\xe3\x80\x80c" = [ "a"; "b"; "c" ]
  && (linux_process_snapshot ~pid:1 ~page_size:(Some 4096L)
        ~statm:"0 18446744073709551615 0")
       .A.ps_resident_memory_bytes
     = Some (-1L)
  && (macos_process_snapshot ~pid:2 ~rusage:(fun () -> None))
       = empty_process_snapshot ~pid:2
  && (windows_process_snapshot ~pid:3
        ~working_set:(fun () -> Some 8192L))
       .A.ps_resident_memory_bytes
     = Some 8192L
  && (let cell, receiver = watch_channel () in
      pending_completion (Some receiver) = Some receiver
      &&
      (watch_send cell;
       watch_has_changed receiver = Ok true
       &&
       (watch_mark_seen receiver;
        watch_has_changed receiver = Ok false
        &&
        (watch_drop_sender cell;
         pending_completion (Some receiver) = None))))
  && (let token = token_new () in
      let clone = token_clone token in
      token_cancel clone;
      token_is_cancelled token
      && or_cancel_step ~token ~poll_future:(fun () -> None)
         = `Ready (Error Cancelled))
  && backoff_base_ms 0 = 200
  && backoff_base_ms 1 = 200
  && backoff_base_ms 2 = 400
  && backoff_base_ms 10 = 102_400
  && backoff_with_jitter 1 0.9 = 180
  && backoff_exponent_i32 2_147_483_649 = -2_147_483_648
  && backoff_base_ms 2_147_483_649 = 0
  && backoff_base_ms_u64 100 = -1L
  && backoff_with_jitter_u64 100 1.05 = -1L
  && (let counter = ref 0 in
      let ids =
        for_thread
          ~next_uuid_v7:(fun () ->
            incr counter;
            Printf.sprintf "00000000-0000-7000-8000-%012d" !counter)
          ()
      in
      next_item ids "msg"
      = "msg_00000000-0000-7000-8000-000000000001"
      && next_turn_item_id ids
         = "00000000-0000-7000-8000-000000000002"
      && user_input_response_id ids "abc" = Some "msg_input_abc"
      && assign_prefix_ids ids [ "x" ] = ()
      && !counter = 2)
  && response_id_user_message_item_id "msg_input_abc" = "abc"
  && response_id_user_message_item_id "msg_abc" = "msg_abc"
  && window_id_parse "{00000000-0000-7000-8000-00000000000A}"
     = Some "00000000-0000-7000-8000-00000000000a"
  && window_id_parse "00000000-0000-4000-8000-00000000000a" = None
  && window_id_parse "0000000000007000800000000000000a"
     = Some "00000000-0000-7000-8000-00000000000a"
  && (let ids = for_thread () in
      let request = request_ids ids "thread-1" in
      id_by_content request "msg" "hello"
      = G.id_by_content ~thread_id:"thread-1" ~kind:"msg" "hello"
      && id_by_content request "msg" "hello"
         <> id_by_content request "msg" "world")
