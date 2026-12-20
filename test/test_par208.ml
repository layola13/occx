(* par208: 2.6.6 core/server batch -- catalog ETag middleware
   (server/src/middleware/etag.ts + test/etag.test.ts), SSE gzip
   compressEventStream and keep-alive 60s/headers 65s
   (server/src/process.ts + test/process.test.ts). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par208: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path headers =
  match
    Http_server.parse_request
      (Printf.sprintf "%s %s HTTP/1.1\r\nhost: localhost\r\n%s\r\n" method_
         path headers)
  with
  | Ok request -> request
  | Error message -> failwith message

let json_response ?(status = 200) ?(headers = []) body =
  {
    Http_server.status;
    headers = ("content-type", "application/json") :: headers;
    body;
  }

let () =
  (* etag middleware: weak tag, cache-control, vary *)
  let payload = {|{"data":[{"id":"m1"}]}|} in
  let req = request_of "GET" "/api/model" "" in
  let res, applied = Http_server.etag_middleware req (json_response payload) in
  check "applied" applied;
  let etag = List.assoc "etag" res.headers in
  check "weak shape"
    (String.length etag > 4
    && String.sub etag 0 3 = "W/\""
    && etag.[String.length etag - 1] = '"');
  check "cache-control" (List.assoc "cache-control" res.headers = "no-cache");
  check "vary"
    (List.assoc "vary" res.headers
    = "Accept-Encoding, Authorization, X-OpenCode-Directory");
  let strong = String.sub etag 2 (String.length etag - 2) in
  List.iter
    (fun inm ->
      let req =
        request_of "GET" "/api/model" ("if-none-match: " ^ inm ^ "\r\n")
      in
      let res, _ = Http_server.etag_middleware req (json_response payload) in
      check ("304 " ^ inm)
        (res.status = 304 && res.body = ""
        && List.assoc "etag" res.headers = etag))
    [ etag; strong; "*"; "\"other\", " ^ etag; "w/" ^ strong;
      "\"a,*,b\", " ^ etag ];
  List.iter
    (fun inm ->
      let req =
        request_of "GET" "/api/model" ("if-none-match: " ^ inm ^ "\r\n")
      in
      let res, _ = Http_server.etag_middleware req (json_response payload) in
      check ("miss " ^ inm) (res.status = 200))
    [ "W/\"different\""; "W/\"a,*,b\""; "\"foo, bar\""; "\"unclosed, *";
      etag ^ ", \"unclosed"; "\"other\", *"; "\"a\" \"b\"" ];
  (* vary merge + wildcard *)
  let res, _ =
    Http_server.etag_middleware
      (request_of "GET" "/api/config" "")
      (json_response ~headers:[ ("vary", "Origin, accept-encoding") ] "{}")
  in
  check "vary merge"
    (List.assoc "vary" res.headers
    = "Origin, accept-encoding, Authorization, X-OpenCode-Directory");
  let res, _ =
    Http_server.etag_middleware
      (request_of "GET" "/api/config" "")
      (json_response ~headers:[ ("vary", "Origin, *") ] "{}")
  in
  check "vary wildcard" (List.assoc "vary" res.headers = "*");
  (* skips *)
  let skipped =
    [
      (request_of "POST" "/api/config" "", json_response "{}");
      (request_of "GET" "/api/config/secret" "", json_response "{}");
      (request_of "GET" "/api/event" "", json_response "{}");
      ( request_of "GET" "/api/config" "",
        json_response ~status:404 "{}" );
      ( request_of "GET" "/api/config" "",
        json_response
          ~headers:[ ("cache-control", "private, no-store") ]
          "{}" );
      ( request_of "GET" "/api/config" "",
        json_response ~headers:[ ("content-encoding", "gzip") ] "{}" );
      ( request_of "GET" "/api/config" "",
        { Http_server.status = 200;
          headers = [ ("content-type", "text/plain") ];
          body = "plain" } );
      ( request_of "GET" "/api/config" "",
        json_response (String.make (2 * 1024 * 1024 + 1) ' ') );
    ]
  in
  List.iteri
    (fun i (req, resp) ->
      let res, applied = Http_server.etag_middleware req resp in
      check (Printf.sprintf "skip %d" i)
        ((not applied) && not (List.mem_assoc "etag" res.headers)))
    skipped;
  let res, applied =
    Http_server.etag_middleware
      (request_of "GET" "/api/config" "")
      (json_response ~headers:[ ("etag", "\"keep-me\"") ] "{}")
  in
  check "existing etag kept"
    ((not applied) && List.assoc "etag" res.headers = "\"keep-me\"");
  (* handle integration: etag + Origin in vary + CORS expose,
     304 skips gzip, HEAD 304 *)
  let handler _ _ _ = Some (json_response (String.make 2048 'x')) in
  let call method_ headers =
    Http_server.handle ~handler
      (request_of method_ "/api/model" headers)
  in
  let res = call "GET" "origin: http://localhost:3001\r\naccept-encoding: gzip\r\n" in
  check "handle 200 gzip"
    (res.status = 200
    && List.assoc_opt "content-encoding" res.headers = Some "gzip");
  let etag = List.assoc "etag" res.headers in
  check "handle expose"
    (List.assoc_opt "access-control-expose-headers" res.headers
    = Some "etag, vary");
  let vary = String.lowercase_ascii (List.assoc "vary" res.headers) in
  check "handle vary origin" (contains vary "origin");
  check "handle vary authorization" (contains vary "authorization");
  let res =
    call "GET"
      ("accept-encoding: gzip\r\nif-none-match: " ^ etag ^ "\r\n")
  in
  check "handle 304 no gzip"
    (res.status = 304 && res.body = ""
    && List.assoc_opt "content-encoding" res.headers = None
    && List.assoc "etag" res.headers = etag);
  let res = call "HEAD" ("if-none-match: " ^ etag ^ "\r\n") in
  check "head 304" (res.status = 304);
  (* explicit gzip acceptance (process.ts) *)
  let accepts value =
    Http_server.accepts_explicit_gzip
      (request_of "GET" "/api/event" ("accept-encoding: " ^ value ^ "\r\n"))
  in
  check "gzip yes" (accepts "gzip");
  check "gzip q" (accepts "br, gzip;q=0.5");
  check "gzip last wins" (accepts "gzip;q=0, gzip");
  check "gzip q0" (not (accepts "gzip;q=0"));
  check "gzip star no" (not (accepts "*"));
  check "gzip br no" (not (accepts "br"));
  check "gzip malformed" (not (accepts "gzip, @@"));
  check "gzip bad q" (not (accepts "gzip;q=2"));
  (* gzip stream: header, stored frames, crc trailer; roundtrip
     shape checked byte-wise (python dual check in stabcheck) *)
  let stream = Http_server.gzip_stream_create () in
  let a = Http_server.gzip_stream_frame stream "data: one\n\n" in
  let b = Http_server.gzip_stream_frame stream "data: two\n\n" in
  let fin = Http_server.gzip_stream_finish stream in
  check "gzip magic" (String.sub a 0 3 = "\x1f\x8b\x08");
  check "gzip sync flush"
    (String.sub a (String.length a - 5) 5 = "\x00\x00\x00\xff\xff");
  check "gzip frame plain" (contains a "data: one" && contains b "data: two");
  check "gzip finish idempotent" (Http_server.gzip_stream_finish stream = "");
  check "gzip trailer size"
    (String.length fin = 13
    && Char.code fin.[9] = 22 (* isize 11+11 little endian *) );
  (* SSE head: gzip only when explicit, vary either way,
     keep-alive 60 *)
  let head =
    Server_sse.response_head_for
      (request_of "GET" "/api/event" "accept-encoding: gzip\r\n")
  in
  check "sse gzip head"
    (contains head "content-encoding: gzip\r\n"
    && contains head "vary: Origin, Accept-Encoding\r\n"
    && contains head "cache-control: no-cache, no-transform\r\n"
    && contains head "Keep-Alive: timeout=60\r\n");
  let head =
    Server_sse.response_head_for
      (request_of "GET" "/api/event" "accept-encoding: *\r\n")
  in
  check "sse plain head"
    (not (contains head "content-encoding")
    && contains head "vary: Origin, Accept-Encoding\r\n");
  (* render keep-alive 60 *)
  let rendered =
    Http_server.render_response ~keep_alive:true (json_response "{}")
  in
  check "render keep-alive 60" (contains rendered "Keep-Alive: timeout=60\r\n");
  (* shell non-interactive env (core shell.ts) *)
  let env = Tool_bash.shell_environment () |> Array.to_list in
  List.iter
    (fun entry -> check ("env " ^ entry) (List.mem entry env))
    [ "TERM=dumb"; "NO_COLOR=1"; "COLORTERM="; "PAGER=cat";
      "GIT_PAGER=cat"; "GH_PAGER=cat"; "GIT_TERMINAL_PROMPT=0";
      "GIT_EDITOR=false"; "GIT_SEQUENCE_EDITOR=false";
      "DEBIAN_FRONTEND=noninteractive";
      "CARGO_TERM_PROGRESS_WHEN=never"; "PIP_NO_INPUT=1";
      "PIP_PROGRESS_BAR=off"; "OPENCODE_TERMINAL=1" ];
  print_endline "par208 ok"
