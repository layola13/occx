(* par162: auth/integration bad-segment dual-serve vs original
   v2.5.1 (fresh HOME, Basic auth, 127.0.0.1 probes, 301+~90
   cases):
   - Already matched: bad segments (%zz/%c3%28/a%2/%/...) on
     every integration/credential/auth-connect route are bare
     404, decodable encodings, methods/trailing/extra segments,
     noauth precedence, location query, connect/credential/
     wellknown/pair payload matrices.
   - Diffs fixed: path params decoded twice (a%252f echoed as
     a/ instead of a%2f; %25 now stays encoded in the pathname
     like %2F so the router decodes once); leading duplicate
     slashes (//api/info, //api/integration, //auth/connect/x,
     //openapi.json) returned bare 404 instead of routing;
     request targets not starting with '/' (api/info, *,
     \api\info) routed or served the shell instead of Node's
     bare 400, and absolute-form targets
     (http://host/api/info) 404'd instead of routing on the
     path. Remaining diffs: cold catalog activation and the
     legacy Web bundle (known). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par162: " ^ name)

let contains haystack needle =
  let hl = String.length haystack and nl = String.length needle in
  let rec go i =
    i + nl <= hl && (String.sub haystack i nl = needle || go (i + 1))
  in
  nl = 0 || go 0

let request_of method_ path ?(body = "") () =
  match
    Http_server.parse_request
      (Printf.sprintf
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-type: \
          application/json\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let () =
  let dir = Filename.temp_file "par162" "" in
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
  let call method_ path ?(body = "") () =
    Http_server.handle ~handler:(Server_events.handler ctx producer)
      (request_of method_ path ~body ())
  in
  (* single param decode: %252f echoes as %2f, not / *)
  let response = call "GET" "/api/integration/a%252f" () in
  check "integration double-encoded slash"
    (response.status = 404
    && contains response.body {|"integrationID":"a%2f"|});
  let response =
    call "GET" "/api/integration/openai/connect/oauth/a%2520b" ()
  in
  check "attempt double-encoded space"
    (response.status = 404
    && contains response.body {|"attemptID":"a%20b"|});
  let response = call "GET" "/api/integration/%2561" () in
  check "integration double-encoded letter"
    (response.status = 404
    && contains response.body {|"integrationID":"%61"|});
  let response =
    call "POST" "/api/integration/caf%25C3%25A9/connect/key"
      ~body:{|{"key":"k"}|} ()
  in
  check "connect key double-encoded utf8"
    (response.status = 404
    && contains response.body {|"integrationID":"caf%C3%A9"|});
  (* leading duplicate slashes route like the original *)
  let response = call "GET" "//api/integration/openai" () in
  check "double slash integration get" (response.status = 200);
  let response = call "GET" "///api/integration" () in
  check "triple slash integration list" (response.status = 200);
  let response = call "GET" "//api/credential" () in
  check "double slash credential list" (response.status = 200);
  let response = call "GET" "//auth/connect/abc" () in
  check "double slash auth connect"
    (response.status = 401
    && contains response.body "Pairing link expired");
  let response = call "GET" "//openapi.json" () in
  check "double slash openapi"
    (response.status = 200 && contains response.body "openapi");
  let response = call "GET" "//api/integration/%zz" () in
  check "double slash bad segment bare 404"
    (response.status = 404 && response.body = "");
  (* request-target forms *)
  let parse target =
    Http_server.parse_request
      (Printf.sprintf "GET %s HTTP/1.1\r\nhost: localhost\r\n\r\n"
         target)
  in
  List.iter
    (fun target ->
      check ("bad target " ^ target)
        (match parse target with Error _ -> true | Ok _ -> false))
    [ "api/info"; "*"; "\\api\\info"; "\\/api/info" ];
  (match parse "http://127.0.0.1:4096/api/info?x=1" with
   | Ok request ->
       check "absolute-form path" (request.Http_server.path = "/api/info")
   | Error message -> failwith message);
  (match parse "https://example.invalid/api/integration" with
   | Ok request ->
       check "absolute-form https path"
         (request.Http_server.path = "/api/integration")
   | Error message -> failwith message);
  print_endline "par162 ok"
