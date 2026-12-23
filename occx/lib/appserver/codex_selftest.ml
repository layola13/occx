(* Self-check for the appserver skeleton (OCCX-021/027 acceptance):
   feeds initialize + core-method JSON lines through the real
   dispatch and asserts response shapes, error codes/wording and
   method-table counts.  Run: dune exec occx/lib/appserver/codex_selftest.exe *)

module J = Codex_appserver.Codex_json
module R = Codex_appserver.Codex_rpc
module M = Codex_appserver.Codex_methods
module S = Codex_appserver.Codex_server
module Mcp = Codex_appserver.Codex_mcp

let failures = ref 0
let checks = ref 0

let check name condition =
  incr checks;
  if condition then Printf.printf "ok - %s\n" name
  else begin
    incr failures;
    Printf.printf "FAIL - %s\n" name
  end

let check_eq name expected actual =
  incr checks;
  if expected = actual then Printf.printf "ok - %s\n" name
  else begin
    incr failures;
    Printf.printf "FAIL - %s: expected %S got %S\n" name expected actual
  end

let feed session line =
  match J.parse line with
  | Error e -> failwith ("parse: " ^ e.J.message)
  | Ok json -> (
      match R.message_of_json json with
      | None -> failwith "undecodable message"
      | Some message ->
          (S.handle_message session message).S.messages
          |> List.map (fun m -> J.to_string (R.message_to_json m)))

let parse_exn line =
  match J.parse line with Ok j -> j | Error e -> failwith e.J.message

