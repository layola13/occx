(* par229: browser收尾 -- stream tunnel + egress policy,
   stale-grant reconcile helpers, agent deny hiding, attach
   codemode catalog refresh, inspect/target two-phase API.
   Original: packages/plugin-browser/src/{egress-policy,
   stream-wire,stream-mux,tunnel-host,connection,machine}.ts.
   Local addresses only. *)

open Ocaml_opencode_lib

let failures = ref 0

let check name condition =
  if condition then Printf.printf "ok %s\n%!" name
  else begin
    incr failures;
    Printf.printf "FAIL %s\n%!" name
  end

let check_eq name expected actual =
  if expected = actual then Printf.printf "ok %s\n%!" name
  else begin
    incr failures;
    Printf.printf "FAIL %s: expected %S got %S\n%!" name expected actual
  end

let wait_until ?(timeout = 5.0) predicate =
  let deadline = Unix.gettimeofday () +. timeout in
  let rec loop () =
    if predicate () then true
    else if Unix.gettimeofday () > deadline then false
    else begin
      Thread.delay 0.01;
      loop ()
    end
  in
  loop ()

(* ---------- egress policy ---------- *)

let () =
  let open Browser_egress in
  check_eq "normalize" "example.com" (normalize_host " [Example.COM.] ");
  check "metadata host" (is_metadata_host "metadata.google.internal");
  check "metadata subdomain" (is_metadata_host "x.metadata.google.internal");
  check "not metadata" (not (is_metadata_host "example.com"));
  let cls address = address_class_to_string (classify_ip address) in
  check_eq "cls public" "public" (cls "8.8.8.8");
  check_eq "cls loopback" "loopback" (cls "127.0.0.2");
  check_eq "cls private" "private" (cls "192.168.1.1");
  check_eq "cls cgnat" "private" (cls "100.64.0.1");
  check_eq "cls metadata v4" "metadata" (cls "169.254.169.254");
  check_eq "cls alibaba" "metadata" (cls "100.100.100.200");
  check_eq "cls reserved" "reserved" (cls "0.0.0.0");
  check_eq "cls multicast" "reserved" (cls "224.0.0.1");
  check_eq "cls v6 loopback" "loopback" (cls "::1");
  check_eq "cls v6 ula" "private" (cls "fd00::1");
  check_eq "cls v6 linklocal" "metadata" (cls "fe80::1");
  check_eq "cls v6 mapped loopback" "loopback" (cls "::ffff:127.0.0.1");
  check_eq "cls v6 nat64 metadata" "metadata" (cls "64:ff9b::169.254.169.254");
  check_eq "cls v6 6to4 private" "private" (cls "2002:c0a8:0101::1");
  check_eq "cls garbage" "reserved" (cls "not-an-ip");
  check "direct loopback" (is_direct_loopback_address "127.1.2.3");
  check "direct loopback mapped" (is_direct_loopback_address "::ffff:127.0.0.1");
  check "nat64 not direct" (not (is_direct_loopback_address "64:ff9b::127.0.0.1"));
  check "zone not direct" (not (is_direct_loopback_address "fe80::1%eth0"));
  (match parse_ip_literal "2130706433" with
  | Some literal -> check_eq "whatwg decimal" "127.0.0.1" literal.address
  | None -> check "whatwg decimal" false);
  (match parse_ip_literal "0x7f000001" with
  | Some literal -> check_eq "whatwg hex" "127.0.0.1" literal.address
  | None -> check "whatwg hex" false);
  (match parse_ip_literal "0177.0.0.1" with
  | Some literal -> check_eq "whatwg octal" "127.0.0.1" literal.address
  | None -> check "whatwg octal" false);
  (match parse_ip_literal "127.1" with
  | Some literal -> check_eq "whatwg shorthand" "127.0.0.1" literal.address
  | None -> check "whatwg shorthand" false);
  check "hostname not literal" (parse_ip_literal "example.com" = None);
  (* hosts file *)
  let hosts =
    parse_hosts_loopback_entries
      "127.0.0.1 localhost dev.local\n::1 ip6-localhost\n10.0.0.5 \
       dev.local\n127.0.0.1 good.local # comment\n"
  in
  check "hosts good" (Hashtbl.mem hosts "good.local");
  check "hosts conflict excluded" (not (Hashtbl.mem hosts "dev.local"));
  check "hosts v6" (Hashtbl.mem hosts "ip6-localhost");
  (* policy decisions *)
  let policy = make_policy ~reserved_local_ports:(fun () -> [ 4096 ]) () in
  let allowed host port address =
    match evaluate_address policy ~host ~port ~address with
    | Allowed _ -> true
    | Denied _ -> false
  in
  check "public allowed" (allowed "example.com" 443 "8.8.8.8");
  check "loopback name allowed" (allowed "localhost" 3000 "127.0.0.1");
  check "localhost public denied" (not (allowed "app.localhost" 3000 "8.8.8.8"));
  check "loopback ungranted denied" (not (allowed "dev.local" 3000 "127.0.0.1"));
  check "private ungranted denied" (not (allowed "nas.local" 80 "192.168.1.5"));
  check "management port denied" (not (allowed "localhost" 22 "127.0.0.1"));
  check "reserved port denied" (not (allowed "localhost" 4096 "127.0.0.1"));
  check "metadata denied" (not (allowed "metadata" 80 "8.8.8.8"));
  (match grant policy ~host:"dev.local" ~port:3000 ~extra_ports:[ 3001 ] () with
  | Ok () -> check "grant ok" true
  | Error _ -> check "grant ok" false);
  check "granted loopback" (allowed "dev.local" 3000 "127.0.0.1");
  check "granted extra port" (allowed "dev.local" 3001 "127.0.0.1");
  check "ungranted port still denied" (not (allowed "dev.local" 3002 "127.0.0.1"));
  (match grant policy ~host:"metadata.google.internal" ~port:80 () with
  | Error error ->
      check_eq "grant metadata wording"
        "Cannot grant reserved metadata host: metadata.google.internal"
        error.message
  | Ok () -> check "grant metadata wording" false);
  (match grant policy ~host:"dev.local" ~port:22 () with
  | Error error ->
      check_eq "grant mgmt wording" "Cannot grant protected management port 22."
        error.message
  | Ok () -> check "grant mgmt wording" false);
  (match grant policy ~host:"169.254.169.254" ~port:80 () with
  | Error error ->
      check_eq "grant reserved addr" "Cannot grant reserved address: 169.254.169.254"
        error.message
  | Ok () -> check "grant reserved addr" false);
  (* resolve_target: pins + mixed classes, injected resolver *)
  let answers = ref [ { address = "8.8.8.8"; family = 4 } ] in
  let pin_store = create_pin_store ~max_public_pins:1 ~max_local_pins:1 () in
  let resolving =
    make_policy ~pin_store ~resolve:(fun _ -> Ok !answers) ()
  in
  (match resolve_target resolving ~host:"a.example" ~port:443 () with
  | Ok [ _ ] -> check "resolve public" true
  | _ -> check "resolve public" false);
  answers := [ { address = "127.0.0.1"; family = 4 } ];
  (match resolve_target resolving ~host:"a.example" ~port:443 () with
  | Error error ->
      check "class change denied"
        (error.denied
        && error.message
           = "Target blocked by egress policy: loopback target is not \
              authorized.")
  | Ok _ -> check "class change denied" false);
  answers := [ { address = "8.8.4.4"; family = 4 } ];
  (match resolve_target resolving ~host:"b.example" ~port:443 () with
  | Error error ->
      check_eq "pin capacity"
        "Target blocked by egress policy: DNS pin capacity exceeded."
        error.message
  | Ok _ -> check "pin capacity" false);
  answers :=
    [ { address = "8.8.8.8"; family = 4 }; { address = "10.0.0.1"; family = 4 } ];
  let mixed = make_policy ~resolve:(fun _ -> Ok !answers) () in
  (match resolve_target mixed ~host:"c.example" ~port:443 () with
  | Error error ->
      check "mixed denied"
        (error.message
         = "Target blocked by egress policy: private network target is not \
            authorized.")
  | Ok _ -> check "mixed denied" false);
  check "allow private env"
    (read_allow_private_lan_env
       ~getenv:(fun _ -> Some " Yes ")
       ());
  check "allow private env off"
    (not (read_allow_private_lan_env ~getenv:(fun _ -> Some "0") ()))

