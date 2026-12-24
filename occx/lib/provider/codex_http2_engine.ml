(* Native HTTP/2 client engine (provider partition).

   Upstream negotiates h2 by ALPN ([h2; http/1.1]) through
   reqwest/hyper and speaks RFC 9113 frames with RFC 7541
   HPACK. The frame/HPACK codecs and their validation
   semantics are transcribed in Codex_http2_codec (root wiring section 5);
   this module is the wire session that executes them: client
   preface, SETTINGS exchange, one request stream (HEADERS +
   DATA with connection/stream flow control), response
   HEADERS/CONTINUATION/trailers, PING acknowledgement,
   WINDOW_UPDATE replenishment, GOAWAY/RST_STREAM mapping.
   It runs over any byte channel (plain socket for
   prior-knowledge h2c, the openssl TLS helper's pipes for
   ALPN h2), so the TLS engine stays replaceable.

   Error wording follows reqwest/hyper surfaces the transport
   already maps: a failure before the response head is
   [Pre_head] ("error sending request", connection class),
   a failure mid-body is [Mid_body] with hyper's body-decode
   wording (network class). *)

module R = Codex_http2_codec

type error =
  | Idle_timeout
  | Pre_head of string
  | Mid_body of string

(* Advertised receive windows: 1 MiB stream window in our
   SETTINGS, connection window raised by the same delta over
   the 65,535 default with an initial WINDOW_UPDATE, and
   replenished as DATA is consumed. *)
let advertised_initial_window = 1_048_576

let client_settings =
  [
    R.Setting_enable_push false;
    R.Setting_initial_window_size advertised_initial_window;
  ]

type session = {
  read_fd : Unix.file_descr;
  write_fd : Unix.file_descr;
  mutable in_buf : string;
  mutable out_buf : string;
  idle_timeout_s : float option;
  activity : unit -> float;
  encoder : R.hpack_dynamic;
  decoder : R.hpack_dynamic;
  mutable peer_initial_window : int;
  mutable peer_max_frame : int;
  mutable peer_header_table_size : int;
  mutable table_size_update_pending : bool;
  mutable conn_send_window : int;
  mutable stream_send_window : int;
  mutable recv_pending_stream : int;
  mutable recv_pending_conn : int;
  mutable saw_server_settings : bool;
  mutable goaway : (int * int * string) option;
}

let stream_id = 1

let queue session bytes = session.out_buf <- session.out_buf ^ bytes

let queue_frame session frame =
  queue session (R.h2_encode_frame frame)

let flush_some session =
  if session.out_buf <> "" then begin
    let bytes = Bytes.of_string session.out_buf in
    match Unix.write session.write_fd bytes 0 (Bytes.length bytes) with
    | n ->
        session.out_buf <-
          String.sub session.out_buf n
            (String.length session.out_buf - n)
    | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> ()
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> ()
  end

let flush_all session =
  while session.out_buf <> "" do
    let _, writable, _ =
      Unix.select [] [ session.write_fd ] [] (-1.0)
    in
    if writable <> [] then flush_some session
  done

(* Wait until readable or writable (when output is pending),
   bounded by the idle deadline measured from [activity]. *)
let wait_io session =
  let timeout =
    match session.idle_timeout_s with
    | None -> -1.0
    | Some idle ->
        let remaining = session.activity () +. idle -. Unix.gettimeofday () in
        if remaining <= 0.0 then 0.0 else remaining
  in
  let write_set =
    if session.out_buf <> "" then [ session.write_fd ] else []
  in
  match
    Unix.select [ session.read_fd ] write_set [] timeout
  with
  | readable, writable, _ -> (readable <> [], writable <> [])
  | exception Unix.Unix_error (Unix.EINTR, _, _) -> (false, false)

type read_outcome = [ `Data | `Eof | `Idle | `Retry ]

let fill session : read_outcome =
  let readable, writable = wait_io session in
  if writable then flush_some session;
  if not readable then
    if session.idle_timeout_s <> None && not writable then `Idle
    else `Retry
  else begin
    let chunk = Bytes.create 65536 in
    match Unix.read session.read_fd chunk 0 (Bytes.length chunk) with
    | 0 -> `Eof
    | n ->
        session.in_buf <-
          session.in_buf ^ Bytes.sub_string chunk 0 n;
        `Data
    | exception Unix.Unix_error (Unix.EINTR, _, _) -> `Retry
    | exception Unix.Unix_error _ -> `Eof
  end