let () =
  (* method table counts, transcribed from common.rs macro tables *)
  check_eq "client requests = 200" "200"
    (string_of_int (List.length M.client_requests));
  check_eq "server notifications = 90" "90"
    (string_of_int (List.length M.server_notifications));
  check_eq "server requests = 10 (8 + 2 deprecated)" "10"
    (string_of_int (List.length M.server_requests));
  check_eq "client notifications = 1" "1"
    (string_of_int (List.length M.client_notifications));
  check "thread/start registered"
    (M.find_client_request "thread/start" <> None);
  check "item/commandExecution/requestApproval registered"
    (M.find_server_request "item/commandExecution/requestApproval" <> None);
  check "turn/completed notification registered"
    (M.find_server_notification "turn/completed" <> None);
  (* no duplicate wire names *)
  let wires = List.map (fun (r : M.client_request) -> r.M.wire) M.client_requests in
  check_eq "client wire names unique" "200"
    (string_of_int (List.length (List.sort_uniq String.compare wires)));

  let session = S.create_session S.default_config in
  (* request before initialize -> -32600 "Not initialized" *)
  (match feed session {|{"id":0,"method":"model/list","params":{}}|} with
  | [ line ] ->
      let json = parse_exn line in
      let error = Option.get (J.find "error" json) in
      check_eq "pre-initialize code" "-32600"
        (match J.find "code" error with
        | Some (J.Number n) -> n
        | _ -> "?");
      check_eq "pre-initialize message" "Not initialized"
        (Option.value (J.string_field "message" error) ~default:"?")
  | _ -> check "pre-initialize single response" false);

  (* initialize handshake *)
  (match
     feed session
       {|{"id":1,"method":"initialize","params":{"clientInfo":{"name":"selftest","title":null,"version":"0.1"},"capabilities":{"experimentalApi":false,"optOutNotificationMethods":["thread/started"]}}}|}
   with
  | [ line ] ->
      let json = parse_exn line in
      check "initialize has no jsonrpc field" (J.find "jsonrpc" json = None);
      let result = Option.get (J.find "result" json) in
      List.iter
        (fun field ->
          check ("initialize result has " ^ field)
            (J.find field result <> None))
        [ "userAgent"; "codexHome"; "platformFamily"; "platformOs" ];
      check_eq "platformFamily" "unix"
        (Option.value (J.string_field "platformFamily" result) ~default:"?");
      check_eq "platformOs" "linux"
        (Option.value (J.string_field "platformOs" result) ~default:"?")
  | _ -> check "initialize single response" false);

  (* initialized notification: no response *)
  check "initialized notification silent"
    (feed session {|{"method":"initialized"}|} = []);
  check "initialized flag set" session.S.received_initialized_notification;

  (* second initialize -> Already initialized *)
  (match
     feed session
       {|{"id":2,"method":"initialize","params":{"clientInfo":{"name":"x","version":"1"}}}|}
   with
  | [ line ] ->
      let error = Option.get (J.find "error" (parse_exn line)) in
      check_eq "already initialized" "Already initialized"
        (Option.value (J.string_field "message" error) ~default:"?")
  | _ -> check "already initialized single" false);

  (* unknown method -> -32600 Invalid request: unknown variant *)
  (match feed session {|{"id":3,"method":"nope/nope","params":{}}|} with
  | [ line ] ->
      let error = Option.get (J.find "error" (parse_exn line)) in
      check_eq "unknown method code" "-32600"
        (match J.find "code" error with Some (J.Number n) -> n | _ -> "?");
      let message = Option.value (J.string_field "message" error) ~default:"" in
      check "unknown method wording"
        (String.length message > 40
        && String.sub message 0 40 = "Invalid request: unknown variant `nope/n")
  | _ -> check "unknown method single" false);

  (* experimental gate *)
  (match feed session {|{"id":4,"method":"server/diagnostics","params":{}}|} with
  | [ line ] ->
      let error = Option.get (J.find "error" (parse_exn line)) in
      check_eq "experimental gate wording"
        "server/diagnostics requires experimentalApi capability"
        (Option.value (J.string_field "message" error) ~default:"?")
  | _ -> check "experimental single" false);

  (* known but unimplemented -> -32601 stub *)
  (match feed session {|{"id":5,"method":"thread/list","params":{}}|} with
  | [ line ] ->
      let error = Option.get (J.find "error" (parse_exn line)) in
      check_eq "stub code" "-32601"
        (match J.find "code" error with Some (J.Number n) -> n | _ -> "?");
      check_eq "stub wording" "thread/list is not implemented yet"
        (Option.value (J.string_field "message" error) ~default:"?")
  | _ -> check "stub single" false);

  (* thread/start -> response (thread/started opted out above) *)
  let thread_id = ref "" in
  (match
     feed session
       {|{"id":6,"method":"thread/start","params":{"model":"gpt-test","cwd":"/tmp"}}|}
   with
  | [ line ] ->
      let result = Option.get (J.find "result" (parse_exn line)) in
      let thread = Option.get (J.find "thread" result) in
      thread_id := Option.value (J.string_field "id" thread) ~default:"";
      check "thread id assigned" (!thread_id <> "");
      check_eq "thread model echoed" "gpt-test"
        (Option.value (J.string_field "model" result) ~default:"?");
      check_eq "approvalPolicy default" "on-request"
        (Option.value (J.string_field "approvalPolicy" result) ~default:"?")
  | lines ->
      check
        (Printf.sprintf "thread/start single (opt-out) got %d"
           (List.length lines))
        false);

  (* turn/start -> turn/started notification + response *)
  let turn_id = ref "" in
  (match
     feed session
       (Printf.sprintf
          {|{"id":7,"method":"turn/start","params":{"threadId":"%s","input":[{"type":"text","text":"hi"}]}}|}
          !thread_id)
   with
  | [ notification; response ] ->
      let n = parse_exn notification in
      check_eq "turn/started notification" "turn/started"
        (Option.value (J.string_field "method" n) ~default:"?");
      let result = Option.get (J.find "result" (parse_exn response)) in
      let turn = Option.get (J.find "turn" result) in
      turn_id := Option.value (J.string_field "id" turn) ~default:"";
      check_eq "turn status" "inProgress"
        (Option.value (J.string_field "status" turn) ~default:"?")
  | lines ->
      check
        (Printf.sprintf "turn/start notification+response got %d"
           (List.length lines))
        false);

  (* turn/interrupt -> turn/completed + {} *)
  (match
     feed session
       (Printf.sprintf
          {|{"id":8,"method":"turn/interrupt","params":{"threadId":"%s","turnId":"%s"}}|}
          !thread_id !turn_id)
   with
  | [ notification; response ] ->
      check_eq "turn/completed notification" "turn/completed"
        (Option.value
           (J.string_field "method" (parse_exn notification))
           ~default:"?");
      check_eq "interrupt result {}" "{}"
        (J.to_string (Option.get (J.find "result" (parse_exn response))))
  | _ -> check "turn/interrupt shape" false);

  (* model/list + config/read shapes *)
  (match feed session {|{"id":9,"method":"model/list","params":{}}|} with
  | [ line ] ->
      let result = Option.get (J.find "result" (parse_exn line)) in
      check "model/list data+nextCursor"
        (J.find "data" result <> None && J.find "nextCursor" result <> None)
  | _ -> check "model/list single" false);
  (match
     feed session {|{"id":10,"method":"config/read","params":{"includeLayers":true}}|}
   with
  | [ line ] ->
      let result = Option.get (J.find "result" (parse_exn line)) in
      check "config/read config+origins+layers"
        (J.find "config" result <> None
        && J.find "origins" result <> None
        && J.find "layers" result = Some (J.Array []))
  | _ -> check "config/read single" false);

  (* permissionProfile rejection, verbatim *)
  (match
     feed session
       {|{"id":11,"method":"thread/start","params":{"permissionProfile":"x"}}|}
   with
  | [ line ] ->
      let error = Option.get (J.find "error" (parse_exn line)) in
      check_eq "permissionProfile code" "-32602"
        (match J.find "code" error with Some (J.Number n) -> n | _ -> "?");
      check_eq "permissionProfile wording"
        "`permissionProfile` is no longer supported for `thread/start`; use \
         `permissions` with a named profile id instead"
        (Option.value (J.string_field "message" error) ~default:"?")
  | _ -> check "permissionProfile single" false);

  (* MCP skeleton checks *)
  check_eq "mcp sanitize" "mcp__my_server__do_thing_"
    (Mcp.legacy_tool_name ~server_name:"my-server" ~tool_name:"do.thing!");
  check "approval restrict auto+writes=prompt"
    (Mcp.restrict_to Mcp.Auto Mcp.Writes = Mcp.Prompt);
  check "approval restrict approve+auto=auto"
    (Mcp.restrict_to Mcp.Approve Mcp.Auto = Mcp.Auto);
  check_eq "tools/call params name" "echo"
    (Option.value
       (J.string_field "name"
          (Mcp.tools_call_params ~name:"echo" ~arguments:None ~meta:None))
       ~default:"?");

  (* listen URL wording *)
  (match S.transport_of_listen_url "bogus://" with
  | Error message ->
      check_eq "listen url wording"
        "unsupported --listen URL `bogus://`; expected `stdio://`, \
         `unix://`, `unix://PATH`, `ws://IP:PORT`, or `off`"
        message
  | Ok _ -> check "listen url rejected" false);

  (* stdio newline transport: feed initialize + unknown method as
     lines, assert one JSON response line each; garbage line dropped *)
  let in_path = Filename.temp_file "occx-appserver-in" ".jsonl" in
  let out_path = Filename.temp_file "occx-appserver-out" ".jsonl" in
  let oc = open_out in_path in
  output_string oc
    "{\"id\":1,\"method\":\"initialize\",\"params\":{\"clientInfo\":{\"name\":\"stdio\",\"version\":\"1\"}}}\n";
  output_string oc "this is not json\n";
  output_string oc "{\"method\":\"initialized\"}\n";
  output_string oc "{\"id\":2,\"method\":\"bogus/method\",\"params\":{}}\n";
  close_out oc;
  let ic = open_in in_path in
  let oc = open_out out_path in
  S.run_stdio (S.create_session S.default_config) ic oc;
  close_in ic;
  close_out oc;
  let ic = open_in out_path in
  let lines =
    let rec read acc =
      match input_line ic with
      | line -> read (line :: acc)
      | exception End_of_file -> List.rev acc
    in
    read []
  in
  close_in ic;
  Sys.remove in_path;
  Sys.remove out_path;
  check_eq "stdio response lines" "2" (string_of_int (List.length lines));
  (match lines with
  | [ initialize_line; error_line ] ->
      let result =
        Option.get (J.find "result" (parse_exn initialize_line))
      in
      check "stdio initialize userAgent"
        (J.string_field "userAgent" result <> None);
      let error = Option.get (J.find "error" (parse_exn error_line)) in
      check_eq "stdio unknown code" "-32600"
        (match J.find "code" error with Some (J.Number n) -> n | _ -> "?")
  | _ -> check "stdio line shape" false);

  Printf.printf "%d checks, %d failures\n" !checks !failures;
  if !failures > 0 then exit 1
