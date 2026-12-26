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
(* Connection_failed: TransportError::Connection (is_connect),
   protocol ConnectionFailed. Transport_error:
   TransportError::Network, protocol Stream. *)
type stream_error =
  | Idle_timeout
  | Connection_failed of string
  | Transport_error of string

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
  (* ococ distribution rule: sqrequest stays a separate
     program; discovery recognises the plain name and the
     platform-suffixed name, next to the executable first,
     then PATH. *)
  let names =
    [ "sqrequest"; "sqrequest-linux-x64"; "sqrequest-linux-arm64";
      "sqrequest-darwin-arm64"; "sqrequest-darwin-x64";
      "sqrequest-windows-x64.exe" ]
  in
  from_env
  @ List.map (Filename.concat exe_dir) names
  @ names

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
  let send_streaming_idle_sqrequest ~idle_timeout_ms ~activity req
      ~on_head on_chunk =
    match find_sqrequest () with
    | None ->
        Error
          (Transport_error
             "sqrequest companion binary not found: place sqrequest \
              (or sqrequest-linux-x64) next to the codex executable, \
              put it on PATH, or set OCCX_SQREQUEST_PATH to its path")
    | Some prog -> (
        let stdin_r, stdin_w = Unix.pipe () in
        let stdout_r, stdout_w = Unix.pipe () in
        let stderr_r, stderr_w = Unix.pipe () in
        (* the child must not inherit the parent ends, or it holds
           its own stdin write end open and never sees EOF *)
        List.iter Unix.set_close_on_exec [ stdin_w; stdout_r; stderr_r ];
        (* sqrequest's connect/head phase timeout defaults to 60s,
           but a slow model may not send the response head until
           first token; upstream waits stream_idle_timeout (300s).
           Align the companion's phase budget unless user set it. *)
        (match Sys.getenv_opt "SQREQUEST_PHASE_TIMEOUT_MS" with
        | Some _ -> ()
        | None ->
            if idle_timeout_ms > 0 then
              Unix.putenv "SQREQUEST_PHASE_TIMEOUT_MS"
                (string_of_int idle_timeout_ms));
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

  (* The native hyper-shaped engine (Codex_native_http)
     serves http and https (ALPN h2/http1.1) so header
     order/casing match reqwest; userinfo URLs, https/socks
     proxies and https without openssl keep the sqrequest
     engine, as do redirect hops the native engine cannot
     serve. *)
  let send_streaming_idle ~idle_timeout_ms ~activity req ~on_head
      on_chunk =
    let fallback (next : Codex_native_http.request) =
      match
        send_streaming_idle_sqrequest ~idle_timeout_ms ~activity
          {
            meth = next.meth;
            url = next.url;
            headers = next.headers;
            body = next.body;
          }
          ~on_head on_chunk
      with
      | Ok _ as ok -> ok
      | Error Idle_timeout -> Error Codex_native_http.Idle_timeout
      | Error (Connection_failed msg) ->
          Error (Codex_native_http.Connection_failed msg)
      | Error (Transport_error msg) ->
          Error (Codex_native_http.Transport_error msg)
    in
    match
      Codex_native_http.send_streaming_idle ~idle_timeout_ms ~activity
        ~fallback
        {
          Codex_native_http.meth = req.meth;
          url = req.url;
          headers = req.headers;
          body = req.body;
          client_identity = None;
        }
        ~on_head on_chunk
    with
    | Some (Ok _ as ok) -> ok
    | Some (Error Codex_native_http.Idle_timeout) -> Error Idle_timeout
    | Some (Error (Codex_native_http.Connection_failed msg)) ->
        Error (Connection_failed msg)
    | Some (Error (Codex_native_http.Transport_error msg)) ->
        Error (Transport_error msg)
    | Some (Error Codex_native_http.Deadline_timeout) -> Error Idle_timeout
    | Some (Error (Codex_native_http.Response_too_large max_bytes)) ->
        Error
          (Transport_error
             (Printf.sprintf "response body exceeds the %d byte limit"
                max_bytes))
    | Some (Error (Codex_native_http.Policy_denied denied)) ->
        Error
          (Transport_error
             (Codex_http_client.network_policy_denied_to_string denied))
    | None ->
        send_streaming_idle_sqrequest ~idle_timeout_ms ~activity req
          ~on_head on_chunk

  let send_streaming req on_chunk =
    match
      send_streaming_idle ~idle_timeout_ms:0 ~activity:Unix.gettimeofday req
        ~on_head:(fun _ _ -> ()) on_chunk
    with
    | Ok _ as ok -> ok
    | Error Idle_timeout -> Error "idle timeout waiting for SSE"
    | Error (Connection_failed msg) -> Error msg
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
  | Stream_failed of {
      error : Codex_api_error.t;
      (* True once any event (header or SSE) reached on_event:
         the inner request retry layer upstream wraps only the
         send, so a failure after delivery is outer-reconnect
         territory, never an inner retry (which would duplicate
         partial output). *)
      events_delivered : bool;
      head_received : bool;
    }

(* Non-2xx Responses response -> protocol error via the
   api_bridge ladder (terminal provider error, 503 capacity,
   400 invalid-request, 500 high-demand, 429 usage/retry-limit,
   else UnexpectedStatus with url/cf-ray/request-id). This is
   the wording exec surfaces; the raw ApiError Display
   ("api error 401: {json}") never reaches the user upstream. *)
let http_error_of_body ?url ?(headers = []) ~status body =
  let codex_err, _subreason =
    Codex_api_error.map_transport_http ?url ~status ~headers ~body ()
  in
  Codex_api_error.Protocol codex_err

(* Stream-side failure -> protocol error: ApiError::Stream and
   friends map through map_api_error (Stream becomes
   "stream disconnected before completion: ..."). *)
let protocol_error_of_api_error err =
  let codex_err, _retry_after = Codex_api_error.map_api_error err in
  Codex_api_error.Protocol codex_err

(* ResponsesHttpExecutor::responses_request_compression
   (core/src/client.rs): zstd only when the feature is enabled,
   the auth uses the codex backend, and the provider is the
   built-in OpenAI provider. Root passes the result as
   [~compression] to stream_responses_with_options_and_compression. *)
let responses_request_compression ~enable_request_compression ~auth
    ~provider =
  enable_request_compression
  &&
  (match auth with
   | Some auth -> Codex_auth.uses_codex_backend auth
   | None -> false)
  && Codex_provider_info.is_openai provider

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
    ?(compression = false) ~base_url ~headers ~request ~on_event () =
  let url = Codex_responses.responses_url ~base_url () in
  let body = Codex_json.to_string (Codex_responses.request_to_json request) in
  (* Request compression (core/src/client.rs
     responses_request_compression: enable_request_compression
     && codex-backend auth && OpenAI provider; the caller owns
     that gate, this layer owns the encoding): zstd level-3
     class frame via Codex_zstd_fse.zstd_compress_full plus
     content-encoding: zstd, unconditionally when requested
     (http-client prepare_encoded_json). A caller-set
     content-encoding is the upstream preparation error. *)
  let compression_conflict =
    compression
    && List.exists
         (fun (k, _) -> String.lowercase_ascii k = "content-encoding")
         headers
  in
  let body =
    if compression && not compression_conflict then
      Codex_zstd_fse.zstd_compress_full body
    else body
  in
  (* Default-client headers (originator/User-Agent) merge under
     caller headers; without them the sqrequest engine's own
     User-Agent leaks. Compatibility headers are derived from
     client_metadata when the caller assembled it but did not
     pass the header forms (x-codex-window-id /
     x-codex-turn-metadata / x-codex-beta-features). *)
  let has_header name =
    List.exists
      (fun (k, _) -> String.lowercase_ascii k = name)
      headers
  in
  let metadata_value key =
    match request.Codex_responses.client_metadata with
    | Some metadata -> List.assoc_opt key metadata
    | None -> None
  in
  (* Wire order matches the oracle capture / upstream
     extra_headers construction: beta-features, window-id,
     turn-metadata, then session headers (caller), accept,
     content-type, originator/user-agent. The stream-fields
     exclusion is the provider-header default
     (with_default_stream_exclusions, entry-or-insert: an
     explicit caller value wins). *)
  let compat_headers =
    let add name value =
      match value with
      | Some value when not (has_header name) -> [ (name, value) ]
      | _ -> []
    in
    add "x-codex-beta-features"
      (if metadata_value "x-codex-window-id" <> None then
         Some Codex_responses.default_beta_features
       else None)
    @ add "x-codex-window-id" (metadata_value "x-codex-window-id")
    @ add "x-codex-turn-metadata" (metadata_value "x-codex-turn-metadata")
    @ add "x-codex-exclude-stream-fields"
        (Some "delta.sequence_number,reasoning.added.encrypted_content")
  in
  let default_headers =
    List.filter
      (fun (name, _) -> not (has_header name))
      (Codex_auth.default_headers ())
  in
  (* Canonical wire order (upstream construction): provider
     headers first (custom + exclude-stream-fields), then
     build_responses_headers (exclude, beta, turn-state),
     compatibility headers (window, turn-metadata, parent,
     subagent), endpoint session headers (client-request,
     session, thread), accept, content-type/encoding,
     authorization (auth applied last in session.rs), and
     the default-client originator/user-agent. Unknown
     caller headers keep provider-header position. Duplicate
     names collapse to the first value, as HeaderMap insert
     replaces in place. *)
  let canonicalize headers =
    let rank name =
      match String.lowercase_ascii name with
      | "x-codex-exclude-stream-fields" -> 1
      | "x-codex-exclude" -> 2
      | "x-codex-beta-features" -> 3
      | "x-codex-turn-state" -> 4
      | "x-codex-window-id" -> 5
      | "x-codex-turn-metadata" -> 6
      | "x-codex-parent-thread-id" -> 7
      | "x-openai-subagent" -> 8
      | "x-oai-attestation" -> 9
      | "x-codex-routing-hint" -> 10
      | "x-codex-installation-id" -> 11
      | "x-client-request-id" -> 12
      | "session-id" -> 13
      | "thread-id" -> 14
      | "accept" -> 15
      | "content-type" -> 16
      | "content-encoding" -> 17
      | "authorization" -> 18
      | "originator" -> 19
      | "user-agent" -> 20
      | _ -> 0
    in
    let seen = ref [] in
    let deduped =
      List.filter
        (fun (name, _) ->
          let key = String.lowercase_ascii name in
          if List.mem key !seen then false
          else begin
            seen := key :: !seen;
            true
          end)
        headers
    in
    List.stable_sort
      (fun (a, _) (b, _) -> compare (rank a) (rank b))
      deduped
  in
  let req =
    {
      meth = "POST";
      url;
      headers =
        canonicalize
          (compat_headers @ headers
        @ (if has_header "accept" then []
           else [ ("accept", "text/event-stream") ])
        @ (if has_header "content-type" then []
           else [ ("content-type", "application/json") ])
        @ (if compression && not compression_conflict then
             [ ("content-encoding", "zstd") ]
           else [])
        @ default_headers);
      body = Some body;
    }
  in
  let decoder = Codex_sse.create_decoder () in
  let error_body = Buffer.create 1024 in
  let status_ref = ref 0 in
  let completed = ref false in
  let stream_error = ref None in
  let events_delivered = ref false in
  let head_received = ref false in
  let deliver ev =
    events_delivered := true;
    on_event ev
  in
  let last_activity = ref (Unix.gettimeofday ()) in
  let on_head status hdrs =
    status_ref := status;
    head_received := true;
    if status >= 200 && status < 300 then
      List.iter deliver (header_events hdrs)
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
                  deliver ev
              | Ok ev -> deliver ev
              | Error e -> stream_error := Some e)
          results
      end
    end
    else Buffer.add_string error_body chunk
  in
  if compression_conflict then
    Stream_failed
      {
        error =
          Codex_api_error.Protocol
            (Codex_api_error.Err_fatal
               "request compression was requested but \
                content-encoding is already set");
        events_delivered = false;
        head_received = false;
      }
  else
  match
    send_streaming_idle ~idle_timeout_ms
      ~activity:(fun () ->
        (* a held cyber advisory caps the poll at its 3s
           deadline (refusal.poll_timeout), expressed through
           the idle activity clock *)
        match Codex_sse.pending_deadline decoder with
        | Some deadline ->
            min !last_activity
              (deadline -. (float_of_int idle_timeout_ms /. 1000.0))
        | None -> !last_activity)
      req ~on_head on_chunk
  with
  | Error Idle_timeout ->
      Stream_failed
        {
          error =
            protocol_error_of_api_error
              (match Codex_sse.take_pending_error decoder with
              | Some pending -> pending
              | None -> Codex_sse.idle_timeout_error);
          events_delivered = !events_delivered;
          head_received = !head_received;
        }
  | Error (Connection_failed msg) ->
      Stream_failed
        {
          error =
            (match Codex_sse.take_pending_error decoder with
            | Some pending -> protocol_error_of_api_error pending
            | None ->
                Codex_api_error.Protocol
                  (Codex_api_error.Err_connection_failed msg));
          events_delivered = !events_delivered;
          head_received = !head_received;
        }
  | Error (Transport_error msg) ->
      Stream_failed
        {
          error =
            (match Codex_sse.take_pending_error decoder with
            | Some pending -> protocol_error_of_api_error pending
            | None ->
                Codex_api_error.Protocol (Codex_api_error.Err_stream msg));
          events_delivered = !events_delivered;
          head_received = !head_received;
        }
  | Ok (status, hdrs) ->
      if status >= 200 && status < 300 then
        match !stream_error with
        | Some e ->
            Stream_failed
              {
                error = protocol_error_of_api_error e;
                events_delivered = !events_delivered;
                head_received = true;
              }
        | None ->
            if !completed then Stream_ok
            else
              Stream_failed
                {
                  error =
                    protocol_error_of_api_error
                      (match Codex_sse.take_pending_error decoder with
                      | Some pending -> pending
                      | None -> Codex_sse.stream_closed_error);
                  events_delivered = !events_delivered;
                  head_received = true;
                }
      else
        let body = Buffer.contents error_body in
        Http_status
          {
            status;
            headers = hdrs;
            body;
            error = http_error_of_body ~url ~headers:hdrs ~status body;
          }

(* Retry schedule (model-provider-info ApiRetryConfig +
   core/src/responses_retry.rs): the inner request layer
   retries 5xx/transport failures up to request_max_retries
   (default 4, base delay 200ms, retry_429=false); the outer
   sampling layer reconnects up to stream_max_retries
   (default 5) when the protocol error's retry policy allows
   it, notifying "Reconnecting... {n}/{max} ({error})" before
   each wait. A 500 therefore makes (1+4) x (1+5) = 30
   requests, a 401 or SSE disconnect 6. [on_retry] lets the
   caller drop partial accumulators from the failed attempt;
   [sleep_ms] is injectable for tests. *)
let reconnecting_message ~retry_count ~max_retries error =
  Printf.sprintf "Reconnecting... %d/%d (%s)" retry_count max_retries
    (Codex_api_error.to_string error)

let server_retry_after_ms headers =
  let now_epoch_ms =
    Int64.of_float (Unix.gettimeofday () *. 1000.0)
  in
  match Codex_retry.retry_after_from_headers ~now_epoch_ms headers with
  | Some retry_after ->
      Some
        (Int64.to_int
           (Codex_retry.retry_after_remaining_delay_ms ~now_epoch_ms
              retry_after))
  | None -> None

type stream_retry_options = {
  request_max_retries : int;
  stream_max_retries : int;
  (* RetryConfig flags (model-provider-info): defaults
     retry_429=false, retry_5xx=true, retry_transport=true;
     a provider config that flips them passes them here. *)
  retry_429 : bool;
  retry_5xx : bool;
  retry_transport : bool;
  (* Feature::UnboundedConnectionRetries (default enabled):
     ConnectionFailed reconnects without consuming the stream
     retry budget, 5s doubling to 60s, "waiting for network".
     Root disables it for internal sessions, Amazon Bedrock,
     and post-turn compaction (responses_retry.rs gates). *)
  unbounded_connection_retries : bool;
  on_retry : string -> unit;
  sleep_ms : int -> unit;
}

let default_stream_retry_options =
  {
    request_max_retries = Codex_responses.default_request_max_retries;
    stream_max_retries = Codex_responses.default_stream_max_retries;
    retry_429 = false;
    retry_5xx = true;
    retry_transport = true;
    unbounded_connection_retries = true;
    on_retry = (fun _message -> ());
    sleep_ms = (fun ms -> Unix.sleepf (float_of_int ms /. 1000.0));
  }

(* Inner request retry layer (codex-client run_with_retry):
   wraps one attempt; retries 429/5xx per flags and transport
   failures that happen before the response head (the send),
   honouring Retry-After over backoff. Shared by the plain and
   unauthorized-recovery paths so both make 30 requests on a
   persistent 500. *)
let stream_responses_attempt_with_request_retry options
    ?send_streaming_idle ?idle_timeout_ms ?compression ~base_url ~headers
    ~request ~on_event () =
  let rec inner attempt =
    match
      stream_responses_attempt ?send_streaming_idle ?idle_timeout_ms
        ?compression ~base_url ~headers ~request ~on_event ()
    with
    | Http_status { status; headers = resp_headers; _ } as outcome ->
        if
          attempt < options.request_max_retries
          && ((options.retry_429 && status = 429)
              || (options.retry_5xx && status >= 500 && status < 600))
        then begin
          let retry_attempt = attempt + 1 in
          let delay_ms =
            match server_retry_after_ms resp_headers with
            | Some advised -> advised
            | None ->
                Int64.to_int
                  (Codex_retry.backoff ~base_delay_ms:200L
                     ~attempt:(Int64.of_int retry_attempt))
          in
          options.sleep_ms delay_ms;
          inner retry_attempt
        end
        else outcome
    | Stream_failed
        {
          error =
            Codex_api_error.Protocol
              ( Codex_api_error.Err_connection_failed _
              | Codex_api_error.Err_stream _
              | Codex_api_error.Err_request_timeout );
          head_received = false;
          _;
        } as outcome ->
        if options.retry_transport && attempt < options.request_max_retries
        then begin
          let retry_attempt = attempt + 1 in
          options.sleep_ms
            (Int64.to_int
               (Codex_retry.backoff ~base_delay_ms:200L
                  ~attempt:(Int64.of_int retry_attempt)));
          inner retry_attempt
        end
        else outcome
    | outcome -> outcome
  in
  inner 0

(* Outer sampling reconnect state (responses_retry.rs
   ResponsesStreamRetryState): bounded retries plus the
   unbounded connection-retry delay ladder. *)
type outer_retry_state = { retries : int; connection_delay_ms : int }

let initial_outer_retry_state =
  { retries = 0; connection_delay_ms = 5_000 }

let waiting_for_network_message error =
  Printf.sprintf "Reconnecting... waiting for network (%s)"
    (Codex_api_error.to_string error)

(* One outer-reconnect decision: Some (message, delay_ms,
   next_state) to reconnect, None to surface the error.
   ConnectionFailed under unbounded_connection_retries waits
   on the 5s->60s ladder without consuming the bounded
   budget; everything else follows retry_delay_ms within
   stream_max_retries. *)
let outer_retry_step options state ~codex_err ~error ~advised =
  let retry_count = state.retries + 1 in
  match
    Codex_api_error.retry_delay_ms codex_err ~retry_count
      ~server_retry_after_ms:advised
  with
  | None -> None
  | Some _delay_ms
    when options.unbounded_connection_retries
         && (match codex_err with
             | Codex_api_error.Err_connection_failed _ -> true
             | _ -> false) ->
      Some
        ( waiting_for_network_message error,
          state.connection_delay_ms,
          {
            state with
            connection_delay_ms =
              min 60_000 (state.connection_delay_ms * 2);
          } )
  | Some delay_ms when state.retries < options.stream_max_retries ->
      Some
        ( reconnecting_message ~retry_count
            ~max_retries:options.stream_max_retries error,
          delay_ms,
          { state with retries = retry_count } )
  | Some _ -> None

let stream_responses_with_options_and_compression options
    ?(compression = false) ~base_url ~headers ~request ~on_event () =
  let on_retry = options.on_retry in
  let sleep_ms = options.sleep_ms in
  let rec outer state =
    match
      stream_responses_attempt_with_request_retry options ~compression
        ~base_url ~headers ~request ~on_event ()
    with
    | Stream_ok -> Ok ()
    | (Http_status { error; _ } | Stream_failed { error; _ }) as outcome ->
        let codex_err =
          match error with
          | Codex_api_error.Protocol err -> err
          | other -> fst (Codex_api_error.map_api_error other)
        in
        let advised =
          match outcome with
          | Http_status { headers = resp_headers; _ } ->
              server_retry_after_ms resp_headers
          | _ -> None
        in
        (match
           outer_retry_step options state ~codex_err ~error ~advised
         with
        | Some (message, delay_ms, next_state) ->
            on_retry message;
            sleep_ms delay_ms;
            outer next_state
        | None -> Error error)
  in
  outer initial_outer_retry_state

(* Compat entry without the compression knob (existing root
   callers); compression callers use the _and_compression
   form above. *)
let stream_responses_with_options options ~base_url ~headers ~request
    ~on_event =
  stream_responses_with_options_and_compression options ~base_url ~headers
    ~request ~on_event ()

let stream_responses ~base_url ~headers ~request ~on_event =
  stream_responses_with_options default_stream_retry_options ~base_url
    ~headers ~request ~on_event
