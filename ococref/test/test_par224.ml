open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("check failed: " ^ name)

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let tab_id = "tab_123e4567-e89b-12d3-a456-426614174000"

let tab_json =
  Json.Object
    [
      ("id", Json.String tab_id);
      ("url", Json.String "https://example.com/");
      ("title", Json.String "Example");
      ("loading", Json.Bool false);
      ("canGoBack", Json.Bool false);
      ("canGoForward", Json.Bool false);
      ("generation", Json.Number "1");
    ]

let () =
  (* operations catalog: 44, order, namespaces *)
  check "44 operations" (List.length Browser_rpc.operations = 44);
  check "first op"
    ((List.hd Browser_rpc.operations).name = "tabs.list");
  check "last op"
    ((List.nth Browser_rpc.operations 43).name = "lighthouse");
  check "namespace def"
    (match Tool_namespace.find_path "browser.tabs.open" with
     | Some d ->
         d.permission_action = "browser"
         && Tool_namespace.effective_name d = "browser_tabs_open"
     | None -> false);
  check "gate hidden by default"
    (match Tool_namespace.find_path "browser.snapshot" with
     | Some d -> not (Tool_namespace.enabled Tool_namespace.all_gates d)
     | None -> false);
  check "gate shown when attached"
    (match Tool_namespace.find_path "browser.snapshot" with
     | Some d ->
         Tool_namespace.enabled
           { Tool_namespace.all_gates with browser = true }
           d
     | None -> false);
  check "schema registered"
    (List.mem_assoc "browser_snapshot" Runner_provider.tool_schemas
     && List.mem_assoc "browser_snapshot"
          Runner_provider.tool_output_schemas);
  (* strict tool input *)
  check "unknown param refused"
    (match
       Browser_rpc.validate_tool_input "snapshot"
         (Json.Object
            [ ("tabID", Json.String tab_id); ("bogus", Json.Number "1") ])
     with
     | Error message -> contains message "Not a parameter of browser.snapshot"
     | Ok _ -> false);
  check "bad tab id refused"
    (match
       Browser_rpc.validate_tool_input "snapshot"
         (Json.Object [ ("tabID", Json.String "nope") ])
     with
     | Error _ -> true
     | Ok _ -> false);
  (* pure helpers *)
  check "extension origin"
    (Browser_rpc.extension_origin "chrome-extension://abc/page.html"
     && not (Browser_rpc.extension_origin "https://example.com/"));
  check "loopback"
    (Browser_rpc.loopback_address "localhost:3000/x"
     && not (Browser_rpc.loopback_address "example.com/x"));
  check "matches url"
    (Browser_rpc.matches_url "https://example.com/dashboard" "**/dashboard");
  (* not attached *)
  (match
     Browser_tools.execute ~session_id:"ses_par224" ~directory:"/tmp"
       ~path:"browser.tabs.list" (Message.Object [])
   with
   | Ok (_, Some (Message.Object fields), _) ->
       check "tabs.list connected false"
         (List.assoc_opt "connected" fields = Some (Message.Bool false))
   | _ -> failwith "tabs.list not attached shape");
  (match
     Browser_tools.execute ~session_id:"ses_par224" ~directory:"/tmp"
       ~path:"browser.snapshot"
       (Message.Object [ ("tabID", Message.String tab_id) ])
   with
   | Error message -> check "not_attached" (contains message "browser.not_attached")
   | Ok _ -> failwith "snapshot should fail unattached");
  (* fake desktop: attach in a thread, publish state, answer commands *)
  let control = ref [] in
  Browser_tools.publish_hook :=
    Some (fun ~session_id:_ event -> control := event :: !control);
  let attach_result = ref None in
  let attach_thread =
    Thread.create
      (fun () ->
        attach_result :=
          Some
            (Browser_tools.rpc_call ~method_:"attach"
               ~input:
                 (Some
                    (Json.Object
                       [
                         ("sessionID", Json.String "ses_par224");
                         ("connectionID", Json.String "conn-1");
                         ("version", Json.Number "4");
                       ]))))
      ()
  in
  let rec wait_attached tries =
    if Browser_tools.is_attached "ses_par224" then ()
    else if tries = 0 then failwith "attach did not land"
    else begin
      Thread.delay 0.05;
      wait_attached (tries - 1)
    end
  in
  wait_attached 40;
  check "attached control event"
    (List.exists
       (fun event ->
         Json.find "type" event = Some (Json.String "attached"))
       !control);
  (match
     Browser_tools.rpc_call ~method_:"state"
       ~input:
         (Some
            (Json.Object
               [
                 ("sessionID", Json.String "ses_par224");
                 ("connectionID", Json.String "conn-1");
                 ( "state",
                   Json.Object
                     [
                       ("tabs", Json.Array [ tab_json ]);
                       ("focusedTabID", Json.String tab_id);
                     ] );
               ]))
   with
   | Ok None -> ()
   | _ -> failwith "state publish");
  (* desktop responder: pull command, reply snapshot result *)
  let responder =
    Thread.create
      (fun () ->
        let rec loop tries =
          if tries = 0 then ()
          else
            match
              List.find_map
                (fun event ->
                  match
                    ( Json.find "type" event,
                      Json.find "requestID" event )
                  with
                  | Some (Json.String "command"), Some (Json.String id) ->
                      Some id
                  | _ -> None)
                !control
            with
            | Some request_id ->
                let command =
                  Browser_tools.rpc_call ~method_:"command"
                    ~input:
                      (Some
                         (Json.Object
                            [
                              ("sessionID", Json.String "ses_par224");
                              ("connectionID", Json.String "conn-1");
                              ("requestID", Json.String request_id);
                            ]))
                in
                (match command with
                 | Ok (Some command) ->
                     let action = Json.find "action" command in
                     check "command action snapshot"
                       (match action with
                        | Some action ->
                            Json.find "type" action
                            = Some (Json.String "snapshot")
                        | None -> false)
                 | _ -> failwith "command pull");
                ignore
                  (Browser_tools.rpc_call ~method_:"result"
                     ~input:
                       (Some
                          (Json.Object
                             [
                               ("sessionID", Json.String "ses_par224");
                               ("connectionID", Json.String "conn-1");
                               ("requestID", Json.String request_id);
                               ( "outcome",
                                 Json.Object
                                   [
                                     ("type", Json.String "success");
                                     ( "result",
                                       Json.Object
                                         [
                                           ( "value",
                                             Json.Object
                                               [
                                                 ("tab", tab_json);
                                                 ( "content",
                                                   Json.String
                                                     "- heading \"Example\"" );
                                                 ("truncated", Json.Bool false);
                                               ] );
                                           ("files", Json.Array []);
                                         ] );
                                   ] );
                             ])))
            | None ->
                Thread.delay 0.05;
                loop (tries - 1)
        in
        loop 100)
      ()
  in
  (match
     Browser_tools.execute ~session_id:"ses_par224" ~directory:"/tmp"
       ~path:"browser.snapshot"
       (Message.Object [ ("tabID", Message.String tab_id) ])
   with
   | Ok (content, Some output, _) ->
       check "untrusted content" (contains content "untrusted");
       check "snapshot output"
         (contains (Provider_openai.json_to_string output) "Example")
   | Ok _ -> failwith "snapshot output shape"
   | Error message -> failwith ("snapshot failed: " ^ message));
  Thread.join responder;
  (* legacy tunnel echo over 127.0.0.1 *)
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 1;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> failwith "port"
  in
  let echo_thread =
    Thread.create
      (fun () ->
        let client, _ = Unix.accept listener in
        let buffer = Bytes.create 64 in
        let read = Unix.read client buffer 0 64 in
        ignore (Unix.write client buffer 0 read);
        Unix.close client)
      ()
  in
  let tunnel_id =
    match
      Browser_tools.rpc_call ~method_:"tunnel.open"
        ~input:
          (Some
             (Json.Object
                [
                  ("sessionID", Json.String "ses_par224");
                  ("connectionID", Json.String "conn-1");
                  ( "target",
                    Json.Object
                      [
                        ("host", Json.String "127.0.0.1");
                        ("port", Json.Number (string_of_int port));
                      ] );
                ]))
    with
    | Ok (Some (Json.String id)) -> id
    | _ -> failwith "tunnel.open"
  in
  ignore
    (Browser_tools.rpc_call ~method_:"tunnel.write"
       ~input:
         (Some
            (Json.Object
               [
                 ("sessionID", Json.String "ses_par224");
                 ("connectionID", Json.String "conn-1");
                 ("tunnelID", Json.String tunnel_id);
                 ("data", Json.String (Browser_rpc.base64_encode "ping"));
               ])));
  (match
     Browser_tools.rpc_call ~method_:"tunnel.read"
       ~input:
         (Some
            (Json.Object
               [
                 ("sessionID", Json.String "ses_par224");
                 ("connectionID", Json.String "conn-1");
                 ("tunnelID", Json.String tunnel_id);
               ]))
   with
   | Ok (Some output) ->
       check "tunnel echo"
         (match Json.find "data" output with
          | Some (Json.String data) ->
              Browser_rpc.base64_decode data = Ok "ping"
          | _ -> false)
   | _ -> failwith "tunnel.read");
  ignore
    (Browser_tools.rpc_call ~method_:"tunnel.close"
       ~input:
         (Some
            (Json.Object
               [
                 ("sessionID", Json.String "ses_par224");
                 ("connectionID", Json.String "conn-1");
                 ("tunnelID", Json.String tunnel_id);
               ])));
  Thread.join echo_thread;
  Unix.close listener;
  (* detach: attach returns closed *)
  ignore
    (Browser_connection.detach Browser_tools.connection
       ~session_id:"ses_par224" ~connection_id:"conn-1");
  Thread.join attach_thread;
  check "attach closed"
    (!attach_result = Some (Ok (Some (Json.String "closed"))));
  check "detached" (not (Browser_tools.is_attached "ses_par224"));
  print_endline "par224 ok"
