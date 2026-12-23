(* Transport wiring for OCCX-012/013/014.
   Upstream: codex-client HttpTransport + codex-api endpoint
   session / endpoint/responses.rs + sse/responses.rs
   spawn_response_stream; login HTTP via
   login/src/auth/default_client.rs.
   Reuse per lion criterion: sqrequest/ is a standalone OCaml
   TLS/HTTP program with no opencode semantics in its frame
   contract, so it is driven as-is, exactly as ococ drives it
   (one-shot --curl-compat mode, sqrequest/README.md): one meta
   JSON line {url,method,headers} + raw body to EOF on stdin;
   "HTTP/1.1 <status> <text>\r\n" + headers + "\r\n" + streamed
   body on stdout; stderr + exit 1 on transport error. The
   companion binary is located next to the codex executable
   (ALIGNMENT 8-9 two-file distribution), then
   OCCX_SQREQUEST_PATH (internal override, dev/tests), then PATH.
   Request shaping (headers, body, URL) is codex semantics built
   by the caller; nothing opencode-shaped crosses this boundary.
   ococ lib/responses_ws.ml is the WS mechanism reference
   (Codex_responses_websocket); ococ lib/provider_responses.ml the Responses
   mechanism reference (Codex_responses / Codex_sse). *)

type http_request = {
  meth : string;
  url : string;
  headers : (string * string) list;
  body : string option;
}

type http_response = {
  status : int;
  headers : (string * string) list;
  body : string;
}

(* Streaming send contract. [send_streaming_idle] bounds the gap
   between activity points: [activity] returns the epoch time of
   the last activity (the caller moves it when a complete SSE
   event arrives, mirroring upstream timeout(idle_timeout) per
   eventsource poll); when the deadline passes with no complete
   event the child is killed and [Idle_timeout] is returned.
   Partial bytes do not count as activity. *)
type stream_error = Idle_timeout | Transport_error of string

module type TRANSPORT = sig
  val send : http_request -> (http_response, string) result

  val send_streaming :
    http_request ->
    (string -> unit) ->
    (int * (string * string) list, string) result

  val send_streaming_idle :
    idle_timeout_ms:int ->
    activity:(unit -> float) ->
    http_request ->
    on_head:(int -> (string * string) list -> unit) ->
    (string -> unit) ->
    (int * (string * string) list, stream_error) result
end

let sqrequest_candidates () =
  let exe_dir = Filename.dirname Sys.executable_name in
  let from_env =
    match Sys.getenv_opt "OCCX_SQREQUEST_PATH" with
    | Some p when p <> "" -> [ p ]
    | _ -> []
  in
  from_env @ [ Filename.concat exe_dir "sqrequest"; "sqrequest" ]

let find_sqrequest () =
  let executable p =
    try
      Unix.access p [ Unix.X_OK ];
      true
    with Unix.Unix_error _ -> false
  in
  let in_path name =
    match Sys.getenv_opt "PATH" with
    | None -> None
    | Some path ->
        String.split_on_char ':' path
        |> List.find_map (fun dir ->
               let p = Filename.concat dir name in
               if executable p then Some p else None)
  in
  List.find_map
    (fun cand ->
      if String.contains cand '/' then
        if executable cand then Some cand else None
      else in_path cand)
    (sqrequest_candidates ())

let meta_json req =
  Codex_json.to_string
    (Codex_json.obj
       [
         ("url", Codex_json.str req.url);
         ("method", Codex_json.str req.meth);
         (* Pair form, not an object: duplicate header names
           survive to sqrequest (its parser accepts
           [[name,value],...] for exactly this); see
           Codex_wire_plan.meta_json. *)
        ( "headers",
          Codex_json.arr
            (List.map
               (fun (k, v) ->
                 Codex_json.arr [ Codex_json.str k; Codex_json.str v ])
               req.headers) );
       ])

let write_all fd s =
  let b = Bytes.of_string s in
  let rec go off =
    if off < Bytes.length b then
      go (off + Unix.write fd b off (Bytes.length b - off))
  in
  go 0