(* Next complete frame, or the reason none is coming. *)
let next_frame session =
  let rec go () =
    match
      R.h2_decode_frame ~max_frame_size:R.h2_default_max_frame_size
        session.in_buf
    with
    | Error name -> `Connection_error name
    | Ok (Some (frame, consumed)) ->
        session.in_buf <-
          String.sub session.in_buf consumed
            (String.length session.in_buf - consumed);
        `Frame frame
    | Ok None -> (
        match fill session with
        | `Data | `Retry -> go ()
        | `Eof -> `Eof
        | `Idle -> `Idle)
  in
  go ()

let replenish session =
  let threshold = advertised_initial_window / 2 in
  if session.recv_pending_conn >= threshold then begin
    queue_frame session
      (R.h2_window_update_frame ~stream_id:0
         ~increment:session.recv_pending_conn);
    session.recv_pending_conn <- 0
  end;
  if session.recv_pending_stream >= threshold then begin
    queue_frame session
      (R.h2_window_update_frame ~stream_id
         ~increment:session.recv_pending_stream);
    session.recv_pending_stream <- 0
  end;
  flush_some session

let apply_peer_settings session settings =
  List.iter
    (fun setting ->
      match setting with
      | R.Setting_initial_window_size value ->
          let delta = value - session.peer_initial_window in
          session.stream_send_window <-
            session.stream_send_window + delta;
          session.peer_initial_window <- value
      | R.Setting_max_frame_size value ->
          session.peer_max_frame <- value
      | R.Setting_header_table_size value ->
          if value <> session.peer_header_table_size then begin
            session.peer_header_table_size <- value;
            R.hpack_dynamic_resize session.encoder value;
            session.table_size_update_pending <- true
          end
      | _ -> ())
    settings

