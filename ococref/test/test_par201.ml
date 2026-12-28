(* par201: event/subscribe dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, probes only 127.0.0.1; 73-case
   auth/method/path/types/header matrix, all 110 candidate
   types individually, live session.created/renamed/deleted
   delivery + types filter + rpc filter, heartbeat at 15s,
   disconnect, plus framing variants: 204, HTTP/1.0, Expect,
   HEAD, preflight, bare parse errors).
   Already matched: frames, envelope, filter, heartbeat,
   auth (Basic/auth_token b64), methods, paths, decode errors.
   Diffs fixed:
   - ?types= accepted nine types the original rejects (400):
     server.connected, session.message.content.updated,
     session.usage.recorded, session.asset.{added,updated,
     removed}, experimental.space.{updated,deleted,resync}.
     The subscribe enum is 102 types (original /openapi.json);
     the publish manifest keeps all of them.
   - Wire framing: Node's canonical Date/Connection/
     Keep-Alive: timeout=60/Transfer-Encoding after the
     framework headers, content-length before allow-origin/
     vary/content-encoding, allow-origin before vary (SSE
     head and errors), empty-body 404/405 chunked instead of
     content-length: 0, 204/304/HEAD-empty with neither,
     preflight allow-origin first, bare 400/431 as status
     line + Connection: close only, unread-Expect lowercase
     connection: close before Date, HTTP/1.0 never kept alive.
   Residuals: gzip body bytes (compression level), legacy
   Web bundle on non-api paths. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par201: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let index_of haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    if i + nl > hl then -1
    else if String.sub haystack i nl = needle then i
    else go (i + 1)
  in
  go 0

let before haystack a b =
  let ia = index_of haystack a and ib = index_of haystack b in
  ia >= 0 && ib >= 0 && ia < ib

let request_of ?(version = "HTTP/1.1") method_ path headers =
  match
    Http_server.parse_request
      (Printf.sprintf "%s %s %s\r\nhost: localhost\r\n%s\r\n" method_ path
         version headers)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  (* subscribe enum: 102 of the 111 manifest types *)
  check "subscribe count" (List.length Protocol.subscribe_event_types = 102);
  List.iter
    (fun type_ ->
      check ("excluded " ^ type_)
        (not (Protocol.is_subscribe_event_type type_));
      check ("manifest keeps " ^ type_) (Protocol.is_event_type type_);
      check ("invalid " ^ type_) (Server_sse.invalid_types [ type_ ] <> []))
    Protocol.subscribe_excluded_event_types;
  List.iter
    (fun type_ ->
      check ("subscribe " ^ type_) (Protocol.is_subscribe_event_type type_))
    [
      "session.created";
      "session.usage.updated";
      "env_secret.updated";
      "worktree.resolved";
      "rpc.";
      "rpc.foo";
    ];
  check "rpc bare invalid" (not (Protocol.is_subscribe_event_type "rpc"));
  (* SSE head framing *)
  let head =
    Server_sse.response_head_for
      (request_of "GET" "/api/event" "origin: http://localhost:3000\r\n")
  in
  check "sse acao before vary"
    (before head "access-control-allow-origin:" "vary: Origin");
  check "sse vary before Date" (before head "vary: Origin" "Date: ");
  check "sse Date before Connection"
    (before head "Date: " "Connection: keep-alive");
  check "sse keep-alive timeout"
    (contains head "Connection: keep-alive\r\nKeep-Alive: timeout=60\r\n");
  check "sse chunked last"
    (contains head "Transfer-Encoding: chunked\r\n\r\n");
  let head10 =
    Server_sse.response_head_for
      (request_of ~version:"HTTP/1.0" "GET" "/api/event"
         "connection: keep-alive\r\n")
  in
  check "http10 stream close" (contains head10 "Connection: close");
  check "http10 stream no chunked" (not (contains head10 "chunked"));
  check "http10 never keep-alive"
    (not
       (Http_server.keep_alive_of_request
          (request_of ~version:"HTTP/1.0" "GET" "/api/session"
             "connection: keep-alive\r\n")));
  (* render framing: order, case, length position *)
  let rendered =
    Http_server.render_response ~keep_alive:true
      {
        Http_server.status = 401;
        headers =
          [
            ("www-authenticate", "Basic realm=\"Secure Area\"");
            ("content-type", "application/json");
            ("vary", "Origin, Accept-Encoding");
            ("access-control-allow-origin", "http://localhost:3000");
          ];
        body = "{}";
      }
  in
  check "length after content-type"
    (before rendered "content-type:" "content-length: 2");
  check "length before acao"
    (before rendered "content-length: 2" "access-control-allow-origin:");
  check "acao before vary" (before rendered "access-control-allow-origin:" "vary:");
  check "vary before Date" (before rendered "vary:" "Date: ");
  check "render keep-alive timeout"
    (contains rendered "Connection: keep-alive\r\nKeep-Alive: timeout=60\r\n");
  (* empty-body chunked, 204 neither, bare parse error *)
  let empty404 =
    Http_server.render_response ~keep_alive:true
      {
        Http_server.status = 404;
        headers = [ ("vary", "Origin") ];
        body = "";
      }
  in
  check "empty 404 chunked"
    (contains empty404 "Transfer-Encoding: chunked\r\n\r\n0\r\n\r\n");
  check "empty 404 no length" (not (contains empty404 "content-length"));
  let no_content =
    Http_server.render_response ~keep_alive:true
      {
        Http_server.status = 204;
        headers = [ ("vary", "Origin") ];
        body = "";
      }
  in
  check "204 no length" (not (contains no_content "content-length"));
  check "204 no chunked" (not (contains no_content "chunked"));
  check "bare 400"
    (Http_server.render_response
       { Http_server.status = 400; headers = []; body = "" }
    = "HTTP/1.1 400 Bad Request\r\nConnection: close\r\n\r\n");
  check "bare 431"
    (Http_server.render_response
       { Http_server.status = 431; headers = []; body = "" }
    = "HTTP/1.1 431 Request Header Fields Too Large\r\n\
       Connection: close\r\n\r\n");
  (* preflight order *)
  let preflight =
    Http_server.handle
      ~handler:(fun _ _ _ -> None)
      (request_of "OPTIONS" "/api/event"
         "origin: http://localhost:3000\r\n\
          access-control-request-method: GET\r\n\
          access-control-request-headers: authorization\r\n")
  in
  let rendered = Http_server.render_response ~keep_alive:true preflight in
  check "preflight acao first"
    (before rendered "access-control-allow-origin:" "vary:");
  check "preflight vary before methods"
    (before rendered "vary:" "access-control-allow-methods:");
  check "preflight no length" (not (contains rendered "content-length"));
  check "preflight no pseudo" (not (contains rendered "x-preflight"));
  (* HEAD empty 404: neither length nor chunked *)
  let head404 =
    Http_server.handle
      ~handler:(fun _ _ _ -> None)
      (request_of "HEAD" "/api/nope" "")
  in
  let rendered = Http_server.render_response ~keep_alive:true head404 in
  check "head 404 status" (head404.status = 404);
  check "head 404 no length" (not (contains rendered "content-length"));
  check "head 404 no chunked" (not (contains rendered "chunked"));
  (* 417 canonical framing *)
  let r417 = Http_server.expectation_failed_response true false in
  check "417 Date first" (before r417 "Date: " "Connection: keep-alive");
  check "417 keep-alive timeout" (contains r417 "Keep-Alive: timeout=60");
  check "417 chunked" (contains r417 "Transfer-Encoding: chunked");
  print_endline "test_par201 ok"