(* Buffered reader over the sqrequest stdout pipe with an idle
   deadline. [fill] returns [`Data | `Eof | `Idle]; the deadline
   is recomputed from [activity] on every wait, so a caller that
   moves the activity point (complete SSE event) extends it. *)
type reader = {
  fd : Unix.file_descr;
  mutable buf : string;
  idle_timeout_s : float option;
  activity : unit -> float;
}

let reader_fill r =
  let wait =
    match r.idle_timeout_s with
    | None -> -1.0
    | Some idle ->
        let remaining = r.activity () +. idle -. Unix.gettimeofday () in
        if remaining <= 0.0 then 0.0 else remaining
  in
  let readable =
    try
      let readable, _, _ = Unix.select [ r.fd ] [] [] wait in
      Some readable
    with Unix.Unix_error (Unix.EINTR, _, _) -> None
  in
  match readable with
  | None -> `Retry
  | Some [] -> if r.idle_timeout_s = None then `Retry else `Idle
  | Some (_ :: _) -> (
      let chunk = Bytes.create 16384 in
      match Unix.read r.fd chunk 0 (Bytes.length chunk) with
      | 0 -> `Eof
      | n ->
          r.buf <- r.buf ^ Bytes.sub_string chunk 0 n;
          `Data
      | exception Unix.Unix_error (Unix.EINTR, _, _) -> `Retry)

let rec reader_line r =
  match String.index_opt r.buf '\n' with
  | Some i ->
      let line = String.sub r.buf 0 i in
      r.buf <- String.sub r.buf (i + 1) (String.length r.buf - i - 1);
      let line =
        if line <> "" && line.[String.length line - 1] = '\r' then
          String.sub line 0 (String.length line - 1)
        else line
      in
      `Line line
  | None -> (
      match reader_fill r with
      | `Data | `Retry -> reader_line r
      | `Eof -> `Eof
      | `Idle -> `Idle)

let rec reader_rest r on_chunk =
  if r.buf <> "" then begin
    on_chunk r.buf;
    r.buf <- ""
  end;
  match reader_fill r with
  | `Data | `Retry -> reader_rest r on_chunk
  | `Eof -> `Eof
  | `Idle -> `Idle

module Sqrequest_transport : TRANSPORT = struct
  let send_streaming_idle ~idle_timeout_ms ~activity req ~on_head on_chunk =
    match find_sqrequest () with
    | None ->
        Error
          (Transport_error
             "sqrequest companion binary not found (looked next to the \
              codex executable, OCCX_SQREQUEST_PATH, PATH)")
    | Some prog -> (
        let stdin_r, stdin_w = Unix.pipe () in
        let stdout_r, stdout_w = Unix.pipe () in
        let stderr_r, stderr_w = Unix.pipe () in
        (* the child must not inherit the parent ends, or it holds
           its own stdin write end open and never sees EOF *)
        List.iter Unix.set_close_on_exec [ stdin_w; stdout_r; stderr_r ];
        let pid =
          Unix.create_process prog [| prog; "--curl-compat" |] stdin_r
            stdout_w stderr_w
        in
        Unix.close stdin_r;
        Unix.close stdout_w;
        Unix.close stderr_w;
        let kill_child () =
          (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
          (try ignore (Unix.waitpid [] pid) with Unix.Unix_error _ -> ())
        in
        let result =
          try
            write_all stdin_w (meta_json req ^ "\n");
            (match req.body with
            | Some body -> write_all stdin_w body
            | None -> ());
            Unix.close stdin_w;
            let r =
              {
                fd = stdout_r;
                buf = "";
                idle_timeout_s =
                  (if idle_timeout_ms > 0 then
                     Some (float_of_int idle_timeout_ms /. 1000.0)
                   else None);
                activity;
              }
            in
            match reader_line r with
            | `Idle -> Error Idle_timeout
            | `Eof -> Error (Transport_error "sqrequest: no response head")
            | `Line status_line -> (
                let status =
                  try
                    Scanf.sscanf status_line "HTTP/%s %d" (fun _ code -> code)
                  with _ -> 0
                in
                let rec headers acc =
                  match reader_line r with
                  | `Idle -> `Idle
                  | `Eof | `Line "" -> `Done (List.rev acc)
                  | `Line line -> (
                      match String.index_opt line ':' with
                      | Some i ->
                          let k = String.sub line 0 i in
                          let v =
                            String.sub line (i + 1)
                              (String.length line - i - 1)
                          in
                          let v =
                            if v <> "" && v.[0] = ' ' then
                              String.sub v 1 (String.length v - 1)
                            else v
                          in
                          headers ((k, v) :: acc)
                      | None -> headers acc)
                in
                match headers [] with
                | `Idle -> Error Idle_timeout
                | `Done hdrs ->
                    on_head status hdrs;
                    (match reader_rest r on_chunk with
                    | `Idle -> Error Idle_timeout
                    | `Eof -> Ok (status, hdrs)))
          with Unix.Unix_error (err, fn, _) ->
            Error
              (Transport_error
                 (Printf.sprintf "sqrequest transport: %s (%s)"
                    (Unix.error_message err) fn))
        in
        match result with
        | Error Idle_timeout ->
            (* upstream drops the stream on idle timeout; the
               socket/child does not linger *)
            (try Unix.close stdout_r with _ -> ());
            (try Unix.close stderr_r with _ -> ());
            kill_child ();
            Error Idle_timeout
        | _ ->
            (try Unix.close stdout_r with _ -> ());
            let err_text =
              let buf = Buffer.create 256 in
              let chunk = Bytes.create 4096 in
              (try
                 let rec go () =
                   let n = Unix.read stderr_r chunk 0 (Bytes.length chunk) in
                   if n > 0 then begin
                     Buffer.add_subbytes buf chunk 0 n;
                     go ()
                   end
                 in
                 go ()
               with Unix.Unix_error _ -> ());
              Buffer.contents buf
            in
            (try Unix.close stderr_r with _ -> ());
            let _, proc_status = Unix.waitpid [] pid in
            (match (result, proc_status) with
            | Ok _, Unix.WEXITED 0 -> result
            | Ok _, _ ->
                Error
                  (Transport_error
                     (Printf.sprintf "sqrequest failed: %s"
                        (String.trim err_text)))
            | Error (Transport_error _), _ when String.trim err_text <> "" ->
                Error
                  (Transport_error
                     (Printf.sprintf "sqrequest failed: %s"
                        (String.trim err_text)))
            | Error _, _ -> result))

  let send_streaming req on_chunk =
    match
      send_streaming_idle ~idle_timeout_ms:0 ~activity:Unix.gettimeofday req
        ~on_head:(fun _ _ -> ()) on_chunk
    with
    | Ok _ as ok -> ok
    | Error Idle_timeout -> Error "idle timeout waiting for SSE"
    | Error (Transport_error msg) -> Error msg

  let send req =
    let body = Buffer.create 4096 in
    match send_streaming req (Buffer.add_string body) with
    | Ok (status, headers) ->
        Ok { status; headers; body = Buffer.contents body }
    | Error e -> Error e
end

(* ---------- Responses streaming (endpoint/responses.rs +
   sse/responses.rs spawn_response_stream) ---------- *)

let header_get headers name =
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = name then Some v else None)
    headers

(* Header-derived events, in upstream send order: ServerModel
   (openai-model), RateLimits snapshots, models etag refresh
   hint (x-models-etag wins over x-model-etag), then
   ServerReasoningIncluded (x-reasoning-included presence). *)
let header_events headers =
  let events = ref [] in
  let push e = events := e :: !events in
  (match header_get headers "openai-model" with
  | Some model -> push (Codex_sse.Server_model model)
  | None -> ());
  List.iter
    (fun snap -> push (Codex_sse.Rate_limits snap))
    (Codex_retry.parse_all_rate_limits headers);
  (match header_get headers "x-models-etag" with
  | Some etag when etag <> "" -> push (Codex_sse.Models_etag etag)
  | _ -> (
      match header_get headers "x-model-etag" with
      | Some etag when etag <> "" -> push (Codex_sse.Model_etag etag)
      | _ -> ()));
  if header_get headers "x-reasoning-included" <> None then
    push (Codex_sse.Server_reasoning_included true);
  List.rev !events

(* Outcome of one streaming attempt. [Http_status] is kept
   distinct so the 401 recovery loop (core/src/client.rs
   handle_unauthorized) can consume it; no SSE events are
   delivered for a non-2xx attempt. *)
type stream_outcome =
  | Stream_ok
  | Http_status of {
      status : int;
      headers : (string * string) list;
      body : string;
      error : Codex_api_error.t;
    }
  | Stream_failed of Codex_api_error.t

let http_error_of_body ~status body =
  let parsed =
    match Codex_json.of_string body with
    | Ok j ->
        Codex_api_error.parse_terminal_provider_error
          (Codex_json.get "error" j)
          (Some status)
    | Error _ -> None
  in
  match parsed with
  | Some e -> e
  | None -> Codex_api_error.Api { status; message = String.trim body }

(* One Responses streaming attempt over an injectable streaming
   transport (sqrequest in production). Events are delivered
   live, in upstream order, once the head confirms 2xx. The idle
   deadline starts at dispatch (endpoint/session.rs
   stream_with_deadline = now + stream_idle_timeout) and resets
   on every complete SSE event; expiry yields
   ApiError::Stream "idle timeout waiting for SSE", EOF before
   response.completed yields "stream closed before
   response.completed" (sse/responses.rs process_sse). *)
let stream_responses_attempt
    ?(send_streaming_idle = Sqrequest_transport.send_streaming_idle)
    ?(idle_timeout_ms = Codex_responses.default_stream_idle_timeout_ms)
    ~base_url ~headers ~request ~on_event () =
  let url = Codex_responses.responses_url ~base_url () in
  let body = Codex_json.to_string (Codex_responses.request_to_json request) in
  let req =
    {
      meth = "POST";
      url;
      headers =
        ("content-type", "application/json")
        :: ("accept", "text/event-stream")
        :: headers;
      body = Some body;
    }
  in
  let decoder = Codex_sse.create_decoder () in
  let error_body = Buffer.create 1024 in
  let status_ref = ref 0 in
  let completed = ref false in
  let stream_error = ref None in
  let last_activity = ref (Unix.gettimeofday ()) in
  let on_head status hdrs =
    status_ref := status;
    if status >= 200 && status < 300 then
      List.iter on_event (header_events hdrs)
  in
  let on_chunk chunk =
    if !status_ref >= 200 && !status_ref < 300 then begin
      if !stream_error = None && not !completed then begin
        let results, blocks = Codex_sse.feed_counted decoder chunk in
        if blocks > 0 then last_activity := Unix.gettimeofday ();
        List.iter
          (fun result ->
            if !stream_error = None then
              match result with
              | Ok (Codex_sse.Completed _ as ev) ->
                  completed := true;
                  on_event ev
              | Ok ev -> on_event ev
              | Error e -> stream_error := Some e)
          results
      end
    end
    else Buffer.add_string error_body chunk
  in
  match
    send_streaming_idle ~idle_timeout_ms
      ~activity:(fun () -> !last_activity)
      req ~on_head on_chunk
  with
  | Error Idle_timeout -> Stream_failed Codex_sse.idle_timeout_error
  | Error (Transport_error msg) -> Stream_failed (Codex_api_error.Transport msg)
  | Ok (status, hdrs) ->
      if status >= 200 && status < 300 then
        match !stream_error with
        | Some e -> Stream_failed e
        | None ->
            if !completed then Stream_ok
            else Stream_failed Codex_sse.stream_closed_error
      else
        let body = Buffer.contents error_body in
        Http_status
          {
            status;
            headers = hdrs;
            body;
            error = http_error_of_body ~status body;
          }

(* Single attempt, no 401 recovery (callers that need recovery
   use Codex_unauthorized_recovery.stream_responses). *)
let stream_responses ~base_url ~headers ~request ~on_event =
  match stream_responses_attempt ~base_url ~headers ~request ~on_event () with
  | Stream_ok -> Ok ()
  | Http_status { error; _ } -> Error error
  | Stream_failed e -> Error e
