(* par173: auth/integration bad-segment dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, 127.0.0.1 probes, 913 +
   164 + 89 + 668 cases):
   - Already matched: bad segments on every
     integration/credential/auth-connect route (bare 404),
     decodable encodings, methods/trailing/extra segments,
     noauth precedence, connect/credential/wellknown/pair
     payloads, auth callback/token/device/revoke shapes.
   - Diff fixed: an undecodable path segment combined with an
     invalid named location (missing/file/NUL
     location[directory] or x-opencode-directory) returned
     LocationNotFoundError JSON / 500 UnknownError from the
     location gate in http_server, which ran before the
     handler's router strict-decode check. The original router
     strict-decodes params first, so it is a bare 404 on every
     location-scoped group (integration/provider/agent/pty/
     shell/fs). A decodable segment with the same bad location
     still reports the location error. Remaining diffs: cold
     catalog activation, catalog snapshot, and the legacy Web
     bundle (known). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par173: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path ?(body = "") ?(headers = []) () =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: \
          application/json\r\ncontent-length: %d\r\n%s\r\n%s"
         method_ path (String.length body)
         (String.concat ""
            (List.map (fun h -> h ^ "\r\n") headers))
         body)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  let dir = Filename.temp_file "par173" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let db =
    match Sqlite_store.open_store (Filename.concat dir "test.db") with
    | Ok db -> db
    | Error error -> failwith (Sqlite_store.error_to_string error)
  in
  Server_gap.attach_db Server_gap.default_state db;
  Server_gap.default_state.Server_gap.directory <- dir;
  Server_gap.seed Server_gap.default_state "integration"
    [
      Json.Object
        [
          ("id", Json.String "openai");
          ("name", Json.String "OpenAI");
          ( "methods",
            Json.Array
              [ Json.Object [ ("type", Json.String "key") ] ] );
          ("connections", Json.Array []);
        ];
    ];
  Server_gap.seed Server_gap.default_state "credential" [];
  let store = Session_store.create_store () in
  let ctx =
    Server_handlers.make_context ~directory:dir ~project_id:"proj_1"
      ~version:"2.5.1" store
  in
  let bus = Server_sse.create_bus () in
  let producer = Server_events.of_context ctx bus in
  let call method_ path ?(body = "") ?(headers = []) () =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path ~body ~headers ())
  in
  let bare_404 name method_ path ?(body = "") ?(headers = []) () =
    let response = call method_ path ~body ~headers () in
    check name (response.status = 404 && response.body = "")
  in
  (* bad segment beats an invalid named location *)
  List.iter
    (fun loc ->
      List.iter
        (fun path ->
          bare_404
            (path ^ " loc=" ^ loc)
            "GET"
            (path ^ "?location[directory]=" ^ loc)
            ())
        [
          "/api/integration/%zz";
          "/api/integration/%c3%28";
          "/api/integration/openai/connect/oauth/%zz";
          "/api/integration/openai/connect/command/a%2";
          "/api/provider/%zz";
          "/api/agent/%zz";
          "/api/pty/%zz";
          "/api/shell/%zz";
          "/api/fs/read/%zz";
        ];
      bare_404
        ("connect key bad seg loc=" ^ loc)
        "POST"
        ("/api/integration/%zz/connect/key?location[directory]=" ^ loc)
        ~body:{|{"key":"k"}|} ();
      bare_404
        ("header loc=" ^ loc)
        "GET" "/api/integration/%zz"
        ~headers:[ "x-opencode-directory: " ^ loc ]
        ())
    [ "%zz"; "/nonexistent-par173"; "/etc/hosts"; "a%00b"; "%00" ];
  (* decodable segment still reports the location error *)
  let response =
    call "GET"
      "/api/integration/openai?location[directory]=/nonexistent-par173"
      ()
  in
  check "valid seg missing loc"
    (response.status = 404
    && contains response.body "LocationNotFoundError");
  let response =
    call "GET" "/api/integration/nope?location[directory]=%zz" ()
  in
  check "unknown seg bad loc"
    (response.status = 404
    && contains response.body "LocationNotFoundError");
  let response =
    call "GET" "/api/integration/openai?location[directory]=/etc/hosts"
      ()
  in
  check "valid seg file loc" (response.status = 500);
  (* bad segment with a valid location is still bare 404 *)
  bare_404 "bad seg valid loc" "GET"
    "/api/integration/%zz?location[directory]=/tmp" ();
  print_endline "par173 ok"
