(* par143: auth/integration dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 127.0.0.1 probes, 81+12 cases):
   - Already matched: integration list/get shapes, connect
     key/external/oauth/command decode matrices, wellknown
     decode, credential CRUD decode, auth connect, no/wrong
     auth. Remaining diffs are the original's async catalog
     load (cold list empty, oauth methods register
     progressively; ours is instant/full).
   - Diffs fixed: an undecodable path segment (%zz, %c3%28,
     alpha%2) on integration/credential/auth-connect routes
     returned IntegrationNotFoundError JSON or a silent 204;
     the router strict-decodes params, so it is a bare 404.
     credential.create with a non-object/empty body said
     "Expected object"; the named schema reports
     "Expected Credential.CreateInput". *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par143: " ^ name)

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
  let dir = Filename.temp_file "par143" "" in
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
  let bare_404 name method_ path ?(body = "") () =
    let response = call method_ path ~body () in
    check name (response.status = 404 && response.body = "")
  in
  bare_404 "integration get %zz" "GET" "/api/integration/%zz" ();
  bare_404 "integration get %c3%28" "GET" "/api/integration/%c3%28" ();
  bare_404 "integration get alpha%2" "GET" "/api/integration/alpha%2"
    ();
  bare_404 "connect key %zz" "POST" "/api/integration/%zz/connect/key"
    ~body:{|{"key":"sk-x"}|} ();
  bare_404 "oauth status %zz" "GET"
    "/api/integration/openai/connect/oauth/%zz" ();
  bare_404 "oauth complete %2" "POST"
    "/api/integration/openai/connect/oauth/%2/complete" ~body:"{}" ();
  bare_404 "oauth cancel %zz" "DELETE"
    "/api/integration/openai/connect/oauth/%zz" ();
  bare_404 "command status %zz" "GET"
    "/api/integration/openai/connect/command/%zz" ();
  bare_404 "command cancel %zz" "DELETE"
    "/api/integration/openai/connect/command/%zz" ();
  bare_404 "credential patch %zz" "PATCH" "/api/credential/%zz"
    ~body:{|{"label":"x"}|} ();
  bare_404 "credential activate %zz" "POST"
    "/api/credential/%zz/activate" ~body:"{}" ();
  bare_404 "credential remove %c3%28" "DELETE"
    "/api/credential/%c3%28" ();
  bare_404 "auth connect %zz" "GET" "/auth/connect/%zz" ();
  (* decodable percent segment still resolves *)
  let response = call "GET" "/api/integration/open%61i" () in
  check "integration get %61 decodes" (response.status = 200);
  (* unknown but decodable ids keep their JSON/204 shapes *)
  let response = call "GET" "/api/integration/nope" () in
  check "integration unknown JSON"
    (response.status = 404
    && contains response.body "IntegrationNotFoundError");
  let response =
    call "PATCH" "/api/credential/cred_nope" ~body:{|{"label":"x"}|} ()
  in
  check "credential patch unknown 204" (response.status = 204);
  (* credential.create named input *)
  List.iter
    (fun body ->
      let response = call "POST" "/api/credential" ~body () in
      check
        ("credential create named " ^ body)
        (response.status = 400
        && contains response.body "Expected Credential.CreateInput"))
    [ ""; "null"; "[]"; {|"x"|}; "3" ];
  let response = call "POST" "/api/credential" ~body:"{" () in
  check "credential create malformed"
    (response.status = 400
    && contains response.body "Expected a valid JSON body");
  print_endline "par143 ok"
