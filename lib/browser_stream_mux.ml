(* Browser stream tunnel server mux: a 1:1 semantic port of opencode
   v2.6.6 packages/plugin-browser/src/stream-mux.ts (createServerMux +
   createFrameWriter + startHeartbeat) and tunnel-host.ts
   (createGlobalLimits, close codes, capability/path constants).

   The desktop side (createClientMux) is not ported: it runs in the
   desktop app, not the server.

   Threading: one mux mutex guards stream/writer state (the original
   is single-threaded event loop). Blocking work runs on threads: one
   connect thread per OPEN, one reader + one writer thread per open
   stream, one heartbeat thread. The socket [send] must be a
   non-blocking enqueue (the serve loop's WebSocket queue); its
   [buffered_amount] is that queue's byte count, as the original's
   ws bufferedAmount. *)

let stream_capability = "tunnel.ws.v1"
let browser_tunnel_path = "/api/experimental/browser/tunnel"
let close_attachment_closed = 4001
let close_attachment_replaced = 4002

(** Minimal binary WebSocket transport handed from the server upgrade
    handler to the browser attachment (tunnel-host BinarySocket).
    Inbound events are fed back through the mux's [feed_*] /
    [socket_*] functions instead of listener registration. *)
type socket = {
  send : string -> (unit, string) result;
  buffered_amount : unit -> int;
  ready_state : unit -> int;
  ping : unit -> unit;
  close : int -> string -> unit;
  terminate : unit -> unit;
}

let ws_open = 1
let max_inflight_ws_sends = 16
let drain_retry_ms = 4

(* --- global limits (tunnel-host.ts createGlobalLimits) --- *)

type global_limits = {
  max_streams : int;
  max_pending_connects : int;
  max_buffered_bytes : int;
  mutable streams : int;
  mutable pending_connects : int;
  mutable buffered_bytes : int;
  limits_mutex : Mutex.t;
}

let create_global_limits ?(max_streams = 512) ?(max_pending_connects = 128)
    ?(max_buffered_bytes = 64 * 1024 * 1024) () =
  {
    max_streams;
    max_pending_connects;
    max_buffered_bytes;
    streams = 0;
    pending_connects = 0;
    buffered_bytes = 0;
    limits_mutex = Mutex.create ();
  }

let default_global_limits = create_global_limits ()

let with_limits limits f =
  Mutex.lock limits.limits_mutex;
  match f () with
  | result ->
      Mutex.unlock limits.limits_mutex;
      result
  | exception exn ->
      Mutex.unlock limits.limits_mutex;
      raise exn

let try_acquire_stream limits =
  with_limits limits (fun () ->
      if limits.streams >= limits.max_streams then false
      else begin
        limits.streams <- limits.streams + 1;
        true
      end)

let release_stream limits =
  with_limits limits (fun () ->
      limits.streams <- max 0 (limits.streams - 1))

let try_acquire_pending_connect limits =
  with_limits limits (fun () ->
      if limits.pending_connects >= limits.max_pending_connects then false
      else begin
        limits.pending_connects <- limits.pending_connects + 1;
        true
      end)

let release_pending_connect limits =
  with_limits limits (fun () ->
      limits.pending_connects <- max 0 (limits.pending_connects - 1))

let try_reserve_bytes limits bytes =
  if bytes <= 0 then true
  else
    with_limits limits (fun () ->
        if limits.buffered_bytes + bytes > limits.max_buffered_bytes then
          false
        else begin
          limits.buffered_bytes <- limits.buffered_bytes + bytes;
          true
        end)

let release_bytes_global limits bytes =
  if bytes > 0 then
    with_limits limits (fun () ->
        limits.buffered_bytes <- max 0 (limits.buffered_bytes - bytes))

(* --- config (stream-mux.ts resolveConfig) --- *)

type config = {
  stream_window_bytes : int;
  credit_batch_bytes : int;
  frame_chunk_bytes : int;
  max_ws_buffered_bytes : int;
  max_streams : int;
  max_pending_connects : int;
  max_attachment_buffered_bytes : int;
  stream_outbound_high_water_bytes : int;
  stream_outbound_low_water_bytes : int;
  heartbeat_interval_ms : int;
  heartbeat_timeout_ms : int;
  global_limits : global_limits;
}

let clamp value low high = max low (min high value)

let resolve_config ?stream_window_bytes ?credit_batch_bytes ?frame_chunk_bytes
    ?max_ws_buffered_bytes ?max_streams ?max_pending_connects
    ?max_attachment_buffered_bytes ?stream_outbound_high_water_bytes
    ?(heartbeat_interval_ms = 25_000) ?(heartbeat_timeout_ms = 60_000)
    ?(global_limits = default_global_limits) () =
  let stream_window_bytes =
    clamp
      (Option.value stream_window_bytes
         ~default:Browser_stream_wire.default_stream_window_bytes)
      4096 Browser_stream_wire.max_stream_window_bytes
  in
  let credit_batch_bytes =
    max 1
      (min
         (Option.value credit_batch_bytes
            ~default:(min (256 * 1024) (stream_window_bytes / 4)))
         stream_window_bytes)
  in
  let frame_chunk_bytes =
    clamp
      (Option.value frame_chunk_bytes
         ~default:Browser_stream_wire.frame_data_chunk_bytes)
      1024 Browser_stream_wire.max_frame_payload_bytes
  in
  let max_ws_buffered_bytes =
    max frame_chunk_bytes
      (Option.value max_ws_buffered_bytes
         ~default:Browser_stream_wire.max_ws_buffered_bytes)
  in
  let max_streams =
    max 1
      (Option.value max_streams
         ~default:Browser_stream_wire.max_streams_per_attachment)
  in
  let max_pending_connects =
    max 1
      (Option.value max_pending_connects
         ~default:Browser_stream_wire.max_pending_connects_per_attachment)
  in
  let max_attachment_buffered_bytes =
    max stream_window_bytes
      (Option.value max_attachment_buffered_bytes
         ~default:Browser_stream_wire.max_attachment_buffered_bytes)
  in
  let stream_outbound_high_water_bytes =
    max frame_chunk_bytes
      (Option.value stream_outbound_high_water_bytes
         ~default:(min (256 * 1024) stream_window_bytes))
  in
  {
    stream_window_bytes;
    credit_batch_bytes;
    frame_chunk_bytes;
    max_ws_buffered_bytes;
    max_streams;
    max_pending_connects;
    max_attachment_buffered_bytes;
    stream_outbound_high_water_bytes;
    stream_outbound_low_water_bytes =
      max frame_chunk_bytes (stream_outbound_high_water_bytes / 2);
    heartbeat_interval_ms;
    heartbeat_timeout_ms;
    global_limits;
  }

type close_info = { code : int; reason : string; replaced : bool }

type stream_status = Connecting | Open | Closed

type write_item = Write_data of string | Write_fin

type stream = {
  id : int;
  mutable status : stream_status;
  mutable target : Unix.file_descr option;
  mutable send_window : int;
  mutable recv_window : int;
  mutable consumed_since_credit : int;
  mutable inbound_pending_bytes : int;
  outbound_chunks : string Queue.t;
  mutable outbound_offset : int;
  mutable outbound_bytes : int;
  mutable outbound_fin_pending : bool;
  mutable outbound_fin_sent : bool;
  mutable inbound_fin_received : bool;
  mutable paused : bool;
  mutable in_round_robin : bool;
  write_queue : write_item Queue.t;
  write_condition : Condition.t;
}

type mux = {
  socket : socket;
  cfg : config;
  policy : Browser_egress.policy;
  connect :
    host:string ->
    port:int ->
    cancelled:(unit -> bool) ->
    (Unix.file_descr, Browser_egress.error) result;
  on_closed : close_info -> unit;
  mutex : Mutex.t;
  mutable closed : bool;
  mutable attachment_bytes : int;
  mutable pending_connects : int;
  streams : (int, stream) Hashtbl.t;
  control_queue : string Queue.t;
  mutable round_robin : stream list;
  mutable writer_closed : bool;
  mutable pumping : bool;
  mutable drain_scheduled : bool;
  mutable last_heard : float;
  mutable heartbeat_stopped : bool;
}

let with_mux mux f =
  Mutex.lock mux.mutex;
  match f () with
  | result ->
      Mutex.unlock mux.mutex;
      result
  | exception exn ->
      Mutex.unlock mux.mutex;
      raise exn

let slice_reason reason =
  if String.length reason > 200 then String.sub reason 0 200 else reason

(* --- byte accounting; mux mutex held --- *)

let reserve_bytes_locked mux bytes =
  if bytes <= 0 then true
  else if mux.attachment_bytes + bytes > mux.cfg.max_attachment_buffered_bytes
  then false
  else if not (try_reserve_bytes mux.cfg.global_limits bytes) then false
  else begin
    mux.attachment_bytes <- mux.attachment_bytes + bytes;
    true
  end

let release_bytes_locked mux bytes =
  if bytes > 0 then begin
    mux.attachment_bytes <- max 0 (mux.attachment_bytes - bytes);
    release_bytes_global mux.cfg.global_limits bytes
  end

(* --- frame writer; mux mutex held unless noted --- *)

let has_writable_output stream =
  stream.status = Open
  && ((stream.outbound_bytes > 0 && stream.send_window > 0)
     || (stream.outbound_bytes = 0 && stream.outbound_fin_pending
        && not stream.outbound_fin_sent))

let take_chunk stream max_take =
  let buffer = Buffer.create max_take in
  let remaining = ref max_take in
  while !remaining > 0 && not (Queue.is_empty stream.outbound_chunks) do
    let chunk = Queue.peek stream.outbound_chunks in
    let available = String.length chunk - stream.outbound_offset in
    let take = min available !remaining in
    Buffer.add_substring buffer chunk stream.outbound_offset take;
    stream.outbound_offset <- stream.outbound_offset + take;
    remaining := !remaining - take;
    if stream.outbound_offset >= String.length chunk then begin
      ignore (Queue.pop stream.outbound_chunks);
      stream.outbound_offset <- 0
    end
  done;
  Buffer.contents buffer

let rec cleanup_stream_locked mux stream ?send_reset () =
  if stream.status <> Closed then begin
    let was_connecting = stream.status = Connecting in
    stream.status <- Closed;
    Hashtbl.remove mux.streams stream.id;
    release_stream mux.cfg.global_limits;
    if was_connecting then begin
      mux.pending_connects <- max 0 (mux.pending_connects - 1);
      release_pending_connect mux.cfg.global_limits
    end;
    if stream.inbound_pending_bytes > 0 then begin
      release_bytes_locked mux stream.inbound_pending_bytes;
      stream.inbound_pending_bytes <- 0
    end;
    if stream.outbound_bytes > 0 then begin
      release_bytes_locked mux stream.outbound_bytes;
      stream.outbound_bytes <- 0
    end;
    Queue.clear stream.outbound_chunks;
    stream.outbound_offset <- 0;
    (match stream.target with
    | Some fd ->
        stream.target <- None;
        (try Unix.shutdown fd Unix.SHUTDOWN_ALL with Unix.Unix_error _ -> ());
        (try Unix.close fd with Unix.Unix_error _ -> ())
    | None -> ());
    Condition.broadcast stream.write_condition;
    match send_reset with
    | Some (code, reason) when not mux.closed ->
        enqueue_control_locked mux
          (Browser_stream_wire.Reset { stream_id = stream.id; code; reason })
    | _ -> ()
  end

and maybe_finish_stream_locked mux stream =
  if
    stream.status = Open && stream.inbound_fin_received
    && stream.outbound_fin_sent
  then cleanup_stream_locked mux stream ()

and next_outbound_frame_locked mux stream =
  if stream.status <> Open then None
  else if stream.outbound_bytes > 0 && stream.send_window > 0 then begin
    let max_take = min mux.cfg.frame_chunk_bytes stream.send_window in
    let data = take_chunk stream max_take in
    stream.outbound_bytes <- stream.outbound_bytes - String.length data;
    stream.send_window <- stream.send_window - String.length data;
    release_bytes_locked mux (String.length data);
    if
      stream.paused
      && stream.outbound_bytes <= mux.cfg.stream_outbound_low_water_bytes
      && stream.send_window > 0
    then stream.paused <- false;
    Some
      (Browser_stream_wire.encode_frame
         (Browser_stream_wire.Data { stream_id = stream.id; data }))
  end
  else if
    stream.outbound_bytes = 0 && stream.outbound_fin_pending
    && not stream.outbound_fin_sent
  then begin
    stream.outbound_fin_sent <- true;
    let encoded =
      Browser_stream_wire.encode_frame
        (Browser_stream_wire.Fin { stream_id = stream.id })
    in
    maybe_finish_stream_locked mux stream;
    Some encoded
  end
  else None

and pump_locked mux =
  (* Returns a write error to act on after unlocking, if any. Sends
     are synchronous enqueues, so in-flight sends settle immediately
     (the original's callback does the same bookkeeping). *)
  if mux.writer_closed || mux.pumping || mux.socket.ready_state () <> ws_open
  then None
  else begin
    mux.pumping <- true;
    let write_error = ref None in
    let in_flight = ref 0 in
    let send_one frame =
      incr in_flight;
      (match mux.socket.send frame with
      | Ok () -> ()
      | Error message ->
          if not mux.closed && !write_error = None then
            write_error := Some message);
      decr in_flight
    in
    let rec loop () =
      if
        (not mux.writer_closed)
        && mux.socket.ready_state () = ws_open
        && !in_flight < max_inflight_ws_sends
        && !write_error = None
      then begin
        let buffered = mux.socket.buffered_amount () in
        (* Priority control frames may transmit up to 2x cap so
           neither side deadlocks waiting for credits. *)
        if
          (not (Queue.is_empty mux.control_queue))
          && (!in_flight = 0 || buffered < mux.cfg.max_ws_buffered_bytes * 2)
        then begin
          send_one (Queue.pop mux.control_queue);
          loop ()
        end
        else if buffered >= mux.cfg.max_ws_buffered_bytes then
          schedule_drain_locked mux
        else
          match mux.round_robin with
          | [] -> ()
          | stream :: rest ->
              mux.round_robin <- rest;
              stream.in_round_robin <- false;
              let frame = next_outbound_frame_locked mux stream in
              if has_writable_output stream && not stream.in_round_robin then begin
                stream.in_round_robin <- true;
                mux.round_robin <- mux.round_robin @ [ stream ]
              end;
              (match frame with Some frame -> send_one frame | None -> ());
              loop ()
      end
    in
    loop ();
    mux.pumping <- false;
    !write_error
  end

and schedule_drain_locked mux =
  if (not mux.writer_closed) && not mux.drain_scheduled then begin
    mux.drain_scheduled <- true;
    ignore
      (Thread.create
         (fun () ->
           Thread.delay (float_of_int drain_retry_ms /. 1000.);
           let write_error =
             with_mux mux (fun () ->
                 mux.drain_scheduled <- false;
                 pump_locked mux)
           in
           match write_error with
           | Some _ -> shutdown mux 1006 "write failed" true
           | None -> ())
         ())
  end

and enqueue_control_locked mux frame =
  if not mux.writer_closed then begin
    Queue.push (Browser_stream_wire.encode_frame frame) mux.control_queue;
    match pump_locked mux with
    | Some _ ->
        (* Deferred: shutdown needs the mutex this caller holds. The
           drain thread pattern is reused via a one-shot thread. *)
        ignore
          (Thread.create (fun () -> shutdown mux 1006 "write failed" true) ())
    | None -> ()
  end

and mark_writable_locked mux stream =
  if
    (not mux.writer_closed) && (not stream.in_round_robin)
    && has_writable_output stream
  then begin
    stream.in_round_robin <- true;
    mux.round_robin <- mux.round_robin @ [ stream ];
    match pump_locked mux with
    | Some _ ->
        ignore
          (Thread.create (fun () -> shutdown mux 1006 "write failed" true) ())
    | None -> ()
  end

and shutdown mux code reason terminate =
  let first =
    with_mux mux (fun () ->
        if mux.closed then false
        else begin
          mux.closed <- true;
          mux.heartbeat_stopped <- true;
          let streams =
            Hashtbl.fold (fun _ stream acc -> stream :: acc) mux.streams []
          in
          List.iter (fun stream -> cleanup_stream_locked mux stream ()) streams;
          mux.writer_closed <- true;
          Queue.clear mux.control_queue;
          mux.round_robin <- [];
          true
        end)
  in
  if first then begin
    (try
       if terminate then mux.socket.terminate ()
       else if mux.socket.ready_state () = ws_open then
         mux.socket.close code
           (if String.length reason > 120 then String.sub reason 0 120
            else reason)
     with _ -> ());
    mux.on_closed
      { code; reason; replaced = code = close_attachment_replaced }
  end

let protocol_fail mux reason =
  let already_closed = with_mux mux (fun () -> mux.closed) in
  if not already_closed then begin
    with_mux mux (fun () ->
        enqueue_control_locked mux
          (Browser_stream_wire.Goaway
             {
               code = Browser_stream_wire.Reset_code.protocol_error;
               reason;
             }));
    shutdown mux 1002 reason false
  end

(* --- target socket threads --- *)

let write_all fd data =
  let bytes = Bytes.of_string data in
  let rec loop offset =
    if offset < Bytes.length bytes then
      let written = Unix.write fd bytes offset (Bytes.length bytes - offset) in
      if written = 0 then raise (Unix.Unix_error (Unix.EPIPE, "write", ""));
      loop (offset + written)
  in
  loop 0

let stream_writer_thread mux stream fd =
  let rec loop () =
    let item =
      with_mux mux (fun () ->
          let rec wait () =
            if stream.status = Closed then None
            else if Queue.is_empty stream.write_queue then begin
              Condition.wait stream.write_condition mux.mutex;
              wait ()
            end
            else Some (Queue.pop stream.write_queue)
          in
          wait ())
    in
    match item with
    | None -> ()
    | Some Write_fin ->
        (try Unix.shutdown fd Unix.SHUTDOWN_SEND with Unix.Unix_error _ -> ());
        loop ()
    | Some (Write_data data) ->
        let outcome =
          try
            write_all fd data;
            Ok ()
          with Unix.Unix_error (error, _, _) ->
            Error (Unix.error_message error)
        in
        let length = String.length data in
        with_mux mux (fun () ->
            if stream.inbound_pending_bytes >= length then begin
              stream.inbound_pending_bytes <-
                stream.inbound_pending_bytes - length;
              release_bytes_locked mux length
            end;
            if (not mux.closed) && stream.status = Open then
              match outcome with
              | Error message ->
                  cleanup_stream_locked mux stream
                    ~send_reset:
                      ( Browser_stream_wire.Reset_code.internal_error,
                        slice_reason message )
                    ()
              | Ok () ->
                  stream.consumed_since_credit <-
                    stream.consumed_since_credit + length;
                  if
                    (not stream.inbound_fin_received)
                    && stream.consumed_since_credit
                       >= mux.cfg.credit_batch_bytes
                  then begin
                    let delta = stream.consumed_since_credit in
                    stream.consumed_since_credit <- 0;
                    stream.recv_window <- stream.recv_window + delta;
                    enqueue_control_locked mux
                      (Browser_stream_wire.Window_update
                         { stream_id = stream.id; delta })
                  end);
        loop ()
  in
  try loop () with _ -> ()

let stream_reader_thread mux stream fd =
  let buffer = Bytes.create (64 * 1024) in
  let rec loop () =
    let state =
      with_mux mux (fun () -> (mux.closed, stream.status, stream.paused))
    in
    match state with
    | true, _, _ | _, Closed, _ -> ()
    | _, _, true ->
        Thread.delay 0.01;
        loop ()
    | _ -> (
        match Unix.select [ fd ] [] [] 0.1 with
        | [], _, _ -> loop ()
        | _ -> (
            match Unix.read fd buffer 0 (Bytes.length buffer) with
            | 0 ->
                with_mux mux (fun () ->
                    if (not mux.closed) && stream.status = Open then begin
                      stream.outbound_fin_pending <- true;
                      mark_writable_locked mux stream
                    end)
            | count ->
                let chunk = Bytes.sub_string buffer 0 count in
                let keep_going =
                  with_mux mux (fun () ->
                      if mux.closed || stream.status <> Open then false
                      else if not (reserve_bytes_locked mux count) then begin
                        cleanup_stream_locked mux stream
                          ~send_reset:
                            ( Browser_stream_wire.Reset_code.limit_exceeded,
                              "Attachment buffer limit exceeded." )
                          ();
                        false
                      end
                      else begin
                        Queue.push chunk stream.outbound_chunks;
                        stream.outbound_bytes <-
                          stream.outbound_bytes + count;
                        if
                          stream.outbound_bytes
                          >= mux.cfg.stream_outbound_high_water_bytes
                          || stream.send_window = 0
                        then stream.paused <- true;
                        mark_writable_locked mux stream;
                        true
                      end)
                in
                if keep_going then loop ()
            | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> loop ()
            | exception Unix.Unix_error (Unix.EWOULDBLOCK, _, _) -> loop ()
            | exception Unix.Unix_error (error, _, _) ->
                with_mux mux (fun () ->
                    if (not mux.closed) && stream.status = Open then
                      cleanup_stream_locked mux stream
                        ~send_reset:
                          ( Browser_stream_wire.Reset_code.internal_error,
                            slice_reason (Unix.error_message error) )
                        ())))
  in
  try loop () with _ -> ()

(* --- frame handlers --- *)

let handle_open mux ~stream_id ~host ~port ~initial_window =
  let action =
    with_mux mux (fun () ->
        if Hashtbl.mem mux.streams stream_id then
          `Protocol_fail (Printf.sprintf "Duplicate streamID %d." stream_id)
        else if
          Hashtbl.length mux.streams >= mux.cfg.max_streams
          || mux.pending_connects >= mux.cfg.max_pending_connects
        then begin
          enqueue_control_locked mux
            (Browser_stream_wire.Reset
               {
                 stream_id;
                 code = Browser_stream_wire.Reset_code.limit_exceeded;
                 reason = "Browser attachment stream limit exceeded.";
               });
          `Done
        end
        else if not (try_acquire_stream mux.cfg.global_limits) then begin
          enqueue_control_locked mux
            (Browser_stream_wire.Reset
               {
                 stream_id;
                 code = Browser_stream_wire.Reset_code.limit_exceeded;
                 reason = "Server browser stream capacity reached.";
               });
          `Done
        end
        else if not (try_acquire_pending_connect mux.cfg.global_limits) then begin
          release_stream mux.cfg.global_limits;
          enqueue_control_locked mux
            (Browser_stream_wire.Reset
               {
                 stream_id;
                 code = Browser_stream_wire.Reset_code.limit_exceeded;
                 reason = "Server pending connect capacity reached.";
               });
          `Done
        end
        else begin
          mux.pending_connects <- mux.pending_connects + 1;
          let stream =
            {
              id = stream_id;
              status = Connecting;
              target = None;
              send_window = initial_window;
              recv_window = mux.cfg.stream_window_bytes;
              consumed_since_credit = 0;
              inbound_pending_bytes = 0;
              outbound_chunks = Queue.create ();
              outbound_offset = 0;
              outbound_bytes = 0;
              outbound_fin_pending = false;
              outbound_fin_sent = false;
              inbound_fin_received = false;
              paused = false;
              in_round_robin = false;
              write_queue = Queue.create ();
              write_condition = Condition.create ();
            }
          in
          Hashtbl.replace mux.streams stream_id stream;
          `Connect stream
        end)
  in
  match action with
  | `Done -> ()
  | `Protocol_fail reason -> protocol_fail mux reason
  | `Connect stream ->
      ignore
        (Thread.create
           (fun () ->
             let cancelled () =
               with_mux mux (fun () ->
                   mux.closed || stream.status <> Connecting)
             in
             match mux.connect ~host ~port ~cancelled with
             | Ok fd ->
                 let accepted =
                   with_mux mux (fun () ->
                       if mux.closed || stream.status <> Connecting then false
                       else begin
                         mux.pending_connects <-
                           max 0 (mux.pending_connects - 1);
                         release_pending_connect mux.cfg.global_limits;
                         stream.status <- Open;
                         stream.target <- Some fd;
                         enqueue_control_locked mux
                           (Browser_stream_wire.Opened
                              {
                                stream_id = stream.id;
                                initial_window = stream.recv_window;
                              });
                         true
                       end)
                 in
                 if accepted then begin
                   ignore
                     (Thread.create (stream_writer_thread mux stream) fd);
                   ignore
                     (Thread.create (stream_reader_thread mux stream) fd)
                 end
                 else
                   (try Unix.close fd with Unix.Unix_error _ -> ())
             | Error error ->
                 with_mux mux (fun () ->
                     if (not mux.closed) && stream.status = Connecting then
                       cleanup_stream_locked mux stream
                         ~send_reset:
                           ( (if error.Browser_egress.denied then
                                Browser_stream_wire.Reset_code.policy_denied
                              else
                                Browser_stream_wire.Reset_code.connect_failed),
                             slice_reason error.Browser_egress.message )
                         ()))
           ())

let handle_data mux ~stream_id ~data =
  with_mux mux (fun () ->
      match Hashtbl.find_opt mux.streams stream_id with
      | None -> ()
      | Some stream ->
          if
            stream.status <> Open || stream.target = None
            || stream.inbound_fin_received
          then
            cleanup_stream_locked mux stream
              ~send_reset:
                ( Browser_stream_wire.Reset_code.protocol_error,
                  "DATA on non-writable stream." )
              ()
          else
            let length = String.length data in
            if length > stream.recv_window then
              cleanup_stream_locked mux stream
                ~send_reset:
                  ( Browser_stream_wire.Reset_code.protocol_error,
                    "Stream receive window exceeded." )
                ()
            else if not (reserve_bytes_locked mux length) then
              cleanup_stream_locked mux stream
                ~send_reset:
                  ( Browser_stream_wire.Reset_code.limit_exceeded,
                    "Attachment inbound buffer limit exceeded." )
                ()
            else begin
              stream.recv_window <- stream.recv_window - length;
              stream.inbound_pending_bytes <-
                stream.inbound_pending_bytes + length;
              Queue.push (Write_data data) stream.write_queue;
              Condition.signal stream.write_condition
            end)

let handle_window_update mux ~stream_id ~delta =
  with_mux mux (fun () ->
      match Hashtbl.find_opt mux.streams stream_id with
      | None -> ()
      | Some stream ->
          if stream.status = Closed then ()
          else if
            stream.send_window + delta
            > Browser_stream_wire.max_stream_window_bytes
          then
            cleanup_stream_locked mux stream
              ~send_reset:
                ( Browser_stream_wire.Reset_code.protocol_error,
                  "Send window overflow." )
                ()
          else begin
            stream.send_window <- stream.send_window + delta;
            if stream.status = Open then begin
              mark_writable_locked mux stream;
              if
                stream.paused
                && stream.outbound_bytes
                   <= mux.cfg.stream_outbound_low_water_bytes
                && stream.send_window > 0
              then stream.paused <- false
            end
          end)

let handle_fin mux ~stream_id =
  with_mux mux (fun () ->
      match Hashtbl.find_opt mux.streams stream_id with
      | Some stream
        when stream.status = Open && stream.target <> None
             && not stream.inbound_fin_received ->
          stream.inbound_fin_received <- true;
          Queue.push Write_fin stream.write_queue;
          Condition.signal stream.write_condition;
          maybe_finish_stream_locked mux stream
      | _ -> ())

let handle_reset mux ~stream_id =
  with_mux mux (fun () ->
      match Hashtbl.find_opt mux.streams stream_id with
      | Some stream -> cleanup_stream_locked mux stream ()
      | None -> ())

(* --- public surface --- *)

let random_token () =
  let bytes = Bytes.create 8 in
  (try
     let fd = Unix.openfile "/dev/urandom" [ Unix.O_RDONLY; Unix.O_CLOEXEC ] 0 in
     let rec fill offset =
       if offset < 8 then
         let count = Unix.read fd bytes offset (8 - offset) in
         if count > 0 then fill (offset + count)
     in
     fill 0;
     Unix.close fd
   with Unix.Unix_error _ ->
     let seed = int_of_float (Unix.gettimeofday () *. 1_000_000.) in
     for i = 0 to 7 do
       Bytes.set bytes i (Char.chr ((seed lsr (i * 8)) land 0xff))
     done);
  Bytes.to_string bytes

let heartbeat_thread mux =
  let interval = float_of_int mux.cfg.heartbeat_interval_ms /. 1000. in
  let timeout = float_of_int mux.cfg.heartbeat_timeout_ms /. 1000. in
  let rec loop () =
    Thread.delay interval;
    let action =
      with_mux mux (fun () ->
          if mux.heartbeat_stopped || mux.closed then `Stop
          else if Unix.gettimeofday () -. mux.last_heard > timeout then
            `Timeout
          else `Beat)
    in
    match action with
    | `Stop -> ()
    | `Timeout -> shutdown mux 1001 "heartbeat timeout" true
    | `Beat ->
        if mux.socket.ready_state () = ws_open then begin
          (try mux.socket.ping () with _ -> ());
          with_mux mux (fun () ->
              enqueue_control_locked mux
                (Browser_stream_wire.Ping { token = random_token () }))
        end;
        loop ()
  in
  if mux.cfg.heartbeat_interval_ms > 0 then
    ignore (Thread.create (fun () -> try loop () with _ -> ()) ())

(** Server-side multiplexed stream owner bound to one live desktop
    browser attachment. [on_closed] runs once when the mux shuts
    down, whatever closed it. *)
let create_server_mux ~socket ~policy ?connect ?(connect_timeout_ms = 10_000)
    ?stream_window_bytes ?credit_batch_bytes ?frame_chunk_bytes
    ?max_ws_buffered_bytes ?max_streams ?max_pending_connects
    ?max_attachment_buffered_bytes ?stream_outbound_high_water_bytes
    ?heartbeat_interval_ms ?heartbeat_timeout_ms ?global_limits
    ~on_closed () =
  let cfg =
    resolve_config ?stream_window_bytes ?credit_batch_bytes ?frame_chunk_bytes
      ?max_ws_buffered_bytes ?max_streams ?max_pending_connects
      ?max_attachment_buffered_bytes ?stream_outbound_high_water_bytes
      ?heartbeat_interval_ms ?heartbeat_timeout_ms ?global_limits ()
  in
  let connect =
    match connect with
    | Some connect -> connect
    | None ->
        fun ~host ~port ~cancelled ->
          Browser_egress.resolve_and_connect policy ~host ~port ~cancelled
            ~timeout_ms:connect_timeout_ms ()
  in
  let mux =
    {
      socket;
      cfg;
      policy;
      connect;
      on_closed;
      mutex = Mutex.create ();
      closed = false;
      attachment_bytes = 0;
      pending_connects = 0;
      streams = Hashtbl.create 16;
      control_queue = Queue.create ();
      round_robin = [];
      writer_closed = false;
      pumping = false;
      drain_scheduled = false;
      last_heard = Unix.gettimeofday ();
      heartbeat_stopped = false;
    }
  in
  heartbeat_thread mux;
  mux

let is_closed mux = with_mux mux (fun () -> mux.closed)
let active_streams mux = with_mux mux (fun () -> Hashtbl.length mux.streams)
let buffered_bytes mux = with_mux mux (fun () -> mux.attachment_bytes)

let heard mux =
  with_mux mux (fun () -> mux.last_heard <- Unix.gettimeofday ())

let feed_binary mux raw =
  let closed = with_mux mux (fun () -> mux.closed) in
  if not closed then begin
    heard mux;
    match
      (try Ok (Browser_stream_wire.decode_frame raw)
       with Browser_stream_wire.Wire_protocol_error message -> Error message)
    with
    | Error message -> protocol_fail mux message
    | Ok frame -> (
        match frame with
        | Browser_stream_wire.Open { stream_id; host; port; initial_window }
          ->
            handle_open mux ~stream_id ~host ~port ~initial_window
        | Browser_stream_wire.Data { stream_id; data } ->
            handle_data mux ~stream_id ~data
        | Browser_stream_wire.Window_update { stream_id; delta } ->
            handle_window_update mux ~stream_id ~delta
        | Browser_stream_wire.Fin { stream_id } -> handle_fin mux ~stream_id
        | Browser_stream_wire.Reset { stream_id; _ } ->
            handle_reset mux ~stream_id
        | Browser_stream_wire.Ping { token } ->
            with_mux mux (fun () ->
                enqueue_control_locked mux
                  (Browser_stream_wire.Pong { token }))
        | Browser_stream_wire.Pong _ -> ()
        | Browser_stream_wire.Goaway { reason; _ } ->
            shutdown mux 1000
              (if reason = "" then "peer goaway" else reason)
              false
        | Browser_stream_wire.Opened _ ->
            protocol_fail mux "Client may not send OPENED frames.")
  end

let feed_text mux =
  let closed = with_mux mux (fun () -> mux.closed) in
  if not closed then begin
    heard mux;
    protocol_fail mux
      "Text WebSocket frames are not permitted on browser stream tunnel."
  end

let socket_closed mux ~code ~reason = shutdown mux code reason false

let socket_error mux message = shutdown mux 1006 message true

let pong mux = heard mux

(** ServerMux.close: best-effort GOAWAY, then shutdown with the
    attachment close code. *)
let close ?(code = close_attachment_closed) ?(reason = "attachment closed")
    mux =
  let closed = with_mux mux (fun () -> mux.closed) in
  if not closed then begin
    if mux.socket.ready_state () = ws_open then
      (try
         ignore
           (mux.socket.send
              (Browser_stream_wire.encode_frame
                 (Browser_stream_wire.Goaway
                    {
                      code =
                        Browser_stream_wire.Reset_code.attachment_closed;
                      reason;
                    })))
       with _ -> ());
    shutdown mux code reason false
  end
