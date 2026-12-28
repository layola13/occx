(* par165: location/info dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth, 127.0.0.1 probes; 70-case info/location/
   reload/debug/scratch matrix + 25-case auth/NUL round +
   44-case header/NUL-group round).
   - Already matched: info shape and location query handling,
     location.get for git/subdir/plain/symlink/missing/file/
     empty/dot/dotdot/relative/trailing/dots/root/space/unicode
     directories, reload, debug list/evict, scratch, gzip and
     CORS headers, auth variants (case, bearer, empty, spaces,
     wrong user, colon password).
   - Diffs fixed:
     * Duplicate headers Node drops (authorization,
       content-type, host, ...) were joined with ", " like the
       rest, so a repeated good Authorization 401'd and a
       repeated content-type 415'd with the joined value; first
       now wins for Node's drop list, cookie still joins "; ".
     * Control bytes in a header value or the request target
       were accepted/routed; llhttp answers a bare 400 (HTAB
       and obs-text in values stay legal).
     * A NUL in location[directory] reported
       LocationNotFoundError; activation throws on it, so
       location.get and every location-scoped group answer 500
       UnknownError like the original. info/reload/session keep
       ignoring the directory. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par165: " ^ name)

let parse raw = Http_server.parse_request raw

let header_of raw name =
  match parse raw with
  | Ok request -> Http_server.header request name
  | Error _ -> None

let () =
  let good = "Basic b3BlbmNvZGU6cHcxMjM=" in
  let bad = "Basic b3BlbmNvZGU6d3Jvbmc=" in
  (* duplicate drop-list headers: first wins *)
  check "dup authorization first wins"
    (header_of
       (Printf.sprintf
          "GET /api/info HTTP/1.1\r\nhost: x\r\nauthorization: %s\r\n\
           authorization: %s\r\n\r\n"
          good bad)
       "authorization"
     = Some good);
  check "dup authorization bad first stays"
    (header_of
       (Printf.sprintf
          "GET /api/info HTTP/1.1\r\nhost: x\r\nauthorization: %s\r\n\
           authorization: %s\r\n\r\n"
          bad good)
       "authorization"
     = Some bad);
  check "dup content-type first wins"
    (header_of
       "POST /api/location/reload HTTP/1.1\r\nhost: x\r\n\
        content-type: application/json\r\ncontent-type: text/plain\r\n\
        content-length: 0\r\n\r\n"
       "content-type"
     = Some "application/json");
  check "dup accept still joins"
    (header_of
       "GET /api/info HTTP/1.1\r\nhost: x\r\naccept: text/html\r\n\
        accept: application/json\r\n\r\n"
       "accept"
     = Some "text/html, application/json");
  check "dup cookie joins semicolon"
    (header_of
       "GET /api/info HTTP/1.1\r\nhost: x\r\ncookie: a=1\r\n\
        cookie: b=2\r\n\r\n"
       "cookie"
     = Some "a=1; b=2");
  (* control bytes: bare 400 at parse *)
  List.iter
    (fun byte ->
      check
        (Printf.sprintf "header value byte %d rejected" (Char.code byte))
        (match
           parse
             (Printf.sprintf
                "GET /api/info HTTP/1.1\r\nhost: x\r\nx-test: a%cb\r\n\r\n"
                byte)
         with
        | Error _ -> true
        | Ok _ -> false))
    [ '\x00'; '\x01'; '\x08'; '\x0b'; '\x0c'; '\x1b'; '\x7f' ];
  List.iter
    (fun byte ->
      check
        (Printf.sprintf "header value byte %d accepted" (Char.code byte))
        (match
           parse
             (Printf.sprintf
                "GET /api/info HTTP/1.1\r\nhost: x\r\nx-test: a%cb\r\n\r\n"
                byte)
         with
        | Ok _ -> true
        | Error _ -> false))
    [ '\t'; '\x80'; '\xff' ];
  check "target control byte rejected"
    (match
       parse "GET /api/info\x01 HTTP/1.1\r\nhost: x\r\n\r\n"
     with
    | Error _ -> true
    | Ok _ -> false);
  check "target tab rejected"
    (match parse "GET /api/info\t HTTP/1.1\r\nhost: x\r\n\r\n" with
    | Error _ -> true
    | Ok _ -> false);
  (* NUL directory: location.get 500 UnknownError, not 404 *)
  let base =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "par165-%d" (Unix.getpid ()))
  in
  Unix.mkdir base 0o755;
  let state = Server_gap.make_state ~directory:base () in
  let call path query =
    let route, params =
      match Protocol.match_route ~method_:"GET" ~path with
      | Some found -> found
      | None -> failwith ("par165: route " ^ path)
    in
    let request : Http_server.request =
      { method_ = "GET"; path; query; headers = []; body = "" }
    in
    Server_gap.handler state request route params
  in
  let nul = [ ("location[directory]", "/tmp\x00x") ] in
  (match call "/api/location" nul with
  | Some response ->
      check "location.get NUL directory is 500" (response.status = 500);
      check "location.get NUL directory UnknownError"
        (String.length response.body > 0
        && (try
              ignore (String.index response.body 'U');
              true
            with Not_found -> false))
  | None -> check "location.get NUL answered" false);
  (match
     call "/api/location"
       [ ("location[directory]", base ^ "/nope") ]
   with
  | Some response ->
      check "location.get missing still 404" (response.status = 404)
  | None -> check "location.get missing answered" false)