(* ---------- stream wire ---------- *)

let () =
  let open Browser_stream_wire in
  let roundtrip name frame =
    check name (decode_frame (encode_frame frame) = frame)
  in
  roundtrip "wire open"
    (Open { stream_id = 7; host = "localhost"; port = 3000; initial_window = 512 * 1024 });
  roundtrip "wire opened" (Opened { stream_id = 7; initial_window = 1536 * 1024 });
  roundtrip "wire data" (Data { stream_id = 7; data = "hello" });
  roundtrip "wire window" (Window_update { stream_id = 7; delta = 1024 });
  roundtrip "wire fin" (Fin { stream_id = 7 });
  roundtrip "wire reset"
    (Reset { stream_id = 7; code = Reset_code.policy_denied; reason = "no" });
  roundtrip "wire ping" (Ping { token = "12345678" });
  roundtrip "wire pong" (Pong { token = "12345678" });
  roundtrip "wire goaway"
    (Goaway { code = Reset_code.attachment_closed; reason = "closed" });
  let fails name raw =
    check name
      (try
         ignore (decode_frame raw);
         false
       with Wire_protocol_error _ -> true)
  in
  fails "wire short" "abc";
  fails "wire version" (String.make 10 '\002');
  let frame = encode_frame (Fin { stream_id = 1 }) in
  fails "wire length mismatch" (frame ^ "x");
  (* unknown reset code normalizes to internal_error *)
  (match
     decode_frame
       (encode_frame (Reset { stream_id = 1; code = 99; reason = "" }))
   with
  | Reset { code; _ } -> check "wire reset normalize" (code = Reset_code.internal_error)
  | _ -> check "wire reset normalize" false)

