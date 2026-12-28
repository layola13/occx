(* par184: auth/integration dual-serve vs original v2.5.1
   (fresh HOME, Basic auth, 127.0.0.1 probes, ~200 cases +
   event rounds + local wellknown server):
   - Already matched: integration get/list shapes, credential
     create value matrix and lifecycle, connect key/external/
     oauth/command decode and unknown methods, wellknown add
     documents, pair/connect token flow, methods, location
     params, content-type variants, env connections.
   - Diff fixed: credential mutations published no events. The
     original publishes credential.updated + credential.switched
     on create/connect (new row becomes active), updated only on
     a label patch, switched only when activate changes the
     active row, and updated (+ switched to the fallback or
     null) on remove. No envelope location; data is
     {integrationID, credentialID}.
   - Diff fixed: the opencode console device verification URL
     doubled the path (https://opencode.ai/console//console/
     device) because verification_uri_complete is an absolute
     path resolved against the origin, not concatenated.
   - Diff fixed: wellknown manifest/remote-config fetches sent
     the sqrequest default Bun User-Agent; the original sends
     opencode/latest/2.5.1/cli.
   Remaining diffs: cold per-location catalog activation,
   catalog snapshot (333 vs 340, extra legacy oauth methods),
   and the legacy Web bundle (known). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par184: " ^ name)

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
  (* device verification URL resolution *)
  let url server verification =
    match Connect.console_verification_url ~server verification with
    | Ok url -> url
    | Error message -> failwith message
  in
  check "absolute path replaces server path"
    (url "https://opencode.ai/console"
       "/console/device?user_code=ABCD-EFGH&client_id=opencode-cli"
     = "https://opencode.ai/console/device?user_code=ABCD-EFGH&client_id=opencode-cli");
  check "relative resolves under server path (base is server + /)"
    (url "https://opencode.ai/console" "device?user_code=X"
     = "https://opencode.ai/console/device?user_code=X");
  check "absolute url verbatim"
    (url "https://opencode.ai/console" "https://example.com/d?x=1"
     = "https://example.com/d?x=1");
  check "protocol-relative keeps scheme"
    (url "https://opencode.ai/console" "//example.com/d"
     = "https://example.com/d");
  (* wellknown fetch carries the app User-Agent *)
  let seen_headers = ref [] in
  let http : Wellknown.http =
    {
      Wellknown.get =
        (fun ~url:_ ~headers ->
          seen_headers := headers;
          Ok (200, "{}"));
    }
  in
  (match Wellknown.inspect http "http://127.0.0.1:9" with
  | Ok _ -> ()
  | Error message -> failwith message);
  check "wellknown user-agent"
    (List.assoc_opt "user-agent" !seen_headers
     = Some "opencode/latest/2.5.1/cli");
  (* credential events through the serve handler *)
  let dir = Filename.temp_file "par184" "" in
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
            Json.Array [ Json.Object [ ("type", Json.String "key") ] ] );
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
  let events () =
    Server_gap.drain_events Server_gap.default_state
    |> List.filter (fun (type_, _) ->
           String.length type_ >= 11
           && String.sub type_ 0 11 = "credential.")
    |> List.map (fun (type_, data) ->
           ( type_,
             Json.find "integrationID" data,
             Json.find "credentialID" data ))
  in
  let create label =
    let response =
      call "POST" "/api/credential"
        ~body:
          (Printf.sprintf
             {|{"integrationID":"openai","label":"%s","value":{"type":"key","key":"sk-%s"}}|}
             label label)
        ()
    in
    check ("create " ^ label) (response.status = 200);
    match Json.parse response.body with
    | Ok json -> (
        match Json.find "data" json with
        | Some data -> (
            match Json.find "id" data with
            | Some (Json.String id) -> id
            | _ -> failwith "create id")
        | None -> failwith "create data")
    | Error _ -> failwith "create json"
  in
  let id_a = create "a" in
  check "create events"
    (events ()
     = [
         ( "credential.updated",
           Some (Json.String "openai"),
           Some (Json.String id_a) );
         ( "credential.switched",
           Some (Json.String "openai"),
           Some (Json.String id_a) );
       ]);
  let id_b = create "b" in
  check "create b events"
    (events ()
     = [
         ( "credential.updated",
           Some (Json.String "openai"),
           Some (Json.String id_b) );
         ( "credential.switched",
           Some (Json.String "openai"),
           Some (Json.String id_b) );
       ]);
  let response =
    call "PATCH" ("/api/credential/" ^ id_a) ~body:{|{"label":"a2"}|} ()
  in
  check "patch label status" (response.status = 204);
  check "patch label event"
    (events ()
     = [
         ( "credential.updated",
           Some (Json.String "openai"),
           Some (Json.String id_a) );
       ]);
  let response =
    call "PATCH" ("/api/credential/" ^ id_a)
      ~body:{|{"value":{"type":"key","key":"sk-new"}}|} ()
  in
  check "patch value status" (response.status = 400);
  check "patch value no event" (events () = []);
  let response = call "POST" ("/api/credential/" ^ id_a ^ "/activate") () in
  check "activate status" (response.status = 204);
  check "activate event"
    (events ()
     = [
         ( "credential.switched",
           Some (Json.String "openai"),
           Some (Json.String id_a) );
       ]);
  let response = call "POST" ("/api/credential/" ^ id_a ^ "/activate") () in
  check "activate again status" (response.status = 204);
  check "activate again no event" (events () = []);
  let response =
    call "POST" "/api/integration/openai/connect/key"
      ~body:{|{"key":"sk-connect"}|} ()
  in
  check "connect status" (response.status = 204);
  (match events () with
  | [
      ("credential.updated", Some (Json.String "openai"), Some (Json.String id));
      ( "credential.switched",
        Some (Json.String "openai"),
        Some (Json.String id2) );
    ] ->
      check "connect same id" (id = id2)
  | _ -> failwith "par184: connect events");
  let response = call "DELETE" ("/api/credential/" ^ id_b) () in
  check "remove inactive status" (response.status = 204);
  check "remove inactive event"
    (events ()
     = [
         ( "credential.updated",
           Some (Json.String "openai"),
           Some (Json.String id_b) );
       ]);
  print_endline "par184 ok"
