(* par130: event/subscribe dual-serve vs v2.5.1.
   Originally identical: server.connected + heartbeat frames,
   types filter (multi, dup, encoded), comma/empty/bad/
   server.connected/uppercase/space types 400 with the truncated
   expected-union message, unknown query ignored, location/
   directory query ignored, POST/DELETE 404, trailing slash,
   auth (Basic, auth_token b64, wrong/no auth 401), live
   session.created/renamed/deleted frames + filter, envelope
   and durable seq/version.
   Diffs fixed:
   - types=rpc. (empty suffix) was 400; the original template
     literal rpc.${string} accepts it.
   - SSE response header order now matches the original
     (cache-control, x-accel-buffering, x-content-type-options,
     content-type).
   - HEAD /api/event skipped types validation (200 on bogus)
     and carried content-length + vary Origin, Accept-Encoding;
     the original validates (400) and answers streaming headers
     with vary Origin and no content-length. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par130: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: 0\r\n\r\n"
         method_ path)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  check "rpc empty suffix" (Protocol.is_event_type "rpc.");
  check "rpc suffix" (Protocol.is_event_type "rpc.x");
  check "rpc bare" (not (Protocol.is_event_type "rpc"));
  check "rpc upper" (not (Protocol.is_event_type "RPC.x"));
  check "invalid rpc." (Server_sse.invalid_types [ "rpc." ] = []);
  check "sse header order"
    (List.map fst Http_server.sse_headers
    = [
        "cache-control";
        "x-accel-buffering";
        "x-content-type-options";
        "content-type";
      ]);
  let handler _ _ _ = None in
  let call method_ path =
    Http_server.handle ~handler (request_of method_ path)
  in
  let r = call "HEAD" "/api/event?types=bogus" in
  check "head bogus 400" (r.Http_server.status = 400);
  check "head bogus body stripped" (r.Http_server.body = "");
  check "head bogus length kept"
    (List.mem_assoc "content-length" r.Http_server.headers);
  let r = call "HEAD" "/api/event" in
  check "head 200" (r.Http_server.status = 200);
  check "head body empty" (r.Http_server.body = "");
  check "head vary origin"
    (List.assoc_opt "vary" r.Http_server.headers = Some "Origin");
  let rendered = Http_server.render_response r in
  check "head no content-length"
    (not (contains rendered "content-length"));
  check "head sse content-type"
    (contains rendered "content-type: text/event-stream");
  let r = call "HEAD" "/api/event?types=rpc." in
  check "head rpc. 200" (r.Http_server.status = 200);
  let r = call "GET" "/api/event?types=bogus" in
  check "get bogus 400" (r.Http_server.status = 400);
  check "get bogus message"
    (contains r.Http_server.body "(4061 more chars)");
  let r = call "GET" "/api/event?types=rpc." in
  check "get rpc. 200" (r.Http_server.status = 200);
  print_endline "par130 ok"
