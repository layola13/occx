(* par122: auth/integration dual-serve vs original v2.5.1 (fresh
   HOME, Basic auth): credential CRUD, integration list/get,
   connect key/external/oauth/command, wellknown, pair/connect
   mostly matched already. Diffs fixed:
   - integration.get/list connections were frozen at seed time;
     core resolveConnections projects them from the credential
     table at read time (own newest first, then env), so a
     credential created after startup now shows up.
   - connect/key (and external/oauth/command via
     store_connect_credential) labeled unlabeled credentials
     "default"; core createCredential names them after the
     integration, deduplicated "Name", "Name 2", ...
     (credential.create keeps "default").
   - connect/external accepted any methodID (204); original
     400s "External method not found: <id>" kind
     integration_authorization.
   - connect/oauth unknown method and connect/key on an
     integration without a key method are Effect.die in core:
     500 UnknownError+ref, not 400.
   - connect/command unknown method message is the handler
     pre-check "Integration method not found: <id>".
   - wellknown failure message appended the cause
     (": status 404", curl text); original keeps only
     "Failed to load wellknown manifest from <url>". *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par122: " ^ name)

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
         "%s %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: %d\r\n\r\n%s"
         method_ path (String.length body) body)
  with
  | Ok request -> request
  | Error message -> failwith message

let integration id name methods connections =
  Json.Object
    [
      ("id", Json.String id);
      ("name", Json.String name);
      ("methods", Json.Array methods);
      ("connections", Json.Array connections);
    ]

let () =
  let dir = Filename.temp_file "par122" "" in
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
      integration "302ai" "302.AI"
        [
          Json.Object [ ("type", Json.String "key") ];
          Json.Object
            [
              ("type", Json.String "env");
              ("names", Json.Array [ Json.String "PAR122_API_KEY" ]);
            ];
        ]
        [
          Json.Object
            [
              ("type", Json.String "env");
              ("name", Json.String "PAR122_API_KEY");
            ];
        ];
      integration "oauthonly" "OAuth Only"
        [
          Json.Object
            [
              ("id", Json.String "device");
              ("type", Json.String "oauth");
              ("label", Json.String "Sign in");
            ];
        ]
        [];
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
  (* connect/key twice unlabeled: labels are the integration name,
     deduplicated *)
  let response =
    call "POST" "/api/integration/302ai/connect/key"
      ~body:{|{"key":"sk-1"}|} ()
  in
  check "connect key 204" (response.status = 204);
  let response =
    call "POST" "/api/integration/302ai/connect/key"
      ~body:{|{"key":"sk-2"}|} ()
  in
  check "connect key again 204" (response.status = 204);
  let response = call "GET" "/api/credential" () in
  check "credential labels named"
    (contains response.body "\"label\":\"302.AI\""
    && contains response.body "\"label\":\"302.AI 2\"");
  (* integration.get projects connections from credentials,
     newest first, env last *)
  let response = call "GET" "/api/integration/302ai" () in
  check "get status" (response.status = 200);
  check "get connections projected"
    (contains response.body
       "\"connections\":[{\"type\":\"credential\",\"id\":\"cred_"
    && contains response.body "\"label\":\"302.AI 2\",\"method\":\"key\""
    && contains response.body
         "\"label\":\"302.AI\",\"method\":\"key\"},{\"type\":\"env\"");
  (* list projects too *)
  let response = call "GET" "/api/integration" () in
  check "list connections projected"
    (contains response.body "\"label\":\"302.AI 2\",\"method\":\"key\"");
  (* credential.create keeps the "default" label and shows up in
     connections *)
  let response =
    call "POST" "/api/credential"
      ~body:
        {|{"integrationID":"302ai","value":{"type":"key","key":"sk-3"}}|}
      ()
  in
  check "credential create 200" (response.status = 200);
  check "credential create default label"
    (contains response.body "\"label\":\"default\"");
  let response = call "GET" "/api/integration/302ai" () in
  check "created credential in connections"
    (contains response.body "\"label\":\"default\",\"method\":\"key\"");
  (* external unknown method *)
  let response =
    call "POST" "/api/integration/302ai/connect/external"
      ~body:{|{"methodID":"nope"}|} ()
  in
  check "external unknown 400" (response.status = 400);
  check "external unknown wording"
    (contains response.body "External method not found: nope"
    && contains response.body "\"kind\":\"integration_authorization\"");
  (* oauth unknown method: core dies -> 500 UnknownError+ref *)
  let response =
    call "POST" "/api/integration/302ai/connect/oauth"
      ~body:{|{"methodID":"nope"}|} ()
  in
  check "oauth unknown 500" (response.status = 500);
  check "oauth unknown shape"
    (contains response.body "\"_tag\":\"UnknownError\""
    && contains response.body "\"ref\":\"err_");
  (* key connect without a key method: core dies -> 500 *)
  let response =
    call "POST" "/api/integration/oauthonly/connect/key"
      ~body:{|{"key":"sk-x"}|} ()
  in
  check "key without method 500" (response.status = 500);
  check "key without method shape"
    (contains response.body "\"_tag\":\"UnknownError\"");
  (* command unknown method: handler pre-check wording *)
  let response =
    call "POST" "/api/integration/302ai/connect/command"
      ~body:{|{"methodID":"nope"}|} ()
  in
  check "command unknown 404" (response.status = 404);
  check "command unknown wording"
    (contains response.body
       "\"_tag\":\"IntegrationMethodNotFoundError\""
    && contains response.body "Integration method not found: nope");
  (* wellknown failure message carries no cause suffix *)
  let http : Wellknown.http =
    { Wellknown.get = (fun ~url:_ ~headers:_ -> Ok (404, "nope")) }
  in
  (match Wellknown.inspect http "https://example.com" with
  | Error message ->
      check "wellknown wording"
        (message
        = "Failed to load wellknown manifest from \
           https://example.com/.well-known/opencode")
  | Ok _ -> check "wellknown wording" false);
  print_endline "par122 ok"