(* Send HEADERS (fragmented at the peer frame size) and queue
   DATA as flow-control windows allow. [body_pos] advances in
   the caller's loop as WINDOW_UPDATEs arrive. *)
let queue_headers session fields ~end_stream =
  let block =
    (if session.table_size_update_pending then begin
       session.table_size_update_pending <- false;
       R.hpack_encode_table_size_update
         session.peer_header_table_size
     end
     else "")
    ^ R.hpack_encode_block session.encoder fields
  in
  let max_frame = max 1 session.peer_max_frame in
  let rec fragments pos first =
    let remaining = String.length block - pos in
    let take = min remaining max_frame in
    let last = pos + take >= String.length block in
    let flags =
      (if last then R.h2_flag_end_headers else 0)
      lor if first && end_stream then R.h2_flag_end_stream else 0
    in
    queue_frame session
      {
        R.frame_type =
          (if first then R.H2_headers else R.H2_continuation);
        frame_flags = flags;
        frame_stream_id = stream_id;
        frame_payload = String.sub block pos take;
      };
    if not last then fragments (pos + take) false
  in
  fragments 0 true

let send_request ~read_fd ~write_fd ~initial_buf ~idle_timeout_s
    ~activity ~meth ~scheme ~authority ~path ~headers ~body
    ~on_head on_chunk =
  let session =
    {
      read_fd;
      write_fd;
      in_buf = initial_buf;
      out_buf = "";
      idle_timeout_s;
      activity;
      encoder = R.hpack_dynamic_create ();
      decoder = R.hpack_dynamic_create ();
      peer_initial_window = R.h2_default_initial_window;
      peer_max_frame = R.h2_default_max_frame_size;
      peer_header_table_size = 4096;
      table_size_update_pending = false;
      conn_send_window = R.h2_default_initial_window;
      stream_send_window = R.h2_default_initial_window;
      recv_pending_stream = 0;
      recv_pending_conn = 0;
      saw_server_settings = false;
      goaway = None;
    }
  in
  (try Unix.set_nonblock write_fd with Unix.Unix_error _ -> ());
  let body = Option.value body ~default:"" in
  let has_body = body <> "" || List.mem meth [ "POST"; "PUT"; "PATCH" ] in
  let fields =
    R.h2_request_fields ~meth ~scheme ~authority ~path headers
  in
  let fields =
    if
      has_body
      && not
           (List.exists
              (fun (name, _) -> name = "content-length")
              fields)
    then
      fields
      @ [ ("content-length", string_of_int (String.length body)) ]
    else fields
  in
  (* Client connection preface: magic + SETTINGS + connection
     WINDOW_UPDATE raising the receive window to the
     advertised size, then the request HEADERS. *)
  queue session R.h2_client_preface;
  queue_frame session (R.h2_settings_frame client_settings);
  queue_frame session
    (R.h2_window_update_frame ~stream_id:0
       ~increment:
         (advertised_initial_window - R.h2_default_initial_window));
  queue_headers session fields ~end_stream:(not has_body);
  flush_some session;
  let body_pos = ref 0 in
  let body_done = ref (not has_body) in
  let head = ref None in
  let trailers = ref [] in
  let block_state = ref R.Block_idle in
  let pending_block_end_stream = ref false in
  let fail message =
    if !head = None then Error (Pre_head message)
    else Error (Mid_body message)
  in
  let queue_body () =
    if not !body_done then begin
      let remaining = String.length body - !body_pos in
      if remaining = 0 then begin
        (* empty body still needs the END_STREAM DATA frame *)
        queue_frame session
          {
            R.frame_type = R.H2_data;
            frame_flags = R.h2_flag_end_stream;
            frame_stream_id = stream_id;
            frame_payload = "";
          };
        body_done := true
      end
      else begin
        let allowed =
          min session.conn_send_window session.stream_send_window
        in
        let take =
          min remaining (min allowed session.peer_max_frame)
        in
        if take > 0 then begin
          let last = !body_pos + take >= String.length body in
          queue_frame session
            {
              R.frame_type = R.H2_data;
              frame_flags =
                (if last then R.h2_flag_end_stream else 0);
              frame_stream_id = stream_id;
              frame_payload = String.sub body !body_pos take;
            };
          session.conn_send_window <-
            session.conn_send_window - take;
          session.stream_send_window <-
            session.stream_send_window - take;
          body_pos := !body_pos + take;
          if last then body_done := true
        end
      end;
      flush_some session
    end
  in
  let handle_header_block block end_stream =
    match
      R.hpack_decode_block session.decoder
        ~settings_max_table_size:4096 block
    with
    | Error name -> `Fail ("http2 error: " ^ name)
    | Ok fields -> (
        match R.h2_validate_field_list ~is_response:true fields with
        | Error name -> `Fail ("http2 error: " ^ name)
        | Ok () -> (
            let status =
              List.assoc_opt ":status" fields
              |> Option.map int_of_string_opt
              |> Option.join
            in
            let regular =
              List.filter
                (fun (name, _) ->
                  String.length name = 0 || name.[0] <> ':')
                fields
            in
            match (!head, status) with
            | None, Some code when code >= 100 && code < 200 ->
                (* informational head; the final head follows *)
                `Continue
            | None, Some code ->
                head := Some (code, regular);
                on_head code regular;
                if end_stream then `Done else `Continue
            | None, None -> `Fail "http2 error: PROTOCOL_ERROR"
            | Some _, _ ->
                (* trailers *)
                trailers := !trailers @ regular;
                if end_stream then `Done else `Continue))
  in
  let rec loop () =
    queue_body ();
    match next_frame session with
    | `Idle -> Error Idle_timeout
    | `Eof ->
        fail
          (if !head = None then "error sending request"
           else
             "error decoding response body: request or response \
              body error: end of file before message length \
              reached")
    | `Connection_error name -> fail ("http2 error: " ^ name)
    | `Frame frame -> handle_frame frame
  and handle_frame frame =
    let open R in
    if not session.saw_server_settings then begin
      if frame.frame_type <> H2_settings then
        fail "error sending request"
      else begin
        session.saw_server_settings <- true;
        handle_settings frame
      end
    end
    else
      match frame.frame_type with
      | H2_settings -> handle_settings frame
      | H2_ping -> (
          match R.h2_ping_decision frame with
          | `Send_ack payload ->
              queue_frame session (R.h2_ping_frame ~ack:true payload);
              flush_some session;
              loop ()
          | `Ack_received -> loop ()
          | `Connection_error name -> fail ("http2 error: " ^ name)
          | `Not_ping -> loop ())
      | H2_window_update -> (
          match R.h2_parse_window_update frame with
          | Error name -> fail ("http2 error: " ^ name)
          | Ok 0 -> fail "http2 error: PROTOCOL_ERROR"
          | Ok increment ->
              if frame.frame_stream_id = 0 then
                session.conn_send_window <-
                  session.conn_send_window + increment
              else if frame.frame_stream_id = stream_id then
                session.stream_send_window <-
                  session.stream_send_window + increment;
              loop ())
      | H2_goaway ->
          (match R.h2_parse_goaway frame.frame_payload with
          | Some (last, code, debug) ->
              session.goaway <- Some (last, code, debug)
          | None -> ());
          (* a GOAWAY covering our stream lets it finish; one
             refusing it (last < stream_id, stream not yet
             processed) is retryable at the transport layer *)
          (match session.goaway with
          | Some (last, code, _)
            when last < stream_id && !head = None ->
              fail
                (Printf.sprintf "http2 error: %s"
                   (R.h2_error_name code))
          | _ -> loop ())
      | H2_rst_stream ->
          if frame.frame_stream_id = stream_id then
            let code =
              Option.value
                (R.h2_read_u32 frame.frame_payload 0)
                ~default:2
            in
            fail
              (Printf.sprintf "http2 error: %s"
                 (R.h2_error_name code))
          else loop ()
      | H2_push_promise ->
          (* push is disabled in our SETTINGS; refuse the
             promised stream but keep the connection *)
          let promised =
            match R.h2_read_u32 frame.frame_payload 0 with
            | Some value -> value land 0x7fff_ffff
            | None -> 0
          in
          if promised <> 0 then
            queue_frame session
              (R.h2_rst_stream_frame ~stream_id:promised
                 ~error_code:7);
          (match R.h2_header_block_feed !block_state frame with
          | Ok (state, _) ->
              block_state := state;
              flush_some session;
              loop ()
          | Error name -> fail ("http2 error: " ^ name))
      | H2_headers | H2_continuation -> (
          let end_stream =
            frame.frame_type = H2_headers
            && frame.frame_flags land R.h2_flag_end_stream <> 0
          in
          if frame.frame_type = H2_headers then
            pending_block_end_stream := end_stream;
          match R.h2_header_block_feed !block_state frame with
          | Error name -> fail ("http2 error: " ^ name)
          | Ok (state, None) ->
              block_state := state;
              loop ()
          | Ok (state, Some block) -> (
              block_state := state;
              match
                handle_header_block block
                  !pending_block_end_stream
              with
              | `Continue -> loop ()
              | `Done -> finish ()
              | `Fail message -> fail message))
      | H2_data ->
          if frame.frame_stream_id <> stream_id then loop ()
          else begin
            let payload = frame.frame_payload in
            session.recv_pending_conn <-
              session.recv_pending_conn + String.length payload;
            session.recv_pending_stream <-
              session.recv_pending_stream + String.length payload;
            match
              R.h2_strip_padding
                ~padded:
                  (frame.frame_flags land R.h2_flag_padded <> 0)
                payload
            with
            | Error name -> fail ("http2 error: " ^ name)
            | Ok data ->
                if data <> "" then on_chunk data;
                replenish session;
                if
                  frame.frame_flags land R.h2_flag_end_stream
                  <> 0
                then finish ()
                else loop ()
          end
      | H2_priority | H2_unknown _ -> loop ()
  and handle_settings frame =
    match R.h2_parse_settings frame with
    | Error name -> fail ("http2 error: " ^ name)
    | Ok settings ->
        if frame.frame_flags land R.h2_flag_ack = 0 then begin
          apply_peer_settings session settings;
          queue_frame session R.h2_settings_ack_frame;
          flush_some session
        end;
        loop ()
  and finish () =
    match !head with
    | Some (status, headers) -> Ok (status, headers @ !trailers)
    | None -> fail "error sending request"
  in
  let result =
    try loop ()
    with Unix.Unix_error (err, _, _) ->
      fail (Unix.error_message err)
  in
  (try Unix.clear_nonblock write_fd with Unix.Unix_error _ -> ());
  result
