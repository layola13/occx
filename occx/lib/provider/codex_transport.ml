(* Transport wiring point for OCCX-012/013/014.
   Upstream: codex-client HttpTransport + codex-api endpoint
   session; login HTTP via login/src/auth/default_client.rs.
   Reuse plan: ococ sqrequest/ (pure OCaml TLS/HTTP/WS companion
   binary, ALIGNMENT 8-9) driven as a subprocess, as ococ does
   today; ococ lib/responses_ws.ml is the WS mechanism reference.
   First pass: interface + explicit STUBs only, no dune
   dependency on the ococ main library. Every stub names its
   upstream file and the remaining work. *)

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

module type TRANSPORT = sig
  val send : http_request -> (http_response, string) result
  val send_streaming :
    http_request -> (string -> unit) -> (int * (string * string) list, string) result
end

let stub_error what upstream =
  Error
    (Printf.sprintf "STUB: %s not implemented yet (upstream: %s)" what
       upstream)

(* STUB: sqrequest subprocess transport.
   TODO(occx): spawn sqrequest next to the codex binary, frame
   request/response, map proxy env + TLS shape; verify ChatGPT
   backend accepts the transport (plan OCCX-014). *)
module Stub_transport : TRANSPORT = struct
  let send _req =
    stub_error "HTTP transport via sqrequest" "codex-client/src/lib.rs"

  let send_streaming _req _on_chunk =
    stub_error "streaming HTTP transport via sqrequest"
      "codex-api/src/endpoint/responses.rs"
end

(* STUB: browser OAuth callback server (bind 127.0.0.1:1455,
   fallback 1457, /auth/callback, /cancel, success page).
   Authorize URL + PKCE + callback validation are real in
   codex_auth.ml. Upstream: login/src/server.rs,
   login/src/success_page.rs. TODO(occx): tiny_http equivalent
   over Unix sockets, open browser, exchange code, persist. *)
let run_login_server_stub ~issuer:_ ~client_id:_ =
  stub_error "browser login server" "login/src/server.rs"

(* STUB: device code polling loop (15 min, interval from
   usercode response). Payloads/prompt are real in codex_auth.ml.
   Upstream: login/src/device_code_auth.rs. *)
let run_device_code_login_stub ~issuer:_ ~client_id:_ =
  stub_error "device code login polling" "login/src/device_code_auth.rs"

(* STUB: token exchange / refresh / revoke HTTP calls.
   Bodies and endpoints are real in codex_auth.ml.
   Upstream: login/src/server.rs exchange_code_for_tokens,
   login/src/auth/manager.rs request_chatgpt_token_refresh,
   login/src/auth/revoke.rs. *)
let exchange_code_stub ~issuer:_ ~client_id:_ ~redirect_uri:_ ~pkce:_ ~code:_
    =
  stub_error "authorization code exchange" "login/src/server.rs"

let refresh_tokens_stub ~endpoint:_ ~client_id:_ ~refresh_token:_ =
  stub_error "token refresh" "login/src/auth/manager.rs"

let revoke_tokens_stub ~endpoint:_ ~refresh_token:_ =
  stub_error "token revocation" "login/src/auth/revoke.rs"

(* STUB: Responses streaming POST + SSE consumption over the
   transport. Request body/headers and SSE state machine are
   real in codex_responses.ml / codex_sse.ml.
   Upstream: codex-api/src/endpoint/responses.rs,
   codex-api/src/sse/responses.rs spawn_response_stream.
   TODO(occx): 401 -> refresh -> retry once (manager.rs
   UnauthorizedRecovery), rate-limit header snapshots
   (codex-api/src/rate_limits.rs), models etag hints
   (codex-api/src/responses_headers.rs). *)
let stream_responses_stub ~base_url:_ ~headers:_ ~request:_ =
  stub_error "Responses streaming request"
    "codex-api/src/endpoint/responses.rs"