(* ---------- stream mux over a local echo server ---------- *)

let echo_server () =
  let listener = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listener Unix.SO_REUSEADDR true;
  Unix.bind listener (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listener 4;
  let port =
    match Unix.getsockname listener with
    | Unix.ADDR_INET (_, port) -> port
    | _ -> assert false
  in
  ignore
    (Thread.create
       (fun () ->
         let rec accept () =
           let client, _ = Unix.accept listener in
           ignore
             (Thread.create
                (fun () ->
                  let buffer = Bytes.create 4096 in
                  let rec loop () =
                    match Unix.read client buffer 0 4096 with
                    | 0 -> Unix.close client
                    | count ->
                        ignore (Unix.write client buffer 0 count);
                        loop ()
                  in
                  try loop () with _ -> ())
                ());
           accept ()
         in
         try accept () with _ -> ())
       ());
  port

type fake_socket = {
  sent : string list ref;
  sent_mutex : Mutex.t;
  mutable close_code : int option;
}

let fake_socket () =
  let sent = ref [] in
  let sent_mutex = Mutex.create () in
  let state = { sent; sent_mutex; close_code = None } in
  let socket : Browser_stream_mux.socket =
    {
      send =
        (fun data ->
          Mutex.lock sent_mutex;
          sent := !sent @ [ data ];
          Mutex.unlock sent_mutex;
          Ok ());
      buffered_amount = (fun () -> 0);
      ready_state = (fun () -> 1);
      ping = (fun () -> ());
      close = (fun code _ -> state.close_code <- Some code);
      terminate = (fun () -> state.close_code <- Some 1006);
    }
  in
  (state, socket)

let sent_frames state =
  Mutex.lock state.sent_mutex;
  let frames = !(state.sent) in
  Mutex.unlock state.sent_mutex;
  List.map Browser_stream_wire.decode_frame frames

let () =
  let port = echo_server () in
  let state, socket = fake_socket () in
  let closed_info = ref None in
  let policy = Browser_egress.make_policy () in
  let mux =
    Browser_stream_mux.create_server_mux ~socket ~policy
      ~heartbeat_interval_ms:0
      ~on_closed:(fun info -> closed_info := Some info)
      ()
  in
  let feed frame =
    Browser_stream_mux.feed_binary mux (Browser_stream_wire.encode_frame frame)
  in
  feed
    (Browser_stream_wire.Open
       {
         stream_id = 1;
         host = "localhost";
         port;
         initial_window = 512 * 1024;
       });
  check "mux opened"
    (wait_until (fun () ->
         List.exists
           (function Browser_stream_wire.Opened _ -> true | _ -> false)
           (sent_frames state)));
  feed (Browser_stream_wire.Data { stream_id = 1; data = "ping-data" });
  check "mux echo"
    (wait_until (fun () ->
         List.exists
           (function
             | Browser_stream_wire.Data { data; _ } -> data = "ping-data"
             | _ -> false)
           (sent_frames state)));
  feed (Browser_stream_wire.Ping { token = "abcdefgh" });
  check "mux pong"
    (wait_until (fun () ->
         List.exists
           (function Browser_stream_wire.Pong _ -> true | _ -> false)
           (sent_frames state)));
  (* private target without grant: policy denied reset *)
  feed
    (Browser_stream_wire.Open
       {
         stream_id = 2;
         host = "192.168.1.50";
         port = 80;
         initial_window = 4096;
       });
  check "mux policy denied"
    (wait_until (fun () ->
         List.exists
           (function
             | Browser_stream_wire.Reset { stream_id = 2; code; _ } ->
                 code = Browser_stream_wire.Reset_code.policy_denied
             | _ -> false)
           (sent_frames state)));
  (* duplicate stream id: protocol fail *)
  feed
    (Browser_stream_wire.Open
       { stream_id = 1; host = "localhost"; port; initial_window = 4096 });
  check "mux duplicate protocol fail"
    (wait_until (fun () -> !closed_info <> None));
  (match !closed_info with
  | Some info -> check "mux close 1002" (info.code = 1002)
  | None -> check "mux close 1002" false)

(* ---------- connection: stream snap, capabilities, grant, inspect ---------- *)

let () =
  let published = ref [] in
  let connection =
    Browser_connection.make
      ~publish:(fun ~session_id:_ control -> published := control :: !published)
      ~stream_enabled:(fun () -> true)
      ()
  in
  (match
     Browser_connection.attach connection ~session_id:"ses_1"
       ~connection_id:"conn_1" ~version:4
   with
  | Ok _handle -> check "attach ok" true
  | Error _ -> check "attach ok" false);
  check "attached capabilities"
    (List.exists
       (fun control ->
         Json.find "capabilities" control
         = Some (Json.Array [ Json.String "tunnel.ws.v1" ]))
       !published);
  (match
     Browser_connection.stream_ticket_attempt connection ~session_id:"ses_1"
       ~connection_id:"conn_1"
   with
  | Ok attempt -> check "ticket attempt" (attempt >= 1)
  | Error _ -> check "ticket attempt" false);
  (match
     Browser_connection.tunnel_grant connection ~session_id:"ses_1"
       ~connection_id:"conn_1" ~host:"dev.local" ~port:3000 ()
   with
  | Ok () -> check "tunnel grant ok" true
  | Error _ -> check "tunnel grant ok" false);
  (match
     Browser_connection.tunnel_grant connection ~session_id:"ses_1"
       ~connection_id:"conn_1" ~host:"metadata" ~port:80 ()
   with
  | Error error ->
      check_eq "tunnel grant metadata"
        "Cannot grant reserved metadata host: metadata" error.message
  | Ok () -> check "tunnel grant metadata" false);
  (* inspect/target: desktop answers the inspect command with target
     metadata, then the real request carries it. *)
  let action =
    Json.Object
      [ ("type", Json.String "navigate"); ("tabID", Json.String "tab_1") ]
  in
  ignore
    (Browser_connection.publish_state connection ~session_id:"ses_1"
       ~connection_id:"conn_1"
       (Json.Object
          [
            ( "tabs",
              Json.Array
                [
                  Json.Object
                    [
                      ("id", Json.String "tab_1");
                      ("url", Json.String "http://localhost:3000/");
                      ("generation", Json.Number "3");
                    ];
                ] );
            ("focusedTabID", Json.String "tab_1");
          ]));
  (match Browser_connection.target connection ~session_id:"ses_1" ~action_json:action with
  | Error _ -> check "target handle" false
  | Ok handle ->
      let responder =
        Thread.create
          (fun () ->
            (* answer inspect, then the pinned request *)
            let rec answer count =
              if count > 0 then
                match
                  List.find_map
                    (fun control ->
                      match
                        ( Json.find "type" control,
                          Json.find "requestID" control )
                      with
                      | Some (Json.String "command"), Some (Json.String id) ->
                          Some id
                      | _ -> None)
                    !published
                with
                | Some request_id -> (
                    match
                      Browser_connection.pull_command connection
                        ~session_id:"ses_1" ~connection_id:"conn_1"
                        ~request_id
                    with
                    | Some command ->
                        let inspect =
                          Json.find "inspect" command = Some (Json.Bool true)
                        in
                        let value =
                          if inspect then
                            Json.Object
                              [
                                ( "resources",
                                  Json.Array
                                    [ Json.String "http://localhost:3000" ] );
                                ("key", Json.String "k1");
                              ]
                          else Json.Object [ ("ok", Json.Bool true) ]
                        in
                        ignore
                          (Browser_connection.submit_result connection
                             ~session_id:"ses_1" ~connection_id:"conn_1"
                             ~request_id
                             (Json.Object
                                [
                                  ("type", Json.String "success");
                                  ( "result",
                                    Json.Object
                                      [
                                        ("value", value);
                                        ("files", Json.Array []);
                                      ] );
                                ]));
                        published :=
                          List.filter
                            (fun control ->
                              Json.find "requestID" control
                              <> Some (Json.String request_id))
                            !published;
                        answer (count - 1)
                    | None ->
                        Thread.delay 0.01;
                        answer count)
                | None ->
                    Thread.delay 0.01;
                    answer count
            in
            answer 2)
          ()
      in
      (match handle.inspect () with
      | Ok target ->
          check "inspect resources"
            (target.resources = [ "http://localhost:3000" ]
            && target.key = "k1");
          (match
             handle.request ~files:(Json.Array []) ~target ()
           with
          | Ok _ -> check "pinned request" true
          | Error _ -> check "pinned request" false)
      | Error error ->
          Printf.printf "inspect error: %s\n%!" error.message;
          check "inspect resources" false);
      Thread.join responder);
  check "detach" (Browser_connection.detach connection ~session_id:"ses_1" ~connection_id:"conn_1");
  (* stream disabled: no capabilities, ticket/grant refused *)
  let published2 = ref [] in
  let plain =
    Browser_connection.make
      ~publish:(fun ~session_id:_ control -> published2 := control :: !published2)
      ()
  in
  ignore
    (Browser_connection.attach plain ~session_id:"ses_2" ~connection_id:"c2"
       ~version:4);
  check "no capabilities when disabled"
    (List.for_all
       (fun control -> Json.find "capabilities" control = None)
       !published2);
  (match
     Browser_connection.stream_ticket_attempt plain ~session_id:"ses_2"
       ~connection_id:"c2"
   with
  | Error error ->
      check_eq "ticket disabled" "Browser stream tunnel is disabled."
        error.message
  | Ok _ -> check "ticket disabled" false)

(* ---------- permission rules: deny hiding + denial ---------- *)

let rule action resource effect : Permission.rule = { action; resource; effect }

let () =
  let open Browser_connection in
  check "is grant" (is_grant_rule (rule "browser" "*" Permission.Allow));
  check "is grant skill" (is_grant_rule (rule "skill" "browser" Permission.Allow));
  check "deny not grant" (not (is_grant_rule (rule "browser" "*" Permission.Deny)));
  (match reconcile_browser_permissions None true with
  | Some rules -> check "reconcile grant" (rules = access_allow_rules)
  | None -> check "reconcile grant" false);
  check "reconcile unchanged"
    (reconcile_browser_permissions (Some access_allow_rules) true = None);
  (match
     reconcile_browser_permissions
       (Some (rule "read" "*" Permission.Allow :: access_allow_rules))
       false
   with
  | Some [ kept ] -> check "reconcile revoke keeps others" (kept.action = "read")
  | _ -> check "reconcile revoke keeps others" false);
  (* agent deny hiding: ACCESS deny after agent rules hides tools and
     skill; the session grant (later) lists them again. *)
  let hidden =
    Permission.from_rules [ []; access_deny_rules; [] ]
  in
  check "browser hidden"
    ((Permission.evaluate hidden "browser" "tabs.open").effect
     = Permission.Deny);
  check "skill hidden"
    ((Permission.evaluate hidden "skill" "browser").effect = Permission.Deny);
  check "other skill visible"
    ((Permission.evaluate hidden "skill" "report").effect <> Permission.Deny);
  let granted =
    Permission.from_rules [ []; access_deny_rules; access_allow_rules ]
  in
  check "browser listed after grant"
    ((Permission.evaluate granted "browser" "tabs.open").effect
     = Permission.Allow);
  (* denial: configured deny wins, wording by rule resource *)
  check_eq "denial generic"
    "[browser.denied] Browser tools are denied for this agent by \
     configuration; no action ran. Do not retry browser tools."
    (Option.value
       (denial [ rule "browser" "*" Permission.Deny ] [ "tabs.open" ])
       ~default:"");
  check_eq "denial operation"
    "[browser.denied] browser.tabs.open is denied for this agent by \
     configuration; no action ran. Do not retry it."
    (Option.value
       (denial [ rule "browser" "tabs.open" Permission.Deny ] [ "tabs.open" ])
       ~default:"");
  check_eq "denial preview"
    "[browser.denied] Showing a workspace file in the browser (permission \
     browser.preview) is denied for this agent by configuration; no action \
     ran. Do not retry it."
    (Option.value
       (denial [ rule "browser" "preview" Permission.Deny ] [ "preview" ])
       ~default:"");
  check "denial none on allow"
    (denial [ rule "browser" "*" Permission.Allow ] [ "tabs.open" ] = None);
  check "denial last rule wins"
    (denial
       [
         rule "browser" "*" Permission.Deny;
         rule "browser" "tabs.open" Permission.Allow;
       ]
       [ "tabs.open" ]
     = None)

(* ---------- codemode catalog refresh ---------- *)

let () =
  let entries gates =
    Codemode_exec.registry_entries
      ~mode:{ Codemode.plain_mode with full = true }
      ~gates ()
  in
  let has_browser entries =
    List.exists
      (fun (entry : Codemode_exec.tool_entry) ->
        String.starts_with ~prefix:"browser." entry.path)
      entries
  in
  let gates_off = Tool_namespace.all_gates in
  let gates_on = { gates_off with browser = true } in
  check "catalog hides browser" (not (has_browser (entries gates_off)));
  check "catalog shows browser after attach" (has_browser (entries gates_on));
  let host =
    Codemode_exec.spawn ~entries:(entries gates_off)
      ~handler:
        {
          Codemode_exec.call_tool =
            (fun _ _ ->
              Error (Codemode_exec.diagnostic "ToolFailure" "unused"));
          agents = None;
        }
      ()
  in
  check "host inventory before attach"
    (not (has_browser (Codemode_exec.entries host)));
  Codemode_exec.set_entries host (entries gates_on);
  check "host inventory refreshed"
    (has_browser (Codemode_exec.entries host))

let () =
  if !failures > 0 then begin
    Printf.printf "%d failures\n%!" !failures;
    exit 1
  end
  else Printf.printf "all par229 checks passed\n%!"
