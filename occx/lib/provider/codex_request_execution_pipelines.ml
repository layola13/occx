(* Live execution wiring semantics, provider side: the ordered
   pipelines that actually drive a request from construction to
   completion, transcribed as executable state machines over
   injected senders. Transcription only (user hard instruction
   to 2026-12-24 07:36 CST): no network, login or dialogue
   testing; nothing here is run against a live backend in this
   round, only compiled. The integrator wires these pipelines
   to the real sqrequest host / one-shot children afterwards.

   Upstream (openai/codex 52baeae):
   - backend-client/src/client.rs + client/{analytics,
     chatgpt_turn_cost,gateway_organization_messages,
     plan_history,profile,rate_limit_resets,statsig,
     task_usage,thread_usage,turn_usage}.rs + types.rs +
     lib.rs: client construction (base-url normalization,
     path style, redirect policy arms), header assembly order,
     exec_request / exec_request_detailed / exec_bootstrap_get
     branch order, every endpoint's method/URL/query/body
     construction and response validation.
   - codex-backend-openapi-models/src/models/*.rs: the
     generated model surface (19 files) as a schema table with
     required / optional / double-option field presence and
     nested model references; PlanType and
     RateLimitReachedKind enum spellings verbatim.
   - login/src/oauth/client.rs exchange order over
     Codex_login_flow presets and Codex_wire_plan post plans;
     feedback/src/{upload,report_upload}.rs send order over
     Codex_sentry_feedback; realtime-webrtc/src/{client,
     session}.rs startup/close order over
     Codex_webrtc_signaling exchanges.

   Reuse (iron rule): the transport engine is ococ sqrequest
   100%. The resident-host driver below mirrors ococ
   lib/provider_transport.ml's multiplexed pool (one host
   process, reader-thread demultiplexing, per-request queues
   with byte backpressure, bounded frame writes, cancel
   frames, host-death failing pending entries, pre-head
   replay through a one-shot spawn, overflow fallback) --
   that pool carries no opencode semantics, only the sqrequest
   frame contract, so it is carried over with codex naming
   (OCCX_SQREQUEST_HOST for the disable switch) and the
   pair-form header frames from Codex_wire_plan so duplicate
   header names survive. Frame codecs, error classification
   and redirect budgets come from Codex_wire_plan; the
   one-shot sender and companion lookup from Codex_transport;
   JSON from Codex_json; URL/percent helpers from Codex_encoding_utilities.
   New code here is only what ococ has no equivalent for:
   backend-client endpoint semantics, the generated-model
   schema, and the three pipeline orderings. *)

module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport
module W = Codex_wire_plan
module B = Codex_backend
module Login = Codex_login_flow
module Sentry = Codex_sentry_feedback
module Rtc = Codex_webrtc_signaling

(* ---------- shared helpers ---------- *)

let starts_with = U.starts_with
let ends_with = U.ends_with

let trim_end_slashes s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '/' do
    decr n
  done;
  String.sub s 0 !n

let header_present headers name =
  List.exists (fun (k, _) -> String.lowercase_ascii k = name) headers

(* HeaderMap insert semantics: a later insert replaces every
   earlier value of the same name (case-insensitive) and the
   entry keeps the position of the first insert in reqwest's
   map only approximately; upstream order is observable only
   through sqrequest's canonical sort, so replacement-in-place
   is the faithful observable rule. *)
let header_insert headers (name, value) =
  let lower = String.lowercase_ascii name in
  if header_present headers lower then
    List.map
      (fun (k, v) ->
        if String.lowercase_ascii k = lower then (name, value) else (k, v))
      headers
  else headers @ [ (name, value) ]

let header_value_valid value =
  (* HeaderValue::from_str: visible ASCII, obs-text and
     horizontal tab; no CR/LF. *)
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if not (code = 9 || (code >= 32 && code <> 127)) then ok := false)
    value;
  !ok

let query_encode pairs =
  pairs
  |> List.map (fun (k, v) -> U.percent_encode k ^ "=" ^ U.percent_encode v)
  |> String.concat "&"

let append_query url pairs =
  match pairs with
  | [] -> url
  | _ -> url ^ "?" ^ query_encode pairs

(* Strict JSON field readers: serde rejects a present field of
   the wrong type; an absent Option field is None, an absent
   required field is an error, a present null for a required
   non-Option field is an error. *)
let field json name = J.get name json

let req_string json name =
  match field json name with
  | Some (J.Str s) -> Ok s
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected a string")
  | None -> Error ("missing field `" ^ name ^ "`")

let opt_string json name =
  match field json name with
  | None | Some J.Null -> Ok None
  | Some (J.Str s) -> Ok (Some s)
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected a string")

let req_bool json name =
  match field json name with
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected a boolean")
  | None -> Error ("missing field `" ^ name ^ "`")

let opt_bool json name =
  match field json name with
  | None | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected a boolean")

let default_bool json name default =
  match field json name with
  | None -> Ok default
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected a boolean")

let req_int64 json name =
  match field json name with
  | Some (J.Num raw) -> (
      match Int64.of_string_opt raw with
      | Some i -> Ok i
      | None -> Error ("invalid type for " ^ name ^ ": expected i64"))
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected i64")
  | None -> Error ("missing field `" ^ name ^ "`")

let opt_int64 json name =
  match field json name with
  | None | Some J.Null -> Ok None
  | Some (J.Num raw) -> (
      match Int64.of_string_opt raw with
      | Some i -> Ok (Some i)
      | None -> Error ("invalid type for " ^ name ^ ": expected i64"))
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected i64")

let opt_float json name =
  match field json name with
  | None | Some J.Null -> Ok None
  | Some (J.Num raw) -> (
      match float_of_string_opt raw with
      | Some f -> Ok (Some f)
      | None -> Error ("invalid type for " ^ name ^ ": expected f64"))
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected f64")

let req_list json name =
  match field json name with
  | Some (J.Arr xs) -> Ok xs
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected a sequence")
  | None -> Error ("missing field `" ^ name ^ "`")

let opt_list json name =
  match field json name with
  | None | Some J.Null -> Ok None
  | Some (J.Arr xs) -> Ok (Some xs)
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected a sequence")

let default_list json name =
  match field json name with
  | None -> Ok []
  | Some (J.Arr xs) -> Ok xs
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected a sequence")

let ( let* ) = Result.bind

let map_result f xs =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | x :: rest -> (
        match f x with Ok y -> go (y :: acc) rest | Error e -> Error e)
  in
  go [] xs

let decode_body body =
  match J.of_string body with
  | Ok json -> Ok json
  | Error e -> Error e

(* ================================================================= *)
(* 1. Resident sqrequest host driver (transport host mode)           *)
(* ================================================================= *)

(* ococ pool constants, unchanged: at most 8 concurrent
   requests on the one host (overflow falls back to a one-off
   spawn), at most 4MiB queued response bytes per request
   before the reader applies backpressure, frame writes
   bounded at 10s (request) and 2s (cancel) so a wedged host
   is killed instead of blocking the requesting thread. *)
let host_pool_enabled () =
  match Sys.getenv_opt "OCCX_SQREQUEST_HOST" with
  | Some ("0" | "false") -> false
  | _ -> true

let host_max_active = 8
let host_queue_cap = 4 * 1024 * 1024
let host_frame_write_timeout_secs = 10.0
let host_cancel_write_timeout_secs = 2.0

type host_item =
  | Host_head_item of int * (string * string) list
  | Host_chunk_item of string
  | Host_end_item
  | Host_failed_item of string * string option

type host_entry = {
  entry_id : int;
  queue : host_item Queue.t;
  mutable queue_bytes : int;
  wake_r : Unix.file_descr;
  wake_w : Unix.file_descr;
  mutable entry_cancelled : bool;
  mutable entry_closed : bool;
  mutable head_seen : bool;
  mutable fetch_error : bool;
  mutable host_died : bool;
}

type host_pool = {
  pool_path : string;
  pool_pid : int;
  pool_stdin_w : Unix.file_descr;
  pool_stdout_r : Unix.file_descr;
  pool_err_fd : Unix.file_descr;
  pool_err_path : string;
  pool_write_mutex : Mutex.t;
  pool_entries : (int, host_entry) Hashtbl.t;
  pool_entries_mutex : Mutex.t;
  pool_queue_cond : Condition.t;
  mutable pool_next_id : int;
  mutable pool_dead : bool;
}

let host_state : host_pool option ref = ref None
let host_state_mutex = Mutex.create ()

(* Bounded write to the host stdin (fd is nonblocking): a
   wedged host must fail the write, never hang the caller. *)
let write_all_bounded fd text timeout_s =
  let deadline = Unix.gettimeofday () +. timeout_s in
  let rec go pos =
    if pos >= String.length text then true
    else
      match
        Unix.write_substring fd text pos (String.length text - pos)
      with
      | n -> go (pos + n)
      | exception Unix.Unix_error (Unix.EAGAIN, _, _) ->
          let remaining = deadline -. Unix.gettimeofday () in
          if remaining <= 0. then false
          else (
            match Unix.select [] [ fd ] [] remaining with
            | _, [], _ -> false
            | _ -> go pos
            | exception Unix.Unix_error (Unix.EINTR, _, _) -> go pos)
      | exception Unix.Unix_error _ -> false
  in
  go 0

(* Enqueue one demultiplexed item and wake its consumer.
   Chunk items apply backpressure at the queue cap; the wait
   is released by the consumer draining, cancelling, or the
   host dying. The wake byte is written under the entries
   mutex so it cannot race the consumer closing the pipe. *)
let host_enqueue pool entry item =
  Mutex.lock pool.pool_entries_mutex;
  (match item with
   | Host_chunk_item text ->
       while
         entry.queue_bytes > host_queue_cap
         && (not entry.entry_cancelled)
         && (not entry.entry_closed) && not pool.pool_dead
       do
         Condition.wait pool.pool_queue_cond pool.pool_entries_mutex
       done;
       entry.queue_bytes <- entry.queue_bytes + String.length text
   | Host_head_item _ | Host_end_item | Host_failed_item _ -> ());
  if (not entry.entry_cancelled) && not entry.entry_closed then begin
    Queue.add item entry.queue;
    (try ignore (Unix.write entry.wake_w (Bytes.of_string "x") 0 1)
     with Unix.Unix_error _ -> ())
  end;
  Mutex.unlock pool.pool_entries_mutex

let host_lookup pool id =
  Mutex.lock pool.pool_entries_mutex;
  let entry = Hashtbl.find_opt pool.pool_entries id in
  Mutex.unlock pool.pool_entries_mutex;
  entry

let host_remove pool entry =
  Mutex.lock pool.pool_entries_mutex;
  Hashtbl.remove pool.pool_entries entry.entry_id;
  Condition.broadcast pool.pool_queue_cond;
  Mutex.unlock pool.pool_entries_mutex

let host_err_tail pool =
  try
    ignore (Unix.lseek pool.pool_err_fd 0 Unix.SEEK_SET);
    let buf = Buffer.create 256 in
    let chunk = Bytes.create 1024 in
    let rec go () =
      match Unix.read pool.pool_err_fd chunk 0 (Bytes.length chunk) with
      | 0 -> Buffer.contents buf
      | n ->
          Buffer.add_subbytes buf chunk 0 n;
          go ()
    in
    String.trim (go ())
  with _ -> ""

(* Host stdout EOF or a protocol break: fail every pending
   request, reap the process, clear the pool so the next
   request starts a fresh host. Requests that never saw a
   head frame are replayed by the caller through a one-off
   spawn (see [host_send_streaming]). *)
let host_died pool =
  Mutex.lock host_state_mutex;
  (match !host_state with
   | Some current when current == pool -> host_state := None
   | _ -> ());
  Mutex.unlock host_state_mutex;
  Mutex.lock pool.pool_entries_mutex;
  let already = pool.pool_dead in
  pool.pool_dead <- true;
  let pending =
    Hashtbl.fold (fun _ entry acc -> entry :: acc) pool.pool_entries []
  in
  Hashtbl.clear pool.pool_entries;
  Condition.broadcast pool.pool_queue_cond;
  Mutex.unlock pool.pool_entries_mutex;
  if not already then begin
    Mutex.lock pool.pool_write_mutex;
    (try Unix.close pool.pool_stdin_w with _ -> ());
    Mutex.unlock pool.pool_write_mutex;
    (try Unix.close pool.pool_stdout_r with _ -> ());
    (try ignore (Unix.waitpid [] pool.pool_pid) with _ -> ());
    let tail = host_err_tail pool in
    (try Unix.close pool.pool_err_fd with _ -> ());
    (try Unix.unlink pool.pool_err_path with _ -> ());
    let message =
      if tail = "" then "sqrequest host exited"
      else "sqrequest host exited: " ^ tail
    in
    List.iter
      (fun entry ->
        entry.host_died <- true;
        host_enqueue pool entry (Host_failed_item (message, None)))
      pending
  end

(* Reader thread: demultiplex head/chunk/end/error frames
   into per-request queues. A chunk frame line is followed
   by exactly len raw bytes; an unparseable line is a
   protocol break and kills the pool. Frames for unknown
   ids (cancelled entries) are dropped after consuming any
   chunk payload, so the stream stays in sync. *)
let host_reader pool =
  let buf = ref "" in
  let pos = ref 0 in
  let refill () =
    let chunk = Bytes.create 65536 in
    match Unix.read pool.pool_stdout_r chunk 0 (Bytes.length chunk) with
    | 0 -> false
    | n ->
        buf :=
          String.sub !buf !pos (String.length !buf - !pos)
          ^ Bytes.sub_string chunk 0 n;
        pos := 0;
        true
  in
  let read_line () =
    let rec go () =
      match String.index_from_opt !buf !pos '\n' with
      | Some i ->
          let line = String.sub !buf !pos (i - !pos) in
          pos := i + 1;
          line
      | None -> if refill () then go () else raise End_of_file
    in
    go ()
  in
  let read_exact n =
    if n < 0 then raise End_of_file;
    let out = Buffer.create (min n 65536) in
    let rec go () =
      let available = String.length !buf - !pos in
      if Buffer.length out >= n then Buffer.contents out
      else if available > 0 then begin
        let take = min available (n - Buffer.length out) in
        Buffer.add_substring out !buf !pos take;
        pos := !pos + take;
        go ()
      end
      else if refill () then go ()
      else raise End_of_file
    in
    go ()
  in
  (try
     while true do
       let line = read_line () in
       match W.parse_host_frame line with
       | Ok (W.Host_head { id; status; headers; _ }) -> (
           match host_lookup pool id with
           | Some entry ->
               entry.head_seen <- true;
               host_enqueue pool entry (Host_head_item (status, headers))
           | None -> ())
       | Ok (W.Host_chunk { id; len }) ->
           let payload = read_exact len in
           (match host_lookup pool id with
            | Some entry -> host_enqueue pool entry (Host_chunk_item payload)
            | None -> ())
       | Ok (W.Host_end { id }) -> (
           match host_lookup pool id with
           | Some entry ->
               host_remove pool entry;
               host_enqueue pool entry Host_end_item
           | None -> ())
       | Ok (W.Host_error { id; message; code }) ->
           let code =
             match code with Some c when c <> "" -> Some c | _ -> None
           in
           (match host_lookup pool id with
            | Some entry ->
                entry.fetch_error <- true;
                host_remove pool entry;
                host_enqueue pool entry (Host_failed_item (message, code))
            | None -> ())
       | Error _ -> raise End_of_file
     done
   with _ -> ());
  host_died pool

let host_start path =
  let stdin_r, stdin_w = Unix.pipe ~cloexec:true () in
  let stdout_r, stdout_w = Unix.pipe ~cloexec:true () in
  let err_path = Filename.temp_file "occx-sqhost-" ".err" in
  let err_fd =
    Unix.openfile err_path [ Unix.O_CLOEXEC; Unix.O_RDWR ] 0o600
  in
  (try Unix.unlink err_path with _ -> ());
  let pid =
    try Unix.create_process path [| path |] stdin_r stdout_w err_fd
    with exn ->
      List.iter
        (fun fd -> try Unix.close fd with _ -> ())
        [ stdin_r; stdin_w; stdout_r; stdout_w; err_fd ];
      raise exn
  in
  Unix.close stdin_r;
  Unix.close stdout_w;
  Unix.set_nonblock stdin_w;
  let pool =
    {
      pool_path = path;
      pool_pid = pid;
      pool_stdin_w = stdin_w;
      pool_stdout_r = stdout_r;
      pool_err_fd = err_fd;
      pool_err_path = err_path;
      pool_write_mutex = Mutex.create ();
      pool_entries = Hashtbl.create 16;
      pool_entries_mutex = Mutex.create ();
      pool_queue_cond = Condition.create ();
      pool_next_id = 1;
      pool_dead = false;
    }
  in
  ignore (Thread.create host_reader pool);
  pool

(* Acquire the resident host for [path], starting it on
   first use. An engine-path change or a dead host retires
   the old pool (killed; its reader fails pending entries,
   whose pre-head requests replay one-shot) and starts a
   fresh one. Spawn failure yields None: the caller falls
   back to a one-off spawn, never to a direct dial. *)
let host_acquire path =
  Mutex.lock host_state_mutex;
  let result =
    match !host_state with
    | Some pool when (not pool.pool_dead) && pool.pool_path = path ->
        Some pool
    | Some pool ->
        host_state := None;
        if not pool.pool_dead then
          (try Unix.kill pool.pool_pid Sys.sigkill with _ -> ());
        (try
           let pool = host_start path in
           host_state := Some pool;
           Some pool
         with _ -> None)
    | None -> (
        try
          let pool = host_start path in
          host_state := Some pool;
          Some pool
        with _ -> None)
  in
  Mutex.unlock host_state_mutex;
  result

(* Headers the host frame must not carry: sqrequest
   synthesizes Host and Content-Length from the URL and the
   body, Expect is never sent, and an empty value would be
   emitted as a bare "name:" line. Everything else,
   duplicates included, crosses in pair form. *)
let host_frame_headers headers =
  List.filter
    (fun (name, value) ->
      value <> ""
      && not
           (List.mem (String.lowercase_ascii name)
              [ "content-length"; "expect"; "host" ]))
    headers

(* Register and dispatch one request. None means the caller
   falls back to a one-off spawn: pool full, host dead, or
   the frame could not be written. A frame that cannot be
   written means the host is wedged; kill it so the reader
   fails pending entries instead of every later request
   queueing behind the same blocked stdin. *)
let host_submit pool ~(redirects : int option) (req : T.http_request) =
  Mutex.lock pool.pool_entries_mutex;
  if pool.pool_dead || Hashtbl.length pool.pool_entries >= host_max_active
  then begin
    Mutex.unlock pool.pool_entries_mutex;
    None
  end
  else begin
    let id = pool.pool_next_id in
    pool.pool_next_id <- id + 1;
    let wake_r, wake_w = Unix.pipe ~cloexec:true () in
    Unix.set_nonblock wake_r;
    Unix.set_nonblock wake_w;
    let entry =
      {
        entry_id = id;
        queue = Queue.create ();
        queue_bytes = 0;
        wake_r;
        wake_w;
        entry_cancelled = false;
        entry_closed = false;
        head_seen = false;
        fetch_error = false;
        host_died = false;
      }
    in
    Hashtbl.add pool.pool_entries id entry;
    Mutex.unlock pool.pool_entries_mutex;
    let frame =
      W.host_stdin_frame ~id
        {
          W.wire_meth = req.T.meth;
          wire_url = req.T.url;
          wire_headers = host_frame_headers req.T.headers;
          wire_body = Option.value req.T.body ~default:"";
          wire_redirects = redirects;
        }
    in
    Mutex.lock pool.pool_write_mutex;
    let written =
      (not pool.pool_dead)
      && write_all_bounded pool.pool_stdin_w frame
           host_frame_write_timeout_secs
    in
    Mutex.unlock pool.pool_write_mutex;
    if not written then
      (try Unix.kill pool.pool_pid Sys.sigkill with _ -> ());
    if written then Some entry
    else begin
      host_remove pool entry;
      Mutex.lock pool.pool_entries_mutex;
      entry.entry_closed <- true;
      Mutex.unlock pool.pool_entries_mutex;
      (try Unix.close wake_r with _ -> ());
      (try Unix.close wake_w with _ -> ());
      None
    end
  end

(* Cancel: mark, unregister (releasing reader backpressure),
   then the cancel frame under the write mutex. The host
   closes the request socket and emits no end/error frame
   for it. A cancel frame that cannot be written kills the
   host, same wedged-host rule as submit. *)
let host_cancel pool entry =
  Mutex.lock pool.pool_entries_mutex;
  entry.entry_cancelled <- true;
  Hashtbl.remove pool.pool_entries entry.entry_id;
  Condition.broadcast pool.pool_queue_cond;
  Mutex.unlock pool.pool_entries_mutex;
  Mutex.lock pool.pool_write_mutex;
  let written =
    pool.pool_dead
    || write_all_bounded pool.pool_stdin_w
         (W.host_cancel_frame ~id:entry.entry_id)
         host_cancel_write_timeout_secs
  in
  Mutex.unlock pool.pool_write_mutex;
  if not written then
    (try Unix.kill pool.pool_pid Sys.sigkill with _ -> ())

let host_finish_entry pool entry =
  host_remove pool entry;
  Mutex.lock pool.pool_entries_mutex;
  let already = entry.entry_closed in
  entry.entry_closed <- true;
  Condition.broadcast pool.pool_queue_cond;
  (* Close inside the entries mutex: host_enqueue writes
     the wake byte under the same mutex after checking
     closed, so the fd cannot be closed and reused between
     its check and its write. *)
  if not already then begin
    (try Unix.close entry.wake_r with _ -> ());
    (try Unix.close entry.wake_w with _ -> ())
  end;
  Mutex.unlock pool.pool_entries_mutex

let host_pop pool entry =
  Mutex.lock pool.pool_entries_mutex;
  let item =
    if Queue.is_empty entry.queue then None
    else begin
      let item = Queue.pop entry.queue in
      (match item with
       | Host_chunk_item text ->
           entry.queue_bytes <- entry.queue_bytes - String.length text;
           Condition.broadcast pool.pool_queue_cond
       | Host_head_item _ | Host_end_item | Host_failed_item _ -> ());
      Some item
    end
  in
  Mutex.unlock pool.pool_entries_mutex;
  item

(* Consume one entry to completion. [on_head] fires once,
   before the first chunk; chunks stream in arrival order.
   The idle deadline mirrors Codex_transport's streaming
   contract: [activity] is the epoch of the last complete
   SSE event (moved by the caller), partial bytes do not
   count, and expiry cancels the host request instead of
   killing the shared host. Outcomes distinguish a failure
   before any head (replayable one-shot: the request may
   never have reached the wire) from a failure after the
   head (never replayed: the peer already answered). *)
type host_outcome =
  | Host_completed of int * (string * string) list
  | Host_failed_before_head of string
  | Host_failed_after_head of string
  | Host_idle_timeout

let host_consume pool entry ~idle_timeout_ms ~activity ~on_head on_chunk =
  let head = ref None in
  let drain_wake () =
    let chunk = Bytes.create 256 in
    try
      while Unix.read entry.wake_r chunk 0 (Bytes.length chunk) > 0 do
        ()
      done
    with Unix.Unix_error _ -> ()
  in
  let rec loop () =
    match host_pop pool entry with
    | Some (Host_head_item (status, headers)) ->
        head := Some (status, headers);
        on_head status headers;
        loop ()
    | Some (Host_chunk_item text) ->
        on_chunk text;
        loop ()
    | Some Host_end_item -> (
        match !head with
        | Some (status, headers) -> Host_completed (status, headers)
        | None -> Host_failed_before_head "sqrequest host ended without head")
    | Some (Host_failed_item (message, code)) ->
        let message =
          match code with
          | Some code when not (starts_with ~prefix:code message) ->
              code ^ ": " ^ message
          | _ -> message
        in
        if entry.head_seen then Host_failed_after_head message
        else Host_failed_before_head message
    | None ->
        let wait =
          match idle_timeout_ms with
          | None -> -1.0
          | Some ms ->
              let deadline = activity () +. (float_of_int ms /. 1000.0) in
              deadline -. Unix.gettimeofday ()
        in
        if wait <> -1.0 && wait <= 0.0 then begin
          host_cancel pool entry;
          Host_idle_timeout
        end
        else begin
          (match Unix.select [ entry.wake_r ] [] [] wait with
           | [], _, _ ->
               host_cancel pool entry;
               Host_idle_timeout
           | _ ->
               drain_wake ();
               loop ()
           | exception Unix.Unix_error (Unix.EINTR, _, _) -> loop ())
        end
  in
  let outcome = loop () in
  host_finish_entry pool entry;
  outcome

(* Dispatch decision, upstream order: the resident host is
   preferred whenever it is enabled and a companion binary
   exists (PSK resumption and connection reuse live inside
   the host; one-shot children start cold). Pool-full, a
   dead host, an unwritable frame, or a failure before any
   head frame replay through exactly one one-shot spawn.
   A failure after the head, and an idle timeout, never
   replay. WebSocket routes never take the host: --ws is a
   separate mode and proxied WS routes are inexpressible
   through it (Codex_wire_plan.ws_route_expressible). *)
type dispatch_mode = Dispatch_host | Dispatch_one_shot | Dispatch_ws

let dispatch_mode ~scheme ~host_enabled ~companion_found =
  match scheme with
  | W.Ws | W.Wss -> Dispatch_ws
  | W.Http | W.Https ->
      if host_enabled && companion_found then Dispatch_host
      else Dispatch_one_shot

let host_send_streaming ~redirects ~idle_timeout_ms ~activity req ~on_head
    on_chunk =
  let one_shot () =
    match idle_timeout_ms with
    | Some ms ->
        T.Sqrequest_transport.send_streaming_idle ~idle_timeout_ms:ms
          ~activity req ~on_head on_chunk
    | None -> (
        match
          T.Sqrequest_transport.send_streaming req (fun chunk ->
              on_chunk chunk)
        with
        | Ok (status, headers) ->
            on_head status headers;
            Ok (status, headers)
        | Error message -> Error (T.Transport_error message))
  in
  if not (host_pool_enabled ()) then one_shot ()
  else
    match T.find_sqrequest () with
    | None -> one_shot ()
    | Some path -> (
        match host_acquire path with
        | None -> one_shot ()
        | Some pool -> (
            match host_submit pool ~redirects req with
            | None -> one_shot ()
            | Some entry -> (
                match
                  host_consume pool entry ~idle_timeout_ms ~activity
                    ~on_head on_chunk
                with
                | Host_completed (status, headers) -> Ok (status, headers)
                | Host_failed_before_head _ -> one_shot ()
                | Host_failed_after_head message ->
                    Error (T.Transport_error message)
                | Host_idle_timeout -> Error T.Idle_timeout)))

(* Buffered send over the same dispatch: collect chunks,
   same replay rule. *)
let host_send ~redirects req =
  let body = Buffer.create 4096 in
  match
    host_send_streaming ~redirects ~idle_timeout_ms:None
      ~activity:(fun () -> Unix.gettimeofday ())
      req
      ~on_head:(fun _ _ -> ())
      (Buffer.add_string body)
  with
  | Ok (status, headers) ->
      Ok { T.status; headers; body = Buffer.contents body }
  | Error T.Idle_timeout -> Error "idle timeout waiting for response"
  | Error (T.Connection_failed message) -> Error message
  | Error (T.Transport_error message) -> Error message

(* ================================================================= *)
(* 2. Cloud backend provider side (backend-client)                   *)
(* ================================================================= *)

(* RequestError (client.rs): Policy keeps the network-policy
   denial distinct; UnexpectedStatus carries method, URL,
   status, content-type, body and the identity error code
   extracted from response debug headers; everything else is
   Other. Display is verbatim. is_unauthorized excludes
   runtime-auth denials (protocol is_runtime_auth_denial:
   a 401 whose body/identity code marks a runtime credential
   denial is not a plain unauthorized). *)
type request_error =
  | Req_policy of string
  | Req_unexpected_status of {
      method_ : string;
      url : string;
      status : int;
      content_type : string;
      body : string;
      identity_error_code : string option;
    }
  | Req_other of string

let request_error_status = function
  | Req_unexpected_status { status; _ } -> Some status
  | Req_policy _ | Req_other _ -> None

let is_runtime_auth_denial ~status ~body ~identity_error_code =
  status = 401
  && (identity_error_code <> None
      || U.contains_substring body "runtime_auth"
      || U.contains_substring body "runtime-auth")

let request_error_is_unauthorized = function
  | Req_unexpected_status { status; body; identity_error_code; _ } ->
      status = 401
      && not (is_runtime_auth_denial ~status ~body ~identity_error_code)
  | Req_policy _ | Req_other _ -> false

let request_error_to_string = function
  | Req_policy denied -> denied
  | Req_unexpected_status { method_; url; status; content_type; body; _ } ->
      Printf.sprintf "%s %s failed: %s; content-type=%s; body=%s" method_
        url (U.http_status_display status) content_type body
  | Req_other message -> message

(* DeleteRequestError: receipt failures contain no request
   data or response body. *)
type delete_request_error =
  | Delete_auth
  | Delete_timeout
  | Delete_transport
  | Delete_unexpected_status of int

type add_credits_nudge_credit_type = Credits | Usage_limit

let add_credits_nudge_credit_type_to_string = function
  | Credits -> "credits"
  | Usage_limit -> "usage_limit"

(* Client construction. with_http normalizes: trim trailing
   slashes, then a bare chatgpt.com / chat.openai.com host
   gains /backend-api so WHAM paths are hit; path style is
   derived from the normalized base. The three constructors
   differ only in pool policy: new (Cloudflare cookies, no
   request logging, redirects followed), new_without_
   redirects (credentials never forwarded to a redirect
   destination), for_config_endpoint (no cookies, no
   redirects, no logging, and the base is remembered as the
   config-server base). *)
type redirect_policy = Follow_redirects | Reject_redirects

type backend_client = {
  base_url : string;
  path_style : B.path_style;
  redirects : redirect_policy;
  cloudflare_cookies : bool;
  request_logging : bool;
  user_agent : string option;
  chatgpt_account_id : string option;
  chatgpt_account_is_fedramp : bool;
  config_server_base_url : string option;
  auth_headers : (string * string) list;
  auth_is_runtime_bound : bool;
  validate_destination : string -> (unit, string) result;
}

let normalize_backend_base_url base_url =
  let base = trim_end_slashes base_url in
  if
    (starts_with ~prefix:"https://chatgpt.com" base
    || starts_with ~prefix:"https://chat.openai.com" base)
    && not (U.contains_substring base "/backend-api")
  then base ^ "/backend-api"
  else base

let backend_client_new ?(auth_headers = []) ?(auth_is_runtime_bound = false)
    ?(validate_destination = fun _ -> Ok ()) base_url =
  let base_url = normalize_backend_base_url base_url in
  {
    base_url;
    path_style = B.path_style_of_base_url base_url;
    redirects = Follow_redirects;
    cloudflare_cookies = true;
    request_logging = false;
    user_agent = None;
    chatgpt_account_id = None;
    chatgpt_account_is_fedramp = false;
    config_server_base_url = None;
    auth_headers;
    auth_is_runtime_bound;
    validate_destination;
  }

let backend_client_new_without_redirects ?auth_headers
    ?auth_is_runtime_bound ?validate_destination base_url =
  {
    (backend_client_new ?auth_headers ?auth_is_runtime_bound
       ?validate_destination base_url)
    with
    redirects = Reject_redirects;
  }

let backend_client_for_config_endpoint ?auth_headers ?auth_is_runtime_bound
    ?validate_destination base_url =
  let client =
    backend_client_new ?auth_headers ?auth_is_runtime_bound
      ?validate_destination base_url
  in
  {
    client with
    redirects = Reject_redirects;
    cloudflare_cookies = false;
    config_server_base_url = Some base_url;
  }

(* from_auth: user agent is the codex user agent, auth comes
   from the captured CodexAuth. The runtime variants resolve
   runtime auth for the URL first (an unsupported backend
   rejects before registration), then ClientAuth::for_auth,
   then construction; the without-redirects arm only swaps
   the constructor. *)
let backend_client_from_auth ~user_agent ~auth_headers base_url =
  {
    (backend_client_new ~auth_headers base_url) with
    user_agent = Some user_agent;
  }

(* with_auth_provider errors on a runtime-bound client;
   with_bearer_token additionally folds FedRAMP routing from
   JWT claims unless this is a custom config server (which
   issues its own OAuth tokens): a data-shaped claims error
   is "Invalid ChatGPT access token claims", any other
   parse failure means an opaque token with no routing
   claims. *)
let backend_with_auth_provider client auth_headers =
  if client.auth_is_runtime_bound then
    Error "cannot replace auth provider on a runtime-bound client"
  else Ok { client with auth_headers }

type bearer_claims = Claims_fedramp of bool | Claims_data_error | Claims_opaque

let backend_with_bearer_token client ~token ~claims =
  let client =
    if client.config_server_base_url = None && token <> "" then
      match claims with
      | Claims_fedramp fedramp ->
          Ok
            {
              client with
              chatgpt_account_is_fedramp =
                client.chatgpt_account_is_fedramp || fedramp;
            }
      | Claims_data_error -> Error "Invalid ChatGPT access token claims"
      | Claims_opaque -> Ok client
    else Ok client
  in
  match client with
  | Error e -> Error e
  | Ok client ->
      backend_with_auth_provider client
        [ ("Authorization", "Bearer " ^ token) ]

let backend_with_user_agent client ua =
  (* An invalid header value is silently dropped. *)
  if header_value_valid ua then { client with user_agent = Some ua }
  else client

let backend_with_chatgpt_account_id client account_id =
  { client with chatgpt_account_id = Some account_id }

let backend_with_fedramp_routing_header client =
  { client with chatgpt_account_is_fedramp = true }

let backend_with_path_style client style = { client with path_style = style }

(* headers_with order: user-agent first (codex-cli fallback),
   then auth resolution + apply_auth_headers over the map,
   then chatgpt-account-id, then X-OpenAI-Fedramp: true,
   then validate_headers. Invalid account-id values are
   skipped, not errors. *)
let chatgpt_account_id_header = "chatgpt-account-id"
let fedramp_header = "X-OpenAI-Fedramp"

let backend_headers_with client initial =
  let headers =
    header_insert initial
      ("User-Agent", Option.value client.user_agent ~default:"codex-cli")
  in
  let headers =
    List.fold_left header_insert headers client.auth_headers
  in
  let headers =
    match client.chatgpt_account_id with
    | Some account_id when header_value_valid account_id ->
        header_insert headers (chatgpt_account_id_header, account_id)
    | _ -> headers
  in
  let headers =
    if client.chatgpt_account_is_fedramp then
      header_insert headers (fedramp_header, "true")
    else headers
  in
  headers

let backend_headers client = backend_headers_with client []

(* The redirect budget each constructor hands sqrequest:
   followed pools get the upstream default of 10, rejecting
   pools get 0 explicitly (silence would follow 20). *)
let backend_redirect_budget client =
  match client.redirects with
  | Follow_redirects -> Some W.upstream_default_max_redirects
  | Reject_redirects -> Some 0

(* exec_request: validate destination, send, read the whole
   body, non-success bails with the Display wording.
   exec_request_detailed: same order, but the identity
   error code is extracted from headers before the body is
   read, and non-success is the typed UnexpectedStatus.
   Transport failures map Policy -> Req_policy, the rest
   -> Req_other with the URL stripped by the sender. *)
type backend_sender =
  T.http_request -> (T.http_response, request_error) result

let backend_default_sender ~redirects req =
  match host_send ~redirects req with
  | Ok resp -> Ok resp
  | Error message -> Error (Req_other message)

let response_content_type headers =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = "content-type" then Some v else None)
    headers
  |> Option.value ~default:""

let identity_error_code_of_headers headers =
  List.find_map
    (fun (k, v) ->
      if String.lowercase_ascii k = "x-error-json" then
        match J.of_string v with
        | Ok json -> J.get_string "auth_error_code" json
        | Error _ -> None
      else None)
    headers

let backend_exec_detailed client ~send req =
  match client.validate_destination req.T.url with
  | Error message -> Error (Req_other message)
  | Ok () -> (
      match send req with
      | Error e -> Error e
      | Ok resp ->
          let content_type = response_content_type resp.T.headers in
          let identity_error_code =
            identity_error_code_of_headers resp.T.headers
          in
          if resp.T.status >= 200 && resp.T.status < 300 then
            Ok (resp.T.body, content_type)
          else
            Error
              (Req_unexpected_status
                 {
                   method_ = req.T.meth;
                   url = req.T.url;
                   status = resp.T.status;
                   content_type;
                   body = resp.T.body;
                   identity_error_code;
                 }))

let backend_exec client ~send req =
  match backend_exec_detailed client ~send req with
  | Ok ok -> Ok ok
  | Error (Req_unexpected_status _ as e) ->
      Error (Req_other (request_error_to_string e))
  | Error e -> Error e

(* exec_bootstrap_get: without system-proxy fallback it is a
   plain detailed GET. With fallback, the complete GET
   (body included) is bounded to 5s to leave room for proxy
   discovery and retry inside the startup budget; only a
   connect/timeout/request route error, or the 5s bound
   expiring, falls through to a second GET under
   RespectSystemProxy with freshly resolved headers. Any
   other outcome (success, status error, policy) returns
   as-is. GETs are safe to retry after a response timeout. *)
let bootstrap_get_timeout_secs = 5.0

type bootstrap_outcome =
  | Bootstrap_return of (string * string, request_error) result
  | Bootstrap_retry_with_system_proxy

let bootstrap_decision ~allows_system_proxy_fallback ~elapsed_secs result =
  if not allows_system_proxy_fallback then Bootstrap_return result
  else
    match result with
    | Error (Req_other message)
      when elapsed_secs >= bootstrap_get_timeout_secs
           || U.contains_substring (String.lowercase_ascii message) "connect"
           || U.contains_substring (String.lowercase_ascii message) "timeout"
           || U.contains_substring (String.lowercase_ascii message) "request"
      ->
        Bootstrap_retry_with_system_proxy
    | _ -> Bootstrap_return result

let backend_bootstrap_get client ~send ~allows_system_proxy_fallback
    ~elapsed url =
  let request () =
    { T.meth = "GET"; url; headers = backend_headers client; body = None }
  in
  if not allows_system_proxy_fallback then
    backend_exec_detailed client ~send (request ())
  else
    let started = Unix.gettimeofday () in
    let first = backend_exec_detailed client ~send (request ()) in
    match
      bootstrap_decision ~allows_system_proxy_fallback
        ~elapsed_secs:(elapsed () -. started) first
    with
    | Bootstrap_return result -> result
    | Bootstrap_retry_with_system_proxy ->
        backend_exec_detailed client ~send (request ())

(* decode_json wording verbatim. *)
let backend_decode_json ~url ~content_type body decode =
  match decode body with
  | Ok value -> Ok value
  | Error e ->
      Error
        (Printf.sprintf "Decode error for %s: %s; content-type=%s; body=%s"
           url e content_type body)

let backend_url_for client suffix =
  B.backend_url client.base_url client.path_style suffix

let backend_prefix client =
  match client.path_style with
  | B.Codex_api -> "api/codex"
  | B.Chatgpt_api -> "wham"

let json_request client ~meth ~url ~extra_headers body =
  {
    T.meth;
    url;
    headers =
      List.fold_left header_insert (backend_headers client) extra_headers;
    body = Some (J.to_string body);
  }

let get_request client ~url ~extra_headers =
  {
    T.meth = "GET";
    url;
    headers =
      List.fold_left header_insert (backend_headers client) extra_headers;
    body = None;
  }

(* --- transcribe_audio: multipart single file field, mime
   to extension table, boundary is a fresh UUID, success
   required ("transcription failed"), body bounded to
   64KiB, {text} decoded. Destination validated before the
   body is built. --- *)
let transcribe_extension = function
  | "audio/wav" -> Ok "wav"
  | "audio/mpeg" -> Ok "mp3"
  | "audio/mp4" -> Ok "m4a"
  | "audio/webm" -> Ok "webm"
  | "audio/ogg" -> Ok "ogg"
  | _ -> Error "unsupported audio format"

let transcribe_max_response_bytes = 64 * 1024

let transcribe_request client ~boundary ~mime ~bytes =
  match transcribe_extension mime with
  | Error e -> Error e
  | Ok extension ->
      let url = client.base_url ^ "/transcribe" in
      (match client.validate_destination url with
       | Error e -> Error e
       | Ok () ->
           let body =
             Printf.sprintf
               "--%s\r\nContent-Disposition: form-data; name=\"file\"; \
                filename=\"audio.%s\"\r\nContent-Type: %s\r\n\r\n"
               boundary extension mime
             ^ bytes
             ^ Printf.sprintf "\r\n--%s--\r\n" boundary
           in
           Ok
             {
               T.meth = "POST";
               url;
               headers =
                 header_insert (backend_headers client)
                   ( "Content-Type",
                     "multipart/form-data; boundary=" ^ boundary );
               body = Some body;
             })

let transcribe_decode ~status body =
  if not (status >= 200 && status < 300) then Error "transcription failed"
  else if String.length body > transcribe_max_response_bytes then
    Error "response body too large"
  else
    match decode_body body with
    | Error e -> Error e
    | Ok json -> req_string json "text"

(* --- record_local_thread_delete_requests: one
   acknowledgment for all eligible threads before local
   deletion. Auth failures (destination or headers) are
   Delete_auth, timeouts Delete_timeout, other transport
   Delete_transport, only 204 is success. --- *)
let delete_requests_body ~thread_ids ~user_id ~account_id =
  J.obj
    [
      ( "events",
        J.arr
          (List.map
             (fun thread_id ->
               J.obj
                 [
                   ("event_type", J.str "codex_local_thread_delete_event");
                   ( "event_params",
                     J.obj
                       [
                         ("thread_id", J.str thread_id);
                         ("user_id", J.str user_id);
                         ("account_id", J.str account_id);
                       ] );
                 ])
             thread_ids) );
    ]

let delete_requests_outcome ~auth_ok ~transport result =
  if not auth_ok then Error Delete_auth
  else
    match (transport, result) with
    | `Timeout, _ -> Error Delete_timeout
    | `Failed, _ -> Error Delete_transport
    | `Responded, Some 204 -> Ok ()
    | `Responded, Some status -> Error (Delete_unexpected_status status)
    | `Responded, None -> Error Delete_transport

(* --- voice settings: query voice_mode=wingman plus
   optional spoken_language; set_voice PATCHes
   feature=voice_name&value=...; errors strip the URL and
   non-success is "HTTP {status}". --- *)
type voice_option = {
  voice : string;
  voice_name : string option;
  voice_description : string option;
  voice_accent : string option;
  voice_preview_url : string option;
}

type voice_settings = { selected : string; voices : voice_option list }

let voice_settings_url client ~spoken_language =
  let query =
    [ ("voice_mode", "wingman") ]
    @ (match spoken_language with
       | Some language -> [ ("spoken_language", language) ]
       | None -> [])
  in
  append_query (client.base_url ^ "/settings/voices") query

let set_voice_url client ~voice =
  append_query
    (client.base_url ^ "/settings/account_user_setting")
    [ ("feature", "voice_name"); ("value", voice) ]

let decode_voice_settings body =
  match decode_body body with
  | Error e -> Error e
  | Ok json ->
      let* selected = req_string json "selected" in
      let* voices = req_list json "voices" in
      let* voices =
        map_result
          (fun v ->
            let* voice = req_string v "voice" in
            let* voice_name = opt_string v "name" in
            let* voice_description = opt_string v "description" in
            let* voice_accent = opt_string v "accent" in
            let* voice_preview_url = opt_string v "preview_url" in
            Ok
              { voice; voice_name; voice_description; voice_accent;
                voice_preview_url })
          voices
      in
      Ok { selected; voices }

(* --- share_feedback: only a workspace-routed direct
   ChatGPT request may share: redirect policy Reject, an
   OpenAI API URL whose path ends /backend-api/codex, no
   query, no fragment; the share URL joins wham/feedback/
   share, the client never follows redirects, only the
   account-routing and residency headers carry over, and
   success is required with no body read. --- *)
let account_routing_header = "x-openai-account-routing-override"
let residency_header = "x-openai-internal-codex-residency"

let share_feedback_url ~redirect_policy ~base_url =
  let trimmed = trim_end_slashes base_url in
  let path_end = "/backend-api/codex" in
  let has_query_or_fragment =
    U.contains_substring trimmed "?" || U.contains_substring trimmed "#"
  in
  if
    redirect_policy = Reject_redirects
    && ends_with ~suffix:path_end trimmed
    && not has_query_or_fragment
  then
    (* Url::join replaces the final path segment. *)
    let parent =
      String.sub trimmed 0 (String.length trimmed - String.length "codex")
    in
    Ok (parent ^ "wham/feedback/share")
  else Error "feedback share requires a workspace-routed backend"

let share_feedback_headers provider_headers =
  List.filter
    (fun (name, _) ->
      let lower = String.lowercase_ascii name in
      lower = account_routing_header || lower = residency_header)
    provider_headers

let share_feedback_body ~report_id ~session_id ~thread_id ~turn_ids =
  J.obj
    [
      ("report_id", J.str report_id);
      ("session_id", J.str session_id);
      ("thread_id", J.str thread_id);
      ("turn_ids", J.arr (List.map J.str turn_ids));
    ]

(* --- accounts/check, profiles/me, config/bundle,
   settings/user, workspace-messages, credits nudge --- *)

type workspace_message_type = Headline | Announcement | Message_unknown

type workspace_message = {
  message_id : string;
  message_type : workspace_message_type;
  message_body : string;
  message_created_at : string option;
  message_archived_at : string option;
}

let decode_workspace_messages body =
  match decode_body body with
  | Error e -> Error e
  | Ok json ->
      let* messages = default_list json "messages" in
      map_result
        (fun m ->
          let* message_id = req_string m "message_id" in
          let* message_type_raw = req_string m "message_type" in
          let* message_body = req_string m "message_body" in
          let* message_created_at = opt_string m "created_at" in
          let* message_archived_at = opt_string m "archived_at" in
          Ok
            {
              message_id;
              message_type =
                (match message_type_raw with
                 | "headline" -> Headline
                 | "announcement" -> Announcement
                 | _ -> Message_unknown);
              message_body;
              message_created_at;
              message_archived_at;
            })
        messages

(* CodexUserSettingsResponse: a missing commit-attribution
   field defaults to disabled. *)
let decode_user_settings body =
  match decode_body body with
  | Error e -> Error e
  | Ok json -> default_bool json "commit_attribution_enabled" false

type token_usage_bucket = { start_date : string; tokens : int64 }

type token_usage_profile = {
  lifetime_tokens : int64 option;
  peak_daily_tokens : int64 option;
  longest_running_turn_sec : int64 option;
  current_streak_days : int64 option;
  longest_streak_days : int64 option;
  daily_usage_buckets : token_usage_bucket list option;
}

let decode_token_usage_stats json =
  let* lifetime_tokens = opt_int64 json "lifetime_tokens" in
  let* peak_daily_tokens = opt_int64 json "peak_daily_tokens" in
  let* longest_running_turn_sec = opt_int64 json "longest_running_turn_sec" in
  let* current_streak_days = opt_int64 json "current_streak_days" in
  let* longest_streak_days = opt_int64 json "longest_streak_days" in
  let* buckets = opt_list json "daily_usage_buckets" in
  let* daily_usage_buckets =
    match buckets with
    | None -> Ok None
    | Some xs ->
        let* decoded =
          map_result
            (fun b ->
              let* start_date = req_string b "start_date" in
              let* tokens = req_int64 b "tokens" in
              Ok { start_date; tokens })
            xs
        in
        Ok (Some decoded)
  in
  Ok
    {
      lifetime_tokens;
      peak_daily_tokens;
      longest_running_turn_sec;
      current_streak_days;
      longest_streak_days;
      daily_usage_buckets;
    }

let decode_token_usage_profile body =
  match decode_body body with
  | Error e -> Error e
  | Ok json -> (
      match field json "stats" with
      | Some stats -> decode_token_usage_stats stats
      | None -> Error "missing field `stats`")

(* config_bundle_url: a custom config server serves
   {base}/codex/config/bundle (one trailing slash stripped);
   otherwise the path-style URL. *)
let config_bundle_url client =
  match client.config_server_base_url with
  | Some base ->
      let base =
        if ends_with ~suffix:"/" base then
          String.sub base 0 (String.length base - 1)
        else base
      in
      base ^ "/codex/config/bundle"
  | None -> backend_url_for client "config/bundle"

let user_settings_request client =
  get_request client
    ~url:(backend_url_for client "settings/user")
    ~extra_headers:[ ("Cache-Control", "no-cache, no-store") ]

let workspace_messages_request client =
  get_request client
    ~url:(backend_url_for client "workspace-messages")
    ~extra_headers:[ ("Cache-Control", "no-store") ]

let add_credits_nudge_request client credit_type =
  json_request client ~meth:"POST"
    ~url:(backend_url_for client "accounts/send_add_credits_nudge_email")
    ~extra_headers:[ ("Content-Type", "application/json") ]
    (J.obj
       [
         ( "credit_type",
           J.str (add_credits_nudge_credit_type_to_string credit_type) );
       ])

(* --- accounts/check decoding (types.rs): list form is a
   complete inventory; the legacy map form may carry a
   duplicate "default" entry, and inventory_complete holds
   only when ordering is duplicate-free, every entry's id
   matches its key (or the key is "default"), no id is
   "default", every id is present as a key and ordered, and
   every ordered id exists. Map accounts are emitted in
   ordering order. A malformed plan_type SKU decodes to
   None without invalidating the entry. --- *)
type account_entry = {
  enable_account_switching : bool option;
  self_serve_business_account_switching_enabled : bool option;
  account_id : string;
  can_access_with_session : bool option;
  sso_connection_name : string option;
  is_deactivated : bool;
  is_fedramp_compliant_workspace : bool;
  plan_type : string option;
  workspace_backend_origin : string option;
  account_routing_override : string option;
  account_name : string option;
  profile_picture_url : string option;
  structure : string;
}

let account_is_government_workspace entry =
  entry.is_fedramp_compliant_workspace
  || entry.workspace_backend_origin = Some "https://gov.chatgpt.com"

let decode_account_fields json ~id ~can_access_with_session
    ~sso_connection_name =
  let* enable_account_switching =
    match opt_bool json "enable_account_switching" with
    | Ok (Some _ as v) -> Ok v
    | Ok None -> opt_bool json "enableAccountSwitching"
    | Error e -> Error e
  in
  let* self_serve =
    opt_bool json "self_serve_business_account_switching_enabled"
  in
  let* is_deactivated = default_bool json "is_deactivated" false in
  let* is_fedramp = default_bool json "is_fedramp_compliant_workspace" false in
  let plan_type =
    match opt_string json "plan_type" with Ok v -> v | Error _ -> None
  in
  let* workspace_backend_origin = opt_string json "workspace_backend_origin" in
  let* account_routing_override = opt_string json "account_routing_override" in
  let* account_name = opt_string json "name" in
  let* profile_picture_url = opt_string json "profile_picture_url" in
  let structure =
    match opt_string json "structure" with
    | Ok (Some s) -> s
    | _ -> ""
  in
  Ok
    {
      enable_account_switching;
      self_serve_business_account_switching_enabled = self_serve;
      account_id = id;
      can_access_with_session;
      sso_connection_name;
      is_deactivated;
      is_fedramp_compliant_workspace = is_fedramp;
      plan_type;
      workspace_backend_origin;
      account_routing_override;
      account_name;
      profile_picture_url;
      structure;
    }

type accounts_check = {
  inventory_complete : bool;
  accounts : account_entry list;
  account_ordering : string list;
  default_account_id : string option;
}

let decode_accounts_check body =
  match decode_body body with
  | Error e -> Error e
  | Ok json ->
      let* ordering_json = default_list json "account_ordering" in
      let* account_ordering =
        map_result
          (function
            | J.Str s -> Ok s
            | _ -> Error "invalid type for account_ordering")
          ordering_json
      in
      let* default_account_id = opt_string json "default_account_id" in
      (match field json "accounts" with
       | None | Some (J.Arr []) ->
           Ok
             {
               inventory_complete = true;
               accounts = [];
               account_ordering;
               default_account_id;
             }
       | Some (J.Arr entries) ->
           let* accounts =
             map_result
               (fun entry ->
                 let* id = req_string entry "id" in
                 let* can_access = opt_bool entry "can_access_with_session" in
                 let* sso = opt_string entry "sso_connection_name" in
                 decode_account_fields entry ~id
                   ~can_access_with_session:can_access
                   ~sso_connection_name:sso)
               entries
           in
           Ok
             {
               inventory_complete = true;
               accounts;
               account_ordering;
               default_account_id;
             }
       | Some (J.Obj pairs) ->
           let entry_id entry =
             match field entry "account" with
             | Some account -> (
                 match opt_string account "account_id" with
                 | Ok v -> v
                 | Error _ -> None)
             | None -> None
           in
           let ordered_set = account_ordering in
           let inventory_complete =
             List.length ordered_set
             = List.length (List.sort_uniq String.compare ordered_set)
             && List.for_all
                  (fun (key, entry) ->
                    match entry_id entry with
                    | None -> false
                    | Some id ->
                        (key = "default" || key = id)
                        && id <> "default"
                        && List.mem_assoc id pairs
                        && List.mem id ordered_set)
                  pairs
             && List.for_all
                  (fun id -> id <> "default" && List.mem_assoc id pairs)
                  account_ordering
           in
           let* accounts =
             map_result
               (fun account_id ->
                 match List.assoc_opt account_id pairs with
                 | None -> Error "missing account entry"
                 | Some entry -> (
                     match field entry "account" with
                     | None -> Error "missing field `account`"
                     | Some account -> (
                         match opt_string account "account_id" with
                         | Ok (Some id) ->
                             let* can_access =
                               opt_bool entry "can_access_with_session"
                             in
                             let* sso =
                               opt_string entry "sso_connection_name"
                             in
                             decode_account_fields account ~id
                               ~can_access_with_session:can_access
                               ~sso_connection_name:sso
                         | _ -> Error "missing account_id")))
               (List.filter
                  (fun id -> List.mem_assoc id pairs)
                  account_ordering)
           in
           Ok
             {
               inventory_complete;
               accounts;
               account_ordering;
               default_account_id;
             }
       | Some _ -> Error "invalid type for accounts")

(* --- rate-limit snapshot mapping (client.rs helpers):
   window_minutes is ceil(seconds/60), non-positive seconds
   yield no window length; credits flatten double-options;
   an unknown spend-control unit drops the individual limit
   but keeps the rest of the snapshot; reached-kind Unknown
   maps to None; plan types map with Edu/Education merged
   and Guest/FreeWorkspace/Quorum/K12/Unknown -> Unknown. --- *)
type rate_limit_window = {
  used_percent : float;
  window_minutes : int64 option;
  resets_at : int64 option;
}

type credits_snapshot = {
  has_credits : bool;
  unlimited : bool;
  balance : string option;
}

type spend_control_limit = {
  unit : string;
  limit : string;
  used : string;
  remaining_percent : int;
  spend_resets_at : int64;
}

type rate_limit_snapshot = {
  limit_id : string option;
  limit_name : string option;
  normal_model_slug : string option;
  primary : rate_limit_window option;
  secondary : rate_limit_window option;
  credits : credits_snapshot option;
  individual_limit : spend_control_limit option;
  spend_control_reached : bool option;
  snapshot_plan_type : string option;
  rate_limit_reached_type : string option;
}

let window_minutes_from_seconds seconds =
  if seconds <= 0 then None
  else Some (Int64.div (Int64.add (Int64.of_int seconds) 59L) 60L)

let map_rate_limit_window json =
  match json with
  | None | Some J.Null -> Ok None
  | Some window ->
      let* used = req_int64 window "used_percent" in
      let* limit_window_seconds =
        req_int64 window "limit_window_seconds"
      in
      let* reset_at = req_int64 window "reset_at" in
      Ok
        (Some
           {
             used_percent = Int64.to_float used;
             window_minutes =
               window_minutes_from_seconds (Int64.to_int limit_window_seconds);
             resets_at = Some reset_at;
           })

let map_credits json =
  match json with
  | None | Some J.Null -> Ok None
  | Some credits ->
      let* has_credits = req_bool credits "has_credits" in
      let* unlimited = req_bool credits "unlimited" in
      let* balance = opt_string credits "balance" in
      Ok (Some { has_credits; unlimited; balance })

let map_individual_limit json =
  match json with
  | None | Some J.Null -> Ok None
  | Some details -> (
      let* unit_raw = opt_string details "unit" in
      match unit_raw with
      | None | Some "credit" | Some "usd" ->
          let* limit = req_string details "limit" in
          let* used = req_string details "used" in
          let* remaining_percent = req_int64 details "remaining_percent" in
          let* reset_at = req_int64 details "reset_at" in
          Ok
            (Some
               {
                 unit =
                   (match unit_raw with Some "usd" -> "usd" | _ -> "credit");
                 limit;
                 used;
                 remaining_percent = Int64.to_int remaining_percent;
                 spend_resets_at = reset_at;
               })
      | Some _ -> Ok None)

let map_plan_type = function
  | "free" -> "free"
  | "go" -> "go"
  | "plus" -> "plus"
  | "pro" -> "pro"
  | "prolite" -> "prolite"
  | "promax" -> "promax"
  | "team" -> "team"
  | "self_serve_business_prolite" -> "self_serve_business_prolite"
  | "self_serve_business_usage_based" -> "self_serve_business_usage_based"
  | "business" -> "business"
  | "ent26" -> "ent26"
  | "hc_consumption" -> "hc_consumption"
  | "law" -> "law"
  | "finserv" -> "finserv"
  | "enterprise_cbp_automation" -> "enterprise_cbp_automation"
  | "enterprise_cbp_usage_based" -> "enterprise_cbp_usage_based"
  | "enterprise" -> "enterprise"
  | "edu" | "education" -> "edu"
  | "edu_plus" -> "edu_plus"
  | "edu_pro" -> "edu_pro"
  | "sci" -> "sci"
  | "sci_plus" -> "sci_plus"
  | _ -> "unknown"

let map_rate_limit_reached_kind = function
  | "rate_limit_reached" -> Some "rate_limit_reached"
  | "workspace_owner_credits_depleted" ->
      Some "workspace_owner_credits_depleted"
  | "workspace_member_credits_depleted" ->
      Some "workspace_member_credits_depleted"
  | "workspace_owner_usage_limit_reached" ->
      Some "workspace_owner_usage_limit_reached"
  | "workspace_member_usage_limit_reached" ->
      Some "workspace_member_usage_limit_reached"
  | _ -> None

let make_rate_limit_snapshot ~limit_id ~limit_name ~rate_limit ~credits
    ~spend_control ~plan_type ~reached_type =
  let* primary, secondary =
    match rate_limit with
    | None | Some J.Null -> Ok (None, None)
    | Some details ->
        let* primary = map_rate_limit_window (field details "primary_window") in
        let* secondary =
          map_rate_limit_window (field details "secondary_window")
        in
        Ok (primary, secondary)
  in
  let spend_control_reached =
    match spend_control with
    | Some details -> (
        match req_bool details "reached" with Ok b -> Some b | Error _ -> None)
    | None -> None
  in
  let* individual_limit =
    match spend_control with
    | Some details -> map_individual_limit (field details "individual_limit")
    | None -> Ok None
  in
  let* credits = map_credits credits in
  Ok
    {
      limit_id;
      limit_name;
      normal_model_slug = None;
      primary;
      secondary;
      credits;
      individual_limit;
      spend_control_reached;
      snapshot_plan_type = plan_type;
      rate_limit_reached_type = reached_type;
    }

let make_additional_rate_limit_snapshot details ~plan_type =
  let* metered_feature = req_string details "metered_feature" in
  let* limit_name = req_string details "limit_name" in
  make_rate_limit_snapshot ~limit_id:(Some metered_feature)
    ~limit_name:(Some limit_name)
    ~rate_limit:(field details "rate_limit") ~credits:None
    ~spend_control:None ~plan_type ~reached_type:None

(* rate_limit_snapshots_from_payload: the primary "codex"
   snapshot first, then additional limits in payload order.
   The reset-credits wrapper additionally appends the
   flattened additional_rate_limits rows (which own the
   normal_model_slug) after the payload's own snapshots,
   and ordinary_usage_allowed is the primary limit's
   allowed flag -- absence is not permission to recover. *)
type rate_limits_with_reset_credits = {
  snapshots : rate_limit_snapshot list;
  ordinary_usage_allowed : bool option;
  reset_credits_available : int64 option;
  usage_account_id : string option;
  usage_user_id : string option;
  rate_limit_upsell : J.t option;
}

let decode_rate_limits_payload json =
  let* plan_raw = req_string json "plan_type" in
  let plan_type = Some (map_plan_type plan_raw) in
  let reached_type =
    match field json "rate_limit_reached_type" with
    | Some reached -> (
        match J.get_string "kind" reached with
        | Some kind -> map_rate_limit_reached_kind kind
        | None -> None)
    | None -> None
  in
  let* primary_snapshot =
    make_rate_limit_snapshot ~limit_id:(Some "codex") ~limit_name:None
      ~rate_limit:(field json "rate_limit") ~credits:(field json "credits")
      ~spend_control:(field json "spend_control") ~plan_type
      ~reached_type
  in
  let* additional = opt_list json "additional_rate_limits" in
  let* additional_snapshots =
    match additional with
    | None -> Ok []
    | Some rows ->
        map_result
          (fun row ->
            let* snapshot =
              make_additional_rate_limit_snapshot row ~plan_type
            in
            let* slug = opt_string row "normal_model_slug" in
            Ok { snapshot with normal_model_slug = slug })
          rows
  in
  let ordinary_usage_allowed =
    match field json "rate_limit" with
    | Some limit -> (
        match req_bool limit "allowed" with Ok b -> Some b | Error _ -> None)
    | None -> None
  in
  let* reset_credits_available =
    match field json "rate_limit_reset_credits" with
    | Some summary -> (
        match req_int64 summary "available_count" with
        | Ok n -> Ok (Some n)
        | Error e -> Error e)
    | None -> Ok None
  in
  let* usage_account_id = opt_string json "account_id" in
  let* usage_user_id = opt_string json "user_id" in
  Ok
    {
      snapshots = primary_snapshot :: additional_snapshots;
      ordinary_usage_allowed;
      reset_credits_available;
      usage_account_id;
      usage_user_id;
      rate_limit_upsell = field json "rate_limit_upsell";
    }

(* get_rate_limits prefers the snapshot whose limit_id is
   "codex", else the first; the payload always yields at
   least the primary snapshot. *)
let preferred_rate_limit_snapshot snapshots =
  match
    List.find_opt (fun s -> s.limit_id = Some "codex") snapshots
  with
  | Some snapshot -> Some snapshot
  | None -> ( match snapshots with first :: _ -> Some first | [] -> None)

(* Usage GET: the luna-reserve opt-in header is sent only
   by clients that can apply Reserve. *)
let rate_limit_status_request client ~supports_luna_reserve =
  get_request client
    ~url:(backend_url_for client "usage")
    ~extra_headers:
      (if supports_luna_reserve then
         [ ("x-openai-codex-luna-reserve", "1") ]
       else [])

type reset_credit_details = {
  credit_id : string;
  reset_type : string;
  credit_status : string;
  granted_at : string;
  expires_at : string option;
  credit_title : string option;
  credit_description : string option;
}

let decode_reset_credits_details body =
  match decode_body body with
  | Error e -> Error e
  | Ok json ->
      let* credits = req_list json "credits" in
      let* available_count = req_int64 json "available_count" in
      let* credits =
        map_result
          (fun c ->
            let* credit_id = req_string c "id" in
            let* reset_type = req_string c "reset_type" in
            let* credit_status = req_string c "status" in
            let* granted_at = req_string c "granted_at" in
            let* expires_at = opt_string c "expires_at" in
            let* credit_title = opt_string c "title" in
            let* credit_description = opt_string c "description" in
            Ok
              {
                credit_id;
                reset_type;
                credit_status;
                granted_at;
                expires_at;
                credit_title;
                credit_description;
              })
          credits
      in
      Ok (credits, available_count)

type consume_reset_credit_code =
  | Consume_reset
  | Consume_nothing_to_reset
  | Consume_no_credit
  | Consume_already_redeemed

let consume_reset_credit_request client ~redeem_request_id ~credit_id =
  let fields =
    [ ("redeem_request_id", J.str redeem_request_id) ]
    @ (match credit_id with
       | Some id -> [ ("credit_id", J.str id) ]
       | None -> [])
  in
  json_request client ~meth:"POST"
    ~url:(backend_url_for client "rate-limit-reset-credits/consume")
    ~extra_headers:[ ("Content-Type", "application/json") ]
    (J.obj fields)

let decode_consume_reset_credit body =
  match decode_body body with
  | Error e -> Error e
  | Ok json ->
      let* code_raw = req_string json "code" in
      let* code =
        match code_raw with
        | "reset" -> Ok Consume_reset
        | "nothing_to_reset" -> Ok Consume_nothing_to_reset
        | "no_credit" -> Ok Consume_no_credit
        | "already_redeemed" -> Ok Consume_already_redeemed
        | other -> Error ("unknown variant `" ^ other ^ "`")
      in
      let windows_reset =
        match req_int64 json "windows_reset" with Ok n -> n | Error _ -> 0L
      in
      Ok (code, windows_reset)

(* --- statsig bootstrap: POST with a 10s timeout, the
   context serializes in declaration order with locale
   present-or-null, the response is camelCase
   {statsigPayload}; a non-success status errors as the
   bare status, a decode failure as the status with the
   context "Could not read the Statsig bootstrap
   response". Destination validated before headers. --- *)
type statsig_context = {
  target_app : string;
  stable_id : string;
  app_version : string;
  locale : string option;
  system_name : string;
  system_version : string;
  window_type : string;
  brand_name : string;
}

let statsig_timeout_secs = 10.0

let statsig_request client context =
  let path =
    match client.path_style with
    | B.Codex_api -> "/api/codex/statsig/bootstrap"
    | B.Chatgpt_api -> "/wham/statsig/bootstrap"
  in
  let url = client.base_url ^ path in
  match client.validate_destination url with
  | Error e -> Error e
  | Ok () ->
      Ok
        (json_request client ~meth:"POST" ~url ~extra_headers:[]
           (J.obj
              [
                ("target_app", J.str context.target_app);
                ("stable_id", J.str context.stable_id);
                ("app_version", J.str context.app_version);
                ( "locale",
                  match context.locale with
                  | Some locale -> J.str locale
                  | None -> J.Null );
                ("system_name", J.str context.system_name);
                ("system_version", J.str context.system_version);
                ("window_type", J.str context.window_type);
                ("brand_name", J.str context.brand_name);
              ]))

let statsig_decode ~status body =
  if not (status >= 200 && status < 300) then
    Error (U.http_status_display status)
  else
    match decode_body body with
    | Ok json -> (
        (* StatsigBootstrapResponse derive: a duplicated
           statsigPayload field is a decode failure, not
           last-wins (round 86). *)
        let duplicated =
          match json with
          | J.Obj fields ->
              List.length
                (List.filter (fun (k, _) -> k = "statsigPayload") fields)
              > 1
          | _ -> false
        in
        match
          if duplicated then Error "duplicate field" else req_string json "statsigPayload"
        with
        | Ok payload -> Ok payload
        | Error _ ->
            Error
              (Printf.sprintf
                 "Could not read the Statsig bootstrap response: %s"
                 (U.http_status_display status)))
    | Error _ ->
        Error
          (Printf.sprintf "Could not read the Statsig bootstrap response: %s"
             (U.http_status_display status))

(* --- gateway organization messages: independent of
   inference auth; requires a configured management
   gateway, Cache-Control no-store, detailed exec. --- *)
type gateway_organization_message = {
  gw_message_id : string;
  gw_message_body : string;
  gw_created_at : int64;
  gw_archived_at : int64 option;
}

let gateway_messages_request client =
  match client.config_server_base_url with
  | None -> Error (Req_other "A management gateway must be configured")
  | Some base ->
      Ok
        (get_request client
           ~url:(trim_end_slashes base ^ "/v1/organization-messages")
           ~extra_headers:[ ("Cache-Control", "no-store") ])

let decode_gateway_messages body =
  match decode_body body with
  | Error e -> Error e
  | Ok json ->
      let* scope_id = req_string json "scope_id" in
      let* messages = req_list json "messages" in
      let* messages =
        map_result
          (fun m ->
            let* gw_message_id = req_string m "message_id" in
            let* gw_message_body = req_string m "message_body" in
            let* gw_created_at = req_int64 m "created_at" in
            let* gw_archived_at = opt_int64 m "archived_at" in
            Ok
              { gw_message_id; gw_message_body; gw_created_at; gw_archived_at })
          messages
      in
      Ok (scope_id, messages)

(* --- plan limit history: seven days, an undeployed route
   (404) is None not an error, approximate defaults true,
   unknown breakdown dimensions decode to Unknown without
   discarding supported rows, used_basis_points null is
   unknown accounting. --- *)
type plan_limit_dimension =
  | Dim_thread_source
  | Dim_turn_trigger
  | Dim_model
  | Dim_surface
  | Dim_unknown

type plan_limit_value = { value_key : string; basis_points : float }

type plan_limit_breakdown = {
  dimension : plan_limit_dimension;
  rows : plan_limit_value list;
}

type plan_limit_period = {
  period_id : string;
  window_minutes : int64;
  period_plan_type : string;
  starts_at : string;
  ends_at : string;
  accounting_complete : bool;
  used_basis_points : float option;
  breakdowns : plan_limit_breakdown list option;
}

type plan_limit_history = {
  data_as_of : string option;
  coverage_start : string option;
  coverage_complete : bool;
  approximate : bool;
  boundary_tolerance_seconds : int64 option;
  periods : plan_limit_period list;
}

let plan_history_url client =
  Printf.sprintf "%s/%s/usage/plan_limit_history?days=7" client.base_url
    (backend_prefix client)

let plan_history_outcome result =
  match result with
  | Error e when request_error_status e = Some 404 -> Ok None
  | Error e -> Error e
  | Ok (body, _) -> (
      match decode_body body with
      | Error _ -> Error (Req_other "Invalid plan history response.")
      | Ok json ->
          let decode =
            let* data_as_of = opt_string json "data_as_of" in
            let* coverage_start = opt_string json "coverage_start" in
            let* coverage_complete = req_bool json "coverage_complete" in
            let* approximate = default_bool json "approximate" true in
            let* boundary_tolerance_seconds =
              opt_int64 json "boundary_tolerance_seconds"
            in
            let* periods_json = req_list json "periods" in
            let* periods =
              map_result
                (fun p ->
                  let* period_id = req_string p "id" in
                  let* window_minutes = req_int64 p "window_minutes" in
                  let* period_plan_type = req_string p "plan_type" in
                  let* starts_at = req_string p "starts_at" in
                  let* ends_at = req_string p "ends_at" in
                  let* accounting_complete =
                    req_bool p "accounting_complete"
                  in
                  let* used_basis_points = opt_float p "used_basis_points" in
                  let* breakdowns_json = opt_list p "breakdowns" in
                  let* breakdowns =
                    match breakdowns_json with
                    | None -> Ok None
                    | Some rows ->
                        let* decoded =
                          map_result
                            (fun b ->
                              let* dimension_raw =
                                req_string b "dimension"
                              in
                              let* rows_json = req_list b "rows" in
                              let* rows =
                                map_result
                                  (fun r ->
                                    let* value_key = req_string r "key" in
                                    let* basis_points =
                                      match opt_float r "basis_points" with
                                      | Ok (Some f) -> Ok f
                                      | Ok None ->
                                          Error "missing field `basis_points`"
                                      | Error e -> Error e
                                    in
                                    Ok { value_key; basis_points })
                                  rows_json
                              in
                              Ok
                                {
                                  dimension =
                                    (match dimension_raw with
                                     | "thread_source" -> Dim_thread_source
                                     | "turn_trigger" -> Dim_turn_trigger
                                     | "model" -> Dim_model
                                     | "surface" -> Dim_surface
                                     | _ -> Dim_unknown);
                                  rows;
                                })
                            rows
                        in
                        Ok (Some decoded)
                  in
                  Ok
                    {
                      period_id;
                      window_minutes;
                      period_plan_type;
                      starts_at;
                      ends_at;
                      accounting_complete;
                      used_basis_points;
                      breakdowns;
                    })
                periods_json
            in
            Ok
              {
                data_as_of;
                coverage_start;
                coverage_complete;
                approximate;
                boundary_tolerance_seconds;
                periods;
              }
          in
          match decode with
          | Ok history -> Ok (Some history)
          | Error _ -> Error (Req_other "Invalid plan history response."))

(* --- account profile: same route as token usage, stats
   flatten the token profile, optional fields retain
   absence, unknown invocation kinds are Unknown. --- *)
type profile_invocation_kind = Invocation_plugin | Invocation_skill | Invocation_unknown

type profile_invocation = {
  invocation_kind : profile_invocation_kind;
  plugin_name : string option;
  skill_name : string option;
  usage_count : int64 option;
}

type account_profile = {
  profile_display_name : string option;
  profile_username : string option;
  profile_present : bool;
  stats_as_of : string option;
  stats_error : string option;
  metadata_present : bool;
  profile_tokens : token_usage_profile;
  fast_mode_usage_percentage : string option;
  most_used_reasoning_effort : string option;
  most_used_reasoning_effort_percentage : string option;
  unique_skills_used : int64 option;
  total_skills_used : int64 option;
  total_threads : int64 option;
  top_invocations : profile_invocation list option;
}

let opt_number_raw json name =
  match field json name with
  | None | Some J.Null -> Ok None
  | Some (J.Num raw) -> Ok (Some raw)
  | Some _ -> Error ("invalid type for " ^ name ^ ": expected a number")

let decode_account_profile body =
  match decode_body body with
  | Error _ -> Error (Req_other "Invalid account profile response.")
  | Ok json ->
      let decode =
        let profile = field json "profile" in
        let* profile_display_name, profile_username, profile_present =
          match profile with
          | None | Some J.Null -> Ok (None, None, false)
          | Some p ->
              let* display_name = opt_string p "display_name" in
              let* username = opt_string p "username" in
              Ok (display_name, username, true)
        in
        let metadata = field json "metadata" in
        let* stats_as_of, stats_error, metadata_present =
          match metadata with
          | None | Some J.Null -> Ok (None, None, false)
          | Some m ->
              let* as_of = opt_string m "stats_as_of" in
              let* error = opt_string m "stats_error" in
              Ok (as_of, error, true)
        in
        let* stats =
          match field json "stats" with
          | Some stats -> Ok stats
          | None -> Error "missing field `stats`"
        in
        let* profile_tokens = decode_token_usage_stats stats in
        let* fast_mode_usage_percentage =
          opt_number_raw stats "fast_mode_usage_percentage"
        in
        let* most_used_reasoning_effort =
          opt_string stats "most_used_reasoning_effort"
        in
        let* most_used_reasoning_effort_percentage =
          opt_number_raw stats "most_used_reasoning_effort_percentage"
        in
        let* unique_skills_used = opt_int64 stats "unique_skills_used" in
        let* total_skills_used = opt_int64 stats "total_skills_used" in
        let* total_threads = opt_int64 stats "total_threads" in
        let* invocations_json = opt_list stats "top_invocations" in
        let* top_invocations =
          match invocations_json with
          | None -> Ok None
          | Some rows ->
              let* decoded =
                map_result
                  (fun inv ->
                    let* kind_raw = req_string inv "type" in
                    let* plugin_name = opt_string inv "plugin_name" in
                    let* skill_name = opt_string inv "skill_name" in
                    let* usage_count = opt_int64 inv "usage_count" in
                    Ok
                      {
                        invocation_kind =
                          (match kind_raw with
                           | "plugin" -> Invocation_plugin
                           | "skill" -> Invocation_skill
                           | _ -> Invocation_unknown);
                        plugin_name;
                        skill_name;
                        usage_count;
                      })
                  rows
              in
              Ok (Some decoded)
        in
        Ok
          {
            profile_display_name;
            profile_username;
            profile_present;
            stats_as_of;
            stats_error;
            metadata_present;
            profile_tokens;
            fast_mode_usage_percentage;
            most_used_reasoning_effort;
            most_used_reasoning_effort_percentage;
            unique_skills_used;
            total_skills_used;
            total_threads;
            top_invocations;
          }
      in
      (match decode with
       | Ok profile -> Ok profile
       | Error _ -> Error (Req_other "Invalid account profile response."))

(* --- account analytics: route per report, query order is
   start_date, end_date, breakdown-or-group_by=day (Credits
   takes no date range at all), workspace_user=true for
   Messages/Plugins/Skills, then the report-specific tail
   (EnterpriseTokens breakdown_by=model + modes=codex +
   modes=work, plugin/skill top limits). A decode failure
   never includes the untyped billing body. --- *)
type analytics_report =
  | Report_usage
  | Report_enterprise_tokens
  | Report_credits
  | Report_workspace_credits
  | Report_enterprise_credits of string
  | Report_messages
  | Report_plugins of int
  | Report_skills of int

let analytics_route = function
  | Report_usage -> "usage/daily-token-usage-breakdown"
  | Report_credits -> "usage/credit-usage-events"
  | Report_workspace_credits | Report_enterprise_tokens ->
      "usage/daily-workspace-user-token-usage-breakdown"
  | Report_enterprise_credits _ -> "usage/daily-workspace-user-credit-usage"
  | Report_messages -> "analytics/daily-workspace-usage-counts"
  | Report_plugins _ -> "analytics/daily-plugin-usage-metrics"
  | Report_skills _ -> "analytics/daily-skill-usage-metrics"

let analytics_url client report ~start_date ~end_date =
  let base =
    Printf.sprintf "%s/%s/%s" client.base_url (backend_prefix client)
      (analytics_route report)
  in
  let query = ref [] in
  let push pair = query := !query @ [ pair ] in
  (match report with
   | Report_credits -> ()
   | Report_enterprise_credits breakdown ->
       push ("start_date", start_date);
       push ("end_date", end_date);
       push ("breakdown", breakdown)
   | _ ->
       push ("start_date", start_date);
       push ("end_date", end_date);
       push ("group_by", "day"));
  (match report with
   | Report_messages | Report_plugins _ | Report_skills _ ->
       push ("workspace_user", "true")
   | _ -> ());
  (match report with
   | Report_enterprise_tokens ->
       push ("breakdown_by", "model");
       push ("modes", "codex");
       push ("modes", "work")
   | Report_plugins limit -> push ("top_plugin_limit", string_of_int limit)
   | Report_skills limit -> push ("top_skill_limit", string_of_int limit)
   | _ -> ());
  append_query base !query

(* Response contract per report: Usage, EnterpriseTokens
   and WorkspaceCredits all decode the daily product-surface
   shape; the rest have their own. *)
let analytics_response_model = function
  | Report_usage | Report_enterprise_tokens | Report_workspace_credits ->
      "DailyProductSurfaceUsageResponse"
  | Report_credits -> "CreditUsageEventsResponse"
  | Report_enterprise_credits _ -> "CurrentUserCreditUsageResponse"
  | Report_messages -> "DailyWorkspaceUsageCountResponse"
  | Report_plugins _ -> "PluginUsageMetricsResponse"
  | Report_skills _ -> "DailySkillUsageMetricsResponse"

(* --- ChatGPT turn costs: BTreeMap thread order (sorted),
   include_settled_response_ids always true, a missing
   native_usage_usd_micros defaults to Some 0 (older
   backends) while an explicit null means unavailable, and
   the visible total needs both parts non-negative with a
   checked add. --- *)
type chatgpt_turn_cost = {
  cost_turn_id : string;
  cost_model : string option;
  estimated_usage_usd_micros : int64 option;
  native_usage_usd_micros : int64 option;
  settled_response_ids : string list option;
}

let visible_total_usd_micros cost =
  match (cost.estimated_usage_usd_micros, cost.native_usage_usd_micros) with
  | Some converted, Some native when converted >= 0L && native >= 0L ->
      let sum = Int64.add converted native in
      if sum < converted then None else Some sum
  | _ -> None

let chatgpt_turn_costs_request client threads =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) threads
  in
  json_request client ~meth:"POST"
    ~url:(backend_url_for client "usage/thread-estimates/query")
    ~extra_headers:[]
    (J.obj
       [
         ( "threads",
           J.arr
             (List.map
                (fun (thread_id, turn_ids) ->
                  J.obj
                    [
                      ("thread_id", J.str thread_id);
                      ("turn_ids", J.arr (List.map J.str turn_ids));
                    ])
                sorted) );
         ("include_settled_response_ids", J.bool true);
       ])

let decode_chatgpt_turn_costs body =
  match decode_body body with
  | Error e -> Error e
  | Ok json ->
      let* threads = req_list json "threads" in
      map_result
        (fun thread ->
          let* thread_id = req_string thread "thread_id" in
          let* turns = req_list thread "turns" in
          let* turns =
            map_result
              (fun turn ->
                let* cost_turn_id = req_string turn "turn_id" in
                let* cost_model = opt_string turn "model" in
                let* estimated_usage_usd_micros =
                  opt_int64 turn "estimated_usage_usd_micros"
                in
                let* native_usage_usd_micros =
                  match field turn "native_usage_usd_micros" with
                  | None -> Ok (Some 0L)
                  | Some J.Null -> Ok None
                  | Some _ -> opt_int64 turn "native_usage_usd_micros"
                in
                let* settled = opt_list turn "settled_response_ids" in
                let* settled_response_ids =
                  match settled with
                  | None -> Ok None
                  | Some ids ->
                      let* decoded =
                        map_result
                          (function
                            | J.Str s -> Ok s
                            | _ -> Error "invalid settled_response_ids")
                          ids
                      in
                      Ok (Some decoded)
                in
                Ok
                  {
                    cost_turn_id;
                    cost_model;
                    estimated_usage_usd_micros;
                    native_usage_usd_micros;
                    settled_response_ids;
                  })
              turns
          in
          Ok (thread_id, turns))
        threads

(* --- thread usage: 1-100 distinct ids validated before
   any HTTP, unrequested or duplicate response rows are an
   error, rows without an estimate are omitted (unavailable
   is not zero), groups default empty. --- *)
type thread_usage_group = {
  group_model : string option;
  group_reasoning_effort : string option;
  group_speed : string option;
  group_estimated_usage_credits_micros : int64;
  group_native_usage_usd_micros : int64 option;
  net_new_input_tokens : int64 option;
  cached_input_tokens : int64 option;
  input_tokens : int64 option;
  output_tokens : int64 option;
  total_tokens : int64 option;
}

type thread_usage = {
  usage_thread_id : string;
  estimated_usage_credits_micros : int64;
  estimated_usage_usd_micros : int64 option;
  usage_native_usage_usd_micros : int64 option;
  usage_groups : thread_usage_group list;
}

let validate_thread_usage_request thread_ids =
  let distinct = List.sort_uniq String.compare thread_ids in
  if
    thread_ids = [] || List.length thread_ids > 100
    || List.length distinct <> List.length thread_ids
  then Error (Req_other "expected 1–100 distinct thread IDs")
  else Ok ()

let thread_usage_request client thread_ids =
  json_request client ~meth:"POST"
    ~url:(backend_url_for client "usage/thread_usage/query")
    ~extra_headers:[ ("Content-Type", "application/json") ]
    (J.obj [ ("thread_ids", J.arr (List.map J.str thread_ids)) ])

let decode_thread_usage ~requested body =
  match decode_body body with
  | Error _ -> Error (Req_other "Invalid thread usage response.")
  | Ok json -> (
      let decode =
        let* threads = req_list json "threads" in
        let seen = ref [] in
        let* rows =
          map_result
            (fun row ->
              let* usage_thread_id = req_string row "thread_id" in
              if
                (not (List.mem usage_thread_id requested))
                || List.mem usage_thread_id !seen
              then Error "unexpected"
              else begin
                seen := usage_thread_id :: !seen;
                let* estimate =
                  opt_int64 row "estimated_usage_credits_micros"
                in
                let* estimated_usage_usd_micros =
                  opt_int64 row "estimated_usage_usd_micros"
                in
                let* usage_native_usage_usd_micros =
                  opt_int64 row "native_usage_usd_micros"
                in
                let* groups_json = opt_list row "groups" in
                let* usage_groups =
                  match groups_json with
                  | None -> Ok []
                  | Some groups ->
                      map_result
                        (fun g ->
                          let* group_model = opt_string g "model" in
                          let* group_reasoning_effort =
                            opt_string g "reasoning_effort"
                          in
                          let* group_speed = opt_string g "speed" in
                          let* group_estimated =
                            req_int64 g "estimated_usage_credits_micros"
                          in
                          let* group_native =
                            opt_int64 g "native_usage_usd_micros"
                          in
                          let* net_new = opt_int64 g "net_new_input_tokens" in
                          let* cached = opt_int64 g "cached_input_tokens" in
                          let* input = opt_int64 g "input_tokens" in
                          let* output = opt_int64 g "output_tokens" in
                          let* total = opt_int64 g "total_tokens" in
                          Ok
                            {
                              group_model;
                              group_reasoning_effort;
                              group_speed;
                              group_estimated_usage_credits_micros =
                                group_estimated;
                              group_native_usage_usd_micros = group_native;
                              net_new_input_tokens = net_new;
                              cached_input_tokens = cached;
                              input_tokens = input;
                              output_tokens = output;
                              total_tokens = total;
                            })
                        groups
                in
                Ok
                  (match estimate with
                   | None -> None
                   | Some estimated_usage_credits_micros ->
                       Some
                         {
                           usage_thread_id;
                           estimated_usage_credits_micros;
                           estimated_usage_usd_micros;
                           usage_native_usage_usd_micros;
                           usage_groups;
                         })
              end)
            threads
        in
        Ok (List.filter_map (fun row -> row) rows)
      in
      match decode with
      | Ok rows -> Ok rows
      | Error "unexpected" ->
          Error (Req_other "thread usage returned unexpected threads")
      | Error _ -> Error (Req_other "Invalid thread usage response."))

let get_thread_usage_outcome ~thread_id rows =
  match List.find_opt (fun r -> r.usage_thread_id = thread_id) rows with
  | Some row -> Ok row
  | None ->
      Error (Req_other "thread usage response omitted requested thread")

(* --- task usage: at most 100 disjoint tasks and 1,000
   thread ids, every id non-blank after trim and at most
   512 bytes, validated before HTTP; response rows must be
   requested roots without duplicates and percentages
   finite. TaskCredits is a decimal string keeping every
   backend digit, ordered by sign, power, then digits. --- *)
type task_usage_thread = {
  task_thread_id : string;
  task_created_at : string option;
  descendant_thread_ids : string list;
}

let validate_task_usage_request threads =
  let ids = ref [] in
  let invalid =
    threads = [] || List.length threads > 100
    || List.exists
         (fun thread ->
           List.exists
             (fun id ->
               String.trim id = "" || String.length id > 512
               || List.mem id !ids
               || (ids := id :: !ids; false))
             (thread.task_thread_id :: thread.descendant_thread_ids))
         threads
    || List.length !ids > 1000
  in
  if invalid then
    Error
      (Req_other "Expected at most 100 disjoint tasks and 1,000 thread IDs.")
  else Ok ()

let task_usage_request client threads =
  json_request client ~meth:"POST"
    ~url:
      (Printf.sprintf "%s/%s/usage/thread_usage/query_v2" client.base_url
         (backend_prefix client))
    ~extra_headers:[]
    (J.obj
       [
         ( "threads",
           J.arr
             (List.map
                (fun thread ->
                  J.obj
                    [
                      ("thread_id", J.str thread.task_thread_id);
                      ( "created_at",
                        match thread.task_created_at with
                        | Some created -> J.str created
                        | None -> J.Null );
                      ( "descendant_thread_ids",
                        J.arr (List.map J.str thread.descendant_thread_ids) );
                    ])
                threads) );
       ])

let task_credits_valid value =
  let mantissa, exponent =
    match String.index_opt value 'e' with
    | Some i ->
        ( String.sub value 0 i,
          String.sub value (i + 1) (String.length value - i - 1) )
    | None -> (
        match String.index_opt value 'E' with
        | Some i ->
            ( String.sub value 0 i,
              String.sub value (i + 1) (String.length value - i - 1) )
        | None -> (value, "0"))
  in
  let unsigned =
    let s = ref mantissa in
    while
      String.length !s > 0 && (!s.[0] = '-' || !s.[0] = '+')
    do
      s := String.sub !s 1 (String.length !s - 1)
    done;
    !s
  in
  String.length value <= 128 && unsigned <> ""
  && (let has_digit = ref false in
      String.iter
        (fun c -> if c >= '0' && c <= '9' then has_digit := true)
        unsigned;
      !has_digit)
  && (let ok = ref true in
      String.iter
        (fun c ->
          if not ((c >= '0' && c <= '9') || c = '.') then ok := false)
        unsigned;
      !ok)
  && float_of_string_opt value <> None
  && int_of_string_opt exponent <> None

let task_credits_parts value =
  let mantissa, exponent =
    let split_at c =
      match String.index_opt value c with
      | Some i ->
          Some
            ( String.sub value 0 i,
              String.sub value (i + 1) (String.length value - i - 1) )
      | None -> None
    in
    match split_at 'e' with
    | Some pair -> pair
    | None -> (
        match split_at 'E' with Some pair -> pair | None -> (value, "0"))
  in
  let negative = String.length mantissa > 0 && mantissa.[0] = '-' in
  let unsigned =
    let s = ref mantissa in
    while String.length !s > 0 && (!s.[0] = '-' || !s.[0] = '+') do
      s := String.sub !s 1 (String.length !s - 1)
    done;
    !s
  in
  let fraction =
    match String.index_opt unsigned '.' with
    | Some i -> String.length unsigned - i - 1
    | None -> 0
  in
  let digits =
    let buf = Buffer.create (String.length unsigned) in
    String.iter (fun c -> if c <> '.' then Buffer.add_char buf c) unsigned;
    Buffer.contents buf
  in
  let digits =
    let i = ref 0 in
    while !i < String.length digits && digits.[!i] = '0' do
      incr i
    done;
    String.sub digits !i (String.length digits - !i)
  in
  let exponent_value =
    match int_of_string_opt exponent with Some n -> n | None -> 0
  in
  let power = exponent_value - fraction + String.length digits in
  (negative && digits <> "", power, digits)

let task_credits_compare a b =
  let negative, power, digits = task_credits_parts a in
  let other_negative, other_power, other_digits = task_credits_parts b in
  let magnitude =
    match (digits = "", other_digits = "") with
    | true, true -> 0
    | true, false -> -1
    | false, true -> 1
    | false, false ->
        if power <> other_power then compare power other_power
        else
          let width = max (String.length digits) (String.length other_digits) in
          let pad s = s ^ String.make (width - String.length s) '0' in
          String.compare (pad digits) (pad other_digits)
  in
  if negative <> other_negative then compare other_negative negative
  else if negative then -magnitude
  else magnitude

type task_usage_status = Task_available | Task_partial | Task_unavailable

type task_usage_amounts = {
  five_hour_limit_percent : float option;
  weekly_limit_percent : float option;
  balance_usage_credits : string option;
}

type task_usage_group = {
  product_experience : string option;
  task_group_model : string option;
  task_group_reasoning_effort : string option;
  task_group_speed : string option;
  group_amounts : task_usage_amounts;
}

type task_usage = {
  task_usage_thread_id : string;
  data_status : task_usage_status;
  usage_source : string;
  amounts : task_usage_amounts;
  task_groups : task_usage_group list;
}

let decode_task_amounts json =
  let percentage name =
    match opt_float json name with
    | Ok (Some f) when f <> f || f = infinity || f = neg_infinity ->
        Error "Invalid task percentage."
    | other -> other
  in
  let* five_hour_limit_percent = percentage "five_hour_limit_percent" in
  let* weekly_limit_percent = percentage "weekly_limit_percent" in
  let* balance_usage_credits = opt_string json "balance_usage_credits" in
  (match balance_usage_credits with
   | Some credits when not (task_credits_valid credits) ->
       Error "Invalid decimal credits."
   | _ -> Ok ())
  |> Result.map (fun () ->
         { five_hour_limit_percent; weekly_limit_percent; balance_usage_credits })

let decode_task_usage ~roots body =
  match decode_body body with
  | Error _ -> Error (Req_other "Invalid task usage response.")
  | Ok json -> (
      let decode =
        let* data_as_of = opt_string json "data_as_of" in
        let* threads = req_list json "threads" in
        let seen = ref [] in
        let* decoded =
          map_result
            (fun thread ->
              let* task_usage_thread_id = req_string thread "thread_id" in
              if
                (not (List.mem task_usage_thread_id roots))
                || List.mem task_usage_thread_id !seen
              then Error "invalid"
              else begin
                seen := task_usage_thread_id :: !seen;
                let* status_raw = req_string thread "data_status" in
                let* data_status =
                  match status_raw with
                  | "available" -> Ok Task_available
                  | "partial" -> Ok Task_partial
                  | "unavailable" -> Ok Task_unavailable
                  | other -> Error ("unknown variant `" ^ other ^ "`")
                in
                let* usage_source = req_string thread "usage_source" in
                let* amounts = decode_task_amounts thread in
                let* groups_json = req_list thread "groups" in
                let* task_groups =
                  map_result
                    (fun g ->
                      let* product_experience =
                        opt_string g "product_experience"
                      in
                      let* task_group_model = opt_string g "model" in
                      let* task_group_reasoning_effort =
                        opt_string g "reasoning_effort"
                      in
                      let* task_group_speed = opt_string g "speed" in
                      let* group_amounts = decode_task_amounts g in
                      Ok
                        {
                          product_experience;
                          task_group_model;
                          task_group_reasoning_effort;
                          task_group_speed;
                          group_amounts;
                        })
                    groups_json
                in
                let finite amounts =
                  List.for_all
                    (function
                      | None -> true
                      | Some f -> f = f && f <> infinity && f <> neg_infinity)
                    [
                      amounts.five_hour_limit_percent;
                      amounts.weekly_limit_percent;
                    ]
                in
                if
                  not
                    (finite amounts
                    && List.for_all
                         (fun g -> finite g.group_amounts)
                         task_groups)
                then Error "invalid"
                else
                  Ok
                    {
                      task_usage_thread_id;
                      data_status;
                      usage_source;
                      amounts;
                      task_groups;
                    }
              end)
            threads
        in
        Ok (data_as_of, decoded)
      in
      match decode with
      | Ok result -> Ok result
      | Error _ -> Error (Req_other "Invalid task usage response."))

(* --- API-key turn costs: chatgpt hosts remap to the api
   host (staging likewise), path is replaced wholesale and
   query/fragment cleared; only organization/project scope
   headers carry over from the provider, and client auth
   applies after them. --- *)
let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"

let api_key_turn_costs_url base_url =
  let host_of url =
    match String.index_opt url '/' with
    | _ -> (
        let rest =
          match U.contains_substring url "://" with
          | true ->
              let i = ref 0 in
              while
                !i + 2 < String.length url
                && String.sub url !i 3 <> "://"
              do
                incr i
              done;
              String.sub url (!i + 3) (String.length url - !i - 3)
          | false -> url
        in
        match String.index_opt rest '/' with
        | Some i -> String.sub rest 0 i
        | None -> rest)
  in
  let scheme =
    if starts_with ~prefix:"https://" base_url then "https://"
    else if starts_with ~prefix:"http://" base_url then "http://"
    else ""
  in
  let host = host_of base_url in
  let analytics_host =
    match host with
    | "chatgpt.com" | "chat.openai.com" -> "api.chatgpt.com"
    | "chatgpt-staging.com" -> "api.chatgpt-staging.com"
    | other -> other
  in
  scheme ^ analytics_host ^ "/v1/analytics/codex/turn-costs"

let provider_scope_headers provider_headers =
  List.filter
    (fun (name, _) ->
      let lower = String.lowercase_ascii name in
      lower = openai_organization_header || lower = openai_project_header)
    provider_headers

type api_key_turn_cost_status = Cost_pending | Cost_priced

type api_key_response_cost = { response_id : string; total_usd : string }

type api_key_turn_cost = {
  api_turn_id : string;
  cost_status : api_key_turn_cost_status;
  cost_total_usd : string option;
  event_count : int64 option;
  responses : api_key_response_cost list option;
  api_cost_model : string option;
  api_cost_speed : string option;
  api_cost_reasoning_effort : string option;
}

let api_key_turn_costs_request client ~url ~turn_ids ~provider_headers =
  {
    T.meth = "POST";
    url;
    headers =
      header_insert
        (backend_headers_with client provider_headers)
        ("Content-Type", "application/json");
    body =
      Some
        (J.to_string
           (J.obj [ ("turn_ids", J.arr (List.map J.str turn_ids)) ]));
  }

let decode_api_key_turn_costs body =
  match decode_body body with
  | Error e -> Error e
  | Ok json ->
      let* turns = req_list json "turns" in
      map_result
        (fun turn ->
          let* api_turn_id = req_string turn "turn_id" in
          let* status_raw = req_string turn "status" in
          let* cost_status =
            match status_raw with
            | "pending" -> Ok Cost_pending
            | "priced" -> Ok Cost_priced
            | other -> Error ("unknown variant `" ^ other ^ "`")
          in
          let* cost_total_usd = opt_string turn "total_usd" in
          let* event_count = opt_int64 turn "event_count" in
          let* responses_json = opt_list turn "responses" in
          let* responses =
            match responses_json with
            | None -> Ok None
            | Some rows ->
                let* decoded =
                  map_result
                    (fun r ->
                      let* response_id = req_string r "response_id" in
                      let* total_usd = req_string r "total_usd" in
                      Ok { response_id; total_usd })
                    rows
                in
                Ok (Some decoded)
          in
          let* api_cost_model = opt_string turn "model" in
          let* api_cost_speed = opt_string turn "speed" in
          let* api_cost_reasoning_effort = opt_string turn "reasoning_effort" in
          Ok
            {
              api_turn_id;
              cost_status;
              cost_total_usd;
              event_count;
              responses;
              api_cost_model;
              api_cost_speed;
              api_cost_reasoning_effort;
            })
        turns

(* ================================================================= *)
(* 3. codex-backend-openapi-models schema                            *)
(* ================================================================= *)

(* Generated-model surface as a schema table, transcribed
   field by field from models/*.rs: presence is Required,
   Optional (Option<T>: absent or null), or Double_option
   (Option<Option<T>> with double_option serde: absent,
   null, and present are three distinct states); kind is
   the scalar/container/model type. Validation below is
   serde's: required fields must be present and non-null
   (unless the kind itself is a model with all-optional
   fields, still an object), present fields must match
   their kind, unknown fields are ignored, and enum fields
   accept their spellings plus the #[serde(other)] arm. *)
type field_presence = Required | Optional | Double_option

type field_kind =
  | Kind_string
  | Kind_bool
  | Kind_int
  | Kind_float
  | Kind_value
  | Kind_list of field_kind
  | Kind_map of field_kind
  | Kind_model of string
  | Kind_plan_type
  | Kind_reached_kind

type model_field = {
  field_name : string;
  presence : field_presence;
  kind : field_kind;
}

type model_schema = { model_name : string; model_fields : model_field list }

(* additional_rate_limit_details.rs *)
let schema_AdditionalRateLimitDetails = { model_name = "AdditionalRateLimitDetails"; model_fields = [
  { field_name = "limit_name"; presence = Required; kind = Kind_string };
  { field_name = "metered_feature"; presence = Required; kind = Kind_string };
] }

(* analytics.rs *)
let schema_ActiveUsersSummary = { model_name = "ActiveUsersSummary"; model_fields = [
  { field_name = "total_users"; presence = Required; kind = Kind_int };
  { field_name = "clients"; presence = Required; kind = (Kind_list (Kind_model "ClientActiveUsersCount")) };
] }

(* analytics.rs *)
let schema_ClientActiveUsersCount = { model_name = "ClientActiveUsersCount"; model_fields = [
  { field_name = "client_id"; presence = Required; kind = Kind_string };
] }

(* analytics.rs *)
let schema_ClientWorkspaceUsageCount = { model_name = "ClientWorkspaceUsageCount"; model_fields = [
  { field_name = "client_id"; presence = Required; kind = Kind_string };
  { field_name = "users"; presence = Required; kind = Kind_int };
  { field_name = "threads"; presence = Required; kind = Kind_int };
  { field_name = "turns"; presence = Required; kind = Kind_int };
  { field_name = "credits"; presence = Required; kind = Kind_float };
  { field_name = "cost_usd"; presence = Optional; kind = Kind_string };
  { field_name = "on_demand_credits"; presence = Optional; kind = Kind_float };
  { field_name = "uncached_text_input_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "cached_text_input_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "text_output_tokens"; presence = Optional; kind = Kind_int };
] }

(* analytics.rs *)
let schema_ConsumptionUsageGroup = { model_name = "ConsumptionUsageGroup"; model_fields = [
  { field_name = "dimensions"; presence = Required; kind = (Kind_map Kind_string) };
  { field_name = "is_other"; presence = Optional; kind = Kind_bool };
  { field_name = "credits"; presence = Required; kind = Kind_float };
  { field_name = "on_demand_credits"; presence = Optional; kind = Kind_float };
  { field_name = "uncached_text_input_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "cached_text_input_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "text_output_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "text_total_tokens"; presence = Optional; kind = Kind_int };
] }

(* analytics.rs *)
let schema_CreditUsageEventBySurface = { model_name = "CreditUsageEventBySurface"; model_fields = [
  { field_name = "date"; presence = Required; kind = Kind_string };
  { field_name = "product_surface"; presence = Required; kind = Kind_string };
  { field_name = "credit_amount"; presence = Required; kind = Kind_float };
] }

(* analytics.rs *)
let schema_CreditUsageEventsResponse = { model_name = "CreditUsageEventsResponse"; model_fields = [
] }

(* analytics.rs *)
let schema_CurrentUserCreditUsageDatum = { model_name = "CurrentUserCreditUsageDatum"; model_fields = [
  { field_name = "date"; presence = Required; kind = Kind_string };
] }

(* analytics.rs *)
let schema_CurrentUserCreditUsageResponse = { model_name = "CurrentUserCreditUsageResponse"; model_fields = [
  { field_name = "breakdown"; presence = Required; kind = Kind_string };
  { field_name = "data"; presence = Required; kind = (Kind_list (Kind_model "CurrentUserCreditUsageDatum")) };
  { field_name = "series"; presence = Required; kind = (Kind_list (Kind_model "CurrentUserCreditUsageSeries")) };
  { field_name = "unit"; presence = Optional; kind = Kind_string };
] }

(* analytics.rs *)
let schema_CurrentUserCreditUsageSeries = { model_name = "CurrentUserCreditUsageSeries"; model_fields = [
  { field_name = "key"; presence = Required; kind = Kind_string };
  { field_name = "label"; presence = Required; kind = Kind_string };
] }

(* analytics.rs *)
let schema_DailyProductSurfaceUsage = { model_name = "DailyProductSurfaceUsage"; model_fields = [
  { field_name = "attribution"; presence = Optional; kind = (Kind_list (Kind_model "PersonalUsageAttribution")) };
  { field_name = "date"; presence = Required; kind = Kind_string };
  { field_name = "product_surface_usage_values"; presence = Required; kind = (Kind_map Kind_float) };
  { field_name = "premium_usage_values"; presence = Optional; kind = (Kind_model "ProductSurfacePremiumUsageValues") };
  { field_name = "models"; presence = Optional; kind = (Kind_list (Kind_model "ModelUsage")) };
] }

(* analytics.rs *)
let schema_DailyProductSurfaceUsageResponse = { model_name = "DailyProductSurfaceUsageResponse"; model_fields = [
  { field_name = "data"; presence = Required; kind = (Kind_list (Kind_model "DailyProductSurfaceUsage")) };
  { field_name = "units"; presence = Optional; kind = Kind_string };
  { field_name = "data_freshness_ts"; presence = Optional; kind = Kind_string };
  { field_name = "group_by"; presence = Optional; kind = Kind_string };
] }

(* analytics.rs *)
let schema_DailySkillUsageMetricsResponse = { model_name = "DailySkillUsageMetricsResponse"; model_fields = [
  { field_name = "data"; presence = Required; kind = (Kind_list (Kind_model "DailySkillUsageOverview")) };
  { field_name = "data_freshness_ts"; presence = Optional; kind = Kind_string };
] }

(* analytics.rs *)
let schema_DailySkillUsageOverview = { model_name = "DailySkillUsageOverview"; model_fields = [
  { field_name = "date"; presence = Required; kind = Kind_string };
] }

(* analytics.rs *)
let schema_DailyWorkspaceUsageCount = { model_name = "DailyWorkspaceUsageCount"; model_fields = [
  { field_name = "date"; presence = Required; kind = Kind_string };
  { field_name = "totals"; presence = Required; kind = (Kind_model "WorkspaceUsageCount") };
  { field_name = "clients"; presence = Required; kind = (Kind_list (Kind_model "ClientWorkspaceUsageCount")) };
  { field_name = "models"; presence = Optional; kind = (Kind_list (Kind_model "ModelUsage")) };
] }

(* analytics.rs *)
let schema_DailyWorkspaceUsageCountResponse = { model_name = "DailyWorkspaceUsageCountResponse"; model_fields = [
  { field_name = "data"; presence = Required; kind = (Kind_list (Kind_model "DailyWorkspaceUsageCount")) };
  { field_name = "balance_unit"; presence = Optional; kind = Kind_string };
  { field_name = "active_users_summary"; presence = Optional; kind = (Kind_model "ActiveUsersSummary") };
  { field_name = "group_by"; presence = Optional; kind = Kind_string };
] }

(* analytics.rs *)
let schema_ModelActivitySummary = { model_name = "ModelActivitySummary"; model_fields = [
  { field_name = "model"; presence = Required; kind = Kind_string };
  { field_name = "users"; presence = Required; kind = Kind_int };
  { field_name = "threads"; presence = Required; kind = Kind_int };
] }

(* analytics.rs *)
let schema_ModelUsage = { model_name = "ModelUsage"; model_fields = [
  { field_name = "model"; presence = Required; kind = Kind_string };
  { field_name = "speed"; presence = Optional; kind = Kind_string };
  { field_name = "credits"; presence = Required; kind = Kind_float };
  { field_name = "cost_usd"; presence = Optional; kind = Kind_string };
  { field_name = "users"; presence = Optional; kind = Kind_int };
  { field_name = "threads"; presence = Optional; kind = Kind_int };
  { field_name = "turns"; presence = Optional; kind = Kind_int };
  { field_name = "on_demand_credits"; presence = Optional; kind = Kind_float };
  { field_name = "uncached_text_input_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "cached_text_input_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "text_output_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "text_total_tokens"; presence = Optional; kind = Kind_int };
] }

(* analytics.rs *)
let schema_PersonalUsageAttribution = { model_name = "PersonalUsageAttribution"; model_fields = [
  { field_name = "thread_source"; presence = Required; kind = Kind_string };
  { field_name = "turn_trigger"; presence = Required; kind = Kind_string };
  { field_name = "model"; presence = Required; kind = Kind_string };
  { field_name = "surface"; presence = Required; kind = Kind_string };
] }

(* analytics.rs *)
let schema_PluginUsageBucket = { model_name = "PluginUsageBucket"; model_fields = [
  { field_name = "date"; presence = Required; kind = Kind_string };
] }

(* analytics.rs *)
let schema_PluginUsageMetricsResponse = { model_name = "PluginUsageMetricsResponse"; model_fields = [
  { field_name = "data"; presence = Required; kind = (Kind_list (Kind_model "PluginUsageBucket")) };
  { field_name = "data_freshness_ts"; presence = Optional; kind = Kind_string };
] }

(* analytics.rs *)
let schema_PluginUsageOverview = { model_name = "PluginUsageOverview"; model_fields = [
  { field_name = "plugin_id"; presence = Optional; kind = Kind_string };
  { field_name = "plugin_name"; presence = Required; kind = Kind_string };
  { field_name = "display_name"; presence = Required; kind = Kind_string };
  { field_name = "marketplace"; presence = Optional; kind = Kind_string };
] }

(* analytics.rs *)
let schema_ProductSurfacePremiumUsageValues = { model_name = "ProductSurfacePremiumUsageValues"; model_fields = [
  { field_name = "total_usage_credits"; presence = Required; kind = (Kind_map Kind_float) };
  { field_name = "credit_usage_credits"; presence = Required; kind = (Kind_map Kind_float) };
  { field_name = "uncached_text_input_tokens_by_surface"; presence = Required; kind = (Kind_map Kind_int) };
  { field_name = "cached_text_input_tokens_by_surface"; presence = Required; kind = (Kind_map Kind_int) };
  { field_name = "text_output_tokens_by_surface"; presence = Required; kind = (Kind_map Kind_int) };
  { field_name = "text_total_tokens_by_surface"; presence = Required; kind = (Kind_map Kind_int) };
] }

(* analytics.rs *)
let schema_SkillUsageOverview = { model_name = "SkillUsageOverview"; model_fields = [
  { field_name = "skill_name"; presence = Required; kind = Kind_string };
  { field_name = "display_name"; presence = Required; kind = Kind_string };
  { field_name = "skill_ids"; presence = Required; kind = (Kind_list Kind_string) };
] }

(* analytics.rs *)
let schema_WorkspaceUsageCount = { model_name = "WorkspaceUsageCount"; model_fields = [
  { field_name = "users"; presence = Required; kind = Kind_int };
  { field_name = "threads"; presence = Required; kind = Kind_int };
  { field_name = "turns"; presence = Required; kind = Kind_int };
  { field_name = "credits"; presence = Required; kind = Kind_float };
  { field_name = "cost_usd"; presence = Optional; kind = Kind_string };
  { field_name = "on_demand_credits"; presence = Optional; kind = Kind_float };
  { field_name = "uncached_text_input_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "cached_text_input_tokens"; presence = Optional; kind = Kind_int };
  { field_name = "text_output_tokens"; presence = Optional; kind = Kind_int };
] }

(* analytics.rs *)
let schema_WorkspaceUsageGroup = { model_name = "WorkspaceUsageGroup"; model_fields = [
  { field_name = "dimensions"; presence = Required; kind = (Kind_map Kind_string) };
  { field_name = "is_other"; presence = Optional; kind = Kind_bool };
  { field_name = "users"; presence = Required; kind = Kind_int };
  { field_name = "turns"; presence = Required; kind = Kind_int };
] }

(* code_task_details_response.rs *)
let schema_CodeTaskDetailsResponse = { model_name = "CodeTaskDetailsResponse"; model_fields = [
  { field_name = "task"; presence = Required; kind = (Kind_model "TaskResponse") };
  { field_name = "current_user_turn"; presence = Optional; kind = (Kind_map Kind_value) };
  { field_name = "current_assistant_turn"; presence = Optional; kind = (Kind_map Kind_value) };
] }

(* config_bundle_response.rs *)
let schema_ConfigBundleResponse = { model_name = "ConfigBundleResponse"; model_fields = [
  { field_name = "config_toml"; presence = Double_option; kind = (Kind_model "DeliveredConfigToml") };
] }

(* config_file_response.rs *)
let schema_ConfigFileResponse = { model_name = "ConfigFileResponse"; model_fields = [
  { field_name = "contents"; presence = Optional; kind = Kind_string };
  { field_name = "sha256"; presence = Optional; kind = Kind_string };
  { field_name = "updated_at"; presence = Optional; kind = Kind_string };
] }

(* credit_status_details.rs *)
let schema_CreditStatusDetails = { model_name = "CreditStatusDetails"; model_fields = [
  { field_name = "has_credits"; presence = Required; kind = Kind_bool };
  { field_name = "unlimited"; presence = Required; kind = Kind_bool };
  { field_name = "balance"; presence = Double_option; kind = Kind_string };
  { field_name = "approx_local_messages"; presence = Double_option; kind = (Kind_list Kind_value) };
] }

(* delivered_config_toml.rs *)
let schema_DeliveredConfigToml = { model_name = "DeliveredConfigToml"; model_fields = [
  { field_name = "enterprise_managed"; presence = Double_option; kind = (Kind_list (Kind_model "DeliveredTomlFragment")) };
] }

(* delivered_managed_layers.rs *)
let schema_DeliveredManagedLayers = { model_name = "DeliveredManagedLayers"; model_fields = [
  { field_name = "baseline"; presence = Required; kind = (Kind_list (Kind_model "DeliveredTomlFragment")) };
] }

(* delivered_requirements_toml.rs *)
let schema_DeliveredRequirementsToml = { model_name = "DeliveredRequirementsToml"; model_fields = [
  { field_name = "enterprise_managed"; presence = Double_option; kind = (Kind_list (Kind_model "DeliveredTomlFragment")) };
] }

(* delivered_toml_fragment.rs *)
let schema_DeliveredTomlFragment = { model_name = "DeliveredTomlFragment"; model_fields = [
  { field_name = "id"; presence = Required; kind = Kind_string };
  { field_name = "name"; presence = Required; kind = Kind_string };
] }

(* external_pull_request_response.rs *)
let schema_ExternalPullRequestResponse = { model_name = "ExternalPullRequestResponse"; model_fields = [
  { field_name = "id"; presence = Required; kind = Kind_string };
  { field_name = "assistant_turn_id"; presence = Required; kind = Kind_string };
  { field_name = "pull_request"; presence = Required; kind = (Kind_model "GitPullRequest") };
] }

(* git_pull_request.rs *)
let schema_GitPullRequest = { model_name = "GitPullRequest"; model_fields = [
  { field_name = "number"; presence = Required; kind = Kind_int };
  { field_name = "url"; presence = Required; kind = Kind_string };
  { field_name = "state"; presence = Required; kind = Kind_string };
  { field_name = "merged"; presence = Required; kind = Kind_bool };
  { field_name = "mergeable"; presence = Required; kind = Kind_bool };
  { field_name = "draft"; presence = Optional; kind = Kind_bool };
  { field_name = "title"; presence = Optional; kind = Kind_string };
  { field_name = "body"; presence = Optional; kind = Kind_string };
  { field_name = "base"; presence = Optional; kind = Kind_string };
  { field_name = "head"; presence = Optional; kind = Kind_string };
  { field_name = "base_sha"; presence = Optional; kind = Kind_string };
  { field_name = "head_sha"; presence = Optional; kind = Kind_string };
  { field_name = "merge_commit_sha"; presence = Optional; kind = Kind_string };
  { field_name = "comments"; presence = Optional; kind = Kind_value };
  { field_name = "diff"; presence = Optional; kind = Kind_value };
] }

(* paginated_list_task_list_item_.rs *)
let schema_PaginatedListTaskListItem = { model_name = "PaginatedListTaskListItem"; model_fields = [
  { field_name = "items"; presence = Required; kind = (Kind_list (Kind_model "TaskListItem")) };
] }

(* rate_limit_status_details.rs *)
let schema_RateLimitStatusDetails = { model_name = "RateLimitStatusDetails"; model_fields = [
  { field_name = "allowed"; presence = Required; kind = Kind_bool };
  { field_name = "limit_reached"; presence = Required; kind = Kind_bool };
  { field_name = "primary_window"; presence = Double_option; kind = (Kind_model "RateLimitWindowSnapshot") };
] }

(* rate_limit_status_payload.rs *)
let schema_RateLimitStatusPayload = { model_name = "RateLimitStatusPayload"; model_fields = [
  { field_name = "plan_type"; presence = Required; kind = Kind_plan_type };
  { field_name = "rate_limit"; presence = Double_option; kind = (Kind_model "RateLimitStatusDetails") };
  { field_name = "credits"; presence = Double_option; kind = (Kind_model "CreditStatusDetails") };
  { field_name = "spend_control"; presence = Double_option; kind = (Kind_model "SpendControlStatusDetails") };
  { field_name = "additional_rate_limits"; presence = Double_option; kind = (Kind_list (Kind_model "AdditionalRateLimitDetails")) };
] }

(* rate_limit_status_payload.rs *)
let schema_RateLimitReachedType = { model_name = "RateLimitReachedType"; model_fields = [
] }

(* rate_limit_window_snapshot.rs *)
let schema_RateLimitWindowSnapshot = { model_name = "RateLimitWindowSnapshot"; model_fields = [
  { field_name = "used_percent"; presence = Required; kind = Kind_int };
  { field_name = "limit_window_seconds"; presence = Required; kind = Kind_int };
  { field_name = "reset_after_seconds"; presence = Required; kind = Kind_int };
] }

(* spend_control_limit_details.rs *)
let schema_SpendControlLimitDetails = { model_name = "SpendControlLimitDetails"; model_fields = [
  { field_name = "source"; presence = Double_option; kind = Kind_string };
  { field_name = "unit"; presence = Optional; kind = Kind_string };
  { field_name = "limit"; presence = Required; kind = Kind_string };
  { field_name = "used"; presence = Required; kind = Kind_string };
  { field_name = "remaining"; presence = Required; kind = Kind_string };
  { field_name = "used_percent"; presence = Required; kind = Kind_int };
  { field_name = "remaining_percent"; presence = Required; kind = Kind_int };
  { field_name = "reset_after_seconds"; presence = Required; kind = Kind_int };
] }

(* spend_control_status_details.rs *)
let schema_SpendControlStatusDetails = { model_name = "SpendControlStatusDetails"; model_fields = [
  { field_name = "reached"; presence = Required; kind = Kind_bool };
] }

(* task_list_item.rs *)
let schema_TaskListItem = { model_name = "TaskListItem"; model_fields = [
  { field_name = "id"; presence = Required; kind = Kind_string };
  { field_name = "title"; presence = Required; kind = Kind_string };
  { field_name = "has_generated_title"; presence = Optional; kind = Kind_bool };
  { field_name = "updated_at"; presence = Optional; kind = Kind_float };
  { field_name = "created_at"; presence = Optional; kind = Kind_float };
  { field_name = "task_status_display"; presence = Optional; kind = (Kind_map Kind_value) };
  { field_name = "archived"; presence = Required; kind = Kind_bool };
  { field_name = "has_unread_turn"; presence = Required; kind = Kind_bool };
] }

(* task_response.rs *)
let schema_TaskResponse = { model_name = "TaskResponse"; model_fields = [
  { field_name = "id"; presence = Required; kind = Kind_string };
  { field_name = "created_at"; presence = Optional; kind = Kind_float };
  { field_name = "title"; presence = Required; kind = Kind_string };
  { field_name = "has_generated_title"; presence = Optional; kind = Kind_bool };
  { field_name = "current_turn_id"; presence = Optional; kind = Kind_string };
  { field_name = "has_unread_turn"; presence = Optional; kind = Kind_bool };
  { field_name = "denormalized_metadata"; presence = Optional; kind = (Kind_map Kind_value) };
  { field_name = "archived"; presence = Required; kind = Kind_bool };
] }


let all_model_schemas =
  [
    schema_AdditionalRateLimitDetails;
    schema_ActiveUsersSummary;
    schema_ClientActiveUsersCount;
    schema_ClientWorkspaceUsageCount;
    schema_ConsumptionUsageGroup;
    schema_CreditUsageEventBySurface;
    schema_CreditUsageEventsResponse;
    schema_CurrentUserCreditUsageDatum;
    schema_CurrentUserCreditUsageResponse;
    schema_CurrentUserCreditUsageSeries;
    schema_DailyProductSurfaceUsage;
    schema_DailyProductSurfaceUsageResponse;
    schema_DailySkillUsageMetricsResponse;
    schema_DailySkillUsageOverview;
    schema_DailyWorkspaceUsageCount;
    schema_DailyWorkspaceUsageCountResponse;
    schema_ModelActivitySummary;
    schema_ModelUsage;
    schema_PersonalUsageAttribution;
    schema_PluginUsageBucket;
    schema_PluginUsageMetricsResponse;
    schema_PluginUsageOverview;
    schema_ProductSurfacePremiumUsageValues;
    schema_SkillUsageOverview;
    schema_WorkspaceUsageCount;
    schema_WorkspaceUsageGroup;
    schema_CodeTaskDetailsResponse;
    schema_ConfigBundleResponse;
    schema_ConfigFileResponse;
    schema_CreditStatusDetails;
    schema_DeliveredConfigToml;
    schema_DeliveredManagedLayers;
    schema_DeliveredRequirementsToml;
    schema_DeliveredTomlFragment;
    schema_ExternalPullRequestResponse;
    schema_GitPullRequest;
    schema_PaginatedListTaskListItem;
    schema_RateLimitStatusDetails;
    schema_RateLimitStatusPayload;
    schema_RateLimitReachedType;
    schema_RateLimitWindowSnapshot;
    schema_SpendControlLimitDetails;
    schema_SpendControlStatusDetails;
    schema_TaskListItem;
    schema_TaskResponse;
  ]

let model_schema_of_name name =
  List.find_opt (fun schema -> schema.model_name = name) all_model_schemas

(* PlanType spellings in declaration order; Guest is the
   default, Unknown is the #[serde(other)] arm. *)
let plan_type_spellings =
  [
    "guest"; "free"; "go"; "plus"; "pro"; "prolite"; "promax";
    "free_workspace"; "team"; "self_serve_business_prolite";
    "self_serve_business_usage_based"; "business"; "ent26";
    "hc_consumption"; "law"; "finserv"; "enterprise_cbp_automation";
    "enterprise_cbp_usage_based"; "education"; "quorum"; "k12";
    "enterprise"; "edu"; "edu_plus"; "edu_pro"; "sci"; "sci_plus";
    "unknown";
  ]

let plan_type_of_string value =
  if List.mem value plan_type_spellings then value else "unknown"

let reached_kind_spellings =
  [
    "rate_limit_reached"; "workspace_owner_credits_depleted";
    "workspace_member_credits_depleted";
    "workspace_owner_usage_limit_reached";
    "workspace_member_usage_limit_reached"; "unknown";
  ]

let reached_kind_of_string value =
  if List.mem value reached_kind_spellings then value else "unknown"

let is_integer_literal raw =
  let n = String.length raw in
  let start = if n > 0 && raw.[0] = '-' then 1 else 0 in
  n > start
  &&
  let ok = ref true in
  for i = start to n - 1 do
    if raw.[i] < '0' || raw.[i] > '9' then ok := false
  done;
  !ok

let rec validate_kind kind value =
  match (kind, value) with
  | Kind_string, J.Str _ -> Ok ()
  | Kind_bool, J.Bool _ -> Ok ()
  | Kind_int, J.Num raw when is_integer_literal raw -> Ok ()
  | Kind_float, J.Num _ -> Ok ()
  | Kind_value, _ -> Ok ()
  | Kind_list inner, J.Arr xs ->
      map_result (validate_kind inner) xs |> Result.map (fun _ -> ())
  | Kind_map inner, J.Obj pairs ->
      map_result (fun (_, v) -> validate_kind inner v) pairs
      |> Result.map (fun _ -> ())
  | Kind_model name, J.Obj _ -> validate_model name value
  | Kind_plan_type, J.Str _ -> Ok ()
  | Kind_reached_kind, J.Str _ -> Ok ()
  | _ -> Error "invalid type"

and validate_model name json =
  match model_schema_of_name name with
  | None -> Error ("unknown model " ^ name)
  | Some schema -> (
      match json with
      | J.Obj _ ->
          map_result
            (fun field ->
              match (field.presence, J.get field.field_name json) with
              | Required, None ->
                  Error ("missing field `" ^ field.field_name ^ "`")
              | Required, Some J.Null ->
                  Error
                    ("invalid type: null for field `" ^ field.field_name
                   ^ "`")
              | Required, Some value -> validate_kind field.kind value
              | (Optional | Double_option), (None | Some J.Null) -> Ok ()
              | (Optional | Double_option), Some value ->
                  validate_kind field.kind value)
            schema.model_fields
          |> Result.map (fun _ -> ())
      | _ -> Error ("invalid type: expected struct " ^ name))

(* Double-option presence is observable: absent, null and
   present stay distinct for config-bundle style fields. *)
type double_option_state = Absent | Null_value | Present_value of J.t

let double_option_state json name =
  match J.get name json with
  | None -> Absent
  | Some J.Null -> Null_value
  | Some value -> Present_value value

(* ================================================================= *)
(* 4. OAuth POST execution pipeline                                  *)
(* ================================================================= *)

(* Order (login oauth/client.rs over the wire plan):
   build parameters in grant order -> encode (form keeps
   order, JSON is BTreeMap-sorted with last duplicate
   winning) -> single Content-Type, no Authorization or
   Accept -> send with the preset timeout and redirect
   budget 10 -> transport failure redacts secrets before
   surfacing -> non-2xx is a TokenRejection (status display,
   request id, redacted detail) -> 2xx decode failure splits
   policy denial (transport arm) from invalid response.
   There is no retry inside the exchange; refresh retry
   lives in unauthorized recovery, and the code-exchange
   system-proxy fallback fires only on a connect failure
   with no redirect observed inside the 10s connect bound. *)
type oauth_pipeline_step =
  | Oauth_build_parameters
  | Oauth_encode_body
  | Oauth_send
  | Oauth_redact_transport_error
  | Oauth_rejection
  | Oauth_decode
  | Oauth_policy_denial
  | Oauth_done

let oauth_pipeline_steps =
  [
    Oauth_build_parameters; Oauth_encode_body; Oauth_send;
    Oauth_redact_transport_error; Oauth_rejection; Oauth_decode;
    Oauth_policy_denial; Oauth_done;
  ]

type oauth_pipeline_outcome =
  | Oauth_tokens of Login.exchanged_tokens
  | Oauth_refresh_tokens of Login.refresh_response
  | Oauth_failed of Login.oauth_exchange_error

(* The pipeline is the composition, in order, of the wire
   plan and the login-flow exchange: the plan decides the
   exact bytes and budget, the exchange decides the branch.
   [send] is injected so the integrator binds it to the
   host/one-shot dispatch above with the plan's redirect
   budget; the default sender does exactly that. *)
let oauth_pipeline_send plan req =
  match host_send ~redirects:(Some plan.W.oauth_redirects) req with
  | Ok resp -> Ok resp
  | Error message -> Error message

let run_oauth_code_pipeline ~send ~endpoint ~code ~redirect_uri ~pkce
    ~resource =
  let plan =
    W.oauth_code_post_plan ~endpoint ~code ~redirect_uri ~pkce ~resource
  in
  match
    Login.oauth_exchange_code ~send:(fun req -> send plan req) ~endpoint
      ~code ~redirect_uri ~pkce ~resource
      ~decode:(fun body ->
        match Login.parse_exchanged_tokens body with
        | Ok tokens -> Ok tokens
        | Error _ -> Error `Invalid)
  with
  | Ok tokens -> Oauth_tokens tokens
  | Error error -> Oauth_failed error

let run_oauth_refresh_pipeline ~send ~endpoint ~refresh_token ~resource
    ~refresh_reason =
  let plan =
    W.oauth_refresh_post_plan ~endpoint ~refresh_token ~resource
      ~refresh_reason
  in
  match
    Login.oauth_refresh ~send:(fun req -> send plan req) ~endpoint
      ~refresh_token ~resource ~refresh_reason
      ~decode:(fun body ->
        match J.of_string body with
        | Ok json ->
            Ok
              {
                Login.id_token = J.get_string "id_token" json;
                access_token = J.get_string "access_token" json;
                refresh_token = J.get_string "refresh_token" json;
              }
        | Error _ -> Error `Invalid)
  with
  | Ok tokens -> Oauth_refresh_tokens tokens
  | Error error -> Oauth_failed error

(* Refresh classification after the pipeline: policy denial
   surfaces directly, 401 / known code / invalid_grant-400
   is permanent, anything else transient with the verbatim
   wording; the recovery loop, not this pipeline, retries. *)
let oauth_refresh_recovery_decision = Login.classify_refresh_exchange_error

(* ================================================================= *)
(* 5. Sentry upload execution pipeline                               *)
(* ================================================================= *)

(* Order (feedback upload.rs): prepare the event (stable
   report id, caller auth tags only) -> encode the event
   envelope -> send it first under the shared deadline,
   never replayed -> attachments in order, each retrying
   at most twice (250ms, 500ms) on 408/429/5xx or
   timeout/connect/request/body transport failures ->
   a rate-limited mark (quota header, Retry-After on
   success, exhausted 429) stops every later part.
   Per-attempt timeout is the remaining deadline recomputed
   before each attempt; Content-Encoding follows the gzip
   magic of the persisted bytes. *)
type sentry_pipeline_step =
  | Sentry_prepare_event
  | Sentry_encode_event
  | Sentry_send_event
  | Sentry_send_attachment of string
  | Sentry_marked_rate_limited
  | Sentry_done

type sentry_pipeline_result = {
  event_status : (int, string) result;
  attachment_statuses : (string * (int, string) result) list;
  rate_limited : bool;
}

let run_sentry_pipeline ~send ~now ~sleep ~dsn ~event_body ~attachments
    ~deadline =
  let rate_limited = ref false in
  let event_status =
    Sentry.send_envelope ~send ~now ~sleep dsn event_body Sentry.Event_kind
      ~deadline ~rate_limited
  in
  let attachment_statuses =
    List.map
      (fun (filename, body) ->
        if !rate_limited then
          (filename, Error "feedback upload rate limited")
        else
          ( filename,
            Sentry.send_envelope ~send ~now ~sleep dsn body
              Sentry.Attachment_kind ~deadline ~rate_limited ))
      attachments
  in
  { event_status; attachment_statuses; rate_limited = !rate_limited }

(* The one-attempt FeedbackTransport arm: no retries here,
   callers retain the bytes and own retry decisions; a
   transport failure is Unconfirmed, never Rejected. *)
let sentry_one_attempt ~send ~now ~dsn ~envelope =
  Sentry.feedback_transport_send ~send ~now dsn envelope

(* ================================================================= *)
(* 6. WebRTC signaling execution pipeline                            *)
(* ================================================================= *)

(* Order (realtime-webrtc client/session): claim the voice
   lock -> Hello (protocol version + build commit) ->
   initialize runtime (30s) -> claim voice (5s) -> start
   transport and receive the offer (20s) -> apply answer
   with the call bootstrap (20s) -> open devices (5s) ->
   drain startup controls within the channel capacity ->
   controls/inspect at the 50ms audio poll -> close (5s)
   on every exit path, including startup failure after the
   helper connected. Stage failures map to their
   ConnectionError kinds; a helper exit code names the
   stage that died. Media (ICE/DTLS/SRTP, audio devices)
   stays helper-side as upstream. *)
type rtc_pipeline_step =
  | Rtc_claim_lock
  | Rtc_hello
  | Rtc_initialize_runtime
  | Rtc_claim_voice
  | Rtc_start_transport
  | Rtc_apply_answer
  | Rtc_open_devices
  | Rtc_startup_controls
  | Rtc_controls
  | Rtc_close

let rtc_pipeline_steps =
  [
    Rtc_claim_lock; Rtc_hello; Rtc_initialize_runtime; Rtc_claim_voice;
    Rtc_start_transport; Rtc_apply_answer; Rtc_open_devices;
    Rtc_startup_controls; Rtc_controls; Rtc_close;
  ]

let rtc_step_budget_secs = function
  | Rtc_claim_lock -> Rtc.voice_call_claim_timeout_secs
  | Rtc_hello -> Rtc.runtime_initialization_deadline_secs
  | Rtc_initialize_runtime -> Rtc.runtime_initialization_deadline_secs
  | Rtc_claim_voice -> Rtc.deadline_secs
  | Rtc_start_transport -> Rtc.transport_deadline_secs
  | Rtc_apply_answer -> Rtc.transport_deadline_secs
  | Rtc_open_devices -> Rtc.deadline_secs
  | Rtc_startup_controls -> Rtc.deadline_secs
  | Rtc_controls -> float_of_int Rtc.audio_poll_interval_ms /. 1000.0
  | Rtc_close -> Rtc.deadline_secs

let rtc_pipeline_budget_secs steps =
  List.fold_left (fun acc step -> acc +. rtc_step_budget_secs step) 0.0 steps

(* Executable exchange loop over an injected helper channel:
   [exchange] sends one framed message and returns the
   reply message or a connection error string. Each reply
   must match the expected message kind for its step
   (Codex_wire_plan.rtc_response_accepted); a mismatch, a
   transport error, or a budget overrun stops the pipeline
   at that stage and still runs close when the helper was
   reached. *)
type rtc_pipeline_result =
  | Rtc_completed
  | Rtc_failed_at of Rtc.startup_stage * string

let rtc_stage_of_request = function
  | Rtc.Hello _ -> Rtc.Stage_connect
  | Rtc.Initialize_runtime -> Rtc.Stage_initialize
  | Rtc.Claim_voice _ -> Rtc.Stage_claim
  | Rtc.Start_transport -> Rtc.Stage_start_transport
  | Rtc.Apply_answer _ -> Rtc.Stage_apply_answer
  | Rtc.Open_devices _ -> Rtc.Stage_open_devices
  | Rtc.Set_audio_controls _ -> Rtc.Stage_controls
  | Rtc.Inspect_audio -> Rtc.Stage_inspect
  | Rtc.Close -> Rtc.Stage_close
  | _ -> Rtc.Stage_connect

let run_rtc_pipeline ~exchange ~build_commit ~lock_path ~answer_sdp
    ~bootstrap ~selection ~controls ~startup_controls =
  match
    W.rtc_startup_plan ~build_commit ~lock_path ~answer_sdp ~bootstrap
      ~selection ~controls
  with
  | Error message -> Rtc_failed_at (Rtc.Stage_connect, message)
  | Ok plan ->
      let close () = ignore (exchange Rtc.close_exchange.Rtc.request) in
      let rec go reached_helper = function
        | [] -> (
            match
              Rtc.startup_controls_decision
                ~capacity:Rtc.command_channel_capacity startup_controls
            with
            | Ok () ->
                close ();
                Rtc_completed
            | Error message ->
                close ();
                Rtc_failed_at (Rtc.Stage_startup_controls, message))
        | step :: rest -> (
            let spec = step.W.rtc_exchange in
            let stage = rtc_stage_of_request spec.Rtc.request in
            match exchange spec.Rtc.request with
            | Error message ->
                if reached_helper then close ();
                Rtc_failed_at (stage, message)
            | Ok response ->
                if W.rtc_response_accepted spec response then
                  go true rest
                else begin
                  close ();
                  Rtc_failed_at (stage, spec.Rtc.unexpected_message)
                end)
      in
      go false plan

(* Startup/answer caps: the whole startup is bounded by
   95s and the answer leg by 40s regardless of the summed
   per-exchange budgets. *)
let rtc_within_caps ~startup_elapsed_secs ~answer_elapsed_secs =
  W.rtc_startup_within_cap ~elapsed_seconds:startup_elapsed_secs
  && W.rtc_answer_within_cap ~elapsed_seconds:answer_elapsed_secs