(* STUB: models catalog remote refresh (GET models?client_version=,
   etag revalidation, models_cache.json store).
   Strategy/cache logic is real in codex_models.ml.
   Upstream: codex-api/src/endpoint/models.rs,
   models-manager/src/manager.rs, model-provider/src/
   models_endpoint.rs. *)
let refresh_models_stub ~base_url:_ ~client_version:_ ~strategy:_ =
  stub_error "models catalog refresh" "codex-api/src/endpoint/models.rs"

(* STUB: Responses-over-WebSocket (response.create frames,
   beta headers). Frame body builder is real in
   codex_responses.ml (ws_request_to_json).
   Upstream: codex-api/src/endpoint/responses_websocket.rs;
   ococ reuse candidate lib/responses_ws.ml. *)
let responses_websocket_stub ~base_url:_ ~headers:_ ~request:_ =
  stub_error "Responses websocket transport"
    "codex-api/src/endpoint/responses_websocket.rs"

(* ---------- sqrequest subprocess transport (vertical slice step 2) --
   Reuse per lion criterion: sqrequest/ is a standalone OCaml
   TLS/HTTP program with no opencode semantics in its frame
   contract, so it is driven as-is, exactly as ococ drives it
   (one-shot --curl-compat mode, sqrequest/README.md): one meta
   JSON line {url,method,headers} + raw body to EOF on stdin;
   "HTTP/1.1 <status> <text>\r\n" + headers + "\r\n" + streamed
   body on stdout; stderr + exit 1 on transport error.  The
   companion binary is located next to the codex executable
   (ALIGNMENT 8-9 two-file distribution), then
   OCCX_SQREQUEST_PATH (internal override, dev/tests), then PATH.
   Request shaping (headers, body, URL) is codex semantics built
   by the caller; nothing opencode-shaped crosses this boundary. *)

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
         ( "headers",
           Codex_json.obj
             (List.map (fun (k, v) -> (k, Codex_json.str v)) req.headers) );
       ])

(* Read one \r\n- or \n-terminated line from a buffered reader. *)
type reader = { fd : Unix.file_descr; mutable buf : string }

let reader_fill r =
  let chunk = Bytes.create 8192 in
  let n = Unix.read r.fd chunk 0 (Bytes.length chunk) in
  if n = 0 then false
  else begin
    r.buf <- r.buf ^ Bytes.sub_string chunk 0 n;
    true
  end

let reader_line r =
  let rec go () =
    match String.index_opt r.buf '\n' with
    | Some i ->
        let line = String.sub r.buf 0 i in
        r.buf <- String.sub r.buf (i + 1) (String.length r.buf - i - 1);
        let line =
          if line <> "" && line.[String.length line - 1] = '\r' then
            String.sub line 0 (String.length line - 1)
          else line
        in
        Some line
    | None -> if reader_fill r then go () else None
  in
  go ()

let reader_rest r on_chunk =
  if r.buf <> "" then begin
    on_chunk r.buf;
    r.buf <- ""
  end;
  let chunk = Bytes.create 16384 in
  let rec go () =
    let n = Unix.read r.fd chunk 0 (Bytes.length chunk) in
    if n > 0 then begin
      on_chunk (Bytes.sub_string chunk 0 n);
      go ()
    end
  in
  go ()

let write_all fd s =
  let b = Bytes.of_string s in
  let rec go off =
    if off < Bytes.length b then
      go (off + Unix.write fd b off (Bytes.length b - off))
  in
  go 0

module Sqrequest_transport : TRANSPORT = struct
  let send_streaming req on_chunk =
    match find_sqrequest () with
    | None ->
        Error
          "sqrequest companion binary not found (looked next to the \
           codex executable, OCCX_SQREQUEST_PATH, PATH)"
    | Some prog -> (
        let stdin_r, stdin_w = Unix.pipe () in
        let stdout_r, stdout_w = Unix.pipe () in
        let stderr_r, stderr_w = Unix.pipe () in
        (* the child must not inherit the parent ends, or it holds
           its own stdin write end open and never sees EOF *)
        List.iter Unix.set_close_on_exec
          [ stdin_w; stdout_r; stderr_r ];
        let pid =
          Unix.create_process prog
            [| prog; "--curl-compat" |]
            stdin_r stdout_w stderr_w
        in
        Unix.close stdin_r;
        Unix.close stdout_w;
        Unix.close stderr_w;
        let result =
          try
            write_all stdin_w (meta_json req ^ "\n");
            (match req.body with
            | Some body -> write_all stdin_w body
            | None -> ());
            Unix.close stdin_w;
            let r = { fd = stdout_r; buf = "" } in
            match reader_line r with
            | None -> Error "sqrequest: no response head"
            | Some status_line -> (
                let status =
                  try
                    Scanf.sscanf status_line "HTTP/%s %d" (fun _ code ->
                        code)
                  with _ -> 0
                in
                let rec headers acc =
                  match reader_line r with
                  | None | Some "" -> List.rev acc
                  | Some line -> (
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
                let hdrs = headers [] in
                reader_rest r on_chunk;
                Ok (status, hdrs))
          with Unix.Unix_error (err, fn, _) ->
            Error
              (Printf.sprintf "sqrequest transport: %s (%s)"
                 (Unix.error_message err) fn)
        in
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
        match (result, proc_status) with
        | Ok _, Unix.WEXITED 0 -> result
        | Ok _, _ ->
            Error
              (Printf.sprintf "sqrequest failed: %s"
                 (String.trim err_text))
        | Error _, _ when String.trim err_text <> "" ->
            Error
              (Printf.sprintf "sqrequest failed: %s"
                 (String.trim err_text))
        | Error _, _ -> result)

  let send req =
    let body = Buffer.create 4096 in
    match send_streaming req (Buffer.add_string body) with
    | Ok (status, headers) ->
        Ok { status; headers; body = Buffer.contents body }
    | Error e -> Error e
end

(* Responses streaming over the real transport: POST the request
   body built by Codex_responses, feed body chunks into the SSE
   decoder (Codex_sse), deliver events in upstream order.
   Non-2xx: body collected and mapped through Codex_api_error.
   Still STUB: 401 -> refresh -> retry once, rate-limit header
   snapshots, stream idle timeout / retry policy (OCCX-014
   remainder); labelled, not silently dropped. *)
let stream_responses ~base_url ~headers ~request ~on_event =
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
  (* We cannot know the status until the head arrives, and chunks
     follow immediately; buffer events and only deliver on 2xx by
     holding them until send_streaming returns the status.  SSE
     event order is preserved. *)
  let pending = ref [] in
  match
    Sqrequest_transport.send_streaming req (fun chunk ->
        Buffer.add_string error_body chunk;
        List.iter
          (fun ev -> pending := ev :: !pending)
          (Codex_sse.feed decoder chunk))
  with
  | Error e -> Error (Codex_api_error.Transport e)
  | Ok (status, _hdrs) ->
      status_ref := status;
      if status >= 200 && status < 300 then begin
        let events = List.rev !pending in
        let rec deliver = function
          | [] -> Ok ()
          | Ok ev :: rest ->
              on_event ev;
              deliver rest
          | Error e :: _ -> Error e
        in
        match deliver events with
        | Error e -> Error e
        | Ok () ->
            if
              List.exists
                (function
                  | Ok (Codex_sse.Completed _) -> true | _ -> false)
                events
            then Ok ()
            else Error Codex_sse.stream_closed_error
      end
      else
        let body = Buffer.contents error_body in
        let parsed =
          match Codex_json.of_string body with
          | Ok j ->
              Codex_api_error.parse_terminal_provider_error
                (Codex_json.get "error" j)
                (Some status)
          | Error _ -> None
        in
        Error
          (match parsed with
          | Some e -> e
          | None ->
              Codex_api_error.Api { status; message = String.trim body })
